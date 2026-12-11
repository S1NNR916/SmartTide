-- quickevent.lua
local mod = get_mod("quickevent")

local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local PlayerVOStoryStage = require("scripts/utilities/player_vo_story_stage")
local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local MissionTypes = require("scripts/settings/mission/mission_types")
local MissionObjectiveTemplates = require("scripts/settings/mission_objective/mission_objective_templates")
local MissionBoardViewSettings = require("scripts/ui/views/mission_board_view/mission_board_view_settings")
local ObjectivesInfoSettings = require("scripts/ui/view_elements/view_element_mission_board_objectives_info/view_element_mission_board_objectives_info_settings")
local ObjectivesInfoStyles = require("scripts/ui/view_elements/view_element_mission_board_objectives_info/view_element_mission_board_objectives_info_styles")

local EVENT_WIDGET_ID = "quickevent_widget"
local EVENT_SLOT_GROUP = "quickevent_static"
local EVENT_CATEGORY = "event"
local QUICKPLAY_WIDGET_ID = "qp_mission_widget"
local CAMPAIGN_WIDGET_ID = "campaign_playlist_upsell"
local EVENT_BUTTON_OFFSET_Y = 58
local EVENT_SYNC_INTERVAL = 0.2
local QUICK_EVENT_PATCH_VERSION = "0.3-pl2"
local EVENT_THEME_COLOR = Color.golden_rod(255, true)
local EVENT_OBJECTIVE_TEXT_COLOR = {
	255,
	169,
	211,
	158,
}
local EVENT_ICON = "content/ui/materials/icons/circumstances/live_event_01"
local CIRCUMSTANCE_SELECTED_GRADIENT = "content/ui/textures/mission_board/gradient_digital_circumstances"
local QUICK_EVENT_SELECT_SOUND = UISoundEvents.special_assignment_mission_board_enter or UISoundEvents.mission_board_node_pressed

local function safe_echo(key)
	if mod and mod.echo and mod.localize then
		mod:echo(mod:localize(key))
	end
end

local function setting_value(setting_id, default_value)
	if not (mod and mod.get) then
		return default_value
	end

	local ok, value = pcall(mod.get, mod, setting_id)

	if ok and value ~= nil then
		return value
	end

	return default_value
end

local function instant_play_enabled()
	return setting_value("instant_play", false) == true
end

local function main_time()
	local time_manager = Managers and Managers.time

	if time_manager and time_manager.time then
		local ok, result = pcall(time_manager.time, time_manager, "main")

		if ok and result then
			return result
		end
	end

	return 0
end

local function localize_value(value)
	if type(value) ~= "string" or value == "" then
		return nil
	end

	if rawget(_G, "Localize") then
		local ok, result = pcall(Localize, value)

		if ok and type(result) == "string" and result ~= "" and result ~= value then
			return result
		end
	end

	return value
end

local function trimmed_text(text)
	if type(text) ~= "string" then
		return nil
	end

	text = string.gsub(text, "\n", " ")
	text = string.gsub(text, "%s+", " ")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")

	if text == "" then
		return nil
	end

	return text
end

