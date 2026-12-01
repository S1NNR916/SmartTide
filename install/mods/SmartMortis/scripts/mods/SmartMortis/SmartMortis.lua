local mod=get_mod("SmartMortis")
if type(mod.set)=="function" and mod:get("mortis_profile32_applied")~=true then
    mod:set("mortis_choice_mode31","FIRST_CHOICE_MANUAL_THEN_AUTO",false)
    mod:set("mortis_profile32_applied",true,false)
end
if type(mod.info)=='function' then
    mod:info('NEXT34 MORTIS effective_mode=%s enabled=%s',tostring(mod:get('mortis_choice_mode31')),tostring(mod:get('mortis_enabled')))
end
local Context=mod:io_dofile("SmartMortis/scripts/mods/SmartMortis/SmartMortisContext")
local Planner31=mod:io_dofile("SmartMortis/scripts/mods/SmartMortis/SmartMortisPlanner31")
local Preferences32=mod:io_dofile("SmartMortis/scripts/mods/SmartMortis/SmartMortisPreferences32")
local Catalog=require("scripts/settings/buff/hordes_buffs/hordes_buffs_data")
local Allowed=require("scripts/managers/mission_buffs/mission_buffs_allowed_buffs")
local Templates=require("scripts/settings/buff/buff_templates")
local BuffSettings=require("scripts/settings/buff/buff_settings")
local function call(o,k,...)
    if o and type(o[k])=="function" then local ok,v=pcall(o[k],o,...);if ok then return v end end
end
local function extension(unit,system)
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension)~="function" then return nil end
    local ok,e=pcall(ScriptUnit.has_extension,unit,system);return ok and e or nil
end
local function mode()
    local m=Managers and Managers.state and Managers.state.game_mode
    return call(m,"game_mode_name"),call(m,"game_mode")
end
local function core_api()
    local core=get_mod("SmartCombatCore")
    return core and (not core.is_enabled or core:is_enabled()) and core.smart_api
end
local function player(fresh)
    local api=not fresh and core_api()
    local p=api and api.forecast_local_player and api:forecast_local_player()
        or call(Managers and Managers.player,"local_player",1)
    return p and {native=p,unit=p.player_unit,api=api}
end
local function forecast_health(unit,api)
    if api and api.forecast_health then return api:forecast_health(unit,false,false,false) end
    local health=extension(unit,"health_system")
    return call(health,"current_health"),call(health,"max_health")
end
local function forecast_build(player,include_talents,api)
    if api and api.forecast_player_build then return api:forecast_player_build(player,include_talents) end
    local profile=call(player,"profile")
    if not profile then return nil end
    local loadout=profile.loadout or {}
    return {class=profile.archetype and profile.archetype.name,
        primary=type(loadout.slot_primary)=="table" and loadout.slot_primary.weapon_template,
        secondary=type(loadout.slot_secondary)=="table" and loadout.slot_secondary.weapon_template,
        talents=include_talents and profile.talents or nil}
end
local function forecast_charges(unit,ext,pool,api)
    if api and api.forecast_ability52 then return api:forecast_ability52(unit,"remaining_ability_charges",pool) end
    return call(ext,"remaining_ability_charges",pool)
end
local function alive(u) return call(extension(u,"health_system"),"is_alive")==true end
local function offer(g)
    local b=g and g._mission_buffs_manager
    local ui=b and b._mission_buffs_ui_manager
    return ui and ui._current_notification
end
local function buffs(unit)
    local e=extension(unit,"buff_system")
    local list=call(e,"buffs")
    local native_stats=call(e,"stat_buffs")
    local result,stats,seen={}, {}, {}
    local complete=type(list)=="table"
    local stats_complete=type(native_stats)=="table"
    local count=0
    -- The engine already combines legal local/team/Pet instances and stacks.
    -- Observe its numeric effective stats; never sum template values into them.
    for k,v in pairs(type(native_stats)=="table" and native_stats or {}) do
        -- BuffExtensionBase has one nonnumeric bookkeeping member. It is not
        -- a modifier and is never copied into an effective-stat witness.
        if k~="_modified_stats" then
            count=count+1
            if count>512 then stats_complete=false;break end
            if type(k)=="string" and type(v)=="number" and v==v and math.abs(v)<math.huge then
                stats[k]=v
            else stats_complete=false end
        end
    end
    count=0
    for _,instance in pairs(type(list)=="table" and list or {}) do
        count=count+1;if count>256 then complete=false;break end
        if not seen[instance] then
            seen[instance]=true
            local name=call(instance,"template_name")
            local template=call(instance,"template")
            local id=call(instance,"instance_id")
            local stacks=call(instance,"stack_count")
            if type(name)=="string" and name~="" and type(id)=="number" and id==id and id>0 and id<math.huge and id==math.floor(id)
                and type(stacks)=="number" and stacks==stacks and stacks>=0 and stacks<math.huge and stacks==math.floor(stacks) then
                result[#result+1]={name=name,instance=id,
                    mortis=Catalog[name]~=nil or (template and template.buff_category=="hordes_buff") or false,
                    stacks=stacks,duration=call(instance,"duration"),
                    duration_progress=call(instance,"duration_progress"),
                    proc_active=call(instance,"is_proc_active"),provenance="NATIVE_INSTANCE_OBSERVED"}
            else complete=false end
        end
    end
    return result,stats,complete,stats_complete
