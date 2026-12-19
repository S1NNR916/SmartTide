-- Fixed-cost budget; never throttles native input, emergency defense or manual action.
local M={}
local function finite(v)
    v=tonumber(v)
    return v and v==v and v~=math.huge and v~=-math.huge and v or nil
end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
-- L1219: os.clock has 1 ms resolution in the game (every logged scope
-- total/max is a whole millisecond), so sub-ms deadlines of this 3 ms budget
-- were falsely expired. Prefer the sub-ms monotonic Application clock (the
-- source SmartGraphics WALL48 already reads); one source per budget instance.
local function precise_clock_l1219()
    local app=rawget(_G,'Application')
    local f=app and app.time_since_launch
    if type(f)~='function' then return nil end
    local ok,v=pcall(f)
    if not ok or not finite(v) then return nil end
    return f
end
function M.new(cpu,identity21)
    cpu=cpu or precise_clock_l1219() or (os and os.clock)
    local frame_spent,core_spent,frame_serial,owner_stats=0,0,0,{}
    local active,frame_ready,frame_identity21=nil,false,nil
    local last_tick_main21,last_timer42,last_clock42=nil,nil,nil
    local blocked_frame42=false
    local reason_counts42,melee_reasons42={},{}
    local last_pressure_frame42=nil
    local reasons42={BUDGET_PROVIDER_UNAVAILABLE=true,FRAME_NOT_READY=true,INVALID_CLOCK=true,
        FRAME_IDENTITY_MISMATCH=true,OWNER_NOT_REGISTERED=true,PARENT_SCOPE_INVALID=true,
        SHARED_ALLOWANCE_EXHAUSTED=true,CORE_SUBCAP_EXHAUSTED=true,DEADLINE_EXPIRED=true,
        CONTEXT_RETIRED=true,NATIVE_ROOT_UNAVAILABLE=true,NATIVE_REJECTED=true,
        OPTIONAL_EVALUATION_DEFERRED=true,IDENTITY_READ_ERROR=true}
    local function note42(owner,reason)
        reason=reasons42[reason] and reason or 'OPTIONAL_EVALUATION_DEFERRED'
        reason_counts42[reason]=(reason_counts42[reason] or 0)+1
        if owner=='SmartMelee' then melee_reasons42[reason]=(melee_reasons42[reason] or 0)+1 end
        return reason
    end
    local function copy42(t)
        local out={};for k,v in pairs(t) do out[k]=v end;return out
    end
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
            if stop and stop() then self:finish_optional(token);break end
            table.remove(jobs,1);job_keys[job.id]=nil
            running_job52=job
            local ok,again=pcall(job.fn,stop)
            running_job52=nil
            local valid=self:finish_optional(token);done=done+1
            if gen~=queue_generation or valid==false then break end
            if not ok then state.optional_errors51=(state.optional_errors51 or 0)+1
            elseif again==true and not job.cancelled then self:submit_optional51(job.owner,job.key,job.fn) end
        end
        draining=false
        return done
    end
    local function read_identity21(scope)
        if not identity21 then return nil end
        local ok,value,reason=pcall(identity21,scope)
        if not ok then return nil,'IDENTITY_READ_ERROR' end
        if type(value)~='table' then return nil,reason or 'FRAME_NOT_READY' end
        return value,reason
    end
    local function same_frame21(a,b)
        return a and b and a.timer42==b.timer42 and a.main==b.main and a.clock==b.clock and a.simulation==b.simulation
            and a.mission==b.mission and a.extension==b.extension and a.epoch==b.epoch
    end
    local function same_scope21(a,b)
        if not same_frame21(a,b) then return false end
        if not a.owner then return true end -- passive Core-only scope
        return a.owner==b.owner and a.unit==b.unit and a.registered==b.registered and a.world==b.world
            and a.weapon==b.weapon and a.equipment==b.equipment and a.template==b.template and a.slot==b.slot
            and a.action==b.action and a.action_start==b.action_start and a.action_context==b.action_context
            and a.fixed==b.fixed
    end
    local function elapsed(start,now) return math.max(0,now-start) end
    local function retire_scopes21()
        local token=active
        -- A retired scope has still consumed CPU. Charge its root exactly
        -- once before dropping it, including an independently nested Core cap.
        if token then
            local now=type(cpu)=='function' and finite(cpu()) or nil
            local root,core_root=token.root,token.core_root
            if root then
                if now and now>=root.start then frame_spent=frame_spent+elapsed(root.start,now)
                else frame_spent=math.max(frame_spent,.003);blocked_frame42=true end
            end
            if core_root then
                if now and now>=core_root.start then core_spent=core_spent+elapsed(core_root.start,now)
                else core_spent=math.max(core_spent,.001);blocked_frame42=true end
            end
        end
        while token do
            local parent=token.parent
            token.closed=true;token.identity21=nil;token.parent=nil
            token.root=nil;token.core_root=nil
            token=parent
        end
        active=nil
    end
    function api:retire_frame20()
        retire_scopes21()
        frame_ready=false;frame_identity21=nil;frame_serial=frame_serial+1
    end
    -- One ledger per real native main clock sample. Core.update and the
    -- synchronous native input caller use the SAME ledger. A context-only
    -- retirement can bind a fresh witness but can never refill that sample.
    local function bind_frame42(identity,now,dt)
        now,dt=finite(now),finite(dt)
        if not now or now<0 or not dt or dt<0 then return false,'INVALID_CLOCK' end
        if identity21 and (not identity or identity.main~=now) then return false,'FRAME_IDENTITY_MISMATCH' end
        local timer=identity and identity.timer42
        local clock=identity and identity.clock
        local advanced=last_tick_main21==nil or timer~=last_timer42 or now~=last_tick_main21
        if advanced then
            if active then
                -- An open synchronous scope cannot move into another main sample.
                api:retire_frame20();return false,'FRAME_IDENTITY_MISMATCH'
            end
            if last_tick_main21 and timer==last_timer42 and now<last_tick_main21 and clock==last_clock42 then
                api:retire_frame20();return false,'INVALID_CLOCK'
            end
            last_tick_main21,last_timer42,last_clock42=now,timer,clock
            frame_spent=0;core_spent=0;blocked_frame42=false
            frame_serial=frame_serial+1;frame_ready=true;frame_identity21=identity
            state.frames=state.frames+1
            if dt>0.037 then state.long_frames=state.long_frames+1 end
            return true
        end
        if blocked_frame42 then return false,'PARENT_SCOPE_INVALID' end
        if not frame_ready or (identity21 and not same_frame21(frame_identity21,identity)) then
            local had_active=active~=nil
            api:retire_frame20()
            if had_active then return false,'CONTEXT_RETIRED' end
            frame_ready=true;frame_identity21=identity;last_clock42=clock
            state.context_rebind42=(state.context_rebind42 or 0)+1
        end
        return true
    end
    function api:tick(now,dt,enemy_count)
        local identity,why=read_identity21(false)
        if identity21 and not identity then self:retire_frame20();note42('Core.Update',why);return end
        local valid,reason=bind_frame42(identity,now,dt)
        if not valid then self:retire_frame20();note42('Core.Update',reason);return end
        if last_pressure_frame42==last_tick_main21 then return end
        last_pressure_frame42=last_tick_main21
        now,dt=finite(now),finite(dt)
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
    -- One cooperative family allowance per native main sample. The historical Core
    -- optional work cap is a sub-cap of the SAME 3 ms, not an extra allowance.
    -- Nested scopes inherit the active root deadline and are charged once.
    local function stopped() return true end
    local function remaining(now,family,parent)
        local root=parent and parent.root
        local total=math.max(0,.003-frame_spent-(root and elapsed(root.start,now) or 0))
        if total<=0 then return 0,'SHARED_ALLOWANCE_EXHAUSTED' end
        if not family then
            local core_root=parent and parent.core_root
            local core_left=math.max(0,.001-core_spent-(core_root and elapsed(core_root.start,now) or 0))
            if core_left<=0 then return 0,'CORE_SUBCAP_EXHAUSTED' end
            total=math.min(total,core_left)
        end
        if parent then
            local left=math.max(0,parent.deadline-now)
            if left<=0 then return 0,'DEADLINE_EXPIRED' end
            total=math.min(total,left)
        end
        return total
    end
    function api:begin_optional(owner,seconds,scope)
        local function deny(reason)
            local why=note42(owner,reason)
            return function() return true,why end,nil,why
        end
        if type(cpu)~='function' then return deny('INVALID_CLOCK') end
        local start=finite(cpu());if not start then return deny('INVALID_CLOCK') end
        local old_parent=active
        -- First read only the native main/frame witness. Do not query the
        -- full native weapon/registration context for an exhausted allowance.
        local identity,why=read_identity21(false)
        if old_parent and (old_parent.closed or active~=old_parent) then return deny('CONTEXT_RETIRED') end
        if identity21 and not identity then self:retire_frame20();return deny(why) end
        if identity and identity.main_dt42~=nil then
            local valid,reason=bind_frame42(identity,identity.main,identity.main_dt42)
            if not valid then return deny(reason) end
        elseif not frame_ready then return deny('FRAME_NOT_READY') end
        if not frame_ready then return deny('FRAME_NOT_READY') end
        if identity21 and not same_frame21(frame_identity21,identity) then
            self:retire_frame20();return deny('FRAME_IDENTITY_MISMATCH')
        end
        local parent=active
        if parent and (parent.closed or parent.frame~=frame_serial or start<parent.start) then
            blocked_frame42=true;self:retire_frame20();return deny('PARENT_SCOPE_INVALID')
        end
        local family=scope=='family'
        local now=finite(cpu())
        if not now or now<start then blocked_frame42=true;self:retire_frame20();return deny('INVALID_CLOCK') end
        local allowance,limit_reason=remaining(start,family,parent)
        local requested=finite(seconds) or .0005
        local cap=math.max(0,math.min(requested,allowance))
        local function deny_after_read(reason)
            if not parent then frame_spent=frame_spent+elapsed(start,now) end
            if not family and not (parent and parent.core_root) then core_spent=core_spent+elapsed(start,now) end
            return deny(reason)
        end
        if cap<=0 then return deny_after_read(limit_reason or 'DEADLINE_EXPIRED') end
        if now>=start+cap then return deny_after_read('DEADLINE_EXPIRED') end
        local scoped,scope_reason=read_identity21(true)
        if parent and (parent.closed or active~=parent) then return deny('CONTEXT_RETIRED') end
        now=finite(cpu())
        if not now or now<start then blocked_frame42=true;self:retire_frame20();return deny('INVALID_CLOCK') end
        if identity21 then
            if not scoped then self:retire_frame20();return deny_after_read(scope_reason) end
            -- Never move a partly evaluated request into a different native
            -- main sample. Same-main generation change may rebind, not refill.
            if scoped.main~=identity.main or scoped.timer42~=identity.timer42 then
                self:retire_frame20();return deny_after_read('FRAME_IDENTITY_MISMATCH')
            end
            if not same_frame21(frame_identity21,scoped) then
                if parent then self:retire_frame20();return deny('CONTEXT_RETIRED') end
                if scoped.main_dt42==nil then self:retire_frame20();return deny_after_read('FRAME_IDENTITY_MISMATCH') end
                local valid,reason=bind_frame42(scoped,scoped.main,scoped.main_dt42)
                if not valid then return deny_after_read(reason) end
            end
            if parent and parent.identity21 and not same_scope21(parent.identity21,scoped) then
                self:retire_frame20();return deny('CONTEXT_RETIRED')
            end
            if family and not scoped.owner then
                return deny_after_read(scope_reason or 'OWNER_NOT_REGISTERED')
            end
        end
        identity=scoped
        if now>=start+cap then return deny_after_read('DEADLINE_EXPIRED') end
        local token={owner=owner,start=start,deadline=start+cap,frame=frame_serial,closed=false,parent=parent,identity21=identity}
        token.root=parent and parent.root or token
        token.core_root=parent and parent.core_root or (not family and token or nil)
        active=token
        return function()
            if token.stop_reason42 then return true,token.stop_reason42 end
            local current=finite(cpu())
            local reason
            if token.closed or token.frame~=frame_serial then reason='CONTEXT_RETIRED'
            elseif not current or current<start then reason='INVALID_CLOCK'
            elseif current>=token.deadline then reason='DEADLINE_EXPIRED' end
            if reason then
                if token.stop_reason42~=reason then
                    token.stop_reason42=note42(owner,reason)
                    state.optional_deferred49=(state.optional_deferred49 or 0)+1
                end
                return true,reason
            end
            return false
        end,token
    end
    function api:finish_optional(token)
        if not token then return nil end
        if token.closed then return false,false,token.stop_reason42 or 'CONTEXT_RETIRED' end
        local function retire(reason,block)
            note42(token.owner,reason)
            if block then blocked_frame42=true end
            self:retire_frame20()
            return false,false,reason
        end
        if token.frame~=frame_serial or active~=token then
            return retire('PARENT_SCOPE_INVALID',true)
        end
        if token.stop_reason42=='INVALID_CLOCK' or token.stop_reason42=='CONTEXT_RETIRED' then
            return retire(token.stop_reason42,true)
        end
        local identity=token.identity21
        local current,why=read_identity21(true)
        if token.closed or token.frame~=frame_serial then return false,false,'CONTEXT_RETIRED' end
        if identity21 and not same_scope21(identity,current) then
            return retire(why or 'CONTEXT_RETIRED')
        end
        local now=finite(cpu())
        if not now or now<token.start then return retire('INVALID_CLOCK',true) end
        token.closed=true;token.identity21=nil
        active=token.parent;token.parent=nil
        local duration=elapsed(token.start,now)
        if token.root==token then frame_spent=frame_spent+duration end
        if token.core_root==token then core_spent=core_spent+duration end
        local row=owner_stats[token.owner] or {calls=0,total_s=0,max_s=0,nested=0}
        row.calls=row.calls+1
        if token.root==token then row.total_s=row.total_s+duration;row.max_s=math.max(row.max_s,duration)
        else row.nested=row.nested+1 end
        owner_stats[token.owner]=row
        token.root=nil;token.core_root=nil
        local expired=now>=token.deadline
        if expired and not token.stop_reason42 then note42(token.owner,'DEADLINE_EXPIRED') end
        return true,expired,expired and 'DEADLINE_EXPIRED' or nil
    end
    function api:optional_summary()
        local out={frame_spent_s=frame_spent,core_spent_s=core_spent,frame_serial=frame_serial,owners={},pending51=#jobs,
            reasons42=copy42(reason_counts42),melee_reasons42=copy42(melee_reasons42)}
        for k,v in pairs(owner_stats) do out.owners[k]={calls=v.calls,total_s=v.total_s,max_s=v.max_s,nested=v.nested} end
        return out
    end
    function api:clear_diagnostics42()
        reason_counts42={};melee_reasons42={}
    end
    function api:optional_deadline(seconds)
        -- No legacy caller can borrow an unmetered deadline. Current callers
        -- use begin/finish; this compatibility path fails closed for optional work.
        return stopped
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
    function api:summary()
        local out={}
        for k,v in pairs(state) do out[k]=v end
        return out
    end
    function api:reset()
        state.tier='normal';state.pressure=0;state.last_t=-100
        -- Reset of mission/intent/clock state is not a native main update.
        -- Retain the current charged ledger until the native clock advances.
        self:retire_frame20();jobs={};job_keys={};queue_generation=queue_generation+1
    end
    return api
end
return M
