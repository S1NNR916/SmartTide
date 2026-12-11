-- God Stat Checker -- ideal dump stat per weapon.
--
-- Each weapon lists its dump stat options IN ORDER. The first option is the
-- preferred dump stat and scores a full god roll (gold). Any later option is a
-- valid dump for a different build and scores an alternate god roll (alt colour).
--
-- A weapon only qualifies at all when its lowest stat is one of these AND every
-- other stat is at or above the god-roll threshold.
--
--   stat = the stat that should take the low roll (a stat display_name key)
--   short = one terse line for the compact panel
--   guide = true on the ONE option the community dump stat guide itself picks.
--          An explicit field, never parsed back out of the English prose in
--          `short`. Weapons where the guide marks more than one option
--          (conditional picks per mark or blessing) carry it on none of them.
--   note = the full reasoning, shown when the panel is expanded. Why that option, shown verbatim in the weapon detail panel. Plain
--          English rather than a localisation key, so edit it freely.
--
-- Notes are assembled from, in order: the condition the guide gives; a reason
-- (anything opening "Best guess:" is reasoning, not a sourced claim); which
-- classes actually run it, measured from the build sample and only stated for
-- weapons more than one class can use; the build counts; and what the stat does.
--
-- TWO SOURCES, and the notes say which is which:
--   1. The community dump stat guide by Reddit u/Do0m3d_1804
--      (https://steamcommunity.com/sharedfiles/filedetails/?id=3510913179,
--      updated 2026-07-21).
--   2. What people actually run: 742 published builds with a clear dump stat,
--      sampled from darktide.gameslantern.com across all seven classes.
-- Options are ordered by build evidence, falling back to the guide where the
-- sample was thin. Every option was checked against the weapon's real base_stats,
-- so a stat the weapon does not have cannot appear here.
--
-- Lookup order: by_archetype[class][mark] -> by_archetype[class][family]
--            -> by_mark[mark] -> by_family[family]

