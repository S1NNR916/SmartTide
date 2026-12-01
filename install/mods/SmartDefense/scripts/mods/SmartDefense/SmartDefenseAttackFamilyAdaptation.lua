-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Inner pieces 8
parts[4] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function family_profiles()
        return profiles(CFG.FAMILY_PROFILE_SETTING, "_v44_family_profiles")
    end

end

-- Original SmartSupportV44Inner pieces 13,14,15,16
parts[7] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function family_profile_key(rec)
        local base = mod._sg_current_profile_key or mod._sg_last_learned_profile_key
        if not base then return nil end
        return tostring(base) .. "|family=" .. attack_family(rec)
    end

    function mod._v44_family_bias(rec)
        if mod._smart_setting_get("attack_family_learning") == false then return 0 end
        local key = family_profile_key(rec)
        local p = key and family_profiles()[key] or nil
        local revision = tostring(rawget(_G, "LOCAL_CONTENT_REVISION") or "Unknown")
        if p and tostring(p.revision or "") ~= revision then return 0 end
        if not p or (tonumber(p.n) or 0) < CFG.FAMILY_MIN_SAMPLES then return 0 end
        return clamp(p.bias or 0, CFG.FAMILY_BIAS_MIN, CFG.FAMILY_BIAS_MAX)
    end

    function mod._v44_note_block_request(rec)
        if mod._smart_setting_get("attack_family_learning") == false or not rec or not rec.unit then return end
        local capture = mod._sd_learning_capture_next23
        local pending = type(capture) == 'function' and capture(rec, now(), 'block') or nil
        if not pending then return end -- unavailable provenance remains UNKNOWN
        mod._v44_block_attempts = mod._v44_block_attempts or setmetatable({}, { __mode = "k" })
        pending.family = attack_family(rec)
        pending.key = family_profile_key(rec)
        pending.tti = tonumber(rec.tti)
        pending.source = tostring(rec.timing_source or "unknown")
        mod._v44_block_attempts[rec.unit] = pending
        bump("family_block_attempts")
    end

    function learn_attack_result(attacking_unit, attack_result)
        if mod._smart_setting_get("attack_family_learning") == false then return end
        local attempts = mod._v44_block_attempts
        local a = attempts and attacking_unit and attempts[attacking_unit] or nil
        if not a or not a.key then return end
        local t = now()
        local dt = t - (a.t or t)
        if dt < 0 or dt > CFG.FAMILY_MATCH_WINDOW then
            attempts[attacking_unit] = nil
            return
        end
        local recognized_block = attack_result == "blocked"
        local recognized_hurt = attack_result == "damaged" or
            attack_result == "toughness_absorbed" or
            attack_result == "toughness_absorbed_melee" or
            attack_result == "toughness_broken"
        if not recognized_block and not recognized_hurt then return end
        local valid = mod._sd_learning_valid_next23
        if type(valid) ~= 'function' or not valid(a, attacking_unit, t,
            recognized_block and 'blocked' or 'hurt') then
            attempts[attacking_unit] = nil
            return
        end
        local revision = tostring(rawget(_G, "LOCAL_CONTENT_REVISION") or "Unknown")
        local p = family_profiles()[a.key]
        if not p or tostring(p.revision or "") ~= revision then
            p = { bias = 0, n = 0, blocked = 0, failed = 0, early = 0, family = a.family, revision = revision }
            family_profiles()[a.key] = p
        end
        p.n = (tonumber(p.n) or 0) + 1
        if recognized_block then
            p.blocked = (tonumber(p.blocked) or 0) + 1
            if dt >= CFG.FAMILY_EARLY_SUCCESS_THRESHOLD then
                p.early = (tonumber(p.early) or 0) + 1
                if (tonumber(p.n) or 0) >= CFG.FAMILY_RELAX_AFTER and (tonumber(p.early) or 0) % 3 == 0 then
                    p.bias = clamp((tonumber(p.bias) or 0) - CFG.FAMILY_RELAX_STEP, CFG.FAMILY_BIAS_MIN, CFG.FAMILY_BIAS_MAX)
                end
            end
            bump("family_blocked")
        elseif recognized_hurt then
            p.failed = (tonumber(p.failed) or 0) + 1
            p.bias = clamp((tonumber(p.bias) or 0) + CFG.FAMILY_FAIL_STEP, CFG.FAMILY_BIAS_MIN, CFG.FAMILY_BIAS_MAX)
            bump("family_failed")
        else
            return
        end
        p.last_result = attack_result
        p.last_dt = dt
        mark_profiles_dirty("family")
        attempts[attacking_unit] = nil
    end

end

return parts
