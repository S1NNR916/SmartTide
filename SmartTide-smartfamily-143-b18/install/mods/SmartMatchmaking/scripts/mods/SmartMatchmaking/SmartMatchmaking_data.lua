local mod = get_mod("SmartMatchmaking")
-- DMF loads data before default settings and before mod script.
local dmf=get_mod("DMF")
if dmf and type(dmf._get_setting_value)=="function" and mod:get("migration133_done")~=true then
    local has_new=false
    local keys={capture_enabled="boolean",social_enabled="boolean",sample_interval="number"}
    for key in pairs(keys) do if mod:get(key)~=nil then has_new=true end end
    local disabled=dmf:get("disabled_mods_list")
    for key,kind in pairs(keys) do
        if mod:get(key)==nil then
            local old=dmf._get_setting_value("SmartMatchmakingDiagnostic",key)
            if type(old)==kind then mod:set(key,old) end
        end
    end
    if not has_new and type(disabled)=="table" and disabled.SmartMatchmakingDiagnostic==true
        and disabled.SmartMatchmaking~=true then mod._sf133_migrate_disabled=true end
    if not mod._sf133_migrate_disabled then mod:set("migration133_done",true) end
end
return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {widgets = {
        {setting_id = "capture_enabled", type = "checkbox", default_value = true},
        {setting_id = "sample_interval", type = "numeric", default_value = 15, range = {5, 60}, step_size_value = 5, decimals_number = 0},
        {setting_id = "social_enabled", type = "checkbox", default_value = true},
    }},
}