local by_mark = {
	-- Heavy Stubber Mk II
	ogryn_heavystubber_p2_m1 = {
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "Mk II · guide + 4/5 agree",
			guide = true,
			note = "Best guess: Correct for Mk II, which is the precision mark. The dump stat guide picks this, and 4 of 5 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "1/5 agree",
			note = "Best guess: Only if a blessing is already holding your spread together. 1 of 5 published builds dumps this. Recoil and how fast spread recovers.",
		},
	},
	-- Heavy Stubber Mk IIa
	ogryn_heavystubber_p2_m2 = {
		{
			stat = "loc_stats_display_range_stat",
			short = "Mk IIa and Mk IIIa · guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Distance before damage starts falling off.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "Mk II · no sample data",
			note = "Best guess: Correct for Mk II, which is the precision mark. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Heavy Stubber Mk IIIa
	ogryn_heavystubber_p2_m3 = {
		{
			stat = "loc_stats_display_range_stat",
			short = "Mk IIa and Mk IIIa · guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Distance before damage starts falling off.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "Mk II · no sample data",
			note = "Best guess: Correct for Mk II, which is the precision mark. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Kickback
	ogryn_thumper_p1_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 6/6 agree",
			guide = true,
			note = "The dump stat guide picks this, and 6 of 6 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Rumbler
	ogryn_thumper_p1_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 10/11 agree",
			guide = true,
			note = "The dump stat guide picks this, and 10 of 11 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Heavy Eviscerator Mk III
	chainsword_2h_p1_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 3/4 agree",
			guide = true,
			note = "The dump stat guide picks this, and 3 of 4 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "1/4 agree",
			note = "Best guess: The Mk XV leans on sweeping, so this is the pick when a blessing is already carrying your cleave. 1 of 4 published builds dumps this. How many enemies one swing passes through.",
		},
	},
	-- Heavy Eviscerator Mk XV
	chainsword_2h_p1_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "3/3 agree",
			note = "3 of 3 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "guide's pick",
			guide = true,
			note = "Best guess: The Mk XV leans on sweeping, so this is the pick when a blessing is already carrying your cleave. The dump stat guide picks this. How many enemies one swing passes through.",
		},
	},
	-- Combat Axe Mk III
	combataxe_p1_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 5/5 agree",
			guide = true,
			note = "Split across classes (Hive Scum x2, Veteran x2, Arbites x2). The dump stat guide picks this, and 5 of 5 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Combat Axe Mk V (Antax)
	combataxe_p1_m2 = {
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. How many enemies one swing passes through.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "no sample data",
			note = "Split across classes (Hive Scum x2, Veteran x2, Arbites x2). No Mk V build appears in the current sample. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Combat Axe Mk VIII (Rashad)
	combataxe_p1_m3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 1/1 agree",
			guide = true,
			note = "Split across classes (Hive Scum x2, Veteran x2, Arbites x2). The dump stat guide picks this, and 1 of 1 published builds agrees. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Duelling Sword Mk II
	combatsword_p3_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "Split across classes (Psyker x5, Veteran x4, Zealot x2). The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "single-target play · no sample data",
			note = "Best guess: The duelling sword is a single-target fencing weapon, so cleave barely comes up. Some players rate this above dumping Mobility for that reason. Mostly Psyker builds (2 of 4). Damage kept as a swing passes through enemies.",
		},
	},
	-- Duelling Sword Mk IV
	combatsword_p3_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 10/14 agree",
			guide = true,
			note = "Split across classes (Psyker x5, Veteran x4, Zealot x2). The dump stat guide picks this, and 10 of 14 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "single-target play · 4/14 agree",
			note = "Best guess: The duelling sword is a single-target fencing weapon, so cleave barely comes up. Some players rate this above dumping Mobility for that reason. Mostly Psyker builds (2 of 4). 4 of 14 published builds dump this. Damage kept as a swing passes through enemies.",
		},
	},
	-- Duelling Sword Mk V
	combatsword_p3_m3 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "guide + 1/2 agree",
			guide = true,
			note = "The dump stat guide picks this, and 1 of 2 published builds agrees. Stamina cost of blocking and pushing.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "1/2 agree",
			note = "Split across classes (Psyker x5, Veteran x4, Zealot x2). 1 of 2 published builds dumps this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Braced Autogun Mk II
	autogun_p2_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "1/3 agree",
			note = "Mostly Veteran builds (2 of 4). 1 of 3 published builds dumps this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide's pick",
			guide = true,
			note = "Best guess: The guide picks this; the sampled builds preferred Mobility. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "1/3 agree",
			note = "Best guess: Braced builds that fire in controlled bursts rather than emptying the magazine. 1 of 3 published builds dumps this. Magazine and reserve ammo.",
		},
	},
	-- Braced Autogun Mk IV
	autogun_p2_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "2/3 agree",
			note = "Mostly Veteran builds (2 of 4). 2 of 3 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide's pick",
			guide = true,
			note = "Best guess: The guide picks this; the sampled builds preferred Mobility. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "1/3 agree",
			note = "Best guess: Only if a blessing or brace talent is already controlling the recoil. 1 of 3 published builds dumps this. Recoil and how fast spread recovers.",
		},
	},
	-- Braced Autogun Mk VIII
	autogun_p2_m3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 1/2 agree",
			guide = true,
			note = "Mostly Veteran builds (2 of 4). The dump stat guide picks this, and 1 of 2 published builds agrees. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "1/2 agree",
			note = "Best guess: Only if a blessing or brace talent is already controlling the recoil. 1 of 2 published builds dumps this. Recoil and how fast spread recovers.",
		},
	},
	-- Combat Shotgun Mk VI
	shotgun_p1_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 1/1 agree",
			guide = true,
			note = "Split across classes (Arbites x2, Veteran x2, Hive Scum x1). The dump stat guide picks this, and 1 of 1 published builds agrees. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Combat Shotgun Mk VII
	shotgun_p1_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 3/4 agree",
			guide = true,
			note = "Split across classes (Arbites x2, Veteran x2, Hive Scum x1). The dump stat guide picks this, and 3 of 4 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "1/4 agree",
			note = "Best guess: Shotgun reserves stretch far if you are not firing into empty space. 1 of 4 published builds dumps this. Magazine and reserve ammo.",
		},
	},
	-- Combat Shotgun Mk IX
	shotgun_p1_m3 = {
		{
			stat = "loc_stats_display_stability_stat",
			short = "guide + 1/2 agree",
			guide = true,
			note = "Best guess: Close-range builds not holding a tight pattern. The dump stat guide picks this, and 1 of 2 published builds agrees. Recoil and how fast spread recovers.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "1/2 agree",
			note = "Split across classes (Arbites x2, Veteran x2, Hive Scum x1). 1 of 2 published builds dumps this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Infantry Autogun Mk I
	autogun_p1_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 1/1 agree",
			guide = true,
			note = "Mostly Hive Scum builds (4 of 6). The dump stat guide picks this, and 1 of 1 published builds agrees. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Infantry Autogun Mk V
	autogun_p1_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "5/6 agree",
			note = "Mostly Hive Scum builds (4 of 6). 5 of 6 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "guide + 1/6 agree",
			guide = true,
			note = "Best guess: For sustained-fire builds that actually run the magazine dry. The dump stat guide picks this, and 1 of 6 published builds agrees. Magazine and reserve ammo.",
		},
	},
	-- Infantry Autogun Mk VIII
	autogun_p1_m3 = {
		{
			stat = "loc_stats_display_ammo_stat",
			short = "guide + 1/1 agree",
			guide = true,
			note = "Best guess: For sustained-fire builds that actually run the magazine dry. The dump stat guide picks this, and 1 of 1 published builds agrees. Magazine and reserve ammo.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "no sample data",
			note = "Mostly Hive Scum builds (4 of 6). Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Spearhead Boltgun Mk IIb
	bolter_p1_m1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "12/15 agree",
			note = "Split across classes (Zealot x9, Veteran x7, Arbites x6). 12 of 15 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide + 3/15 agree",
			guide = true,
			note = "Best guess: Bolt rounds already punch through a line of chaff, so the extra carry-through is the least missed once Mobility is spoken for. The dump stat guide picks this, and 3 of 15 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Spearhead Boltgun Mk III
	bolter_p1_m2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "10/11 agree",
			note = "Split across classes (Zealot x9, Veteran x7, Arbites x6). 10 of 11 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "guide + 1/11 agree",
			guide = true,
			note = "Best guess: Only if a blessing is already holding the recoil down. The dump stat guide picks this, and 1 of 11 published builds agrees. Recoil and how fast spread recovers.",
		},
	},
	-- Needle Pistol Mk II (the game labels it "MKII"; template m2)
	needlepistol_p1_m2 = {
		{
			stat = "loc_stats_display_power_stat",
			short = "Mk II · guide + 6/15 agree",
			note = "Best guess: The toxin does the work, so the stagger on impact is a fair trade. The Mk II is the one mark that prefers this over Damage. The dump stat guide picks this, and 6 of 15 published Mk II builds agree. Suppression and stagger on ranged hits.",
		},
		{
			stat = "loc_stats_display_damage_stat",
			short = "guide + 5/15 agree",
			note = "The toxin damage over time carries this weapon, so raw Damage is cheap to give up. The dump stat guide picks this, and 5 of 15 published Mk II builds agree. Base damage.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "3/15 agree",
			note = "Best guess: The needler fires slowly and precisely, so recoil recovery matters less than the shot itself. 3 of 15 published Mk II builds dump this. Recoil and how fast spread recovers.",
		},
	},
	-- Needle Pistol Mk VI (the game labels it "MkVI"; template m1)
	needlepistol_p1_m1 = {
		{
			stat = "loc_stats_display_damage_stat",
			short = "Mk VI · guide + 3/7 agree",
			note = "The toxin damage over time carries this weapon, so raw Damage is cheap to give up. The dump stat guide picks this, and 3 of 7 published Mk VI builds agree. Base damage.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "2/7 agree",
			note = "Best guess: The needler fires slowly and precisely, so recoil recovery matters less than the shot itself. 2 of 7 published Mk VI builds dump this. Recoil and how fast spread recovers.",
		},
		{
			stat = "loc_stats_display_power_stat",
			short = "guide + 1/7 agree",
			note = "Best guess: The toxin does the work, so the stagger on impact is a fair trade. The dump stat guide picks this, and 1 of 7 published Mk VI builds agrees. Suppression and stagger on ranged hits.",
		},
	},
}