local function text_starts_with(text, prefix)
	if not text or not prefix then
		return false
	end

	return string.sub(string.lower(text), 1, #prefix) == string.lower(prefix)
end

local function text_ends_with(text, suffix)
	if not text or not suffix or #suffix > #text then
		return false
	end

	return string.sub(string.lower(text), #text - #suffix + 1, #text) == string.lower(suffix)
end

local function remove_wrapped_condition(text)
	local previous

	repeat
		previous = text
		text = string.gsub(text, "%s*%b()%s*$", "")
		text = trimmed_text(text) or previous
	until text == previous

	return trimmed_text(text)
end

local function circumstance_display_names(mission)
	local names = {}
	local circumstance = mission and mission.circumstance

	if circumstance and circumstance ~= "default" and circumstance ~= "none" then
		local template = CircumstanceTemplates and CircumstanceTemplates[circumstance]
		local ui = template and template.ui

		if ui then
			local display_name = localize_value(ui.display_name)
			local description = localize_value(ui.description)

			if display_name then
				names[#names + 1] = display_name
			end

			if description then
				names[#names + 1] = description
			end
		end
	end

	return names
end

local function strip_condition_name(text, condition_name)
	condition_name = trimmed_text(condition_name)

	if not condition_name then
		return text
	end

	local lower_text = string.lower(text)
	local lower_condition = string.lower(condition_name)

	if text_starts_with(lower_text, lower_condition .. " ") then
		return trimmed_text(string.sub(text, #condition_name + 2)) or text
	elseif text_starts_with(lower_text, lower_condition .. ":") then
		return trimmed_text(string.sub(text, #condition_name + 2)) or text
	elseif text_starts_with(lower_text, lower_condition .. " -") then
		return trimmed_text(string.sub(text, #condition_name + 3)) or text
	elseif text_ends_with(lower_text, " " .. lower_condition) and #text > #condition_name + 1 then
		return trimmed_text(string.sub(text, 1, #text - #condition_name - 1)) or text
	end

	return text
end

local function clean_live_event_name(text, mission)
	text = trimmed_text(localize_value(text) or text)

	if not text then
		return nil
	end

	text = remove_wrapped_condition(text) or text

	local known_conditions = {
		"Hi intensity",
		"Hi-intensity",
		"High intensity",
		"High-intensity",
		"Shock Troop Gauntlet",
		"Power Supply Interruption",
		"Hunting Grounds",
		"Ventilation Purge",
		"Low Visibility",
		"Lights Out",
		"Pox Gas",
		"Waves of Specialists",
	}

	local dynamic_conditions = circumstance_display_names(mission)

	for i = 1, #dynamic_conditions do
		text = strip_condition_name(text, dynamic_conditions[i])
	end

	for i = 1, #known_conditions do
		text = strip_condition_name(text, known_conditions[i])
	end

	text = remove_wrapped_condition(text) or text

	return trimmed_text(text)
end

local function side_mission_name(mission)
	if not mission then
		return nil
	end

	return mission.sideMission or mission.side_mission
end

local function objective_title_from_mission(mission)
	local side_name = side_mission_name(mission)
	local side_objectives = MissionObjectiveTemplates and MissionObjectiveTemplates.side_mission and MissionObjectiveTemplates.side_mission.objectives
	local objective_template = side_name and side_objectives and side_objectives[side_name]

	if objective_template then
		return localize_value(objective_template.header)
	end

	return nil
end

local function live_event_name_from_mission(mission)
	if type(mission) ~= "table" then
		return nil
	end

	local objective_title = clean_live_event_name(objective_title_from_mission(mission), mission)

	if objective_title then
		return objective_title
	end

	local direct_fields = {
		"live_event",
		"liveEvent",
		"event_name",
		"eventName",
		"event",
		"mission_happening",
		"mission_happening_name",
		"happening",
	}

	for i = 1, #direct_fields do
		local text = clean_live_event_name(mission[direct_fields[i]], mission)

		if text then
			return text
		end
	end

	local flags = mission.flags

	if type(flags) == "table" then
		for i = 1, #direct_fields do
			local text = clean_live_event_name(flags[direct_fields[i]], mission)

			if text then
				return text
			end
		end
	end

	return nil
end

local function is_private_match(view)
	local logic = view and view._mission_board_logic

	if logic and logic.is_private_match then
		local ok, result = pcall(logic.is_private_match, logic)

		if ok then
			return result == true
		end
	end

	return false
end

local function mission_is_locked(view, mission)
	if not mission then
		return true
	end

	if mission.unlocked == false then
		return true
	end

	if view and view.is_mission_locked then
		local ok, result = pcall(view.is_mission_locked, view, mission)

		if ok then
			return result == true
		end
	end

	local logic = view and view._mission_board_logic

	if logic and logic.is_mission_locked then
		local ok, result = pcall(logic.is_mission_locked, logic, mission)

		if ok then
			return result == true
		end
	end

	return false
end

local function mission_is_active_now(mission)
	if not mission then
		return false
	end

	local now = main_time()
	local start_game_time = mission.start_game_time
	local expiry_game_time = mission.expiry_game_time

	if start_game_time and now < start_game_time then
		return false
	end

	if expiry_game_time and expiry_game_time < now then
		return false
	end

	return true
end

local function mission_has_event_marker(mission)
	if type(mission) ~= "table" then
		return false
	end

	local category = mission.category

	if type(category) == "string" and string.find(string.lower(category), "event", 1, true) then
		return true
	end

	local fields = {
		"live_event",
		"liveEvent",
		"event_name",
		"eventName",
		"event",
		"special_event",
		"specialEvent",
		"mission_happening",
		"mission_happening_name",
		"happening",
	}

	for i = 1, #fields do
		local value = mission[fields[i]]

		if value ~= nil and value ~= false and value ~= "" then
			return true
		end
	end

	local flags = mission.flags

	if type(flags) == "table" then
		for i = 1, #fields do
			local value = flags[fields[i]]

			if value ~= nil and value ~= false and value ~= "" then
				return true
			end
		end
	end

	return category == EVENT_CATEGORY
end

local function event_missions(view)
	local missions = view and view._filtered_missions
	local result = {}

	if not missions then
		return result
	end

	for _, mission in pairs(missions) do
		if mission_has_event_marker(mission) and mission_is_active_now(mission) and not mission_is_locked(view, mission) then
			result[#result + 1] = mission
		end
	end

	return result
end

local function event_button_should_show(view)
	-- v4.5.3: the tile itself is always present once the mission-board UI exists.
	-- When no event is active it stays visible but locked, making installation obvious
	-- instead of silently disappearing like upstream 0.2.
	return view ~= nil and view._widgets_by_name ~= nil and view._mission_widgets ~= nil
end

local function event_button_available(view)
	if not view or #event_missions(view) == 0 or is_private_match(view) then
		return false
	end

	local logic = view._mission_board_logic

	if logic and logic.get_quickplay_unlock_status then
		local ok, unlocked = pcall(logic.get_quickplay_unlock_status, logic)

		if ok and not unlocked then
			return false
		end
	end

	return true
end

local function event_representative_mission(view)
	local missions = event_missions(view)

	if #missions == 0 then
		return nil
	end

	return missions[1]
end

local function random_event_mission(view)
	local missions = event_missions(view)

	if #missions == 0 then
		return nil
	end

	return missions[math.random(1, #missions)]
end

local function event_icon_from_mission(mission)
	if mission then
		local circumstance = mission.circumstance

		if circumstance and circumstance ~= "default" and circumstance ~= "none" then
			local circumstance_template = CircumstanceTemplates and CircumstanceTemplates[circumstance]
			local ui = circumstance_template and circumstance_template.ui
			local icon = ui and (ui.mission_board_icon or ui.icon)

			if icon then
				return icon
			end
		end

		local mission_template = MissionTemplates and MissionTemplates[mission.map]
		local mission_type = mission_template and mission_template.mission_type
		local mission_type_settings = mission_type and MissionTypes and MissionTypes[mission_type]
		local icon = mission_type_settings and (mission_type_settings.mission_board_icon or mission_type_settings.icon)

		if icon then
			return icon
		end
	end

	return EVENT_ICON
end

local function event_objective_data(view)
	local mission = event_representative_mission(view)
	local side_name = side_mission_name(mission)
	local side_objectives = MissionObjectiveTemplates and MissionObjectiveTemplates.side_mission and MissionObjectiveTemplates.side_mission.objectives
	local objective_template = side_name and side_objectives and side_objectives[side_name]

	if objective_template then
		return {
			title = localize_value(objective_template.header) or mod:localize("event_header"),
			description = mod:localize("event_description"),
			icon = event_icon_from_mission(mission),
		}
	end

	local title = nil

	if mission then
		title = localize_value(mission.event_name) or localize_value(mission.live_event) or localize_value(mission.event)
		local flags = mission.flags

		if not title and type(flags) == "table" then
			title = localize_value(flags.event_name) or localize_value(flags.live_event) or localize_value(flags.event)
		end

		local circumstance = mission.circumstance

		if not title and circumstance and circumstance ~= "default" and circumstance ~= "none" then
			local template = CircumstanceTemplates and CircumstanceTemplates[circumstance]
			local ui = template and template.ui

			title = ui and localize_value(ui.display_name)
		end
	end

	return {
		title = title or mod:localize("event_header"),
		description = mod:localize("event_description"),
		icon = event_icon_from_mission(mission),
	}
end

local function event_title_from_mission(mission)
	return live_event_name_from_mission(mission)
end

local function active_live_event_title()
	local live_event_manager = Managers and Managers.live_event

	if not live_event_manager then
		return nil
	end

	local event_id

	if live_event_manager.active_event_id then
		local ok, result = pcall(live_event_manager.active_event_id, live_event_manager)

		if ok then
			event_id = result
		end
	end

	if event_id and live_event_manager.get_event_name then
		local ok, result = pcall(live_event_manager.get_event_name, live_event_manager, event_id)

		if ok then
			local title = clean_live_event_name(result)

			if title then
				return title
			end
		end
	end

	if live_event_manager.active_template then
		local ok, template = pcall(live_event_manager.active_template, live_event_manager)

		if ok and template then
			local title = clean_live_event_name(template.name)

			if title then
				return title
			end
		end
	end

	return nil
end

local function event_display_title(view)
	local active_title = active_live_event_title()

	if active_title then
		return active_title
	end

	local missions = event_missions(view)

	for i = 1, #missions do
		local mission_title = live_event_name_from_mission(missions[i])

		if mission_title then
			return mission_title
		end
	end

	return mod:localize("event_header")
end

local function view_element(view, name)
	if not (view and view._element) then
		return nil
	end

	local ok, element = pcall(view._element, view, name)

	if ok then
		return element
	end

	return nil
end

local function event_widget(view)
	local widgets_by_name = view and view._widgets_by_name

	return widgets_by_name and widgets_by_name[EVENT_WIDGET_ID]
end

local function mission_for_widget(view, widget)
	local content = widget and widget.content

	if not content then
		return nil
	end

	if content.mission then
		return content.mission
	end

	local mission_id = content.mission_id
	local missions = view and view._filtered_missions

	return missions and missions[mission_id]
end

local function set_event_tiles_highlight(view, enabled)
	local mission_widgets = view and view._mission_widgets

	if not mission_widgets then
		return
	end

	for i = 1, #mission_widgets do
		local widget = mission_widgets[i]
		local content = widget and widget.content
		local hotspot = content and content.hotspot
		local mission = mission_for_widget(view, widget)

		if hotspot and mission and mission.category == EVENT_CATEGORY then
			if enabled then
				hotspot.is_selected = true
				hotspot.anim_select_progress = 1
			else
				local is_selected = content.mission_id == view._selected_mission_id

				hotspot.is_selected = is_selected
				if not is_selected then
					hotspot.anim_select_progress = 0
				end
			end

			widget.dirty = true
		end
	end
end

local function ensure_play_button_visible(view)
	if not view or view._selected_mission_id ~= EVENT_WIDGET_ID or not event_button_available(view) then
		return
	end

	local widgets_by_name = view._widgets_by_name

	if not widgets_by_name then
		return
	end

	local play_button = widgets_by_name.play_button
	local play_button_legend = widgets_by_name.play_button_legend

	if play_button then
		play_button.visible = true
		play_button.dirty = true
	end

	if play_button_legend then
		play_button_legend.visible = true
		play_button_legend.dirty = true
	end
end

local function play_quick_event_select_sound(view)
	if view and view._play_sound and QUICK_EVENT_SELECT_SOUND then
		pcall(view._play_sound, view, QUICK_EVENT_SELECT_SOUND)
	end
end

local function copy_color(color)
	return {
		color[1] or 255,
		color[2] or 255,
		color[3] or 255,
		color[4] or 255,
	}
end

local function apply_color(style, color)
	if style then
		if style.color then
			style.color = copy_color(color)
		end

		if style.text_color then
			style.text_color = copy_color(color)
		end
	end
end

local function patch_objective_tab(widget, data)
	local content = widget and widget.content
	local style = widget and widget.style
	local title = mod:localize("event_header")
	local tab_width = MissionBoardViewSettings.dimensions.details_width
	local tab_height = ObjectivesInfoSettings.panel_height
	local full_tab_size = {
		tab_width,
		tab_height,
	}

	if not content then
		return
	end

	widget.visible = true
	widget.offset[1] = 0
	widget.offset[2] = 0
	content.size = table.clone(full_tab_size)
	content.default_size = table.clone(full_tab_size)
	content.active_size = table.clone(full_tab_size)
	content.objectives_panel_sub_title = ""
	content.objectives_panel_title = title
	content.default_sub_title_text = ""
	content.default_title_text = title
	content.sub_title_text_num_characters = 0
	content.title_text_num_characters = Utf8.string_length(title)
	content.icon = data.icon or EVENT_ICON
	content.tab_id = "circumstance"
	content.theme_color = copy_color(EVENT_THEME_COLOR)
	content.selection_progress = 1

	if content.hotspot then
		content.hotspot.disabled = false
		content.hotspot.is_selected = true
		content.hotspot.anim_select_progress = 1
		content.hotspot.pressed_callback = nil
	end

	if style then
		local selected_gradient = ObjectivesInfoStyles and ObjectivesInfoStyles.gradient_by_category and ObjectivesInfoStyles.gradient_by_category.circumstance and ObjectivesInfoStyles.gradient_by_category.circumstance.selected_gradient or CIRCUMSTANCE_SELECTED_GRADIENT

		if style.background then
			style.background.size = table.clone(full_tab_size)
			style.background.horizontal_alignment = "left"
			style.background.vertical_alignment = "center"
		end

		if style.frame then
			style.frame.size = table.clone(full_tab_size)
			style.frame.default_size = table.clone(full_tab_size)
			style.frame.active_size = table.clone(full_tab_size)
			style.frame.horizontal_alignment = "left"
			style.frame.vertical_alignment = "center"
			style.frame.offset = {
				0,
				0,
				5,
			}
		end

		if style.background_gradient then
			style.background_gradient.size = table.clone(full_tab_size)
			style.background_gradient.default_size = table.clone(full_tab_size)
			style.background_gradient.active_size = table.clone(full_tab_size)
			style.background_gradient.horizontal_alignment = "left"
			style.background_gradient.vertical_alignment = "center"
		end

		if style.hotspot then
			style.hotspot.size = table.clone(full_tab_size)
			style.hotspot.horizontal_alignment = "left"
			style.hotspot.vertical_alignment = "center"
		end

		apply_color(style.frame, EVENT_THEME_COLOR)
		apply_color(style.background_gradient, EVENT_THEME_COLOR)

		if style.icon then
			style.icon.material_values = {
				gradient_map = selected_gradient,
			}
			style.icon.color = Color.white(255, true)
			style.icon.size = {
				42,
				42,
			}
			style.icon.active_size = {
				42,
				42,
			}
			style.icon.inactive_size = {
				42,
				42,
			}
			style.icon.offset = {
				12,
				0,
				6,
			}
			style.icon.size_addition = nil
		end

		if style.objectives_panel_sub_title then
			style.objectives_panel_sub_title.text_color = {
				0,
				0,
				0,
				0,
			}
			style.objectives_panel_sub_title.size = {
				0,
				0,
			}
			style.objectives_panel_sub_title.size_addition = nil
		end

		if style.objectives_panel_title then
			style.objectives_panel_title.font_size = 20
			style.objectives_panel_title.horizontal_alignment = "left"
			style.objectives_panel_title.vertical_alignment = "center"
			style.objectives_panel_title.text_horizontal_alignment = "left"
			style.objectives_panel_title.text_vertical_alignment = "center"
			style.objectives_panel_title.text_color = copy_color(EVENT_THEME_COLOR)
			style.objectives_panel_title.offset = {
				68,
				0,
				6,
			}
			style.objectives_panel_title.size = {
				tab_width - 68,
				tab_height,
			}
			style.objectives_panel_title.size_addition = nil
		end
	end

	widget.dirty = true
end

local function create_quick_event_circumstance_tab(objectives, data)
	local tabs = objectives._objectives_tabs

	if not tabs then
		return nil
	end

	table.clear(tabs)
	table.clear(objectives._sidebar_key_is_active)

	tabs.mission_id = EVENT_WIDGET_ID
	tabs.palette_name = nil
	objectives._sidebar_key_is_active.circumstance = true
	objectives._current_tab_name = "circumstance"
	objectives._current_selected_mission = nil

	local sidebar_width = MissionBoardViewSettings.dimensions.details_width
	local active_size = {
		sidebar_width,
		ObjectivesInfoSettings.panel_height,
	}
	local widget = nil

	if objectives._create_panel_widget then
		local ok, result = pcall(objectives._create_panel_widget, objectives, mod:localize("event_header"), "", data.icon or EVENT_ICON, "circumstance", 1, active_size, active_size[1])

		if ok then
			widget = result
		end
	end

	if widget then
		widget.offset[1] = 0
		widget.offset[2] = 0
		patch_objective_tab(widget, data)
	end

	return widget
end

local function patch_objectives_panel(view)
	local objectives = view_element(view, "mission_objectives")

	if not objectives then
		return
	end

	local data = event_objective_data(view)
	local target_widget = create_quick_event_circumstance_tab(objectives, data)

	if not target_widget then
		return
	end

	if objectives._reward_widgets then
		table.clear(objectives._reward_widgets)
	end

	local widgets_by_name = objectives._widgets_by_name
	local info_widget = widgets_by_name and widgets_by_name.mission_objective_info
	local content = info_widget and info_widget.content
	local style = info_widget and info_widget.style

	if content then
		content.mission_id = EVENT_WIDGET_ID
		content.active_tab = "circumstance"
		content.objective_description = data.description
		content.theme_color = copy_color(EVENT_THEME_COLOR)
		content.is_quickplay_mission = false
		content.has_mission_giver = false
		content.mission_giver_name = ""
		content.mission_giver_icon = nil
		info_widget.visible = true
		info_widget.dirty = true
	end

	if style then
		apply_color(style.frame, EVENT_THEME_COLOR)
		apply_color(style.objective_description, EVENT_THEME_COLOR)
	end
end

local function patch_location_panel(view)
	local title = event_display_title(view)
	local header_title = title
	local live_event_suffix = mod:localize("live_event_suffix")

	if header_title and live_event_suffix and not text_ends_with(header_title, live_event_suffix) then
		header_title = header_title .. " " .. live_event_suffix
	end

	local location = view_element(view, "mission_location")
	local location_widgets = location and location._widgets_by_name
	local mission_area_info = location_widgets and location_widgets.mission_area_info

	if mission_area_info and mission_area_info.content then
		local content = mission_area_info.content

		content.mission_id = EVENT_WIDGET_ID
		content.mission_title = header_title
		content.mission_sub_title = ""
		content.default_mission_title = header_title
		content.default_mission_sub_title = ""
		content.mission_title_num_chars = Utf8.string_length(header_title)
		content.mission_sub_title_num_chars = 0
		content.banner_text = nil
		content.is_locked = false

		if mission_area_info.style then
			if mission_area_info.style.mission_title then
				local title_style = mission_area_info.style.mission_title

				title_style.text_color = copy_color(EVENT_THEME_COLOR)
				title_style.vertical_alignment = "top"
				title_style.text_vertical_alignment = "center"
				title_style.offset = {
					20,
					-13,
					2,
				}
				title_style.size = {
					title_style.size and title_style.size[1] or 520,
					92,
				}
				title_style.size_addition = nil
			end

			if mission_area_info.style.mission_sub_title then
				mission_area_info.style.mission_sub_title.text_color = {
					0,
					0,
					0,
					0,
				}
			end
		end

		mission_area_info.dirty = true
	end

	if location_widgets and location_widgets.large_timer_bar then
		local timer_bar = location_widgets.large_timer_bar

		timer_bar.visible = false

		if timer_bar.content then
			timer_bar.content.start_game_time = nil
			timer_bar.content.expiry_game_time = nil
			timer_bar.content.is_quickplay = false
			timer_bar.content.timer_text = ""
		end

		if timer_bar.style and timer_bar.style.timer_bar and timer_bar.style.timer_bar.material_values then
			timer_bar.style.timer_bar.material_values.progress = 0
		end

		timer_bar.dirty = true
	end
end

local function apply_event_sidebar_labels(view)
	patch_location_panel(view)
	patch_objectives_panel(view)
	ensure_play_button_visible(view)
end

local function set_selected_event(view, move_gamepad_cursor, force_reload)
	if not event_button_available(view) then
		safe_echo("no_event_missions")
		return
	end

	if view._selected_mission_id == EVENT_WIDGET_ID and not force_reload then
		play_quick_event_select_sound(view)
		set_event_tiles_highlight(view, true)
		ensure_play_button_visible(view)
		apply_event_sidebar_labels(view)
		return
	end

	if not force_reload then
		play_quick_event_select_sound(view)
	end

	view._selected_mission_id = EVENT_WIDGET_ID
	view._target_zoom = 0
	view._target_rotation = 0
	view._rotation_speed = 0
	view._zoom_speed = 0

	local selected_widget = nil
	local mission_widgets = view._mission_widgets
	local mission_count = mission_widgets and #mission_widgets or 0

	for i = 1, mission_count do
		local widget = mission_widgets[i]
		local content = widget and widget.content
		local widget_id = content and content.mission_id
		local is_selected = widget_id == EVENT_WIDGET_ID
		local hotspot = content and content.hotspot

		if hotspot then
			hotspot.is_selected = is_selected
		end

		if is_selected then
			selected_widget = widget

			local slot = content.slot

			if slot then
				view._target_zoom = slot.zoom or view._target_zoom
				view._target_rotation = slot.rotation or view._target_rotation
			end
		end
	end

	set_event_tiles_highlight(view, true)

	if selected_widget and move_gamepad_cursor and view._set_gamepad_cursor then
		view:_set_gamepad_cursor(selected_widget)
	end

	local widgets_by_name = view._widgets_by_name

	if widgets_by_name then
		if widgets_by_name.play_button then
			widgets_by_name.play_button.visible = true
			widgets_by_name.play_button.dirty = true
		end

		if widgets_by_name.play_button_legend then
			widgets_by_name.play_button_legend.visible = true
			widgets_by_name.play_button_legend.dirty = true
		end
	end

	if view._set_hologram_outline then
		view:_set_hologram_outline(false)
	end

	for _, element in pairs(view._elements or {}) do
		if element and element.on_mission_selected then
			element:on_mission_selected(QUICKPLAY_WIDGET_ID)
		end
	end

	apply_event_sidebar_labels(view)
end

-- Darktide 1.13 requires a non-nil theme name. Calling _get_ui_theme()
-- without arguments logs dozens of "No theme with name nil" warnings while
-- the mission board populates, because the game falls back to its default.
-- Read the current named theme when available; otherwise request the SAME
-- native default explicitly. No custom theme or game-state mutation.
local function event_board_theme(view)
    if not (view and type(view._get_ui_theme) == "function") then return nil end
    local name=view._ui_theme or view._ui_theme_name or view._current_theme_name or view._theme_name
    if type(name) ~= "string" or name == "" then name="default" end
    local ok,theme=pcall(view._get_ui_theme,view,name)
    if ok and type(theme)=="table" then return theme end
    return nil
end

local function reference_special_assignment_position(view)
	local widgets_by_name = view and view._widgets_by_name
	local campaign_widget = widgets_by_name and widgets_by_name[CAMPAIGN_WIDGET_ID]

	if campaign_widget and campaign_widget.offset then
		return campaign_widget.offset[1] or 0, campaign_widget.offset[2] or 0
	end

	-- Patch 0.3-pl1: current mission-board layouts do not always expose the campaign
	-- upsell tile at the moment Quick Event is created. Use Quickplay as a stable
	-- anchor before falling back to theme data.
	local quickplay_widget = widgets_by_name and widgets_by_name[QUICKPLAY_WIDGET_ID]

	if quickplay_widget and quickplay_widget.offset then
		return quickplay_widget.offset[1] or 0, (quickplay_widget.offset[2] or 0) + 120
	end

	local theme = event_board_theme(view)
	local slots = theme and theme.slots
	local upsell_slots = slots and slots.upsell
	local upsell_slot = type(upsell_slots) == "table" and upsell_slots[1] or upsell_slots
	local position = upsell_slot and upsell_slot.position

	if position then
		return position[1] or 0, position[2] or 0
	end

	local static_slots = slots and slots.static
	local static_slot = type(static_slots) == "table" and static_slots[1] or static_slots
	position = static_slot and static_slot.position

	if position then
		return position[1] or 0, (position[2] or 0) + EVENT_BUTTON_OFFSET_Y
	end

	return nil, nil
end

local function ensure_event_slot(view)
	local theme = event_board_theme(view)
	local slots = theme and theme.slots

	if not slots then
		return false
	end

	local x, y = reference_special_assignment_position(view)

	if not x or not y then
		return false
	end

	slots[EVENT_SLOT_GROUP] = slots[EVENT_SLOT_GROUP] or {}

	local slot = slots[EVENT_SLOT_GROUP][1] or {}

	slot.group = EVENT_SLOT_GROUP
	slot.index = 1
	slot.rotation = slot.rotation or 0
	slot.zoom = slot.zoom or 1
	slot.position = {
		x,
		y + EVENT_BUTTON_OFFSET_Y,
	}

	slots[EVENT_SLOT_GROUP][1] = slot

	return true
end

local function position_event_widget(view)
	local widget = event_widget(view)

	if not widget then
		return
	end

	local x, y = reference_special_assignment_position(view)

	if not x or not y then
		return
	end

	local target_x = x
	local target_y = y + EVENT_BUTTON_OFFSET_Y

	widget.offset[1] = target_x
	widget.offset[2] = target_y

	local content = widget.content
	local slot = content and content.slot

	if slot then
		slot.position = {
			target_x,
			target_y,
		}
	end
end

local function refresh_event_widget_state(view)
	local widget = event_widget(view)

	if not (widget and widget.content) then
		return
	end

	local show = event_button_should_show(view)
	local events = event_missions(view)
	local available = #events > 0 and event_button_available(view)

	position_event_widget(view)

	widget.visible = show
	widget.content.is_locked = not available
	widget.content.icon = "content/ui/textures/icons/mission_types_pj/mission_type_quick"
	widget.content.header_text = mod:localize("quick_event_button")
	widget.content.sub_header_text = #events > 0 and mod:localize("quick_event_sub_header") or mod:localize("no_active_event_sub_header")

	if widget.content.hotspot then
		widget.content.hotspot.disabled = not available
		widget.content.hotspot.is_selected = available and view._selected_mission_id == EVENT_WIDGET_ID or false
	end

	widget.dirty = true
end

local launch_quick_event

local function hide_event_widget(view)
	local widget = event_widget(view)

	if not widget then
		return
	end

	if view._selected_mission_id == EVENT_WIDGET_ID then
		if view._set_selected_quickplay then
			pcall(view._set_selected_quickplay, view, true, true)
		elseif view._clear_selected then
			pcall(view._clear_selected, view)
		else
			view._selected_mission_id = nil
		end
	end

	set_event_tiles_highlight(view, false)

	widget.visible = false
	widget.dirty = true

	local content = widget.content
	local hotspot = content and content.hotspot

	if hotspot then
		hotspot.disabled = true
		hotspot.is_selected = false
	end
end

local function add_event_widget(view)
	if not event_button_should_show(view) then
		return
	end

	if event_widget(view) then
		refresh_event_widget_state(view)

		if view._selected_mission_id == EVENT_WIDGET_ID then
			set_selected_event(view, false, true)
		end

		return
	end

	if not ensure_event_slot(view) then
		return
	end

	local creation_context = {
		icon = "content/ui/textures/icons/mission_types_pj/mission_type_quick",
		is_locked = not event_button_available(view),
		sub_header_text = mod:localize("quick_event_sub_header"),
		header_text = mod:localize("quick_event_button"),
	}

	view:_set_static_mission_widget(EVENT_SLOT_GROUP, EVENT_WIDGET_ID, "quickplay_tile", creation_context, function()
		set_selected_event(view)

		if instant_play_enabled() and launch_quick_event then
			launch_quick_event(view)
		end
	end)

	refresh_event_widget_state(view)

	if view._selected_mission_id == EVENT_WIDGET_ID then
		set_selected_event(view, false, true)
	end
end

local function sync_event_widget(view)
	if not view then
		return
	end

	add_event_widget(view)
end

local function start_random_event_mission(view)
	local mission = random_event_mission(view)

	if not mission then
		safe_echo("no_event_missions")
		sync_event_widget(view)
		return false
	end

	local logic = view and view._mission_board_logic
	local party_manager = view and view._party_manager

	if not (logic and party_manager and logic.start_mission_matchmaking and mission.id) then
		return false
	end

	return logic:start_mission_matchmaking(party_manager, mission.id) == true
end

launch_quick_event = function(view)
	if not event_button_available(view) then
		safe_echo("no_event_missions")
		sync_event_widget(view)
		return
	end

	local should_close = start_random_event_mission(view)

	if not should_close then
		return
	end

	if Managers and Managers.narrative and Managers.narrative.complete_event and Managers.narrative.EVENTS then
		if Managers.narrative:complete_event(Managers.narrative.EVENTS.mission_board) then
			PlayerVOStoryStage.refresh_hub_story_stage()
		end
	end

	if view and view._play_sound then
		view:_play_sound(UISoundEvents.mission_board_start_mission)
	end

	if Managers and Managers.ui and Managers.ui.close_view and view and view.view_name then
		Managers.ui:close_view(view.view_name)
	end
end

local function throttled_event_sync(view)
	if not view then
		return
	end

	local now = main_time()

	if view._quickevent_next_sync_t and now < view._quickevent_next_sync_t then
		return
	end

	view._quickevent_next_sync_t = now + EVENT_SYNC_INTERVAL
	sync_event_widget(view)

	if view._selected_mission_id == EVENT_WIDGET_ID then
		set_event_tiles_highlight(view, true)
		ensure_play_button_visible(view)
		apply_event_sidebar_labels(view)
	end
end

if mod and mod.info then
	mod:info("QUICKEVENT BUILD version=%s button=always-visible event-detection=category+markers", QUICK_EVENT_PATCH_VERSION)
end

-- The source client still calls _get_ui_theme() before _ui_theme is populated
-- on some board paths. Its native fallback is already 'default', but it emits
-- one warning per lookup. Pass that SAME name explicitly; non-nil unknown
-- names remain visible in native warnings so real theme regressions are not hidden.
mod:hook(CLASS.MissionBoardView, "_get_ui_theme", function(func, self, optional_name, ...)
    local chosen = optional_name or (self and self._ui_theme)
    if chosen == nil or chosen == "" then
        return func(self, "default", ...)
    end
    return func(self, optional_name, ...)
end)

mod:hook(CLASS.MissionBoardView, "_set_quickplay_widget", function(func, self, ...)
	local result = func(self, ...)
	sync_event_widget(self)
	return result
end)

mod:hook(CLASS.MissionBoardView, "_set_static_campaign_playlist_widget", function(func, self, ...)
	local result = func(self, ...)
	sync_event_widget(self)
	return result
end)

mod:hook(CLASS.MissionBoardView, "_set_selected_quickplay", function(func, self, ...)
	local result = func(self, ...)

	if self._selected_mission_id ~= EVENT_WIDGET_ID then
		set_event_tiles_highlight(self, false)
	end

	return result
end)

mod:hook(CLASS.MissionBoardView, "set_selected_mission", function(func, self, ...)
	local result = func(self, ...)

	if self._selected_mission_id ~= EVENT_WIDGET_ID then
		set_event_tiles_highlight(self, false)
	end

	return result
end)

mod:hook(CLASS.MissionBoardView, "_callback_toggle_private_matchmaking", function(func, self, value, ...)
	local result = func(self, value, ...)
	sync_event_widget(self)
	return result
end)

mod:hook(CLASS.MissionBoardView, "_add_mission_widget", function(func, self, ...)
	local result = func(self, ...)
	sync_event_widget(self)
	return result
end)

mod:hook(CLASS.MissionBoardView, "_replace_mission_widget", function(func, self, ...)
	local result = func(self, ...)
	sync_event_widget(self)
	return result
end)

mod:hook(CLASS.MissionBoardView, "_remove_mission_widget", function(func, self, ...)
	local result = func(self, ...)
	sync_event_widget(self)
	return result
end)

mod:hook(CLASS.MissionBoardView, "_update_mission_widgets", function(func, self, ...)
	local result = func(self, ...)
	sync_event_widget(self)
	return result
end)

mod:hook_safe(CLASS.MissionBoardView, "update", function(self)
	throttled_event_sync(self)
end)

mod:hook(CLASS.MissionBoardView, "_callback_start_selected_mission", function(func, self, ...)
	if self._selected_mission_id ~= EVENT_WIDGET_ID then
		return func(self, ...)
	end

	launch_quick_event(self)
end)
