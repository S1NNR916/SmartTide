-- Smart Family v4.7.10.47: dependency-ordered semantic SmartMelee module installer.
-- Preserve Core part indices 5/10/13/20 and shared _ENV; no new input owner.
local mod = get_mod("SmartCombatCore")
local parts = {}
-- Original installer part 5
local loaders_5 = {
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility"),
}
parts[5] = function(shared)
    for i=1,#loaders_5 do
        local install = loaders_5[i]
        assert(type(install)=="function", "SmartMelee part 5 subpart "..i)
        install(shared)
    end
end
-- Original installer part 10
local loaders_10 = {
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeThreatContext"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialLifecycle"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeCatalogDiagnostics"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeDamageCache"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeTargetGeometry"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeChargeAndExecutionState"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle"),
}
parts[10] = function(shared)
    for i=1,#loaders_10 do
        local install = loaders_10[i]
        assert(type(install)=="function", "SmartMelee part 10 subpart "..i)
        install(shared)
    end
end
-- Original installer part 13
local loaders_13 = {
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeCounterTiming"),
}
parts[13] = function(shared)
    for i=1,#loaders_13 do
        local install = loaders_13[i]
        assert(type(install)=="function", "SmartMelee part 13 subpart "..i)
        install(shared)
    end
end
-- Original installer part 20
local loaders_20 = {
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeInputPrimitives"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrainingCounter"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeDualShivsThrow"),
    mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger"),
}
parts[20] = function(shared)
    for i=1,#loaders_20 do
        local install = loaders_20[i]
        assert(type(install)=="function", "SmartMelee part 20 subpart "..i)
        install(shared)
    end
end
return parts