local by_family = {
	-- Latrine Shovel
	ogryn_club_p1 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "guide + 3/3 agree",
			guide = true,
			note = "The dump stat guide picks this, and 3 of 3 published builds agree. Stamina cost of blocking and pushing.",
		},
	},
	-- Bully Club
	ogryn_club_p2 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "7/11 agree",
			note = "7 of 11 published builds dump this. Stamina cost of blocking and pushing.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 4/11 agree",
			guide = true,
			note = "Best guess: For Ogryns who dodge more than they block. The dump stat guide picks this, and 4 of 11 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Cleaver
	ogryn_combatblade_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 5/6 agree",
			guide = true,
			note = "The dump stat guide picks this, and 5 of 6 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "1/6 agree",
			note = "Best guess: Single-target focused Cleaver builds. 1 of 6 published builds dumps this. Damage kept as a swing passes through enemies.",
		},
	},
	-- Delver's Pickaxe
	ogryn_pickaxe_2h_p1 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "guide + 11/12 agree",
			guide = true,
			note = "The dump stat guide picks this, and 11 of 12 published builds agrees. Stamina cost of blocking and pushing.",
		},
	},
	-- Battle Maul & Slab Shield
	ogryn_powermaul_slabshield_p1 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "keeps push + heavy · 5/8 agree",
			note = "80% Defences lets push + heavy repeat without draining stamina. 5 of 8 published builds dump this. Stamina cost of blocking and pushing.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "guide + 3/8 agree",
			guide = true,
			note = "Best guess: Trades sweep damage to keep 80% Defences, which is what the shield build wants. The dump stat guide picks this, and 3 of 8 published builds agree. Damage kept as a swing passes through enemies.",
		},
	},
	-- Power Maul (Ogryn)
	ogryn_powermaul_p1 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "guide + 16/16 agree",
			guide = true,
			note = "The dump stat guide picks this, and 16 of 16 published builds agree. Stamina cost of blocking and pushing.",
		},
	},
	-- Grenadier Gauntlet
	ogryn_gauntlet_p1 = {
		{
			stat = "loc_glossary_term_melee_damage",
			short = "guide + 16/16 agree",
			guide = true,
			note = "The dump stat guide picks this, and 16 of 16 published builds agree. Damage of the melee bash, not the grenade.",
		},
	},
	-- Twin-Linked Heavy Stubber
	ogryn_heavystubber_p1 = {
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide + 6/9 agree",
			guide = true,
			note = "The dump stat guide picks this, and 6 of 9 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "3/9 agree",
			note = "Best guess: Braced builds that are already controlling the spread. 3 of 9 published builds dump this. Recoil and how fast spread recovers.",
		},
	},
	-- Heavy Stubber (fallback)
	ogryn_heavystubber_p2 = {
		{
			stat = "loc_stats_display_range_stat",
			short = "Mk IIa and Mk IIIa · guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Distance before damage starts falling off.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "Mk II · no sample data",
			note = "Best guess: Correct for Mk II, which is the precision mark. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Ripper Gun
	ogryn_rippergun_p1 = {
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide + 4/11 agree",
			guide = true,
			note = "The dump stat guide picks this, and 4 of 11 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "3/11 agree",
			note = "Best guess: For builds that top up from ammo crates often enough not to feel the reserve. 3 of 11 published builds dump this. Magazine and reserve ammo.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "2/11 agree",
			note = "Best guess: Point-blank builds that are not trying to hold a pattern at range. 2 of 11 published builds dump this. Recoil and how fast spread recovers.",
		},
	},
	-- Thumper (fallback)
	ogryn_thumper_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Blaze Force Sword
	forcesword_p1 = {
		{
			stat = "loc_stats_display_warp_resist_stat",
			short = "guide + 6/11 agree",
			guide = true,
			note = "The dump stat guide picks this, and 6 of 11 published builds agree. Peril generated by the weapon.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "4/11 agree",
			note = "Best guess: For Psykers whose talents already cover peril, leaving Mobility as the spare stat. 4 of 11 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Blaze Force Greatsword
	forcesword_2h_p1 = {
		{
			stat = "loc_stats_display_warp_resist_stat",
			short = "guide + 19/23 agree",
			guide = true,
			note = "The dump stat guide picks this, and 19 of 23 published builds agree. Peril generated by the weapon.",
		},
		{
			stat = "loc_stats_display_defense_stat",
			short = "4/23 agree",
			note = "Best guess: The greatsword blocks well enough at 60% for builds that dodge more than they block. 4 of 23 published builds dump this. Stamina cost of blocking and pushing.",
		},
	},
	-- Voidblast Force Staff
	forcestaff_p1 = {
		{
			stat = "loc_stats_display_warp_resist_stat",
			short = "guide + 3/5 agree",
			guide = true,
			note = "The dump stat guide picks this, and 3 of 5 published builds agree. Peril generated by the weapon.",
		},
		{
			stat = "loc_stats_display_vent_speed",
			short = "1/5 agree",
			note = "Best guess: For builds that vent on cooldown anyway rather than mid-fight. 1 of 5 published builds dumps this. How fast peril is quelled.",
		},
	},
	-- Inferno Force Staff
	forcestaff_p2 = {
		{
			stat = "loc_stats_display_warp_resist_stat",
			short = "guide + 11/15 agree",
			guide = true,
			note = "The dump stat guide picks this, and 11 of 15 published builds agrees. Peril generated by the weapon.",
		},
		{
			stat = "loc_stats_display_vent_speed",
			short = "3/15 agree",
			note = "Best guess: For Psykers with strong peril management from talents, who would rather keep the burn. 3 of 15 published builds dump this. How fast peril is quelled.",
		},
	},
	-- Electrokinetic Force Staff
	forcestaff_p3 = {
		{
			stat = "loc_stats_display_charge_speed",
			short = "6/13 agree",
			note = "6 of 13 published builds dump this. How fast a charged shot charges.",
		},
		{
			stat = "loc_stats_display_vent_speed",
			short = "guide + 5/13 agree",
			guide = true,
			note = "Best guess: For builds that would rather charge faster than vent faster. The dump stat guide picks this, and 5 of 13 published builds agree. How fast peril is quelled.",
		},
		{
			stat = "loc_stats_display_warp_resist_stat",
			short = "2/13 agree",
			note = "Best guess: Only if your talents already keep peril under control. 2 of 13 published builds dump this. Peril generated by the weapon.",
		},
	},
	-- Voidstrike Force Staff
	forcestaff_p4 = {
		{
			stat = "loc_stats_display_vent_speed",
			short = "venting build · 4/5 agree",
			note = "4 of 5 published builds dump this. How fast peril is quelled.",
		},
		{
			stat = "loc_stats_display_explosion_stat",
			short = "guide + 1/5 agree",
			note = "Best guess: Single-target sniping builds that are not relying on splash. The dump stat guide picks this, and 1 of 5 published builds agrees. Explosion radius.",
		},
		{
			stat = "loc_stats_display_warp_resist_stat",
			short = "guide's pick",
			note = "Best guess: For builds with peril handled by talents, keeping the blast radius instead. The dump stat guide picks this. Peril generated by the weapon.",
		},
	},
	-- Power Sword
	powersword_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "with Slaughterer · guide + 7/12 agree",
			note = "Running Slaughterer. The dump stat guide picks this, and 7 of 12 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "with Brutal Momentum · guide + 5/12 agree",
			note = "Running Brutal Momentum or Sunder. The dump stat guide picks this, and 5 of 12 published builds agree. How many enemies one swing passes through.",
		},
	},
	-- Sapper Shovel
	combataxe_p3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 5/6 agree",
			guide = true,
			note = "The dump stat guide picks this, and 5 of 6 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_defense_stat",
			short = "1/6 agree",
			note = "Best guess: For players who dodge the shovel rather than block with it. 1 of 6 published builds dumps this. Stamina cost of blocking and pushing.",
		},
	},
	-- Helbore Lasgun
	lasgun_p2 = {
		{
			stat = "loc_stats_display_stability_stat",
			short = "default pick · guide + 3/5 agree",
			note = "The dump stat guide picks this, and 3 of 5 published builds agree. Recoil and how fast spread recovers.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "with Surgical · guide + 1/5 agree",
			note = "Running Surgical. The dump stat guide picks this, and 1 of 5 published builds agrees. Magazine and reserve ammo.",
		},
		{
			stat = "loc_stats_display_charge_speed",
			short = "1/5 agree",
			note = "Best guess: Only for builds that fire uncharged shots most of the time. 1 of 5 published builds dumps this. How fast a charged shot charges.",
		},
	},
	-- Thunder Hammer
	thunderhammer_2h_p1 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "guide + 8/8 agree",
			guide = true,
			note = "The dump stat guide picks this, and 8 of 8 published builds agree. Stamina cost of blocking and pushing.",
		},
	},
	-- Relic Blade
	powersword_2h_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 12/14 agree",
			guide = true,
			note = "The dump stat guide picks this, and 12 of 14 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_heat_management_powersword_2h",
			short = "2/14 agree",
			note = "Best guess: Viable if you activate in short bursts rather than holding the blade energised. 2 of 14 published builds dump this. Heat capacity before overheating.",
		},
	},
	-- Heavy Eviscerator (fallback)
	chainsword_2h_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 5/6 agree",
			guide = true,
			note = "The dump stat guide picks this, and 5 of 6 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "1/6 agree",
			note = "Best guess: The Mk XV leans on sweeping, so this is the pick when a blessing is already carrying your cleave. 1 of 6 published builds dumps this. How many enemies one swing passes through.",
		},
	},
	-- Purgation Flamer
	flamer_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "15/16 agree",
			note = "15 of 16 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_damage_stat",
			short = "burn is unaffected · guide + 1/16 agree",
			guide = true,
			note = "Only about 2 direct damage separates 60% from 80%, and the burn is unaffected. The dump stat guide picks this, and 1 of 16 published builds agrees. Base damage.",
		},
	},
	-- "Devil's Claw" Sword
	combatsword_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 8/12 agree",
			guide = true,
			note = "Split across classes (Zealot x3, Skitarii x3, Veteran x1). The dump stat guide picks this, and 8 of 12 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "3/12 agree",
			note = "Best guess: Works when a blessing such as Brutal Momentum is already carrying your cleave. Split across classes (Zealot x1, Psyker x1, Hive Scum x1). 3 of 12 published builds dump this. How many enemies one swing passes through.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "1/12 agree",
			note = "Best guess: For builds using the sword to pick off single targets rather than sweep hordes. 1 of 12 published builds dumps this. Damage kept as a swing passes through enemies.",
		},
	},
	-- Assault Chainaxe
	chainaxe_p1 = {
		-- The guide's split rather than a dump: 70 Defence / 70 Mobility. Met,
		-- it grades gold even though two bars sit low. ADDITIVE -- 6/8 builds
		-- still dump Mobility outright, so the options below stand unchanged.
		balanced = {
			{ stat = "loc_stats_display_defense_stat", min = 70 },
			{ stat = "loc_stats_display_mobility_stat", min = 70 },
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 6/8 agree",
			note = "Split across classes (Hive Scum x2, Veteran x2, Zealot x1). The dump stat guide picks this, and 6 of 8 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_defense_stat",
			short = "or split 70/70 · guide + 2/8 agree",
			note = "The guide splits these 70/70 rather than dumping either. The dump stat guide picks this, and 2 of 8 published builds agree. Stamina cost of blocking and pushing.",
		},
	},
	-- Assault Chainsword
	chainsword_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 4/5 agree",
			guide = true,
			note = "Mostly Arbites builds (2 of 4). The dump stat guide picks this, and 4 of 5 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_first_saw_damage",
			short = "1/5 agree",
			note = "Best guess: Only if you rarely use the revved special. 1 of 5 published builds dumps this. Damage of the chain weapon revved special.",
		},
	},
	-- Combat Axe (fallback)
	combataxe_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 6/6 agree",
			guide = true,
			note = "Split across classes (Hive Scum x2, Veteran x2, Arbites x2). The dump stat guide picks this, and 6 of 6 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Combat Blade
	combatknife_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 24/38 agree",
			guide = true,
			note = "Split across classes (Zealot x8, Veteran x7, Skitarii x4). The dump stat guide picks this, and 24 of 38 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_damage_stat",
			short = "talents carry damage · 9/38 agree",
			note = "Best guess: Psyker knife builds get their damage from talents, Deimos stacks and blessings rather than the weapon stat, so Damage is the cheapest thing to give up. Split across classes (Psyker x4, Veteran x2, Zealot x2). 9 of 38 published builds dump this. Base damage.",
		},
		{
			stat = "loc_stats_display_first_target_stat",
			short = "3/38 agree",
			note = "Best guess: Suits builds that kill with weakspot and finesse damage instead of raw first-hit damage. Only seen on Veteran builds (3 of 3). 3 of 38 published builds dump this. Damage to the first enemy a swing hits.",
		},
	},
	-- Duelling Sword (fallback)
	combatsword_p3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 11/16 agree",
			guide = true,
			note = "Split across classes (Psyker x5, Veteran x4, Zealot x2). The dump stat guide picks this, and 11 of 16 published builds agrees. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "single-target play · 4/16 agree",
			note = "Best guess: The duelling sword is a single-target fencing weapon, so cleave barely comes up. Some players rate this above dumping Mobility for that reason. Mostly Psyker builds (2 of 4). 4 of 16 published builds dump this. Damage kept as a swing passes through enemies.",
		},
	},
	-- Heavy Sword
	combatsword_p2 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "guide + 1/3 agree",
			guide = true,
			note = "The dump stat guide picks this, and 1 of 3 published builds agrees. Stamina cost of blocking and pushing.",
		},
		{
			stat = "loc_stats_display_cleave_targets_stat",
			short = "1/3 agree",
			note = "Best guess: For Heavy Sword builds aimed at single targets rather than sweeping. 1 of 3 published builds dumps this. How many enemies one swing passes through.",
		},
		{
			stat = "loc_stats_display_cleave_damage_stat",
			short = "1/3 agree",
			note = "Best guess: For Heavy Sword builds aimed at single targets rather than sweeping. 1 of 3 published builds dumps this. Damage kept as a swing passes through enemies.",
		},
	},
	-- Shock Maul
	powermaul_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 7/7 agree",
			guide = true,
			note = "Mostly Skitarii builds (5 of 7). The dump stat guide picks this, and 7 of 7 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Tactical Axe
	combataxe_p2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 14/14 agree",
			guide = true,
			note = "Split across classes (Veteran x5, Arbites x4, Zealot x2). The dump stat guide picks this, and 14 of 14 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Power Falchion
	powersword_p2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 10/11 agree",
			guide = true,
			note = "Mostly Veteran builds (9 of 10). The dump stat guide picks this, and 10 of 11 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_damage_stat",
			short = "1/11 agree",
			note = "Best guess: Activation and finesse carry the falchion, so the base Damage stat gives up the least. 1 of 11 published builds dumps this. Base damage.",
		},
	},
	-- Crusher
	powermaul_2h_p1 = {
		{
			stat = "loc_stats_display_power_output",
			short = "guide + 6/8 agree",
			guide = true,
			note = "Mostly Arbites builds (4 of 6). The dump stat guide picks this, and 6 of 8 published builds agree. Strength of the activated power effect.",
		},
		{
			stat = "loc_stats_display_defense_stat",
			short = "2/8 agree",
			note = "Best guess: The Crusher wants its activated hit more than it wants cheap blocks. Only seen on Arbites builds (2 of 2). 2 of 8 published builds dump this. Stamina cost of blocking and pushing.",
		},
	},
	-- Braced Autogun (fallback)
	autogun_p2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "5/8 agree",
			note = "Mostly Veteran builds (2 of 4). 5 of 8 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide's pick",
			guide = true,
			note = "Best guess: The guide picks this; the sampled builds preferred Mobility. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Combat Shotgun (fallback)
	shotgun_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 5/7 agree",
			guide = true,
			note = "Split across classes (Arbites x2, Veteran x2, Hive Scum x1). The dump stat guide picks this, and 5 of 7 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "1/7 agree",
			note = "Best guess: Close-range builds not holding a tight pattern. 1 of 7 published builds dumps this. Recoil and how fast spread recovers.",
		},
	},
	-- Double-Barrelled Shotgun
	shotgun_p2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 9/10 agree",
			guide = true,
			note = "Split across classes (Hive Scum x4, Veteran x3, Psyker x1). The dump stat guide picks this, and 9 of 10 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_reload_speed_stat",
			short = "1/10 agree",
			note = "Best guess: Fine if a blessing or talent already covers the reload. 1 of 10 published builds dumps this. Reload time.",
		},
	},
	-- Heavy Laspistol
	laspistol_p1 = {
		{
			stat = "loc_stats_display_stability_stat",
			short = "guide + 9/16 agree",
			guide = true,
			note = "Mostly Psyker builds (5 of 9). The dump stat guide picks this, and 9 of 16 published builds agree. Recoil and how fast spread recovers.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "planted, not moving · 6/16 agree",
			note = "Best guess: Veterans shoot from a planted position far more than they reposition, so the stability the other classes want is worth more to them than movement. Mostly Veteran builds (4 of 6). 6 of 16 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Infantry Autogun (fallback)
	autogun_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "7/9 agree",
			note = "Mostly Hive Scum builds (4 of 6). 7 of 9 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "guide + 2/9 agree",
			guide = true,
			note = "Best guess: For sustained-fire builds that actually run the magazine dry. The dump stat guide picks this, and 2 of 9 published builds agree. Magazine and reserve ammo.",
		},
	},
	-- Infantry Lasgun
	lasgun_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 2/3 agree",
			guide = true,
			note = "Only seen on Veteran builds (2 of 2). The dump stat guide picks this, and 2 of 3 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "1/3 agree",
			note = "Best guess: Lasgun reserves are generous, so ammo is a fair trade if you are not spraying. 1 of 3 published builds dumps this. Magazine and reserve ammo.",
		},
	},
	-- Quickdraw Stub Revolver
	stubrevolver_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "8/8 agree",
			note = "Split across classes (Veteran x3, Zealot x3, Psyker x1). 8 of 8 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_reload_speed_stat",
			short = "guide's pick",
			guide = true,
			note = "Best guess: The guide picks this; every sampled build preferred Mobility. Worth it if a blessing already covers your reload. The dump stat guide picks this. Reload time.",
		},
	},
	-- Recon Lasgun
	lasgun_p3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "9/13 agree",
			note = "Mostly Veteran builds (5 of 9). 9 of 13 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide + 4/13 agree",
			guide = true,
			note = "Best guess: Recon builds that fire single aimed shots at specials rather than spraying into a crowd. Mostly Veteran builds (2 of 4). The dump stat guide picks this, and 4 of 13 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Shredder Autopistol
	autopistol_p1 = {
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "no sample data",
			note = "Best guess: For builds that stand and spray rather than reposition. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Spearhead Boltgun (fallback)
	bolter_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "21/24 agree",
			note = "Split across classes (Zealot x9, Veteran x7, Arbites x6). 21 of 24 published builds dumps this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide + 2/24 agree",
			guide = true,
			note = "Best guess: Bolt rounds already punch through a line of chaff, so the extra carry-through is the least missed once Mobility is spoken for. The dump stat guide picks this, and 2 of 24 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
	},
	-- Vigilant Autogun
	autogun_p3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 2/3 agree",
			guide = true,
			note = "The dump stat guide picks this, and 2 of 3 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_ammo_stat",
			short = "1/3 agree",
			note = "Best guess: For single-shot marksman play rather than sustained fire. 1 of 3 published builds dumps this. Magazine and reserve ammo.",
		},
	},
	-- Bolt Pistol
	boltpistol_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "16/27 agree",
			note = "Split across classes (Zealot x7, Psyker x3, Arbites x3). 16 of 27 published builds dump this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_ranged",
			short = "guide + 7/27 agree",
			guide = true,
			note = "Split across classes (Veteran x2, Zealot x2, Hive Scum x2). The dump stat guide picks this, and 7 of 27 published builds agree. Damage and suppression carried to enemies past the first one.",
		},
		{
			stat = "loc_stats_display_reload_speed_stat",
			short = "3/27 agree",
			note = "Best guess: Only worth it if a blessing or talent is already covering your reloads. Mostly Zealot builds (2 of 3). 3 of 27 published builds dump this. Reload time.",
		},
	},
	-- Plasma Gun
	plasmagun_p1 = {
		-- The guide-corrected ideal (Aug 2026): 68 Thermal Resistance holds
		-- the 8-shot breakpoint, 72 Charge Rate. Met, it grades gold even
		-- though two bars sit low. ADDITIVE to the dump options below.
		balanced = {
			{ stat = "loc_stats_display_heat_management", min = 68 },
			{ stat = "loc_stats_display_charge_speed", min = 72 },
		},
		{
			stat = "loc_stats_display_charge_speed",
			short = "or ~70/70 with thermal · guide + 4/10 agree",
			guide = true,
			note = "The guide notes a roughly 70/70 split with Thermal Resistance is ideal. Mostly Veteran builds (2 of 4). The dump stat guide picks this, and 4 of 10 published builds agree. How fast a charged shot charges.",
		},
		{
			stat = "loc_stats_display_heat_management",
			short = "5/10 agree",
			note = "Mostly Skitarii builds (3 of 5). 5 of 10 published builds dump this. Heat capacity before overheating.",
		},
	},
	-- Shock Maul and Suppression Shield
	powermaul_shield_p1 = {
		{
			stat = "loc_stats_display_power_output_powermaul_shield_p1",
			short = "guide + 14/21 agree",
			guide = true,
			note = "The dump stat guide picks this, and 14 of 21 published builds agree. Strength of the activated power effect.",
		},
		{
			stat = "loc_stats_display_defense_stat",
			short = "shield already blocks · 7/21 agree",
			note = "Best guess: The shield is already doing the blocking, so some builds keep the activated hit instead. 7 of 21 published builds dump this. Stamina cost of blocking and pushing.",
		},
	},
	-- Arbites Shock Maul
	powermaul_p2 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 14/15 agree",
			guide = true,
			note = "The dump stat guide picks this, and 14 of 15 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_control_stat_melee",
			short = "1/15 agree",
			note = "Best guess: Builds leaning on the electrified activation for damage rather than stagger. 1 of 15 published builds dumps this. How hard hits stagger enemies.",
		},
	},
	-- Subductor Shotpistol and Riot Shield
	shotpistol_shield_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 10/11 agree",
			guide = true,
			note = "The dump stat guide picks this, and 10 of 11 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_crit_stat",
			short = "1/11 agree",
			note = "Best guess: Builds that do not lean on critical hits at all. 1 of 11 published builds dumps this. Critical hit bonus.",
		},
	},
	-- Exaction Exterminator Shotgun
	shotgun_p4 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 17/24 agree",
			guide = true,
			note = "The dump stat guide picks this, and 17 of 24 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "7/24 agree",
			note = "Best guess: Close-range builds that are not trying to hold a tight pattern at distance. 7 of 24 published builds dump this. Recoil and how fast spread recovers.",
		},
	},
	-- Crowbar
	crowbar_p1 = {
		{
			stat = "loc_stats_display_defense_stat",
			short = "4/5 agree",
			note = "4 of 5 published builds dump this. Stamina cost of blocking and pushing.",
		},
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 1/5 agree",
			guide = true,
			note = "Best guess: For players who dodge the crowbar rather than block with it. The dump stat guide picks this, and 1 of 5 published builds agrees. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Bone Saw
	saw_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 10/11 agree",
			guide = true,
			note = "The dump stat guide picks this, and 10 of 11 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_first_target_stat",
			short = "1/11 agree",
			note = "Best guess: Builds relying on the sustained saw rather than the opening hit. 1 of 11 published builds dumps this. Damage to the first enemy a swing hits.",
		},
	},
	-- Shivs
	dual_shivs_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 26/26 agree",
			guide = true,
			note = "The dump stat guide picks this, and 26 of 26 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Dual Autopistols
	dual_autopistols_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Dual Stub Pistols
	dual_stubpistols_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Needle Pistol
	needlepistol_p1 = {
		{
			stat = "loc_stats_display_damage_stat",
			short = "toxin does the work · guide + 9/23 agree",
			note = "The toxin damage over time carries this weapon, so raw Damage is cheap to give up. The dump stat guide picks this, and 9 of 23 published builds agree. Base damage.",
		},
		{
			stat = "loc_stats_display_power_stat",
			short = "guide + 7/23 agree",
			note = "Best guess: The toxin does the work, so the stagger on impact is a fair trade. The dump stat guide picks this, and 7 of 23 published builds agree. Suppression and stagger on ranged hits.",
		},
		{
			stat = "loc_stats_display_stability_stat",
			short = "5/23 agree",
			note = "Best guess: The needler fires slowly and precisely, so recoil recovery matters less than the shot itself. 5 of 23 published builds dump this. Recoil and how fast spread recovers.",
		},
	},
	-- Arc Maul
	powermaul_p3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 12/12 agree",
			guide = true,
			note = "The dump stat guide picks this, and 12 of 12 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Paired Transonic Blades
	transonic_sword_transonic_knife_p1 = {
		{
			stat = "loc_stats_display_cleave_damage_and_targets_stat",
			short = "guide + 23/24 agree",
			guide = true,
			note = "The dump stat guide picks this, and 23 of 24 published builds agree. Combined cleave damage and cleave targets.",
		},
		{
			stat = "loc_stats_display_crit_stat",
			short = "1/24 agree",
			note = "Best guess: Builds that get their crits from talents rather than the weapon. 1 of 24 published builds dumps this. Critical hit bonus.",
		},
	},
	-- Mechanicus Power Sword
	powersword_p3 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 6/6 agree",
			guide = true,
			note = "The dump stat guide picks this, and 6 of 6 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Galvanic Rifle
	galvanic_rifle_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 8/8 agree",
			guide = true,
			note = "The dump stat guide picks this, and 8 of 8 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Phosphor Blast Pistol
	phosphor_pistol_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 23/23 agree",
			guide = true,
			note = "The dump stat guide picks this, and 23 of 23 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Arc Rifle
	arc_rifle_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide + 12/15 agree",
			guide = true,
			note = "The dump stat guide picks this, and 12 of 15 published builds agree. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
		{
			stat = "loc_stats_display_reload_speed_stat",
			short = "3/15 agree",
			note = "Best guess: Fine when you are chaining arcs rather than reloading under pressure. 3 of 15 published builds dump this. Reload time.",
		},
	},
	-- Transonic Sword
	transonic_sword_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Transonic Knife
	transonic_knife_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
	-- Transonic Claw
	transonic_claw_p1 = {
		{
			stat = "loc_stats_display_mobility_stat",
			short = "guide's pick",
			guide = true,
			note = "The dump stat guide picks this. Sprint speed, movement while aiming, and dodge distance. 60% still clears the 51% needed for full dodges.",
		},
	},
}

