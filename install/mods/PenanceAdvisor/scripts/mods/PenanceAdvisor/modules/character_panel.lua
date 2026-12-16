local mod = get_mod("PenanceAdvisor")

mod.character_panel = mod.character_panel or {}

local ViewElementGrid = nil

local function get_view_element_grid_class()
	ViewElementGrid = ViewElementGrid or require("scripts/ui/view_elements/view_element_grid/view_element_grid")

	return ViewElementGrid
end

local LOADOUT_PANEL_INDEX = 1

local ELEMENT_NAME = "penance_advisor_overlay_grid"

mod.character_panel.excluded_groups = function ()
	return {
		mission = true,
		weapon = not mod:get("character_show_group_weapons"),
		other = not mod:get("character_show_group_other"),
	}
end

local cached_grid_blueprints = nil

local function compute_candidates(view)
	local penance_advisor = view._penance_advisor
	local runtime = penance_advisor and penance_advisor.runtime

	if not runtime then
		return nil, nil, nil, nil, nil, nil, nil
	end

	local mission_by_id, difficulty_by_id, archetype_by_id, _equipped_weapon_by_id, group_by_id = mod.applicability.compute_for_mission(runtime, nil, penance_advisor.archetype_name, nil, "character")
	local weapon_by_id = mod.applicability.compute_class_usable_weapons(runtime, penance_advisor.archetype_name)
	local candidates = mod.mission_board_panel.build_candidates(runtime, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id)

local filtered = {}

	for i = 1, #candidates do
		local id = candidates[i]

		if group_by_id[id] ~= "mission" then
			filtered[#filtered + 1] = id
		end
	end

	return filtered, runtime, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id
end

local function populate(view, runtime, candidates, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id)
	local grid = view:_element(ELEMENT_NAME)

	if not grid or not cached_grid_blueprints then
		return
	end

local layout, total_shown = mod.mission_overlay_panel.build_grouped_layout(view, runtime, candidates, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, nil, mod:get("character_show_completed_matching_penances"), mod.character_panel.excluded_groups())

grid:present_grid_layout(layout, cached_grid_blueprints, nil, nil, "penance_advisor_overlay_title", nil, function ()
		mod.mission_overlay_panel.apply_dynamic_title(grid, total_shown)
	end)
end

mod.character_panel.is_open = function (view)
	local grid = view:_element(ELEMENT_NAME)

	return grid ~= nil and grid:visible()
end

mod.character_panel.setup = function (view)
	cached_grid_blueprints = mod.mission_overlay_blueprint.build_grid_blueprints()

	local scenegraph_id = mod.mission_overlay_blueprint.SCENEGRAPH_ID
	local grid_size = {
		mod.mission_overlay_blueprint.WIDTH,
		mod.mission_overlay_blueprint.resolve_height_px("character_panel_height_percent"),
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
	grid:set_empty_message(mod:localize("penance_advisor_character_overlay_empty"))
	grid:set_visibility(false)
end

mod.character_panel.teardown = function (view)
	view:_remove_element(ELEMENT_NAME)

	cached_grid_blueprints = nil
end

mod.character_panel.install = function (self)
	local class_table = getmetatable(self)

	if class_table then
		class_table._penance_advisor_toggle_overlay = mod.character_panel.toggle
	end
end

mod:hook_safe(CLASS.InventoryBackgroundView, "_setup_input_legend", function (self)
	local input_legend_element = self._input_legend_element

	if not input_legend_element then
		mod:error("(character_panel) input_legend element not found -- character screen penance hotkey hint disabled")

		return
	end

local visibility_function = function (parent, id)

local top_panel = parent._top_panel

		if not parent._is_own_player or not top_panel or top_panel:selected_index() ~= 1 then
			return false
		end

		local penance_advisor = parent._penance_advisor
		local has_matches = penance_advisor ~= nil and (penance_advisor.match_count or 0) > 0

		return has_matches or mod.character_panel.is_open(parent)
	end

	self._penance_advisor_loadout_legend_id = input_legend_element:add_entry("penance_advisor_mission_hotkey_label_show", mod.mission_overlay_legend.current_input_action(), visibility_function, callback(self, "_penance_advisor_toggle_overlay"), "right_alignment")
end)

mod.character_panel.close = function (self)
	if not mod.character_panel.is_open(self) then
		return
	end

	local grid = self:_element(ELEMENT_NAME)

	grid:set_visibility(false)

mod.mission_overlay_legend.set_hotkey_label(self, false, self._penance_advisor_loadout_legend_id)
end

mod.character_panel.toggle = function (self)
	if not self._is_own_player then
		return
	end

	local grid = self:_element(ELEMENT_NAME)

	if not grid then
		return
	end

	if grid:visible() then
		mod.character_panel.close(self)

		return
	end

	grid:set_visibility(true)
	mod.mission_overlay_legend.set_hotkey_label(self, true, self._penance_advisor_loadout_legend_id)

	local candidates, runtime, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id = compute_candidates(self)

	if not runtime then
		return
	end

	populate(self, runtime, candidates, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id)
end

mod:hook_safe(CLASS.InventoryBackgroundView, "init", function (self)
	self._penance_advisor = self._penance_advisor or {
		runtime = nil,
		mode = "character",
		archetype_name = nil,
		equipped_weapon_patterns = nil,
		match_count = 0,
	}

	mod.character_panel.install(self)
end)

mod:hook_safe(CLASS.InventoryBackgroundView, "on_enter", function (self)
	local penance_advisor = self._penance_advisor

	if not penance_advisor then
		return
	end

if not self._is_own_player then
		penance_advisor.runtime = nil

		return
	end

	penance_advisor.runtime = mod.cache_builder.rebuild(self:_player())
	penance_advisor.match_count = 0

penance_advisor.archetype_name = nil
	penance_advisor.equipped_weapon_patterns = nil
    penance_advisor.active_talents = nil

	mod.player_context.resolve(self, penance_advisor)
	mod.character_panel.setup(self)

local candidates = compute_candidates(self)

	penance_advisor.match_count = candidates and #candidates or 0
end)

mod:hook_safe(CLASS.InventoryBackgroundView, "update", function (self)
	local penance_advisor = self._penance_advisor

	if not penance_advisor or not penance_advisor.runtime then
		return
	end

mod.mission_overlay_legend.sync_hotkey_input_action(self:_element("input_legend"), self._penance_advisor_loadout_legend_id)

local top_panel = self._top_panel

	if top_panel and top_panel:selected_index() ~= LOADOUT_PANEL_INDEX then
		mod.character_panel.close(self)
	end

	local runtime_changed66=mod.cache_builder.refresh_state66(self:_player(),penance_advisor)
	local was_context_resolved = penance_advisor.archetype_name ~= nil and penance_advisor.equipped_weapon_patterns ~= nil

	mod.player_context.resolve(self, penance_advisor)

	local context_just_resolved = not was_context_resolved and penance_advisor.archetype_name ~= nil and penance_advisor.equipped_weapon_patterns ~= nil

	if not context_just_resolved and not runtime_changed66 then
		return
	end

	local candidates, runtime, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id = compute_candidates(self)

	penance_advisor.match_count = candidates and #candidates or 0

	if mod.character_panel.is_open(self) then
		populate(self, runtime, candidates, group_by_id, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id)
	end
end)

mod:hook_safe(CLASS.InventoryBackgroundView, "on_exit", function (self)
	mod.character_panel.teardown(self)

	self._penance_advisor = nil
end)
