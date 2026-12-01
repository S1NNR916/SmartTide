local mod = get_mod("PenanceAdvisor")

local Colors = require("scripts/utilities/ui/colors")
local PenanceOverviewViewSettings = require("scripts/ui/views/penance_overview_view/penance_overview_view_settings")
local Text = require("scripts/utilities/ui/text")

mod.tooltip_blueprint = mod.tooltip_blueprint or {}

mod.tooltip_blueprint.LINK_ROW_WIDGET_TYPE = "penance_advisor_link_row"

mod.tooltip_blueprint.ICON_SCORE_REWARD_WIDGET_TYPE = "penance_advisor_icon_score_reward"
mod.tooltip_blueprint.ICON_SCORE_WIDGET_TYPE = "penance_advisor_icon_score"

mod.tooltip_blueprint.BODY_WIDGET_TYPE = "penance_advisor_body"

mod.tooltip_blueprint.SECTION_HEADER_WIDGET_TYPE = "penance_advisor_section_header"

local ACHIEVEMENT_ICON_SIZE = 100

local ACHIEVEMENT_ICON_SHADOW_SIZE = ACHIEVEMENT_ICON_SIZE * (136 / 120)
local REWARD_ICON_SIZE = 100
local ELEMENT_PADDING = 30
local SCORE_BLOCK_WIDTH = 90

local function build_achievement_icon_passes(native_icon_pass_template, x)
	local texture_pass = table.clone(native_icon_pass_template[1])
	local shadow_pass = table.clone(native_icon_pass_template[2])

	texture_pass.style_id = "achievement_icon_texture"
	texture_pass.style.size = { ACHIEVEMENT_ICON_SIZE, ACHIEVEMENT_ICON_SIZE }
	texture_pass.style.offset[1] = x

texture_pass.style.vertical_alignment = "center"

	shadow_pass.style_id = "achievement_icon_shadow"
	shadow_pass.style.size = { ACHIEVEMENT_ICON_SHADOW_SIZE, ACHIEVEMENT_ICON_SHADOW_SIZE }
	shadow_pass.style.offset[1] = x

	return texture_pass, shadow_pass
end

local function apply_achievement_icon(widget, element)
	local style = widget.style
	local texture = element.achievement_texture

	if texture then
		style.achievement_icon_texture.material_values.icon = texture
	end

	if not element.completed and not element.can_claim then
		local color = style.achievement_icon_texture.color

		color[2] = color[2] * 0.5
		color[3] = color[3] * 0.5
		color[4] = color[4] * 0.5
	end

	local family_index = element.family_index

	if family_index then
		local number_texture = PenanceOverviewViewSettings.roman_numeral_texture_array[family_index]

		if number_texture then
			style.achievement_icon_texture.material_values.icon_number = number_texture
		end
	end
end

local function reposition_passes(pass_template, style_ids, x)
	for i = 1, #pass_template do
		local pass = pass_template[i]

		if style_ids[pass.style_id] then
			pass.style.offset[1] = x
		end
	end
end

local COMPLETED_BADGE_OFFSET_X = -20
local COMPLETED_BADGE_OFFSET_Y = 10
local COMPLETED_BADGE_Z = 20

local function build_completed_badge_pass(native_completed_pass_template)
	local text_pass = table.clone(native_completed_pass_template[2])

	text_pass.style.offset = { COMPLETED_BADGE_OFFSET_X, COMPLETED_BADGE_OFFSET_Y, COMPLETED_BADGE_Z }

	return text_pass
end

local function apply_completed_content(widget, element)
	widget.content.completed = element.completed
end

local REWARD_ICON_STYLE_IDS = {
	icon_background = true,
	icon_background_gradient = true,
	icon = true,
	outer_shadow = true,
	frame = true,
}
local SCORE_TEXT_STYLE_IDS = {
	reward_emblem = true,
	reward_score = true,
}

