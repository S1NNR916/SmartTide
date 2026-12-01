return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartWeaponReports requires Darktide Mod Framework")
        new_mod("SmartWeaponReports", {
            mod_script = "SmartWeaponReports/scripts/mods/SmartWeaponReports/SmartWeaponReports",
            mod_data = "SmartWeaponReports/scripts/mods/SmartWeaponReports/SmartWeaponReports_data",
            mod_localization = "SmartWeaponReports/scripts/mods/SmartWeaponReports/SmartWeaponReports_localization",
        })
    end,
    packages = {},
    version = "4.7.10.62",
}
