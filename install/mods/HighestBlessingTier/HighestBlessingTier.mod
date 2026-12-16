return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`HighestBlessingTier` encountered an error loading the Darktide Mod Framework.")

        new_mod("HighestBlessingTier", {
            mod_script       = "HighestBlessingTier/scripts/mods/HighestBlessingTier/HighestBlessingTier",
            mod_data         = "HighestBlessingTier/scripts/mods/HighestBlessingTier/HighestBlessingTier_data",
            mod_localization = "HighestBlessingTier/scripts/mods/HighestBlessingTier/HighestBlessingTier_localization",
        })
    end,
    packages = {},
}
