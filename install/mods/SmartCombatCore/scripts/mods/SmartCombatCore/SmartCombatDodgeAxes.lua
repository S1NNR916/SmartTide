-- HOTFIX138 - one native, fixed-frame directional dodge adapter for Core/Pet.
-- The engine stores four FLOAT axes.  There is no HumanInputHandler cache key
-- named "move".  Pure Lua module: no DMF hooks and no global state.
local M = {}
local function number(v)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
        return nil
    end
    if v<0 or v>1 then return nil end
    return v
end
local names = { "move_forward", "move_backward", "move_left", "move_right" }
local function slots(cache, lookup, index)
    if type(cache) ~= "table" or type(lookup) ~= "table"
        or type(index) ~= "number" then return nil end
    local out = {}
    for i = 1, 4 do
        local id = lookup[names[i]]
        local row_type = type(cache[id])
        if type(id) ~= "number" or (row_type ~= "table" and row_type ~= "userdata") then
            return nil
        end
        out[i] = cache[id]
    end
    return out
end
function M.read(cache, lookup, index)
    local s = slots(cache, lookup, index)
    if not s then return nil, false, "native-axes-unavailable" end
    local f, b, l, r = number(s[1][index]), number(s[2][index]),
        number(s[3][index]), number(s[4][index])
    if not f or not b or not l or not r then return nil,false,"native-axes-unavailable" end
    local held=(f+b+l+r)>0
    local function setting(name)
        local id=lookup[name];local row=id and cache[id]
        if (type(row)=='table' or type(row)=='userdata') and type(row[index])=='boolean' then
            return row[index]
        end
    end
    return { x = r - l, y = f - b, held14609=held,
        stationary135=setting('stationary_dodge'),diagonal135=setting('diagonal_forward_dodge'),
        always135=setting('always_dodge') }, held, nil
end
-- HOTFIX140: a pure read-only native-dodge eligibility preflight. Do not set a
-- synthetic request or its debounce until a usable side/back direction exists.
-- Once a manual movement axis is down it has priority over any synthetic axis.
-- Re-evaluate at the fixed-frame commit: physical input can change between calls.
function M.preflight(physical, synthetic_direction)
    local x = physical and tonumber(physical.x)
    local y = physical and tonumber(physical.y)
    if x == nil or y == nil or x ~= x or y ~= y or
        x == math.huge or y == math.huge or x == -math.huge or y == -math.huge then
        return false, 'physical-axes-unknown'
    end
    local moving = math.abs(x) + math.abs(y) > 0
    if not moving and physical.held14609~=false then
        return false,physical.held14609 and 'opposed-physical-axes' or 'physical-axes-unknown'
    end
    if moving then
        if synthetic_direction ~= nil then
            return false, 'manual-synthetic-conflict'
        end
        local length=math.sqrt(x*x+y*y)
        -- The pinned 1.14.1 base dodge templates use minimum=.25.
        if length<0.25 and physical.stationary135~=true then return false,'manual-below-native-minimum' end
        local nx,ny=x/length,y/length
        if y>0 then
            if physical.diagonal135~=true and physical.always135~=true then
                return false,'manual-forward-native-veto'
            end
            if math.abs(nx)>0.707 then return true,'native-manual-forward-lateral',nx>0 and 1 or -1,0 end
            if physical.always135==true then return true,'native-manual-forward-back',0,-1 end
            return false,'manual-forward-native-veto'
        end
        return true, 'native-manual-side-or-back',nx,ny
    end
    if synthetic_direction == nil then return false, 'missing-dodge-direction' end
    local sx, sy = tonumber(synthetic_direction.x), tonumber(synthetic_direction.y)
    if not sx or not sy or sx ~= sx or sy ~= sy or
        math.abs(sx) > 1.0 or math.abs(sy) > 1.0 then
        return false, 'invalid-direction'
    end
    if math.sqrt(sx*sx + sy*sy) < 0.25 then return false, 'zero-direction' end
    if sy > 0 then return false, 'native-forward-dodge-veto' end
    return true, 'native-synthetic-side-or-back',sx,sy
end

-- Re-quantization and analog sticks may shift magnitude without changing
-- the path. Recheck direction before an edge can use the old path probe.
function M.same_manual_direction14615(checked,current)
    local a,_,x,y=M.preflight(checked,nil)
    local b,_,nx,ny=M.preflight(current,nil)
    if not a or not b then return false end
    return x*nx+y*ny>0 and math.abs(x*ny-y*nx)<=0.12*math.sqrt((x*x+y*y)*(nx*nx+ny*ny))
end

