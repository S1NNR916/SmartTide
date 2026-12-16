-- Dedicated DMF identity prevents replacing existing Core shot/learning hooks.
local mod=get_mod("SmartWeaponReports")
local installed=false
local next_try=0
local tries=0
local function install()
    if installed then return end
    local core=get_mod("SmartCombatCore")
    if not core or not core.smart_api or not core.smart_learning or type(core.smart_learning.export_data)~="function" then return end
    tries=tries+1
    local ok,service=pcall(function()
        local factory=core:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartWeaponMissionHooks")
        return factory.install(core,mod)
    end)
    if ok and service then installed=true
    elseif tries<=3 then mod:warning("SMARTWEAPON21 installer failed: %s",tostring(service)) end
    -- DMF reads mod.update dynamically each tick (core/events.lua).
    -- Keep late-load retries, but do not dispatch an empty update forever.
    if installed or tries>=3 then mod.update=nil end
end
mod.on_all_mods_loaded=function()
    install()
end
mod.update=function(dt)
    if not installed and tries<3 then
        next_try=next_try-(type(dt)=="number" and dt or 0)
        if next_try<=0 then next_try=.5;install() end
    end
end
