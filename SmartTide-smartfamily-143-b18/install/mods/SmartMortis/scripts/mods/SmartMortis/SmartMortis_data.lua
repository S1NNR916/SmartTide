local mod=get_mod("SmartMortis")
return {name="SmartMortis",description=mod:localize("description"),is_togglable=true,
    options={widgets={
        {setting_id="mortis_enabled",type="checkbox",default_value=true},
        {setting_id="mortis_auto_choose",type="checkbox",default_value=false},
        {setting_id="mortis_choice_mode31",type="dropdown",default_value="MANUAL_ALL",options={
            {text="mortis_manual_all31",value="MANUAL_ALL"},
            {text="mortis_suggest_only31",value="SUGGEST_ONLY"},
            {text="mortis_first_manual31",value="FIRST_CHOICE_MANUAL_THEN_AUTO"},
            {text="mortis_auto_all31",value="AUTO_ALL_EXPLICIT_OPT_IN"},
        }},
        {setting_id="mortis_diagnostics",type="checkbox",default_value=false},
    }}}
