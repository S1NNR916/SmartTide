-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 7407-8410
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _autotag_forget_automatic_order = shared._autotag_forget_automatic_order
    local _autotag_note_automatic_order = shared._autotag_note_automatic_order
    local _base_skill_auto_cancel = shared._base_skill_auto_cancel
    local _ctx = shared._ctx
    local _dbg = shared._dbg
    local _dbg_slow = shared._dbg_slow
    local _flame_auto_cancel = shared._flame_auto_cancel
    local _flame_fail_current = shared._flame_fail_current
    local _flame_unbox_point = shared._flame_unbox_point
    local _fmt = shared._fmt
    local _heal_auto_cancel = shared._heal_auto_cancel
    local _main_now = shared._main_now
    local _now = shared._now
    local _opt = shared._opt
    local _read_camera = shared._read_camera
    local _read_real_input = shared._read_real_input
    local _revive_prio = shared._revive_prio
    local _seen_geometry_blocked = shared._seen_geometry_blocked
    local _think = shared._think
    local mod = shared.mod
    mod._order_legacy_get = function(func, self, action_name)
    	-- SmartDefense owns defensive movement/F when enabled. Keep this legacy _get path only
    	-- as a compatibility fallback when SmartDefense is disabled; otherwise both mods could
    	-- synthesize the same dodge/slide/Voltaic edge in one frame.
    	if mod._smartdefense_active() and (action_name == "move" or action_name == "sprint"
    		or action_name == "sprinting" or action_name == "crouch" or action_name == "dodge"
    		or action_name == "combat_ability_pressed") then
    		return func(self, action_name)
    	end
    	-- V4.1.5: real movement always wins. If the player is NOT steering during a last-
    	-- resort hard-disabler window, a short precomputed lateral vector may be supplied so
    	-- the emergency dodge actually has a strafe direction instead of silently doing nothing.
    	if action_name == "move" then
    		local out = func(self, action_name)
    		if out ~= nil then
    			local x, y = out.x or 0, out.y or 0
    			local cached = mod._move_input
    			if type(cached) ~= "table" then
    				cached = {}
    				mod._move_input = cached
    			end
    			cached.x, cached.y = x, y
    			mod._move_input_t = _main_now()
    			if math.abs(x) + math.abs(y) >= 0.2 then
    				return out
    			end
    		end
    		if mod._dodge_move_override and _main_now() <= (mod._dodge_move_until or 0) then
    			return mod._dodge_override_vector()
    		end
    		if mod._dodge_move_override and _main_now() > (mod._dodge_move_until or 0) then
    			mod._dodge_move_override = nil
    		end
    		return out
    	end
    	local slide_now = _main_now()
    	if (action_name == "sprint" or action_name == "sprinting") and slide_now <= (mod._slide_hold_until or 0) then
    		local real = _read_real_input(self, action_name)
    		if real then return real end
    		return true
    	end
    	if action_name == "crouch" and mod._slide_request then
    		local real = _read_real_input(self, action_name)
    		if real then mod._slide_request = false; return real end
    		if slide_now - (mod._slide_request_t or 0) <= CFG.SLIDE_REQUEST_TIMEOUT then
    			mod._slide_request = false
    			return true
    		end
    		mod._slide_request = false
    	end
    	if action_name == "dodge" and mod._dodge_request then
    		local real = _read_real_input(self, action_name)
    		if real then mod._dodge_request = false; return real end
    		if _main_now() - (mod._dodge_request_t or 0) <= CFG.DODGE_REQUEST_TIMEOUT then
    			mod._dodge_request = false
    			return true
    		end
    		mod._dodge_request = false
    	end
    	-- Smart Auto-F uses the same normal input path as a real Voltaic Expander/Emitter
    	-- press. The live input is read first, so a physical F always wins and cancels the
    	-- synthetic request instead of producing a duplicate edge.
    	if action_name == "combat_ability_pressed" and (mod._auto_f_request or (mod._v47_fallback_gate and mod._v47_fallback_gate.pending)
            or mod._auto_doctrine_pending or mod._auto_doctrine_receipt) then
    		local real = _read_real_input(self, action_name)
            local c = _ctx()
            if real==true then mod._auto_doctrine_physical_input(self,real) end
            if mod._v47_fallback_gate and mod._v47_fallback_gate.pending then
                mod._v47_f_fallback_input(_main_now(),c and c.unit,self,real)
            end
            if not mod._auto_f_request then return func(self,action_name) end
    		if real == nil then
    			mod._auto_f_cancel(CFG.AUTO_F_RETRY)
    			return func(self, action_name)
    		end
    		if real then
    			mod._auto_f_cancel(0)
    			mod._auto_f_next_t = _main_now() + CFG.AUTO_F_POST_FIRE_LOCK
    			return real
    		end
    		if not c or not mod._v45_fallback_allowed(mod._auto_f_last_reason, c.unit) then
    			mod._auto_f_cancel(CFG.AUTO_F_RETRY)
    			return func(self, action_name)
    		end
            mod._v47_fallback_emitted(mod._auto_f_last_reason,self)
    		mod._auto_f_request = false
    		mod._auto_f_request_t = 0
    		mod._auto_f_next_t = _main_now() + CFG.AUTO_F_POST_FIRE_LOCK
    		return true
    	end
        if mod._skull_cast_receipt and (action_name == "grenade_ability_pressed" or action_name == "grenade_ability_hold")
            and _read_real_input(self, action_name) == true then
            mod._skull_cast_manual()
        end
    	-- FULL AUTO base Servo-Skull empowerment. The vanilla base template is a one-frame
    	-- grenade_ability_pressed action, so unlike Medicae/Purgator there is deliberately
    	-- no synthetic hold. A real player press cancels automation and passes through.
    	if action_name == "grenade_ability_pressed" and mod._base_skill_auto_stage == "press" then
    		local real = _read_real_input(self, action_name)
    		if real == nil then
    			mod._skill_trace_end("base", "CANCEL", "input-unavailable")
    			_base_skill_auto_cancel(CFG.BASE_SKILL_AUTO_RETRY)
    			return func(self, action_name)
    		end
    		if real then
    			mod._skill_trace_end("base", "CANCEL", "manual-player-input")
    			_base_skill_auto_cancel(0)
    			return real
    		end
            local target = mod._base_skill_last_target
            local eligible = target == mod._current_target and mod._sd_release_safe("base", 0.22)
                and _read_real_input(self, "grenade_ability_hold") == false
            local emitted = eligible and mod._skull_base_emit(_ctx(), target)
            _base_skill_auto_cancel(emitted and 0 or CFG.BASE_SKILL_AUTO_RETRY)
            if not emitted then
                mod._skill_trace_end("base", "CANCEL", "native-admission-changed")
                return func(self, action_name)
            end
            mod._skill_trace_phase("base", "PRESS", "native-receipt-pending")
            return true
    	end
    	-- FULL AUTO Medicae-skull. This deliberately mirrors the proven Detonation input
    	-- synthesis below: a real key press/hold always wins, otherwise one synthetic press
    	-- raises the blitz and a synthetic hold lasts until the normal heal targeting code
    	-- reports a solid game lock (_launch_heal), at which point returning false releases
    	-- the ability exactly like the player letting go of the key.
    	if action_name == "grenade_ability_pressed" and mod._heal_auto_stage == "press" then
    		local real = _read_real_input(self, action_name)
    		if real == nil then
    			mod._skill_trace_end("heal", "CANCEL", "input-unavailable")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return func(self, action_name)
    		end
    		if real then
    			mod._skill_trace_end("heal", "CANCEL", "manual-player-input")
    			_heal_auto_cancel(0, true)
    			return real
    		end
            if not mod._order_note_start18('heal') then
                _heal_auto_cancel(CFG.HEAL_AUTO_RETRY,true)
                return func(self,action_name)
            end
    		mod._heal_auto_stage = "hold"
    		mod._heal_auto_hold_until = _main_now() + CFG.HEAL_AUTO_HOLD_TIMEOUT
    		mod._skill_trace_phase("heal", "HOLD", "press-consumed/waiting-target-lock",
    			_fmt("timeout=%.2f (bounded auto-rescue hold)", CFG.HEAL_AUTO_HOLD_TIMEOUT))
    		return true
    	end
    	if action_name == "grenade_ability_hold" and mod._heal_auto_stage == "hold" then
    		local real = _read_real_input(self, action_name)
    		if real == nil then
    			mod._skill_trace_end("heal", "CANCEL", "hold-input-unavailable")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return func(self, action_name)
    		end
    		if real then
    			-- Player took over while automation was aiming. Do not suppress their hold.
    			mod._skill_trace_end("heal", "CANCEL", "manual-player-hold")
    			_heal_auto_cancel(0, true)
    			return real
    		end
            if not mod._order_aim_is_current18('heal',true) then
                _heal_auto_cancel(CFG.HEAL_AUTO_RETRY,true)
                return func(self,action_name)
            end
            if mod._launch_heal then
                if not mod._order_aim_is_current18('heal') then return true end
                local ok_release, ready = pcall(mod._order_heal_release_ready)
                if not ok_release or not ready or not mod._skull_cast_release("heal") then
                    mod._skill_trace_end("heal","CANCEL","release-target-no-longer-valid")
                    _heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
                    return false -- wrapper replaces this with HOLD + native cancel, not release
                end
    			mod._skill_trace_end("heal", "RELEASE", "target-lock+smartdefense-safe")
    			if mod._heal_view_saved_yaw ~= nil then
    				mod._skill_stat_bump("heal_snap_release")
    				mod._heal_arm_view_restore(CFG.HEAL_VIEW_RESTORE_DELAY)
    			end
    			mod._launch_heal = nil
                mod._order_forget_aim18('heal')
    			mod._heal_auto_stage = nil
    			mod._heal_auto_started_t = 0
    			mod._heal_auto_hold_until = 0
    			mod._heal_auto_target = nil
    			mod._heal_no_candidate_since = nil
    			mod._heal_auto_next_t = _main_now() + 0.75
    			return false
    		end
    		if mod._skull_state ~= nil and mod._skull_state == STATES.inject_ally then
    			mod._skill_trace_end("heal", "CANCEL", "companion-busy-before-owned-release")
    			_heal_auto_cancel(0.75)
    			return true
    		end
    		if _main_now() < (mod._heal_auto_hold_until or 0) then
    			return true
    		end
    		mod._skill_trace_end("heal", "CANCEL", "hold-timeout", _fmt("limit=%.2f", CFG.HEAL_AUTO_HOLD_TIMEOUT))
    		_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    		return false
    	end
    	-- V4.1.9 Purgator smart fire-mode selection. Vanilla switches between the focused
    	-- cone and rotating circle with Primary Action while the Blitz is being aimed. We use
    	-- that same input path rather than mutating replicated state. Physical Primary Action
    	-- always wins and disables smart mode for the current cast.
    	if action_name == "action_one_pressed" and mod._flame_auto_stage == "hold"
    		and _opt("flame_smart_mode", true) and mod._flame_auto_mode then
    		local real = _read_real_input(self, action_name)
    		if real == nil then
    			return func(self, action_name)
    		end
    		if real then
    				mod._flame_auto_mode = nil
    				return real
    		end
    		local current = mod._flame_current_type(mod._flame_auto_skull)
    		local mt = _main_now()
    		if current and current ~= mod._flame_auto_mode
    			and mt - (mod._flame_mode_toggle_sent_t or -100) >= CFG.FLAME_MODE_RETRY
    			and (mod._flame_mode_toggle_tries or 0) < 3 then
    			mod._flame_mode_toggle_sent_t = mt
    			mod._flame_mode_toggle_tries = (mod._flame_mode_toggle_tries or 0) + 1
    			if (mod._flame_mode_wait_started_t or 0) <= 0 then
    				mod._flame_mode_wait_started_t = mt
    			end
    			return true
    		end
    	end

    	-- FULL AUTO Purgator/flamethrower skull. Real input wins exactly like the
    	-- Medicae and mastiff-Detonation paths. The synthetic hold ends only after the
    	-- orientation hook confirms aim, the desired vanilla fire mode, and the game's
    	-- ground-position lock.
    	if action_name == "grenade_ability_pressed" and mod._flame_auto_stage == "press" then
    		local real = _read_real_input(self, action_name)
    		if real == nil then
    			mod._skill_trace_end("flame", "CANCEL", "input-unavailable")
    			_flame_auto_cancel(CFG.FLAME_AUTO_RETRY)
    			return func(self, action_name)
    		end
    		if real then
    			mod._skill_trace_end("flame", "CANCEL", "manual-player-input")
    			mod._flame_clear_restore_context()
    			_flame_auto_cancel(0, true)
    			return real
    		end
            if not mod._order_note_start18('flame') then
                _flame_auto_cancel(CFG.FLAME_AUTO_RETRY,true)
                return func(self,action_name)
            end
    		mod._flame_auto_stage = "hold"
    		local now_hold = _main_now()
    		local commit_deadline = (mod._flame_commit_deadline or 0) > now_hold
    			and mod._flame_commit_deadline or (now_hold + CFG.FLAME_COMMIT_BUDGET)
    		mod._flame_auto_hold_until = math.min(now_hold + CFG.FLAME_AUTO_HOLD_TIMEOUT, commit_deadline)
    		mod._flame_mode_wait_started_t = _main_now()
    		mod._flame_mode_toggle_sent_t = -100
    		mod._flame_mode_toggle_tries = 0
    		mod._skill_trace_phase("flame", "HOLD", "press-consumed/waiting-aim-position-mode",
    			_fmt("hold_deadline=%.3f commit_deadline=%.3f", tonumber(mod._flame_auto_hold_until) or 0, tonumber(mod._flame_commit_deadline) or 0))
    		return true
    	end
    	if action_name == "grenade_ability_hold" and mod._flame_auto_stage == "hold" then
    		local real = _read_real_input(self, action_name)
    		if real == nil then
    			mod._skill_trace_end("flame", "CANCEL", "hold-input-unavailable")
    			_flame_auto_cancel(CFG.FLAME_AUTO_RETRY)
    			return func(self, action_name)
    		end
    		if real then
    			mod._skill_trace_end("flame", "CANCEL", "manual-player-hold")
    			mod._flame_clear_restore_context()
    			_flame_auto_cancel(0, true)
    			return real
    		end
            if not mod._order_aim_is_current18('flame',true) then
                _flame_auto_cancel(CFG.FLAME_AUTO_RETRY,true)
                return func(self,action_name)
            end
    		if mod._launch_flame then
                if not mod._order_aim_is_current18('flame') then return true end
    			if not mod._flame_smart59_final_allowed() or not mod._skull_cast_release("flame") then
    				_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "shared-reserve-final-check")
    				return true -- native RMB cancellation wrapper owns the hold, never release-to-cast
    			end
    			mod._skill_trace_end("flame", "RELEASE", "aim+position+mode+smartdefense-safe")
    			if mod._flame_view_saved_yaw ~= nil then
    				mod._skill_stat_bump("flame_snap_release")
    			end
    			mod._flame_debug_begin()
    			mod._launch_flame = nil
    			mod._flame_clear_restore_context()
    			_flame_auto_cancel(0.75, true)
    			return false
    		end
    		if mod._skull_state == STATES.flamethrower or mod._skull_state == STATES.flamethrower_shooting then
    			mod._skill_trace_end("flame", "CANCEL", "companion-busy-before-owned-release")
    			mod._flame_clear_restore_context()
    			_flame_auto_cancel(0.75)
    			return true
    		end
    		if _main_now() < (mod._flame_auto_hold_until or 0) then
    			return true
    		end
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "input-hold-timeout")
    		return false
    	end

    	if action_name == "grenade_ability_hold" and mod:get("heal_block_second")
    		and mod._skull_state ~= nil and mod._skull_state == STATES.inject_ally then
            if _read_real_input(self,action_name)==true then return true end
    		mod._launch_heal = nil
    		local t0 = _now()
    		if t0 then
    			_dbg(t0, "second heal order blocked: skull is still reviving an ally (inject_ally)")
    		end
    		return false
    	end
    	if action_name == "grenade_ability_hold" and (mod._launch_heal or mod._suppress_hold) then
    		local held = _read_real_input(self, action_name)
    		if held == nil then
    			return func(self, action_name)
    		end
    		if not held then
    			mod._launch_heal = nil
    			mod._suppress_hold = false
    			return func(self, action_name)
    		end
    		mod._launch_heal = nil
    		mod._suppress_hold = true
    		return false
    	end
        if mod._det_stage and (action_name=="grenade_ability_pressed" or action_name=="grenade_ability_hold") then
            local real=_read_real_input(self,action_name)
            local other=action_name=="grenade_ability_pressed" and "grenade_ability_hold" or "grenade_ability_pressed"
            local other_real=_read_real_input(self,other)
            local sample=mod._det_input146(self,action_name,_main_now(),real,other_real)
            if sample~=nil then return sample end
            if real~=nil then return real end
            return func(self,action_name)
        end
    	if action_name ~= "smart_tag" or not mod._pending_order then
    		return func(self, action_name)
    	end
    	local out = _read_real_input(self, action_name)
    	if out == nil then
    		return func(self, action_name)
    	end
    	if out then
    		mod._pending_order = nil
    		return out
    	end
        local t0 = _now()
        local player, player_unit, targeting, manager, generation = _pet_targeting_context()
    	local pending = mod._pending_order
        if not t0 or not targeting or not pending then return func(self, action_name) end
    	mod._pending_order = nil
    	mod._pending_stale = 0
    	if t0 > pending.expire_t or not HEALTH_ALIVE[pending.unit] then
            _dbg(t0, "pending order dropped (expired or target died before the input poll)")
    		return func(self, action_name)
    	end
        local compat = get_mod("DT13Compat")
        local sts = compat and compat.smarttag_system5 and compat.smarttag_system5()
    	if not sts then
    		return func(self, action_name)
    	end
        local automatic = pending.source == "auto"
        if automatic then
            local baseline=compat.smarttag_snapshot35 and compat.smarttag_snapshot35(pending.unit,sts)
            if not baseline then return func(self,action_name) end
            local target_ext=compat.smarttag_extension5(pending.unit)
            local known,capacity=compat.smarttag_call5(target_ext,"can_add_tag")
            local template_known,template=compat.smarttag_call5(target_ext,"contextual_tag_template",player_unit,true)
            if not known or capacity~=true or not template_known
                or not compat.smarttag_group_room35(player_unit,sts,template) then return func(self,action_name) end
            for _,entry in pairs(baseline.by_id) do
                if not entry.owner or entry.group=="double_tag" or entry.marker=="unit_threat_companion" then
                    return func(self,action_name)
                end
            end
        end
        local skull_auto = automatic and mod._companion_kind == KIND_SKULL
        local command = skull_auto and mod._pet_skull_tag_before(pending, player_unit, sts, generation)
        if skull_auto and not mod._pet_skull_tag_revalidate5(command) then
            mod._pet_skull_tag_after(command, false)
            return func(self, action_name)
        end
    	local td = targeting._targeting_data
    	local saved_aim = td and td.unit
    	if td then
    		td.unit = pending.unit
    	end
    	-- Tell AutoTag_Survey about automatic orders only. The mark is written BEFORE
    	-- the call because on the host SmartTag.init is synchronous inside this function.
    	if pending.source == "auto" then
    		_autotag_note_automatic_order(pending.unit)
    	end
        local ok, err
        if type(sts.set_contextual_unit_tag) == "function" then
            if not automatic then
                local autotag = get_mod("AutoTag_Survey")
                if autotag and type(autotag.smarttag_manual_boundary5) == "function" then autotag.smarttag_manual_boundary5() end
            end
            ok, err = pcall(sts.set_contextual_unit_tag, sts, player_unit, pending.unit, true)
        else
            ok, err = false, "MISSING_NATIVE_DISPATCH"
        end
        local t = _now()
        local live_player, _, live_targeting, live_manager, live_generation = _pet_targeting_context()
        if live_player ~= player or live_targeting ~= targeting or live_manager ~= manager then
            mod._pet_skull_tag_after(command, false)
            return func(self, action_name)
        end
    	if td and live_targeting._targeting_data == td and td.unit == pending.unit then
    		td.unit = saved_aim
    	end
        local order = mod._pet_skull_tag_after(command, ok and err ~= false)
        if not t or live_generation ~= generation then return func(self, action_name) end
    	if (not ok or err == false) and pending.source == "auto" then
    		_autotag_forget_automatic_order(pending.unit)
    	end
    	if ok and err ~= false then
            if pending.source == 'auto' and mod._pet_native_order_sent then
                local context = _ctx()
                if context then mod._pet_native_order_sent(pending, context, order) end
            end
            if pending.source == 'auto' then
                local core = get_mod("SmartCombatCore")
                local learning = core and core.smart_api and core.smart_api:learning()
                if learning and type(learning.pet_order) == "function" then
                    learning.pet_order(pending.unit, pending.name, pending.dist)
                end
            end
            local shared_core=get_mod('SmartCombatCore')
            if shared_core and shared_core.smart_api then
                shared_core.smart_api:publish('SmartPetCommander','companion',
                    {phase='order_sent',source=tostring(pending.source or 'unknown'),
                     target=tostring(pending.name or 'unknown'),
                     distance=tonumber(pending.dist),sent=true},.75,t)
            end
    		mod._n_sent = (mod._n_sent or 0) + 1
    		if t then
    			mod._last_order_t = t
    			_dbg(t, "order sent: %s (%.0fm, prio %d) - waiting for tag in _all_tags", tostring(pending.name), pending.dist or 0, pending.score or 0)
    		end
    		if mod:get("debug_enabled") and (mod._companion_kind ~= KIND_SKULL or order) then
    			mod._await_confirm = {
    				unit = pending.unit,
    				name = pending.name,
                    template = order and "servo_skull_enemy_companion_target" or nil,
                    baseline = order and order.baseline35 and order.baseline35.by_id or nil,
    				deadline_t = _main_now() + 0.6,
    			}
    		end
    		return false
    	end
    	if t then
    		_dbg(t, "order call failed: %s", err)
    	end
    	return func(self, action_name)
    end
    mod:hook(CLASS.InputService, "_get", mod._order_wrap_get)

    function _process_own_tags(all_tags, t)
    	local player = Managers.player:local_player_safe(1)
    	if not player then
    		return
    	end
    	for tag_id, tag in pairs(all_tags) do
    		local tagger = tag.tagger_player and tag:tagger_player()
    		if tagger == player then
    			local is_new = not mod._known_tags[tag_id]
    			mod._known_tags[tag_id] = true
    			local template = tag._template
    			local marker = template and template.marker_type
    			if is_new and t then
    				_dbg(t, "own tag appeared in _all_tags: %s (id %s)", tostring(marker), tostring(tag_id))
    			end
    			if mod._await_confirm then
    				local target = tag.target_unit and tag:target_unit()
    				if target == mod._await_confirm.unit and (not mod._await_confirm.template
                        or template and template.name == mod._await_confirm.template
                            and mod._await_confirm.baseline and mod._await_confirm.baseline[tag_id]==nil) then
    					if t then
    						_dbg(t, "ORDER TAG OBSERVED: %s tag on %s is in _all_tags", tostring(marker), tostring(mod._await_confirm.name))
    					end
    					mod._await_confirm = nil
    				end
    			end
    		end
    	end
    	for tag_id in pairs(mod._known_tags) do
    		if not all_tags[tag_id] then
    			mod._known_tags[tag_id] = nil
    			if t then
    				_dbg(t, "own tag removed from _all_tags (id %s)", tostring(tag_id))
    			end
    		end
    	end
    end

    mod:hook_safe(CLASS.SmartTagSystem, "update", function(self)
        local _, _, _, manager = _pet_targeting_context()
        if not manager or manager:system("smart_tag_system") ~= self then return end
    	_think()
    	local debug_on = mod:get("debug_enabled")
    	if not mod._await_confirm and not debug_on then
    		return
    	end
    	local tt = _now()
    	if debug_on and tt and tt - (mod._last_hb_t or -100) >= 5 then
    		mod._last_hb_t = tt
    		mod:info(string.format("[SmartPet] hb: companion=%s dh_near=%s dmf_update=%d think=%d queued=%d sent=%d", tostring(mod._companion_kind), tostring(mod._dh_near), mod._n_update or 0, mod._n_think or 0, mod._n_queued or 0, mod._n_sent or 0))
    	end
    	local all_tags = self._all_tags
    	if not all_tags then
    		return
    	end
    	local t = _now()
    	pcall(_process_own_tags, all_tags, t)
    	if mod._await_confirm and _main_now() > mod._await_confirm.deadline_t then
    		if t then
    			_dbg(t, "ORDER NOT CONFIRMED: no tag on %s appeared in _all_tags within 0.6s - game rejected/ignored the order", tostring(mod._await_confirm.name))
    		end
    		mod._await_confirm = nil
    	end
    end)

    function _step_angle(cur, want, max_step)
    	local dlt = (want - cur + PI) % TWO_PI - PI
    	dlt = math.clamp(dlt, -max_step, max_step)
    	return math.mod_two_pi(cur + dlt)
    end

    function _heal_lock_body(ude, ally)
    	local tf = ude:read_component("action_module_ability_target_finder")
    	return tf and tf.target_unit_1 == ally or false
    end

    function _heal_game_lock(ude, ally, unit)
    	local ok, locked = pcall(_heal_lock_body, ude, ally)
    	if ok then
    		return locked
    	end
    	local _, current, ext = _pet_targeting_context()
        if current ~= unit then return false end
    	local td = ext and ext._targeting_data
    	return td and td.unit == ally or false
    end

    function _heal_aim_body(self, snap_on, launch_on, main_dt)
    	local player = self._player
    	local unit = player and player.player_unit
    	if not unit or not ALIVE[unit] then
    		return
    	end
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local inv = ude and ude:read_component("inventory")
    	if not inv or inv.wielded_slot ~= "slot_grenade_ability" then
    		return
    	end
    	local t = _main_now()
    	if not mod._heal_wield_t or t - (mod._heal_wield_last or 0) > 0.25 then
    		mod._heal_wield_t = t
    		mod._heal_lock_ally = nil
    		mod._heal_lock_since = nil
            -- Keep unexpired automatic skips; a manual hold may retry immediately.
            mod._order_reliability.prune_heal_skips(mod._heal_skip, t, mod._heal_auto_stage ~= nil)
    	end
    	mod._heal_wield_last = t
    	local te = ScriptUnit.has_extension(unit, "talent_system")
    	if not te or not te:has_special_rule(special_rules.cryptic_servo_skull_inject_ally) then
    		if mod._heal_auto_stage == "hold" then
    			mod._skill_trace_end("heal", "CANCEL", "live-medicae-rule-missing")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    		end
    		return
    	end
    	local spawner = ScriptUnit.has_extension(unit, "companion_spawner_system")
    	local skull = spawner and spawner:spawned_unit_lookup(special_rules.cryptic_servo_skull_inject_ally)
    	if not skull or not ALIVE[skull] then
    		return
    	end
    	local ability_ext = ScriptUnit.has_extension(unit, "ability_system")
    	if not ability_ext then
    		return
    	end
    	local fp = self._first_person_component
    	local cam_pos = fp and fp.position
    	if not cam_pos then
    		return
    	end
    	local cos_half, cam_fwd
    	-- No-camera rule: automatic Medicae may choose only an ally already in the player's
    	-- forward view. The old 360-degree snap setting is deliberately capped and never turns
    	-- yaw/pitch; it remains in the menu only for backward-compatible saved profiles.
    	-- V4.5.18: Medicae is an instant order once a validated ally exists. Full-target
    	-- acquisition is therefore allowed; physical look input still cancels camera ownership.
    	local cone_angle = 360
    	if cone_angle < 360 then
    		local o = self._orientation
    		if o then
    			local cp = math.cos(o.pitch)
    			cam_fwd = Vector3(-cp * math.sin(o.yaw), cp * math.cos(o.yaw), math.sin(o.pitch))
    			cos_half = math.cos(math.rad(cone_angle * 0.5))
    		end
    	end
    	-- Candidates are tracked in two slots - best human and best bot - instead of a list,
    	-- so this runs allocation-free every frame the blitz is held. Highest class priority
    	-- wins, distance only breaks ties.
    	local ignore_bots = _opt("heal_ignore_bots", false)
    	local bots_last = _opt("heal_bots_last", true)
    	local best_h, best_h_prio, best_h_d
    	local best_b, best_b_prio, best_b_d
    	local n_candidates = 0
    	for _, p in pairs(Managers.player:players()) do
    		local tu = p.player_unit
    		if tu and tu ~= unit and HEALTH_ALIVE[tu] then
    			local is_bot = not p:is_human_controlled()
    			local skip_until = mod._heal_skip[tu]
    			if not (is_bot and ignore_bots) and not (skip_until and t < skip_until) then
    				local prio = _revive_prio(p)
    				if prio > 0 and (not mod._heal_auto_stage or mod._v45_medicae_allowed(tu))
                        and CompanionServoSkullAbility.validate_target_func_inject_ally_ability(tu, ability_ext, skull) then
    					local tp = mod._unit_root_position(tu)
    					if tp then
    						local in_cone = true
    						if cos_half then
    							local to_t = (tp + Vector3(0, 0, 0.5)) - cam_pos
    							local len = Vector3.length(to_t)
    							in_cone = len < 0.05 or Vector3.dot(cam_fwd, to_t / len) >= cos_half
    						end
    						local d = Vector3.distance(cam_pos, tp)
    						if in_cone and d <= CompanionServoSkullSettings.max_target_distance_range then
    							n_candidates = n_candidates + 1
    							if is_bot then
    								if not best_b_prio or prio > best_b_prio or prio == best_b_prio and d < best_b_d then
    									best_b, best_b_prio, best_b_d = tu, prio, d
    								end
    							elseif not best_h_prio or prio > best_h_prio or prio == best_h_prio and d < best_h_d then
    								best_h, best_h_prio, best_h_d = tu, prio, d
    							end
    						end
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
    	if not best then
    		-- V4.5: once a commit-only snap has happened, losing the candidate is not a reason
    		-- to leave the camera displaced for the normal 0.35 s grace. Restore immediately.
    		if mod._heal_view_commit_target ~= nil then
    			mod._skill_trace_end("heal", "CANCEL", "snap-candidate-lost")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return
    		end
    		if mod._heal_auto_stage == "hold" then
    			if not mod._heal_no_candidate_since then
    				mod._heal_no_candidate_since = t
    				mod._skill_trace_phase("heal", "HOLD", "no-current-valid-candidate",
    					_fmt("grace=%.2f", CFG.HEAL_CANDIDATE_LOST_GRACE))
    			elseif t - mod._heal_no_candidate_since >= CFG.HEAL_CANDIDATE_LOST_GRACE then
    				mod._skill_trace_end("heal", "CANCEL", "candidate-lost",
    					_fmt("grace=%.2f", CFG.HEAL_CANDIDATE_LOST_GRACE))
    				_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			end
    		end
    		return
    	end
    	mod._heal_no_candidate_since = nil

    	-- If the camera has already been committed to one ally, it may not silently migrate
    	-- to another. That would turn a commit snap into target search/chasing.
    	if mod._heal_view_commit_target ~= nil and best ~= mod._heal_view_commit_target then
    		mod._skill_trace_end("heal", "CANCEL", "snap-candidate-changed")
    		_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    		return
    	end

    	-- Priority can pick an ally the game's own targeting cannot lock (through a wall,
    	-- or too far for the reticle). Without this the revive would stall on them forever,
    	-- so after a moment that candidate is parked and the next one gets its turn.
    	local locked = _heal_game_lock(ude, best, unit)
    	if best ~= mod._heal_lock_ally then
    		mod._heal_lock_ally = best
    		mod._heal_lock_since = t
    	elseif locked then
    		mod._heal_lock_since = t
    	elseif mod._heal_view_commit_target == nil
    		and (n_candidates > 1 or mod._heal_auto_stage == "hold")
    		and t - (mod._heal_lock_since or t) > CFG.HEAL_LOCK_TIMEOUT then
    		mod._heal_skip[best] = t + CFG.HEAL_SKIP_TIME
    		mod._heal_lock_ally = nil
    		mod._heal_lock_since = nil
    		local tt = _now()
    		if tt then
    			_dbg(tt, "heal: no target lock on the top-priority ally within %.1fs - trying the next candidate", CFG.HEAL_LOCK_TIMEOUT)
    		end
    		return
    	end
    	local tpos
    	if Unit.has_node(best, "j_spine") then
    		tpos = Unit.world_position(best, Unit.node(best, "j_spine"))
    	else
    		local root = mod._unit_root_position(best)
    		tpos = root and root + Vector3(0, 0, 0.3) or nil
    	end
    	if not tpos then
    		return
    	end

    	-- V4.5 COMMIT-ONLY Medicae snap. No camera movement is used to discover a target.
    	-- The ally is already the live vanilla-valid top-priority candidate, stable, visible,
    	-- in <=10 degrees, the Blitz has been wielded long enough, and SmartDefense says the
    	-- release window is safe. Only then do we move the view once and give vanilla a tiny
    	-- lock-confirmation window. Failure restores/cancels immediately; there is no chasing.
    	if mod._heal_view_commit_target ~= nil then
    		local o = self._orientation
    		if not o or o.yaw == nil or o.pitch == nil then
    			mod._skill_trace_end("heal", "CANCEL", "snap-orientation-missing")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return
    		end
    		if (tonumber(mod._physical_look_seq) or 0) > (tonumber(mod._heal_snap_input_seq) or 0) then
    			mod._skill_trace_end("heal", "CANCEL", "snap-player-view-took-over",
    				_fmt("physical_look=true mag=%.5f", tonumber(mod._physical_look_mag) or 0))
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return
    		end
    		if not mod._sd_release_safe("heal", 0.10) then
    			mod._skill_trace_end("heal", "CANCEL", "snap-release-window-lost")
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return
    		end
            local lock_status, first_lock, reacquired = mod._order_reliability.heal_commit_status(mod, t, locked)
            if lock_status == "locked" then
                if first_lock then
                    mod._skill_trace_phase("heal", "HOLD", "snap-native-lock-confirmed")
                elseif reacquired then
                    mod._skill_stat_bump("heal_lock_reacquired")
                    mod._skill_trace_phase("heal", "HOLD", "snap-native-lock-reacquired")
                end
            elseif lock_status == "expired" then
    			mod._skill_stat_bump("heal_snap_no_confirm")
    			mod._skill_trace_end("heal", "CANCEL", "snap-no-native-lock",
    				_fmt("confirm_timeout=%.2f", CFG.HEAL_SNAP_CONFIRM_TIMEOUT))
    			_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    			return
    		else
    			mod._skill_trace_phase("heal", "HOLD", "snap-await-native-lock",
    				_fmt("confirm_left=%.3f", math.max(0, (mod._heal_view_commit_deadline or t) - t)))
    			return
    		end
    	end

    	if launch_on and mod._heal_auto_stage == "hold" and not locked and not mod._heal_view_assist_used
    		and t - (mod._heal_auto_started_t or t) >= CFG.HEAL_VIEW_ASSIST_DELAY
    		and t - (mod._heal_wield_t or t) >= CFG.HEAL_LAUNCH_MIN_WIELD
    		and best == mod._heal_lock_ally
    		and t - (mod._heal_lock_since or t) >= CFG.HEAL_VIEW_ASSIST_DELAY
    		and mod._sd_release_safe("heal", 0.10) then
    		local o = self._orientation
    		if o and o.yaw ~= nil and o.pitch ~= nil then
    			local to_t = tpos - cam_pos
    			local len = Vector3.length(to_t)
    			if len > 0.05 then
    				local dir = to_t / len
    				local cp = math.cos(o.pitch)
    				local current_fwd = Vector3(-cp * math.sin(o.yaw), cp * math.cos(o.yaw), math.sin(o.pitch))
    				local err = math.acos(math.clamp(Vector3.dot(current_fwd, dir), -1, 1))
    				if err <= CFG.HEAL_VIEW_ASSIST_MAX_ANGLE and _seen_geometry_blocked(cam_pos, tpos) == false then
    					mod._heal_view_saved_yaw = o.yaw
    					mod._heal_view_saved_pitch = o.pitch
    					local desired_pitch = math.asin(math.clamp(dir.z, -1, 1))
    					local desired_yaw = math.mod_two_pi(math.atan2(-dir.x, dir.y))
    					o.yaw = desired_yaw
    					o.pitch = math.clamp(desired_pitch, -PI * 0.499, PI * 0.499)
    					mod._heal_view_owned_yaw = o.yaw
    					mod._heal_view_owned_pitch = o.pitch
    					mod._heal_view_assist_used = true
    					mod._heal_view_commit_target = best
    					mod._heal_snap_input_seq = tonumber(mod._physical_look_seq) or 0
    					mod._heal_view_commit_deadline = t + CFG.HEAL_SNAP_CONFIRM_TIMEOUT
    					mod._heal_view_commit_confirmed = false
    					mod._skill_stat_bump("heal_snap_attempt")
    					mod._skill_trace_phase("heal", "HOLD", "commit-view-snap",
    						_fmt("angle=%.2fdeg max=180.00 confirm=%.2f", math.deg(err), CFG.HEAL_SNAP_CONFIRM_TIMEOUT))
    					return
    				end
    			end
    		end
    	end
    	if launch_on and not mod._suppress_hold then
    		if locked then
    			if mod._heal_aligned_ally ~= best or not mod._heal_aligned_last or t - mod._heal_aligned_last > 0.25 then
    				mod._heal_aligned_ally = best
    				mod._heal_aligned_since = t
    			end
    			mod._heal_aligned_last = t
    			if t - mod._heal_wield_t >= CFG.HEAL_LAUNCH_MIN_WIELD and t - mod._heal_aligned_since >= CFG.HEAL_LAUNCH_MIN_LOCK then
    				-- SmartDefense may hold a short, already-committed defensive window. Do not
    				-- throw away a ready revive for a distant/harmless threat, but also do not
    				-- release it into a hit that is due before the order can leave the player's hand.
    				-- The handshake is read-only; when the window clears, release happens immediately.
    				if mod._sd_release_safe("heal", 0.10) then
    					mod._skill_trace_phase("heal", "READY", "target-lock+smartdefense-safe")
    					mod._heal_auto_target = best
    					mod._launch_heal = true
    					mod._heal_aligned_ally = nil
    					mod._heal_aligned_since = nil
    					mod._heal_aligned_last = nil
    					local tt = _now()
    					if tt then
    						_dbg(tt, "heal auto-launch: game targeting locked the ally and SmartDefense release window is safe")
    					end
    				elseif mod._heal_view_commit_target ~= nil then
    					mod._skill_trace_end("heal", "CANCEL", "snap-release-window-lost-after-lock")
    					_heal_auto_cancel(CFG.HEAL_AUTO_RETRY)
    					return
    				else
    					mod._skill_trace_phase("heal", "HOLD", "smartdefense-release-window")
    					local tt = _now()
    					if tt then
    						_dbg_slow(tt, "heal: ally locked, holding only until the current committed defense window clears")
    					end
    				end
    			end
    		else
    			mod._skill_trace_phase("heal", "HOLD", "waiting-game-target-lock")
    			mod._heal_aligned_ally = nil
    			mod._heal_aligned_since = nil
    			mod._heal_aligned_last = nil
    			local tt = _now()
    			if tt then
    				_dbg_slow(tt, "heal: aiming at ally, waiting for the game's target lock (skull must be idle in 'following' and the reticle on the body)")
    			end
    		end
    	end
    end

    function _angle_error(a, b)
    	return math.abs((b - a + PI) % TWO_PI - PI)
    end

    function _flame_aim_body(self, main_dt)
    	if mod._flame_auto_stage ~= "hold" then
    		return
    	end
    	local target = mod._flame_auto_target
    	if not target or not HEALTH_ALIVE[target] then
    		mod._skill_trace_end("flame", "CANCEL", "target-lost")
    		_flame_auto_cancel(CFG.FLAME_AUTO_RETRY)
    		return
    	end
    	local player = self._player
    	local unit = player and player.player_unit
    	if not unit or not ALIVE[unit] then
    		mod._skill_trace_end("flame", "CANCEL", "local-player-invalid")
    		_flame_auto_cancel(CFG.FLAME_AUTO_RETRY)
    		return
    	end
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local inv = ude and ude:read_component("inventory")
    	local now_commit = _main_now()
    	if not inv or inv.wielded_slot ~= "slot_grenade_ability" then
    		local slot = inv and inv.wielded_slot or nil
    		-- V4.4.38: a device/minigame slot can consume the first synthetic Blitz edge.
    		-- Re-arm at most twice inside the ORIGINAL 1.5 s commit budget; never extend the
    		-- transaction and never spam the input parser. Physical input still wins in _get.
    		if slot == "slot_device" and (mod._flame_equip_retry_tries or 0) < CFG.FLAME_EQUIP_RETRY_MAX
    			and now_commit - (mod._flame_equip_retry_t or -100) >= CFG.FLAME_EQUIP_RETRY_INTERVAL
    			and now_commit + CFG.FLAME_EQUIP_RETRY_INTERVAL < (mod._flame_commit_deadline or 0) then
    			mod._flame_equip_retry_tries = (mod._flame_equip_retry_tries or 0) + 1
    			mod._flame_equip_retry_t = now_commit
    			mod._flame_auto_stage = "press"
    			mod._skill_trace_phase("flame", "HOLD", "retry-grenade-slot",
    				_fmt("slot=%s retry=%d/%d commit_left=%.3f", tostring(slot), mod._flame_equip_retry_tries,
    					CFG.FLAME_EQUIP_RETRY_MAX, math.max(0, (mod._flame_commit_deadline or now_commit) - now_commit)))
    			return
    		end
    		mod._skill_trace_phase("flame", "HOLD", "waiting-grenade-slot",
    			_fmt("slot=%s commit_left=%.3f", tostring(slot or "-"),
    				math.max(0, (mod._flame_commit_deadline or now_commit) - now_commit)))
    		return
    	end
    	if now_commit > (mod._flame_commit_deadline or 0) then
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "commit-deadline")
    		return
    	end
    	-- Input ownership begins only once the game's replicated inventory confirms the
    	-- Purgator Blitz is actually wielded. Before this point selection/equip is read-only
    	-- with respect to look/LMB/RMB.
    	mod._flame_input_lock = true
    	local te = ScriptUnit.has_extension(unit, "talent_system")
    	if not te or not te:has_special_rule(special_rules.cryptic_servo_skull_flamethrower) then
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "talent-rule-missing")
    		return
    	end
    	local fp = self._first_person_component
    	local cam_pos = fp and fp.position
    	local tpos = mod._flame_root_position(target)
    	local ground_point = _flame_unbox_point(mod._flame_auto_point)
    	if not cam_pos or not tpos or not ground_point then
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "aim-data-missing")
    		return
    	end
    	-- The target may move during the short equip/hold animation. Do not keep a stale
    	-- surface if it is no longer directly beside and on the same vertical layer as it.
    	local anchor_tolerance = mod._flame_auto_mode == "circle" and CFG.FLAME_ROTATE_ANCHOR_TOLERANCE or CFG.FLAME_CONE_ANCHOR_TOLERANCE
    	if math.abs(tpos.z - ground_point.z) > CFG.FLAME_TARGET_GROUND_Z_TOLERANCE
    		or mod._flame_horizontal_distance(tpos, ground_point) > anchor_tolerance then
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "target-moved-off-ground-point")
    		return
    	end
    	local aim_pos = ground_point
    	-- Seen Once is memory, not permission to cast through geometry. If a stair riser,
    	-- wall or other static surface now blocks the selected landing point, abort.
    	if not mod._flame_ground_visible(cam_pos, ground_point)
    		or not mod._flame_ground_reaches_target(target, ground_point) then
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "ground-geometry-invalid")
    		return
    	end
        local dir = mod._order_aim_direction(cam_pos, aim_pos)
        if not dir then
            _flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "native-arc-out-of-range")
            return
        end
    	local o = self._orientation
    	if not o or o.yaw == nil or o.pitch == nil then return end
    	local _, cam_fwd = _read_camera(player)
    	if not cam_fwd then
    		local cp = math.cos(o.pitch)
    		cam_fwd = Vector3(-cp * math.sin(o.yaw), cp * math.cos(o.yaw), math.sin(o.pitch))
    	end
    	local dot_before = math.clamp(Vector3.dot(cam_fwd, dir), -1, 1)
    	local err_before = math.acos(dot_before)
    	local pf = ude:read_component("action_module_position_finder")
        local position_ok = mod._order_position_ok(pf,ground_point,fp,
            CFG.FLAME_POSITION_TOLERANCE,CFG.FLAME_POSITION_Z_TOLERANCE)
    	local now = _main_now()
    	local mode_ok = mod._flame_mode_ready()
    	local aligned = err_before <= CFG.FLAME_AIM_TOLERANCE

    	-- V4.5 COMMIT-ONLY Purgator snap. A snap is never used to search for a cast. Before
    	-- camera ownership all expensive/authoritative preconditions except the crosshair-driven
    	-- vanilla position_finder must already be green: live target+surface geometry above,
    	-- desired fire mode, <=10-degree verified point and SmartDefense release safety.
    	-- After the one snap vanilla gets only 0.18 s to confirm that exact surface.
    	if mod._flame_snap_commit_pending then
    		if (tonumber(mod._physical_look_seq) or 0) > (tonumber(mod._flame_snap_input_seq) or 0) then
    			mod._skill_trace_phase("flame", "HOLD", "snap-physical-look-takeover",
    				_fmt("mag=%.5f", tonumber(mod._physical_look_mag) or 0))
    			_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "snap-player-view-took-over")
    			return
    		end
    		if not mode_ok then
    			_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "snap-fire-mode-changed")
    			return
    		end
    		if not mod._sd_release_safe("flame", 0.08) then
    			_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "snap-release-window-lost")
    			return
    		end
    		if aligned and position_ok then
    			mod._skill_trace_phase("flame", "READY", "snap-native-position-confirmed",
    				_fmt("aim=%.2fdeg position=%s mode=%s", math.deg(err_before), tostring(position_ok), tostring(mode_ok)))
    			mod._launch_flame = true
    			return
    		end
    		if now >= (mod._flame_snap_commit_deadline or 0) then
    			mod._skill_stat_bump("flame_snap_no_confirm")
    			_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "snap-no-native-position")
    			return
    		end
    		local pf_extra = ""
    		if pf and pf.position then
    			local ok_d, pf_d = pcall(mod._order_reliability.surface_error, pf.position, ground_point)
    			if ok_d and pf_d then pf_extra = _fmt(" pf_surface_dist=%.2f", pf_d) end
    		end
    		mod._skill_trace_phase("flame", "HOLD", "snap-await-native-position",
    			_fmt("aim=%.2fdeg position=%s mode=%s confirm_left=%.3f%s", math.deg(err_before), tostring(position_ok),
    				tostring(mode_ok), math.max(0, (mod._flame_snap_commit_deadline or now) - now), pf_extra))
    		return
    	end

    	-- No snap is needed if the player's own view already produced the exact vanilla lock.
    	if aligned and position_ok and mode_ok then
    		if mod._sd_release_safe("flame", 0.08) then
    			mod._skill_trace_phase("flame", "READY", "aim+position+mode+smartdefense-safe",
    				_fmt("aim=%.2fdeg position=%s mode=%s snap=false", math.deg(err_before), tostring(position_ok), tostring(mode_ok)))
    			mod._launch_flame = true
    		else
    			mod._skill_trace_phase("flame", "HOLD", "smartdefense-release-window-pre-snap",
    				_fmt("aim=%.2fdeg position=%s mode=%s", math.deg(err_before), tostring(position_ok), tostring(mode_ok)))
    		end
    		return
    	end

    	-- V4.5.18: full targeting is legal for this instant cast. Geometry, mode and the final
    	-- SmartDefense release window still have to be valid before camera ownership begins.
    	-- Fire mode selection is allowed to settle with the camera untouched. A snap happens
    	-- only when mode is ready and the final defensive release window is already safe.
    	if not mode_ok then
    		mod._skill_trace_phase("flame", "HOLD", "fire-mode-not-ready-pre-snap",
    			_fmt("aim=%.2fdeg position=%s mode=%s", math.deg(err_before), tostring(position_ok), tostring(mode_ok)))
    		return
    	end
    	if not mod._sd_release_safe("flame", 0.08) then
    		mod._skill_trace_phase("flame", "HOLD", "smartdefense-release-window-pre-snap",
    			_fmt("aim=%.2fdeg position=%s mode=%s", math.deg(err_before), tostring(position_ok), tostring(mode_ok)))
    		return
    	end
    	if now + CFG.FLAME_SNAP_CONFIRM_TIMEOUT >= (mod._flame_commit_deadline or 0) then
    		_flame_fail_current(CFG.FLAME_AUTO_RETRY, CFG.FLAME_FAILED_TARGET_SKIP, "no-snap-confirm-budget")
    		return
    	end

    	-- All preflight checks are green. This is the ONLY point that is allowed to alter the
    	-- view for auto-Purgator. The next frame(s) must yield native position_valid for the
    	-- same ground point or the cast is cancelled and the view is restored immediately.
    	mod._flame_view_saved_yaw = o.yaw
    	mod._flame_view_saved_pitch = o.pitch
    	local desired_pitch = math.asin(math.clamp(dir.z, -1, 1))
    	local desired_yaw = math.mod_two_pi(math.atan2(-dir.x, dir.y))
    	o.yaw = desired_yaw
    	o.pitch = math.clamp(desired_pitch, -PI * 0.499, PI * 0.499)
    	mod._flame_view_owned_yaw = o.yaw
    	mod._flame_view_owned_pitch = o.pitch
    	mod._flame_owned_yaw = o.yaw
    	mod._flame_owned_pitch = o.pitch
    	mod._flame_snap_input_seq = tonumber(mod._physical_look_seq) or 0
    	mod._flame_snap_commit_pending = true
    	mod._flame_snap_commit_deadline = now + CFG.FLAME_SNAP_CONFIRM_TIMEOUT
    	mod._skill_stat_bump("flame_view_snap")
    	mod._skill_trace_phase("flame", "HOLD", "commit-view-snap",
    		_fmt("angle=%.2fdeg max=180.00 confirm=%.2f mode=%s", math.deg(err_before), CFG.FLAME_SNAP_CONFIRM_TIMEOUT, tostring(mode_ok)))
    	return

    end


end
