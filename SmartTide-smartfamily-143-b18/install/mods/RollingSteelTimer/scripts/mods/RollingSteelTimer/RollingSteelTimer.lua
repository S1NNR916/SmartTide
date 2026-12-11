local mod = get_mod("RollingSteelTimer")
local dmf = get_mod("DMF")

-- RollingSteelTimer 1.0.1
-- Modpack policy:
--   * hidden from Mod Options; no user-facing settings
--   * adds only a small timer widget to the native mission objective feed
--   * never replaces HudElementMissionObjectiveFeed._update_widgets
--   * post-call hook only: vanilla HUD update remains authoritative
--   * fail closed after game updates: missing/changed objective data hides the timer

local MOD_NAME = "RollingSteelTimer"
local DEFINITIONS_PATH = "scripts/ui/hud/elements/mission_objective_feed/hud_element_mission_objective_feed_definitions"
local FEED_PATH = "scripts/ui/hud/elements/mission_objective_feed/hud_element_mission_objective_feed"
local SETTINGS_PATH = "scripts/ui/hud/elements/mission_objective_feed/hud_element_mission_objective_feed_settings"

local OBJECTIVE_REACH = "objective_flash_train_reach_locomotive"
local OBJECTIVE_ALERT = "objective_flash_train_alert"
local FINAL_ALERT_SECONDS = 30

local WIDGET_BACKGROUND = "rolling_steel_timer_background"
local WIDGET_TEXT = "rolling_steel_timer_text"

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UISettings = require("scripts/settings/ui/ui_settings")

local ok_settings, FeedSettings = pcall(require, SETTINGS_PATH)

local function hide_self_from_options_data()
    local blocks = dmf and dmf.options_widgets_data or nil

    if type(blocks) ~= "table" then
        return
    end

    for i = #blocks, 1, -1 do
        local header = blocks[i] and blocks[i][1]

        if header and header.mod_name == MOD_NAME then
            table.remove(blocks, i)
        end
    end
end

-- Preserve wrappers installed by CleanModMenu / other helpers.
if dmf and type(dmf.initialize_dmf_options_view) == "function" then
    local original_initialize_dmf_options_view = dmf.initialize_dmf_options_view

    dmf.initialize_dmf_options_view = function(...)
        hide_self_from_options_data()
        return original_initialize_dmf_options_view(...)
    end
end

local function clone_color(color)
    if type(color) ~= "table" then
        return { 255, 255, 255, 255 }
    end

    return {
        tonumber(color[1]) or 255,
        tonumber(color[2]) or 255,
        tonumber(color[3]) or 255,
        tonumber(color[4]) or 255,
    }
end

local NORMAL_COLOR = clone_color(Color.ui_terminal(255, true))

local function add_definitions(definitions)
    if type(definitions) ~= "table" then
        return
    end

    definitions.scenegraph_definition = definitions.scenegraph_definition or {}
    definitions.widget_definitions = definitions.widget_definitions or {}

    -- Idempotent: hook_require + an eager require may both reach this function.
    if definitions.widget_definitions[WIDGET_TEXT] then
        return
    end

    local text_style = table.clone(UIFontSettings.body)
    text_style.text_color = clone_color(NORMAL_COLOR)
    text_style.font_size = 57
    text_style.font_type = "proxima_nova_medium"
    text_style.text_vertical_alignment = "center"
    text_style.text_horizontal_alignment = "center"
    text_style.offset = { 0, 0, 2 }

    definitions.scenegraph_definition[WIDGET_BACKGROUND] = {
        horizontal_alignment = "right",
        parent = "background",
        vertical_alignment = "top",
        size = { 158, 57 },
        position = { -455, 5, 1 },
    }

    definitions.scenegraph_definition[WIDGET_TEXT] = {
        horizontal_alignment = "center",
        parent = WIDGET_BACKGROUND,
        vertical_alignment = "center",
        size = { 158, 57 },
        position = { 0, 0, 2 },
    }

    definitions.widget_definitions[WIDGET_TEXT] = UIWidget.create_definition({
        {
            pass_type = "text",
            value_id = "text",
            value = "00:00",
            style = text_style,
            visibility_function = function(content)
                return content.visible == true
            end,
        },
    }, WIDGET_TEXT, {
        visible = false,
        text = "00:00",
    })
end

mod:hook_require(DEFINITIONS_PATH, add_definitions)

-- If the definitions module is already loaded on this game build, patch the same
-- table immediately. Otherwise hook_require will do it when the HUD loads.
local ok_definitions, definitions = pcall(require, DEFINITIONS_PATH)
if ok_definitions then
    add_definitions(definitions)
end

local function objective_name(hud_objective)
    local name = hud_objective and hud_objective._objective_name
    return type(name) == "string" and name or ""
end

local function contains_token(text, token)
    return text ~= "" and string.find(text, token, 1, true) ~= nil
end

local function find_train_objective(feed)
    local objectives = feed and feed._hud_objectives_sorted

    if type(objectives) ~= "table" then
        return nil, nil
    end

    local reach_objective = nil

    for _, hud_objective in pairs(objectives) do
        local name = objective_name(hud_objective)

        -- Alert is authoritative if both objectives overlap during a transition.
        if contains_token(name, OBJECTIVE_ALERT) then
            return hud_objective, "alert"
        end

        if not reach_objective and contains_token(name, OBJECTIVE_REACH) then
            reach_objective = hud_objective
        end
    end

    if reach_objective then
        return reach_objective, "reach"
    end

    return nil, nil
