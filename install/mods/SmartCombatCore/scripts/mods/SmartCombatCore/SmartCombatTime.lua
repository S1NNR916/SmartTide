-- NEXT21: explicit clock domains for Smart Family. No hooks and no offsets.
-- ActionHandler/component starts are FIXED timestamps. AI scratchpad timers
-- use GAMEPLAY. Input leases/observations use MAIN. CPU is profiling only.
local M = { VERSION = 'NEXT21.1' }
local domains = {main=true,gameplay=true,fixed=true,cpu=true}
local function finite(v)
    return type(v)=='number' and v==v and v>=0 and v<math.huge
end
M.finite = finite
-- R18: one budget/profiling clock for the whole Smart Family. os.clock has
-- 1 ms resolution in the game (L1219); Application.time_since_launch is the
-- same engine wall clock at sub-ms resolution. Gameplay timings stay on the
-- main/gameplay/fixed domains; this is only for CPU budget checks.
local precise_cpu
function M.cpu_clock()
    if precise_cpu==nil then
        local app=rawget(_G,'Application')
        local f=app and app.time_since_launch
        local ok,v=false,nil
        if type(f)=='function' then ok,v=pcall(f) end
        precise_cpu=(ok and finite(v)) and f or (os and os.clock) or false
    end
    return precise_cpu or nil
end
local function read_native(domain)
    if domain=='cpu' then local c=M.cpu_clock();return c and c() or nil end
    local managers=rawget(_G,'Managers')
    if domain=='fixed' then
        local ext=managers and managers.state and managers.state.extension
        if ext and type(ext.latest_fixed_t)=='function' then return ext:latest_fixed_t() end
        return nil
    end
    local tm=managers and managers.time
    if tm and type(tm.time)=='function' then return tm:time(domain) end
end
function M.new(options)
    options=options or {}
    local readers=options.readers or {}
    local last={}
    local epoch,simulation_epoch=1,1
    local in_reset=false
    local api={VERSION=M.VERSION,last_reset_reason='initial',resets=0,fixed_rewinds=0,cpu_clock=M.cpu_clock}
    function api:generation() return epoch end
    function api:simulation_generation() return simulation_epoch end
    function api:reset(reason)
        if in_reset then return epoch end
        epoch=epoch+1;simulation_epoch=simulation_epoch+1;last={}
        self.resets=self.resets+1
        self.last_reset_reason=reason or 'explicit-reset'
        in_reset=true
        if type(options.on_reset)=='function' then
            local ok,err=pcall(options.on_reset,self.last_reset_reason,epoch)
            if not ok then self.last_reset_error=tostring(err) end
        end
        in_reset=false
        return epoch
    end
    function api:now(domain)
        if not domains[domain] then return nil,'unknown-domain' end
        local reader=readers[domain]
        local ok,value
        if reader then ok,value=pcall(reader) else ok,value=pcall(read_native,domain) end
        if not ok or not finite(value) then
            if last[domain] and (domain=='main' or domain=='gameplay') then
                self:reset(domain..'-unavailable')
            end
            return nil,'clock-unavailable'
        end
        local prior=last[domain]
        if prior then
            if domain=='fixed' and value<prior-0.000001 then
                -- A native resimulation is not a mission transition. Main
                -- leases stay on main; fixed stamped observations are invalid.
                simulation_epoch=simulation_epoch+1
                self.fixed_rewinds=self.fixed_rewinds+1
            elseif domain~='fixed' and domain~='cpu' then
                if value<prior-0.000001 then self:reset(domain..'-rollback')
                elseif value-prior>(options.max_control_step or 10) then
                    self:reset(domain..'-discontinuity')
                end
            end
        end
        last[domain]=value
        return value,domain
    end
    function api:poll()
        local main=self:now('main')
        self:now('gameplay')
        return main
    end
    function api:stamp(domain,value,generation)
        if not domains[domain] then return nil,'unknown-domain' end
        if value==nil then value=self:now(domain) end
        if not finite(value) then return nil,'invalid-timestamp' end
        if generation~=nil and generation~=epoch then return nil,'stale-generation' end
        return {domain=domain,value=value,generation=epoch,
            simulation_generation=domain=='fixed' and simulation_epoch or nil}
    end
    function api:domain(stamp)
        return type(stamp)=='table' and domains[stamp.domain] and stamp.domain or nil
    end
    function api:delta(newer,older)
        local domain=self:domain(newer)
        if not domain or domain~=self:domain(older) then return nil,'domain-mismatch' end
        if newer.generation~=epoch or older.generation~=epoch then return nil,'stale-generation' end
        if domain=='fixed' and (newer.simulation_generation~=simulation_epoch
            or older.simulation_generation~=simulation_epoch) then return nil,'stale-simulation' end
        return self:elapsed(domain,older.value,newer.value,epoch)
    end
    -- Allocation-free path for fields whose owning API documents the domain.
    -- Unknown domains and an unavailable native clock never become zero age.
    function api:elapsed(domain,start_t,now_t,generation)
        if not domains[domain] then return nil,'unknown-domain' end
        if now_t==nil then now_t=self:now(domain) end
        if generation~=nil and generation~=epoch then return nil,'stale-generation' end
        if not finite(start_t) or not finite(now_t) then return nil,'invalid-timestamp' end
        if now_t<start_t then return nil,'timestamp-in-future' end
        return now_t-start_t,domain
    end
    function api:native_elapsed(ws,fixed_t)
        if type(ws)~='table' then return nil,'native-state-unavailable' end
        local domain=ws.action_time_domain
        -- A native component wrapped by _weapon_state is a verified source;
        -- a naked numeric start with no declared source remains UNKNOWN.
        if domain==nil and ws.action~=nil then domain='fixed' end
        if domain~='fixed' then return nil,'unknown-native-domain' end
        if fixed_t==nil then fixed_t=self:now('fixed') end
        if ws.action_simulation_generation~=nil
            and ws.action_simulation_generation~=simulation_epoch then return nil,'stale-simulation' end
        local start=ws.action_start_t
        if start==nil and ws.action then start=ws.action.start_t end
        return self:elapsed('fixed',start,fixed_t,ws.clock_generation)
    end
    -- A duration may be observed on main while it advances on gameplay.
    -- Freshness is a separate main-time check performed by the consumer.
    function api:record_elapsed(rec,main_now,domain_field,seen_field)
        if type(rec)~='table' then return nil,'record-unavailable' end
        local domain=rec[domain_field or 'tti_domain'] or 'main'
        local observed=rec[seen_field or 'tti_seen_t']
        if observed==nil and domain=='main' then observed=rec.last_seen_t end
        local current=domain=='main' and main_now or nil
        return self:elapsed(domain,observed,current,rec.clock_generation)
    end
    function api:fresh(stamp,max_age,now_stamp)
        if not finite(max_age) then return false,nil,'invalid-ttl' end
        if not now_stamp and self:domain(stamp) then now_stamp=self:stamp(stamp.domain) end
        local age,why=self:delta(now_stamp,stamp)
        return age~=nil and age<=max_age,age,why
    end
    return api
end
function M.install(core)
    if core.smart_time then return core.smart_time end
    core.smart_time=M.new({on_reset=function(reason)
        local context=core._smart_source_context
        if context and type(context._smart_time_invalidate_next21)=='function' then
            context._smart_time_invalidate_next21(reason)
        end
    end})
    return core.smart_time
end
return M
