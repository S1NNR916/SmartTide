local mod = get_mod("PenanceAdvisor")

local AchievementUIHelper = require("scripts/managers/achievements/utility/achievement_ui_helper")
local PenanceOverviewViewSettings = require("scripts/ui/views/penance_overview_view/penance_overview_view_settings")

mod.tooltip_rows = mod.tooltip_rows or {}

local TINY_SPACING = 4
local SMALL_SPACING = 12
local LARGE_SPACING = 24
local BOTTOM_CLEARANCE = 24
local EXTERNAL_SPACING_WIDGET_TYPE = "external_dynamic_spacing"
local NEUTRALIZED_SPACER_HEIGHT = 0

local function neutralize_stretch_spacers(layout, blueprint_names)
	for i = 1, #layout do
		local entry = layout[i]

		if entry.widget_type == EXTERNAL_SPACING_WIDGET_TYPE then
			entry.widget_type = blueprint_names.dynamic_spacing
			entry.size = { entry.size[1], NEUTRALIZED_SPACER_HEIGHT }
		end
	end
end

local function merge_icon_and_reward_rows(layout, blueprint_names)
	local icon_index = nil

	for i = 1, #layout do
		if layout[i].widget_type == blueprint_names.penance_icon then
			icon_index = i

			break
		end
	end

	if not icon_index then
		return
	end

	local last_index = #layout
	local last_entry = layout[last_index]
	local is_reward = last_entry.widget_type == blueprint_names.score_and_reward
	local is_score_only = last_entry.widget_type == blueprint_names.score

	if not is_reward and not is_score_only then
		return
	end

	table.remove(layout, last_index)

