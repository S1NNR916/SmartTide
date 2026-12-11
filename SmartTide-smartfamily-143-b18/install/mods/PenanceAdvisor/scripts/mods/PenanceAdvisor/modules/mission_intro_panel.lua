local mod = get_mod("PenanceAdvisor")

mod.mission_intro_panel = mod.mission_intro_panel or {}

local ViewElementGrid = nil

local function get_view_element_grid_class()
	ViewElementGrid = ViewElementGrid or require("scripts/ui/view_elements/view_element_grid/view_element_grid")

	return ViewElementGrid
end

local ELEMENT_NAME = "penance_advisor_mission_intro_grid"

local ACHIEVEMENT_ICON_PACKAGE = "packages/ui/views/penance_overview_view/penance_overview_view"

local ALL_GROUPS = {
	"mission",
	"class",
	"weapon",
	"other",
}
local GROUP_SETTING_ID_BY_GROUP = {
	mission = "show_group_mission",
	class = "show_group_class",
	weapon = "show_group_weapons",
	other = "show_group_other",
}
local DEFAULT_GROUP_ENABLED_BY_GROUP = {
	mission = true,
	class = true,
	weapon = false,
	other = true,
}
local DEFAULT_MAX_PER_GROUP = 3

local cached_grid_blueprints = nil

local function favorite_ids()
	local save_manager = Managers.save
	local ok, account_data = pcall(function ()
		return save_manager and save_manager:account_data()
	end)

	return (ok and account_data and account_data.favorite_achievements) or {}
end

local function resolve_class_display_name(archetype_name)
	if not archetype_name then
		return nil
	end

	local ok, text = pcall(Localize, "loc_class_" .. archetype_name .. "_name")

	return ok and text or nil
end

local function group_header_text(group, class_display_name)
	if group == "mission" then
		return mod:localize("penance_advisor_overlay_group_mission")
	elseif group == "class" then
		return mod:localize("penance_advisor_overlay_group_class", class_display_name or mod:localize("penance_advisor_overlay_group_class_fallback"))
	elseif group == "weapon" then
		return mod:localize("penance_advisor_overlay_group_weapon")
	end

	return mod:localize("penance_advisor_overlay_group_other")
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

