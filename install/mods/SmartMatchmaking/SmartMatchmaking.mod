return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartMatchmaking requires DMF")
        -- The replacement load order is canonical; avoid a second observer if a
        -- manually retained old entry was already loaded.
        if get_mod("SmartMatchmakingDiagnostic") then return end
        local migrated=new_mod("SmartMatchmaking", {
            mod_script = "SmartMatchmaking/scripts/mods/SmartMatchmaking/SmartMatchmaking",
            mod_data = "SmartMatchmaking/scripts/mods/SmartMatchmaking/SmartMatchmaking_data",
            mod_localization = "SmartMatchmaking/scripts/mods/SmartMatchmaking/SmartMatchmaking_localization",
        })
        if migrated and migrated._sf133_migrate_disabled then
            local dmf=get_mod("DMF")
            if dmf and type(dmf.mod_state_changed)=="function" then
                dmf.mod_state_changed("SmartMatchmaking",false)
                migrated._sf133_migrate_disabled=nil
                migrated:set("migration133_done",true)
            end
        end
    end,
    packages = {},
}
