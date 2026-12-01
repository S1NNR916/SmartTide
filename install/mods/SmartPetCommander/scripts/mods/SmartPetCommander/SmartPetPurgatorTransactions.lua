-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 6019-6786
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _base_skill_auto_cancel = shared._base_skill_auto_cancel
    local _breed_name = shared._breed_name
    local _clear_skull_skill_preempt = shared._clear_skull_skill_preempt
    local _dbg = shared._dbg
    local _flame_auto_cancel = shared._flame_auto_cancel
    local _flame_fail_current = shared._flame_fail_current
    local _fmt = shared._fmt
    local _heal_auto_cancel = shared._heal_auto_cancel
    local _main_now = shared._main_now
    local _nav_reachable = shared._nav_reachable
    local _opt = shared._opt
    local _own_pause_body = shared._own_pause_body
    local _preempt_skull_attack_order = shared._preempt_skull_attack_order
    local _read_camera = shared._read_camera
    local _seen_geometry_blocked = shared._seen_geometry_blocked
    local _sight_position = shared._sight_position
    local _skull_enemy_seen = shared._skull_enemy_seen
    local _teammate_within = shared._teammate_within
    local _unaggroed = shared._unaggroed
    local _wielded_slot_body = shared._wielded_slot_body
    local mod = shared.mod
    local Purgator59 = assert(mod:io_dofile(
        "SmartPetCommander/scripts/mods/SmartPetCommander/SmartPurgatorPolicy"
    ), "SMARTPURGATOR59 policy not installed")
    function mod.smartdefense_preempt_skill(reason)
    	if mod._flame_auto_stage then
    		mod._skill_trace_end("flame", "CANCEL", "smartdefense-preempt", tostring(reason or "-"))
    		mod._flame_schedule_restore()
    		_flame_auto_cancel(0.25)
    		return true
    	end
    	if mod._heal_auto_stage then
    		mod._skill_trace_end("heal", "CANCEL", "smartdefense-preempt", tostring(reason or "-"))
    		_heal_auto_cancel(0.25)
    		return true
    	end
    	if mod._base_skill_auto_stage then
    		mod._skill_trace_end("base", "CANCEL", "smartdefense-preempt", tostring(reason or "-"))
    		_base_skill_auto_cancel(0.25)
    		return true
    	end
    	return false
    end

    -- Relative value of spending the Purgator charge on this enemy. The skill remains an
    -- AoE tool: ordinary trash only matters as cluster density, while disablers/ranged
    -- specials and bosses make a smaller pack worth burning immediately.
    function _flame_weight(name, tags)
    	if not tags then
    		return 0
    	end
        if tags.witch then return 260 end -- accepted only for native active state
    	if tags.monster or tags.captain or tags.cultist_captain then
    		return 120
    	end
    	if TRAPPERS[name] or HOUNDS[name] then
    		return 110
    	end
    	if FLAMERS[name] or BOMBERS[name] or SNIPERS[name] or BURSTERS[name] then
    		return 100
    	end
    	if PLASMA[name] or GUNNERS[name] or SHOTGUNNERS[name] or REAPERS[name] then
    		return 90
    	end
    	if tags.special then
    		return 80
    	end
    	if tags.elite then
    		return 65
    	end
    	return 10
    end

    function _flame_burster_safe(ctx, unit, pos, name)
    	if not BURSTERS[name] then
    		return true
    	end
    	local ppos = mod._unit_root_position(ctx.unit)
    	if ppos and Vector3.distance(ppos, pos) < _opt("flame_safe_burster_radius", CFG.FLAME_SAFE_BURSTER_RADIUS) then
    		return false
    	end
    	return not _teammate_within(pos, _opt("flame_safe_burster_radius", CFG.FLAME_SAFE_BURSTER_RADIUS))
    end

    -- V4.1.9 Smart Purgator mode. Darktide stores the live mode on the flame-skull game
    -- object and exposes only two vanilla values: circle (rotating/dispersed) and cone
    -- (focused). We read the replicated field only; switching is still performed later by
    -- synthesizing the normal Primary Action while the Blitz is being aimed.
    function mod._flame_current_type(skull)
    	if not skull or not ALIVE[skull] then return nil end
    	local gsm = Managers.state.game_session
    	local spawner = Managers.state.unit_spawner
    	if not gsm or not spawner then return nil end
    	local ok_gs, game_session = pcall(gsm.game_session, gsm)
    	if not ok_gs or not game_session then return nil end
    	local ok_id, game_object_id = pcall(spawner.game_object_id, spawner, skull)
    	if not ok_id or not game_object_id then return nil end
    	local ok_exists, exists = pcall(GameSession.game_object_exists, game_session, game_object_id)
    	if not ok_exists or not exists then return nil end
    	local ok_type, current = pcall(GameSession.game_object_field, game_session, game_object_id, "flamethrower_type")
    	if not ok_type then return nil end
    	local types = CompanionServoSkullSettings.FLAMETHROWER_TYPES
    	if types and current == types.circle then return "circle" end
    	if types and current == types.cone then return "cone" end
    	return nil
    end

    function mod._flame_mode_ready()
    	if not _opt("flame_smart_mode", true) then return true end
    	local desired = mod._flame_auto_mode
    	if not desired then return true end
    	local current = mod._flame_current_type(mod._flame_auto_skull)
    	-- V4.5 commit-only policy: unknown/wrong mode is NOT sufficient to take camera
    	-- ownership. The normal toggle retry may continue inside the original transaction
    	-- budget, but snap/release waits for the replicated mode to equal the selected mode.
    	return current ~= nil and current == desired
    end

    -- Pick one ground aim point for the Purgator skull. The old V4.1.x logic aimed at
    -- POSITION_LOOKUP[target] and then accepted ANY vanilla position-finder point within
    -- six metres. On stairs/gantries this can resolve to the floor below the enemy or to
    -- the foot of a wall. V4.1.5 instead resolves an actual visible static surface beside
    -- the target first, keeps clusters on the same vertical layer, and later requires the
    -- vanilla ground lock to agree with that exact surface before releasing the cast.
    -- Engine Vector3 values are frame-temporary. Any point kept on the mod table across
    -- think/input frames must be boxed, then unboxed into a fresh Vector3 before use.
    -- Keeping a raw Vector3 here eventually turns it into stale userdata and causes errors
    -- such as: bad argument #1 to __index (Vector3 or Vector4 expected, got userdata).
    function _flame_box_point(point)
    	if not point then
    		return nil
    	end
    	local ok, boxed = pcall(Vector3Box, point)
    	return ok and boxed or nil
    end

    function _flame_unbox_point(boxed)
    	if not boxed then
    		return nil
    	end
    	local ok, point = pcall(function()
    		return boxed:unbox()
    	end)
    	return ok and point or nil
    end

    function mod._flame_root_position(unit)
    	return mod._unit_root_position(unit)
    end

    function mod._flame_horizontal_distance(a, b)
    	local dx = a.x - b.x
    	local dy = a.y - b.y
    	return math.sqrt(dx * dx + dy * dy)
    end

    -- PRECOMMIT budget: selection/geometry stays read-only with the normal weapon out. Only
    -- a target that is already in legal range/geometry and can be aimed within the short
    -- budget is allowed to raise the Purgator. There is never an auto-walk phase.
    function mod._purgator_reload_active(unit)
    	if not unit or not HEALTH_ALIVE[unit] then return false end
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local action = ude and ude:read_component("weapon_action")
    	local action_name = tostring(action and action.current_action_name or "")
    	if action_name:find("reload", 1, true) then return true end
    	-- SmartDefense V4.4.16 already solved the stale reload_state problem: its guard follows
    	-- live action/intent and self-releases even when the weapon component remains `lift_weapon`.
    	-- Reuse that authoritative latch instead of re-introducing the stale-field bug here.
    	local sd = mod._smartdefense_mod and mod._smartdefense_mod() or nil
    	return sd and sd._v44_reload_guard_active == true or false
    end

    function mod._flame_commit_estimate(ctx, ground_point)
    	if not ctx or not ground_point then return math.huge end
    	local cam_pos, cam_fwd = _read_camera(ctx.player)
    	if not cam_pos or not cam_fwd then return math.huge end
    	local to = ground_point + Vector3(0, 0, CFG.FLAME_AIM_SURFACE_BIAS) - cam_pos
    	local len = Vector3.length(to)
    	if len < 0.05 then return CFG.FLAME_EQUIP_ESTIMATE + CFG.FLAME_POSITION_SETTLE_ESTIMATE end
    	local dir = to / len
    	local dot = math.clamp(Vector3.dot(cam_fwd, dir), -1, 1)
    	local angle = math.acos(dot)
    	-- V4.5.18: Purgator is an instant ground order once all geometry/resource guards are
    	-- green. Off-screen angle no longer disqualifies a candidate; the commit stage may take
    	-- temporary camera ownership and physical mouse input still cancels it immediately.
    	local _ = angle
    	return CFG.FLAME_EQUIP_ESTIMATE + CFG.FLAME_POSITION_SETTLE_ESTIMATE + CFG.FLAME_LOCK_TIME
    end

    function mod._flame_ground_probe_body(root)
    	local wm = Managers.world
    	if not wm or not wm:has_world("level_world") then
    		return nil
    	end
    	local world = wm:world("level_world")
    	local pw = world and World.physics_world(world)
    	if not pw then
    		return nil
    	end
    	local from = root + Vector3(0, 0, 1.50)
    	local hit, hit_pos = PhysicsWorld.raycast(
    		pw, from, Vector3(0, 0, -1), 5.0,
    		"closest", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight"
    	)
    	return hit and hit_pos or nil
    end

    function mod._flame_ground_probe(root)
    	local ok, pos = pcall(mod._flame_ground_probe_body, root)
    	return ok and pos or nil
    end

    function mod._flame_ground_visible(cam_pos, point)
    	if not cam_pos or not point then
    		return false
    	end
    	-- Aim a few centimetres above the surface so the endpoint itself is not classified
    	-- as a wall. A stair riser / solid wall hit before that endpoint still rejects it.
    	return _seen_geometry_blocked(cam_pos, point + Vector3(0, 0, 0.10)) == false
    end

    function mod._flame_ground_reaches_target(unit, point)
    	if not unit or not point then
    		return false
    	end
    	local body = _sight_position(unit) or mod._flame_root_position(unit)
    	if not body then
    		return false
    	end
    	-- This is the key under-stairs guard. A point on the floor below an enemy can look
    	-- perfectly valid to the vanilla ground finder, but the stair/gantry slab sits between
    	-- that point and the enemy. Requiring a clear static-geometry segment from the selected
    	-- surface to the enemy's body means the cast is accepted only on the enemy's real layer.
    	local start = point + Vector3(0, 0, 0.12)
    	return _seen_geometry_blocked(start, body) == false
    end

    function mod._flame_resolve_ground_point(ctx, unit, root)
    	root = root or mod._flame_root_position(unit)
    	if not root then
    		return nil
    	end
    	local cam_pos = select(1, _read_camera(ctx.player))
    	if not cam_pos then
    		return nil
    	end

    	local flat_to_cam = Vector3(cam_pos.x - root.x, cam_pos.y - root.y, 0)
    	local flat_len = Vector3.length(flat_to_cam)
    	local toward = flat_len > 0.05 and flat_to_cam / flat_len or Vector3(0, 1, 0)
    	local side = Vector3(-toward.y, toward.x, 0)
    	-- Directly under the unit first; then tiny same-level offsets. The offsets help when
    	-- the unit stands on a stair edge, but are intentionally small so the cast cannot
    	-- jump to a different floor or around a wall corner.
    	local offsets = {
    		Vector3(0, 0, 0),
    		toward * 0.35,
    		toward * 0.70,
    		side * 0.35,
    		side * -0.35,
    	}
    	local best, best_score
    	local max_d = CompanionServoSkullSettings.max_target_distance_range or 25
    	for i = 1, #offsets do
    		local probe_root = root + offsets[i]
    		local ground = mod._flame_ground_probe(probe_root)
    		if ground then
    			local dz = math.abs(ground.z - root.z)
    			local hd = mod._flame_horizontal_distance(ground, root)
    			if dz <= CFG.FLAME_TARGET_GROUND_Z_TOLERANCE and hd <= 1.25
    				and Vector3.distance(cam_pos, ground) <= max_d + 0.5
    				and _nav_reachable(ground)
    				and mod._flame_ground_visible(cam_pos, ground)
    				and mod._flame_ground_reaches_target(unit, ground) then
    				local score = dz * 3 + hd + (i - 1) * 0.05
    				if not best_score or score < best_score then
    					best, best_score = ground, score
    				end
    			end
    		end
    	end
    	return best
    end

    function mod._flame_mode_policy()
        local value = tostring(_opt("flame_mode_policy", "best") or "best")
        if value ~= "rotate" and value ~= "cone" then value = "best" end
        return value
    end

    function mod._flame_cluster_center(members)
        if not members or #members == 0 then return nil, 0 end
        local sx, sy, sz = 0, 0, 0
        for i = 1, #members do
            local p = members[i].pos
            sx, sy, sz = sx + p.x, sy + p.y, sz + p.z
        end
        local center = Vector3(sx / #members, sy / #members, sz / #members)
        local spread = 0
        for i = 1, #members do
            spread = math.max(spread, mod._flame_horizontal_distance(center, members[i].pos))
        end
        return center, spread
    end

    function mod._flame_center_unit(members, center)
        local best, best_d
        for i = 1, #(members or {}) do
            local d = mod._flame_horizontal_distance(members[i].pos, center)
            if not best_d or d < best_d then best, best_d = members[i].unit, d end
        end
        return best
    end

    function mod._flame_ground_members(point, members, radius)
        local covered = {}
        if not point or type(members) ~= "table" then return covered end
        for i = 1, #members do
            local m = members[i]
            if math.abs(m.pos.z - point.z) <= CFG.FLAME_CLUSTER_Z_TOLERANCE
                and mod._flame_horizontal_distance(m.pos, point) <= radius
                and mod._flame_ground_reaches_target(m.unit, point) then
                covered[#covered + 1] = m
            end
        end
        return covered
    end

    function mod._flame_ground_coverage(point, members, radius)
        return #mod._flame_ground_members(point, members, radius)
    end

    -- HOTFIX58: separate survival gateway. It is never an ordinary auto-Purgator
    -- toggle and cannot bypass the native position finder / action transaction.
    -- Threat history is accepted only when recently confirmed by the normal tracker.
    function mod._flame_emergency58_assess(t,ctx)
        local core=mod._smartdefense_mod()
        local E=core and core.smart_emergency58
        if type(E)~="table" or type(E.assess_pressure)~="function"
            or not _opt("flame_emergency58",true) then
            return {valid=false,rank=0,reason="disabled-or-missing-core"}
        end
        if mod._flame_emergency58_unit==ctx.unit
            and t-(mod._flame_emergency58_scan_t or -100)<.12 then
            return mod._flame_emergency58_state or {valid=false,rank=0}
        end
        mod._flame_emergency58_unit=ctx.unit
        mod._flame_emergency58_scan_t=t
        local summary=mod._threat_summary
        local fresh=summary and t-(mod._threat_last_scan_t or -100)>=0
            and t-(mod._threat_last_scan_t or -100)<=.85
        local em={valid=false,rank=0,reason="stale-threat-data"}
        if fresh and type(mod._auto_f_player_state)=="function" then
            local st=mod._auto_f_player_state(ctx)
            em=E.assess_pressure({health=st.health,toughness=st.toughness,
                close=summary.pressure_total,nearby=summary.offense_near,
                high=summary.pressure_danger,shooters=summary.targeted_ranged,
                recent_damage=st.recent_damage})
        end
        if (mod._flame_emergency58_state and mod._flame_emergency58_state.rank==2)
            ~= (em.rank==2) then
            mod._flame_scan_t=-100
            mod._flame_scan_point=nil
            mod._flame_scan_target=nil
        end
        mod._flame_emergency58_state=em
        return em
    end

    function mod._flame_emergency58_voltaic_ready(ctx)
        local ae=ScriptUnit.has_extension(ctx.unit,"ability_system")
        -- Missing or broken ability telemetry must not be interpreted as a
        -- safe opportunity to spend Purgator. Only a positively identified
        -- non-Voltaic loadout, or explicit native Voltaic cooldown, permits it.
        if not ae or type(ae.ability_name)~="function"
            or type(ae.can_use_ability)~="function" then return true end
        local ok_name,name=pcall(ae.ability_name,ae,"combat_ability")
        if not ok_name or type(name)~="string" then return true end
        if not string.find(name:lower(),"cryptic_discharge",1,true) then
            return false -- definitely not equipped with Voltaic
        end
        local ok_ready,ready=pcall(ae.can_use_ability,ae,"combat_ability")
        return not ok_ready or type(ready)~="boolean" or ready==true
    end

    function mod._flame_smart59_final_allowed()
        local ok, permitted = pcall(function()
            local ctx = _ctx()
            local ae = ctx and ScriptUnit.has_extension(ctx.unit,"ability_system")
            if not ae then return false end
            local charges = tonumber(ae:remaining_ability_charges("grenade_ability"))
            if not charges or charges < 1 then return false end
            local target = mod._flame_auto_target
            if not target or not HEALTH_ALIVE[target] then return false end
            local emergency = mod._flame_auto_emergency59 == true
            local pick = mod._flame_last_pick or {}
            local em, E
            if emergency then
                -- A transaction started as emergency is still emergency at RELEASE:
                -- don't waste a charge if the crisis resolved or Voltaic recovered.
                if pick.emergency58 ~= true or (tonumber(pick.coverage) or 0) < 2
                    or mod._flame_emergency58_voltaic_ready(ctx) then return false end
                em = mod._flame_emergency58_assess(_main_now(),ctx)
                if not em or em.valid ~= true or em.rank ~= 2 then return false end
                local core = mod._smartdefense_mod()
                E = core and core.smart_emergency58
            end
            if charges >= 2 then
                return mod._v45_flame_charge_allowed() == true
            end
            if not emergency or (tonumber(pick.coverage) or 0) < 4 then return false end
            return E and type(E.purgator_last_charge_allowed)=="function"
                and E.purgator_last_charge_allowed(em,charges,pick.coverage)==true
        end)
        if not ok or not permitted then
            mod._skill_stat_rate_bump("flame_smart59_final_veto", _main_now(), 0.5)
            return false
        end
        return true
    end

    function _flame_pick_candidate_body(ctx, charges)
    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not enemies or not ppos then
    		return nil, nil
    	end
    	local max_d = CompanionServoSkullSettings.max_target_distance_range or 25
    	local cam_pos = select(1, _read_camera(ctx.player))
    	if not cam_pos then return nil, nil end
    	local ignore_un = _opt("ignore_unaggroed", true)
    	local cluster_radius = _opt("flame_cluster_radius", CFG.FLAME_CLUSTER_RADIUS)
    	local min_critical_cluster = _opt("flame_min_critical_cluster", 2)
    	local min_elite_cluster = _opt("flame_min_elite_cluster", 3)
    	local min_trash_cluster = _opt("flame_min_trash_cluster", 5)
    	local near = {}
    	local protected = {}
    	local now = _main_now()
    	for i = 1, #enemies do
    		local e = enemies[i]
    		if HEALTH_ALIVE[e] then
    			local epos = mod._flame_root_position(e)
    			if epos then
    				local d = Vector3.distance(ppos, epos)
    				if d <= max_d + cluster_radius + 2 then
    					local ude = ScriptUnit.has_extension(e, "unit_data_system")
    					local breed = ude and ude:breed()
    					local tags = breed and breed.tags
    					local name = breed and breed.name
    					local daemonhost = tags and tags.witch and not _dh_awake(e)
    					local sleeping = ignore_un and _unaggroed(e) and not (tags and tags.witch and _dh_awake(e))
    					local unsafe_burster = BURSTERS[name] and not _flame_burster_safe(ctx, e, epos, name)
    					if daemonhost or sleeping or unsafe_burster then
    						protected[#protected + 1] = epos
    					else
    						local skip_until = mod._flame_skip[e]
    						local sight = _sight_position(e) or epos
    						-- V4.4.38: Seen Once remains useful for normal skull orders, but a Purgator
    						-- AoE pack is built only from enemies with CURRENT static-geometry LOS. Hidden
    						-- enemies behind a wall can no longer inflate a lone charger's cluster and
    						-- accidentally turn a single moving target into a focused cone cast.
    						local current_los = sight and _seen_geometry_blocked(cam_pos, sight) == false
    						if d <= max_d and _skull_enemy_seen(e) and current_los and not (skip_until and now < skip_until) then
    							local weight = _flame_weight(name, tags)
    							if weight > 0 then
                                    local hp = nil
                                local he = ScriptUnit.has_extension(e, "health_system")
                                if he and type(he.current_health_percent) == "function" then
                                    local ok_hp, value = pcall(he.current_health_percent, he)
                                    if ok_hp and type(value) == "number" and value == value then
                                        hp = math.max(0, math.min(1, value))
                                    end
                                end
                                near[#near + 1] = {unit=e, pos=epos, name=name, tags=tags,
                                    weight=weight, dist=d, hp=hp,
                                    boss=tags and (tags.monster or tags.captain or tags.cultist_captain or tags.witch) or false}
    							end
    						end
    					end
    				end
    			end
    		end
    	end
    	if #near == 0 then
    		return nil, nil
    	end

        -- HOTFIX58: a crisis may use Purgator defensively even when the ordinary
        -- full-auto Purgator option is OFF, if Voltaic is absent/unready. The same
        -- real LOS checks, sleeping-enemy exclusions, layer and terrain probes
        -- apply; there is no arbitrary blind cast at the player's feet.
        local emergency=mod._flame_emergency58_state
        if mod._flame_emergency58_active and emergency and emergency.rank==2 then
            local members,high_count={},0
            for i=1,#near do
                local n=near[i]
                if n.dist<=cluster_radius and math.abs(n.pos.z-ppos.z)<=CFG.FLAME_CLUSTER_Z_TOLERANCE then
                    members[#members+1]=n
                    if n.weight>=65 then high_count=high_count+1 end
                end
            end
            local minimum=high_count>=1 and 2 or 4
            if #members>=minimum then
                local protected_hit=false
                for j=1,#protected do
                    if math.abs(protected[j].z-ppos.z)<=CFG.FLAME_CLUSTER_Z_TOLERANCE
                        and mod._flame_horizontal_distance(ppos,protected[j])<=cluster_radius+2 then
                        protected_hit=true
                        break
                    end
                end
                if not protected_hit then
                    -- The target is a real visible enemy no farther than 3m.
                    -- The PLACE TO AIM is the visible, native-ground-probed
                    -- centre near the owner, not this enemy's hitbox.
                    table.sort(members,function(a,b) return a.dist<b.dist end)
                    local anchor=members[1]
                    if anchor.dist<=3.0 then
                        local ground=mod._flame_resolve_ground_point(ctx,anchor.unit,ppos)
                        if ground then
                            local coverage=mod._flame_ground_coverage(ground,members,cluster_radius)
                            if coverage>=minimum then
                                local commit=mod._flame_commit_estimate(ctx,ground)
                                if commit<=CFG.FLAME_COMMIT_BUDGET then
                                    mod._flame_last_pick={cluster=#members,high=high_count,
                                        spread=0,coverage=coverage,mode="circle",
                                        commit_estimate=commit,emergency58=true}
                                    return anchor.unit,ground,"circle",#members,high_count
                                end
                            end
                        end
                    end
                end
            end
        end
        -- While survival is critical, do not spend the skill on an unrelated
        -- offensive group just because the emergency position failed geometry.
        if emergency and emergency.valid and emergency.rank==2 then return nil,nil end
        -- Nonemergency full-auto remains governed by the player's toggle.
        if not _opt("flame_full_auto",true) then return nil,nil end

    	local worthy = {}
    	for i = 1, #near do
    		local c = near[i]
    		local protected_hit = false
    		for j = 1, #protected do
    			if Vector3.distance(c.pos, protected[j]) <= cluster_radius + 2 then
    				protected_hit = true
    				break
    			end
    		end
    		if not protected_hit then
    			local cluster, high_count, unsafe_burster = 0, 0, false
    			local members = {}
    			for j = 1, #near do
    				local n = near[j]
    				-- Do not merge enemies on a lower/upper floor into the same flame pack.
    				if math.abs(c.pos.z - n.pos.z) <= CFG.FLAME_CLUSTER_Z_TOLERANCE
    					and mod._flame_horizontal_distance(c.pos, n.pos) <= cluster_radius then
    					cluster = cluster + 1
    					members[#members + 1] = n
    					-- V4.5.2: every special/elite is a high-value Purgator member. The old >=90
    					-- threshold excluded ordinary elites and made valid two-elite packs repeatedly yield
    					-- to Auto-Doctrines. >=65 matches the lowest elite weight in _flame_weight().
    					if n.weight >= 65 then high_count = high_count + 1 end
    					if BURSTERS[n.name] and not _flame_burster_safe(ctx, n.unit, n.pos, n.name) then unsafe_burster = true end
    				end
    			end
    			if not unsafe_burster then
    				local tags = c.tags
    				local boss = tags and (tags.monster or tags.captain or tags.cultist_captain or tags.witch)
    				local critical = c.weight >= 100
    				local special_or_elite = tags and (tags.special or tags.elite)
    				-- V4.4.38: Purgator is an AoE pressure tool, never an automatic single-target
    				-- projectile. This hard floor also blocks a lone charging special from receiving
    				-- a focused cone that can simply miss as it crosses the reticle.
    				local worth = boss or (cluster >= CFG.FLAME_MIN_AUTO_CLUSTER and (
    					critical and cluster >= min_critical_cluster
    					or special_or_elite and cluster >= min_elite_cluster
    					or cluster >= min_trash_cluster))
                        local precheck = Purgator59.assess(members, charges,
                        {distance=c.dist, pressure=emergency and emergency.rank==1})
                    if worth and precheck.allow then
    					local center, spread = mod._flame_cluster_center(members)
    					local policy = mod._flame_mode_policy()
    					local flame_mode
    					if policy == "rotate" then
    						flame_mode = "circle"
    					elseif policy == "cone" then
    						flame_mode = "cone"
    					else
    						-- BEST: bias toward rotating coverage for a real pack/spread, but retain
    						-- focused cone for bosses and very compact priority groups.
    						local compact_priority = high_count >= 2 and cluster <= 3 and spread <= CFG.FLAME_COMPACT_CONE_SPREAD
    						-- Focused cone is now reserved for an actual boss or a compact pack with at
    						-- least TWO high-value enemies. Ordinary/critical packs use circle, which is
    						-- much less likely to whiff a moving charger and is better pressure relief.
    						flame_mode = (boss or compact_priority) and "cone" or "circle"
    					end
    					worthy[#worthy + 1] = {
    						unit = c.unit, pos = c.pos, center = center, members = members, spread = spread,
    						mode = flame_mode, cluster = cluster, high_count = high_count,
                            score = precheck.score + spread * 0.1 - c.dist * 0.1,
    					}
    				end
    			end
    		end
    	end
    	if #worthy == 0 then
    		return nil, nil
    	end
    	table.sort(worthy, function(a, b) return a.score > b.score end)
    	-- V4.5.18 practical-cluster selection. Candidate geometry remains strict, but instant
    	-- Purgator may now acquire the best legal pack at any camera angle; final camera ownership
    	-- is still bounded to the commit phase and yields immediately to physical mouse input.
    	-- Rotating mode aims at the verified pack center; cone stays anchored on its priority unit.
    	for i = 1, math.min(8, #worthy) do
    		local c = worthy[i]
    		local anchor_unit = c.unit
    		local root = c.pos
    		if c.mode == "circle" and c.center then
    			anchor_unit = mod._flame_center_unit(c.members, c.center) or c.unit
    			root = c.center
    		end
    		local ground = mod._flame_resolve_ground_point(ctx, anchor_unit, root)
            if ground then
            -- Evaluate ONLY enemies reached from the verified surface/height/LOS.
            local covered = mod._flame_ground_members(ground, c.members, cluster_radius)
            local coverage = #covered
            local impact = Purgator59.assess(covered, charges,
                {distance=c.dist, pressure=emergency and emergency.rank==1})
            if impact.allow and (c.mode ~= "circle"
                or coverage >= math.min(CFG.FLAME_CENTER_MIN_COVERAGE, c.cluster)) then
                local commit_estimate = mod._flame_commit_estimate(ctx, ground)
                if commit_estimate <= CFG.FLAME_COMMIT_BUDGET then
                    mod._flame_last_pick = {
                        cluster=c.cluster, high=c.high_count, spread=c.spread,
                        coverage=coverage, mode=c.mode, commit_estimate=commit_estimate,
                        policy_score59=impact.score, policy_reason59=impact.reason,
                        emergency58=false,
                    }
                    if i > 1 then
                        mod._skill_stat_rate_bump("flame_alt_in_angle", _main_now(), 0.25)
                    end
                    return anchor_unit, ground, c.mode, c.cluster, c.high_count
                end
                mod._skill_stat_rate_bump("flame_off_angle_skip", _main_now(), 0.25)
            else
                mod._skill_stat_rate_bump("flame_smart59_impact_veto", _main_now(), 1)
            end
        end
    	end
    	return nil, nil
    end

    function _flame_pick_candidate(t, ctx, charges)
    	if t - (mod._flame_scan_t or -100) < CFG.FLAME_SCAN_INTERVAL then
    		local u = mod._flame_scan_target
    		local point = _flame_unbox_point(mod._flame_scan_point)
    		if u and HEALTH_ALIVE[u] and _skull_enemy_seen(u) and point then
    			return u, point, mod._flame_scan_mode, mod._flame_scan_cluster, mod._flame_scan_high
    		end
    		return nil, nil, nil, nil, nil
    	end
    	mod._flame_scan_t = t
    mod._flame_last_pick = nil
    	local ok, target, point, mode, cluster, high_count = pcall(_flame_pick_candidate_body, ctx, charges)
    	local boxed_point = ok and point and _flame_box_point(point) or nil
    	mod._flame_scan_target = boxed_point and target or nil
    	mod._flame_scan_point = boxed_point
    	mod._flame_scan_mode = boxed_point and mode or nil
    	mod._flame_scan_cluster = boxed_point and cluster or nil
    	mod._flame_scan_high = boxed_point and high_count or nil
    	return mod._flame_scan_target, boxed_point and point or nil, mod._flame_scan_mode, mod._flame_scan_cluster, mod._flame_scan_high
    end

    function _flame_cast_aimable(ctx, target, ground_point, flame_mode)
    	if not target or not ground_point or not HEALTH_ALIVE[target] or not _skull_enemy_seen(target) then
    		return false
    	end
    	local ok_cam, cam_pos = pcall(_read_camera, ctx.player)
    	local tpos = mod._flame_root_position(target)
    	if not ok_cam or not cam_pos or not tpos then
    		return false
    	end
    	local anchor_tolerance = flame_mode == "circle" and CFG.FLAME_ROTATE_ANCHOR_TOLERANCE or CFG.FLAME_CONE_ANCHOR_TOLERANCE
    	if math.abs(tpos.z - ground_point.z) > CFG.FLAME_TARGET_GROUND_Z_TOLERANCE
    		or mod._flame_horizontal_distance(tpos, ground_point) > anchor_tolerance then
    		return false
    	end
    	if not mod._flame_ground_visible(cam_pos, ground_point)
    		or not mod._flame_ground_reaches_target(target, ground_point) then
    		return false
    	end
    	local len = Vector3.length(ground_point - cam_pos)
    	local max_d = CompanionServoSkullSettings.max_target_distance_range or 25
    	return len <= max_d + 0.5
    end

    -- FULL AUTO Purgator/flamethrower skull. This does not call the ability internals
    -- directly: it synthesizes the normal blitz press/hold/release, aims at the chosen pack,
    -- and waits for the game's own action_module_position_finder to report a valid ground
    -- point. Therefore charge consumption and server validation stay in the vanilla path.
    function _auto_flame_tick(t, ctx)
    	if mod._order_cancel or mod._order_faulted then return end
        local feature_enabled=_opt("flame_full_auto",true) or _opt("flame_emergency58",true)
    	if ctx.kind ~= KIND_SKULL or not feature_enabled then
    		if mod._flame_auto_stage then
    			mod._skill_trace_end("flame", "CANCEL", "context-or-feature-disabled")
    			_flame_schedule_restore()
    			_flame_auto_cancel(0)
    		elseif mod._flame_preaim_target then
    			_flame_auto_cancel(0)
    		end
    		return
    	end
    	-- Medicae always has precedence if a build/state somehow exposes both rules.
    	if mod._heal_auto_stage then
    		if mod._flame_auto_stage then
    			mod._skill_trace_end("flame", "CANCEL", "medicae-precedence")
    			_flame_schedule_restore()
    			_flame_auto_cancel(0.25)
    		elseif mod._flame_preaim_target then
    			_flame_auto_cancel(0)
    		end
    		return
    	end
    	local mt = _main_now()
        local em=mod._flame_emergency58_assess(mt,ctx)
        local crisis=em.valid==true and em.rank==2
        local voltaic_ready=crisis and mod._flame_emergency58_voltaic_ready(ctx)
        mod._flame_emergency58_active=crisis and not voltaic_ready
        -- In a critical crisis, a ready Voltaic owns the defense window.
        -- Avoid wasting Purgator on the regular offensive branch in parallel.
        -- Only the start of a new cast is suppressed; existing transactions
        -- keep their native cancellation/release path.
        if not mod._flame_auto_stage and crisis and voltaic_ready then
            mod._skill_stat_rate_bump("flame_smart59_voltaic_first", mt, 1)
            return
        end
        -- When no cast is in progress, avoid all geometry scans if neither
        -- ordinary full-auto nor a validated emergency authorizes it.
        if not mod._flame_auto_stage and not _opt("flame_full_auto",true)
            and not mod._flame_emergency58_active then return end
    	if mod._flame_auto_stage == "press" then
    		if mt > (mod._flame_commit_deadline or 0)
    			or mt - (mod._flame_auto_started_t or mt) > CFG.FLAME_AUTO_PRESS_TIMEOUT then
    			_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "press-or-commit-timeout")
    		end
    		return
    	elseif mod._flame_auto_stage == "hold" then
    		if mt > (mod._flame_commit_deadline or 0)
    			or mt > (mod._flame_auto_hold_until or 0) + 0.25 then
    			_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "hold-or-commit-timeout")
    		end
    		return
    	end
    	-- Do not start a new cast while a finite fail-restore transaction is pending.
    	if mod._flame_restore_pending or mt < (mod._flame_auto_next_t or 0) then
    		return
    	end
    	local ok_pause, own_needs_help = pcall(_own_pause_body, ctx.unit, KIND_SKULL)
    	if ok_pause and own_needs_help then
    		if mod._flame_preaim_target then
    			_flame_auto_cancel(0)
    		end
    		return
    	end
    	local ok_slot, wielded = pcall(_wielded_slot_body, ctx.unit)
    	if ok_slot and wielded == "slot_grenade_ability" then
    		if mod._flame_preaim_target then
    			_flame_auto_cancel(0)
    		end
    		return
    	end
    	-- Never interrupt a REAL ranged reload just to raise Purgator. Do not inspect raw
    	-- component.reload_state here: Arc Rifle can leave it at `lift_weapon` after reload
    	-- completion (confirmed by the v4.5.17 mission trace), which previously created
    	-- flame_reload_wait=1228. Use live action + SmartDefense's stale-safe reload guard.
    	if ok_slot and wielded == "slot_secondary" and mod._purgator_reload_active(ctx.unit) then
    		mod._skill_stat_rate_bump("flame_reload_wait", mt, 0.5)
    		return
    	end
    	-- Build-adaptive cache: no repeated talent-tree query on the flame scan hot path.
    	if mod._build_profile_unit ~= ctx.unit or not mod._build_purgator then
    		if mod._flame_preaim_target then
    			_flame_auto_cancel(0)
    		end
    		return
    	end
    	local spawner = ScriptUnit.has_extension(ctx.unit, "companion_spawner_system")
    	local skull = spawner and spawner:spawned_unit_lookup(special_rules.cryptic_servo_skull_flamethrower)
    	local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
    	if not skull or not ALIVE[skull] or not ae then
    		if mod._flame_preaim_target then
    			_flame_auto_cancel(0)
    		end
    		return
    	end
    	-- Shared Blitz reserve is persistent, not conditional on somebody already being down.
    	local ok_ch, charges = pcall(ae.remaining_ability_charges, ae, "grenade_ability")
        local normal_reserve=ok_ch and mod._v45_policy.skull_allowed(charges,false)
        -- Last skull charge may be contemplated only when actual emergency is
        -- confirmed; a second guard after native ground/coverage checks decides.
    	if not normal_reserve and not (ok_ch and mod._flame_emergency58_active
            and tonumber(charges) and charges>=1) then
    		mod._skill_stat_rate_bump("flame_reserve_last", mt, 1.0)
    		if mod._flame_preaim_target then _flame_auto_cancel(0) end
    		_clear_skull_skill_preempt("Purgator")
    		return
    	end
    	local target, ground_point, flame_mode, flame_cluster, flame_high = _flame_pick_candidate(t, ctx, charges)
    	if not target or not ground_point then
    		mod._skill_stat_rate_bump("flame_no_candidate", mt, 0.5)
    		mod._flame_preaim_target = nil
    		mod._flame_preaim_point = nil
    		_clear_skull_skill_preempt("Purgator")
    		return
    	end
        local pick=mod._flame_last_pick or {}
        local emergency_pick=pick.emergency58==true and mod._flame_emergency58_active
        if not normal_reserve then
            local core=mod._smartdefense_mod()
            local E=core and core.smart_emergency58
            if not emergency_pick or not E or not E.purgator_last_charge_allowed
                or not E.purgator_last_charge_allowed(em,charges,pick.coverage) then
                mod._skill_stat_rate_bump("flame_emergency58_save_last",mt,1.0)
                return
            end
        end
        if emergency_pick and mod._flame_emergency58_voltaic_ready(ctx) then
            mod._skill_stat_rate_bump("flame_emergency58_voltaic_priority",mt,1.0)
            return
        end
    	mod._skill_stat_candidate("flame", target, mt)
    	-- v4.7.10.9: Smart Pokuty must NEVER suppress a valuable ordinary
    	-- Purgator cast while waiting for a penance-sized horde of 80 enemies.
    	-- The combat scheduler retains full authority over this AoE action.

    	-- V4.4.36 Arc-Rifle/ACD coordination. Purgator no longer steals an ordinary
    	-- firing window just because it found the minimum legal pack first in the frame.
    	-- Manual ACD always wins. For an auto-owned ACD, a genuinely dense/mixed Purgator
    	-- opportunity asks ACD to stop cleanly, then casts on a later frame after the stance
    	-- is gone; ordinary packs simply wait.
    	local doctrine_active = mod._auto_doctrine_active(ctx)
    	local dense_purgator = (tonumber(flame_cluster) or 0) >= CFG.AUTO_DOCTRINE_PURGATOR_DENSE_CLUSTER
    		or (tonumber(flame_high) or 0) >= CFG.AUTO_DOCTRINE_PURGATOR_HIGH_COUNT
    		or ((tonumber(flame_high) or 0) >= 1 and (tonumber(flame_cluster) or 0) >= CFG.AUTO_DOCTRINE_PURGATOR_MIXED_CLUSTER)
    	if doctrine_active then
    		if not mod._auto_doctrine_owned then
    			mod._skill_stat_rate_bump("flame_doctrine_wait", mt, 0.5)
    			mod._flame_preaim_target = nil
    			mod._flame_preaim_point = nil
    			_clear_skull_skill_preempt("Purgator")
    			return
    		end
    		if dense_purgator then
    			mod._auto_doctrine_request_stop("purgator-dense-pack")
    		else
    			mod._skill_stat_rate_bump("flame_doctrine_wait", mt, 0.5)
    		end
    		mod._flame_preaim_target = nil
    		mod._flame_preaim_point = nil
    		_clear_skull_skill_preempt("Purgator")
    		return
    	end

    	-- Purgator runs before Auto-Doctrines in the per-frame order. If the Arc Rifle is
    	-- already aimed at a valuable elite/special/boss and Purgator only has an ordinary
    	-- legal pack, yield this frame so ACD can start instead. Dense/mixed packs retain
    	-- Purgator priority.
    	if not dense_purgator then
    		local combat_ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
    		local ok_name, ability_name = false, nil
            if combat_ae and type(combat_ae.ability_name) == "function" then
                ok_name, ability_name = pcall(combat_ae.ability_name, combat_ae, "combat_ability")
            end
    		if ok_name and tostring(ability_name):lower() == mod._AUTO_DOCTRINE_ABILITY then
    			local state = mod._auto_f_player_state(ctx)
    			local doctrine_reason = mod._auto_doctrine_aim_reason(ctx, state)
    			if doctrine_reason then
    				mod._skill_stat_rate_bump("flame_doctrine_yield", mt, 0.5)
    				mod._flame_preaim_target = nil
    				mod._flame_preaim_point = nil
    				_clear_skull_skill_preempt("Purgator")
    				return
    			end
    		end
    	end

    	-- Target selection may happen with the normal weapon out, but it is read-only. The
    	-- stored point is a verified visible surface on the SAME vertical layer as the pack.
    	if not _flame_cast_aimable(ctx, target, ground_point, flame_mode) then
    		mod._skill_stat_rate_bump("flame_not_aimable", mt, 0.5)
    		mod._flame_preaim_target = nil
    		mod._flame_preaim_point = nil
    		_clear_skull_skill_preempt("Purgator")
    		return
    	end
        local placement_ude = ScriptUnit.has_extension(ctx.unit,"unit_data_system")
        local placement_fp = placement_ude and placement_ude:read_component("first_person")
        if not placement_fp or not mod._order_aim_direction(placement_fp.position,ground_point) then
            mod._skill_stat_rate_bump("flame_not_aimable",mt,0.5)
            mod._flame_skip[target] = mt + CFG.FLAME_FAILED_TARGET_SKIP
            mod._flame_scan_t = -100
            _clear_skull_skill_preempt("Purgator")
            return
        end
    	local commit_estimate = mod._flame_commit_estimate(ctx, ground_point)
    	if commit_estimate > CFG.FLAME_COMMIT_BUDGET then
    		mod._skill_stat_rate_bump("flame_budget_reject", mt, 0.5)
    		-- No raise-and-walk / raise-and-wait behaviour. Keep scanning with the weapon out.
    		mod._flame_preaim_target = nil
    		mod._flame_preaim_point = nil
    		_clear_skull_skill_preempt("Purgator")
    		return
    	end
    	if not mod._sd_can_start_skill("flame", commit_estimate) then
    		mod._skill_stat_rate_bump("flame_sd_reject", mt, 0.5)
    		-- Threat owns the immediate window. The target remains eligible on the next scan,
    		-- so Purgator fires automatically as soon as SmartDefense reports enough safety.
    		mod._flame_preaim_target = nil
    		mod._flame_preaim_point = nil
    		_clear_skull_skill_preempt("Purgator")
    		return
    	end
    	mod._flame_preaim_target = nil
    	mod._flame_preaim_point = nil

    	-- Vanilla Purgator accepts the order only in `following`. Preempt only AFTER the
    	-- current LOS/range gate passed, so a target behind a wall never stows the weapon.
    	local st = mod._skull_state
    	if st and st ~= STATES.following then
    		mod._skill_stat_rate_bump("flame_skull_busy", mt, 0.5)
    		if st == STATES.following_shooting or st == STATES.following_shooting_ability then
    			_preempt_skull_attack_order(t, ctx, "Purgator")
    		end
    		return
    	end
    	-- With position_valid=true this is now the exact vanilla charge/alive/state gate.
    	local ok_valid, valid = pcall(CompanionServoSkullAbility.validate_target_func_flamethrower_ability, true, ae, skull)
    	if not ok_valid or not valid then
    		mod._skill_stat_rate_bump("flame_vanilla_reject", mt, 0.5)
    		return
    	end
    	local boxed_ground_point = _flame_box_point(ground_point)
    	if not boxed_ground_point then
    		return
    	end
    	mod._flame_capture_restore(ctx)
    	mod._flame_cast_id = (mod._flame_cast_id or 0) + 1
    	mod._flame_commit_deadline = mt + CFG.FLAME_COMMIT_BUDGET
    	mod._flame_input_lock = false
    	mod._flame_owned_yaw = nil
    	mod._flame_owned_pitch = nil
    	mod._flame_auto_target = target
    mod._flame_auto_emergency59 = emergency_pick
    	mod._flame_auto_point = boxed_ground_point
    	mod._flame_auto_mode = _opt("flame_smart_mode", true) and flame_mode or nil
    	mod._flame_auto_skull = skull
    	mod._flame_mode_toggle_sent_t = -100
    	mod._flame_mode_toggle_tries = 0
    	mod._flame_mode_wait_started_t = 0
    	mod._flame_equip_retry_t = -100
    	mod._flame_equip_retry_tries = 0
    	_clear_skull_skill_preempt("Purgator")
    	mod._flame_auto_stage = "press"
    	mod._flame_auto_started_t = mt
    	mod._sd_skill_committed("flame", commit_estimate)
    	mod._flame_auto_hold_until = 0
    	mod._flame_aligned_since = nil
    	mod._flame_clear_view_restore()
    	mod._launch_flame = nil
    	local pick = mod._flame_last_pick or {}
    	mod._skill_trace_start("flame", "verified-visible-candidate", target,
    		_fmt("breed=%s mode=%s cluster=%s coverage=%s spread=%.2f commit_est=%.3f budget=%.3f charges=%s skull_state=%s",
    			tostring(_breed_name(target) or "-"), tostring(mod._flame_auto_mode or "manual/current"),
    			tostring(pick.cluster or "-"), tostring(pick.coverage or "-"), tonumber(pick.spread) or 0,
    			tonumber(commit_estimate) or -1, CFG.FLAME_COMMIT_BUDGET, tostring(charges), tostring(mod._skull_state)))
        if not emergency_pick then
            mod:info("SMARTPURGATOR59 routine commit mode=%s cluster=%s coverage=%s impact=%s charges=%s reserve=1",
                tostring(flame_mode),tostring(pick.cluster),tostring(pick.coverage),
                tostring(pick.policy_score59),tostring(charges))
        end
        if emergency_pick then
            mod:info("SMARTEMERGENCY58 PURGATOR commit crisis=%s hp=%.2f toughness=%.2f close=%d coverage=%s charges=%s mode=%s",
                tostring(em.reason),em.health,em.toughness,em.close,
                tostring(pick.coverage),tostring(charges),tostring(flame_mode))
        end
     	_dbg(t, "full-auto flame: seen target has current LOS - raising Purgator (smart mode=%s)", tostring(mod._flame_auto_mode or "manual/current"))
    end

    function mod._flame_debug_profile_name(damage_profile)
    	if type(damage_profile) ~= "table" then return "" end
    	if not mod._flame_debug_profile_map then
    		local map = setmetatable({}, { __mode = "k" })
    		local ok, templates = pcall(require, "scripts/settings/damage/damage_profile_templates")
    		if ok and type(templates) == "table" then
    			for name, profile in pairs(templates) do
    				if type(profile) == "table" then map[profile] = tostring(name) end
    			end
    		end
    		mod._flame_debug_profile_map = map
    	end
    	return tostring(mod._flame_debug_profile_map[damage_profile] or "")
    end


end
