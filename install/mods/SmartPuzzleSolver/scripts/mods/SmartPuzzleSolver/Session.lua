-- One logical decision per native fixed frame; no state writes to the minigame.
local M={}
function M.new(A,registry,settings,quarantine)
    -- Weak object keys: detached native puzzles are not kept alive by the mod.
    -- Values do not retain the key itself. Share this table across a mod reload.
    quarantine=quarantine or setmetatable({}, {__mode="k"})
    local self={s=nil,decisions=0,presses=0,move_requests=0,acknowledged=0,completed=0}
    function self:stop(reason)
        local s=self.s
        if s then
            self.last_reason=reason
            if s.pending or s.move_pending or s.manual then
                local m=s.m;s.m=nil;s.manual=true;s.frame=nil;s.x,s.y,s.press=0,0,false
                s.recovery="SUSPENDED_AWAIT_NATIVE_READBACK"
                quarantine[m]=s
            end
            self.s=nil
        end
    end
    local function record(m)
        return self.s and self.s.m==m and self.s or quarantine[m]
    end
    -- Only an observed native stop, a subsequent actual start with a
    -- session id, and a fresh reset board can retire an old Drill fence.
    -- Merely reusing the object or seeing BEGIN never releases it.
    function self:native_stopped(m)
        if self.s and self.s.m==m then self:stop("NATIVE_STOP_OBSERVED") end
        local q=quarantine[m]
        if q then
            q.native_stopped=m:player_session_id()==nil
            q.native_reentry=nil
            q.drill_reset_stage136=nil;q.drill_reset_cursor136=nil;q.drill_reset_search136=nil
        end
    end
    function self:native_started(m)
        local q=record(m)
        if q and q.native_stopped then q.native_reentry=m:player_session_id() end
    end
    function self:drill_setup136(m)
        local q=record(m)
        if q and q.kind=="drill" and q.native_stopped and m._is_server==true then
            q.drill_reset_stage136=m:current_stage()==1
            local p=m:cursor_position()
            q.drill_reset_cursor136=A.xy(p) and p.x==0 and p.y==0 and m:selected_index()==nil
            q.drill_reset_search136=m._search_time==false
        end
    end
    function self:drill_cursor136(m,x,y,index)
        local q=record(m)
        if q and q.kind=="drill" and q.native_stopped and m._is_server==false then
            q.drill_reset_cursor136=x==0 and y==0 and index==0
        end
    end
    function self:drill_search136(m,t)
        local q=record(m)
        if q and q.kind=="drill" and q.native_stopped and m._is_server==false then q.drill_reset_search136=t==false end
    end
    local function drill_reentry136(s,m,owner,state,stage)
        if s.kind~="drill" or not s.native_stopped or s.native_reentry==nil
            or s.native_reentry~=m:player_session_id() or s.owner~=owner
            or not s.drill_reset_stage136 or not s.drill_reset_cursor136 or not s.drill_reset_search136
            or state~=settings.game_states.gameplay or stage~=1 or m:selected_index()~=nil or m._search_time~=false then return false end
        local p=m:cursor_position()
        return A.xy(p) and p.x==0 and p.y==0
    end
    function self:resume(m,owner)
        local s=self.s
        if not s or s.m~=m or s.owner~=owner or s.pending or s.move_pending or not s.manual then return false end
        s.manual=nil;s.recovery=nil;s.release=true;s.frame=nil
        return true
    end
    function self:observe_position(m,x,y,t)
        local s=self.s
        if s and s.m==m and s.kind=="balance" then registry.balance.observe(s,x,y,t) end
    end
    -- Native host on_axis_set is synchronous. Match the same puzzle, owner
    -- lane, stage and axes; remote RPC cursor readback has no action ID and
    -- cannot retire an ambiguous request by this path.
    function self:native_axis_written52(m,owner,frame,t,x,y)
        local s=self.s
        if not s or s.m~=m or s.owner~=owner or s.kind~="drill" or s.manual
            or s.frame~=frame or s.move_issue_t51~=t or not s.move_pending
            or s.move_identity_invalid or not A.finite(x) or not A.finite(y)
            or (x==0 and y==0) then return false end
        -- Reuse the solver's native direction rule and the same board identity.
        return registry.drill.observe_axis(s,m,x,y)
    end
    function self:native_axis_result51(m,t,x,y,before,after,owner)
        local s=self.s
        if not s or s.m~=m or s.owner~=owner or not s.move_pending or s.move_identity_invalid
            or m._is_server~=true or m:current_stage()~=s.move_stage
            or not A.finite(t) or not A.finite(s.move_issue_t51)
            or t<s.move_issue_t51 or t>s.move_deadline
            or not A.finite(x) or not A.finite(y)
            or not A.finite(s.move_axis_x51) or not A.finite(s.move_axis_y51)
            or math.abs(x-s.move_axis_x51)>.00001 or math.abs(y-s.move_axis_y51)>.00001
            or before==after or after~=t then return false end
        s.native_move_terminal51=true
        return true
    end
    function self:stage_ack(m,stage)
        local s=self.s and self.s.m==m and self.s or quarantine[m]
        if s then
            s.native_stage_ack=(s.native_stage_ack or 0)+1
            s.native_ack_stage=stage
            if s.kind=="drill" and s.native_stopped and m._is_server==false then
                s.drill_reset_stage136=stage==1
            end
        end
    end
    function self:step(m,owner,frame,t,manual,enabled)
        local kind=A.kind(m)
        if not kind or not owner or not A.finite(t) or not A.finite(frame) then self:stop("NO_CONTEXT");return 0,0,false,"NO_CONTEXT" end
        local s=self.s
        if not s or s.m~=m or s.owner~=owner or s.kind~=kind or (s.t and t<s.t) or (s.frame and frame<s.frame) then
            if s then self:stop("CONTEXT_OR_CLOCK_CHANGED") end
            s=quarantine[m]
            if s then
                quarantine[m]=nil;s.m=m
                if s.owner~=owner then s.native_reentry=nil;s.native_stopped=nil end
                s.owner=owner;s.kind=kind;s.frame=nil
            else s={m=m,owner=owner,kind=kind} end
            self.s=s
        end
        local state,stage=A.state(m)
        if drill_reentry136(s,m,owner,state,stage) then
            s={m=m,owner=owner,kind=kind,release=true};self.s=s;quarantine[m]=nil
            self.drill_recoveries136=(self.drill_recoveries136 or 0)+1
        end
        local native_seed=m._seed
        local native_start=m._decode_start_time
        if s.identity_seen and kind=="decode_symbols" and s.start~=native_start then
            -- A new seed/start on the same native object invalidates old intents.
            -- Preserve manual takeover until an explicit resume or actual session exit.
            local manual_latch=s.manual or s.pending or s.move_pending
            s={m=m,owner=owner,kind=kind,manual=manual_latch};self.s=s
        end
        s.identity_seen=true;s.seed=native_seed;s.start=native_start
        local duplicate=s.frame==frame
        s.frame,s.t=frame,t
        local function result(x,y,press,reason)
            s.x,s.y,s.press,s.reason=x,y,press,reason
            return x,y,press,reason
        end
        if manual then s.manual=true end
        if m:is_completed() then
            if not s.complete then self.completed=self.completed+1;s.complete=true end
            s.pending=nil;s.move_pending=nil;s.manual=nil;quarantine[m]=nil
            return result(0,0,false,"COMPLETE_OBSERVED")
        end
        local solver=registry[kind]
        if not solver then return result(0,0,false,"NATIVE_MANUAL_TYPE") end
        if state~=settings.game_states.gameplay or not stage then return result(0,0,false,"WAIT_NATIVE_STAGE") end
        local stage_changed=s.stage~=stage
        -- A native stage change can retire an old movement intent. Rollback
        -- is a failure observation, never increment the progress counter.
        if stage_changed then
            local previous=s.stage
            if s.pending and previous and stage==previous+1 then self.acknowledged=self.acknowledged+1 end
            if previous and stage<=previous then s.manual=true;s.recovery="NATIVE_STAGE_ROLLBACK" end
            s.stage=stage;s.pending=nil;s.move_pending=nil;s.route_hops=nil;s.cached_stage=nil;s.release=true;s.move_failed=nil;s.move_identity_invalid=nil
        end
        -- Readback must also be observed while manually suspended or disabled.
        -- No movement or confirm is emitted from this branch.
        local move_reason
        if s.move_pending and solver.observe_move then move_reason=solver.observe_move(s,m,t) end
        local same_reply=s.pending and (s.native_stage_ack or 0)>(s.pending_ack or 0) and s.native_ack_stage==s.stage and not stage_changed
        if same_reply then
            -- No per-action ID in the native stage RPC. A same-stage reply is a
            -- terminal observation, not a success or permission to retry.
            s.pending=nil;s.release=nil;s.manual=true;s.recovery="SAME_STAGE_ACK_UNCORRELATED"
            self.same_stage_responses=(self.same_stage_responses or 0)+1
            return result(0,0,false,s.recovery)
        end
        if move_reason then
            return result(0,0,false,move_reason)
        end
        if s.pending and m._is_server and type(m._mistakes)=="number" and m._mistakes>(s.pending_mistakes or m._mistakes) then
            s.pending=nil;s.manual=true;s.recovery="NATIVE_STAGE_RESPONSE";s.release=true
            return result(0,0,false,s.recovery)
        end
        if s.pending and t>s.pending_deadline then
            s.manual=true;s.recovery="CONFIRM_ACK_TIMEOUT"
            return result(0,0,false,s.recovery)
        end
        if not enabled or s.manual then
            return result(0,0,false,s.manual and (s.recovery or "MANUAL_VETO") or "DISABLED")
        end
        if duplicate and not stage_changed then return s.x,s.y,s.press,s.reason end
        self.decisions=self.decisions+1
        -- Ensure a release on the native input lane before a new press.
        if s.release then s.release=false;return result(0,0,false,"RELEASE") end
        if s.pending then
            return result(0,0,false,t>s.pending_deadline and "CONFIRM_ACK_TIMEOUT" or "WAIT_CONFIRM_ACK")
        end
        if t<(s.retry_after or 0) then return result(0,0,false,"WAIT_AFTER_ACK") end
        local x,y,press,reason=solver.plan(s,m,t)
        if not A.finite(x) or not A.finite(y) then return result(0,0,false,"INVALID_NATIVE_INPUT") end
        if press then
            s.pending=true;s.pending_ack=s.native_stage_ack or 0;s.pending_mistakes=m._mistakes;s.pending_deadline=t+2;s.release=true
            self.presses=self.presses+1
        elseif reason=="MOVE_REQUEST" then self.move_requests=self.move_requests+1 end
        return result(A.clamp(x,-1,1),A.clamp(y,-1,1),press==true,reason)
    end
    return self
end
return M
