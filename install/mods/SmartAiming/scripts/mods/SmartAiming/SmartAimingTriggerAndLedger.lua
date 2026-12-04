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
        local player=handler and handler._player
        if not receipt or not receipt.component or receipt.handler~=handler
            or not player or player~=mod._cached_player or player.player_unit~=receipt.player
            or not _health_alive(receipt.player) then return false end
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

    function _fire_alignment(target, pos, fwd)
        -- A structurally visible but native-unverified actor is a tracking aid,
        -- never a fire permit (including predicted projectile trajectories).
        if target and target.tracking_only146 then return false,'native-target-unverified146' end
        if not target or not _target_alive(target.unit,target.objective) then return false, "no_target" end
        if _rear_front_pending143(target) then return false,'rear_front_handoff_pending143' end
        local alignment_profile146,alignment_plan146
        if not target.objective and shared._range_plan146 then
            local player=mod._cached_player and mod._cached_player.player_unit
            local profile=player and _weapon_aim_profile(player)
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
        local exact, _, actual_position, actual_zone = _current_center_first_hits(pos, fwd, target.unit, max_dist)
        if not exact then return false, "los" end
        if target.objective then
            local player=mod._cached_player and mod._cached_player.player_unit
            local profile=player and _weapon_aim_profile(player)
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
            local player=mod._cached_player and mod._cached_player.player_unit
            local wp=alignment_profile146 or _weapon_aim_profile(player)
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
            if not unit then unit,hit,zone=_shot_first_hit(pos,fwd,distance) end
            if not unit or not hit or not mod._fire_cycle.valid_zone(zone) then return nil,"wall_shield_or_miss" end
            if rear_owner143 and unit~=selected.unit then return nil,'rear_front_owner_changed143' end
            if not _health_alive(unit) then return nil,"not_live" end
            local breed,name,tags=_breed(unit)
            if not breed then return nil,"non_enemy" end
            if tags and tags.witch then
                local core=get_mod("SmartCombatCore")
                local dh=core and core.daemonhost_policy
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
    function _direct_trigger_candidate19(player_unit,pos,fwd,stage)
        local wp=_weapon_aim_profile(player_unit)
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

    function _maybe_auto_fire(target, cam_pos, cam_fwd, t, player_unit)
        if not target then return end
        if target.tracking_only146 then
            _fire_note('structural-clear-fire-unverified146')
            return
        end
        -- HOTFIX85: once the user requests a weapon change, the render-frame
        -- target may not create fresh synthetic trigger tickets during handoff.
        if mod._wield_guard85 and mod._wield_guard85:active(t,player_unit) then return end
        if not target.objective and mod._trigger49_selected and mod._trigger49_selected(player_unit) then return end
        -- UNKNOWN is not a synonym for SINGLE. During wield/ADS/reload or
        -- an unverified action graph, do not let legacy fabricate fire tickets.
        if not target.objective and not target.corruptor then
            local profile=_weapon_aim_profile(player_unit)
            if not profile or not profile.damage_action_name or not profile.mode
                or profile.mode.family=='unknown'
                or profile.mode.configuration_unobserved146 then
                _fire_note('native_cadence_unverified146')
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
        local aligned, alignment_reason = _fire_alignment(target, cam_pos, cam_fwd)
        if not aligned then
            _fire_note(alignment_reason)
            if target.objective then mod._stats.objective_fire_veto = mod._stats.objective_fire_veto + 1 end
            return
        end
        -- HOTFIX63: synthetic legacy trigger must obey the SAME native reach,
        -- target economy and forced-head rules as aim and direct/responsive paths.
        if not target.objective and not target.corruptor
            and shared._weapon_admission63 and _safe_setting('smart_native_weapon_profiles62',true) then
            local profile=_weapon_aim_profile(player_unit)
            local allowed,why=shared._weapon_admission63(player_unit,profile,target,'legacy')
            if not allowed then _fire_note('native_weapon63');return end
        end
        -- HOTFIX61: SMARTSPREAD57 had been wired ONLY to the responsive v49
        -- target callback. This legacy ticket path was firing unrestricted.
        -- Physical LMB, F/G and objectives are not gated by this addition.
        if not target.objective and not target.corruptor and mod._spread57
            and _safe_setting('smart_spread_gate56',true) then
            local profile=_weapon_aim_profile(player_unit)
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
    function mod._trigger49_profile(unit)
        local wa=_read_component(unit,"weapon_action")
        local slot=_read_component(unit,"slot_secondary")
        local key=wa and table.concat({tostring(wa.template_name),tostring(wa.current_action_name),tostring(slot and slot.special_active)},"|")
        -- A transitional UNKNOWN profile must be re-read next fixed step;
        -- otherwise the previous 50ms cache can unnecessarily stall ADS fire.
        local previous=mod._trigger49_cached_profile
        local uncertain=previous and previous.mode and
            (previous.mode.configuration_unobserved146 or previous.mode.family=='unknown')
        if mod._trigger49_profile_unit~=unit or mod._trigger49_key~=key
            or uncertain or _now()>=(mod._trigger49_profile_t or 0) then
            mod._trigger49_profile_unit=unit
            mod._trigger49_key=key;mod._trigger49_profile_t=_now()+0.05
            mod._trigger49_cached_profile=_weapon_aim_profile(unit)
        end
        return mod._trigger49_cached_profile
    end
    function mod._trigger64_mode(unit,objective)
        if _safe_setting("auto_fire",true)~=true then return "off" end
        if objective==true then return "legacy" end
        return mod._trigger64_router:route(true,mod._trigger49_profile(unit),false)
    end
    function mod._trigger49_selected(unit)
        return mod._trigger64_mode(unit,false)=="responsive"
    end
    local function veteran_accuracy18()
        local advisor=get_mod('PenanceAdvisor')
        return advisor and advisor.veteran_accuracy_finish
    end
    mod._trigger49 = mod._trigger49_policy.new({
        require_request_provenance146=true,
        context=function(input)
            local self,service,cache,index=input.handler,input.service,input.cache,input.index
            if not self or not self._player or self._player~=mod._cached_player
                or not _player_is_local_human(self._player) then return nil end
            local unit=self._player.player_unit
            local ok_ext, ude = pcall(ScriptUnit.has_extension, unit, "unit_data_system")
            if not ok_ext then return nil end
            if ude then
                local ok_resimulating, resimulating = pcall(_safe_extension_resimulating, ude)
                if not ok_resimulating or resimulating then return nil end
            end
            local press,pv=_cache_value(self,cache,index,"action_one_pressed")
            local hold,hv=_cache_value(self,cache,index,"action_one_hold")
            local release,rv=_cache_value(self,cache,index,"action_one_release")
            input.pv,input.hv,input.rv=pv,hv,rv
            local raw_press,kp=shared._physical_hold(service,'action_one_pressed')
            local raw_hold,kh=shared._physical_hold(service,'action_one_hold')
            local raw_release,kr=shared._physical_hold(service,'action_one_release')
            local primary=press or hold or release or raw_press or raw_hold or raw_release
                or _input_bool(service,"action_one_hold") or _input_bool(service,"action_one_pressed")
            local hard_manual=false
            for _,name in ipairs(FIRE_MANUAL_ACTIONS) do
                hard_manual=hard_manual or _cache_value(self,cache,index,name) or _input_bool(service,name)
            end
            local manual=hard_manual or primary
            local t=_now()
            local ready,reason,weapon=_fire_ready(unit)
            local saved=mod._frame_input
            mod._frame_input=service;mod._frame_enemy_active=nil;mod._frame_objective_active=nil
            local active=shared._trigger_activation_ok19()
            mod._frame_input=saved;mod._frame_enemy_active=nil;mod._frame_objective_active=nil
            local legacy=mod._fire_ticket or mod._fire_observation
            local profile=_weapon_aim_profile(unit)
            local wa=_read_component(unit,'weapon_action')
            local action_name=Component146.read_field146(wa,'current_action_name')
            local action_start=Component146.read_field146(wa,'start_t')
            local action_context=Component146.read_field146(wa,'action_context_id')
            local action_used=Component146.read_field146(wa,'used_input')
            local native_ok,native_now=pcall(FixedFrame.get_latest_fixed_time)
            local pending=mod._trigger49 and mod._trigger49.pending
            local configured_auto=_safe_setting('auto_fire',true)==true
            local penance_offer,accuracy,penance_rounds,penance_auto
            local session=Managers.state and Managers.state.game_session
            local fixed_step=session and session.fixed_time_step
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
                and mod._trigger49_policy.requested_start143(pending,{action_name=action_name,
                    action_start_t=action_start,native_now=native_now,action_component146=wa,
                    action_context146=action_context,action_used_input146=action_used}) then
                observed_hold=true
            end
            local primary_exact143=primary and not hard_manual
                and kp and kh and kr and pv~=nil and hv~=nil and rv~=nil
                and (raw_press or raw_hold or raw_release)
                and press==raw_press and hold==raw_hold and release==raw_release
            local initial143=not pending and primary_exact143
            local conflict143=observed_hold and primary_exact143 and not penance_offer
            local native_single_ready,native_start_raw
            if not observed_hold and ready and active and (not manual or initial143) and profile and profile.mode
                and mod._trigger49_policy.supports(profile) then
                native_single_ready,native_start_raw=_native_pressed_ready55(unit,profile)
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
            return {native_now=native_ok and native_now or nil,now=t,player=unit,handler=self,manual=manual,primary_conflict143=conflict143==true,
                primary_initial143=conflict143==true and initial143==true and native_single_ready==true,
                ads_root143=ads_root143==true,
                active=active,router=controller,penance_offer=penance_offer,penance_accuracy=accuracy,
                penance_rounds=penance_rounds,penance_auto=penance_auto,native_fixed_step=fixed_step,
                profile=profile,weapon=weapon or Component146.read_field146(wa,'template_name'),
                ready=ready,reason=reason,
                native_single_ready=native_single_ready,
                continuing_auto18=observed_hold and pending.mode=='auto'
                    and (pending.native_shots_in_generation or 0)>0,
                native_start_ready=native_single_ready,native_start_raw=native_start_raw,
                action_name=action_name,
                -- Read from the SAME live weapon-action component used for
                -- action_name. The native start_t marks an action generation,
                -- independent of a reused ActionShoot component/counter.
                action_start_t=action_start,
                action_component146=wa,action_context146=action_context,action_used_input146=action_used,
                shoot_component=_read_component(unit,'action_shoot'),
                enabled=mod:is_enabled() and controller=="responsive",
                allowed=pv~=nil and hv~=nil and rv~=nil and _fire_input_allowed(service),
                busy=_smartdefense_busy(t) or _companion_owns_view(),
                objective_owned=(legacy and legacy.objective==true)
                    or (mod._growth15 and mod._growth15.state and mod._growth15.state.group~=nil)}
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
        cancelled=function() mod._shot_auto_authorization13=nil end,
        target=function(c)
            local pos,fwd=_hook_camera(nil,c.handler._player,c.player,mod._smart_targeting_ext)
            local unit,reason,zone,range,armor,hit,name = _direct_enemy19(c.player,c.profile,pos,fwd,'responsive')
            if not unit then return nil,reason end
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
        shot_observed=function(p,auto_count)
            -- Confirmed weapon-shot timestamp/ammo usage. This is not proof of
            -- a hit; the global outcome correlator awaits a native attack report.
            if not p or not p.target or not p.weapon then return end
            if p.penance_offer then
                local accuracy=veteran_accuracy18()
                if accuracy and accuracy.primary_observed then
                    accuracy.primary_observed(p.penance_offer,p.before_action_component146,
                        p.native_context146,p.native_start_t,auto_count,auto_count and p.action_name)
                end
            end
            local core=get_mod('SmartCombatCore')
            local learning=core and (core.smart_api and core.smart_api:learning())
            if learning and type(learning.aim_shot)=='function' then
                learning.aim_shot(p.target,p.weapon,p.distance,p.zone,p.armor,p.family)
            end
        end,
        burst_observed=function(p,count)
            local accuracy=veteran_accuracy18()
            if accuracy and accuracy.primary_observed then
                accuracy.primary_observed(p.penance_offer,p.before_action_component146,
                    p.native_context146,p.native_start_t,count)
            end
        end,
        admit_continuation143=mod._trigger49_policy.admit_continuation143,
        press=function(i) i.pv[i.index]=true end,
        hold=function(i)
            i.hv[i.index]=true
            local pending=mod._trigger49 and mod._trigger49.pending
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
        mod._trigger49_profile_unit=nil;mod._trigger49_cached_profile=nil
        mod._trigger49_key=nil;mod._trigger49_profile_t=nil
        if not mod._trigger49 then return end
        local pending=mod._trigger49.pending
        mod._trigger49:cancel("lifecycle",function(handler)
            local player=handler._player
            if not pending or not pending.native_seen or pending.native_context146==nil
                or not player or player~=mod._cached_player or player.player_unit~=pending.player then return end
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
        local player=mod._cached_player and mod._cached_player.player_unit
        local routed=player and mod._trigger64_mode(player,false) or "unavailable"
        mod:info("SMARTTRIGGER64 [%s] auto_fire=%s native_router=%s responsive_internal=ON legacy_fallback=ON old_responsive_setting=ignored manual_LMB=untouched",
            tostring(reason),tostring(_safe_setting("auto_fire",true)),tostring(routed))
        staff69:summary(reason)
        if plasma114 then plasma114:summary(reason) end
        if reason=="exit" and _safe_setting("force_headshots",false)==true then
            local wp=player and mod._trigger49_profile(player)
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
            return route~=nil,route and route.raw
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
        local profile=mod._trigger49_profile(unit)
        local native=false
        if not press and ready and not busy and mod._semi55_policy.supports(profile) then
            native=_native_pressed_ready55(unit)==true
        end
        local owned=mod._semi55:tick({enabled=enabled,allowed=_fire_input_allowed(service),
            physical=hold,player=unit,weapon=weapon,profile=profile,
            ready=ready,manual_busy=busy,defense_busy=_smartdefense_busy(_now()) or _companion_owns_view(),
            pressed=press,pressed_cache=values,index=index,now=_now(),
            snapshot=_shot_snapshot(unit),native_press_ready=native})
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
            NativeLifecycle146:drop_drain_for_manual_wield()
            if physical then NativeLifecycle146:manual_handoff(self,cache,service,index) end
            NativeLifecycle146:cancel()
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
            staff69:manual_weapon_switch()
            plasma114:manual_weapon_switch()
            _fire_note(fresh and 'manual_weapon_switch85' or 'native_weapon_switch')
        end
        return true
    end

    local function trigger_tick146(self,cache,service,index)
        local ok,owned=xpcall(function()
            return mod._trigger49:tick({handler=self,cache=cache,service=service,index=index})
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
        return owned
    end
    function _inject_fire(self, cache, service, index)
        local puzzle39=type(get_mod)=="function" and get_mod("SmartPuzzleSolver")
        if puzzle39 and puzzle39.owns_input39 and puzzle39.owns_input39(self,service) then return end

        -- Inspect the fresh native wield cache BEFORE a queued charge teardown.
        -- Otherwise drain_tick can inject an old reload+hold and return before
        -- the physical slot request is examined in this same fixed frame.
        if _manual_weapon_switch85(self,cache,service,index) then return end
        if NativeLifecycle146:drain_tick(self,cache,service,index) then return end
        -- Plasma and staff each own their native conditional charge/shot
        -- sequence. Neither can race the generic legacy trigger.
        if _staff69_tick(self,cache,service,index) then return end
        if plasma114:tick(self,cache,service,index) then return end
        if mod._trigger49 and mod._trigger49.pending then
            if trigger_tick146(self,cache,service,index) then return end
        end
        if NativeLifecycle146:tick(self,cache,service,index) then
            mod._fire_ticket=nil;mod._fire_release_pending=nil
            return
        end
        if _semi55_tick(self,cache,service,index) then return end
        local accuracy=veteran_accuracy18()
        local assist=accuracy and accuracy.offer_ready and self and self._player
            and accuracy.offer_ready(self._player.player_unit,_now())
        if mod._trigger49 and (mod._trigger49.pending or _safe_setting("auto_fire",true)==true or assist) then
            if trigger_tick146(self,cache,service,index) then return end
        end
        if not mod._fire_ticket and not mod._fire_release_pending and not mod._fire_observation then return end
        -- This callback runs AFTER vanilla get_with_filters filled this fixed frame.
        -- Do not touch any other player, orientation value, weapon state, or network RPC.
        if not self or not self._player or self._player ~= mod._cached_player
            or not _player_is_local_human(self._player) then return end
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
        local unit = self._player.player_unit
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
        local pos, fwd = _hook_camera(nil, self._player, unit, mod._smart_targeting_ext)
        if not pos or not fwd then stop("camera"); return end
        local aligned, alignment_reason, actual_zone = _fire_alignment(target, pos, fwd)
        if not aligned then stop(alignment_reason); return end
        if not target.objective and not target.corruptor and mod._spread57
            and _safe_setting('smart_spread_gate56',true) then
            local profile=_weapon_aim_profile(unit)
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
            p.profile=_weapon_aim_profile(unit)
            p.damage = _damage_cache_estimate(unit,target.unit,breed,
                {hit_zone=actual_zone,armor_type=_armor_type(target.unit,breed,actual_zone,"ranged"),distance=target.distance},
                p.profile)
            p.refresh_damage = false
        end
        if not ticket.committed then
            local profile=_weapon_aim_profile(unit)
            if not profile then stop('legacy_native_profile_unavailable'); return end
            local raw
            if not ticket.objective and not ticket.corruptor then
                local can_start
                if profile and profile.damage_action_name then
                    can_start,raw=_native_pressed_ready55(unit,profile)
                end
                if not can_start then stop('legacy_native_route_unavailable');return end
            end
            local wa=_read_component(unit,'weapon_action')
            local ext=ScriptUnit.has_extension(unit,'weapon_system')
            local inventory=_read_component(unit,'inventory')
            local ok,fixed=pcall(FixedFrame.get_latest_fixed_time)
            local context=Component146.read_field146(wa,'action_context_id')
            local start=Component146.read_field146(wa,'start_t')
            local slot=Component146.read_field146(inventory,'wielded_slot')
            if ok and type(fixed)=='number' and fixed==fixed and fixed>=0 and fixed<math.huge
                and context~=nil and type(start)=='number' and slot
                and ext and ext._action_handler and profile.damage_action_name then
                local clock=legacy_control_clock18()
                mod._fire_release_pending={handler=self,player=unit,component=wa,extension=ext,
                    native_handler=ext._action_handler,slot=slot,weapon=ticket.template_name,
                    before_context=context,before_start=start,fixed=fixed,
                    clock=clock,epoch=clock and clock:generation(),simulation=clock and clock:simulation_generation(),
                    action=profile.damage_action_name,raw=raw or 'action_one_pressed'}
            end
            if raw~='action_one_hold' then press_values[index]=true end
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
                damage = _damage_cache_estimate(unit,target.unit,breed,candidate,_weapon_aim_profile(unit))
            end
            ticket.native_action14615=profile.damage_action_name
            mod._fire_observation = { player_unit=unit, template_name=ticket.template_name, objective=ticket.objective,
                target_unit=target.unit, target_hp=hp, damage=damage, profile=profile,
                target_distance=target.distance, aim_zone=target.kind == 'weakspot' and 'weakspot' or target.point_group,
                aim_hit_zone=actual_zone, aim_armor=shot_armor,
                before=_shot_snapshot(unit), deadline=t + CFG.FIRE_OBSERVE_TIME, ticket=ticket }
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
        if not ticket.objective then
            mod._shot_auto_authorization13={player=unit,weapon=ticket.template_name,
                target=target.unit,zone=actual_zone,t=t,origin='auto_legacy',
                action=ticket.native_action14615}
        end
        _fire_note("hold_frames")
    end


end
