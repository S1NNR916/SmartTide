-- HOTFIX13: snapshot of PRE-SPREAD aim. Actual outcomes are collected by Core.
-- This adapter cannot inject input or grant permission to fire.
return function(shared)
    local mod=shared.mod
    -- Prior long-lived module labels still contain 146_01. This unambiguous
    -- per-file runtime marker lets the next client log prove this actual source
    -- was loaded; it is not a claim of successful native shots or hits.
    if type(mod.info)=='function' then
        mod:info('HOTFIX146_RUNTIME_SOURCE release=HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL build=VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL_146_27 scope=SmartAimingNativeTelemetry evidence=MODULE_LOADED_ONLY')
    end
    local Context=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingShotContext')
    local FixedFrame=require('scripts/utilities/fixed_frame')
    local NativeInput=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput')
    mod._shot_context13=Context
    mod._smart_ballistics.context_builder=Context
    local function now() return shared._now() end
    local function safe(fn,...)
        if type(fn)~='function' then return nil end
        local ok,v=pcall(fn,...);return ok and v or nil
    end
    local function component(unit,name) return safe(shared._read_component,unit,name) end
    local function speed(v)
        if not v then return nil end
        return safe(Vector3.length,v)
    end
    function mod._observe_aim13(target,t,err,on_zone)
        if not target or target.objective or target.smart_melee then mod._aim_observation13=nil;return end
        local old=mod._aim_observation13
        local same=old and old.unit==target.unit and old.zone==target.hit_zone
            and type(old.t)=='number' and t>=old.t and t<=old.t+.10
        local settled_since=on_zone and same and old.settled_since or (on_zone and t or nil)
        local motion=mod._tracking_runtime_services and mod._tracking_runtime_services.motion
            and mod._tracking_runtime_services:motion(target.unit) or nil
        local m=target._learning_impact17
        if m and m.after==target.hit_zone and type(m.t)=='number' and t>=m.t and t-m.t<=.30 then
            local core=get_mod('SmartCombatCore');local impact=core and core._smart_learning_impact
            local key=tostring(target.unit)..'|'..tostring(m.before)..'|'..tostring(m.after)..'|'..tostring(m.weapon)
            if impact and key~=mod._impact_aim_choice17 then
                impact.compare('SmartAiming',target.unit,m.before,m.after,{applied=m.applied,
                    before_ttk=m.before_ttk,after_ttk=m.after_ttk,comparable_pool='same_verified_zones'})
                mod._impact_aim_choice17=key
            end
        else mod._impact_aim_choice17=nil end
        mod._aim_observation13={unit=target.unit,zone=target.hit_zone,t=t,err=err,
            settled_since=settled_since,phase=settled_since and t-settled_since>=.08 and 'settled' or 'acquiring',
            motion=motion}
    end
    function mod._decorate_calibration_weapon13(unit,wp)
        if not wp then return end
        local alternate=component(unit,'alternate_fire')
        local loco=component(unit,'locomotion')
        local v=NativeInput.read_field146(loco,'velocity_current') or NativeInput.read_field146(loco,'velocity')
        local m=speed(v)
        local a=mod._aim_observation13
        local at=now()
        if a and (type(a.t)~='number' or type(at)~='number' or at~=at or at<a.t or at-a.t>.10) then a=nil end
        local physical=shared._physical_hold(shared._input_service())
        local origin=not physical and shared._safe_setting('auto_fire',false) and 'auto_trigger' or 'manual_assisted'
        if origin=='auto_trigger' and mod._trigger49_policy and not mod._trigger49_policy.supports(wp) then origin='auto_legacy' end
        local domain=Context.domain31(wp)
        wp.calibration13={enabled=shared._safe_setting('shot_calibration_v13',true)==true,stance=wp.native_state and (wp.native_state.secondary_attack and wp.native_state.name
            or (wp.native_state.ads and 'ads' or 'hip')) or 'unknown',
            motion=m and (m<.25 and 'still' or (m<3 and 'moving' or 'fast')) or 'unknown',
            origin=origin,domain=domain,motion_unit=a and a.unit,
            target_motion=a and a.motion and (a.motion<.03 and 'still' or (a.motion<.30 and 'moving' or 'fast')) or 'unknown'}
        local core22=type(get_mod)=='function' and get_mod('SmartCombatCore');local fb22=core22 and core22._smart_outcomes22
        if fb22 then
            local ok22,id22,buffs22=pcall(fb22.snapshot,fb22,'slot_secondary',unit)
            if ok22 then wp.calibration13.identity22=id22;wp.calibration13.buffs22=buffs22 end
        end
        if mod._penance_spread and mod._penance_spread.current_spread_axes then
            local ok,y,p=pcall(mod._penance_spread.current_spread_axes,mod._penance_spread,unit,wp)
            if ok and type(y)=='number' and type(p)=='number' then wp.native_spread_yaw_rad,wp.native_spread_pitch_rad=y,p end
        end
    end
    function mod._native_shot_context13(action,domain,fire_config,actual_charge22)
        if not mod:is_enabled() then return nil end
        local player,unit,targeting,world=shared._direct_local_context()
        if not world or action._player_unit~=unit or action._physics_world~=world
            or action._smart_targeting_extension~=targeting then return nil end
        local t=now()
        local target=mod._target
        local wp=shared._weapon_aim_profile(unit)
        wp.calibration13=wp.calibration13 or {};wp.calibration13.domain=domain
        local service=shared._input_service()
        local held,held_known=shared._physical_hold(service)
        local pressed,pressed_known=shared._physical_hold(service,'action_one_pressed')
        local physical=held or pressed
        local auth=mod._shot_auto_authorization13
        local native=action._weapon_action_component
        local native_weapon=NativeInput.read_field146(native,'template_name')
        local native_action=NativeInput.read_field146(native,'current_action_name')
        -- ResponsiveTrigger retains the read proxy. ActionShoot owns the
        -- write proxy for the same unit component. They are distinct tables.
        local data=action._unit_data_extension
        local shoot=data and data==ScriptUnit.has_extension(unit,"unit_data_system")
            and action._action_shoot_component and action._action_shoot_component==data:write_component("action_shoot")
            and data:read_component("action_shoot") or nil
        local origin=Context.native_origin14615(auth,unit,native_weapon,native_action,t,
            held,held_known,pressed,pressed_known,NativeInput.read_field146(native,'start_t'),
            safe(FixedFrame.get_latest_fixed_time),shoot,
            NativeInput.read_field146(native,'action_context_id'))
        local auto=origin=='auto_trigger' or origin=='auto_legacy' or origin=='auto_charge_native'
        local pos,fwd=shared._hook_camera(nil,player,unit)
        local current,zone,dist
        if target and not target.objective and pos and fwd and shared._health_alive(target.unit) then
            -- Match the same current native/manual range used by acquisition.
            -- The legacy saved55m value is not the active AUTO_NATIVE limit.
            local range_plan=safe(shared._range_plan146,wp)
            local scan_range=range_plan and tonumber(range_plan.search)
            if not scan_range or scan_range~=scan_range or scan_range<=0 or scan_range>=math.huge then
                scan_range=tonumber(shared._safe_setting('max_enemy_distance',55)) or 55
            end
            -- The decoded callback configuration is the observed native
            -- contract. Do not attribute a geometry sample from a different
            -- prospective configuration to this actual shot.
            local compatible=domain~='hitscan' or (wp.native_collision_kind28=='shoot_hit_scan'
                and wp.native_collision_config28==fire_config)
            local ok,_,p,z
            if compatible then ok,_,p,z=shared._current_center_first_hits(pos,fwd,target.unit,scan_range,false,wp) end
            if ok then current,zone,dist=target.unit,z,Vector3.length(p-pos) end
        end
        if current and target and current==target.unit and zone==target.hit_zone then
            mod._zone_shot19={unit=current,zone=zone,t=t}
        end
        if not shared._safe_setting('shot_calibration_v13',true) then return nil end
        local a=mod._aim_observation13
        local settled=a and target and current==target.unit and a.unit==target.unit and a.zone==target.hit_zone
            and zone==target.hit_zone and t>=a.t and t-a.t<=.10 and a.phase=='settled'
            and t>=(mod._release_until or 0)
        if physical and settled and not auto then origin='manual_assisted' end
        -- An automatic press for a DIFFERENT enemy is not a model-guided shot.
        if auto and target and auth.target~=target.unit then settled=false end
        local point={unit=target and target.unit,hit_zone=target and target.hit_zone or 'unknown',
            armor_type=target and target.armor_type or 'unknown',distance=target and target.distance or dist,
            visible=current~=nil,live=target and shared._health_alive(target.unit) or false}
        -- The trigger has its own fresh native target certificate. Do not impose
        -- an 80ms firing delay or discard every legitimate first semiauto shot.
        -- Manual shots still need observed settled alignment and their own cohort.
        local verified_auto=auto and target and not target.objective and current==target.unit
            and auth.target==target.unit and auth.zone==target.hit_zone and zone==target.hit_zone
            and t>=(mod._release_until or 0)
        local phase=verified_auto and 'trigger_verified' or (settled and 'settled' or 'acquiring')
        local ctx=Context.make(wp,point,origin,phase)
        -- Event evidence is a request attached to this ACTUAL native shooting
        -- context. It is never promoted to a head hit, explosion, damage or kill.
        -- A target can retain its event proposal while a manual or off-zone shot
        -- occurs; such a shot must NOT be attributed to that proposal.
        local event2026=target and (target.nurgle_event2026
            or target.event2026 and target.event2026.event)
        if event2026 and event2026.trigger=='PREDICTED_NOT_CONFIRMED'
            and target.hit_zone=='head' then
            ctx.event2026_proposed=true
            ctx.event2026_native_head_ray=zone=='head' and current==target.unit
            ctx.event2026_explosion_start='UNKNOWN'
            ctx.event2026_server_damage='UNKNOWN'
            ctx.event2026_confirmed_kills='UNKNOWN'
            if ctx.event2026_native_head_ray and type(mod._live_event146)=='function' then
                mod._live_event146('EVENT2026_HEAD_SHOT_CONTEXT','HEAD_RAY_VERIFIED_NOT_DAMAGE',t)
            end
        end
        if target and type(target.aoe116)=='table' then
            local ev=target.aoe116.evidence
            if type(ev)=='table' then
                ctx.predicted_hits146=tonumber(ev.coverage)
                ctx.predicted_kills146=tonumber(ev.predicted_kills_proxy)
                ctx.prediction_basis146=ev.geometry_source
            end
        end
        if type(actual_charge22)=='number' then ctx.charge22=actual_charge22 end
        local special=action._inventory_slot_component and action._inventory_slot_component.special_active
        local template=fire_config and (fire_config.hit_scan_template
            or (special and fire_config.shotshell_special) or fire_config.shotshell)
        local damage=template and template.damage
        local profile=damage and damage.impact and damage.impact.damage_profile
        local b=target and mod._smart_ballistics.estimate(wp,target,nil,true)
        local impact=target and target._learning_impact17
        if not impact or impact.after~=point.hit_zone or impact.weapon~=wp.template_name
            or type(impact.t)~='number' or t<impact.t or t-impact.t>.30 then impact=nil end
        if verified_auto and impact and impact.comparison=='same-verified-zones-same-hysteresis' then
            ctx.policy_variant=impact.applied and impact.before~=impact.after and 'candidate' or 'baseline'
        end
        local core22=type(get_mod)=='function' and get_mod('SmartCombatCore');local fb22=core22 and core22._smart_outcomes22
        local outcome22
        if fb22 and target and not target.objective and actual_charge22==1
            and (verified_auto or (physical and settled))
            and type(profile)=='table' and profile.name==target.damage_source_profile22
            and type(target.native_damage22)=='number'
            and type(target.native_damage_at22)=='number' and t>=target.native_damage_at22 and t-target.native_damage_at22<=.20
            and target.native_identity22==ctx.identity22 and target.native_buffs22==ctx.buffs22 then
            ctx.damage_profile22=target.damage_source_profile22
            local ok22,_,token22=pcall(fb22.ranged_estimate,fb22,ctx,target.native_damage22)
            if ok22 then outcome22=token22 end
        end
        return ctx,{impact17=impact,outcome22=outcome22,actual_charge22=actual_charge22,owner=unit,target=target and not target.objective and target.unit or nil,
            prior=b and b.prior,expected_damage=target and (target.native_damage22 or target.damage_estimate),
            profile=type(profile)=='table' and profile.name or nil,excluded=target and target.objective==true,
            alignment_error=a and a.err,projected_ttk=target and target.shared_projected_ttk},wp
    end
    if type(mod.command)=='function' then
        mod:command('smarthit_trace146','Read-only bounded native shot outcome trace (no unit/account IDs)',function()
            local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
            local shots=core and core._smart_effectiveness and core._smart_effectiveness.shots
            if not shots or type(shots.trace146)~='function' then return end
            local rows=shots.trace146()
            mod:info('SMARTNATIVE146 release=HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL trace_records=%d',#rows)
            for i=math.max(1,#rows-23),#rows do
                local r=rows[i]
                mod:info('SMARTNATIVE146 shot=%d stage=%s reason=%s weapon=%s mode=%s predicted_hits=%s predicted_kills=%s contacts=%d damage=%.2f kills=%d event=%s',
                    r.id,r.stage,r.why,r.weapon,r.mode,tostring(r.predicted_hits),
                    tostring(r.predicted_kills),r.contacts,r.damage,r.kills,r.event)
            end
        end)
        mod:command('smarthit_status','Read-only native shot calibration and tracking status',function()
            local core=get_mod('SmartCombatCore');local service=core and core._smart_effectiveness
            local c=service and service.shots
            if not c then mod:echo('SmartHit: calibration unavailable');return end
            local s=c.summary();local tracking=mod._tracking_runtime_services
            local r=tracking and tracking.summary and tracking:summary() or {}
            local text=string.format('SMARTHIT13 shots(total/session)=%d/%d complete=%d target_hit=%d target_miss=%d zone_hit=%d unknown=%d calibrated=%d contexts=%d server_reports=%d ambiguous=%d conflicts=%d | auto=%d manual_aligned=%d manual_free=%d | tracking=%d feedforward=%d lead_veto=%d capped=%d',
                s.native_shots or 0,s.session_native_shots or 0,s.local_complete or 0,s.local_target_hit or 0,s.local_target_miss or 0,s.local_zone_hit or 0,s.unknown or 0,
                s.calibration_samples or 0,s.contexts or 0,s.matched_reports or 0,s.ambiguous_reports or 0,s.server_local_conflict or 0,
                (s.cohort_auto_trigger or 0)+(s.cohort_auto_legacy or 0),s.cohort_manual_assisted or 0,s.cohort_manual_unassisted or 0,
                r.frames or 0,r.feedforward or 0,r.lead_veto or 0,r.saturated or 0)
            mod:info('SMARTNATIVE146 AUTO session_shots=%d shots_with_contact=%d damage_reports=%d damage=%.2f kills=%d unknown_input_shots=%d',
                s.session_auto_native_shots14615 or 0,s.session_auto_shots_with_contact14615 or 0,
                s.session_auto_damage_reports14615 or 0,s.session_auto_damage14615 or 0,
                s.session_auto_kills14615 or 0,s.session_unknown_input_shots14615 or 0)
            mod:info('%s | unknown_reports=%d missing_victim=%d missing_attacker=%d missing_profile=%d',
                text,s.unknown_reports or 0,s.reports_missing_victim146 or 0,
                s.reports_missing_attacker146 or 0,s.reports_missing_profile146 or 0)
            mod:echo('%s',text)
        end)
    end
end