-- Per-class overrides, checked before by_mark/by_family. Empty by default: no
-- weapon has a different *default* dump stat purely because of which class holds
-- it. Where a class does lean a particular way, that shows up as an alternate
-- option with the class named in its note.
--
-- Keys are archetype names as the GAME reports them, which are the archetype file
-- basenames and not the display names: "veteran", "zealot", "psyker", "ogryn",
-- "adamant" (Arbites), "broker" (Hive Scum), "cryptic" (Skitarii).
--
--   psyker = {
--       combatknife_p1 = {
--           { stat = "loc_stats_display_damage_stat", short = "talents carry damage",
--             note = "Most Psyker knife builds in the sample dump Damage." },
--       },
--   },
-- OFFLINE36: exact 1.14 native display schemas. Preferences are provisional
-- user-selected policy, not community vote data or measured build results.
local source_rules36 = {
	["chainsword_2h_p2_m1"] = { dump = "loc_stats_display_mobility_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_ap_stat"] = true, ["loc_stats_display_cleave_targets_stat"] = true, ["loc_stats_display_first_saw_damage"] = true, ["loc_stats_display_mobility_stat"] = true }, extra_dodge = false },
	["combatsword_p4_m1"] = { dump = "loc_stats_display_mobility_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_cleave_damage_and_targets_stat"] = true, ["loc_stats_display_finesse_stat"] = true, ["loc_stats_display_first_target_stat"] = true, ["loc_stats_display_mobility_stat"] = true }, extra_dodge = true },
	["combatsword_p4_m2"] = { dump = "loc_stats_display_mobility_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_cleave_damage_stat"] = true, ["loc_stats_display_finesse_stat"] = true, ["loc_stats_display_cleave_targets_stat"] = true, ["loc_stats_display_mobility_stat"] = true }, extra_dodge = false },
	["crossbow_p1_m1"] = { dump = "loc_stats_display_mobility_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_stability_stat"] = true, ["loc_stats_display_mobility_stat"] = true, ["loc_stats_display_reload_speed_stat"] = true, ["loc_stats_display_control_stat_ranged"] = true }, extra_dodge = false },
	["flamer_pistol_p1_m1"] = { dump = "loc_stats_display_mobility_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_ammo_stat"] = true, ["loc_stats_display_mobility_stat"] = true, ["loc_stats_display_burn_stat"] = true, ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_flame_size_stat"] = true }, extra_dodge = true },
	["meltagun_p1_m1"] = { dump = "loc_stats_display_mobility_stat", classes = { dauntless = true, veteran = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_stability_stat"] = true, ["loc_stats_display_mobility_stat"] = true, ["loc_stats_display_reload_speed_stat"] = true, ["loc_stats_display_control_stat_ranged"] = true }, extra_dodge = false },
	["maul_2h_p1_m1"] = { dump = "loc_stats_display_defense_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_control_stat_melee"] = true, ["loc_stats_display_ap_stat"] = true, ["loc_stats_display_capacity_stat"] = true, ["loc_stats_display_defense_stat"] = true }, extra_dodge = true },
	["combatsword_shield_p1_m1"] = { dump = "loc_stats_display_defense_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_ap_stat"] = true, ["loc_stats_display_control_stat_melee"] = true, ["loc_stats_display_defense_stat"] = true, ["loc_stats_display_first_target_stat"] = true }, extra_dodge = false },
	["combatsword_shield_p1_m2"] = { dump = "loc_stats_display_defense_stat", classes = { dauntless = true },
		schema = { ["loc_stats_display_damage_stat"] = true, ["loc_stats_display_cleave_damage_and_targets_stat"] = true, ["loc_stats_display_control_stat_melee"] = true, ["loc_stats_display_defense_stat"] = true, ["loc_stats_display_first_target_stat"] = true }, extra_dodge = false },
}
local by_archetype = { dauntless = {}, veteran = {} }
for mark, rule in pairs(source_rules36) do
    local defense = rule.dump == "loc_stats_display_defense_stat"
    local note = defense and "Provisional Defense 60: retain offensive/control stats, but lose stamina efficiency and dodge performance. Defensive builds may prefer 80 Defense; no alternate automatically accepted."
        or "Preferred Mobility 60: retain the other four stats. Mobility affects handling and dodges; not a claim that all dodge breakpoints are retained."
    if rule.extra_dodge then note = note .. " Special native extra-dodge template: 60 is not equivalent to 80." end
    local function preference()
        return { { stat = rule.dump, short = "1.14 provisional preference", note = note }, source_preferred36 = true }
    end
    by_mark[mark] = preference()
    for class in pairs(rule.classes) do
        by_archetype[class][mark] = preference()
    end
end

return {
	by_mark = by_mark,
	by_family = by_family,
	by_archetype = by_archetype,
	source_rules36 = source_rules36,
}
