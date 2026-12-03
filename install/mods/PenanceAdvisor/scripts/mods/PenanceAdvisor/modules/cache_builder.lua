local mod = get_mod("PenanceAdvisor")

mod.cache_builder = mod.cache_builder or {}

local reward_profile_cache_by_id = nil
local reward_profile_cache_definitions = nil
local reverse_meta_by_child_id_cache = nil
local reverse_meta_cache_definitions = nil
local propagation_cache_completed_by_id = nil
local propagation_cache_is_blocked_by_id = nil
local propagation_cache_reverse_dependents_by_id = nil
local propagation_cache_definitions = nil

mod.cache_builder.invalidate_reward_profiles = function ()
	reward_profile_cache_by_id = nil
end

local function reward_profile_cache_bucket(definitions)
	if not reward_profile_cache_by_id or reward_profile_cache_definitions ~= definitions then
		reward_profile_cache_by_id = {}
		reward_profile_cache_definitions = definitions
	end

	return reward_profile_cache_by_id
end

local function reward_profile_for(definition, cache)
	local cached = cache[definition.id]

	if not cached then
		local reward_group, reward_weight, has_reward = mod.ranking.reward_profile(definition)

		cached = {
			reward_group = reward_group,
			reward_weight = reward_weight,
			has_reward = has_reward,
		}
		cache[definition.id] = cached
	end

	return cached
end

local function reverse_meta_by_child_id_for(definitions)
	if reverse_meta_by_child_id_cache and reverse_meta_cache_definitions == definitions then
		return reverse_meta_by_child_id_cache
	end

	reverse_meta_by_child_id_cache = mod.dependency_graph.build_reverse_meta_index(definitions)
	reverse_meta_cache_definitions = definitions

	return reverse_meta_by_child_id_cache
end

local function completed_sets_equal(a, b)
	for id, value in pairs(a) do
		if b[id] ~= value then
			return false
		end
	end
	for id, value in pairs(b) do
		if a[id] ~= value then return false end
	end

	return true
end

local function propagation_index_for(definitions, completed_by_id, reverse_meta_by_child_id)
	if propagation_cache_is_blocked_by_id and propagation_cache_definitions == definitions and propagation_cache_completed_by_id and completed_sets_equal(propagation_cache_completed_by_id, completed_by_id) then
		return propagation_cache_is_blocked_by_id, propagation_cache_reverse_dependents_by_id
	end

	local is_blocked_by_id, reverse_dependents_by_id = mod.dependency_graph.build_propagation_index(definitions, completed_by_id, reverse_meta_by_child_id)

	propagation_cache_completed_by_id = completed_by_id
	propagation_cache_definitions = definitions
	propagation_cache_is_blocked_by_id = is_blocked_by_id
	propagation_cache_reverse_dependents_by_id = reverse_dependents_by_id

	return is_blocked_by_id, reverse_dependents_by_id
end

mod.cache_builder.rebuild = function (player, options)
	local simulate_new_account = options and options.simulate_new_account
	local runtime = {
		definitions = {},
		priority_score_by_id = {},
		reward_group_by_id = {},
		progress_fraction_by_id = {},
		progress_value_by_id = {},
		progress_target_by_id = {},
		compound_talent_routes_by_id = {},
		rationale_by_id = {},
		completed_by_id = {},
		completion_status_by_id = {},
		completion_reason_by_id = {},
		is_blocked_by_id = {},
		reverse_meta_by_child_id = {},
	}

	if not player then
		mod:debug("(cache_builder) rebuild skipped: no local player available")

		return runtime
	end

	local achievements_manager = Managers.achievements
	local definitions = achievements_manager and achievements_manager:achievement_definitions()

	if not definitions then
		mod:debug("(cache_builder) rebuild skipped: no achievement definitions available")

		return runtime
	end

	runtime.definitions = definitions

	local reward_profile_cache = reward_profile_cache_bucket(definitions)
	local compound = mod.applicability and mod.applicability.unfinished_compound_talent_routes

	for id, definition in pairs(definitions) do
		local is_incomplete
		local completed

		if simulate_new_account then
			is_incomplete = true
			completed = false
			runtime.completion_status_by_id[id] = "OPEN"
			runtime.completion_reason_by_id[id] = "EXPLICIT_NEW_ACCOUNT_SIMULATION"
		else
			local ok_completed, value = pcall(achievements_manager.achievement_completed, achievements_manager, player, id)
			if ok_completed and type(value) == "boolean" then
				completed = value
				is_incomplete = value == false
				runtime.completion_status_by_id[id] = value and "DONE" or "OPEN"
				runtime.completion_reason_by_id[id] = "NATIVE_COMPLETION_READBACK"
			else
				-- A failed/unready native read is neither completed nor open.
				-- Keep its prerequisite closed until a later fresh read succeeds.
				runtime.completion_status_by_id[id] = "UNKNOWN"
				runtime.completion_reason_by_id[id] = ok_completed and "NATIVE_COMPLETION_NON_BOOLEAN" or "NATIVE_COMPLETION_READ_ERROR"
			end
		end

		runtime.completed_by_id[id] = completed

		if is_incomplete then
			local profile = reward_profile_for(definition, reward_profile_cache)
			local progress_fraction, progress_value, progress_target = mod.ranking.progress_fraction(definition, player)

			if simulate_new_account then
				progress_fraction = 0
				progress_value = progress_value and 0 or progress_value
			end

			local score = mod.ranking.score_from_reward_weight(profile.reward_weight, progress_fraction)

			runtime.priority_score_by_id[id] = score
			runtime.reward_group_by_id[id] = profile.reward_group
			runtime.progress_fraction_by_id[id] = progress_fraction
			runtime.progress_value_by_id[id] = progress_value
			runtime.progress_target_by_id[id] = progress_target
			if compound then
				runtime.compound_talent_routes_by_id[id] = compound(definition, player, simulate_new_account)
			end
			runtime.rationale_by_id[id] = mod.ranking.rationale(profile.reward_group, profile.has_reward, progress_fraction)
		end
	end

runtime.reverse_meta_by_child_id = reverse_meta_by_child_id_for(definitions)

	local is_blocked_by_id, reverse_dependents_by_id = propagation_index_for(
		definitions,
		runtime.completed_by_id,
		runtime.reverse_meta_by_child_id
	)

	-- Do not mutate the cached dependency index with transient native failures.
	for id, blocked in pairs(is_blocked_by_id) do runtime.is_blocked_by_id[id] = blocked end
	for id, status in pairs(runtime.completion_status_by_id) do
		if status == "UNKNOWN" then runtime.is_blocked_by_id[id] = true end
	end
	runtime.priority_score_by_id = mod.ranking.propagate_scores(runtime.priority_score_by_id, reverse_dependents_by_id)

	for id, blocked in pairs(is_blocked_by_id) do
		if blocked and runtime.rationale_by_id[id] then
			runtime.rationale_by_id[id] = mod.ranking.apply_blocked_prefix(runtime.rationale_by_id[id])
		end
	end

	return runtime
end
