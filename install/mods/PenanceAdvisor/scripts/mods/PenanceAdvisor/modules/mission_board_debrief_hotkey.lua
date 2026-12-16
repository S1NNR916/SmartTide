local mod = get_mod("PenanceAdvisor")

mod.mission_board_debrief_hotkey = mod.mission_board_debrief_hotkey or {}

local SERVICE_TYPE = "View"
local ALIAS_NAME = "mission_board_play_debrief"

mod.mission_board_debrief_hotkey.apply = function ()
	local input_manager = Managers.input
	local input_aliases = input_manager and input_manager:alias_object(SERVICE_TYPE)
	local alias_row = input_aliases and input_aliases._aliases[ALIAS_NAME]

	if not alias_row then
		mod:error("(mission_board_debrief_hotkey) alias row not found -- native Play Debrief Video gamepad shortcut left bound, may still collide with Show/Hide Penances on Special Assignment")

		return
	end

	for i = #alias_row, 1, -1 do
		table.remove(alias_row, i)
	end

	input_manager:apply_alias_changes(SERVICE_TYPE)
end
