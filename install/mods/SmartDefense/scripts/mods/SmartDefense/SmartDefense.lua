-- SmartCombatCore is a required module for all Smart* feature controllers.
assert(get_mod("SmartCombatCore"), "SmartDefense requires enabled SmartCombatCore")
-- Independently toggleable SmartSplit feature controller.
-- The authoritative input owner remains SmartCombatCore; no duplicate hooks.
local mod = get_mod("SmartDefense")
mod._smartfamily_release_id = "SMARTFAMILY_NEXT27"
if type(mod.info) == "function" then
    mod:info("SMARTFAMILY_NEXT27 component=SmartDefense build=NEXT27_20261122 defense=BURSTER_NATIVE_PUSH_ESCAPE melee=NEXT22_PRESERVED clocks=CORE_TYPED evidence=OFFLINE_VALIDATED live=UNVERIFIED server_effect=UNKNOWN")
end
local function core()
    local ok, value = pcall(get_mod, "SmartCombatCore")
    return ok and value or nil
end
function mod.smartcombat_status()
    local rt = core()
    return { feature = "SmartDefense", enabled = mod:is_enabled(),
        core_ready = rt ~= nil and rt._active == true }
end
mod.on_disabled = function()
    local rt = core()
    if rt and type(rt._smart_feature_disabled) == "function" then
        rt._smart_feature_disabled("SmartDefense")
    end
end
-- Read-only snapshot of the existing bounded Flight Recorder. Detailed
-- capture is controlled by SmartDefense Debug (off by default).
if type(mod.command) == "function" then
    mod:command("smartdefense_next23_status", "NEXT23/NEXT27 defense evidence; last 16 local decisions", function()
        local rt = core()
        local events = rt and rt.smartdefense_decisions23 and rt.smartdefense_decisions23() or {}
        mod:info("SMARTDEFENSE_NEXT23 debug=%s buffered=%d result=OBSERVED_ONLY damage_avoided=UNKNOWN", tostring(mod:get("debug")), #events)
        for i = math.max(1, #events - 15), #events do
            local e = events[i]
            mod:info("SD23 decision=%s episode=%s episode_source=%s state=%s family=%s action=%s phase=%s source=%s domain=%s tti=%s confidence=%s available=%s selected=%s reason=%s rejected=%s stamina=%s dodge=%s offense=%s offense_plan=%s manual=%s input=%s native_started=%s outcome=%s outcome_target=%s damage_observed=%s",
                tostring(e.decision_id), tostring(e.episode_id), tostring(e.episode_source), tostring(e.state),
                tostring(e.family), tostring(e.native_action), tostring(e.native_phase), tostring(e.timestamp_source),
                tostring(e.timestamp_domain), tostring(e.tti), tostring(e.confidence), tostring(e.available),
                tostring(e.selected), tostring(e.reason), tostring(e.rejected), tostring(e.stamina), tostring(e.dodge_factor),
                tostring(e.offense), tostring(e.offense_plan_id), tostring(e.manual_override), tostring(e.core_input),
                tostring(e.native_started), tostring(e.outcome), tostring(e.outcome_target), tostring(e.damage_observed))
            if e.schema == 27 then
                mod:info("SD27 episode=%s weapon=%s player_action=%s owner=%s epoch=%s generation=%s simulation=%s observed_at=%s observed_domain=%s contact=%s damage_avoided=%s projected_safe=%s",
                    tostring(e.episode_id), tostring(e.weapon), tostring(e.player_action), tostring(e.input_owner),
                    tostring(e.input_epoch), tostring(e.clock_generation), tostring(e.simulation_generation),
                    tostring(e.at), tostring(e.at_domain), tostring(e.contact_observed), tostring(e.damage_avoided),
                    tostring(e.safe_projection))
            end
        end
    end)
end
