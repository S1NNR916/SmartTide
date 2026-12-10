-- The only injected values are ordinary filtered InputService actions read by vanilla.
-- No direct writes to HumanInputHandler caches, RPCs, minigame state, clocks or outcomes.
local I={}
local axes={"move_forward","move_backward","move_left","move_right"}
local holds={"action_one_hold","interact_hold","jump_held","action_two_hold","sprinting","combat_ability_hold","grenade_ability_hold","action_two_pressed"}
function I.new(A,session,servo,api)
    local self={scope=nil,values={},overrides={},frames=0,reads=0,context_calls=0,failures=0,entry_serial=0}
    local function clear(t) for k in pairs(t) do t[k]=nil end end
    self.gate_counts_r8={}
    function self:gate_r8(reason,kind,event)
        local changed=self.last_gate_r7~=reason or self.gate_kind_r8~=kind
        self.last_gate_r7=reason;self.gate_kind_r8=kind
        if changed or event then
            self.gate_counts_r8[reason]=(self.gate_counts_r8[reason] or 0)+1
            if api.observe_gate then api.observe_gate(reason,kind,event,session.s,self.gate_counts_r8) end
        end
    end
    function self:retire_cancel_serial(m)
        if self.entry~=m then return end
        self.entry_serial=self.entry_serial+1
        self.synthetic_cancel=nil
    end
    function self:stop(reason)
        -- Missing reason is diagnostic UNKNOWN, never evidence of a native handoff.
        if reason==nil then reason="UNKNOWN_STOP" end
        local handoff=reason=="CONTEXT_EXIT" and self.entry and self.entry.player_session_id and self.entry:player_session_id()==nil
        local kind=self.entry and A.kind(self.entry) or self.gate_kind_r8
        local gate_ok,gate_error=true,nil
        if self.entry or session.s then
            gate_ok,gate_error=pcall(self.gate_r8,self,reason,kind,"END")
        end
        self:retire_cancel_serial(self.entry)
        self.scope=nil;self.native_scope136=nil;self.native_handler136=nil;clear(self.values);clear(self.overrides);self.entry=nil;self.owner=nil;self.cs=nil
        self.ready=nil;self.synthetic_cancel=nil;self.axis_receipt51=nil;self.search_receipt65=nil;self.time=nil;self.frame=nil
        session:stop(reason);servo:stop(handoff,reason)
        self.last_gate_r7=nil;self.gate_kind_r8=nil
        -- Observer failures must not prevent release; report after cleanup.
        if not gate_ok then api.report_error(gate_error) end
    end
    function self:filter(func,service,key,locked)
        if self.scope==service then
            local v=self.overrides[key]
            if v~=nil then
                if key=="action_one_hold" and v==true and self.search_receipt65 then self.search_receipt65.filtered=true end
                return v
            end
            v=self.values[key]
            if v~=nil then return v end
        end
        return func(service,key,locked)
    end
    local function sample(service,locked)
        local manual=false
        for _,k in ipairs(axes) do
            local v=service:get_with_filters(k,locked);self.reads=self.reads+1
            self.values[k]=v
            if not A.finite(v) or math.abs(v)>.05 then manual=true end
        end
        for _,k in ipairs(holds) do
            local v=service:get_with_filters(k,locked);self.reads=self.reads+1
            self.values[k]=v
            if v then manual=true end
        end
        return manual
    end
    local function physical_cancel(handler)
        local lookup=handler._action_lookup;local cached=handler._ephemeral_action_cache
        local index=lookup and lookup.action_two_pressed
        return cached and index and cached[index-handler._num_actions]==true
    end
    local function run_scoped(func,handler,service,...)
        self.scope=service
        local ok,a,b,c=pcall(func,handler,...)
        self.scope=nil;clear(self.values);clear(self.overrides)
        if not ok then self:stop("NATIVE_INPUT_ERROR");error(a,0) end
        return a,b,c
    end
    function self:owns_native136(handler,service)
        return self.native_scope136==service and service~=nil and self.native_handler136==handler
    end
    local function run_native_guarded(func,h,service,...)
        self.native_scope136=service;self.native_handler136=h
        local ok,a,b,c=pcall(func,h,...)
        self.native_scope136=nil;self.native_handler136=nil
        if not ok then self:stop("NATIVE_INPUT_ERROR");error(a,0) end
        return a,b,c
    end
    function self:fixed(func,h,dt,t,frame,service,yaw,pitch,roll)
        if not api.enabled() then
            if api.is_local(h) then
                if self.entry then self:stop("DISABLED") end
                self:gate_r8("DISABLED",nil)
            end
            return func(h,dt,t,frame,service,yaw,pitch,roll)
        end
        self.context_calls=self.context_calls+1
        local context_ok,m,u,cs,p,gate=pcall(api.context,h)
        if not context_ok then
            if api.is_local(h) then
                if self.entry or session.s then self:stop("CONTEXT_ERROR") end
                self:gate_r8("CONTEXT_ERROR",nil)
            end
            self.failures=self.failures+1;api.report_error(m)
            return func(h,dt,t,frame,service,yaw,pitch,roll)
        end
        if not m then
            -- A remote handler must not clear the local session or overwrite its diagnostics.
            if api.is_local(h) then
                if self.entry then self:stop("CONTEXT_EXIT") end
                self:gate_r8(gate or "CONTEXT_UNKNOWN",nil)
                if gate=="MINIGAME_NOT_AVAILABLE" or gate=="DEVICE_NOT_WIELDED"
                    or gate=="SESSION_ID_UNKNOWN" or gate=="SESSION_ID_MISMATCH" or gate=="UNKNOWN_NATIVE_TYPE" then
                    return run_native_guarded(func,h,service,dt,t,frame,service,yaw,pitch,roll)
                end
            end
            return func(h,dt,t,frame,service,yaw,pitch,roll)
        end
        local kind=A.kind(m)
        if not api.kind_enabled(kind) or kind=="expedition_map" or kind=="scan" or kind=="none" then
            if self.entry then self:stop("NATIVE_MANUAL_TYPE") end
            self:gate_r8("NATIVE_MANUAL_TYPE",kind)
            return run_native_guarded(func,h,service,dt,t,frame,service,yaw,pitch,roll)
        end
        if self.entry~=m or self.owner~=u or self.cs~=cs or (self.time and t<self.time) or (self.frame and frame<self.frame) then
            self:stop("NEW_SESSION");self.entry,self.owner,self.cs=m,u,cs;self.decode_error_entry8=nil
            self:gate_r8("NEW_SESSION",kind,"BEGIN")
        end
        self.axis_receipt51=nil
        self.time=t;self.frame=frame
        if kind=="decode_search" then
            local ok,ready,why=pcall(session.prepare_search65,session,m,u)
            if not ok or not ready then
                self:gate_r8(ok and why or "SEARCH_GENERATION_READ_ERROR",kind)
                return run_native_guarded(func,h,service,dt,t,frame,service,yaw,pitch,roll)
            end
            if why then self.ready=nil;self:gate_r8(why,kind) end
        end
        if kind=="decode_symbols" then
            local ok,ready,recovered,why=pcall(session.prepare_decode8,session,m,u)
            if not ok or not ready then
                self:gate_r8(ok and why or "DECODE_GENERATION_READ_ERROR",kind)
                self.synthetic_cancel=nil
                if not ok and not self.decode_error_entry8 then
                    self.decode_error_entry8=true;api.report_error(ready)
                end
                -- If this is still the previously admitted local generation,
                -- preserve genuine physical takeover during delayed readback.
                local current=session.s
                if self.ready and current and current.m==m and current.owner==u then
                    local same_ok,same=pcall(session.decode_current8,session,m,u)
                    if same_ok and same then
                        local locked=api.locked_inputs()
                        if type(locked)~="table" or next(locked)~=nil then current.manual=true
                        else
                            clear(self.values);clear(self.overrides)
                            if sample(service,locked) or physical_cancel(h) then current.manual=true end
                            clear(self.values)
                        end
                    end
                end
                return run_native_guarded(func,h,service,dt,t,frame,service,yaw,pitch,roll)
            end
            if recovered then
                self:retire_cancel_serial(m);self.ready=nil
                servo:reenter_decode8(m._minigame_unit,u)
                self:gate_r8("DECODE_NEW_GENERATION",kind)
            end
            if not session.s.servo_local8 and type(servo.observe_completion)=="function" then
                servo:observe_completion(m._minigame_unit,u)
            end
        end
        local locked=api.locked_inputs()
        if type(locked)~="table" or next(locked)~=nil then
            self:gate_r8("UI_LOCK",kind)
            if session.s and kind~="decode_search" then session.s.manual=true end
            servo:manual(m._minigame_unit,u,servo.serial)
            self.synthetic_cancel=nil
            self.ready=nil
            return run_native_guarded(func,h,service,dt,t,frame,service,yaw,pitch,roll)
        end
        clear(self.values);clear(self.overrides)
        local receipt=self.synthetic_cancel
        local same_cancel=receipt and receipt.handler==h and receipt.service==service
            and receipt.entry==m and receipt.owner==u and receipt.serial==self.entry_serial
            and receipt.servo_serial==servo.serial and receipt.command_serial==servo.command_serial
        local manual=sample(service,locked) or (not same_cancel and physical_cancel(h))
        self.synthetic_cancel=nil
        local allow=self.ready==true and not manual
        -- Initial interact hold belongs to entering the puzzle. Wait for release.
        if not self.ready and not manual then self.ready=true end
        local veto=manual and self.ready==true
        if veto then servo:manual(m._minigame_unit,u,servo.serial) end
        local servo_wait=false
        if allow and session.s and kind=="decode_symbols" and not session.s.servo_local8
            and api.servo_enabled() and not (session.s.manual or session.s.pending or session.s.move_pending) and not m:is_completed() then
            servo:check_cancel_timeout(t)
            servo_wait=servo:step(m._minigame_unit,u,t,true)
            if servo.phase=="MANUAL" then session.s.manual=true;session.s.recovery="SERVO_CANCEL_UNRESOLVED" end
        end
        local ok,x,y,press,reason=pcall(session.step,session,m,u,frame,t,veto,allow and not servo_wait)
        if not ok then
            self.failures=self.failures+1;self:stop("PLAN_ERROR");self:gate_r8("PLAN_ERROR",kind);api.report_error(x)
            return func(h,dt,t,frame,service,yaw,pitch,roll)
        end
        self:gate_r8(servo_wait and "SERVO_WAIT" or (veto and "MANUAL_VETO") or (not allow and "WAIT_INPUT_RELEASE") or reason or "UNKNOWN",kind)
        self.frames=self.frames+1
        if allow and not servo_wait and not (session.s and session.s.manual) and reason~="MANUAL_VETO" then
            if press then
                if kind=="decode_search" then
                    local r=session:search_receipt65(m,u,frame,t)
                    if r then r.m=m;r.owner=u;self.search_receipt65=r;self.overrides.action_one_hold=true end
                else self.overrides.action_one_hold=true end
            end
            if x~=0 then self.overrides.move_right=math.max(0,x);self.overrides.move_left=math.max(0,-x) end
            if y~=0 then self.overrides.move_forward=math.max(0,y);self.overrides.move_backward=math.max(0,-y) end
            if reason=="MOVE_REQUEST" and (x~=0 or y~=0) then
                self.axis_receipt51={m=m,owner=u,frame=frame,t=t,x=x,y=y}
            end
        end
        local a,b,c=run_scoped(func,h,service,dt,t,frame,service,yaw,pitch,roll)
        local search=self.search_receipt65
        if search and search.m==m and search.owner==u and search.frame==frame then
            local ok,value=pcall(h.get,h,"action_one_hold",frame)
            if ok and type(value)=="boolean" then search.parsed=value end
            if search.filtered and search.parsed==true then self:gate_r8("INPUT_DELIVERED",kind) end
            -- Keep the receipt until the matching native simulation frame,
            -- rather than equating a filtered input with an accepted press.
        end
        local receipt=self.axis_receipt51
        if kind=="drill" and receipt and receipt.frame==frame and receipt.t==t
            and receipt.m==m and receipt.owner==u then
            -- Verify even unchanged axes. An unknown/mismatched parsed lane
            -- cannot be reused as a receipt for a later native response.
            local function parsed()
                if type(h.get)~="function" then return false end
                local r,l,f,back=h:get("move_right",frame),h:get("move_left",frame),
                    h:get("move_forward",frame),h:get("move_backward",frame)
                if not (A.finite(r) and A.finite(l) and A.finite(f) and A.finite(back)) then return false end
                local types=h._pack_unpack_action_to_network_type_index
                local function matches(key,raw,actual)
                    if raw==actual then return true end
                    local id=types and types[key]
                    return id~=nil and Network and type(Network.pack_unpack)=="function"
                        and Network.pack_unpack(id,raw)==actual
                end
                if not (matches("move_right",math.max(0,receipt.x),r)
                    and matches("move_left",math.max(0,-receipt.x),l)
                    and matches("move_forward",math.max(0,receipt.y),f)
                    and matches("move_backward",math.max(0,-receipt.y),back)) then return false end
                local dx,dy=r-l,f-back
                if session:native_axis_written52(m,u,frame,t,dx,dy)~=true then return false end
                receipt.x,receipt.y=dx,dy
                return true
            end
            local ok,verified=pcall(parsed)
            if not ok or not verified then
                self.axis_receipt51=nil
                local s=session.s
                if s and s.m==m and s.owner==u and s.move_pending then
                    s.move_identity_invalid=true;s.manual=true;s.recovery="MOVE_PARSED_AXES_UNVERIFIED"
                end
            end
        end
        return a,b,c
    end
    function self:pre(func,h,dt,t,service,ui_action)
        -- One native cancel edge after an exact, owned hack tag has been observed.
        if not api.enabled() then
            if self.entry and api.is_local(h) then self:stop("DISABLED") end
            return func(h,dt,t,service,ui_action)
        end
        if not self.entry or servo.phase~="TAG_CONFIRMED" or (session.s and session.s.servo_local8) then
            return func(h,dt,t,service,ui_action)
        end
        local ok,m,u=pcall(api.context,h)
        if not ok then
            if api.is_local(h) then self:stop("CONTEXT_ERROR");self:gate_r8("CONTEXT_ERROR",nil) end
            return func(h,dt,t,service,ui_action)
        end
        local locked=api.locked_inputs()
        if not m or m~=self.entry or u~=self.owner then
            if api.is_local(h) then self:stop("CONTEXT_EXIT") end
            return func(h,dt,t,service,ui_action)
        end
        if A.kind(m)=="decode_symbols" then
            local current_ok,current=pcall(session.decode_current8,session,m,u)
            if not current_ok or not current then return func(h,dt,t,service,ui_action) end
        end
        local target=m._minigame_unit
        local serial,entry_serial,command_serial=servo.serial,self.entry_serial,servo.command_serial
        local record=session.s
        if type(locked)~="table" or next(locked)~=nil or (session.s and session.s.manual) then
            if servo:manual(target,u,serial) and record and session.s==record then record.manual=true end
            return func(h,dt,t,service,ui_action)
        end
        if not servo:cancel_ready(target,u,command_serial) then return func(h,dt,t,service,ui_action) end
        clear(self.values);clear(self.overrides)
        local manual=sample(service,locked)
        if self.entry_serial~=entry_serial or self.entry~=m or self.owner~=u or servo.serial~=serial or manual then
            if manual and self.entry_serial==entry_serial and servo:manual(target,u,serial)
                and record and session.s==record then record.manual=true end
            clear(self.values)
            return func(h,dt,t,service,ui_action)
        end
        if not servo:cancel_sent(t,serial,command_serial) then clear(self.values);return func(h,dt,t,service,ui_action) end
        self.overrides.action_two_pressed=true
        self.synthetic_cancel={handler=h,service=service,entry=m,owner=u,serial=entry_serial,servo_serial=serial,command_serial=command_serial}
        return run_scoped(func,h,service,dt,t,service,ui_action)
    end
    return self
end
return I
