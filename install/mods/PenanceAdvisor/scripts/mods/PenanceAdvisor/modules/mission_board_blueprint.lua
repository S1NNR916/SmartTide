local mod = get_mod("PenanceAdvisor")

mod.mission_board_blueprint = mod.mission_board_blueprint or {}

local PANEL_HEIGHT = 22

local PANEL_WIDTH = 460

mod:hook_require("scripts/ui/view_elements/view_element_mission_board_mission_location/view_element_mission_board_mission_location_definitions", function (view_defs)
	local scenegraph = view_defs.scenegraph_definition

	if not scenegraph or not scenegraph._mission_area_info then
		mod:error("(mission_board_blueprint) _mission_area_info scenegraph node not found -- recommendation panel disabled")

		return
	end

	scenegraph.penance_advisor_recommendations_panel = {
		parent = "_mission_area_info",
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		size = {
			PANEL_WIDTH,
			PANEL_HEIGHT,
		},

position = {
			0,
			-5,
			20,
		},
	}

	local widget_definitions = view_defs.widget_definitions

widget_definitions.penance_advisor_recommendations = mod.mission_count_widget.build_widget_definition(PANEL_WIDTH, PANEL_HEIGHT, "penance_advisor_recommendations_panel", 14)
end)
