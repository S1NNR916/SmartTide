-- Smart Family v4.7.10.47; original part 17, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod.can_start_companion_skill(kind, budget)
        if mod._sa_tx then return false, "smart-ability-busy" end
        if not mod._active then return true end
        local t = _now()
        local ctx = _scan(t, false)
        if not ctx then
            if mod.smart_global_threat146 then return false,'threat-scan-unavailable' end
            return true
        end
        local scan=mod._last_scan_t
        if mod.smart_global_threat146 and (not scan or t<scan or t-scan>.10) then
            ctx=_scan(t,true)
            scan=mod._last_scan_t
            if not ctx or not scan or t<scan or t-scan>.10 then return false,'threat-scan-unavailable' end
        end
        budget = tonumber(budget) or 0.4

        -- A real, recently captured RMB+LMB push is explicit user intent. Let that one short
        -- transaction resolve/cancel instead of letting automatic Skull/Medicae/Purgator steal it.
        if mod._pending_push and t <= (mod._pending_push.expires_t or 0) then
            return false, "manual-push-intent", (mod._pending_push.expires_t or t) - t
        end

        for i = 1, #(mod._threat_ranked or {}) do
            local rec = mod._threat_ranked[i]
            local left=_remaining_defense_tti14617(rec,t)
            if left and rec.committed then
                local post_skill_reaction = rec.hard_disabler and CFG.SKILL_HARD_REACTION_LEAD or _reaction_lead(rec)
                if left<=budget+post_skill_reaction+CFG.SKILL_START_MARGIN then
                    return false,rec.family,left
                end
            end
        end
        return true
    end

    -- Called only AFTER SmartPet has actually committed its press/hold transaction. Separating
    -- this from can_start_companion_skill prevents a harmless preflight check from silencing
    -- defense when the skull still has to return to `following` before it can cast.
    function mod.companion_skill_committed(kind, budget)
        if not mod._active then return end
        local t = _now()
        if mod._survival_input_due14617 and mod._survival_input_due14617(t) then return end
        budget = tonumber(budget) or 0.4
        mod._auto_block_required = false
        mod._auto_block_active = false
        _clear_block_reservation()
        mod._parry_request = false
        mod._dodge_request = false
        mod._slide_request = false
        _clear_auto_push()
        mod._ranged_push_request = false
        mod._ranged_push_unit = nil
        mod._shotgun_special_request = false
        mod._shotgun_special_unit = nil
        mod._shotgun_special_action = nil
        mod._shotgun_special_template = nil
        mod._shotgun_special_reason = nil
        mod._shotgun_special_normal_hits = nil
    end

    function mod.request_external_voltaic(reason)
        if mod._voltaic_request then return false, "F-already-pending" end
        if mod._sa_tx then return false, "smart-ability-busy" end
        if not mod._active or not _opt("auto_voltaic", true) then return false end
        if _skill_active_from_smartpet() then return false end
        local t = _now()
        if t < (mod._hard_override_until or 0) or t < (mod._voltaic_next_t or 0) then return false end
        local ctx = _local_player_ctx()
        if not ctx then return false end
        _scan(t, true)
        -- SmartPet may ask for a lower-priority reload/ranged/crisis F on the same frame that
        -- SmartDefense sees a Mutant/Burster/Sniper or Hound/Trapper. The immediate defensive
        -- owner wins; never stack a resource spend onto an already-armed dodge/disabler rescue.
        local direct = mod._summary and mod._summary.direct_dodge
        local hard = mod._summary and mod._summary.hard
        if mod._dodge_request
            or (direct and direct.tti and direct.tti <= CFG.HARD_INPUT_VETO_TTI)
            or (hard and hard.tti and hard.tti <= CFG.HARD_INPUT_VETO_TTI) then
            return false
        end
        local vs = _voltaic_state(ctx)
        if not vs or not vs.ready then return false end
        if not mod._v47_f_gate:allow(t,mod._v47_f_token(reason)) then return false,"F-await-ack-or-settle" end
        mod._v47_f_request_unit=nil
        mod._voltaic_request = true
        mod._voltaic_request_t = t
        mod._voltaic_next_t = t + CFG.VOLTAIC_POST_LOCK
        mod._v45_external_f_reason = reason
        _dbg("external Voltaic request: %s", tostring(reason))
        return true
    end

    function mod.request_external_doctrine(reason)
        if mod._sa_tx then return false, "smart-ability-busy" end
        if not mod._active then return false end
        if _skill_active_from_smartpet() then return false end
        local t = _now()
        if t < (mod._hard_override_until or 0) or t < (mod._doctrine_next_t or 0) then return false end
        if mod._voltaic_request or mod._dodge_request or mod._slide_request then return false end

        local ctx = _local_player_ctx()
        if not ctx then return false end
        _scan(t, true)
        local direct = mod._summary and mod._summary.direct_dodge
        local hard = mod._summary and mod._summary.hard
        if (direct and direct.tti and direct.tti <= CFG.HARD_INPUT_VETO_TTI)
            or (hard and hard.tti and hard.tti <= CFG.HARD_INPUT_VETO_TTI) then
            return false
        end

        local ds = _doctrine_state(ctx)
        if not ds or not ds.ready then return false end
        mod._doctrine_request = true
        mod._doctrine_request_t = t
        mod._doctrine_next_t = t + CFG.DOCTRINE_POST_LOCK
        mod._sd_bump("doctrine_requests")
        _dbg("external Auto-Doctrines request: %s", tostring(reason))
        return true
    end

    function mod.request_external_doctrine_stop(reason)
        if mod._sa_tx then return false, "smart-ability-busy" end
        if not mod._active then return false end
        local t = _now()
        if t < (mod._hard_override_until or 0) then return false end
        if mod._voltaic_request or mod._dodge_request or mod._slide_request then return false end
        local ctx = _local_player_ctx()
        if not ctx then return false end
        local ds = _doctrine_state(ctx)
        if not ds or not ds.active then return false end
        local pet=get_mod("SmartPetCommander")
        if not pet or not pet._auto_doctrine_refresh or not pet._auto_doctrine_refresh(ctx.unit,t) then return false end
        mod._doctrine_stop_request = true
        mod._doctrine_stop_request_t = t
        mod._sd_bump("doctrine_stop_requests")
        _dbg("external Auto-Doctrines stop request: %s", tostring(reason))
        return true
    end

    function mod.skill_release_safe(kind, remaining)
        if not mod._active then return true end
        local t = _now()
        _scan(t, true)
        remaining = tonumber(remaining) or 0.12
        for i = 1, #(mod._threat_ranked or {}) do
            local rec = mod._threat_ranked[i]
            if rec.committed and rec.tti then
                local reaction = rec.hard_disabler and CFG.SKILL_HARD_REACTION_LEAD or _reaction_lead(rec)
                -- Let a ready skull/revive/fire order go as soon as it can leave the player's
                -- hand and still leave enough time for the next proven defense. No fixed threat
                -- cooldown is carried after the actual committed window disappears.
                if rec.tti <= remaining + reaction then
                    return false, rec.family, rec.tti
                end
            end
        end
        return true
    end

    function mod.threat_record(unit)
        return unit and mod._threat_cache[unit] or nil
    end

    function mod.summary()
        return mod._summary
    end

    function mod.is_active()
        return mod._active == true
    end

    -- -------------------------------------------------------------------------
    -- Deferred push and fixed-frame input ownership
    -- -------------------------------------------------------------------------
    function _cache_get(cache, lookup, name, index)
        local idx = lookup and lookup[name]
        local slot = idx and cache and cache[idx]
        return slot and slot[index]
    end

    function _cache_set(cache, lookup, name, index, value)
        local idx = lookup and lookup[name]
        local slot = idx and cache and cache[idx]
        if slot then slot[index] = value; return true end
        return false
    end
    -- NEXT6: install owner-scoped sprint and fixed-frame batch contracts in the
    -- already existing Core input lane. No additional input/camera hooks.
    local next6=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatMeleeContractsNext6')
    assert(next6 and type(next6.install)=='function','NEXT6 melee core contracts missing')
    next6.install(mod,_now)
end
