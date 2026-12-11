local mod = get_mod("PenanceAdvisor")

local AchievementMissionGroups = require("scripts/settings/achievements/achievement_mission_groups")
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local Danger = require("scripts/utilities/danger")
local Havoc = require("scripts/utilities/havoc")

mod.mission_context = mod.mission_context or {}

local function resolve_danger_tier(challenge, resistance)
	if not challenge or not resistance then
		return nil, nil
	end

	local ok, tier = pcall(Danger.danger_by_difficulty, challenge, resistance)

	if not ok or not tier or not tier.index or tier.index < 1 then
		return nil, nil
	end

	return tier.index, tier.name
end

local function resolve_danger_ordinal_by_name(difficulty_name)
	if not difficulty_name then
		return nil
	end

	local ok, tier = pcall(Danger.danger_by_name, difficulty_name)

	return ok and tier and tier.index or nil
end

local function build_mission_relevance_index()
	local index = {}
	local all_zone_categories = {}
	local missions = AchievementMissionGroups.missions

	for i = 1, #missions do
		local mission = missions[i]
		local map_key = mission.name

		if map_key then
			local zone_categories = {}
			local category = mission.category

			if category then
				if category.default then
					zone_categories[category.default] = true
					all_zone_categories[category.default] = true
				end

				if category.puzzle then
					zone_categories[category.puzzle] = true
					all_zone_categories[category.puzzle] = true
				end
			end

			local template = MissionTemplates[map_key]

			index[map_key] = {
				map_key = map_key,
				zone = mission.zone,
				zone_categories = zone_categories,
				mission_type = template and template.mission_type,
			}
		end
	end

	return index, all_zone_categories
end

local mission_relevance_by_map_key, all_zone_categories = build_mission_relevance_index()
local cached_all_map_keys = nil

mod.mission_context.relevance_for_map_key = function (map_key)
	return map_key and mission_relevance_by_map_key[map_key]
end

mod.mission_context.selected_map_key = function (selection)
	local mission_data = selection and selection.mission_data

	return mission_data and mission_data.map
end

mod.mission_context.all_map_keys = function ()
	if not cached_all_map_keys then
		cached_all_map_keys = table.keys(mission_relevance_by_map_key)
	end

	return cached_all_map_keys
end

mod.mission_context.is_zone_category = function (category)
	return category ~= nil and all_zone_categories[category] == true
end

local live_selection = {
	mission_id = nil,
	mission_data = nil,
	difficulty_settings = nil,
	difficulty_name = nil,
	difficulty_ordinal = nil,
	ignore_filter = nil,

havoc_rank = nil,

is_private = nil,
}

mod.mission_context.get_selected = function ()
	return live_selection
end

local function store_selection(mission_id, mission_data, difficulty_settings, difficulty_name, difficulty_ordinal, ignore_filter, havoc_rank, is_private)
	live_selection.mission_id = mission_id
	live_selection.mission_data = mission_data
	live_selection.difficulty_settings = difficulty_settings
	live_selection.difficulty_name = difficulty_name
	live_selection.difficulty_ordinal = difficulty_ordinal
	live_selection.ignore_filter = ignore_filter
	live_selection.havoc_rank = havoc_rank
	live_selection.is_private = is_private

	return true
end

mod.mission_context.set_selected_override = function (mission_id, mission_data, difficulty_settings, difficulty_name, difficulty_ordinal, ignore_filter, havoc_rank, is_private)
	return store_selection(mission_id, mission_data, difficulty_settings, difficulty_name, difficulty_ordinal, ignore_filter, havoc_rank, is_private)
end

mod.mission_context.refresh = function (view)
	local ok, mission_id, page_settings, page_index, mission_list = pcall(function ()
		return view._selected_mission_id, view:get_difficulty_settings(), view:get_current_selected_difficulty(), view:_element("mission_list")
	end)

	if not ok then
		return false
	end

	local difficulty_settings = page_settings and page_index and page_settings[page_index]
	local difficulty_name = difficulty_settings and difficulty_settings.name

local ignore_filter = mission_list ~= nil and mission_list:visible() == true

	if mission_id == live_selection.mission_id and difficulty_name == live_selection.difficulty_name and ignore_filter == live_selection.ignore_filter then
		return false
	end

	local mission_data = nil

	if mission_id then
		local mission_ok, resolved_mission = pcall(view._mission, view, mission_id, ignore_filter)

		mission_data = mission_ok and resolved_mission or nil
	end

	return store_selection(mission_id, mission_data, difficulty_settings, difficulty_name, difficulty_settings and page_index or nil, ignore_filter)
end

