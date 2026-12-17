-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 2249-2523
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _activation_ok = shared._activation_ok
    local _angle = shared._angle
    local _angle_delta = shared._angle_delta
    local _breed = shared._breed
    local _candidate_score = shared._candidate_score
    local _center_mass_point = shared._center_mass_point
    local _current_center_first_hits = shared._current_center_first_hits
    local _debug = shared._debug
    local _dir_to_yaw_pitch = shared._dir_to_yaw_pitch
    local _enemy_fov_deg_for_profile = shared._enemy_fov_deg_for_profile
    local _enemy_fov_deg_for_target = shared._enemy_fov_deg_for_target
    local _evaluate_enemy = shared._evaluate_enemy
    local _input_service = shared._input_service
    local _is_center_zone = shared._is_center_zone
    local _manual_head_limit = shared._manual_head_limit
    local _natural_weakspot = shared._natural_weakspot
    local _node_pos = shared._node_pos
    local _objective_note = shared._objective_note
    local _objective_point = shared._objective_point
    local _objective_units = shared._objective_units
    local _physical_hold = shared._physical_hold
    local _ray_first_hit = shared._ray_first_hit
    local _safe_setting = shared._safe_setting
    local _target_alive = shared._target_alive
    local _unit_pos = shared._unit_pos
    local _weapon_aim_profile = shared._weapon_aim_profile
    local _zone_point = shared._zone_point
    local mod = shared.mod
    local function object_reach146(profile,cam_pos,hit_pos)
        if not profile or profile.template_name~='forcestaff_p2_m1' then return true end
        local dist
        if hit_pos then
            local ok,n=pcall(function()return Vector3.length(hit_pos-cam_pos) end)
            if ok and type(n)=='number' and n==n and n>0 and n<math.huge then dist=n end
        end
        local ok,why=mod._native_range136.objective_contact146(profile,dist)
        if not ok then
            _objective_note(why)
            mod._objective_reach_reason146=why
        else
            mod._objective_reach_reason146='OBJECT_NATIVE_SURFACE_REACH'
        end
        return ok
    end
    local function locked_object_contact146(target,cam_pos,cam_fwd)
        if not target then return nil end
        local player=mod._cached_player and mod._cached_player.player_unit
        local profile=player and _weapon_aim_profile(player)
        if not profile or profile.template_name~='forcestaff_p2_m1' then return target end
        local point=target.point_box and target.point_box:unbox()
        if not point then return nil end
        local visible,_,surface=_ray_first_hit(cam_pos,point,target.unit,true)
        if not visible or not object_reach146(profile,cam_pos,surface) then return nil end
        return target
    end
    function _evaluate_objective(cam_pos, cam_fwd, fov_rad, max_distance, weapon_profile)
        local native_objectives=_safe_setting('objective_assist',true)
        local native_props=_safe_setting('dt88_enabled',true)
        if not native_objectives and not native_props then return nil end
        if not _activation_ok(true) then return nil end
        local objectives = native_objectives and _objective_units() or {}
        mod._stats.objective_scans = (mod._stats.objective_scans or 0) + 1
        mod._stats.objective_visible_candidates = (mod._stats.objective_visible_candidates or 0) + #objectives
        local best
        for i = 1, #objectives do
            local unit = objectives[i]
            local root = _unit_pos(unit)
            if root then
                local rd = root - cam_pos
                local root_dist = Vector3.length(rd)
                if root_dist <= 0.05 or (root_dist>max_distance+3
                    and (not weapon_profile or weapon_profile.template_name~='forcestaff_p2_m1')) then
                    _objective_note("invalid-range")
                else
                    -- A large idol may expose an in-range hit surface even
                    -- when its root/center is farther away or off the cone.
                    -- The actual candidate point and native ray decide.
                    local points = _objective_point(unit)
                    for j = 1, #points do
                        local p = points[j]
                        if p then
                            local diff = p - cam_pos
                            local dist = Vector3.length(diff)
                            local err = _angle(cam_fwd, diff)
                            -- Native actor contact may be closer than the
                            -- skeleton/node pivot. The physical ray is the
                            -- only source of surface distance evidence.
                            if dist <= max_distance + 3 and err <= fov_rad then
                                mod._stats.rays = mod._stats.rays + 1
                                local visible,_,surface = _ray_first_hit(cam_pos, p, unit, true)
                                if visible and surface and object_reach146(weapon_profile,cam_pos,surface)
                                    and Vector3.length(surface-cam_pos)<=max_distance then
                                    mod._stats.objective_validated_rays = (mod._stats.objective_validated_rays or 0) + 1
                                    local score = _candidate_score(err, 0, dist, true)
                                    if not best or score < best.score then
                                        best = {
                                            unit = unit,
                                            point_box = Vector3Box(p),
                                            kind = "objective",
                                            weight = 0,
                                            error = err,
                                            distance = Vector3.length(surface-cam_pos),
                                            score = score,
                                            objective = true,
                                            name = "x4-objective",
                                        }
                                    end
                                else
                                    mod._stats.objective_occluded = mod._stats.objective_occluded + 1
                                    _objective_note("first-hit-mismatch")
                                end
                            end
                        end
                    end
                end
            end
        end
        -- Prophet's two breakable force balls are native, temporary targets,
        -- not collectibles. Only their actual shootable ray/health admits them.
        if native_objectives and mod._prophet87 and _safe_setting("smart_prophet_orbs87",true) then
            local orb=mod._prophet87:evaluate(cam_pos,cam_fwd,fov_rad,max_distance)
            if orb and (not best or orb.score < best.score) then
                if not weapon_profile or weapon_profile.template_name~='forcestaff_p2_m1' then
                    best=orb
                else
                    local point=orb.point_box and orb.point_box:unbox()
                    local ok,_,surface=point and _ray_first_hit(cam_pos,point,orb.unit,true)
                    if ok and object_reach146(weapon_profile,cam_pos,surface) then best=orb end
                end
            end
        end
        if native_props and mod._destructible88 then
            local prop=mod._destructible88:evaluate(cam_pos,cam_fwd,fov_rad,max_distance)
            if prop and (not best or prop.score<best.score) then
                if not weapon_profile or weapon_profile.template_name~='forcestaff_p2_m1' then
                    best=prop
                else
                    local point=prop.point_box and prop.point_box:unbox()
                    local ok,_,surface=point and _ray_first_hit(cam_pos,point,prop.unit,true)
                    if ok and object_reach146(weapon_profile,cam_pos,surface) then best=prop end
                end
            end
        end
        if best then mod._stats.objective_selected = (mod._stats.objective_selected or 0) + 1 end
        return best
    end

    function _same_target(a, b)
        return a and b and a.unit == b.unit and a.objective == b.objective
    end

    function _ranged_locked_point25(target)
        if type(target)~='table' or not target.unit or target.objective or target.smart_melee then return nil end
        if target.actor_name28 then return shared._zone_actor_point28(target.unit,target.hit_zone,target.actor_name28) end
        if target.motion_anchor13 then
            local center=_zone_point(target.unit,target.hit_zone)
            return center and center+target.motion_anchor13:unbox() or nil
        end
        local node=target.node_name
        if node=='__center_mass' then return _center_mass_point(target.unit) end
        if type(node)~='string' then return nil end
        if string.sub(node,1,7)=='__zone:' then return _zone_point(target.unit,string.sub(node,8)) end
        if node=='__manual_hit' or node=='__reticle_hit' then return nil end
        return _node_pos(target.unit,node)
    end

    -- Optional bounded local diagnostics: no target IDs, account IDs, names,
    -- positions, network transport, player lists or per-frame spam.
    function mod._live_event146(event,reason,t,extra)
        if not _safe_setting('live_diagnostics146',false) then return end
        local now=tonumber(t)
        if not now or now~=now or now==math.huge or now==-math.huge then return end
        local c=mod._live_counts146
        if not c or now<(c.last or 0) then c={last=now,total=0,by={}};mod._live_counts146=c end
        c.last=now
        if c.total>=350 then return end
        local kind=tostring(event or 'UNKNOWN'):gsub('[^A-Z0-9_]','')
        local why=tostring(reason or 'unknown'):gsub('[^%w_%-]',''):sub(1,48)
        local key=kind..'/'..why
        local old=c.by[key]
        if old and now-old.at<0.8 then return end
        if old and old.count>=20 then return end
        c.by[key]={at=now,count=old and old.count+1 or 1}
        c.total=c.total+1
        local extra_num=tonumber(extra)
        if extra_num~=extra_num or extra_num==math.huge or extra_num==-math.huge then extra_num=nil end
        mod:info('SMARTLIVE146 event=%s profile=%s reason=%s value=%.3f',kind,
            tostring(_safe_setting('aim_profile80','unknown')),why,extra_num or -1)
    end

    -- Rage/Semi Rage rear 360 lane: independent STRICT team/trust gate.
    -- It shares the existing target, camera owner and native shooting pipeline;
    -- no second orientation hook, ray override or synthetic attack is created.
    local function rear360_permission(t,wp22)
        local profile=_safe_setting('aim_profile80','semi_rage')
        if profile~='rage' and profile~='semi_rage' then return false,'not-rage' end
        if not _safe_setting('rear360_'..profile..'146',true) then return false,'disabled' end
        if not _safe_setting('enemy_assist',true) then return false,'enemy-assist-disabled' end
        if mod._spectator80_effective then return false,'forced-legit' end
        local manager=Managers and Managers.input
        if manager and type(manager.cursor_active)=='function' then
            local ok,cursor=pcall(manager.cursor_active,manager)
            if not ok or cursor then return false,'cursor-active' end
        end
        if not shared._gameplay_not_hub or not shared._gameplay_not_hub() then
            return false,'not-gameplay'
        end
        if mod._release_until and t<(mod._release_until or 0) then return false,'manual-release' end
        local player=mod._cached_player and mod._cached_player.player_unit
        local alt=player and shared._read_component and shared._read_component(player,'alternate_fire')
        local ads=alt and alt.is_active==true
        local wp=wp22
        if shared._input_service and shared._input_bool then
            local service=shared._input_service()
            if service and (shared._input_bool(service,'action_two_pressed')
                or shared._input_bool(service,'action_two_hold') and not ads) then
                return false,'manual-secondary-commitment'
            end
            if service and (shared._input_bool(service,'action_one_hold') or shared._input_bool(service,'action_one_pressed')) then
                if ads then return false,'manual-attack-input' end
                wp=wp or (player and _weapon_aim_profile(player))
                local mode=wp and wp.mode
                -- Only ordinary native ranged fire under already active aim
                -- permission. Keep charge/unknown modes and explicit manual release fenced.
                if not (_activation_ok(false) and mode and wp.known and wp.attack_type=='ranged'
                    and not mode.charged and not mode.configuration_unobserved146
                    and (mode.family=='hitscan' or mode.family=='chain' or mode.family=='pellets'
                        or mode.family=='single-shell' or mode.family=='projectile')) then
                    return false,'manual-attack-input'
                end
            end
        end
        if ads then
            wp=wp or _weapon_aim_profile(player)
            local mode=wp and wp.mode
            if not (mode and mode.family and wp.known and wp.attack_type=='ranged' and _activation_ok(false))
                or mode.charged or mode.configuration_unobserved146 or mode.family=='unknown' then
                return false,'ads-mode-unverified'
            end
        end
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        if core and core.physical_sprint17 and core.physical_sprint17(player,t) then return false,"sprint" end
        local registry=core and core.trusted_players91
        local own=mod._cached_player
        local detector=mod._team_death_fov
        if not registry or type(registry.is_trusted_readonly)~='function'
            or not detector or type(detector.rear_clearance)~='function' then
            return false,'unknown-trust-sensor'
        end
        local trust=function(p)
            return registry:is_trusted_readonly(p)
        end
        local ok,verdict,why=pcall(detector.rear_clearance,detector,t,own,trust,mod._spectators80)
        if not ok or verdict~='ALLOW' then return false,ok and (why or verdict) or 'gate-error' end
        return true,ads and 'ads-threat-only' or 'allow'
    end
    function mod._rear360_permission146(t)
        return rear360_permission(t)
    end
    -- HOTFIX146 rear-risk policy uses CURRENT SmartCombatCore native evidence.
    -- No invented player-rear damage multiplier: MinionBackstabSettings documents
    -- warning event/direction, not a universal incoming-damage scalar.
    -- This is candidate scoring only; all trust, native rays, fire, and defense
    -- admissions remain exclusively owned by their existing controllers.
    local function _rear_threat146(unit,d,err,t)
        local state=mod._rear_approach_state146
        if not state then
            state=setmetatable({},{__mode='k'})
            mod._rear_approach_state146=state
        end
        local last=state[unit]
        local approaching=false
        if last and t>=last.t and t-last.t<=0.30 then
            -- Use a >= 80ms displacement window; per-frame 0.4m/s movement
            -- is below the native position noise at high frame rates.
            local age=t-last.t
            approaching=last.approaching==true
            if age>=0.08 then
                local movement=last.distance-d
                local closing=movement/age
                -- Hysteresis (0.40 enter, 0.22 exit) and a 2cm displacement
                -- requirement suppress jitter without adding a frame scan.
                approaching=movement>=0.02 and closing>=(approaching and 0.22 or 0.40)
                last.t=t;last.distance=d;last.approaching=approaching
            end
        else
            state[unit]={t=t,distance=d,approaching=false}
        end
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local rec=core and core._active==true and core._threat_cache and core._threat_cache[unit]
        local fresh=rec and rec.unit==unit and rec.alive~=false
            and type(rec.last_seen_t)=='number'
            and t>=rec.last_seen_t and t-rec.last_seen_t<=0.25
        -- UNKNOWN overlap is neither proof of impact nor proof of a miss.
        -- Only a fresh positively intersecting native swing may obtain the
        -- IMMINENT tier or a defense-first deadline. Keep a cautious shorter
        -- range score for unresolved committed threats instead.
        local targeting=fresh and rec.committed==true and (rec.target_me==true
            or rec.hard_disabler and rec.intersects and (rec.spatial_confidence=="live-disabler-window"
                or rec.spatial_confidence=="native-net-sweep-envelope" or rec.spatial_confidence=="enemy-motion-intercept"))
        local confirmed=targeting and rec.intersects==true or false
        local preparing=confirmed and (rec.preemptive==true or rec.phase14609=='PREPARING')
        local committed=confirmed and not preparing
        local unknown_committed=targeting and rec.intersects==nil or false
        local prediction=core and core.smart_global_threat146
        local tti
        if confirmed then
            if prediction and prediction.remaining146 then
                tti=prediction.remaining146(rec,t)
            else
                tti=tonumber(rec.tti)
            end
        end
        if tti and (tti~=tti or tti<0 or tti>10) then tti=nil end
        -- The deadline must account for acceleration and braking, not just
        -- the configured top speed. A fast 3000 deg/s slider must never create
        -- fictional room to turn before native impact.
        local raw_rate=tonumber(_safe_setting('rear360_urgent_speed146',1800))
        if not raw_rate or raw_rate~=raw_rate or raw_rate==math.huge
            or raw_rate==-math.huge then raw_rate=1800 end
        local urgent_rate=math.max(120,math.min(3000,raw_rate))
        local angular_speed=urgent_rate*math.pi/180
        local turn_distance=math.max(0,err)
        -- Use the controller's accelerated high-speed envelope, but retain
        -- a lower-bound on time and a 40ms detection/action margin. This is
        -- an estimate, not proof that camera alignment beats a native attack.
        local accel_deg=urgent_rate>1800
            and math.max(16000,urgent_rate*urgent_rate/150) or 16000
        local turn_acceleration=math.min(80000,accel_deg)*math.pi/180
        local distance_to_full_speed=angular_speed*angular_speed/turn_acceleration
        local slew_seconds
        if turn_distance<=distance_to_full_speed then
            slew_seconds=2*math.sqrt(turn_distance/turn_acceleration)
        else
            slew_seconds=2*angular_speed/turn_acceleration
                +(turn_distance-distance_to_full_speed)/angular_speed
        end
        local time_to_turn=slew_seconds+0.04
        local tier,reason=1,'PASSIVE_REAR_HOSTILE'
        if d<=2.8 then tier,reason=2,'CLOSE_PASSIVE_REAR_HOSTILE' end
        if approaching then tier,reason=3,'FAST_APPROACHING_REAR_HOSTILE' end
        if unknown_committed then
            tier=math.max(tier,3)
            reason='REAR_SWING_INTERSECTION_UNKNOWN'
        end
        if preparing then tier,reason=4,'PREPARING_REAR_ATTACK' end
        if committed then tier,reason=4,'COMMITTED_REAR_ATTACK' end
        if confirmed and tti and tti<=math.max(0.28,time_to_turn+0.18) then
            tier,reason=5,'IMMINENT_REAR_ATTACK'
        end
        -- A priority hint is not a defense request. Core/SmartDefense must
        -- independently validate readiness, physical input and native start.
        local defense_first=confirmed and tti and tti<=time_to_turn+0.10 or false
        return tier,reason,tti,time_to_turn,defense_first,approaching
    end
    function mod._rear_threat_policy146(unit,d,err,t)
        if not unit or type(d)~='number' or type(err)~='number'
            or type(t)~='number' then return nil end
        return _rear_threat146(unit,d,err,t)
    end
    -- HF14621: FULL native-local 360-degree lane. Proximity and hostile side
    -- membership are independently validated below; ordinary camera FOV is
    -- not a sensor restriction. This predicate only validates a finite aim
    -- vector; it grants neither a firing angle nor an attack through cover.
    local function valid_direction(delta)
        local dx,dy,dz
        if Vector3 and type(Vector3.x)=='function'
            and type(Vector3.y)=='function' and type(Vector3.z)=='function' then
            local ok,x,y,z=pcall(function()
                return Vector3.x(delta),Vector3.y(delta),Vector3.z(delta)
            end)
            if ok then dx,dy,dz=x,y,z end
        elseif type(delta)=='table' then
            dx,dy,dz=delta.x,delta.y,delta.z
        end
        return type(dx)=='number' and dx==dx and math.abs(dx)<math.huge
            and type(dy)=='number' and dy==dy and math.abs(dy)<math.huge
            and type(dz)=='number' and dz==dz and math.abs(dz)<math.huge
            and dx*dx+dy*dy+dz*dz>0
    end
    local function rear360_candidate(cam_pos,cam_fwd,t,player_unit,wp,range_plan,forced_unit,incumbent,stop21,seen21)
        if stop21 and stop21() then return nil end
        local allow,why=rear360_permission(t,wp)
        if not allow then
            mod._rear360_occlusion_hold146=nil
            mod._rear360_last_denial146=why
            mod._live_event146('REAR360_DENIED',why,t)
            return nil
        end
        if not wp.mode or wp.mode.family=='unknown' or wp.mode.configuration_unobserved146 then
            return nil,'native-action-unavailable'
        end
        -- Always respect the user's shorter search limit and native reach.
        local user_radius=tonumber(_safe_setting('rear360_max_distance146',5))
        if not user_radius or user_radius~=user_radius
            or user_radius==math.huge or user_radius==-math.huge then user_radius=5 end
        if user_radius<1 then return nil end
        -- Absolute physical envelope. A saved value above 5m cannot bypass it,
        -- and a cached/forced target is subject to the same origin test.
        -- Detection radius is measured from PLAYER and must not collapse to
        -- a weapon's effective shooting range. Native weapon admission, LOS,
        -- current camera alignment and actual swing/shot range are later gates.
        local radius=math.min(5.0,user_radius)
        if radius<0.2 then return nil end
        local origin=_unit_pos(player_unit)
        if not origin then return nil end
        -- LOCAL native side-filtered broadphase is independent from the 256-unit
        -- rotating ordinary scanner. It neither widens global budgets nor
        -- treats a physics hit as a hostile without native side validation.
        local units,side_verified
        if forced_unit then
            -- No per-frame allocation in the locked/revalidation path.
            units={forced_unit}
        elseif shared._nearby_enemy_units146 then
            units,side_verified=shared._nearby_enemy_units146(player_unit,radius,origin,true,stop21)
        else
            units=shared._enemy_units(player_unit,cam_pos,stop21,false,true)
        end
        if not units or #units==0 then return nil,'not-admitted' end
        local best,best_score=nil,nil
        local best_tracking146,best_tracking_score146=nil,nil
        local blocked_by_los=false
        local actor_unverified146=false
        local native_reach=range_plan and (range_plan.close_reach or range_plan.native)
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local threats=core and core._active==true and core._threat_cache
        local incumbent_distance=incumbent and shared._offensive_root_distance143
            and shared._offensive_root_distance143(incumbent,player_unit)
        local passive_probes=0
        local function should_probe(unit,d)
            if not incumbent or incumbent.tracking_only146 then return true end
            if unit==incumbent.unit then return false end
            local rec=threats and threats[unit]
            if rec and rec.unit==unit and rec.alive~=false
                and type(rec.last_seen_t)=='number' and t>=rec.last_seen_t
                and t-rec.last_seen_t<=.25 and (rec.committed==true
                    or rec.native_ranged_action14613==true
                    or rec.native_sniper_phase14613=='AIMING_CONFIRMED'
                    or rec.native_sniper_phase14613=='FIRING_CONFIRMED') then return true end
            -- Local query is nearest-first. A bounded number of genuinely
            -- closer passive challengers may earn a fresh native ray.
            if incumbent_distance and d and d+.12<incumbent_distance and passive_probes<8 then
                passive_probes=passive_probes+1
                return true
            end
            return false
        end
        local force_head=mod._headshots_for_weapon and mod._headshots_for_weapon(wp)==true
        local aim_speed
        if type(shared._enemy_settings)=='function' then
            aim_speed=select(3,shared._enemy_settings())
        end
        local function within_reach(distance)
            return not native_reach or distance<=native_reach
        end
        for i=1,#units do
            if stop21 and stop21() then return nil end
            local unit=units[i]
            if unit and not (seen21 and seen21[unit]) and _target_alive(unit,false) then
                local root=_unit_pos(unit)
                if root then
                    local d=Vector3.length(root-origin)
                    -- The distance is measured from the PLAYER, not camera.
                    if d<=radius
                        and (side_verified or not shared._is_enemy_unit146 or shared._is_enemy_unit146(player_unit,unit))
                        and should_probe(unit,d) then
                        local point=_center_mass_point(unit) or root+Vector3(0,0,1.0)
                        local delta=point-cam_pos
                        local distance=Vector3.length(delta)
                        if not valid_direction(delta) then
                            point=_node_pos(unit,"j_head") or root
                            delta=point-cam_pos
                            distance=Vector3.length(delta)
                        end
                        if valid_direction(delta) then
                            local err=_angle(cam_fwd,delta)
                            local rtier,rreason,rtti,rturn,rdefense,rapproach=
                                _rear_threat146(unit,d,err,t)
                            local breed,name,tags=_breed(unit)
                            local boss_forbidden=tags and tags.witch
                            if boss_forbidden then
                                local dh=core and core.daemonhost_policy
                                boss_forbidden=not (dh and dh.attackable(unit,breed))
                            end
                            boss_forbidden=boss_forbidden or (mod._boss_burster97
                                and mod._boss_burster97.boss_blocked(unit,breed))
                            local burster=type(name)=='string' and (name:find('poxburster',1,true)
                                or name:find('pox_burster',1,true)
                                or name=='chaos_poxwalker_bomber')
                            local safe_burster=not burster or (mod._boss_burster97
                                and mod._boss_burster97.burster_safe(unit,player_unit)==true)
                            -- Tier 5 requires a live, intersecting attack aimed at us
                            -- with a deadline inside this turn's acceleration envelope.
                            if (why~='ads-threat-only' or rtier==5 or rtier==4 and (not rtti or rtti<=math.max(1,rturn)) or rtier==3 and rapproach)
                                and not boss_forbidden and safe_burster and distance>0 then
                                local visible,zone,los_reason,structural_clear
                                if within_reach(distance) then
                                    local hit, surface
                                    visible,hit,surface,zone,los_reason,structural_clear=
                                        _ray_first_hit(cam_pos,point,unit,false,wp)
                                end
                                -- An interposed player/minion/corpse is not an
                                -- opaque map wall. Only verified STATIC collision
                                -- may count as rear360 LOS denial.
                                if los_reason=='hard-wall146' then blocked_by_los=true end
                                if los_reason=='target-actor-unverified146'
                                    or los_reason=='dynamic-solid-unverified146' then
                                    actor_unverified146=true
                                end
                                if why~='ads-threat-only' and not visible and not force_head and within_reach(distance)
                                    and shared._target_los_status146 then
                                    local terrain,validity,fire=shared._target_los_status146(
                                        cam_pos,point,unit,los_reason,structural_clear)
                                    if terrain=='CLEAR' and validity=='VALID_POSITION_ONLY'
                                        and fire=='UNVERIFIED' then
                                        -- Rear trust, distance and enemy gates were checked
                                        -- before this branch. Track position, not a hit zone.
                                        local score=d*2+err*0.18+2
                                        if not best_tracking_score146 or rtier>(best_tracking146.rear_risk_tier146 or 0)
                                            or (rtier==best_tracking146.rear_risk_tier146 and score<best_tracking_score146) then
                                            best_tracking_score146=score
                                            best_tracking146={unit=unit,point_box=Vector3Box(point),
                                                node_name='__center_mass',point_group='tracking-only146',
                                                kind='body',hit_zone=nil,weight=0,error=err,
                                                distance=distance,score=score,objective=false,
                                                template_name=wp.template_name,pellet=wp.pellet==true,
                                                no_finesse=wp.no_finesse==true,name=name or 'rear-enemy',
                                                rear360=true,rear360_distance146=d,
                                                tracking_only146=true,force_headshot=false,structural_los146='CLEAR',
                                                target_validation146='VALID_POSITION_ONLY',
                                                fire_admission146='UNVERIFIED',
                                                threat_tier146=rtier>=4 and rtier or 0, rear_risk_tier146=rtier,
                                                offense_rank14613=rtier>=3 and 9 or 0,
                                                rear_risk_reason146=rreason,rear_tti146=rtti,
                                                rear_turn_time146=rturn,rear_defense_first146=rdefense,
                                                rear_approaching146=rapproach,
                                                priority_reason102='rear360-tracking-only146'}
                                        end
                                    end
                                end
                                -- HF14624: close-range identity is based on a native hostile,
                                -- not on a single torso ray. A shielded/occluded center
                                -- is followed by a BOUNDED search of real exposed points.
                                -- Every promoted point must have a fresh target-actor ray;
                                -- no collision through a shield is converted to damage.
                                local aim_point=point
                                local aim_node='__center_mass'
                                local aim_group='center'
                                local aim_kind='body'
                                local aim_zone=visible and zone or nil
                                local center_ok=not force_head and within_reach(distance) and visible and type(zone)=='string' and zone~=''
                                    and _is_center_zone(zone)
                                    and not (shared._is_blocking_shield_zone and
                                        shared._is_blocking_shield_zone(zone,unit))
                                if not center_ok then
                                    aim_zone=nil
                                    local probes,count
                                    if type(shared._enemy_points)=='function' then
                                        probes,count=shared._enemy_points(unit,name,true,true,wp)
                                    end
                                    probes=type(probes)=='table' and probes or {}
                                    local tries=0
                                    for k=1,math.min(tonumber(count) or #probes,#probes) do
                                        local e=probes[k]
                                        local node=tostring(e.node_name or '')
                                        local requested=(node=='j_head' or node=='j_neck')
                                            and 'head' or (node:sub(1,7)=='__zone:'
                                                and node:sub(8) or nil)
                                        if requested and e.p and tries<4
                                            and within_reach(Vector3.length(e.p-cam_pos)) then
                                            tries=tries+1
                                            local seen,_,_,hitzone=_ray_first_hit(cam_pos,e.p,unit,false,wp)
                                            local weak=seen and hitzone==requested
                                                and _natural_weakspot(breed,hitzone)
                                            if seen and hitzone==requested
                                                and (not force_head or mod._headshot_policy.is_head(hitzone,weak))
                                                and not (shared._is_blocking_shield_zone and
                                                    shared._is_blocking_shield_zone(hitzone,unit)) then
                                                aim_point=e.p;aim_node=e.node_name
                                                aim_zone=hitzone
                                                aim_group=weak and 'weakspot' or 'fallback'
                                                aim_kind=weak and 'weakspot' or 'body'
                                                break
                                            end
                                        end
                                    end
                                end
                                if not aim_zone and not force_head and within_reach(distance)
                                    and visible and type(zone)=='string' and zone~=''
                                    and not (shared._is_blocking_shield_zone and
                                        shared._is_blocking_shield_zone(zone,unit)) then
                                    -- A verified non-shield limb can still be aimed at,
                                    -- but it is NOT a proven native weakspot.
                                    aim_zone=zone;aim_group='fallback';aim_kind='body'
                                end
                                if aim_zone then
                                    local aim_delta=aim_point-cam_pos
                                    local aim_dist=Vector3.length(aim_delta)
                                    local aim_err=_angle(cam_fwd,aim_delta)
                                    local pri,why,tier,tti,offense_rank=0,nil,0,nil,0
                                    if type(mod._aim_priority_for_unit102)=='function'
                                        and _safe_setting('intelligent_targeting102',true) then
                                        pri,why,tier,tti,offense_rank=mod._aim_priority_for_unit102(
                                            unit,name,tags,d,player_unit,not not burster,err,aim_speed,t)
                                    end
                                    if rtier>=4 and rtier>=tier then
                                        tier=rtier
                                        if rtti and (not tti or rtti<tti) then tti=rtti end
                                        why=rreason
                                    end
                                    if rtier>=3 then
                                        offense_rank=9
                                        why=rapproach and 'LOCAL_CLOSE_APPROACHING_THREAT'
                                            or err>math.pi*.55 and 'LOCAL_CLOSE_REAR_THREAT' or 'LOCAL_CLOSE_FLANK_THREAT'
                                    end
                                    local score=d*2+aim_err*0.18
                                    local better=mod._aim_priority102.compare_threat(
                                        tier,offense_rank,tti,best and best.threat_tier146,
                                        best and best.offense_rank14613,best and best.threat_tti146)
                                    if best_score==nil or better==true or (better==nil and score<best_score) then
                                        best_score=score
                                        best={unit=unit,point_box=Vector3Box(aim_point),node_name=aim_node,
                                            point_group=aim_group,kind=aim_kind,hit_zone=aim_zone,weight=0,
                                            error=aim_err,distance=aim_dist,score=score,objective=false,
                                            template_name=wp.template_name,pellet=wp.pellet==true,
                                            no_finesse=wp.no_finesse==true,
                                            name=name or 'rear-enemy',rear360=true,
                                            rear360_distance146=d,priority102=pri,
                                            safe_burster97=burster and safe_burster==true or false,
                                            disabler=tags and tags.disabler==true or false,
                                            armor_type=shared._armor_type and shared._armor_type(unit,breed,aim_zone,wp.attack_type),
                                            threat_tier146=tier,threat_tti146=tti,
                                            offense_rank14613=offense_rank,force_headshot=force_head,
                                            rear_risk_tier146=rtier,rear_risk_reason146=rreason,
                                            rear_tti146=rtti,rear_turn_time146=rturn,
                                            rear_defense_first146=rdefense,
                                            rear_approaching146=rapproach,
                                            priority_reason102=why or 'rear360-native-ray'}
                                    end
                                end
                            end
                        end -- full 360 local direction or freshly revalidated lock
                    end
                end
            end
        end
        if stop21 and stop21() then return nil end
        if best and not forced_unit then
            mod._live_event146('REAR360_ELIGIBLE','native_ray_verified',t,best.rear360_distance146)
        end
        -- Prefer real native-zone evidence. Position-only rear acquisition
        -- remains aim-only and cannot authorize automatic fire.
        if best_tracking146 and (not best or ((best_tracking146.offense_rank14613 or 0)>=9
            and (best.offense_rank14613 or 0)<9 and not best.urgent_projectile and not best.urgent_disabler)) then
            return best_tracking146,'structural-clear-target-unverified146'
        end
        return best,best and 'native-ray' or (blocked_by_los and 'occluded'
            or (actor_unverified146 and 'temporary-target-unverified146' or 'not-admitted'))
    end
    function mod._rear360_prefer146(front,rear)
        if not rear then return false end
        if not front then return true end
        if rear.unit and front.unit==rear.unit then
            return front.tracking_only146==true and rear.tracking_only146~=true
        end
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local policy=core and core.smart_survival14608
        if policy and policy.preferred then
            local now=_now()
            if policy.preferred(core,front.unit,now) then return false end
            if policy.preferred(core,rear.unit,now) then return true end
        end
        local prefer=mod._aim_priority102.protection_compare22(front,rear)
        if prefer~=nil then return not prefer end
        if front.tracking_only146~=rear.tracking_only146 then
            if rear.tracking_only146==true then return false end
            if front.tracking_only146==true then return true end
        end
        if front.rescue_focus or front.safe_burster97 or front.daemon_focus or front.objective then return false end
        local player=mod._cached_player and mod._cached_player.player_unit
        local d=shared._offensive_root_distance143 and shared._offensive_root_distance143(front,player)
        local tier=tonumber(rear.rear_risk_tier146) or 0
        local front_urgent=front.urgent_disabler==true or front.urgent_projectile==true
        if front_urgent and (not d or d<=12) then
            local front_tti=tonumber(front.threat_tti146 or front.tti)
            local rear_tti=tonumber(rear.threat_tti146)
            return (tonumber(rear.threat_tier146) or 0)>=5
                and front_tti and rear_tti and front_tti>=0 and rear_tti>=0
                and rear_tti+.08<front_tti or false
        end
        local priority=mod._aim_priority102.compare_threat(
            rear.threat_tier146,rear.offense_rank14613,rear.threat_tti146,
            front.threat_tier146,front.offense_rank14613,front.threat_tti146)
        if priority~=nil then return priority end
        if (tonumber(front.threat_tier146) or 0)>=2 then return false end
        if tier>=4 then return true end
        if tier==2 and d and d>math.max(6,(rear.rear360_distance146 or 5)+2) and not front_urgent then return true end
        -- Equal-priority verified candidates use the same distance comparator
        -- as the ordinary selection policy, with a near-tie incumbent margin.
        if front_urgent or not shared._melee_target_comparator_next8 then return false end
        return shared._melee_target_comparator_next8(rear,front,true)==true
    end
    function mod._rear360_revalidate146(cam_pos,cam_fwd,t,unit)
        local player=mod._cached_player and mod._cached_player.player_unit
        local wp=player and _weapon_aim_profile(player)
        if not wp or not player or not unit then return nil end
        local plan=shared._range_plan146 and shared._range_plan146(wp)
        return rear360_candidate(cam_pos,cam_fwd,t,player,wp,plan,unit)
    end

    function _remember_ranged_point25(target,t)
        local policy=mod._zone_policy19
        if not policy or not policy.remember25 then return end
        if not _safe_setting('stable_hit_zone19',true) then mod._ranged_point_memory25=nil;return end
        if not target then
            local record=mod._ranged_point_memory25
            if record and (not _target_alive(record.unit,false) or t<(record.saved_at25 or 0)
                or t-(record.saved_at25 or 0)>policy.MEMORY_TTL25) then
                mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
            end
            return
        end
        local record=policy.remember25(mod._ranged_point_memory25,target,t)
        mod._ranged_point_memory25=record
        if record then
            local signature=table.concat({tostring(record.unit),tostring(record.template_name),
                tostring(record.hit_zone),tostring(record.node_name)},'|')
            if signature~=mod._ranged_point_signature25 then
                mod._ranged_point_signature25=signature
                _debug('LOCK25 unit=%s weapon=%s zone=%s node=%s reason=%s memory=decision-only',
                    tostring(record.unit),tostring(record.template_name),tostring(record.hit_zone),
                    tostring(record.node_name),tostring(record.zone_reason19 or record.choice_reason or 'acquire'))
            end
        end
    end

    function _choose_candidate(cam_pos, cam_fwd, t, player_unit)
        local wp = _weapon_aim_profile(player_unit)
        if type(wp)~='table' then
            mod._target=nil;mod._target_sticky_until=0
            mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
            return nil
        end
        if mod._target and not mod._target.objective and mod._target.template_name~=wp.template_name then
            mod._target=nil;mod._target_sticky_until=0
        end
        if mod._ranged_point_memory25 and mod._ranged_point_memory25.template_name~=wp.template_name then
            mod._ranged_point_memory25=nil
        end
        local enemy_fov = _enemy_fov_deg_for_profile(wp) * RAD
        local obj_fov = math.max(0.1, tonumber(_safe_setting("objective_fov", 10.0)) or 10.0) * RAD
        local enemy_max = tonumber(_safe_setting("max_enemy_distance", 55)) or 55
        local obj_max = tonumber(_safe_setting("max_objective_distance", 45)) or 45
        -- HOTFIX136: all player DIRECT fire modes (including Bolter, Arc,
        -- Galvanic, las, plasma, autoguns and shotgun slugs/pellets) use the
        -- current mode's exact native raycast range; never the 55m aim default.
        -- Unknown ballistic projectile reach is not guessed. User-set shorter
        -- ranges and original angular FOV are respected.
        local range_plan136 = shared._range_plan146 and shared._range_plan146(wp)
            or mod._native_range136.plan(wp,enemy_max,true,_safe_setting('range_policy146','auto_native'))
        local precision_max136 = range_plan136.native_far
        local smart_max136 = range_plan136.search
        -- Log at most 48 distinct weapon/action modes, not every reload/ADS
        -- oscillation. This avoids per-frame console floods during combat.
        local range_key136 = tostring(wp.template_name)..'/'..tostring(wp.mode_key)
        local seen136=mod._native_range136_logged
        if not seen136 then seen136={count=0};mod._native_range136_logged=seen136 end
        if not seen136[range_key136] and seen136.count < 48 then
            seen136[range_key136]=true;seen136.count=seen136.count+1
            mod:info("SMARTAIM RANGE136 weapon=%s family=%s configured=%.2f native=%s search=%.2f reason=%s",
                tostring(wp.template_name),tostring(range_plan136.family),enemy_max,
                tostring(range_plan136.native),smart_max136,tostring(range_plan136.reason))
        end

        -- Refresh exactly once while choosing. Between scans the frame owner
        -- refreshes the lock itself. Neither path retains a prior frame's ray.
        local old=_refresh_locked_candidate(cam_pos,cam_fwd,mod._target)
        mod._target=old
        if not old then mod._target_sticky_until=0 end

        local objective = _evaluate_objective(cam_pos, cam_fwd, obj_fov, obj_max, wp)
        local enemy = _evaluate_enemy(cam_pos, cam_fwd, enemy_fov, smart_max136,
            player_unit, {weapon_profile = wp, normal_max_distance = smart_max136,
                precision_max136 = precision_max136,
                native_direct136 = range_plan136.native})
        -- This independently admitted ordinary-FOV candidate is retained
        -- before rear priority considers replacing it. It is evidence for a
        -- front-tracker handoff ONLY for the same already-owned unit.
        local front_native146=enemy
        local rear=old and old.rear360 and old or nil
        -- Identity-only restoration is not a new frontal acquisition: it is
        -- limited to the exact previously admitted unit and a short lease,
        -- and must pass CURRENT native LOS, profile, weapon and roster gates.
        local memory=mod._rear360_resume_identity146
        if not rear and memory then
            if t<memory.since or t>memory.expires or memory.weapon~=wp.template_name then
                mod._rear360_resume_identity146=nil
            else
                local restored=rear360_candidate(cam_pos,cam_fwd,t,player_unit,wp,
                    range_plan136,memory.unit)
                if restored then
                    local identity=memory.target
                    if identity and identity.unit==restored.unit then
                        rear=_refresh_locked_candidate(cam_pos,cam_fwd,identity,restored)
                    else
                        rear=restored
                    end
                    if rear then
                        rear.rear_handoff_phase146=memory.reason=='profile_restore'
                            and 'PROFILE_RESTORED_NATIVE_VALIDATED'
                            or 'NATIVE_LOS_RESTORED'
                        mod._rear360_resume_identity146=nil
                    end
                end
            end
        end
        if t >= (mod._rear360_next_scan146 or 0) then
            -- A valid close lock must still allow urgent new challengers.
            -- Reuse the incumbent verification from this call and exclude its
            -- unit from the bounded native-side rescan.
            mod._rear360_next_scan146=t+(rear and .075 or .03)
            -- Current replicated attack evidence is the urgent lane. Its
            -- target still requires the existing fresh native ray and side gate.
            local core=get_mod('SmartCombatCore')
            local seen21={}
            local threat_rows=core and core._active==true and core._threat_ranked or {}
            for i=1,#threat_rows do
                local rec=threat_rows[i]
                local u=rec and rec.unit
                if u and not seen21[u] and (not rear or rear.unit~=u)
                    and rec.alive~=false and type(rec.last_seen_t)=='number'
                    and t>=rec.last_seen_t and t-rec.last_seen_t<=.25
                    and (rec.committed==true or rec.native_ranged_action14613==true
                        or rec.native_sniper_phase14613=='AIMING_CONFIRMED'
                        or rec.native_sniper_phase14613=='FIRING_CONFIRMED') then
                    seen21[u]=true
                    local challenger=rear360_candidate(cam_pos,cam_fwd,t,player_unit,wp,
                        range_plan136,u,rear)
                    if mod._rear360_prefer146(rear,challenger) then rear=challenger end
                end
            end
            -- A lone flank can be the ONLY target. Do not spend the
            -- optional challenger budget to discover the first legal action.
            local api=core and core.smart_api
            if not rear and not enemy then
                rear=rear360_candidate(cam_pos,cam_fwd,t,player_unit,wp,range_plan136,nil,nil,nil,seen21)
            elseif api and api.run_family_optional then
                local challenger=api:run_family_optional('aiming-rear-alternatives21',.003,function(stop)
                    return rear360_candidate(cam_pos,cam_fwd,t,player_unit,wp,range_plan136,nil,rear,stop,seen21)
                end)
                if mod._rear360_prefer146(rear,challenger) then rear=challenger end
            end
        end
        if mod._rear360_prefer146(enemy,rear) then enemy=rear end

        -- Objective gets a modest preference because it is a small, explicit destructible and
        -- its stronger profile is opt-in/default-ON. An enemy very close to the reticle still wins.
        local candidate
        if objective and enemy then
            if objective.prophet_orb87 and objective.urgent_orb87 then
                -- A validated projectile within imminent danger distance outranks boss DPS.
                candidate=objective
            elseif (tonumber(enemy.threat_tier146) or 0)>0 or (tonumber(enemy.offense_rank14613) or 0)>=7 then
                -- Never take an optional objective shot while a ray-confirmed
                -- nearby hostile is already admitted for this very frame.
                candidate=enemy
            else
            local policy=mod._destructible88 and mod._destructible88.policy
            if objective.destructible88 and policy and policy.prefer then
                candidate=policy.prefer(objective,enemy)
            else
                candidate = (enemy.daemon_focus or enemy.rescue_focus) and enemy
                    or (objective.score <= enemy.score + 0.35 and objective or enemy)
            end
            end
        else
            candidate = objective or enemy
        end

        local growth = mod._growth15:evaluate(cam_pos,cam_fwd,enemy_fov,enemy_max,t,player_unit)
        local growth_lock = mod._growth15.state.group ~= nil
        -- All admitted enemies win BEFORE commitment. No score bonus can override it.
        if (growth or growth_lock) and not (objective and objective.prophet_orb87
            and objective.urgent_orb87) and not (enemy and (tonumber(enemy.offense_rank14613) or 0)>=9) then
            -- Imminent verified projectile is a short safety interrupt, not a boss DPS lock.
            candidate=mod._growth15:select(t,player_unit,enemy,objective,growth)
        end
        -- A verified one-frame occlusion cannot authorize camera motion or
        -- firing, but its target identity can be retained for 140ms. A fresh
        -- native ray, trust clearance, weapon and distance are required before
        -- restoration. No LOS = no live target and no shot.
        local soft=mod._rear360_occlusion_hold146
        if soft then
            if t>soft.expires or t<soft.since or wp.template_name~=soft.weapon then
                mod._rear360_occlusion_hold146=nil
            elseif not old then
                local restored=rear360_candidate(cam_pos,cam_fwd,t,player_unit,wp,range_plan136,soft.target.unit)
                if restored then
                    local live=_refresh_locked_candidate(cam_pos,cam_fwd,soft.target,restored)
                    if mod._rear360_prefer146(candidate,live) then candidate=live end
                    mod._rear360_occlusion_hold146=nil
                end
            end
        end
        if old and old.rear360 and old.unit then
            -- The 90-degree crossing must never create a new target generation.
            -- The ordinary front scanner is authoritative for the handoff;
            -- no new enemy is admitted outside its original FOV.
            local fresh_front=front_native146 and front_native146.unit==old.unit
                and front_native146.objective~=true
                and front_native146.rear360~=true
                and front_native146.tracking_only146~=true
                and front_native146.hit_zone~=nil
                and front_native146.template_name==old.template_name
                and front_native146.point_box~=nil
            if fresh_front then
                -- Native front FOV selected the SAME already-owned unit, with
                -- a fresh verified hit-zone. Transfer its live point/node to
                -- the existing target object (tracking and owner stay intact).
                -- Retain rear ownership only as a strict permission envelope:
                -- revalidation still checks CURRENT Rage, trust, ray and range,
                -- even though aim positioning now follows the front scanner.
                local new_point=_candidate_point(front_native146)
                if new_point then
                    if old.point_box and type(old.point_box.store)=='function' then
                        old.point_box:store(new_point)
                    else
                        old.point_box=Vector3Box(new_point)
                    end
                    old.hit_zone=front_native146.hit_zone
                    old.node_name=front_native146.node_name
                    old.point_group=front_native146.point_group
                    old.error=front_native146.error
                    old.distance=front_native146.distance
                    old.tracking_only146=false
                    old.rear_handoff_phase146='VALIDATED_FRONT_HANDOFF'
                    old.rear_front_validated_at146=t
                    old.rear_front_zone146=front_native146.hit_zone
                end
            else
                -- A prior verified front hit may not authorize any later
                -- frame. No stale front-zone privileges on LOS/FOV loss.
                old.rear_front_validated_at146=nil
                old.rear_front_zone146=nil
                local live_point=_candidate_point(old)
                if live_point and _angle(cam_fwd,live_point-cam_pos)<=enemy_fov then
                    old.rear_handoff_phase146='FRONT_CROSSING_PENDING_VALIDATION'
                else
                    old.rear_handoff_phase146='OWNED_REAR_CONTINUATION'
                end
            end
        end
        if old and candidate and old.rear360
            and _same_target(old,candidate) then
            -- The same native-revalidated target is now followed through the
            -- ordinary front scanner without re-acquisition, generation bump,
            -- new hook, extra camera owner or permissions leak.
            candidate=old
        end
        if old and old.rear360 and candidate and candidate.rear360
            and not _same_target(old,candidate)
            and mod._aim_priority102.compare_threat(
                candidate.threat_tier146,candidate.offense_rank14613,candidate.threat_tti146,
                old.threat_tier146,old.offense_rank14613,old.threat_tti146)~=true
            and (tonumber(candidate.rear_risk_tier146) or 0)
                <= (tonumber(old.rear_risk_tier146) or 0)
            and not (old.tracking_only146 and not candidate.tracking_only146)
            and not mod._rear360_prefer146(old,candidate)
            and (tonumber(candidate.score) or 999)
                > (tonumber(old.score) or 999)-1.8 then
            -- Small rank fluctuations cannot oscillate between rear hostiles.
            -- A strictly greater native threat tier still preempts immediately.
            candidate=old
        end
        if old and candidate and old.unit~=candidate.unit and (tonumber(candidate.offense_rank14613) or 0)>=7 then
            local staff_unit=shared._staff_commitment and shared._staff_commitment(player_unit)
            local wa=shared._read_component and shared._read_component(player_unit,'weapon_action')
            local charge=wp.charge_route146
            if staff_unit==old.unit or (charge and wa and wa.template_name==wp.template_name
                and wa.current_action_name==charge.charge_name) then
                -- Active native charge owner and mandatory defense remain authoritative.
                candidate=old
            end
        end
        local old_activation_ok=old and (_activation_ok(old.objective)
            or (old.rear360==true and not old.objective))
        if old and not old.corruptor and not growth_lock and not (candidate and candidate.corruptor)
            and _target_alive(old.unit,old.objective) and old_activation_ok
            and t <= (mod._target_sticky_until or 0) then
            if candidate and not _same_target(old, candidate) then
                if candidate.prophet_orb87 and candidate.urgent_orb87 then
                    -- Do not stick to a boss/old mission object while a force ball threatens us.
                elseif mod._aim_priority102.protection_compare22(candidate,old)==true then
                    -- Fresh protection precedence breaks ordinary incumbent lock.
                elseif mod._aim_priority102.protection_compare22(candidate,old)==false then
                    candidate=old
                elseif old.tracking_only146 and not candidate.tracking_only146 then
                    -- An unresolved actor cannot keep a newly verified lane locked out.
                elseif candidate.rear360 and mod._rear360_prefer146(old,candidate) then
                    -- Fresh native ray + strict roster permission outranks a distant lock.
                elseif candidate.inferno_spread_selected146==true
                    and not old.rear360 and not old.rescue_focus
                    and not old.daemon_focus and not old.safe_burster97
                    and not old.urgent_disabler and not old.urgent_projectile
                    and (tonumber(old.threat_tier146) or 0)<3 then
                    -- A verified new Inferno aim anchor may break ordinary
                    -- sticky lock after a NATIVE primary start; no fire gate
                    -- inherits this preference or the earlier LOS result.
                elseif candidate.rescue_focus and not old.rescue_focus then
                    -- A verified swallowed teammate wins over offensive focus.
                elseif old.rescue_focus and not candidate.rescue_focus then
                    -- Revalidate through current sensors; never retain a stale rescue flag.
                elseif candidate.safe_burster97 and not old.safe_burster97 then
                    -- A safe Poxburster may interrupt a sticky ordinary target.
                elseif candidate.daemon_focus and not old.daemon_focus then
                    -- An old ordinary sticky target must not steal the awakened boss.
                elseif old.daemon_focus and not candidate.daemon_focus then
                    candidate = old
                elseif not old.rescue_focus and not old.safe_burster97
                    and not old.daemon_focus and not old.prophet_orb87
                    and not candidate.tracking_only146
                    and mod._aim_priority102.compare_threat(
                        candidate.threat_tier146,candidate.offense_rank14613,candidate.threat_tti146,
                        old.threat_tier146,old.offense_rank14613,old.threat_tti146,.17)==true then
                    -- Immediate threat changes may interrupt ordinary stickiness.
                elseif candidate.target_plan and candidate.target_plan.at==t
                    and candidate.target_plan.previous_unit==old.unit
                    and candidate.target_plan.switch_approved==true then
                    -- Fresh bounded comparison includes the live incumbent,
                    -- switch cost and hysteresis. Do not undo it with the old
                    -- angular score, which has different units.
                else
                    local smart=_safe_setting('intelligent_targeting102',true)==true
                    local margin = smart and math.max(0.65,math.abs(old.score)*0.15)
                        or math.max(0.02,old.score*CFG.TARGET_SWITCH_MARGIN)
                    if smart and (tonumber(candidate.priority102) or 0) >
                        (tonumber(old.priority102) or 0)+25 then margin=0.12 end
                    -- HOTFIX137: an actually verified, close Rager can break ordinary
                    -- aim stickiness sooner; never bypass sight, FOV, hit or safety gates.
                    local reason=tostring(candidate.priority_reason102 or '')
                    local urgent_rager=reason:find('rager%-contact137') or
                        reason:find('rager%-close137') or reason:find('rager%-committed137')
                    if smart and urgent_rager and (tonumber(candidate.distance) or 99)<=4.5
                        and not old.safe_burster97 and not old.rescue_focus
                        and (tonumber(candidate.priority102) or 0)>=(tonumber(old.priority102) or 0)+8 then
                        margin=math.min(margin,0.10)
                    end
                    -- HOTFIX146 full-auto targeting: do not let sticky aim
                    -- suppress a freshly admitted committed sniper/netgunner.
                    -- Neither this nor the priority scoring bypasses current
                    -- first-hit, FOV, team safety, native range or slot ownership.
                    local urgent_special146=reason:find('trapper%-committed146')
                        or reason:find('trapper%-net%-action146')
                        or reason:find('sniper%-firing146')
                        or reason:find('sniper%-aiming146')
                        or reason:find('sniper%-local%-native%-aim14613')
                        or reason:find('sniper%-ally%-native%-aim14613')
                    if smart and urgent_special146 and not old.safe_burster97
                        and not old.rescue_focus and not old.daemon_focus
                        and (tonumber(candidate.priority102) or 0)>=(tonumber(old.priority102) or 0)+12 then
                        margin=math.min(margin,0.10)
                    end
                    if candidate.score + margin >= old.score then candidate = old end
                end
            elseif not candidate then
                candidate = old
            end
        end

        local hold17=mod._zone_policy19.single17(mod._single17,old,wp,player_unit,
            mod._targeting_context_epoch18,t,candidate,mod._aim_priority102)
        if hold17 then candidate=old
        else mod._single17=nil end
        if candidate then
            if old and not _same_target(old,candidate)
                and (tonumber(candidate.threat_tier146) or 0)>
                    (tonumber(old.threat_tier146) or 0) then
                mod._close_threat146_switches=(mod._close_threat146_switches or 0)+1
                if t>=(mod._close_threat146_next_log_t or 0) then
                    mod._close_threat146_next_log_t=t+10
                    mod:info('SMARTCLOSE146 switched=%d old_dist=%.1f new_dist=%.1f tier=%d breed=%s priority=%s',
                        mod._close_threat146_switches,tonumber(old.distance) or -1,
                        tonumber(candidate.distance) or -1,
                        tonumber(candidate.threat_tier146) or 0,
                        tostring(candidate.name or '-'),tostring(candidate.priority102 or '-'))
                end
            end
            local reason137=tostring(candidate.priority_reason102 or '')
            if reason137:find('rager%-') and (not old or not _same_target(old,candidate)) then
                mod._maniac137_target_switches=(mod._maniac137_target_switches or 0)+1
                if t >= (tonumber(mod._maniac137_aim_next_log_t) or 0) then
                    mod._maniac137_aim_next_log_t=t+12
                    mod:info('SMARTMANIAC137 AIM acquired=%d breed=%s dist=%.2f priority=%d reason=%s LoS=verified FOV=preserved',
                        mod._maniac137_target_switches,tostring(candidate.name or '-'),
                        tonumber(candidate.distance) or -1,tonumber(candidate.priority102) or 0,reason137)
                end
            end
            if candidate.choice_reason == "armor_weakspot" then
                mod._stats.armor_choices = mod._stats.armor_choices + 1
            elseif candidate.choice_reason and string.find(candidate.choice_reason, "damage_", 1, true) == 1
                and candidate.choice_reason ~= "damage_practical_baseline" then
                mod._stats.damage_choices = (mod._stats.damage_choices or 0) + 1
            end
            if candidate.guiding and not (_same_target(old, candidate) and old.guiding) then
                mod._stats.guidance_starts = mod._stats.guidance_starts + 1
            end
            if old and _same_target(old, candidate) and old.point_group ~= candidate.point_group then
                mod._stats.point_changes = mod._stats.point_changes + 1
                if old.point_group == "fallback" and candidate.point_group ~= "fallback" then
                    mod._stats.point_upgrades = mod._stats.point_upgrades + 1
                end
            end
            if candidate.sniper104 then
                mod._stats.sniper104_selected = (mod._stats.sniper104_selected or 0) + 1
            end
            if not _same_target(old, candidate) then
                mod._live_event146('TARGET_ACQUIRED',candidate.rear360 and 'rear360' or 'front',t,candidate.distance)
                if old then mod._live_event146('TARGET_SWITCH',candidate.rear360 and 'rear360' or 'front',t,candidate.distance) end
                mod._stats.acquired = mod._stats.acquired + 1
                if old then mod._stats.switches = mod._stats.switches + 1 end
                _debug("acquire %s kind=%s err=%.3fdeg dist=%.1f", candidate.name, candidate.kind, candidate.error * DEG, candidate.distance)
            end
            local guided82=false
            if not hold17 and not candidate.rear360 and mod._path82 and _safe_setting("stable_hit_zone19",true)
                and _safe_setting("model_guided_convergence",true) then
                guided82=mod._path82:guide(candidate,old,t,cam_pos,cam_fwd,{
                    zone_point=_zone_point,
                    node_point=_node_pos,
                    locked_point=_ranged_locked_point25,
                    ray=_ray_first_hit,
                    angle=_angle,
                    limit=function(target)
                        return target.shield_same_unit_next7==true
                            and (target.guide_limit or CFG.INTRA_UNIT_MAX_DEG*RAD)
                            or math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,
                                target.guide_limit or _enemy_fov_deg_for_target(target)*RAD*CFG.TARGET_FOV_GRACE)
                    end,
                })
            end
            if not hold17 and not guided82 and shared._anchor_surface13 then
                shared._anchor_surface13(candidate,old,cam_pos,cam_fwd)
            end
            if candidate.rear360 and (not old or old.unit~=candidate.unit) then
                mod._rear360_generation146=(mod._rear360_generation146 or 0)+1
                candidate.rear_lock_generation146=mod._rear360_generation146
                candidate.rear_handoff_phase146='NEW_REAR_ACQUISITION'
            end
            mod._target = candidate
            local sticky_seconds=(tonumber(_safe_setting("stickiness_ms", 120)) or 120)/1000
            if not mod._spectator80_effective then
                local selected_profile=_safe_setting('aim_profile80','semi_rage')
                if selected_profile=='rage' then sticky_seconds=math.max(sticky_seconds,0.36)
                elseif selected_profile=='semi_rage' then sticky_seconds=math.max(sticky_seconds,0.28) end
            end
            mod._target_sticky_until = t + sticky_seconds
            _remember_ranged_point25(candidate,t)
            return candidate
        end

        if old and old.rear360 then mod._live_event146('TARGET_LOST','rear_not_admitted',t) end
        mod._target = nil
        mod._target_sticky_until = 0
        _remember_ranged_point25(nil,t)
        return nil
    end

    -- A reticle intersection is not a moving target reference. Keep its small
    -- offset relative to the native hit-zone center, then revalidate each frame.
    -- This preserves an already good surface point without chasing a stale ray.
    function _anchor_surface13(target,old,cam_pos,cam_fwd)
        if not target or target.objective or target.smart_melee or target.path82_controlled
            or (not _safe_setting("stable_hit_zone19",true)
                and (not _safe_setting("model_guided_convergence",true)
                    or not _safe_setting("tracking_controller_v46",true)))
            or (target.node_name~="__manual_hit" and target.node_name~="__reticle_hit") then return end
        local center=_zone_point(target.unit,target.hit_zone)
        local point=target.point_box and target.point_box:unbox()
        if not center or not point then return end
        local offset
        if old and old.unit==target.unit and old.hit_zone==target.hit_zone and old.motion_anchor13 then
            offset=old.motion_anchor13:unbox()
        else offset=point-center end
        if Vector3.length(offset)>.65 then return end
        local wanted=center+offset
        local delta=wanted-cam_pos
        local err=_angle(cam_fwd,delta)
        local limit=target.shield_same_unit_next7==true
            and (target.guide_limit or CFG.INTRA_UNIT_MAX_DEG*RAD)
            or math.min(CFG.INTRA_UNIT_MAX_DEG*RAD,
                target.guide_limit or _enemy_fov_deg_for_target(target)*RAD*CFG.TARGET_FOV_GRACE)
        if err>limit then return end
        local _,player=shared._direct_local_context()
        local wp=player and _weapon_aim_profile(player)
        if not wp or wp.template_name~=target.template_name then return end
        local visible,_,_,zone=_ray_first_hit(cam_pos,wanted,target.unit,false,wp)
        if not visible or zone~=target.hit_zone then return end
        target.motion_anchor13=Vector3Box(offset)
        target.point_box:store(wanted);target.error=err;target.distance=Vector3.length(delta)
    end

    function _candidate_point(target)
        return target and target.point_box and target.point_box:unbox() or nil
    end

    function _refresh_locked_candidate(cam_pos, cam_fwd, target, same_scan_rear)
        if target and target.destructible88 then
            if not _safe_setting('dt88_enabled',true) or not _activation_ok(true) then return nil end
            local fov=math.max(.1,tonumber(_safe_setting('objective_fov',10)) or 10)
                *RAD*CFG.TARGET_FOV_GRACE
            local distance=tonumber(_safe_setting('max_objective_distance',45)) or 45
            return locked_object_contact146(mod._destructible88
                and mod._destructible88:refresh(target,cam_pos,cam_fwd,fov,distance),cam_pos,cam_fwd)
        end
        if target and target.corruptor then return mod._growth15:refresh(target,cam_pos,cam_fwd) end
        if target and target.prophet_orb87 then
            -- A retained projectile must obey the same user settings and input
            -- activation gates as a newly discovered projectile. When turned
            -- off mid-flight, release the lock immediately.
            if not _safe_setting("objective_assist",true)
                or not _safe_setting("smart_prophet_orbs87",true)
                or not _activation_ok(true) then return nil end
            local fov=math.max(.1,tonumber(_safe_setting("objective_fov",10)) or 10)
                *RAD*CFG.TARGET_FOV_GRACE
            local distance=tonumber(_safe_setting("max_objective_distance",45)) or 45
            return locked_object_contact146(mod._prophet87
                and mod._prophet87:refresh(target,cam_pos,cam_fwd,fov,distance),cam_pos,cam_fwd)
        end
        if target and not target.objective and not target.smart_melee and not target.rear360
            and mod._headshots_for_weapon then
            local player=mod._cached_player and mod._cached_player.player_unit
            local wp=player and _weapon_aim_profile(player)
            local force=mod._headshots_for_weapon(wp)
            if force ~= (target.force_headshot==true) then return nil end
        end
        -- A rear lock carries its own *freshly re-evaluated* permission; do
        -- not make it depend on normal ADS/LMB activation. A plain frontal
        -- target never inherits this exception. No cached trust verdict.
        local rear_verified=nil
        if target and target.rear360==true and not target.objective and not target.smart_melee then
            local t=shared._now()
            local why
            rear_verified=same_scan_rear
            if not rear_verified then
                rear_verified,why=mod._rear360_revalidate146(cam_pos,cam_fwd,t,target.unit)
            end
            if not rear_verified or rear_verified.template_name~=target.template_name
                or (rear_verified.force_headshot==true)~=(target.force_headshot==true) then
                if not rear_verified and why=='temporary-target-unverified146' then
                    local soft=mod._rear360_occlusion_hold146
                    if not soft or soft.target~=target or t<soft.since or t>soft.expires then
                        mod._rear360_occlusion_hold146={target=target,weapon=target.template_name,
                            since=t,expires=t+0.14}
                    end
                else
                    mod._rear360_occlusion_hold146=nil
                    if (why=='occluded' or why=='not-rage')
                        and target.unit and target.template_name then
                        -- Both a hard wall and a temporary non-Rage profile
                        -- revoke the LIVE lock immediately. Retain only a
                        -- bounded, inert identity for recovery, never a ray,
                        -- hit-zone, camera step or fire permission. The renewed
                        -- Rage profile must pass ALL current roster/weapon,
                        -- distance, native first-contact and LOS gates.
                        mod._rear360_resume_identity146={unit=target.unit,target=target,
                            weapon=target.template_name,since=t,expires=t+0.14,
                            reason=why=='not-rage' and 'profile_restore' or 'hard_wall'}
                    else
                        mod._rear360_resume_identity146=nil
                    end
                end
                return nil
            end
            mod._rear360_occlusion_hold146=nil
        end
        if not target or not _target_alive(target.unit,target.objective) or not
            (_activation_ok(target.objective) or target.smart_melee
                or (not target.objective and shared._trigger_activation_ok19())
                or rear_verified~=nil) then return nil end
        if not target.objective then
            local breed=_breed(target.unit)
            if breed and breed.tags and breed.tags.witch then
                local core=get_mod("SmartCombatCore")
                local dh=core and core.daemonhost_policy
                if not (dh and dh.attackable(target.unit,breed)) then return nil end
            end
        end
        if not _safe_setting(target.objective and "objective_assist" or "enemy_assist", true)
            and not target.smart_melee and not (not target.objective and shared._trigger_activation_ok19()) then return nil end
        local current_profile28
        if not target.objective and not target.smart_melee then
            local _,player=shared._direct_local_context()
            current_profile28=player and _weapon_aim_profile(player)
            if not current_profile28 or current_profile28.template_name~=target.template_name then return nil end
        end
        local point
        if rear_verified then
            point=_candidate_point(rear_verified)
        elseif target.objective then
            point = target.prophet_orb87 and mod._prophet87
                and mod._prophet87:point(target.unit) or _candidate_point(target)
        elseif target.actor_name28 then
            point=shared._zone_actor_point28(target.unit,target.hit_zone,target.actor_name28)
        elseif target.motion_anchor13 then
            local center=_zone_point(target.unit,target.hit_zone)
            point=center and center+target.motion_anchor13:unbox() or nil
        elseif target.node_name == "__manual_hit" or target.node_name == "__reticle_hit" then
            local hit, _, hp, zone = _current_center_first_hits(cam_pos, cam_fwd, target.unit, target.distance + 1,false,current_profile28)
            if not hit then return nil end
            if target.node_name == "__manual_hit" and zone ~= "head" and not _natural_weakspot(_breed(target.unit), zone) then return nil end
            point = hp
        elseif target.node_name == "__center_mass" then
            point = _center_mass_point(target.unit)
        elseif target.node_name and string.sub(target.node_name, 1, 7) == "__zone:" then
            point = _zone_point(target.unit, string.sub(target.node_name, 8))
        elseif target.node_name then
            point = _node_pos(target.unit, target.node_name)
        else
            local rp = _unit_pos(target.unit)
            point = rp and rp + Vector3(0, 0, CFG.ENEMY_ROOT_Z) or nil
        end
        if not point then return nil end
        if target.rear360 then
            -- This same-frame object already passed the exact trust and native
            -- LOS check above; do not issue a second inconsistent permission.
            target.point_box=rear_verified.point_box
            target.hit_zone=rear_verified.hit_zone
            target.node_name=rear_verified.node_name
            target.point_group=rear_verified.point_group
            target.kind=rear_verified.kind
            target.armor_type=rear_verified.armor_type
            target.safe_burster97=rear_verified.safe_burster97
            target.disabler=rear_verified.disabler
            target.tracking_only146=rear_verified.tracking_only146
            target.rear360_distance146=rear_verified.rear360_distance146
            target.rear_risk_tier146=rear_verified.rear_risk_tier146
            target.rear_risk_reason146=rear_verified.rear_risk_reason146
            target.rear_tti146=rear_verified.rear_tti146
            target.rear_turn_time146=rear_verified.rear_turn_time146
            target.rear_defense_first146=rear_verified.rear_defense_first146
            target.rear_approaching146=rear_verified.rear_approaching146
        end
        local diff = point - cam_pos
        local dist = Vector3.length(diff)
        local max_dist = target.objective and (tonumber(_safe_setting("max_objective_distance", 45)) or 45)
            or (tonumber(_safe_setting("max_enemy_distance", 55)) or 55)
        if not rear_verified and not target.objective and not target.smart_melee and shared._range_plan146 then
            local plan=shared._range_plan146(current_profile28)
            if not plan or type(plan.search)~='number' then return nil end
            max_dist=plan.search
        end
        -- Current close revalidation already checked player-origin distance,
        -- active reach, the explicit manual limit and native first contact.
        if dist~=dist or dist<0 or (not target.smart_melee and dist == 0) or (not rear_verified and dist > max_dist) then return nil end
        local err = _angle(cam_fwd, diff)
        local fov = (target.objective and (tonumber(_safe_setting("objective_fov", 10.0)) or 10.0)
            or _enemy_fov_deg_for_target(target)) * RAD * CFG.TARGET_FOV_GRACE
        if target.rear360 then fov=math.pi end
        if (target.guiding or target.center_settled) and not target.objective
            and not target.rear360 then
            fov = math.min(target.shield_same_unit_next7==true
                and (target.guide_limit or CFG.INTRA_UNIT_MAX_DEG*RAD)
                or CFG.INTRA_UNIT_MAX_DEG*RAD,target.guide_limit or fov)
        end
        -- Melee has its own strict cone; ranged FOV/model caps must not narrow it.
        if target.smart_melee then fov=(target.melee_fov19 or 3)*RAD end
        if err > fov then return nil end
        if target.point_group == "manual" and target.node_name ~= "__manual_hit"
            and err > _manual_head_limit(dist) then return nil end
        local visible, native_surface, zone, los_reason, structural_clear
        if rear_verified then
            -- Its selected point has already passed this call's native rays.
            -- Current-centre fire checks still trace independently.
            visible=not rear_verified.tracking_only146
            zone=rear_verified.hit_zone
            if not visible then los_reason,structural_clear='target-actor-unverified146',true end
        else
            local hit_unit
            visible,hit_unit,native_surface,zone,los_reason,structural_clear=
                _ray_first_hit(cam_pos,point,target.unit,target.objective,current_profile28)
        end
        if visible and target.objective then
            local player=mod._cached_player and mod._cached_player.player_unit
            local profile=player and _weapon_aim_profile(player)
            if not object_reach146(profile,cam_pos,native_surface) then return nil end
        end
        if not visible then
            if target.objective or target.smart_melee or target.force_headshot
                or not shared._target_los_status146 then return nil end
            local terrain,validity,fire=shared._target_los_status146(
                cam_pos,point,target.unit,los_reason,structural_clear)
            if terrain~='CLEAR' or validity~='VALID_POSITION_ONLY'
                or fire~='UNVERIFIED' then return nil end
            -- Revalidate each frame, never keep a cached clear result. A shield,
            -- dynamic cover, dead target or native query failure cancels instead.
            local center=_center_mass_point(target.unit)
            if not center then return nil end
            target.point_box:store(center)
            target.node_name='__center_mass'
            target.motion_anchor13=nil
            target.hit_zone=nil
            target.point_group='tracking-only146'
            target.tracking_only146=true
            target.structural_los146='CLEAR'
            target.target_validation146='VALID_POSITION_ONLY'
            target.fire_admission146='UNVERIFIED'
            target.guiding=true
            target.aim_satisfied=false
            target.priority102,target.priority_reason102=nil,nil
            target.threat_tier146,target.threat_tti146,target.offense_rank14613=0,nil,
                rear_verified and rear_verified.offense_rank14613 or nil
            target.error,target.distance=err,dist
            target.score=_candidate_score(err,0,dist,false)
            return target
        end
        -- Native zone is again observed; promote to the ordinary fire-gated
        -- tracking path. Never carry a provisional head/armor classification.
        if target.tracking_only146 then
            target.tracking_only146=nil
            target.point_group=_is_center_zone(zone) and 'center' or 'fallback'
            target.kind='body'
            target.center_settled=false
            target.guiding=true
        end
        target.structural_los146='CLEAR'
        target.target_validation146='VALID'
        target.fire_admission146='REQUIRES_CURRENT_FIRST_HIT'
        if target.force_headshot and not mod._headshot_policy.is_head(zone,_natural_weakspot(_breed(target.unit),zone)) then return nil end
        if target.motion_anchor13 and zone~=target.hit_zone then return nil end
        -- A newly interposed arm/shield is not a valid center/weakspot destination.
        if target.point_group == "center" and not _is_center_zone(zone) then return nil end
        if target.point_group == "weakspot" and not _natural_weakspot(_breed(target.unit), zone) then return nil end
        if target.damage_selected == true and target.hit_zone_lock and zone ~= target.hit_zone_lock then return nil end
        target.point_box:store(point)
        target.hit_zone, target.error, target.distance = zone, err, dist
        if not target.objective and not target.smart_melee and shared._weapon_admission63
            and _safe_setting('smart_native_weapon_profiles62',true) then
            local player=mod._cached_player and mod._cached_player.player_unit
            local wp=player and _weapon_aim_profile(player)
            if wp and wp.mode then
                local admitted=shared._weapon_admission63(player,wp,target,'sticky')
                if not admitted then return nil end
            end
        end
        target.score = _candidate_score(target.guiding and math.min(err, target.guide_seed or err) or err,
            target.weight or 0, dist, target.objective)
        if not target.objective and not target.smart_melee
            and (rear_verified or _safe_setting('intelligent_targeting102',true)==true) then
            local player=mod._cached_player and mod._cached_player.player_unit
            local priority,why,tier,tti,offense_rank
            if rear_verified then
                priority,why,tier,tti,offense_rank=rear_verified.priority102,rear_verified.priority_reason102,
                    rear_verified.threat_tier146,rear_verified.threat_tti146,rear_verified.offense_rank14613
            else
                local _,name,tags=_breed(target.unit)
                local wp=player and _weapon_aim_profile(player)
                local _,_,speed=shared._enemy_settings()
                priority,why,tier,tti,offense_rank=mod._aim_priority_for_unit102(target.unit,name,tags,dist,
                    player,target.safe_burster97==true,err,speed,_now(),
                    {camera=cam_pos,forward=cam_fwd,fov=_enemy_fov_deg_for_target(target)*RAD,weapon=wp,allies={}})
            end
            target.priority102,target.priority_reason102=priority,why
            target.threat_tier146,target.threat_tti146,target.offense_rank14613=tier or 0,tti,offense_rank
            if rear_verified then
                target.score=rear_verified.score
            else
                target.score=mod._aim_priority102.adjust(target.score,priority,_enemy_fov_deg_for_target(target))
            end
        else
            target.priority102,target.priority_reason102=nil,nil
            target.threat_tier146,target.threat_tti146,target.offense_rank14613=0,nil,nil
        end
        return target
    end

    function _manual_override(self, desired_yaw_delta, desired_pitch_delta, t, dt, continuous_turn103)
        local o = self and self._orientation
        if not o then return false end
        if mod._last_final_yaw == nil or mod._last_final_pitch == nil then return false end

        local manual_yaw = _angle_delta(mod._last_final_yaw, o.yaw)
        local manual_pitch = _angle_delta(mod._last_final_pitch, o.pitch)
        local manual_mag = math.sqrt(manual_yaw * manual_yaw + manual_pitch * manual_pitch)
        if manual_mag <= 0.00001 then return false end

        -- A hard manual movement represents angular speed, not a fixed
        -- per-frame step. At high FPS yield at the equivalent 60Hz threshold;
        -- never raise the preexisting threshold at lower FPS.
        local scale=type(dt)=='number' and dt==dt and dt>0 and math.min(1,math.max(.25,dt*60)) or 1
        local hard_manual = manual_mag >= CFG.RECENT_MANUAL_HARD_DEG * RAD * scale
        local desired_mag = math.sqrt(desired_yaw_delta * desired_yaw_delta + desired_pitch_delta * desired_pitch_delta)
        if desired_mag <= 0.00001 and not hard_manual and not continuous_turn103 then return false end

        local dot = manual_yaw * desired_yaw_delta + manual_pitch * desired_pitch_delta
        local threshold = math.max(0.01, tonumber(_safe_setting("user_override_threshold", 0.15)) or 0.15) * RAD
        local opposite = dot < 0 and manual_mag >= threshold
        if opposite or hard_manual or continuous_turn103 then
            mod._release_until = t + (tonumber(_safe_setting("user_release_ms", 180)) or 180) / 1000
            if mod._aim_manual_paused103 then return true end
            if mod._growth15 then mod._growth15:release("manual-override") end
            mod._target = nil
            mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
            mod._target_sticky_until = 0
            mod._stats.user_release = mod._stats.user_release + 1
            _debug("manual release mag=%.3fdeg opposite=%s", manual_mag * DEG, tostring(opposite))
            return true
        end
        return false
    end

    function _manual_head_input(self, target, cam_pos, cam_fwd, center_dy, center_dp)
        if target.objective or target.point_group ~= "center" then return false end
        local o = self and self._orientation
        if not o or mod._last_final_yaw == nil or mod._last_final_pitch == nil then return false end
        local my = _angle_delta(mod._last_final_yaw, o.yaw)
        local mp = _angle_delta(mod._last_final_pitch, o.pitch)
        if my * my + mp * mp <= 1e-10 or my * center_dy + mp * center_dp >= 0 then return false end
        local head = _node_pos(target.unit, "j_head")
        if not head then return false end
        local toward = head - cam_pos
        local fov = _enemy_fov_deg_for_target(target) * RAD
        if _angle(cam_fwd, toward) > fov then return false end
        local hy, hp = _dir_to_yaw_pitch(toward)
        local ay, ap = _dir_to_yaw_pitch(cam_fwd)
        if not hy or not ay then return false end
        if my * _angle_delta(ay, hy) + mp * _angle_delta(ap, hp) <= 0 then return false end
        local visible, _, _, zone = _ray_first_hit(cam_pos, head, target.unit)
        return visible and (zone == "head" or _natural_weakspot(_breed(target.unit), zone)) or false
    end

    function _sticky_gain(target, dt)
        local active = target and not target.objective and target.disabler == true
            and _physical_hold(_input_service()) and mod._target and mod._target.unit == target.unit
        if not active then
            mod._sticky_unit, mod._sticky_age = nil, 0
            return 1
        end
        if mod._sticky_unit ~= target.unit then
            mod._sticky_unit, mod._sticky_age = target.unit, 0
            return 1 -- no extra gain on the first acquired frame
        end
        mod._sticky_age = math.min(CFG.STICKY_RAMP_TIME, (mod._sticky_age or 0) + math.max(0, dt or 0))
        local bonus = math.clamp(tonumber(_safe_setting("disabler_sticky_bonus", 5)) or 5, 0, 20) / 100
        local gain = 1 + bonus * mod._sticky_age / CFG.STICKY_RAMP_TIME
        if gain > 1 then mod._stats.sticky_frames = mod._stats.sticky_frames + 1 end
        return gain
    end

    function _smooth_step(err, fov_deg, strength, gain, max_speed, dt, gain_error, stop_radius, model_mode)
        dt = math.clamp(tonumber(dt) or 0, 0, 0.050)
        local deadzone = CFG.AIM_DEADZONE_DEG * RAD
        local remaining = err - math.max(0, stop_radius or 0) - deadzone
        if remaining <= 0 or dt <= 0 or max_speed <= 0 then return 0 end
        local base
        if model_mode then
            -- Distance to the CHOSEN model hitbox is the convergence variable.
            -- FOV gates acquisition elsewhere; it must not make the guide stall
            -- at the edge. Smooth damping applies only on final arrival.
            local arrival = math.clamp(remaining / (0.75 * RAD), 0, 1)
            base = math.clamp(strength * gain, 0, 0.90) * (0.32 + 0.68 * arrival)
        else
            local proximity = math.clamp(1 - (gain_error or err) * DEG / math.max(0.1, fov_deg), 0, 1)
            base = math.clamp(strength * proximity * proximity * gain, 0, 1)
        end
        local alpha = 1 - (1 - base) ^ (dt * 60)
        return math.min(remaining * alpha, max_speed * RAD * dt, remaining)
    end

    -- An inner, projected torso AREA, deliberately smaller than the complete torso
    -- collider. Settling anywhere in it stops camera correction, not merely at a bone.
    function _center_region(target, dy, dp)
        local unit = target.unit
        local left, right = _node_pos(unit, "j_leftarm"), _node_pos(unit, "j_rightarm")
        local upper, hips = _node_pos(unit, "j_spine2"), _node_pos(unit, "j_hips")
        local width = left and right and math.clamp(Vector3.length(left - right) * 0.22, 0.08, 0.28) or 0.10
        local height = upper and hips and math.clamp(Vector3.length(upper - hips) * 0.35, 0.10, 0.30) or 0.14
        local distance = math.max(0.1, target.distance or 1)
        local rx, ry = math.atan2(width, distance), math.atan2(height, distance)
        local ratio = math.sqrt((dy / rx)^2 + (dp / ry)^2)
        return ratio
    end


end
