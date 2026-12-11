-- Legacy v4.4 runtime orchestrated by SmartCombatCore. Only native input arbiter can inject.
local M = {}
local mod = get_mod("SmartCombatCore")
local modules_outer = {}
local modules_inner = {}
modules_outer["SmartSupport"] = mod:io_dofile("SmartSupport/scripts/mods/SmartSupport/SmartSupportResourcePolicies")
modules_outer["SmartAbilities"] = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesUsageContext")
modules_outer["SmartDefense"] = mod:io_dofile("SmartDefense/scripts/mods/SmartDefense/SmartDefenseAttackTaxonomy")
modules_inner["SmartSupport"] = mod:io_dofile("SmartSupport/scripts/mods/SmartSupport/SmartSupportConsumableTransactions")
modules_inner["SmartCombatCore"] = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatTelemetryAndPersistence")
modules_inner["SmartAbilities"] = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesUsageAdaptation")
modules_inner["SmartDefense"] = mod:io_dofile("SmartDefense/scripts/mods/SmartDefense/SmartDefenseAttackFamilyAdaptation")
local outer_order = {
    {"SmartSupport", 1},
    {"SmartAbilities", 2},
    {"SmartSupport", 3},
    {"SmartDefense", 4},
}
local inner_order = {
    {"SmartSupport", 1},
    {"SmartCombatCore", 2},
    {"SmartAbilities", 3},
    {"SmartDefense", 4},
    {"SmartCombatCore", 5},
    {"SmartAbilities", 6},
    {"SmartDefense", 7},
    {"SmartCombatCore", 8},
    {"SmartSupport", 9},
}
function M.install(mod)
    local shared = setmetatable({mod = mod}, {__index = _G})
    for index, row in ipairs(outer_order) do
        local entry = modules_outer[row[1]] and modules_outer[row[1]][row[2]]
        assert(type(entry)=="function", "v44 missing outer #"..index)
        entry(shared)
    end
    for index, row in ipairs(inner_order) do
        local entry = modules_inner[row[1]] and modules_inner[row[1]][row[2]]
        assert(type(entry)=="function", "v44 missing inner #"..index)
        entry(shared)
    end
end
return M
