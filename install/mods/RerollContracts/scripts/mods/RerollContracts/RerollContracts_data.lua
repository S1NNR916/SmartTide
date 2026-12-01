-- File: RerollContracts/scripts/mods/RerollContracts/RerollContracts_data.lua
local mod = get_mod("RerollContracts")
if not mod then
    return { name = "Automatyczna wymiana kontraktów", description = "Brak instancji moda", is_togglable = true, options = { widgets = {} } }
end

local complexity_options = {
    { text = "complexity_off",    value = "off" },
    { text = "complexity_easy",   value = "easy" },
    { text = "complexity_medium", value = "medium" },
    { text = "complexity_hard",   value = "hard" },
}

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = { widgets = {
        {
            setting_id = "skip_contracts_mode",
            type = "dropdown",
            default_value = "skip",
            options = {
                { text = "skip_contracts_mode_off", value = "off" },
                { text = "skip_contracts_mode_skip", value = "skip" },
            },
        },
        {
            setting_id = "reroll_on_main_menu",
            type = "checkbox",
            default_value = true,
        },
        {
            setting_id = "notify_on_reroll",
            type = "checkbox",
            default_value = true,
        },
        {
            setting_id = "collect_pickups_reroll_mode",
            type = "dropdown",
            default_value = "easy",
            options = table.clone(complexity_options),
        },
        {
            setting_id = "mission_no_death_reroll_mode",
            type = "dropdown",
            default_value = "easy",
            options = table.clone(complexity_options),
        },
        {
            setting_id = "complete_missions_reroll_mode",
            type = "dropdown",
            default_value = "off",
            options = complexity_options,
        },
    } },
}
