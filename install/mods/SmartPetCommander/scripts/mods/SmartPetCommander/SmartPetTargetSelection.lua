-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 1894-2868
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _breed_name = shared._breed_name
    local _dbg_slow = shared._dbg_slow
    local _dog_critical_threat = shared._dog_critical_threat
    local _env = shared._env
    local _ff_blocked = shared._ff_blocked
    local _game_excluded_breed = shared._game_excluded_breed
    local _opt = shared._opt
    local _player_camera_object = shared._player_camera_object
    local _seen_geometry_blocked = shared._seen_geometry_blocked
    local _sight_position = shared._sight_position
    local _skull_enemy_seen = shared._skull_enemy_seen
    local _skull_go_field = shared._skull_go_field
    local _smart_cap_state = shared._smart_cap_state
    local _smart_cap_tier = shared._smart_cap_tier
    local _smoke_blocked = shared._smoke_blocked
    local _wall_blocked = shared._wall_blocked
    local mod = shared.mod
    local _main_now = shared._main_now
    local _minion_running_action = shared._minion_running_action
    mod._pet_policy = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetTargetPolicy")
    local Choice17 = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLearningChoice")
    mod._pet_feedback_module = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetCompanionFeedback")
    mod._pet_feedback_module.install(mod, {
        now = shared._now, -- Preserve unavailable time; do not fabricate zero.
        context = shared._pet_targeting_context,
        companion_target_id = function(unit) return _skull_go_field(unit, "target_unit_id") end,
        -- Dog whistle intent is a native, independently observable blackboard state.
        -- It is NOT the same thing as the dog committing to a combat target.
        whistle_target = function(unit)
            local bb=BLACKBOARDS and BLACKBOARDS[unit]
            return bb and bb.whistle and bb.whistle.current_target or nil
        end,
        pin_owner = function(target)
            return shared._pin_owner and shared._pin_owner(target) or nil
        end,
        unit_id = function(unit) return Managers.state.unit_spawner:game_object_id(unit) end,
    })
    function mod._smart_noospheric_cost(companion_unit)
    	-- Darktide itself defines both values. Keeping a reference to the runtime table makes
    	-- this survive minor balance patches without baking 0.30 into the decision layer.
    	local cryptic = mod._SmartPet_TALENT_SETTINGS and mod._SmartPet_TALENT_SETTINGS.cryptic
    	local settings = cryptic and cryptic.servo_skull_shooting_tagging
    	local base_cost = math.clamp(tonumber(settings and settings.capacitance) or 0.30, 0, 1)
    	local minimum = math.clamp(tonumber(settings and settings.minimum_capacitance) or base_cost, 0, 1)
    	local duration_left = 0

    	-- Vanilla refresh cost is base_cost * (1 - remaining buff duration fraction).
    	-- If the buff API/name changes we deliberately fall back to a full-cost estimate,
    	-- which is conservative but never invents free Capacitance.
    	if companion_unit and ALIVE[companion_unit] then
    		local be = ScriptUnit.has_extension(companion_unit, "buff_system")
    		local buffs = CompanionServoSkullSettings.buffs
    		local buff_name = buffs and buffs.shooting_tagging_buff_name
    		if be and buff_name and be.buff_duration_progress then
    			local ok, value = pcall(be.buff_duration_progress, be, buff_name)
    			if ok then duration_left = math.clamp(tonumber(value) or 0, 0, 1) end
    		end
    	end

    	return base_cost * (1 - duration_left), minimum, base_cost, duration_left
    end

    function _smart_cap_gate(player_unit, companion_unit, target_name, target_dist, target_score, rescue_emergency)
    	local tier, requested_reserve = _smart_cap_tier(target_name, target_dist, target_score)
        -- Verified teammate rescue: waive only the soft reserve. Native minimum
        -- charge is checked below, so a low-charge skull does not fake readiness.
        if rescue_emergency then
            tier, requested_reserve = "rescue", 0
        end
    	if tier == "emergency" and mod:get("gate_override_disablers") then
    		return true, tier, nil, nil, nil, 0, true, nil, nil, nil
    	end

    	local charges, total, maxc, progress = _smart_cap_state(player_unit)
    	if charges == nil then
    		-- Fail open if the ability API changed; losing automation silently is worse than
    		-- reverting to the game's own charge validation.
    		return true, tier, nil, nil, nil, requested_reserve, false, nil, nil, nil
    	end

    	local cost, minimum, base_cost, duration_left = mod._smart_noospheric_cost(companion_unit)
    	local post_total = math.max(0, total - cost)

    	-- During ACD, ordinary Noospheric refreshes keep a little more Capacitance so they
    	-- do not collapse the firing window. The bonus is smaller for high-value targets and
    	-- never applies to the explicit emergency bypass above.
    	if not rescue_emergency and mod._auto_doctrine_active then
    		local ok_active, active = pcall(mod._auto_doctrine_active, { unit = player_unit })
    		if ok_active and active then
    			requested_reserve = requested_reserve + (tier == "high"
    				and CFG.SMART_CAP_DOCTRINE_HIGH_RESERVE_BONUS or CFG.SMART_CAP_DOCTRINE_NORMAL_RESERVE_BONUS)
    		end
    	end

    	-- A one-charge build cannot keep a whole post-spend charge after a non-zero command.
    	-- Preserve as much of the requested reserve as is physically possible instead of
    	-- disabling automation forever.
    	local possible_reserve = math.max(0, maxc - cost)
    	local reserve = math.min(requested_reserve, possible_reserve)

    	-- Vanilla validates a percentage minimum (currently 30%), not one full integer charge.
    	-- Ask the live ability extension when possible; total>=minimum is a safe fallback.
    	local enough = total + 0.0001 >= minimum
    	local ae = ScriptUnit.has_extension(player_unit, "ability_system")
    	if ae and ae.has_enough_ability_charge_percentage then
    		local ok_enough, live_enough = pcall(ae.has_enough_ability_charge_percentage, ae, "combat_ability", minimum)
    		if ok_enough then enough = live_enough == true end
    	end
    	if not enough then
    		return false, tier, total, post_total, maxc, reserve, false, cost, minimum, duration_left
    	end
    	return post_total + 0.0001 >= reserve, tier, total, post_total, maxc, reserve, false, cost, minimum, duration_left
    end

    -- Positions via Unit.world_position on purpose: this runs from the order-key keybind
    -- callback too, where POSITION_LOOKUP values arrive as raw userdata that Vector3
    -- arithmetic rejects (the pcall wrapper would silently disable the guard).
    function _teammate_within_body(epos, radius)
    	local local_player = Managers.player:local_player_safe(1)
    	for _, p in pairs(Managers.player:players()) do
    		if p ~= local_player then
    			local u = p.player_unit
    			if u and HEALTH_ALIVE[u] then
    				local up = Unit.world_position(u, 1)
    				if up and Vector3.distance(epos, up) < radius then
    					return true
    				end
    			end
    		end
    	end
    	return false
    end

    function _teammate_within(epos, radius)
    	local ok, res = pcall(_teammate_within_body, epos, radius)
    	return ok and res or false
    end

    function _unaggroed_body(unit)
    	local gs = Managers.state.game_session:game_session()
    	local goid = Managers.state.unit_spawner:game_object_id(unit)
    	if not gs or not goid or not GameSession.game_object_exists(gs, goid) then
    		return false
    	end
    	if GameSession.has_game_object_field and not GameSession.has_game_object_field(gs, goid, "target_unit_id") then
    		return false
    	end
    	return GameSession.game_object_field(gs, goid, "target_unit_id") == NetworkConstants.invalid_game_object_id
    end

    function _unaggroed(unit)
    	local ok, res = pcall(_unaggroed_body, unit)
    	return ok and res or false
    end

    function _aimed_unit_body(player_unit)
    	local ste = ScriptUnit.has_extension(player_unit, "smart_targeting_system")
    	local td = ste and ste:smart_tag_targeting_data()
    	return td and td.unit
    end

    function _aimed_unit(player_unit)
    	local ok, unit = pcall(_aimed_unit_body, player_unit)
    	return ok and unit or nil
    end

    function _is_enemy_body(player_unit, unit)
    	local side_sys = Managers.state.extension:system("side_system")
    	return side_sys and side_sys:is_enemy(player_unit, unit) or false
    end

    function _is_enemy(player_unit, unit)
    	local ok, res = pcall(_is_enemy_body, player_unit, unit)
    	return ok and res or false
    end

    -- Charge-gate override scan. Skull-only by construction: the charge gate exists only
    -- with the Improved Tagging talent (a Cryptic special rule), so the skull's own threat
    -- distance sliders are the right ones to read here even after the per-companion split.
    function _disabler_scan_body(ctx)
    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not enemies or not ppos then
    		return false
    	end
    	local d_trapper = mod:get("dist_trapper") or 15
    	local d_hound = mod:get("dist_hound") or 15
    	local ignore_un = mod:get("ignore_unaggroed")
    	for i = 1, #enemies do
    		local e = enemies[i]
    		if HEALTH_ALIVE[e] then
    			local name = _breed_name(e)
    			if name and (TRAPPERS[name] or HOUNDS[name]) then
    				local epos = mod._unit_root_position(e)
    				local d = epos and Vector3.distance(ppos, epos)
    				if d and d <= (TRAPPERS[name] and d_trapper or d_hound) then
    					if not ignore_un or not _unaggroed(e) then
    						return true
    					end
    				end
    			end
    		end
    	end
    	return false
    end

    function _disabler_in_range(t, ctx)
    	if t - mod._disabler_scan_t < 0.3 then
    		return mod._disabler_scan_hit
    	end
    	mod._disabler_scan_t = t
    	local ok, hit = pcall(_disabler_scan_body, ctx)
    	mod._disabler_scan_hit = ok and hit or false
    	return mod._disabler_scan_hit
    end

    -- The "witch" breed tag is what the game itself checks for daemonhosts (both the regular
    -- and the mutator one), so it stays right if a new variant is ever added.
    function _is_daemonhost_body(unit)
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local breed = ude and ude:breed()
    	local tags = breed and breed.tags
    	return tags and tags.witch or false
    end

    function _is_daemonhost(unit)
    	local ok, res = pcall(_is_daemonhost_body, unit)
    	return ok and res or false
    end

    -- Fail-CLOSED awake probe for daemonhosts. _unaggroed fails toward "has a target"
    -- (safe where it engages protection), which is exactly the WRONG direction for
    -- authorizing an attack: here every unreadable state counts as "asleep, hands off".
    -- IMPORTANT: the old _dh_awake_body() using only target_unit_id was removed.
    -- The engine can assign a target in native ALERTED state before actual combat.

    function _dh_awake(unit)
        local core=get_mod("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        return dh and dh.attackable(unit) == true or false
    end

    -- True while the mod refuses to point the companion at this daemonhost at all.
    mod._dh_awake = function(unit) return _dh_awake(unit) end

    function _dh_order_blocked(unit)
    	if not _is_daemonhost(unit) then
    		return false
    	end
    	-- A sleeping daemonhost is never a legal aim-switch target, whatever the settings.
    	if not _dh_awake(unit) then
    		return true
    	end
        -- Once the native game confirms real combat, every compatible pet may
        -- fight regardless of who provoked the Daemonhost or saved user sliders.
        return false
    end

    function _dh_scan_body(ctx)
    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not enemies or not ppos then
    		return false
    	end
    	-- A little hysteresis on the way out, so walking along the edge of the radius does
    	-- not flap the protection (and its chat notification) on and off.
    	local radius = (mod:get("dh_dist") or 25) + (mod._dh_latched and 3 or 0)
    	for i = 1, #enemies do
    		local e = enemies[i]
    		if HEALTH_ALIVE[e] and _is_daemonhost(e) then
    			local epos = mod._unit_root_position(e)
    			local d = epos and Vector3.distance(ppos, epos)
    			if d and d <= radius and not _dh_awake(e) then
    				return true
    			end
    		end
    	end
    	return false
    end

    function _dh_in_range(t, ctx)
    	if t - mod._dh_scan_t < 0.3 then
    		return mod._dh_scan_hit
    	end
    	mod._dh_scan_t = t
    	local ok, hit = pcall(_dh_scan_body, ctx)
    	mod._dh_scan_hit = ok and hit or false
    	return mod._dh_scan_hit
    end

    -- Only one mastiff may pin a given enemy: the pin is gated by a per-target "pounced"
    -- token, and the server aborts the approach outright when another dog holds it. The
    -- token table is private but the assign/free RPCs keep it filled on clients too, so
    -- this is replicated state - just unofficial, hence the pcall wrapper at the call site.
    function _pin_owner_body(unit)
    	local te = ScriptUnit.has_extension(unit, "token_system")
    	local owned = te and te._owned_tokens
    	return owned and owned.pounced or nil
    end

    function _pin_owner(unit)
    	if not unit or not ALIVE[unit] then
    		return nil
    	end
    	local ok, owner = pcall(_pin_owner_body, unit)
    	if not ok or not owner then
    		return nil
    	end
    	-- A token whose owner died mid-approach is stale: the server re-assigns it to the
    	-- next dog that asks, so treating it as "pinned by another mastiff" would block a
    	-- perfectly orderable target for as long as it lives.
    	if not HEALTH_ALIVE[owner] then
    		return nil
    	end
    	return owner
    end

    -- True while our mastiff is already ON this exact unit: pinning it (exclusive token)
    -- or biting at point-blank with it as its replicated perception target. In that state
    -- the game will not drop the target by itself, so re-ordering it is pure spam - every
    -- re-tag replays the marker and the whistle voice line for the whole lobby.
    function _dog_engaged_body(ctx, unit)
    	local dog = ctx.companion
    	if not dog or not ALIVE[dog] or not unit or not HEALTH_ALIVE[unit] then
    		return false
    	end
    	if _pin_owner(unit) == dog then
    		return true
    	end
    	local tid = _skull_go_field(dog, "target_unit_id")
    	if not tid or tid == NetworkConstants.invalid_game_object_id then
    		return false
    	end
    	if Managers.state.unit_spawner:unit(tid) ~= unit then
    		return false
    	end
    	local dpos = mod._unit_root_position(dog)
    	local tpos = mod._unit_root_position(unit)
    	if not dpos or not tpos then
    		return false
    	end
    	return Vector3.distance(dpos, tpos) < 4
    end

    function _dog_engaged(ctx, unit)
    	local ok, res = pcall(_dog_engaged_body, ctx, unit)
    	return ok and res or false
    end

    -- V3.9.3 shared Smart Doomed Target probe. Both companions consume this exact cached
    -- state, so we do not duplicate health/buff scans. Only the already-selected target is
    -- inspected. This is intentionally an estimate, not a damage simulator: strong evidence
    -- means low HP plus enough bleed, a mixed DoT, multiple independent DoT families, or a
    -- very-low-HP target with a known damaging DoT. Shock/electrocute is NOT included because
    -- it can be primarily control rather than reliable lethal damage.
    function mod._smart_doomed_state_body(unit)
    	if not unit or not HEALTH_ALIVE[unit] then
    		return false, 100, 0, false, false, false
    	end

    	-- Never shortcut monsters/captains: a small percentage can still be a large absolute
    	-- health pool, and the mastiff's boss latch is valuable for Detonation positioning.
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local api=core and core.smart_api
        local shared=api and api.forecast_native and (not core.is_enabled or core:is_enabled())
        local breed
        if shared then breed=api:forecast_native(unit,'unit_data_system','breed')
        else local ude=ScriptUnit.has_extension(unit,'unit_data_system');breed=ude and ude:breed() end
        local tags=breed and breed.tags
        if not tags or tags.monster or tags.captain or tags.cultist_captain then
            return false,100,0,false,false,false
        end
        local hp
        if shared then hp=api:forecast_native(unit,'health_system','current_health_percent')
        else local he=ScriptUnit.has_extension(unit,'health_system');hp=he and he.current_health_percent and he:current_health_percent() end
        if type(hp)~='number' or hp~=hp or hp<0 or hp>1 then
    		return false, 100, 0, false, false, false
    	end
    	hp = math.clamp(hp * 100, 0, 100)

    	local bleed = 0
    	local fire = false
    	local warp = false
    	local toxin = false
    	local be = ScriptUnit.has_extension(unit, "buff_system")
    	local buffs = be and be._buffs
    	if buffs then
    		for i = 1, #buffs do
    			local b = buffs[i]
    			local tpl = b and b._template
    			local name = tpl and tpl.name
    			if name then
    				if string.find(name, "bleed", 1, true) then
    					local bctx = b._template_context
    					bleed = bleed + (bctx and bctx.stack_count or 1)
    				elseif mod._SMART_DOOMED_FIRE_BUFFS[name] then
    					fire = true
    				elseif mod._SMART_DOOMED_WARP_BUFFS[name] then
    					warp = true
    				elseif mod._SMART_DOOMED_TOXIN_BUFFS[name] then
    					toxin = true
    				end
    			end
    		end
    	end

    	return true, hp, bleed, fire, warp, toxin
    end

    function mod._smart_doomed_state(t, unit)
    	if mod._doomed_unit == unit and t - (mod._doomed_scan_t or -100) < mod._SMART_DOOMED_CACHE_TIME then
    		return mod._doomed_valid, mod._doomed_hp, mod._doomed_bleed,
    			mod._doomed_fire, mod._doomed_warp, mod._doomed_toxin
    	end

    	mod._doomed_unit = unit
    	mod._doomed_scan_t = t
    	local ok, valid, hp, bleed, fire, warp, toxin = pcall(mod._smart_doomed_state_body, unit)
    	if not ok then
    		valid, hp, bleed, fire, warp, toxin = false, 100, 0, false, false, false
    	end
    	mod._doomed_valid = valid and true or false
    	mod._doomed_hp = hp or 100
    	mod._doomed_bleed = bleed or 0
    	mod._doomed_fire = fire and true or false
    	mod._doomed_warp = warp and true or false
    	mod._doomed_toxin = toxin and true or false

    	return mod._doomed_valid, mod._doomed_hp, mod._doomed_bleed,
    		mod._doomed_fire, mod._doomed_warp, mod._doomed_toxin
    end

    function mod._smart_doomed_target(t, unit, hp_limit, bleed_min)
    	local valid, hp, bleed, fire, warp, toxin = mod._smart_doomed_state(t, unit)
    	if not valid then
    		return false, "invalid", hp, bleed
    	end

    	hp_limit = hp_limit or mod._SMART_DOOMED_SKULL_HP
    	bleed_min = bleed_min or mod._SMART_DOOMED_SKULL_BLEED_STACKS
    	if hp > hp_limit then
    		return false, "hp", hp, bleed
    	end

    	if bleed >= bleed_min then
    		return true, "bleed", hp, bleed
    	end

    	local other_dot_families = (fire and 1 or 0) + (warp and 1 or 0) + (toxin and 1 or 0)
    	if other_dot_families >= 2 then
    		return true, "multi-dot", hp, bleed
    	end
    	if bleed > 0 and other_dot_families >= 1 then
    		return true, "mixed-dot", hp, bleed
    	end
    	if other_dot_families >= 1 and hp <= math.min(hp_limit, mod._SMART_DOOMED_STRONG_DOT_HP) then
    		return true, "low-hp-dot", hp, bleed
    	end

    	return false, "not-doomed", hp, bleed
    end

    -- The same navmesh probe the dog's own approach runs before moving (ABOVE/BELOW/LATERAL
    -- = 1/2/0.3). The server never refuses an order at an off-mesh target - the dog just
    -- parks at the nearest reachable point until the 25 s order tag expires - so the client
    -- has to do this check itself. Fails open: no nav world (hub, load) means "reachable".
    function _nav_reachable_body(epos)
    	local nmm = Managers.state.nav_mesh
    	if not nmm then
    		return true
    	end
    	local nav_world = nmm:nav_world()
    	if not nav_world then
    		return true
    	end
    	local tl = nmm.client_traverse_logic and nmm:client_traverse_logic() or nil
    	return NavQueries.position_on_mesh_with_outside_position(nav_world, tl, epos, 1, 2, 0.3) and true or false
    end

    function _nav_reachable(epos)
    	local ok, res = pcall(_nav_reachable_body, epos)
    	if not ok then
    		return true
    	end
    	return res
    end

    -- Replica-backed rescue priorities are implemented in a separate, common policy.
    -- A pouncing Hound (tier 3) wins absolutely. A close and visible attacker of a
    -- knocked-down ally (tier 2) comes next. All other holders have tier 1.
    RESCUE_CHECKS = {
        PlayerUnitStatus.is_pounced,
        PlayerUnitStatus.is_mutant_charged,
        PlayerUnitStatus.is_netted,
        PlayerUnitStatus.is_grabbed,
        PlayerUnitStatus.is_consumed,
    }
    mod._pet_rescue_module = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetRescuePriorities")
    mod._pet_rescue_module.install(mod, {
        dog_kind = KIND_DOG, opt = _opt, envelope = _env,
        rescue_checks = RESCUE_CHECKS, daemonhost = _is_daemonhost,
        breed_name = _breed_name, hounds = HOUNDS,
        minion_action = _minion_running_action, nav_reachable = _nav_reachable,
        sight_position = _sight_position, geometry_blocked = _seen_geometry_blocked,
        policy = mod._pet_policy,
    })
    function _rescue_units(t, ctx)
        return mod._pet_rescue_units(t, ctx)
    end

    -- Execution Order support. The keystone marks its kill targets by pushing the
    -- "adamant_mark_target" outline onto the enemy, and the outline system replicates
    -- that to the owning client - OutlineSystem.has_outline is the official query. All
    -- currently marked enemies are collected here; the dog's threat table then gives
    -- them their own priority (killing marks procs the whole keystone package, and the
    -- companion pounce on a mark has its own bonus on top).
    EXEC_SET = {}

    function _exec_scan_body(ctx)
    	local osys = Managers.state.extension:system("outline_system")
    	if not osys or not osys.has_outline then
    		return 0
    	end
    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	if not enemies then
    		return 0
    	end
    	local n = 0
    	for i = 1, #enemies do
    		local e = enemies[i]
    		-- The outline-extension guard is load-bearing: OutlineSystem.has_outline
    		-- hard-indexes the extension, and spineless breeds (nurgle flies, the sand
    		-- vortex) sit on the enemy side without one - a single such unit would error
    		-- the whole scan and silently blind the feature for as long as it lives.
    		if HEALTH_ALIVE[e] and ScriptUnit.has_extension(e, "outline_system")
    			and osys:has_outline(e, "adamant_mark_target") then
    			EXEC_SET[e] = true
    			n = n + 1
    		end
    	end
    	return n
    end

    -- The scan only runs while the local player actually carries the keystone buff: that
    -- keeps it free for non-keystone builds and drops the mark set the moment the buff
    -- owner no longer exists (marks left outlined by a dead instance stop proccing).
    function _exec_has_keystone_body(unit)
    	local be = ScriptUnit.has_extension(unit, "buff_system")
    	return be and be:has_buff_using_buff_template("adamant_execution_order") or false
    end

    function _exec_refresh(t, ctx)
    	if ctx.kind ~= KIND_DOG or not _opt("dog_exec_enabled", true)
    		or (mod:get("dog_prio_exec") or 90) <= 0 then
    		mod._exec_n = 0
    		return
    	end
    	if t - mod._exec_scan_t >= 0.4 then
    		mod._exec_scan_t = t
    		for u in pairs(EXEC_SET) do
    			EXEC_SET[u] = nil
    		end
    		local ok_ks, has_ks = pcall(_exec_has_keystone_body, ctx.unit)
    		if not ok_ks or not has_ks then
    			mod._exec_n = 0
    			return
    		end
    		local ok, n = pcall(_exec_scan_body, ctx)
    		mod._exec_n = ok and n or 0
    		if not ok then
    			_dbg_slow(t, "Execution Order scan ERRORED (%s)", tostring(n))
    		end
    	end
    end

    function _exec_marked(unit)
    	return mod._exec_n > 0 and unit and EXEC_SET[unit] or false
    end

    -- The servo-skull's threat table. Fully separate from the mastiff's: the skull is a
    -- gun, so its ranking only cares about how dangerous the enemy is to the player.
    _score_skull = mod._smartpet_skull.score_factory(mod, {
            teammate_within = _teammate_within, opt = _opt,
            BURSTERS = BURSTERS,
            HOUNDS = HOUNDS,
            TRAPPERS = TRAPPERS,
            MUTANTS = MUTANTS,
            SNIPERS = SNIPERS,
            BOMBERS = BOMBERS,
            FLAMERS = FLAMERS,
            SHOTGUNNERS = SHOTGUNNERS,
            REAPERS = REAPERS,
            PLASMA = PLASMA,
            GUNNERS = GUNNERS,
            HOUNDMASTERS = HOUNDMASTERS,
        })

    -- The mastiff's own threat table. Its ranking also cares about what the dog can DO to
    -- the enemy: everything it can pin (human-sized shooters and specials) ranks like the
    -- skull's table, while kick-only breeds (hounds, mutants, ogryn-sized elites, the
    -- houndmaster) sit at 0 by default - one kick, leap away, 1.5 s cooldown, start over.
    _score_dog = mod._smartpet_hound.score_factory(mod, {
            teammate_within = _teammate_within, opt = _opt,
            BURSTERS = BURSTERS,
            HOUNDS = HOUNDS,
            TRAPPERS = TRAPPERS,
            MUTANTS = MUTANTS,
            SNIPERS = SNIPERS,
            BOMBERS = BOMBERS,
            FLAMERS = FLAMERS,
            SHOTGUNNERS = SHOTGUNNERS,
            REAPERS = REAPERS,
            PLASMA = PLASMA,
            GUNNERS = GUNNERS,
            HOUNDMASTERS = HOUNDMASTERS,
        })

    function _score(is_dog, rescue, name, tags, d, epos, unit)
    	-- An enemy actively holding a teammate outranks its own breed rules: this is the
    	-- one moment a hound or mutant IS worth the mastiff's time - knock it off, kill it,
    	-- go back to eating rangers. Checked BEFORE the daemonhost branch on purpose: a
    	-- daemonhost only enters the rescue set at all when the awakened opt-in is on (see
    	-- _rescue_scan_body), and a holder is awake by definition - scoring it here keeps
    	-- the rescue priority paired with the rescue gate exemptions.
    	if rescue and unit and rescue[unit] then
    		if is_dog then return mod:get("dog_prio_rescue") or 100 end
    		return 100
    	end
    	if tags.witch then
    		-- The awake probe fails CLOSED: any unreadable state counts as sleeping, and a
    		-- sleeping daemonhost is never ordered on whatever the settings say (the game
    		-- refuses those orders outright anyway).
    		local awake = unit and _dh_awake(unit) or false
        if not awake then return 0 end
        -- Tier 1 of OFFENSE, not a soft 92-point competitor. Rescue is sorted
        -- separately by rescue_tier and always outranks this score.
        return 350
    	end
    	-- Execution Order mark: killing it procs the whole keystone package, so it gets
    	-- its own priority ahead of the breed tables (rescue and the daemonhost guard
    	-- above still outrank it). Bursters are excepted: the keystone can mark them
    	-- (they carry the special tag), but the burster safety logic in the breed table -
    	-- forbidden radius, never-switch, teammate protection - must keep the last word.
    	if is_dog and _exec_marked(unit) and not BURSTERS[name] then
    		return mod:get("dog_prio_exec") or 90
    	end
    	if is_dog then
    		return _score_dog(name, tags, d, epos)
    	end
    	return _score_skull(name, tags, d, epos)
    end

    function _sort_candidates(a, b)
        return mod._pet_policy.better(a, b)
    end
    function mod._skull_rear_threat97(ctx, unit)
        if not ctx or ctx.kind ~= KIND_SKULL or not ctx.companion
            or not unit or not HEALTH_ALIVE[unit] then return false end
        local tr=mod._threat_cache and mod._threat_cache[unit]
        if not tr or tr.target_me ~= true or tr.committed ~= true
            or (tonumber(tr.last_seen_t) or -100) < _main_now() - 0.30
            or tr.family == "burster" then return false end
        local owner=mod._unit_root_position(ctx.unit)
        local enemy=mod._unit_root_position(unit)
        local pet=mod._unit_root_position(ctx.companion)
        if not owner or not enemy or not pet
            or Vector3.distance(owner,enemy)>12 then return false end
        local hit=enemy+Vector3(0,0,1.3)
        return _seen_geometry_blocked(pet,hit)==false
            and not _wall_blocked(pet,hit,unit)
    end

    function _score_unit(ctx, unit, rescue)
        if not ctx or not unit or not HEALTH_ALIVE[unit] or _dh_order_blocked(unit) then
            return 0, nil, nil
        end
        local ppos=mod._unit_root_position(ctx.unit)
        local epos=mod._unit_root_position(unit)
        local ude=ScriptUnit.has_extension(unit,"unit_data_system")
        local breed=ude and ude:breed()
        local tags=breed and breed.tags
        if not ppos or not epos or not tags then return 0,nil,nil end
        local name=breed.name
        local env=_env(ctx)
        local d=Vector3.distance(ppos,epos)
        local active_host=tags.witch and _dh_awake(unit)
        local is_rescue=rescue and rescue[unit]
        if env.skip_game_excluded and _game_excluded_breed(breed)
            and not is_rescue and not active_host then return 0,d,name end
        if ctx.kind == KIND_SKULL and not _skull_enemy_seen(unit)
            and not is_rescue and not mod._skull_rear_threat97(ctx, unit) then
            return 0,d,name
        end
        if d > env.max_d and not is_rescue then return 0,d,name end
        if ctx.kind == KIND_DOG and env.leash_enabled and d > env.leash_d and not is_rescue
            and not _dog_critical_threat(ctx,unit,name) then return 0,d,name end
        if mod:get("ignore_unaggroed") and not is_rescue and not active_host
            and _unaggroed(unit) then return 0,d,name end
        local score=_score(ctx.kind==KIND_DOG,rescue,name,tags,d,epos,unit)
        if score>0 and mod._pet_score_adjust then
            local dogpos=ctx.kind==KIND_DOG and ctx.companion and ALIVE[ctx.companion]
                and Unit.world_position(ctx.companion,1) or nil
            score=mod._pet_score_adjust(ctx,unit,name,d,score,is_rescue,dogpos,epos)
        end
        return math.max(0,tonumber(score) or 0),d,name
    end


    function _read_camera(player)
    	local cm = Managers.state.camera
    	local vp = player.viewport_name
    	local p = cm:camera_position(vp)
    	local rot = cm:camera_rotation(vp)
    	if p and rot then
    		return p, Quaternion.forward(rot)
    	end
    	return nil
    end

    -- Last actually visible timestamp (not a lifetime bit). Refresh even for enemies
    -- already in memory, otherwise a single sighting persists across the whole mission.
    function _seen_enemy_tick(t, ctx)
    	if ctx.kind ~= KIND_SKULL or t - (mod._seen_scan_t or -100) < CFG.SEEN_SCAN_INTERVAL then
    		return
    	end
    	mod._seen_scan_t = t

    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	if not enemies or #enemies == 0 then
    		mod._seen_scan_cursor = 1
    		return
    	end

    	local ok_cam, cam_pos, cam_fwd = pcall(_read_camera, ctx.player)
    	local camera = _player_camera_object(ctx.player)
    	if not ok_cam or not cam_pos or not cam_fwd or not camera then
    		return
    	end

    	local n = #enemies
    	local idx = math.clamp(mod._seen_scan_cursor or 1, 1, n)
    	local seen_cone = mod:get("auto_cone_angle") or 360
    	local seen_cos = seen_cone < 360 and math.cos(math.rad(seen_cone * 0.5)) or nil
    	local visited, rays = 0, 0
    	while visited < n and rays < CFG.SEEN_RAYCAST_BUDGET do
    		local e = enemies[idx]
    		if e and HEALTH_ALIVE[e] then
    			local pos = _sight_position(e)
    			if pos then
    				local to_t = pos - cam_pos
    				local dist = Vector3.length(to_t)
    				local alignment = dist < 0.05 and 1 or Vector3.dot(cam_fwd, to_t / dist)
    				local in_seen_cone = not seen_cos or alignment >= seen_cos
    				if dist <= CFG.SEEN_MAX_DISTANCE and alignment > 0 and in_seen_cone then
    					local ok_frustum, inside = pcall(Camera.inside_frustum, camera, pos)
    					if ok_frustum and inside and inside > 0 then
    						rays = rays + 1
    						local blocked = _seen_geometry_blocked(cam_pos, pos)
    						if blocked == false then
    							mod._seen_enemies[e] = t
    						end
    					end
    				end
    			end
    		end
    		visited = visited + 1
    		idx = idx + 1
    		if idx > n then
    			idx = 1
    		end
    	end
    	mod._seen_scan_cursor = idx
    end


    function _pick_target_body(ctx, ignore_blocks, rescue, exclude_unit, stop19, rescue_only20)
        local selection_t28=_main_now()
    	local side_sys = Managers.state.extension:system("side_system")
    	if not side_sys then
    		return nil
    	end
    	local side = side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	if not enemies then
    		return nil
    	end
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not ppos then
    		return nil
    	end
    	local env = _env(ctx)
    	local is_dog = ctx.kind == KIND_DOG
    	local max_d = env.max_d
    	local hard_cap = max_d
    	if env.far_exempt then
    		hard_cap = math.max(90, max_d)
    	elseif is_dog then
    		hard_cap = math.max(max_d, env.sniper_d, env.bomber_d, rescue and env.rescue_d or 0)
    	end
    	-- V3.9.6: the skull's acquisition gate is Seen Once, not where the camera happens
    	-- to point NOW. Once an enemy was genuinely visible on screen, the ordinary skull
    	-- order may keep/select it from memory without turning the player. Mastiff cone
    	-- behaviour stays unchanged.
    	local cone_angle = is_dog and env.cone or 360
    	local cam_pos, cam_fwd, cos_half
    	if cone_angle < 360 or env.require_los then
    		local ok_cam, p, fwd = pcall(_read_camera, ctx.player)
    		if ok_cam and p and fwd then
    			cam_pos = p
    			cam_fwd = fwd
    		end
    		if cam_fwd and cone_angle < 360 then
    			cos_half = math.cos(math.rad(cone_angle * 0.5))
    		end
    	end
    	local dogpos = is_dog and ctx.companion and ALIVE[ctx.companion] and Unit.world_position(ctx.companion, 1) or nil
    	local ignore_un = mod:get("ignore_unaggroed")
    	local list = {}
    	for i = 1, #enemies do
            if stop19 and stop19() then return nil end
    		local e = enemies[i]
    		if (not rescue_only20 or (rescue and rescue[e]))
                and e ~= exclude_unit and HEALTH_ALIVE[e] and ScriptUnit.has_extension(e, "smart_tag_system")
    			and (is_dog or _skull_enemy_seen(e)
    				or (rescue and rescue[e] and mod._pet_policy.rescue_tier(rescue[e]) >= 2)
                or (not is_dog and mod._skull_rear_threat97(ctx,e))) then
    			local ude = ScriptUnit.has_extension(e, "unit_data_system")
    			local breed = ude and ude:breed()
    			local tags = breed and breed.tags
    			local epos = tags and mod._unit_root_position(e)
    			if epos and not (env.skip_game_excluded and _game_excluded_breed(breed)
                and not (rescue and rescue[e]) and not (tags.witch and _dh_awake(e))) then
    				local name = breed.name
    				local is_rescue = rescue and rescue[e] or false
    				local in_cone = true
    				-- Rescue targets ignore the view cone (an ally dragged away behind your
    				-- back still needs the dog), and so do bombers for the dog: their
    				-- grenades arrive from anywhere and hunting them is the mastiff's best job.
    				if cos_half and not is_rescue and not (is_dog and BOMBERS[name]) then
    					local to_t = (epos + Vector3(0, 0, 1.3)) - cam_pos
    					local len = Vector3.length(to_t)
    					in_cone = len < 0.05 or Vector3.dot(cam_fwd, to_t / len) >= cos_half
    				end
    				local d = Vector3.distance(ppos, epos)
    				local critical_leash_break = is_dog and env.leash_enabled and d > env.leash_d
    					and _dog_critical_threat(ctx, e, name) or false
    				local leash_ok = not is_dog or not env.leash_enabled or is_rescue or d <= env.leash_d
    					or critical_leash_break
    				if in_cone and leash_ok and d <= hard_cap then
    					local within = d <= max_d
    					if not within then
    						if env.far_exempt then
    							within = SNIPERS[name] or BOMBERS[name] or false
    						elseif is_dog then
    							within = SNIPERS[name] and d <= env.sniper_d
    								or BOMBERS[name] and d <= env.bomber_d
    								or is_rescue and d <= env.rescue_d
    								or false
    						end
    					end
    					if within then
    						local s = _score(is_dog, rescue, name, tags, d, epos, e)
                        local base_score17=s
                        if s > 0 and mod._pet_score_adjust then
                            s,base_score17 = mod._pet_score_adjust(ctx, e, name, d, s, is_rescue, dogpos, epos)
                            base_score17=base_score17 or s
                        end
    						if s > 0 and (is_rescue or not ignore_un or not _unaggroed(e)
                            or (tags.witch and _dh_awake(e)))
                            and not mod._pet_target_temporarily_skipped(e, rescue and rescue[e]) then
                            local emergency28=mod._pet_policy.owner_emergency(
                                mod._threat_cache and mod._threat_cache[e],selection_t28)
    							list[#list + 1] = {
    								unit = e,
    								score = s,
                                baseline_score17=base_score17,
    								dist = d,
    								name = name,
    								sort_d = dogpos and Vector3.distance(dogpos, epos) or d,
    								rescue = is_rescue,
                                rescue_info = rescue and rescue[e] or nil,
                                rescue_tier = rescue and mod._pet_policy.rescue_tier(rescue[e]) or 0,
                                owner_emergency91 = emergency28,
                                emergency_tier = emergency28,
    								critical_leash_break = critical_leash_break,
    								hunter = SNIPERS[name] or TRAPPERS[name] or BOMBERS[name] or false,
    								exec = is_dog and _exec_marked(e) or false,
    							}
    						end
    					end
    				end
    			end
    		end
    	end
    	if #list == 0 then
    		return nil
    	end
        if stop19 and stop19() then return nil end
    	table.sort(list, _sort_candidates)
        if stop19 and stop19() then return nil end
        local function return_choice17(cand)
            local ok,core=pcall(get_mod,"SmartCombatCore")
            local impact=ok and core and core._smart_learning_impact
            local now=_main_now()
            if not impact or now<(mod._impact_pet_next17 or -100) then return cand end
            mod._impact_pet_next17=now+1
            local function valid(c)
                if c==cand then return true end
                local p=mod._unit_root_position(c.unit)
                if not p then return false end
                if not env.check_blocks then
                    if not is_dog then return true end
                    if env.hold_pin then local owner=_pin_owner(c.unit);if owner and owner~=ctx.companion then return false end end
                    if env.check_nav and not _nav_reachable(p) then return false end
                    if env.require_los and cam_pos and not c.rescue and not c.exec
                        and not(c.hunter and env.los_hunt_exempt)
                        and _wall_blocked(cam_pos,p+Vector3(0,0,1.3),c.unit) then return false end
                    return true
                end
                local skull=ctx.companion
                local from=skull and ALIVE[skull] and Unit.world_position(skull,1)
                if not from then return false end
                p=p+Vector3(0,0,1.3)
                if not ignore_blocks and mod:get("auto_block_shield") and _ff_blocked(from,p) then return false end
                if not ignore_blocks and mod:get("auto_block_smoke") and _smoke_blocked(from,p,skull) then return false end
                return _seen_geometry_blocked(from,p)==false and not _wall_blocked(from,p,c.unit)
            end
            local api=core and core.smart_api
            if not api or not api.run_family_optional then return cand end
            local meta=api:run_family_optional('SmartPetCommander.AlternativeComparison',.003,function(stop)
                local compared,result=pcall(Choice17.compare,list,cand,_sort_candidates,function(c)
                    if stop() then return false end
                    return valid(c)
                end,stop)
                if compared and not stop() then return result end
            end)
            if meta then
                cand._impact17=meta
                impact.compare("SmartPetCommander",ctx.kind,meta.before,meta.after,
                    {applied=meta.applied,comparable_pool="sampled_same_native_eligibility"})
            else impact.note("SmartPetCommander","comparison_unavailable") end
            return cand
        end
    	-- The mastiff walks to whatever it is pointed at, so none of the shot-line checks
    	-- apply. It has its own gates instead, cheapest first, capped like the skull's:
    	-- a target pinned by another mastiff is a wasted order (the pounce token is
    	-- exclusive), a target off the navmesh parks the dog until the tag expires (the
    	-- server never refuses the order), and an out-of-sight ordinary enemy sends it
    	-- around three corners - specials worth hunting (sniper/trapper/bomber) and
    	-- rescue targets are exempt from the line-of-sight gate on purpose.
    	if not env.check_blocks then
    		if not is_dog then
    			return return_choice17(list[1])
    		end
    		local checked = 0
    		for i = 1, #list do
                if stop19 and stop19() then return nil end
    			local cand = list[i]
    			local tpos = mod._unit_root_position(cand.unit)
    			if tpos then
    				local blocked = false
    				if env.hold_pin then
    					local pin_owner = _pin_owner(cand.unit)
    					if pin_owner and pin_owner ~= ctx.companion then
    						blocked = true
    						if mod:get("debug_enabled") then
    							mod:info("[SmartPet] skip (pinned by another mastiff): " .. tostring(cand.name))
    						end
    					end
    				end
    				if not blocked and env.check_nav and not _nav_reachable(tpos) then
    					blocked = true
    					if mod:get("debug_enabled") then
    						mod:info("[SmartPet] skip (off navmesh): " .. tostring(cand.name))
    					end
    				end
    				if not blocked and env.require_los and cam_pos and not cand.rescue and not cand.exec
    					and not (cand.hunter and env.los_hunt_exempt)
    					and _wall_blocked(cam_pos, tpos + Vector3(0, 0, 1.3), cand.unit) then
    					blocked = true
    					if mod:get("debug_enabled") then
    						mod:info("[SmartPet] skip (no LOS): " .. tostring(cand.name))
    					end
    				end
    				if not blocked then
    					return return_choice17(cand)
    				end
    				checked = checked + 1
    				if checked >= 32 then
    					return nil
    				end
    			end
    		end
    		return nil
    	end
    	local skull = ctx.companion
    	local spos = skull and ALIVE[skull] and Unit.world_position(skull, 1)
    	local check_ff = not ignore_blocks and mod:get("auto_block_shield")
    	local check_smoke = not ignore_blocks and mod:get("auto_block_smoke")
    	if not spos then
    		return nil -- cannot validate native skull shot without the skull position
    	end
    	local checked = 0
    	for i = 1, #list do
                if stop19 and stop19() then return nil end
    		local cand = list[i]
    		local tpos = mod._unit_root_position(cand.unit)
    		if tpos then
    			tpos = tpos + Vector3(0, 0, 1.3)
    			local blocked = false
    			if check_ff and _ff_blocked(spos, tpos) then
    				blocked = true
    				if mod:get("debug_enabled") then
    					mod:info("[SmartPet] skip (force field): " .. tostring(cand.name))
    				end
    			end
    			if not blocked and check_smoke and _smoke_blocked(spos, tpos, skull) then
    				blocked = true
    				if mod:get("debug_enabled") then
    					mod:info("[SmartPet] skip (smoke): " .. tostring(cand.name))
    				end
    			end
    			if not blocked and (_seen_geometry_blocked(spos, tpos) ~= false
                or _wall_blocked(spos, tpos, cand.unit)) then
    				blocked = true
    				if mod:get("debug_enabled") then
    					mod:info("[SmartPet] skip (no LOS): " .. tostring(cand.name))
    				end
    			end
    			if not blocked then
    				return return_choice17(cand)
    			end
    			checked = checked + 1
    			if checked >= 32 then
    				return nil
    			end
    		end
    	end
    	return nil
    end


end
