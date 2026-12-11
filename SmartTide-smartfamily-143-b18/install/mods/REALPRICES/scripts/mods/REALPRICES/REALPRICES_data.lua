local mod = get_mod("REALPRICES")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            {
                setting_id = "currency_prefix",
                tooltip = "currency_prefix_tooltip",
                type = "dropdown",
                default_value = "auto",
                options = {
                    { text = "currency_prefix_auto", value = "auto" },
                    { text = "currency_prefix_none", value = "none" },
                    { text = "currency_prefix_pln", value = "pln" },
                    { text = "currency_prefix_dollar", value = "$" },
                    { text = "currency_prefix_euro", value = "€" },
                    { text = "currency_prefix_pound", value = "£" },
                    { text = "currency_prefix_yuan", value = "¥" },
                },
            },
            {
                setting_id = "currency_display",
                tooltip = "currency_display_tooltip",
                type = "dropdown",
                default_value = "max",
                options = {
                    { text = "currency_display_max", value = "max" },
                    { text = "currency_display_min", value = "min" },
                    { text = "currency_display_range", value = "range" },
                    { text = "currency_display_personalized", value = "personalized" },
                },
            },
            {
                setting_id = "show_excess_aquilas",
                tooltip = "show_excess_aquilas_tooltip",
                type = "checkbox",
                default_value = true,
            },
            {
                setting_id = "show_zeros",
                tooltip = "show_zeros_tooltip",
                type = "checkbox",
                default_value = false,
            },
            {
                setting_id = "currency_text_color",
                tooltip = "currency_text_color_tooltip",
                type = "dropdown",
                default_value = "255,255,255,255",
                options = {
                    { text = "currency_text_color_default", value = "255,255,255,255" },
                    { text = "currency_text_color_half", value = "255,255,255,127" },
                    { text = "currency_text_color_third", value = "255,255,255,80" },
                    { text = "currency_text_color_green", value = "0,255,0,160" },
                    { text = "currency_text_color_red", value = "255,0,0,160" },
                },
            },
            {
                setting_id = "show_owned_prices",
                tooltip = "show_owned_prices_tooltip",
                type = "checkbox",
                default_value = false,
            },
        }
    }
}
