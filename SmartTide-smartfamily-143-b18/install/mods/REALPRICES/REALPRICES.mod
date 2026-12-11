return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`REALPRICES` encountered an error loading the Darktide Mod Framework.")

        new_mod("REALPRICES", {
            mod_script       = "REALPRICES/scripts/mods/REALPRICES/REALPRICES",
            mod_data         = "REALPRICES/scripts/mods/REALPRICES/REALPRICES_data",
            mod_localization = "REALPRICES/scripts/mods/REALPRICES/REALPRICES_localization",
        })
    end,
    packages = {},
}