local orphaned_spacer = layout[#layout]

	if orphaned_spacer and orphaned_spacer.widget_type == blueprint_names.dynamic_spacing then
		table.remove(layout, #layout)
	end

	local icon_entry = table.remove(layout, icon_index)

	local combined_entry = {
		widget_type = is_reward and mod.tooltip_blueprint.ICON_SCORE_REWARD_WIDGET_TYPE or mod.tooltip_blueprint.ICON_SCORE_WIDGET_TYPE,

achievement_texture = icon_entry.texture,
		completed = icon_entry.completed,
		can_claim = icon_entry.can_claim,
		family_index = icon_entry.family_index,
		item = last_entry.item,
		item_group = last_entry.item_group,
		score = last_entry.score,
	}

	table.insert(layout, icon_index, combined_entry)
end

local function remove_leading_top_spacer(layout, blueprint_names)
	local first_entry = layout[1]

	if first_entry and first_entry.widget_type == blueprint_names.dynamic_spacing then
		table.remove(layout, 1)
	end
end

local function insert_header_padding(layout, blueprint_names, grid_size)
	local header_index = nil

	for i = 1, #layout do
		if layout[i].widget_type == blueprint_names.header then
			header_index = i

			break
		end
	end

	if not header_index then
		return
	end

	table.insert(layout, header_index + 1, {
		widget_type = blueprint_names.dynamic_spacing,
		size = { grid_size[1], SMALL_SPACING },
	})
	table.insert(layout, header_index, {
		widget_type = blueprint_names.dynamic_spacing,
		size = { grid_size[1], SMALL_SPACING },
	})
end

local function tighten_native_body_row(layout, blueprint_names)
	for i = 1, #layout do
		if layout[i].widget_type == blueprint_names.body then
			layout[i].widget_type = mod.tooltip_blueprint.BODY_WIDGET_TYPE

			return i
		end
	end

	return nil
end

local function insert_rationale_row(layout, blueprint_names, grid_size, body_index, rationale_text)
	if not body_index then
		return
	end

	table.insert(layout, body_index, {
		widget_type = blueprint_names.dynamic_spacing,
		size = { grid_size[1], LARGE_SPACING },
	})
	table.insert(layout, body_index, {
		size_policy = "flexible",
		widget_type = mod.tooltip_blueprint.BODY_WIDGET_TYPE,
		text = rationale_text,
		size = { grid_size[1], 20 },
	})
end

local function remove_native_sub_penance_rows(layout, blueprint_names)
	local icon_and_name_type = blueprint_names.penance_icon_and_name
	local dynamic_spacing_type = blueprint_names.dynamic_spacing
	local first_removed_index = nil

	for i = #layout, 1, -1 do
		local entry = layout[i]

		if entry.widget_type == icon_and_name_type then
			local next_entry = layout[i + 1]

			if next_entry and next_entry.widget_type == dynamic_spacing_type then
				table.remove(layout, i + 1)
			end

			table.remove(layout, i)
			first_removed_index = i
		end
	end

	if first_removed_index then
		local preceding_entry = layout[first_removed_index - 1]

		if preceding_entry and preceding_entry.widget_type == dynamic_spacing_type then
			table.remove(layout, first_removed_index - 1)
		end
	end
end

local function add_spacing(layout, blueprint_names, grid_size, size)
	layout[#layout + 1] = {
		widget_type = blueprint_names.dynamic_spacing,
		size = { grid_size[1], size },
	}
end

local function add_section_header_text(layout, blueprint_names, grid_size, text)
	layout[#layout + 1] = {
		size_policy = "flexible",
		widget_type = mod.tooltip_blueprint.SECTION_HEADER_WIDGET_TYPE,
		text = text,
		size = { grid_size[1], 20 },
	}
end

local RANK_SUFFIX_PATTERN = "%(%d+%)%s*$"

local function append_rank_suffix(title, family_index)
	if not family_index or title:find(RANK_SUFFIX_PATTERN) then
		return title
	end

	return string.format("%s (%d)", title, family_index)
end

mod.tooltip_rows.resolve_family_rank = function (definition)
	local ok_family_index, family_index = pcall(AchievementUIHelper.get_achievement_family_order, definition)

	if ok_family_index and family_index then
		return family_index
	end

	local ok_family, family = pcall(AchievementUIHelper.get_family, definition)

	if not ok_family or not family then
		return nil
	end

	for i = 1, #family do
		if family[i].id == definition.id then
			return i
		end
	end

	return nil
end

local function link_row_entry(link_definition, link)
	local ok_title, title = pcall(AchievementUIHelper.localized_title, link_definition)
	local resolved_family_index = mod.tooltip_rows.resolve_family_rank(link_definition)
	local text = ok_title and title or link_definition.id

	if ok_title then
		text = append_rank_suffix(text, resolved_family_index)
	end

	return {
		widget_type = mod.tooltip_blueprint.LINK_ROW_WIDGET_TYPE,
		text = text,

sort_name = text:gsub(RANK_SUFFIX_PATTERN, ""),
		texture = link_definition.icon,
		completed = link.completed,
		family_index = resolved_family_index,
		achievement_id = link.id,

description = "",
	}
end

local SORT_RANK_ASCENDING = true

local function compare_link_rows(row_a, row_b)
	if row_a.sort_name ~= row_b.sort_name then
		return row_a.sort_name < row_b.sort_name
	end

	local rank_a = row_a.family_index or 0
	local rank_b = row_b.family_index or 0

	if SORT_RANK_ASCENDING then
		return rank_a < rank_b
	end

	return rank_a > rank_b
end

local function add_link_rows(layout, blueprint_names, grid_size, header_loc_id, links, definitions)
	if #links == 0 then
		return
	end

	local rows = {}

	for i = 1, #links do
		local link = links[i]
		local link_definition = definitions[link.id]

		if link_definition then
			rows[#rows + 1] = link_row_entry(link_definition, link)
		end
	end

	if #rows == 0 then
		return
	end

	table.sort(rows, compare_link_rows)

	add_spacing(layout, blueprint_names, grid_size, LARGE_SPACING)
	add_section_header_text(layout, blueprint_names, grid_size, mod:localize(header_loc_id))

	for i = 1, #rows do
		add_spacing(layout, blueprint_names, grid_size, TINY_SPACING)
		layout[#layout + 1] = rows[i]
	end
end

mod.tooltip_rows.append_rows = function (view, achievement_id, layout)
	local penance_advisor = view._penance_advisor
	local runtime = penance_advisor and penance_advisor.runtime
	local definition = runtime and runtime.definitions and runtime.definitions[achievement_id]

	if not definition then
		return
	end

	local player = view:_player()
	local links = mod.dependency_graph.links_for(definition, runtime.reverse_meta_by_child_id, player)
	local blueprint_names = PenanceOverviewViewSettings.blueprints_by_page.tooltip
	local grid_size = view:_get_scenegraph_size("tooltip_grid")

	merge_icon_and_reward_rows(layout, blueprint_names)
	remove_native_sub_penance_rows(layout, blueprint_names)
	neutralize_stretch_spacers(layout, blueprint_names)
	remove_leading_top_spacer(layout, blueprint_names)
	insert_header_padding(layout, blueprint_names, grid_size)

local body_index = tighten_native_body_row(layout, blueprint_names)

	if mod:get("enable_debug_mode") then
		local rationale_text = (runtime.rationale_by_id and runtime.rationale_by_id[achievement_id]) or mod:localize("penance_advisor_rationale_completed")
		local score = runtime.priority_score_by_id and runtime.priority_score_by_id[achievement_id]

		if score then
			rationale_text = mod:localize("penance_advisor_rationale_debug_suffix", rationale_text, score)
		end

		insert_rationale_row(layout, blueprint_names, grid_size, body_index, rationale_text)
	end

	add_link_rows(layout, blueprint_names, grid_size, "penance_advisor_requires_header", links.direct_prereqs, runtime.definitions)

	if mod:get("show_tooltip_also_requires") then
		add_link_rows(layout, blueprint_names, grid_size, "penance_advisor_transient_prereqs_header", links.transient_prereqs, runtime.definitions)
	end

	if mod:get("show_tooltip_leads_to") then
		add_link_rows(layout, blueprint_names, grid_size, "penance_advisor_leads_to_header", links.reverse_dependents, runtime.definitions)
	end

add_spacing(layout, blueprint_names, grid_size, BOTTOM_CLEARANCE)
end
