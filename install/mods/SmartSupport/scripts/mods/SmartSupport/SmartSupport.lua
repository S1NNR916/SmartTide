-- SmartCombatCore is a required module for all Smart* feature controllers.
assert(get_mod("SmartCombatCore"), "SmartSupport requires enabled SmartCombatCore")
-- Independently toggleable SmartSplit feature controller.
-- The authoritative input owner remains SmartCombatCore; no duplicate hooks.
local mod = get_mod("SmartSupport")
local function core()
    local ok, value = pcall(get_mod, "SmartCombatCore")
    return ok and value or nil
end
function mod.smartcombat_status()
    local rt = core()
    return { feature = "SmartSupport", enabled = mod:is_enabled(),
        core_ready = rt ~= nil and rt._active == true }
end
mod.on_disabled = function()
    local rt = core()
    if rt and type(rt._smart_feature_disabled) == "function" then
        rt._smart_feature_disabled("SmartSupport")
    end
end
