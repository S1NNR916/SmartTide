-- HOTFIX91 - read-only enemy target attribution for pet protection.
-- Never invent an attacker from proximity. The native replicated target_unit_id
-- is required, and attack order/Medicae still obey every existing safety gate.
local M = {}

local function core_trust()
    local core = get_mod and get_mod("SmartCombatCore")
    return core and core.trusted_players91
end

local function now()
    local m=Managers and Managers.time
    if m and m.has_timer and m:has_timer("gameplay") then
        local ok, time=pcall(m.time,m,"gameplay")
        if ok and type(time)=="number" then return time end
    end
    return 0
end

function M.install(mod)
    local cache={expires=-100, last_time=nil, unit_to_rank={}}
    local function trusted_rank(p, own)
        if mod:get("trusted_pet_priority91")==false then return 1 end
        local trust=core_trust()
        if not trust then return 1 end
        if not own then
            local pm=Managers and Managers.player
            if pm and type(pm.local_player_safe)=="function" then
                local ok, local_player=pcall(pm.local_player_safe,pm,1)
                if ok then own=local_player end
            end
        end
        return trust:rank(p,own)
    end
    mod._pet_protected_rank91=trusted_rank

    local function rebuild()
        local time=now()
        if cache.last_time and time < cache.last_time - 0.05 then cache.expires=-100 end
        cache.last_time=time
        if time < cache.expires then return end
        cache.expires=time+0.30
        cache.unit_to_rank={}
        local pm=Managers and Managers.player
        local spawner=Managers and Managers.state and Managers.state.unit_spawner
        if not (pm and pm.players and spawner and spawner.game_object_id) then return end
        local ok,roster=pcall(pm.players,pm)
        if not ok or type(roster)~="table" then return end
        local own=nil
        if pm.local_player_safe then
            local fine,p=pcall(pm.local_player_safe,pm,1)
            if fine then own=p end
        end
        for _,p in pairs(roster) do
            local u=p.player_unit
            if u and ALIVE and ALIVE[u] then
                local good,id=pcall(spawner.game_object_id,spawner,u)
                if good and id then cache.unit_to_rank[id]=trusted_rank(p,own) end
            end
        end
    end
    function mod._pet_trusted_threat_bonus91(ctx, enemy)
        if not enemy or not ctx or mod:get("trusted_pet_priority91")==false then return 0 end
        rebuild()
        local gsman=Managers and Managers.state and Managers.state.game_session
        local spawner=Managers and Managers.state and Managers.state.unit_spawner
        if not (gsman and gsman.game_session and spawner and spawner.game_object_id
            and GameSession and GameSession.game_object_field and GameSession.game_object_exists) then
            return 0
        end
        local ok, target_id=pcall(function()
            local session=gsman:game_session()
            local enemy_id=spawner:game_object_id(enemy)
            if not session or not enemy_id or not GameSession.game_object_exists(session,enemy_id) then return nil end
            if GameSession.has_game_object_field
                and not GameSession.has_game_object_field(session,enemy_id,"target_unit_id") then
                return nil
            end
            return GameSession.game_object_field(session,enemy_id,"target_unit_id")
        end)
        if not ok or not target_id then return 0 end
        local rank=cache.unit_to_rank[target_id] or 0
        if rank==3 then return 70 end
        if rank==2 then return 30 end
        return 0
    end
    return true
end
return M
