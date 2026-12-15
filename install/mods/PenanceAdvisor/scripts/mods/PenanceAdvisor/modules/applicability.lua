local mod = get_mod("PenanceAdvisor")

local UISettings = require("scripts/settings/ui/ui_settings")
local MasterItems = require("scripts/backend/master_items")
local ArchetypeTalents = require("scripts/settings/ability/archetype_talents/archetype_talents")
local Archetypes = require("scripts/settings/archetype/archetypes")
local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")

mod.applicability = mod.applicability or {}

local QUICKPLAY_MISSION_ID = "qp_mission_widget"

local function id_or_stat_contains(definition, needle)
	if not needle then
		return false
	end

	local id = definition.id

	if id and id:find(needle, 1, true) then
		return true
	end

	local stat_name = definition.stat_name

	return stat_name ~= nil and stat_name:find(needle, 1, true) ~= nil
end

local function embeds_a_different_map_key(definition, selected_map_key, all_map_keys)
	for i = 1, #all_map_keys do
		local map_key = all_map_keys[i]

		if map_key ~= selected_map_key and id_or_stat_contains(definition, map_key) then
			return true
		end
	end

	return false
end

local function difficulty_tier(definition)
	local stat_name = definition.stat_name
	local tier = stat_name and stat_name:match("_difficulty_(%d+)$")

	return tier and tonumber(tier)
end

local DIFFICULTY_THRESHOLD_OVERRIDE_BY_ID = {
	
	zealot_2_health_on_last_segment_enough_during_mission = 3,
	
	zealot_2_not_use_ranged_attacks = 2,

zealot_2_kills_of_shocked_enemies_last_15 = 2,

zealot_2_medium_2 = 2,

zealot_2_hard_2 = 3,

zealot_2_medium_1 = 2, 
	zealot_2_hard_1 = 3, 

ogryn_2_medium_2 = 2, 
	ogryn_2_hard_2 = 3, 
	ogryn_2_bull_rushed_100_enemies = 2, 
	ogryn_2_bull_rushed_70_within_25_seconds = 3, 
	ogryn_2_bull_rushed_4_ogryns = 3, 
	ogryn_2_win_with_coherency_all_alive_units = 2, 

psyker_2_medium_1 = 2, 
	psyker_2_medium_2 = 2, 
	psyker_2_hard_1 = 3, 
	psyker_2_hard_2 = 3, 
	psyker_2_stay_at_max_souls_for_duration = 2, 
	psyker_2_perils_of_the_warp_elite_kills = 2, 
	psyker_2_elite_or_special_kills_with_smite_last_10_sec = 3, 
	psyker_2_kill_boss_solo_with_smite = 3, 

veteran_2_medium_1 = 2, 
	veteran_2_medium_2 = 2, 
	veteran_2_hard_1 = 3, 
	veteran_2_hard_2 = 3, 
	veteran_2_kills_with_last_round_in_mag = 2, 
	veteran_2_no_melee_damage_taken = 2, 
	veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire = 3, 
	veteran_2_no_missed_shots_empty_ammo = 3, 

team_win_without_ally_downed_longer_then_x = 3, 
	flawless_mission_1 = 2, 
	flawless_mission_2 = 2, 
	flawless_mission_3 = 2, 

no_man_land_campaign_completed_2 = 3, 
	no_man_land_campaign_completed_3 = 5, 

spillway_campaign_completed_2 = 3, 
	spillway_campaign_completed_3 = 5, 

expeditions_extract_at_last_location_full_team = 4, 
}

local PRIVATE_ONLY_IDS = {
	
	zealot_2_health_on_last_segment_enough_during_mission = true,
	
	psyker_2_kill_boss_solo_with_smite = true,
}

local ARCHETYPE_NAMES = {
	"veteran",
	"zealot",
	"psyker",
	"ogryn",
	"adamant",
	"broker",
	"cryptic",
	"dauntless",
}

mod.applicability.archetype_names = ARCHETYPE_NAMES

local function archetype_for_definition(definition)
	for i = 1, #ARCHETYPE_NAMES do
		local prefix = ARCHETYPE_NAMES[i] .. "_"

		if (definition.category and definition.category:find(prefix, 1, true) == 1) or (definition.id and definition.id:find(prefix, 1, true) == 1) or (definition.stat_name and definition.stat_name:find(prefix, 1, true) == 1) then
			return ARCHETYPE_NAMES[i]
		end
	end

	return nil
end

local MISSION_MODE_EXCLUDED_CATEGORIES = {
	mission_havoc = true,
	mission_expeditions = true,
	mission_survival = true,
}

local MODE_OWN_CATEGORY = {
	expedition = "mission_expeditions",
	horde = "mission_survival",
	havoc = "mission_havoc",
	havoc_locked = "mission_havoc",
}

local HAVOC_RANK_THRESHOLD_OVERRIDE_BY_ID = {
	
	flawless_havoc_won = 35,
}

local MISSION_BOARD_ONLY_CATEGORIES = {
	mission_auric = true,
}

local function is_mission_difficulty_auric_variant(definition)
	local id = definition.id
	local stat_name = definition.stat_name

	return (id ~= nil and id:match("_mission_%d+_auric$") ~= nil) or (stat_name ~= nil and stat_name:match("_difficulty_%d+_auric$") ~= nil)
end

local EXCLUSIVE_MISSION_CATEGORY_TO_MAP_KEY = {
	exploration_twins_mission = "km_enforcer_twins",
}

local EXCLUSIVE_CAMPAIGN_CIRCUMSTANCE_PREFIXES = {
	{ id_prefix = "no_man_land_campaign_completed_", circumstance_prefix = "story_nomansland_" },
	{ id_prefix = "spillway_campaign_completed_", circumstance_prefix = "story_spillway_" },
}

local campaign_circumstance_prefix_by_id = {}

