-- ###################################################################
-- ##### Breed manifest ##############################################
-- ###################################################################
--
-- Single source of truth for which breeds exist, what tier they default to,
-- and which get a custom-mode checkbox. AutoTag_Survey_data.lua builds its widgets
-- from this and AutoTag_Survey.lua derives PRIORITY_DEFAULTS from it, so the breed
-- list is written down exactly once.
--
-- Pure data with no dependencies, because AutoTag_Survey_localization.lua loads it
-- during the localization phase - before the script phase exists. That file
-- publishes it as mod.BREEDS / mod.TAG_ORDER for the data file and the script.
--
-- Display names are NOT generated from this table. Each is a distinct human
-- translation, i.e. real content rather than duplication, so they stay written
-- out as literal entries in localization/breeds.lua. check_options.lua asserts
-- that every breed here has both a priority_<breed> and (if taggable) a
-- tag_<breed> localization.
--
--   tier  priority_<breed> dropdown default, and the migration baseline
--   tag   nil = no custom-mode checkbox at all; true/false = checkbox default
--
local BREEDS = {
	{breed = "chaos_beast_of_nurgle",     tier = "medium", tag = true},
	{breed = "chaos_plague_ogryn",        tier = "medium", tag = true},
	{breed = "chaos_spawn",               tier = "medium", tag = false},
	{breed = "chaos_ogryn_houndmaster",   tier = "medium", tag = true},
	{breed = "cultist_captain",           tier = "medium"},
	{breed = "renegade_captain",          tier = "medium"},
	{breed = "renegade_twin_captain",     tier = "medium"},
	{breed = "renegade_twin_captain_two", tier = "medium"},
	{breed = "chaos_hound",               tier = "high", tag = true},
	{breed = "chaos_armored_hound",       tier = "high", tag = true},
	{breed = "chaos_hound_mutator",       tier = "high"},
	{breed = "renegade_netgunner",        tier = "high", tag = true},
	{breed = "cultist_mutant",            tier = "high", tag = false},
	{breed = "cultist_mutant_mutator",    tier = "high"},
	{breed = "renegade_sniper",           tier = "high", tag = true},
	{breed = "cultist_flamer",            tier = "high", tag = true},
	{breed = "renegade_flamer",           tier = "high", tag = true},
	{breed = "renegade_flamer_mutator",   tier = "high"},
	{breed = "cultist_grenadier",         tier = "high", tag = true},
	{breed = "renegade_grenadier",        tier = "high", tag = true},
	{breed = "renegade_gunner",           tier = "medium", tag = true},
	{breed = "cultist_gunner",            tier = "medium", tag = true},
	{breed = "renegade_plasma_gunner",    tier = "medium", tag = true},
	{breed = "chaos_ogryn_gunner",        tier = "medium", tag = true},
	{breed = "chaos_ogryn_bulwark",       tier = "medium", tag = false},
	{breed = "chaos_ogryn_executor",      tier = "medium", tag = true},
	{breed = "renegade_executor",         tier = "medium", tag = true},
	{breed = "renegade_berzerker",        tier = "medium", tag = true},
	{breed = "cultist_berzerker",         tier = "medium", tag = true},
	{breed = "renegade_shocktrooper",     tier = "medium", tag = true},
	{breed = "cultist_shocktrooper",      tier = "medium", tag = true},
	{breed = "renegade_radio_operator",   tier = "medium"},
	{breed = "renegade_rifleman",         tier = "low"},
	{breed = "cultist_ritualist",         tier = "low"},
	{breed = "chaos_mutator_ritualist",   tier = "low"},
	-- Daemonhost stays disabled so the automation does not draw attention to an
	-- unalerted witch. Poxburster is deliberately High in this pack: normal
	-- Survey may tag it at long range when it is actually on-screen and visible,
	-- but it is NOT part of the 40m no-LOS emergency wall scan.
	{breed = "chaos_daemonhost",          tier = "disabled", tag = true},
	{breed = "chaos_mutator_daemonhost",  tier = "disabled"},
	{breed = "chaos_poxwalker_bomber",    tier = "high", tag = true},
	-- Taggable, and the one enemy breed the manifest was missing. A scripted
	-- gunship flyby rather than something worth calling out, so Low with no
	-- custom-mode checkbox.
	{breed = "attack_valkyrie",           tier = "low"},
}

-- The custom-mode checkbox list was hand-written in a different order than the
-- priority dropdowns. Preserved verbatim so the options menu does not reshuffle
-- under existing users.
local TAG_ORDER = {
	"cultist_flamer", "renegade_flamer", "renegade_netgunner",
	"renegade_sniper", "cultist_grenadier", "renegade_grenadier",
	"chaos_hound", "chaos_armored_hound", "cultist_berzerker",
	"renegade_berzerker", "chaos_poxwalker_bomber", "renegade_gunner",
	"renegade_plasma_gunner", "cultist_gunner", "renegade_shocktrooper",
	"cultist_shocktrooper", "chaos_ogryn_executor", "chaos_ogryn_gunner",
	"chaos_ogryn_bulwark", "renegade_executor", "chaos_spawn",
	"cultist_mutant", "chaos_beast_of_nurgle", "chaos_plague_ogryn",
	"chaos_ogryn_houndmaster", "chaos_daemonhost",
}

return {
	BREEDS = BREEDS,
	TAG_ORDER = TAG_ORDER,
}
