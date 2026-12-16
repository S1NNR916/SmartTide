local mod = get_mod("SmartRecoil")
return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "rcs_main_group",
                type = "group",
                sub_widgets = {
                    {setting_id = "rcs_enabled", type = "checkbox", default_value = true},
                },
            },
            {
                setting_id = "rcs_ranged_group",
                type = "group",
                sub_widgets = {
                    {setting_id = "rcs_ranged_enabled", type = "checkbox", default_value = true},
                    {setting_id = "rcs_ranged_strength", type = "numeric",
                        default_value = 100, range = {0, 100}, step_size_value = 1,
                        decimals_number = 0},
                },
            },
            {
                setting_id = "rcs_melee_group",
                type = "group",
                sub_widgets = {
                    {setting_id = "rcs_melee_enabled", type = "checkbox", default_value = true},
                    {setting_id = "rcs_melee_strength", type = "numeric",
                        default_value = 100, range = {0, 100}, step_size_value = 1,
                        decimals_number = 0},
                },
            },
        },
    },
}
