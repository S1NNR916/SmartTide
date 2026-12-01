local mod = get_mod("MissionBrief")

local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")
local Danger = require("scripts/utilities/danger")
local ExpeditionMissionFlags = require("scripts/settings/expeditions/expedition_mission_flags")
local Havoc = require("scripts/utilities/havoc")
local Missions = require("scripts/settings/mission/mission_templates")
local MissionTypes = require("scripts/settings/mission/mission_types")
local MissionObjectiveTemplates = require("scripts/settings/mission_objective/mission_objective_templates")
local MutatorTemplates = require("scripts/settings/mutator/mutator_templates")
local UIRenderer = require("scripts/managers/ui/ui_renderer")
local UIFonts = require("scripts/managers/ui/ui_fonts")

mod:io_dofile("MissionBrief/scripts/mods/MissionBrief/ViewDefinitions")

local force_packages = {
    { path = "packages/ui/hud/tactical_overlay/tactical_overlay" },
    { path = "packages/ui/views/mission_board_view/mission_board_view" },
    { path = "packages/ui/views/expedition_view/expedition_view" },
}

local function load_packages()
    local package_manager = Managers and Managers.package
    if not package_manager then
        return
    end

    for _, package in ipairs(force_packages) do
        if not package.id then
            local ok, id = pcall(package_manager.load, package_manager, package.path, mod.name, nil, true)
            if ok then
                package.id = id
            else
                mod:warning("MissionBrief: package unavailable: %s", tostring(package.path))
            end
        end
    end
end
load_packages()

local function safe_localize(key, fallback)
    if type(key) ~= "string" or key == "" then
        return fallback or ""
    end

    local ok, value = pcall(Localize, key)
    if ok and type(value) == "string" and value ~= "" then
        return value
    end

    return fallback or ""
end

local function safe_upper(text)
    text = type(text) == "string" and text or ""
    if Utf8 and Utf8.upper then
        local ok, value = pcall(Utf8.upper, text)
        if ok and type(value) == "string" then
            return value
        end
    end
    return string.upper(text)
end

local function calc_text_height(renderer, style, text, size)
    if not renderer or not style or type(text) ~= "string" or text == "" then
        return 0
    end

    local ok, height = pcall(
        UIRenderer.text_height,
        renderer,
        text,
        style.font_type,
        style.font_size,
        size or { 500, 2000 },
        UIFonts.get_font_options_by_style(style)
    )

    return ok and tonumber(height) or 0
end

local function sanitize_icon(icon)
    return (icon == "content/ui/materials/icons/mission_types_pj/mission_type_event"
        or icon == "content/ui/materials/icons/mission_types/mission_type_event")
        and "content/ui/materials/icons/mission_types/mission_type_side"
        or icon
end

local function get_modifier_ui_data(id)
    local ui_info = MutatorTemplates[id] and MutatorTemplates[id].ui
    if ui_info and ui_info.icon and ui_info.display_name and ui_info.description then
        return ui_info
    end

    ui_info = CircumstanceTemplates[id] and CircumstanceTemplates[id].ui
    if ui_info and ui_info.icon and ui_info.display_name and ui_info.description then
        return ui_info
    end

    return nil
end

local function get_modifier_flag_desc(id)
    local expedition_flag = ExpeditionMissionFlags[id]
    return expedition_flag and expedition_flag.ui and expedition_flag.ui.display_string
end

local function view_is_current(view, generation)
    return generation == mod._intro_generation
        and view
        and view._widgets_by_name
        and view._definitions
        and view._definitions.widget_definitions
        and view._ui_renderer
end

