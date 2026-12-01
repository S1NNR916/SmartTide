-- Fixed-cost budget; never throttles native input, emergency defense or manual action.
local M={}
local function finite(v)
    v=tonumber(v)
    return v and v==v and v~=math.huge and v~=-math.huge and v or nil
end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
function M.new(cpu)
    cpu=cpu or (os and os.clock)
    local frame_spent,frame_serial,owner_stats=0,0,{}
    local state={tier='normal', frames=0, long_frames=0, pressure=0,
        replans=0, reduced=0, aim_deferred=0, flush_skipped=0, last_t=-100}
    local api={}
    local jobs,job_keys={},{}
    local draining=false
    local running_job52=nil
    local queue_generation=0
    function api:submit_optional51(owner,key,fn)
        if type(owner)~='string' or type(key)~='string' or type(fn)~='function' then return false end
        local id=owner..'\0'..key
        if job_keys[id] or (running_job52 and running_job52.id==id and not running_job52.cancelled) then return true end
        if #jobs>=32 then state.optional_rejected51=(state.optional_rejected51 or 0)+1;return false end
        local job={id=id,owner=owner,key=key,fn=fn};jobs[#jobs+1]=job;job_keys[id]=job
        return true
    end
    function api:cancel_optional51(owner,key)
        local id=owner..'\0'..key
        if running_job52 and running_job52.id==id then running_job52.cancelled=true end
        local job=job_keys[id]
        if job then
            job_keys[id]=nil
            for i=1,#jobs do if jobs[i]==job then table.remove(jobs,i);break end end
        end
    end
    function api:drain_optional51()
        if draining then return 0 end
        draining=true
        local done=0;local gen=queue_generation
        local limit=math.min(#jobs,8)
        for i=1,limit do
            local job=jobs[1];if not job then break end
            local stop,token=self:begin_optional(job.owner,.0005)
            if stop and stop() then break end
            table.remove(jobs,1);job_keys[job.id]=nil
            running_job52=job
            local ok,again=pcall(job.fn,stop)
            running_job52=nil
            self:finish_optional(token);done=done+1
            if gen~=queue_generation then break end
            if not ok then state.optional_errors51=(state.optional_errors51 or 0)+1
            elseif again==true and not job.cancelled then self:submit_optional51(job.owner,job.key,job.fn) end
        end
        draining=false
        return done
    end
    function api:tick(now,dt,enemy_count)
        if type(now)~='number' then now=tonumber(now) end
        if type(dt)~='number' then dt=tonumber(dt) end
        if not now or now~=now or now==math.huge or now==-math.huge
            or not dt or dt~=dt or dt==math.huge or dt==-math.huge or dt<0 then return end
        frame_spent=0;frame_serial=frame_serial+1
        state.frames=state.frames+1
        if dt>0.037 then state.long_frames=state.long_frames+1 end
        if now<state.last_t then state.last_t=-100;state.pressure=0;state.tier='normal' end
        if now-state.last_t<0.22 then return end
        state.last_t=now
        local crowded=clamp(finite(enemy_count) or 0,0,100)
        local instantaneous=clamp((dt-0.022)*20,0,1)
        state.pressure=state.pressure*0.78+instantaneous*0.22
        if crowded>=18 or state.pressure>0.52 then state.tier='horde'
        elseif crowded>=9 or state.pressure>0.24 then state.tier='busy'
        else state.tier='normal' end
    end
    function api:event_limit()
        return state.tier=='horde' and 2 or state.tier=='busy' and 4 or 8
    end
    -- Only explicitly optional work is admitted here. Never throttle input.
    function api:begin_optional(owner,seconds)
        if type(cpu)~='function' then return nil,nil end
        local start=finite(cpu());if not start then return nil,nil end
        local cap=math.max(0,math.min(finite(seconds) or .0005,.001-frame_spent))
        local token={owner=owner,start=start,frame=frame_serial,closed=false}
        return function()
            local now=finite(cpu())
            if not now or now<start or now-start>=cap then
                state.optional_deferred49=(state.optional_deferred49 or 0)+1
                return true
            end
            return false
        end,token
    end
    function api:finish_optional(token)
        if not token or token.closed then return end
        token.closed=true
        local now=finite(cpu());if not now or now<token.start then return end
        local elapsed=now-token.start
        if token.frame==frame_serial then frame_spent=frame_spent+elapsed end
        local row=owner_stats[token.owner] or {calls=0,total_s=0,max_s=0}
        row.calls=row.calls+1;row.total_s=row.total_s+elapsed;row.max_s=math.max(row.max_s,elapsed)
        owner_stats[token.owner]=row
    end
    function api:optional_summary()
        local out={frame_spent_s=frame_spent,owners={},pending51=#jobs}
        for k,v in pairs(owner_stats) do out.owners[k]={calls=v.calls,total_s=v.total_s,max_s=v.max_s} end
        return out
    end
    function api:optional_deadline(seconds)
        local deadline=self:begin_optional('legacy',seconds);return deadline
    end
    function api:solver_limits()
        state.replans=state.replans+1
        if state.tier=='horde' then
            state.reduced=state.reduced+1
            return {depth=4,width=6,max_expanded=64,horizon=2.8}
        elseif state.tier=='busy' then
            state.reduced=state.reduced+1
            return {depth=5,width=7,max_expanded=92,horizon=3.2}
        end
        return {depth=5,width=8,max_expanded=125,horizon=3.5}
    end
    function api:aim_scan_interval(base, disabler)
        base=math.max(.001,finite(base) or 0.1)
        if disabler then return base end
        if state.tier=='horde' then state.aim_deferred=state.aim_deferred+1;return base*1.25 end
        if state.tier=='busy' then return base*1.12 end
        return base
    end
    function api:can_flush(in_combat,force)
        if force then return true end
        if in_combat then state.flush_skipped=state.flush_skipped+1;return false end
        return true
    end
    function api:summary()
        local out={}
        for k,v in pairs(state) do out[k]=v end
        return out
    end
    function api:reset() state.tier='normal';state.pressure=0;state.last_t=-100;frame_spent=0;frame_serial=frame_serial+1;jobs={};job_keys={};queue_generation=queue_generation+1 end
    return api
end
return M
