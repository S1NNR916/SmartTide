return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`shared_progress` encountered an error loading the Darktide Mod Framework.")

		new_mod("shared_progress", {
			mod_script       = "shared_progress/scripts/mods/shared_progress/shared_progress",
			mod_data         = "shared_progress/scripts/mods/shared_progress/shared_progress_data",
			mod_localization = "shared_progress/scripts/mods/shared_progress/shared_progress_localization",
		})
	end,
	packages = {},
}
