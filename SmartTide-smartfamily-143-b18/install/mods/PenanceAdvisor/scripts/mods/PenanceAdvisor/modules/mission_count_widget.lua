local mod = get_mod("PenanceAdvisor")

local UIWidget = require("scripts/managers/ui/ui_widget")

mod.mission_count_widget = mod.mission_count_widget or {}

local recommendation_text_color = {
	255,
	230,
	230,
	230,
}

mod.mission_count_widget.build_widget_definition = function (panel_width, panel_height, scenegraph_id, font_size)

local function visible(content)
		return content.visible ~= false
	end

	local passes = {
		{
			pass_type = "rect",
			style_id = "background",
			style = {
				color = Color.black(190, true),
				offset = {
					0,
					0,
					1,
				},
			},
			visibility_function = visible,
		},
		{
			pass_type = "text",
			style_id = "count_text",
			value_id = "count_text",
			style = {
				font_size = font_size or 16,
				horizontal_alignment = "center",
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				vertical_alignment = "center",
				offset = {
					0,
					0,
					2,
				},
				size = {
					panel_width - 8,
					panel_height - 4,
				},
				text_color = recommendation_text_color,
			},
			visibility_function = visible,
		},
	}

return UIWidget.create_definition(passes, scenegraph_id, {
		visible = false,
		count_text = "",
	})
end

mod.mission_count_widget.PANEL_WIDTH = 380
mod.mission_count_widget.PANEL_HEIGHT = 26

mod.mission_count_widget.EXPEDITION_SCENEGRAPH_ID = "penance_advisor_expedition_count_panel"
mod.mission_count_widget.EXPEDITION_WIDGET_NAME = "penance_advisor_expedition_count"
mod.mission_count_widget.EXPEDITION_ELEMENT_NAME = "view_element_expedition_view_mission_info"
mod.mission_count_widget.HORDE_SCENEGRAPH_ID = "penance_advisor_horde_count_panel"
mod.mission_count_widget.HORDE_WIDGET_NAME = "penance_advisor_horde_count"
mod.mission_count_widget.HAVOC_SCENEGRAPH_ID = "penance_advisor_havoc_count_panel"
mod.mission_count_widget.HAVOC_WIDGET_NAME = "penance_advisor_havoc_count"

mod.mission_count_widget.HAVOC_COUNT_NODE = {
	parent = "reward_area",
	horizontal_alignment = "center",
	vertical_alignment = "bottom",
	size = {
		mod.mission_count_widget.PANEL_WIDTH,
		mod.mission_count_widget.PANEL_HEIGHT,
	},
	position = {
		0,
		-20,
		190,
	},
}

mod.mission_count_widget.HORDE_COUNT_NODE = {
	parent = "objective",
	horizontal_alignment = "center",
	vertical_alignment = "bottom",
	size = {
		mod.mission_count_widget.PANEL_WIDTH,
		mod.mission_count_widget.PANEL_HEIGHT,
	},
	position = {
		0,
		110,
		190,
	},
}

mod.mission_count_widget.EXPEDITION_COUNT_NODE = {
	parent = "_mission_info",
	horizontal_alignment = "center",
	vertical_alignment = "bottom",
	size = {
		mod.mission_count_widget.PANEL_WIDTH,
		mod.mission_count_widget.PANEL_HEIGHT,
	},
	position = {
		0,
		60,
		190,
	},
}

mod:hook_require("scripts/ui/view_elements/view_element_expedition_view_mission_info/view_element_expedition_view_mission_info_definitions", function (view_defs)
	local scenegraph = view_defs.scenegraph_definition

	if not scenegraph or not scenegraph._mission_info then
		mod:error("(mission_count_widget) _mission_info scenegraph node not found -- expedition count panel disabled")

		return
	end

	scenegraph[mod.mission_count_widget.EXPEDITION_SCENEGRAPH_ID] = table.clone(mod.mission_count_widget.EXPEDITION_COUNT_NODE)
	view_defs.widget_definitions[mod.mission_count_widget.EXPEDITION_WIDGET_NAME] = mod.mission_count_widget.build_widget_definition(mod.mission_count_widget.PANEL_WIDTH, mod.mission_count_widget.PANEL_HEIGHT, mod.mission_count_widget.EXPEDITION_SCENEGRAPH_ID)
end)

mod.mission_count_widget.refresh_count_text = function (widget, candidates, group_by_id, has_selection)
	if not widget then
		return
	end

	if has_selection == false then
		widget.content.visible = false

		return
	end

	widget.content.visible = true

	local total = candidates and #candidates or 0

	if total == 0 then
		widget.content.count_text = mod:localize("penance_advisor_mission_count_none")

		return
	end

	local mission_specific_count = mod.mission_overlay_panel.mission_specific_count(candidates, group_by_id)

	widget.content.count_text = mod:localize("penance_advisor_mission_count_dual", mission_specific_count, total)
end
