-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 6787-7406
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _auto_base_skill_tick = shared._auto_base_skill_tick
    local _base_skill_auto_cancel = shared._base_skill_auto_cancel
    local _auto_flame_tick = shared._auto_flame_tick
    local _auto_heal_tick = shared._auto_heal_tick
    local _auto_tick = shared._auto_tick
    local _breed_name = shared._breed_name
    local _clear_outlines = shared._clear_outlines
    local _ctx = shared._ctx
    local _dbg_slow = shared._dbg_slow
    local _detonate_tick = shared._detonate_tick
    local _dh_in_range = shared._dh_in_range
    local _ff_blocked = shared._ff_blocked
    local _flame_auto_cancel = shared._flame_auto_cancel
    local _flame_fail_current = shared._flame_fail_current
    local _flame_unbox_point = shared._flame_unbox_point
    local _is_daemonhost = shared._is_daemonhost
    local _dh_awake = shared._dh_awake
    local _is_enemy = shared._is_enemy
    local _main_now = shared._main_now
    local _now = shared._now
    local _opt = shared._opt
    local _outline_tick = shared._outline_tick
    local _panic_active = shared._panic_active
    local _refresh_build_profile = shared._refresh_build_profile
    local _seen_enemy_tick = shared._seen_enemy_tick
    local _skull_go_field = shared._skull_go_field
    local _smoke_blocked = shared._smoke_blocked
    local _teammate_within = shared._teammate_within
    local _wielded_slot_body = shared._wielded_slot_body
    local mod = shared.mod
    local wield_inputs = require("scripts/settings/player_character/player_character_constants").wield_inputs
    -- HOTFIX138: Pet writes the same canonical native axes only when Core's
    -- SmartDefense owner is not active. No second competing dodge vector.
    mod._pet_dodge_axes138 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatDodgeAxes")
    function mod._flame_debug_attack_source(attacking_unit, unit)
    	if not attacking_unit then return nil end
    	if unit and attacking_unit == unit then return "player" end
    	if not unit or not ALIVE[unit] then return nil end
    	local spawner = ScriptUnit.has_extension(unit, "companion_spawner_system")
    	if not spawner or type(spawner.companion_units) ~= "function" then return nil end
    	local ok, units = pcall(spawner.companion_units, spawner)
    	if ok and type(units) == "table" then
    		for _, companion in pairs(units) do
    			if companion == attacking_unit then return "companion" end
    		end
    	end
    	return nil
    end

    function mod._flame_debug_begin()
    	if mod._flame_debug_cast then mod._flame_debug_finish("superseded") end
    	local mt = _main_now()
    	local pick = mod._flame_last_pick or {}
    	local point = _flame_unbox_point(mod._flame_auto_point)
    	mod._flame_debug_cast = {
    		id = tonumber(mod._flame_cast_id) or 0,
    		start_t = mt,
    		end_t = mt + 8.0,
    		mode = tostring(mod._flame_auto_mode or pick.mode or "unknown"),
    		predicted = tonumber(pick.coverage) or tonumber(pick.cluster) or 0,
    		cluster = tonumber(pick.cluster) or 0,
    		coverage = tonumber(pick.coverage) or 0,
    		spread = tonumber(pick.spread) or 0,
    		point = point,
    		unique = setmetatable({}, { __mode = "k" }),
    		unique_n = 0,
    		hits = 0,
    		damage = 0,
    		companion_hits = 0,
    		profile_hits = 0,
    		unknown_player_hits = 0,
    		profiles = {},
    	}
    	mod:info("PURGATOR DEBUG START cast=%d mode=%s predicted=%d cluster=%d coverage=%d spread=%.2f",
    		mod._flame_debug_cast.id, mod._flame_debug_cast.mode, mod._flame_debug_cast.predicted,
    		mod._flame_debug_cast.cluster, mod._flame_debug_cast.coverage, mod._flame_debug_cast.spread)
    end

    function mod._flame_debug_finish(reason)
    	local c = mod._flame_debug_cast
    	if not c then return end
    	local summary = mod._flame_debug_summary or { casts = 0, circle = 0, cone = 0, unique = 0, hits = 0, damage = 0, zero = 0 }
    	summary.casts = (summary.casts or 0) + 1
    	summary[c.mode] = (summary[c.mode] or 0) + 1
    	summary.unique = (summary.unique or 0) + (c.unique_n or 0)
    	summary.hits = (summary.hits or 0) + (c.hits or 0)
    	summary.damage = (summary.damage or 0) + (c.damage or 0)
        for _, key in ipairs({"excluded_lasgun_hits", "excluded_other_hits", "excluded_unknown_hits"}) do
            summary[key] = (summary[key] or 0) + (c[key] or 0)
        end
    	if (c.unique_n or 0) == 0 then summary.zero = (summary.zero or 0) + 1 end
    	mod._flame_debug_summary = summary
    	local profile_parts = {}
    	for name, n in pairs(c.profiles or {}) do profile_parts[#profile_parts + 1] = tostring(name) .. ":" .. tostring(n) end
    	table.sort(profile_parts)
    	mod:info("PURGATOR DEBUG END cast=%d mode=%s predicted=%d observed_flame_unique=%d hit_events=%d damage=%.1f companion_hits=%d profile_hits=%d unknown_player_hits=%d profiles=%s reason=%s excluded_lasgun=%d excluded_other=%d excluded_unknown=%d attribution=exact-flame-profile window=8s",
    		c.id or 0, tostring(c.mode), c.predicted or 0, c.unique_n or 0, c.hits or 0, c.damage or 0,
    		c.companion_hits or 0, c.profile_hits or 0, c.unknown_player_hits or 0,
    		#profile_parts > 0 and table.concat(profile_parts, ",") or "-", tostring(reason or "window-end"),
            c.excluded_lasgun_hits or 0, c.excluded_other_hits or 0, c.excluded_unknown_hits or 0)
    	mod._flame_debug_cast = nil
    end

    function mod._flame_debug_tick()
    	local c = mod._flame_debug_cast
    	if c and _main_now() >= (c.end_t or 0) then mod._flame_debug_finish("window-end") end
    end

    function mod._flame_debug_log_summary(reason)
    	if mod._flame_debug_cast then mod._flame_debug_finish("mission-end") end
    	local s = mod._flame_debug_summary or {}
    	mod:info("PURGATOR DEBUG SUMMARY [%s] casts=%d circle=%d cone=%d observed_unique_sum=%d hits=%d damage=%.1f no_observed_flame=%d excluded_lasgun=%d excluded_other=%d excluded_unknown=%d attribution=exact-flame-profile",
            tostring(reason or "mission"), s.casts or 0, s.circle or 0, s.cone or 0, s.unique or 0, s.hits or 0, s.damage or 0, s.zero or 0,
            s.excluded_lasgun_hits or 0, s.excluded_other_hits or 0, s.excluded_unknown_hits or 0)
    end

    function _think()
    	local t = _now()
    	if not t then
    		return
    	end
        _pet_targeting_context()
    	if t - mod._last_think_t < 0.1 then
    		return
    	end
    	mod._last_think_t = t
    	mod._n_think = (mod._n_think or 0) + 1
    	if mod._panic_until > 0 and _main_now() >= mod._panic_until then
    		mod._panic_until = 0
    		mod:info(mod:localize("smartpet_panic_off"))
    	end
    	-- Threat Engine is class-agnostic: Enemies Improved can consume it even when the
    	-- player is not currently on Cryptic/Adamant. Companion/Auto-F code still gates below.
    	local threat_player = Managers.player and Managers.player:local_player_safe(1)
    	local threat_unit = threat_player and threat_player.player_unit
    	if threat_unit and ALIVE[threat_unit] then
    		mod._threat_tick(t, { player = threat_player, unit = threat_unit }, false)
    	end
    	local ctx = _ctx()
        mod._skull_cast_tick(ctx)
    	if not ctx then
            if mod._det_stage then _detonate_tick(t,nil) end
    		mod._skull_state = nil
    		mod._companion_kind = nil
    		if mod._build_profile_unit ~= nil then
    			_refresh_build_profile(t, nil, true)
    		end
    		mod._dh_near = false
    		mod._dh_latched = false
    		if next(mod._outlined) then
    			_clear_outlines()
    		end
    		if mod:get("auto_enabled") then
    			_dbg_slow(t, "inactive: %s", mod._ctx_why or "unknown reason")
    		end
    		return
    	end
        if mod._pet_native_feedback_tick then mod._pet_native_feedback_tick(t, ctx) end
    	mod._companion_kind = ctx.kind
    	if ctx.kind == KIND_SKULL then
    		mod._skill_trace_orphan_tick(ctx)
    		_refresh_build_profile(t, ctx.unit, false)
    	elseif mod._build_profile_unit ~= nil then
    		_refresh_build_profile(t, nil, true)
    	end
    	if ctx.kind == KIND_SKULL and ctx.companion and ALIVE[ctx.companion] then
    		mod._skull_state = _skull_go_field(ctx.companion, "state")
    	else
    		mod._skull_state = nil
    	end
    	-- Scanned here rather than inside the auto-attack tick so the notification latch
    	-- does not get stuck "on" when auto-attack is switched off mid-encounter. The
    	-- per-companion switch is part of the condition for the same reason: a protection
    	-- for orders that are not being sent must not scan or announce anything.
    	local dh_watching = _opt("dh_full_stop", false) or _opt("dh_divert", true)
    	local auto_kind_on = ctx.kind == KIND_DOG and _opt("dog_auto_enabled", true)
    		or ctx.kind == KIND_SKULL and _opt("skull_auto_enabled", true)
    	mod._dh_near = dh_watching and auto_kind_on and (mod:get("auto_enabled") or _panic_active()) and _dh_in_range(t, ctx) or false
    	if mod._dh_near ~= mod._dh_latched then
    		mod._dh_latched = mod._dh_near
    		if _opt("dh_notify", true) then
    			mod:info(mod:localize(mod._dh_near and "smartpet_dh_on" or "smartpet_dh_off"))
    		end
    	end
    	if t - mod._last_outline_t >= 0.3 then
    		mod._last_outline_t = t
    		_outline_tick(ctx)
    	end
    	local auto_hack_busy = false
    	local auto_f_busy = false
    	if ctx.kind == KIND_SKULL then
    		auto_hack_busy = mod._auto_hack_tick(t, ctx)
    		_seen_enemy_tick(t, ctx)

    		-- Medicae remains emergency-capable while an objective hack is pending, but Purgator
    		-- is offensive and may safely wait. V4.3.39 serializes Purgator against the native
    		-- Data Interrogator reservation: the V4.3.38 log showed a flame transaction starting
    		-- 1.7 s after a hack request and never reaching the grenade-slot/position lock.
    		_auto_heal_tick(t, ctx)
    		if auto_hack_busy then
    			if mod._flame_auto_stage then
    				_flame_fail_current(CFG.FLAME_AUTO_RETRY, 0, "data-interrogator-reserved")
    			elseif mod._flame_preaim_target then
    				_flame_auto_cancel(0.25)
    			end
    		else
    			_auto_flame_tick(t, ctx)
    		end
    		if not auto_hack_busy or mod._auto_f_request then
    			auto_f_busy = mod._auto_f_tick(t, ctx)
    		end
    	end
    	if not auto_hack_busy and not auto_f_busy then
    		_auto_tick(t, ctx)
    	end
    	if ctx.kind == KIND_SKULL and not auto_hack_busy then
    		_auto_base_skill_tick(t, ctx)
    	end
    	-- Independent of auto-attack: detonating over a boss the dog reached via a MANUAL
    	-- order is just as valuable, so the opt-in auto-detonate runs on its own switch.
    	if ctx.kind == KIND_DOG or mod._det_stage then
    		_detonate_tick(t, ctx)
    	end
    end

    -- The manual-guard bodies read positions via Unit.world_position, not POSITION_LOOKUP:
    -- they also run from the order-key keybind callback, where POSITION_LOOKUP values are
    -- raw userdata that Vector3 arithmetic rejects.
    function _manual_ff_body(skull, target_unit)
    	local spos = Unit.world_position(skull, 1)
    	local tpos = Unit.world_position(target_unit, 1)
    	if not spos or not tpos then
    		return false
    	end
    	return _ff_blocked(spos, tpos + Vector3(0, 0, 1.3))
    end

    function _manual_smoke_body(skull, target_unit)
    	local spos = Unit.world_position(skull, 1)
    	local tpos = Unit.world_position(target_unit, 1)
    	if not spos or not tpos then
    		return false
    	end
    	return _smoke_blocked(spos, tpos + Vector3(0, 0, 1.3), skull)
    end

    function _manual_burster_body(ctx, target_unit)
    	local name = _breed_name(target_unit)
    	if not name or not BURSTERS[name] then
    		return false
    	end
    	local epos = Unit.world_position(target_unit, 1)
    	if not epos then
    		return false
    	end
    	local radius = mod:get("dist_burster_manual") or 10
    	local ppos = Unit.world_position(ctx.unit, 1)
    	if ppos and Vector3.distance(ppos, epos) < radius then
    		return true
    	end
    	if mod:get("burster_team_radius") and _teammate_within(epos, radius) then
    		return true
    	end
    	return false
    end

    function _manual_verdict(target_unit)
    	local ctx = _ctx()
    	if not ctx then
    		return "allow"
    	end
    	-- First, and independent of the companion: waking a daemonhost by a mis-aimed
    	-- double-tap is the one order that cannot be taken back.
    	if target_unit and ALIVE[target_unit] and _is_daemonhost(target_unit) and not _dh_awake(target_unit) then
    		return "block_daemonhost"
    	end
    	-- Checked before the companion gate: the blast is dangerous whatever the companion
    	-- is doing, and it needs no line of sight to be decided.
    	if mod:get("manual_block_burster") and target_unit and ALIVE[target_unit] then
    		local ok, blocked = pcall(_manual_burster_body, ctx, target_unit)
    		if ok and blocked then
    			return "block_burster"
    		end
    	end
    	if not ctx.companion or not ALIVE[ctx.companion] then
    		return "allow"
    	end
    	-- The remaining guards all model the skull's shot line and its busy states; the
    	-- mastiff has neither, so it is never blocked by them.
    	if ctx.kind ~= KIND_SKULL then
    		return "allow"
    	end
    	if mod:get("manual_block_busy") then
    		local state = _skull_go_field(ctx.companion, "state")
    		if state and state ~= STATES.following and state ~= STATES.following_shooting and state ~= STATES.following_shooting_ability then
    			return "block_busy"
    		end
    	end
    	if mod:get("manual_block_shield") and target_unit and ALIVE[target_unit] then
    		local ok, blocked = pcall(_manual_ff_body, ctx.companion, target_unit)
    		if ok and blocked then
    			return "block_shield"
    		end
    	end
    	if mod:get("manual_block_smoke") and target_unit and ALIVE[target_unit] then
    		local ok, blocked = pcall(_manual_smoke_body, ctx.companion, target_unit)
    		if ok and blocked then
    			return "block_smoke"
    		end
    	end
    	return "allow"
    end

    function _notify_block(verdict)
    	if not mod:get("block_notify") then
    		return
    	end
    	local key = verdict == "block_busy" and "smartpet_blocked_busy"
    		or verdict == "block_smoke" and "smartpet_blocked_smoke"
    		or verdict == "block_burster" and "smartpet_blocked_burster"
    		or verdict == "block_daemonhost" and "smartpet_blocked_daemonhost"
    		or "smartpet_blocked_shield"
    	mod:info(mod:localize(key))
    end

    function _note_manual_order()
    	local t = _now()
    	if t then
    		mod._last_manual_t = t
    	end
    end

    -- Remembers the player's own companion order for the manual target lock. Only orders
    -- that passed the guards get here - but the game fires the companion_order path for
    -- whatever the interactor resolves to (a netted ALLY in front of you included; only
    -- its own later checks discard non-enemies), so hostile-breed-ness must be verified
    -- before latching or the lock would jam auto-attack on a teammate forever. Bursters
    -- are never latched either: a lock bypasses the emergency switch that protects the
    -- squad from them, and one kick settles a burster anyway.
    function _note_manual_target(target_unit)
    	if not target_unit or not HEALTH_ALIVE[target_unit] then
    		return
    	end
    	local name = _breed_name(target_unit)
    	if not name or BURSTERS[name] then
    		return
    	end
    	local player = Managers.player and Managers.player:local_player_safe(1)
    	local player_unit = player and player.player_unit
    	if not player_unit or not _is_enemy(player_unit, target_unit) then
    		return
    	end
    	mod._manual_target = target_unit
    end

    -- 1.14 supplies a boolean double-tag intent, not the old override name.
    -- Resolve the actual native contextual template; double-tag is also used
    -- by other archetypes and by the skull hacking route.
    local function manual_companion_intent46(hud, target_unit, is_double_tag)
        if is_double_tag ~= true or not target_unit or not ALIVE[target_unit] then return false end
        local player = Managers.player and Managers.player:local_player_safe(1)
        local owner = player and player.player_unit
        local parent = hud and hud._parent
        if not owner or not ALIVE[owner] or not parent or parent:player_unit() ~= owner then return false end
        local compat = get_mod("DT13Compat")
        local ext = compat and compat.smarttag_extension5 and compat.smarttag_extension5(target_unit)
        if not ext then return false end
        local known, template = compat.smarttag_call5(ext, "contextual_tag_template", owner, true)
        local name = known and type(template) == "table" and template.name
        return name == "enemy_companion_target" or name == "servo_skull_enemy_companion_target"
    end
    local function accept_manual_companion46(target_unit)
        local verdict = _manual_verdict(target_unit)
        if verdict ~= "allow" then
            _notify_block(verdict)
            return false
        end
        _note_manual_order()
        mod._pet_skull_manual_tag()
        _note_manual_target(target_unit)
        return true
    end
    mod:hook("HudElementSmartTagging", "_trigger_smart_tag_unit_contextual", function(func, self, target_unit, is_double_tag)
        if manual_companion_intent46(self, target_unit, is_double_tag)
            and not accept_manual_companion46(target_unit) then
            return func(self, target_unit, false)
        end
        return func(self, target_unit, is_double_tag)
    end)
    mod:hook("HudElementSmartTagging", "_trigger_smart_tag_interaction", function(func, self, tags, target_unit, is_double_tag)
        if manual_companion_intent46(self, target_unit, is_double_tag)
            and not accept_manual_companion46(target_unit) then return end
        return func(self, tags, target_unit, is_double_tag)
    end)
    -- The single-marker native path is separate from the plural path.
    mod:hook("HudElementSmartTagging", "_trigger_smart_tag_interaction_markers", function(func, self, tag_id, target_unit, is_double_tag)
        if manual_companion_intent46(self, target_unit, is_double_tag)
            and not accept_manual_companion46(target_unit) then return end
        return func(self, tag_id, target_unit, is_double_tag)
    end)

    function _read_real_input(input_service, action_name)
    	local action_rule = input_service._actions and input_service._actions[action_name]
    	if not action_rule then
    		return nil
    	end
    	local out
    	if action_rule.filter then
    		out = action_rule.eval_func(action_rule.eval_obj, action_rule.eval_param)
    	else
    		out = action_rule.default_func()
    		local action_type = action_rule.type
    		local combiner = InputService.ACTION_TYPES[action_type].combine_func
    		for _, cb in ipairs(action_rule.callbacks) do
    			out = combiner(out, cb())
    		end
    	end
    	return out
    end

    function mod._input_cache_get(cache, lookup, name, index)
    	local idx = lookup and lookup[name]
    	local slot = idx and cache and cache[idx]
    	return slot and slot[index]
    end

    function mod._input_cache_set(cache, lookup, name, index, value)
    	local idx = lookup and lookup[name]
    	local slot = idx and cache and cache[idx]
    	if slot then
    		slot[index] = value
    		return true
    	end
    	return false
    end

    mod._v45_policy = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMeleePolicy")
    mod._v45_policy.install(mod, {now=_main_now, game_now=_now, ctx=_ctx, status=PlayerUnitStatus})
    mod._order_reliability = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrderReliability")
    local OrderFixedFrame=require('scripts/utilities/fixed_frame')
    mod._order_reliability.install(mod, {now=_main_now, real_input=_read_real_input,
        context=_pet_targeting_context,fixed=OrderFixedFrame.get_latest_fixed_time,
        skull_field=_skull_go_field, unbox_ground=_flame_unbox_point,
        clock=function()
            local core = get_mod("SmartCombatCore")
            return core and core.smart_time
        end,
        restore_deadline=CFG.FLAME_RESTORE_DEADLINE,
        ballistic=require("scripts/extension_systems/weapon/actions/utilities/ballistic_raycast")})
    function mod._order_preempt_physical18(physical)
        if not (physical.blitz or physical.manual or physical.wield) then return end
        if physical.blitz or physical.wield then
            mod._skull_cast_manual()
            if mod._base_skill_auto_stage then
                mod._skill_trace_end("base", "CANCEL", "physical-input")
                _base_skill_auto_cancel(0)
            end
        end
        if mod._flame_auto_stage then
            mod._skill_trace_end('flame','CANCEL','physical-input')
            _flame_auto_cancel(0.35,physical.blitz)
            mod._flame_clear_view_restore()
        end
        if mod._heal_auto_stage then
            mod._skill_trace_end('heal','CANCEL','physical-input')
            _heal_auto_cancel(0.35,physical.blitz)
            mod._heal_clear_view_restore()
        end
        mod._flame_clear_restore_context()
        if physical.blitz then mod._order_aim18=nil end
    end

    -- V4.5.4: prove manual camera takeover from real look actions.  The old code compared
    -- orientation values after a programmatic snap; Darktide itself may settle those values
    -- on the next frame, which caused false `snap-player-view-took-over` cancels.  A serial
    -- counter makes ownership causal: only a NEW physical look sample after the commit wins.
    SmartPet_LOOK_ACTIONS = {
    	"look_raw", "look", "look_ranged", "look_ranged_alternate_fire",
    	"look_controller", "look_controller_improved", "look_controller_lunging", "look_controller_ranged",
    }

    function mod._capture_physical_look(cache, lookup, index, t)
    	for i = 1, #SmartPet_LOOK_ACTIONS do
    		local name = SmartPet_LOOK_ACTIONS[i]
    		if lookup and lookup[name] then
    			local v = mod._input_cache_get(cache, lookup, name, index)
    			if v then
    				local x = tonumber(v.x) or 0
    				local y = tonumber(v.y) or 0
    				local z = tonumber(v.z) or 0
    				local mag = math.abs(x) + math.abs(y) + math.abs(z)
    				local epsilon = name:find("controller", 1, true) and 0.015 or CFG.VIEW_INPUT_EPSILON
    				if mag > epsilon then
    					mod._physical_look_seq = (tonumber(mod._physical_look_seq) or 0) + 1
    					mod._physical_look_t = tonumber(t) or _main_now()
    					mod._physical_look_mag = mag
    					return true
    				end
    			end
    		end
    	end
    	return false
    end

    -- V4.1.5: inject the two emergency edges at the same fixed-frame input-cache layer used
    -- by Darktide prediction/networking. The old InputService._get path remains below as a
    -- compatibility fallback, but this makes Auto-F / emergency dodge reliable even when a
    -- game patch stops querying that action through the exact _get path we expected.
    mod:hook_safe("HumanInputHandler", "_parse_input", function(self, input_cache, input_service, index)
        local puzzle39=type(get_mod)=="function" and get_mod("SmartPuzzleSolver")
        if puzzle39 and puzzle39.owns_input39 and puzzle39.owns_input39(self,input_service) then return end
        local context = _ctx()
        if not context or self._player ~= context.player then return end
    	local lookup = self._action_lookup
    	if not lookup then return end
        local _,discharge_gate=mod._v47_bind_provider39()
        if discharge_gate and (discharge_gate.pending or discharge_gate.running) then
            local cached=mod._input_cache_get(input_cache,lookup,"combat_ability_pressed",index)==true
            local raw
            if cached and input_service then raw=_read_real_input(input_service,"combat_ability_pressed") end
            local manual=mod._input_cache_get(input_cache,lookup,"grenade_ability_pressed",index)==true
                or mod._input_cache_get(input_cache,lookup,"interact_pressed",index)==true
            for _,entry in ipairs(wield_inputs) do
                if entry.input~="combat_ability_pressed" and entry.input~="grenade_ability_pressed"
                    and mod._input_cache_get(input_cache,lookup,entry.input,index)==true then
                    manual=true
                    break
                end
            end
            mod._v47_f_fallback_input(_main_now(),context.unit,input_service,raw,cached,manual)
        end
        if (mod._auto_doctrine_pending or mod._auto_doctrine_receipt) and not mod._smartdefense_active()
            and mod._input_cache_get(input_cache,lookup,"combat_ability_pressed",index)==true then
            local raw=input_service and _read_real_input(input_service,"combat_ability_pressed")
            mod._auto_doctrine_physical_input(input_service,raw,true)
        end
        local physical
        if mod._order_cancel or mod._flame_auto_stage or mod._heal_auto_stage or mod._flame_restore_pending
            or mod._base_skill_auto_stage or mod._skull_cast_receipt then
            physical=mod._order_physical_sample(input_service,input_cache,lookup,index)
            mod._order_preempt_physical18(physical)
        end
    	local input_now = _main_now()
    	mod._capture_physical_look(input_cache, lookup, index, input_now)
        local core19=get_mod("SmartCombatCore")
        local api19=core19 and core19.smart_api
        local reload19=api19 and api19:reload_protection19(context.unit,input_cache,lookup,index)
        if not reload19 and mod._order_apply_abort_cache(input_cache,lookup,index,input_service,physical) then return end
        if physical and (physical.blitz or physical.manual or physical.wield) then return end

    	-- Finite normal-input restore after a failed/preempted Purgator cast. Never queue,
    	-- never alternate slots, and never exceed the two-attempt/deadline transaction.
    	if mod._flame_restore_pending and not reload19 then
    		local player = Managers.player and Managers.player:local_player_safe(1)
    		local unit = player and player.player_unit
    		local current = unit and _wielded_slot_body(unit) or nil
    		if current == mod._flame_restore_slot then
    			mod._flame_clear_restore_context()
    		elseif input_now > (mod._flame_restore_deadline or 0)
    			or (mod._flame_restore_attempts or 0) >= CFG.FLAME_RESTORE_MAX_ATTEMPTS then
    			mod._flame_clear_restore_context()
    		elseif unit and input_now >= (mod._flame_restore_next_t or 0) then
    			-- Revalidate ranged only once per attempt. If it became empty/reloading since
    			-- PRECOMMIT, fall back to melee and never bounce back to ranged later.
    			if mod._flame_restore_slot == "slot_secondary" then
    				local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    				local w = ude and ude:read_component("slot_secondary")
    				local clip = 0
    				if w then
    					local ok_clip, live_clip = pcall(mod._AUTO_F_AMMO.current_ammo_in_clips, w)
    					clip = ok_clip and live_clip or 0
    				end
    				local reloading = mod._purgator_reload_active(unit)
    				if clip <= 0 or reloading then mod._flame_restore_slot = "slot_primary" end
    			end
    			local input_name = mod._flame_restore_slot == "slot_secondary" and "wield_2" or "wield_1"
                if not mod._order_restore_allowed18(input_name) then
                    mod._flame_clear_restore_context()
                elseif lookup[input_name] and mod._input_cache_set(input_cache, lookup, input_name, index, true) then
    				mod._flame_restore_attempts = (mod._flame_restore_attempts or 0) + 1
    				mod._flame_restore_next_t = input_now + CFG.FLAME_RESTORE_RETRY
    			end
    		end
    	end

    	if not reload19 and not mod._smartdefense_active() and mod._auto_f_request and lookup.combat_ability_pressed then
    		local current = mod._input_cache_get(input_cache, lookup, "combat_ability_pressed", index)
    		if current then
    			-- Physical F (or another safety mod) already supplied the edge; do not double-fire.
    			mod._auto_f_request = false
    			mod._auto_f_request_t = 0
    			mod._auto_f_next_t = _main_now() + CFG.AUTO_F_POST_FIRE_LOCK
    		elseif current==false and mod._v45_fallback_allowed(mod._auto_f_last_reason, self._player.player_unit)
                and mod._input_cache_set(input_cache, lookup, "combat_ability_pressed", index, true) then
                mod._v47_fallback_emitted(mod._auto_f_last_reason)
    			mod._auto_f_request = false
    			mod._auto_f_request_t = 0
    			mod._auto_f_next_t = _main_now() + CFG.AUTO_F_POST_FIRE_LOCK
    		end
    	end

    	-- HOTFIX138: there is no cache slot named 'move'. Use four native
    	-- scalar axes and preserve every physical direction chosen by the user.
    	if not mod._smartdefense_active() and mod._dodge_move_override then
    		local now = _main_now()
    		if now <= (mod._dodge_move_until or 0) then
    			local applied138, why138 = mod._pet_dodge_axes138.apply_if_neutral(
    				input_cache, lookup, index, mod._dodge_move_override,
    				self._pack_unpack_action_to_network_type_index)
    			if applied138 then
    				mod._pet_dodge_axes_committed138 = (mod._pet_dodge_axes_committed138 or 0) + 1
    			else
    				-- HOTFIX140: cancel a queued dodge when the axes cannot commit.
    				mod._dodge_move_override = nil
    				mod._dodge_move_until = 0
    				if mod._dodge_request then
    					mod._dodge_request = false
    					mod._pet_dodge_commit_veto140 = (mod._pet_dodge_commit_veto140 or 0) + 1
    				end
    			end
    		else
    			mod._dodge_move_override = nil
    			mod._dodge_move_until = 0
    		end
    	end

    	-- V4.2.3: normal forward slide request. We only supply real input actions; the
    	-- server/game validates sprint state, slide eligibility and all class-specific evasion.
    	local slide_now = _main_now()
    	if not mod._smartdefense_active() and mod._slide_request and slide_now - (mod._slide_request_t or 0) > CFG.SLIDE_REQUEST_TIMEOUT then
    		mod._slide_request = false
    	end
    	if not reload19 and not mod._smartdefense_active() and slide_now <= (mod._slide_hold_until or 0) then
    		if lookup.sprinting then
    			local current = mod._input_cache_get(input_cache, lookup, "sprinting", index)
    			if not current then mod._input_cache_set(input_cache, lookup, "sprinting", index, true) end
    		end
    		if lookup.sprint then
    			local current = mod._input_cache_get(input_cache, lookup, "sprint", index)
    			if not current then mod._input_cache_set(input_cache, lookup, "sprint", index, true) end
    		end
    	end
    	if not reload19 and not mod._smartdefense_active() and mod._slide_request and lookup.crouch then
    		local current = mod._input_cache_get(input_cache, lookup, "crouch", index)
    		if current then
    			mod._slide_request = false
    		elseif mod._input_cache_set(input_cache, lookup, "crouch", index, true) then
    			mod._slide_request = false
    		end
    	end

    	if not mod._smartdefense_active() and mod._dodge_request and lookup.dodge then
    		local current = mod._input_cache_get(input_cache, lookup, "dodge", index)
    		if current then
    			mod._dodge_request = false
    		elseif _main_now() - (mod._dodge_request_t or 0) <= CFG.DODGE_REQUEST_TIMEOUT
    			and mod._input_cache_set(input_cache, lookup, "dodge", index, true) then
    			mod._dodge_request = false
    		elseif _main_now() - (mod._dodge_request_t or 0) > CFG.DODGE_REQUEST_TIMEOUT then
    			mod._dodge_request = false
    		end
    	end

    	-- V4.1.9: make the Purgator mode toggle as robust as Auto-F/dodge by also injecting
    	-- its one-frame Primary Action edge into the fixed-frame input cache. If the player
    	-- (or another mod) already supplied Primary Action, automation yields for this cast.
    	if not reload19 and mod._flame_auto_stage == "hold" and _opt("flame_smart_mode", true)
    		and mod._flame_auto_mode and lookup.action_one_pressed then
    		local current_input = mod._input_cache_get(input_cache, lookup, "action_one_pressed", index)
    		if current_input then
    			mod._flame_auto_mode = nil
    		else
    			local current_mode = mod._flame_current_type(mod._flame_auto_skull)
    			local mt = _main_now()
    			if current_mode and current_mode ~= mod._flame_auto_mode
    				and mt - (mod._flame_mode_toggle_sent_t or -100) >= CFG.FLAME_MODE_RETRY
    				and (mod._flame_mode_toggle_tries or 0) < 3
    				and mod._input_cache_set(input_cache, lookup, "action_one_pressed", index, true) then
    				mod._flame_mode_toggle_sent_t = mt
    				mod._flame_mode_toggle_tries = (mod._flame_mode_toggle_tries or 0) + 1
    				if (mod._flame_mode_wait_started_t or 0) <= 0 then
    					mod._flame_mode_wait_started_t = mt
    				end
    			end
    		end
    	end
    end)

    function mod._order_heal_release_ready()
        local ctx = _ctx()
        local target = mod._heal_auto_target
        if not ctx or not target or not HEALTH_ALIVE[target] then return false end
        if not mod._v45_medicae_allowed(target) then return false end
        local ude = ScriptUnit.has_extension(ctx.unit,"unit_data_system")
        local tf = ude and ude:read_component("action_module_ability_target_finder")
        if not tf or tf.target_unit_1 ~= target then return false end
        local te = ScriptUnit.has_extension(ctx.unit,"talent_system")
        if not te or not te:has_special_rule(special_rules.cryptic_servo_skull_inject_ally) then return false end
        local ae = ScriptUnit.has_extension(ctx.unit,"ability_system")
        local spawner = ScriptUnit.has_extension(ctx.unit,"companion_spawner_system")
        local skull = spawner and spawner:spawned_unit_lookup(special_rules.cryptic_servo_skull_inject_ally)
        if not ae or not skull then return false end
        return CompanionServoSkullAbility.validate_target_func_inject_ally_ability(target,ae,skull) == true
    end


end
