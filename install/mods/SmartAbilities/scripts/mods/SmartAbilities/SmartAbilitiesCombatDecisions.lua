-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartMain pieces 194,195,196,197,198,199,200,201
parts[7] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _voltaic_state(ctx)
        if ctx.archetype ~= "cryptic" then return nil end
        local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
        if not ae then return nil end
        local ok_n, name = pcall(ae.ability_name, ae, "combat_ability")
        if not ok_n or (name~="cryptic_discharge" and name~="cryptic_discharge_base") then
            return nil
        end
        local ok_c, can = pcall(ae.can_use_ability, ae, "combat_ability")
        local ok_ch, charges = pcall(ae.remaining_ability_charges, ae, "combat_ability")
        local emitter = name=="cryptic_discharge"
        local available = ok_ch and type(charges)=="number" and charges==charges and charges or 0
        local spend = math.max(0, math.min(3, math.floor(available)))
        local ready=mod._startup_provider39()
        if not ready then return nil end
        local radius = ready.api.effect_forecast(ctx.unit, emitter, spend)
        return {
            extension = ae,
            name = name,
            emitter = emitter,
            radius = radius,
            ready = ok_c and can == true and available >= 1,
            charges = available,
        }
    end

    DOCTRINE_ACTIVE_BUFFS = {
        "cryptic_precision_stance",
        "cryptic_precision_stance_one_charge",
        "cryptic_precision_stance_two_charges",
        "cryptic_precision_stance_three_charges",
    }

    function _doctrine_state(ctx)
        if ctx.archetype ~= "cryptic" then return nil end
        local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
        if not ae then return nil end
        local ok_n, name = pcall(ae.ability_name, ae, "combat_ability")
        if not ok_n or tostring(name or ""):lower() ~= "cryptic_precision_stance" then return nil end

        local active = false
        local be = ScriptUnit.has_extension(ctx.unit, "buff_system")
        if be and be.has_buff_using_buff_template then
            for i = 1, #DOCTRINE_ACTIVE_BUFFS do
                local ok_b, has = pcall(be.has_buff_using_buff_template, be, DOCTRINE_ACTIVE_BUFFS[i])
                if ok_b and has then active = true; break end
            end
        end

        local ok_c, can = pcall(ae.can_use_ability, ae, "combat_ability")
        local ok_ch, charges = pcall(ae.remaining_ability_charges, ae, "combat_ability")
        return {
            extension = ae,
            name = name,
            active = active,
            charges = ok_ch and tonumber(charges) or 0,
            ready = not active and ok_c and can == true and ok_ch and (tonumber(charges) or 0) >= 1,
        }
    end

    mod._v47_f_api = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatDischargeGate")
    assert(type(mod._v47_f_api)=="table" and type(mod._v47_f_api.effect_forecast)=="function"
        and type(mod._v47_f_api.new)=="function" and type(mod._v47_f_api.capture)=="function",
        "SmartCombatCore required discharge API missing")
    mod._v47_f_gate = mod._v47_f_api.new(function(event,p,detail)
        mod:info("SMARTF47 %s id=%s ability=%s reason=%s charges_before=%s cost=%s debit=%s payment=%s terminal=%s detail=%s",
            tostring(event),tostring(p.id),tostring(p.id_name),tostring(p.token and p.token.reason),tostring(p.before),
            tostring(p.native_cost),tostring(p.observed_debit),tostring(p.payment),tostring(p.terminal),tostring(detail))
    end)
    function mod._v47_f_token(reason,rec)
        return {kind=rec and "defense" or "routine",reason=reason,unit=rec and rec.unit,
            episode=rec and rec._v47_attack_episode}
    end
    function mod._v47_f_observe(ctx,now)
        local ready=mod._startup_provider39()
        if not ready then return end
        local pending=ready.gate.pending
        if not pending and not mod._v47_f_gate.running then return end
        local vs=ctx and pending and _voltaic_state(ctx)
        local valid
        if vs then
            local token=pending.token
            if token.kind=="defense" then
                local rec=token.unit and mod._threat_cache[token.unit]
                valid=rec and HEALTH_ALIVE[token.unit] and rec.committed and rec.intersects
                    and rec._v47_attack_episode==token.episode and rec.distance<=vs.radius or false
            else
                -- A timed-out ambiguous input can be discarded when all nearby causes end.
                -- Never repeatedly send F merely because can_use_ability still says true.
                valid=false
                for unit in pairs(token.units or {}) do
                    local rec=mod._threat_cache and mod._threat_cache[unit]
                    if HEALTH_ALIVE[unit] and rec and now-(rec.last_seen_t or -100)<0.25 and rec.distance<=vs.radius
                        and not mod._v47_window.deps.stunned(unit) then valid=true;break end
                end
                if not token.units or next(token.units)==nil then valid=true end
            end
        end
        mod._v47_f_gate:observe(now,ctx and ctx.unit,mod.smart_time,mod._intent_epoch or 0,valid)
    end

    function _request_voltaic(ctx, rec)
        if mod._sa_tx then return false end
        if not _opt("auto_voltaic", true) or _now() < (mod._voltaic_next_t or 0) then return false end
        local vs = _voltaic_state(ctx)
        if not vs or not vs.ready or not rec or not rec.distance or rec.distance > vs.radius then return false end
        if mod._voltaic_request then return false end
        local token=mod._v47_f_token("defense-"..tostring(rec.family),rec)
        if not mod._v47_f_gate:allow(_now(),token) then return false end
        mod._v47_f_request_unit=rec.unit
        mod._v45_external_f_reason = nil -- only a successful internal rescue can take ownership
        mod._voltaic_request = true
        mod._voltaic_request_t = _now()
        mod._sd_bump("voltaic_requests")
        mod._voltaic_next_t = _now() + CFG.VOLTAIC_POST_LOCK
        _dbg("Voltaic emergency for %s", tostring(rec.name))
        return true
    end

    -- -------------------------------------------------------------------------
    -- AutoUseHPStimm / SmartGuard survival transaction
    -- -------------------------------------------------------------------------
    -- This deliberately does NOT inherit PanicStimm's global InputService _get/_get_simulate
    -- hooks or synthetic RMB release. All edges go through the same HumanInputHandler cache that
    -- SmartDefense already owns, one edge at a time, with server-observed state as confirmation.
    -- No inventory/health/wound value is ever written by the mod.

end

return parts
