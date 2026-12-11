return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartGore requires the Darktide Mod Framework (DMF).")
        new_mod("SmartGore", {
            mod_script = "SmartGore/scripts/mods/SmartGore/SmartGore",
            mod_data = "SmartGore/scripts/mods/SmartGore/SmartGore_data",
            mod_localization = "SmartGore/scripts/mods/SmartGore/SmartGore_localization",
        })
    end,
    packages = {},
    version = "2.1.6",
}
