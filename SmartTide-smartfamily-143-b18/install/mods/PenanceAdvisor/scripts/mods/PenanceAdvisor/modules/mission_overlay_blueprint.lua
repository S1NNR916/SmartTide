local mod = get_mod("PenanceAdvisor")

local Text = require("scripts/utilities/ui/text")

mod.mission_overlay_blueprint = mod.mission_overlay_blueprint or {}

mod.mission_overlay_blueprint.SCENEGRAPH_ID = "penance_advisor_overlay_grid"
mod.mission_overlay_blueprint.WIDGET_TYPE = "penance_advisor_overlay_row"
mod.mission_overlay_blueprint.GROUP_HEADER_WIDGET_TYPE = "penance_advisor_overlay_group_header"

mod.mission_overlay_blueprint.GROUP_HEADER_HEIGHT = 32
mod.mission_overlay_blueprint.PADDING_WIDGET_TYPE = "penance_advisor_overlay_padding"

mod.mission_overlay_blueprint.PADDING_ROW_HEIGHT = 2

mod.mission_overlay_blueprint.TOP_PADDING_HEIGHT = 16

mod.mission_overlay_blueprint.WIDTH = 600

mod.mission_overlay_blueprint.HEIGHT = 480

local OVERLAY_WIDTH = mod.mission_overlay_blueprint.WIDTH

local REFERENCE_HEIGHT = 1080

mod.mission_overlay_blueprint.MIN_HEIGHT_PERCENT = 40.0
mod.mission_overlay_blueprint.DEFAULT_HEIGHT_PERCENT = 45.0
mod.mission_overlay_blueprint.MAX_HEIGHT_PERCENT = 90.0

mod.mission_overlay_blueprint.resolve_height_px = function (height_setting_id)
	local percent = mod:get(height_setting_id) or mod.mission_overlay_blueprint.DEFAULT_HEIGHT_PERCENT

	percent = math.clamp(percent, mod.mission_overlay_blueprint.MIN_HEIGHT_PERCENT, mod.mission_overlay_blueprint.MAX_HEIGHT_PERCENT)

	return (percent / 100) * REFERENCE_HEIGHT
end

local ROW_HEIGHT = 72
local ICON_SIZE = 50

local ICON_LEFT_OFFSET = 15

local TEXT_X_OFFSET = ICON_LEFT_OFFSET + ICON_SIZE + 10
local PROGRESS_COLUMN_WIDTH = 90

local PROGRESS_RIGHT_PADDING = 30
local DESCRIPTION_LINE_HEIGHT = 16
local NAME_LINE_HEIGHT = 20
local NAME_DESCRIPTION_GAP = 4

local TEXT_VERTICAL_PADDING = 16
local TRACKED_BOOKMARK_SIZE = 20

local CORNER_BADGE_OVERHANG = 2

local REWARD_ICON_SIZE = 20

local BACKGROUND_RED = 10
local BACKGROUND_GREEN = 40
local BACKGROUND_BLUE = 20
local ROW_BACKGROUND_ALPHA = 248
local PADDING_BACKGROUND_ALPHA = 255

local HEADER_BACKGROUND_RED = 6
local HEADER_BACKGROUND_GREEN = 24
local HEADER_BACKGROUND_BLUE = 12

mod.mission_overlay_blueprint.POSITION_PRESETS = {
	center = {
		horizontal_alignment = "center",
		vertical_alignment = "center",
		position = {
			0,
			0,
			200,
		},
	},
	top_center = {
		horizontal_alignment = "center",
		vertical_alignment = "top",
		position = {
			0,
			24,
			200,
		},
	},
	top_left = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		position = {
			24,
			24,
			200,
		},
	},
	left_center = {
		horizontal_alignment = "left",
		vertical_alignment = "center",
		position = {
			24,
			0,
			200,
		},
	},
}

local DEFAULT_PRESET_BY_SETTING = {
	mission_board_overlay_position = "top_center",
	expedition_overlay_position = "top_center",
	havoc_overlay_position = "top_center",
}

local spliced_node_by_setting = {}

mod.mission_overlay_blueprint.apply_position = function (setting_id)
	local node = spliced_node_by_setting[setting_id]

	if not node then
		return
	end

	local preset = mod.mission_overlay_blueprint.POSITION_PRESETS[mod:get(setting_id)] or mod.mission_overlay_blueprint.POSITION_PRESETS[DEFAULT_PRESET_BY_SETTING[setting_id]]

	if not preset then
		return
	end

	node.horizontal_alignment = preset.horizontal_alignment
	node.vertical_alignment = preset.vertical_alignment
	node.position = preset.position
