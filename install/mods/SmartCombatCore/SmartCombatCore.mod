return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartCombatCore requires Darktide Mod Framework")
        new_mod("SmartCombatCore", {
            mod_script = "SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCore",
            mod_data = "SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCore_data",
            mod_localization = "SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCore_localization",
        })
    end,
    packages = {},
    version = "4.7.10.53",
}
