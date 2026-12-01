-- Smart Family v4.7.10.47; original part 13, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    mod._v47_cancel_push = _clear_auto_push
    function _arm_auto_push(rec, kind, t, source, profile)
        if not rec or not rec.unit then return false end
        mod._auto_push_request = true
        mod._auto_push_request_t = t
        mod._auto_push_unit = rec.unit
        mod._auto_push_rec = rec
        mod._auto_push_kind = kind or "hound"
        mod._auto_push_armed_t = 0
        mod._auto_push_stage = kind == "counter" and "push" or nil
        mod._auto_push_source = kind == "counter" and source or nil
        mod._auto_push_mode = kind == "counter" and profile and profile.mode or nil
        mod._auto_push_follow_action = kind == "counter" and profile and profile.action_name or nil
        mod._auto_push_stage_t = 0
        return true
    end

    function _set_melee_counter_aim_hint(unit, follow_action, until_t, max_distance)
        mod._melee_counter_aim_unit = unit
        mod._melee_counter_aim_follow_action = follow_action
        mod._melee_counter_aim_until = tonumber(until_t) or 0
        if max_distance ~= nil then mod._melee_counter_aim_max_distance = tonumber(max_distance) end
    end

    function _clear_melee_counter_aim_hint()
        mod._melee_counter_aim_unit = nil
        mod._melee_counter_aim_follow_action = nil
        mod._melee_counter_aim_until = 0
        mod._melee_counter_aim_max_distance = nil
    end

    -- Read-only cross-mod hint for SmartAiming. It is valid only after this module has already
    -- created the native push input and only for a PROVEN direct damaging push-follow-up.
    -- It cannot choose a target, start RMB, start LMB, or turn a push-only weapon into an attack.
    mod.smartaim_melee_counter_hint = function(now)
        local t = tonumber(now) or _now()
        local ctx = _current_mission_combat_state() == true and _local_player_ctx()
            or (_training_counter_mode() and _local_player_ctx_raw() or nil)
        local ws = ctx and _weapon_state(ctx) or nil
        if not ws or not ws.melee then return nil end

        local unit = mod._melee_counter_aim_unit
        local follow_action = mod._melee_counter_aim_follow_action
        if unit ~= nil and follow_action ~= nil and t <= (mod._melee_counter_aim_until or 0) and HEALTH_ALIVE[unit] then
            local current = ws.action_name
            local current_settings = _current_action_settings(ws)
            if (current_settings and current_settings.kind == "push") or current == follow_action then
                -- V4.5.23: after push the original unit may have been knocked out of stab reach.
                -- Re-select every frame inside the ACTUAL follow-up reach +2m instead of hard-locking
                -- the pre-push unit. `preferred_unit` is advisory only; SmartAiming owns live geometry.
                local follow_settings = ws.template and ws.template.actions and ws.template.actions[follow_action] or nil
                return { unit = nil, preferred_unit = unit, follow_action = follow_action, stage = current, allow_select = true,
                    action_settings = follow_settings, weapon_template_name = ws.template_name,
                    max_distance = tonumber(mod._melee_counter_aim_max_distance) or 3.7,
                    engage_distance = mod._sms.engage_distance(follow_settings) }
            end
        end

        -- RMB Smart Melee v4.5.29: expose the first REAL damaging action on the current best
        -- look-ahead path. The first solver edge may itself be a power/rev special or a block-reset;
        -- aim therefore looks through setup edges to the attack they are preparing.
        local feature20 = get_mod("SmartMelee")
        local function aim_option20(key,default)
            if not feature20 or not feature20:is_enabled() then return false end
            local ok,value=pcall(feature20.get,feature20,key)
            if ok and value~=nil then return value end
            return default
        end
        local preview20 = aim_option20("smart_melee_aim19",true)==true
            and aim_option20("smart_melee_aim_lmb_only20",false)==false
        local trigger_preview23 = mod._melee_trigger23 and mod._melee_trigger23:enabled()
        if _opt("smart_melee_lmb_combo", true) and (mod._smart_melee_rmb_mode == true or preview20 or trigger_preview23) then
            -- NEXT22 acquisition must not need a target-bound full TTK plan
            -- before the first sensor pass. Probe the current source-legal
            -- normal frontier once; committed/cached actions are advisory only.
            -- No input, target scan, damage prediction or new owner is created.
            if type(mod._sms.legal_root_probe_next22)=='function' then
                local probe=mod._sms.legal_root_probe_next22(ws,ctx,t)
                if not probe then return nil end
                local status=mod._smart_melee_primary_next22
                if not status or not HEALTH_ALIVE[status.unit]
                    or not mod._sms.primary_context_valid_next22(status,ws,ctx,t) then status=nil end
                local selected=probe.first
                if status and status.selected_action22 then
                    for i=1,#probe.actions do
                        if probe.actions[i].action_name==status.selected_action22 then selected=probe.actions[i];break end
                    end
                end
                local plan=mod._smart_melee_plan
                local locked=mod._smart_melee_charge_lock
                local current=locked and _current_action_settings(ws)
                if locked and locked.plan and locked.edge and current
                    and (current.kind=='windup' or current.kind=='block_windup')
                    and locked.template_name==ws.template_name and status and status.unit==locked.target19 then
                    local key=locked.edge.chain_key or (locked.kind=='heavy' and 'heavy_attack' or 'light_attack')
                    if locked.edge._sms_special_lane and not locked.edge.chain_key then key=key..'_special' end
                    local _,entry=_chain_wait(ws,key,t,locked.edge.action_name)
                    if entry then plan=locked.plan end
                elseif not plan or not plan.context or plan.context.weapon_template~=ws.template
                    or plan.context.root_action~=ws.action_name or not status
                    or not plan.context.status or plan.context.status.unit~=status.unit then plan=nil end
                local action=plan and plan.aim_action or selected.action
                local name=plan and plan.aim_action_name or selected.action_name
                local range=action and mod._sms.reach20:action(action,ws.template)
                if not action or not name or not range then return nil end
                return {unit=nil,preferred_unit=status and status.unit,follow_action=name,stage='smart-solver',allow_select=true,
                    action_settings=action,weapon_template_name=ws.template_name,weapon_template=ws.template,
                    weapon_state_next22=ws,source_action22=ws.action_name,source_start_t22=ws.action_start_t,
                    source_context_id22=ws.action_context_id146,epoch22=mod._intent_epoch or 0,
                    clock_generation22=mod.smart_time and mod.smart_time:generation() or ws.clock_generation,
                    allowed_action_geometry22=status and status.action_geometry22,legal_root_actions22=probe.actions,
                    preview_only20=mod._smart_melee_rmb_mode~=true,native_attack_range20=range,
                    native_max_lh_range20=probe.max_reach,max_distance=math.max(range,probe.max_reach),
                    engage_distance=math.max(range,probe.max_reach)}
            end
            local status = mod._sms.status(t)
            local plan = mod._sms.update_plan(ws, status, t)
            -- HOTFIX24: aim and trigger observe the same committed move as input.
            local locked=mod._smart_melee_charge_lock
            local current=locked and _current_action_settings(ws)
            if locked and locked.plan and locked.edge and current and (current.kind=="windup" or current.kind=="block_windup")
                and locked.template_name==ws.template_name and status and status.unit==locked.target19 then
                local key=locked.edge.chain_key or (locked.kind=="heavy" and "heavy_attack" or "light_attack")
                if locked.edge._sms_special_lane and not locked.edge.chain_key then key=key.."_special" end
                local _,entry=_chain_wait(ws,key,t,locked.edge.action_name)
                if entry then plan=locked.plan;mod._smart_melee_plan=plan end
            end
            local action_name = plan and plan.aim_action_name or nil
            local action = plan and plan.aim_action or nil
            if action_name and action then
                local _,_,entries20=mod._sms.runtime_moveset_signature(ws)
                local max20,selected20=mod._sms.reach20:moveset(ws.template,entries20,action)
                -- The broad read-only planner keeps its preview shell; camera gets no shell.
                return { unit = nil, follow_action = action_name, stage = "smart-solver", allow_select = true,
                    action_settings = action, weapon_template_name = ws.template_name,
                    weapon_template = ws.template, preview_only20 = mod._smart_melee_rmb_mode ~= true,
                    native_attack_range20 = selected20, native_max_lh_range20 = max20,
                    max_distance = math.max(mod._sms.aim_distance(action),max20 or 0),
                    engage_distance = math.max(mod._sms.engage_distance(action),max20 or 0) }
            end
        end

        -- Legacy pre-counter assist remains available when Smart Melee mode is disabled.
        local source = _melee_block_source(ws, t)
        if source ~= "manual" then return nil end
        local profile = _melee_counter_profile(ws, t)
        if not profile or profile.mode ~= "push_attack" or not profile.action_name then return nil end
        local follow_settings = ws.template and ws.template.actions and ws.template.actions[profile.action_name] or nil
        return { unit = nil, follow_action = profile.action_name, stage = "manual-block", allow_select = true,
            action_settings = follow_settings, weapon_template_name = ws.template_name,
            max_distance = profile.aim_max_distance, engage_distance = mod._sms.engage_distance(follow_settings) }
    end

    -- HF14624: one read-only native melee reach envelope for autonomous
    -- close-threat PRE-ACQUISITION. No target, weapon switch, input or attack
    -- may be committed here. The actual planner rechecks the selected action.
    function mod.smartmelee_close_sensor_envelope14624(now)
        local feature=get_mod('SmartMelee')
        if not feature or not feature:is_enabled() or feature:get('smart_melee_trigger23')==false
            or feature:get('smart_melee_lmb_combo')==false then return nil end
        -- The pre-acquisition envelope is read-only; every enabled profile
        -- must be able to notice a local 360-degree threat. The Core/Aiming
        -- owner still decides whether to turn, defend or select a target.
        local ctx=_current_mission_combat_state()==true and _local_player_ctx()
            or (_training_counter_mode() and _local_player_ctx_raw() or nil)
        local ws=ctx and _weapon_state(ctx) or nil
        if not ws or not ws.melee or ws.slot~='slot_primary'
            or type(ws.template)~='table' or type(ws.template.actions)~='table'
            or not mod._sms or not mod._sms.reach20 then return nil end
        local identity=ws.template
        local cache=mod._smart_melee_close_envelope14624
        now=tonumber(now) or _now()
        if cache and cache.template==identity and cache.player==ctx.unit
            and now>=cache.time and now-cache.time<=0.12 then
            return cache.value
        end
        local _,_,entries=mod._sms.runtime_moveset_signature(ws)
        -- Pre-acquisition reads only native light/heavy moves for THIS
        -- equipped template. A prior plan from another weapon cannot inflate
        -- the sensor envelope or authorize a swing.
        local reach=mod._sms.reach20:moveset(ws.template,entries,nil)
        -- Before the first attack there may be no cached normal component:
        -- native IDLE has no action-table entry. Reuse the read-only, native
        -- root-resolved frontier rather than inventing a sweep or granting input.
        if not reach and ws.action_name=='none' and mod._sms.legal_root_probe_next22 then
            local probe=mod._sms.legal_root_probe_next22(ws,ctx,now)
            reach=probe and probe.max_reach
        end
        local value
        if type(reach)=='number' and reach==reach and reach>0 then
            -- Broadphase has a native 6m maximum; unlike a generic 4m
            -- ranged sensor this limit is NOT an attack reach grant.
            -- HF14625: a modest early-warning shell is ONLY for vision and
            -- camera pre-alignment. Never expose it as native melee reach:
            -- Trigger23/ActionHandler still enforce the action's true sweep.
            local native_reach=math.min(6,reach)
            local lead=math.min(0.80,math.max(0.45,native_reach*0.20))
            value={player=ctx.unit,reach=native_reach,
                detect_reach=math.max(4.0,math.min(6.8,native_reach+lead)),lead_m=lead,
                template=identity,template_name=ws.template_name}
        end
        mod._smart_melee_close_envelope14624={template=identity,player=ctx.unit,
            time=now,value=value}
        return value
    end

    -- Read-only bridge from a verified native block start to the camera hook.
    -- The normal attack trigger still owns every attack and sweep recheck.
    function mod.smartmelee_rear_counter14616(now,player)
        local ticket=mod._sms_rear_counter14616
        if not ticket then return end
        if player~=ticket.player or now<ticket.at or now>ticket.expires_at
            or (mod._intent_epoch or 0)~=ticket.epoch or not HEALTH_ALIVE[ticket.unit] then
            mod._sms_rear_counter14616=nil
            return
        end
        local domain=ticket.impact_domain or 'main'
        if mod.smart_time then
            -- Ticket freshness is MAIN; a native attack's impact advances on
            -- its source clock. A paused/missing gameplay clock cannot finish
            -- this gate merely because the camera callback's main time moved.
            local elapsed,why=mod.smart_time:elapsed(domain,ticket.impact_at,
                domain=='main' and now or nil,ticket.clock_generation)
            if elapsed==nil then
                if why=='stale-generation' then mod._sms_rear_counter14616=nil end
                return
            end
        elseif domain~='main' or type(ticket.impact_at)~='number'
            or ticket.impact_at~=ticket.impact_at or now<ticket.impact_at then return end
        if _current_mission_combat_state()~=true then return end
        local trigger=mod._melee_trigger23
        if not trigger or not trigger:enabled() or trigger:busy(now)
            or mod._physical_rmb_held or mod._sa_claw_focus
            or (mod._dodge_move_override and now<(mod._dodge_move_until or 0)) then return end
        local policy=mod.smart_survival14608
        local scan=mod._last_scan_t
        if not policy or type(scan)~='number' or not (now>=scan and now-scan<=.20) then return end
        local rec=mod._threat_cache and mod._threat_cache[ticket.unit]
        if not rec or rec.last_seen_t~=scan or rec.local_player14609~=player
            or rec.native_target_role14613=='ALLY_CONFIRMED' then return end
        local summary=mod._summary
        if policy.imminent_attack14616(mod._threat_ranked,now)~=false
            or policy.preparation(summary and summary.windup,now) then return end
        local ctx=_local_player_ctx()
        local ws=ctx and ctx.unit==player and _weapon_state(ctx)
        if not ws or ws.slot~='slot_primary' or ws.template~=ticket.weapon then
            mod._sms_rear_counter14616=nil
            return
        end
        local ude=ScriptUnit.has_extension(player,'unit_data_system')
        if not ude or type(ude.read_component)~='function' then return end
        local resimulating=ude.is_resimulating
        if resimulating==true or type(resimulating)=='function' and resimulating(ude) then return end
        local state=ude:read_component('character_state')
        if not state or state.state_name~='walking' then return end
        local _,_,entries=mod._sms.runtime_moveset_signature(ws)
        local reach=mod._sms.reach20:moveset(ws.template,entries)
        if not reach then return end
        return {ticket=ticket,ws=ws,reach=math.min(reach,4)}
    end

    function mod.smartmelee_rear_handoff14616(preview,status,now)
        if mod._sms_rear_counter14616~=preview.ticket or status.unit~=preview.ticket.unit then return end
        local ws=preview.ws
        local plan=mod._sms.update_plan(ws,status,now)
        local action=plan and plan.aim_action
        if not action or action.kind~='sweep' or not plan.aim_action_name then return end
        local reach=mod._sms.reach20:action(action,ws.template)
        if not reach or status.distance>reach then return end
        return {unit=status.unit,follow_action=plan.aim_action_name,stage='smart-solver',allow_select=false,
            action_settings=action,weapon_template=ws.template,weapon_template_name=ws.template_name,
            max_distance=math.min(4,reach),engage_distance=math.min(4,reach)}
    end

    -- Compatibility for SmartAiming v0.1.19 and any external diagnostics that still ask for the
    -- old knife-named hint. The returned semantics are generic as of v4.5.21.
    mod.smartaim_knife_hint = mod.smartaim_melee_counter_hint

    function _clear_auto_push(keep_counter_aim)
        mod._auto_push_request = false
        mod._auto_push_unit = nil
        mod._auto_push_rec = nil
        mod._auto_push_kind = nil
        mod._auto_push_armed_t = 0
        mod._auto_push_stage = nil
        mod._auto_push_source = nil
        mod._auto_push_mode = nil
        mod._auto_push_follow_action = nil
        mod._auto_push_stage_t = 0
        if keep_counter_aim ~= true then _clear_melee_counter_aim_hint() end
    end
end
