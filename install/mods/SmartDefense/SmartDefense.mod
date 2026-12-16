return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartDefense requires Darktide Mod Framework")
        new_mod("SmartDefense", {
            mod_script = "SmartDefense/scripts/mods/SmartDefense/SmartDefense",
            mod_data = "SmartDefense/scripts/mods/SmartDefense/SmartDefense_data",
            mod_localization = "SmartDefense/scripts/mods/SmartDefense/SmartDefense_localization",
        })
    end,
    packages = {},
    version = "4.7.10.56",
}