mod.mission_intro_panel.build_layout = function (runtime, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id, archetype_name, talent_by_id, max_per_group_override, current_context)
	local row_width = mod.mission_intro_blueprint.WIDTH
	local ids_by_group = {
		mission = {},
		class = {},
		weapon = {},
		other = {},
	}

	for id in pairs(runtime.definitions) do
		local group_ids = ids_by_group[group_by_id[id] or "other"]

		if group_ids and not runtime.completed_by_id[id] and not runtime.is_blocked_by_id[id] and runtime.priority_score_by_id[id] and mission_by_id[id] and difficulty_by_id[id] and archetype_by_id[id] and weapon_by_id[id] and (not talent_by_id or talent_by_id[id]) then
			group_ids[#group_ids + 1] = id
		end
	end

	local tracked_by_id = {}
	local favorites = favorite_ids()

	for i = 1, #favorites do
		tracked_by_id[favorites[i]] = true
	end

	local class_display_name = resolve_class_display_name(archetype_name)
	local layout = {}
	local any_match = false
	local max_per_group = max_per_group_override or mod:get("mission_intro_max_penances_per_group") or DEFAULT_MAX_PER_GROUP

	for i = 1, #ALL_GROUPS do
		local group = ALL_GROUPS[i]
		local setting_id = GROUP_SETTING_ID_BY_GROUP[group]
		local group_enabled = mod:get(setting_id)

		if group_enabled == nil then
			group_enabled = DEFAULT_GROUP_ENABLED_BY_GROUP[group]
		end

		local ids = group_enabled and ids_by_group[group] or nil

		if ids and #ids > 0 then
			table.sort(ids, function (a, b)
				local tracked_a = tracked_by_id[a] or false
				local tracked_b = tracked_by_id[b] or false

				if tracked_a ~= tracked_b then
					return tracked_a
				end

				return (runtime.priority_score_by_id[a] or 0) > (runtime.priority_score_by_id[b] or 0)
			end)

			any_match = true

			local top_padding_height = #layout == 0 and mod.mission_overlay_blueprint.TOP_PADDING_HEIGHT or nil

			add_padding(layout, row_width, top_padding_height)
			add_group_header(layout, row_width, group_header_text(group, class_display_name))

			local limit = (max_per_group > 0) and math.min(#ids, max_per_group) or #ids

			for j = 1, limit do
				add_padding(layout, row_width)
				layout[#layout + 1] = mod.mission_overlay_panel.build_row_entry_with_hint(runtime, ids[j], row_width, false, current_context)
			end
		end
	end

	return layout, any_match
end

local REFERENCE_WIDTH = 1920
local REFERENCE_HEIGHT = 1080

local DEFAULT_OVERLAY_POSITION = "top_center"

local function compute_height_px(blueprint, internal_reference_height)
	local percent = mod:get("mission_intro_panel_height_percent") or blueprint.DEFAULT_HEIGHT_PERCENT

	percent = math.clamp(percent, blueprint.MIN_HEIGHT_PERCENT, blueprint.MAX_HEIGHT_PERCENT)

	return (percent / 100) * internal_reference_height
end

local function compute_pivot(blueprint, internal_reference_width, internal_reference_height, position, height_px)
	local left = blueprint.SIDE_MARGIN
	local right = internal_reference_width - blueprint.WIDTH - blueprint.SIDE_MARGIN
	local h_center = (internal_reference_width - blueprint.WIDTH) / 2
	local top = blueprint.TOP_MARGIN
	local v_center = (internal_reference_height - height_px) / 2

	if position == "top_left" then
		return left, top
	elseif position == "top_right" then
		return right, top
	elseif position == "left_center" then
		return left, v_center
	elseif position == "right_center" then
		return right, v_center
	elseif position == "center" then
		return h_center, v_center
	end

return h_center, top
end

local function sync_grid_transform(penance_advisor, grid)
	local blueprint = mod.mission_intro_blueprint
	local render_scale = (RESOLUTION_LOOKUP.scale or 1) * blueprint.SCALE_BOOST

	if penance_advisor.applied_render_scale ~= render_scale then
		penance_advisor.applied_render_scale = render_scale

grid:set_render_scale(render_scale)
		grid:on_resolution_modified(render_scale)
	end

	local internal_reference_width = REFERENCE_WIDTH / blueprint.SCALE_BOOST
	local internal_reference_height = REFERENCE_HEIGHT / blueprint.SCALE_BOOST

local height_px = penance_advisor.height_px or compute_height_px(blueprint, internal_reference_height)
	local position = mod:get("mission_intro_overlay_position") or DEFAULT_OVERLAY_POSITION
	local x, y = compute_pivot(blueprint, internal_reference_width, internal_reference_height, position, height_px)

	if penance_advisor.pivot_x ~= x or penance_advisor.pivot_y ~= y then
		penance_advisor.pivot_x = x
		penance_advisor.pivot_y = y

		grid:set_pivot_offset(x, y)
	end
end

local function setup(view)
	cached_grid_blueprints = mod.mission_overlay_blueprint.build_grid_blueprints()

	local blueprint = mod.mission_intro_blueprint

local internal_reference_height = REFERENCE_HEIGHT / blueprint.SCALE_BOOST
	local height_px = compute_height_px(blueprint, internal_reference_height)

	view._penance_advisor.height_px = height_px

	local grid_size = {
		blueprint.WIDTH,
		height_px,
	}
	local grid_settings = {
		reference_name = ELEMENT_NAME,
		enable_gamepad_scrolling = false,
		hide_background = false,
		hide_dividers = false,
		ignore_divider_height = false,
		scrollbar_horizontal_offset = -8,
		scrollbar_width = 7,
		title_height = blueprint.TITLE_HEIGHT,
		use_terminal_background = true,
		widget_icon_load_margin = 0,
		grid_spacing = {
			0,
			0,
		},
		grid_size = grid_size,
		mask_size = grid_size,
	}

	local draw_layer = 200
	local initial_scale = (RESOLUTION_LOOKUP.scale or 1) * blueprint.SCALE_BOOST
	local grid = get_view_element_grid_class():new(view, draw_layer, initial_scale, grid_settings)

	grid:set_visibility(false)

	view._penance_advisor.grid = grid

sync_grid_transform(view._penance_advisor, grid)
end

local function populate(view, runtime, mode)
	local penance_advisor = view._penance_advisor
	local grid = penance_advisor and penance_advisor.grid

	if not grid or not cached_grid_blueprints then
		return
	end

	local selection = mod.mission_context.get_selected()
	local player = view:_player()

local mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id, talent_by_id = mod.applicability.compute_for_mission(runtime, selection, penance_advisor.archetype_name, penance_advisor.equipped_weapon_patterns, mode, penance_advisor.active_talents, true, player)

local current_context = {
		player = player,
		map_key = mod.mission_context.selected_map_key(selection),
		mode = mode,
		equipped_weapon_patterns = penance_advisor.equipped_weapon_patterns,
	}
	local layout, any_match = mod.mission_intro_panel.build_layout(runtime, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id, penance_advisor.archetype_name, talent_by_id, nil, current_context)

	grid:present_grid_layout(layout, cached_grid_blueprints, nil, nil, "penance_advisor_overlay_title")
	grid:set_visibility(any_match)
end

mod:hook_safe(CLASS.MissionIntroView, "init", function (self)
	self._penance_advisor = self._penance_advisor or {
		runtime = nil,
		archetype_name = nil,
		equipped_weapon_patterns = nil,
		active_talents = nil,
		grid = nil,

applied_render_scale = nil,
		pivot_x = nil,
		pivot_y = nil,

height_px = nil,

package_load_id = nil,
		pending_mode = nil,
	}
end)

mod:hook_safe(CLASS.MissionIntroView, "on_enter", function (self)
	local penance_advisor = self._penance_advisor

	if not penance_advisor then
		return
	end

	if not mod:get("enable_mission_intro_overlay") then
		return
	end

	penance_advisor.runtime = mod.cache_builder.rebuild(self:_player())

mod.mission_context.refresh_mission_intro(self)

	setup(self)

	local ok, mech_data = pcall(function ()
		return Managers.mechanism:mechanism_data()
	end)

local mode = mod.hud_tactical_overlay_panel.resolve_mode(ok and mech_data or nil)

penance_advisor.package_load_id = Managers.package:load(ACHIEVEMENT_ICON_PACKAGE, mod.name, nil, true)
	penance_advisor.pending_mode = mode
end)

mod:hook_safe(CLASS.MissionIntroView, "update", function (self, dt, t, input_service)
	local penance_advisor = self._penance_advisor
	local grid = penance_advisor and penance_advisor.grid

	if grid then
		sync_grid_transform(penance_advisor, grid)
		grid:update(dt, t, input_service)
	end

    if penance_advisor and penance_advisor.runtime then
        local changed=mod.cache_builder.refresh_state66(self:_player(),penance_advisor)
        if penance_advisor.pending_mode and Managers.package:has_loaded(ACHIEVEMENT_ICON_PACKAGE) then
            penance_advisor.mode66=penance_advisor.pending_mode
            penance_advisor.pending_mode=nil
            mod.player_context.resolve(self,penance_advisor)
            populate(self,penance_advisor.runtime,penance_advisor.mode66)
        elseif changed and penance_advisor.mode66 then
            populate(self,penance_advisor.runtime,penance_advisor.mode66)
        end
    end
end)

mod:hook_safe(CLASS.MissionIntroView, "draw", function (self, dt, t, input_service, layer)
	local penance_advisor = self._penance_advisor
	local grid = penance_advisor and penance_advisor.grid

	if not grid then
		return
	end

	local render_scale = penance_advisor.applied_render_scale
	local render_settings = self._render_settings

	render_settings.scale = render_scale
	render_settings.inverse_scale = render_scale and 1 / render_scale

	grid:draw(dt, t, self._ui_renderer, render_settings, input_service)
end)

mod:hook_safe(CLASS.MissionIntroView, "on_exit", function (self)
	mod.mission_context.clear()

	local penance_advisor = self._penance_advisor

	if penance_advisor and penance_advisor.grid then
		penance_advisor.grid:destroy()
	end

if penance_advisor and penance_advisor.package_load_id then
		Managers.package:release(penance_advisor.package_load_id)
	end

	cached_grid_blueprints = nil
	self._penance_advisor = nil
end)