local function campaign_circumstance_prefix(id)
	local cached = campaign_circumstance_prefix_by_id[id]

	if cached == nil then
		cached = false

		for i = 1, #EXCLUSIVE_CAMPAIGN_CIRCUMSTANCE_PREFIXES do
			local entry = EXCLUSIVE_CAMPAIGN_CIRCUMSTANCE_PREFIXES[i]

			if string.sub(id, 1, #entry.id_prefix) == entry.id_prefix then
				cached = entry.circumstance_prefix

				break
			end
		end

		campaign_circumstance_prefix_by_id[id] = cached
	end

	return cached or nil
end

local EXCLUSIVE_MISSION_ID_TO_MAP_KEY = {
	
	mission_scavenge_samples = "lm_scavenge",
	
	mission_propaganda_fan_kills = "dm_propaganda",
	
	mission_raid_bottles = "cm_raid",
}

local CIRCUMSTANCE_KEYWORDS = {
	{ keyword = "toxic_gas", mutator = "mutator_toxic_gas_volumes" },
	{ keyword = "ventilation", mutator = "mutator_ventilation_purge_los" },
	{ keyword = "darkness", mutator = "mutator_darkness_los" },
}

local function circumstance_key_matches(circumstance_key, entry)
	local template = CircumstanceTemplates[circumstance_key]
	local mutators = template and template.mutators

	if mutators then
		return table.array_contains(mutators, entry.mutator)
	end

	return circumstance_key:find(entry.keyword, 1, true) ~= nil
end

local function circumstance_relevant(stat_name, mission_data)
	if not mission_data then
		return true
	end

	local circumstance = mission_data.circumstance
	local has_circumstance = circumstance ~= nil and circumstance ~= "default" and mission_data.category ~= "story"

	if not has_circumstance then
		return false
	end

	for i = 1, #CIRCUMSTANCE_KEYWORDS do
		local entry = CIRCUMSTANCE_KEYWORDS[i]

		if stat_name:find(entry.keyword, 1, true) then

for circumstance_key in string.gmatch(circumstance, "[^,]+") do
				if circumstance_key_matches(circumstance_key, entry) then
					return true
				end
			end

			return false
		end
	end

return true
end

local MISSION_TYPE_INDEX_BY_NAME = {
	raid = 1,
	assassination = 2,
	investigation = 3,
	disruption = 4,
	strike = 5,
	espionage = 6,
	repair = 7,
}

local function mission_objective_type_index(definition)
	local stat_name = definition.stat_name
	local index = stat_name and stat_name:match("^type_(%d+)_missions$")

	return index and tonumber(index)
end

local MAELSTROM_ONLY_STAT_NAMES = {
	mission_maelstrom = true,
	mission_auric_maelstrom = true,
	flawless_auric_maelstrom_won = true,
	flawless_auric_maelstrom_consecutive = true,
}

local function maelstrom_relevant(mission_data)
	if not mission_data then
		return true
	end

	return mission_data.category == "maelstrom"
end

local SIDE_OBJECTIVE_TEMPLATE_BY_STAT_NAME = {
	grimoire_recovered_mission_won = "side_mission_grimoire",
	scripture_recovered_mission_won = "side_mission_tome",
}

local function side_objective_relevant(stat_name, mission_data)
	if not mission_data then
		return true
	end

	local required_template = SIDE_OBJECTIVE_TEMPLATE_BY_STAT_NAME[stat_name]
	local side_mission = mission_data.side_mission or mission_data.sideMission

	return side_mission == required_template
end

local WEAPON_MASTERY_CATEGORY = "mastery"

local function weapon_pattern_for_definition(definition)
	if definition.category ~= WEAPON_MASTERY_CATEGORY then
		return nil
	end

	return definition.id and definition.id:match("^mastery_complete_(.+)$")
end

local talent_node_id_by_display_text_cache = {}

local selectable_talent_node_ids_cache = {}

local function selectable_talent_node_ids_for_archetype(archetype_name)
	local cached = selectable_talent_node_ids_cache[archetype_name]

	if cached then
		return cached
	end

	local selectable = {}
	local archetype = Archetypes and Archetypes[archetype_name]
	local layout_paths = {}

	if archetype then
		layout_paths[#layout_paths + 1] = archetype.talent_layout_file_path
		layout_paths[#layout_paths + 1] = archetype.specialization_talent_layout_file_path
	end

	for i = 1, #layout_paths do
		local ok, layout = pcall(require, layout_paths[i])
		local nodes = ok and type(layout) == "table" and layout.nodes

		if nodes then
			for node_index = 1, #nodes do
				local talent_name = nodes[node_index].talent

if talent_name and talent_name ~= "not_selected" then
					selectable[talent_name] = true
				end
			end
		end
	end

	selectable_talent_node_ids_cache[archetype_name] = selectable

	return selectable
end

local function talent_node_id_lookup_for_archetype(archetype_name)
	local cached = talent_node_id_by_display_text_cache[archetype_name]

	if cached then
		return cached
	end

	local archetype_talents = ArchetypeTalents[archetype_name]
	local lookup = {}

	if archetype_talents then
		local selectable = selectable_talent_node_ids_for_archetype(archetype_name)

		for node_id, talent in pairs(archetype_talents) do
			local display_name_key = talent.display_name

			if display_name_key then
				local ok, text = pcall(Localize, display_name_key)

				if ok and text then

local existing_node_id = lookup[text]

					if existing_node_id == nil then
						lookup[text] = node_id
					else
						local node_selectable = selectable[node_id] or false
						local existing_selectable = selectable[existing_node_id] or false

						if node_selectable ~= existing_selectable then
							if node_selectable then
								lookup[text] = node_id
							end
						elseif node_id < existing_node_id then
							lookup[text] = node_id
						end
					end
				end
			end
		end
	end

	talent_node_id_by_display_text_cache[archetype_name] = lookup

	return lookup
end

local TALENT_NODE_ID_OVERRIDE_BY_DEFINITION_ID = {
    dauntless_whip_total_staggers = "dauntless_ability_whip",
    dauntless_banner_total_toughness_replenished = "dauntless_ability_banner",
    dauntless_prayer_protect_allies = "dauntless_ability_prayer",
    dauntless_buff_drone_total_buffs_applied = "dauntless_ability_buff_drone",
    dauntless_syringe_total_heal = "dauntless_ability_syringe",
    dauntless_holy_grenade_extinguish_fire = "dauntless_ability_holy_grenade",
	veteran_weapon_switch_passive_keystone_kills = "veteran_weapon_switch_passive",
	zealot_kills_during_movement_keystone_activated = "zealot_quickness_passive",
	psyker_kills_with_empowered_abilites = "psyker_empowered_ability",
	psyker_kills_during_overcharge_stance = "psyker_combat_ability_stance",

psyker_team_cooldown_reduced = "psyker_cooldown_aura_improved",
	psyker_team_critical_hits = "psyker_aura_crit_chance_aura",
	psyker_team_elite_aura_kills = "psyker_aura_damage_vs_elites",
	ogryn_kills_during_max_stacks_heavy_hitter = "ogryn_passive_heavy_hitter",

zealot_elite_or_special_kills_with_shroudfield = "zealot_stealth",
	zealot_elite_or_special_kills_with_blade_of_faith = "zealot_throwing_knives",
	zealot_kills_with_fire_grenade = "zealot_flame_grenade",
	psyker_elite_or_special_kills_with_assail = "psyker_grenade_throwing_knives",
	ogryn_taunt_shout_hit = "ogryn_taunt_shout",
	ogryn_grenade_rock_elites_or_specialists = "ogryn_grenade_friend_rock",
	ogryn_grenade_frag_group_of_enemies = "ogryn_grenade_frag",
	veteran_krak_grenade_kills = "veteran_krak_grenade",
	veteran_smoke_grenade_engulfed = "veteran_smoke_grenade",

veteran_team_damage_aura_amplified = "veteran_increased_damage_coherency",
	veteran_team_movement_aura_amplified = "veteran_movement_speed_coherency",
	veteran_2_medium_1 = "veteran_combat_ability_elite_and_special_outlines",
	veteran_infiltrate_supress = "veteran_invisibility_on_combat_ability",
	veteran_voice_of_command_toughness_given = "veteran_combat_ability_stagger_nearby_enemies",
	veteran_enemies_killed_with_max_focus_fire = "veteran_snipers_focus",
	veteran_kills_with_improved_tag = "veteran_improved_tag",
	zealot_team_toughness_restored_with_chorus = "zealot_bolstering_prayer",
	zealot_aura_backstab_kills_while_alone = "zealot_stamina_cost_multiplier_aura",

zealot_aura_toughness_damage_reduced = "zealot_toughness_damage_reduction_coherency_improved",
	zealot_aura_corruption_healed = "zealot_corruption_healing_coherency_improved",
	zealot_2_medium_2 = "zealot_martyrdom",

zealot_2_healed_up_after_resisting_death = "zealot_resist_death_heal",

psyker_time_at_max_unnatural = "psyker_new_mark_passive",

psyker_damage_blocked_with_shield = "psyker_combat_ability_force_field",

ogryn_kills_during_barrage_threshold = "ogryn_special_ammo",
	ogryn_feel_no_pain_kills_at_max = "ogryn_carapace_armor",
	ogryn_team_heavy_aura_kills = "ogryn_melee_damage_coherency_improved",
	ogryn_team_suppressed_aura_kills = "ogryn_damage_vs_suppressed_coherency",
	ogryn_team_toughness_restored_aura = "ogryn_toughness_regen_aura",
	ogryn_leadbelcher_free_shot = "ogryn_leadbelcher_no_ammo_chance",

broker_gunslinger_aura = "broker_aura_gunslinger_improved",
	broker_enemies_killed_with_focus_mode = "broker_ability_focus_improved",
	broker_attacks_dodged_in_focus_mode = "broker_ability_focus_improved",
	broker_enemies_hit_by_flash_grenade_1 = "broker_blitz_flash_grenade_improved",
	broker_enemies_hit_by_flash_grenade_2 = "broker_blitz_flash_grenade_improved",

zealot_elite_or_special_kills_during_fanatic_rage = "zealot_fanatic_rage",

psyker_threshold_kills_reached_with_grenade_chain = "psyker_grenade_chain_lightning",

cryptic_chordclaw_kills_combo = "cryptic_chordclaw",
	cryptic_overload_stacking = "cryptic_overload_keystone",
	cryptic_precision_stance_weakspot_kills = "cryptic_precision_stance",
	cryptic_force_field_ranged_attacks_protection = "cryptic_grenade_ability_force_field",
	cryptic_restore_ability_charges_using_power_generation = "cryptic_redline",
	cryptic_percent_mission_won_with_dissector_stacks = "cryptic_dissector",

cryptic_flamethrower_kills = "cryptic_servo_skull_improved",

adamant_team_wield_speed_aura_kills = "adamant_reload_speed_aura",
	adamant_team_staggered_enemies_aura_kills = "adamant_damage_vs_staggered_aura",
}

local VETERAN_ABILITY_EXCLUDES_EXECUTIONERS_STANCE = {
	"veteran_invisibility_on_combat_ability", 
	"veteran_combat_ability_stagger_nearby_enemies", 
}
local VETERAN_AURA_EXCLUDES_SURVIVALIST = {
	"veteran_movement_speed_coherency", 
	"veteran_increased_damage_coherency", 
}
local VETERAN_UNBOUNCED_EXCLUDES_SMOKE = {
	"veteran_smoke_grenade",
}
local ZEALOT_ABILITY_EXCLUDES_FURY_OF_THE_FAITHFUL = {
	"zealot_bolstering_prayer", 
	"zealot_stealth", 
}
local ZEALOT_BLITZ_EXCLUDES_STUN_GRENADE = {
	"zealot_flame_grenade", 
	"zealot_throwing_knives", 
}
local PSYKER_BLITZ_EXCLUDES_BRAIN_BURST = {
	"psyker_grenade_throwing_knives", 
	"psyker_grenade_chain_lightning", 
}
local PSYKER_ABILITY_EXCLUDES_PSYKINETICS_WRATH = {
	"psyker_combat_ability_stance", 
	"psyker_combat_ability_force_field", 
}
local OGRYN_ABILITY_EXCLUDES_BULL_RUSH = {
	"ogryn_taunt_shout", 
	"ogryn_special_ammo", 
}
local OGRYN_BLITZ_EXCLUDES_BIG_BOX_OF_HURT = {
	"ogryn_grenade_frag", 
	"ogryn_grenade_friend_rock", 
}

local TALENT_EITHER_OR_EXCLUDED_NODE_IDS_BY_DEFINITION_ID = {
	veteran_2_hard_1 = VETERAN_ABILITY_EXCLUDES_EXECUTIONERS_STANCE,
	veteran_2_hard_2 = VETERAN_ABILITY_EXCLUDES_EXECUTIONERS_STANCE,
	veteran_2_weakspot_hits_during_volley_fire_alternate_fire = VETERAN_ABILITY_EXCLUDES_EXECUTIONERS_STANCE,
	veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire = VETERAN_ABILITY_EXCLUDES_EXECUTIONERS_STANCE,
	veteran_2_easy_2 = VETERAN_AURA_EXCLUDES_SURVIVALIST,
	veteran_2_unbounced_grenade_kills = VETERAN_UNBOUNCED_EXCLUDES_SMOKE,
	zealot_2_easy_2 = ZEALOT_ABILITY_EXCLUDES_FURY_OF_THE_FAITHFUL,
	zealot_2_hard_2 = ZEALOT_ABILITY_EXCLUDES_FURY_OF_THE_FAITHFUL,
	zelot_2_kill_mutant_charger_with_melee_while_dashing = ZEALOT_ABILITY_EXCLUDES_FURY_OF_THE_FAITHFUL,
	zealot_2_easy_1 = ZEALOT_BLITZ_EXCLUDES_STUN_GRENADE,
	zealot_2_stagger_sniper_with_grenade_distance = ZEALOT_BLITZ_EXCLUDES_STUN_GRENADE,
	psyker_2_easy_1 = PSYKER_BLITZ_EXCLUDES_BRAIN_BURST,
	psyker_2_medium_1 = PSYKER_BLITZ_EXCLUDES_BRAIN_BURST,
	psyker_2_smite_hound_mid_leap = PSYKER_BLITZ_EXCLUDES_BRAIN_BURST,
	psyker_2_kill_boss_solo_with_smite = PSYKER_BLITZ_EXCLUDES_BRAIN_BURST,
	psyker_2_elite_or_special_kills_with_smite_last_10_sec = PSYKER_BLITZ_EXCLUDES_BRAIN_BURST,
	psyker_2_easy_2 = PSYKER_ABILITY_EXCLUDES_PSYKINETICS_WRATH,
	ogryn_2_medium_1 = OGRYN_ABILITY_EXCLUDES_BULL_RUSH,
	ogryn_2_bull_rushed_charging_ogryn = OGRYN_ABILITY_EXCLUDES_BULL_RUSH,
	ogryn_2_bull_rushed_100_enemies = OGRYN_ABILITY_EXCLUDES_BULL_RUSH,
	ogryn_2_bull_rushed_70_within_25_seconds = OGRYN_ABILITY_EXCLUDES_BULL_RUSH,
	ogryn_2_bull_rushed_4_ogryns = OGRYN_ABILITY_EXCLUDES_BULL_RUSH,
	ogryn_2_hard_2 = OGRYN_BLITZ_EXCLUDES_BIG_BOX_OF_HURT,
}

function mod.applicability.shield_damage_talents(talents)
	-- The native shield health stat accepts base wall and dome. The extra-charge
	-- talent selects the improved wall, which the native stat omits.
	return talents.psyker_combat_ability_force_field == true
		and (talents.psyker_sphere_shield == true or not talents.psyker_shield_extra_charge)
end

local function talent_either_or_relevant_for_definition(definition, active_talents)
	if definition.id == "psyker_damage_blocked_with_shield" and active_talents then
		return mod.applicability.shield_damage_talents(active_talents)
	end
	local excluded_node_ids = definition.id and TALENT_EITHER_OR_EXCLUDED_NODE_IDS_BY_DEFINITION_ID[definition.id]

	if not excluded_node_ids or not active_talents then
		return nil
	end

	for _, excluded_node_id in ipairs(excluded_node_ids) do
		if active_talents[excluded_node_id] then
			return false
		end
	end

	return true
end

local function cryptic_stat_done(definition, player, stat_name)
	local stat = definition.stats and definition.stats[stat_name]

	if not stat then
		return nil
	end

	local player_id = player.remote and player.stat_id or player:local_player_id()
	local ok, value = pcall(function ()
		return Managers.stats:read_user_stat(player_id, stat_name)
	end)

	if not ok or type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
		return nil
	end

	if stat.increasing then
		return stat.target <= value
	end

	return value <= stat.target
end

local CRYPTIC_COMBO_KEYSTONE_TALENT_ID_BY_DEFINITION_ID = {
	cryptic_win_using_overload_keystone_and_abilities_combo = "overload_keystone",
	cryptic_win_using_power_generation_keystone_and_abilities_combo = "power_generation_keystone",
	cryptic_win_using_dissector_keystone_and_abilities_combo = "dissector_keystone",
}
local CRYPTIC_KEYSTONE_NODE_ID_BY_TALENT_ID = {
	overload_keystone = "cryptic_overload_keystone",
	power_generation_keystone = "cryptic_redline",
	dissector_keystone = "cryptic_dissector",
}
local CRYPTIC_ABILITY_TALENT_ID_BY_NODE_ID = {
	cryptic_chordclaw = "chordclaw",
	cryptic_discharge = "discharge",
	cryptic_precision_stance = "precision_stance",
}

local CRYPTIC_ALL_MAIN_TALENT_STAT_SUFFIX_BY_NODE_ID = {
	cryptic_discharge = "discharge",
	cryptic_precision_stance = "precision_stance",
	cryptic_chordclaw = "chordclaw",
	cryptic_servo_skull_improved = "servo_skull",
	cryptic_grenade_ability_force_field = "force_field",
	cryptic_grenade_ability_arc_grenade = "arc_grenade",
	cryptic_redline = "power_generation_keystone",
	cryptic_dissector = "dissector_keystone",
	cryptic_overload_keystone = "overload_keystone",
	cryptic_coherency_regen_aura_improved = "toughness_regen_aura",
	cryptic_ammo_aura = "blitz_aura",
	cryptic_aura_weapon_improved = "weapon_improved_aura",
}

local function has_cryptic_mission_routes(id)
	return id == "cryptic_complete_mission_with_all_main_talents"
		or CRYPTIC_COMBO_KEYSTONE_TALENT_ID_BY_DEFINITION_ID[id] ~= nil
end

local function cryptic_mission_routes(definition, player, assumed_incomplete, active_talents)
	if not player or not has_cryptic_mission_routes(definition.id) then return nil end
	local routes = {}
	local keystone = CRYPTIC_COMBO_KEYSTONE_TALENT_ID_BY_DEFINITION_ID[definition.id]
	local keystone_node = CRYPTIC_KEYSTONE_NODE_ID_BY_TALENT_ID[keystone]
	if active_talents and keystone_node and not active_talents[keystone_node] then return routes end
	local candidates = keystone and CRYPTIC_ABILITY_TALENT_ID_BY_NODE_ID
		or CRYPTIC_ALL_MAIN_TALENT_STAT_SUFFIX_BY_NODE_ID
	for node, suffix in pairs(candidates) do
		if not active_talents or active_talents[node] then
			local tail = keystone and keystone .. "_and_" .. suffix or suffix
			local stat = "cryptic_completed_missions_using_" .. tail
			if definition.stats and definition.stats[stat]
				and (assumed_incomplete or cryptic_stat_done(definition, player, stat) == false) then
				routes[#routes + 1] = {stat = stat, talents = keystone_node and {node, keystone_node} or {node}}
			end
		end
	end
	table.sort(routes, function(a, b) return a.stat < b.stat end)
	return routes
end

mod.applicability.unfinished_compound_talent_routes = cryptic_mission_routes
mod.applicability.has_compound_routes74 = has_cryptic_mission_routes

local CRYPTIC_MULTI_STAT_GATING_NODE_ID_BY_DEFINITION_ID = {
	cryptic_medicae_saves = "cryptic_servo_skull_improved",
	cryptic_hacking_solves = "cryptic_servo_skull_improved",
}

local function talent_cryptic_single_gate_multi_stat_relevant(definition, active_talents, player)
	local gating_node_id = definition.id and CRYPTIC_MULTI_STAT_GATING_NODE_ID_BY_DEFINITION_ID[definition.id]

	if not gating_node_id or not player then
		return nil
	end

	if not active_talents[gating_node_id] then
		return false
	end

	for stat_name in pairs(definition.stats or {}) do
		if cryptic_stat_done(definition, player, stat_name) == false then
			return true
		end
	end

	return false
end

local CRYPTIC_ANY_OF_NODE_IDS_BY_DEFINITION_ID = {
	cryptic_weapon_malfunction_on_elite_ranged = { "cryptic_discharge", "cryptic_grenade_ability_arc_grenade" },
}

local function talent_cryptic_any_of_relevant(definition, active_talents)
	local node_ids = definition.id and CRYPTIC_ANY_OF_NODE_IDS_BY_DEFINITION_ID[definition.id]

	if not node_ids then
		return nil
	end

	for _, node_id in ipairs(node_ids) do
		if active_talents[node_id] then
			return true
		end
	end

	return false
end

local TALENT_EITHER_OR_NODE_IDS_BY_ARCHETYPE = {
	veteran = {
		"veteran_combat_ability_elite_and_special_outlines", 
		"veteran_invisibility_on_combat_ability", 
		"veteran_combat_ability_stagger_nearby_enemies", 
		"veteran_aura_gain_ammo_on_elite_kill_improved", 
		"veteran_movement_speed_coherency", 
		"veteran_increased_damage_coherency", 
		"veteran_krak_grenade", 
		"veteran_smoke_grenade", 
	},
	zealot = {
		"zealot_attack_speed_post_ability", 
		"zealot_bolstering_prayer", 
		"zealot_stealth", 
		"zealot_improved_stun_grenade", 
		"zealot_flame_grenade", 
		"zealot_throwing_knives", 
	},
	psyker = {
		"psyker_brain_burst_improved", 
		"psyker_grenade_throwing_knives", 
		"psyker_grenade_chain_lightning", 
		"psyker_shout_vent_warp_charge", 
		"psyker_combat_ability_stance", 
		"psyker_combat_ability_force_field", 
	},
	ogryn = {
		"ogryn_longer_charge", 
		"ogryn_taunt_shout", 
		"ogryn_special_ammo", 
		"ogryn_grenade_frag", 
		"ogryn_grenade_friend_rock", 
	},
}

local function talent_node_id_for_definition(definition, archetype_name)
	local override_node_id = definition.id and TALENT_NODE_ID_OVERRIDE_BY_DEFINITION_ID[definition.id]

	if override_node_id then
		return override_node_id
	end

	local loc_variables = definition.loc_variables

	if not loc_variables or not archetype_name then
		return nil
	end

local lookup = talent_node_id_lookup_for_archetype(archetype_name)

	for _, value in pairs(loc_variables) do
		if type(value) == "string" then
			local node_id = lookup[value]

			if node_id then
				return node_id
			end
		end
	end

	return nil
end

-- Public read-only helpers used by the optional Smart Auto Penance planner.
-- They expose the same mappings the advisor already uses; no achievement state is
-- written and the native achievement manager remains authoritative.
mod.applicability.archetype_for_definition = archetype_for_definition
mod.applicability.talent_node_id_for_definition = talent_node_id_for_definition
mod.applicability.weapon_pattern_for_definition = weapon_pattern_for_definition
-- Conservative classification for automatic Pokuty preset lifecycle.
-- Routine/general achievements never prevent cleanup, even if they are not
-- completed. An unresolved class ability requirement DOES prevent deletion.
-- Every new ability penance can be mapped in the override table above.
local EXPLICIT_SETUP_WORDS = {
    "grenade", "blitz", "keystone", "aura", "combat_ability", "ability_",
    "_stance", "_smite", "_assail", "_brain_burst", "_shield", "_taunt",
    "_chordclaw", "_overload", "_dissector", "_stimm", "_shroudfield",
    "_martyrdom", "_bull_rush", "_warpfire", "_stealth", "_focus_mode",
    "_companion", "_power_generation", "_charge_", "_souls", "_soul_",
    "_peril", "_suppressed_aura", "_passive", "_grenade_", "_volley_fire",
}
mod.applicability.setup_requirement_for_definition = function (definition, archetype_name)
    if type(definition) ~= "table" then return nil end
    local id = definition.id
    if archetype_name == "veteran" and id == "veteran_2_no_missed_shots_empty_ammo" then
        return "accuracy_empty"
    end
    if archetype_name == "veteran" and id == "veteran_2_unbounced_grenade_kills" then
        return "default_blitz"
    end
    if archetype_name == "zealot" and id == "zealot_2_stagger_sniper_with_grenade_distance" then
        return "default_blitz"
    end
    if archetype_name == "psyker" and (id == "consecutive_headshots" or id == "fast_headshot_3") then
        return "headshot"
    end
    local pattern = weapon_pattern_for_definition(definition)
    if pattern then return "weapon" end
    if archetype_for_definition(definition) ~= archetype_name then return nil end
    if archetype_name == "cryptic" and has_cryptic_mission_routes(id) then return "compound_talent" end
    if talent_node_id_for_definition(definition, archetype_name) or
        (id and CRYPTIC_ANY_OF_NODE_IDS_BY_DEFINITION_ID[id]) then
        return "talent"
    end
    local key = tostring(id or "") .. ":" .. tostring(definition.stat_name or "")
    for _, term in ipairs(EXPLICIT_SETUP_WORDS) do
        if key:find(term, 1, true) then return "unmapped" end
    end
    return nil
end
mod.applicability.talent_node_ids_for_definition = function (definition, archetype_name)
	local any_of = definition and definition.id and CRYPTIC_ANY_OF_NODE_IDS_BY_DEFINITION_ID[definition.id]
	if any_of then
		local out = {}
		for i = 1, #any_of do
			out[i] = any_of[i]
		end
		return out
	end
	local node_id = talent_node_id_for_definition(definition, archetype_name)
	return node_id and { node_id } or {}
end

mod.applicability.talent_options_with_penances = function (definitions, archetype_name)
	local options = {}

	if not definitions or not archetype_name then
		return options
	end

	local seen_node_ids = {}
	local archetype_talents = ArchetypeTalents[archetype_name]

	local function add_option(node_id)
		if not node_id or seen_node_ids[node_id] then
			return
		end

		seen_node_ids[node_id] = true

		local talent = archetype_talents and archetype_talents[node_id]
		local ok, text = pcall(Localize, talent and talent.display_name)

		options[#options + 1] = {
			value = node_id,
			label = (ok and text) or node_id,
		}
	end

	for _, definition in pairs(definitions) do
		if archetype_for_definition(definition) == archetype_name then
			add_option(talent_node_id_for_definition(definition, archetype_name))
		end
	end

for _, node_id in ipairs(TALENT_EITHER_OR_NODE_IDS_BY_ARCHETYPE[archetype_name] or {}) do
		add_option(node_id)
	end

	table.sort(options, function (a, b)
		return a.label < b.label
	end)

	return options
end

local TALENT_NODE_IDS_BY_ARCHETYPE_AND_CATEGORY = {
	veteran = {
		keystone = { "veteran_snipers_focus", "veteran_weapon_switch_passive", "veteran_improved_tag" },
		ability = {
			"veteran_invisibility_on_combat_ability",
			"veteran_combat_ability_elite_and_special_outlines",
			"veteran_combat_ability_stagger_nearby_enemies",
		},
		aura = {
			"veteran_movement_speed_coherency",
			"veteran_increased_damage_coherency",
			"veteran_aura_gain_ammo_on_elite_kill_improved",
		},
		blitz = { "veteran_smoke_grenade", "veteran_krak_grenade", "veteran_grenade_apply_bleed" },
	},
	zealot = {
		keystone = { "zealot_martyrdom", "zealot_quickness_passive", "zealot_fanatic_rage" },
		ability = { "zealot_bolstering_prayer", "zealot_attack_speed_post_ability", "zealot_stealth" },
		aura = {
			"zealot_toughness_damage_reduction_coherency_improved",
			"zealot_corruption_healing_coherency_improved",
			"zealot_stamina_cost_multiplier_aura",
		},
		blitz = { "zealot_flame_grenade", "zealot_throwing_knives", "zealot_improved_stun_grenade" },
	},
	psyker = {
		keystone = { "psyker_passive_souls_from_elite_kills", "psyker_new_mark_passive", "psyker_empowered_ability" },
		ability = { "psyker_shout_vent_warp_charge", "psyker_combat_ability_stance", "psyker_combat_ability_force_field" },
		aura = { "psyker_aura_damage_vs_elites", "psyker_cooldown_aura_improved", "psyker_aura_crit_chance_aura" },
		blitz = { "psyker_brain_burst_improved", "psyker_grenade_throwing_knives", "psyker_grenade_chain_lightning" },
	},
	ogryn = {
		keystone = { "ogryn_leadbelcher_no_ammo_chance", "ogryn_carapace_armor", "ogryn_passive_heavy_hitter" },
		ability = { "ogryn_taunt_shout", "ogryn_longer_charge", "ogryn_special_ammo" },
		aura = {
			"ogryn_melee_damage_coherency_improved",
			"ogryn_damage_vs_suppressed_coherency",
			"ogryn_toughness_regen_aura",
		},
		blitz = { "ogryn_box_explodes", "ogryn_grenade_frag", "ogryn_grenade_friend_rock" },
	},
	adamant = {
		keystone = {
			"adamant_execution_order",
			"adamant_terminus_warrant",
			"adamant_forceful",
			"adamant_disable_companion",
			"adamant_companion_focus_ranged",
			"adamant_companion_focus_elite",
		},
		ability = { "adamant_charge", "adamant_area_buff_drone_improved", "adamant_stance" },
		aura = { "adamant_companion_coherency", "adamant_reload_speed_aura", "adamant_damage_vs_staggered_aura" },
		blitz = { "adamant_whistle", "adamant_grenade_improved", "adamant_shock_mine" },
	},
	broker = {
		keystone = {
			"broker_keystone_adrenaline_junkie",
			"broker_keystone_vultures_mark_on_kill",
			"broker_keystone_chemical_dependency",
		},
		ability = { "broker_ability_focus_improved", "broker_ability_stimm_field", "broker_ability_punk_rage" },
		aura = { "broker_aura_gunslinger_improved", "broker_coherency_melee_damage", "broker_coherency_anarchist" },
		blitz = {
			"broker_blitz_flash_grenade_improved",
			"broker_blitz_missile_launcher",
			"broker_blitz_tox_grenade",
		},
	},
	cryptic = {
		keystone = { "cryptic_dissector", "cryptic_redline", "cryptic_overload_keystone" },
		ability = { "cryptic_chordclaw", "cryptic_discharge", "cryptic_precision_stance" },
		aura = { "cryptic_coherency_regen_aura_improved", "cryptic_ammo_aura", "cryptic_aura_weapon_improved" },
		blitz = {
			"cryptic_grenade_ability_force_field",
			"cryptic_grenade_ability_arc_grenade",
			"cryptic_servo_skull_improved",
		},
	},
}

mod.applicability.talent_options_by_category = function (archetype_name, category)
	local options = {}

	if not archetype_name or not category then
		return options
	end

	local categories = TALENT_NODE_IDS_BY_ARCHETYPE_AND_CATEGORY[archetype_name]
	local node_ids = categories and categories[category]

	if not node_ids then
		return options
	end

	local archetype_talents = ArchetypeTalents[archetype_name]

	for i = 1, #node_ids do
		local node_id = node_ids[i]
		local talent = archetype_talents and archetype_talents[node_id]
		local ok, text = pcall(Localize, talent and talent.display_name)

		options[#options + 1] = {
			value = node_id,
			label = (ok and text) or node_id,
		}
	end

	table.sort(options, function (a, b)
		return a.label < b.label
	end)

	return options
end

local function resolve_breed_name(archetype_name)
	if not archetype_name then
		return nil
	end

	local ok, archetype_settings = pcall(require, "scripts/settings/archetype/archetypes/" .. archetype_name .. "_archetype")

	return ok and archetype_settings and archetype_settings.breed or nil
end

local function archetype_can_use_pattern(pattern, archetype_name, breed_name)
	local pattern_settings = UISettings.weapon_patterns and UISettings.weapon_patterns[pattern]
	local mark = pattern_settings and pattern_settings.marks and pattern_settings.marks[1]
	local item_id = mark and mark.item

	if not item_id then
		return true
	end

	local ok, item = pcall(MasterItems.get_item, item_id)

	if not ok or not item then
		return true
	end

	local archetype_valid = not item.archetypes or table.contains(item.archetypes, archetype_name)
	local breed_valid = not item.breeds or table.contains(item.breeds, breed_name)

	return archetype_valid and breed_valid
end

local class_usable_weapon_cache_by_archetype = {}

mod.applicability.compute_class_usable_weapons = function (runtime, archetype_name)
	if not archetype_name then
		local weapon_by_id = {}
		local definitions = runtime and runtime.definitions

		if definitions then
			for id in pairs(definitions) do
				weapon_by_id[id] = true
			end
		end

		return weapon_by_id
	end

	local cached = class_usable_weapon_cache_by_archetype[archetype_name]

	if cached then
		return cached
	end

	local weapon_by_id = {}
	local breed_name = resolve_breed_name(archetype_name)
	local definitions = runtime and runtime.definitions

	if definitions then
		for id, definition in pairs(definitions) do
			local pattern = weapon_pattern_for_definition(definition)

			weapon_by_id[id] = (not pattern) or archetype_can_use_pattern(pattern, archetype_name, breed_name)
		end
	end

	class_usable_weapon_cache_by_archetype[archetype_name] = weapon_by_id

	return weapon_by_id
end

local HACKING_SOLVES_MAP_KEY_BY_STAT_NAME = {
	cryptic_servo_skull_hacking_on_mission_cm_habs = "cm_habs",
	cryptic_servo_skull_hacking_on_mission_op_train = "op_train",
	cryptic_servo_skull_hacking_on_mission_lm_cooling = "lm_cooling",
	cryptic_servo_skull_hacking_on_mission_cm_raid = "cm_raid",
}
local HACKING_SOLVES_EXPEDITION_STAT_NAME = "cryptic_servo_skull_hacking_on_expeditions"

local WIN_IN_GAME_MODE_MODES_BY_STAT_NAME = {
	cryptic_win_in_game_mode_coop = { mission_board = true, havoc = true, havoc_locked = true },
	cryptic_win_in_game_mode_expeditions = { expedition = true },
	cryptic_win_in_game_mode_hordes = { horde = true },
}

local GAMEPLAY_CONTEXT_MODES = {
	mission_board = true,
	expedition = true,
	horde = true,
	havoc = true,
	havoc_locked = true,
}

local function weapon_pattern_for_stat_name(stat_name)
	return stat_name:match("^mastery_track_reached_20_(.+)$")
end

local CHECKBOX_MISSION_ITEM_IDS = {
	cryptic_hacking_solves = true,
}
local CHECKBOX_MODE_ITEM_IDS = {
	cryptic_win_in_all_game_modes = true,
}
local CHECKBOX_WEAPON_ITEM_IDS = {
	cryptic_melee_weapons_mastery = true,
	cryptic_ranged_weapons_mastery = true,
}

local function stat_still_available(definition, player, stat_name)
	if not player then
		return true
	end

	return cryptic_stat_done(definition, player, stat_name) ~= true
end

local function stat_context_resolved_and_matches(id, stat_name, map_key, mode, equipped_weapon_patterns)
	if CHECKBOX_MISSION_ITEM_IDS[id] then
		local required_map_key = HACKING_SOLVES_MAP_KEY_BY_STAT_NAME[stat_name]

		if required_map_key then
			if not map_key then
				return false, false
			end

			return true, map_key == required_map_key
		elseif stat_name == HACKING_SOLVES_EXPEDITION_STAT_NAME then
			if not GAMEPLAY_CONTEXT_MODES[mode] then
				return false, false
			end

			return true, mode == "expedition"
		end
	elseif CHECKBOX_MODE_ITEM_IDS[id] then
		local allowed_modes = WIN_IN_GAME_MODE_MODES_BY_STAT_NAME[stat_name]

		if allowed_modes then
			if not GAMEPLAY_CONTEXT_MODES[mode] then
				return false, false
			end

			return true, allowed_modes[mode] == true
		end
	elseif CHECKBOX_WEAPON_ITEM_IDS[id] then
		local pattern = weapon_pattern_for_stat_name(stat_name)

		if pattern then
			if not equipped_weapon_patterns then
				return false, false
			end

			return true, equipped_weapon_patterns[pattern] == true
		end
	end

	return nil
end

local function checkbox_multi_stat_context_relevant(definition, map_key, mode, equipped_weapon_patterns, player, locked)
	local id = definition.id
	local stats = definition.stats

	if not id or not stats then
		return nil
	end

	if CHECKBOX_WEAPON_ITEM_IDS[id] and not locked then
		return nil
	end

	local considered_any = false
	local all_resolved = true
	local matched_any = false

	for stat_name in pairs(stats) do
		local resolved, matches = stat_context_resolved_and_matches(id, stat_name, map_key, mode, equipped_weapon_patterns)

		if resolved ~= nil then
			considered_any = true

			if not resolved then
				all_resolved = false
			elseif matches and stat_still_available(definition, player, stat_name) then
				matched_any = true
			end
		end
	end

	if not considered_any then
		return nil
	end

	if matched_any then
		return true
	end

	if not all_resolved then
		return nil
	end

	return false
end

mod.applicability.checkbox_stat_matches_current = function (definition, stat_name, map_key, mode, equipped_weapon_patterns)
	local id = definition.id

	if not id then
		return false
	end

	local resolved, matches = stat_context_resolved_and_matches(id, stat_name, map_key, mode, equipped_weapon_patterns)

	return resolved == true and matches == true
end

mod.applicability.checkbox_stat_done = function (definition, player, stat_name)
	if not player then
		return nil
	end

	return cryptic_stat_done(definition, player, stat_name)
end

mod.applicability.compute_for_mission = function (runtime, mission_state, active_archetype_name, equipped_weapon_patterns, mode, active_talents, talents_locked, player)
	mode = mode or "mission_board"

	local applies_to_selected_mission_by_id = {}
	local applies_to_selected_mission_difficulty_by_id = {}
	local applies_to_active_archetype_by_id = {}
	local applies_to_equipped_weapon_by_id = {}
	local applies_to_active_talents_by_id = {}
	local group_by_id = {}

	local definitions = runtime and runtime.definitions

	if not definitions then
		return applies_to_selected_mission_by_id, applies_to_selected_mission_difficulty_by_id, applies_to_active_archetype_by_id, applies_to_equipped_weapon_by_id, group_by_id, applies_to_active_talents_by_id
	end

	local is_quickplay = mission_state ~= nil and mission_state.mission_id == QUICKPLAY_MISSION_ID
	local mission_data = mission_state and mission_state.mission_data
	local map_key = mission_data and mission_data.map
	local relevance = map_key and mod.mission_context.relevance_for_map_key(map_key)
	local is_auric_difficulty = mission_state ~= nil and mission_state.difficulty_name == "auric"
	local difficulty_ordinal = mission_state and mission_state.difficulty_ordinal

	for id, definition in pairs(definitions) do
		local mission_relevant = not is_quickplay
		local stat_name = definition.stat_name

local mission_specific = false

		local mission_type_index = mission_objective_type_index(definition)

local exclusive_circumstance_prefix = campaign_circumstance_prefix(id)
		local exclusive_map_key = not exclusive_circumstance_prefix and ((definition.category and EXCLUSIVE_MISSION_CATEGORY_TO_MAP_KEY[definition.category]) or EXCLUSIVE_MISSION_ID_TO_MAP_KEY[id]) or nil

		if mission_relevant and definition.category and MISSION_MODE_EXCLUDED_CATEGORIES[definition.category] then
			if definition.category == MODE_OWN_CATEGORY[mode] then

mission_relevant = true
				mission_specific = true
			else

mission_relevant = false
			end
		elseif mission_relevant and mode ~= "mission_board" and definition.category and MISSION_BOARD_ONLY_CATEGORIES[definition.category] then

mission_relevant = false
		elseif mission_relevant and mode ~= "mission_board" and is_mission_difficulty_auric_variant(definition) then

mission_relevant = false
		elseif mission_relevant and mode ~= "mission_board" and not map_key and (
			exclusive_map_key
			or exclusive_circumstance_prefix
			or (stat_name and MAELSTROM_ONLY_STAT_NAMES[stat_name])
			or SIDE_OBJECTIVE_TEMPLATE_BY_STAT_NAME[stat_name]
			or (stat_name and stat_name:find("circumstance", 1, true))
			or (definition.category and mod.mission_context.is_zone_category(definition.category))
		) then

mission_relevant = false
		elseif mission_relevant and exclusive_circumstance_prefix then

local circumstance = mission_data and mission_data.circumstance

			mission_relevant = mission_data == nil or (type(circumstance) == "string" and string.sub(circumstance, 1, #exclusive_circumstance_prefix) == exclusive_circumstance_prefix)
			mission_specific = true
		elseif mission_relevant and exclusive_map_key then

mission_relevant = map_key == nil or map_key == exclusive_map_key
			mission_specific = true
		elseif mission_relevant and mission_type_index then

if mode ~= "mission_board" and mode ~= "havoc" and mode ~= "havoc_locked" then
				mission_relevant = false
			else
				local selected_type_index = relevance and relevance.mission_type and MISSION_TYPE_INDEX_BY_NAME[relevance.mission_type]

mission_relevant = selected_type_index == nil or mission_type_index == selected_type_index
			end

mission_specific = true
		elseif mission_relevant and stat_name and MAELSTROM_ONLY_STAT_NAMES[stat_name] then
			mission_relevant = maelstrom_relevant(mission_data)
			mission_specific = true
		elseif mission_relevant and SIDE_OBJECTIVE_TEMPLATE_BY_STAT_NAME[stat_name] then
			mission_relevant = side_objective_relevant(stat_name, mission_data)
			mission_specific = true
		elseif mission_relevant and stat_name and stat_name:find("circumstance", 1, true) then
			mission_relevant = circumstance_relevant(stat_name, mission_data)
			mission_specific = true
		elseif mission_relevant and map_key then

local template_match = relevance ~= nil and id_or_stat_contains(definition, relevance.map_key)

			if template_match then
				mission_relevant = true
				mission_specific = true
			elseif embeds_a_different_map_key(definition, map_key, mod.mission_context.all_map_keys()) then

mission_relevant = false
			else
				local zone_match = relevance ~= nil and definition.category ~= nil
					and relevance.zone_categories[definition.category] == true

				if not zone_match then

mission_relevant = definition.category == nil or not mod.mission_context.is_zone_category(definition.category)
				else
					mission_relevant = true
					mission_specific = true
				end
			end
		elseif mission_relevant and not map_key and mod.mission_context.is_zone_category(definition.category) then

mission_specific = true
		end

if CHECKBOX_MISSION_ITEM_IDS[id] or CHECKBOX_MODE_ITEM_IDS[id] then

local checkbox_context_relevant = checkbox_multi_stat_context_relevant(definition, map_key, mode, equipped_weapon_patterns, player, talents_locked)

			if checkbox_context_relevant ~= nil then
				mission_relevant = checkbox_context_relevant
			end
		end

		applies_to_selected_mission_by_id[id] = mission_relevant

local difficulty_relevant = true
		local threshold_override = DIFFICULTY_THRESHOLD_OVERRIDE_BY_ID[id]

local havoc_threshold = mode == "havoc_locked" and HAVOC_RANK_THRESHOLD_OVERRIDE_BY_ID[id]

		if havoc_threshold and mission_state and mission_state.havoc_rank then

difficulty_relevant = mission_state.havoc_rank >= havoc_threshold
			mission_specific = true
		elseif id_or_stat_contains(definition, "auric") then
			difficulty_relevant = is_auric_difficulty
			mission_specific = true
		elseif threshold_override and difficulty_ordinal then
			difficulty_relevant = difficulty_ordinal >= threshold_override
		else
			local tier = difficulty_tier(definition)

			if tier then

mission_specific = true

				if difficulty_ordinal then
					difficulty_relevant = tier <= difficulty_ordinal + 1
				end
			end
		end

if PRIVATE_ONLY_IDS[id] and mission_state and mission_state.is_private ~= nil then
			difficulty_relevant = difficulty_relevant and mission_state.is_private == true
		end

		applies_to_selected_mission_difficulty_by_id[id] = difficulty_relevant

local archetype_relevant = true
		local definition_archetype = archetype_for_definition(definition)

		if definition_archetype and active_archetype_name then
			archetype_relevant = definition_archetype == active_archetype_name
		end

		applies_to_active_archetype_by_id[id] = archetype_relevant

local weapon_relevant = true
		local weapon_pattern = weapon_pattern_for_definition(definition)

		if weapon_pattern and equipped_weapon_patterns then
			weapon_relevant = equipped_weapon_patterns[weapon_pattern] == true
		end

if CHECKBOX_WEAPON_ITEM_IDS[id] then

local checkbox_context_relevant = checkbox_multi_stat_context_relevant(definition, map_key, mode, equipped_weapon_patterns, player, talents_locked)

			if checkbox_context_relevant ~= nil then
				weapon_relevant = checkbox_context_relevant
			end
		end

		applies_to_equipped_weapon_by_id[id] = weapon_relevant

local talent_relevant = true

		if talents_locked and active_talents then
			local either_or_relevant = talent_either_or_relevant_for_definition(definition, active_talents)

			if either_or_relevant ~= nil then
				talent_relevant = either_or_relevant
			else

				local routes = cryptic_mission_routes(definition, player, false, active_talents)
				local cryptic_relevant
				if routes then cryptic_relevant = #routes > 0 end

				if cryptic_relevant == nil then
					cryptic_relevant = talent_cryptic_single_gate_multi_stat_relevant(definition, active_talents, player)
				end

				if cryptic_relevant == nil then
					cryptic_relevant = talent_cryptic_any_of_relevant(definition, active_talents)
				end

				if cryptic_relevant ~= nil then
					talent_relevant = cryptic_relevant
				else
					local talent_node_id = talent_node_id_for_definition(definition, definition_archetype)

					if talent_node_id then

talent_relevant = active_talents[talent_node_id] ~= nil
					end
				end
			end
		end

		applies_to_active_talents_by_id[id] = talent_relevant

if mission_specific then
			group_by_id[id] = "mission"
		elseif definition_archetype then
			group_by_id[id] = "class"
		elseif weapon_pattern then
			group_by_id[id] = "weapon"
		else
			group_by_id[id] = "other"
		end
	end

	return applies_to_selected_mission_by_id, applies_to_selected_mission_difficulty_by_id, applies_to_active_archetype_by_id, applies_to_equipped_weapon_by_id, group_by_id, applies_to_active_talents_by_id
end
