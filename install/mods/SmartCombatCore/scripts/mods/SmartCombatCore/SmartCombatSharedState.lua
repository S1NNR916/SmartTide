-- Shared, transient combat facts. No persistence, input injection or native hooks.
-- Only SmartCombatCore owns this store. References never survive scene reset.
local M={}
local allowed={combat=true,threats=true,target=true,action=true,abilities=true,
    companion=true,support=true,aim=true,melee=true,outcomes=true,performance=true}
local owners={SmartCombatCore=true,SmartDefense=true,SmartMelee=true,
    SmartAbilities=true,SmartAiming=true,SmartSupport=true,SmartPetCommander=true}
local function finite(n)
    n=tonumber(n)
    return n and n==n and n~=math.huge and n~=-math.huge and n or nil
end
local function copy_facts(value)
    if type(value)~='table' then return nil end
    local result, count={},0
    for k,v in pairs(value) do
        if type(k)=='string' and #k<=56 and count<32 then
            local kind=type(v)
            if kind=='string' then result[k]=v:sub(1,160);count=count+1
            elseif kind=='boolean' then result[k]=v;count=count+1
            elseif kind=='number' then
                local n=finite(v);if n then result[k]=n;count=count+1 end
            end
        end
    end
    return result
end
function M.new(now)
    assert(type(now)=='function','time provider required')
    local data,epoch,count={},1,0
    local api={}
    function api:publish(topic,owner,facts,t,ttl)
        if not allowed[topic] or not owners[owner] then return false,'unknown topic or owner' end
        t=finite(t) or finite(now());ttl=finite(ttl) or 0.3
        if not t or ttl<=0 then return false,'invalid clock' end
        ttl=math.max(.02,math.min(5,ttl))
        local previous=data[topic]
        if previous and t<previous.updated_at then return false,'stale publication' end
        local fields=copy_facts(facts)
        if not fields then return false,'invalid facts' end
        count=count+1
        data[topic]={facts=fields,owner=owner,updated_at=t,valid_until=t+ttl,
            epoch=epoch,sequence=count}
        return true
    end
    function api:read(topic,t)
        local record=data[topic]
        if not record then return nil end
        t=finite(t) or finite(now())
        if not t or t<record.updated_at or t>record.valid_until then return nil end
        -- Publication already validated and bounded this private scalar table.
        -- Preserve caller isolation without repeating classification on reads.
        local facts={}
        for k,v in pairs(record.facts) do facts[k]=v end
        return {facts=facts,owner=record.owner,
            age=math.max(0,t-record.updated_at),epoch=record.epoch,
            sequence=record.sequence,valid_until=record.valid_until}
    end
    function api:reset()
        data={};epoch=epoch+1
    end
    function api:summary()
        local n=0;for _ in pairs(data) do n=n+1 end
        return {epoch=epoch,updates=count,topics=n}
    end
    return api
end
return M
