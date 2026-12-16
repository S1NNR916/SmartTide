return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`SmartAiming` encountered an error loading the Darktide Mod Framework.")

        new_mod("SmartAiming", {
            mod_script       = "SmartAiming/scripts/mods/SmartAiming/SmartAiming",
            mod_data         = "SmartAiming/scripts/mods/SmartAiming/SmartAiming_data",
            mod_localization = "SmartAiming/scripts/mods/SmartAiming/SmartAiming_localization",
        })
    end,
    packages = {},
    version = "4.7.10.113",
}
