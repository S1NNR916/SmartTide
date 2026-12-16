local mod = get_mod("shared_progress")

mod.version = "1.0.0"

local DangerSettings = require("scripts/settings/difficulty/danger_settings")
local Promise = require("scripts/foundation/utilities/promise")

local DANGER_LEVELS_BY_NAME = DangerSettings.danger_levels_by_name

local SHARED_TYPES = {
	campaign = true,
	mission = true,
}

local SHARED_GAME_MODES = {
	expedition = true,
	hordes = true,
	quickplay = true,
	training_grounds = true,
}

local unlocked = {}
local unlocks_gathered = false
local best_difficulty
local difficulty_gathered = false

local function gather(func, mission_board, account_id, character_id, collect)
	return Managers.backend.interfaces.characters:fetch():next(function(characters)
		local requests = {}

		for i = 1, #characters do
			local id = characters[i].id

			if id ~= character_id then
				requests[#requests + 1] = func(mission_board, account_id, id)
			end
		end

		return Promise.all(unpack(requests))
	end):next(function(results)
		for i = 1, #results do
			collect(results[i])
		end
	end)
end

local function is_shared(entry)
	local entry_type = entry.type

	return SHARED_TYPES[entry_type] or entry_type == "game_mode" and SHARED_GAME_MODES[entry.key]
end

local function entry_id(entry)
	return entry.type .. "|" .. tostring(entry.category) .. "|" .. tostring(entry.campaign) .. "|" .. tostring(entry.key)
end

local function collect_unlocks(access)
	for i = 1, #access do
		local entry = access[i]

		if entry.unlocked and is_shared(entry) then
			unlocked[entry_id(entry)] = true
		end
	end
end

local function apply_unlocks(access)
	for i = 1, #access do
		local entry = access[i]

		if not entry.unlocked and is_shared(entry) and unlocked[entry_id(entry)] then
			entry.unlocked = true
		end
	end

	return access
end

local function difficulty_rank(progress)
	local current = progress and progress.current
	local level = current and rawget(DANGER_LEVELS_BY_NAME, current.name)

	return level and level.index or 0
end

local function collect_difficulty(progress)
	if difficulty_rank(progress) > difficulty_rank(best_difficulty) then
		best_difficulty = progress
	end
end

local function apply_difficulty(progress)
	if difficulty_rank(best_difficulty) > difficulty_rank(progress) then
		return best_difficulty
	end

	return progress
end

mod:hook(CLASS.MissionBoard, "get_unlocked_missions", function(func, self, account_id, character_id)
	local promise = func(self, account_id, character_id)

	if not promise then
		return promise
	end

	return promise:next(function(access)
		collect_unlocks(access)

		if unlocks_gathered then
			return apply_unlocks(access)
		end

		return gather(func, self, account_id, character_id, collect_unlocks):next(function()
			unlocks_gathered = true

			return apply_unlocks(access)
		end, function()
			return access
		end)
	end)
end)

mod:hook(CLASS.MissionBoard, "get_difficulty_progress", function(func, self, account_id, character_id)
	local promise = func(self, account_id, character_id)

	if not promise then
		return promise
	end

	return promise:next(function(progress)
		collect_difficulty(progress)

		if difficulty_gathered then
			return apply_difficulty(progress)
		end

		return gather(func, self, account_id, character_id, collect_difficulty):next(function()
			difficulty_gathered = true

			return apply_difficulty(progress)
		end, function()
			return progress
		end)
	end)
end)
