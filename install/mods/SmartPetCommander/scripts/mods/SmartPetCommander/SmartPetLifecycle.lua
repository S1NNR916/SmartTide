-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 8411-9271
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _aimed_unit = shared._aimed_unit
    local _breed_name = shared._breed_name
    local _clear_outlines = shared._clear_outlines
    local _ctx = shared._ctx
    local _dbg = shared._dbg
    local _env = shared._env
    local _flame_aim_body = shared._flame_aim_body
    local _flame_fail_current = shared._flame_fail_current
    local _heal_aim_body = shared._heal_aim_body
    local _heal_auto_cancel = shared._heal_auto_cancel
    local _is_enemy = shared._is_enemy
    local _main_now = shared._main_now
    local _manual_verdict = shared._manual_verdict
    local _note_manual_order = shared._note_manual_order
    local _note_manual_target = shared._note_manual_target
    local _notify_block = shared._notify_block
    local _now = shared._now
    local _opt = shared._opt
    local _panic_active = shared._panic_active
    local _think = shared._think
    local mod = shared.mod
    mod:hook_safe("DefaultPlayerOrientation", "pre_update", function(self, main_t, main_dt)
    	mod._flame_restore_view(self)
    	mod._heal_restore_view(self)
    	local launch_on = mod:get("heal_auto_launch")
    	if launch_on then
            local ok, err = pcall(_heal_aim_body, self, mod._heal_auto_stage == "hold", launch_on, main_dt)
            if not ok then
                if _main_now() - (mod._order_aim_error_t or -100) >= 5 then
                    mod:info("SmartPet ORDER 4.5.46 heal-aim-error: %s",tostring(err));mod._order_aim_error_t=_main_now()
                end
                _heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
            end
    	end
    	if mod._flame_auto_stage == "hold" then
            local ok, err = pcall(_flame_aim_body, self, main_dt)
            if not ok then
                if _main_now() - (mod._order_aim_error_t or -100) >= 5 then
                    mod:info("SmartPet ORDER 4.5.46 flame-aim-error: %s",tostring(err));mod._order_aim_error_t=_main_now()
                end
                _flame_fail_current(CFG.FLAME_AUTO_RETRY,CFG.FLAME_FAILED_TARGET_SKIP,"aim-error")
            end
    	end
    end)

    mod.smartpet_toggle_auto = function()
    	local v = not mod:get("auto_enabled")
    	mod:set("auto_enabled", v)
    	mod:info(mod:localize(v and "smartpet_auto_on" or "smartpet_auto_off"))
    	if v then
    		local ctx = _ctx()
    		if not ctx then
    			mod:info("[SmartPet] not active: not playing Skitarii or Arbites (or in a menu/hub)")
    		elseif not ctx.companion or not ALIVE[ctx.companion] then
    			mod:info("[SmartPet] warning: companion not found (Skitarii needs the skull blitz equipped)")
    		elseif ctx.kind == KIND_DOG then
    			mod:info("[SmartPet] active: Arbites + cyber-mastiff detected")
    		else
    			mod:info("[SmartPet] active: Skitarii + servo-skull detected")
    		end
    	end
    end

    mod.smartpet_panic = function()
    	if _panic_active() then
    		mod._panic_latch = false
    		mod._panic_until = 0
    		mod:info(mod:localize("smartpet_panic_off"))
    		return
    	end
    	if mod:get("panic_hold") then
    		mod._panic_latch = true
    		mod._panic_until = 0
    		mod:info(mod:localize("smartpet_panic_on_hold"))
    	elseif mod:get("panic_timed") then
    		local dur = mod:get("panic_duration") or 30
    		mod._panic_latch = false
    		mod._panic_until = _main_now() + dur
    		mod:info(mod:localize("smartpet_panic_on_timed") .. " (" .. tostring(dur) .. "s)")
    	else
    		mod._panic_latch = true
    		mod._panic_until = 0
    		mod:info(mod:localize("smartpet_panic_on_hold"))
    	end
    end

    -- Close-combat mode toggle: while active the mastiff's whole engagement envelope is
    -- leashed to the close radius (see _env) - a bodyguard for tense melees.
    mod.smartpet_dog_close = function()
    	local ctx = _ctx()
    	if not ctx or ctx.kind ~= KIND_DOG then
    		mod:info(mod:localize("smartpet_close_na"))
    		return
    	end
    	mod._dog_close = not mod._dog_close
    	mod:info(mod:localize(mod._dog_close and "smartpet_close_on" or "smartpet_close_off"))
    end

    -- True when both key tables describe the same physical binding (same key + modifiers,
    -- order-insensitive). DMF stores keybinds as arrays of key-name strings.
    function _same_keybind(a, b)
    	if type(a) ~= "table" or type(b) ~= "table" or #a == 0 or #a ~= #b then
    		return false
    	end
    	local set = {}
    	for i = 1, #a do
    		set[tostring(a[i])] = true
    	end
    	for i = 1, #b do
    		if not set[tostring(b[i])] then
    			return false
    		end
    	end
    	return true
    end

    -- Skitarii UI Fix deconfliction: when that mod is enabled and its order key is bound
    -- to the SAME physical key as ours, one press would fire both handlers and send two
    -- skull orders back to back (its key is Skitarii-only, so the mastiff never doubles).
    -- In that exact case our handler yields the skull to it and keeps only the mastiff.
    function _suif_owns_skull_order()
    	local ok, owns = pcall(function()
    		local suif = get_mod("SkitariiUIFix")
    		if not suif or suif.is_enabled and not suif:is_enabled() then
    			return false
    		end
    		return _same_keybind(suif:get("order_keybind"), mod:get("order_key"))
    	end)
    	return ok and owns or false
    end

    -- One-press attack order at the crosshair target (the SkitariiUiFix-style button),
    -- for BOTH companions. Runs through the mod's own manual-order guards (daemonhost,
    -- Poxburster, busy/shield/smoke per settings) and the same pending-order pipeline as
    -- auto-attack, and pauses auto-attack like any manual order.
    mod.smartpet_order = function()
    	local ctx = _ctx()
    	if not ctx then
    		return
    	end
    	local t = _now()
    	if not t then
    		return
    	end
    	if ctx.kind == KIND_SKULL and _suif_owns_skull_order() then
    		_dbg(t, "order key: yielding the skull order to Skitarii UI Fix (same key bound there)")
    		return
    	end
    	-- Re-press cooldown so mashing the key cannot fire an order every frame; stamped
    	-- only when an order is actually queued, so a wasted press never blocks.
    	if t - mod._order_key_t < 0.3 then
    		return
    	end
    	local aimed = _aimed_unit(ctx.unit)
    	if not aimed or not HEALTH_ALIVE[aimed] or not ScriptUnit.has_extension(aimed, "smart_tag_system")
    		or not _is_enemy(ctx.unit, aimed) then
    		-- Escape valve: a deliberate DOUBLE press (within 0.6 s) at empty space releases
    		-- the manual lock. A single missed press during a frantic fight must neither
    		-- drop the lock the player asked for nor say anything in chat - combat presses
    		-- miss all the time, and the old single-press clear spammed the release notice.
    		if mod._manual_target and t - mod._empty_press_t < 0.6 then
    			mod._manual_target = nil
    			mod._empty_press_t = -100
    			if _opt("dog_lock_notify", true) then
    				mod:info(mod:localize("smartpet_lock_cleared"))
    			end
    		else
    			mod._empty_press_t = t
    			_dbg(t, "order key: no valid enemy under the crosshair%s",
    				mod._manual_target and " (press again quickly to release the manual lock)" or "")
    		end
    		return
    	end
    	local verdict = _manual_verdict(aimed)
    	if verdict ~= "allow" then
    		_notify_block(verdict)
    		return
    	end
    	_note_manual_order()
    	_note_manual_target(aimed)
    	mod._order_key_t = t
    	-- Keybind callbacks run outside the frame context in which POSITION_LOOKUP hands
    	-- out usable Vector3s (its values arrive as raw userdata here and Vector3.distance
    	-- rejects them), so positions must come from Unit.world_position in this function.
    	local dist = 0
    	local ok_d, d = pcall(function()
    		return Vector3.distance(Unit.world_position(ctx.unit, 1), Unit.world_position(aimed, 1))
    	end)
    	if ok_d and d then
    		dist = d
    	end
    	mod._current_target = aimed
    	mod._target_acquired_t = t
    	mod._pending_order = {
    		unit = aimed,
    		name = _breed_name(aimed) or "target",
    		dist = dist,
    		score = 100,
    		expire_t = _main_now() + 0.5,
    		source = "manual",
    	}
    	_dbg(t, "order key: %s queued", tostring(mod._pending_order.name))
    end


    -- NEXT44: single IO evidence stream; retain raw DPS but expose identical useful/overkill when available.
    function mod._smart_damage44_consume(e)
        local damage_profile,attacked_unit,attacking_unit,damage,attack_result=e.profile_ref,e.victim,e.attacker,e.damage,e.result
        local source=mod._flame_debug_attack_source(attacking_unit,e.owner)
        if not source then return end
        local owner_ctx=_ctx()
        if source=='companion' and owner_ctx and owner_ctx.companion==attacking_unit then
            local sample=mod._pet_order_sample
            local ack=sample and sample.companion==attacking_unit and sample.target==attacked_unit and sample.acquired_t~=nil
            local matched=mod._pet_observed_companion_hit and mod._pet_observed_companion_hit(attacked_unit,damage,e)
            if mod._pet_dps97 then mod._pet_dps97:hit(owner_ctx.kind,damage) end
            local c=mod._pet_damage44 or {reported=0,useful=0,overkill=0,unknown=0,reports=0};mod._pet_damage44=c
            c.reports=c.reports+1;c.reported=c.reported+damage
            if e.useful~=nil then c.useful=c.useful+e.useful;c.overkill=c.overkill+e.overkill else c.unknown=c.unknown+damage end
            local core=get_mod('SmartCombatCore');local learnapi=core and core.smart_api
            if learnapi then
                -- Temporal target+ACK is an observed native result, not proof of automatic causality.
                -- Do not train the legacy pet_order learner on an unverified damage event.
                learnapi:publish('SmartPetCommander','outcomes',{type='companion_hit',report_id=e.id,damage=damage,
                    useful=e.useful,overkill=e.overkill,quality=e.hp_reason,verified=true,
                    order_correlated=ack and matched==true or false,order_attribution='UNKNOWN'},.70,e.t)
            end
        elseif source=='player' and owner_ctx and owner_ctx.companion and mod._pet_dps97 and type(damage_profile)=='table' then
            mod._pet_dps97:profile_hit(owner_ctx.kind,damage_profile.name,damage)
        end
    			local c = mod._flame_debug_cast
                -- A killed unit can already be absent from ALIVE after the original
                -- callback. The report itself is the observation; never drop its final hit.
                if c and attacked_unit and _main_now() <= (c.end_t or 0)
                    and (attack_result == "damaged" or attack_result == "died") then
    				if source then
    					local profile_name = mod._flame_debug_profile_name(damage_profile)
                        local report_kind = mod._order_reliability.flame_report_kind(profile_name)
                        local accept = report_kind == "flame"
    					if accept then
    						if not c.unique[attacked_unit] then c.unique[attacked_unit] = true; c.unique_n = (c.unique_n or 0) + 1 end
    						c.hits = (c.hits or 0) + 1
    						c.damage = (c.damage or 0) + math.max(0, tonumber(damage) or 0)
    						if source == "companion" then c.companion_hits = (c.companion_hits or 0) + 1 else c.profile_hits = (c.profile_hits or 0) + 1 end
    						local key = profile_name ~= "" and profile_name or (source .. ":unknown-profile")
    						c.profiles[key] = (c.profiles[key] or 0) + 1
                        else
                            local key = "excluded_" .. report_kind .. "_hits"
                            c[key] = (c[key] or 0) + 1
                            if source == "player" then
                                c.unknown_player_hits = (c.unknown_player_hits or 0) + 1
                            end
                        end
    				end
    			end
    end

    mod.update = function(dt)
        if _now()==nil then return end -- unavailable shared main clock cannot advance tickets
    	mod._n_update = (mod._n_update or 0) + 1
    	_think()
    	mod._flame_debug_tick()
        -- HOTFIX61: automatic, bounded dog/skull evidence every 60s in combat.
        -- No chat commands and no second attack-report hook.
        if mod._pet61_in_gameplay and mod._pet_order_feedback_status then
            local t=_main_now()
            if t >= (mod._pet61_next_report or t+60) then
                mod._pet61_next_report=t+60
                local c=mod._pet_feedback_counters or {}
                if (c.orders_sent or 0)>0 then
                    mod:info("SMARTPET61 [60s] kind=%s %s",
                        tostring(mod._pet61_kind or 'unknown'),mod._pet_order_feedback_status())
                end
                if mod._pet_dps97 then mod:info("%s",mod._pet_dps97:report(t,"60s")) end
            end
        end
    end

    mod.on_game_state_changed = function(status, state_name)
    	if state_name == "StateGameplay" then mod._order_reset(); if mod._v45_reset then mod._v45_reset() end end
    	if state_name == "StateGameplay" and status == "enter" then
            mod._pet_damage44=nil
            mod._pet61_in_gameplay=true
            if mod._pet_dps97 then mod._pet_dps97:reset(_main_now()) end
            mod._pet61_next_report=_main_now()+60
            mod._pet61_kind=nil
            mod._pet61_last_seen_kind=nil
            mod._pet61_last_context_reason=nil
    		mod._auto_hack_stats_reset()
    		mod._skill_stats_reset()
    		mod._flame_debug_cast = nil
    		mod._flame_debug_summary = { casts = 0, circle = 0, cone = 0, unique = 0, hits = 0, damage = 0, zero = 0 }
    		mod._auto_hack_last_announced_target = nil
    		return
    	end
    	if state_name == "StateGameplay" and status == "exit" then
            if mod._pet_dps97 then mod:info("%s",mod._pet_dps97:report(_main_now(),"mission-exit")) end
            local d44=mod._pet_damage44
            if d44 then mod:info('SMARTPET_DAMAGE44 reports=%d reported=%.3f useful=%.3f overkill=%.3f unknown=%.3f',d44.reports,d44.reported,d44.useful,d44.overkill,d44.unknown) end
            mod._pet61_in_gameplay=false
            if mod._pet_order_feedback_status then
                local ctx=_ctx()
                local kind=ctx and ctx.kind or mod._pet61_last_seen_kind or mod._pet61_kind or 'unknown'
                local reason=ctx and 'available' or tostring(mod._pet61_last_context_reason
                    or mod._ctx_why or 'no-active-companion-context')
                mod:info("SMARTPET61 [game-state-exit] kind=%s context=%s %s",
                    tostring(kind),reason,mod._pet_order_feedback_status())
            end
            mod._pet61_next_report=nil
            mod._pet61_kind=nil
            mod._pet61_last_seen_kind=nil
            mod._pet61_last_context_reason=nil
    		mod._auto_hack_log_summary("game-state-exit")
    		mod._auto_doctrine_clear_highlights()
    		mod._skill_stats_log("game-state-exit")
    		mod._flame_debug_log_summary("game-state-exit")
    		mod._outlined = {}
    		mod._current_target = nil
    		mod._target_acquired_t = 0
    		mod._last_order_t = 0
    		mod._last_manual_t = -1000
    		mod._pending_order = nil
    		mod._await_confirm = nil
    		mod._targeting_ext = nil
    		mod._known_tags = {}
    		mod._pending_stale = 0
    		mod._launch_heal = nil
    		mod._suppress_hold = false
    		mod._heal_wield_t = nil
    		mod._heal_wield_last = nil
    		mod._heal_aligned_since = nil
    		mod._heal_aligned_last = nil
    		mod._heal_aligned_ally = nil
    		mod._heal_auto_stage = nil
    		mod._heal_auto_started_t = 0
    		mod._heal_auto_hold_until = 0
    		mod._heal_auto_next_t = 0
    		mod._heal_auto_target = nil
    		mod._heal_clear_view_restore()
    		mod._base_skill_auto_stage = nil
    		mod._base_skill_auto_started_t = 0
    		mod._base_skill_auto_next_t = 0
    		mod._skull_skill_preempt_until = 0
    		mod._skull_skill_preempt_reason = nil
    		mod._skill_trace_tx = nil
    		mod._skill_orphan_wield_t = nil
    		mod._skill_orphan_last_log_t = -100
    		mod._flame_auto_stage = nil
    		mod._flame_auto_started_t = 0
    		mod._flame_auto_hold_until = 0
    		mod._flame_auto_next_t = 0
    		mod._flame_auto_target = nil
    		mod._flame_auto_point = nil
    		mod._flame_preaim_target = nil
    		mod._flame_preaim_point = nil
    		mod._flame_aligned_since = nil
    		mod._flame_clear_view_restore()
    		mod._launch_flame = nil
    		mod._flame_scan_t = -100
    		mod._flame_scan_target = nil
    		mod._flame_scan_point = nil
    		mod._flame_scan_mode = nil
    		mod._flame_scan_cluster = nil
    		mod._flame_scan_high = nil
    		mod._auto_f_request = false
    		mod._auto_f_request_t = 0
    		mod._auto_f_next_t = 0
    		mod._auto_f_lock_until = 0
    		mod._auto_f_last_reason = nil
    		mod._auto_doctrine_lock_until = 0
    		mod._auto_doctrine_last_reason = nil
    		mod._auto_doctrine_pending_owned_until = 0
    		mod._auto_doctrine_owned = false
    		mod._auto_doctrine_owned_since = 0
    		mod._auto_doctrine_last_value_t = 0
    		mod._auto_doctrine_stop_retry_until = 0
    		mod._auto_doctrine_no_need_since = nil
    		mod._dodge_request = false
    		mod._dodge_request_t = 0
    		mod._dodge_next_t = 0
    		mod._dodge_move_override = nil
    		mod._dodge_move_until = 0
    		mod._slide_request = false
    		mod._slide_request_t = 0
    		mod._slide_hold_until = 0
    		mod._slide_next_t = 0
    		mod._flame_skip = setmetatable({}, { __mode = "k" })
    		mod._seen_enemies = setmetatable({}, { __mode = "k" })
    		mod._seen_scan_t = -100
    		mod._seen_scan_cursor = 1
    		mod._skull_state = nil
    		mod._auto_hack_next_scan_t = -100
    		mod._auto_hack_last_request_t = -100
    		mod._auto_hack_pending_until = 0
    		mod._auto_hack_target = nil
    		mod._auto_hack_force_target = nil
    		mod._auto_hack_force_until = 0
    		mod._auto_hack_force_reason = nil
    		mod._auto_hack_was_hacking = false
    		mod._auto_hack_last_announced_target = nil
    		mod._auto_hack_manual_block_target = nil
    		mod._auto_hack_manual_block_until = 0
    		mod._panic_latch = false
    		mod._panic_until = 0
    		mod._disabler_scan_t = -100
    		mod._disabler_scan_hit = false
    		mod._companion_kind = nil
    		mod._dh_scan_t = -100
    		mod._dh_scan_hit = false
    		mod._dh_near = false
    		mod._dh_latched = false
    		mod._rescue_scan_t = -100
    		mod._rescue_n = 0
            if mod._pet_rescue_reset then mod._pet_rescue_reset() end
            mod._pet_failed_targets = setmetatable({}, {__mode="k"})
            mod._pet_order_sample = nil
            mod._pet_order_history = {}
            mod._pet_feedback_counters = {}
            if mod._pet_response73 then mod._pet_response73:reset() end
            mod._pet_order_serial = 0
    		mod._det_stage = nil
    		mod._det_hold_until = 0
    		mod._det_last_t = -100
    		mod._det_close_unit = nil
    		mod._det_close_since = 0
    		mod._doomed_unit = nil
    		mod._doomed_scan_t = -100
    		mod._doomed_valid = false
    		mod._doomed_hp = 100
    		mod._doomed_bleed = 0
    		mod._doomed_fire = false
    		mod._doomed_warp = false
    		mod._doomed_toxin = false
    		mod._cur_los_unit = nil
    		mod._cur_los_t = 0
    		mod._cur_los_scan_t = -100
    		mod._dog_close = false
    		mod._order_key_t = -100
    		mod._exec_scan_t = -100
    		mod._exec_n = 0
    		mod._manual_target = nil
    		mod._empty_press_t = -100
    		mod._build_profile_unit = nil
    		mod._build_profile_t = -100
    		mod._build_improved_tagging = false
    		mod._build_medicae = false
    		mod._build_purgator = false
    		mod._build_combat_max = 0
    		mod._autotag_auto_order_tags = {}
    		for u in pairs(EXEC_SET) do
    			EXEC_SET[u] = nil
    		end
    		-- HOTFIX5: rescue targets are owned by SmartPetRescuePriorities.
    		-- _pet_rescue_reset() above already clears its private target set.
    		mod._heal_skip = {}
    		mod._heal_lock_ally = nil
    		mod._heal_lock_since = nil
    		mod._last_think_t = 0
    		mod._last_outline_t = 0
    		mod._last_dbg_t = -100
    		mod._last_dbg_msg = nil
    		mod._last_slow_t = -100
    		mod._last_slow_msg = nil
    		mod._last_hb_t = nil
    	end
    end

    mod.on_disabled = function()
    	mod._order_reset(); if mod._v45_reset then mod._v45_reset() end
    	mod._auto_hack_log_summary("mod-disabled")
    	mod._auto_doctrine_clear_highlights()
    	_clear_outlines()
    	mod._dog_close = false
    	mod._det_stage = nil
    	mod._heal_auto_stage = nil
    	mod._heal_auto_started_t = 0
    	mod._heal_auto_hold_until = 0
    	mod._heal_auto_next_t = 0
    	mod._heal_auto_target = nil
    	mod._heal_clear_view_restore()
    	mod._base_skill_auto_stage = nil
    	mod._base_skill_auto_started_t = 0
    	mod._base_skill_auto_next_t = 0
    	mod._skull_skill_preempt_until = 0
    	mod._skull_skill_preempt_reason = nil
    	mod._skill_trace_tx = nil
    	mod._skill_orphan_wield_t = nil
    	mod._skill_orphan_last_log_t = -100
    	mod._flame_auto_stage = nil
    	mod._flame_auto_started_t = 0
    	mod._flame_auto_hold_until = 0
    	mod._flame_auto_next_t = 0
    	mod._flame_auto_target = nil
    	mod._flame_auto_point = nil
    	mod._flame_preaim_target = nil
    	mod._flame_preaim_point = nil
    	mod._flame_aligned_since = nil
    	mod._flame_clear_view_restore()
    	mod._launch_flame = nil
    	mod._flame_scan_t = -100
    	mod._flame_scan_target = nil
    	mod._flame_scan_point = nil
    	mod._flame_scan_mode = nil
    	mod._flame_scan_cluster = nil
    	mod._flame_scan_high = nil
    	mod._auto_f_request = false
    	mod._auto_f_request_t = 0
    	mod._auto_f_next_t = 0
    	mod._auto_f_lock_until = 0
    	mod._auto_f_last_reason = nil
    	mod._auto_doctrine_lock_until = 0
    	mod._auto_doctrine_last_reason = nil
    	mod._auto_doctrine_pending_owned_until = 0
    	mod._auto_doctrine_owned = false
    	mod._auto_doctrine_owned_since = 0
    	mod._auto_doctrine_last_value_t = 0
    	mod._auto_doctrine_stop_retry_until = 0
    	mod._auto_doctrine_no_need_since = nil
    	mod._dodge_request = false
    	mod._dodge_request_t = 0
    	mod._dodge_next_t = 0
    	mod._dodge_move_override = nil
    	mod._dodge_move_until = 0
    	mod._slide_request = false
    	mod._slide_request_t = 0
    	mod._slide_hold_until = 0
    	mod._slide_next_t = 0
    	mod._flame_skip = setmetatable({}, { __mode = "k" })
    	mod._seen_enemies = setmetatable({}, { __mode = "k" })
    	mod._seen_scan_t = -100
    	mod._seen_scan_cursor = 1
    	mod._launch_heal = nil
    	mod._suppress_hold = false
    	mod._pending_order = nil
    	mod._manual_target = nil
    	mod._doomed_unit = nil
    	mod._doomed_scan_t = -100
    	mod._doomed_valid = false
    	mod._doomed_hp = 100
    	mod._doomed_bleed = 0
    	mod._doomed_fire = false
    	mod._doomed_warp = false
    	mod._doomed_toxin = false
    	mod._build_profile_unit = nil
    	mod._build_profile_t = -100
    	mod._build_improved_tagging = false
    	mod._build_medicae = false
    	mod._build_purgator = false
    	mod._build_combat_max = 0
    	mod._autotag_auto_order_tags = {}
    	mod._exec_n = 0
    end

    mod.on_unload = function()
    	mod._order_reset(); if mod._v45_reset then mod._v45_reset() end
    	-- Quit-game can bypass the normal gameplay-exit callback; keep the objective trace.
    	mod._auto_hack_log_summary("mod-unload")
    	mod._skill_stats_log("mod-unload")
    	mod._auto_doctrine_clear_highlights()
    	_clear_outlines()
    end

end
