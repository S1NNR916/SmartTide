return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartRecoil requires the Darktide Mod Framework (DMF).")
        new_mod("SmartRecoil", {
            mod_script = "SmartRecoil/scripts/mods/SmartRecoil/SmartRecoil",
            mod_data = "SmartRecoil/scripts/mods/SmartRecoil/SmartRecoil_data",
            mod_localization = "SmartRecoil/scripts/mods/SmartRecoil/SmartRecoil_localization",
        })
    end,
    packages = {},
}
