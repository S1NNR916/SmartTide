local mod = get_mod("MissionBrief")

local TacOverlaySettings = require("scripts/ui/hud/elements/tactical_overlay/hud_element_tactical_overlay_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")

local background_color = Color.black(255, true)
local background_padding = 100
local size_panel = { nil, 400 }
local size_info = { nil, 150 }

mod.update_sizes = function(width)
    width = tonumber(width) or 500
    size_panel[1] = width
    size_info[1] = width
end
mod.update_sizes(mod:get("panel_width") or 500)

mod.update_bg_color = function(alpha)
    alpha = tonumber(alpha) or 255
    if alpha < 0 then
        alpha = 0
    elseif alpha > 255 then
        alpha = 255
    end
    background_color[1] = alpha
end
mod.update_bg_color(mod:get("panel_alpha") or 255)

mod:hook_require("scripts/ui/views/mission_intro_view/mission_intro_view_definitions", function(view_defs)
    if not view_defs or not view_defs.scenegraph_definition or not view_defs.widget_definitions then
        return
    end

    local scenegraph = view_defs.scenegraph_definition
    scenegraph.screen = UIWorkspaceSettings.screen
    scenegraph.left_panel = {
        parent = "screen",
        horizontal_alignment = "left",
        vertical_alignment = "top",
        size = size_panel,
        position = { 0, 0, 0 },
    }
    scenegraph.mission_info_panel = {
        parent = "left_panel",
        horizontal_alignment = "left",
        vertical_alignment = "top",
        size = size_info,
        position = { 25, -25, 1 },
    }
    scenegraph.difficulty_panel = {
        parent = "left_panel",
        horizontal_alignment = "left",
        vertical_alignment = "top",
        size = size_info,
        position = { 25, 125, 1 },
    }
    scenegraph.modifiers_info_panel = {
        parent = "left_panel",
        horizontal_alignment = "left",
        vertical_alignment = "top",
        size = size_info,
        position = { 25, 215, 1 },
    }

    local widget = view_defs.widget_definitions

    widget.mb_left_background = UIWidget.create_definition({
        {
            pass_type = "texture_uv",
            style_id = "fade",
            value = "content/ui/materials/hud/backgrounds/fade_horizontal",
            style = {
                color = background_color,
                offset = { 0, 0, -3 },
                uvs = { { 0, 0 }, { 1, 1 } },
                size_addition = { background_padding, 0 },
            },
        },
    }, "left_panel")

    widget.danger_info = UIWidget.create_definition({
        {
            pass_type = "text",
            value_id = "difficulty_name",
            style = {
                horizontal_alignment = "center",
                text_horizontal_alignment = "left",
                text_vertical_alignment = "top",
                vertical_alignment = "bottom",
                offset = { 75, 18, 10 },
                text_color = { 255, 169, 191, 153 },
            },
        },
        {
            pass_type = "texture",
            value = "content/ui/materials/buttons/rhombus",
            style = {
                horizontal_alignment = "left",
                vertical_alignment = "top",
                color = { 255, 169, 191, 153 },
                offset = { 0, -3, 5 },
                size = { 72.8, 72.8 },
            },
        },
        {
            pass_type = "texture",
            style_id = "difficulty_icon",
            value = "content/ui/materials/icons/difficulty/difficulty_skull_uprising",
            value_id = "difficulty_icon",
            style = {
                horizontal_alignment = "left",
                vertical_alignment = "top",
                color = Color.white(255, true),
                offset = { 5.6, 2, 7 },
                size = { 61.6, 61.6 },
            },
        },
    }, "difficulty_panel", nil, nil, TacOverlaySettings.styles.difficulty)

    widget.mission_info = UIWidget.create_definition({
        {
            pass_type = "texture",
            value = "content/ui/materials/icons/generic/danger",
            value_id = "icon",
            style = {
                horizontal_alignment = "left",
                vertical_alignment = "center",
                color = Color.terminal_text_header(255, true),
                offset = { 0, 10, 2 },
                size = { 60, 60 },
            },
        },
        {
            pass_type = "text",
            style_id = "mission_name",
            value_id = "mission_name",
            style = {
                font_size = 34,
                horizontal_alignment = "left",
                text_horizontal_alignment = "left",
                text_vertical_alignment = "top",
                vertical_alignment = "center",
                offset = { 75, 0, 10 },
                size = { nil, 50 },
                size_addition = { 100, 0 },
                text_color = { 255, 169, 191, 153 },
            },
        },
        {
            pass_type = "text",
            style_id = "mission_type",
            value_id = "mission_type",
            style = {
                horizontal_alignment = "center",
                text_horizontal_alignment = "left",
                text_vertical_alignment = "top",
                vertical_alignment = "bottom",
                offset = { 75, 0, 10 },
                size = { nil, 60 },
                text_color = { 255, 169, 191, 153 },
            },
        },
    }, "mission_info_panel")

    widget.havoc_rank_info = UIWidget.create_definition({
        {
            pass_type = "texture",
            value = "content/ui/materials/icons/generic/havoc",
            style = {
                horizontal_alignment = "left",
                vertical_alignment = "top",
                color = { 255, 169, 191, 153 },
                offset = { 5, 5, 2 },
                size = { 50, 50 },
            },
        },
        {
            pass_type = "text",
            value_id = "havoc_rank",
            style = {
                font_size = 34,
                horizontal_alignment = "left",
                text_horizontal_alignment = "left",
                text_vertical_alignment = "top",
                vertical_alignment = "center",
                offset = { 75, 10, 2 },
                text_color = { 255, 169, 191, 153 },
            },
        },
    }, "difficulty_panel")

    local function modifier_icon(idx)
        return {
            pass_type = "texture",
            style_id = "icon_0" .. idx,
            value_id = "icon_0" .. idx,
            value = "content/ui/materials/icons/generic/danger",
            style = {
                horizontal_alignment = "left",
                vertical_alignment = "top",
                color = Color.golden_rod(255, true),
                offset = { 10, 0, 2 },
                size = { 40, 40 },
            },
        }
    end

    local function modifier_name(idx)
        return {
            pass_type = "text",
            style_id = "modifier_name_0" .. idx,
            value_id = "modifier_name_0" .. idx,
            style = {
                horizontal_alignment = "left",
                text_horizontal_alignment = "left",
                text_vertical_alignment = "center",
                vertical_alignment = "top",
                offset = { 60, 0, 10 },
                size = { nil, 40 },
                text_color = Color.golden_rod(255, true),
            },
        }
    end

    local function modifier_desc(idx)
        return {
            pass_type = "text",
            style_id = "modifier_description_0" .. idx,
            value_id = "modifier_description_0" .. idx,
            style = {
                font_size = 22,
                horizontal_alignment = "left",
                text_horizontal_alignment = "left",
                text_vertical_alignment = "top",
                vertical_alignment = "top",
                offset = { 65, 40, 10 },
                size = { nil, 25 },
                text_color = { 255, 169, 191, 153 },
            },
        }
    end

    widget.modifiers_info = UIWidget.create_definition({
        modifier_icon(1), modifier_icon(2), modifier_icon(3), modifier_icon(4),
        modifier_name(1), modifier_name(2), modifier_name(3), modifier_name(4),
        modifier_desc(1), modifier_desc(2), modifier_desc(3), modifier_desc(4),
    }, "modifiers_info_panel")
end)