local function build_icon_score_reward_blueprint(native_icon, native_reward, native_completed)
	local total_width = ACHIEVEMENT_ICON_SIZE + ELEMENT_PADDING + SCORE_BLOCK_WIDTH + ELEMENT_PADDING + REWARD_ICON_SIZE
	local left_edge = -total_width * 0.5
	local achievement_icon_x = left_edge + ACHIEVEMENT_ICON_SIZE * 0.5
	local score_x = left_edge + ACHIEVEMENT_ICON_SIZE + ELEMENT_PADDING + SCORE_BLOCK_WIDTH * 0.5
	local reward_icon_x = left_edge + ACHIEVEMENT_ICON_SIZE + ELEMENT_PADDING + SCORE_BLOCK_WIDTH + ELEMENT_PADDING + REWARD_ICON_SIZE * 0.5

	local pass_template = table.clone(native_reward.pass_template)

	reposition_passes(pass_template, REWARD_ICON_STYLE_IDS, reward_icon_x)
	reposition_passes(pass_template, SCORE_TEXT_STYLE_IDS, score_x)

	local achievement_texture_pass, achievement_shadow_pass = build_achievement_icon_passes(native_icon.pass_template, achievement_icon_x)

	table.insert(pass_template, 1, achievement_shadow_pass)
	table.insert(pass_template, 1, achievement_texture_pass)

	if native_completed then
		pass_template[#pass_template + 1] = build_completed_badge_pass(native_completed.pass_template)
	end

	local native_init = native_reward.init
	local blueprint = table.clone(native_reward)

	blueprint.pass_template = pass_template
	blueprint.init = function (parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
		mod:pcall(function ()
			native_init(parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
			apply_achievement_icon(widget, element)
			apply_completed_content(widget, element)
		end)
	end

	return blueprint
end

local function build_icon_score_blueprint(native_icon, native_score, native_completed)
	local total_width = ACHIEVEMENT_ICON_SIZE + ELEMENT_PADDING + SCORE_BLOCK_WIDTH
	local left_edge = -total_width * 0.5
	local achievement_icon_x = left_edge + ACHIEVEMENT_ICON_SIZE * 0.5
	local score_x = left_edge + ACHIEVEMENT_ICON_SIZE + ELEMENT_PADDING + SCORE_BLOCK_WIDTH * 0.5

	local pass_template = table.clone(native_score.pass_template)

	reposition_passes(pass_template, SCORE_TEXT_STYLE_IDS, score_x)

	local achievement_texture_pass, achievement_shadow_pass = build_achievement_icon_passes(native_icon.pass_template, achievement_icon_x)

	table.insert(pass_template, 1, achievement_shadow_pass)
	table.insert(pass_template, 1, achievement_texture_pass)

	if native_completed then
		pass_template[#pass_template + 1] = build_completed_badge_pass(native_completed.pass_template)
	end

	local native_init = native_score.init
	local blueprint = table.clone(native_score)

	blueprint.pass_template = pass_template
	blueprint.init = function (parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
		mod:pcall(function ()
			native_init(parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
			apply_achievement_icon(widget, element)
			apply_completed_content(widget, element)
		end)
	end

	return blueprint
end

local function link_row_text_hover_change_function(content, style)
	local hotspot = content.hotspot
	local progress = hotspot.anim_hover_progress or 0

	Colors.color_lerp(style.default_color, style.hover_color, progress, style.text_color)
end

local LINK_ROW_TEXT_HOVER_COLOR = Color.terminal_text_header_selected(255, true)

local KNOWN_ICON_AND_NAME_STYLE_IDS = {
	texture = true,
	outer_shadow = true,
	complete_sign = true,
	text = true,
}

local function filter_to_known_icon_and_name_passes(pass_template)
	local filtered = {}

	for i = 1, #pass_template do
		local pass = pass_template[i]

		if KNOWN_ICON_AND_NAME_STYLE_IDS[pass.style_id] then
			filtered[#filtered + 1] = pass
		end
	end

	return filtered
end

mod.tooltip_blueprint.filter_to_known_icon_and_name_passes = filter_to_known_icon_and_name_passes

local function apply_link_row_hover_style(pass_template)
	for i = 1, #pass_template do
		local pass = pass_template[i]

		if pass.style_id == "text" then
			pass.style.default_color = table.clone(pass.style.text_color)
			pass.style.hover_color = LINK_ROW_TEXT_HOVER_COLOR
			pass.change_function = link_row_text_hover_change_function

			break
		end
	end
end

local BODY_LINE_HEIGHT = 24
local BODY_TOP_PADDING = 0
local BODY_BOTTOM_PADDING = 0

local function build_tight_body_blueprint(native_body)
	local pass_template = table.clone(native_body.pass_template)

	for i = 1, #pass_template do
		local pass = pass_template[i]

		if pass.style_id == "text" then
			pass.style.text_vertical_alignment = "top"
			pass.style.offset[2] = (pass.style.offset[2] or 0) + BODY_TOP_PADDING

			break
		end
	end

	local native_init = native_body.init
	local blueprint = table.clone(native_body)

	blueprint.pass_template = pass_template
	blueprint.init = function (parent, widget, element, callback_name, secondary_callback_name, ui_renderer)
		mod:pcall(function ()
			native_init(parent, widget, element, callback_name, secondary_callback_name, ui_renderer)

			local content = widget.content
			local text_style = widget.style.text
			local size = content.size
			local text = content.text

			if size and text and text_style then
				local size_addition = text_style.size_addition
				local wrap_width = size[1] + (size_addition and size_addition[1] or 0)
				local rows = Text.word_wrap(ui_renderer, text, text_style, wrap_width)
				local line_count = math.max(#rows, 1)

				size[2] = line_count * BODY_LINE_HEIGHT + BODY_TOP_PADDING + BODY_BOTTOM_PADDING
			end
		end)
	end

	return blueprint
end

local DEFAULT_SECTION_HEADER_LEFT_PADDING = 15

local function build_section_header_blueprint(tight_body_blueprint, left_padding)
	local pass_template = table.clone(tight_body_blueprint.pass_template)

	for i = 1, #pass_template do
		local pass = pass_template[i]

		if pass.style_id == "text" then
			pass.style.horizontal_alignment = "left"
			pass.style.text_horizontal_alignment = "left"
			pass.style.offset[1] = (pass.style.offset[1] or 0) + left_padding

			break
		end
	end

	local blueprint = table.clone(tight_body_blueprint)

	blueprint.pass_template = pass_template

	return blueprint
end

mod:hook_require("scripts/ui/views/penance_overview_view/penance_overview_view_blueprints", function (grid_blueprints)
	local native_blueprint = grid_blueprints.tooltip_penance_icon_and_name
	local section_header_left_padding = DEFAULT_SECTION_HEADER_LEFT_PADDING

	if native_blueprint then

for i = 1, #native_blueprint.pass_template do
			local native_pass = native_blueprint.pass_template[i]

			if native_pass.style_id == "texture" then
				section_header_left_padding = native_pass.style.offset[1]

				break
			end
		end

		local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")

local hotspot_pass = table.clone(ButtonPassTemplates.tab_menu_button[1])
		local pass_template = filter_to_known_icon_and_name_passes(table.clone(native_blueprint.pass_template))

		table.insert(pass_template, 1, hotspot_pass)
		apply_link_row_hover_style(pass_template)

		local native_init = native_blueprint.init
		local blueprint = table.clone(native_blueprint)

		blueprint.pass_template = pass_template

blueprint.init = function (grid, widget, element, callback_name, secondary_callback_name, ui_renderer)
			mod:pcall(function ()
				native_init(grid, widget, element, callback_name, secondary_callback_name, ui_renderer)

				widget.content.hotspot.pressed_callback = function ()
					mod:pcall(mod.navigation.navigate_to_achievement, grid:parent(), element.achievement_id)
				end
			end)
		end

		grid_blueprints[mod.tooltip_blueprint.LINK_ROW_WIDGET_TYPE] = blueprint
	else
		mod:error("(tooltip_blueprint) tooltip_penance_icon_and_name blueprint not found -- link rows disabled")
	end

	local native_icon = grid_blueprints.tooltip_penance_icon
	local native_score_and_reward = grid_blueprints.tooltip_penance_score_and_reward
	local native_score = grid_blueprints.tooltip_penance_reward

local native_completed = grid_blueprints.tooltip_penance_completed

	if not native_completed then
		mod:error("(tooltip_blueprint) tooltip_penance_completed not found -- completed badge disabled")
	end

	if native_icon and native_score_and_reward then
		grid_blueprints[mod.tooltip_blueprint.ICON_SCORE_REWARD_WIDGET_TYPE] = build_icon_score_reward_blueprint(native_icon, native_score_and_reward, native_completed)
	else
		mod:error("(tooltip_blueprint) tooltip_penance_icon or tooltip_penance_score_and_reward not found -- combined icon/score/reward row disabled")
	end

	if native_icon and native_score then
		grid_blueprints[mod.tooltip_blueprint.ICON_SCORE_WIDGET_TYPE] = build_icon_score_blueprint(native_icon, native_score, native_completed)
	else
		mod:error("(tooltip_blueprint) tooltip_penance_icon or tooltip_penance_reward not found -- combined icon/score row disabled")
	end

	local native_body = grid_blueprints.tooltip_penance_body

	if native_body then
		local tight_body_blueprint = build_tight_body_blueprint(native_body)

		grid_blueprints[mod.tooltip_blueprint.BODY_WIDGET_TYPE] = tight_body_blueprint
		grid_blueprints[mod.tooltip_blueprint.SECTION_HEADER_WIDGET_TYPE] = build_section_header_blueprint(tight_body_blueprint, section_header_left_padding)
	else
		mod:error("(tooltip_blueprint) tooltip_penance_body not found -- tightened body/section-header rows disabled")
	end
end)
