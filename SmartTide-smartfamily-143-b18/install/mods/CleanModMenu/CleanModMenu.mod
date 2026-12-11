return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`CleanModMenu` encountered an error loading the Darktide Mod Framework.")

        new_mod("CleanModMenu", {
            mod_script       = "CleanModMenu/scripts/mods/CleanModMenu/CleanModMenu",
            mod_data         = "CleanModMenu/scripts/mods/CleanModMenu/CleanModMenu_data",
            mod_localization = "CleanModMenu/scripts/mods/CleanModMenu/CleanModMenu_localization",
        })
    end,
    packages = {},
}
