-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 5304-6018
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _breed_name = shared._breed_name
    local _clear_skull_skill_preempt = shared._clear_skull_skill_preempt
    local _dbg = shared._dbg
    local _fmt = shared._fmt
    local _main_now = shared._main_now
    local _needs_help_body = shared._needs_help_body
    local _opt = shared._opt
    local _own_pause_body = shared._own_pause_body
    local _preempt_skull_attack_order = shared._preempt_skull_attack_order
    local _score_unit = shared._score_unit
    local _skull_enemy_seen = shared._skull_enemy_seen
    local _skull_skill_preempt_active = shared._skull_skill_preempt_active
    local _wielded_slot_body = shared._wielded_slot_body
    local mod = shared.mod
    function _apply_green_slots(unit, col)
    	local vle = ScriptUnit.has_extension(unit, "visual_loadout_system")
    	if not vle then
    		return
    	end
    	local slots = vle:inventory_slots()
    	for slot_name, slot in pairs(slots) do
    		if slot.use_outline then
    			local slot_unit, attachments = vle:slot_unit(slot_name)
    			if slot_unit then
    				for i = 1, #OUTLINE_LAYERS do
    					pcall(Unit.set_vector3_for_material, slot_unit, OUTLINE_LAYERS[i], "outline_color", col)
    				end
    			end
    			if attachments then
    				for j = 1, #attachments do
    					for i = 1, #OUTLINE_LAYERS do
    						pcall(Unit.set_vector3_for_material, attachments[j], OUTLINE_LAYERS[i], "outline_color", col)
    					end
    				end
    			end
    		end
    	end
    end

    function _apply_green(unit)
    	local col = Vector3(GREEN[1], GREEN[2], GREEN[3])
    	for i = 1, #OUTLINE_LAYERS do
    		pcall(Unit.set_vector3_for_material, unit, OUTLINE_LAYERS[i], "outline_color", col)
    	end
    	pcall(_apply_green_slots, unit, col)
    end

    function _outline_system()
    	return Managers.state.extension:system("outline_system")
    end

    function _remove_outline_one(osys, u)
    	if ALIVE[u] then
    		osys:remove_outline(u, OUTLINE_NAME)
    	end
    end

    function _clear_outlines()
    	local ok, osys = pcall(_outline_system)
    	for u in pairs(mod._outlined) do
    		if ok and osys then
    			pcall(_remove_outline_one, osys, u)
    		end
    		mod._outlined[u] = nil
    	end
    end

    function _revive_prio(p)
    	local profile = p.profile and p:profile()
    	local arch = profile and profile.archetype and profile.archetype.name
    	local key = arch and REVIVE_PRIO_KEYS[arch]
    	local v = key and mod:get(key)
    	if v == nil then v = CFG.DEFAULT_REVIVE_PRIO end
        v = tonumber(v) or 0
        if v <= 0 then return v end -- Never override an explicit class exclusion.
        if mod:get("trusted_pet_priority91") ~= false and mod._pet_protected_rank91
            and mod._pet_protected_rank91(p) == 2 then
            return v + 1000 -- Trusted humans win among otherwise valid Medicae targets.
        end
    	return v
    end

    function _collect_downed_allies(want, own_unit)
    	local ignore_bots = _opt("heal_ignore_bots", false)
    	for _, p in pairs(Managers.player:players()) do
    		local u = p.player_unit
    		if u and u ~= own_unit and HEALTH_ALIVE[u] and _needs_help_body(u) then
    			-- Only outline allies the heal order is actually allowed to reach, so the
    			-- highlight never promises a revive the mod will refuse to send.
    			local excluded = ignore_bots and not p:is_human_controlled() or _revive_prio(p) <= 0
    			if not excluded then
    				want[u] = true
    			end
    		end
    	end
    end

    function _outline_tick(ctx)
    	if not mod:get("heal_outline_enabled") then
    		if next(mod._outlined) then
    			_clear_outlines()
    		end
    		return
    	end
    	local want = {}
    	pcall(_collect_downed_allies, want, ctx.unit)
    	local ok, osys = pcall(_outline_system)
    	if not ok or not osys then
    		return
    	end
    	for u in pairs(mod._outlined) do
    		if not want[u] then
    			pcall(_remove_outline_one, osys, u)
    			mod._outlined[u] = nil
    		end
    	end
    	for u in pairs(want) do
    		if not mod._outlined[u] then
    			local ok_add = pcall(osys.add_outline, osys, u, OUTLINE_NAME)
    			if ok_add then
    				mod._outlined[u] = true
    			end
    		end
    		_apply_green(u)
    	end
    end

    -- FULL AUTO base Servo-Skull empowerment. The vanilla base skull ability is a
    -- one-press grenade/blitz action (cryptic_servo_skull_order_base): no aiming or hold is
    -- needed. We only spend it when the automated skull is already engaged with a useful
    -- special/elite/boss target, never on ordinary trash. Artificer's permanent empowerment
    -- is detected on the companion and suppresses this path entirely. Real player input
    -- always wins in the InputService hook below.
    function _base_skill_auto_cancel(retry_delay)
    	mod._base_skill_auto_stage = nil
    	mod._base_skill_auto_started_t = 0
    	local delay = retry_delay or 0
    	if delay > 0 then
    		mod._base_skill_auto_next_t = math.max(mod._base_skill_auto_next_t or 0, _main_now() + delay)
    	end
    end

    function _base_skill_worthy_target(unit)
    	if not unit or not HEALTH_ALIVE[unit] then
    		return false
    	end
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local breed = ude and ude:breed()
    	local tags = breed and breed.tags
    	if not tags or (tags.witch and not _dh_awake(unit)) then
    		return false
    	end
    	if tags.monster or tags.captain or tags.cultist_captain or (tags.witch and _dh_awake(unit)) then
    		return _opt("base_skill_on_boss", true)
    	end
    	if tags.special then
    		return _opt("base_skill_on_special", true)
    	end
    	if tags.elite then
    		return _opt("base_skill_on_elite", true)
    	end
    	return false
    end

    function _auto_base_skill_tick(t, ctx)
    	if ctx.kind ~= KIND_SKULL or not _opt("base_skill_full_auto", false) then
    		if mod._base_skill_auto_stage then
    			_base_skill_auto_cancel(0)
    		end
    		return
    	end
    	-- Specialized skull skills own the Blitz while they are arming/aiming or preempting
    	-- an attack order in order to get back to vanilla `following` state.
    	if mod._heal_auto_stage or mod._flame_auto_stage or mod._auto_f_request
    		or _main_now() < (mod._auto_f_lock_until or 0) or _skull_skill_preempt_active() then
    		return
    	end
    	local mt = _main_now()
    	-- Resource/cast confirmation lock: after a synthetic empowerment press we wait long
    	-- enough for the charge/buff state to replicate before considering another spend.
    	-- Combined with target hysteresis this prevents rapid target changes burning charges.
    	if mt < (mod._base_skill_confirm_until or 0) then return end
    	if mod._base_skill_auto_stage == "press" then
    		if mt - (mod._base_skill_auto_started_t or mt) > CFG.BASE_SKILL_AUTO_PRESS_TIMEOUT then
    			mod._skill_trace_end("base", "CANCEL", "press-timeout", _fmt("limit=%.2f", CFG.BASE_SKILL_AUTO_PRESS_TIMEOUT))
    			_base_skill_auto_cancel(CFG.BASE_SKILL_AUTO_RETRY)
    		end
    		return
    	end
    	if mt < (mod._base_skill_auto_next_t or 0) then
    		return
    	end
    	local ok_pause, own_needs_help = pcall(_own_pause_body, ctx.unit, KIND_SKULL)
    	if ok_pause and own_needs_help then
    		return
    	end
    	local ok_slot, wielded = pcall(_wielded_slot_body, ctx.unit)
    	if ok_slot and wielded == "slot_grenade_ability" then
    		return
    	end
    	local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
    	if not ae then
    		return
    	end
    	-- Exact ability-name gate prevents this one-frame press from ever competing with
    	-- Medicae/Purgator or any future specialized Servo-Skull Blitz.
    	local ok_name, ability_name = pcall(ae.ability_name, ae, "grenade_ability")
    	if not ok_name or ability_name ~= "cryptic_servo_skull_order_base" then
    		return
    	end
    	local ok_ch, charges = pcall(ae.remaining_ability_charges, ae, "grenade_ability")
    	if not ok_ch or not charges or charges <= 0 then
    		return
    	end
    	local skull = ctx.companion
    	if not skull or not ALIVE[skull] then
    		return
    	end
    	local be = ScriptUnit.has_extension(skull, "buff_system")
    	if be then
    		local buffs = CompanionServoSkullSettings.buffs
    		local ok_perm, permanent = pcall(be.has_buff_using_buff_template, be, buffs.permanent_ability_buff_name)
    		if ok_perm and permanent then
    			return
    		end
    		local ok_temp, temporary = pcall(be.has_buff_using_buff_template, be, buffs.base_order_ability_buff_name)
    		if ok_temp and temporary then
    			return
    		end
    	end
    	local target = mod._current_target
    	if not _skull_enemy_seen(target) or not _base_skill_worthy_target(target) then
    		return
    	end
    	-- Re-use the commander's current-target legality check: it includes range, LOS,
    	-- Poxburster safety and the current per-enemy priority table.
    	local score = _score_unit(ctx, target, nil)
    	if not score or score <= 0 then
    		return
    	end
    	-- The order itself stays automatic, but do not raise the Blitz inside a confirmed
    	-- immediate defensive window. SmartDefense releases this gate as soon as the threat
    	-- passes / moves out / becomes harmless, so the skill is delayed, never starved.
    	if not mod._sd_can_start_skill("base", 0.22) then
    		return
    	end
    	mod._base_skill_auto_stage = "press"
    	mod._base_skill_auto_started_t = mt
    	mod._sd_skill_committed("base", 0.22)
    	mod._base_skill_last_target = target
    	mod._skill_trace_start("base", "worthy-stable-target", target,
    		_fmt("breed=%s score=%.1f charges=%s", tostring(_breed_name(target) or "-"), tonumber(score) or -1, tostring(charges)))
    	_dbg(t, "full-auto base skull skill: worthwhile stable target engaged - synthesizing empowerment blitz press")
    end

    function _heal_auto_cancel(retry_delay, native_finished_or_manual)
    	if mod._heal_auto_stage == "hold" and not native_finished_or_manual then mod._order_cancel_begin("heal") end
    	if mod._heal_view_saved_yaw ~= nil then
    		mod._heal_arm_view_restore(CFG.HEAL_VIEW_RESTORE_DELAY)
    	end
    	mod._heal_auto_stage = nil
    	mod._heal_auto_started_t = 0
    	mod._heal_auto_hold_until = 0
    	mod._heal_auto_target = nil
    	mod._heal_no_candidate_since = nil
    	mod._launch_heal = nil
    	mod._suppress_hold = false
    	local delay = retry_delay or 0
    	if delay > 0 then
    		mod._heal_auto_next_t = math.max(mod._heal_auto_next_t or 0, _main_now() + delay)
    	end
    end

    -- Candidate finder that intentionally ignores the companion's current shooting state.
    -- It is used only to decide whether a Medicae emergency should PREEMPT an automatic
    -- attack order. Once the skull is back in `following`, _heal_auto_candidate below uses
    -- Fatshark's exact validate_target_func_inject_ally_ability as the final authority.
    function _heal_preempt_candidate(ctx)
    	local ignore_bots = _opt("heal_ignore_bots", false)
    	local bots_last = _opt("heal_bots_last", true)
    	local own_pos = mod._unit_root_position(ctx.unit)
    	local max_d = CompanionServoSkullSettings.max_target_distance_range or math.huge
    	local best_h, best_h_prio, best_h_d
    	local best_b, best_b_prio, best_b_d
    	for _, p in pairs(Managers.player:players()) do
    		local u = p.player_unit
    		if u and u ~= ctx.unit and HEALTH_ALIVE[u] then
    			local is_bot = not p:is_human_controlled()
    			local skip_until = mod._heal_skip[u]
    			if not (is_bot and ignore_bots) and not (skip_until and _main_now() < skip_until) then
    				local ude = ScriptUnit.has_extension(u, "unit_data_system")
    				local cs = ude and ude:read_component("character_state")
    				local asi = ude and ude:read_component("assisted_state_input")
    				local needs = cs and PlayerUnitStatus.requires_allied_interaction_help(cs)
    				local ledge = cs and PlayerUnitStatus.is_ledge_hanging(cs)
    				local assisted = asi and PlayerUnitStatus.is_assisted(asi)
    				local prio = _revive_prio(p)
    				if needs and not ledge and not assisted and prio > 0 and mod._v45_medicae_allowed(u) then
    					local upos = mod._unit_root_position(u)
    					local d = own_pos and upos and Vector3.distance(own_pos, upos) or math.huge
    					if d <= max_d then
    						if is_bot then
    							if not best_b_prio or prio > best_b_prio or prio == best_b_prio and d < best_b_d then
    								best_b, best_b_prio, best_b_d = u, prio, d
    							end
    						elseif not best_h_prio or prio > best_h_prio or prio == best_h_prio and d < best_h_d then
    							best_h, best_h_prio, best_h_d = u, prio, d
    						end
    					end
    				end
    			end
    		end
    	end
    	if best_h and best_b then
    		if bots_last then
    			return best_h
    		end
    		if best_b_prio > best_h_prio or best_b_prio == best_h_prio and best_b_d < best_h_d then
    			return best_b
    		end
    		return best_h
    	end
    	return best_h or best_b
    end

    -- Lightweight pre-check used BEFORE the Medicae skull is raised. The game's exact
    -- validate_target_func is still authoritative after the blitz is wielded; this only
    -- decides whether it is worth synthesizing a press in the first place. Humans win over
    -- bots when "bots last" is enabled, then class priority, then nearest distance.
    function _heal_auto_candidate(ctx, ability_ext, skull)
    	local ignore_bots = _opt("heal_ignore_bots", false)
    	local bots_last = _opt("heal_bots_last", true)
    	local own_pos = mod._unit_root_position(ctx.unit)
    	local max_d = CompanionServoSkullSettings.max_target_distance_range or math.huge
    	local best_h, best_h_prio, best_h_d
    	local best_b, best_b_prio, best_b_d
    	local saw_help = false
    	local validator_reject = false
    	local distance_reject = false
    	for _, p in pairs(Managers.player:players()) do
    		local u = p.player_unit
    		if u and u ~= ctx.unit and HEALTH_ALIVE[u] then
    			local is_bot = not p:is_human_controlled()
    			local skip_until = mod._heal_skip[u]
    			if not (is_bot and ignore_bots) and not (skip_until and _main_now() < skip_until) then
    				local prio = _revive_prio(p)
    				if prio > 0 then
    					saw_help = true
    				end
    				-- Use the game's own validator BEFORE raising the blitz. This exactly
    				-- mirrors Medicae legality (charge, skull alive+idle, help state,
    				-- ledge exclusion and 'already assisted'), so full-auto never spins
    				-- the camera for a target the game would reject.
    				local ok_valid, valid = pcall(CompanionServoSkullAbility.validate_target_func_inject_ally_ability, u, ability_ext, skull)
    				if prio > 0 and (not ok_valid or not valid) then
    					validator_reject = true
    				end
    				if prio > 0 and ok_valid and valid and mod._v45_medicae_allowed(u) then
    					local upos = mod._unit_root_position(u)
    					local d = own_pos and upos and Vector3.distance(own_pos, upos) or math.huge
    					if d <= max_d then
    						if is_bot then
    							if not best_b_prio or prio > best_b_prio or prio == best_b_prio and d < best_b_d then
    								best_b, best_b_prio, best_b_d = u, prio, d
    							end
    						elseif not best_h_prio or prio > best_h_prio or prio == best_h_prio and d < best_h_d then
    							best_h, best_h_prio, best_h_d = u, prio, d
    						end
    					else
    						distance_reject = true
    					end
    				end
    			end
    		end
    	end
    	local best
    	if best_h and best_b then
    		if bots_last then
    			best = best_h
    		elseif best_b_prio > best_h_prio or best_b_prio == best_h_prio and best_b_d < best_h_d then
    			best = best_b
    		else
    			best = best_h
    		end
    	else
    		best = best_h or best_b
    	end
    	return best, saw_help, validator_reject, distance_reject
    end

    -- FULL AUTO Medicae-skull: no blitz key is required. Once a valid ally needs help and
    -- a grenade/blitz charge exists, arm the normal game ability by synthesizing the same
    -- press/hold that a player would use. _heal_aim_body below remains responsible for the
    -- game's real target validation and aim lock, then _get releases the hold to launch.
    -- Real player input always wins and immediately cancels the synthetic sequence.
    function _auto_heal_tick(t, ctx)
    	if mod._order_cancel or mod._order_faulted then return end
    	if ctx.kind ~= KIND_SKULL or not _opt("heal_full_auto", false) then
    		if mod._heal_auto_stage then
    			_heal_auto_cancel(0)
    		end
    		return
    	end
    	local mt = _main_now()
    	if mod._heal_auto_stage == "press" then
    		if mt - (mod._heal_auto_started_t or mt) > CFG.HEAL_AUTO_PRESS_TIMEOUT then
    			_dbg(t, "auto-heal press was not consumed by input polling - retrying later")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    		end
    		return
    	elseif mod._heal_auto_stage == "hold" then
    		if mt > (mod._heal_auto_hold_until or 0) + 0.25 then
    			_dbg(t, "auto-heal hold timed out - retrying later")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    		end
    		return
    	end
    	if mt < (mod._heal_auto_next_t or 0) then
    		return
    	end

    	local ok_pause, own_needs_help = pcall(_own_pause_body, ctx.unit, KIND_SKULL)
    	if ok_pause and own_needs_help then
    		mod._skill_stat_rate_bump("heal_owner_disabled", mt, 0.5)
    		return
    	end
    	-- Do not fight a real/manual blitz already being wielded.
    	local ok_slot, wielded = pcall(_wielded_slot_body, ctx.unit)
    	if ok_slot and wielded == "slot_grenade_ability" then
    		mod._skill_stat_rate_bump("heal_manual_blitz", mt, 0.5)
    		return
    	end
    	-- Only the Medicae/inject-ally build gets this automation. The cached profile is
    	-- still the cheap first gate, but verify the live rule before synthesizing input so a
    	-- stale build cache can never arm the wrong Servo-Skull variant.
    	if mod._build_profile_unit ~= ctx.unit or not mod._build_medicae then
    		mod._skill_stat_rate_bump("heal_no_build", mt, 1.0)
    		return
    	end
    	local te = ScriptUnit.has_extension(ctx.unit, "talent_system")
    	if not te or not te:has_special_rule(special_rules.cryptic_servo_skull_inject_ally) then
    		mod._skill_stat_rate_bump("heal_no_rule", mt, 1.0)
    		return
    	end
    	local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
    	if not ae then
    		mod._skill_stat_rate_bump("heal_no_ability", mt, 1.0)
    		return
    	end
    	local spawner = ScriptUnit.has_extension(ctx.unit, "companion_spawner_system")
    	local skull = spawner and spawner:spawned_unit_lookup(special_rules.cryptic_servo_skull_inject_ally)
    	if not skull or not ALIVE[skull] then
    		mod._skill_stat_rate_bump("heal_no_skull", mt, 1.0)
    		return
    	end
    	local ok_ch, charges = pcall(ae.remaining_ability_charges, ae, "grenade_ability")
    	if not ok_ch or not charges or charges <= 0 then
    		mod._skill_stat_rate_bump("heal_no_charge", mt, 0.5)
    		return
    	end
    	-- Fatshark's Medicae validator requires the skull to be exactly in `following`. If
    	-- our own auto-attack currently has it shooting, detect a genuine help target without
    	-- the state gate, cancel the companion-order tag, and let Medicae take priority. This
    	-- runs only after confirming an actual Medicae charge exists.
    	local st = mod._skull_state
    	if st and st ~= STATES.following then
    		if st == STATES.following_shooting or st == STATES.following_shooting_ability then
    			local pre = _heal_preempt_candidate(ctx)
    			if pre then
    				mod._skill_stat_rate_bump("heal_preempt_busy", mt, 0.5)
    				_preempt_skull_attack_order(t, ctx, "Medicae")
    			end
    		end
    		mod._skill_stat_rate_bump("heal_skull_busy", mt, 0.5)
    		return
    	end
    	local ally, saw_help, validator_reject, distance_reject = _heal_auto_candidate(ctx, ae, skull)
    	if not ally then
    		if not saw_help then
    			mod._skill_stat_rate_bump("heal_no_help", mt, 0.5)
    		elseif validator_reject then
    			mod._skill_stat_rate_bump("heal_validator_reject", mt, 0.5)
    		elseif distance_reject then
    			mod._skill_stat_rate_bump("heal_distance_reject", mt, 0.5)
    		else
    			mod._skill_stat_rate_bump("heal_no_candidate", mt, 0.5)
    		end
    		_clear_skull_skill_preempt("Medicae")
    		return
    	end
    	mod._skill_stat_candidate("heal", ally, mt)
    	-- A revive is high value. V4.4.17 trims only the PRE-START reservation so Medicae
    	-- can seize a legal rescue window sooner; the release gate still re-checks live threats.
    	if not mod._sd_can_start_skill("heal", CFG.HEAL_SMARTDEFENSE_START_BUDGET) then
    		mod._skill_stat_rate_bump("heal_sd_reject", mt, 0.5)
    		return
    	end
        local order_inv = ScriptUnit.has_extension(ctx.unit,"unit_data_system"):read_component("inventory")
        mod._order_start_slot = order_inv and order_inv.wielded_slot
    	mod._heal_auto_target = ally
    	mod._heal_clear_view_restore()
    	_clear_skull_skill_preempt("Medicae")
    	mod._heal_auto_stage = "press"
    	mod._sd_skill_committed("heal", CFG.HEAL_SMARTDEFENSE_START_BUDGET)
    	mod._heal_auto_started_t = mt
    	mod._heal_auto_hold_until = 0
    	mod._heal_no_candidate_since = nil
    	mod._skill_trace_start("heal", "valid-medicae-candidate", ally,
    		_fmt("charges=%s skull_state=%s start_budget=0.55; release safety remains live", tostring(charges), tostring(mod._skull_state)))
    	_dbg(t, "full-auto heal: ally needs help - synthesizing Medicae-skull blitz press")
    end

    -- Purgator restore is a finite transaction, never a loop. We capture the weapon once
    -- before the Blitz press, decide ONE restore target, and at most send two normal wield
    -- inputs. No inventory component is written by the mod.
    function mod._flame_clear_restore_context()
    	mod._flame_prev_slot = nil
    	mod._flame_restore_slot = nil
    	mod._flame_restore_pending = false
    	mod._flame_restore_attempts = 0
    	mod._flame_restore_next_t = 0
    	mod._flame_restore_deadline = 0
    end

    function mod._flame_capture_restore(ctx)
    	mod._flame_clear_restore_context()
    	local ude = ctx and ctx.unit and ScriptUnit.has_extension(ctx.unit, "unit_data_system")
    	local inv = ude and ude:read_component("inventory")
    	local slot = inv and inv.wielded_slot
    	mod._flame_prev_slot = slot
    	if slot == "slot_primary" then
    		mod._flame_restore_slot = "slot_primary"
    		return
    	end
    	if slot == "slot_secondary" then
    		local weapon = ude and ude:read_component("slot_secondary")
    		local clip = 0
    		if weapon then
    			local ok_clip, live_clip = pcall(mod._AUTO_F_AMMO.current_ammo_in_clips, weapon)
    			clip = ok_clip and live_clip or 0
    		end
    		local reloading = mod._purgator_reload_active(ctx.unit)
    		mod._flame_restore_slot = clip > 0 and not reloading and "slot_secondary" or "slot_primary"
    		return
    	end
    	-- Purgator should normally start from a weapon. If another slot is somehow active,
    	-- primary melee is the deterministic safe fallback rather than a swap ping-pong.
    	mod._flame_restore_slot = "slot_primary"
    end

    function mod._flame_schedule_restore()
    	local slot = mod._flame_restore_slot
    	if slot ~= "slot_primary" and slot ~= "slot_secondary" then return end
    	mod._flame_restore_pending = true
    	mod._flame_restore_attempts = 0
    	mod._flame_restore_next_t = _main_now()
    	mod._flame_restore_deadline = _main_now() + CFG.FLAME_RESTORE_DEADLINE
    end

    -- V4.5 Medicae uses commit-only "tiny transaction" view ownership. The camera moves
    -- only after every non-camera launch guard is already green; native lock then gets a
    -- tiny bounded confirmation window. Manual camera input always wins.
    function mod._heal_clear_view_restore()
    	mod._heal_view_saved_yaw = nil
    	mod._heal_view_saved_pitch = nil
    	mod._heal_view_owned_yaw = nil
    	mod._heal_view_owned_pitch = nil
    	mod._heal_view_restore_pending = false
    	mod._heal_view_restore_t = 0
    	mod._heal_view_assist_used = false
    	mod._heal_view_commit_deadline = 0
    	mod._heal_view_commit_target = nil
    	mod._heal_view_commit_confirmed = false
        mod._heal_v46_lock_lost = nil
    	mod._heal_snap_input_seq = 0
    end

    function mod._heal_arm_view_restore(delay)
    	if mod._heal_view_saved_yaw == nil or mod._heal_view_saved_pitch == nil then return end
    	mod._heal_view_restore_pending = true
    	mod._heal_view_restore_t = _main_now() + (tonumber(delay) or CFG.HEAL_VIEW_RESTORE_DELAY)
    end

    function mod._heal_restore_view(self)
    	if not mod._heal_view_restore_pending then return end
    	if _main_now() < (mod._heal_view_restore_t or 0) then return end
    	local o = self and self._orientation
    	if not o or o.yaw == nil or o.pitch == nil then
    		mod._heal_clear_view_restore()
    		return
    	end
    	local sy, sp = mod._heal_view_saved_yaw, mod._heal_view_saved_pitch
    	if sy ~= nil and sp ~= nil then
    		-- Restore exactly unless the player supplied a NEW physical look sample after the
    		-- commit. Engine-side camera settling is not user intent and must not strand the
    		-- view at the temporary Medicae snap.
    		if (tonumber(mod._physical_look_seq) or 0) <= (tonumber(mod._heal_snap_input_seq) or 0) then
    			o.yaw = sy
    			o.pitch = sp
    			mod._skill_stat_bump("heal_snap_restore")
    		end
    	end
    	mod._heal_clear_view_restore()
    end

    function mod._flame_clear_view_restore()
    	mod._flame_view_saved_yaw = nil
    	mod._flame_view_saved_pitch = nil
    	mod._flame_view_owned_yaw = nil
    	mod._flame_view_owned_pitch = nil
    	mod._flame_view_restore_pending = false
    	mod._flame_view_restore_t = 0
    	mod._flame_snap_commit_pending = false
    	mod._flame_snap_commit_deadline = 0
    	mod._flame_snap_input_seq = 0
    end

    function mod._flame_arm_view_restore(delay)
    	if mod._flame_view_saved_yaw == nil or mod._flame_view_saved_pitch == nil then return end
    	mod._flame_view_restore_pending = true
    	mod._flame_view_restore_t = _main_now() + (tonumber(delay) or CFG.FLAME_VIEW_RESTORE_DELAY)
    end

    function mod._flame_restore_view(self)
    	if not mod._flame_view_restore_pending then return end
    	if _main_now() < (mod._flame_view_restore_t or 0) then return end
    	local o = self and self._orientation
    	if not o or o.yaw == nil or o.pitch == nil then
    		mod._flame_clear_view_restore()
    		return
    	end
    	local sy, sp = mod._flame_view_saved_yaw, mod._flame_view_saved_pitch
    	if sy ~= nil and sp ~= nil then
    		-- Physical look input is the sole ownership signal. Darktide may settle yaw/pitch
    		-- after the temporary snap; that engine motion must not suppress restoration.
    		if (tonumber(mod._physical_look_seq) or 0) <= (tonumber(mod._flame_snap_input_seq) or 0) then
    			o.yaw = sy
    			o.pitch = sp
    			mod._skill_stat_bump("flame_snap_restore")
    		end
    	end
    	mod._flame_clear_view_restore()
    end

    function _flame_auto_cancel(retry_delay, native_finished_or_manual)
    	if mod._flame_auto_stage == "hold" and not native_finished_or_manual then mod._order_cancel_begin("flame") end
    	if mod._flame_view_saved_yaw ~= nil then
    		mod._flame_arm_view_restore(CFG.FLAME_VIEW_RESTORE_DELAY)
    	end
    	mod._flame_auto_stage = nil
    	mod._flame_auto_started_t = 0
    	mod._flame_auto_hold_until = 0
    	mod._flame_commit_deadline = 0
    	mod._flame_input_lock = false
    	mod._flame_owned_yaw = nil
    	mod._flame_owned_pitch = nil
    	mod._flame_auto_target = nil
    	mod._flame_auto_point = nil
    	mod._flame_preaim_target = nil
    	mod._flame_preaim_point = nil
    	mod._flame_aligned_since = nil
    	mod._flame_auto_mode = nil
    	mod._flame_auto_skull = nil
    	mod._flame_mode_toggle_sent_t = -100
    	mod._flame_mode_toggle_tries = 0
    	mod._flame_mode_wait_started_t = 0
    	mod._flame_equip_retry_t = -100
    	mod._flame_equip_retry_tries = 0
    	mod._launch_flame = nil
    	_clear_skull_skill_preempt("Purgator")
    	local delay = retry_delay or 0
    	if delay > 0 then
    		mod._flame_auto_next_t = math.max(mod._flame_auto_next_t or 0, _main_now() + delay)
    	end
    end

    function _flame_fail_current(retry_delay, skip_delay, trace_reason)
    	local target = mod._flame_auto_target or mod._flame_preaim_target
    	if mod._flame_auto_stage then
    		mod._skill_trace_end("flame", "CANCEL", trace_reason or "fail-current",
    			_fmt("target=%s retry=%.2f skip=%.2f", tostring(target or "-"), tonumber(retry_delay) or 0, tonumber(skip_delay) or 0))
    	end
    	if target and HEALTH_ALIVE[target] and (skip_delay or 0) > 0 then
    		mod._flame_skip[target] = _main_now() + skip_delay
    	end
    	mod._flame_schedule_restore()
    	_flame_auto_cancel(retry_delay)
    end

    -- Public handshake consumed by SmartDefense. Companion orders are not blocked; only a
    -- local-player-consuming active skill can be released for a truly immediate hit/disable.
    function mod.smartdefense_skill_state()
        if mod._order_cancel then
            return {kind="cancel",stage="native-cancel",input_lock=true,abort_lead=0.045,
                restore_lead=0.15,remaining=math.max(0,mod._order_cancel.deadline-_main_now())}
        end
    	local now = _main_now()
    	if mod._flame_auto_stage then
    		local hold = mod._flame_auto_stage == "hold"
    		return {
    			kind = "flame",
    			stage = mod._flame_auto_stage,
    			input_lock = mod._flame_input_lock == true,
    			abort_lead = 0.045,
    			-- SmartDefense never performs this swap itself. This is only the lead time it
    			-- must reserve for SmartPet's finite normal-input restore before a melee block can exist.
    			restore_lead = hold and (CFG.FLAME_RESTORE_RETRY + CFG.FLAME_EQUIP_ESTIMATE + 0.04) or 0.12,
    			remaining = math.max(0, (mod._flame_commit_deadline or now) - now),
    		}
    	end
    	if mod._heal_auto_stage then
    		return {
    			kind = "heal",
    			stage = mod._heal_auto_stage,
    			abort_lead = 0.045,
    			-- Medicae release returns through the vanilla Blitz/action path. Reserve a short
    			-- runtime handoff window; SmartDefense still does not synthesize a weapon swap.
    			restore_lead = mod._heal_auto_stage == "hold" and 0.22 or 0.08,
    			remaining = math.max(0, (mod._heal_auto_hold_until or now) - now),
    		}
    	end
    	if mod._base_skill_auto_stage then
    		return {
    			kind = "base",
    			stage = mod._base_skill_auto_stage,
    			abort_lead = 0.035,
    			restore_lead = 0,
    			remaining = 0.05,
    		}
    	end
    	return nil
    end


end
