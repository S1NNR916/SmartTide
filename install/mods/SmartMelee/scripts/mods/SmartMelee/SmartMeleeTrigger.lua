-- HOTFIX23: explicit, default-OFF melee trigger permission. No hooks and no new
-- attack generator. Only Core's existing native-chain executor may use permission.
return function(shared)
    local mod=shared.mod
    local T={active=nil,previous=nil,stats={eligible_frames=0,executor_frames=0,
        cancels_requested=0,owned_input_frames=0,errors=0},reason='disabled',blocked={}}
    mod._melee_trigger23=T
    -- Sprint remains owned by Core's existing InputService._get hook. NEXT6
    -- asks for target-bound release; only Core can accept and the native
    -- character_state observation can confirm it. Never rewrite physical SHIFT.
    T.sprint={detected=0,exit_requests=0,exit_confirmed=0,native_started=0,
        contacts=0,server_effects=0,reason='not-observed',events={}}
    local function finite26(v)
        return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge
    end
    local function context_id_r5(v)
        return finite26(v) and v>=0 and v%1==0
    end
    local function fresh_context_r5(before,after)
        if not context_id_r5(before) or not context_id_r5(after) or before==after then return false end
        -- The real descriptor is available only after native require returned.
        -- ActionHandler uses math.index_wrapper(id+1, native max).
        local max_id=mod._native_action_context_max39()
        if not context_id_r5(max_id) or max_id<1 or before>max_id or after>max_id
            or type(math.index_wrapper)~='function' then return false end
        return after==math.index_wrapper(before+1,max_id)
    end
    mod._sms.fresh_context_r6=fresh_context_r5
    function T:sprint_event(stage,now,reason)
        local s=self.sprint
        local e={stage=stage,at=finite26(now) and now or nil,reason=reason or '-'}
        s.events[#s.events+1]=e
        if #s.events>32 then table.remove(s.events,1) end
        if stage=='SPRINT_DETECTED' then s.detected=s.detected+1 end
        if stage=='SPRINT_EXIT_REQUESTED' then s.exit_requests=s.exit_requests+1 end
        if stage=='SPRINT_NATIVE_ATTACK_R19' then s.native_attacks_r19=(s.native_attacks_r19 or 0)+1 end
        if stage=='SPRINT_EXIT_CONFIRMED' then s.exit_confirmed=s.exit_confirmed+1 end
        if stage=='NATIVE_ACTION_STARTED' then s.native_started=s.native_started+1 end
        if stage=='CONTACT_OBSERVED' then s.contacts=s.contacts+1 end
        if stage=='SERVER_EFFECT_OBSERVED' then s.server_effects=s.server_effects+1 end
        s.reason=reason or s.reason
    end
    local function get(key,default)
        local m=get_mod('SmartMelee')
        if not m or not m:is_enabled() then return false end
        local ok,v=pcall(m.get,m,key)
        if ok and v~=nil then return v end
        return default
    end
    function T:enabled()
        return mod._active==true and get('smart_melee_trigger23',true)==true
            and get('smart_melee_lmb_combo',true)==true
            and mod._smart_feature_enabled('SmartMelee')==true
    end
    function T:reset(reason)
        self.active=nil;self.previous=nil;self.offensive_scope16=nil;self.reason=reason or 'reset'
        self.manual_primary_passthrough18=nil
        self.sprint.last_state=nil
        self.sprint.saw_sprint=false
        self.sprint.owner=nil
        self.sprint.weapon=nil
        self.sprint.reason='reset'
        if mod.smartmelee_cancel_contracts_next6 then mod.smartmelee_cancel_contracts_next6() end
        self.collateral=nil
        mod._smart_melee_scene_cache=nil
        mod._smart_melee_broadphase_candidates146=nil
        mod._smart_melee_native_neighbours146=nil
        mod._smart_melee_native_cursor146=nil
        mod._smart_melee_turn_intent_next6=nil
        if mod._sms and mod._sms.cancel_native_chain146 then
            mod._sms.cancel_native_chain146(self.reason,nil,nil)
        end
    end
    function T:begin_frame(handler,cache,index)
        local lock=mod._smart_melee_charge_lock
        local r=lock and lock.request21
        local previous=self.frame_scope140
        local native_frame=handler and handler._frame
        -- frame139 remains a cache-write nonce, not a native frame clock.
        -- A different local handler/cache or a discontinuous native frame
        -- cannot inherit a previous held-input right.
        local discontinuity=handler and previous and
            (previous.handler~=handler or previous.cache~=cache
                or not (native_frame==nil and previous.native_frame==nil
                    and finite26(handler._input_buffer_size) and handler._input_buffer_size>0
                    and finite26(previous.index) and index==previous.index%handler._input_buffer_size+1)
                    and (not finite26(native_frame) or not finite26(previous.native_frame)
                        or native_frame<previous.native_frame or native_frame>previous.native_frame+1
                        or (native_frame==previous.native_frame and index~=previous.index)))
        if handler then
            self.frame_scope140={handler=handler,cache=cache,index=index,native_frame=native_frame}
        end
        if self.frame139 and r and r.input_source23=='melee_trigger'
            and r.accepted_phases21 and r.accepted_phases21.hold==true
            and r.accepted_phases21.release~=true and not lock.input_lost138
            and (discontinuity or lock.last_hold_frame139~=self.frame139) then
            lock.input_lost138=true
            lock.relinquished_reason138=discontinuity and 'native-input-frame-discontinuity' or 'previous-frame-hold-not-committed'
        end
        self.frame139=(self.frame139 or 0)+1
        self.previous=self.active or self.previous
        self.active=nil
        self.offensive_scope16=nil
        self.manual_primary_passthrough18=nil
    end
    function T:deny(reason)
        if self.proposal22 and mod._sms.target_event_next22 then
            mod._sms.target_event_next22('VETOED',self.proposal22,self.proposal_ws22,self.proposal_at22,reason)
        end
        self.active=nil;self.reason=reason
        self.blocked[reason]=(self.blocked[reason] or 0)+1
        return false,reason
    end
    function T:busy(now)
        local owner=mod._smartmelee_input_owner141(now)
        if owner then return owner end
        if shared._skill_active_from_smartpet and shared._skill_active_from_smartpet() then return 'pet-owner' end
        if mod._sg_ui_guard_active and mod._sg_ui_guard_active() then return 'ui' end
        local graphics=get_mod('SmartGraphics')
        local gfx=graphics and graphics._smartgraphics_controller
        if gfx and type(gfx.owns_combat_input23)=='function' and gfx:owns_combat_input23() then
            return 'graphics-calibration'
        end
    end
    local sensor
    local function native_state(ctx)
        if not ctx or not ctx.unit or not ScriptUnit
            or type(ScriptUnit.has_extension)~='function' then return nil end
        local ok,ude=pcall(ScriptUnit.has_extension,ctx.unit,'unit_data_system')
        if not ok or not ude or type(ude.read_component)~='function' then return nil end
        local resimulating=ude.is_resimulating
        if resimulating==true then return 'resimulating' end
        if type(resimulating)=='function' then
            local valid,r=pcall(resimulating,ude)
            if not valid or r==true then return 'resimulating' end
        end
        local read,c=pcall(ude.read_component,ude,'character_state')
        return read and c and c.state_name or nil
    end
    function T:observe_native_state(ctx,ws,now,state)
        local s=self.sprint
        if state=='sprinting' then
            if type(mod.smartmelee_sprint_observe_next6)=='function' then
                mod.smartmelee_sprint_observe_next6(ctx,ws,now,state)
            end
            if s.last_state~='sprinting' or s.owner~=ctx.unit or s.weapon~=ws.template then
                self:sprint_event('SPRINT_DETECTED',now,'native-character-state')
            end
            s.saw_sprint=true
            s.owner=ctx.unit;s.weapon=ws.template
        elseif state=='walking' and s.saw_sprint then
            local confirmed,why=false,'core-owner-unavailable'
            if type(mod.smartmelee_sprint_observe_next6)=='function' then
                confirmed,why=mod.smartmelee_sprint_observe_next6(ctx,ws,now,state)
            end
            if confirmed==true then
                self:sprint_event('SPRINT_EXIT_CONFIRMED',now,why)
                s.confirmed_weapon=ws.template
                s.confirmed_epoch=mod._intent_epoch or 0
            else
                self:sprint_event('SPRINT_NATIVE_WALKING_OBSERVED',now,why)
            end
            s.saw_sprint=false
        else
            s.saw_sprint=false
        end
        s.last_state=state
    end
    -- A verified attack choice only REQUESTS a Core-managed sprint exit.
    -- It never grants melee input in this frame. The native state machine
    -- must actually report walking before trigger+ActionHandler can proceed.
    -- R19: used only when the plan's actions are not admitted in sprint.
    function T:sprint_exit_r19(ctx,ws,now,physical,fresh)
        local s=self.sprint
        local function deny(reason)
            s.reason=reason
            return self:deny(reason)
        end
        if type(mod.smartmelee_request_sprint_exit_next6)~='function' then
            return deny('sprint-release-owner-unavailable')
        end
        local granted,why=mod.smartmelee_request_sprint_exit_next6(
            ctx,ws,now,physical,fresh)
        if granted==true then
            if why=='requested' then
                self:sprint_event('SPRINT_EXIT_REQUESTED',now,'core-authorized')
            end
            return deny('sprint-exit-pending')
        end
        return deny(why or 'sprint-release-owner-veto')
    end
    sensor=function()
        local aim=get_mod('SmartAiming')
        if not aim or not aim:is_enabled() or type(aim.smartmelee_trigger_target23)~='function' then return nil end
        return aim
    end
    function T:validate(ctx,ws,now,status,action)
        local aim=sensor()
        if not aim then return nil,'aim-sensor-unavailable' end
        if not status or not status.unit then return nil,'no-target' end
        if mod._sms.primary_context_valid_next22
            and not mod._sms.primary_context_valid_next22(status,ws,ctx,now) then return nil,'stale-primary-source-context' end
        -- Never allow NaN/Inf timestamps into freshness or owner checks: in Lua,
        -- unordered NaN comparisons all return false and bypass stale gating.
        if type(now)~='number' or now~=now or now==math.huge or now==-math.huge
            or type(status.t)~='number' or status.t~=status.t
            or status.t==math.huge or status.t==-math.huge
            or now<status.t or now-status.t>.18 then return nil,'stale-target' end
        if not mod._sms or not mod._sms.reach20 then return nil,'range-unavailable' end
        local reach=mod._sms.reach20:action(action,ws.template)
        if type(reach)~='number' or reach~=reach or reach==math.huge or reach<=0 then return nil,'native-range-unknown' end
        local pos,fwd=shared._camera(ctx)
        if not pos or not fwd then return nil,'no-camera' end
        local fov=math.max(.1,math.min(18,tonumber(get('smart_melee_aim_fov19',18)) or 18))
        local fresh,reason=aim.smartmelee_trigger_target23(ctx.unit,status,pos,fwd,reach,fov,now,
            get('smart_melee_aim19',true)==true,action,ws.template)
        if fresh and fresh.unit~=status.unit then return nil,'owner-target-changed' end
        if not fresh then return nil,reason or 'no-verified-target' end
        -- Do not autonomously sweep past a protected witch. Bounded caching is
        -- observation only; target health/LoS/sweep volume are checked anew every input step.
        local dh=mod.daemonhost_policy
        if not dh or type(dh.sleeping_near)~='function' then return nil,'daemonhost-policy-unavailable' end
        local cache=self.collateral
        local p=shared._unit_position(ctx.unit)
        if not p then return nil,'no-player-position' end
        if not cache or cache.owner~=ctx.unit or cache.reach~=reach or now<cache.t or now-cache.t>=.08
            or math.abs(p.x-cache.x)+math.abs(p.y-cache.y)+math.abs(p.z-cache.z)>.15 then
            cache={owner=ctx.unit,reach=reach,t=now,x=p.x,y=p.y,z=p.z,
                blocked=dh.sleeping_near(ctx.unit,reach+0.5)~=false}
            self.collateral=cache
        end
        if cache.blocked then return nil,'protected-daemonhost-near-sweep' end
        fresh.trigger_range23=reach
        if status.source_generation22 then
            fresh.geometry22='A';fresh.needs_turn22=false;fresh.native_reach22=reach
            local selected=status.selected_action22
            if not selected or ws.template.actions[selected]~=action then selected=nil end
            if not selected then
                for name,proof in pairs(status.action_geometry22 or {}) do
                    if proof.action==action and ws.template.actions[name]==action then selected=name;break end
                end
            end
            local plan=mod._smart_melee_plan
            local same_plan=plan and plan.aim_action==action
            if not selected and same_plan then selected=plan.aim_action_name end
            fresh.selected_action22=selected or 'UNKNOWN'
            fresh.plan_generation22=status.plan_generation22 or (same_plan and plan.plan_generation22) or nil
            if mod._sms.target_event_next22 then
                mod._sms.target_event_next22('PREINPUT_VALIDATED',fresh,ws,now,'fresh-native-volume-and-first-surface')
            end
        end
        return fresh
    end
    -- The input callback can observe our native start before the orientation
    -- callback publishes its next frontier. Revalidate ONLY the previously
    -- owned target, with a receipt tied to the exact acknowledged transition.
    -- A new ray/volume observation is mandatory; no stale reach is rebased.
    function T:revalidate_owned_transition_next22(ctx,ws,now)
        local previous=self.previous
        local old=previous and previous.status
        local clock=mod.smart_time
        local generation=clock and clock:generation()
        local lock=mod._smart_melee_charge_lock
        local r=lock and lock.request21
        -- An initial idle root has the native unset timestamp. Only the
        -- existing exact accepted request + observed native windup may
        -- bridge this transition before the next orientation callback.
        local idle_start=previous and previous.owned==true and old and r and ctx and ws
            and previous.owner==ctx.unit and previous.template==ws.template
            and old.epoch22==(mod._intent_epoch or 0) and old.clock_generation22==generation
            and old.template22==ws.template and old.source_slot22==ws.slot
            and old.source_action22=='none' and old.source_context_id22==0
            and r.pre_initial140==true and r.pre_action21=='none'
            and r.pre_context21==old.source_context_id22
            and r.pre_start==old.source_start_t22
            and r.request_id21==previous.request_id22
            and r.input_source23=='melee_trigger' and lock.target19==old.unit
            and mod._sms.observe_owned_windup138
            and mod._sms.observe_owned_windup138(lock,ctx,ws,now)==true
        if not previous or previous.owned~=true or not old or not old.source_generation22
            or not previous.request_id22 or not ctx or previous.owner~=ctx.unit or not ws
            or previous.template~=ws.template or old.template22~=ws.template or old.source_slot22~=ws.slot
            or old.epoch22~=(mod._intent_epoch or 0) or generation==nil or old.clock_generation22~=generation
            or not finite26(now) or not finite26(previous.at) or now<previous.at or now-previous.at>.12
            or not finite26(old.source_at22) or now<old.source_at22 or now-old.source_at22>.18
            or not finite26(ws.action_start_t) or (not finite26(old.source_start_t22) and not idle_start)
            or ws.action_start_t<=old.source_start_t22
            or not fresh_context_r5(old.source_context_id22,ws.action_context_id146) then return nil end
        local timing=mod._sms.action_timing
        if not timing or not timing.native_elapsed21 or timing.native_elapsed21(ws,now)==nil then return nil end
        local plan=previous.plan
        local edge=plan and plan.first
        local name=plan and plan.aim_action_name or edge and edge.action_name
        local action=name and ws.template.actions[name]
        local expected=edge and (ws.action_name==edge.start_action or ws.action_name==name)
        local receipt=mod._smart_melee_request21
        local accepted=receipt and receipt.request_id21==previous.request_id22
            and receipt.input_source23=='melee_trigger' and receipt.template_ref==ws.template
            and receipt.epoch146==(mod._intent_epoch or 0) and receipt.decision_id22==old.decision_id22
            and receipt.action==name and receipt.pre_start==old.source_start_t22
            and receipt.pre_context21==old.source_context_id22
            and receipt.accepted_phases21 and receipt.accepted_phases21.hold==true
        local accepted_start=accepted
        local release=mod._smart_melee_last_intent
        if not accepted and release and release.event_id and release.request_id21==previous.request_id22
            and release.input_source23=='melee_trigger' and release.template_ref==ws.template
            and release.epoch146==(mod._intent_epoch or 0) and release.decision_id22==old.decision_id22
            and release.pre_start==old.source_start_t22 and release.pre_context==old.source_context_id22
            and release.action==name then accepted=true end
        -- If native start chose another source-backed windup, orientation may
        -- not have published a new frontier yet. Reuse the same reconciler
        -- only with the exact accepted start receipt; fresh geometry follows.
        local locked=mod._smart_melee_charge_lock
        if accepted_start and not expected and locked and locked.request21==receipt
            and locked.plan==plan and locked.target19==old.unit
            and mod._sms.reconcile_started_windup146 then
            local rebound=mod._sms.reconcile_started_windup146(ws,locked,now,ctx)
            if rebound then
                name=rebound.action_name;action=ws.template.actions[name]
                expected=rebound.source_action==ws.action_name
            end
        end
        local route=mod._smart_melee_chain_tx146
        if route and route.trigger_owned and route.request_id21==previous.request_id22
            and route.template_ref==ws.template and route.epoch==(mod._intent_epoch or 0)
            and route.target==old.unit and route.phase=='AWAIT_START'
            and route.pre_start==old.source_start_t22 and route.context_id==old.source_context_id22
            and finite26(route.last_native_start) and ws.action_start_t>route.last_native_start
            and finite26(route.step_deadline) and now<=route.step_deadline then
            local step=route.path and route.path[route.step]
            if step and step.to==ws.action_name then
                accepted=true;expected=true;name=route.goal;action=ws.template.actions[name]
            end
        end
        if not accepted or not expected or not action or action.kind~='sweep' then return nil end
        -- Apart from an actually observed start of the goal itself, the goal
        -- must still be a source-legal sweep from the current native root.
        if ws.action_name~=name then
            local probe=mod._sms.legal_root_probe_next22(ws,ctx,now)
            local legal=false
            for _,candidate in ipairs(probe and probe.actions or {}) do
                if candidate.action_name==name and candidate.action==action then legal=true;break end
            end
            if not legal then return nil end
        end
        local candidate={}
        for key,value in pairs(old) do candidate[key]=value end
        -- This temporary candidate is not permission. The validator now
        -- obtains an actual current first surface for exactly this same unit.
        candidate.source_generation22=nil;candidate.t=now
        local fresh=self:validate(ctx,ws,now,candidate,action)
        if not fresh or fresh.unit~=old.unit then return nil end
        local snapshot={schema=22,items={fresh},at=now,time_domain='main',player=ctx.unit,
            template=ws.template,template_name=ws.template_name,slot=ws.slot,
            source_action=ws.action_name,source_start_t=ws.action_start_t,source_context_id=ws.action_context_id146,
            epoch=mod._intent_epoch or 0,clock_generation=generation,generation=old.source_generation22,
            reticle_distance=old.reticle_distance22}
        fresh.source_kind22='OWNED_TRANSITION_FRESH_FIRST_SURFACE'
        local rebound=mod._sms.primary_target_next22(snapshot,ws,ctx,now)
        if not rebound or rebound.unit~=old.unit or rebound.geometry22~='A' then return nil end
        rebound.transition_request_id22=previous.request_id22
        return rebound,action
    end
    -- Retain the victim of the accepted request across a rival sensor
    -- nomination. This is only a proposal. validate and commit both require
    -- fresh contact with the actual sweep, including LOS, range and hostiles.
    function T:windup_target143(ctx,ws,now,status,lock)
        local prev=self.previous
        local old=prev and prev.status
        local request=lock and lock.request21
        if not old or not old.unit or not old.source_generation22 or not request
            or not prev.owned or prev.owner~=ctx.unit or prev.template~=ws.template
            or not finite26(prev.at) or now<prev.at or now-prev.at>.12
            or not prev.request_id22 or request.request_id21~=prev.request_id22
            or request.input_source23~='melee_trigger' or lock.target19~=old.unit
            or not HEALTH_ALIVE[old.unit] or not lock.edge or lock.edge._sms_special_lane
            or lock.charge26 or (lock.kind~='light' and lock.kind~='heavy')
            or not mod._sms.same_owned_windup138(lock,ctx,ws)
            or not mod._sms.primary_context_valid_next22(old,ws,ctx,now) then return status end
        return old
    end
    function T:_request(ctx,ws,now,physical,service,training)
        self.plan_reason142=nil
        self.offensive_scope16=nil
        self.manual_primary_passthrough18=nil
        self.proposal22=nil;self.proposal_ws22=nil;self.proposal_at22=nil
        if mod._sms.observe_charge_lifecycle138 then mod._sms.observe_charge_lifecycle138(ctx,ws,now) end
        local last=mod._smart_melee_primary_next22
        if last and mod._sms.primary_context_valid_next22
            and mod._sms.primary_context_valid_next22(last,ws,ctx,now) then
            self.proposal22=last;self.proposal_ws22=ws;self.proposal_at22=now
        end
        if not self:enabled() then return self:deny('disabled') end
        if not ctx or not ctx.unit or not ws or not ws.melee or ws.slot~='slot_primary' then return self:deny('not-melee') end
        if not physical or physical.known137==false or (ws and ws.action and physical.known137~=true) then return self:deny('physical-input-unknown') end
        local primary=physical.lmb==true or physical.lmb_hold==true or physical.lmb_release==true
        if physical.rmb or physical.rmb_pressed or physical.special or physical.special_hold or physical.special_release then
            self.previous=nil;return self:deny('manual-guard-or-special')
        end
        -- Core samples physical controls before delegating to this helper.
        -- Sprint is still observed for diagnostics but is never canceled merely
        -- because the 360 sensor reports an enemy within four metres.
        local state=native_state(ctx)
        self:observe_native_state(ctx,ws,now,state)
        if physical.hard then
            self.previous=nil
            if state=='sprinting' then
                self.sprint.reason='manual-sprint-or-hard-override'
            end
            return self:deny('manual-override')
        end
        if not service or type(service.is_null_service)~='function' or service:is_null_service() then return self:deny('input-unavailable') end
        if training~=true and shared._current_mission_combat_state()~=true then return self:deny('not-combat') end
        if training==true and shared._training_counter_mode()~=true then return self:deny('not-training') end
        -- R19: in the native sprinting state ActionHandler runs first
        -- (update_weapon_actions) and starts a melee windup whose template
        -- sets allowed_during_sprint; any other queued weapon input ends
        -- sprint itself (_check_input peek_next_input). So sprint is no
        -- reason to wait: the ordinary path continues, and the plan's root
        -- windup and sweep must be sprint-admitted below, else the bounded
        -- Core sprint exit stays the fallback.
        local sprint19=false
        if state=='sprinting' then
            if primary then return self:deny('manual-sprint-primary') end
            sprint19=true
        end
        -- R11 3: native walking, dodging, sliding, jumping and falling all run
        -- update_weapon_actions, and ActionHandler._validate_action has no
        -- character-state gate (only sprint, lunge, exploding), so offense
        -- continues there. Stagger, grabs, ladders, interaction, lunge,
        -- resimulation and death still never start an attack.
        if not sprint19 and state~='walking' and state~='dodging' and state~='sliding'
            and state~='jumping' and state~='falling' then return self:deny('not-normal-state') end
        local busy=self:busy(now);if busy then return self:deny(busy) end
        -- R9: SmartAbilities asked for the next native chain window for an
        -- F/G it would use now (rejected only because this weapon action
        -- cannot be interrupted). Start or continue no offensive chain for
        -- that bounded lease; defense owners are not affected.
        local window_r9=mod._sa_window_request_r9
        if window_r9 and window_r9.unit==ctx.unit and type(now)=='number'
            and now>=window_r9.t and now<window_r9.until_t then
            return self:deny('ability-window-r9')
        end
        local existing=mod._smart_melee_charge_lock
        local phase=mod._sms.charge_phase139 and mod._sms.charge_phase139(existing,ctx,ws,now)
        if phase=='INPUT_RELINQUISHED' or phase=='OBSERVATION_ONLY' or phase=='INPUT_NOT_ADMITTED'
            or phase=='NATIVE_SCOPE_UNKNOWN' then return self:deny('existing-input-not-admitted') end
        local pending139=phase=='NATIVE_START_PENDING'
        local route=mod._sms.trigger_chain_owned18 and mod._sms.trigger_chain_owned18(ctx,ws,now)
        local owned
        if primary then
            -- Never acquire an existing manual native action. Only a current
            -- cache frame can negotiate a competing raw primary snapshot.
            local scope=self.frame_scope140
            if not scope or not scope.handler or not scope.cache or not scope.index then
                return self:deny('primary-frame-unavailable143')
            end
            local action=shared._current_action_settings(ws)
            local telemetry=mod._sms.swing_telemetry
            owned=phase=='EXISTING_COMMITMENT' or pending139
                or route~=nil
                or (telemetry and telemetry.owns_active_sweep_r8
                    and telemetry.owns_active_sweep_r8(ctx,ws,mod._intent_epoch,mod.smart_time)==true)
            if action and action.kind~='wield' and action.kind~='idle' and not owned then
                self.manual_primary_passthrough18=true
                return self:deny('manual-native-action143')
            end
        end
        local status=mod._sms.status(now,ws,ctx)
        local transition_action22
        local prior=self.previous
        local bridged=prior and prior.status
        if status and existing and status.unit~=existing.target19 and not primary and not route
            and phase=='EXISTING_COMMITMENT' then
            local retained=self:windup_target143(ctx,ws,now,status,existing)
            if retained~=status and existing.plan then
                local valid=self:validate(ctx,ws,now,retained,existing.plan.aim_action)
                if valid then status,transition_action22=valid,existing.plan.aim_action end
            end
        end
        -- Continue the *same* witnessed swing on another reachable opponent.
        -- Do not carry an aim target across a wall, or transplant special holds.
        if existing and phase=='EXISTING_COMMITMENT' and not primary and not route
            and existing.target19 and (not status or status.unit~=existing.target19)
            and existing.plan and existing.edge and not existing.edge._sms_special_lane
            and not existing.charge26 and existing.request21 and existing.request21.input_source23=='melee_trigger'
            and mod._sms.same_owned_windup138(existing,ctx,ws) then
            local attack=existing.plan.aim_action
            local replacement=status and self:validate(ctx,ws,now,status,attack)
            if replacement then
                existing.target19=replacement.unit
                existing.plan.context.status=replacement
                mod._sms.copy_target_proof_next22(existing.request21,replacement)
                status,transition_action22=replacement,attack
            end
        end
        if not status and prior and prior.owned==true and prior.owner==ctx.unit and prior.template==ws.template
            and prior.request_id22 and bridged and bridged.source_kind22=='OWNED_TRANSITION_FRESH_FIRST_SURFACE'
            and bridged.transition_request_id22==prior.request_id22 and now>=prior.at and now-prior.at<=.12
            and mod._sms.primary_context_valid_next22(bridged,ws,ctx,now) then
            -- A second input callback may still precede orientation. Reuse
            -- only the already rebound SAME native context within its fixed
            -- source TTL; the ordinary validator below casts fresh LOS again.
            status=bridged
        end
        if not status and prior and bridged and bridged.source_generation22~=nil
            and prior.owned==true and prior.owner==ctx.unit
            and prior.template==ws.template and finite26(prior.at) and now>=prior.at and now-prior.at<=.12
            and mod._sms.primary_context_valid_next22(bridged,ws,ctx,now) then
            local lock=mod._smart_melee_charge_lock
            local r=lock and lock.request21
            local edge=lock and lock.edge
            local timing=mod._sms.action_timing
            local current=shared._current_action_settings(ws)
            if lock and lock.owner137==ctx.unit and lock.simulation137~=nil
                and lock.simulation137==ws.action_simulation_generation
                and lock.clock_generation21==ws.clock_generation and lock.slot==ws.slot
                and current and current.kind=='windup' and lock.kind=='heavy' and edge and not edge._sms_special_lane
                and (edge.start_action==ws.action_name or lock.reconciled_native_start146==ws.action_name)
                and lock.target19==bridged.unit and r and r.request_id21==prior.request_id22
                and r.input_source23=='melee_trigger' and r.template_ref==ws.template and r.slot21==ws.slot
                and r.epoch146==(mod._intent_epoch or 0) and r.accepted_phases21 and r.accepted_phases21.hold==true
                and r.accepted_phases21.release~=true and finite26(r.pre_start) and finite26(ws.action_start_t)
                and ws.action_start_t>r.pre_start and fresh_context_r5(r.pre_context21,ws.action_context_id146)
                and timing and timing.native_attack_protocol146 then
                local valid,raw=timing.native_attack_protocol146(ws.template,edge.start_chain_key or 'start_attack',ctx)
                if valid==true and raw==ws.action_used_input146 then status=bridged end
            end
        end
        if not status and mod._sms.primary_target_next22 then
            status,transition_action22=self:revalidate_owned_transition_next22(ctx,ws,now)
        end
        self.proposal22=status;self.proposal_ws22=ws;self.proposal_at22=now
        if primary and not owned then
            local aim=sensor()
            local surface,unit,distance
            if aim and type(aim.smartmelee_manual_surface18)=='function' then
                surface,unit,distance=aim.smartmelee_manual_surface18(ctx.unit)
            end
            local combat=surface=='clear' and status and status.unit
                or surface=='hostile' and status and status.unit==unit
            if surface=='hostile' and not status and finite26(distance) then
                local envelope=mod.smartmelee_close_sensor_envelope14624
                    and mod.smartmelee_close_sensor_envelope14624(now)
                combat=envelope and envelope.template==ws.template and distance<=envelope.reach
            end
            if not combat then
                self.manual_primary_passthrough18=true
                mod._smart_melee_turn_intent_next6=nil
                return self:deny(surface=='mission-object' and 'manual-mission-object18' or 'manual-primary-outside-auto-scope18')
            end
        end
        if primary and physical.known137==true then
            self.offensive_scope16={owner=ctx.unit,template=ws.template,at=now,
                primary143=physical,frame143=self.frame139,epoch143=mod._intent_epoch or 0,
                slot143=ws.slot,action143=ws.action_name,start143=ws.action_start_t,
                context143=ws.action_context_id146,clock143=ws.clock_generation,
                simulation143=ws.action_simulation_generation}
        end
        -- The 360 sensor does NOT grant an off-FOV hit. When the camera has
        -- no native-sweep target, publish an ephemeral REACQUISITION INTENT
        -- from the already bounded Core scene sensor. SmartAiming alone
        -- arbitrates geometry, value, mouse ownership and camera rotation.
        local scene=not status and mod._sms.scene_snapshot(status,now)
        if not sensor() then return self:deny('aim-sensor-unavailable') end
        if sprint19 and (not status or not status.unit) then return self:deny('no-sprint-target') end
        if not status or not status.unit then
            local lock=mod._smart_melee_charge_lock
            if lock and mod._sms.observe_owned_windup138 then mod._sms.observe_owned_windup138(lock,ctx,ws,now) end
            mod._smart_melee_turn_intent_next6=nil
            local profile=get('smart_melee_profile14614','')
            local candidate=scene and scene.priority_unit
            local envelope=mod.smartmelee_close_sensor_envelope14624
                and mod.smartmelee_close_sensor_envelope14624(now)
            local candidate_in_reach_r11=false
            if not primary and candidate and envelope and envelope.template==ws.template
                and (profile=='rage' or profile=='semi_rage' or profile=='custom')
                and HEALTH_ALIVE and HEALTH_ALIVE[candidate] then
                local origin=shared._unit_position(ctx.unit)
                local pos=shared._unit_position(candidate)
                local dist=origin and pos and Vector3 and Vector3.distance(origin,pos)
                if finite26(dist) and dist>=0 and dist<=envelope.reach+.05 then
                    candidate_in_reach_r11=true
                    mod._smart_melee_turn_intent_next6={unit=candidate,player=ctx.unit,
                        template=ws.template,slot=ws.slot,epoch=mod._intent_epoch or 0,
                        at=now,phase='PREVIEW_ONLY_NO_NATIVE_ATTACK'}
                end
            end
            -- R11 3: name an enemy outside the view but inside native reach
            -- apart from "no enemy inside native reach at all" in the summary.
            return self:deny(candidate_in_reach_r11 and 'off-fov-reacquisition-owner-Aiming'
                or 'no-target-in-reach-r11')
        end
        mod._smart_melee_turn_intent_next6=nil -- native in-FOV status takes over
        -- Build through the SAME learner, chain planner and resource policy as LMB.
        if route and mod._sms.chain_recovery_handoff18 and mod._sms.chain_recovery_handoff18(route,ctx,ws,status,now) then
            route=nil
        end
        local tx=route
        local continuing=tx and tx.target==status.unit
        local current=shared._current_action_settings(ws)
        -- Let a released native guard end before creating new automatic
        -- offense. An already owned, parser-backed route still settles normally.
        if not continuing and current and current.kind=='block' then
            return self:deny('native-guard-release')
        end
        local locked=mod._smart_melee_charge_lock
        local windup_lock=not continuing and current
            and (current.kind=='windup' or current.kind=='block_windup')
            and locked and locked.template_name==ws.template_name and locked.slot==ws.slot
            and locked.target19==status.unit and locked.edge and locked.plan
            and (locked.kind=='light' or locked.kind=='heavy')
            and finite26(locked.selected_t) and finite26(now) and now>=locked.selected_t
            and (not locked.request21 or (locked.request21.template_ref==ws.template
                and locked.request21.epoch146==(mod._intent_epoch or 0)))
            and (not locked.clock_generation21 or (mod.smart_time
                and locked.clock_generation21==mod.smart_time:generation()))
        local committed_plan, native_entry
        if pending139 then
            if existing.target19~=status.unit or not existing.plan or not existing.edge then
                return self:deny('committed-target-changed')
            end
            committed_plan=existing.plan
        end
        if ws.action and current and (current.kind=='windup' or current.kind=='block_windup')
            and not continuing and mod._sms.observe_owned_windup138 then
            if not locked or not mod._sms.observe_owned_windup138(locked,ctx,ws,now) then
                return self:deny('native-windup-identity-unverified')
            end
            if locked.target19~=status.unit or HEALTH_ALIVE[locked.target19]==false then
                return self:deny('committed-target-changed')
            end
        end
        if windup_lock then
            local key=locked.edge.chain_key or (locked.kind=='heavy' and 'heavy_attack' or 'light_attack')
            if locked.edge._sms_special_lane and not locked.edge.chain_key then key=key..'_special' end
            local _,entry=shared._chain_wait(ws,key,now,locked.edge.action_name)
            if (not entry or (locked.edge.start_action and locked.edge.start_action~=ws.action_name))
                and mod._sms.reconcile_started_windup146 then
                -- Resolve the actual native branch before the fresh geometry
                -- check; the executor uses the same canonical reconciler.
                local rebound=mod._sms.reconcile_started_windup146(ws,locked,now,ctx)
                if rebound then
                    _,entry=shared._chain_wait(ws,rebound.chain_key,now,rebound.action_name)
                else
                    return self:deny('native-windup-branch-unverified')
                end
            end
            native_entry=entry
            if entry and locked.plan.aim_action==ws.template.actions[locked.edge.action_name]
                and (not locked.edge.start_action or locked.edge.start_action==ws.action_name) then
                committed_plan=locked.plan
            end
        end
        if phase=='EXISTING_COMMITMENT' and not committed_plan then
            return self:deny('native-windup-branch-unverified')
        end
        local plan,reason
        if continuing then
            local action=ws.template.actions[tx.goal]
            plan={first={action_name=tx.goal},aim_action=action,aim_action_name=tx.goal}
        elseif committed_plan then
            -- Keep the admitted native continuation even when a fresh
            -- forecast is unavailable or the cooperative planner times out.
            -- This is a plan choice only; fresh geometry, ownership and the
            -- executor's native admission still control every input.
            plan=committed_plan
        else
            plan,reason=mod._sms.update_plan(ws,status,now)
        end
        local charge26=mod._sms.power_charge26
        local saved26=not continuing and not committed_plan and charge26 and charge26.saved_plan(ws,status,now)
        if saved26 then plan=saved26 end
        if not plan or not plan.first or not plan.aim_action then
            self.plan_reason142=reason
            if reason then
                local reasons=self.plan_reasons142 or {}
                self.plan_reasons142=reasons
                reasons[reason]=(reasons[reason] or 0)+1
            end
            if sprint19 then self.sprint.reason='no-legal-sprint-plan';return self:deny('no-legal-sprint-plan') end
            return self:deny('no-plan')
        end
        local sprint_exit19=false
        if sprint19 then
            -- R19: a new root windup, the first sweep and the aimed sweep
            -- must all be admitted in sprint by the native ActionAvailability
            -- rules; an owned windup or route continues on its sweeps.
            local timing=mod._sms.action_timing
            local admit=timing and timing.sprint_action_readiness146
            local first=plan.first
            local actions=ws.template.actions
            local owned19=continuing or committed_plan
            local start=not owned19 and first.start_action and actions[first.start_action]
            local sweep=first.action_name and actions[first.action_name]
            if not admit or (not owned19 and not start)
                or (start and admit(ws,ctx,start,now)~=true)
                or (sweep and admit(ws,ctx,sweep,now)~=true)
                or admit(ws,ctx,plan.aim_action,now)~=true then
                sprint_exit19=true
            end
        end
        -- The native ActionHandler can remain locked by sprint_ready_up_time
        -- after character_state has already transitioned back to walking.
        -- sprint_ready_up_time applies in every non-sprint state (R11 3).
        if self.sprint.last_state~='sprinting' and self.sprint.last_state~=nil
            and self.sprint.weapon==ws.template then
            local timing=mod._sms.action_timing
            if timing and timing.sprint_action_readiness146 then
                local ready,reason=timing.sprint_action_readiness146(ws,ctx,plan.aim_action,now)
                if ready~=true and ws.action then return self:deny(reason or 'native-sprint-ready-unknown') end
            end
        end
        -- Preserve the executor's existing native branch reconciliation and
        -- P3 pending lifecycle. Only the original missing-edge cleanup is
        -- needed here; do not erase another transaction's lock.
        if windup_lock and not native_entry then return self:deny('native-windup-branch-unverified') end
        if status.source_generation22 and mod._sms.bind_primary_action_next22 then
            mod._sms.bind_primary_action_next22(status,ws,ctx,now,plan.aim_action,
                plan.aim_action_name or plan.first.action_name,plan.plan_generation22)
        end
        local fresh,reason
        if transition_action22==plan.aim_action then fresh=status
        else fresh,reason=self:validate(ctx,ws,now,status,plan.aim_action) end
        if not fresh then
            local aim=sensor()
            if aim and aim.smartmelee_invalidate_next22 then aim.smartmelee_invalidate_next22(status,reason) end
            return self:deny(reason)
        end
        if sprint_exit19 then return self:sprint_exit_r19(ctx,ws,now,physical,fresh) end
        if sprint19 and not continuing and not committed_plan then
            self:sprint_event('SPRINT_NATIVE_ATTACK_R19',now,'allowed-during-sprint')
        end
        local previous=self.previous
        local owned=previous and previous.owned==true and previous.owner==ctx.unit
            and previous.template==ws.template and now>=previous.at and now-previous.at<=.25
        self.active={at=now,owner=ctx.unit,template=ws.template,template_name=ws.template_name,
            status=fresh,plan=plan,training=training==true,owned=owned==true,
            commitment139=(pending139 or phase=='EXISTING_COMMITMENT') and existing or nil,
            route141=continuing and tx or nil,
            request_id22=owned and previous.request_id22 or nil,
            primary143=primary and physical or nil,sprint19=sprint19 or nil,
            frame143=self.frame139,epoch143=mod._intent_epoch or 0,
            slot143=ws.slot,action143=ws.action_name,start143=ws.action_start_t,
            context143=ws.action_context_id146,clock143=ws.clock_generation,
            simulation143=ws.action_simulation_generation}
        self.previous=nil;self.reason='eligible'
        self.stats.eligible_frames=self.stats.eligible_frames+1
        return true
    end
    function T:request(ctx,ws,now,physical,service,training)
        local ok,result,reason=pcall(self._request,self,ctx,ws,now,physical,service,training)
        if ok then return result,reason end
        self.offensive_scope16=nil
        self.manual_primary_passthrough18=physical and (physical.lmb==true or physical.lmb_hold==true or physical.lmb_release==true)
        self.stats.errors=self.stats.errors+1
        if not self.error_t or now<self.error_t or now-self.error_t>=5 then
            self.error_t=now;mod:error('SMARTMELEE TRIGGER23 disabled this frame: %s',tostring(result))
        end
        return self:deny('validation-error')
    end
    function T:permission(now,owner,target)
        local a=self.active
        return self:enabled() and a~=nil and type(now)=='number' and now==now
            and now~=math.huge and now~=-math.huge and type(a.at)=='number'
            and a.at==a.at and a.at~=math.huge and a.at~=-math.huge
            and now>=a.at and now-a.at<=.12
            and (owner==nil or owner==a.owner) and (target==nil or target==a.status.unit)
            and not self:busy(now)
    end
    -- R11 9: a plan whose native combo staggers or kills this very attacker
    -- before its hit (Engine interrupt credit) removes that attack; the
    -- block the commit would delay is not needed for it. Measured from the
    -- commit, so a late start never extends the margin.
    local function interrupt_first_r11(plan,rec,now)
        local de=type(plan)=='table' and plan.decision_engine
        if type(de)~='table' or type(rec)~='table' or not rec.unit or rec.hard_disabler
            or de.precontact_risk146~='native-interrupt-before-incoming-r11'
            or de.incoming_unit_r11~=rec.unit or not HEALTH_ALIVE[rec.unit] then return false end
        local cut=tonumber(de.interrupt_t_r11)
        local left=shared._remaining_defense_tti14617 and shared._remaining_defense_tti14617(rec,now)
        if not finite26(cut) or not finite26(left) or cut<0 then return false end
        return cut+.10<left
    end
    -- R18 attack as defense: SmartDefense asks this before arming a block.
    -- Only the latest admitted plan (same player and weapon, at most .12 s
    -- old) whose native hit staggers or kills this attacker before its
    -- damage frame answers yes. Without a fresh plan the block proceeds.
    function T:interrupt_first_r18(rec,now,unit,template_name)
        local a=self.active or self.previous
        if type(a)~='table' or not unit or a.owner~=unit or a.template_name~=template_name
            or not finite26(now) or not finite26(a.at) or now<a.at or now-a.at>.12 then return false end
        return interrupt_first_r11(a.plan,rec,now)
    end
    function T:commit(ctx,ws,now,status,action,new_chain_key)
        if not self:permission(now,ctx.unit,status and status.unit) or self.active.template~=ws.template then
            return self:deny('permission-expired')
        end
        local ok,fresh,why=pcall(self.validate,self,ctx,ws,now,status,action)
        if not ok then self.stats.errors=self.stats.errors+1;return self:deny('commit-validation-error') end
        if not fresh then return self:deny(why or 'target-unavailable-at-commit') end
        local admission=self.active
        local lock=admission.commitment139
        if lock then
            local phase=mod._sms.charge_phase139(lock,ctx,ws,now)
            if lock~=mod._smart_melee_charge_lock
                or (phase~='NATIVE_START_PENDING' and phase~='EXISTING_COMMITMENT') then
                return self:deny('existing-input-not-admitted')
            end
        elseif admission.route141 then
            if mod._smart_melee_chain_tx146~=admission.route141 then
                return self:deny('native-route-owner-changed')
            end
        elseif shared._manual_attack_would_break_defense and
            shared._manual_attack_would_break_defense(ctx,ws,mod._summary and mod._summary.melee,now,new_chain_key) then
            if not interrupt_first_r11(admission.plan,mod._summary and mod._summary.melee,now) then
                return self:deny('attack-would-break-defense')
            end
            self.stats.interrupt_commit_r11=(self.stats.interrupt_commit_r11 or 0)+1
        end
        self.active.status=fresh
        if admission.primary143 then admission.commit_frame143=self.frame139 end
        self.stats.executor_frames=self.stats.executor_frames+1
        return true
    end
    function T:executed(result)
        local scope=self.frame_scope140
        if scope and scope.rollback_unconfirmed143==self.frame139 then
            return self:deny('rollback-unconfirmed')
        end
        if result==true and self.active then
            local a=self.active
            local claim=mod._sms_input_claim_next6
            -- A waiting executor result is not cache admission. Existing
            -- continuation stays owned, but cannot claim the physical edges.
            if a.primary143 and not a.owned and not (claim and claim.primary_admission143==a
                and claim.frame139==self.frame139) then return end
            self.active.owned=true
            local request=mod._smart_melee_request21
            local route=mod._smart_melee_chain_tx146
            if request and request.input_source23=='melee_trigger'
                and request.template_ref==self.active.template
                and request.decision_id22==self.active.status.decision_id22
                and request.accepted_phases21 and next(request.accepted_phases21) then
                self.active.request_id22=request.request_id21
            elseif route and route.trigger_owned and route.template_ref==self.active.template
                and route.target==self.active.status.unit and route.phase=='AWAIT_START' then
                self.active.request_id22=route.request_id21
            end
            self.stats.owned_input_frames=self.stats.owned_input_frames+1
        end
    end
    -- Cancel only a windup this trigger owned, via a presently legal native block.
    -- This never invents an attack release, touches physical LMB/RMB, or switches weapons.
    function T:cancel_if_owned(ctx,ws,now,physical,cache,lookup,index)
        local tx=mod._smart_melee_chain_tx146
        local p=self.previous
        local lock=mod._smart_melee_charge_lock
        local owned=mod._sms.same_owned_windup138 and mod._sms.same_owned_windup138(lock,ctx,ws)
        local neutral=type(physical)=='table' and physical.known137==true
            and physical.lmb==false and physical.lmb_hold==false and physical.lmb_release==false
            and physical.rmb==false and physical.rmb_pressed==false and physical.special==false
            and physical.special_hold==false and physical.special_release==false and physical.hard==false
        -- Loss of a target ends input ownership. It is not a request for
        -- a synthetic block which would cancel the native attack.
        local safety=self.reason=='attack-would-break-defense'
        local can_observe=neutral and self:enabled() and not self:busy(now) and not safety
        if tx then
            local observing=can_observe and mod._sms.observe_denied_route139
                and mod._sms.observe_denied_route139(ctx,ws,now)
            if not observing and mod._smart_melee_chain_tx146==tx then
                mod._sms.cancel_native_chain146('trigger-owner-lost',ws,now)
            end
        end
        -- This callback follows an actual failed admission. No validated hold
        -- will be written here: a prior HOLD lease cannot be replayed next frame.
        -- The valid existing plan is selected BEFORE new planning in _request.
        -- Readback remains separate from a real defense cancellation.
        self.previous=nil
        if mod._sms.relinquish_charge138 then mod._sms.relinquish_charge138(ctx,ws,now,self.reason) end
        if not owned or not safety or not neutral then return false end
        if not p or p.owned~=true or not ctx or p.owner~=ctx.unit or not ws or p.template~=ws.template or not ws.melee then return false end
        if type(physical)~='table' or physical.known137~=true or physical.lmb~=false
            or physical.lmb_hold~=false or physical.lmb_release~=false or physical.rmb~=false
            or physical.rmb_pressed~=false or physical.special~=false or physical.special_hold~=false
            or physical.special_release~=false or physical.hard~=false or self:busy(now) then return false end
        if now<p.at or now-p.at>.25 then return false end
        local current=shared._current_action_settings(ws)
        if not current or (current.kind~='windup' and current.kind~='block_windup') then return false end
        local receipt=mod._smart_melee_release_receipt46
        if receipt and receipt.template==ws.template_name and receipt.slot==ws.slot
            and receipt.epoch==(mod._intent_epoch or 0) and receipt.action==ws.action_name
            and receipt.start==ws.action_start_t and finite26(receipt.at) and now>=receipt.at
            and now-receipt.at<=1 and self:enabled() and (self.reason=='no-plan'
                or self.reason=='off-fov-reacquisition-owner-Aiming' or self.reason=='no-target-in-reach-r11'
                or self.reason=='native-windup-branch-unverified') then
            -- The previous release was already submitted. A next-plan denial
            -- is not a request for a synthetic block or another release.
            return false
        end
        local wait,entry=shared._chain_wait(ws,'block',now,'action_block')
        if not entry or type(wait)~='number' or wait>shared._fixed_step()*.8+.006 then return false end
        if not lookup.action_two_hold then return false end
        local ops={{key='action_two_hold',value=true}}
        if lookup.action_two_pressed then ops[#ops+1]={key='action_two_pressed',value=true} end
        if not shared._sms_batch_write_next6(cache,lookup,index,now,ws,ops) then return false end
        mod._smart_melee_guard_pulse={at=now,epoch=mod._intent_epoch or 0}
        -- Original raw attack/special values are already false in this lane.
        self.stats.cancels_requested=self.stats.cancels_requested+1
        shared._mark_injection('smart-melee-trigger-cancel')
        return true
    end
    mod.smartmelee_trigger_permission23=function(now,owner,target) return T:permission(now,owner,target) end
    function T:summary()
        local counts={};for k,v in pairs(self.stats) do counts[k]=v end
        local blocked={};for k,v in pairs(self.blocked) do blocked[k]=v end
        local plans={};for k,v in pairs(self.plan_reasons142 or {}) do plans[k]=v end
        local s=self.sprint
        local events={}
        for i=1,#s.events do
            local e=s.events[i]
            events[i]={stage=e.stage,at=e.at,reason=e.reason}
        end
        return {enabled=self:enabled(),active=self.active~=nil,reason=self.reason,stats=counts,blocked=blocked,plan_reasons=plans,
            sprint={detected=s.detected,exit_requests=s.exit_requests,
                exit_confirmed=s.exit_confirmed,native_started=s.native_started,
                contacts=s.contacts,server_effects=s.server_effects,reason=s.reason,events=events,
                exit_owner_contract='NEXT6 Core request / InputService._get / native walking ACK; LIVE unverified'},
            meaning='permission/executor counts are not native attacks or successful hits'}
    end
end