local function update_modifiers_list(view, mission_modifiers)
    if not view or not view._widgets_by_name then
        return
    end

    local widgets = view._widgets_by_name
    local info_widget = widgets.modifiers_info
    local background_widget = widgets.mb_left_background
    if not info_widget or not background_widget then
        return
    end

    local modifiers_height = 0
    local num_displayed_modifiers = 0
    local max_num_modifiers = 4
    info_widget.visible = false

    if type(mission_modifiers) == "table" then
        local seen_modifiers = {}
        local mission_modifiers_data = {}
        local seen_flag_descriptions = {}
        local flag_aggregate_description = ""

        for i = 1, #mission_modifiers do
            local modifier_id = mission_modifiers[i]
            local modifier_ui_data = modifier_id ~= "default"
                and not seen_modifiers[modifier_id]
                and get_modifier_ui_data(modifier_id)
                or nil

            if modifier_ui_data then
                seen_modifiers[modifier_id] = true
                mission_modifiers_data[#mission_modifiers_data + 1] = {
                    icon = sanitize_icon(modifier_ui_data.icon),
                    name = safe_localize(modifier_ui_data.display_name),
                    description = safe_localize(modifier_ui_data.description),
                }
            else
                local flag_desc = get_modifier_flag_desc(modifier_id)
                if flag_desc and not seen_flag_descriptions[flag_desc] then
                    seen_flag_descriptions[flag_desc] = true
                    local localized = safe_localize(flag_desc)
                    if localized ~= "" then
                        flag_aggregate_description = flag_aggregate_description
                            .. (flag_aggregate_description == "" and "" or "\n\n")
                            .. localized
                    end
                end
            end
        end

        if flag_aggregate_description ~= "" then
            mission_modifiers_data[#mission_modifiers_data + 1] = {
                icon = "content/ui/materials/icons/circumstances/placeholder",
                name = safe_localize("loc_glossary_term_circumstance_hazard"),
                description = flag_aggregate_description,
            }
        end

        for i = 1, #mission_modifiers_data do
            local modifier_data = mission_modifiers_data[i]
            if modifier_data and modifier_data.name ~= "" then
                num_displayed_modifiers = num_displayed_modifiers + 1

                local content = info_widget.content
                local style = info_widget.style
                local icon_id = "icon_0" .. num_displayed_modifiers
                local name_id = "modifier_name_0" .. num_displayed_modifiers
                local description_id = "modifier_description_0" .. num_displayed_modifiers

                content[icon_id] = modifier_data.icon
                style[icon_id].offset[2] = modifiers_height

                content[name_id] = modifier_data.name
                style[name_id].offset[2] = modifiers_height

                modifiers_height = modifiers_height + 40

                content[description_id] = modifier_data.description
                style[description_id].offset[2] = modifiers_height
                modifiers_height = modifiers_height + calc_text_height(
                    view._ui_renderer,
                    view._definitions.widget_definitions.modifiers_info.style[description_id],
                    modifier_data.description
                )

                if num_displayed_modifiers >= max_num_modifiers then
                    break
                end
            end
        end
    end

    local show_mission = mod:get("show_mission") ~= false
    info_widget.visible = show_mission and num_displayed_modifiers > 0
    if num_displayed_modifiers > 0 then
        modifiers_height = modifiers_height + 25
    end

    for i = 1, max_num_modifiers do
        local visible = i <= num_displayed_modifiers
        local style = info_widget.style
        if style["icon_0" .. i] then style["icon_0" .. i].visible = visible end
        if style["modifier_name_0" .. i] then style["modifier_name_0" .. i].visible = visible end
        if style["modifier_description_0" .. i] then style["modifier_description_0" .. i].visible = visible end
    end

    if background_widget.style and background_widget.style.fade then
        background_widget.style.fade.size = { nil, 215 + modifiers_height }
    end
end

