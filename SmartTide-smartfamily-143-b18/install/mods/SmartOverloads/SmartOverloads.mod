return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`SmartOverloads` encountered an error loading the Darktide Mod Framework.")

		new_mod("SmartOverloads", {
			mod_script       = "SmartOverloads/scripts/mods/SmartOverloads/SmartOverloads",
			mod_data         = "SmartOverloads/scripts/mods/SmartOverloads/SmartOverloads_data",
			mod_localization = "SmartOverloads/scripts/mods/SmartOverloads/SmartOverloads_localization",
		})
	end,
	packages = {},
}