end

local spliced_node_by_height_setting = {}

mod.mission_overlay_blueprint.apply_height = function (height_setting_id)
	local node = spliced_node_by_height_setting[height_setting_id]

	if not node then
		return
	end

	node.size[2] = mod.mission_overlay_blueprint.resolve_height_px(height_setting_id)
end

mod.mission_overlay_blueprint.register_height_node = function (height_setting_id, node)
	spliced_node_by_height_setting[height_setting_id] = node

	mod.mission_overlay_blueprint.apply_height(height_setting_id)
end

mod.mission_overlay_blueprint.build_overlay_node = function (parent_node_name, horizontal_alignment, vertical_alignment, position, height_px)
	return {
		parent = parent_node_name,
		horizontal_alignment = horizontal_alignment,
		vertical_alignment = vertical_alignment,
		size = {
			OVERLAY_WIDTH,
			height_px or ((mod.mission_overlay_blueprint.DEFAULT_HEIGHT_PERCENT / 100) * REFERENCE_HEIGHT),
		},
		position = position,
	}
end

local function splice_overlay_scenegraph(require_path, horizontal_alignment, vertical_alignment, position, setting_id, height_setting_id, count_panel_scenegraph_id, count_panel_widget_name, count_panel_node)
	mod:hook_require(require_path, function (view_defs)
		local scenegraph = view_defs.scenegraph_definition

		if not scenegraph or not scenegraph.canvas then
			mod:error("(mission_overlay_blueprint) canvas scenegraph node not found in %s -- penance overlay disabled", require_path)

			return
		end

		local node = mod.mission_overlay_blueprint.build_overlay_node("canvas", horizontal_alignment, vertical_alignment, position, mod.mission_overlay_blueprint.resolve_height_px(height_setting_id))

		scenegraph[mod.mission_overlay_blueprint.SCENEGRAPH_ID] = node

		if setting_id then
			spliced_node_by_setting[setting_id] = node

			mod.mission_overlay_blueprint.apply_position(setting_id)
		end

		mod.mission_overlay_blueprint.register_height_node(height_setting_id, node)

		if count_panel_scenegraph_id then

scenegraph[count_panel_scenegraph_id] = table.clone(count_panel_node)

view_defs.widget_definitions[count_panel_widget_name] = mod.mission_count_widget.build_widget_definition(mod.mission_count_widget.PANEL_WIDTH, mod.mission_count_widget.PANEL_HEIGHT, count_panel_scenegraph_id)
		end
	end)
end

splice_overlay_scenegraph("scripts/ui/views/mission_board_view/mission_board_view_definitions", "center", "top", {
	0,
	24,
	200,
}, "mission_board_overlay_position", "mission_board_panel_height_percent")

splice_overlay_scenegraph("scripts/ui/views/expedition_view/expedition_view_definitions", "center", "top", {
	0,
	24,
	200,
}, "expedition_overlay_position", "expedition_panel_height_percent")

splice_overlay_scenegraph("scripts/ui/views/havoc_play_view/havoc_play_view_definitions", "center", "top", {
	0,
	24,
	200,
}, "havoc_overlay_position", "havoc_panel_height_percent", mod.mission_count_widget.HAVOC_SCENEGRAPH_ID, mod.mission_count_widget.HAVOC_WIDGET_NAME, mod.mission_count_widget.HAVOC_COUNT_NODE)

splice_overlay_scenegraph("scripts/ui/views/horde_play_view/horde_play_view_definitions", "right", "center", {
	-165,
	0,
	200,
}, nil, "horde_panel_height_percent", mod.mission_count_widget.HORDE_SCENEGRAPH_ID, mod.mission_count_widget.HORDE_WIDGET_NAME, mod.mission_count_widget.HORDE_COUNT_NODE)

local function build_row_blueprint(native_icon_and_name)

local pass_template = mod.tooltip_blueprint.filter_to_known_icon_and_name_passes(
		table.clone(native_icon_and_name.pass_template)
	)

for i = 1, #pass_template do
		local pass = pass_template[i]

		if pass.style_id == "text" then
			pass.style.text_vertical_alignment = "top"
			pass.style.vertical_alignment = "top"

pass.style.text_color = Color.white(255, true)

