return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartSupport requires Darktide Mod Framework")
        new_mod("SmartSupport", {
            mod_script = "SmartSupport/scripts/mods/SmartSupport/SmartSupport",
            mod_data = "SmartSupport/scripts/mods/SmartSupport/SmartSupport_data",
            mod_localization = "SmartSupport/scripts/mods/SmartSupport/SmartSupport_localization",
        })
    end,
    packages = {},
    version = "4.7.10.48",
}