mod.mission_context.refresh_expedition = function (view)
	local ok, mission_data, page_settings, page_index = pcall(function ()
		return view:get_selected_mission_data(), view:get_difficulty_settings(), view:get_current_selected_difficulty()
	end)

	if not ok then
		return false
	end

	local difficulty_settings = page_settings and page_index and page_settings[page_index]
	local difficulty_name = difficulty_settings and difficulty_settings.name
	local mission_id = mission_data and mission_data.id

	if mission_id == live_selection.mission_id and difficulty_name == live_selection.difficulty_name and live_selection.ignore_filter == false then
		return false
	end

	return store_selection(mission_id, mission_data, difficulty_settings, difficulty_name, resolve_danger_ordinal_by_name(difficulty_name), false)
end

mod.mission_context.refresh_horde = function (view)
	local ok, mission_data = pcall(function ()
		return view._selected_mission
	end)

	if not ok then
		return false
	end

	local mission_id = mission_data and mission_data.id
	local difficulty_ordinal, difficulty_name = resolve_danger_tier(mission_data and mission_data.challenge, mission_data and mission_data.resistance)

	if mission_id == live_selection.mission_id and difficulty_name == live_selection.difficulty_name and live_selection.ignore_filter == false then
		return false
	end

	return store_selection(mission_id, mission_data, nil, difficulty_name, difficulty_ordinal, false)
end

local function havoc_challenge_resistance(havoc_rank)
	if havoc_rank <= 10 then
		return 3, 3
	elseif havoc_rank <= 20 then
		return 4, 4
	elseif havoc_rank <= 30 then
		return 5, 4
	end

	return 5, 5
end

mod.mission_context.refresh_havoc = function (view)
	local ok, mission, havoc_rank, flags_data = pcall(function ()
		local background_view = view._parent
		local havoc_order = background_view and background_view.havoc_order
		local blueprint = havoc_order and havoc_order.blueprint

		return blueprint and blueprint.template, havoc_order and havoc_order.data and havoc_order.data.rank, view:_extract_havoc_flags_data()
	end)

	if not ok then
		return false
	end

	local mission_id = mission and mission.id
	local circumstance_keys = flags_data and flags_data.circumstances
	local circumstance = (circumstance_keys and next(circumstance_keys)) and table.concat(table.keys(circumstance_keys), ",") or nil
	local mission_data = mission_id and {
		map = mission_id,
		circumstance = circumstance,
	} or nil

	local difficulty_ordinal = nil
	local difficulty_name = nil

	if havoc_rank then
		difficulty_ordinal, difficulty_name = resolve_danger_tier(havoc_challenge_resistance(havoc_rank))
	end

	if mission_id == live_selection.mission_id and difficulty_name == live_selection.difficulty_name and live_selection.havoc_rank == havoc_rank and live_selection.ignore_filter == false then
		return false
	end

	return store_selection(mission_id, mission_data, nil, difficulty_name, difficulty_ordinal, false, havoc_rank)
end

local function resolve_is_private_session()
	local ok, is_private = pcall(function ()
		return Managers.party_immaterium:is_in_private_session()
	end)

	if not ok then
		return nil
	end

	return is_private == true
end

mod.mission_context.refresh_mission_intro = function (view)
	local ok, mech_data = pcall(function ()
		return Managers.mechanism:mechanism_data()
	end)

	if not ok or not mech_data then
		return false
	end

	if mech_data.havoc_data then
		local parse_ok, parsed = pcall(Havoc.parse_data, mech_data.havoc_data)

		if not parse_ok or not parsed then
			return false
		end

		local mission_id = parsed.mission
		local mission_data = mission_id and {
			map = mission_id,
			circumstance = (parsed.circumstances and #parsed.circumstances > 0) and table.concat(parsed.circumstances, ",") or nil,
		} or nil

		local difficulty_ordinal, difficulty_name = resolve_danger_tier(parsed.challenge, parsed.resistance)

		return store_selection(
			mission_id, mission_data, nil, difficulty_name, difficulty_ordinal, false,
			parsed.havoc_rank, resolve_is_private_session()
		)
	end

	local mission_id = mech_data.mission_name
	local mission_data = mission_id and {
		map = mission_id,
		circumstance = mech_data.circumstance_name,
		side_mission = mech_data.side_mission,
	} or nil

	local difficulty_ordinal, difficulty_name = resolve_danger_tier(mech_data.challenge, mech_data.resistance)

	return store_selection(
		mission_id, mission_data, nil, difficulty_name, difficulty_ordinal, false, nil, resolve_is_private_session()
	)
end

mod.mission_context.clear = function ()
	live_selection.mission_id = nil
	live_selection.mission_data = nil
	live_selection.difficulty_settings = nil
	live_selection.difficulty_name = nil
	live_selection.difficulty_ordinal = nil
	live_selection.ignore_filter = nil
	live_selection.havoc_rank = nil
	live_selection.is_private = nil
end

