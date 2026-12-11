return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`prophet_safe_zone` encountered an error loading the Darktide Mod Framework.")

		new_mod("prophet_safe_zone", {
			mod_script       = "prophet_safe_zone/scripts/mods/prophet_safe_zone/prophet_safe_zone",
			mod_data         = "prophet_safe_zone/scripts/mods/prophet_safe_zone/prophet_safe_zone_data",
			mod_localization = "prophet_safe_zone/scripts/mods/prophet_safe_zone/prophet_safe_zone_localization",
		})
	end,
	packages = {},
}
