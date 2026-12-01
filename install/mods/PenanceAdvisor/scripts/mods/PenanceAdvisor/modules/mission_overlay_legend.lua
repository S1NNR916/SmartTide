local mod = get_mod("PenanceAdvisor")

local InputDevice = require("scripts/managers/input/input_device")

mod.mission_overlay_legend = mod.mission_overlay_legend or {}

mod.mission_overlay_legend.KEYBOARD_INPUT_ACTION = "cycle_list_primary" 
mod.mission_overlay_legend.GAMEPAD_INPUT_ACTION = "lobby_open_inventory" 

mod.mission_overlay_legend.current_input_action = function ()
	if InputDevice.gamepad_active then
		return mod.mission_overlay_legend.GAMEPAD_INPUT_ACTION
	end

	return mod.mission_overlay_legend.KEYBOARD_INPUT_ACTION
end

mod.mission_overlay_legend.sync_hotkey_input_action = function (input_legend_element, entry_id)
	if not input_legend_element or not entry_id then
		return
	end

	local entry = input_legend_element:_get_entry_by_id(entry_id)

	if not entry then
		return
	end

	local desired = mod.mission_overlay_legend.current_input_action()

	if entry.input_action ~= desired then
		entry.input_action = desired

		input_legend_element:_update_widget_text(entry)
	end
end

mod:hook_safe(CLASS.MissionBoardView, "_setup_view_elements", function (self)
	local input_legend_element = self:_element("input_legend")

	if not input_legend_element then
		mod:error("(mission_overlay_legend) input_legend element not found -- penance hotkey hint disabled")

		return
	end

local visibility_function = function (parent, id)
		local penance_advisor = parent._penance_advisor
		local has_matches = penance_advisor ~= nil and (penance_advisor.match_count or 0) > 0

		return has_matches or mod.mission_overlay_panel.is_open(parent)
	end

for i = 1, #input_legend_element._entries do
		local native_entry = input_legend_element._entries[i]

		if native_entry.input_action == "mission_board_play_debrief" then
			native_entry.visibility_function = function ()
				return false
			end

			break
		end
	end

	local id = input_legend_element:add_entry("penance_advisor_mission_hotkey_label_show", mod.mission_overlay_legend.current_input_action(), visibility_function, callback(self, "_penance_advisor_toggle_overlay"), "right_alignment")

	if self._penance_advisor then
		self._penance_advisor.hotkey_legend_id = id
	end
end)

mod.mission_overlay_legend.set_hotkey_label = function (view, is_open, entry_id)
	local input_legend_element = view:_element("input_legend")

	if not input_legend_element or not entry_id then
		return
	end

	local display_name = is_open and "penance_advisor_mission_hotkey_label_hide" or "penance_advisor_mission_hotkey_label_show"

	input_legend_element:set_display_name(entry_id, display_name)
end