end

local function numeric_progression(hud_objective)
    local progression = tonumber(hud_objective and hud_objective._progression)

    if progression then
        return math.clamp and math.clamp(progression, 0, 1) or math.max(0, math.min(1, progression))
    end

    if hud_objective and type(hud_objective.progression) == "function" then
        local ok, value = pcall(hud_objective.progression, hud_objective)
        value = ok and tonumber(value) or nil

        if value then
            return math.clamp and math.clamp(value, 0, 1) or math.max(0, math.min(1, value))
        end
    end

    return nil
end

local function objective_time_left(hud_objective, phase, dt)
    if not hud_objective then
        return nil
    end

    if phase == "alert" then
        local value = tonumber(hud_objective._time_left)

        if value == nil and type(hud_objective.time_left) == "function" then
            local ok, result = pcall(hud_objective.time_left, hud_objective, dt or 0)
            value = ok and tonumber(result) or nil
        end

        return value and math.max(0, value) or nil
    end

    if phase == "reach" then
        local max_counter = tonumber(hud_objective._max_counter_amount)
        local progression = numeric_progression(hud_objective)

        if not max_counter or max_counter <= 0 or progression == nil then
            return nil
        end

        -- Rolling Steel transitions from the main progress objective into the
        -- final 30-second alert objective. Include those 30 s so the timer is
        -- continuous instead of jumping from 00:00 back to 00:30.
        local completed_seconds = progression * max_counter
        return math.max(0, max_counter + FINAL_ALERT_SECONDS - completed_seconds)
    end

    return nil
end

local function digital_clock_text(seconds)
    local total_seconds = math.max(0, math.ceil(tonumber(seconds) or 0))
    local minutes = math.floor(total_seconds / 60)
    local secs = total_seconds % 60
    local plain = string.format("%02d:%02d", minutes, secs)
    local digital = UISettings and UISettings.digital_clock_numbers

    if type(digital) ~= "table" then
        return plain
    end

    local output = {}

    for i = 1, #plain do
        local char = plain:sub(i, i)
        local number = tonumber(char)

        if number ~= nil and digital[number] then
            output[#output + 1] = digital[number]
        else
            output[#output + 1] = char
        end
    end

    return table.concat(output)
end

local function objective_is_alert(hud_objective, phase)
    if phase == "alert" then
        return true
    end

    if hud_objective and type(hud_objective.state) == "function" then
        local ok, state = pcall(hud_objective.state, hud_objective)
        return ok and state == "alert"
    end

    return false
end

local function timer_color(t, is_alert)
    if not is_alert then
        return clone_color(NORMAL_COLOR)
    end

    local neutral = ok_settings
        and FeedSettings
        and FeedSettings.colors_by_category
        and FeedSettings.colors_by_category.default
        and FeedSettings.colors_by_category.default.bar
        or NORMAL_COLOR

    local lerp = math.sin((tonumber(t) or 0) * 10) / 2 + 0.5
    local lerp_fn = math.lerp or function(a, b, amount)
        return a + (b - a) * amount
    end

    return {
        255,
        lerp_fn(tonumber(neutral[2]) or 255, 255, lerp),
        lerp_fn(tonumber(neutral[3]) or 255, 151, lerp),
        lerp_fn(tonumber(neutral[4]) or 255, 29, lerp),
    }
end

local function set_timer_visible(feed, visible)
    local widgets = feed and feed._widgets_by_name

    if type(widgets) ~= "table" then
        return nil, nil
    end

    local text_widget = widgets[WIDGET_TEXT]

    if text_widget and text_widget.content then
        text_widget.content.visible = visible == true
    end

    return text_widget
end

local ok_feed, HudElementMissionObjectiveFeed = pcall(require, FEED_PATH)

if ok_feed and type(HudElementMissionObjectiveFeed) == "table" and type(HudElementMissionObjectiveFeed.update) == "function" then
    mod:hook_safe(HudElementMissionObjectiveFeed, "update", function(self, dt, t)
        local hud_objective, phase = find_train_objective(self)

        if not hud_objective then
            set_timer_visible(self, false)
            return
        end

        local seconds = objective_time_left(hud_objective, phase, dt)

        if seconds == nil then
            -- Future game build changed the objective payload: hide rather than
            -- risking stale/misleading time or replacing vanilla logic.
            set_timer_visible(self, false)
            return
        end

        local text_widget = set_timer_visible(self, true)

        if not text_widget or not text_widget.content then
            return
        end

        text_widget.content.text = digital_clock_text(seconds)

        local text_style = text_widget.style and text_widget.style.text
        if text_style then
            text_style.text_color = timer_color(t, objective_is_alert(hud_objective, phase))
        end
    end)
else
    mod:warning("RollingSteelTimer: mission objective feed hook unavailable; feature disabled for this game build.")
end

mod.on_all_mods_loaded = function()
    hide_self_from_options_data()
end