-- MissionIntroView does not draw these injected widgets through its own draw path,
-- so retain the original MissionBrief's minimal BaseView draw pass.
if CLASS and CLASS.MissionIntroView then
    if CLASS.MissionIntroView.draw then
        mod:hook_safe(CLASS.MissionIntroView, "draw", function(self, ...)
            if self.super and self.super.draw then
                self.super.draw(self, ...)
            end
        end)
    end

    if CLASS.MissionIntroView.on_enter then
        mod:hook_safe(CLASS.MissionIntroView, "on_enter", function(self)
        mod._intro_generation = (mod._intro_generation or 0) + 1
        local generation = mod._intro_generation

        local widgets = self._widgets_by_name
        if not widgets then
            return
        end

        if widgets.display then
            widgets.display.visible = false
        end

        self._pass_draw = true
        if self.set_render_scale then
            self:set_render_scale(mod:get("ui_scale") or 1.0)
        end

        local show_mission = mod:get("show_mission") ~= false
        if widgets.mb_left_background then widgets.mb_left_background.visible = false end
        if widgets.mission_info then widgets.mission_info.visible = false end
        if widgets.havoc_rank_info then widgets.havoc_rank_info.visible = false end
        if widgets.danger_info then widgets.danger_info.visible = false end
        if widgets.modifiers_info then widgets.modifiers_info.visible = false end

        local mech_data = mod.mech_data_override or (Managers.mechanism and Managers.mechanism:mechanism_data())
        mod.mech_data_override = nil
        if not mech_data then
            return
        end

        local havoc_data = nil
        if mech_data.havoc_data then
            local ok, parsed = pcall(Havoc.parse_data, mech_data.havoc_data)
            if ok then
                havoc_data = parsed
            end
        end

        if widgets.mb_left_background then widgets.mb_left_background.visible = show_mission end
        if widgets.mission_info then widgets.mission_info.visible = show_mission end

        local mission_content = widgets.mission_info and widgets.mission_info.content
        local mission_id = mech_data.mission_name
        local mission = mission_id and Missions[mission_id]
        if mission and mission_content then
            local mission_type = mission.mission_type and MissionTypes[mission.mission_type]
            mission_content.icon = sanitize_icon(mission_type and mission_type.icon or mission_content.icon)
            mission_content.mission_name = safe_upper(safe_localize(mission.mission_name, tostring(mission_id)))
            mission_content.mission_type = mission_type and safe_localize(mission_type.name, tostring(mission.mission_type)) or ""

            local side_mission_id = mech_data.side_mission
            local side_objectives = MissionObjectiveTemplates.side_mission
                and MissionObjectiveTemplates.side_mission.objectives
            local side_objective = side_objectives and side_mission_id and side_objectives[side_mission_id]
            if side_mission_id and side_mission_id ~= "default" and side_objective and side_objective.header then
                local side_name = safe_localize(side_objective.header)
                if side_name ~= "" then
                    mission_content.mission_type = mission_content.mission_type
                        .. (mission_content.mission_type ~= "" and " · " or "")
                        .. side_name
                end
            end
        elseif mission_content then
            mission_content.mission_name = mission_id and safe_upper(tostring(mission_id)) or ""
            mission_content.mission_type = ""
        end

        local difficulty_widget = widgets.danger_info
        local havoc_widget = widgets.havoc_rank_info
        local mission_modifiers = nil

        if havoc_data then
            if havoc_widget then
                havoc_widget.visible = show_mission
                local havoc_name = safe_localize("loc_havoc_name", "Havoc")
                havoc_widget.content.havoc_rank = safe_upper(havoc_name .. " " .. tostring(havoc_data.havoc_rank or ""))
            end
            if difficulty_widget then difficulty_widget.visible = false end
            mission_modifiers = havoc_data.circumstances
        else
            if havoc_widget then havoc_widget.visible = false end
            if difficulty_widget then
                difficulty_widget.visible = show_mission
                local ok, difficulty = pcall(Danger.danger_by_difficulty, mech_data.challenge, mech_data.resistance)
                if ok and difficulty then
                    local content = difficulty_widget.content
                    content.difficulty_icon = difficulty.icon
                        or "content/ui/materials/icons/difficulty/flat/difficulty_skull_uprising"
                    content.difficulty_name = safe_localize(difficulty.display_name)

                    local icon_style = difficulty_widget.style and difficulty_widget.style.difficulty_icon
                    if icon_style then
                        icon_style.amount = difficulty.index or 0
                        icon_style.color = difficulty.color or { 255, 255, 255, 255 }
                    end
                end
            end

            local circumstance_id = mech_data.circumstance_name
            if circumstance_id and circumstance_id ~= "default" then
                mission_modifiers = { circumstance_id }
                local circumstance_data = CircumstanceTemplates[circumstance_id]
                local mutators = circumstance_data and circumstance_data.mutators
                if type(mutators) == "table" then
                    for i = 1, #mutators do
                        mission_modifiers[#mission_modifiers + 1] = mutators[i]
                    end
                end
            end
        end

        update_modifiers_list(self, mission_modifiers)

        if mech_data.expedition_template_name and mech_data.node_id
            and Managers.data_service
            and Managers.data_service.expedition
            and Managers.data_service.expedition.fetch_nodes then
            local ok, promise = pcall(
                Managers.data_service.expedition.fetch_nodes,
                Managers.data_service.expedition
            )

            if ok and promise and promise.next then
                local next_ok, chained = pcall(promise.next, promise, function(node_data)
                    if not view_is_current(self, generation) then
                        return
                    end

                    local nodes_by_id = node_data and node_data.nodes_by_id
                    local node = nodes_by_id and nodes_by_id[mech_data.node_id]
                    local node_missions = node and node.missions
                    if type(node_missions) ~= "table" then
                        return
                    end

                    for i = 1, #node_missions do
                        local expedition_mission = node_missions[i]
                        if expedition_mission and expedition_mission.id == mech_data.backend_mission_id then
                            update_modifiers_list(self, expedition_mission.modifiers)

                            local node_name = node.ui and node.ui.display_name
                            if node_name and mission_content then
                                local grid_point = safe_localize("loc_grid_point")
                                local localized_node = safe_localize(node_name)
                                mission_content.mission_type = (grid_point ~= "" and grid_point .. " " or "") .. localized_node
                            end
                            break
                        end
                    end
                end)

                if next_ok and chained and chained.catch then
                    pcall(chained.catch, chained, function(error)
                        if generation == mod._intro_generation then
                            mod:warning("MissionBrief Expedition data unavailable: %s", tostring(error))
                        end
                    end)
                end
            end
        end
        end)
    end

    if CLASS.MissionIntroView.on_exit then
        mod:hook_safe(CLASS.MissionIntroView, "on_exit", function()
            mod._intro_generation = (mod._intro_generation or 0) + 1
        end)
    end
end

mod.on_setting_changed = function(id)
    if id == "panel_width" and mod.update_sizes then
        mod.update_sizes(mod:get(id))
    elseif id == "panel_alpha" and mod.update_bg_color then
        mod.update_bg_color(mod:get(id))
    end
end
