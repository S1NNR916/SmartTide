return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartAbilities requires Darktide Mod Framework")
        new_mod("SmartAbilities", {
            mod_script = "SmartAbilities/scripts/mods/SmartAbilities/SmartAbilities",
            mod_data = "SmartAbilities/scripts/mods/SmartAbilities/SmartAbilities_data",
            mod_localization = "SmartAbilities/scripts/mods/SmartAbilities/SmartAbilities_localization",
        })
    end,
    packages = {},
    version = "4.7.10.55",
}
