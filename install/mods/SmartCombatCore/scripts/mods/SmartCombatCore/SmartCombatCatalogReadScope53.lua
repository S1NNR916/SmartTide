-- Finite read-only catalogue transaction. Native backend already deduplicates
-- identical concurrent title_request paths; this also reuses completed reads
-- within ONE authorized catalogue discovery, not across mutations or scans.
local M={}
local allowed={crafting={get_item_crafting_metadata=true,trait_sticker_book=true},mastery={get_mastery_by_pattern=true}}
local completed_limit=8
function M.new(Promise,services,current,read,masteries,admit)
    local rows,closed={},false
    local completed={}
    local counts={native=0,hits=0,seeded=0,failed=0}
    local seed={}
    for _,m in pairs(type(masteries)=='table' and masteries or {}) do
        if type(m)=='table' and type(m.mastery_id)=='string' then
            local key=m.mastery_id
            if seed[key]~=nil and seed[key]~=m then seed[key]=false
            else seed[key]=m end
        end
    end
    masteries=nil
    local api={}
    local function valid() return not closed and current() end
    function api:close() closed=true;rows={};seed={};completed={} end
    function api:summary() return counts end
    function api:request(service,method,key)
        if not valid() then return Promise.rejected('catalog_scope_invalid') end
        if not (allowed[service] and allowed[service][method]) or type(key)~='string' or key=='' then
            return Promise.rejected('catalog_scope_method_not_allowed')
        end
        if service=='mastery' then
            local m=seed[key]
            if type(m)=='table' and m.mastery_id==key then
                counts.seeded=counts.seeded+1;return Promise.resolved(m)
            end
        end
        local scope=rows[service];if not scope then scope={};rows[service]=scope end
        local group=scope[method];if not group then group={};scope[method]=group end
        local row=group[key]
        if row then counts.hits=counts.hits+1
        else
            if admit and not admit() then return Promise.rejected('catalog_optional_pressure57') end
            row={};group[key]=row;counts.native=counts.native+1
            local ok,p=pcall(read,services,service,method,key)
            if not ok or not p or type(p.next)~='function' then
                group[key]=nil;counts.failed=counts.failed+1
                return Promise.rejected('catalog_native_read_failed')
            end
            local chain=p:next(function(value)
                if not valid() then return Promise.rejected('catalog_scope_changed') end
                if type(value)~='table' then return Promise.rejected('catalog_native_data_unknown') end
                row.promise=nil
                if method=='get_item_crafting_metadata' then
                    -- The batch groups exact item identities before requesting.
                    -- Pending callers still share the response through this chain.
                    group[key]=nil
                else
                    row.value=value
                    completed[#completed+1]={group=group,key=key,row=row}
                    if #completed>completed_limit then
                        local old=table.remove(completed,1)
                        if old.group[old.key]==old.row then old.group[old.key]=nil end
                    end
                end
                return value
            end):catch(function(err)
                if group[key]==row then group[key]=nil end
                counts.failed=counts.failed+1
                return Promise.rejected(err)
            end)
            if row.value==nil then row.promise=chain end
        end
        -- Keep the resolved value, not the entire completed producer chain.
        local producer=row.value~=nil and Promise.resolved(row.value) or row.promise
        return producer:next(function(value)
            if not valid() then return Promise.rejected('catalog_scope_changed') end
            return value
        end)
    end
    return api
end
return M
