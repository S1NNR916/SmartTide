local mod = get_mod("SmartDefense")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = {
        collapsed_widgets = { "group_core", "group_push", "group_dodge", "group_integration", "group_attack_family", "group_learning", "group_diag" },
        widgets = {
            {
                setting_id = "group_core",
                type = "group",
                sub_widgets = {
                    { setting_id = "auto_block", type = "checkbox", default_value = true },
                    { setting_id = "adaptive_block_timing", type = "checkbox", default_value = true },
                    { setting_id = "smart_chat_guard", type = "checkbox", default_value = true },
                    { setting_id = "auto_parry", type = "checkbox", default_value = true },
                    { setting_id = "protect_manual_attack", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_push",
                type = "group",
                sub_widgets = {
                    { setting_id = "push_safety_veto", type = "checkbox", default_value = true },
                    { setting_id = "defense_counter_while_blocking", type = "checkbox", default_value = false },
                    -- HOTFIX138: native cone, two valid horde targets, timing and
                    -- safety checks still gate every actual push.
                    { setting_id = "defense_auto_horde_push", type = "checkbox", default_value = true },
                    { setting_id = "deferred_push", type = "checkbox", default_value = true },
                    { setting_id = "auto_ranged_push", type = "checkbox", default_value = true },
                    {
                        setting_id = "deferred_push_ttl",
                        type = "numeric",
                        default_value = 0.32,
                        range = { 0.15, 0.50 },
                        step_size_value = 0.01,
                        decimals_number = 2,
                    },
                },
            },
            {
                setting_id = "group_dodge",
                type = "group",
                sub_widgets = {
                    { setting_id = "auto_dodge", type = "checkbox", default_value = true },
                    { setting_id = "auto_slide_forward", type = "checkbox", default_value = true },
                    {
                        setting_id = "dodge_tti",
                        type = "numeric",
                        default_value = 0.60,
                        -- Accept the supplied legacy preference; runtime survival floor remains unchanged.
                        range = { 0.45, 0.90 },
                        step_size_value = 0.01,
                        decimals_number = 2,
                    },
                    {
                        setting_id = "disabler_dodge_tti",
                        type = "numeric",
                        default_value = 1.05,
                        range = { 0.45, 1.10 },
                        step_size_value = 0.01,
                        decimals_number = 2,
                    },
                },
            },
            {
                setting_id = "group_integration",
                type = "group",
                sub_widgets = {
                    { setting_id = "cooperate_with_smartpet", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_attack_family",
                type = "group",
                sub_widgets = {
                    { setting_id = "attack_family_learning", type = "checkbox", default_value = true },
                },
            },
            {
                setting_id = "group_learning",
                type = "group",
                sub_widgets = {
                    { setting_id = "defense_learning_mode", type = "dropdown", default_value = "adaptive",
                      options = {
                          { text = "defense_learning_off", value = "off" },
                          { text = "defense_learning_observe", value = "observe" },
                          { text = "defense_learning_adaptive", value = "adaptive" },
                      }, tooltip = "defense_learning_mode_desc" },
                },
            },
            {
                setting_id = "group_diag",
                type = "group",
                sub_widgets = {
                    { setting_id = "flight_recorder", type = "checkbox", default_value = true },
                    { setting_id = "decision_recorder", type = "checkbox", default_value = true },
                    { setting_id = "debug", type = "checkbox", default_value = false },
                },
            }
        },
    },
}
