local mod = get_mod("crosshairs_fix")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "shotgun_include_pellet_spread",
                type = "checkbox",
                title = "shotgun_include_pellet_spread_title",
                tooltip = "shotgun_include_pellet_spread_tooltip",
                default_value = true,
            },
            {
                setting_id = "smooth_reticle_spread",
                type = "checkbox",
                title = "smooth_reticle_spread_title",
                tooltip = "smooth_reticle_spread_tooltip",
                default_value = true,
            },
        },
    },
}
