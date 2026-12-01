return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`SmartPetCommander` encountered an error loading the Darktide Mod Framework.")

		new_mod("SmartPetCommander", {
			mod_script       = "SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetCommander",
			mod_data         = "SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetCommander_data",
			mod_localization = "SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetCommander_localization",
		})
	end,
	packages = {},
    version = "4.7.10.52",
}