end
local function bots(api)
    local rows={}
    local list=call(Managers and Managers.player,"bot_players")
    for _,p in pairs(type(list)=="table" and list or {}) do
        if #rows>=4 then break end
        if call(p,"is_human_controlled")==false then
            local u=p.player_unit;local build=forecast_build(p,false,api) or {}
            local state=call(extension(u,"unit_data_system"),"read_component","character_state")
            local weapons={slot_primary=build.primary or nil,slot_secondary=build.secondary or nil}
            local active=buffs(u)
            local hp,maximum=forecast_health(u,api)
            rows[#rows+1]={kind="BOT",class=build.class,
                weapons=weapons,alive=alive(u),health=hp,health_max=maximum,
                state=state and state.state_name,buffs=active,ai_owner="NATIVE_GAME"}
        end
    end
    return rows
end
local receipts31=setmetatable({},{__mode="k"})
local dispatching31=false
local HUD43=mod:io_dofile("SmartMortis/scripts/mods/SmartMortis/SmartMortisHud43").new()
local function receipt31(manager)
    local r=manager and receipts31[manager]
    if not r and manager then r={family=0,rewards={}};receipts31[manager]=r end
    return r
end
local function selected_family31(manager,p)
    if not manager then return nil,"MANAGER_UNAVAILABLE" end
    local family=manager._local_player_active_buff_family
    if type(family)=="string" and Allowed.buff_families[family] then
        return family,"LOCAL_NATIVE_REPLICA"
    end
    -- Host handler is useful for source/legacy observations, but must NEVER
    -- authorize the client autopilot. Real clients have no such handler.
    if manager._mission_buffs_handler then
        family=call(manager,"get_buff_family_selected_by_player",p.native)
        if type(family)=="string" and Allowed.buff_families[family] then
            return family,manager._is_server==true and "HOST_NATIVE_HANDLER" or "HOST_HANDLER_ONLY"
        end
    end
    return nil,"LOCAL_SELECTION_NOT_RECEIVED"
end
local function build31(p,profile)
    local ext=extension(p.unit,"ability_system")
    local abilities=call(ext,"equipped_abilities") or {};local talents={};local n=0
    for key,value in pairs(profile.talents or {})do
        n=n+1;if n>256 then break end
        if type(key)=="string" and (value==true or (type(value)=="number" and value>0))then talents[key]=value end
    end
    local combat=abilities.combat_ability;local grenade=abilities.grenade_ability
    return {combat_ability=type(combat)=="table" and (combat.ability_group or combat.name),
        grenade_ability=type(grenade)=="table" and grenade.name,talents=talents,
        primary=profile.primary,secondary=profile.secondary},
        {combat_ability=forecast_charges(p.unit,ext,"combat_ability",p.api),
         grenade_ability=forecast_charges(p.unit,ext,"grenade_ability",p.api)}
end
local function objectives31()
    local advisor=get_mod("PenanceAdvisor");local api=advisor and advisor.smart_auto_penance
    if api and type(api.mortis_objectives31)=="function" then
        local ok,value=pcall(api.mortis_objectives31)
        if ok and type(value)=="table" then return value end
    end
    return {}
