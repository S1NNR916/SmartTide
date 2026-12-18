-- Responsibility: Input-to-ACK state machine, direct sweep recovery, charge and special post-policy
-- Refactored from SmartMeleeNativeChainSolver_08.lua, source lines 578-1107; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local lifecycle_stat146 = assert(mod._sms._lifecycle_stat146, "SmartMelee lifecycle stats missing")
    local lifecycle_finite146 = assert(mod._sms._lifecycle_finite146, "SmartMelee lifecycle finite missing")
    local native_slot_bool146 = assert(mod._sms._native_slot_bool146, "SmartMelee slot inspection missing")
    function mod._sms.special_lifecycle_snapshot146()
        local counters={}
        for k,v in pairs(mod._smart_melee_lifecycle_stats146 or {}) do counters[k]=v end
        local events={}
        for i,v in ipairs(mod._smart_melee_native_events146 or {}) do
            events[i]={stage=v.stage,weapon=v.weapon,action=v.action,at=v.at,
                generation=v.generation,owner_epoch=v.owner_epoch,native_start_t=v.native_start_t}
        end
        return {counters=counters,pending=mod._smart_melee_special_followup146~=nil,
            last=mod._smart_melee_special_lifecycle_last146,
            direct_pending=mod._smart_melee_direct_recovery146~=nil,
            direct_last=mod._smart_melee_direct_lifecycle_last146,
            events=events}
    end

    function mod._sms.is_crusher135(ws)
        return ws and ws.template_name=='powermaul_2h_p1_m2' and ws.template
            and ws.template.weapon_special_class=='WeaponSpecialExplodeOnImpactCooldown'
    end
    function mod._sms.special_pending136()
        return mod._smart_melee_special_post or mod._smart_melee_direct_pending146
            or mod._smart_melee_shock_pending137
    end
    function mod._sms.cancel_special_post135(reason, transient)
        local tx=mod._smart_melee_special_post
        local direct=mod._smart_melee_direct_pending146
        local shock=mod._smart_melee_shock_pending137
        -- Relinquish synthetic input separately from an already issued native observation.
        if transient and mod._physical_rmb_held==false and (tx or direct or shock) then return true end
        if tx then
            lifecycle_stat146(tx.crusher135 and 'crusher_activation_cancelled_unknown135' or 'activation_cancelled_unknown136')
            mod._sms.special_event146('ACTIVATION_CANCELLED_UNKNOWN',
                {template_name=tx.template_name},_now(),tx.special_action)
            mod._smart_melee_special_lifecycle_last146={stage='ACTIVATION_CANCELLED_UNKNOWN',
                template_name=tx.template_name,special_action=tx.special_action,reason=reason}
        end
        if direct then lifecycle_stat146('direct_cancelled_unknown136') end
        if shock then
            local sh=mod._shockmaul61
            if sh then sh.direct_cancelled137=(sh.direct_cancelled137 or 0)+1 end
        end
        mod._smart_melee_special_post=nil
        mod._smart_melee_direct_pending146=nil
        mod._smart_melee_shock_pending137=nil
        return false
    end
    function mod._sms.crusher_special_ready135(ws)
        if not mod._sms.is_crusher135(ws) then return true end
        local slot=ws.slot_component
        local tweak=ws.template.weapon_special_tweak_data
        local needed=tweak and tonumber(tweak.num_charges_to_consume_on_activation)
        local charges=slot and tonumber(slot.num_special_charges)
        local ctx=_local_player_ctx_raw()
        return mod._physical_rmb_held==false and not mod._smart_melee_special_post and not mod._smart_melee_special_followup146
            and not mod._smart_melee_force_normal_attack
            and slot and slot.special_active==false and needed and needed>0
            and charges and charges>=needed and ctx and ctx.unit and ws.slot
            and ws.action_name~='action_weapon_special'
            and lifecycle_finite146(ws.action_start_t)~=nil
            and lifecycle_finite146(ws.action_context_id146)~=nil
            and ws.clock_generation~=nil and ws.action_simulation_generation~=nil
    end
    function mod._sms.note_special_injected(ws, edge, now)
        if mod._sms.special_pending136() then return end
        local crusher=mod._sms.is_crusher135(ws)
        local crusher_ctx=_local_player_ctx_raw()
        if crusher and (mod._smart_melee_special_post or not crusher_ctx or not crusher_ctx.unit) then return end
        -- One monotonically increasing local generation per accepted injection;
        -- old ActionHandler snapshots cannot be correlated by action name.
        mod._smart_melee_special_generation146=(mod._smart_melee_special_generation146 or 0)+1
        if ws then
            local tn=tostring(ws.template_name or (ws.template and ws.template.name) or '')
            if tn:find('powermaul',1,true) then
                mod._shockmaul61=mod._shockmaul61 or {auto_inject=0,native_ack=0,unconfirmed=0}
                mod._shockmaul61.auto_inject=mod._shockmaul61.auto_inject+1
                mod._shockmaul61.last_auto_t=tonumber(now) or _now()
                if edge and edge._sms_special_behavior == 'direct'
                    and mod._sms.is_shock_maul_template({template_name=tn}) then
                    local injected_t = tonumber(now) or _now()
                    local buffer = mod._sms.special_input_buffer(ws, edge)
                    mod._shockmaul61.direct_issued137=(mod._shockmaul61.direct_issued137 or 0)+1
                    mod._smart_melee_shock_pending137={
                        template_name=tn, action_name=tostring(edge.action_name or ''),
                        slot146=ws.slot,
                        pre_action=ws.action_name, pre_start=ws.action_start_t,
                        injected_t=injected_t,
                        deadline_t=injected_t+math.max(0.40,math.min(0.72,buffer+0.35)),
                        epoch146=mod._intent_epoch or 0,
                    }
                end
            end
        end
        if not ws or not edge then return end
        mod._sms.special_event146('SPECIAL_INPUT_REQUESTED',ws,now,edge.action_name)
        if mod._smart_melee_direct_recovery146 then
            mod._smart_melee_direct_recovery146=nil
            lifecycle_stat146('direct_owner_cancel')
        end
        if mod._smart_melee_special_followup146 then
            mod._sms.clear_special_followup146('new_special')
        end
        local behavior = edge._sms_special_behavior
        if behavior=='direct' and not mod._smart_melee_shock_pending137 then
            local buffer=mod._sms.special_input_buffer(ws,edge)
            mod._smart_melee_direct_pending146={template_name=ws.template_name,slot146=ws.slot,
                action_name=edge.action_name,pre_action=ws.action_name,pre_start=ws.action_start_t,
                target_unit=mod._smart_melee_target_unit,
                issued_t=tonumber(now) or _now(),deadline=(tonumber(now) or _now())+math.max(.25,buffer+.25),
                epoch146=mod._intent_epoch or 0}
        end
        if behavior ~= "activation" and behavior ~= "mode_toggle" and behavior ~= "deactivation" then return end
        local actions = ws.template and ws.template.actions or {}
        local template_name = tostring(ws.template_name or (ws.template and (ws.template.name or ws.template.weapon_template)) or "")
        local moveset, moveset_count = mod._sms.runtime_moveset_signature(ws)
        local buffer = mod._sms.special_input_buffer(ws, edge)
        local special_action = actions[edge.action_name]
        local activation = type(special_action) == "table" and (tonumber(special_action.activation_time)
            or tonumber(special_action.total_time)) or 0
        activation = math.max(0, math.min(0.45, tonumber(activation) or 0))
        local ack_window = math.max(CFG.SMART_MELEE_SOLVER_SPECIAL_POST_ACK,
            buffer + CFG.SMART_MELEE_SOLVER_SPECIAL_ACK_GRACE + activation * (crusher and 1 or 0.50))
        ack_window = math.min(CFG.SMART_MELEE_SOLVER_SPECIAL_ACK_MAX, ack_window)
        if mod._sms.is_arc_maul_template({template_name = template_name}) then
            -- Arc p3 native toggle_special has activation_time=0.55 and total_time=1.3.
            -- Waiting just 1.10s caused false "no-useful-post-state" and reactivation loops.
            ack_window = math.max(ack_window, math.min(2.0,
                math.max(1.65, (tonumber(special_action and special_action.total_time) or 1.3) + 0.35)))
        end
        if behavior == "mode_toggle" and mod._sms.stance18 then
            mod._sms.stance18:attempt(template_name,tonumber(now) or _now())
        end
        mod._smart_melee_special_post = {
            crusher135=crusher==true,
            unit135=crusher_ctx and crusher_ctx.unit or nil,
            template135=ws.template,
            clock135=ws.clock_generation,
            sim135=ws.action_simulation_generation,
            pre_context135=ws.action_context_id146,
            template_name = template_name,
            slot146 = ws.slot,
            behavior = behavior,
            injected_t = tonumber(now) or _now(),
            ack_deadline_t = (tonumber(now) or _now()) + ack_window,
            pre_action = ws.action_name,
            pre_moveset = moveset,
            -- Transonic mode is the native slot bit (true Dueller, false
            -- Slayer); the intended direction is its opposite.
            pre_mode18 = behavior=="mode_toggle" and type(mod._sms.transonic_runtime_mode)=="function"
                and mod._sms.transonic_runtime_mode({slot_mode_m02=native_slot_bool146(ws.slot_component)}) or nil,
            pre_moveset_count = moveset_count,
            -- Preserve UNKNOWN. Nil/uninitialized inventory state is not a
            -- known inactive mode and may not corroborate native activation.
            pre_active = native_slot_bool146(ws.slot_component),
            pre_charges = ws.slot_component and tonumber(ws.slot_component.num_special_charges) or nil,
            target146=mod._smart_melee_target_unit, epoch146=mod._intent_epoch or 0,
            special_action = edge.action_name,
            native_kind146=type(special_action)=='table' and special_action.kind or nil,
            -- The native activation begins AFTER the buffered input. Its frame clock
            -- is different from _now(), so compare only timestamps sampled by us.
            pre_action_start146=ws.action_start_t,
            pre_fixed146=ws.action_now_t,
            activation_duration146=type(special_action)=='table' and
                (tonumber(((behavior == "deactivation" or (behavior == "mode_toggle"
                    and ws.slot_component and ws.slot_component.special_active == true))
                    and special_action.deactivation_time) or special_action.activation_time)
                    or tonumber(special_action.total_time)) or nil,
            buffer_time = buffer,
        }
    end

    -- Verify a direct Shock Maul special by observing the real weapon-action state.
    -- The old activation counter cannot ACK a direct sweep, so it always showed zero.
    -- Direct melee specials are a native *attack*, not an instant buff ACK.
    -- Hold this transaction through its first real damage window so the
    -- executor cannot retrigger it as soon as ActionHandler reports a start.
    -- Native-start remains telemetry only: it NEVER proves hit or stagger.
    function mod._sms.direct_post146(ws,now)
        local tx=mod._smart_melee_direct_pending146
        if not tx then return false end
        if not ws or ws.template_name~=tx.template_name or not ws.melee
            or (tx.slot146~=nil and ws.slot~=tx.slot146)
            or (tx.epoch146~=nil and tx.epoch146~=(mod._intent_epoch or 0)) then
            mod._smart_melee_direct_pending146=nil;return false
        end
        if tx.target_unit and ((HEALTH_ALIVE and HEALTH_ALIVE[tx.target_unit]==false)
            or mod._smart_melee_target_unit~=tx.target_unit) then
            mod._smart_melee_direct_pending146=nil;return false
        end
        now=tonumber(now) or _now()
        if not now or now~=now or now==math.huge or now==-math.huge
            or now<tx.issued_t then mod._smart_melee_direct_pending146=nil;return false end
        local same=ws.action_name==tx.action_name
        -- The same action NAME can legitimately restart. Require a newly
        -- observed native action clock, including nil -> numeric transition.
        -- Equal old timestamps are never a new native ACK.
        local native_start=lifecycle_finite146(ws.action_start_t)
        local before_start=lifecycle_finite146(tx.pre_start)
        -- Action names are NOT unique native start evidence. A new observed
        -- clock is required even when the action switched names; a stale
        -- ActionHandler snapshot must never turn a request into a native ACK.
        -- Missing pre-press clock is UNKNOWN, not proof of a new generation.
        -- Re-observe until the bounded deadline; never grant a synthetic ACK.
        local restarted=native_start~=nil and before_start~=nil
            and native_start>before_start+0.000001
        if same and not restarted and not tx.start_unverified_noted146 then
            tx.start_unverified_noted146=true
            mod._sms.special_event146('DIRECT_START_UNVERIFIED',ws,now,tx.action_name)
        end
        if not tx.native_started146 then
            if same and restarted then
                tx.native_started146=true
                tx.native_start_t146=now
                tx.native_action_start146=ws.action_start_t
                lifecycle_stat146('direct_native_start')
                mod._sms.special_event146('DIRECT_NATIVE_START',ws,now,tx.action_name)
                mod._smart_melee_direct_ack146=(mod._smart_melee_direct_ack146 or 0)+1
            elseif ws.action_name~=tx.pre_action and not same then
                mod._smart_melee_direct_pending146=nil
                return false -- interrupted by another action, NOT a native hit
            elseif now<tx.deadline then
                return true
            else
                -- No native start: wait for a normal L/H instead of another
                -- unconfirmed special request. The current frame stays neutral.
                mod._smart_melee_direct_pending146=nil
                mod._smart_melee_force_normal_attack=true
                mod._smart_melee_force_normal_template=ws.template_name
                mod._smart_melee_plan_cache_key=nil;mod._smart_melee_plan_next_t=0
                return true
            end
        end
        local action=ws.template and ws.template.actions and ws.template.actions[tx.action_name]
        -- The phase advances only with native FIXED time. MAIN remains a
        -- watchdog; it cannot prove a damage window during a paused simulation.
        local scale=lifecycle_finite146(ws.time_scale) or 1
        if scale<=0 then scale=1 end
        local timing=mod._sms.action_timing
        local observed_elapsed=timing and timing.native_elapsed21 and timing.native_elapsed21(ws,now)
        if observed_elapsed==nil and ws.action==nil then observed_elapsed=math.max(0,now-tx.native_start_t146) end
        local watchdog_elapsed=math.max(0,now-tx.native_start_t146)
        local native_window=lifecycle_finite146(action and action.damage_window_end)
            or lifecycle_finite146(action and action.damage_window_start)
        local shout=action and action.kind=="weapon_shout" and lifecycle_finite146(action.shout_at_time)
        if shout then native_window=shout end
        local window_known=native_window and native_window>=0
        -- A duration without an actual damage window cannot confirm that
        -- the attack reached a contact-capable part of its native animation.
        local damage_end=window_known and native_window or 0.24
        -- ActionWeaponShout compares unscaled time_in_action directly.
        local hold=shout or math.max(0.12,math.min(2.0,damage_end))/scale
        if same and (observed_elapsed==nil or observed_elapsed<hold) and watchdog_elapsed<2.2 then
            return true -- do not interrupt before the native damage window
        end
        -- Only an action still running past its native damage window can
        -- produce window-reached evidence. An early interruption remains
        -- UNKNOWN; neither branch produces hit/miss evidence.
        if same and window_known and observed_elapsed and observed_elapsed>=hold and watchdog_elapsed<2.2 then
            lifecycle_stat146('direct_damage_window_observed')
            mod._sms.special_event146('DIRECT_WINDOW_OBSERVED',ws,now,tx.action_name)
            mod._smart_melee_direct_recovery146={
                template_name=ws.template_name,slot=ws.slot,
                epoch=mod._intent_epoch or 0,action_name=tx.action_name,
                native_action_start=ws.action_start_t,native_context146=ws.action_context_id146,window_seen_at=now,
                expires_at=now+2.2,
            }
        else
            lifecycle_stat146('direct_interrupted_or_unconfirmed')
        end
        -- Force one actual normal attack before considering another special.
        mod._smart_melee_direct_pending146=nil
        mod._smart_melee_force_normal_attack=true
        mod._smart_melee_force_normal_template=ws.template_name
        mod._smart_melee_plan_cache_key=nil;mod._smart_melee_plan_next_t=0
        return true -- replan next tick; never use this frame's stale special plan
    end

    function mod._sms.shock_direct_post137(ws, now)
        local tx=mod._smart_melee_shock_pending137
        if not tx then return false end
        now=tonumber(now) or _now()
        local tn=tostring(ws and ws.template_name or '')
        local sh=mod._shockmaul61 or {}
        if tn~=tx.template_name or (tx.slot146~=nil and ws.slot~=tx.slot146)
            or (tx.epoch146~=nil and tx.epoch146~=(mod._intent_epoch or 0))
            or now<tx.injected_t then
            sh.direct_cancelled137=(sh.direct_cancelled137 or 0)+1
            mod._smart_melee_shock_pending137=nil
            return false
        end
        local current=ws and ws.action_name
        local elapsed=_sd_weapon_action_elapsed(ws,now)
        if mod._sms.action_timing and mod._sms.action_timing.real_elapsed then
            elapsed=mod._sms.action_timing.real_elapsed(ws,elapsed)
        end
        -- The action clock is not guaranteed to share _now()'s epoch.
        -- A heuristic elapsed comparison cannot prove a new native start.
        local native_start=lifecycle_finite146(ws and ws.action_start_t)
        local previous_start=lifecycle_finite146(tx.pre_start)
        local started_after=native_start and previous_start
            and native_start>previous_start+0.000001
        if current==tx.action_name and started_after then
            sh.direct_started137=(sh.direct_started137 or 0)+1
            local native_action=ws and ws.template and ws.template.actions
                and ws.template.actions[tx.action_name]
            local native_window=lifecycle_finite146(native_action and native_action.damage_window_end)
                or lifecycle_finite146(native_action and native_action.damage_window_start)
            if native_action and native_action.kind=='sweep'
                and native_window and native_window>=0 then
                -- The shock watcher owns the START; the common read-only
                -- direct observer proves the later window/transition.
                lifecycle_stat146('direct_native_start')
                mod._sms.special_event146('DIRECT_NATIVE_START',ws,now,tx.action_name)
                mod._smart_melee_direct_recovery146={
                    template_name=tn,slot=tx.slot146,epoch=mod._intent_epoch or 0,
                    action_name=tx.action_name,native_action_start=ws.action_start_t,
                    native_context146=ws.action_context_id146,
                    native_start_at=now,native_window_end=native_window,
                    expires_at=now+2.2,
                }
            end
            mod:info('SMARTSHOCKMAUL137 native-start template=%s action=%s age=%s',
                tostring(tn),tostring(current),tostring(elapsed or '-'))
            mod._smart_melee_shock_pending137=nil
            return true -- ACKed native special, no second input this frame
        end
        if now < tx.deadline_t then return true end
        sh.direct_unconfirmed137=(sh.direct_unconfirmed137 or 0)+1
        mod:info('SMARTSHOCKMAUL137 unconfirmed template=%s requested=%s actual=%s elapsed=%.3f -> normal-attack-fallback',
            tostring(tn),tostring(tx.action_name),tostring(current or '-'),
            math.max(0,now-tx.injected_t))
        mod._smart_melee_shock_pending137=nil
        mod._smart_melee_force_normal_attack=true
        mod._smart_melee_force_normal_template=tn
        mod._smart_melee_plan_cache_key=nil
        mod._smart_melee_plan_next_t=0
        return false
    end

    function mod._sms.note_normal_attack_injected(ws, edge, now)
        -- A synthetic press is not proof of a NORMAL attack. In particular a
        -- native action can refuse an input on an expired chain, leaving the
        -- fallback empty. Keep special suppressed until a new native sweep is
        -- observed, and do not create a new transaction on repeated hold frames.
        if not mod._smart_melee_force_normal_attack then return end
        if mod._smart_melee_normal_pending146 then return end
        if not ws or not edge or (edge.kind ~= 'light' and edge.kind ~= 'heavy') then return end
        local t=tonumber(now) or _now()
        mod._smart_melee_normal_pending146={
            template_name=ws.template_name,expected_action=edge.action_name,
            previous_action=ws.action_name,previous_start=ws.action_start_t,
            emitted_t=t,epoch146=mod._intent_epoch or 0,
        }
    end

    -- A special input is a transaction: after the press, reread the ACTUAL runtime state.  Until a
    -- useful post-condition is visible, another special edge is suppressed.  If nothing useful
    -- appears within the bounded replication grace, special is removed from the candidate set until
    -- one normal L/H attack is committed. This is the Power Falchion/power-sword recursion guard.
    function mod._sms.special_post_policy(ws, now)
        now = tonumber(now) or _now()
        if not now or now~=now or now==math.huge or now==-math.huge then
            mod._sms.cancel_special_post135("invalid-clock",false)
            return false
        end
        local template_name = tostring(ws and (ws.template_name or (ws.template and (ws.template.name or ws.template.weapon_template))) or "")
        local arc_slot=template_name=="powermaul_p3_m1" and ws.slot_component
        if arc_slot and type(arc_slot.special_active)=="boolean" then
            local sample=mod._smart_melee_arc_observed146
            if not sample or sample.clock~=ws.clock_generation or sample.simulation~=ws.action_simulation_generation
                or sample.slot~=ws.slot then
                sample={clock=ws.clock_generation,simulation=ws.action_simulation_generation,
                    slot=ws.slot,active=arc_slot.special_active}
                mod._smart_melee_arc_observed146=sample
            elseif sample.active~=arc_slot.special_active then
                mod:info("SMARTMELEE ARC mode previous=%s active=%s charges=%s action=%s context=%s mode_start=%s reason=UNKNOWN",
                    tostring(sample.active),tostring(arc_slot.special_active),tostring(arc_slot.num_special_charges),
                    tostring(ws.action_name),tostring(ws.action_context_id146),tostring(arc_slot.special_active_start_t))
                sample.active=arc_slot.special_active
                mod._smart_melee_arc_quiet146=nil
            end
        else
            mod._smart_melee_arc_observed146=nil
            mod._smart_melee_arc_quiet146=nil
        end
        if mod._smart_melee_force_normal_attack
            and mod._smart_melee_force_normal_template ~= nil
            and mod._smart_melee_force_normal_template ~= template_name then
            mod._smart_melee_force_normal_attack = false
            mod._smart_melee_force_normal_template = nil
            mod._smart_melee_normal_pending146 = nil
        end
        if mod._smart_melee_force_normal_attack and ws then
            local baseline=mod._sms.normal_recovery17
            local current=ws.template and ws.template.actions and ws.template.actions[ws.action_name]
            local start=lifecycle_finite146(ws.action_start_t)
            local native=ws.slot_component
            local active=native and native.special_active
            if baseline and baseline.template==ws.template and baseline.slot==ws.slot
                and baseline.clock==ws.clock_generation and baseline.sim==ws.action_simulation_generation then
                -- A real replacement swing can differ from the expected edge.
                -- A later active -> consumed cycle is equally conclusive that
                -- a previous failed transaction no longer owns this weapon.
                if (start and baseline.start and start>baseline.start and current and current.kind=="sweep")
                    or (baseline.active==true and active==false) then
                    mod._smart_melee_force_normal_attack=false
                    mod._smart_melee_force_normal_template=nil
                    mod._smart_melee_normal_pending146=nil
                    mod._smart_melee_plan_cache_key=nil
                    mod._sms.normal_recovery17=nil
                elseif active==true then baseline.active=true end
            else
                mod._sms.normal_recovery17={template=ws.template,slot=ws.slot,clock=ws.clock_generation,
                    sim=ws.action_simulation_generation,start=start,active=active}
            end
        else mod._sms.normal_recovery17=nil end
        local direct_protect146=mod._sms.observe_direct_recovery146(ws,now)
        local suppress_followup146=mod._sms.observe_special_followup146(ws,now)
        local normal = mod._smart_melee_normal_pending146
        if normal then
            if normal.template_name ~= template_name or normal.epoch146 ~= (mod._intent_epoch or 0)
                or now < normal.emitted_t then
                mod._smart_melee_normal_pending146 = nil
            else
                local action = ws and ws.template and ws.template.actions
                    and ws.template.actions[ws.action_name]
                local current_clock=ws and lifecycle_finite146(ws.action_start_t)
                local old_clock=lifecycle_finite146(normal.previous_start)
                local fresh=ws and ws.action_name==normal.expected_action
                    and current_clock and old_clock
                    and current_clock>old_clock+0.000001
                if fresh and action and action.kind == 'sweep' then
                    mod._smart_melee_normal_pending146 = nil
                    mod._smart_melee_force_normal_attack = false
                    mod._smart_melee_force_normal_template = nil
                    mod._smart_melee_plan_cache_key = nil
                    mod._smart_melee_plan_next_t = 0
                elseif now - normal.emitted_t > 1.5 then
                    -- Timed out, but *do not* re-arm unconfirmed specials.
                    -- Retry a legal L/H when available; never replay a stale hold.
                    mod._smart_melee_normal_pending146 = nil
                end
            end
        end

        local tx = mod._smart_melee_special_post
        if not tx then return direct_protect146==true or suppress_followup146
            or mod._smart_melee_force_normal_attack == true end
        if not ws or tx.template_name ~= template_name
            or (tx.slot146~=nil and tx.slot146~=ws.slot)
            or (tx.epoch146~=nil and tx.epoch146~=(mod._intent_epoch or 0)) then
            mod._sms.cancel_special_post135("weapon-slot-epoch",false)
            return mod._smart_melee_force_normal_attack == true
        end

        if tx.crusher135 or tx.unit135 then
            local ctx=_local_player_ctx_raw()
            if not ctx or ctx.unit~=tx.unit135 or ws.template~=tx.template135
                or ws.clock_generation~=tx.clock135 or ws.action_simulation_generation~=tx.sim135 then
                mod._sms.cancel_special_post135('context-clock-changed',false);return false
            end
        end
        if now<(tonumber(tx.injected_t) or now) then
            mod._sms.cancel_special_post135('clock-regression',false);return false
        end
        local actions = ws.template and ws.template.actions or {}
        local moveset, moveset_count = mod._sms.runtime_moveset_signature(ws)
        local active = native_slot_bool146(ws.slot_component)
        local charges = ws.slot_component and tonumber(ws.slot_component.num_special_charges) or nil
        local native_action_running = ws.action_name == tx.special_action
        -- Native start evidence is the *new* ActionHandler clock, not merely
        -- a different action name. Stale observations after a slot change or
        -- parser delay must not unlock a powered follow-up.
        local native_clock146=lifecycle_finite146(ws.action_start_t)
        local previous_clock146=lifecycle_finite146(tx.pre_action_start146)
        local fresh_clock146=native_clock146 and previous_clock146
            and native_clock146>previous_clock146+0.000001
        local wave_primer146=tx.native_kind146=='activate_special'
            and (template_name=='forcesword_2h_p1_m1' or template_name=='forcesword_2h_p1_m2')
        local crowbar=template_name=="crowbar_p1_m1" and tx.behavior=="mode_toggle"
        if wave_primer146 or crowbar then
            local issued_fixed=lifecycle_finite146(tx.pre_fixed146)
            local current_fixed=lifecycle_finite146(ws.action_now_t)
            local range=NetworkConstants and NetworkConstants.action_context_id
            fresh_clock146=native_clock146 and issued_fixed and current_fixed
                and native_clock146>=issued_fixed-.000001 and native_clock146<=current_fixed+.000001
                and (previous_clock146 and native_clock146>previous_clock146+.000001
                    or tx.pre_action=='none' and tx.pre_action_start146==-math.huge)
                and range and type(tx.pre_context135)=='number'
                and ws.action_context_id146==math.index_wrapper(tx.pre_context135+1,range.max)
                and ws.action_used_input146=='weapon_extra_pressed'
        elseif tx.crusher135 or (tx.pre_context135~=nil and tx.native_kind146=='toggle_special') then
            -- ActionHandler.used_input comes from the native raw input queue.
            fresh_clock146=fresh_clock146 and ws.action_context_id146~=nil
                and ws.action_context_id146~=tx.pre_context135
                and ws.action_used_input146=='weapon_extra_pressed'
        end
        if native_action_running and not tx.native_seen146 and not fresh_clock146
            and not tx.start_unknown_reported146 then
            tx.start_unknown_reported146=true
            mod._sms.special_event146('ACTIVATION_START_UNVERIFIED',ws,now,tx.special_action)
        end
        if native_action_running and not tx.native_seen146 and fresh_clock146 then
            tx.native_seen146 = now
            tx.native_context135=ws.action_context_id146
            tx.native_fixed_start21=ws.action_start_t
            tx.native_time_scale21=tonumber(ws.time_scale) or 1
            tx.clock_generation21=ws.clock_generation
            mod._sms.special_event146('ACTIVATION_NATIVE_START',ws,now,tx.special_action)
            local scale = math.max(0.15, math.min(4, tonumber(ws.time_scale) or 1))
            local duration = math.max(0.08, math.min(1.8,
                tonumber(tx.activation_duration146) or 0.15)) / scale
            tx.ack_deadline_t = math.min((tonumber(tx.injected_t) or now) + 3.0,
                math.max(tonumber(tx.ack_deadline_t) or now, now + math.min(2.4, duration + 0.24)))
        end
        local useful_state = false
        if tx.behavior == "mode_toggle" then
            -- The native Transonic action (ActionToggleWeaponSpecial) changes
            -- inventory_slot_component.special_active, not necessarily the
            -- action graph descriptor. Its special windup's action_condition_func
            -- explicitly gates on this same native slot flag. Observe the
            -- transition only AFTER the matching native action was started;
            -- a cached planner mode or another weapon's buff is not evidence.
            if mod._sms.is_transonic_mode_template({template_name=template_name}) then
                -- Native toggles flip the bit read at their own start, so the
                -- intended mode is the opposite of pre_active (generic
                -- default_start included). A graph or descriptor change alone
                -- is no ACK: the unconditional graph lists both movesets.
                local expected=tx.pre_active==false and "dueller" or (tx.pre_active==true and "slayer" or nil)
                local native_toggle=tx.native_kind146=='toggle_special'
                    or tx.native_kind146=='toggle_special_with_block'
                local native_slot_changed=native_toggle and expected~=nil
                    and type(active)=='boolean' and active~=tx.pre_active
                local special_windup=actions.action_start_1_special
                local source_guarded=type(special_windup)=='table'
                    and type(special_windup.action_condition_func)=='function'
                -- The same observed native toggle instance: while it runs,
                -- its start, context and start snapshot; after it ended, only
                -- a later non-toggle action (or none) may carry the readback.
                local running=ws.template and ws.template.actions and ws.template.actions[ws.action_name]
                local running_kind=type(running)=='table' and running.kind or nil
                local same_native=tx.native_seen146~=nil and (native_action_running and ws.action
                    and ws.action_start_t==tx.native_fixed_start21 and ws.action_context_id146==tx.native_context135
                    and ws.action.special_active_at_start==tx.pre_active
                    or not native_action_running and running_kind~='toggle_special'
                        and running_kind~='toggle_special_with_block'
                        and (ws.action==nil or type(ws.action_start_t)=='number'
                            and type(tx.native_fixed_start21)=='number' and ws.action_start_t>tx.native_fixed_start21))
                -- Do not infer the mode from a target, a timer, or a
                -- synthetic ACK. Require a source-guarded native slot flip.
                useful_state=native_slot_changed and source_guarded and same_native and true or false
                if useful_state and mod._sms.stance18 then
                    mod._sms.stance18:ack(template_name,expected,now)
                end
            else
                -- Native ActionToggleWeaponSpecial (and WithBlock) modifies
                -- inventory_slot_component.special_active at its activation frame.
                -- A template can keep the same moveset while its active weapon
                -- effect changes. Treat that *observed* transition as native ACK;
                -- do not require an unrelated descriptor/hash change and never
                -- use resource spend alone as proof of a successful activation.
                local native_toggle=tx.native_kind146=='toggle_special'
                    or tx.native_kind146=='toggle_special_with_block'
                local active_changed=native_toggle
                    and type(active)=='boolean' and type(tx.pre_active)=='boolean'
                    and active~=tx.pre_active
                -- A native toggle's receipt is its own slot flip; an unrelated
                -- graph/hash change is no ACK for it. Only a non-toggle mode
                -- action keeps the observed graph change as its evidence.
                if native_toggle then useful_state=active_changed
                else useful_state=moveset_count > 0 and moveset ~= tx.pre_moveset end
            end
        else
            -- Activation ACK: prefer the explicit powered runtime flag. Charge-gated weapons may also
            -- acknowledge by consuming/resetting their runtime charge counter; this covers Arc-style
            -- implementations where special_active is delayed or represents the discharge window.
            local became_active = active == true and tx.pre_active == false
            local consumed_charge = tx.pre_charges ~= nil and charges ~= nil and charges < tx.pre_charges
            if tx.behavior == "deactivation" then
                useful_state = active == false and tx.pre_active == true
            else
                useful_state = became_active
                if consumed_charge and not became_active then tx.resource_spent146=true end
            end
        end

        -- A stale effect bit from another attack/owner is not an ACK for
        -- this input. Require the actual chosen action to have started.
        if tx.crusher135 then
            -- Require the same observed native activation or a directly observed
            -- transition. A charge alone is not evidence of the effect.
            useful_state=useful_state and tx.pre_charges~=nil and charges~=nil
                and charges<tx.pre_charges and native_action_running
                and ws.action_start_t==tx.native_fixed_start21
                and ws.action_context_id146==tx.native_context135
        end
        if wave_primer146 then
            -- The known-zero tier has no positive debit to prove. Only the
            -- exact admitted primer and observed inactive -> active transition
            -- can ACK it. No wave emission or damage follows from this flag.
            useful_state=useful_state and lifecycle_finite146(tx.pre_charges)~=nil
                and tx.pre_charges>=0 and native_action_running
                and ws.action_start_t==tx.native_fixed_start21
                and ws.action_context_id146==tx.native_context135
        end
        if template_name=="powermaul_p3_m1" and tx.native_kind146=="toggle_special" then
            useful_state=useful_state and native_action_running and ws.action
                and ws.action_start_t==tx.native_fixed_start21 and ws.action_context_id146==tx.native_context135
                and ws.action.special_active_at_start==tx.pre_active
        end
        if crowbar then
            -- A new branch name alone does not establish a mode change.
            useful_state=native_action_running and ws.action and type(active)=="boolean"
                and type(tx.pre_active)=="boolean" and active~=tx.pre_active
                and ws.action.special_active_at_start==tx.pre_active
                and ws.action_start_t==tx.native_fixed_start21 and ws.action_context_id146==tx.native_context135
            if useful_state and tx.native_seen146 then mod._sms.stance18:ack(template_name,active,now) end
        end
        if template_name=="saw_p1_m1" and tx.behavior=="mode_toggle" and useful_state and tx.native_seen146
            and type(active)=="boolean" then
            mod._sms.stance18:ack(template_name,active,now)
        end
        if useful_state and tx.native_seen146 then
            if template_name:find('powermaul',1,true) then
                mod._shockmaul61=mod._shockmaul61 or {auto_inject=0,native_ack=0,unconfirmed=0}
                mod._shockmaul61.native_ack=mod._shockmaul61.native_ack+1
            end
            mod:info("SMARTMELEE SPECIAL ack template=%s behavior=%s action=%s active=%s charges=%s moveset_changed=%s",
                template_name, tostring(tx.behavior), tostring(tx.special_action or "-"), tostring(active),
                tostring(charges or "-"), tostring(moveset_count > 0 and moveset ~= tx.pre_moveset))
            if template_name=="powermaul_p3_m1" and tx.behavior=="deactivation" then
                mod._smart_melee_arc_cooldown_t=now+CFG.SMART_MELEE_ARC_REACTIVATION_AFTER_OFF
                mod:info("SMARTMELEE ARC owned-off native_reason=manual_toggle action=%s context=%s charges=%s",
                    tostring(ws.action_name),tostring(ws.action_context_id146),tostring(charges))
            end
            -- Preserve an independently observed post-effect transaction.
            -- Its next stages require an actual, fresh native sweep and a
            -- subsequent native transition, not another planned input.
            mod._smart_melee_special_followup146={
                template_name=template_name,slot=ws.slot,epoch=mod._intent_epoch or 0,
                special_action=tx.special_action,ack_at=now,
                observed_active=active,effect_consumed=false,
                ack_action_start=ws.action_start_t,
                crusher135=tx.crusher135,
                expires_at=now+(tx.crusher135 and tonumber(ws.template.weapon_special_tweak_data.active_duration) or 3.0),
            }
            -- Force Greatsword activation only arms a server-owned wave proc.
            -- Native special_active becoming true is an ACK for the PRIMER,
            -- never an observed wave, hit, stagger or damage. The later sweep
            -- and actual contact require separately correlated telemetry.
            local wind_primer146=template_name=='forcesword_2h_p1_m1'
                or template_name=='forcesword_2h_p1_m2'
            if wind_primer146 then
                lifecycle_stat146('native_primer_ack')
                mod._sms.special_event146('NATIVE_PRIMER_ACK_WAVE_UNCONFIRMED',ws,now,tx.special_action)
            else
                lifecycle_stat146('native_effect_ack')
                mod._sms.special_event146('NATIVE_EFFECT_OBSERVED',ws,now,tx.special_action)
            end
            mod._smart_melee_special_lifecycle_last146={
                stage=wind_primer146 and 'NATIVE_PRIMER_ACK' or 'NATIVE_EFFECT_ACK',
                template_name=template_name,special_action=tx.special_action,
                observed_at=now,damage='UNKNOWN',contact='UNKNOWN',
                native_wave=wind_primer146 and 'UNKNOWN_SERVER_SIDE' or nil}
            mod._smart_melee_special_post = nil
            mod._smart_melee_plan_cache_key = nil
            mod._smart_melee_plan_next_t = 0
            return true
        end

        -- Native start alone is never an ACK. Once it really begins, allow
        -- enough game-scaled time for the special's source-defined activation
        -- moment. A late buffered start must not be marked failed mid-animation.
        -- Cap the extension so a missing native post-state cannot lock combat.
        if tx.native_seen146 and not native_action_running then
            -- A native toggle/activation sets its effect during fixed_update.
            -- The action can finish between two mod polls and its replicated
            -- inventory flag may arrive on the next fixed step. Give only an
            -- activation-time-proven, bounded post-finish readback window.
            -- Interruption before the source activation time still fails closed.
            local elapsed
            local timing21=mod._sms.action_timing
            -- A new ActionHandler start bounds when the previous action
            -- ended. Advancing MAIN after an interruption proves nothing.
            if timing21 and timing21.fixed_since21 and tx.native_fixed_start21
                and type(ws.action_start_t)=='number' and ws.action_start_t>tx.native_fixed_start21 then
                elapsed=ws.action_start_t-tx.native_fixed_start21
                if mod.smart_time and tx.clock_generation21
                    and tx.clock_generation21~=mod.smart_time:generation() then elapsed=nil end
            elseif ws.action==nil then elapsed=math.max(0,now-tx.native_seen146) end
            local scale=math.max(0.15,math.min(4,tonumber(tx.native_time_scale21) or tonumber(ws.time_scale) or 1))
            local activation=tonumber(tx.activation_duration146)
            local reached=elapsed and activation and activation>=0 and elapsed+0.04>=activation/scale
            if reached and not tx.native_end_grace146 then
                tx.native_end_grace146=math.min(tonumber(tx.ack_deadline_t) or now,
                    now+0.15)
            end
            if reached and tx.native_end_grace146 and now<tx.native_end_grace146 then
                return true -- no second special or unrelated attack during readback
            end
            -- Interrupted, or source-native effect never appeared after grace:
            -- never treat animation start or spent resources as an effect ACK.
            mod._sms.cancel_special_post135("native-interrupted-or-no-effect",false)
            mod._smart_melee_force_normal_attack = true
            mod._smart_melee_force_normal_template = template_name
            mod._smart_melee_plan_cache_key = nil
            mod._smart_melee_plan_next_t = 0
            return true
        end
        local deadline = tonumber(tx.ack_deadline_t)
            or ((tonumber(tx.injected_t) or now) + CFG.SMART_MELEE_SOLVER_SPECIAL_POST_ACK)
        if now < deadline then return true end

        mod._smart_melee_special_post = nil
        if template_name:find('powermaul',1,true) then
            mod._shockmaul61=mod._shockmaul61 or {auto_inject=0,native_ack=0,unconfirmed=0}
            mod._shockmaul61.unconfirmed=mod._shockmaul61.unconfirmed+1
        end
        if tx.behavior == "activation" and template_name:find("powersword",1,true) then
            mod._powersword_retry18={template=template_name,until_t=now+3.0}
        end
        mod._smart_melee_force_normal_attack = true
        mod._smart_melee_force_normal_template = template_name
        if tx.behavior == "activation" and mod._sms.is_arc_maul_template({template_name = template_name}) then
            -- A failed buffered activation must buy several seconds of normal L/H combat,
            -- not immediately queue a second special when the first fallback attack starts.
            mod._smart_melee_arc_cooldown_t = math.max(
                tonumber(mod._smart_melee_arc_cooldown_t) or 0, now + 3.0)
        end
        mod._smart_melee_plan_cache_key = nil
        mod._smart_melee_plan_next_t = 0
        mod:info("SMARTMELEE SPECIAL fallback template=%s action=%s reason=no-useful-post-state -> normal-L/H",
            template_name, tostring(tx.special_action or "-"))
        return true
    end


end
