local mod = get_mod("SmartCombatCore")
return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = false,
    allow_rehooking = true,
    options = { widgets = {
        {setting_id="outcome_learning22",type="checkbox",default_value=true,tooltip="outcome_learning22_description"},
        {setting_id="outcome_apply22",type="checkbox",default_value=true,tooltip="outcome_apply22_description"},
        {setting_id="smartlearn_auto_export",type="checkbox",default_value=false,tooltip="smartlearn_auto_export_description"},

    } },
}
