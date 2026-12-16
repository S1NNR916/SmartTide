-- Bounded observation bus. Dispatch is intentionally deferred, never on the
-- critical input path; emergency decisions query the live Core synchronously.
local M={}
local owners={SmartCombatCore=true,SmartDefense=true,SmartMelee=true,SmartAiming=true,
    SmartAbilities=true,SmartSupport=true,SmartPetCommander=true,InformationOverload=true,
    BetterInventory=true,SmartOverloads=true,SmartRecoil=true,SmartGore=true,AutoLoot=true,
    SmartWeaponReports=true,SmartPuzzleSolver=true,SmartMortis=true,PenanceAdvisor=true,SmartGraphics=true}
local function facts_copy(x)
    local y={}
    if type(x)=='table' then
        local n=0
        for k,v in pairs(x) do
            if n>=20 then break end
            if type(k)=='string' and #k<50 and (type(v)=='boolean' or
                type(v)=='string' or (type(v)=='number' and v==v and v<math.huge and v>-math.huge)) then
                y[k]=type(v)=='string' and v:sub(1,128) or v;n=n+1
            end
        end
    end
    return y
end
-- facts_copy already normalizes the private, bounded scalar payload at enqueue.
-- Each receiver still owns its mutable copy; no repeated type/length filtering.
local function delivery_copy(facts)
    local out={}
    for k,v in pairs(facts) do out[k]=v end
    return out
end
function M.new()
    local listeners,queue,synchronous={},{},{}
    local first,last,size=1,0,0
    local draining=false
    local generation=0
    local stats={enqueued=0,dispatched=0,dropped=0,errors=0,no_listeners=0,duplicate_subscription=0,unsubscribed=0,skipped=0,deadline_errors=0,
        sync_events=0,sync_callbacks=0,sync_errors=0}
    local api={}
    -- Native report phases use immediate dispatch. Rebinding an owner replaces
    -- its callback, so a reload cannot accumulate duplicate subscriptions.
    function api:subscribe_sync(owner,topic,callback)
        if not owners[owner] or type(topic)~='string' or (callback~=nil and type(callback)~='function') then
            return false
        end
        local prior=synchronous[topic]
        if prior then
            local found=false
            for i=1,#prior do
                local sub=prior[i]
                if sub.owner==owner then
                    if sub.callback==callback then return true end
                    found=true;break
                end
            end
            if not found and callback==nil then return true end
        elseif callback==nil then return true end
        local list={}
        for _,sub in ipairs(prior or {}) do
            if sub.owner==owner then
                if callback then list[#list+1]={owner=owner,callback=callback} end
                callback=nil
            else
                list[#list+1]=sub
            end
        end
        if callback then list[#list+1]={owner=owner,callback=callback} end
        synchronous[topic]=#list>0 and list or nil
        return true
    end
    function api:has_sync(topic)
        return synchronous[topic]~=nil
    end
    function api:emit_sync(topic,project,...)
        local list=synchronous[topic]
        if not list then return end
        stats.sync_events=stats.sync_events+1
        local view=project(...)
        for i=1,#list do
            local ok=pcall(list[i].callback,view)
            if not ok then
                stats.errors=stats.errors+1
                stats.sync_errors=stats.sync_errors+1
            end
        end
        stats.sync_callbacks=stats.sync_callbacks+#list
    end
    function api:subscribe(owner,topic,callback)
        if not owners[owner] or type(topic)~='string' or #topic>48
            or type(callback)~='function' then return false end
        local prior=listeners[topic] or {}
        for _,sub in ipairs(prior) do
            if sub.owner==owner and sub.callback==callback then
                stats.duplicate_subscription=stats.duplicate_subscription+1;return true
            end
        end
        if #prior>=8 then return false end
        local list={};for i,sub in ipairs(prior) do list[i]=sub end
        list[#list+1]={owner=owner,callback=callback,active=true};listeners[topic]=list
        return true
    end
    function api:unsubscribe(owner,topic,callback)
        if not owners[owner] or type(topic)~='string' then return false end
        local prior=listeners[topic];if not prior then return false end
        local list,removed={},false
        for _,sub in ipairs(prior) do
            if sub.owner==owner and (callback==nil or sub.callback==callback) then
                sub.active=false;removed=true;stats.unsubscribed=stats.unsubscribed+1
            else list[#list+1]=sub end
        end
        listeners[topic]=#list>0 and list or nil
        return removed
    end
    function api:emit(owner,topic,facts)
        if not owners[owner] or type(topic)~='string' or #topic>48 then return false end
        if not listeners[topic] or #listeners[topic]==0 then
            stats.no_listeners=stats.no_listeners+1;return true
        end
        if size>=96 then stats.dropped=stats.dropped+1;return false end
        last=last%96+1;size=size+1
        queue[last]={owner=owner,topic=topic,facts=facts_copy(facts),next_listener=1,subscriptions=listeners[topic],listener_count=#listeners[topic]}
        stats.enqueued=stats.enqueued+1
        return true
    end
    local function exhausted_now(deadline)
        if not deadline then return false end
        local ok,stop=pcall(deadline)
        if not ok then stats.deadline_errors=stats.deadline_errors+1;return true end
        return not not stop
    end
    function api:drain(max_events,deadline)
        max_events=math.max(0,math.min(16,math.floor(tonumber(max_events) or 8)))
        if draining or size==0 or not (max_events>0) then return 0 end
        draining=true
        local handled=0
        local epoch=generation
        while handled<max_events and size>0 and epoch==generation do
            if exhausted_now(deadline) then break end
            local event=queue[first]
            local subs=event.subscriptions
            local exhausted=false
            while event.next_listener<=event.listener_count do
                local sub=subs[event.next_listener]
                event.next_listener=event.next_listener+1
                if sub.active then
                    local ok=pcall(sub.callback,event.owner,event.topic,delivery_copy(event.facts))
                    if not ok then stats.errors=stats.errors+1 end
                else stats.skipped=stats.skipped+1 end
                if epoch~=generation then break end
                if event.next_listener<=event.listener_count and exhausted_now(deadline) then
                    exhausted=true;break
                end
            end
            if epoch~=generation or exhausted then break end
            queue[first]=nil;first=first%96+1;size=size-1
            handled=handled+1;stats.dispatched=stats.dispatched+1
        end
        draining=false
        return handled
    end
    function api:reset() queue={};first=1;last=0;size=0;generation=generation+1 end
    function api:pending51() return size end
    function api:summary()
        return {pending=size,enqueued=stats.enqueued,dispatched=stats.dispatched,
            dropped=stats.dropped,errors=stats.errors,no_listeners=stats.no_listeners,duplicate_subscription=stats.duplicate_subscription,unsubscribed=stats.unsubscribed,skipped=stats.skipped,deadline_errors=stats.deadline_errors,
            sync_events=stats.sync_events,sync_callbacks=stats.sync_callbacks,sync_errors=stats.sync_errors}
    end
    return api
end
return M