end
local observer=Context.new({
    catalog=Catalog,families=Allowed.buff_families,templates=Templates,stat_types=BuffSettings.stat_buff_types,
    enabled=function() return mod:is_enabled() and mod:get("mortis_enabled")~=false end,
    auto_choose=function() return mod:get("mortis_auto_choose")==true end,
    choice_mode31=function() return mod:get("mortis_choice_mode31") end,
    identity31=function(g,p)
        local character=call(p.native,"character_id")
        if not character then
            local profile=call(p.native,"profile")
            character=profile and (profile.character_id or profile.characterId)
        end
        return g._mission_buffs_manager,character
    end,
    rank31=function(names,observation,is_family)
        return Planner31.rank(Catalog,Templates,Allowed,names,observation,is_family,function(name,route)
            local key=is_family and "FAMILY_SELECTOR" or route
            if type(Preferences32)~="table" or type(Preferences32.bias)~="function" then return 0 end
            return Preferences32.bias(mod:get("_mortis_preferences32"),observation.class,name,key,observation.objectives31)
        end)
    end,
    now=function()
        local core=get_mod("SmartCombatCore");local time=core and core.smart_time
        return call(time,"now","main"),call(time,"generation")
    end,
    mode=mode,player=player,offer=offer,
    observe=function(g,p)
        local active,stats,complete,stats_complete=buffs(p.unit)
        local action=call(extension(p.unit,"unit_data_system"),"read_component","weapon_action")
        local wave=call(g,"get_current_wave")
        local family,family_provenance=selected_family31(g._mission_buffs_manager,p)
        local profile=forecast_build(p.native,true,p.api) or {}
        local build,resources=build31(p,profile)
        local native_receipts=receipt31(g._mission_buffs_manager)
        local hp,max_hp=forecast_health(p.unit,p.api)
        return {wave=wave,wave_completed=call(g,"get_last_wave_completed"),
            family=family,family_provenance31=family_provenance,
            family_receipt31=native_receipts and native_receipts.family or 0,
            reward_receipts31=native_receipts and native_receipts.rewards or {},
            build31=build,resources31=resources,objectives31=objectives31(),
            excluded_rewards32=call(g._mission_buffs_manager,"get_buffs_to_exclude"),
            health_fraction31=type(hp)=="number" and type(max_hp)=="number" and max_hp>0 and hp/max_hp or nil,
            wave_in_progress=call(g,"is_wave_in_progress"),
            objective_completed=wave and call(g,"is_objective_completed_for_wave",wave),
            alive=alive(p.unit),class=profile.class,
            weapon=action and action.template_name,buffs=active,stats=stats,buff_list_complete=complete,bots=bots(p.api),
            stats_complete=stats_complete,
            stats_provenance=stats_complete and "NATIVE_EFFECTIVE_VALUE;MODIFIER_ALREADY_INCLUDED" or "UNKNOWN_PROVENANCE"}
    end,
    admission=function(g,u,notification)
        local name,actual=mode();local p=player(true)
        return name=="survival" and actual==g and p and p.unit==u and alive(u)
            and call(g,"is_wave_in_progress")==false and offer(g)==notification
            and HUD43:ready(notification)~=nil
    end,
    choose=function(index)
        local _,g=mode();local notification=offer(g)
        local hud=HUD43:ready(notification)
        if not hud then return false end
        dispatching31=true
        local ok=HUD43:choose(notification,index)
        dispatching31=false
        return ok
    end,
    debug=function(status,reason)
        if mod:get("mortis_diagnostics")==true then mod:info("SMARTMORTIS28 status=%s reason=%s",status,tostring(reason)) end
    end,
})
-- Observe the user's native selection before native UI resolves the offer.
-- Our own dispatch is fenced so it cannot be mislabelled as a manual action.
if type(mod.hook_require)=="function" and type(mod.hook)=="function" then
    mod:hook_require("scripts/ui/constant_elements/elements/mission_buffs/constant_element_mission_buffs",function(class)
        mod:hook(class,"_update_presentation",function(func,hud,notification,...)
            local result=func(hud,notification,...)
            HUD43:queued(hud,notification)
            return result
        end)
        mod:hook(class,"update",function(func,hud,...)
            local queued=HUD43:before_update(hud)
            local result=func(hud,...)
            HUD43:after_update(hud,queued)
            return result
        end)
        mod:hook(class,"_handle_choice_resolution",function(func,hud,index,random,...)
            if not dispatching31 then
                local _,g=mode();local n=offer(g)
                if HUD43:matches(hud,n) then observer:manual_choice31(index,n,random==true) end
            end
            return func(hud,index,random,...)
        end)
        if type(mod.hook_safe)=="function" then
            mod:hook_safe(class,"destroy",function(hud)HUD43:destroy(hud)end)
        end
    end)
    mod:hook_require("scripts/managers/mission_buffs/horde_mission_buffs_manager",function(class)
        if type(class._notify_server_buff_choice)=="function" then
            mod:hook(class,"_notify_server_buff_choice",function(func,manager,index,random,...)
                local _,game=mode()
                return func(manager,index,random,...)
            end)
        end
        if type(mod.hook_safe)=="function" then
            if type(class.rpc_client_mission_buffs_family_received)=="function" then
                mod:hook_safe(class,"rpc_client_mission_buffs_family_received",function(manager)
                    local r=receipt31(manager);r.family=r.family+1
                end)
            end
            if type(class._notify_buff_family_given_to_player)=="function" then
                mod:hook_safe(class,"_notify_buff_family_given_to_player",function(manager,target)
                    local p=player();if p and p.native==target then local r=receipt31(manager);r.family=r.family+1 end
                end)
            end
            if type(class.rpc_client_mission_buffs_buff_received)=="function" then
                mod:hook_safe(class,"rpc_client_mission_buffs_buff_received",function(manager,channel,id)
                    local name=NetworkLookup and NetworkLookup.buff_templates and NetworkLookup.buff_templates[id]
                    if type(name)=="string" then local r=receipt31(manager);r.rewards[name]=(r.rewards[name] or 0)+1 end
                end)
            end
            if type(class.notify_buff_given_to_player)=="function" then
                mod:hook_safe(class,"notify_buff_given_to_player",function(manager,target,name)
                    local p=player(true);if p and p.native==target and type(name)=="string" then
                        local r=receipt31(manager);r.rewards[name]=(r.rewards[name] or 0)+1
                    end
                end)
            end
        end
    end)
