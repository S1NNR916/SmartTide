-- Responsibility: Manual block-push-follow-up training parser and native input guard
-- Refactored from SmartMeleeInputAndAttackExecution_02.lua, source lines 779-866; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _training_counter_parse(input_cache, lookup, index, now, ctx, ws)
        if not ws or not ws.melee then _training_counter_clear(); return end
        local physical_rmb = _cache_get(input_cache, lookup, "action_two_hold", index) == true
        mod._physical_rmb_held = physical_rmb
        mod._physical_rmb_t = now
        if not physical_rmb then _training_counter_clear(); return end

        local profile = _melee_counter_profile(ws, now)
        _log_melee_counter_profile(ws, profile)
        if not profile then _training_counter_clear(); return end

        local stage = mod._training_counter_stage
        local current = _current_action_settings(ws)
        local current_is_push = current and current.kind == "push"
        local follow = mod._training_counter_follow
        local mode = mod._training_counter_mode

        if not stage then
            if now < (mod._training_counter_next_t or 0) or not _is_block_action_name(ws.action_name) then return end
            if (profile.timing.start_wait or 0) > _fixed_step() * 1.25 + 0.010 then return end
            local rec = _training_counter_target(ctx, profile.timing, now)
            if not rec then return end
            local pressed = lookup.action_one_pressed
                and _cache_set(input_cache, lookup, "action_one_pressed", index, true)
            if profile.mode == "push_attack" and lookup.action_one_hold then
                _cache_set(input_cache, lookup, "action_one_hold", index, true)
            end
            if not pressed then return end
            _mark_injection("training-counter-push")
            mod._training_counter_stage = profile.mode == "push_attack" and "await-push" or "await-push-only"
            mod._training_counter_unit = rec.unit
            mod._training_counter_mode = profile.mode
            mod._training_counter_follow = profile.action_name
            mod._training_counter_stage_t = now
            if profile.mode == "push_attack" then
                _set_melee_counter_aim_hint(rec.unit, profile.action_name, now + CFG.MELEE_COUNTER_FOLLOW_TTL + 0.45, profile.aim_max_distance)
            end
            return
        end

        local unit = mod._training_counter_unit
        if unit == nil or not HEALTH_ALIVE[unit] then _training_counter_clear(); return end
        if stage == "await-push-only" then
            if current_is_push then
                mod._training_counter_next_t = now + CFG.MELEE_COUNTER_POST_LOCK
                _training_counter_clear()
            elseif now - (mod._training_counter_stage_t or now) > mod._sd_melee_counter_await_ttl("manual") then
                _training_counter_clear()
            end
            return
        end

        if stage == "await-push" then
            if follow and ws.action_name == follow then
                _mark_injection("training-counter-attack")
                mod._training_counter_next_t = now + CFG.MELEE_COUNTER_POST_LOCK
                _set_melee_counter_aim_hint(unit, follow, now + 0.45)
                _training_counter_clear(true)
                return
            elseif current_is_push then
                mod._training_counter_stage = "follow"
                mod._training_counter_stage_t = now
                if lookup.action_one_hold then _cache_set(input_cache, lookup, "action_one_hold", index, true) end
                return
            elseif now - (mod._training_counter_stage_t or now) <= mod._sd_melee_counter_await_ttl("manual") then
                if lookup.action_one_hold then _cache_set(input_cache, lookup, "action_one_hold", index, true) end
                return
            end
            _training_counter_clear()
            return
        end

        if stage == "follow" then
            if follow and ws.action_name == follow then
                _mark_injection("training-counter-attack")
                mod._training_counter_next_t = now + CFG.MELEE_COUNTER_POST_LOCK
                _set_melee_counter_aim_hint(unit, follow, now + 0.45)
                _training_counter_clear(true)
            elseif current_is_push and now - (mod._training_counter_stage_t or now) <= CFG.MELEE_COUNTER_FOLLOW_TTL then
                if lookup.action_one_hold then _cache_set(input_cache, lookup, "action_one_hold", index, true) end
            else
                _training_counter_clear()
            end
            return
        end

        _training_counter_clear()
    end

end
