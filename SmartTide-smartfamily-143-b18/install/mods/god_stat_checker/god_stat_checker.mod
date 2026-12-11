return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`god_stat_checker` encountered an error loading the Darktide Mod Framework.")

		new_mod("god_stat_checker", {
			mod_script       = "god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker",
			mod_data         = "god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_data",
			mod_localization = "god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_localization",
		})
	end,
	load_after = {
		"modding_tools",
		"red_weapons_at_home",
	},
	packages = {},
	-- Kept in step with MOD_VERSION in the main script, which is what gets sent
	-- with a vote. Two versions that disagree make a bug report unanswerable.
	version = "1.1.3",
	-- The Nexus id, as a string -- the same shape ChatBlock ("68") and
	-- NumericUI ("14") use. This is what ties the installed folder back to a
	-- mod page, so the loader and Vortex can tell an update exists rather than
	-- treating the folder as an anonymous pile of Lua.
	--
	-- MUST match the number in the mod's Nexus URL. Point it at the wrong page
	-- and every user is offered somebody else's mod as an update.
	mod_id = "1138",
}
