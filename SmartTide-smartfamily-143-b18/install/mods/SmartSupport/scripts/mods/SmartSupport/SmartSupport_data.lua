local mod = get_mod("SmartSupport")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = {
        collapsed_widgets = { "group_support" },
        widgets = {
            {
                setting_id = "group_support",
                type = "group",
                sub_widgets = {
                    { setting_id = "auto_med_stimm", type = "checkbox", default_value = true },
                    { setting_id = "reload_sprint_guard", type = "checkbox", default_value = true },
                    { setting_id = "smart_auto_deploy_crates", type = "checkbox", default_value = true },
                    { setting_id = "smart_rare_stimms", type = "checkbox", default_value = true, tooltip = "smart_rare_stimms_desc" },
                    { setting_id = "debug", type = "checkbox", default_value = false }, -- verbose per-reload trace; mission summary unaffected
                },
            }
        },
    },
}
