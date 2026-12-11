-- Smart Family v4.7.10.47: small load-only facade.
-- Preserve original part indexes, execution order and one shared scope.
local mod = get_mod("SmartCombatCore")
local parts = {}
-- Original installer part 1
local loaders_1 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatConfig_01"),
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatConfig_02"),
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatConfig_03"),
}
parts[1] = function(shared)
    for i=1,#loaders_1 do
        local install = loaders_1[i]
        assert(type(install)=="function", "SmartCombatCore part 1 subpart "..i)
        install(shared)
    end
end
-- Original installer part 3
local loaders_3 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatEvidence_01"),
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatEvidence_02"),
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatEvidence_03"),
}
parts[3] = function(shared)
    for i=1,#loaders_3 do
        local install = loaders_3[i]
        assert(type(install)=="function", "SmartCombatCore part 3 subpart "..i)
        install(shared)
    end
end
-- Original installer part 9
local loaders_9 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatAbilityPetState"),
}
parts[9] = function(shared)
    for i=1,#loaders_9 do
        local install = loaders_9[i]
        assert(type(install)=="function", "SmartCombatCore part 9 subpart "..i)
        install(shared)
    end
end
-- Original installer part 11
local loaders_11 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatStaminaTelemetry"),
}
parts[11] = function(shared)
    for i=1,#loaders_11 do
        local install = loaders_11[i]
        assert(type(install)=="function", "SmartCombatCore part 11 subpart "..i)
        install(shared)
    end
end
-- Original installer part 15
local loaders_15 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration"),
}
parts[15] = function(shared)
    for i=1,#loaders_15 do
        local install = loaders_15[i]
        assert(type(install)=="function", "SmartCombatCore part 15 subpart "..i)
        install(shared)
    end
end
-- Original installer part 17
local loaders_17 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCompanionPriority"),
}
parts[17] = function(shared)
    for i=1,#loaders_17 do
        local install = loaders_17[i]
        assert(type(install)=="function", "SmartCombatCore part 17 subpart "..i)
        install(shared)
    end
end
-- Original installer part 19
local loaders_19 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputSchema"),
}
parts[19] = function(shared)
    for i=1,#loaders_19 do
        local install = loaders_19[i]
        assert(type(install)=="function", "SmartCombatCore part 19 subpart "..i)
        install(shared)
    end
end
-- Original installer part 21
local loaders_21 = {
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_01"),
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02"),
    mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03"),
}
parts[21] = function(shared)
    for i=1,#loaders_21 do
        local install = loaders_21[i]
        assert(type(install)=="function", "SmartCombatCore part 21 subpart "..i)
        install(shared)
    end
end
return parts
