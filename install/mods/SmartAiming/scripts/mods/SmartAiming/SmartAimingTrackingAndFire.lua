-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 2524-2827
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _angle = shared._angle
    local _angle_delta = shared._angle_delta
    local _breed = shared._breed
    local _candidate_point = shared._candidate_point
    local _center_region = shared._center_region
    local _current_center_first_hits = shared._current_center_first_hits
    local _dir_to_yaw_pitch = shared._dir_to_yaw_pitch
    local _enemy_fov_deg_for_target = shared._enemy_fov_deg_for_target
    local _enemy_settings = shared._enemy_settings
    local _input_bool = shared._input_bool
    local _input_service = shared._input_service
    local _is_center_zone = shared._is_center_zone
    local _manual_head_input = shared._manual_head_input
    local _manual_head_limit = shared._manual_head_limit
    local _manual_override = shared._manual_override
    local _natural_weakspot = shared._natural_weakspot
    local _node_pos = shared._node_pos
    local _ray_first_hit = shared._ray_first_hit
    local _safe_setting = shared._safe_setting
    local _smooth_step = shared._smooth_step
    local _sticky_gain = shared._sticky_gain
    local _target_alive = shared._target_alive
    local _weapon_aim_profile = shared._weapon_aim_profile
    local mod = shared.mod
    mod._aim_economy74=mod:io_dofile(
        'SmartAiming/scripts/mods/SmartAiming/SmartAimEconomy').new(function(c)
        local spread=mod._spread57
        if not spread or type(spread.allows)~='function' then
            return true,'spread-sensor-unavailable'
        end
        local delta=c.point-c.camera
        local len=Vector3.length(delta)
        if len<=0.05 then return true,'zero-prospective-direction' end
        return spread:allows({
            player=c.player,target=c.target,profile=c.profile,
            position=c.camera,direction=delta/len,distance=c.distance,
            zone=c.zone,now=c.now,requested=c.requested,
            disabler=false,imminent=c.imminent,force_head=c.force_head,prospective=true,
        })
    end)
    local function _economical_aim74(self,target,t,cam_pos,point,profile)
        local guard=mod._aim_economy74
        if not guard or not target then return true end
        local player=mod._cached_player and mod._cached_player.player_unit
            or (self and self._player and self._player.player_unit)
        profile=profile or (player and _weapon_aim_profile(player))
        local tags
        if target.unit then local _,_,x=_breed(target.unit); tags=x end
        local service=_input_service()
        local manual=service and (_input_bool(service,'action_one_pressed')
            or _input_bool(service,'action_one_hold')) or false
        local imminent=shared._dot_fire_decision146 and select(2,shared._dot_fire_decision146(target.unit,target.distance)) or false
        -- NEXT30: consume the existing observer's revision, without scanning
        -- buffs or applying modifiers. The native spread owner still decides.
        local mortis_revision30
        if not manual and player and type(get_mod)=='function' then
            local ok,mortis=pcall(get_mod,'SmartMortis')
            if ok and mortis and type(mortis.mortis_revision30)=='function' then
                local read,revision=pcall(mortis.mortis_revision30,player,t)
                if read and type(revision)=='number' and revision==revision
                    and revision>=0 and revision<math.huge then mortis_revision30=revision end
            end
        end
        local allowed,reason=guard:allows({
            auto_fire=_safe_setting('auto_fire',false)==true,
            trigger=shared._trigger_activation_ok19 and shared._trigger_activation_ok19() or false,
            spread_gate=_safe_setting('smart_spread_gate56',true)==true,
            manual=manual,objective=target.objective==true,
            melee=target.smart_melee==true,
            imminent=imminent,urgent=imminent or target.disabler==true or target.rescue_focus==true
                or (target.rear360==true and (target.rear_risk_tier146 or 0)>=4)
                or target.corruptor==true or (tags and tags.disabler==true) or false,
            player=player,target=target.unit,profile=profile,point=point,
            camera=cam_pos,requested=target,zone=target.hit_zone,
            distance=tonumber(target.distance) or Vector3.length(point-cam_pos),
            force_head=mod._headshots_for_weapon and profile
                and mod._headshots_for_weapon(profile)==true or false,
            weapon_key=profile and (tostring(profile.template_name)..'/'..tostring(profile.mode_key)) or '-',
            mortis_revision30=mortis_revision30,
            now=t,
        })
        if t>=(mod._aim_economy74_log_t or 0) and guard.stats.checks>0 then
            mod._aim_economy74_log_t=t+10
            mod:info('SMARTAIM ECONOMY74 checks=%d veto=%d passed=%d cached=%d errors=%d skipped=%d last=%s',
                guard.stats.checks,guard.stats.veto,guard.stats.passed,
                guard.stats.cached,guard.stats.errors,guard.stats.skipped,
                tostring(guard.stats.last_reason))
        end
        if not allowed then
            target.aim_satisfied=false
            mod._aim_observation13=nil
        end
        return allowed,reason
    end
    function _good_aim_region(target, cam_pos, cam_fwd, dy, dp,profile)
        if target.objective then return false end
        local reach=target.distance+(target.rear360 and 0.5 or 1)
        local hit, _, _, zone = _current_center_first_hits(cam_pos, cam_fwd, target.unit, reach,false,not target.smart_melee and profile or nil)
        local breed = _breed(target.unit)
        if target.force_headshot then
            local valid=hit and mod._headshot_policy.is_head(zone,_natural_weakspot(breed,zone))
            target.center_settled=false
            return valid==true, valid and "head_exact" or nil, hit and zone or nil
        end
        if target.point_group == 'manual' and hit
            and (zone == 'head' or _natural_weakspot(breed, zone)) then
            return true, 'manual_hit', zone
        end
        -- Preserve a deliberate manual head lock, but do NOT yield merely because
        -- the reticle passes near an unrelated head while steering to a selected
        -- damage/armor point.
        local near = target.point_group == 'manual' and _candidate_point(target) or nil
        if near then
            local distance = Vector3.length(near - cam_pos)
            if _angle(cam_fwd, near - cam_pos) <= _manual_head_limit(distance) then
                local visible, _, _, head_zone = _ray_first_hit(cam_pos, near, target.unit,false,not target.smart_melee and profile or nil)
                if visible and (head_zone == "head" or _natural_weakspot(breed, head_zone)) then
                    return true, "manual_near", hit and zone or nil
                end
            end
        end
        -- HF14624: a HEAD/weakspot selected behind a shield must have a
        -- corresponding success condition. A center-mass-only arrival test
        -- makes the camera follow the head forever but never considers it
        -- aligned. This requires the CURRENT native center-ray to hit the
        -- exact selected zone; it NEVER authorizes firing into the shield.
        if hit and not target.objective and not target.smart_melee
            and (target.point_group=='weakspot' or target.shield_head14624==true)
            and type(target.hit_zone)=='string' and zone==target.hit_zone
            and not (shared._is_blocking_shield_zone and
                shared._is_blocking_shield_zone(zone,target.unit)) then
            local wanted=_candidate_point(target)
            local aim_error=wanted and _angle(cam_fwd,wanted-cam_pos)
            if aim_error and aim_error<=3*RAD then
                target.center_settled=false
                return true,'native_weakspot_zone14624',zone
            end
        end
        if target.point_group == "center" and hit and _is_center_zone(zone) then
            if dy == nil or dp == nil then
                local want_y, want_p = _dir_to_yaw_pitch(_candidate_point(target) - cam_pos)
                local aim_y, aim_p = _dir_to_yaw_pitch(cam_fwd)
                if not want_y or not aim_y then return false, nil, zone end
                dy, dp = _angle_delta(aim_y, want_y), _angle_delta(aim_p, want_p)
            end
            local ratio = _center_region(target, dy, dp)
            local limit = target.center_settled and CFG.CENTER_REGION_EXIT or 1
            if ratio <= limit then
                target.center_settled = true
                return true, "center_region", zone
            end
        end
        target.center_settled = false
        return false, nil, hit and zone or nil
    end

    local function aim_finite47(value)
        return type(value)=="number" and value==value and math.abs(value)<math.huge
    end
    local function aim_invalid47(reason,t)
        if aim_finite47(t) and t>=(mod._aim_invalid_next47 or -100) then
            mod._aim_invalid_next47=t+2
            mod:warning("AIM47 owner=SmartAiming boundary=%s applied=false",reason)
        end
        return false
    end
    function _apply_aim(self, target, dt, t, cam_pos, cam_fwd, rear_verified_in_callback)
        if target and target.corruptor and not _safe_setting("enemy_assist",true) then return false end
        if target and target.rear360 then target.aim_satisfied=false end
        local o = self and self._orientation
        local point = _candidate_point(target)
        if not o or not point or not cam_pos then return false end
        if not (aim_finite47(o.yaw) and aim_finite47(o.pitch) and aim_finite47(dt) and dt>=0) then
            return aim_invalid47("orientation-or-dt",t)
        end
        -- Yield a fast manual turn before expensive target/lead work, even
        -- when the old target bearing could not be calculated this frame.
        if _manual_override(self,0,0,t,dt) or t<(mod._release_until or 0) then
            target.aim_satisfied=false
            mod._sticky_unit,mod._sticky_age=nil,0
            mod._aim_observation13=nil
            if mod._tracking_runtime_services then mod._tracking_runtime_services:reset() end
            if mod._recoil73 then mod._recoil73:reset() end
            return false
        end
        local projectile_forecast
        local player=mod._cached_player and mod._cached_player.player_unit
        local profile=not target.smart_melee and not target.objective and player
            and _weapon_aim_profile(player) or nil
        target.tracking_mode146=profile and profile.mode_key
        if shared._projectile_aim_point then
            local lead,forecast,required=shared._projectile_aim_point(target,cam_pos,t,profile)
            if required and not lead then
                target.aim_satisfied=false
                return false
            end
            if lead then point=lead;projectile_forecast=forecast end
        end
        if mod._zones81 and not target.smart_melee and not target.objective then
            local last=mod._aim_last_zone81
            local capped,state=mod._zones81.zone_transition({
                unit=target.unit,zone=target.hit_zone,weapon=target.template_name,
                now=t,previous=last,objective=target.objective,melee=target.smart_melee,
            },mod._aim_transition81)
            mod._aim_transition81=state
            mod._aim_last_zone81={unit=target.unit,zone=target.hit_zone,
                weapon=target.template_name,at=t}
            mod._aim_intra_capped81=capped
        else
            mod._aim_transition81=nil
            mod._aim_last_zone81=nil
            mod._aim_intra_capped81=false
        end
        if target.rear360 and not rear_verified_in_callback then
            local refreshed,reason
            if mod._rear360_revalidate146 then
                refreshed,reason=mod._rear360_revalidate146(cam_pos,cam_fwd,t,target.unit)
            end
            if not refreshed then
                target.aim_satisfied=false
                if reason=='temporary-target-unverified146' then
                    -- Preserve identity for a *short* genuine LOS gap, never
                    -- steer or fire through it. A fresh ray will be mandatory.
                    local soft=mod._rear360_occlusion_hold146
                    if not soft or soft.target~=target or t<soft.since or t>soft.expires then
                        mod._rear360_occlusion_hold146={target=target,
                            weapon=target.template_name,since=t,expires=t+0.14}
                    end
                else
                    mod._rear360_occlusion_hold146=nil
                    if mod._tracking_runtime_services then mod._tracking_runtime_services:reset() end
                end
                if mod._live_event146 then
                    mod._live_event146('REAR360_ABORTED',reason or 'no_native_revalidation',t)
                end
                return false
            end
            point=refreshed.point_box:unbox()
            target.hit_zone=refreshed.hit_zone
            target.point_box=refreshed.point_box
            target.node_name=refreshed.node_name
            target.point_group=refreshed.point_group
            target.kind=refreshed.kind
            target.tracking_only146=refreshed.tracking_only146
            target.error=refreshed.error
            target.distance=refreshed.distance
            target.rear_risk_tier146=refreshed.rear_risk_tier146
            target.rear_risk_reason146=refreshed.rear_risk_reason146
            target.rear_tti146=refreshed.rear_tti146
            target.rear_turn_time146=refreshed.rear_turn_time146
            target.rear_defense_first146=refreshed.rear_defense_first146
            target.offense_rank14613=refreshed.offense_rank14613
            target.priority_reason102=refreshed.priority_reason102
            target.threat_tier146,target.threat_tti146=refreshed.threat_tier146,refreshed.threat_tti146
        end
        if target.smart_melee and (not target.melee_fov19 or
            shared._angle(cam_fwd,point-cam_pos)>target.melee_fov19*RAD) then return false end
        -- Do not magnetize the view toward targets that the same spread gate
        -- would reject even after convergence onto the selected hit zone.
        -- Urgent disablers, objectives, manual LMB and melee remain unchanged.
        if not _economical_aim74(self,target,t,cam_pos,point,profile) then return false end
        target.aim_satisfied = false
        local model_mode = (not target.objective or target.corruptor) and not target.smart_melee
            and _safe_setting("model_guided_convergence", true)==true
        local follow = (model_mode or target.smart_melee) and _safe_setting("tracking_controller_v46",true)
            and mod._tracking_runtime_services or nil
        local desired_yaw, desired_pitch = _dir_to_yaw_pitch(point - cam_pos)
        if not (aim_finite47(desired_yaw) and aim_finite47(desired_pitch)) then
            return aim_invalid47("target-bearing",t)
        end
        local aim_yaw, aim_pitch = _dir_to_yaw_pitch(cam_fwd)
        if (aim_yaw ~= nil and not aim_finite47(aim_yaw)) or (aim_pitch ~= nil and not aim_finite47(aim_pitch)) then
            return aim_invalid47("camera-direction",t)
        end
        local dy = _angle_delta(aim_yaw or o.yaw, desired_yaw)
        local dp = _angle_delta(aim_pitch or o.pitch, desired_pitch)
        local err = math.sqrt(dy * dy + dp * dp)
        if _manual_override(self, dy, dp, t, dt) or t < (mod._release_until or 0) then
            mod._sticky_unit, mod._sticky_age = nil, 0
            mod._aim_observation13=nil
            if follow then follow:reset() end
            if mod._recoil73 then mod._recoil73:reset() end
            return false
        end
        if _manual_head_input(self, target, cam_pos, cam_fwd, dy, dp) then
            -- A slow deliberate head adjustment is not hand jitter to be pulled back
            -- into the torso. Yield only; no added angle and no permission to fire.
            mod._stats.manual_head_frames = mod._stats.manual_head_frames + 1
            mod._stats.manual_head_input_frames = mod._stats.manual_head_input_frames + 1
            mod._aim_observation13=nil
            if follow then follow:reset() end
            if mod._recoil73 then mod._recoil73:reset() end
            return false
        end
        local gain = _sticky_gain(target, dt)
        local was_settled = target.center_settled
        local satisfied, region, zone
        if projectile_forecast then
            satisfied=err<=projectile_forecast.angle
            region,zone="projectile_prediction",target.hit_zone
        else
            satisfied,region,zone=_good_aim_region(target, cam_pos, cam_fwd, dy, dp,profile)
        end
        if satisfied and target.rear360 then
            -- Detection/rotation is not permission to shoot: the NORMAL
            -- center-ray / hit-zone verification still governs fire.
            if projectile_forecast then
                local hit,_,_,hit_zone=_current_center_first_hits(cam_pos,cam_fwd,
                    target.unit,target.distance+0.5,false,profile)
                satisfied=hit and hit_zone==target.hit_zone
            else
                -- Region evaluation already read this precise center ray.
                satisfied=zone~=nil and zone==target.hit_zone
            end
            if satisfied and mod._live_event146 then mod._live_event146('REAR360_ALIGNED','native_center_ray',t,err*DEG) end
        end
        if target.tracking_only146 then
            -- Position-only acquisition is not a native hit-zone or real fire alignment.
            -- Continue bounded tracking, but leave all synthetic fire disabled.
            satisfied=false
            target.aim_satisfied=false
        end
        if satisfied then
            -- Reaching the live hit zone ends an intra-unit correction cap.
            if mod._aim_intra_capped81 and mod._aim_transition81
                and mod._aim_transition81.unit==target.unit
                and mod._aim_transition81.to_zone==target.hit_zone then
                mod._aim_transition81=nil
                mod._aim_intra_capped81=false
            end
            -- Near-head protection is NOT permission to auto-fire into empty space.
            target.aim_satisfied = region ~= "manual_near"
            mod._stats.steady_region_frames = mod._stats.steady_region_frames + 1
            if region == "manual_hit" or region == "manual_near" then
                mod._stats.manual_head_frames = mod._stats.manual_head_frames + 1
            elseif region == "center_region" then
                if target.guiding then mod._stats.guidance_arrivals = mod._stats.guidance_arrivals + 1 end
                target.guiding = false
            end
            -- HOTFIX13: a good region is an arrival state, not a reason to stop
            -- following its live motion. Deliberate protected/manual points still yield.
            if not follow or (target.point_group=="manual" and not target.motion_anchor13) then
                if mod._observe_aim13 then mod._observe_aim13(target,t,err,zone==target.hit_zone) end
                return false
            end
        end
        -- A protected point whose head is no longer available waits for the next
        -- bounded scan instead of beginning a new point-magnet path of its own.
        if target.point_group == "manual" and not (follow and target.motion_anchor13) then
            mod._aim_observation13=nil
            if follow then follow:reset() end
            return false
        end
        if was_settled and target.guide_limit and err <= target.guide_limit and not target.objective then
            -- Leaving the region resumes the same bounded route, not a fresh
            -- wide-cone acquisition or a snap to a skeleton point.
            target.guiding = true
            mod._stats.guidance_starts = mod._stats.guidance_starts + 1
        end
        local objective = target.objective and not target.corruptor
        local melee = target.smart_melee == true
        local fov = melee and (target.melee_fov19 or 1.3) or (objective
            and (tonumber(_safe_setting("objective_fov", 10.0)) or 10.0)
            or _enemy_fov_deg_for_target(target))
        local strength, speed
        local profile_speed_cap18
        if melee then
            strength, speed = target.melee_strength19 or 25, target.melee_speed19 or 10
        elseif objective then
            strength = tonumber(_safe_setting("objective_strength", 65)) or 65
            speed = tonumber(_safe_setting("objective_max_speed", 240)) or 240
        else
            local _, configured_strength, configured_speed = _enemy_settings()
            strength, speed = mod._trigger_profile.correction(configured_strength, configured_speed)
        end
        -- Rear360 is an independent angular-speed lane. No modification to
        -- the normal Rage/Semi Rage profile, no synthetic camera teleport.
        -- Only a CURRENT revalidated rear target reaches this code path.
        if target.rear360==true and not objective and not melee then
            local urgent=(tonumber(target.rear_risk_tier146) or 0)>=4
            local setting=urgent and 'rear360_urgent_speed146' or 'rear360_turn_speed146'
            local fallback=urgent and 1800 or 1440
            local requested=tonumber(_safe_setting(setting,fallback))
            if not requested or requested~=requested or requested==math.huge
                or requested==-math.huge then requested=fallback end
            speed=math.max(120,math.min(3000,requested))
        end
        profile_speed_cap18 = math.max(0, tonumber(speed) or 0)
        local gain_error
        if target.guiding and not objective then
            -- Use the validated admission proximity, not distance to an out-of-cone
            -- destination. Otherwise arm capture gives zero correction toward center.
            gain_error = math.min(err, target.guide_seed or err)
            mod._stats.guidance_frames = mod._stats.guidance_frames + 1
        end
        local radius = 0
        if target.point_group == "center" and _is_center_zone(zone) then
            local ratio = _center_region(target, dy, dp)
            if ratio > 1 then radius = math.max(0, err / ratio - 2 * CFG.AIM_DEADZONE_DEG * RAD) end
        end
        local learning_core = get_mod('SmartCombatCore')
        local learner = learning_core and (learning_core.smart_api and learning_core.smart_api:learning())
        if learner and not target.objective and (not melee or target.melee_learning19) then
            local family19=melee and 'SmartMelee' or 'SmartAiming'
            local metric19=melee and 'melee_tracking_speed19' or 'tracking_speed'
            local lctx = { weapon = target.template_name or mod._fire_weapon or 'unknown',
                distance = learner.bucket(target.distance, {6,14,28,45}),
                zone = target.kind == 'weakspot' and 'weakspot' or target.point_group }
            -- Estimate undertracking/oscillation from measured angular error,
            -- NEVER from a guessed hit. Sampling is bounded to <= 4 Hz.
            local probe_key19=melee and "_smart_learning_melee_probe19" or "_smart_learning_tracking_probe"
            local next_key19=melee and "_smart_learning_melee_next19" or "_smart_learning_next_probe_t"
            local probe = mod[probe_key19]
            if t >= (mod[next_key19] or 0) then
                if probe and probe.unit == target.unit and t - probe.t >= 0.20 and t - probe.t <= 1.25
                    and err > 0.005 and probe.err > 0.005 then
                    local flipped = (probe.dy * dy < 0 and math.abs(dy) > 0.004 and math.abs(probe.dy) > 0.004)
                        or (probe.dp * dp < 0 and math.abs(dp) > 0.004 and math.abs(probe.dp) > 0.004)
                    if flipped and err >= probe.err * 0.65 then
                        learner.observe(family19, lctx, metric19, -0.6, 'angular_oscillation_proxy')
                    elseif err >= probe.err * 0.95 and target.guiding then
                        learner.observe(family19, lctx, metric19, 0.40, 'angular_undertracking_proxy')
                    end
                end
                mod[probe_key19] = {unit=target.unit, t=t, err=err, dy=dy, dp=dp}
                mod[next_key19] = t + 0.25
            end
            local multiplier = learner.adjust(family19, lctx, metric19, 1, 0.09)
            speed = speed * multiplier
            strength = strength * multiplier
        end
        if not follow and not objective and not melee and mod._tracking_runtime_services
            and _safe_setting('tracking_controller_v46',true) then
            local speed_ratio,strength_ratio=mod._tracking_runtime_services:adjust(target,dy,dp,dt,t)
            speed=speed*speed_ratio
            strength=strength*strength_ratio
        end
        if model_mode then
            local boost=math.max(1,math.min(2.5,
                tonumber(_safe_setting("model_guided_strength_multiplier",1.55)) or 1.55))
            strength=math.min(100,strength*boost)
            -- HOTFIX55: model-guided convergence must never silently override the
            -- explicitly selected angular rate. The user profile remains the
            -- hard ceiling after all adaptive boosts below.
        end
        -- Strength-only adaptive recovery on verified native camera recoil.
        -- No extra camera angle is injected; the existing target error remains
        -- the sole requested correction and manual mouse movement always wins.
        if mod._recoil73 and not melee and not objective
            and _safe_setting('smart_recoil_adaptive73',true)==true
            and _safe_setting('auto_fire',true)==true then
            local ratio=mod._recoil73:adjust(mod._recoil73_unit,target.template_name or 'unknown',t,dt,
                profile and profile.mode_key)
            strength=math.min(100,strength*ratio)
        elseif mod._recoil73 and mod._recoil73.state then mod._recoil73:reset() end
        -- A fresh, same-actor shield-to-exposed-zone guide already has
        -- bounded silhouette and native hit-zone checks. Do not reapply the
        -- generic 360/720 deg/s zone-transition throttle to this route.
        if mod._aim_intra_capped81 and not target.rear360
            and target.shield_same_unit_next7~=true then
            -- Preserve close-zone anti-oscillation near the hitbox, but do not
            -- make Rage/Semi Rage crawl at 360 deg/s when a moving torso/head
            -- has displaced the verified point by several degrees. The same
            -- angular-rate cap, ray admission and manual override still apply.
            local aggressive_zone=not mod._spectator80_effective and not objective and not melee
                and (_safe_setting('aim_profile80','legit')=='rage'
                    or _safe_setting('aim_profile80','legit')=='semi_rage')
            if aggressive_zone and err>=1.8*RAD then
                strength=math.min(strength,55)
                speed=math.min(speed,720)
            else
                strength=math.min(strength,20)
                speed=math.min(speed,360)
            end
        end
        speed=math.max(0,math.min(speed,profile_speed_cap18))
        local rate18=mod._rate_status18
        if not rate18 then rate18={};mod._rate_status18=rate18 end
        local profile18=target.smart_melee and "melee" or (objective and "objective"
            or (((shared._trigger_activation_ok19 and shared._trigger_activation_ok19())
                or (not shared._trigger_activation_ok19 and _safe_setting("auto_fire",false))) and "auto" or "manual"))
        local changed18=rate18.profile~=profile18 or rate18.configured~=profile_speed_cap18
            or rate18.model~=model_mode or rate18.intra_zone81~=mod._aim_intra_capped81
        rate18.profile=profile18;rate18.configured=profile_speed_cap18
        rate18.effective=speed;rate18.strength=strength;rate18.intra_zone81=mod._aim_intra_capped81
        rate18.model=model_mode;rate18.frame_dt=dt;rate18.at=t
        -- Optional deep debug only: routine profile transitions can occur
        -- hundreds of times without changing the actual aiming algorithm.
        if changed18 and _safe_setting("debug",false) and type(mod.info)=="function" then
            mod:info("SMARTAIM RATE18 profile=%s configured_deg_s=%.3f effective_deg_s=%.3f model=%s strict_cap=true",
                profile18,profile_speed_cap18,speed,tostring(model_mode))
        end
        local step_yaw,step_pitch,correction
        if follow then
            step_yaw,step_pitch = follow:step(target,dy,dp,desired_yaw,desired_pitch,dt,t,{
                speed=speed,strength=math.clamp(strength/100*gain,0,1),
                aggressive_profile=not mod._spectator80_effective and
                    _safe_setting('aim_profile80','semi_rage') or 'legit',
                mode_key=(target.rear360 and 'rear360:' or '')..tostring(profile and profile.mode_key or ''),
                melee_guarded=melee,
                rear_urgent=target.rear360==true and (tonumber(target.rear_risk_tier146) or 0)>=3,
                feedforward=not melee and _safe_setting("motion_feedforward_v13",true)==true,
                validate_lead=function(y,p)
                    if projectile_forecast or target.tracking_only146 then return false end
                    local lead=shared._forward_from_yaw_pitch(y,p)
                    local visible,_,_,hit_zone=_ray_first_hit(cam_pos,cam_pos+lead*target.distance,target.unit,false,not melee and profile or nil)
                    -- Do not lead onto another unit, a shield or a lower-value zone.
                    return visible and hit_zone==target.hit_zone
                end,
            })
            correction=math.sqrt(step_yaw*step_yaw+step_pitch*step_pitch)
        else
            -- Native x/4 idols need fast in-FOV convergence; the old
            -- proximity^2 friction almost stopped at the edge of a 10 deg cone.
            -- Admission / direct-ray fire validation is unchanged.
            correction = _smooth_step(err, fov, strength / 100, gain, speed, dt,
                gain_error, radius, model_mode or objective or target.rear360==true)
            local scale=err>0 and correction/err or 0
            step_yaw,step_pitch=dy*scale,dp*scale
        end
        if mod._observe_aim13 and not target.objective and not melee then
            mod._observe_aim13(target,t,err,zone==target.hit_zone)
        end
        if not (aim_finite47(correction) and aim_finite47(step_yaw) and aim_finite47(step_pitch)) then
            return aim_invalid47("correction",t)
        end
        if correction <= 0 then return false end
        if target.rear360 and mod._live_event146 then
            mod._live_event146('REAR360_ROTATE_START','current_native_target',t,err*DEG)
        end
        if target.rear360 and _safe_setting('live_diagnostics146',false)
            and t >= (mod._rear_rotation_next_diag146 or 0) then
            mod._rear_rotation_next_diag146=t+0.25
            -- Measured angular step (not a claimed achieved slider setting).
            local effective=dt>0 and correction*DEG/dt or 0
            if mod._live_event146 then
                mod._live_event146('REAR_TURN_RATE146',
                    tostring(target.rear_risk_reason146 or 'unknown'),t,effective)
            end
        end
        local low,high=self._min_pitch or (-PI*.499),self._max_pitch or (PI*.499)
        if not (aim_finite47(low) and aim_finite47(high) and low<high) then
            return aim_invalid47("native-pitch-limits",t)
        end
        local next_yaw=math.mod_two_pi(o.yaw+step_yaw)
        local next_pitch=math.mod_two_pi(math.clamp(_angle_delta(0,o.pitch)+step_pitch,low,high))
        if not (aim_finite47(next_yaw) and aim_finite47(next_pitch)) then
            return aim_invalid47("output-orientation",t)
        end
        o.yaw,o.pitch=next_yaw,next_pitch
        mod._stats.assist_frames = mod._stats.assist_frames + 1
        mod._stats.max_correction = math.max(mod._stats.max_correction, correction * DEG)
        if target.kind == "weakspot" then mod._stats.weakspot = mod._stats.weakspot + 1 end
        if objective then mod._stats.objective_frames = mod._stats.objective_frames + 1 end
        return true
    end

    FIRE_MANUAL_ACTIONS = {
        "sprint","sprinting","weapon_reload_pressed", "weapon_reload_hold", "interact_pressed", "interact_hold",
        "combat_ability_pressed", "combat_ability_hold", "grenade_ability_pressed", "grenade_ability_hold",
        "weapon_extra_pressed", "weapon_extra_hold", "weapon_inspect_hold", "quick_wield",
        "wield_scroll_up", "wield_scroll_down", "wield_1", "wield_2", "wield_3", "wield_3_gamepad", "wield_4", "wield_5",
    }


    function _fire_note(reason)
        local counters = mod._stats.fire
        counters[reason] = (counters[reason] or 0) + 1
    end

    function _read_component(unit, name)
        local ok, component = pcall(function()
            local ude = ScriptUnit.has_extension(unit, "unit_data_system")
            return ude and ude:read_component(name)
        end)
        return ok and component or nil
    end

    local function observation_field146(component,key)
        if type(component)~='table' then return nil end
        local config=rawget(component,'__config')
        if config and not config[key] then return nil end
        local ok,value=pcall(function()return component[key]end)
        return ok and value or nil
    end
    function _shot_snapshot(unit)
        local action = _read_component(unit, "action_shoot")
        local slot = _read_component(unit, "slot_secondary")
        local ok, ammo = pcall(Ammo.current_ammo_in_clips, slot)
        return { fire_t=observation_field146(action,'fire_last_t'), ammo_t=observation_field146(slot,'last_ammunition_usage'),
            ammo=ok and ammo or nil }
    end

    -- These are observations of stock weapon state, never a claim of target damage.
    function _observe_shot(t, service)
        local pending = mod._fire_observation
        if not pending then return end
        local _,unit=shared._direct_local_context()
        local inv=unit and _read_component(unit,'inventory')
        if unit~=pending.player_unit or pending.epoch~=(mod._targeting_context_epoch18 or 0)
            or mod._fire_observation~=pending or not inv or inv.wielded_slot~=pending.slot then
            mod._fire_observation=nil
            return
        end
        if not _target_alive(pending.target_unit,pending.objective) then
            _stop_fire_simulation();mod._fire_observation=nil
            _fire_note('target_dead146');return
        end
        local manual = _input_bool(service, "action_one_hold") or _input_bool(service, "action_one_pressed")
        for _, name in ipairs(FIRE_MANUAL_ACTIONS) do
            manual = manual or _input_bool(service, name)
        end
        if manual then
            _fire_note("observation_manual")
            mod._fire_observation = nil
            return
        end
        local wa = _read_component(pending.player_unit, "weapon_action")
        if not wa or wa.template_name ~= pending.template_name then
            mod._fire_observation = nil
            return
        end
        local request = pending.native_request
        local generation = request and request.generation
        local current, last_receipt, emission_count
        if request then
            emission_count=0
            local refs=request.refs
            local extension=ScriptUnit.has_extension(pending.player_unit,"weapon_system")
            if not mod._fire_cycle.request_owner(mod,request,wa,extension,refs.handler) then
                mod._fire_observation=nil
                return
            end
            if generation then
                local emissions=generation.emissions
                for i=1,#emissions do
                    local receipt=emissions[i]
                    emissions[i]=nil
                    if receipt.origin=="owned" or receipt.origin=="owned_native_drain" then
                        emission_count=emission_count+1
                        last_receipt=receipt
                    end
                end
            end
        end
        local snapshot_advanced=false
        if not request then
            current = _shot_snapshot(pending.player_unit)
            local before = pending.before
            snapshot_advanced = type(current.fire_t) == "number" and type(before.fire_t) == "number" and current.fire_t > before.fire_t
                or type(current.ammo_t) == "number" and type(before.ammo_t) == "number" and current.ammo_t > before.ammo_t
                or type(current.ammo) == "number" and type(before.ammo) == "number" and current.ammo < before.ammo
        end
        local mode=pending.live_mode or pending.mode
        if not request and mode and mode.pellet_action and not pending.salvo_complete and t<pending.deadline then
            return -- a salvo may span several fixed frames
        end
        if last_receipt or not request and (snapshot_advanced or pending.salvo_complete) then
            _fire_note(last_receipt and "shot_observed" or "legacy_snapshot_advanced")
            if last_receipt and mod._single17 and mod._single17.unit==pending.target_unit then
                mod._single17=nil
                mod._next_scan_t=0
                mod._stats.single_emitted17=(mod._stats.single_emitted17 or 0)+1
            end
            if last_receipt then _fire_note(pending.objective and "objective_observed" or "enemy_observed") end
            local shared_core=get_mod('SmartCombatCore')
            if shared_core and shared_core.smart_api then
                shared_core.smart_api:publish('SmartAiming','action',
                    {type='ranged',phase=last_receipt and 'native_shot' or 'legacy_snapshot',
                     weapon=tostring(pending.template_name or 'unknown'),
                     zone=tostring(pending.aim_hit_zone or pending.aim_zone or 'unknown'),
                     distance=tonumber(pending.target_distance),
                     verified=last_receipt~=nil},.45,t)
            end
            local learning=shared_core and shared_core.smart_api and shared_core.smart_api:learning()
            if last_receipt and learning and type(learning.aim_shot)=="function" and not pending.objective then
                for _=1,emission_count do
                    learning.aim_shot(pending.target_unit, last_receipt.template,
                        pending.target_distance, pending.aim_hit_zone or pending.aim_zone,
                        pending.aim_armor, pending.mode and pending.mode.family)
                end
            end
            local predicted_lethal = false
            if not pending.objective then
                local estimate=pending.damage
                if mode and mode.pellet_action then estimate=last_receipt and last_receipt.local_pellet_damage or pending.salvo_damage
                elseif mode and not mode.prediction then estimate=nil end
                predicted_lethal = mod._fire_cycle.shot(mod._fire_ledger,pending.target_unit,t,pending.target_hp,estimate)
                -- HOTFIX20: damage forecast is telemetry only, never a cadence gate.
                predicted_lethal=false
                if not estimate then _fire_note("damage_unknown_no_prediction") end
                if predicted_lethal then _fire_note("predicted_lethal_shots") end
            end
            local ok, wt = pcall(WeaponTemplate.current_weapon_template, wa)
            local action = ok and wt and wt.actions and wt.actions[wa.current_action_name]
            local native_action=pending.native_context~=nil and wa.action_context_id==pending.native_context
                and wa.start_t==pending.native_start and _read_component(unit,'action_shoot')
            local burst_pending=mode and mode.cadence=="burst"
                and (generation and not generation.terminal and not generation.retired
                    or not request and mod._fire_cycle.burst_pending(mode,native_action,action,pending.native_action_settings))
            local keep_continuous = not pending.objective and not predicted_lethal
                and mod._fire_ticket == pending.ticket and _target_alive(pending.target_unit,pending.objective)
                and (not generation or not generation.terminal and not generation.retired)
                and ((mode and mode.cadence=="auto") or (not mode and mod._fire_cycle.continuous(action)))
            if keep_continuous then
                -- Arc Rifle/full-auto keeps its native cadence, not stop/start per bullet.
                -- Target, exact hit zone and defense are nevertheless checked every fixed frame.
                pending.before = current
                pending.deadline = t + CFG.FIRE_OBSERVE_TIME
                pending.refresh_damage = true
                pending.salvo_complete=nil;pending.salvo_damage=nil;pending.salvo_hits=nil
                pending.ticket.deadline = t + CFG.FIRE_OBSERVE_TIME
                _fire_note("continuous_shot")
            elseif burst_pending then
                -- One native burst remains ONE trigger transaction. Release our input,
                -- observe remaining committed bullets; never queue a second burst early.
                if mod._fire_ticket==pending.ticket then mod._fire_ticket=nil end
                pending.before=current;pending.damage=nil
                pending.salvo_complete=nil;pending.salvo_damage=nil;pending.salvo_hits=nil
                _fire_note("burst_completion_wait")
            else
                if mod._fire_ticket == pending.ticket then mod._fire_ticket = nil end
                mod._fire_observation = nil
            end
        elseif generation and (generation.terminal or generation.retired) or t >= pending.deadline then
            _fire_note(generation and generation.terminal and "native_terminal_no_owned_emission" or "unconfirmed")
            if mod._fire_ticket == pending.ticket then mod._fire_ticket = nil end
            mod._fire_observation = nil
        end
    end

    -- Historical helper name retained internally, but there is NO InputService simulation.
    -- Releasing means not injecting hold on subsequent fixed frames. A release edge is
    -- supplied by the same local handler only when no real/other-mod primary input exists.
    function _stop_fire_simulation()
        mod._fire_ticket = nil
        local receipt = mod._fire_release_pending
        mod._fire_release_pending = nil
        if receipt then mod._shot_auto_authorization13=nil end
        local handler=receipt and receipt.handler
        if not handler then return end
        -- On disable/unload our hook may not run again. Queue only a release edge in
        -- the existing local ephemeral buffer, never a press/hold and never over LMB.
        local service = _input_service()
        if not shared._fire_input_allowed(service) or not shared._physical_hold then return end
        local hold,hold_known=shared._physical_hold(service,"action_one_hold")
        local press,press_known=shared._physical_hold(service,"action_one_pressed")
        if hold_known and press_known and not hold and not press
            and shared._legacy_release_owned18 and shared._legacy_release_owned18(receipt,handler)
            and handler._ephemeral_actions and handler._ephemeral_action_cache then
            for i, name in ipairs(handler._ephemeral_actions) do
                if name == "action_one_release" then
                    handler._ephemeral_action_cache[i] = true
                    _fire_note("release_queued")
                    break
                end
            end
        end
    end


    function _fire_input_allowed(service)
        if not service then return false end
        local ok, null = pcall(service.is_null_service, service)
        if not ok or null then return false end
        local input=Managers.input
        if input and type(input.cursor_active)=='function' then
            local ok,cursor=pcall(input.cursor_active,input)
            if not ok or cursor then return false end
        end
        local steam=Managers.steam
        if steam and type(steam.is_overlay_active)=='function' then
            local ok,overlay=pcall(steam.is_overlay_active,steam)
            if not ok or overlay then return false end
        end
        local ui = Managers.ui
        local ui_ok, using = pcall(function() return ui and ui:using_input() end)
        if not ui_ok or using then return false end
        return true
    end


end
