return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`RollingSteelTimer` encountered an error loading the Darktide Mod Framework.")

        new_mod("RollingSteelTimer", {
            mod_script       = "RollingSteelTimer/scripts/mods/RollingSteelTimer/RollingSteelTimer",
            mod_data         = "RollingSteelTimer/scripts/mods/RollingSteelTimer/RollingSteelTimer_data",
            mod_localization = "RollingSteelTimer/scripts/mods/RollingSteelTimer/RollingSteelTimer_localization",
        })
    end,
    packages = {},
}
