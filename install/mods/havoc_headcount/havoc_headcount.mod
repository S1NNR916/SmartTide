return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`havoc_headcount` encountered an error loading the Darktide Mod Framework.")

		new_mod("havoc_headcount", {
			mod_script       = "havoc_headcount/scripts/mods/havoc_headcount/havoc_headcount",
			mod_data         = "havoc_headcount/scripts/mods/havoc_headcount/havoc_headcount_data",
			mod_localization = "havoc_headcount/scripts/mods/havoc_headcount/havoc_headcount_localization",
		})
	end,
	packages = {},
}
