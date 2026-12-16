local mod = get_mod("god_stat_checker")

-- Experimental features behind the "Test" settings group. This module owns the
-- flag list; the main file asks mod.settings.test[key] at its few integration
-- points. Everything here defaults OFF, exists to be tried, and may change or
-- disappear between releases -- the group description says so out loud.
local Experimental = {}

-- setting_id drives the options page and localization; key is how code asks.
Experimental.FEATURES = {
	-- Atohmik's scheme (Nexus mod 1138 posts, 2026-08-05): red cards for the
	-- best dump stat on a FINISHED weapon (nothing left to upgrade, judged by
	-- the mod's own audit of the game's caps -- no other mod involved), gold
	-- for the best dump stat still improvable, the usual ladder/black for
	-- everything else.
	{ setting_id = "opt_test_maxout_scheme", key = "maxout_scheme" },
	-- Grids open already sorted by "God Roll Tiers" instead of the saved sort.
	{ setting_id = "opt_test_auto_god_sort", key = "auto_god_sort" },
	-- Within "God Roll Tiers", finished god rolls sort above unfinished ones.
	{ setting_id = "opt_test_sainted_sort_first", key = "sainted_sort_first" },
}

return Experimental