pass.style.size_addition[1] = pass.style.size_addition[1] - PROGRESS_COLUMN_WIDTH
		end
	end

	table.insert(pass_template, 1, {
		pass_type = "rect",
		style_id = "row_background",
		style = {
			color = {
				ROW_BACKGROUND_ALPHA,
				BACKGROUND_RED,
				BACKGROUND_GREEN,
				BACKGROUND_BLUE,
			},
			offset = {
				0,
				0,
				0,
			},
		},
	})

	pass_template[#pass_template + 1] = {
		pass_type = "text",
		style_id = "description",
		value_id = "description_text",
		style = {
			font_size = 13,
			horizontal_alignment = "left",
			text_horizontal_alignment = "left",
			text_vertical_alignment = "top",
			vertical_alignment = "top",

offset = {
				TEXT_X_OFFSET,
				NAME_LINE_HEIGHT + NAME_DESCRIPTION_GAP,
				4,
			},
			size = {
				nil,
				ROW_HEIGHT - (NAME_LINE_HEIGHT + NAME_DESCRIPTION_GAP),
			},
			size_addition = {
				-(TEXT_X_OFFSET + PROGRESS_COLUMN_WIDTH + PROGRESS_RIGHT_PADDING),
				0,
			},
			text_color = Color.terminal_text_body(200, true),
		},
	}

	pass_template[#pass_template + 1] = {
		pass_type = "text",
		style_id = "progress",
		value_id = "progress_text",
		style = {
			font_size = 16,
			horizontal_alignment = "right",
			text_horizontal_alignment = "right",
			text_vertical_alignment = "center",
			vertical_alignment = "center",
			offset = {
				-PROGRESS_RIGHT_PADDING,
				0,
				4,
			},
			size = {
				PROGRESS_COLUMN_WIDTH,
				ROW_HEIGHT,
			},
			text_color = Color.terminal_text_header(200, true),
		},
	}

pass_template[#pass_template + 1] = {
		pass_type = "texture",
		style_id = "tracked_bookmark",
		value = "content/ui/materials/icons/generic/bookmark",
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			scale_to_material = true,
			color = Color.terminal_corner_selected(255, true),
			size = {
				TRACKED_BOOKMARK_SIZE,
				TRACKED_BOOKMARK_SIZE,
			},
			offset = {
				ICON_LEFT_OFFSET + ICON_SIZE - TRACKED_BOOKMARK_SIZE + CORNER_BADGE_OVERHANG,
				0,
				8,
			},
		},
		visibility_function = function (content, style)
			return content.tracked
		end,
	}

pass_template[#pass_template + 1] = {
		pass_type = "texture",
		style_id = "reward_type_icon",
		value = "content/ui/materials/base/ui_default_base",
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			material_values = {},
			color = Color.terminal_text_body(255, true),
			size = {
				REWARD_ICON_SIZE,
				REWARD_ICON_SIZE,
			},
			offset = {
				ICON_LEFT_OFFSET + ICON_SIZE - REWARD_ICON_SIZE + CORNER_BADGE_OVERHANG,
				0,
				8,
			},
		},
		visibility_function = function (content, style)
			return style.material_values.texture_map
		end,
	}

	local native_init = native_icon_and_name.init
	local blueprint = table.clone(native_icon_and_name)

	blueprint.pass_template = pass_template
	blueprint.size = {
		native_icon_and_name.size[1],
		ROW_HEIGHT,
	}
	blueprint.size_function = function (parent, element, ui_renderer)
		local size = element.size

		return size and {
			size[1] or native_icon_and_name.size[1],
			size[2] or ROW_HEIGHT,
		} or {
			native_icon_and_name.size[1],
			ROW_HEIGHT,
		}
	end

