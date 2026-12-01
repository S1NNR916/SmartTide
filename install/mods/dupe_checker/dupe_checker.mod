return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`dupe_checker` encountered an error loading the Darktide Mod Framework.")

		new_mod("dupe_checker", {
			mod_script       = "dupe_checker/scripts/mods/dupe_checker/dupe_checker",
			mod_data         = "dupe_checker/scripts/mods/dupe_checker/dupe_checker_data",
			mod_localization = "dupe_checker/scripts/mods/dupe_checker/dupe_checker_localization",
		})
	end,
	packages = {},
	-- Semver. Must match the version on the Nexus upload, or a bug report
	-- cannot be tied to the code that produced it.
	version = "1.1.1",
	-- The number in the mod's Nexus URL, as a string. Confirmed against the live
	-- API 2026-08-13: mod 1178 is "Dupe Checker", author Blink0x29a. It is what
	-- lets the loader and Vortex recognise an update instead of treating the
	-- folder as anonymous Lua. Point it at the wrong page and every user is
	-- offered somebody else's mod as an update.
	mod_id = "1178",
}