end
mod.mortis_adaptation31=function(unit,t) return observer:adaptation31(unit,t) end
mod.mortis_context28=function() return observer:snapshot() end
mod.mortis_events28=function() return observer:events() end
mod.mortis_revision30=function(unit,t) return observer:planner_revision(unit,t) end
mod.mortis_value_provenance28=Context.value
mod.update=function() observer:update(false) end
mod.on_disabled=function() observer:reset("DISABLED") end
mod.on_unload=function() observer:reset("UNLOAD") end
mod.on_game_state_changed=function(status,state)
    if status=="exit" and state=="StateGameplay" then observer:reset("GAMEPLAY_EXIT") end
end
mod:command("smartmortis_status","Read native Mortis context; never changes combat values",function()
    local s=observer:snapshot()
    mod:echo("SmartMortis mode=%s wave=%s buffs=%d bots=%d status=%s synergy=NATIVE_CONTEXT recommendation=%s reason=%s",
        s.mode,tostring(s.wave),#s.buffs,#s.bots,s.status,tostring(s.recommended_index),tostring(s.recommendation_reason))
    mod:echo("SmartMortis choice_mode=%s enabled=%s",tostring(mod:get("mortis_choice_mode31")),tostring(mod:get("mortis_enabled")))
end)
mod:command("smartmortis_choose","Choose the current native reward index explicitly",function(index)
    local ok,reason=observer:choose(tonumber(index));mod:echo("SmartMortis requested=%s reason=%s",tostring(ok),reason)
end)


mod:command("smartmortis_import_preferences","Import local SMART_MORTIS_PREFS_1 CSV (path in quotes)",function(path)
    if type(path)~="string" or #path>500 or not path:lower():match("%.csv$")
        or not io or type(io.open)~="function" or type(Preferences32)~="table" then
        mod:echo("Provide a readable local CSV path.")
        return
    end
    local f=io.open(path,"rb")
    if not f then mod:echo("CSV could not be opened.");return end
    local text=f:read(1024*1024+1)
    f:close()
    local prefs,result=Preferences32.parse(text,Catalog,Allowed.buff_families)
    if not prefs then mod:echo("Mortis import rejected: %s",result);return end
    mod:set("_mortis_preferences32",prefs,false)
    local read=mod:get("_mortis_preferences32")
    if type(read)~="table" then mod:echo("Mortis settings readback unavailable.");return end
    for key,row in pairs(prefs) do
        for field,value in pairs(row) do
            if type(read[key])~="table" or read[key][field]~=value then mod:echo("Mortis settings readback mismatch.");return end
        end
    end
    mod:echo("Mortis preferences applied=%d blank=%d obsolete=%d",result.applied,result.blank,result.obsolete)
end)
