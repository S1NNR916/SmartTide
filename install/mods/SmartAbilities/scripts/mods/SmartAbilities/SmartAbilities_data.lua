local mod = get_mod("SmartAbilities")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = {
        collapsed_widgets = { "group_sa_core", "group_sa_arbites", "group_sa_skitarii", "group_sa_veteran", "group_sa_zealot", "group_sa_psyker", "group_sa_ogryn", "group_sa_hive_scum", "group_sa_dauntless" },
        widgets = {
            {
                setting_id = "group_sa_core",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_abilities_enabled", type = "checkbox", default_value = true },
                    { setting_id = "smart_ability_reserve_last", type = "checkbox", default_value = true },
                    { setting_id = "smart_ability_proactive142", type = "checkbox", default_value = true },
                    { setting_id = "smart_emergency_defense", type = "checkbox", default_value = true },
                    { setting_id = "smart_penance_ability_focus", type = "checkbox", default_value = true },
                    { setting_id = "smart_penance_camera_aim", type = "checkbox", default_value = true, tooltip = "smart_penance_camera_aim_desc" },
                    { setting_id = "smart_grenade_smart_aim", type = "checkbox", default_value = true,
                        tooltip = "smart_grenade_smart_aim_desc" },
                    { setting_id = "smart_grenade_manual_fov", type = "numeric", default_value = 24,
                        range = { 5, 35 }, step_size_value = 1 },
                    { setting_id = "smart_grenade_auto_fov", type = "numeric", default_value = 14,
                        range = { 3, 25 }, step_size_value = 1 },
                },
            },
            {
                setting_id = "group_sa_arbites",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_arbites_shout", type = "checkbox", default_value = true },
                    { setting_id = "smart_arbites_charge", type = "checkbox", default_value = true },
                    { setting_id = "smart_arbites_stance", type = "checkbox", default_value = true },
                    { setting_id = "smart_arbites_drone", type = "checkbox", default_value = true },
                    { setting_id = "smart_arbites_grenade", type = "checkbox", default_value = true },
                    { setting_id = "smart_arbites_mine", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_sa_skitarii",
                type = "group",
                sub_widgets = {
                    { setting_id = "auto_voltaic", type = "checkbox", default_value = true },
                    { setting_id = "smart_chordclaw", type = "checkbox", default_value = true },
                    { setting_id = "smart_claw_boss_reserve", type = "checkbox", default_value = true },
                    { setting_id = "smart_claw_boss_dps", type = "checkbox", default_value = true },
                    { setting_id = "smart_claw_weakspot_lock", type = "checkbox", default_value = true },
                    { setting_id = "smart_claw_manual_tracking", type = "checkbox", default_value = false },
                    { setting_id = "smart_claw_telemetry", type = "checkbox", default_value = true },
                    { setting_id = "smart_force_field", type = "checkbox", default_value = true },
                    { setting_id = "smart_arc_grenade", type = "checkbox", default_value = true },
                },
            },
            -- All class combat ability (F) / Blitz (G) toggles are independent.
            -- Existing Skitarii and Arbites controls remain unchanged.,
            {
                setting_id = "group_sa_veteran",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_veteran_f", type = "checkbox", default_value = true },
                    { setting_id = "smart_veteran_g", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_sa_zealot",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_zealot_f", type = "checkbox", default_value = true },
                    { setting_id = "smart_zealot_g", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_sa_psyker",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_psyker_f", type = "checkbox", default_value = true },
                    { setting_id = "smart_psyker_g", type = "checkbox", default_value = true },
                    { setting_id = "smart_psyker_g_auto_v225", type = "checkbox", default_value = true,
                        tooltip = "smart_psyker_g_auto_v225_desc" },
                    { setting_id = "smart_psyker_g_autotarget", type = "checkbox", default_value = true,
                        tooltip = "smart_psyker_g_autotarget_desc" },
                },
            },
            {
                setting_id = "group_sa_ogryn",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_ogryn_f", type = "checkbox", default_value = true },
                    { setting_id = "smart_ogryn_g", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_sa_dauntless",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_dauntless_prayer", type = "checkbox", default_value = true },
                    { setting_id = "smart_dauntless_holy_grenade", type = "checkbox", default_value = true },
                    { setting_id = "smart_dauntless_syringe", type = "checkbox", default_value = true },
                    { setting_id = "smart_dauntless_whip", type = "checkbox", default_value = true },
                    { setting_id = "smart_dauntless_buff_drone", type = "checkbox", default_value = true },
                    { setting_id = "smart_dauntless_banner", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_sa_hive_scum",
                type = "group",
                sub_widgets = {
                    { setting_id = "smart_broker_f", type = "checkbox", default_value = true },
                    { setting_id = "smart_broker_g", type = "checkbox", default_value = true },
                },
            }
        },
    },
}
