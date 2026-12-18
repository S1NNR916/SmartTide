-- Smart Family v4.7.10.47; original part 9, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    mod._auto_block_required = false
    mod._auto_block_active = false
    mod._block_reason = nil
    mod._parry_request = false
    mod._parry_request_t = 0
    mod._parry_next_t = 0
    mod._dodge_request = false
    mod._dodge_request_t = 0
    mod._dodge_next_t = 0
    mod._dodge_move_override = nil
    mod._dodge_move_until = 0
    mod._dodge_force_move = false
    mod._dodge_pulses = 0
    mod._dodge_get_injected_until = -100
    mod._dodge_get_pulses_request = 0
    mod._dodge_cache_pulses_request = 0
    mod._dodge_request_name = nil
    mod._dodge_request_unit = nil
    mod._dodge_request_action = nil
    mod._rager_last_dodge_unit = nil
    mod._rager_last_dodge_action = nil
    mod._rager_last_dodge_t = -100
    mod._dodge_confirm_logged = false
    mod._last_dodge_expire_warn_t = -100
    mod._slide_request = false
    mod._slide_request_t = 0
    mod._slide_requires_forward_min = 0.15
    mod._slide_hold_until = 0
    mod._slide_next_t = 0
    mod._slide_injection_logged = false
    mod._voltaic_request = false
        mod._v45_external_f_reason = nil
    mod._voltaic_request_t = 0
    mod._voltaic_next_t = 0
    mod._doctrine_request = false
    mod._doctrine_request_t = 0
    mod._doctrine_stop_request = false
    mod._doctrine_stop_request_t = 0
    mod._doctrine_next_t = 0
    mod._pending_push = nil
    mod._auto_push_request = false
    mod._auto_push_request_t = 0
    mod._auto_push_unit = nil
    mod._auto_push_rec = nil
    mod._auto_push_kind = nil
    mod._auto_push_armed_t = 0
    mod._auto_push_next_t = 0
    mod._auto_push_done_unit = nil
    mod._auto_push_done_until = 0
    mod._auto_push_stage = nil
    mod._auto_push_source = nil
    mod._auto_push_mode = nil
    mod._auto_push_follow_action = nil
    mod._auto_push_stage_t = 0
    mod._melee_counter_smart_pulse_id = -1
    mod._melee_counter_aim_unit = nil
    mod._melee_counter_aim_follow_action = nil
    mod._melee_counter_aim_until = 0
    mod._melee_counter_aim_max_distance = nil
    mod._smart_melee_rmb_mode = false
    mod._smart_melee_desired = "light"
    mod._smart_melee_target_unit = nil
    mod._smart_melee_aim_action = nil
    mod._smart_melee_aim_max_distance = nil
    mod._smart_melee_attack_next_t = 0
    mod._smart_melee_block_cancel_until = 0
    mod._smart_melee_attack_count = 0
    mod._smart_melee_last_action = nil
    mod._smart_melee_plan = nil
    mod._smart_melee_plan_signature = nil
    mod._smart_melee_special_next_t = 0
    mod._smart_melee_special_hold_until = 0
    mod._smart_melee_special_hold_action = nil
    if mod._sms and mod._sms.cancel_special_post135 then mod._sms.cancel_special_post135("context-reset",false)
    else mod._smart_melee_special_post=nil end
    mod._smart_melee_force_normal_attack = false
    mod._smart_melee_force_normal_template = nil
    mod._smart_melee_moveset_cache = {}
    mod._smart_melee_breakpoint_probe = nil
    mod._smart_melee_special_lane_probe = nil
    mod._smart_melee_special_gate_diag = nil
    mod._smart_melee_push_next_t = 0
    mod._stamina_sample = nil
    mod._stamina_source_logged = nil
    mod._melee_stamina_cost_cache = setmetatable({}, { __mode = "k" })
    mod._ranged_push_request = false
    mod._ranged_push_request_t = 0
    mod._ranged_push_unit = nil
    mod._shotgun_special_request = false
    mod._shotgun_special_request_t = 0
        mod._shotgun_special_tx135=nil
        mod._shotgun_special_request135=nil
    mod._shotgun_special_unit = nil
    mod._shotgun_special_action = nil
    mod._shotgun_special_template = nil
    mod._shotgun_special_reason = nil
    mod._shotgun_special_normal_hits = nil
    mod._shotgun_special_next_t = 0
    mod._ranged_push_next_t = 0
    mod._move_input = nil
    mod._move_input_t = -100
    mod._hard_override_until = 0
    mod._manual_dodge_until_r11 = 0
    mod._skill_preempt_reason = nil
    mod._auto_block_started_t = 0
    mod._block_hold_until = 0
    mod._block_hold_reason = nil
    mod._block_rearm_after = 0
    mod._block_pulse_was_active = false
    mod._block_pulse_id = 0
    mod._pending_block_unit = nil
    mod._pending_block_until = 0
    mod._horde_fallback_gate = setmetatable({}, { __mode = "k" })
    mod._input_veto_until = 0
        mod._v47_hard_veto_deadlines={};mod._v47_hard_veto_until=0;mod._v47_other_veto_until=0;mod._v47_block_veto134=0;mod._v47_pending_veto134=0;mod._v47_independent_veto134=0
    mod._survival_prev_toughness = nil
    mod._survival_prev_health = nil
    mod._survival_recent_damage_until = 0
    mod._intent_epoch = 0
    mod._active = true
    mod._last_arbiter_error = nil
    mod._last_arbiter_error_t = -100

    function _skill_active_from_smartpet()
        if not _opt("cooperate_with_smartpet", true) then return nil end
        local ok, smartpet = pcall(get_mod, "SmartPetCommander")
        if not ok or not smartpet or not smartpet.smartdefense_skill_state then return nil end
        local ok_s, state = pcall(smartpet.smartdefense_skill_state)
        if not ok_s or not state then return nil end
        if type(state) == "table" then return state end
        return { kind = tostring(state), stage = tostring(state), abort_lead = CFG.SKILL_ABORT_MIN }
    end

    function _request_smartpet_preempt(reason)
        if not _opt("cooperate_with_smartpet", true) then return false end
        local ok, smartpet = pcall(get_mod, "SmartPetCommander")
        if not ok or not smartpet or not smartpet.smartdefense_preempt_skill then return false end
        local ok_p, res = pcall(smartpet.smartdefense_preempt_skill, reason)
        return ok_p and res == true
    end

    function _skill_reaction_lead(skill, rec)
        local abort_lead = type(skill) == "table" and tonumber(skill.abort_lead) or nil
        abort_lead = math.max(CFG.SKILL_ABORT_MIN, abort_lead or CFG.SKILL_ABORT_MIN)
        if not rec then return abort_lead + CFG.SKILL_HEURISTIC_REACTION_LEAD end
        if rec.hard_disabler or rec.family == "burster" or rec.family == "sniper" then
            -- Dodge/Voltaic can be issued immediately after ownership is released; they do not
            -- require SmartDefense to switch back to melee.
            return abort_lead + CFG.SKILL_HARD_REACTION_LEAD
        end
        if rec.family == "melee" then
            -- If SmartPet currently owns a wieldable, a block may need the normal-input restore.
            -- The snapshot provides an estimate derived from SmartPet's own equip/restore budget.
            local restore = type(skill) == "table" and tonumber(skill.restore_lead) or 0
            return abort_lead + math.max(0, restore) + _reaction_lead(rec)
        end
        return abort_lead + _reaction_lead(rec)
    end

    function _hound_push_possible(ctx, ws, rec)
        if not rec or rec.family ~= "hound" or not rec.target_me or not ws or not ws.melee then return false end
        if mod._auto_push_done_unit == rec.unit and _now() < (mod._auto_push_done_until or 0) then return false end
        local timing = _push_timing(ws)
        if not timing then return false end
        local impact = (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN
        -- R11 8: BtChaosHoundLeapAction pushes the leaping hound whenever the
        -- target's action_push.has_pushed is true (damage_time until the push
        -- action ends) and the hound is within 5 m; no facing or cone test.
        -- At 21 m/s the hound covers the last 5 m in 0.24 s.
        if rec.hound_leap_r11 and rec.tti then
            local settings = timing.settings
            local push_end = (timing.start_wait or 0) + (tonumber(settings and settings.total_time) or 0.5)
            return impact < rec.tti and rec.tti - 0.24 <= push_end
        end
        if not _target_in_push_cone(ctx, timing, rec.unit, 1.2) then return false end
        return rec.tti and impact < rec.tti
    end

    function _push_benefit_count(benefits, family)
        local count = 0
        for _, info in pairs(benefits or {}) do
            if not family or (info and info.family == family) then count = count + 1 end
        end
        return count
    end

    -- V4.5.21 generic native melee block-counter classifier.
    --
    -- IMPORTANT: no weapon-name allowlist exists here. The live weapon action graph is the
    -- authority. A weapon is classified as:
    --   * none        : no native block -> push path;
    --   * push_only   : native push exists, but no DIRECT damaging push_follow_up can be proven;
    --   * push_attack : push_follow_up itself is a real damaging action and can return to block.
    --
    -- This deliberately refuses multi-step speculative chains (for example push -> windup -> attack).
    -- If the direct follow-up is not proven damaging, manual RMB may still use the native push, while
    -- SmartDefense keeps the safer block instead of inventing an offensive combo.
end
