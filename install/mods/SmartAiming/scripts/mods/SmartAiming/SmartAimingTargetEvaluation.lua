-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 1587-2248
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _activation_ok = shared._activation_ok
    local _angle = shared._angle
    local _armor_type = shared._armor_type
    local _breed = shared._breed
    local _candidate_score = shared._candidate_score
    local _center_mass_point = shared._center_mass_point
    local _current_center_first_hits = shared._current_center_first_hits
    local _current_health = shared._current_health
    local _damage_cache_estimate = shared._damage_cache_estimate
    local _debug = shared._debug
    local _enemy_points = shared._enemy_points
    local _enemy_units = shared._enemy_units
    local _health_alive = shared._health_alive
    local _hit_belongs_to_target = shared._hit_belongs_to_target
    local _is_blocking_shield_zone = shared._is_blocking_shield_zone
    local _is_center_zone = shared._is_center_zone
    local _manual_head_limit = shared._manual_head_limit
    local _natural_weakspot = shared._natural_weakspot
    local _node_pos = shared._node_pos
    local _normalize = shared._normalize
    local _ray_first_hit = shared._ray_first_hit
    local _safe_setting = shared._safe_setting
    local _select_point = shared._select_point
    local _shot_first_hit = shared._shot_first_hit
    local _unit_pos = shared._unit_pos
    local _weapon_aim_profile = shared._weapon_aim_profile
    local _zone_point = shared._zone_point
    local mod = shared.mod
    local function optional18(owner,work)
        local core=get_mod('SmartCombatCore')
        local api=core and core.smart_api
        if api and api.run_family_optional then return api:run_family_optional(owner,.003,work) end
    end
    -- A switch to an active Daemonhost is a tier decision, never a negative score.
    -- The DPS/TTK/weakspot model still chooses the BEST POINT on this same unit.
    -- Root proximity is measured in the player domain, not the camera-to-
    -- aim-point distance. Missing native positions remain unknown.
    function shared._offensive_root_distance143(candidate,player_unit)
        if not candidate or not candidate.unit or not player_unit then return nil end
        local origin,root=_unit_pos(player_unit),_unit_pos(candidate.unit)
        local d=origin and root and Vector3.length(root-origin)
        if type(d)=='number' and d==d and d>=0 and d<math.huge then return d end
    end
    local function offensive_better(candidate, current, distance_only143)
        if not candidate then return false end
        if not current then return true end
        local protection=mod._aim_priority102 and mod._aim_priority102.protection_compare22(candidate,current)
        if not candidate.smart_melee and not current.smart_melee and protection~=nil then return protection end
        if (candidate.rescue_focus == true) ~= (current.rescue_focus == true) then
            return candidate.rescue_focus == true
        end
        if (candidate.safe_burster97 == true) ~= (current.safe_burster97 == true) then
            return candidate.safe_burster97 == true
        end
        if (candidate.daemon_focus == true) ~= (current.daemon_focus == true) then
            return candidate.daemon_focus == true
        end
        if candidate.smart_melee and current.smart_melee
            and (candidate.melee_contact24==true)~=(current.melee_contact24==true) then
            return candidate.melee_contact24==true
        end
        if candidate.smart_melee and current.smart_melee then
            local a,b=tonumber(candidate.root_distance_next8),tonumber(current.root_distance_next8)
            local retained=mod._target
            if a and b and math.abs(a-b)<=.30 and retained and retained.smart_melee
                and candidate.melee_contact24==true and current.melee_contact24==true
                and candidate.template_name==retained.template_name and current.template_name==retained.template_name
                and candidate.unit~=current.unit and (candidate.unit==retained.unit or current.unit==retained.unit) then
                return candidate.unit==retained.unit
            end
            if a and b and math.abs(a-b)>.12 then return a<b end
        end
        if candidate.smart_melee and current.smart_melee
            and (candidate.reticle_focus19==true)~=(current.reticle_focus19==true) then
            return candidate.reticle_focus19==true
        end
        -- Compare only native-ray-admitted candidates. A distant high-DPS elite
        -- cannot reclaim focus from an admitted immediate hostile.
        if not candidate.smart_melee and not current.smart_melee then
            local policy=mod._aim_priority102
            local priority=policy and policy.compare_threat(
                candidate.threat_tier146,candidate.offense_rank14613,candidate.threat_tti146,
                current.threat_tier146,current.offense_rank14613,current.threat_tti146)
            if priority~=nil then return priority end
            if distance_only143 then
                local player=mod._cached_player and mod._cached_player.player_unit
                local a=shared._offensive_root_distance143(candidate,player)
                local b=shared._offensive_root_distance143(current,player)
                if a and b and math.abs(a-b)>.12 then return a<b end
                return nil
            end
        end
        if distance_only143 then return nil end
        return candidate.score < current.score
    end
    shared._melee_target_comparator_next8=offensive_better
    -- The Core's geometry-qualified frontier uses the same admitted priority
    -- comparator, with opportunity value only as a tie-break.
    function mod.smartmelee_compare_primary_next22(a,b)
        if not a or not b or a.smart_melee~=true or b.smart_melee~=true then return nil end
        return offensive_better(a,b,true)
    end
    function shared._offer_melee_candidate143(pool,candidate,committed_unit)
        -- No new raycasts. Only invoked after native surface/economic admission.
        local worst
        for i=1,#pool do
            if pool[i].unit==candidate.unit then
                if offensive_better(candidate,pool[i]) then pool[i]=candidate end
                return
            end
            if pool[i].unit~=committed_unit and (not worst or offensive_better(pool[worst],pool[i])) then worst=i end
        end
        if #pool<6 then pool[#pool+1]=candidate
        elseif worst and (candidate.unit==committed_unit or offensive_better(candidate,pool[worst])) then pool[worst]=candidate end
    end
    function _final_damage_candidates(cam_pos, cam_fwd, max_distance, unit, name, breed, wp, old, current_hint, stop18)
        local out, by_zone = {}, {}
        local points, count = _enemy_points(unit, name, true, true, wp)
        local allow_body = _safe_setting("visible_body_fallback", true) == true
        local limit = ((wp and wp.attack_type=='melee' and wp.melee_fov19) or CFG.INTRA_UNIT_MAX_DEG) * RAD
        -- NEXT7: if THIS admitted actor produced a native shield hit and a
        -- separate, non-shield damage destination was ray-verified, retain
        -- the same-unit silhouette allowance in the final TTK destination
        -- pass. Do not expand enemy acquisition FOV, permit through-shield
        -- damage, or carry witness flags to another actor.
        if wp and wp.attack_type~='melee' and current_hint
            and current_hint.unit==unit and current_hint.shield_same_unit_next7==true then
            local silhouette=math.atan2(0.85,math.max(0.5,tonumber(current_hint.distance) or 2))
            limit=math.max(limit,math.min(40*RAD,silhouette+5*RAD))
        end
        local tags = breed and breed.tags or {}
        local disabler = tags.disabler == true
        local body_rays = 0

        local function make(point, node, zone, err, dist, actor_name28)
            if not point or not zone or _is_blocking_shield_zone(zone, unit) then return nil end
            local natural = _natural_weakspot(breed, zone)
            local group = natural and "weakspot" or (_is_center_zone(zone) and "center" or "damage")
            if group == "damage" and zone~="head" and not allow_body then return nil end
            return {
                unit=unit, point_box=Vector3Box(point), node_name=node, point_group=group,
                kind=natural and "weakspot" or "body", weight=0, hit_zone=zone, error=err,
                distance=dist, score=_candidate_score(err, 0, dist, false), objective=false,
                name=name or "enemy", disabler=disabler, template_name=wp and wp.template_name,
                pellet=wp and wp.pellet == true, no_finesse=wp and wp.no_finesse == true,
                armor_type=_armor_type(unit, breed, zone, wp and wp.attack_type), damage_selected=true, hit_zone_lock=zone, actor_name28=actor_name28,
            }
        end

        local function keep(candidate)
            if not candidate or not candidate.armor_type then return end
            local old_zone = by_zone[candidate.hit_zone]
            if not old_zone or candidate.point_incumbent25
                or (not old_zone.point_incumbent25 and candidate.error < old_zone.error) then
                if old_zone then
                    for i = 1, #out do
                        if out[i] == old_zone then out[i] = candidate; break end
                    end
                else
                    out[#out + 1] = candidate
                end
                by_zone[candidate.hit_zone] = candidate
            end
        end

        -- HOTFIX25: refresh the exact incumbent BEFORE collapsing candidates by
        -- hit zone. Losing a reticle ray must not make a closer hip replace a
        -- still-visible chest point. This is at most one extra ray for the final
        -- admitted enemy, never a scan of every enemy in the scene.
        if old and old.unit==unit and wp and wp.attack_type~='melee'
            and old.template_name==wp.template_name and _safe_setting('stable_hit_zone19',true)
            and shared._ranged_locked_point25 then
            local point=shared._ranged_locked_point25(old)
            if point then
                local diff=point-cam_pos
                local dist=Vector3.length(diff)
                local err=_angle(cam_fwd,diff)
                local locked_limit=old.shield_same_unit_next7==true and limit
                    or math.min(limit,old.guide_limit or limit)
                if dist>=CFG.MIN_RAY_DISTANCE and dist<=max_distance and err<=locked_limit then
                    local visible,_,_,zone,reason=_ray_first_hit(cam_pos,point,unit,false,wp)
                    if wp.native_collision_kind28=='shoot_hit_scan' and reason~='native-first-contact146' then visible=false end
                    mod._stats.rays=mod._stats.rays+1
                    if visible and zone==old.hit_zone and not _is_blocking_shield_zone(zone, unit) then
                        local candidate=make(point,old.node_name,zone,err,dist,old.actor_name28)
                        if candidate then
                            candidate.point_incumbent25=true
                            candidate.motion_anchor13=old.motion_anchor13
                            keep(candidate)
                        end
                    end
                end
            end
        end

        -- Current center ray is the zero-movement baseline when it already hits this unit.
        local hit, _, hit_pos, hit_zone = _current_center_first_hits(cam_pos, cam_fwd, unit, max_distance,false,wp)
        if hit and hit_pos and hit_zone and not _is_blocking_shield_zone(hit_zone, unit) then
            local dist = Vector3.length(hit_pos - cam_pos)
            keep(make(hit_pos, "__reticle_hit", hit_zone, 0, dist))
        end

        local function requested_zone(entry)
            local node = entry and entry.node_name
            if type(node) == "string" and string.sub(node, 1, 7) == "__zone:" then
                return string.sub(node, 8)
            end
            if node == "j_head" or node == "j_neck" then return "head" end
            return nil
        end

        local function probe(entry, weakspot_pass)
            if not entry or not entry.p then return end
            local req = requested_zone(entry)
            local declared_weak = req and _natural_weakspot(breed, req) or false
            local priority_zone = req=="head" or declared_weak
            if weakspot_pass ~= priority_zone then return end
            if not weakspot_pass then
                if body_rays >= CFG.FINAL_DAMAGE_BODY_RAYS then return end
                body_rays = body_rays + 1
            end
            local diff = entry.p - cam_pos
            local dist = Vector3.length(diff)
            if dist < CFG.MIN_RAY_DISTANCE or dist > max_distance then return end
            local err = _angle(cam_fwd, diff)
            if err > limit then return end
            local visible, _, _, zone,reason = _ray_first_hit(cam_pos, entry.p, unit, false,wp)
            if wp and wp.native_collision_kind28=='shoot_hit_scan' and reason~='native-first-contact146' then visible=false end
            mod._stats.rays = mod._stats.rays + 1
            if not visible or not zone or _is_blocking_shield_zone(zone, unit) then return end
            -- A declared weakspot is a destination only if its own ray actually reaches
            -- that exact zone. If torso/armor is in front, the weakspot is inaccessible
            -- and body probes will evaluate the blocking zone independently.
            if declared_weak and zone ~= req then return end
            -- Head nodes are likewise not allowed to masquerade as a hidden head when
            -- the shot actually collides with an arm/torso first.
            if req == "head" and zone ~= "head" then return end
            if entry.node_name == "__center_mass" and not _is_center_zone(zone) then return end
            local node = declared_weak and ("__zone:" .. req) or entry.node_name
            keep(make(entry.p, node, zone, err, dist,entry.actor_name28))
        end

        -- First pass is intentionally unlimited by the BODY budget: all runtime-declared
        -- weakspots (Beast tongue/back pustule, Flamer backpack, hound rear zone, etc.).
        for i = 1, count do
            if stop18 and stop18() then return nil end
            probe(points[i], true)
        end
        -- Existing native zone averages remain the cheap first choice.
        -- When an average misses a multi-actor weak zone, try at most six
        -- current actor positions on THIS already selected unit, using the
        -- same optional deadline and exact first-contact/zone verification.
        if stop18 and wp and wp.native_collision_kind28=='shoot_hit_scan' then
            local remaining=6;local seen={}
            for i=1,count do
                if stop18() then return nil end
                local zone=requested_zone(points[i])
                if zone and not seen[zone] and not by_zone[zone] and (zone=="head" or _natural_weakspot(breed,zone)) then
                    seen[zone]=true
                    local names=shared._zone_actor_names28(unit,zone)
                    if names and #names>1 then
                        for j=1,math.min(#names,remaining) do
                            if stop18() then return nil end
                            remaining=remaining-1
                            local name=names[j]
                            local point=shared._zone_actor_point28(unit,zone,name)
                            if point then probe({p=point,node_name='__zone:'..zone,actor_name28=name},true) end
                        end
                    end
                end
                if remaining<=0 then break end
            end
        end
        for i = 1, count do
            if stop18 and stop18() then return nil end
            probe(points[i], false)
        end
        if stop18 and stop18() then return nil end

        -- Preserve a previously validated hint if the bounded probe set did not recreate
        -- its zone. It is never allowed to bypass live LOS on a weakspot.
        if current_hint and current_hint.hit_zone and not by_zone[current_hint.hit_zone]
            and current_hint.error and current_hint.error <= limit
            and current_hint.point_box and current_hint.armor_type then
            local point = current_hint.point_box:unbox()
            local visible, _, _, zone,reason = _ray_first_hit(cam_pos, point, unit, false,wp)
            if wp and wp.native_collision_kind28=='shoot_hit_scan' and reason~='native-first-contact146' then visible=false end
            mod._stats.rays = mod._stats.rays + 1
            if visible and zone == current_hint.hit_zone then
                keep(make(point, current_hint.node_name, zone, current_hint.error, current_hint.distance,current_hint.actor_name28))
            end
        end

        table.sort(out, function(a, b)
            if a.error ~= b.error then return a.error < b.error end
            return tostring(a.hit_zone) < tostring(b.hit_zone)
        end)
        return out
    end

    -- Called only by the already-budgeted Defense comparison, for its exact
    -- existing target. Do not select, fire, inject, or modify the aim target.
    function shared._contact_ordinary72(unit,target,breed,name,pos,fwd,stop,now,direct)
        if not target or not target.unit or not pos or not fwd or not stop or stop() then return nil end
        if direct and (mod._trigger49 and mod._trigger49.pending or mod._fire_observation
            or mod._fire_release_pending or mod._fire_ticket) then return nil end
        local wp=_weapon_aim_profile(unit,not direct)
        if not wp or not wp.known then return nil end
        local shot,raw
        if direct then
            local mode,resources=wp.mode,wp.resources
            shot=wp.native_collision_settings28
            if not shot or shot.kind~="shoot_hit_scan" or not wp.native_collision_config28
                or wp.native_collision_template28~=direct.template or wp.native_collision_action28~="none"
                or shot~=direct.template.actions.action_shoot_hip or wp.damage_action~=shot
                or wp.action_context18~=direct.action_context_id146 or wp.action_start18~=direct.action_start_t
                or not wp.native_state or wp.native_state.name~="hip" or wp.special_active
                or not mode or mode.explosive or mode.charged or mode.family~="hitscan"
                or not resources or resources.no_ammo_cost or resources.configuration_pool_index146
                or (mode.cadence~="single" and ((mode.cadence~="auto" and mode.cadence~="burst")
                    or mode.timing_confidence~="native-scaled-fixed")) then return nil end
            raw=mod._native_input146.primary_raw(direct.template,shot.start_input)
            if not raw then return nil end
        elseif not wp.contact_root72 or not wp.contact_normal49 then return nil end
        local maximum=wp.safe_max_native_range63
        if type(maximum)~='number' or maximum<=0 then return nil end
        local hp=_current_health(target.unit)
        if type(now)~='number' or type(hp)~='number' or hp<=0 or hp>=math.huge then return nil end
        local points=_final_damage_candidates(pos,fwd,maximum,target.unit,name,breed,wp,nil,nil,stop)
        local best
        for _,c in ipairs(points or {}) do
            if stop() then return nil end
            local dmg=_damage_cache_estimate(unit,target.unit,breed,c,wp)
            if type(dmg)=='number' and dmg>0 and dmg<math.huge and (not best or dmg>best.damage) then
                best={owner=unit,unit=target.unit,template=wp.contact_template49,context=wp.contact_context49,start=wp.contact_start49,
                    action=wp.contact_action49,at=now,damage=dmg,health=hp,zone=c.hit_zone,armor=c.armor_type,root72=true}
                if direct then
                    best.direct143=true;best.action=shot;best.raw=raw
                    best.template=wp.native_collision_template28;best.context=wp.action_context18;best.start=wp.action_start18
                    best.cadence=wp.mode.cadence;best.interval=wp.mode.shot_interval;best.burst143=wp.mode.max_shots
                    best.startup=wp.mode.first_shot_delay;best.cost=wp.resources.ammo_per_shot
                    best.admission=wp.resources.nominal_admission_ammo
                end
            end
        end
        return not stop() and best or nil
    end
    function _damage_switch_threshold(saved, wp, disabler, movement_deg, holding)
        local pellet = wp and wp.pellet == true
        local threshold
        if disabler then
            if saved >= 2 then threshold = 1.00
            elseif saved == 1 then threshold = 1.04
            else threshold = 1.10 end
            if pellet then threshold = threshold + (saved >= 1 and 0.12 or 0.20) end
            threshold = threshold + movement_deg * 0.008
            if holding then threshold = threshold - 0.07 end
        else
            if saved >= 2 then threshold = CFG.DAMAGE_MULTI_SAVE_MIN_RATIO
            elseif saved == 1 then threshold = CFG.DAMAGE_ONE_SAVE_MIN_RATIO
            else threshold = 1.45 end
            if pellet then
                threshold = math.max(threshold, saved >= 1 and CFG.DAMAGE_PELLET_ONE_SAVE_MIN_RATIO or 2.00)
            end
            threshold = threshold + movement_deg * 0.020
            if holding then threshold = threshold - 0.05 end
        end
        return math.max(1.0, threshold)
    end

    function shared._volley_weakspot_opportunity66(player, wp, safety, breed)
        if not wp.native_state or not wp.native_state.ads or wp.zone_firing19
            or (safety and ((tonumber(safety.threat_tier146) or 0)>=2
                or safety.disabler or safety.rescue_focus or safety.safe_burster97
                or safety.daemon_focus)) then return false end
        local advisor=get_mod('PenanceAdvisor')
        local api=advisor and advisor.smart_auto_penance
        if not api or type(api.runtime_target_active)~='function'
            or (advisor.is_enabled and not advisor:is_enabled()) then return false end
        local buffs=ScriptUnit.has_extension(player,'buff_system')
        if not buffs or type(buffs.has_buff_using_buff_template)~='function' then return false end
        if not buffs:has_buff_using_buff_template('veteran_combat_ability_stance_master')
            and not buffs:has_buff_using_buff_template('veteran_combat_ability_stance_master_increased_duration') then
            return false
        end
        return api.runtime_target_active('veteran_2_weakspot_hits_during_volley_fire_alternate_fire')==true
            or breed and breed.volley_fire_target==true
                and api.runtime_target_active('veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire')==true
    end

    function _select_live_damage_destination(player_unit, target_unit, breed, candidates, wp, old, safety, stop18)
        if type(candidates) ~= "table" or #candidates == 0 or not wp or not wp.known then return nil end
        local hp = (_forecast_health49 or _current_health)(target_unit)
        -- Native spread axes are already computed by the original read-only
        -- PenanceHeadshotSpread sensor; reuse it without its penance/fire veto.
        -- Never reuse native spread from a previous weapon/frame if sensing fails.
        wp.native_spread_yaw_rad=nil
        wp.native_spread_pitch_rad=nil
        if mod._penance_spread and mod._penance_spread.current_spread_axes then
            local ok, yaw, pitch = pcall(mod._penance_spread.current_spread_axes,
                mod._penance_spread, player_unit, wp)
            if ok and type(yaw)=='number' and type(pitch)=='number' then
                wp.native_spread_yaw_rad,wp.native_spread_pitch_rad=yaw,pitch
            end
        end
        if wp.pellet then
            table.sort(candidates,function(a,b)
                local ac,bc=a.point_group=="center",b.point_group=="center"
                if ac~=bc then return ac end
                return a.error<b.error
            end)
        end
        local evaluated = {}
        mod._stats.damage_evals = (mod._stats.damage_evals or 0) + 1

        for i = 1, #candidates do
            if stop18 and stop18() then return nil end
            local c = candidates[i]
            local damage = _damage_cache_estimate(player_unit, target_unit, breed, c, wp)
            if damage and damage > 0 then
                c.native_damage22 = damage
                c.native_damage_at22=shared._now()
                if wp.normal_shell135==true then
                    c.normal_template135=wp.template_name;c.normal_unit135=player_unit
                    c.normal_at135=c.native_damage_at22
                else
                    c.normal_template135=nil;c.normal_unit135=nil;c.normal_at135=nil
                end
                c.native_identity22=wp.calibration13 and wp.calibration13.identity22
                c.native_buffs22=wp.calibration13 and wp.calibration13.buffs22
                local core22=type(get_mod)=='function' and get_mod('SmartCombatCore');local fb22=core22 and core22._smart_outcomes22
                local builder22=mod._shot_context13
                if fb22 and builder22 then
                    local context22=builder22.make(wp,c)
                    context22.damage_profile22=c.damage_source_profile22
                    local ok22,value22=pcall(fb22.ranged_estimate,fb22,context22,damage)
                    if ok22 and type(value22)=='number' and value22>0 then damage=value22 end
                end
                c.damage_estimate = damage
                c.target_health = hp
                if hp and hp > 0 then c.breakpoint_shots = math.max(1, math.ceil(hp / damage - 1e-9)) end
                evaluated[#evaluated + 1] = c
            end
        end
        if #evaluated == 0 then
            mod._stats.damage_eval_fail = (mod._stats.damage_eval_fail or 0) + 1
            return nil
        end
        mod._stats.damage_eval_ok = (mod._stats.damage_eval_ok or 0) + 1

        -- Easiest currently shootable point is the baseline. This is deliberately not
        -- hard-coded to center mass: if center is hidden, the player should get the best
        -- practical armor zone among what can actually be hit now.
        local baseline = evaluated[1]
        for i = 2, #evaluated do
            local c = evaluated[i]
            if c.error < baseline.error or (c.error == baseline.error and c.damage_estimate > baseline.damage_estimate) then
                baseline = c
            end
        end

        local best = baseline
        local disabler = best.disabler == true
        local base_damage = baseline.damage_estimate
        local base_shots = baseline.breakpoint_shots
        local best_saved = 0
        local best_adjusted = base_damage

        for i = 1, #evaluated do
            local c = evaluated[i]
            if c ~= baseline and c.damage_estimate > base_damage then
                local ratio = c.damage_estimate / base_damage
                local saved = base_shots and c.breakpoint_shots and (base_shots - c.breakpoint_shots) or 0
                local movement_deg = math.max(0, (c.error - baseline.error) * DEG)
                local holding = old and old.unit == target_unit and old.hit_zone == c.hit_zone
                local threshold = _damage_switch_threshold(saved, wp, disabler, movement_deg, holding)
                c.damage_ratio = ratio
                c.damage_threshold = threshold
                c.damage_saved_hits = saved
                c.damage_movement_deg = movement_deg
                if ratio >= threshold and not (base_shots==1 and c.breakpoint_shots==1) then
                    -- Breakpoint gain dominates. Within the same breakpoint, use live DPS
                    -- with angular cost. Hard disablers pay a much smaller movement tax.
                    local movement_tax = disabler and 0.006 or 0.018
                    local adjusted = c.damage_estimate / (1 + movement_deg * movement_tax)
                    local better = false
                    if saved > best_saved then
                        better = true
                    elseif saved == best_saved and adjusted > best_adjusted then
                        better = true
                    end
                    if better then
                        best, best_saved, best_adjusted = c, saved, adjusted
                    end
                end
            end
        end

        -- Model ranks the hit probability AFTER reaching each physically
        -- reachable hitbox and accounts separately for slew-to-target time.
        -- In contrast, instantaneous mouse-to-hitbox deviation would unfairly
        -- handicap the very region we are trying to converge toward.
        local _,_,profile_speed19=shared._enemy_settings()
        wp.model_aim_speed=math.max(120, math.min(3000, tonumber(profile_speed19) or 1080))
        wp.zone_policy19=mod._zone_policy19
        wp.zone_stability19=_safe_setting("stable_hit_zone19",true)==true
        wp.zone_dwell19=(tonumber(_safe_setting("zone_dwell_ms19",350)) or 350)/1000
        wp.zone_gain19=(tonumber(_safe_setting("zone_switch_gain19",20)) or 20)/100
        wp.zone_shot19=mod._zone_shot19
        local trigger=mod._trigger49 and mod._trigger49.pending
        wp.zone_pending_shot18=mod._fire_observation~=nil
            or trigger and not (trigger.mode=='auto' and trigger.native_seen)
        wp.zone_firing19=shared._input_bool(shared._input_service(),"action_one_hold")
            or wp.zone_pending_shot18 or trigger and trigger.native_seen
        -- Global TTK competes only among existing same-unit, independently
        -- ray-verified candidate hit zones. Never touches acquisition FOV, aim
        -- movement, manual overrides, trigger state or ray-permission gates.
        local core=get_mod('SmartCombatCore')
        local service=core and (core.smart_api and core.smart_api:effectiveness())
        local processed19=false
        if service and _safe_setting('global_ttk_optimizer',true)
            and not (mod._headshots_for_weapon and mod._headshots_for_weapon(wp)) then
            local ok, preferred,processed=pcall(mod._smart_ttk_planner.choose,
                evaluated,best,wp,old,service,mod._smart_ballistics,shared._now(),
                shared._volley_weakspot_opportunity66(player_unit,wp,safety,breed))
            processed19=ok and processed==true
            if ok and preferred then
                best=preferred
                best_saved=(baseline.breakpoint_shots or 0)-(best.breakpoint_shots or 0)
            elseif not ok and not mod._smart_ttk_warning then
                mod._smart_ttk_warning=true
                mod:warning('SMARTAIM global TTK fallback: %s',tostring(preferred))
            end
        end
        if mod._zone_policy19 and not processed19 then
            local score=function(p)
                local region=mod._zone_policy19.region(p.hit_zone,p.kind=='weakspot')
                local hits=hp and math.ceil(hp/math.max(.001,p.damage_estimate)) or 1
                return hits*.16+p.error*DEG/wp.model_aim_speed+(region=='limb' and .12 or 0)
            end
            for _,p in ipairs(evaluated) do
                if score(p)<score(best) then best=p end
            end
            if not (mod._headshots_for_weapon and mod._headshots_for_weapon(wp)) then
                local selected25,reason25=mod._zone_policy19.stabilize(evaluated,best,old,wp,shared._now(),score)
                if selected25 then best=selected25;best.zone_reason19=reason25 end
            end
        end
        if mod._zones81 and mod._zones81.choose_zone then
            local now81=shared._now()
            local status=shared._read_component and shared._read_component(player_unit,'shooting_status')
            local prior=mod._target
            local firing=shared._input_bool(shared._input_service(),'action_one_hold')
                or (status and status.shooting==true)
                or (mod._trigger49 and mod._trigger49.pending~=nil)
                or (mod._fire_observation~=nil)
            local dyaw=tonumber(wp.native_spread_yaw_rad)
            local dpitch=tonumber(wp.native_spread_pitch_rad)
            local spread81=dyaw and dpitch and math.max(dyaw,dpitch) or nil
            local picked81,record81,reason81=mod._zones81.choose_zone({
                unit=target_unit,weapon=wp.template_name,family=wp.mode and wp.mode.family,
                cadence=wp.mode and wp.mode.cadence,now=now81,
                distance=(best and best.distance) or 0,spread=spread81,
                points=evaluated,best=best,
                previous_target=prior and {unit=prior.unit,hit_zone=prior.hit_zone,
                    weapon=prior.template_name},
                last_native_shot=mod._zone_shot19,
                shots=status and status.num_shots,firing=firing==true,
                urgent=safety and (safety.disabler or safety.rescue_focus
                    or safety.daemon_focus or safety.corruptor) or false,
                force_head=mod._headshots_for_weapon
                    and mod._headshots_for_weapon(wp)==true or false,
            },mod._zone_handoff81)
            mod._zone_handoff81=record81
            mod._zone81_check_reason=reason81
            if picked81 then
                -- NEXT13: the geometric spray heuristic must not undo a
                -- better, already computed native/raycast-approved HEAD TTK.
                -- An armored head that has worse projected TTK is not forced.
                local head_t=best and best.hit_zone=='head' and
                    tonumber(best._native_zone_ttk_next13) or nil
                local body_t=tonumber(picked81._native_zone_ttk_next13)
                local hd=best and best.native_damage22
                local bd=picked81.native_damage22
                if not firing and head_t and body_t and head_t>0 and body_t>head_t*1.02
                    and type(hd)=='number' and type(bd)=='number' and hd>bd
                    and picked81.hit_zone~='head' then
                    mod._zone81_check_reason='head-native-ttk-better-next13'
                    picked81=nil
                    mod._zone_handoff81=nil
                end
            end
            if picked81 then
                mod._zone81_last_reason=reason81
                best=picked81
                best.choice_reason=reason81
                best.damage_reason=reason81
                best.damage_preferred=true
                mod._zone81_last_t=now81
                mod._zone81_last_unit=target_unit
                mod._zone81_last_zone=best.hit_zone
            end
        end
        -- HOTFIX146 2026 Mutated Horrors: only an independently ray-admitted
        -- HEAD on a source-confirmed buffed unit, with active native mutator,
        -- 30%-HP ranged proc threshold and safe 4.5m hero clearance can be
        -- preferred. Never give a simulated explosion the status of damage.
        local event_sensor=mod._nurgle2026
        if event_sensor and event_sensor.event_active() and event_sensor.supported_mode(wp) then
            for i=1,#evaluated do
                local possible=evaluated[i]
                if possible.hit_zone=='head' and
                    (not disabler or possible.error<=best.error+2*RAD) then
                    local info=event_sensor.probe(target_unit,player_unit,wp,possible,
                        possible.damage_estimate,hp)
                    if info then
                        best=possible
                        best.nurgle_event2026=info
                        best.choice_reason='native_mutated_horrors_head_proc'
                        best.damage_reason='native_head_proc_predicted_not_confirmed'
                        break
                    end
                end
            end
        end
        if best ~= baseline then
            local holding = old and old.unit == target_unit and old.hit_zone == best.hit_zone
            best.damage_preferred = true
            -- Preserve the new TTK rationale for diagnostics; the original damage
            -- selector continues to describe its own decisions in legacy cases.
            if best.choice_reason ~= 'native_mutated_horrors_head_proc'
                and best.choice_reason ~= 'global_ttk_zone' and best.choice_reason ~= 'body_after_head_spray81'
                and best.choice_reason ~= 'body_handoff_hold81' and best.choice_reason ~= 'head_recovered81' then
                best.damage_reason = disabler and "hard_disabler_best_dps" or (best_saved > 0 and "breakpoint_gain" or "damage_gain")
                best.choice_reason = disabler and (holding and "damage_disabler_hold" or "damage_disabler")
                    or (holding and "damage_zone_hold" or "damage_zone")
            end
        else
            if baseline.choice_reason ~= 'body_after_head_spray81'
                and baseline.choice_reason ~= 'body_handoff_hold81'
                and baseline.choice_reason ~= 'head_recovered81' then
                baseline.choice_reason = "damage_practical_baseline"
            end
        end

        local signature = table.concat({
            tostring(target_unit), tostring(math.floor((hp or 0) + 0.5)), tostring(baseline.hit_zone),
            tostring(math.floor((baseline.damage_estimate or 0) * 10 + 0.5)), tostring(baseline.breakpoint_shots or "-"),
            tostring(best.hit_zone), tostring(math.floor((best.damage_estimate or 0) * 10 + 0.5)),
            tostring(best.breakpoint_shots or "-"), tostring(best.choice_reason), tostring(disabler),
        }, "|")
        if mod._damage_debug_signature ~= signature then
            mod._damage_debug_signature = signature
            _debug("DPS unit=%s hp=%s baseline=%s/%s dmg=%.2f hits=%s selected=%s/%s dmg=%.2f hits=%s move=%.2fdeg ratio=%.3f threshold=%s disabler=%s crit_assumed=false",
                tostring(target_unit), tostring(hp), tostring(baseline.hit_zone), tostring(baseline.armor_type), baseline.damage_estimate,
                tostring(baseline.breakpoint_shots or "-"), tostring(best.hit_zone), tostring(best.armor_type), best.damage_estimate,
                tostring(best.breakpoint_shots or "-"), tonumber(best.damage_movement_deg) or 0,
                best.damage_estimate / math.max(0.0001, baseline.damage_estimate), tostring(best.damage_threshold or "baseline"), tostring(disabler))
        end
        if best and best.normal_template135 and wp.normal_shell135==true then
            best.normal_template_ref137=wp.normal_template_ref137
            best.normal_context137=wp.normal_context137
            best.normal_start137=wp.normal_start137
            best.normal_fire_action137=wp.damage_action
            best.normal_fire_name137=wp.damage_action_name
            best.normal_shot_interval137=wp.mode and wp.mode.shot_interval
        end
        if best and wp.contact_normal49 and best.native_damage22 and best.native_damage_at22 then
            best.contact_normal49={owner=player_unit,unit=target_unit,template=wp.contact_template49,
                context=wp.contact_context49,start=wp.contact_start49,action=wp.contact_action49,
                at=best.native_damage_at22,damage=best.native_damage22,zone=best.hit_zone,
                armor=best.armor_type}
        end
        -- DEV26: selected native effect evidence is separate from shell value
        -- and direct damage. No additional contact, stack or damage is asserted.
        if best then
            best.chemical_observation29=nil
            local chemical_context=wp.chemical_context29
            local chem
            if chemical_context and stop18 and not stop18() then
                local _,descriptor=mod._fire_cycle.effective_action(wp.native_collision_settings28,
                    wp.special_active,chemical_context)
                chem=descriptor
            end
            if chem and chem.selected_configuration==wp.native_collision_config28
                and chem.selected_special==wp.special_active and stop18 and not stop18() then
                local snap=mod._fire_cycle.native_dot_snapshot146(target_unit,player_unit,nil,
                    chem.toxin_profile,chem.native_toxin_profile)
                if not stop18 or not stop18() then
                    best.chemical_observation29={state=chem.state,template_name=chem.template_name,
                        selected_special=chem.selected_special,selected_base_stacks=chem.selected_base_stacks,
                        toxin_buff=chem.toxin_buff,toxin_profile=chem.toxin_profile,cap=chem.toxin_cap,
                        interval=chem.toxin_interval,conditional_death_buff=chem.conditional_death_buff,
                        effect_state=snap and 'NATIVE_TARGET_EFFECT_OBSERVED' or 'UNKNOWN',
                        observed_stacks=snap and snap.stacks or nil,
                        observed_remaining=snap and snap.remaining or nil,
                        receipt_attribution='UNKNOWN_NO_BUFF_INSTANCE_IN_REPORT',
                        at=shared._now(),transition='NOT_ADMITTED'}
                end
            end
        end
        return best
    end

    function _stock_target_unit()
        local _, _, ext = _direct_local_context()
        if not ext then return nil, nil end
        local td = ext._targeting_data
        local unit = td and td.unit
        if not _health_alive(unit) then
            -- Smart-tag targeting has a wider/general-purpose template and is a useful fallback.
            if type(ext.force_update_smart_tag_targets) == "function" and type(ext.smart_tag_targeting_data) == "function" then
                pcall(ext.force_update_smart_tag_targets, ext)
                local ok, std = pcall(ext.smart_tag_targeting_data, ext)
                unit = ok and std and std.unit or nil
                td = ok and std or td
            end
        end
        local p = td and td.target_position
        if p and type(p.unbox) == "function" then
            local ok, unboxed = pcall(p.unbox, p)
            p = ok and unboxed or nil
        end
        return _health_alive(unit) and unit or nil, p
    end

    -- A confirmed *current* player-shot ray gets first chance at the bounded root list.
    -- It must still be an enemy identified by the side system (or a stock MINION) and
    -- pass the ordinary safety, range and final point LOS gates. Melee passes no hint.
    local function enemy_silhouette_admitted56(root, cone, cam_pos, cam_fwd)
            if root.reticle_target then return true end
            local base = _unit_pos(root.unit)
            if not base then return false end
            local height = tonumber(root.breed and root.breed.base_height) or 1.8
            height = math.max(0.65, math.min(4, height))
            local head = _node_pos(root.unit, 'j_head') or _node_pos(root.unit, 'j_neck')
            local chest = _center_mass_point(root.unit)
            local top = head or (base + Vector3(0, 0, height * 0.88))
            local mid = chest or (base + Vector3(0, 0, height * 0.56))
            local bottom = base + Vector3(0, 0, height * 0.27)
            local best = math.min(_angle(cam_fwd, top - cam_pos),
                _angle(cam_fwd, mid - cam_pos), _angle(cam_fwd, bottom - cam_pos))
            -- Body silhouette radius is geometry, NOT hitbox search or a FOV
            -- multiplier. The 8-degree cap still bounds any final destination.
            local radius = math.atan2(0.20, math.max(0.4, root.dist))
            return best <= cone + radius and root.root_err <= CFG.INTRA_UNIT_MAX_DEG * RAD + radius
        end

    -- HOTFIX102 cheap native sensor: one shared 360-degree SmartDefense evidence
    -- sample (when available) and one bounded health percentage per root. The
    -- detailed damage/weakspot model still runs ONLY on the finally admitted unit.
    -- Per-call private scalar ally visibility/status. No ally or geometry cache
    -- survives the synchronous root evaluation or locked candidate refresh.
    local function ally_protection22(core,rec,ctx,player,angle,speed)
        if not ctx or not rec.ally_phase22 or not rec.ally_victim22 or rec.local_player14609~=player then return nil end
        local team=core.smart_runtime_services and core.smart_runtime_services.team
        local victim=rec.ally_victim22
        if not team or not team.target_matches22 or not team:target_matches22(rec.unit,victim,rec.ally_victim_id22) then return nil end
        local phase,impact=team:live_ally_attack22(rec)
        if not phase then return nil end
        local sample=ctx.allies[victim]
        if sample==nil then
            local status=team:ally_status22(victim)
            local owner=status and team:owner54(victim)
            local pos=owner and owner.player_unit==victim and (_center_mass_point(victim) or _unit_pos(victim))
            local visible=pos and _angle(ctx.forward,pos-ctx.camera)<=ctx.fov
                and shared._solid_wall_los146(ctx.camera,pos)==true
            sample=visible and status or false
            ctx.allies[victim]=sample
        end
        if not sample then return nil end
        if sample=='STANDING' then
            -- Opportunity, never guaranteed prevention. Prefer only a known
            -- current legal ranged response with a usable timing estimate.
            local wp=ctx.weapon
            local mode=wp and wp.mode
            if not mode or mode.charged or mode.configuration_unobserved146
                or (mode.family~='hitscan' and mode.family~='pellets' and mode.family~='single-shell')
                or type(mode.first_shot_delay)~='number'
                or (wp.resources and wp.resources.magazine==0) then return nil end
            if impact then
                local native_t=core.smart_time and core.smart_time:now('gameplay')
                if not native_t or not angle or not speed or speed<=0
                    or native_t+angle*DEG/speed+mode.first_shot_delay>=impact then return nil end
            end
        end
        return sample
    end
    function mod._aim_priority_for_unit102(unit,name,tags,distance,player_unit,safe_burster,root_error141,aim_speed141,frame_t,protection_context22)
        local policy=mod._aim_priority102
        if not policy then return 0,'policy-off',0 end
        -- HOTFIX138: SmartCombatCore owns and resets the weak threat cache.
        -- SmartDefense is only the controller facade; it has no _threat_cache.
        local threatmod=get_mod('SmartCombatCore')
        local rec=threatmod and threatmod._active == true
            and threatmod._threat_cache and threatmod._threat_cache[unit]
        local snapshot_t=frame_t or shared._now()
        local live=rec and rec.unit==unit and rec.alive~=false
            and type(rec.last_seen_t)=='number' and snapshot_t>=rec.last_seen_t
            and snapshot_t-rec.last_seen_t<=.25
        local prediction=threatmod and threatmod.smart_global_threat146
        local deadline
        if live then
            if prediction and prediction.remaining146 then
                deadline=prediction.remaining146(rec,snapshot_t)
            else
                deadline=rec.tti
            end
        end
        local health_ratio
        if ScriptUnit and type(ScriptUnit.has_extension)=='function' then
            local ok,ext=pcall(ScriptUnit.has_extension,unit,'health_system')
            if ok and ext and type(ext.current_health_percent)=='function' then
                local got,value=pcall(ext.current_health_percent,ext)
                if got and type(value)=='number' then health_ratio=value end
            end
        end
        -- R12 (Havoc 40 guide "hit blue things"): Disrupt Destiny marks one
        -- enemy with the native outline psyker_marked_target (sent to the
        -- owner's client); its kill restores toughness and grants stacks.
        local marked_r12=false
        local es=Managers and Managers.state and Managers.state.extension
        if es and type(es.system)=='function' then
            local okm,outline=pcall(es.system,es,'outline_system')
            local data=okm and type(outline)=='table' and outline._unit_extension_data
            if type(data)=='table' and data[unit] and type(outline.has_outline)=='function' then
                local okh,has=pcall(outline.has_outline,outline,unit,'psyker_marked_target')
                marked_r12=okh and has==true
            end
        end
        local condition={name=name,tags=tags,distance=distance,psyker_marked_r12=marked_r12,
            preventive17=protection_context22 and protection_context22.weapon
                and protection_context22.weapon.attack_type=="ranged" and not (live and rec.recovering),
            health_ratio=health_ratio,safe_burster=safe_burster,
            committed=live and rec.committed==true or false,
            target_me=live and rec.target_me==true or false,
            intersects=live and rec.intersects==true or false,
            tti=deadline,
            timing_confidence=deadline and rec.timing_confidence or nil,
            action=live and rec.action or nil,
            native_target_role14613=live and rec.native_target_role14613 or 'UNKNOWN',
            native_sniper_phase14613=live and rec.native_sniper_phase14613 or 'UNKNOWN',
            native_ranged_action14613=live and rec.native_ranged_action14613==true or false,
            native_ranged_los14613=live and rec.native_ranged_los14613==true or false,
            family=live and rec.family or nil,
            root_error_rad=root_error141,aim_speed_deg_s=aim_speed141}
        if live and rec.local_player14609==player_unit then
            local d=tonumber(rec.distance)
            local radius=math.min(5,math.max(0,tonumber(_safe_setting('rear360_max_distance146',5)) or 5))
            if d and d<=radius and rec.target_me==true and (rec.committed==true or (tonumber(rec.closing_speed) or 0)>=.4) then
                condition.local_close22=rec.view_dot14614 and rec.view_dot14614<-.15 and 'LOCAL_CLOSE_REAR_THREAT'
                    or rec.view_dot14614 and rec.view_dot14614<.65 and 'LOCAL_CLOSE_FLANK_THREAT'
                    or 'LOCAL_CLOSE_APPROACHING_THREAT'
            end
            condition.ally_protection22=ally_protection22(threatmod,rec,protection_context22,player_unit,root_error141,aim_speed141)
        end
        local cycle=mod._fire_cycle
        condition.imminent146=cycle and cycle.imminent146 and cycle.imminent146(
            rec,unit,snapshot_t,distance) or false
        -- One allocation and one scoring pass per CURRENT native sensor sample.
        -- All six zones are diagnostic; only fresh attack evidence creates a hard tier.
        local priority,reason,threat_tier146,_,offense_rank14613=policy.evaluate(condition)
        -- Capture native TTI before any tactics141 downgrade/early return.
        -- A score adjustment cannot destroy the fourth return value.
        local verified_tti=condition.committed and condition.intersects and tonumber(condition.tti)
        if not verified_tti or verified_tti~=verified_tti or verified_tti<=0
            or verified_tti>10 or verified_tti==math.huge then verified_tti=nil end
        local survival=threatmod and threatmod.smart_survival14608
        if live and survival and survival.preparation and survival.preparation(rec,snapshot_t)
            and rec.runtime_committed~=true then
            -- Small tie-break among already visible, admitted targets.
            priority=priority+6
        end
        local tactics141=threatmod and threatmod.smart_tactics141
        if tactics141 and priority>0 and condition.committed and condition.intersects then
            local adjusted,why=tactics141.aim_opportunity_priority(priority,{
                committed=condition.committed,intersects=condition.intersects,
                tti=condition.tti,error_rad=root_error141,
                aim_speed_deg_s=aim_speed141})
            if adjusted<priority then
                if threatmod._elite141_stats then
                    threatmod._elite141_stats.aim_deadline_downgrades=(threatmod._elite141_stats.aim_deadline_downgrades or 0)+1
                end
                return adjusted,tostring(reason)..'|141:'..tostring(why),threat_tier146,verified_tti,offense_rank14613
            end
        end
        return priority,reason,threat_tier146,verified_tti,offense_rank14613
    end

    function _collect_root_candidates(cam_pos, cam_fwd, fov_rad, max_distance, player_unit, forced_unit, max_candidates, reticle_hit_unit, use_smart102, normal_max_distance, precision_max136, native_max136, weapon_template146, prefer_near_melee_next8, wp22)
        local roots = {}
        local protection_context22={camera=cam_pos,forward=cam_fwd,fov=fov_rad,weapon=wp22,allies={}}
        local player_origin=_unit_pos(player_unit)
        local fov_grace = fov_rad * 1.30
        local n = 0
        local seen = {}
        local core15=get_mod("SmartCombatCore")
        local frame_t=_now()
        local rescues15=core15 and core15.beast_policy and core15.beast_policy:rescues(frame_t,player_unit) or {}
        -- Snapshot the current aim profile ONCE for the entire candidate set;
        -- never call the settings/presence/spectator chain for each enemy.
        local aim_speed141=nil
        if use_smart102 and type(shared._enemy_settings)=='function' then
            local _,_,speed=shared._enemy_settings()
            aim_speed141=tonumber(speed)
        end

        local function consider(unit, engine_target, reticle_target)
            if not unit or seen[unit] or not _health_alive(unit) then return end
            seen[unit] = true
            local root = _unit_pos(unit)
            if not root then return end
            local diff = (root + Vector3(0, 0, CFG.ENEMY_ROOT_Z)) - cam_pos
            local dist = Vector3.length(diff)
            local body_distance=player_origin and Vector3.length(root-player_origin)
            local contact=prefer_near_melee_next8 and body_distance and body_distance<=max_distance
            if dist~=dist or dist<0 or dist==math.huge or not contact and dist>max_distance then return end
            local err = dist>0 and _angle(cam_fwd, diff) or 0
            -- HOTFIX135: cheap, VERY conservative broad cone before fetching
            -- breeds, tags, health and tactical data for the whole enemy side.
            -- Always preserve native, reticle and forced targets. A 15m height
            -- envelope cannot eliminate a normal Darktide silhouette.
            if not contact and not engine_target and not reticle_target
                and err > fov_rad*1.30 + math.atan(15/math.max(dist,.1)) then
                return
            end
            local breed, name, tags = _breed(unit)
            local within_native136 = not native_max136 or dist <= native_max136 - .35
            local sniper104 = use_smart102 and within_native136 and ((tags and tags.sniper == true)
                or (type(name) == "string" and string.find(name, "sniper", 1, true) ~= nil)) or false
            local trapper146 = use_smart102 and within_native136 and ((tags and
                (tags.trapper==true or tags.netgunner==true))
                or (type(name)=="string" and (string.find(name,"netgunner",1,true)~=nil
                    or string.find(name,"trapper",1,true)~=nil))) or false
            local safe_burster_far136 = use_smart102 and CLOSE_BURSTER_NAMES[name] == true
                and precision_max136 and native_max136
                and dist <= precision_max136 and within_native136
            local precision_far136 = use_smart102 and precision_max136
                and dist <= precision_max136 and within_native136
            if normal_max_distance and dist > normal_max_distance
                and not (sniper104 or trapper146 or safe_burster_far136 or precision_far136) then return end
            if sniper104 then
                mod._stats.sniper104_seen = (mod._stats.sniper104_seen or 0) + 1
                if normal_max_distance and dist > normal_max_distance then
                    mod._stats.sniper104_far = (mod._stats.sniper104_far or 0) + 1
                end
            end
            local stock_or_hostile = engine_target == true or mod._enemy_hostile_scratch[unit] == true
            if type(breed) ~= "table" then return end
            if not Breed.is_minion(breed) and not stock_or_hostile then return end
            if not Breed.is_minion(breed) and stock_or_hostile then
                mod._stats.nonstandard_hostile_candidates = (mod._stats.nonstandard_hostile_candidates or 0) + 1
            end
            -- Root position is only a broad phase; a nearby head can be in the exact
            -- 3-degree point FOV while root+1.1m is outside. Never reject a stock
            -- candidate solely for that approximation. Final point FOV is unchanged.
            local envelope = math.atan2(math.max(1, tonumber(breed.base_height) or 2), dist)
            local daemon_focus = false
            if tags and tags.witch then
                local core=get_mod("SmartCombatCore")
                local dh=core and core.daemonhost_policy
                if not (dh and dh.attackable(unit,breed)) then return end
                daemon_focus = true
            end
            local focus_fov = daemon_focus and math.max(fov_rad,
                math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,7*RAD)) or fov_rad
            if not contact and not engine_target and not reticle_target
                and err > focus_fov * 1.30 + envelope then return end
            if mod._boss_burster97 and mod._boss_burster97.boss_blocked(unit,breed) then return end
            if CLOSE_BURSTER_NAMES[name] then
                if not (mod._boss_burster97 and
                    mod._boss_burster97.burster_safe(unit,player_unit)) then return end
            end
            local smart_priority102, smart_reason102,threat_tier146,threat_tti146,offense_rank14613=0,nil,0,nil,0
            if use_smart102 then
                smart_priority102,smart_reason102,threat_tier146,threat_tti146,offense_rank14613=mod._aim_priority_for_unit102(unit,name,tags,dist,
                    player_unit,CLOSE_BURSTER_NAMES[name]==true,err,aim_speed141,frame_t,protection_context22)
            end
            n = n + 1
            roots[n] = { unit = unit, root_err = err, dist = dist,
                player_root_distance143=body_distance,breed = breed, name = name, tags = tags,
                priority102=smart_priority102, priority_reason102=smart_reason102,
                threat_tier146=threat_tier146,threat_tti146=threat_tti146,offense_rank14613=offense_rank14613,
                engine_target = engine_target == true, reticle_target = reticle_target == true,
                daemon_focus = daemon_focus, rescue_focus = rescues15[unit] ~= nil,
                safe_burster97 = CLOSE_BURSTER_NAMES[name] == true,
                sniper104 = sniper104, trapper146 = trapper146 }
            if engine_target then mod._stats.stock_target_candidates = (mod._stats.stock_target_candidates or 0) + 1 end
            if reticle_target then mod._stats.reticle_admitted = (mod._stats.reticle_admitted or 0) + 1 end
        end

        local stock_unit = _stock_target_unit()
        if forced_unit then
            consider(forced_unit, true)
        else
            -- Populate the current hostile-side map BEFORE admitting the first-ray unit.
            -- The hit actor can belong to a child/unit proxy; only accept its recorded
            -- parent/owner if that parent is also a verified enemy or a stock minion.
            local enemies
            -- NEXT22: use the EXISTING side-filtered local broadphase as the
            -- melee catalogue. A distant page of the ranged relation scanner
            -- must not hide immediate contact. This replaces that enumeration,
            -- and the old path remains the fallback when local data is absent.
            if prefer_near_melee_next8 and max_distance<=6
                and type(shared._nearby_enemy_units146)=='function' then
                local local_units=shared._nearby_enemy_units146(player_unit,max_distance)
                if type(local_units)=='table' and #local_units>0 then
                    enemies=local_units
                    for i=1,#local_units do mod._enemy_hostile_scratch[local_units[i]]=true end
                end
            end
            local identity_only21=false
            if not enemies then
                enemies,identity_only21=_enemy_units(player_unit,cam_pos,nil,not prefer_near_melee_next8)
            end
            local reticle_unit = nil
            if reticle_hit_unit then
                mod._stats.reticle_hits = (mod._stats.reticle_hits or 0) + 1
                local hostile = mod._enemy_hostile_scratch
                local candidate = reticle_hit_unit
                if not hostile[candidate] and candidate ~= stock_unit then
                    local ok_p, parent = pcall(Unit.get_data, candidate, "parent_unit")
                    if ok_p and parent then candidate = parent end
                    if not hostile[candidate] and candidate ~= stock_unit then
                        local ok_o, owner = pcall(Unit.get_data, reticle_hit_unit, "owner_unit")
                        if ok_o and owner then candidate = owner end
                    end
                end
                local stock_minion = false
                if candidate == stock_unit and not hostile[candidate] then
                    local breed = _breed(candidate)
                    stock_minion = type(breed) == "table" and Breed.is_minion(breed) == true
                end
                if hostile[candidate] or stock_minion then
                    reticle_unit = candidate
                else
                    mod._stats.reticle_nonhostile = (mod._stats.reticle_nonhostile or 0) + 1
                end
            end
            if reticle_unit then consider(reticle_unit, reticle_unit == stock_unit, true) end
            if mod._target and not mod._target.objective then consider(mod._target.unit, mod._target.unit == stock_unit) end
            consider(stock_unit, true)
            -- Core has already classified the active side. Always re-check
            -- its current nearest pressure and one shooter before optional
            -- ranking. Visibility, hostility and user FOV still apply.
            if use_smart102 and core15 and core15._active and core15._summary then
                local summary=core15._summary
                local function current17(rec)
                    if rec and rec.unit and rec.local_player14609==player_unit and rec.alive~=false
                        and rec.last_seen_t and frame_t>=rec.last_seen_t and frame_t-rec.last_seen_t<=.25
                        and shared._is_enemy_unit146 and shared._is_enemy_unit146(player_unit,rec.unit) then
                        consider(rec.unit,false)
                    end
                end
                current17(summary.melee)
                current17(summary.hard)
                current17(summary.ranged or summary.shooter17)
            end
            local seed_count=n
            local function scan(stop)
                -- identity-only lookup did not enumerate enemies. Discover
                -- challengers inside the actual parent scope, not before it.
                if identity_only21 then enemies=_enemy_units(player_unit,cam_pos,stop) end
                -- Same Core scan, bounded to twelve current native ally-attack
                -- records. These extra candidates are inside the existing stop.
                local ally_rows=use_smart102 and core15 and core15._active==true and core15._summary and core15._summary.ally_protection22
                if ally_rows then
                    for i=1,math.min(#ally_rows,12) do
                        if stop and stop() then return false end
                        local rec=ally_rows[i]
                        if rec and rec.unit and rec.local_player14609==player_unit
                            and type(rec.last_seen_t)=='number' and frame_t>=rec.last_seen_t and frame_t-rec.last_seen_t<=.25 then
                            local before=n;consider(rec.unit,false)
                            if n>before then roots[n].optional21=true end
                        end
                    end
                end
                local count=enemies and #enemies or 0
                local limit=math.min(count,stop and math.max(0,16-(n-seed_count)) or 192)
                local cursor=tonumber(mod._root_scan_cursor146) or 1
                if cursor<1 or cursor>count then cursor=1 end
                local scanned=0
                for offset=0,limit-1 do
                    if stop and stop() then break end
                    local i=(cursor+offset-1)%count+1
                    local before=n
                    consider(enemies[i],false)
                    scanned=scanned+1
                    if n>before then roots[n].optional21=not prefer_near_melee_next8 end
                end
                mod._root_scan_cursor146=count>0 and ((cursor+scanned-1)%count+1) or 1
                return not stop or not stop()
            end
            if prefer_near_melee_next8 then
                scan(nil)
            else
                local complete=optional18('SmartAiming.RootChallengers21',scan)
                if n>seed_count and seed_count==0 then
                    -- A completed root is useful even if the remaining page
                    -- timed out. Its point and current ray are still mandatory.
                    roots[1].optional21=false
                elseif n==0 and identity_only21 then
                    local page=_enemy_units(player_unit,cam_pos,nil)
                    local count=page and #page or 0
                    local cursor=mod._root_scan_cursor146 or 1
                    for offset=0,math.min(8,count)-1 do
                        local i=(cursor+offset-1)%count+1
                        consider(page[i],false)
                        mod._root_scan_cursor146=i%count+1
                        if n>0 then break end
                    end
                end
            end
            mod._retire_enemy_scan21()
        end

        -- Pairwise epsilon comparisons are not transitive. Quantized keys give
        -- a strict order while retaining the old 0.25-degree tie preference.
        -- Compute native-priority scores once per root, outside O(n log n) sort.
        -- A real staff charge keeps its already owned camera destination if its
        -- same weapon is equipped. Nearby enemies cannot silently transfer a
        -- held, charged native input to another unit.
        local owned_charge_unit146=nil
        if use_smart102 and type(shared._staff_commitment)=='function' then
            local ok,unit,template=pcall(shared._staff_commitment,player_unit)
            if ok and unit and template==weapon_template146 then
                owned_charge_unit146=unit
            end
        end
        local locked = mod._target and mod._target.unit
        local function rank21(list,stop)
        for i=1,#list do
            if stop and stop() then return nil end
            local r=list[i]
            r.sort_order146=i
            if use_smart102 and mod._aim_priority102 then
                local score=mod._aim_priority102.root_score(r.root_err,r.priority102,fov_rad*DEG)
                r.sort_bucket146=math.floor(score/0.25+0.5)
            end
        end
        if stop and stop() then return nil end
        table.sort(list, function(a, b)
            -- Required seed contact validation precedes optional challengers.
            if (a.optional21==true)~=(b.optional21==true) then return a.optional21~=true end
            if (a.unit==owned_charge_unit146) ~= (b.unit==owned_charge_unit146) then return a.unit==owned_charge_unit146 end
            if use_smart102 and mod._aim_priority102.protection_order22 then
                local pa,pb=mod._aim_priority102.protection_order22(a),mod._aim_priority102.protection_order22(b)
                if pa~=pb then return pa>pb end
            end
            if a.rescue_focus ~= b.rescue_focus then return a.rescue_focus == true end
            if a.safe_burster97 ~= b.safe_burster97 then return a.safe_burster97 == true end
            if a.daemon_focus ~= b.daemon_focus then return a.daemon_focus == true end
            if use_smart102 and mod._aim_priority102 then
                if (a.threat_tier146 or 0)~=(b.threat_tier146 or 0) then
                    return (a.threat_tier146 or 0)>(b.threat_tier146 or 0)
                end
                local ta,tb=tonumber(a.threat_tti146),tonumber(b.threat_tti146)
                if (a.threat_tier146 or 0)>=4 and ta and tb and ta>0 and tb>0
                    and math.abs(ta-tb)>=0.12 then return ta<tb end
                if a.sort_bucket146~=b.sort_bucket146 then return a.sort_bucket146<b.sort_bucket146 end
            end
            if prefer_near_melee_next8 then
                local ad,bd=a.player_root_distance143,b.player_root_distance143
                if ad and bd and ad~=bd then return ad<bd end
            end
            if a.reticle_target ~= b.reticle_target then return a.reticle_target end
            if (a.unit == locked) ~= (b.unit == locked) then return a.unit == locked end
            if a.engine_target ~= b.engine_target then return a.engine_target end
            if a.root_err~=b.root_err then return a.root_err<b.root_err end
            return a.sort_order146<b.sort_order146
        end)
        if stop and stop() then return nil end
        return list
        end
        if prefer_near_melee_next8 or forced_unit then rank21(roots,nil)
        else
            local seeds,extra={},{}
            for i=1,#roots do
                local r=roots[i]
                local list=r.optional21 and extra or seeds;list[#list+1]=r
            end
            roots=rank21(seeds,nil)
            if #extra>0 then
                local ranked=optional18('SmartAiming.RootRank21',function(stop) return rank21(extra,stop) end)
                if ranked then for i=1,#ranked do roots[#roots+1]=ranked[i] end end
            end
        end
        local cap = tonumber(max_candidates) or CFG.MAX_ROOT_CANDIDATES
        for i = cap + 1, #roots do
            if roots[i].sniper104 then
                mod._stats.sniper104_rootcap = (mod._stats.sniper104_rootcap or 0) + 1
            end
        end
        while #roots > cap do roots[#roots] = nil end
        return roots
    end

    -- Head-only steering is separate from the normal live-DPS/body selector. A body
    -- point may admit a unit, but is NEVER a firing destination in this mode.
    function mod._evaluate_forced_head(cam_pos, cam_fwd, fov_rad, max_distance, roots, wp,
        current, current_pos, current_zone, ray_sampled, player_unit)
        local best, rays = nil, 1
        if not ray_sampled then
            current, current_pos, current_zone = _shot_first_hit(cam_pos, _normalize(cam_fwd), max_distance,nil,wp)
            mod._stats.rays = mod._stats.rays + 1
        end
        local function evaluate_root21(r,stop21)
            if rays >= CFG.MAX_POINT_RAYS or (stop21 and stop21()) then return end
            local r_fov = r.daemon_focus and math.max(fov_rad,
                math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,7*RAD)) or fov_rad
            local old = mod._target and mod._target.unit == r.unit and mod._target or nil
            local continuing = old and old.force_headshot == true and old.guiding == true
                and old.error <= (old.guide_limit or 0)
            local silhouette_admitted56 = enemy_silhouette_admitted56(r, r_fov, cam_pos, cam_fwd)
            local seed = continuing and old.guide_seed or (silhouette_admitted56
                and math.min(r_fov,math.max(0,r.root_err-
                    math.atan2(0.20,math.max(0.4,r.dist))))) or nil
            local direct = current and current_pos and _hit_belongs_to_target(current, r.unit)
                and mod._fire_cycle.valid_zone(current_zone)
            local head
            local function accept(point, node, err, dist)
                head = {unit=r.unit, point_box=Vector3Box(point), node_name=node, point_group="force_head",
                    kind="weakspot", weight=0, hit_zone="head", hit_zone_lock="head", force_headshot=true,
                    error=err, distance=dist, objective=false, name=r.name or "enemy", engine_target=r.engine_target,
                    disabler=r.tags and r.tags.disabler==true, elite=r.tags and r.tags.elite==true,
                    special=r.tags and r.tags.special==true, monster=r.tags and r.tags.monster==true,
                    captain=r.tags and (r.tags.captain==true or r.tags.cultist_captain==true),
                    template_name=wp.template_name, pellet=wp.pellet, no_finesse=wp.no_finesse,
                    smart_melee=false, daemon_focus=r.daemon_focus, rescue_focus=r.rescue_focus,
                    threat_tier146=r.threat_tier146 or 0,threat_tti146=r.threat_tti146,
            offense_rank14613=r.offense_rank14613 or 0,
                    sniper104=r.sniper104,
                    armor_type=_armor_type(r.unit,r.breed,"head",wp.attack_type)}
            end
            if direct then
                local dist = Vector3.length(current_pos-cam_pos)
                if dist >= CFG.MIN_RAY_DISTANCE and dist <= max_distance then
                    seed=0
                    if mod._headshot_policy.is_head(current_zone, _natural_weakspot(r.breed,current_zone)) then
                        accept(current_pos,"__manual_hit",0,dist)
                    end
                end
            end
            -- An already exposed torso inside acquisition FOV admits this SAME unit;
            -- the head may then be steered toward only inside the original 8-deg cap.
            if not head and seed == nil then
                local anchors = {_center_mass_point(r.unit), _node_pos(r.unit,"j_spine2"), _node_pos(r.unit,"j_hips")}
                for j=1,3 do
                    if stop21 and stop21() then return end
                    local p=anchors[j]
                    if p and rays<CFG.MAX_POINT_RAYS then
                        local d=p-cam_pos;local dist=Vector3.length(d);local err=_angle(cam_fwd,d)
                        if dist>=CFG.MIN_RAY_DISTANCE and dist<=max_distance and err<=r_fov then
                            rays=rays+1;mod._stats.rays=mod._stats.rays+1
                            local visible,_,_,zone=_ray_first_hit(cam_pos,p,r.unit,false,wp)
                            if visible and mod._fire_cycle.valid_zone(zone) then seed=err;break end
                        end
                    end
                end
            end
            if not head then
                local points={_node_pos(r.unit,"j_head"), _zone_point(r.unit,"head"), _node_pos(r.unit,"j_neck")}
                local names={"j_head","__zone:head","j_neck"}
                for j=1,3 do
                    if stop21 and stop21() then return end
                    local p=points[j]
                    if p and rays<CFG.MAX_POINT_RAYS then
                        local diff=p-cam_pos;local dist=Vector3.length(diff);local err=_angle(cam_fwd,diff)
                        local limit=math.min(CFG.INTRA_UNIT_MAX_DEG*RAD, seed~=nil and CFG.INTRA_UNIT_MAX_DEG*RAD or r_fov)
                        if dist>=CFG.MIN_RAY_DISTANCE and dist<=max_distance and err<=limit then
                            rays=rays+1;mod._stats.rays=mod._stats.rays+1
                            local visible,_,_,zone=_ray_first_hit(cam_pos,p,r.unit,false,wp)
                            if visible and mod._headshot_policy.is_head(zone,_natural_weakspot(r.breed,zone)) then
                                seed=seed or err;accept(p,names[j],err,dist);break
                            else
                                mod._stats.occluded=mod._stats.occluded+1
                            end
                        end
                    end
                end
            end
            if head and seed~=nil and shared._weapon_admission63
                and _safe_setting('smart_native_weapon_profiles62',true) then
                local allowed=shared._weapon_admission63(player_unit,wp,head,'head')
                if not allowed then head=nil end
            end
            if head and seed~=nil then
                head.guiding=true
                head.center_settled=false
                head.guide_seed=math.min(seed, continuing and old.guide_seed or seed)
                head.guide_source="force_head"
                head.guide_limit=math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,
                    math.max(r_fov*CFG.TARGET_FOV_GRACE,head.error+0.30*RAD,continuing and old.guide_limit or 0))
                head.score=_candidate_score(seed,0,head.distance,false)
                if _safe_setting('intelligent_targeting102',true)==true then
                    head.priority102=r.priority102 or 0
                    head.priority_reason102=r.priority_reason102
                    head.score=mod._aim_priority102.adjust(head.score,head.priority102,fov_rad*DEG)
                end
                if offensive_better(head,best) then return head end
            end
        end
        for i=1,#roots do
            if rays>=CFG.MAX_POINT_RAYS then break end
            local r=roots[i]
            local head
            if r.optional21 then
                head=optional18('SmartAiming.HeadChallenger21',function(stop) return evaluate_root21(r,stop) end)
            else head=evaluate_root21(r,nil) end
            if head then best=head end
        end
        return best -- nil means wait for a visible head, never fall back to body.
    end

    local aoe_copy_fields116={'score','priority102','priority_reason102','threat_tier146','threat_tti146','offense_rank14613',
        'engine_target','disabler','elite','special','monster',
        'safe_burster97','rescue_focus','daemon_focus','sniper104','trapper146',
        'template_name','pellet','no_finesse','guide_limit',
        'guide_seed','guide_source','guiding','center_settled','body_blocked'}
    local function make_enemy_point(r,wp,fast_melee,reticle_unit,point, node, group, kind, weight, zone, err, dist)
        return {unit=r.unit, point_box=Vector3Box(point), node_name=node, point_group=group,
            kind=kind, weight=weight, hit_zone=zone, error=err, distance=dist,
            score=_candidate_score(err, weight, dist, false), objective=false, name=r.name or "enemy",
            daemon_focus=r.daemon_focus, rescue_focus=r.rescue_focus,
            safe_burster97=r.safe_burster97,
            threat_tier146=r.threat_tier146 or 0,threat_tti146=r.threat_tti146,
            offense_rank14613=r.offense_rank14613 or 0,
            sniper104=r.sniper104,
            engine_target=r.engine_target, root_distance_next8=r.player_root_distance143,
            disabler=r.tags and r.tags.disabler == true,
            elite=r.tags and r.tags.elite == true, special=r.tags and r.tags.special == true,
            monster=r.tags and r.tags.monster == true, captain=r.tags and (r.tags.captain == true or r.tags.cultist_captain == true),
            template_name=wp.template_name, pellet=wp.pellet, no_finesse=wp.no_finesse,
            smart_melee=wp and wp.attack_type == "melee",
            reticle_focus19=fast_melee and reticle_unit==r.unit,
            armor_type=_armor_type(r.unit, r.breed, zone, wp and wp.attack_type)}
    end

    function mod._retire_aoe_scan18(items,best,wp,player)
        local scene,others
        if best and wp and not (best.disabler or best.rescue_focus or best.safe_burster97 or best.daemon_focus)
            and not (best.target_plan and (best.target_plan.committed or best.target_plan.deadline)) then
            others={}
        end
        for i,entry in ipairs(items) do
            if others and not (entry.urgent or entry.forbidden) then
                local primary=entry.unit==best.unit
                local point=entry.anchor
                if point and (primary or #others<2) then
                    local snapshot={unit=entry.unit,position={x=entry.position.x,y=entry.position.y,z=entry.position.z},
                        hit_zone=point.hit_zone,armor_type=point.armor_type,distance=point.distance,
                        elite=entry.elite,special=entry.special,monster=entry.monster,crusher=entry.crusher}
                    if primary then scene={snapshot} else others[#others+1]=snapshot end
                end
            end
            entry.unit,entry.anchor,entry.seed,entry.head=nil,nil,nil,nil
            items[i]=nil
        end
        if scene and #others>0 then
            for _,entry in ipairs(others) do scene[#scene+1]=entry end
            mod._shotgun_scene18={items=scene,at=shared._now(),player=player,
                template=wp.normal_template_ref137,context=wp.normal_context137,start=wp.normal_start137,
                epoch=wp.owner_epoch18,mode=wp.mode_key,configuration=wp.mode.configuration_index146}
        end
    end

    -- R5: angular reach of an already admitted ranged unit, from its admission
    -- angle (anchor, previous seed or root) plus its own silhouette, capped.
    function ranged_unit_span_r5(r,anchor,old,r_fov)
        local base=anchor and anchor.error or old and old.guide_seed or r.root_err or r_fov
        if type(base)~='number' or base~=base then base=r_fov end
        base=math.min(base,r_fov*CFG.TARGET_FOV_GRACE)
        local span=math.atan2(0.95,math.max(0.5,r.dist or 2))+3*RAD
        return math.min(40*RAD,base+span)
    end
    function _evaluate_enemy(cam_pos, cam_fwd, fov_rad, max_distance, player_unit, opts)
        opts = type(opts) == "table" and opts or nil
        if not (opts and opts.fast_melee) then mod._shotgun_scene18=nil end
        if not _safe_setting("enemy_assist", true) and not (opts and opts.bypass_activation)
            and not shared._trigger_activation_ok19() then return nil end
        if not (opts and opts.bypass_activation == true) and not _activation_ok(false) and not shared._trigger_activation_ok19() then return nil end
        -- Sample read-only user settings once for this synchronous scan.
        local weakspot_enabled=_safe_setting('weakspot_priority',true)
        local body_fallback=_safe_setting('visible_body_fallback',true)
        local stable_zone=_safe_setting('stable_hit_zone19',true)
        local native_profiles=_safe_setting('smart_native_weapon_profiles62',true)
        local forced_unit = opts and opts.forced_unit or nil
        local fast_melee = opts and opts.fast_melee == true
        local wp = opts and opts.weapon_profile or _weapon_aim_profile(player_unit)
        -- For ranged aim, first-ray identity is sampled ONCE before the 12-root cap.
        -- The same immutable read-only ray is reused by ordinary and forced-head aim.
        -- The SmartMelee sensor keeps its original selection and ray order untouched.
        local current_unit, current_pos, current_zone
        current_unit, current_pos, current_zone = _shot_first_hit(cam_pos, _normalize(cam_fwd), max_distance,nil,wp)
        mod._stats.rays = mod._stats.rays + 1
        -- Shield contact identifies only an already hostile root; real zone
        -- admission and firing still require a NEW non-shield first-hit ray.
        local reticle_unit = current_unit
        if fast_melee and opts then
            opts.reticle_unit_next22=current_unit
            opts.reticle_distance_next22=current_pos and Vector3.length(current_pos-cam_pos) or nil
        end
        local use_smart102=not fast_melee and wp.attack_type~='melee'
            and _safe_setting('intelligent_targeting102',true)==true
        local ok_roots21,roots = pcall(_collect_root_candidates,cam_pos,cam_fwd,fov_rad,max_distance,player_unit,forced_unit,
            fast_melee and CFG.SMART_MELEE_MAX_ROOT_CANDIDATES or nil,reticle_unit,use_smart102,
            opts and opts.normal_max_distance,opts and opts.precision_max136,
            opts and opts.native_direct136,wp.template_name,fast_melee,wp)
        mod._retire_enemy_scan21()
        if not ok_roots21 then return nil end
        local max_point_rays = fast_melee and CFG.SMART_MELEE_MAX_POINT_RAYS or CFG.MAX_POINT_RAYS
        if not fast_melee and wp.attack_type ~= "melee" and mod._headshots_for_weapon and mod._headshots_for_weapon(wp) then
            return mod._evaluate_forced_head(cam_pos,cam_fwd,fov_rad,max_distance,roots,wp,
                current_unit,current_pos,current_zone,true,player_unit)
        end
        if wp.no_finesse then mod._stats.weapon_no_finesse_frames = mod._stats.weapon_no_finesse_frames + 1 end
        if wp.pellet then mod._stats.weapon_pellet_frames = mod._stats.weapon_pellet_frames + 1 end
        local best, rays = nil, 0
        local best_tracking146=nil
        local admitted_targets=not fast_melee and wp.attack_type~='melee' and mod._target_utility and {} or nil
        -- HOTFIX116: reuse ONLY points already accepted by native first-hit rays.
        -- No new enemy enumeration, raycasts or continuous diagnostics.
        local aoe_profile = not fast_melee and wp and mod._aoe116 and mod._aoe116.profile(wp)
        -- Event-only shortlist uses the same existing admitted root/point sensor.
        if not aoe_profile and not fast_melee and wp and mod._nurgle2026
            and mod._nurgle2026.event_active() and mod._nurgle2026.supported_mode(wp) then
            aoe_profile={kind='nurgle-event-2026',limit=12,minimum=2}
        end
        local aoe_seeds=aoe_profile and {} or nil
        local aoe_items




        -- One current reticle ray, shared by all units. It can admit a head/torso hit
        -- even when the corresponding skeleton pivot is outside the small cone.
        rays = rays + 1
        local function evaluate_root21(i,r,stop21)
            if stop21 and stop21() then return false end
            -- The total ten-ray budget is unchanged. Reserve an observation
            -- for each remaining root before one shield/wall consumes it all.
            local root_rays22=0
            local root_limit22=fast_melee and math.max(1,math.min(3,
                max_point_rays-rays-math.min(#roots-i,max_point_rays-rays-1))) or max_point_rays
            local r_fov = r.daemon_focus and math.max(fov_rad,
                math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,7*RAD)) or fov_rad
            -- Broaden discovery only. Parser authorization still re-traces the
            -- selected enemy and requires overlap with the actual Mk sweep.
            if fast_melee and r.player_root_distance143 and r.player_root_distance143<=max_distance then
                r_fov=math.pi
            end
            local unit_admitted56 = not fast_melee and wp.attack_type ~= 'melee'
                and enemy_silhouette_admitted56(r, r_fov, cam_pos, cam_fwd)
            local live_old = mod._target and mod._target.unit == r.unit and mod._target or nil
            local old = live_old
            local policy25=mod._zone_policy19
            if not fast_melee and wp.attack_type~='melee' then
                if old and old.template_name~=wp.template_name then old=nil;live_old=nil end
                if not old and stable_zone and policy25 and policy25.recall25 then
                    old=policy25.recall25(mod._ranged_point_memory25,r.unit,wp,shared._now())
                end
            end
            -- Historical choice is only a scorer hint. It cannot admit an
            -- off-cone enemy or stand in for a fresh live-target validation.
            local continuing = live_old and (live_old.guiding or live_old.center_settled)
                and live_old.error <= (live_old.guide_limit or 0)
            local points, count = _enemy_points(r.unit, r.name, weakspot_enabled,
                body_fallback, wp,stop21,not fast_melee and not r.optional21)
            if stop21 and stop21() then return false end
            local center, weak, damage_weak, fallback, anchor, intention
            local body_blocked = false
            local shield_witness14624=current_unit and _hit_belongs_to_target(current_unit,r.unit)
                and _is_blocking_shield_zone(current_zone,r.unit) or false
            if current_unit and _hit_belongs_to_target(current_unit, r.unit)
                and not _is_blocking_shield_zone(current_zone, r.unit) and current_pos then
                local distance = Vector3.length(current_pos - cam_pos)
                if (fast_melee and distance>=0 or distance>=CFG.MIN_RAY_DISTANCE) and distance<=max_distance then
                    local group = _is_center_zone(current_zone) and "center" or "fallback"
                    anchor = make_enemy_point(r,wp,fast_melee,reticle_unit,current_pos, "__reticle_hit", group, "body", 0, current_zone, 0, distance)
                    if fast_melee then
                        anchor.first_surface22=true;anchor.surface_box22=Vector3Box(current_pos)
                    end
                    if group == "fallback" then fallback = anchor elseif not fast_melee then center=anchor end
                    -- Current first-hit does not imply an intentional user
                    -- head override. Pick the best damage point THIS frame.
                    if fast_melee and (current_zone == "head" or _natural_weakspot(r.breed, current_zone)) then
                        intention = make_enemy_point(r,wp,fast_melee,reticle_unit,current_pos, "__manual_hit", "manual", "head", 0, current_zone, 0, distance)
                        intention.first_surface22=true;intention.surface_box22=Vector3Box(current_pos)
                    end
                end
            end
            local function inspect(entry)
                if entry.checked or rays >= max_point_rays or (fast_melee and root_rays22>=root_limit22) then return end
                entry.checked = true
                root_rays22=root_rays22+1
                rays = rays + 1; mod._stats.rays = mod._stats.rays + 1
                local visible, _, surface22, zone,los_reason,structural_clear =
                    _ray_first_hit(cam_pos, entry.p, r.unit, false,wp)
                if not visible and not fast_melee and wp.attack_type~='melee'
                    and entry.group=='center' and shared._target_los_status146 then
                    -- Only existing hostile root candidates with a live center
                    -- position can be retained. No new head zone, no predicted
                    -- damage and no synthetic shot are created by this fallback.
                    local terrain,validity,fire=shared._target_los_status146(
                        cam_pos,entry.p,r.unit,los_reason,structural_clear)
                    if terrain=='CLEAR' and validity=='VALID_POSITION_ONLY'
                        and fire=='UNVERIFIED' then
                        local provisional=make_enemy_point(r,wp,false,reticle_unit,
                            entry.p,'__center_mass','tracking-only146','body',0,nil,
                            entry.error,entry.distance)
                        provisional.tracking_only146=true
                        provisional.structural_los146='CLEAR'
                        provisional.target_validation146='VALID_POSITION_ONLY'
                        provisional.fire_admission146='UNVERIFIED'
                        provisional.guiding=true
                        provisional.guide_limit=math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,
                            r_fov*CFG.TARGET_FOV_GRACE)
                        provisional.score=_candidate_score(
                            math.max(0,entry.error),0,entry.distance,false)
                        provisional.priority102=r.priority102 or 0
                        provisional.priority_reason102=r.priority_reason102
                        if use_smart102 then
                            provisional.score=mod._aim_priority102.adjust(
                                provisional.score,provisional.priority102,fov_rad*DEG)
                        end
                        if not best_tracking146 or offensive_better(provisional,best_tracking146) then
                            best_tracking146=provisional
                        end
                    end
                end
                if visible and _is_blocking_shield_zone(zone,r.unit) then
                    -- A shield collision is never a damage destination. The
                    -- actor is already inside the ordinary admission cone,
                    -- so the shield ray can identify THAT unit for a bounded
                    -- exposed-point search (not a different, off-FOV unit).
                    if not fast_melee and wp.attack_type~='melee' then
                        shield_witness14624=true
                    end
                    if entry.group=='center' then body_blocked=true end
                    mod._stats.occluded=mod._stats.occluded+1
                    return
                end
                if not visible then
                    if entry.group=='center' and los_reason=='target-shield-or-invalid146' then
                        shield_witness14624=true
                    end
                    if r.sniper104 then
                        mod._stats.sniper104_los = (mod._stats.sniper104_los or 0) + 1
                    end
                    if entry.group == "center" then body_blocked = true end
                    mod._stats.occluded = mod._stats.occluded + 1
                    return
                end
                local group, kind = entry.group, entry.kind
                -- A verified head beyond a shield may be the only viable aim
                -- destination. This does not fabricate a damage multiplier.
                if shield_witness14624 and zone=='head' then
                    group,kind='weakspot','weakspot'
                end
                if group == "weakspot" and not _natural_weakspot(r.breed, zone)
                    and not (shield_witness14624 and zone=='head') then
                    group, kind = "fallback", "body"
                elseif group == "center" and not _is_center_zone(zone) then
                    group, kind = "fallback", "body"
                end
                local weight = group == "fallback" and math.max(0.40, entry.weight) or entry.weight
                local c = make_enemy_point(r,wp,fast_melee,reticle_unit,entry.p, entry.node_name, group, kind, weight, zone, entry.error, entry.distance)
                if fast_melee then
                    c.first_surface22=true
                    c.surface_box22=surface22 and Vector3Box(surface22) or nil
                end
                local actual_weakspot = _natural_weakspot(r.breed, zone)
                if entry.damage_weakspot and actual_weakspot then
                    local dc = group == "weakspot" and c
                        or make_enemy_point(r,wp,fast_melee,reticle_unit,entry.p, entry.node_name, "weakspot", "weakspot", 0, zone, entry.error, entry.distance)
                    if not damage_weak or dc.score < damage_weak.score then damage_weak = dc end
                end
                -- Admission is always strict: even a useful out-of-cone weakspot
                -- cannot become an anchor for a different/new unit.
                if entry.error <= r_fov and (not anchor or entry.error < anchor.error) then anchor = c end
                if group == "center" then
                    if not center or entry.weight < center.weight then center = c end
                elseif group == "weakspot" then
                    if not weak or c.score < weak.score then weak = c end
                elseif not fallback or c.score < fallback.score then fallback = c end
                -- This yields the camera; it does not give Arc/shotguns a head bonus.
                if fast_melee and (zone == "head" or _natural_weakspot(r.breed, zone))
                    and entry.error <= math.min(fov_rad, _manual_head_limit(entry.distance))
                    and (not intention or c.error < intention.error) then
                    intention = make_enemy_point(r,wp,fast_melee,reticle_unit,entry.p, entry.node_name, "manual", "head", 0, zone, entry.error, entry.distance)
                    intention.first_surface22=true;intention.surface_box22=c.surface_box22
                end
            end
            for j = 1, count do
                if stop21 and stop21() then return false end
                local entry = points[j]
                local diff = entry.p - cam_pos
                entry.distance = Vector3.length(diff)
                entry.error = _angle(cam_fwd, diff)
                if (fast_melee and entry.distance>0 or entry.distance>=CFG.MIN_RAY_DISTANCE) and entry.distance <= max_distance
                    and entry.error <= r_fov then inspect(entry) end
            end
            if not fast_melee and not r.optional21 and not (center or weak or fallback or damage_weak)
                and rays<max_point_rays then
                -- A primary without a real damage surface needs the existing
                -- bounded alternative contact search, not an optional guess.
                local checked={}
                for j=1,count do if points[j].checked then checked[points[j].node_name or false]=true end end
                points,count=_enemy_points(r.unit,r.name,weakspot_enabled,body_fallback,wp)
                for j=1,count do
                    local entry=points[j]
                    local diff=entry.p-cam_pos
                    entry.distance=Vector3.length(diff);entry.error=_angle(cam_fwd,diff)
                    entry.checked=checked[entry.node_name or false]==true
                    if entry.distance>=CFG.MIN_RAY_DISTANCE and entry.distance<=max_distance
                        and entry.error<=r_fov then inspect(entry) end
                end
            end
            -- Only AFTER admission inspect an exposed primary destination outside
            -- acquisition FOV. No off-cone limb search, no off-cone new enemy capture.
            if (anchor or continuing or unit_admitted56 or shield_witness14624) and not intention then
                for j = 1, count do
                    if stop21 and stop21() then return false end
                    local entry = points[j]
                    local eligible = entry.group == "center" or entry.group == "weakspot" or entry.damage_weakspot == true
                    local limit = ((wp and wp.attack_type=='melee' and wp.melee_fov19) or CFG.INTRA_UNIT_MAX_DEG) * RAD
                    if shield_witness14624 and not fast_melee and wp.attack_type~='melee' then
                        -- NEXT7: exposed arms, legs and other declared hit zones
                        -- can be better than an inaccessible head. Search only
                        -- THIS already-admitted shielded actor, inside its
                        -- bounded silhouette. Each point still needs a real
                        -- non-shield native ray and zone-specific admission.
                        local silhouette=math.atan2(0.85,math.max(0.5,r.dist or 2))
                        limit=math.max(limit,math.min(40*RAD,silhouette+5*RAD))
                    end
                    if continuing and not shield_witness14624 then
                        limit = math.min(limit, old.guide_limit or limit)
                    end
                    if not fast_melee and wp.attack_type~='melee' then
                        -- R5 live feedback: once THIS unit is admitted, its best
                        -- point counts, not whether that point is inside the
                        -- acquisition cone. A unit caught by its legs at the
                        -- FOV edge has its head farther out than the absolute
                        -- 18 deg cap. Bound the search by the admitted unit's
                        -- own silhouette measured from the admission angle;
                        -- still never a new unit or an off-cone limb search.
                        limit=math.max(limit,ranged_unit_span_r5(r,anchor,continuing and old,r_fov))
                    end
                    if eligible and not entry.checked and (fast_melee and entry.distance>0 or entry.distance>=CFG.MIN_RAY_DISTANCE)
                        and entry.distance <= max_distance and entry.error <= limit then
                        -- A bounded center destination cannot become a generic far-away fallback.
                        local primary_needed = entry.damage_weakspot == true or entry.group ~= "center" or not center or entry.weight < center.weight
                        if primary_needed then inspect(entry) end
                    end
                end
            end
            local candidate = _select_point(center, weak, fallback, wp, old, intention, damage_weak)
            if candidate and (anchor or continuing or unit_admitted56 or shield_witness14624) then
                local seed = anchor and anchor.error or (unit_admitted56 and math.min(r_fov,
                    math.max(0, r.root_err - math.atan2(0.20, math.max(0.4, r.dist)))))
                    or (old and old.guide_seed) or candidate.error
                local source_group = anchor and anchor.point_group or (old and old.guide_source) or candidate.point_group
                -- Do not keep an off-cone non-primary fallback just because its ray
                -- was encountered during center validation (e.g. an arm over chest).
                local primary = candidate.point_group == "center" or candidate.point_group == "weakspot" or candidate.point_group == "damage"
                if candidate.error <= r_fov or primary or candidate.point_group == "manual" then
                    candidate.center_settled = old and old.point_group == candidate.point_group and old.center_settled or false
                    candidate.guiding = primary and not candidate.center_settled
                        and (candidate.error > seed + CFG.AIM_DEADZONE_DEG * RAD
                            or source_group == "fallback" or continuing == true) or false
                    candidate.guide_seed = math.min(seed, (continuing and old.guide_seed) or seed)
                    candidate.guide_source = (continuing and old.guide_source) or source_group
                    local head_after_shield=shield_witness14624
                        and candidate.hit_zone=='head' and candidate.point_group=='weakspot'
                    candidate.shield_head14624=head_after_shield or false
                    candidate.shield_same_unit_next7=shield_witness14624==true
                    local same_unit_limit=CFG.INTRA_UNIT_MAX_DEG*RAD
                    if candidate.shield_same_unit_next7 then
                        local silhouette=math.atan2(0.85,math.max(0.5,r.dist or 2))
                        same_unit_limit=math.max(same_unit_limit,
                            math.min(40*RAD,silhouette+5*RAD))
                    end
                    if not fast_melee and wp.attack_type~='melee' then
                        same_unit_limit=math.max(same_unit_limit,ranged_unit_span_r5(r,anchor,continuing and old,r_fov))
                    end
                    candidate.guide_limit = math.min(same_unit_limit,
                        math.max(r_fov * CFG.TARGET_FOV_GRACE, candidate.error + 0.30 * RAD,
                            continuing and old.guide_limit or 0))
                    candidate.body_blocked = body_blocked
                    -- Unit competition uses admission angle, not the farther body destination.
                    candidate.score = _candidate_score(seed, 0, candidate.distance, false)
                    if use_smart102 then
                        candidate.priority102=r.priority102 or 0
                        candidate.priority_reason102=r.priority_reason102
                        candidate.score=mod._aim_priority102.adjust(candidate.score,candidate.priority102,fov_rad*DEG)
                    end
                    candidate._damage_options = {
                        center=center, weak=weak, damage_weak=damage_weak, fallback=fallback,
                        wp=wp, old=old, intention=intention, breed=r.breed,
                        seed=seed, source_group=source_group, continuing=continuing,
                        body_blocked=body_blocked, fov_rad=r_fov,
                    }
                    if fast_melee and opts and opts.melee_contact24 then
                        candidate.melee_contact24=opts.melee_contact24(candidate.point_box:unbox())==true
                        if not candidate.melee_contact24 then
                            -- Choose a visible body contact before an unreachable head.
                            local alternatives={center,weak or false,fallback or false,anchor or false}
                            alternatives[1]=center or false
                            for _,alt in ipairs(alternatives) do
                                if alt and alt.point_box and opts.melee_contact24(alt.point_box:unbox()) then
                                    alt.melee_contact24=true;candidate=alt;break
                                end
                            end
                        end
                    end
                    local economic_ok=true
                    if not fast_melee and wp.attack_type~='melee'
                        and native_profiles
                        and mod._weaponprofiles62 and not candidate.objective then
                        if shared._weapon_admission63 then
                            economic_ok=shared._weapon_admission63(player_unit,wp,candidate,'candidate')
                        else
                            local ok,admit=pcall(mod._weaponprofiles62.aim,mod._weaponprofiles62,{
                                weapon=wp,target=candidate,now=shared._now(),
                                armor=candidate.armor_type,
                                shotgun_enabled=_safe_setting('smart_shotgun_value61',true)})
                            -- Unknown or errored runtime data must not hide enemies.
                            economic_ok=not ok or admit~=false
                        end
                    end
                    if economic_ok and aoe_seeds and #aoe_seeds<(aoe_profile.limit or 12) then
                        aoe_seeds[#aoe_seeds+1]=candidate
                    end
                    if economic_ok and admitted_targets then admitted_targets[#admitted_targets+1]=candidate end
                    if fast_melee and economic_ok and opts and type(opts.candidates_next22)=='table' then
                        candidate.first_surface22=true
                        candidate.los22='FIRST_SURFACE'
                        shared._offer_melee_candidate143(opts.candidates_next22,candidate,opts.committed_unit143)
                    end
                    if economic_ok and offensive_better(candidate,best) then best = candidate end
                end
            end
            return true
        end
        for i=1,#roots do
            if rays>=max_point_rays then break end
            local r=roots[i]
            if r.optional21 then
                local before_best,before_tracking=best,best_tracking146
                local before_admitted=admitted_targets and #admitted_targets or 0
                local before_aoe=aoe_seeds and #aoe_seeds or 0
                local completed=optional18('SmartAiming.RootContact21',function(stop)
                    return evaluate_root21(i,r,stop)
                end)
                if not completed then
                    best,best_tracking146=before_best,before_tracking
                    if admitted_targets then for j=#admitted_targets,before_admitted+1,-1 do admitted_targets[j]=nil end end
                    if aoe_seeds then for j=#aoe_seeds,before_aoe+1,-1 do aoe_seeds[j]=nil end end
                    break
                end
            else evaluate_root21(i,r,nil) end
        end

        if best and aoe_seeds and #aoe_seeds>=2 then
            aoe_items=optional18("SmartAiming.AoEPrepare20",function(stop)
                local aoe_items={}
                for i=1,#aoe_seeds do
                    if stop() then return nil end
                    local candidate=aoe_seeds[i]
                        local center=candidate._damage_options and candidate._damage_options.center
                        local aim=aoe_profile.native_contacts29 and candidate or center or candidate
                        -- A weakspot/limb fallback is not a valid explosive anchor
                        -- if its native first-hit did not confirm a hostile surface.
                        local count=#aoe_items+1
                        local entry={position={}}
                        local position=aim and aim.point_box and
                            mod._aoe116.xyz(aim.point_box:unbox(),entry.position)
                        if position then
                            entry.unit=candidate.unit;entry.seed=candidate
                            entry.anchor=aim;entry.elite=candidate.elite
                            entry.special=candidate.special
                            entry.disabler=candidate.disabler
                            entry.monster=candidate.monster
                            entry.crusher=type(candidate.name)=='string' and
                                string.find(candidate.name,'crusher',1,true)~=nil
                            entry.urgent=candidate.disabler or candidate.rescue_focus
                            entry.armor_type=aim.armor_type
                            -- Source ArmorSettings.aborts_attack, sampled at the
                            -- CURRENT already-validated first-hit zone; never
                            -- infer continuation past a known blocker.
                            entry.native_armor_stop146=type(ArmorSettings)=='table'
                                and type(ArmorSettings.aborts_attack)=='table'
                                and ArmorSettings.aborts_attack[aim.armor_type]==true
                                or false
                            entry.forbidden=candidate.safe_burster97 or candidate.daemon_focus
                            entry.health=nil;entry.damage_estimate=nil
                            entry.head_damage=nil
                            entry.head=nil
                            local options=candidate._damage_options
                            local h=options and (options.weak or options.damage_weak)
                            if h and h.hit_zone=='head' and h.point_box then
                                entry.head=h
                            end
                            aoe_items[count]=entry
                        end
                end
                return aoe_items
            end)
        end
        if best and admitted_targets then
            local core=get_mod('SmartCombatCore')
            local service=core and core.smart_api and core.smart_api:effectiveness()
            local _,_,speed=shared._enemy_settings()
            local commitment,commitment_weapon
            if shared._staff_commitment then commitment,commitment_weapon=shared._staff_commitment(player_unit) end
            if commitment_weapon~=wp.template_name then commitment=nil end
            best=mod._target_utility.choose({candidates=admitted_targets,best=best,weapon=wp,
                optional18=function(work) return optional18('SmartAiming.TargetValue',work) end,
                old=mod._target,now=shared._now(),aim_speed=speed,player=player_unit,native_damage_profile=DamageProfile,
                enabled=use_smart102 and _safe_setting('global_ttk_optimizer',true)==true,
                commitment=commitment,ballistics=mod._smart_ballistics,
                effectiveness=service and service.effectiveness,probability=service and service.probability,
                threats=core and core._active and core._threat_cache,
                health=_forecast_health49 or _current_health,damage=function(p)
                    local opt=p._damage_options
                    if not opt then return nil end
                    local damage=_damage_cache_estimate(player_unit,p.unit,opt.breed,p,wp)
                    return damage or p.native_zero_damage18==true and 0 or nil
                end})
        end

        -- HOTFIX146 GROUP EXECUTION: a prior native LPM START (or a currently
        -- admitted PPM stream alternate) may suggest the next aim anchor.
        -- It CANNOT bypass the normal root FOV, native first-hit LOS, profile,
        -- weapon admission, disabler/rescue priority, or manual takeover.
        local hint=mod._inferno_spread_hint146
        local inferno_hint_selected36=false
        if best and admitted_targets and hint and wp.template_name=='forcestaff_p2_m1'
            and hint.weapon==wp.template_name and type(hint.expires)=='number'
            and hint.player_unit==player_unit and hint.epoch==(mod._targeting_context_epoch18 or 0)
            and hint.weapon_extension~=nil
            and hint.weapon_extension==ScriptUnit.has_extension(player_unit,'weapon_system')
            and type(hint.since)=='number'
            and shared._now()>=hint.since and shared._now()<=hint.expires
            and shared._now()>=(mod._release_until or 0)
            and not (best.rear360 or best.safe_burster97 or best.daemon_focus
                or best.rescue_focus or best.urgent_disabler or best.urgent_projectile
                or (tonumber(best.threat_tier146) or 0)>=3 or (tonumber(best.offense_rank14613) or 0)>=7)
            and not (best.target_plan and (best.target_plan.committed or best.target_plan.deadline)) then
            for i=1,math.min(#admitted_targets,20) do
                local alternative=admitted_targets[i]
                if alternative.unit==hint.unit and alternative.hit_zone~=nil
                    and not alternative.tracking_only146 and not alternative.objective
                    and alternative.point_box~=nil
                    and (tonumber(alternative.threat_tier146) or 0)
                        >=(tonumber(best.threat_tier146) or 0) then
                    best=alternative
                    best.inferno_spread_selected146=true
                    inferno_hint_selected36=true
                    best.choice_reason='inferno_'..tostring(hint.kind)..'_native_rechecked'
                    break
                end
            end
        end

        -- HOTFIX116: one cheap N^2 evaluation over <=14 already ray-validated
        -- anchors. No direct attack is redirected into open air. Penances, active
        -- daemonhosts, rescue and disabler targets retain their existing priority.
        if best and not (best.target_plan and (best.target_plan.committed or best.target_plan.deadline))
            and aoe_items and #aoe_items>=2 and
            not (best.safe_burster97 or best.daemon_focus or best.rescue_focus or (tonumber(best.offense_rank14613) or 0)>=7) then
            -- HOTFIX146: live HP and a bounded native damage estimator are
            -- sampled only for already-ray-admitted anchors. No fabricated
            -- pellet/penetration probability and no additional LOS rays.
            local chosen,aoe_value,aoe_count,shot_evidence=optional18('SmartAiming.AoE',function(stop)
            local damage_budget=6
            for i=1,math.min(#aoe_items,damage_budget) do
                if stop() then return nil end
                local entry=aoe_items[i]
                if entry and entry.seed then
                    entry.health=(_forecast_health49 or _current_health)(entry.unit)
                    local opt=entry.seed._damage_options
                    if entry.health and opt then
                        if entry.head then
                            local good,head_damage=pcall(_damage_cache_estimate,player_unit,
                                entry.unit,opt.breed,entry.head,wp)
                            if good and type(head_damage)=='number' and head_damage>0
                                and head_damage<math.huge then entry.head_damage=head_damage end
                        end
                        local ok,value=pcall(_damage_cache_estimate,player_unit,
                            entry.unit,opt.breed,entry.anchor,wp)
                        if ok and type(value)=='number' and value==value and
                            value>0 and value<math.huge then
                            entry.damage_estimate=value
                        end
                        -- DEV37: Phosphor backblast inputs (scalar tick, burning flag).
                        if aoe_profile.backblast37 then
                            local okb,tick,burning=pcall(_phosphor_tick37,player_unit,entry.unit)
                            if okb then entry.burn_tick37=tick;entry.burning37=burning end
                            if wp.phosphor_rending37 then
                                local okr,rend=pcall(_phosphor_rend37,player_unit,entry.unit,entry.anchor,wp,wp.phosphor_rending37)
                                entry.rend37=okr and rend or nil
                            end
                        end
                        -- DEV41: Arc chain link damage per native node depth (scalars).
                        if aoe_profile.kind=='arc-chain41' then
                            local okl,l1,l2,l3,l4,l5=pcall(_arc_link41,player_unit,entry.unit,aoe_profile.arc41,
                                entry.anchor and entry.anchor.distance)
                            if okl then
                                entry.arc_link41_1,entry.arc_link41_2,entry.arc_link41_3=l1,l2,l3
                                entry.arc_link41_4,entry.arc_link41_5=l4,l5
                            end
                        end
                    end
                end
            end
            -- Recompute from this decision's verified surfaces, never from
            -- a cross-frame cached hit. Abort incomplete group comparisons.
            if aoe_profile.kind~='nurgle-event-2026' and not stop() then
                if aoe_profile.native_contacts29 then
                    -- Use the actual ordinary winner as the baseline, not its
                    -- earlier center approximation. All other roots remain bounded.
                    local baseline_found=false
                    for _,entry in ipairs(aoe_items) do
                        if entry.unit==best.unit then
                            entry.anchor=best;entry.seed=best
                            entry.position=best.point_box and mod._aoe116.xyz(best.point_box:unbox(),{})
                            entry.health=(_forecast_health49 or _current_health)(entry.unit)
                            baseline_found=true;break
                        end
                    end
                    if not baseline_found then return nil end
                    return mod._aoe116.choose(aoe_items,best.unit,cam_pos,aoe_profile,false,stop,
                        function(entry,deadline)
                            if not entry.anchor or not entry.anchor.point_box or deadline() then return nil end
                            return shared._native_contact_forecast29(cam_pos,entry.anchor.point_box:unbox(),
                                player_unit,wp,entry.unit,entry.anchor.hit_zone,deadline)
                        end)
                end
                -- DEV41: native jump line of sight, memoized per pair for
                -- this decision only; nil (unknown) ends the credited chain.
                local los41
                if aoe_profile.kind=='arc-chain41' and shared._arc_los41 then
                    local memo={}
                    los41=function(a,b)
                        if stop() then return nil end
                        local row=memo[a]
                        if not row then row={};memo[a]=row end
                        local v=row[b]
                        if v==nil then
                            local ok,r=pcall(shared._arc_los41,a,b)
                            v=ok and type(r)=='boolean' and r or 'unknown';row[b]=v
                        end
                        if v=='unknown' then return nil end
                        return v
                    end
                end
                return mod._aoe116.choose(aoe_items,best.unit,cam_pos,aoe_profile,false,stop,los41)
            end
            end)
            if chosen and chosen.anchor and chosen.seed and aoe_count>=2
                and (not best.disabler or chosen.unit==best.unit)
                and (not inferno_hint_selected36 or chosen.unit==best.unit
                    or (tonumber(chosen.seed.threat_tier146) or 0)>(tonumber(best.threat_tier146) or 0))
                and ((tonumber(chosen.seed.threat_tier146) or 0)
                     >= (tonumber(best.threat_tier146) or 0)) then
                local aim=chosen.anchor
                local seed=chosen.seed
                -- A center surface was already validated against this very unit.
                -- Carry admission metadata (and native trigger authority) across.
                if aim~=seed then
                    for _,field in ipairs(aoe_copy_fields116) do aim[field]=seed[field] end
                end
                aim._damage_options=nil
                aim.aoe116={kind=aoe_profile.kind,targets=aoe_count,value=aoe_value,
                    evidence=shot_evidence,source=aoe_profile.evidence}
                -- One bounded per-change diagnostic. This is a predicted
                -- geometry/kill PROXY; authoritative native damage evidence
                -- belongs to the existing Core report hook.
                if type(mod._live_event146)=='function' then
                    mod._live_event146('MULTITARGET_ANCHOR','HEURISTIC_'..tostring(aoe_profile.kind),
                        shared._now(),aoe_count)
                end
                best=aim
            end
        end

        -- Mutated Horrors: a bounded native-buff+HEAD-proc check on the
        -- already admitted shortlist only; same threat tiers and input arbiter.
        -- No additional raycasts, no guessed explosion kills, no friendly-fire.
        if best and aoe_items and mod._nurgle2026 and #aoe_items>=2
            and not (best.rescue_focus or best.daemon_focus or best.safe_burster97 or (tonumber(best.offense_rank14613) or 0)>=7)
            and not (best.target_plan and (best.target_plan.committed or best.target_plan.deadline)) then
            local event_head,event_report=optional18('SmartAiming.EventAoE',function(stop)
                return mod._nurgle2026.choose(aoe_items,best,player_unit,wp,stop)
            end)
            if event_head then
                local seed
                for i=1,#aoe_items do
                    if aoe_items[i].unit==event_head.unit then seed=aoe_items[i].seed;break end
                end
                if seed and (tonumber(seed.threat_tier146) or 0)>=(tonumber(best.threat_tier146) or 0) then
                    for _,field in ipairs(aoe_copy_fields116) do event_head[field]=seed[field] end
                    event_head.event2026=event_report
                    event_head.choice_reason='native_event2026_head_explosion_opportunity'
                    if type(mod._live_event146)=='function' then
                        mod._live_event146('EVENT2026_HEAD_SELECTED','PROPOSED_NOT_DAMAGE',
                            shared._now(),event_report and event_report.coverage_geometric)
                    end
                    best=event_head
                end
            end
        end
        -- Full multi-zone damage calculation remains restricted to the final
        -- geometrically admitted enemy. The bounded cross-target pass above
        -- estimates one already ray-verified destination on at most three units.
        -- 0.1.16 evaluates every reachable runtime-declared weakspot plus a bounded
        -- body/armor set, then applies breakpoint gain + live damage + angular movement
        -- cost. Hard disablers use the same truth model but a lower movement/benefit
        -- threshold so the assist moves more aggressively to the best practical DPS.
        local opt = best and best._damage_options
        if opt and not fast_melee and not opt.intention and weakspot_enabled == true then
            local selected=optional18('SmartAiming.AlternativeZones',function(stop)
                local damage_candidates = _final_damage_candidates(cam_pos, cam_fwd, max_distance,
                    best.unit, best.name, opt.breed, opt.wp, opt.old, best,stop)
                if stop() then return nil end
                return _select_live_damage_destination(player_unit, best.unit, opt.breed,
                    damage_candidates, opt.wp, opt.old, best,stop)
            end)
            if selected and selected ~= best then
                local primary = selected.point_group == "center" or selected.point_group == "weakspot"
                    or selected.point_group == "damage"
                selected.center_settled = opt.old and opt.old.hit_zone == selected.hit_zone and opt.old.center_settled or false
                selected.guiding = primary and not selected.center_settled
                    and (selected.error > opt.seed + CFG.AIM_DEADZONE_DEG * RAD
                        or opt.source_group == "fallback" or opt.continuing == true) or false
                selected.guide_seed = math.min(opt.seed, (opt.continuing and opt.old and opt.old.guide_seed) or opt.seed)
                selected.guide_source = (opt.continuing and opt.old and opt.old.guide_source) or opt.source_group
                -- A second-stage TTK point cannot throw away a previously
                -- ray-proven shield silhouette and reapply the generic 18-deg
                -- intra-unit cap. The same identity and native ray still rule.
                selected.shield_same_unit_next7=best.shield_same_unit_next7==true
                selected.shield_head14624=best.shield_head14624==true
                    and selected.hit_zone=='head'
                local intra_limit=CFG.INTRA_UNIT_MAX_DEG * RAD
                if selected.shield_same_unit_next7 then
                    local silhouette=math.atan2(0.85,math.max(0.5,selected.distance or 2))
                    intra_limit=math.max(intra_limit,
                        math.min(40*RAD,silhouette+5*RAD))
                end
                selected.guide_limit = math.min(intra_limit,
                    math.max(opt.fov_rad * CFG.TARGET_FOV_GRACE, selected.error + 0.30 * RAD,
                        opt.continuing and opt.old and opt.old.guide_limit or 0))
                selected.body_blocked = opt.body_blocked
                selected.score = best.score -- same admitted unit; do not alter unit competition
                selected.target_plan = best.target_plan
                selected.daemon_focus = best.daemon_focus
                selected.rescue_focus = best.rescue_focus
                selected.priority102=best.priority102
                selected.priority_reason102=best.priority_reason102
                selected.threat_tier146=best.threat_tier146
                selected.threat_tti146=best.threat_tti146
                selected.offense_rank14613=best.offense_rank14613
                selected.sniper104=best.sniper104
                best = selected
            end
        end
        if best then
            best._damage_options = nil
            if best.sniper104 then
                mod._stats.sniper104_admitted = (mod._stats.sniper104_admitted or 0) + 1
            end
        end
        if best and not fast_melee and wp.attack_type~='melee'
            and shared._weapon_admission63
            and native_profiles then
            local admitted=shared._weapon_admission63(player_unit,wp,best,'candidate')
            if not admitted then
                if aoe_items then mod._retire_aoe_scan18(aoe_items) end
                return nil
            end
        end
        if aoe_items then mod._retire_aoe_scan18(aoe_items,best,
            wp.normal_shell135 and aoe_profile.kind=='pellets' and wp or nil,player_unit) end
        -- Use a position-only fallback ONLY if no real native target/zone won.
        -- It is deliberately excluded from AoE, damage projections, headshot
        -- and projectile kill planning above. The trigger independently vetoes it.
        if not best then best=best_tracking146 end
        return best
    end


end
