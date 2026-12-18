-- Smart Family v4.7.10.47; original part 19, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    INPUT_SCHEMA_NAMES = {
        "dodge", "action_two_hold", "action_two_pressed", "action_one_pressed", "action_one_hold",
        "weapon_extra_pressed", "weapon_extra_hold", "crouch", "combat_ability_pressed", "wield_1", "wield_2", "wield_4",
    }

    function _check_input_schema(lookup)
        if mod._input_schema_checked then return end
        mod._input_schema_checked = true
        local missing = {}
        for i = 1, #INPUT_SCHEMA_NAMES do
            local name = INPUT_SCHEMA_NAMES[i]
            if not lookup[name] then missing[#missing + 1] = name end
        end
        if #missing > 0 then
            mod:info("input schema missing: %s", table.concat(missing, ", "))
        elseif lookup.move then
            mod:info("input schema OK: block/push/parry/dodge/slide/Voltaic input slots present")
        else
            -- Patch 1.12 may not expose movement in HumanInputHandler._action_lookup. Dodge
            -- direction is then supplied through InputService._get instead of pretending the
            -- missing cache slot was a fatal error.
            mod:info("input schema OK: defensive edges present; move uses sanitized InputService fallback")
        end
    end

    function _mark_injection(kind)
        mod._sd_injection_counts = mod._sd_injection_counts or {}
        mod._sd_injection_counts[kind] = (tonumber(mod._sd_injection_counts[kind]) or 0) + 1
        mod._injection_seen = mod._injection_seen or {}
        if mod._injection_seen[kind] then return end
        mod._injection_seen[kind] = true
        mod:info("synthetic input confirmed: %s", tostring(kind))
    end

    function _training_counter_clear(keep_aim)
        mod._training_counter_stage = nil
        mod._training_counter_unit = nil
        mod._training_counter_mode = nil
        mod._training_counter_follow = nil
        mod._training_counter_stage_t = 0
        if keep_aim ~= true then _clear_melee_counter_aim_hint() end
    end

    -- Scripted-tutorial (training_grounds) lane. That mission remains NON_COMBAT: no dodge, auto-block,
    -- consumables, abilities, auto-heal, tags, or other SmartDefense ownership is enabled here.
    -- R10: the Meat Grinder / Psykhanium shooting range is a combat mission now and no longer uses
    -- this lane. The sole exception is a manual-RMB melee counter so every weapon's native push graph can be
    -- tested against dummies exactly as it behaves from a player's real active block.
end
