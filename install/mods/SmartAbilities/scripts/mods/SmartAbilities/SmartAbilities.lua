-- SmartCombatCore is a required module for all Smart* feature controllers.
assert(get_mod("SmartCombatCore"), "SmartAbilities requires enabled SmartCombatCore")
-- Independently toggleable SmartSplit feature controller.
-- The authoritative input owner remains SmartCombatCore; no duplicate hooks.
local mod = get_mod("SmartAbilities")
mod:info("SMART FAMILY NEXT27 — SmartAbilities native Chordclaw evidence; LuaJIT startup recovery preserved; NEXT27 LIVE unverified")
local function core()
    local ok, value = pcall(get_mod, "SmartCombatCore")
    return ok and value or nil
end
function mod.smartcombat_status()
    local rt = core()
    return { feature = "SmartAbilities", enabled = mod:is_enabled(),
        core_ready = rt ~= nil and rt._active == true }
end
mod.on_disabled = function()
    local rt = core()
    if rt and type(rt._smart_feature_disabled) == "function" then
        rt._smart_feature_disabled("SmartAbilities")
    end
end

-- Opt-in, local-only evidence summary; never logs player or account IDs.
-- No duplicate input owner: this reads the existing SmartAbilities coordinator.
mod:command('smartabilities_native_bridge146',
    'Last 48 ability phases; optional on/off enables detailed session diagnostics',function(mode)
    local rt=core()
    if rt and type(rt._sa_native_bridge_detail146)=='function' then
        if mode=='on' then rt._sa_native_bridge_detail146(true)
        elseif mode=='off' then rt._sa_native_bridge_detail146(false) end
    end
    local snapshot=rt and type(rt._sa_native_bridge_snapshot146)=='function'
        and rt._sa_native_bridge_snapshot146() or {events={},counters={}}
    mod:info('SMARTABILITY BRIDGE146 coordinator_started=%s transitions=%d (not server confirmation)',
        tostring(snapshot.coordinator_started==true),#(snapshot.events or {}))
    for _,e in ipairs(snapshot.events or {}) do
        mod:info('SMARTABILITY BRIDGE146 phase=%s native_ability=%s t=%.3f',
            tostring(e.phase),tostring(e.id),tonumber(e.at) or 0)
        if snapshot.detailed then
            mod:info('SMARTABILITY NEXT27 tx=%s state=%s class=%s slot=%s decision=%s reason=%s admission=%s preflight=%s owner=%s cooldown=%s charges=%s resource=%s pool=%s target=%s native_start=%s domain=%s effect=%s contact=%s server=%s',
                tostring(e.transaction),tostring(e.status),tostring(e.class),tostring(e.slot),
                tostring(e.decision),tostring(e.reason),tostring(e.admission),tostring(e.preflight_reason),
                tostring(e.input_owner),tostring(e.cooldown),tostring(e.charges),tostring(e.resource),
                tostring(e.resource_pool),tostring(e.target_present),tostring(e.native_start),
                tostring(e.native_time_domain),tostring(e.effect),tostring(e.contact),tostring(e.server_effect))
        end
    end
    local c=snapshot.counters or {}
    mod:info('SMARTABILITY BRIDGE146 native_input=%d action=%d resource=%d attributed_profiles=%d',
        c.NATIVE_INPUT_COMMITTED or 0,c.NATIVE_ACTION_OBSERVED or 0,
        c.NATIVE_RESOURCE_OBSERVED or 0,c.ABILITY_DAMAGE_PROFILE_OBSERVED or 0)
    local effects=snapshot.effects
    if effects and effects.pbb_ammo_effects then
        mod:info('SMARTABILITY observed ability regeneration effects=%d ammo_recovered=%d automatic_attribution=UNKNOWN',
            effects.pbb_ammo_effects,effects.pbb_ammo_recovered)
    end
    if snapshot.detailed then
        for _,r in ipairs(snapshot.policy_samples or {}) do
            mod:info('SMARTABILITY NEXT26_POLICY id=%s scans=%d ready_samples=%d ready_combat_samples=%d opportunities=%d requests=%d input=%d native_action=%d resource=%d completed=%d omitted_reason_kinds=%d',
                r.id,r.scans,r.ready,r.ready_combat,r.candidates,r.requests,r.input_committed,
                r.native_action,r.native_resource,r.completed,r.omitted_reason_kinds)
            for _,v in ipairs(r.reasons) do
                mod:info('SMARTABILITY NEXT26_VETO id=%s reason=%s samples=%d',r.id,v.reason,v.count)
            end
        end
    end
end)
