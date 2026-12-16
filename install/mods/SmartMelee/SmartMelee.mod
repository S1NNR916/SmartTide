return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartMelee requires Darktide Mod Framework")
        new_mod("SmartMelee", {
            mod_script = "SmartMelee/scripts/mods/SmartMelee/SmartMelee",
            mod_data = "SmartMelee/scripts/mods/SmartMelee/SmartMelee_data",
            mod_localization = "SmartMelee/scripts/mods/SmartMelee/SmartMelee_localization",
        })
    end,
    packages = {},
    version = "4.7.10.91",
}
