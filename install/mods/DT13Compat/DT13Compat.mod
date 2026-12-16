return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`DT13Compat` requires Darktide Mod Framework.")
        new_mod("DT13Compat", {
            mod_script       = "DT13Compat/scripts/mods/DT13Compat/DT13Compat",
            mod_data         = "DT13Compat/scripts/mods/DT13Compat/DT13Compat_data",
            mod_localization = "DT13Compat/scripts/mods/DT13Compat/DT13Compat_localization",
        })
    end,
    packages = {},
    version = "1.1.0",
}
