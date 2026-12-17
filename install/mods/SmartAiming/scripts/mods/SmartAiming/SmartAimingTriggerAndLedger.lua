-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 2828-3187
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _activation_ok = shared._activation_ok
    local _angle = shared._angle
    local _armor_type = shared._armor_type
    local _breed = shared._breed
    local _candidate_point = shared._candidate_point
    local _companion_owns_view = shared._companion_owns_view
    local _current_center_first_hits = shared._current_center_first_hits
    local _current_health = shared._current_health
    local _damage_cache_estimate = shared._damage_cache_estimate
    local _enemy_units = shared._enemy_units
    local _fire_input_allowed = shared._fire_input_allowed
    local _fire_note = shared._fire_note
    local _health_alive = shared._health_alive
    local _hook_camera = shared._hook_camera
    local _input_bool = shared._input_bool
    local _input_service = shared._input_service
    local _physical_hold = shared._physical_hold
    local _is_training_mode = shared._is_training_mode
    local _natural_weakspot = shared._natural_weakspot
    local _normalize = shared._normalize
    local _now = shared._now
    local _observe_shot = shared._observe_shot
    local _player_is_local_human = shared._player_is_local_human
    local _read_component = shared._read_component
    local _safe_extension_resimulating = shared._safe_extension_resimulating
    local _safe_setting = shared._safe_setting
    local _shot_first_hit = shared._shot_first_hit
    local _shot_snapshot = shared._shot_snapshot
    local _smart_penance_headshot_guard = shared._smart_penance_headshot_guard
    local _smartdefense_busy = shared._smartdefense_busy
    local _stop_fire_simulation = shared._stop_fire_simulation
    local _target_alive = shared._target_alive
    local _weapon_aim_profile = shared._weapon_aim_profile
    local _weapon_is_ranged = shared._weapon_is_ranged
    local mod = shared.mod
    local Component146=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput')
    -- Shared read-only safety/economy decision. Physical LMB never calls this
    -- as an input veto. Urgency always re-reads the Core cache, bypassing stale
    -- negative spread/DoT decisions without weakening native LOS or reach.
    function shared._dot_fire_decision146(unit,distance)
        local core=get_mod('SmartCombatCore')
        local rec=core and core._active and core._threat_cache and core._threat_cache[unit]
        local t=_now()
        local guard=mod._dot_guard146
        if guard then
            local wait,urgent,reason=guard:decision(unit,t,_current_health(unit),_health_alive(unit),rec,distance)
            if urgent and t>=(mod._dot_log146 or 0) then
                mod._dot_log146=t+2
                mod:info('SMARTDOT146 event=FINISH reason=%s distance=%s',reason,tostring(distance))
            end
            return wait,urgent,reason
        end
        local cycle=mod._fire_cycle
        return false,cycle and cycle.imminent146 and cycle.imminent146(rec,unit,t,distance) or false
    end
    -- HOTFIX14: one legal-shot decision for camera assist and BOTH native auto-
    -- trigger paths. Never independently infer shotgun readiness from clip>0.
    local FixedFrame = require('scripts/utilities/fixed_frame')
    local function legacy_control_clock18()
        local core=get_mod('SmartCombatCore')
        local clock=core and core.smart_time
        if clock and type(clock.generation)=='function' and type(clock.simulation_generation)=='function' then return clock end
    end
    function shared._legacy_release_owned18(receipt,handler)
        if not receipt or not receipt.component or receipt.handler~=handler
            or not handler then return false end
        local player, unit = shared._direct_local_context()
        if not player or handler._player ~= player or unit ~= receipt.player
            or not _health_alive(unit) then return false end
        local clock=legacy_control_clock18()
        if clock~=receipt.clock or (clock and (clock:generation()~=receipt.epoch
            or clock:simulation_generation()~=receipt.simulation)) then return false end
        local wa=_read_component(receipt.player,'weapon_action')
        local ext=ScriptUnit.has_extension(receipt.player,'weapon_system')
        local ok,fixed=pcall(FixedFrame.get_latest_fixed_time)
        if not ok or not ext or not Component146.primary_root_ack143(receipt,wa,ext,handler,fixed) then return false end
        local context=Component146.read_field146(wa,'action_context_id')
        local start=Component146.read_field146(wa,'start_t')
        if receipt.context==nil then receipt.context,receipt.start=context,start end
        return receipt.context==context and receipt.start==start
    end
    local FireGate = mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingFireGate')
    assert(FireGate and type(FireGate.new)=='function','SmartAimingFireGate missing')
    local fire_eligibility = FireGate.new({
        is_ranged=_weapon_is_ranged,
        alive=_health_alive,
        read_component=_read_component,
        current_weapon_template=WeaponTemplate.current_weapon_template,
        current_ammo_in_clips=Ammo.current_ammo_in_clips,
        max_ammo_in_clips=Ammo.max_ammo_in_clips,
        native_shoot_input_valid=function(unit,action_input,raw_input)
            -- Exact same native readiness oracle that Darktide bot shooting uses.
            -- Avoid timers based on animation or guesses about remaining shells.
            local ok_ext,weapon_ext=pcall(ScriptUnit.has_extension,unit,'weapon_system')
            if not ok_ext or not weapon_ext or type(weapon_ext.action_input_is_currently_valid)~='function' then return false end
            local ok_time,fixed_t=pcall(FixedFrame.get_latest_fixed_time)
            if not ok_time or type(fixed_t)~='number' then return false end
            local ok_ready,valid=pcall(weapon_ext.action_input_is_currently_valid,weapon_ext,
                'weapon_action',action_input,raw_input,fixed_t)
            return ok_ready and valid==true
        end,
    })
    function _fire_ready(unit, template_name)
        local ready,reason,weapon=fire_eligibility(unit,template_name)
        local wa=_read_component(unit,'weapon_action')
        mod._fire_weapon=wa and tostring(wa.template_name) or '-'
        mod._fire_action=wa and tostring(wa.current_action_name) or '-'
        -- NEXT67: staff-specific and generic synthetic LMB share the same
        -- native primary cost and SmartOverloads/fallback admission contract.
        if ready and wa and tostring(wa.template_name or ''):find('forcestaff_',1,true)==1 then
            local yes,why=false,'staff_gate_unavailable'
            if type(shared._staff_primary_permit)=='function' then
                local ok,allowed,detail=pcall(shared._staff_primary_permit,unit,wa)
                yes=ok and allowed==true
                why=ok and detail or 'staff_gate_error'
            end
            if not yes then
                ready=false
                reason='staff_auto_peril67:'..tostring(why)
                if _now()>=(mod._staff_peril67_next_log or 0) then
                    mod._staff_peril67_next_log=_now()+6
                    mod:info('SMARTSTAFF67 primary-veto=%s weapon=%s action=%s',
                        tostring(why),mod._fire_weapon,mod._fire_action)
                end
            end
        end
        mod._fire_gate_last_reason=reason or 'ready'
        return ready,reason,weapon
    end

    function _rear_front_pending143(target)
        return target and target.rear360==true
            and (target.rear_handoff_phase146~='VALIDATED_FRONT_HANDOFF'
                or target.tracking_only146==true or not target.rear_front_validated_at146)
    end

    function _fire_alignment(target, pos, fwd, snapshot)
        local _,player=shared._direct_local_context()
        if not player then return false,'native_targeting_unavailable' end
        -- A structurally visible but native-unverified actor is a tracking aid,
        -- never a fire permit (including predicted projectile trajectories).
        if target and target.tracking_only146 then return false,'native-target-unverified146' end
        if not target or not _target_alive(target.unit,target.objective) then return false, "no_target" end
        if _rear_front_pending143(target) then return false,'rear_front_handoff_pending143' end
        if not target.objective then
            local core=get_mod('SmartCombatCore')
            local dh=core and core.daemonhost_policy
            local breed=_breed(target.unit)
            if dh and dh.is_daemonhost(target.unit,breed) and not dh.target_allowed(target.unit,breed) then
                return false,'inactive_daemonhost'
            end
        end
        local alignment_profile146,alignment_plan146
        if not target.objective and shared._range_plan146 then
            local profile=snapshot or _weapon_aim_profile(player)
            if not profile or profile.template_name~=target.template_name then return false,'range_mode_changed' end
            if profile.mode and profile.mode.configuration_unobserved146 then return false,'active_configuration_unobserved146' end
            alignment_profile146=profile
            alignment_plan146=shared._range_plan146(profile)
            if alignment_plan146.acquisition_only29 then
                -- Discovery alone does not authorize a shot. A classified
                -- projectile may still obtain a CURRENT trajectory certificate
                -- from its existing owner below; unavailable actions cannot.
                local action=profile.damage_action
                if not profile.mode or profile.mode.family~='projectile'
                    or type(action)~='table'
                    or (action.kind~='spawn_projectile' and action.kind~='shoot_projectile')
                    or target.manual_center_ray146
                    or type(shared._projectile_fire_alignment)~='function' then
                    return false,'current_fire_range_unobserved29'
                end
            end
            if target.distance and target.distance>alignment_plan146.search then
                return false,'native_or_manual_range'
            end
        end
        if shared._projectile_fire_alignment and not target.manual_center_ray146 then
            local aligned,forecast=shared._projectile_fire_alignment(target,pos,fwd,_now(),alignment_profile146)
            if alignment_plan146 and alignment_plan146.acquisition_only29 then
                if aligned==true and type(forecast)=='table' then return true,nil,target.hit_zone end
                return false,'current_projectile_trajectory_unverified31'
            end
            if aligned~=nil then return aligned,aligned and nil or "projectile_alignment",target.hit_zone end
        end
        local ordinary_objective=target.objective and not target.corruptor
        local max_dist = tonumber(_safe_setting(ordinary_objective and "max_objective_distance" or "max_enemy_distance",
            ordinary_objective and 45 or 55)) or 55
        if alignment_plan146 then max_dist=alignment_plan146.search end
        local exact, _, actual_position, actual_zone = _current_center_first_hits(pos, fwd, target.unit, max_dist,target.objective,alignment_profile146)
        if not exact then return false, "los" end
        if target.objective then
            local profile=snapshot or _weapon_aim_profile(player)
            if not profile then return false,'OBJECT_DAMAGE_UNVERIFIED' end
            if profile.template_name=='forcestaff_p2_m1' then
                local distance
                if actual_position then
                    local ok,n=pcall(function()return Vector3.length(actual_position-pos) end)
                    if ok and type(n)=='number' and n==n and n>0 and n<math.huge then distance=n end
                end
                local ok,reason=mod._native_range136.objective_contact146(profile,distance)
                if not ok then
                    mod._objective_reach_reason146=reason
                    return false,reason
                end
            end
        end
        if target.destructible88 then
            if not (mod._destructible88 and mod._destructible88:fire_ok(target,pos,fwd)) then
                return false,'destructible88_current_safety'
            end
            return true,nil,actual_zone
        end
        if target.corruptor then
            if not mod._growth15:fire_ok(target,actual_zone) then return false,"growth-state-or-zone" end
            return true,nil,actual_zone
        end
        if not target.objective then
            local breed = _breed(target.unit)
            local wp=alignment_profile146 or snapshot or _weapon_aim_profile(player)
            if mod._headshots_for_weapon and mod._headshots_for_weapon(wp) then
                local allowed,reason=mod._headshot_fire_allowed(wp,breed,actual_zone)
                if not allowed then return false, reason, actual_zone end
                local spread_ok, spread_reason = _smart_penance_headshot_guard(player,target.unit,pos,fwd,max_dist,wp)
                return spread_ok, spread_ok and nil or spread_reason, actual_zone
            end
            local point=_candidate_point(target)
            if not point then return false,"alignment" end
            local desired=target.damage_estimate
            local actual
            if wp.pellet then
                -- A shell is evaluated as a footprint, not as one pellet at the reticle.
                -- At settled aim the previously evaluated footprint remains useful.
                local same_region=mod._fire_cycle.zone_ok(target.hit_zone,actual_zone,
                    _natural_weakspot(breed,target.hit_zone),_natural_weakspot(breed,actual_zone))
                if not same_region and target.guiding then
                    local shell_actual=mod._v45_pellet_damage and mod._v45_pellet_damage(player,target.unit,breed,
                        {point=actual_position,hit_zone=actual_zone,armor_type=_armor_type(target.unit,breed,actual_zone,"ranged"),distance=target.distance},wp)
                    if shell_actual and desired and mod._fire_cycle.zone_ok(target.hit_zone,actual_zone,false,false,
                        desired,shell_actual,_current_health(target.unit),false) then return true,nil,actual_zone end
                    local fov=(tonumber(_safe_setting("auto_fire_fov",0.35)) or 0.35)*RAD
                    if _angle(fwd,point-pos)>fov then _fire_note("zone_wait");return false,"alignment" end
                end
                return true,nil,actual_zone
            else
                actual=_damage_cache_estimate(player,target.unit,breed,
                    {hit_zone=actual_zone,armor_type=_armor_type(target.unit,breed,actual_zone,"ranged"),distance=target.distance},wp)
                if not desired then
                    desired=_damage_cache_estimate(player,target.unit,breed,
                        {hit_zone=target.hit_zone,armor_type=_armor_type(target.unit,breed,target.hit_zone,"ranged"),distance=target.distance},wp)
                end
            end
            if not mod._fire_cycle.zone_ok(target.hit_zone,actual_zone,
                _natural_weakspot(breed,target.hit_zone),_natural_weakspot(breed,actual_zone),
                desired,actual,_current_health(target.unit),wp.no_finesse) then
                _fire_note("zone_wait");return false,"alignment"
            end
            -- The current ray is already on the admitted target and in an equal/better
            -- economic region. Do not delay a useful shot to chase a skeleton node.

        end
        if not target.objective and not target.smart_melee and shared._dot_fire_decision146 then
            local wait=shared._dot_fire_decision146(target.unit,target.distance)
            if wait then return false,'dot_safe_wait146' end
        end
        return true, nil, actual_zone
    end

    function _direct_enemy19(player_unit,profile,pos,fwd,stage)
            fwd=fwd and _normalize(fwd)
            if not pos or not fwd then return nil,"camera" end
            if profile and profile.mode and profile.mode.configuration_unobserved146 then
                return nil,'active_configuration_unobserved146'
            end
            local distance=tonumber(_safe_setting("max_enemy_distance",55)) or 55
            if shared._range_plan146 and profile then distance=shared._range_plan146(profile).search end
            local unit,hit,zone
            local selected=mod._target
            -- A rear tracking owner is only a preview until the ordinary
            -- front scanner has verified that same live target. The fixed
            -- input hook can run immediately after the final rotation, before
            -- the next orientation callback validates the front handoff.
            local rear_owner143=stage~='manual_release' and selected and selected.rear360==true
            if rear_owner143 and (_rear_front_pending143(selected)
                or not profile or selected.template_name~=profile.template_name) then
                return nil,'rear_front_handoff_pending143'
            end
            if stage~='manual_release' and profile and profile.mode
                and profile.mode.family=='projectile'
                and selected and not selected.tracking_only146
                and not selected.objective and not selected.smart_melee
                and selected.template_name==profile.template_name and shared._projectile_fire_alignment then
                local aligned,forecast=shared._projectile_fire_alignment(selected,pos,fwd,_now(),profile)
                if aligned==false then return nil,'projectile_alignment' end
                if aligned and forecast then
                    -- Same native forecast used by the existing camera owner.
                    -- A predicted clear trajectory may aim ahead of the live body;
                    -- the current centre-ray path cannot certify that shot.
                    unit=selected.unit;zone=selected.hit_zone
                    hit=Vector3(forecast.impact_x,forecast.impact_y,forecast.impact_z)
                end
            end
            if not unit then unit,hit,zone=_shot_first_hit(pos,fwd,distance,nil,profile) end
            if not unit or not hit or not mod._fire_cycle.valid_zone(zone) then return nil,"wall_shield_or_miss" end
            if rear_owner143 and unit~=selected.unit then return nil,'rear_front_owner_changed143' end
            if not _health_alive(unit) then return nil,"not_live" end
            local breed,name,tags=_breed(unit)
            if not breed then return nil,"non_enemy" end
            local core=get_mod("SmartCombatCore")
            local dh=core and core.daemonhost_policy
            if (tags and tags.witch) or (dh and dh.is_daemonhost(unit,breed)) then
                if not (dh and dh.attackable(unit,breed)) then return nil,"inactive_daemonhost" end
            end
            local range=Vector3.length(hit-pos)
            if range>distance then return nil,'native_or_manual_range' end
            if mod._boss_burster97 and mod._boss_burster97.boss_blocked(unit,breed) then
                return nil,"target_invulnerable101" end
            if CLOSE_BURSTER_NAMES[name] and not (mod._boss_burster97 and
                mod._boss_burster97.burster_safe(unit,player_unit)) then
                return nil,"burster_team_danger97" end
            -- Refresh the local side relation. A friendly minion/companion never qualifies
            -- merely because it has a health extension or shares a breed class.
            local systems=Managers.state and Managers.state.extension
            local sides=systems and systems:system("side_system")
            local side=sides and sides.side_by_unit and sides.side_by_unit[player_unit]
            local lookup=side and side.enemy_units_lookup
            local hostile=false
            if type(lookup)=="table" and (lookup[unit]~=nil or not _is_training_mode()) then
                -- Native side relation lookup is O(1); do not rebuild a whole enemy
                -- list on every fixed input step. A live relation change wins now.
                hostile=lookup[unit]~=nil
            else
                -- Keep the existing Psykhanium/missing-side compatibility fallback.
                local enemies=_enemy_units(player_unit,pos)
                for i=1,#enemies do if enemies[i]==unit then hostile=true;break end end
            end
            if not hostile then return nil,"not_hostile" end
            if shared._weapon_admission63 and _safe_setting('smart_native_weapon_profiles62',true) then
                local candidate={unit=unit,distance=range,hit_zone=zone,
                    armor_type=_armor_type(unit,breed,zone,'ranged'),
                    disabler=tags and tags.disabler==true,
                    monster=tags and tags.monster==true,
                    captain=tags and (tags.captain==true or tags.cultist_captain==true)}
                local allowed,why=shared._weapon_admission63(player_unit,profile,candidate,stage or 'direct')
                if not allowed then return nil,why or 'native_weapon_range63' end
            end
            if mod._headshot_fire_allowed then
                local allowed,reason=mod._headshot_fire_allowed(profile,breed,zone)
                if not allowed then return nil,reason end
                local spread_ok, spread_reason = _smart_penance_headshot_guard(player_unit,unit,pos,fwd,distance,profile)
                if not spread_ok then return nil,spread_reason end
            end
            if shared._dot_fire_decision146 then
                local wait=shared._dot_fire_decision146(unit,range)
                if wait then return nil,'dot_safe_wait146' end
            end
            return unit,nil,zone,range,_armor_type(unit,breed,zone,"ranged"),hit,name
    end
    function _direct_trigger_candidate19(player_unit,pos,fwd,stage,profile)
        local wp=profile or _weapon_aim_profile(player_unit)
        local unit,reason,zone,range,armor,hit,name=_direct_enemy19(player_unit,wp,pos,fwd,stage)
        if not unit then return nil,reason end
        return {unit=unit,point_box=Vector3Box(hit),hit_zone=zone,hit_zone_lock=zone,
            node_name="__reticle_hit",point_group="fallback",kind="body",error=0,distance=range,
            objective=false,name=name,armor_type=armor,template_name=wp.template_name,
            manual_center_ray146=stage=='manual_release'}
    end
    -- HOTFIX146 bounded manual-camera / trigger decision trace. This log
    -- reports a REQUEST/VETO only; it is not a native shot or hit ACK.
    function mod._manual_fire_trace146(stage,reason,unit,target,t)
        if not _safe_setting('auto_fire',false) then return end
        local count=mod._manual_fire_trace_count146 or 0
        if count>=180 or t<(mod._manual_fire_trace_next146 or 0) then return end
        mod._manual_fire_trace_count146=count+1
        mod._manual_fire_trace_next146=t+0.80
        local wa=_read_component(unit,'weapon_action')
        local service=_input_service()
        local lmb=_input_bool(service,'action_one_hold') or _input_bool(service,'action_one_pressed')
        local rmb=_input_bool(service,'action_two_hold') or _input_bool(service,'action_two_pressed')
        local route=mod._trigger64_mode and mod._trigger64_mode(unit,false) or 'unknown'
        mod:info('SMARTMANUAL146 stage=%s reason=%s weapon=%s action=%s route=%s target=%s physical_lmb=%s physical_rmb=%s camera_release=%s auto_fire=%s native_start=UNVERIFIED',
            tostring(stage),tostring(reason or 'ok'),tostring(wa and wa.template_name or '?'),
            tostring(wa and wa.current_action_name or '?'),tostring(route),
            tostring(target and target.unit or 'none'),tostring(lmb==true),tostring(rmb==true),
            tostring(t<(mod._release_until or 0)),tostring(_safe_setting('auto_fire',false)))
    end

    function _maybe_auto_fire(target, cam_pos, cam_fwd, t, player_unit, profile)
        if not target then return end
        if target.tracking_only146 then
            _fire_note('structural-clear-fire-unverified146')
            return
        end
        -- HOTFIX85: once the user requests a weapon change, the render-frame
        -- target may not create fresh synthetic trigger tickets during handoff.
        if mod._wield_guard85 and mod._wield_guard85:active(t,player_unit) then return end
        -- UNKNOWN is not a synonym for SINGLE. During wield/ADS/reload or
        -- an unverified action graph, do not let legacy fabricate fire tickets.
        if not target.objective and not target.corruptor then
            profile=profile or _weapon_aim_profile(player_unit)
            local route=mod._trigger64_mode(player_unit,false,profile)
            if route~='legacy' then
                if route=='off' then _fire_note('native_cadence_unverified146') end
                return
            end
        end
        if not _safe_setting((target.objective and not target.corruptor) and "objective_auto_fire" or "auto_fire", target.objective == true and not target.corruptor) then
            _fire_note("disabled_by_setting")
            return
        end
        if mod._fire_ticket or mod._fire_observation or mod._fire_release_pending or t < (mod._next_fire_t or 0) then return end
        local activation19
        if target.objective and not target.corruptor then activation19=_activation_ok(true)
        else activation19=shared._trigger_activation_ok19() end
        -- _release_until only cedes CAMERA steering, not trigger ownership.
        if not activation19 then return end
        local service = _input_service()
        if not _fire_input_allowed(service) then _fire_note("input_blocked"); return end
        if _smartdefense_busy(t) or _companion_owns_view() then _fire_note("defense"); return end
        if _input_bool(service, "action_one_hold") or _input_bool(service, "action_one_pressed") then
            _fire_note("manual"); return
        end
        for _, name in ipairs(FIRE_MANUAL_ACTIONS) do
            if _input_bool(service, name) then _fire_note("manual"); return end
        end
        local ready, reason, template_name = _fire_ready(player_unit)
        if not ready then _fire_note(reason); return end
        local aligned, alignment_reason = _fire_alignment(target, cam_pos, cam_fwd, profile)
        if not aligned then
            _fire_note(alignment_reason)
            if target.objective then mod._stats.objective_fire_veto = mod._stats.objective_fire_veto + 1 end
            return
        end
        -- HOTFIX63: synthetic legacy trigger must obey the SAME native reach,
        -- target economy and forced-head rules as aim and direct/responsive paths.
        if not target.objective and not target.corruptor
            and shared._weapon_admission63 and _safe_setting('smart_native_weapon_profiles62',true) then
            local allowed,why=shared._weapon_admission63(player_unit,profile,target,'legacy')
            if not allowed then _fire_note('native_weapon63');return end
        end
        -- HOTFIX61: SMARTSPREAD57 had been wired ONLY to the responsive v49
        -- target callback. This legacy ticket path was firing unrestricted.
        -- Physical LMB, F/G and objectives are not gated by this addition.
        if not target.objective and not target.corruptor and mod._spread57
            and _safe_setting('smart_spread_gate56',true) then
            local breed,_,tags=_breed(target.unit)
            local ok,allowed,why=pcall(mod._spread57.allows,mod._spread57,{
                fresh=true,player=player_unit,target=target.unit,profile=profile,
                position=cam_pos,direction=cam_fwd,distance=target.distance,
                zone=target.hit_zone,now=t,requested=target,
                imminent=shared._dot_fire_decision146 and select(2,shared._dot_fire_decision146(target.unit,target.distance)) or false,
                disabler=target.disabler==true or (tags and tags.disabler==true),
                force_head=mod._headshots_for_weapon and mod._headshots_for_weapon(profile)==true,
            })
            if ok and not allowed then _fire_note('spread_wait');return end
            if not ok and not mod._spread61_legacy_error then
                mod._spread61_legacy_error=true
                mod:warning('SMARTSPREAD61 legacy-read-only fallback: %s',tostring(allowed))
            end
        end
        mod._fire_ticket = { unit=target.unit, objective=target.objective, corruptor=target.corruptor, player_unit=player_unit,
            template_name=template_name, deadline=t + CFG.FIRE_REQUEST_TTL, committed=false }
        _fire_note("requested")
        if target.manual_center_ray146 then
            mod._manual_fire_trace146('LEGACY_REQUESTED','current_ray_admitted',player_unit,target,t)
        end
    end

    function _cache_value(self, cache, index, name)
        local slot = self._action_lookup and self._action_lookup[name]
        local values = slot and cache and cache[slot]
        return values and values[index] == true or false, values
    end

    local _native_pressed_ready55
    local NativeLifecycle146
    -- Fixed-step reactive trigger. The original path remains for charged/burst/unknown
    -- weapons and registered objectives. Existing settings and physical input win.
    mod._trigger49_policy = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger")
    local Router64 = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartTriggerRouter")
    mod._trigger64_router = Router64.new(mod._trigger49_policy.supports)
    function mod._trigger64_mode(unit,objective,profile)
        if _safe_setting("auto_fire",true)~=true then return "off" end
        if objective==true then return "legacy" end
        return mod._trigger64_router:route(true,profile or _weapon_aim_profile(unit),false)
    end
    local function veteran_accuracy18()
        local advisor=get_mod('PenanceAdvisor')
        return advisor and advisor.veteran_accuracy_finish
    end
    local function responsive_weapon_owner(handler, unit, action_component)
        local player, registered_unit, targeting, physics = shared._direct_local_context()
        if not (targeting and physics and player == handler._player and registered_unit == unit) then return end
        local extension = ScriptUnit.has_extension(unit, "weapon_system")
        local read, native_handler, slot = mod._fire_cycle.native_weapon_owner(mod, unit, action_component,
            extension, handler, player, targeting, physics)
        if not read then return end
        return extension, native_handler, slot
    end

    mod._trigger49 = mod._trigger49_policy.new({
        require_request_provenance146=true,
        context=function(input)
            local self,service,cache,index=input.handler,input.service,input.cache,input.index
            if not self or not self._player or self._player~=mod._cached_player
                or not _player_is_local_human(self._player) then return nil end
            local unit=self._player.player_unit
            local ok_ext, ude = pcall(ScriptUnit.has_extension, unit, "unit_data_system")
            if not ok_ext or not ude then return nil end
            local ok_resimulating, resimulating = pcall(_safe_extension_resimulating, ude)
            if not ok_resimulating or resimulating then return nil end
            local press,pv=_cache_value(self,cache,index,"action_one_pressed")
            local hold,hv=_cache_value(self,cache,index,"action_one_hold")
            local release,rv=_cache_value(self,cache,index,"action_one_release")
            input.pv,input.hv,input.rv=pv,hv,rv
            local raw_press,kp=shared._physical_hold(service,'action_one_pressed')
            local raw_hold,kh=shared._physical_hold(service,'action_one_hold')
            local raw_release,kr=shared._physical_hold(service,'action_one_release')
            local primary=press or hold or release or raw_press or raw_hold or raw_release
                or _input_bool(service,"action_one_hold") or _input_bool(service,"action_one_pressed")
            local hard_manual=_cache_value(self,cache,index,"sprint")==true
                or _cache_value(self,cache,index,"sprinting")==true
            for _,name in ipairs(FIRE_MANUAL_ACTIONS) do
                hard_manual=hard_manual or _cache_value(self,cache,index,name) or _input_bool(service,name)
            end
            local manual=hard_manual or primary
            if manual then mod._single17=nil end
            local t=_now()
            local ready,reason,weapon=_fire_ready(unit)
            local saved=mod._frame_input
            mod._frame_input=service;mod._frame_enemy_active=nil;mod._frame_objective_active=nil
            local active=shared._trigger_activation_ok19()
            mod._frame_input=saved;mod._frame_enemy_active=nil;mod._frame_objective_active=nil
            local legacy=mod._fire_ticket or mod._fire_observation
            local profile=_weapon_aim_profile(unit)
            input.live_profile=profile
            local wa=_read_component(unit,'weapon_action')
            local action_name=Component146.read_field146(wa,'current_action_name')
            local action_start=Component146.read_field146(wa,'start_t')
            local action_context=Component146.read_field146(wa,'action_context_id')
            local action_used=Component146.read_field146(wa,'used_input')
            local clock = legacy_control_clock18()
            local native_now = clock and clock:now("fixed")
            local native_ok = type(native_now) == "number"
            local template_name = Component146.read_field146(wa, "template_name")
            local pending=mod._trigger49 and mod._trigger49.pending
            local weapon_ext, native_handler, slot
            if pending or profile and mod._trigger49_policy.supports(profile) then
                weapon_ext, native_handler, slot = responsive_weapon_owner(self, unit, wa)
            end
            local configured_auto=_safe_setting('auto_fire',true)==true
            local penance_offer,accuracy,penance_rounds,penance_auto
            local session=Managers.state and Managers.state.game_session
            local fixed_step=session and session.fixed_time_step
            local maximum = NetworkConstants.action_context_id.max
            local next_context = type(action_context) == "number" and action_context >= 0
                and action_context < math.huge and math.index_wrapper(action_context + 1, maximum) or nil
            local owner_context = {player = unit, handler = self, clock = clock,
                clock_generation = clock and clock:generation(),
                simulation_generation = clock and clock:simulation_generation(),
                targeting_epoch = mod._targeting_context_epoch18 or 0,
                session = session, slot = slot, template_name = template_name, weapon = weapon or template_name,
                weapon_extension = weapon_ext, weapon_handler = native_handler,
                action_name = action_name, native_now = native_now, action_start_t = action_start,
                action_component146 = wa, action_context146 = action_context, action_used_input146 = action_used}
            if pending and pending.penance_offer then
                accuracy=veteran_accuracy18()
                penance_offer=pending.penance_offer
                active=accuracy and accuracy.primary_pending(penance_offer,t)
            elseif not pending and not legacy and not mod._fire_release_pending and not manual then
                accuracy=veteran_accuracy18()
                if accuracy and accuracy.primary_settling and accuracy.primary_settling(unit,t) then
                    -- Keep this owner idle until the native shot and stat receipt converge.
                    active=false
                elseif accuracy and accuracy.primary_offer then
                    local auto_stop
                    if profile and profile.mode and profile.mode.cadence=='auto'
                        and accuracy.offer_ready and accuracy.offer_ready(unit,t) then
                        local ok,template=pcall(WeaponTemplate.current_weapon_template,wa)
                        auto_stop=ok and Component146.primary_auto_stop(template,profile.damage_action_name)
                    end
                    penance_offer,penance_rounds,penance_auto=
                        accuracy.primary_offer(unit,profile,wa,action_context,t,auto_stop,fixed_step)
                    active=active or penance_offer~=nil
                end
            end
            local ns=profile and profile.native_state
            local ads_root143=ns and ns.ads==true and ns.action
                and (ns.action.kind=='aim' or action_name=='none')
                and (ns.name=='ads' or ns.name=='ads_enter')
                and type(action_context)=='number' and type(action_start)=='number'
                and action_start>=0 and action_start<math.huge
            -- NEXT26: a confirmed native full-auto instance already owns its
            -- cadence. Starting another root action is not a HOLD permission.
            -- Recheck every identity before skipping that redundant preflight;
            -- the controller still checks ammo, safety, phase and a fresh ray.
            local observed_hold=pending and pending.native_seen
                and (pending.mode=='auto' or pending.mode=='single' or pending.mode=='burst')
                and mod._trigger49.handler==self and pending.player==unit
                and pending.weapon==weapon and profile and profile.mode
                and profile.mode.cadence==pending.mode and pending.mode_key==profile.mode_key
                and pending.action_name==profile.damage_action_name
                and pending.action_name==action_name
                and type(action_start)=='number' and action_start==pending.native_start_t
                and pending.before_action_component146==wa and pending.native_context146~=nil
                and action_context==pending.native_context146
                and native_ok and type(native_now)=='number' and native_now>=action_start
                and type(pending.request_main_t26)=='number' and t>=pending.request_main_t26
            -- New or manually started native actions remain manual. Only an
            -- identity-matched, acknowledged native owner can settle a competing
            -- primary edge, and the controller must still admit the fresh ray.
            if pending and not pending.native_seen and ((pending.before_action146=='none'
                and pending.before_start146==-math.huge) or pending.ads_root143==true)
                and mod._trigger49.handler==self
                and pending.player==unit and pending.weapon==weapon and profile and profile.mode
                and profile.mode.cadence==pending.mode and profile.mode_key==pending.mode_key
                and pending.action_name==profile.damage_action_name and native_ok
                and mod._trigger49_policy.requested_start143(pending,owner_context) then
                observed_hold=true
            end
            local primary_exact143=primary and not hard_manual
                and kp and kh and kr and pv~=nil and hv~=nil and rv~=nil
                and (raw_press or raw_hold or raw_release)
                and press==raw_press and hold==raw_hold and release==raw_release
            local initial143=not pending and primary_exact143
            local conflict143=observed_hold and primary_exact143 and not penance_offer
            local native_single_ready,native_start_raw,native_start_key,native_start_buffer,native_start_route30
            if not observed_hold and ready and active and (not manual or initial143) and profile and profile.mode
                and mod._trigger49_policy.supports(profile) then
                native_single_ready,native_start_raw,native_start_key,native_start_buffer,native_start_route30=_native_pressed_ready55(unit,profile)
            end
            -- Initial arbitration is allowed only at an idle native root. A
            -- ready chain from a manually started action is not ownership.
            if initial143 and native_single_ready==true and (action_name=='none' or ads_root143) then
                conflict143=true
            end
            if conflict143 then
                input.primary_press143,input.primary_hold143,input.primary_release143=press,hold,release
                manual=false
            end
            local controller=mod._trigger64_router:route(configured_auto or penance_offer~=nil,
                profile,false)
            if legacy and not legacy.objective and controller=="responsive" then
                _stop_fire_simulation();mod._fire_observation=nil
                ready=false;reason="controller_handoff"
            end
            owner_context.now, owner_context.manual, owner_context.primary_conflict143 = t, manual, conflict143 == true
            owner_context.primary_initial143 = conflict143 == true and initial143 == true and native_single_ready == true
            owner_context.ads_root143, owner_context.active, owner_context.router = ads_root143 == true, active, controller
            owner_context.penance_offer, owner_context.penance_accuracy = penance_offer, accuracy
            owner_context.penance_rounds, owner_context.penance_auto = penance_rounds, penance_auto
            owner_context.native_fixed_step, owner_context.next_action_context = fixed_step, next_context
            owner_context.profile, owner_context.ready, owner_context.reason = profile, ready, reason
            owner_context.native_single_ready, owner_context.native_start_ready = native_single_ready, native_single_ready
            owner_context.native_start_raw, owner_context.native_start_key = native_start_raw, native_start_key
            owner_context.native_start_buffer = native_start_buffer
            owner_context.native_start_route30 = native_start_route30
            owner_context.continuing_auto18 = observed_hold and pending.mode == 'auto'
                and (pending.native_shots_in_generation or 0) > 0
            owner_context.shoot_component = _read_component(unit, 'action_shoot')
            owner_context.enabled = mod:is_enabled() and controller == "responsive"
            owner_context.allowed = pv ~= nil and hv ~= nil and rv ~= nil and _fire_input_allowed(service)
            owner_context.busy = _smartdefense_busy(t) or _companion_owns_view()
            owner_context.objective_owned = (legacy and legacy.objective == true)
                or (mod._growth15 and mod._growth15.state and mod._growth15.state.group ~= nil)
            owner_context.raw_press, owner_context.raw_hold, owner_context.raw_release = raw_press, raw_hold, raw_release
            return owner_context
        end,
        request_input_current=function(input, c, request)
            local sample = Component146.primary_conflict143(shared, _cache_value, input.handler,
                input.cache, input.service, input.index, true, true)
            if not sample or sample.p ~= input.pv or sample.h ~= input.hv or sample.r ~= input.rv
                or sample.rp ~= request.physical_press or sample.rh ~= request.physical_hold
                or sample.rr ~= request.physical_release then return false end
            if not c.primary_conflict143 and (sample.rp or sample.rh or sample.rr) then return false end
            local component = _read_component(c.player, "weapon_action")
            if component ~= c.action_component146 or c.clock:now("fixed") ~= request.fixed
                or c.clock:generation() ~= request.clock_generation
                or c.clock:simulation_generation() ~= request.simulation_generation then return false end
            local extension, handler, slot = responsive_weapon_owner(input.handler, c.player, component)
            if extension ~= c.weapon_extension or handler ~= c.weapon_handler or slot ~= request.slot
                or extension._unit_data_extension ~= request.refs.unit_data
                or extension._weapons[slot] ~= request.refs.equipment
                or input.handler._player ~= request.refs.native_player
                or Component146.read_field146(component, "action_context_id") ~= request.prior_context
                or Component146.read_field146(component, "start_t") ~= request.prior_start then return false end
            local ready, raw, key = _native_pressed_ready55(c.player, c.profile)
            local admitted = ready == true and raw == request.native_input and key == request.input_action
            if admitted then _fire_note("receipt_owner_preflight") end
            return admitted
        end,
        admit_request=function(p,c)
            if not c.penance_offer then return true end
            local expected=c.penance_auto and 'action_one_hold' or 'action_one_pressed'
            if c.native_start_raw~=expected or not c.penance_accuracy.primary_requested(
                c.penance_offer,c.now,c.penance_rounds,c.penance_auto) then
                return false
            end
            p.penance_offer=c.penance_offer
            p.penance_rounds=c.penance_rounds
            p.penance_auto=c.penance_auto
            return true
        end,
        request_sent=function()
            mod._stats.enemy_fires=(mod._stats.enemy_fires or 0)+1
            _fire_note('responsive_requested146')
        end,
        snapshot=_shot_snapshot,
        alive=_health_alive,
        cancelled=function()
            mod._shot_auto_authorization13=nil
            mod._single17=nil
        end,
        target=function(c)
            local pos,fwd=_hook_camera(nil,c.handler._player,c.player)
            local unit,reason,zone,range,armor,hit,name = _direct_enemy19(c.player,c.profile,pos,fwd,'responsive')
            if not unit then return nil,reason end
            local selected=mod._target
            local lock=mod._single17
            if selected and not c.primary_conflict143 and not c.penance_offer and not selected.objective
                and c.now>=(mod._release_until or 0) then
                if unit~=selected.unit and not selected.tracking_only146 and
                    ((selected.offense_rank14613 or 0)>=7 or (selected.threat_tier146 or 0)>=4) then
                    mod._stats.pressure17=(mod._stats.pressure17 or 0)+1
                    return nil,"urgent-handoff17"
                end
                if lock and c.player==lock.player and selected.unit==lock.unit and lock.mode==c.profile.mode_key
                    and c.profile.mode.cadence=="single" and c.profile.template_name==lock.template then
                    -- Existing center ray already certified the live actor. For
                    -- projectiles use the existing intercept, not a second ray.
                    local aligned=unit==lock.unit and not selected.tracking_only146
                    if aligned and c.profile.mode.family~="projectile" then
                        local breed=_breed(unit)
                        local region=mod._fire_cycle.zone_ok(selected.hit_zone,zone,
                            _natural_weakspot(breed,selected.hit_zone),_natural_weakspot(breed,zone))
                        local point=_candidate_point(selected)
                        aligned=region or point and _angle(fwd,point-pos)<=
                            (tonumber(_safe_setting("auto_fire_fov",.35)) or .35)*RAD
                    end
                    if not aligned then
                        mod._stats.single_wait17=(mod._stats.single_wait17 or 0)+1
                        return nil,"single-alignment17"
                    end
                    mod._stats.single_aligned17=(mod._stats.single_aligned17 or 0)+1
                elseif unit==selected.unit and not selected.tracking_only146 then
                    -- R5 live feedback: hip (and ADS) shots left as soon as the
                    -- centre ray touched ANY part of the selected unit, before
                    -- the guide reached the chosen point, so they flew past or
                    -- hit a leg. Pull first: wait for the chosen zone region or
                    -- point, bounded to 0.30 s, then fire anyway (the current
                    -- situation wins). Continuous full-auto, streams, pellets
                    -- and projectiles keep their own spread / intercept gates.
                    local mode=c.profile.mode or {}
                    if mode.cadence~="auto" and mode.family~="projectile" and mode.family~="stream"
                        and mode.family~="pellets" and mode.family~="single-shell" then
                        local breed=_breed(unit)
                        local region=mod._fire_cycle.zone_ok(selected.hit_zone,zone,
                            _natural_weakspot(breed,selected.hit_zone),_natural_weakspot(breed,zone))
                        local point=_candidate_point(selected)
                        local tol=math.max(.35,tonumber(_safe_setting("auto_fire_fov",.35)) or .35)*RAD
                        if region or point and _angle(fwd,point-pos)<=tol then
                            mod._hip_pull_r5=nil
                            mod._stats.pull_aligned_r5=(mod._stats.pull_aligned_r5 or 0)+1
                        else
                            local w=mod._hip_pull_r5
                            if not w or w.unit~=unit or c.now<w.since then
                                w={unit=unit,since=c.now};mod._hip_pull_r5=w
                            end
                            if c.now-w.since<=.30 then
                                mod._stats.pull_wait_r5=(mod._stats.pull_wait_r5 or 0)+1
                                return nil,"pull-before-shot-r5"
                            end
                            mod._hip_pull_r5=nil
                            mod._stats.pull_timeout_r5=(mod._stats.pull_timeout_r5 or 0)+1
                        end
                    end
                end
            end
            if c.penance_offer then
                if not Breed.is_minion(_breed(unit)) or not mod._spread57 then
                    return nil,'veteran_accuracy_unconfirmed_target'
                end
            end
            -- Only synthetic auto-trigger fire is gated. Physical LMB, melee,
            -- objectives and uninspectable weapon families retain native input.
            if mod._spread57 and (c.penance_offer or _safe_setting('smart_spread_gate56',true)) then
                local ok,allowed,why,sampled=pcall(mod._spread57.allows,mod._spread57,{
                    fresh=true,player=c.player,target=unit,profile=c.profile,position=pos,
                    direction=fwd,distance=range,zone=zone,now=c.now,
                    penance_accuracy=c.penance_offer~=nil,
                    continuing_auto18=c.continuing_auto18,
                    imminent=shared._dot_fire_decision146 and select(2,shared._dot_fire_decision146(unit,range)) or false,
                    requested=mod._target and mod._target.unit==unit and mod._target or nil,
                    disabler=(function()
                        local _,_,tags=_breed(unit)
                        return tags and tags.disabler==true
                    end)(),
                    force_head=mod._headshots_for_weapon and mod._headshots_for_weapon(c.profile)==true,
                })
                if ok and not allowed then return nil,why or 'spread_wait' end
                if c.penance_offer and (not ok or not sampled) then return nil,'veteran_accuracy_spread_unavailable' end
                if not ok and not mod._spread57_error then
                    mod._spread57_error=true
                    mod:warning('SMARTSPREAD57 fallback to native trigger: %s',tostring(allowed))
                end
            end
            return unit,reason,zone,range,armor,hit,name
        end,
        shot_observed=function(p,receipt)
            if type(receipt)~="table" or not p.target then return end
            if p.mode=="single" and (receipt.origin=="owned" or receipt.origin=="owned_native_drain") then
                mod._stats.single_emitted17=(mod._stats.single_emitted17 or 0)+1
                if mod._single17 and mod._single17.unit==p.target then mod._single17=nil end
                mod._next_scan_t=0
            end
            if receipt.origin~="owned" then return end
            local core=get_mod('SmartCombatCore')
            local learning=core and (core.smart_api and core.smart_api:learning())
            if learning and type(learning.aim_shot)=='function' then
                learning.aim_shot(p.target,receipt.template,p.distance,p.zone,p.armor,p.family)
            end
        end,
        burst_observed=function(p,generation)
            if not p.penance_offer then return end
            local accuracy=veteran_accuracy18()
            local count=generation.owned_count
            if accuracy and accuracy.primary_observed and count and count==generation.ordinal
                and generation.owned_payments==count and generation.owned_stats==count then
                accuracy.primary_observed(p.penance_offer,p.before_action_component146,
                    generation.context,generation.started,count,p.penance_auto and p.action_name,
                    generation.owned_debit)
            end
        end,
        admit_continuation143=mod._trigger49_policy.admit_continuation143,
        press=function(i)
            i.pv[i.index]=true
            local pending = mod._trigger49.pending
            local request = pending and pending.native_request
            if request and request.native_input == "action_one_pressed" then request.emitted = true end
        end,
        hold=function(i)
            i.hv[i.index]=true
            local pending=mod._trigger49 and mod._trigger49.pending
            local request = pending and pending.native_request
            if request and request.native_input == "action_one_hold" then request.emitted = true end
            if pending then mod._shot_auto_authorization13={player=pending.player,weapon=pending.weapon,
                target=pending.target,zone=pending.zone,t=_now(),origin='auto_trigger',
                action=pending.action_name}
                local auth=mod._shot_auto_authorization13
                if i.primary_admitted143==true and pending.native_seen and pending.native_start_t~=nil then
                    local ok,fixed=pcall(FixedFrame.get_latest_fixed_time)
                    if ok and type(fixed)=='number' and fixed>=pending.native_start_t and fixed<math.huge then
                        auth.primary_admission143={fixed=fixed,start=pending.native_start_t,
                            component=pending.native_component,context=pending.native_context146,
                            press=i.primary_press143,hold=i.primary_hold143,
                            release=i.primary_release143}
                    end
                end
            end
        end,
        release=function(i)
            if i.rv then i.rv[i.index]=true end
            mod._shot_auto_authorization13=nil
        end,
    })
    function mod._trigger49_stop()
        if not mod._trigger49 then return end
        local pending=mod._trigger49.pending
        mod._trigger49:cancel("lifecycle",function(handler)
            if not pending or not pending.native_seen or pending.native_context146==nil
                or not handler then return end
            local player, unit = shared._direct_local_context()
            if not player or handler._player~=player or unit~=pending.player then return end
            local wa=_read_component(pending.player,'weapon_action')
            if not wa or wa~=pending.before_action_component146
                or Component146.read_field146(wa,'template_name')~=pending.weapon
                or Component146.read_field146(wa,'current_action_name')~=pending.action_name
                or Component146.read_field146(wa,'action_context_id')~=pending.native_context146
                or Component146.read_field146(wa,'start_t')~=pending.native_start_t then return end
            local service=_input_service()
            if not _fire_input_allowed(service) or _input_bool(service,"action_one_hold")
                or _input_bool(service,"action_one_pressed") then return end
            for i,name in ipairs(handler._ephemeral_actions or {}) do
                if name=="action_one_release" and handler._ephemeral_action_cache then handler._ephemeral_action_cache[i]=true;break end
            end
        end)
    end
    -- Forward-declared: exit/mission summary runs in this earlier lexical scope.
    local staff69, plasma114
    function mod._trigger49_log(reason)
        local s=mod._trigger49 and mod._trigger49.stats or {}
        mod:info("SMARTTRIGGER49 [%s] enabled=%s starts=%d shot_observed=%d hold_frames=%d switches=%d release_frames=%d ray_lost=%d manual=%d safety=%d unconfirmed=%d prediction_wait=OFF steering_cooldown=independent native_cadence=unchanged",
            reason,tostring(_safe_setting("auto_fire",false)),s.starts or 0,s.shot_observed or 0,s.hold_frames or 0,
            s.continuous_target_switch or 0,s.release_frames or 0,s.cancel_ray_lost or 0,s.cancel_manual or 0,s.cancel_safety or 0,s.unconfirmed or 0)
        mod:info("SMARTAUTO146 [%s] source=controlled-native-observation counter_shots=%d native_shot_frames=%d ray_lost=%d no_valid_ray=%d no_ammo=%d no_ready=%d mode_changed=%d native_generation=%d native_action=%d burst_done=%d manual=%d target_dead=%d disabled_or_legacy=%d",
            tostring(reason),s.native_counter_delta146 or 0,s.native_shots_observed146 or 0,
            s.cancel_ray_lost or 0,s.no_valid_ray or 0,s.cancel_no_ammo or 0,
            s.cancel_not_ready or 0,s.cancel_weapon_or_mode_changed or 0,
            s.cancel_native_generation_changed146 or 0,s.cancel_native_action_changed146 or 0,
            s.cancel_burst_complete or 0,s.cancel_manual or 0,s.cancel_target_dead or 0,
            s.cancel_disabled_or_legacy_mode or 0)
        mod:info('SMARTAUTO143_BOUNDARY [%s] single_terminal_mode_boundary=%d evidence=NATIVE_COUNTER_ONLY',
            tostring(reason),s.single_terminal_mode_boundary143 or 0)
        local _,player=shared._direct_local_context()
        local profile=player and _weapon_aim_profile(player)
        local routed=profile and mod._trigger64_mode(player,false,profile) or "unavailable"
        mod:info("SMARTTRIGGER64 [%s] auto_fire=%s native_router=%s responsive_internal=ON legacy_fallback=ON old_responsive_setting=ignored manual_LMB=untouched",
            tostring(reason),tostring(_safe_setting("auto_fire",true)),tostring(routed))
        staff69:summary(reason)
        if plasma114 then plasma114:summary(reason) end
        if reason=="exit" and _safe_setting("force_headshots",false)==true then
            local wp=profile
            local strategy=mod._headshot_policy.strategy(wp)
            mod:info("SMARTHEAD64 [exit] selected_strategy=%s forced_for_weapon=%s real_weapon_mode=%s pellets_or_slug_not_forced=true",
                tostring(strategy),tostring(wp and mod._headshots_for_weapon(wp)==true),
                tostring(wp and wp.mode_key or "-"))
        end
    end

    -- Read-only native readiness oracle, common to the manual semi-hold and
    -- responsive single-shot trigger. Nil = not inspectable (legacy path only).
    local NativeInput56 = mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput')
    NativeLifecycle146=NativeInput56.new_lifecycle(shared,_cache_value)
    mod._ranged_lifecycle146=NativeLifecycle146
    _native_pressed_ready55=function(unit,profile)
        local ok_ext, weapon_ext=pcall(ScriptUnit.has_extension,unit,'weapon_system')
        local ok_t, fixed_t=pcall(FixedFrame.get_latest_fixed_time)
        if not ok_ext or not weapon_ext or not ok_t or type(fixed_t)~='number'
            or type(weapon_ext.action_input_is_currently_valid)~='function' then return nil end
        local wa=_read_component(unit,'weapon_action')
        local ok_wt, wt=pcall(WeaponTemplate.current_weapon_template,wa)
        if not ok_wt or type(wt)~='table' then return nil end
        if profile and profile.damage_action_name then
            local route=NativeInput56.fire_route(wt,wa and wa.current_action_name,profile.damage_action_name,
                NativeInput56.live_validator(wt,wa,weapon_ext,unit,fixed_t))
            local input = route and wt.action_inputs[route.key]
            return route~=nil,route and route.raw,route and route.key,input and input.buffer_time,route
        end
        local validate=NativeInput56.live_validator(wt,wa,weapon_ext,unit,fixed_t)
        local keys=NativeInput56.fire_inputs(wt,wa and wa.current_action_name,validate)
        if #keys==0 then return nil end
        local checked=false
        for _,key in ipairs(keys) do
            -- Only the exact native input sequence and active parser hierarchy
            -- can authorize repeating a physical semi-auto LMB hold.
            local raw=NativeInput56.primary_raw(wt,key)
            if raw=='action_one_pressed' then
                local ok_result,accepted=pcall(validate,key,raw,nil)
                if ok_result then
                    checked=true
                    if accepted==true then return true end
                end
            end
        end
        return checked and false or nil
    end

    -- FULLAUTO55 uses the same native input buffer as both auto-triggers.
    -- ONLY physical LMB hold and verified native shoot_pressed readiness.
    mod._semi55_policy=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SemiAutoHold')
    assert(mod._semi55_policy and type(mod._semi55_policy.new)=='function', 'SemiAutoHold missing')
    mod._semi55=mod._semi55_policy.new()
    function shared._repeat_contact_admission34(handler,service,unit,profile)
        if not profile or not profile.damage_action_name or not _fire_input_allowed(service) then return false end
        local wa=_read_component(unit,'weapon_action')
        if not wa or not responsive_weapon_owner(handler,unit,wa) then return false end
        local ready,raw=_native_pressed_ready55(unit,profile)
        if ready~=true or raw~='action_one_pressed' then return false end
        local pos,fwd,source=_hook_camera(nil,handler._player,unit)
        if not pos or not fwd or source~='stock-targeting' then return false end
        local target=mod._target
        if target then
            if target.smart_melee or target.tracking_only146 or target.template_name~=profile.template_name then return false end
            -- Preserve the existing trajectory owner: a generic centre ray is
            -- not a substitute for missing projectile evidence.
            if profile.mode and profile.mode.family=='projectile' then
                if type(shared._projectile_fire_alignment)~='function' then return false end
                local aligned,forecast=shared._projectile_fire_alignment(target,pos,fwd,_now(),profile)
                if aligned~=true or type(forecast)~='table' then return false end
                local core=get_mod('SmartCombatCore'); local dh=core and core.daemonhost_policy
                if dh and not dh.target_allowed(target.unit,_breed(target.unit)) then return false end
                return _target_alive(target.unit,target.objective)==true and not _rear_front_pending143(target)
            end
            return _fire_alignment(target,pos,fwd,profile)==true
        end
        if not profile.mode or profile.mode.family=='projectile' then return false end
        -- No retained lock: use the existing decision-local direct admission,
        -- never a previously accepted render-frame candidate.
        return _direct_enemy19(unit,profile,pos,fwd,'semi_repeat34')~=nil
    end
    local function _semi55_tick(self,cache,service,index)
        if not self or not self._player or self._player~=mod._cached_player
            or not _player_is_local_human(self._player) then
            mod._semi55:reset()
            return false
        end
        local enabled=mod:is_enabled() and _safe_setting('full_auto_semi55',true)==true
        -- Fail closed if a mod host uses an older shared-input contract.
        local hold,known=false,false
        if enabled and type(_physical_hold)=='function' then
            hold,known=_physical_hold(service)
        end
        if not enabled or not known or not hold then
            mod._semi55:reset()
            return false
        end
        local unit=self._player.player_unit
        local press,values=_cache_value(self,cache,index,'action_one_pressed')
        local busy=false
        for _,name in ipairs(FIRE_MANUAL_ACTIONS) do
            if _cache_value(self,cache,index,name) or _input_bool(service,name) then busy=true;break end
        end
        local ready,reason,weapon=_fire_ready(unit)
        local profile=_weapon_aim_profile(unit)
        local native=false
        if not press and ready and not busy and mod._semi55_policy.supports(profile) then
            local admitted,raw=_native_pressed_ready55(unit,profile)
            native=admitted==true and raw=='action_one_pressed'
        end
        local owned=mod._semi55:tick({enabled=enabled,allowed=_fire_input_allowed(service),
            physical=hold,player=unit,weapon=weapon,profile=profile,
            ready=ready,manual_busy=busy,defense_busy=_smartdefense_busy(_now()) or _companion_owns_view(),
            pressed=press,pressed_cache=values,index=index,now=_now(),
            snapshot=_shot_snapshot(unit),native_press_ready=native,
            admit_repeat=function()
                return shared._repeat_contact_admission34(self,service,unit,profile)
            end})
        if owned and mod._trigger49 and mod._trigger49.pending then mod._trigger49_stop() end
        return owned
    end

    -- HOTFIX69: one native secondary controller for every forcestaff family.
    -- The legacy HOTFIX65 Surge-only code was superseded, never run in parallel.
    local StaffController69=mod:io_dofile(
        'SmartAiming/scripts/mods/SmartAiming/SmartStaffController')
    assert(StaffController69 and type(StaffController69.new)=='function',
        'SmartStaffController missing')
    staff69=StaffController69.new(shared,_cache_value)
    shared._staff_primary_permit=function(unit,wa)return staff69:primary_permit(unit,wa) end
    shared._staff_commitment=function(unit)return staff69:commitment(unit) end
    shared._staff_prediction_delay=function(unit)return staff69:prediction_delay(unit) end
    local PlasmaController114=mod:io_dofile(
        'SmartAiming/scripts/mods/SmartAiming/SmartPlasmaController')
    assert(type(PlasmaController114)=='table' and type(PlasmaController114.new)=='function',
        'SmartPlasmaController missing')
    plasma114=PlasmaController114.new(shared,_cache_value)
    function shared._reset_specialized_fire_owners18()
        staff69:reset_runtime()
        plasma114:reset_runtime()
    end
    local function _staff69_tick(self,cache,service,index)
        return staff69:tick(self,cache,service,index)
    end

    local function _manual_weapon_switch85(self,cache,service,index)
        local guard=mod._wield_guard85
        if not guard or not self or not self._player
            or self._player~=mod._cached_player
            or not _player_is_local_human(self._player) then return false end
        local unit=self._player.player_unit
        local inv=_read_component(unit,'inventory')
        local slot=inv and inv.wielded_slot
        local wa=_read_component(unit,'weapon_action')
        local blocked,physical,fresh,native_started=guard:observe(cache,self._action_lookup,index,unit,slot,_now(),wa)
        if not blocked then return false end

        -- Cancel ALL synthetic trigger owners before the native parser receives
        -- the same frame. Do not consume, replay, or write any wield_* input.
        local trigger=mod._trigger49
        if trigger then trigger:cancel('manual_weapon_switch85') end
        if NativeLifecycle146 then
            if native_started then
                NativeLifecycle146:shutdown(true)
            elseif physical or NativeLifecycle146.drain then
                NativeLifecycle146:manual_handoff(self,cache,service,index,physical)
            else
                NativeLifecycle146:cancel()
            end
        end
        mod._fire_ticket=nil
        mod._fire_observation=nil
        mod._fire_release_pending=nil
        mod._shot_auto_authorization13=nil
        if mod._semi55 then mod._semi55:reset() end
        -- Physical wield already owns this fresh cache. NativeLifecycle may
        -- retain an exact charge hold for its admitted wield chain above.
        -- A pending ticket alone cannot authorize an LMB release here.
        if fresh or native_started then
            if shared._clear_target_snapshots18 then shared._clear_target_snapshots18() end
            staff69:manual_weapon_switch()
            plasma114:manual_weapon_switch()
            _fire_note(fresh and 'manual_weapon_switch85' or 'native_weapon_switch')
        end
        return true
    end

    local function trigger_tick146(self,cache,service,index)
        local input={handler=self,cache=cache,service=service,index=index}
        local ok,owned=xpcall(function()
            return mod._trigger49:tick(input)
        end,function(err)
            return debug and debug.traceback and debug.traceback(tostring(err),2) or tostring(err)
        end)
        if not ok then
            mod._trigger49_stop()
            local t=_now()
            if t>=(mod._trigger49_error_next146 or 0) then
                mod._trigger49_error_next146=t+5
                mod:info('SMARTTRIGGER49 guarded error TRACE146: %s',tostring(owned))
            end
            return true -- no competing fallback on a partial input frame
        end
        mod._trigger49_error=nil
        return owned,input.live_profile
    end
    function shared._dormant_manual_contact34(self,cache,service,index,unit)
        if not mod:is_enabled() or _safe_setting('protect_dormant_daemonhost34',true)~=true
            or not _fire_input_allowed(service) or type(_physical_hold)~='function' then
            mod._dormant_manual34=nil; return false
        end
        local raw_press,kp=_physical_hold(service,'action_one_pressed')
        local raw_hold,kh=_physical_hold(service,'action_one_hold')
        if not kp or not kh then return false end
        local prior=mod._dormant_manual34
        if not raw_press and not raw_hold then mod._dormant_manual34=nil; return false end
        local wa=_read_component(unit,'weapon_action')
        if not wa then return false end
        if prior and (prior.handler~=self or prior.unit~=unit or prior.template~=wa.template_name
            or prior.epoch~=(mod._targeting_context_epoch18 or 0)) then
            mod._dormant_manual34=nil; prior=nil
        end
        local pressed,pv=_cache_value(self,cache,index,'action_one_pressed')
        local held,hv=_cache_value(self,cache,index,'action_one_hold')
        if not pv or not hv then return false end
        -- A suppressed press is never replayed by a synthetic repeat while
        -- the same physical hold remains. Do not touch native release/charge.
        if prior then
            if not responsive_weapon_owner(self,unit,wa) then return false end
            local ok,wt=pcall(WeaponTemplate.current_weapon_template,wa)
            local action=ok and wt and wt.actions and wt.actions[wa.current_action_name]
            if wa.current_action_name~='none' and (not action or action.kind~='aim') then return false end
            pv[index]=false; hv[index]=false
            return true
        end
        if not (raw_press and pressed or raw_hold and held) then return false end
        local core=get_mod('SmartCombatCore'); local dh=core and core.daemonhost_policy
        if not dh or type(dh.manual_protected_contact34)~='function' then return false end
        local profile=_weapon_aim_profile(unit)
        if not profile or profile.native_collision_kind28~='shoot_hit_scan' or not profile.mode
            or profile.mode.charged or not responsive_weapon_owner(self,unit,wa) then return false end
        local template=profile.native_collision_template28
        local current=template and template.actions and template.actions[wa.current_action_name]
        if wa.current_action_name~='none' and (not current or current.kind~='aim') then return false end
        local ready,raw=_native_pressed_ready55(unit,profile)
        if ready~=true or (raw~='action_one_pressed' and raw~='action_one_hold') then return false end
        if raw=='action_one_pressed' and not (raw_press and pressed) then return false end
        if raw=='action_one_hold' and not (raw_hold and held) then return false end
        local cfg,kind=shared._selected_collision28(profile)
        local scan=cfg and cfg.hit_scan_template
        if kind~='SELECTED' or not scan or type(scan.range)~='number' or scan.range<=0 then return false end
        local pos,fwd,source=_hook_camera(nil,self._player,unit)
        if not pos or not fwd or source~='stock-targeting' then return false end
        local hit,point,zone,_,_,obstructed,reason=_shot_first_hit(pos,fwd,scan.range,nil,profile)
        if not hit or not point or not zone or obstructed or reason~='native_hits_valid'
            or not dh.manual_protected_contact34(hit,_breed(hit)) then return false end
        pv[index]=false; hv[index]=false
        mod._dormant_manual34={handler=self,unit=unit,template=wa.template_name,epoch=mod._targeting_context_epoch18 or 0}
        _fire_note('dormant_manual_contact34')
        return true
    end
    function _inject_fire(self, cache, service, index)
        if not self or not self._player then return end
        local player, unit = shared._direct_local_context()
        if not player then
            mod._dormant_manual34=nil
            if NativeLifecycle146.drain then NativeLifecycle146:drain_tick(self,cache,service,index) end
            return
        end
        if self._player ~= player then return end
        if mod._dormant_manual34 and type(_physical_hold)=='function' then
            local hold,known=_physical_hold(service,'action_one_hold')
            local press,pk=_physical_hold(service,'action_one_pressed')
            if known and pk and not hold and not press then mod._dormant_manual34=nil end
        end
        local puzzle39=type(get_mod)=="function" and get_mod("SmartPuzzleSolver")
        if puzzle39 and puzzle39.owns_input39 and puzzle39.owns_input39(self,service) then return end

        -- Inspect the fresh native wield cache BEFORE a queued charge teardown.
        -- Otherwise drain_tick can inject an old reload+hold and return before
        -- the physical slot request is examined in this same fixed frame.
        local core19=get_mod("SmartCombatCore")
        local api19=core19 and core19.smart_api
        if not api19 or not api19.reload_protection19
            or api19:reload_protection19(unit,cache,self._action_lookup,index) then
            _observe_shot(_now(),service)
            mod._fire_ticket=nil
            mod._shot_auto_authorization13=nil
            mod._fire_release_pending=nil
            -- Observe the existing exact reload owner without entering a
            -- charge drain or another input-writing path.
            NativeLifecycle146:observe_reload19(unit)
            staff69:observe_reload20(self,unit)
            plasma114:observe_reload20(self,unit)
            return
        end
        if _manual_weapon_switch85(self,cache,service,index) then return end
        if core19 and core19._active==true and core19._sa_tx
            and core19._sa_tx.def and core19._sa_tx.def.throwable==true then
            _observe_shot(_now(),service)
            mod._fire_ticket=nil
            mod._fire_release_pending=nil
            mod._shot_auto_authorization13=nil
            return -- Core owns this transaction; do not touch physical input.
        end
        -- R9: a fresh SmartAbilities window (a worthwhile F/G refused only
        -- because the weapon action is busy) pauses new synthetic shots for
        -- at most 0.8 s, the same yield SmartMelee gives. Physical input is
        -- not touched, so a deliberate shot still wins and the window expires.
        local window_r9=core19 and core19._active==true and core19._sa_window_request_r9
        if window_r9 and window_r9.unit==unit then
            local now_r9=_now()
            if now_r9>=window_r9.t and now_r9<window_r9.until_t then
                _observe_shot(now_r9,service)
                mod._fire_ticket=nil
                mod._fire_release_pending=nil
                mod._shot_auto_authorization13=nil
                _fire_note('ability_window_r9')
                return
            end
        end
        if NativeLifecycle146:drain_tick(self,cache,service,index) then return end
        if not mod:is_enabled() then mod._dormant_manual34=nil; return end
        if shared._dormant_manual_contact34(self,cache,service,index,unit) then
            mod._semi55:reset()
            mod._fire_ticket=nil; mod._shot_auto_authorization13=nil
            if mod._trigger49 and mod._trigger49.pending then mod._trigger49_stop() end
            return
        end
        -- A proven physical hold in the selected native continuous mode must
        -- not be converted into a synthetic release/repress sequence. This
        -- is a yield, not a new fire owner. Earlier safety/wield owners win.
        if type(_physical_hold)=='function' and _fire_input_allowed(service) then
            local held,known=_physical_hold(service,'action_one_hold')
            local filtered=_cache_value(self,cache,index,'action_one_hold')
            if known and held==true and filtered==true then
                local wa=_read_component(unit,'weapon_action')
                local ext=wa and responsive_weapon_owner(self,unit,wa)
                local wt=ext and ext.weapon_template and ext:weapon_template()
                if wt and NativeInput56.native_continuous_primary95(wt,wa.current_action_name,
                    NativeInput56.live_validator(wt,wa,ext,unit,FixedFrame.get_latest_fixed_time())) then
                    _observe_shot(_now(),service)
                    mod._semi55:reset()
                    if mod._trigger49 and mod._trigger49.pending then mod._trigger49:cancel('native_manual_hold95') end
                    NativeLifecycle146:cancel()
                    mod._fire_ticket=nil;mod._fire_release_pending=nil;mod._shot_auto_authorization13=nil
                    return
                end
            end
        end
        -- Plasma and staff each own their native conditional charge/shot
        -- sequence. Neither can race the generic legacy trigger.
        if _staff69_tick(self,cache,service,index) then return end
        if plasma114:tick(self,cache,service,index) then return end
        local responsive_attempted=mod._trigger49 and mod._trigger49.pending~=nil
        local profile
        if responsive_attempted then
            local owned
            owned,profile=trigger_tick146(self,cache,service,index)
            if owned then return end
        end
        if NativeLifecycle146:tick(self,cache,service,index) then
            mod._fire_ticket=nil;mod._fire_release_pending=nil
            return
        end
        if _semi55_tick(self,cache,service,index) then return end
        local accuracy=veteran_accuracy18()
        local assist=accuracy and accuracy.offer_ready and accuracy.offer_ready(unit,_now())
        if not responsive_attempted and mod._trigger49 and (_safe_setting("auto_fire",true)==true or assist) then
            local owned
            owned,profile=trigger_tick146(self,cache,service,index)
            if owned then return end
        end
        if not mod._fire_ticket and not mod._fire_release_pending and not mod._fire_observation then return end
        -- This callback runs AFTER vanilla get_with_filters filled this fixed frame.
        -- Do not touch any other player, orientation value, weapon state, or network RPC.
        local t = _now()
        _observe_shot(t, service)
        local previous20=mod._fire_observation
        if previous20 and not _target_alive(previous20.target_unit,previous20.objective) then
            mod._fire_observation=nil
            _fire_note("dead_observation_closed")
        end
        local press, press_values = _cache_value(self, cache, index, "action_one_pressed")
        local hold, hold_values = _cache_value(self, cache, index, "action_one_hold")
        local _, release_values = _cache_value(self, cache, index, "action_one_release")
        local manual = press or hold or _input_bool(service, "action_one_pressed") or _input_bool(service, "action_one_hold")
        local ticket = mod._fire_ticket
        local receipt=mod._fire_release_pending
        local function stop(reason)
            if ticket and reason then _fire_note(reason) end
            mod._fire_ticket = nil
            mod._shot_auto_authorization13=nil
            local observation=mod._fire_observation
            if observation and observation.native_request then
                local native_request=observation.native_request
                native_request.draining=reason or "legacy_release"
                if manual or reason=="manual" or reason=="defense" or reason=="input_blocked" then
                    native_request.handoff=native_request.draining
                end
            end
            if reason == "target_not_alive" or reason == "objective_unavailable" then
                -- Native shot observers already collected available evidence above.
                -- A dead target's acknowledgement window must not delay its successor.
                mod._fire_observation=nil
            end
            if receipt then
                if receipt.handler==self and release_values and not manual and _fire_input_allowed(service)
                    and shared._legacy_release_owned18(receipt,self) then
                    release_values[index] = true
                    _fire_note("released")
                end
                mod._fire_release_pending = nil
            end
        end
        if not ticket then stop(); return end
        if not mod:is_enabled() or not _fire_input_allowed(service) then stop("input_blocked"); return end
        if not press_values or not hold_values or not release_values then stop("cache_missing"); return end
        if manual then stop("manual"); return end
        if t >= ticket.deadline then stop(ticket.committed and "hold_timeout" or "expired"); return end
        for _, name in ipairs(FIRE_MANUAL_ACTIONS) do
            if _cache_value(self, cache, index, name) or _input_bool(service, name) then stop("manual"); return end
        end
        -- Manual camera release is not physical LMB. Preserve the real
        -- defense/companion veto, verified again on the fixed input frame.
        if _smartdefense_busy(t) or _companion_owns_view() then stop("defense"); return end
        if ticket.committed and receipt then
            local owned=shared._legacy_release_owned18(receipt,self)
            if receipt.context~=nil and not owned then stop('legacy_native_owner_changed'); return end
        end
        if not _target_alive(ticket.unit,ticket.objective) then stop(ticket.objective and "objective_unavailable" or "target_not_alive");return end
        local target = mod._target
        if unit ~= ticket.player_unit or not target or target.unit ~= ticket.unit or target.objective ~= ticket.objective then stop("no_target"); return end
        if not _safe_setting((ticket.objective and not ticket.corruptor) and "objective_auto_fire" or "auto_fire", ticket.objective == true and not ticket.corruptor) then stop("disabled"); return end
        local ready, reason = _fire_ready(unit, ticket.template_name)
        if not ready then stop(reason); return end
        -- Recheck physical activation now; the render-frame memo must not keep ADS alive.
        local saved_input = mod._frame_input
        mod._frame_input = service
        mod._frame_enemy_active, mod._frame_objective_active = nil, nil
        local active
        if ticket.objective and not ticket.corruptor then active=_activation_ok(true)
        else active=shared._trigger_activation_ok19() end
        mod._frame_input = saved_input
        mod._frame_enemy_active, mod._frame_objective_active = nil, nil
        if not active then stop("activation"); return end
        local pos, fwd = _hook_camera(nil, self._player, unit)
        if not pos or not fwd then stop("camera"); return end
        profile=profile or _weapon_aim_profile(unit)
        local aligned, alignment_reason, actual_zone = _fire_alignment(target, pos, fwd, profile)
        if not aligned then stop(alignment_reason); return end
        if not target.objective and not target.corruptor and mod._spread57
            and _safe_setting('smart_spread_gate56',true) then
            local ok,allowed=pcall(mod._spread57.allows,mod._spread57,{fresh=true,
                player=unit,target=target.unit,profile=profile,position=pos,direction=fwd,
                distance=target.distance,zone=actual_zone or target.hit_zone,now=t,requested=target,
                disabler=target.disabler==true,force_head=target.force_headshot==true})
            if ok and allowed==false then stop('spread_wait');return end
        end
        if mod._fire_observation and mod._fire_observation.refresh_damage then
            local p = mod._fire_observation
            local breed = _breed(target.unit)
            p.target_hp = _current_health(target.unit)
            p.damage = _damage_cache_estimate(unit,target.unit,breed,
                {hit_zone=actual_zone,armor_type=_armor_type(target.unit,breed,actual_zone,"ranged"),distance=target.distance},
                profile)
            p.refresh_damage = false
        end
        if not ticket.committed then
            local chosen_raw
            local can_start,raw,key,buffer
            if profile and profile.damage_action_name then can_start,raw,key,buffer=_native_pressed_ready55(unit,profile) end
            if not ticket.objective and not ticket.corruptor then
                if mod._trigger64_mode(unit,false,profile)~='legacy' then
                    stop('legacy_native_profile_unavailable'); return
                end
                if not can_start then stop('legacy_native_route_unavailable');return end
                chosen_raw=raw
            end
            local wa=_read_component(unit,'weapon_action')
            local ext=ScriptUnit.has_extension(unit,'weapon_system')
            local inventory=_read_component(unit,'inventory')
            local ok,fixed=pcall(FixedFrame.get_latest_fixed_time)
            local context=Component146.read_field146(wa,'action_context_id')
            local start=Component146.read_field146(wa,'start_t')
            local slot=Component146.read_field146(inventory,'wielded_slot')
            local clock=legacy_control_clock18()
            if ok and type(fixed)=='number' and fixed==fixed and fixed>=0 and fixed<math.huge
                and context~=nil and type(start)=='number' and slot
                and ext and ext._action_handler and profile.damage_action_name then
                mod._fire_release_pending={handler=self,player=unit,component=wa,extension=ext,
                    native_handler=ext._action_handler,slot=slot,weapon=ticket.template_name,
                    before_context=context,before_start=start,fixed=fixed,
                    clock=clock,epoch=clock and clock:generation(),simulation=clock and clock:simulation_generation(),
                    action=profile.damage_action_name,raw=chosen_raw or 'action_one_pressed'}
            end
            local native_request
            if can_start and raw==(chosen_raw or "action_one_pressed") and clock then
                local extension,handler,registered_slot=responsive_weapon_owner(self,unit,wa)
                local session=Managers.state and Managers.state.game_session
                local action_name=Component146.read_field146(wa,"current_action_name")
                local next_context=type(context)=="number"
                    and math.index_wrapper(context+1,NetworkConstants.action_context_id.max)
                native_request=mod._trigger49_policy.stamp_request({action_name=profile.damage_action_name},{
                    handler=self,player=unit,weapon_extension=extension,weapon_handler=handler,
                    action_component146=wa,session=session,clock=clock,clock_generation=clock:generation(),
                    simulation_generation=clock:simulation_generation(),targeting_epoch=mod._targeting_context_epoch18 or 0,
                    slot=registered_slot,weapon=ticket.template_name,template_name=Component146.read_field146(wa,"template_name"),
                    action_name=action_name,action_context146=context,next_action_context=next_context,action_start_t=start,
                    native_now=clock:now("fixed"),native_fixed_step=session and session.fixed_time_step,
                    native_start_key=key,native_start_raw=raw,native_start_buffer=buffer,
                })
            end
            ticket.committed = true
            ticket.deadline = t + CFG.FIRE_HOLD_MAX
            local hp, damage = _current_health(target.unit), nil
            local shot_armor=nil
            if profile.mode_key~=mod._v45_fire_mode then
                mod._v45_fire_mode=profile.mode_key
                if profile.mode then mod:info("SMARTFIRE 4.5.45 type=%s cadence=%s action=%s special=%s prediction=%s",profile.mode.family,profile.mode.cadence,tostring(profile.damage_action_name),tostring(profile.special_active),tostring(profile.mode.prediction)) end
            end
            if not ticket.objective and actual_zone then
                local breed = _breed(target.unit)
                shot_armor=_armor_type(target.unit,breed,actual_zone,"ranged")
                local candidate = {hit_zone=actual_zone, armor_type=shot_armor,
                    distance=target.distance}
                damage = _damage_cache_estimate(unit,target.unit,breed,candidate,profile)
            end
            ticket.native_action14615=profile.damage_action_name
            mod._fire_observation = { player_unit=unit, template_name=ticket.template_name, objective=ticket.objective,
                target_unit=target.unit, target_hp=hp, damage=damage, mode=mod._fire_cycle.observed_mode18(profile.mode),
                epoch=mod._targeting_context_epoch18 or 0,slot=slot,action_name=profile.damage_action_name,
                target_distance=target.distance, aim_zone=target.kind == 'weakspot' and 'weakspot' or target.point_group,
                aim_hit_zone=actual_zone, aim_armor=shot_armor,
                before=not native_request and _shot_snapshot(unit) or nil, native_request=native_request,
                deadline=t + CFG.FIRE_OBSERVE_TIME, ticket=ticket }
            if chosen_raw~='action_one_hold' then
                press_values[index]=true
                if native_request then native_request.emitted=true end
            end
            mod._last_fire_t = t
            local interval = ticket.objective and tonumber(_safe_setting("objective_fire_interval", CFG.FIRE_DEFAULT_INTERVAL)) or CFG.FIRE_DEFAULT_INTERVAL
            -- Enemy shots have no artificial 160 ms cap. Native action timing remains
            -- authoritative; the next ticket needs observed shot + an explicit release frame.
            mod._next_fire_t = (ticket.objective and not ticket.corruptor) and (t + math.max(0.08, interval or CFG.FIRE_DEFAULT_INTERVAL)) or t
            _fire_note("injected")
            if target.manual_center_ray146 then
                mod._manual_fire_trace146('LEGACY_INPUT_SENT','native_start_unverified',unit,target,t)
            end
            local count = ticket.objective and "objective_fires" or "enemy_fires"
            mod._stats[count] = mod._stats[count] + 1 -- committed input, NOT a confirmed shot
        end
        hold_values[index] = true
        local observation=mod._fire_observation
        local native_request=observation and observation.native_request
        if native_request and native_request.native_input=="action_one_hold" then native_request.emitted=true end
        if not ticket.objective then
            mod._shot_auto_authorization13={player=unit,weapon=ticket.template_name,
                target=target.unit,zone=actual_zone,t=t,origin='auto_legacy',
                action=ticket.native_action14615}
        end
        _fire_note("hold_frames")
    end


end
