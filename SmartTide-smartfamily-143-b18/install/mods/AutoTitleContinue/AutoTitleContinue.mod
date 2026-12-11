return {
    version = "1.0.0",
    run = function()
        fassert(rawget(_G, "new_mod"), "`AutoTitleContinue` encountered an error loading the Darktide Mod Framework.")

        new_mod("AutoTitleContinue", {
            mod_script       = "AutoTitleContinue/scripts/mods/AutoTitleContinue/AutoTitleContinue",
            mod_data         = "AutoTitleContinue/scripts/mods/AutoTitleContinue/AutoTitleContinue_data",
            mod_localization = "AutoTitleContinue/scripts/mods/AutoTitleContinue/AutoTitleContinue_localization",
        })
    end,
    load_after = {
        "dmf",
        "ErrorTracker",
    },
    packages = {},
}
