return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`AutoTag_Survey` encountered an error loading the Darktide Mod Framework.")

		new_mod("AutoTag_Survey", {
			mod_script       = "AutoTag_Survey/scripts/mods/AutoTag_Survey/AutoTag_Survey",
			mod_data         = "AutoTag_Survey/scripts/mods/AutoTag_Survey/AutoTag_Survey_data",
			mod_localization = "AutoTag_Survey/scripts/mods/AutoTag_Survey/AutoTag_Survey_localization",
		})
	end,
	packages = {},
	version = "2.6.0",
}
