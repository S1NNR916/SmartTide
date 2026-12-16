-- HOTFIX144: all-or-nothing fixed-frame input cache application.
-- No external side effects. Respect the physical input ownership decided by
-- the coordinator before reaching this helper. Lua 5.1-compatible.
local M={}
function M.preflight(inputs, cache, lookup, index)
    if type(inputs)~="table" then return false,"missing-inputs" end
    if next(inputs)==nil then return true,"no-input-needed" end
    if cache==nil or lookup==nil or index==nil then
        return false,"missing-native-input-buffer"
    end
    for key in pairs(inputs) do
        if type(key)~="string" then return false,"invalid-input-name" end
        if type(inputs[key])~="boolean" then return false,"invalid-input-value:"..key end
        local native_index=lookup[key]
        local slot=native_index and cache[native_index]
        if slot==nil then return false,"native-input-slot-missing:"..key end
        local ok=pcall(function() return slot[index] end)
        if not ok then return false,"unreadable-native-input-slot:"..key end
        -- All-or-nothing native input safety. A few logical F/G keys can be
        -- aliases of a single underlying native cache slot. Opposing values
        -- would overwrite each other but the old writer returned success.
        -- Compare keys pairwise without allocating tables on every frame.
        for other,other_value in pairs(inputs) do
            if type(other)=="string" and other<key then
                local other_index=lookup[other]
                local same_index=other_index==native_index
                local same_slot=type(slot)=="table" and other_index~=nil
                    and cache[other_index]==slot
                if (same_index or same_slot) and other_value~=inputs[key] then
                    return false,"conflicting-native-input-alias:"..key
                end
            end
        end
    end
    return true,"schema-ready"
end
function M.commit(inputs, cache, lookup, index, get, set)
    local ready,reason=M.preflight(inputs,cache,lookup,index)
    if not ready then return false,reason end
    if next(inputs)==nil then return true,"no-input-needed" end
    if type(get)~="function" or type(set)~="function" then
        return false,"cache-interface-unavailable"
    end
    local keys={}
    for key in pairs(inputs) do keys[#keys+1]=key end
    table.sort(keys)
    -- The entire multi-channel transaction must have a readable boolean
    -- baseline. An uninitialized F/G slot is DENIED before touching any key.
    local old_values={}
    for i=1,#keys do
        local key=keys[i]
        local ok,old=pcall(get,cache,lookup,key,index)
        if not ok then return false,"input-read-failed:"..key end
        if type(old)~="boolean" then
            return false,"input-rollback-state-unverified:"..key
        end
        old_values[i]=old
    end
    local wrote=0
    local function rollback()
        -- Failed setters may mutate the current slot before reporting error.
        -- Restore ALL touched slots, then re-read each original boolean.
        -- A partial rollback is UNKNOWN, not an atomic success.
        local restored=true
        for i=wrote,1,-1 do
            local ok,res=pcall(set,cache,lookup,keys[i],index,old_values[i])
            if not ok or res~=true then restored=false end
        end
        for i=wrote,1,-1 do
            local ok,value=pcall(get,cache,lookup,keys[i],index)
            if not ok or value~=old_values[i] then restored=false end
        end
        return restored
    end
    for i=1,#keys do
        local key=keys[i]
        wrote=i
        local ok,written=pcall(set,cache,lookup,key,index,inputs[key])
        if not ok or written~=true then
            if not rollback() then return false,"input-rollback-unverified:"..key end
            return false,"input-write-failed:"..key
        end
        local checked,actual=pcall(get,cache,lookup,key,index)
        if not checked or actual~=inputs[key] then
            if not rollback() then return false,"input-rollback-unverified:"..key end
            return false,"input-readback-failed:"..key
        end
    end
    return true,"committed"
end
return M
