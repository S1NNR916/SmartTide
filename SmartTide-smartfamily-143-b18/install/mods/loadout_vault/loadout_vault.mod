return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`loadout_vault` encountered an error loading the Darktide Mod Framework.")

		new_mod("loadout_vault", {
			mod_script       = "loadout_vault/scripts/mods/loadout_vault/loadout_vault",
			mod_data         = "loadout_vault/scripts/mods/loadout_vault/loadout_vault_data",
			mod_localization = "loadout_vault/scripts/mods/loadout_vault/loadout_vault_localization",
		})
	end,
	packages = {},
}
