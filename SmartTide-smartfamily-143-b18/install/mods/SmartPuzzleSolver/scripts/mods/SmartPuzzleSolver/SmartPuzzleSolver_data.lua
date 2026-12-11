local mod=get_mod("SmartPuzzleSolver")
local widgets={}
for _,k in ipairs({"enable_mod_override","decode_symbols","decode_search","balance","frequency","drill","servo","enable_world_scans","world_scan_always_show","world_scan_through_walls","scanner_diagnostics43"})do
    widgets[#widgets+1]={setting_id=k,type="checkbox",title=k,tooltip=k.."_desc",default_value=k~="world_scan_through_walls" and k~="scanner_diagnostics43"}
end
return {name=mod:localize("mod_name"),description=mod:localize("mod_description"),is_togglable=true,options={widgets=widgets}}