function M.prepare_if_neutral(cache, lookup, index, direction, network_types)
    local s = slots(cache, lookup, index)
    if not s then return false, "native-axes-unavailable" end
    local physical = 0
    for i=1,4 do
        local v=number(s[i][index])
        if not v then return false,"native-axes-unavailable" end
        physical=physical+v
    end
    -- No forced WASD override. Physical player's movement always wins, and
    -- exactly one module owns this write in a frame (Pet fallback only when
    -- SmartDefense/Core is disabled).
    if physical > 0 then return false, "manual-direction" end
    local x = direction and tonumber(direction.x)
    local y = direction and tonumber(direction.y)
    if not x or not y or x ~= x or y ~= y
        or math.abs(x) > 1.0 or math.abs(y) > 1.0 then
        return false, "invalid-direction"
    end
    local magnitude = math.sqrt(x*x + y*y)
    if magnitude < 0.25 then return false, "zero-direction" end
    x, y = x / math.max(1, magnitude), y / math.max(1, magnitude)
    -- Native Dodge.check vetoes *all* forward movement unless the input
    -- service exposes diagonal_forward_dodge or always_dodge. Neither can be
    -- assumed for a synthetic emergency edge. Pure lateral/back is portable.
    -- The old HOTFIX138 condition mistakenly admitted forward diagonals.
    if y > 0 then
        return false, "native-forward-dodge-veto"
    end
    local values = { y > 0 and y or 0, y < 0 and -y or 0,
        x < 0 and -x or 0, x > 0 and x or 0 }
    if network_types ~= nil then
        -- HumanInputHandler already performed native pack_unpack before the
        -- post-hook. Re-quantize any changed FLOAT input exactly as its own
        -- fixed-frame parser does, so network serialization stays compatible.
        local network = rawget(_G, "Network")
        if type(network_types) ~= "table" or not network
            or type(network.pack_unpack) ~= "function" then
            return false, "native-pack-unavailable"
        end
        for i = 1, 4 do
            local native_idx = network_types[names[i]]
            if not native_idx then return false, "native-pack-type-unavailable" end
            local ok, packed = pcall(network.pack_unpack, native_idx, values[i])
            if not ok or type(packed) ~= "number" or packed ~= packed
                or packed == math.huge or packed == -math.huge
                or packed < 0 or packed > 1 then
                return false, "native-pack-failed"
            end
            values[i] = packed
        end
    end
    local actual_x,actual_y=values[4]-values[3],values[1]-values[2]
    if actual_y>0 or math.sqrt(actual_x*actual_x+actual_y*actual_y)<.25 then
        return false,'native-packed-direction-veto'
    end
    return {rows=s,values=values,direction={x=actual_x,y=actual_y}},'native-axes-prepared'
end

-- Only the existing owner commits this local plan. Re-read all four actual
-- cache slots before any write, even if they were neutral at planning time.
function M.commit_prepared(cache,lookup,index,prepared)
    local s=slots(cache,lookup,index)
    if not s or type(prepared)~='table' then return false,'native-axes-unavailable' end
    for i=1,4 do
        if s[i]~=prepared.rows[i] or number(s[i][index])~=0 then return false,'manual-direction-or-cache-changed' end
    end
    for i=1,4 do s[i][index]=prepared.values[i] end
    return true,'native-axes-written'
end

-- Existing Pet fallback API remains compatible; Core stages the same plan
-- alongside its own qualified dodge edge rather than moving while waiting.
function M.apply_if_neutral(cache,lookup,index,direction,network_types)
    local prepared,why=M.prepare_if_neutral(cache,lookup,index,direction,network_types)
    if not prepared then return false,why end
    return M.commit_prepared(cache,lookup,index,prepared)
end
-- R15 (user command): held sprint/movement must not block a needed dodge, and movement
-- into an active disabler is blocked briefly. Only the existing Core fixed-frame owner
-- calls this, for one frame at a time; physical input returns on the next frame.
function M.write_force_r15(cache, lookup, index, x, y, network_types)
    local s = slots(cache, lookup, index)
    if not s then return false, "native-axes-unavailable" end
    x, y = tonumber(x), tonumber(y)
    if not x or not y or x ~= x or y ~= y or math.abs(x) > 1.5 or math.abs(y) > 1.5 then
        return false, "invalid-direction"
    end
    local magnitude = math.sqrt(x*x + y*y)
    if magnitude > 1 then x, y = x / magnitude, y / magnitude end
    local values = { y > 0 and y or 0, y < 0 and -y or 0,
        x < 0 and -x or 0, x > 0 and x or 0 }
    if network_types ~= nil then
        local network = rawget(_G, "Network")
        if type(network_types) ~= "table" or not network
            or type(network.pack_unpack) ~= "function" then
            return false, "native-pack-unavailable"
        end
        for i = 1, 4 do
            local native_idx = network_types[names[i]]
            if not native_idx then return false, "native-pack-type-unavailable" end
            local ok, packed = pcall(network.pack_unpack, native_idx, values[i])
            if not ok or type(packed) ~= "number" or packed ~= packed
                or packed == math.huge or packed == -math.huge
                or packed < 0 or packed > 1 then
                return false, "native-pack-failed"
            end
            values[i] = packed
        end
    end
    for i = 1, 4 do s[i][index] = values[i] end
    return true, "native-axes-forced", values[4] - values[3], values[1] - values[2]
end
return M