blueprint.init = function (parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
		native_init(parent, widget, element, callback_name, secondary_callback_name, ui_renderer)

		local style = widget.style
		local content = widget.content
		local name_style = style.text
		local description_style = style.description
		local description_text = element.description_text or ""

		content.description_text = description_text
		content.progress_text = element.progress_text or ""
		content.tracked = element.tracked or false
		style.reward_type_icon.material_values.texture_map = element.reward_icon_texture or nil

		local size = content.size

		if size then
			local size_addition = description_style.size_addition
			local wrap_width = size[1] + (size_addition and size_addition[1] or 0)
			local rows = Text.word_wrap(ui_renderer, description_text, description_style, wrap_width)
			local line_count = math.max(#rows, 1)
			local text_block_height = NAME_LINE_HEIGHT + NAME_DESCRIPTION_GAP + line_count * DESCRIPTION_LINE_HEIGHT
			local row_height = math.max(ROW_HEIGHT, text_block_height + 2 * TEXT_VERTICAL_PADDING)

			size[2] = row_height
			style.progress.size[2] = row_height

local icon_top = (row_height - ICON_SIZE) / 2
			local text_block_top = (row_height - text_block_height) / 2

			style.texture.offset[2] = icon_top

style.outer_shadow.offset[2] = icon_top - 3
			style.complete_sign.offset[2] = icon_top
			style.tracked_bookmark.offset[2] = icon_top - CORNER_BADGE_OVERHANG
			style.reward_type_icon.offset[2] = icon_top + ICON_SIZE - REWARD_ICON_SIZE + CORNER_BADGE_OVERHANG
			name_style.offset[2] = text_block_top
			description_style.offset[2] = text_block_top + NAME_LINE_HEIGHT + NAME_DESCRIPTION_GAP
			description_style.size[2] = row_height - description_style.offset[2]
		end
	end

	return blueprint
end

local function build_group_header_blueprint()
	return {
		size = {
			mod.mission_overlay_blueprint.WIDTH,
			mod.mission_overlay_blueprint.GROUP_HEADER_HEIGHT,
		},
		pass_template = {
			{
				pass_type = "rect",
				style_id = "header_background",
				style = {
					color = {
						PADDING_BACKGROUND_ALPHA,
						HEADER_BACKGROUND_RED,
						HEADER_BACKGROUND_GREEN,
						HEADER_BACKGROUND_BLUE,
					},
					offset = {
						0,
						0,
						0,
					},
				},
			},
			{
				pass_type = "text",
				style_id = "text",
				value_id = "text",
				style = {
					font_size = 18,
					horizontal_alignment = "left",
					text_horizontal_alignment = "left",
					vertical_alignment = "center",
					text_vertical_alignment = "center",
					text_color = Color.terminal_text_header(255, true),

offset = {
						ICON_LEFT_OFFSET,
						0,
						4,
					},
				},
			},
		},
		init = function (parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
			widget.content.text = element.text or ""
		end,
	}
end

local function build_padding_blueprint()
	return {
		size = {
			mod.mission_overlay_blueprint.WIDTH,
			mod.mission_overlay_blueprint.PADDING_ROW_HEIGHT,
		},

size_function = function (parent, element, ui_renderer)
			local size = element.size

			return size and {
				size[1] or mod.mission_overlay_blueprint.WIDTH,
				size[2] or mod.mission_overlay_blueprint.PADDING_ROW_HEIGHT,
			} or {
				mod.mission_overlay_blueprint.WIDTH,
				mod.mission_overlay_blueprint.PADDING_ROW_HEIGHT,
			}
		end,
		pass_template = {
			{
				pass_type = "rect",
				style_id = "padding_background",
				style = {
					color = {
						PADDING_BACKGROUND_ALPHA,
						BACKGROUND_RED,
						BACKGROUND_GREEN,
						BACKGROUND_BLUE,
					},
					offset = {
						0,
						0,
						0,
					},
				},
			},
		},
	}
end

mod.mission_overlay_blueprint.build_grid_blueprints = function ()
	local ok, PenanceOverviewViewBlueprints = pcall(require, "scripts/ui/views/penance_overview_view/penance_overview_view_blueprints")
	local native_icon_and_name = ok and PenanceOverviewViewBlueprints.tooltip_penance_icon_and_name

	if not native_icon_and_name then
		mod:error("(mission_overlay_blueprint) tooltip_penance_icon_and_name blueprint not found -- penance overlay rows disabled")

		return {
			[mod.mission_overlay_blueprint.GROUP_HEADER_WIDGET_TYPE] = build_group_header_blueprint(),
			[mod.mission_overlay_blueprint.PADDING_WIDGET_TYPE] = build_padding_blueprint(),
		}
	end

	return {
		[mod.mission_overlay_blueprint.WIDGET_TYPE] = build_row_blueprint(native_icon_and_name),
		[mod.mission_overlay_blueprint.GROUP_HEADER_WIDGET_TYPE] = build_group_header_blueprint(),
		[mod.mission_overlay_blueprint.PADDING_WIDGET_TYPE] = build_padding_blueprint(),
	}
end
