return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`PenanceAdvisor` encountered an error loading the Darktide Mod Framework.")

		new_mod("PenanceAdvisor", {
			mod_script = "PenanceAdvisor/scripts/mods/PenanceAdvisor/PenanceAdvisor",
			mod_data = "PenanceAdvisor/scripts/mods/PenanceAdvisor/PenanceAdvisor_data",
			mod_localization = "PenanceAdvisor/scripts/mods/PenanceAdvisor/PenanceAdvisor_localization",
		})
	end,
	packages = {},
	version = "1.3.4-jpl-4.7.30.18",
}
