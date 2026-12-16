local mod = get_mod("PenanceAdvisor")

local AchievementUIHelper = require("scripts/managers/achievements/utility/achievement_ui_helper")
local AchievementFlags = require("scripts/settings/achievements/achievement_flags")
local StatDefinitions = require("scripts/managers/stats/stat_definitions")
local Text = require("scripts/utilities/ui/text")
local UIResolution = require("scripts/managers/ui/ui_resolution")
local InputDevice = require("scripts/managers/input/input_device")
local Items = require("scripts/utilities/items")

mod.mission_overlay_panel = mod.mission_overlay_panel or {}

local ViewElementGrid = nil

local function get_view_element_grid_class()
	ViewElementGrid = ViewElementGrid or require("scripts/ui/view_elements/view_element_grid/view_element_grid")

	return ViewElementGrid
end

local ELEMENT_NAME = "penance_advisor_overlay_grid"

local cached_grid_blueprints = nil

local function checkbox_items_text(definition, current_context)
	if not definition.flags or not definition.flags[AchievementFlags.use_checkboxes] then
		return nil
	end

	local stats = definition.stats

	if not stats then
		return nil
	end

	local stat_names = definition.stats_sorting

	if not stat_names then
		stat_names = table.keys(stats)

		table.sort(stat_names)
	end

	local items = {}

	for i = 1, #stat_names do
		local stat_name = stat_names[i]
		local stat_definition = StatDefinitions[stat_name]
		local loc_key = (stat_definition and stat_definition.stat_name) or "unknown"
		local ok, text = pcall(Localize, loc_key)
		local item_text = (ok and text) or loc_key

		if current_context then
			if mod.applicability.checkbox_stat_done(definition, current_context.player, stat_name) == true then
				item_text = Text.apply_color_to_text(item_text, Color.ui_achievement_icon_completed(255, true))
			elseif mod.applicability.checkbox_stat_matches_current(definition, stat_name, current_context.map_key, current_context.mode, current_context.equipped_weapon_patterns) then
				item_text = Text.apply_color_to_text(item_text, Color.terminal_text_header(255, true))
			end
		end

		items[#items + 1] = item_text
	end

	if #items == 0 then
		return nil
	end

	return table.concat(items, ", ")
end

local function resolve_description_text(definition, current_context)
	local ok, description = pcall(AchievementUIHelper.localized_description, definition)

	description = (ok and description) or ""

	local checkbox_items = checkbox_items_text(definition, current_context)

	if checkbox_items then
		description = (description ~= "" and (description .. " " .. checkbox_items)) or checkbox_items
	end

	return description
end

local function resolve_progress_text(progress_value, progress_target)
	if not progress_value or not progress_target then
		return ""
	end

	return string.format("%d/%d", progress_value, progress_target)
end

local function resolve_tracked(id)
	local ok, tracked = pcall(AchievementUIHelper.is_favorite_achievement, id)

	return ok and tracked or false
end

local NON_COSMETIC_REWARD_GROUPS = {
	weapons = true,
	other = true,
}

local function resolve_reward_icon_texture(definition)
	local reward_group, _, has_reward = mod.ranking.reward_profile(definition)

	if not has_reward or not reward_group or NON_COSMETIC_REWARD_GROUPS[reward_group] then
		return nil
	end

	local ok_item, reward_item = pcall(AchievementUIHelper.get_reward_item, definition)

	if not ok_item or not reward_item then
		return nil
	end

	local ok_texture, texture = pcall(Items.type_texture, reward_item)

	return ok_texture and texture or nil
end

local function build_row_entry(runtime, id, row_width, completed, current_context)
	local definition = runtime.definitions[id]

	return {
		widget_type = mod.mission_overlay_blueprint.WIDGET_TYPE,

size_policy = "flexible",
		text = mod.mission_board_panel.resolve_title(definition),
		texture = definition.icon,
		completed = completed,
		tracked = resolve_tracked(id),
		reward_icon_texture = resolve_reward_icon_texture(definition),
		description_text = resolve_description_text(definition, current_context),

description = "",

progress_text = (definition.flags and definition.flags[AchievementFlags.hide_progress]) and "" or resolve_progress_text(runtime.progress_value_by_id[id], runtime.progress_target_by_id[id]),
		size = {
			row_width,
			72,
		},
	}
end

mod.mission_overlay_panel.build_row_entry_with_hint = function (runtime, id, row_width, completed, current_context)
	local entry = build_row_entry(runtime, id, row_width, completed, current_context)
	local tip = mod.hints.tip_for(id)

	if tip then
		entry.description_text = (entry.description_text ~= "" and (entry.description_text .. " " .. tip)) or tip
	end

	return entry
end

local function add_group_header(layout, row_width, text)
	layout[#layout + 1] = {
		widget_type = mod.mission_overlay_blueprint.GROUP_HEADER_WIDGET_TYPE,
		size_policy = "strict",
		text = text,
		size = {
			row_width,
			mod.mission_overlay_blueprint.GROUP_HEADER_HEIGHT,
		},
	}
end

local function add_padding(layout, row_width, height)
	layout[#layout + 1] = {
		widget_type = mod.mission_overlay_blueprint.PADDING_WIDGET_TYPE,
		size_policy = "strict",
		size = {
			row_width,
			height or mod.mission_overlay_blueprint.PADDING_ROW_HEIGHT,
		},
	}
end

local GROUP_ORDER = {
	"mission",
	"class",
	"weapon",
	"other",
}

local function resolve_class_display_name(archetype_name)
	if not archetype_name then
		return nil
	end

	local ok, text = pcall(Localize, "loc_class_" .. archetype_name .. "_name")

	return ok and text or nil
end

local function group_header_text(group, class_display_name, count)
	local label

	if group == "mission" then
		label = mod:localize("penance_advisor_overlay_group_mission")
	elseif group == "class" then
		label = mod:localize("penance_advisor_overlay_group_class", class_display_name or mod:localize("penance_advisor_overlay_group_class_fallback"))
	elseif group == "weapon" then
		label = mod:localize("penance_advisor_overlay_group_weapon")
	else
		label = mod:localize("penance_advisor_overlay_group_other")
	end

	if not count then
		return label
	end

	return mod:localize("penance_advisor_overlay_group_count_suffix", label, count)
end

local function safe_get_family(definition)
	local ok, family = pcall(AchievementUIHelper.get_family, definition)

	return ok and family or nil
end

local function keep_highest_completed_rank(runtime, ids)
	local rank_by_id = {}
	local family_key_by_id = {}

	for i = 1, #ids do
		local id = ids[i]
		local definition = runtime.definitions[id]
		local family = safe_get_family(definition)

		if family and #family > 1 then
			family_key_by_id[id] = family[1].id
			rank_by_id[id] = mod.tooltip_rows.resolve_family_rank(definition) or 0
		end
	end

	local best_rank_by_family = {}

	for id, family_key in pairs(family_key_by_id) do
		local rank = rank_by_id[id]

		if not best_rank_by_family[family_key] or rank > best_rank_by_family[family_key] then
			best_rank_by_family[family_key] = rank
		end
	end

	local kept = {}

	for i = 1, #ids do
		local id = ids[i]
		local family_key = family_key_by_id[id]

		if not family_key or rank_by_id[id] == best_rank_by_family[family_key] then
			kept[#kept + 1] = id
		end
	end

	return kept
end

mod.mission_overlay_panel.build_grouped_layout = function (view, runtime, candidates, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, talent_by_id, include_completed, excluded_groups)
	local row_width = mod.mission_overlay_blueprint.WIDTH
	local penance_advisor = view._penance_advisor

local player = view:_player()

local current_context = {
		player = player,
		map_key = mod.mission_context.selected_map_key(mod.mission_context.get_selected()),
		mode = penance_advisor and penance_advisor.mode,
		equipped_weapon_patterns = penance_advisor and penance_advisor.equipped_weapon_patterns,
	}
	local ids_by_group = {
		mission = {},
		class = {},
		weapon = {},
		other = {},
	}

local tracked_by_id = {}

	for i = 1, #candidates do
		local id = candidates[i]
		local group = group_by_id[id] or "other"

		ids_by_group[group][#ids_by_group[group] + 1] = id
		tracked_by_id[id] = resolve_tracked(id)
	end

	local completed_ids_by_group = {
		mission = {},
		class = {},
		weapon = {},
		other = {},
	}
	local completed_score_by_id = {}

	if include_completed then
		for id in pairs(runtime.definitions) do
			local group = group_by_id[id] or "other"

			if runtime.completed_by_id[id] and not (excluded_groups and excluded_groups[group]) and mission_by_id[id] and difficulty_by_id[id] and archetype_by_id[id] and weapon_by_id[id] and (not talent_by_id or talent_by_id[id]) then
				local list = completed_ids_by_group[group]

				list[#list + 1] = id
			end
		end

		for group, ids in pairs(completed_ids_by_group) do
			local kept = keep_highest_completed_rank(runtime, ids)

			completed_ids_by_group[group] = kept

			for i = 1, #kept do
				local id = kept[i]
				local score = player and mod.ranking.priority_score(runtime.definitions[id], player) or 0

				completed_score_by_id[id] = score
				tracked_by_id[id] = resolve_tracked(id)
			end
		end
	end

	local class_display_name = penance_advisor and resolve_class_display_name(penance_advisor.archetype_name)

local total_shown = 0

	for i = 1, #GROUP_ORDER do
		local group = GROUP_ORDER[i]

		if not (excluded_groups and excluded_groups[group]) then
			total_shown = total_shown + #ids_by_group[group] + #completed_ids_by_group[group]
		end
	end

	local layout = {}

	for i = 1, #GROUP_ORDER do
		local group = GROUP_ORDER[i]
		local group_excluded = excluded_groups and excluded_groups[group]
		local uncompleted_ids = not group_excluded and ids_by_group[group] or {}
		local completed_ids = not group_excluded and completed_ids_by_group[group] or {}
		local group_count = #uncompleted_ids + #completed_ids

		if group_count > 0 then

table.sort(uncompleted_ids, function (a, b)
				local tracked_a = tracked_by_id[a]
				local tracked_b = tracked_by_id[b]

				if tracked_a ~= tracked_b then
					return tracked_a
				end

				return (runtime.priority_score_by_id[a] or 0) > (runtime.priority_score_by_id[b] or 0)
			end)

			table.sort(completed_ids, function (a, b)
				local tracked_a = tracked_by_id[a]
				local tracked_b = tracked_by_id[b]

				if tracked_a ~= tracked_b then
					return tracked_a
				end

				return (completed_score_by_id[a] or 0) > (completed_score_by_id[b] or 0)
			end)

local top_padding_height = #layout == 0 and mod.mission_overlay_blueprint.TOP_PADDING_HEIGHT or nil

			add_padding(layout, row_width, top_padding_height)
			add_group_header(layout, row_width, group_header_text(group, class_display_name, group_count))

			for j = 1, #uncompleted_ids do
				add_padding(layout, row_width)
				layout[#layout + 1] = build_row_entry(runtime, uncompleted_ids[j], row_width, false, current_context)
			end

			for j = 1, #completed_ids do
				add_padding(layout, row_width)
				layout[#layout + 1] = build_row_entry(runtime, completed_ids[j], row_width, true, current_context)
			end
		end
	end

	return layout, total_shown
end

local function effective_mission_state(selection)
	if not mod.mission_board_panel.is_pseudo_mission_selected(selection.mission_id) then
		return selection
	end

	return {
		mission_id = nil,
		mission_data = nil,
		difficulty_settings = selection.difficulty_settings,
		difficulty_name = selection.difficulty_name,
		difficulty_ordinal = selection.difficulty_ordinal,
		ignore_filter = selection.ignore_filter,
		havoc_rank = selection.havoc_rank,
		is_private = selection.is_private,
	}
end

mod.mission_overlay_panel.compute_candidates = function (view)
	local penance_advisor = view._penance_advisor
	local runtime = penance_advisor and penance_advisor.runtime

	if not runtime then
		return nil, nil
	end

	local selection = mod.mission_context.get_selected()

local mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id = mod.applicability.compute_for_mission(runtime, effective_mission_state(selection), penance_advisor.archetype_name, penance_advisor.equipped_weapon_patterns, penance_advisor.mode, nil, nil, view:_player())
	local candidates = mod.mission_board_panel.build_candidates(runtime, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id)

	return candidates, runtime, group_by_id
end

mod.mission_overlay_panel.mission_specific_count = function (candidates, group_by_id)
	if not candidates or not group_by_id then
		return 0
	end

	local count = 0

	for i = 1, #candidates do
		if group_by_id[candidates[i]] == "mission" then
			count = count + 1
		end
	end

	return count
end

mod.mission_overlay_panel.present_grid_layout_preserving_scroll = function (grid, layout, content_blueprints, left_click_callback, right_click_callback, display_name, optional_grow_direction, optional_left_double_click_callback, on_present_extra)
	local previous_progress = grid:scrollbar_progress() or 0

	grid:present_grid_layout(layout, content_blueprints, left_click_callback, right_click_callback, display_name, optional_grow_direction, function ()
		grid:set_scrollbar_progress(previous_progress, true)

		if on_present_extra then
			on_present_extra()
		end
	end, optional_left_double_click_callback)
end

mod.mission_overlay_panel.apply_dynamic_title = function (grid, total_shown)
	local title_widget = grid._widgets_by_name and grid._widgets_by_name.title_text

	if not title_widget then
		return
	end

	title_widget.content.text = total_shown > 0 and mod:localize("penance_advisor_overlay_title_with_count", total_shown) or mod:localize("penance_advisor_overlay_title")
end

mod.mission_overlay_panel.mission_board_excluded_groups = function ()
	return {
		class = not mod:get("mission_board_show_group_class"),
		weapon = not mod:get("mission_board_show_group_weapons"),
		other = not mod:get("mission_board_show_group_other"),
	}
end

local function populate(view, runtime, candidates, preserve_scroll)
	local grid = view:_element(ELEMENT_NAME)

	if not grid or not cached_grid_blueprints then
		return
	end

	local penance_advisor = view._penance_advisor
	local selection = mod.mission_context.get_selected()

local mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id = mod.applicability.compute_for_mission(runtime, effective_mission_state(selection), penance_advisor and penance_advisor.archetype_name, penance_advisor and penance_advisor.equipped_weapon_patterns, penance_advisor and penance_advisor.mode, nil, nil, view:_player())
	local layout, total_shown = mod.mission_overlay_panel.build_grouped_layout(view, runtime, candidates, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, nil, mod:get("show_completed_matching_penances"), mod.mission_overlay_panel.mission_board_excluded_groups())

	local function apply_title()
		mod.mission_overlay_panel.apply_dynamic_title(grid, total_shown)
	end

if preserve_scroll then
		mod.mission_overlay_panel.present_grid_layout_preserving_scroll(grid, layout, cached_grid_blueprints, nil, nil, "penance_advisor_overlay_title", nil, nil, apply_title)
	else
		grid:present_grid_layout(layout, cached_grid_blueprints, nil, nil, "penance_advisor_overlay_title", nil, apply_title)
	end
end

mod.mission_overlay_panel.setup = function (view, height_setting_id)
	cached_grid_blueprints = mod.mission_overlay_blueprint.build_grid_blueprints()

	local scenegraph_id = mod.mission_overlay_blueprint.SCENEGRAPH_ID
	local grid_size = {
		mod.mission_overlay_blueprint.WIDTH,
		mod.mission_overlay_blueprint.resolve_height_px(height_setting_id),
	}
	local grid_settings = {
		enable_gamepad_scrolling = true,
		hide_background = false,
		hide_dividers = false,

ignore_divider_height = false,
		scrollbar_horizontal_offset = -8,
		scrollbar_width = 7,

title_height = 72,
		use_terminal_background = true,
		widget_icon_load_margin = 0,

grid_spacing = {
			0,
			0,
		},
		grid_size = grid_size,
		mask_size = grid_size,
	}

	local grid = view:_add_element(get_view_element_grid_class(), ELEMENT_NAME, 200, grid_settings, scenegraph_id)

	view:_update_element_position(scenegraph_id, grid)

grid:set_empty_message(mod:localize("penance_advisor_overlay_empty"))
	grid:set_visibility(false)
end

mod.mission_overlay_panel.teardown = function (view)
	view:_remove_element(ELEMENT_NAME)

	cached_grid_blueprints = nil
end

mod.mission_overlay_panel.is_open = function (view)
	local grid = view:_element(ELEMENT_NAME)

	return grid ~= nil and grid:visible()
end

mod.mission_overlay_panel.is_hovered = function (view)
	if InputDevice.gamepad_active then
		return false
	end

	local grid = view:_element(ELEMENT_NAME)

	if not grid or not grid:visible() then
		return false
	end

	local scenegraph = grid._ui_scenegraph and grid._ui_scenegraph.grid_background

	if not scenegraph then
		return false
	end

	local input_service = Managers.input:get_input_service("View")
	local cursor = input_service:get("cursor")
	local cursor_position = UIResolution.inverse_scale_vector(cursor, RESOLUTION_LOOKUP.inverse_scale)

	return math.point_is_inside_2d_box(cursor_position, scenegraph.world_position, scenegraph.size)
end

mod.mission_overlay_panel.refresh_if_visible = function (view, runtime, candidates)
	local grid = view:_element(ELEMENT_NAME)

	if grid and grid:visible() then
		populate(view, runtime, candidates, true)
	end
end

mod.mission_overlay_panel.install = function (self)
	local class_table = getmetatable(self)

	if class_table then
		class_table._penance_advisor_toggle_overlay = mod.mission_overlay_panel.toggle
	end
end

local function set_hotkey_label(view, is_open, penance_advisor)
	if penance_advisor and penance_advisor.mode == "horde" then
		mod.horde_panel.set_hotkey_label(is_open)
	elseif penance_advisor and penance_advisor.mode == "havoc" then
		mod.havoc_panel.set_hotkey_label(is_open)
	else
		mod.mission_overlay_legend.set_hotkey_label(view, is_open, penance_advisor and penance_advisor.hotkey_legend_id)
	end
end

mod.mission_overlay_panel.close = function (self)
	if not mod.mission_overlay_panel.is_open(self) then
		return
	end

	local grid = self:_element(ELEMENT_NAME)

	grid:set_visibility(false)

	set_hotkey_label(self, false, self._penance_advisor)
end

mod.mission_overlay_panel.toggle = function (self)
	local grid = self:_element(ELEMENT_NAME)

	if not grid then
		return
	end

	if grid:visible() then
		mod.mission_overlay_panel.close(self)

		return
	end

	grid:set_visibility(true)

	set_hotkey_label(self, true, self._penance_advisor)

	local candidates, runtime = mod.mission_overlay_panel.compute_candidates(self)

	if not runtime then
		return
	end

	populate(self, runtime, candidates)
end
