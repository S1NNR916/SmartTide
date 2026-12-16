local mod = get_mod("PenanceAdvisor")

local AchievementUIHelper = require("scripts/managers/achievements/utility/achievement_ui_helper")
local AchievementTypes = require("scripts/managers/achievements/achievement_types")

mod.ranking = mod.ranking or {}

local REWARD_GROUP_BY_ITEM_TYPE = {
	CHARACTER_TITLE = "titles",
	COMPANION_GEAR_FULL = "outfits",
	GEAR_EXTRA_COSMETIC = "outfits",
	GEAR_HEAD = "outfits",
	GEAR_LOWERBODY = "outfits",
	GEAR_UPPERBODY = "outfits",
	SET = "outfits",
	PORTRAIT_FRAME = "frames",
	CHARACTER_INSIGNIA = "insignias",
	EMOTE = "emotes",
	END_OF_ROUND = "stances",
	WEAPON_SKIN = "weapon_cosmetics",
	WEAPON_TRINKET = "weapon_cosmetics",
	BOON = "other",
	DEVICE = "other",
	GADGET = "other",
	WEAPON_MELEE = "weapons",
	WEAPON_RANGED = "weapons",
}

local REWARD_WEIGHT_BY_GROUP = {
	titles = 100,
	outfits = 90,
	weapons = 90,
	frames = 70,
	insignias = 65,
	weapon_cosmetics = 60,
	emotes = 50,
	stances = 50,
	other = 45,
}

local REWARD_WEIGHT_SETTING_ID_BY_GROUP = {
	titles = "reward_weight_titles",
	outfits = "reward_weight_outfits",
	frames = "reward_weight_frames",
	insignias = "reward_weight_insignias",
	weapon_cosmetics = "reward_weight_weapon_cosmetics",
	emotes = "reward_weight_emotes",
	stances = "reward_weight_stances",
	other = "reward_weight_other",
}

local UNKNOWN_REWARD_WEIGHT = 25

local REWARD_TEXT_LOC_ID_BY_GROUP = {
	titles = "penance_advisor_reward_titles",
	outfits = "penance_advisor_reward_outfits",
	weapons = "penance_advisor_reward_weapons",
	frames = "penance_advisor_reward_frames",
	insignias = "penance_advisor_reward_insignias",
	weapon_cosmetics = "penance_advisor_reward_weapon_cosmetic",
	emotes = "penance_advisor_reward_emotes",
	stances = "penance_advisor_reward_stances",
	other = "penance_advisor_reward_other",
}

local OTHER_REWARD_TEXT_LOC_ID = "penance_advisor_reward_other"

mod.ranking.reward_profile = function (definition)
	local ok, reward_items = pcall(AchievementUIHelper.get_all_reward_items, definition)
	local has_reward = ok and reward_items ~= nil and #reward_items > 0

	if not has_reward then
		return nil, UNKNOWN_REWARD_WEIGHT, false
	end

	local best_group, best_weight = nil, UNKNOWN_REWARD_WEIGHT

	for i = 1, #reward_items do
		local item_type = reward_items[i].item_type
		local group = item_type and REWARD_GROUP_BY_ITEM_TYPE[item_type]
		local setting_id = group and REWARD_WEIGHT_SETTING_ID_BY_GROUP[group]
		local weight = (setting_id and mod:get(setting_id)) or (group and REWARD_WEIGHT_BY_GROUP[group]) or UNKNOWN_REWARD_WEIGHT

		if weight > best_weight or (weight == best_weight and group and not best_group) then
			best_group, best_weight = group, weight
		end
	end

	return best_group, best_weight, true
end

mod.ranking.progress_fraction = function (definition, player)
	if not definition or not player then
		return 0, nil, nil
	end

	local type_handler = AchievementTypes[definition.type]

	if not type_handler or not type_handler.get_progress then
		return 0, nil, nil
	end

	local ok, value, target = pcall(type_handler.get_progress, definition, player, true)

	if not ok or type(value)~="number" or type(target)~="number" or value~=value or target~=target
        or value<0 or value==math.huge or target<=0 or target==math.huge then
		return 0, nil, nil
	end

	local fraction = value / target

	if fraction < 0 then
		fraction = 0
	elseif fraction > 1 then
		fraction = 1
	end

	return fraction, value, target
end

local DEFAULT_NEAR_COMPLETE_THRESHOLD_PERCENT = 85

mod.ranking.score_from_reward_weight = function (reward_weight, progress_fraction)
	local near_complete_bonus = 0
	local near_complete_weight = mod:get("near_complete_bonus_weight") or 0
	local near_complete_threshold_percent = mod:get("near_complete_threshold_percent") or DEFAULT_NEAR_COMPLETE_THRESHOLD_PERCENT

	if near_complete_weight > 0 and progress_fraction >= (near_complete_threshold_percent / 100) then
		near_complete_bonus = near_complete_weight
	end

	return reward_weight + math.floor(progress_fraction * 30) + near_complete_bonus
end

mod.ranking.priority_score = function (definition, player)
	local reward_group, reward_weight, has_reward = mod.ranking.reward_profile(definition)
	local progress_fraction, progress_value, progress_target = mod.ranking.progress_fraction(definition, player)
	local score = mod.ranking.score_from_reward_weight(reward_weight, progress_fraction)

	return score, reward_group, progress_fraction, has_reward, progress_value, progress_target
end

mod.ranking.propagate_scores = function (base_score_by_id, reverse_dependents_by_id,tick)
	local final_score_by_id = {}
	local state_by_id = {}

	local function resolve(id)
        if tick then tick() end
		local base = base_score_by_id[id]

		if base == nil then
			return nil
		end

		local state = state_by_id[id]

		if state == "done" then
			return final_score_by_id[id]
		end

		if state == "visiting" then
			return base
		end

		state_by_id[id] = "visiting"

		local best = base
		local dependents = reverse_dependents_by_id[id]

		if dependents then
			for i = 1, #dependents do
				local dependent_score = resolve(dependents[i])

				if dependent_score and dependent_score > best then
					best = dependent_score
				end
			end
		end

		state_by_id[id] = "done"
		final_score_by_id[id] = best

		return best
	end

	for id in pairs(base_score_by_id) do
		resolve(id)
	end

	return final_score_by_id
end

mod.ranking.apply_blocked_prefix = function (rationale_text)
	return mod:localize("penance_advisor_rationale_locked_prefix", rationale_text)
end

mod.ranking.rationale = function (reward_group, has_reward, progress_fraction)
	local percent = math.floor((progress_fraction or 0) * 100)

	if not has_reward then
		return mod:localize("penance_advisor_rationale_progress_only", percent)
	end

	local reward_loc_id = (reward_group and REWARD_TEXT_LOC_ID_BY_GROUP[reward_group]) or OTHER_REWARD_TEXT_LOC_ID
	local reward_text = mod:localize(reward_loc_id)

	if percent > 0 then
		return mod:localize("penance_advisor_rationale_with_progress", reward_text, percent)
	end

	return mod:localize("penance_advisor_rationale_no_progress", reward_text)
end
