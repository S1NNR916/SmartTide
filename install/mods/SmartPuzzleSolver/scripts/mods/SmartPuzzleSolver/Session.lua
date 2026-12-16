-- One logical decision per native fixed frame; no state writes to the minigame.
local M={}
function M.new(A,registry,settings,quarantine,decode_generations8,search_generations65)
    -- Weak object keys: detached native puzzles are not kept alive by the mod.
    -- Values do not retain the key itself. Share this table across a mod reload.
    quarantine=quarantine or setmetatable({}, {__mode="k"})
    decode_generations8=decode_generations8 or setmetatable({}, {__mode="k"})
    search_generations65=search_generations65 or setmetatable({}, {__mode="k"})
    local self={s=nil,decisions=0,presses=0,move_requests=0,acknowledged=0,completed=0}
    local function unresolved8(s)
        return s and (s.pending or s.move_pending)
    end
    function self:stop(reason)
        local s=self.s
        if s then
            self.last_reason=reason
            if s.pending or s.move_pending or s.manual or s.kind=="decode_symbols" or s.kind=="decode_search" then
                local m=s.m;s.m=nil;s.frame=nil;s.x,s.y,s.press=0,0,false
                if s.search_receipt65 then s.search_receipt65.m=nil;s.search_receipt65.owner=nil end
                if s.pending or s.move_pending or s.manual then
                    if s.kind~="decode_search" then s.manual=true end
                    s.recovery="SUSPENDED_AWAIT_NATIVE_READBACK"
                end
                if s.kind=="decode_symbols" then s.release=true end
                quarantine[m]=s
            end
            self.s=nil
        end
    end
    local function record(m)
        return self.s and self.s.m==m and self.s or quarantine[m]
    end
    -- Search boards persist through a native interaction exit. A stopped
    -- owner and subsequent start prove a new ownership epoch, not necessarily
    -- a new puzzle board. Never discard an uncertain press on the same board.
    function self:search_transition65(m,before,starting)
        local sid=m:player_session_id()
        local g=search_generations65[m]
        if not starting then
            if before~=nil and sid==nil then
                search_generations65[m]={serial=g and g.serial or 1,stopped=true,unit=m._minigame_unit}
                if self.s and self.s.m==m then self:stop("SEARCH_NATIVE_STOP") end
                return true
            end
        elseif sid~=nil and before~=sid and A.decode_local_owner8(sid)~=nil then
            if g and g.unit~=m._minigame_unit then return false end
            if g and g.stopped and before==nil or before~=nil then
                search_generations65[m]={serial=(g and g.serial or 0)+1,sid=sid,unit=m._minigame_unit,transition=true}
                return true
            end
        end
        return false
    end
    function self:prepare_search65(m,owner)
        local sid=m:player_session_id()
        if not m._minigame_unit or A.decode_local_owner8(sid)~=owner or owner==nil then return false,"WAIT_SEARCH_OWNER" end
        local g=search_generations65[m]
        local old=record(m)
        if not g and not old then
            g={serial=1,sid=sid,unit=m._minigame_unit};search_generations65[m]=g
        end
        if not g or g.stopped or g.sid~=sid or g.unit~=m._minigame_unit then return false,"WAIT_SEARCH_NATIVE_GENERATION" end
        local stage,seed=m:current_stage(),m._start_seed
        if not A.finite(stage) or not A.finite(seed) or type(m:symbols())~="table" or #m:symbols()~=m._board_width*m._board_height then
            return false,"WAIT_SEARCH_BOARD"
        end
        if old and old.search_generation65==g.serial and old.owner==owner and old.search_sid65==sid then
            if old.search_seed65~=seed then return false,"WAIT_SEARCH_NATIVE_GENERATION" end
            local reentry=self.s~=old
            if reentry then quarantine[m]=nil;old.m=m;old.frame=nil;old.release=true;self.s=old end
            return true,reentry and "SAME_SESSION_REENTRY" or nil
        end
        if old and not g.transition then return false,"WAIT_SEARCH_NATIVE_GENERATION" end
        local fresh_board=old and old.search_seed65~=seed
        if old and not fresh_board and (old.pending or old.move_pending) and old.stage==stage then
            -- Native stop/start does not prove that the server discarded an
            -- already dispatched action. Reattach its observation fence.
            old.search_generation65=g.serial;old.search_sid65=sid;old.owner=owner;old.m=m;old.frame=nil;old.release=true
            self.s=old;quarantine[m]=nil
            return true,"SAME_SESSION_REENTRY"
        end
        self.s={m=m,owner=owner,kind="decode_search",stage=stage,search_seed65=seed,
            search_generation65=g.serial,search_sid65=sid,release=true}
        quarantine[m]=nil
        return true,old and "NEW_NATIVE_SESSION" or nil
    end
    function self:search_receipt65(m,owner,frame,t)
        local s=self.s
        if not s or s.kind~="decode_search" or s.m~=m or s.owner~=owner or not s.pending or s.frame~=frame then return nil end
        if s.search_receipt65 then return nil end
        local r={frame=frame,t=t,stage=s.stage,generation=s.search_generation65,seed=s.search_seed65}
        s.search_receipt65=r;return r
    end
    function self:search_native_action65(m,r,held,clicked,before,after,mistakes_before,mistakes_after)
        local s=record(m)
        if not s or s.search_receipt65~=r or not s.pending or r.generation~=s.search_generation65
            or r.stage~=s.stage or r.seed~=m._start_seed or s.search_sid65~=m:player_session_id() then return nil end
        r.native_observed=true;r.consumed=clicked==true
        if clicked==true then
            if m._is_server==true and after==before+1 then r.advanced=true;return "NATIVE_ACK" end
            if m._is_server==true and type(mistakes_before)=="number" and type(mistakes_after)=="number"
                and mistakes_after>mistakes_before then r.rejected=true;return "CONFIRMED_REJECT" end
            return "INPUT_CONSUMED"
        end
        if held==false and r.parsed==false then r.unconsumed=true;return "INPUT_NOT_DELIVERED" end
        return "ACK_UNKNOWN"
    end
    -- A generation is a native owner transition, not a local context BEGIN,
    -- an elapsed timeout, a stage reset or another callback for the same owner.
    -- Client start-time RPC may follow the actual native start.
    function self:decode_completed8(m,id)
        local s=record(m)
        local g=decode_generations8[m]
        if not s or s.kind~="decode_symbols" or not g or not id or g.stopped
            or s.decode_generation8~=g.serial or s.decode_sid8~=id.sid or id.sid==nil
            or s.start~=id.start or g.unit~=id.unit or A.decode_local_owner8(id.sid)~=s.owner then return false end
        if not s.complete then
            self.completed=self.completed+1;s.complete=true
            s.completion_evidence8="NATIVE_LOCAL_GENERATION_COMPLETE_CAUSE_UNKNOWN"
        end
        s.pending=nil;s.move_pending=nil
        return true
    end
    function self:decode_sync8(m,previous)
        local id=A.decode_identity8(m)
        if not id or not A.finite(id.start) or id.start==previous then return end
        local g=decode_generations8[m]
        if not g or g.unit~=id.unit then return end
        if g.stopped and not g.remote_started and id.sid==nil then
            g.prestart_sync=id.start
        elseif not g.stopped and g.sid~=nil and g.sid==id.sid and not g.admitted then
            g.sync=id.start
        end
    end
    function self:decode_current8(m,owner)
        local id=A.decode_identity8(m)
        local s=self.s
        local g=decode_generations8[m]
        return id and s and s.m==m and s.owner==owner and g and g.admitted and not g.stopped
            and g.serial==s.decode_generation8 and g.unit==id.unit and id.sid~=nil
            and id.sid==s.decode_sid8 and id.start==s.start and A.decode_local_owner8(id.sid)==owner
    end
    function self:prepare_decode8(m,owner)
        local id=A.decode_ready8(m,owner)
        if not id or m:state()~=settings.game_states.gameplay then return false,false,"WAIT_DECODE_NATIVE_GENERATION" end
        local s=record(m)
        local g=decode_generations8[m]
        if g and g.unit~=id.unit then return false,false,"DECODE_UNIT_CHANGED_UNKNOWN" end
        if not g and not s then
            -- First observed current local interaction on a fresh object.
            g={unit=id.unit,sid=id.sid,serial=1,sync=id.start,admitted=false}
            decode_generations8[m]=g
        end
        if g and not g.stopped and g.sid==id.sid and g.serial==(s and s.decode_generation8)
            and s.owner==owner and s.start==id.start then
            if self.s~=s then quarantine[m]=nil;s.m=m;s.frame=nil;s.release=true;self.s=s end
            return true,false,"DECODE_SAME_GENERATION"
        end
        if not g or g.stopped or g.sid~=id.sid or g.admitted or g.sync~=id.start
            or (s and not g.transition) then
            -- Unknown ownership/timestamp change cannot clear an old veto.
            if s and g and g.admitted and s.start~=id.start then
                s.manual=true;s.recovery="DECODE_START_CHANGED_WITHOUT_GENERATION"
            end
            return false,false,"WAIT_DECODE_NATIVE_GENERATION"
        end
        local recovered=s~=nil or g.transition==true
        if unresolved8(s) then self.decode_retired_unresolved8=(self.decode_retired_unresolved8 or 0)+1 end
        if recovered then self.decode_recoveries8=(self.decode_recoveries8 or 0)+1 end
        local next_s={m=m,owner=owner,kind="decode_symbols",decode_generation8=g.serial,
            decode_sid8=id.sid,start=id.start,identity_seen=true,seed=m._seed,stage=id.stage,release=true}
        -- After a previously retired handoff the local solver, not the old
        -- Servo reservation, owns this new generation.
        if recovered then next_s.servo_local8=true end
        self.s=next_s;quarantine[m]=nil;g.admitted=true
        return true,recovered,"DECODE_GENERATION_READY"
    end
    -- Only an observed native stop, a subsequent actual start with a
    -- session id, and a fresh reset board can retire an old Drill fence.
    -- Merely reusing the object or seeing BEGIN never releases it.
    function self:native_stopped(m,before,completed)
        if A.kind(m)=="decode_symbols" then
            local id=A.decode_identity8(m)
            if not before or not id or before.unit~=id.unit or id.sid~=nil then return false end
            local g=decode_generations8[m]
            local s=record(m)
            local local_owner=A.decode_local_owner8(before.sid)
            local exact=s and g and before.sid~=nil and s.decode_sid8==before.sid
                and s.decode_generation8==g.serial and s.start==before.start and s.owner==local_owner
            -- Completion may have been cleared by server stop. Count only
            -- the exact observed local generation, not a remote completion.
            if exact and completed==true then
                self:decode_completed8(m,before)
            end
            if before.sid~=nil or (g and g.remote_started) then
                local serial=g and g.serial or 0
                decode_generations8[m]={unit=id.unit,serial=serial,stopped=true,
                    previous_sid=before.sid,previous_start=before.start,remote_started=false}
            end
            if exact and self.s==s then self:stop("NATIVE_STOP_OBSERVED") end
            return exact==true or local_owner~=nil
        end
        if self.s and self.s.m==m then self:stop("NATIVE_STOP_OBSERVED") end
        local q=quarantine[m]
        if q then
            q.native_stopped=m:player_session_id()==nil
            q.native_reentry=nil
            q.drill_reset_stage136=nil;q.drill_reset_cursor136=nil;q.drill_reset_search136=nil
        end
    end
    function self:native_started(m,before)
        if A.kind(m)=="decode_symbols" then
            local id=A.decode_identity8(m)
            if not id or not before or before.unit~=id.unit then return false end
            local g=decode_generations8[m]
            if id.sid==nil then
                -- Native remote start RPC has no player argument. Observe it
                -- without treating it as an admitted local session or clearing its latch.
                if not g then
                    g={unit=id.unit,serial=0,remote_started=true}
                    decode_generations8[m]=g
                elseif g.stopped then
                    g.remote_started=true;g.prestart_sync=nil
                elseif before.sid~=nil and g.sid==before.sid then
                    -- Actual native owner changed to nil in the remote start.
                    -- Retain the old quarantine until a subsequent local start
                    -- and fresh synchronized native state qualify the new owner.
                    decode_generations8[m]={unit=id.unit,serial=g.serial,stopped=true,
                        previous_sid=before.sid,previous_start=before.start,remote_started=true}
                end
                return false
            end
            local s=record(m)
            local transition=(g and g.stopped==true) or (before.sid~=nil and before.sid~=id.sid)
                or (g and g.sid~=nil and g.sid~=id.sid)
            if g and g.sid==id.sid and not g.stopped and not transition then return false end
            if s and not transition then return false end
            if before.sid==id.sid and not transition then return false end
            local old_start=s and s.start or g and g.previous_start or before.start
            local sync
            if m._is_server==true and A.finite(id.start) then sync=id.start
            elseif g and g.stopped and not g.remote_started and g.prestart_sync==id.start
                and id.start~=old_start then sync=id.start
            elseif not s and not g and A.finite(id.start) then sync=id.start end
            decode_generations8[m]={unit=id.unit,sid=id.sid,serial=(g and g.serial or 0)+1,
                transition=transition==true,sync=sync,previous_start=old_start}
            local local_owner=A.decode_local_owner8(id.sid)
            if local_owner and s and self.s==s then self:stop("DECODE_NATIVE_GENERATION_RETIRED") end
            return transition==true and local_owner~=nil
        end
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
        if s and s.kind=="decode_symbols" then
            local id=A.decode_identity8(m)
            local g=decode_generations8[m]
            if not id or not g or g.stopped or not g.admitted or g.serial~=s.decode_generation8
                or id.sid~=s.decode_sid8 or id.sid==nil or id.start~=s.start or g.unit~=id.unit
                or A.decode_local_owner8(id.sid)~=s.owner then return end
            if m:is_completed() then self:decode_completed8(m,id) end
        end
        if s and s.kind=="decode_search" then
            local g=search_generations65[m]
            if not g or g.stopped or g.serial~=s.search_generation65 or s.search_sid65~=m:player_session_id()
                or s.search_seed65~=m._start_seed then return end
        end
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
        if kind=="decode_symbols" then
            local g=decode_generations8[m]
            -- prepare_decode8 is the sole admission for a Decode generation.
            -- A stage rollback or resynchronized time is not permission to reset manual ownership.
            if not g or g.stopped or not g.admitted or s.decode_generation8~=g.serial
                or s.decode_sid8~=m:player_session_id() or s.start~=native_start then
                s.manual=true;s.recovery="DECODE_GENERATION_UNQUALIFIED"
                return 0,0,false,s.recovery
            end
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
        -- Native stage can advance during transition, before gameplay resumes.
        if not stage or kind~="decode_search" and state~=settings.game_states.gameplay then return result(0,0,false,"WAIT_NATIVE_STAGE") end
        local search_receipt=kind=="decode_search" and s.search_receipt65
        local stage_changed=s.stage~=stage
        -- A native stage change can retire an old movement intent. Rollback
        -- is a failure observation, never increment the progress counter.
        if stage_changed then
            local previous=s.stage
            if s.pending and previous and stage==previous+1 and (kind~="decode_symbols"
                or (s.pending_generation8==s.decode_generation8 and s.pending_start8==s.start))
                and (kind~="decode_search" or search_receipt and search_receipt.consumed) then
                self.acknowledged=self.acknowledged+1
            end
            if previous and stage<=previous and not (search_receipt and search_receipt.rejected) then s.manual=true;s.recovery="NATIVE_STAGE_ROLLBACK" end
            s.stage=stage;s.pending=nil;s.move_pending=nil;s.route_hops=nil;s.cached_stage=nil;s.release=true;s.move_failed=nil;s.move_identity_invalid=nil
            if kind=="decode_search" then
                s.search_receipt65=nil;s.recovery=nil;s.search_retries65=0
                return result(0,0,false,stage>previous and "STAGE_ADVANCED" or "NATIVE_STAGE_ROLLBACK")
            end
        end
        if search_receipt and s.pending and (search_receipt.unconsumed or search_receipt.rejected) then
            -- Only a proven exact-frame non-delivery or a synchronous native
            -- server rejection permits another attempt, with a fresh target.
            s.pending=nil;s.search_receipt65=nil;s.release=true;s.cached_stage=nil
            s.search_retries65=(s.search_retries65 or 0)+1
            if s.search_retries65>2 then s.manual=true;s.recovery="SEARCH_RECOVERY_BOUND";return result(0,0,false,s.recovery) end
            s.retry_after=t+.25;s.recovery=nil
            return result(0,0,false,"RECOVERY_COMPLETED")
        end
        if state~=settings.game_states.gameplay then return result(0,0,false,"WAIT_NATIVE_STAGE") end
        -- Readback must also be observed while manually suspended or disabled.
        -- No movement or confirm is emitted from this branch.
        local move_reason
        if s.move_pending and solver.observe_move then move_reason=solver.observe_move(s,m,t) end
        local same_reply=s.pending and (s.native_stage_ack or 0)>(s.pending_ack or 0) and s.native_ack_stage==s.stage and not stage_changed
        if same_reply then
            -- No per-action ID in the native stage RPC. A same-stage reply is a
            -- terminal observation, not a success or permission to retry.
            if kind=="decode_search" then
                s.recovery="ACK_UNKNOWN";return result(0,0,false,s.recovery)
            end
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
            if kind=="decode_search" then s.recovery="ACK_UNKNOWN";return result(0,0,false,s.recovery) end
            s.manual=true;s.recovery="CONFIRM_ACK_TIMEOUT"
            return result(0,0,false,s.recovery)
        end
        if not enabled or s.manual then
            return result(0,0,false,s.manual and (s.recovery or "MANUAL_VETO") or "DISABLED")
        end
        if duplicate and not stage_changed then return s.x,s.y,s.press,s.reason end
        self.decisions=self.decisions+1
        -- Ensure a release on the native input lane before a new press.
        if s.release then
            if kind=="decode_symbols" and m._action_held==true or kind=="decode_search" and m._action_held~=false then return result(0,0,false,"WAIT_NATIVE_RELEASE") end
            s.release=false;return result(0,0,false,"RELEASE")
        end
        if s.pending then
            return result(0,0,false,t>s.pending_deadline and "CONFIRM_ACK_TIMEOUT" or "WAIT_CONFIRM_ACK")
        end
        if t<(s.retry_after or 0) then return result(0,0,false,"WAIT_AFTER_ACK") end
        local x,y,press,reason=solver.plan(s,m,t)
        if not A.finite(x) or not A.finite(y) then return result(0,0,false,"INVALID_NATIVE_INPUT") end
        if press then
            if kind=="decode_search" and m._action_held~=false then return result(0,0,false,"WAIT_NATIVE_RELEASE") end
            s.pending=true;s.pending_ack=s.native_stage_ack or 0;s.pending_mistakes=m._mistakes;s.pending_deadline=t+2;s.release=true
            if kind=="decode_symbols" then s.pending_generation8=s.decode_generation8;s.pending_start8=s.start end
            if kind=="decode_search" then s.search_receipt65=nil;reason="PLANNED_PRESS" end
            self.presses=self.presses+1
        elseif reason=="MOVE_REQUEST" then self.move_requests=self.move_requests+1 end
        return result(A.clamp(x,-1,1),A.clamp(y,-1,1),press==true,reason)
    end
    return self
end
return M
