local mod = get_mod("PenanceAdvisor")

local AchievementUIHelper = require("scripts/managers/achievements/utility/achievement_ui_helper")

mod.dependency_graph = mod.dependency_graph or {}

mod.dependency_graph.build_reverse_meta_index = function (definitions)
	local reverse_meta_by_child_id = {}

	if not definitions then
		return reverse_meta_by_child_id
	end

	for meta_id, definition in pairs(definitions) do
		if definition.type == "meta" and definition.achievements then
			for child_id in pairs(definition.achievements) do
				local list = reverse_meta_by_child_id[child_id]

				if not list then
					list = {}
					reverse_meta_by_child_id[child_id] = list
				end

				list[#list + 1] = meta_id
			end
		end
	end

	return reverse_meta_by_child_id
end

local function safe_get_family(definition)
	local ok, family = pcall(AchievementUIHelper.get_family, definition)

	if ok then
		return family
	end

	return nil
end

local function direct_prereq_ids(definition)
	local ids = {}
	local family = safe_get_family(definition)
	local family_index = definition.family_index

	if family and family_index then
		local previous_tier = family[family_index - 1]

		if previous_tier then
			ids[#ids + 1] = previous_tier.id
		end
	end

	if definition.type == "meta" and definition.achievements then
		for child_id in pairs(definition.achievements) do
			ids[#ids + 1] = child_id
		end
	end

	return ids
end

local function link_entry(id, player)
	if not id then
		return nil
	end

	local achievements_manager = Managers.achievements
	local ok, completed = pcall(achievements_manager.achievement_completed, achievements_manager, player, id)

	return {
		id = id,
		completed = ok and completed and true or false,
	}
end

local function append_unique_link(links, seen_ids, id, player)
	if not id or seen_ids[id] then
		return
	end

	seen_ids[id] = true
	links[#links + 1] = link_entry(id, player)
end

local function transient_prereq_ids(root_id, direct_ids, definitions)
	local visited = {
		[root_id] = true,
	}
	local frontier = {}

	for i = 1, #direct_ids do
		visited[direct_ids[i]] = true
		frontier[#frontier + 1] = direct_ids[i]
	end

	local transient_ids = {}

	while #frontier > 0 do
		local next_frontier = {}

		for i = 1, #frontier do
			local current_definition = definitions[frontier[i]]

			if current_definition then
				local ancestor_ids = direct_prereq_ids(current_definition)

				for j = 1, #ancestor_ids do
					local ancestor_id = ancestor_ids[j]

					if not visited[ancestor_id] then
						visited[ancestor_id] = true
						transient_ids[#transient_ids + 1] = ancestor_id
						next_frontier[#next_frontier + 1] = ancestor_id
					end
				end
			end
		end

		frontier = next_frontier
	end

	return transient_ids
end

mod.dependency_graph.build_propagation_index = function (definitions, completed_by_id, reverse_meta_by_child_id)
	local is_blocked_by_id = {}
	local reverse_dependents_by_id = {}

	if not definitions then
		return is_blocked_by_id, reverse_dependents_by_id
	end

	for id, definition in pairs(definitions) do
		local blocked = false

		if definition.type == "meta" then
			blocked = true
		else
			local previous_id = definition.previous

			if previous_id and not completed_by_id[previous_id] then
				blocked = true
			end
		end

		is_blocked_by_id[id] = blocked

		local dependents = {}
		local next_id = definition.next

		if next_id then
			dependents[#dependents + 1] = next_id
		end

		local meta_parent_ids = reverse_meta_by_child_id and reverse_meta_by_child_id[id]

		if meta_parent_ids then
			for i = 1, #meta_parent_ids do
				dependents[#dependents + 1] = meta_parent_ids[i]
			end
		end

		reverse_dependents_by_id[id] = dependents
	end

	return is_blocked_by_id, reverse_dependents_by_id
end

mod.dependency_graph.links_for = function (definition, reverse_meta_by_child_id, player)
	local direct_prereqs = {}
	local transient_prereqs = {}
	local reverse_dependents = {}

	if not definition or not player then
		return {
			direct_prereqs = direct_prereqs,
			transient_prereqs = transient_prereqs,
			reverse_dependents = reverse_dependents,
		}
	end

	local direct_ids = direct_prereq_ids(definition)
	local direct_seen_ids = {}

	for i = 1, #direct_ids do
		append_unique_link(direct_prereqs, direct_seen_ids, direct_ids[i], player)
	end

	local reverse_seen_ids = {}
	local family = safe_get_family(definition)
	local family_index = definition.family_index

	if family and family_index then
		local next_tier = family[family_index + 1]

		if next_tier then
			append_unique_link(reverse_dependents, reverse_seen_ids, next_tier.id, player)
		end
	end

	local meta_parent_ids = reverse_meta_by_child_id and reverse_meta_by_child_id[definition.id]

	if meta_parent_ids then
		for i = 1, #meta_parent_ids do
			append_unique_link(reverse_dependents, reverse_seen_ids, meta_parent_ids[i], player)
		end
	end

	local achievements_manager = Managers.achievements
	local definitions = achievements_manager and achievements_manager:achievement_definitions()

	if definitions then
		local transient_ids = transient_prereq_ids(definition.id, direct_ids, definitions)
		local transient_seen_ids = {}

		for i = 1, #transient_ids do
			append_unique_link(transient_prereqs, transient_seen_ids, transient_ids[i], player)
		end
	end

	return {
		direct_prereqs = direct_prereqs,
		transient_prereqs = transient_prereqs,
		reverse_dependents = reverse_dependents,
	}
end
