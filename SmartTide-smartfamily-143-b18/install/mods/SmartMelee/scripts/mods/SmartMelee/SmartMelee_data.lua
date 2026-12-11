local mod = get_mod("SmartMelee")

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = {
        collapsed_widgets = { "group_melee" },
        widgets = {
            {
                setting_id = "group_melee",
                type = "group",
                sub_widgets = {
                    { setting_id="smart_melee_trigger23", type="checkbox", default_value=true, tooltip="smart_melee_trigger23_desc" },
                    { setting_id="smart_melee_aim19",type="checkbox",default_value=true,tooltip="smart_melee_aim19_desc" },
                    { setting_id="smart_melee_sweep_group43",type="checkbox",default_value=true,tooltip="smart_melee_sweep_group43_desc" },
                    { setting_id="smart_melee_aim_lmb_only20",type="checkbox",default_value=false,tooltip="smart_melee_aim_lmb_only20_desc" },
                    { setting_id="smart_melee_profile14614",type="dropdown",default_value="rage",
                      tooltip="smart_melee_profile14614_desc",
                      options={{text="smart_melee_profile_legit",value="legit"},{text="smart_melee_profile_semi_rage",value="semi_rage"},
                               {text="smart_melee_profile_rage",value="rage"},{text="smart_melee_profile_custom",value="custom"}} },
                    { setting_id="smart_melee_aim_fov19",type="numeric",default_value=18.0,range={0.1,18.0},decimals_number=1,step_size_value=.1 },
                    { setting_id="smart_melee_aim_strength19",type="numeric",default_value=50,range={0,100},decimals_number=0,step_size_value=1 },
                    { setting_id="smart_melee_aim_speed19",type="numeric",default_value=1600,range={120,3000},decimals_number=0,step_size_value=10 },
                    { setting_id="smart_melee_rear360_speed14614",type="numeric",default_value=1600,range={120,3000},decimals_number=0,step_size_value=10,tooltip="smart_melee_rear360_speed14614_desc" },
                    { setting_id="smart_melee_rear360_urgent_speed14614",type="numeric",default_value=3000,range={120,3000},decimals_number=0,step_size_value=10,tooltip="smart_melee_rear360_urgent_speed14614_desc" },
                    { setting_id="smart_melee_aim_calibrate19",type="checkbox",default_value=true,tooltip="smart_melee_aim_calibrate19_desc" },
                    { setting_id = "smart_melee_lmb_combo", type = "checkbox", default_value = true },
                    { setting_id = "smart_melee_aggressive_v49", type = "checkbox", default_value = true, tooltip="smart_melee_aggressive_v49_description" },
                    { setting_id = "smart_melee_live_action_timing", type = "checkbox", default_value = true },
                    { setting_id = "smart_melee_live_heavy_buffs", type = "checkbox", default_value = true },
                    { setting_id = "smart_melee_swing_telemetry", type = "checkbox", default_value = true },
                    { setting_id = "smart_melee_global_ttk", type = "checkbox", default_value = true },
                    { setting_id = "smart_melee_shivs_auto_throw", type = "checkbox", default_value = true, tooltip = "smart_melee_shivs_auto_throw_desc" },
                    { setting_id = "smart_melee_next4_live_diagnostics", type = "checkbox", default_value = false, tooltip = "smart_melee_next4_live_diagnostics_desc" },
                },
            }
        },
    },
}
