-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Inner pieces 6
parts[2] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function profiles(setting, field)
        if mod[field] then return mod[field] end
        local stored = mod._smart_setting_get(setting)
        mod[field] = type(stored) == "table" and stored or {}
        return mod[field]
    end

end

-- Original SmartSupportV44Inner pieces 9,10
parts[5] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mark_profiles_dirty(kind)
        if kind == "ability" then mod._v44_ability_dirty = true else mod._v44_family_dirty = true end
    end

    function mod._v44_flush(force)
        local t = now()
        if mod._v44_ability_dirty and (force or t - (mod._v44_ability_save_t or -100) >= CFG.ABILITY_PROFILE_SAVE_INTERVAL) then
            mod._smart_setting_set(CFG.ABILITY_PROFILE_SETTING, ability_profiles())
            mod._v44_ability_dirty = false
            mod._v44_ability_save_t = t
        end
        if mod._v44_family_dirty and (force or t - (mod._v44_family_save_t or -100) >= CFG.FAMILY_PROFILE_SAVE_INTERVAL) then
            mod._smart_setting_set(CFG.FAMILY_PROFILE_SETTING, family_profiles())
            mod._v44_family_dirty = false
            mod._v44_family_save_t = t
        end
    end

end

-- Original SmartSupportV44Inner pieces 17
parts[8] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function confirm_stimm_tx(tx, source)
        if not tx or tx.kind ~= "stimm" or tx.use_confirmed then return false end
        tx.use_confirmed = true
        if mod.smart_learning then
            mod.smart_learning.observe('SmartSupport',
                { item = tx.item_kind, reason = tx.reason }, 'use_stimm', 0.35,
                'native_stimm_accepted')
        end
        tx.stage = "return"
        tx.stage_t = now()
        -- Do not immediately cancel the accepted injection animation with a weapon wield.
        tx.return_not_before_t = tx.stage_t + 0.35
        bump("stimm_used_" .. tostring(tx.item_kind))
        bump("stimm_confirm_" .. tostring(source or "unknown"))
        mod:info("SmartSupport auto stimm used: kind=%s reason=%s confirm=%s",
            tostring(tx.item_kind), tostring(tx.reason or ""), tostring(source or "unknown"))
        mod._v44_last_rare_stimm_t = tx.stage_t
        return true
    end

end

return parts
