-- File: RerollContracts/RerollContracts.mod
return {
    run = function()
        fassert(_G.new_mod, "`RerollContracts` encountered an error loading the Darktide Mod Framework.")

        new_mod("RerollContracts", {
            mod_script       = "RerollContracts/scripts/mods/RerollContracts/RerollContracts",
            mod_data         = "RerollContracts/scripts/mods/RerollContracts/RerollContracts_data",
            mod_localization = "RerollContracts/scripts/mods/RerollContracts/RerollContracts_localization",
        })
    end,
    load_after = {
    },
    packages = {},
}