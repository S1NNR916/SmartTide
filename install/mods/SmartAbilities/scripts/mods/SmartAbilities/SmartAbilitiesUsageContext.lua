-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Outer pieces 32,33,34,35
parts[2] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    CFG.ABILITY_PROFILE_SETTING = "SmartAbilities_UsageProfiles_v1"
    CFG.ABILITY_PROFILE_MAX_INTERVALS = 48
    CFG.ABILITY_PROFILE_SAVE_INTERVAL = 10.0
    CFG.ABILITY_RECENT_USE_WINDOW = 18.0
    CFG.ABILITY_RECENT_USE_MIN = 2
    CFG.ABILITY_FAST_INTERVAL = 14.0
    CFG.ABILITY_LAST_USE_MAX = 10.0
    CFG.ABILITY_CLASSIC_CD_MIN = 12.0
    CFG.ABILITY_CHARGE_FRACTION_MAX = 0.40
    function ability_cooldown_state(ae, ability_type)
        if not ae then return 0, 0 end

        -- Ability extensions differ between local player, remote husks and game versions.
        -- Prefer the resource-regeneration surface used by current 1.13 HUD code, but keep
        -- compatibility fallbacks for legacy cooldown-based extensions.
        if type(ae.get_ability_resource_regen_progress) == "function"
            and type(ae.max_regen_time_for_ability_charge) == "function" then
            local ok_progress, progress = pcall(ae.get_ability_resource_regen_progress, ae, ability_type)
            local ok_max, max_cd = pcall(ae.max_regen_time_for_ability_charge, ae, ability_type)
            progress = ok_progress and tonumber(progress) or nil
            max_cd = ok_max and (tonumber(max_cd) or 0) or 0
            if progress and max_cd > 0 then
                return max_cd * (1 - clamp(progress, 0, 1)), max_cd
            end
        end

        if type(ae.missing_ability_resource_until_next_charge) == "function"
            and type(ae.max_regen_time_for_ability_charge) == "function" then
            local ok_missing, _, missing_fraction = pcall(ae.missing_ability_resource_until_next_charge, ae, ability_type)
            local ok_max, max_cd = pcall(ae.max_regen_time_for_ability_charge, ae, ability_type)
            missing_fraction = ok_missing and tonumber(missing_fraction) or nil
            max_cd = ok_max and (tonumber(max_cd) or 0) or 0
            if missing_fraction and max_cd > 0 then
                return max_cd * clamp(missing_fraction, 0, 1), max_cd
            end
        end

        if type(ae.remaining_ability_cooldown) == "function" then
            local ok_r, remaining = pcall(ae.remaining_ability_cooldown, ae, ability_type)
            local max_cd = 0
            if type(ae.max_ability_cooldown) == "function" then
                local ok_m, value = pcall(ae.max_ability_cooldown, ae, ability_type)
                if ok_m then max_cd = tonumber(value) or 0 end
            end
            if ok_r and remaining ~= nil then return tonumber(remaining) or 0, max_cd end
        end

        return 0, 0
    end

    function ability_state(unit)
        local ae = unit and ScriptUnit.has_extension(unit, "ability_system") or nil
        if not ae then return nil end
        local ok_n, name = pcall(ae.ability_name, ae, "combat_ability")
        local ok_c, charges = pcall(ae.remaining_ability_charges, ae, "combat_ability")
        local ok_m, max_charges = pcall(ae.max_ability_charges, ae, "combat_ability")
        local remaining, max_cd = ability_cooldown_state(ae, "combat_ability")
        return {
            extension = ae,
            name = ok_n and tostring(name or "combat_ability") or "combat_ability",
            charges = ok_c and tonumber(charges) or 0,
            max_charges = ok_m and tonumber(max_charges) or 0,
            remaining = remaining,
            max_cd = max_cd,
        }
    end

    function talent_signature(mod, t)
        local p = local_player()
        local unit = p and p.player_unit
        if mod._sg_talent_signature and unit then
            local profile = p:profile()
            local archetype = profile and profile.archetype and profile.archetype.name or "unknown"
            return archetype, mod._sg_talent_signature({ player = p, unit = unit, archetype = archetype }, t, profile, true)
        end
        return "unknown", "none"
    end

    function ability_profile_key(mod, t, ability_name)
        local archetype, talents = talent_signature(mod, t)
        return tostring(archetype) .. "|tal=" .. tostring(talents) .. "|ability=" .. tostring(ability_name or "combat_ability")
    end

end

return parts
