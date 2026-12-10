-- Observational only: native ally damage is NOT proof of a kill or team intent.
-- No artificial priority or input is ever generated from this information.
local M={}
-- HOTFIX146_13: native-target evidence for the same Core scanner.
-- Pure classification never promotes UNKNOWN to LOCAL or ALLY. No input owner.
function M.classify_native14613(target_id, local_id, ally_ids, invalid_id)
    if target_id==nil or target_id==invalid_id then return 'UNKNOWN' end
    if local_id~=nil and target_id==local_id then return 'LOCAL_CONFIRMED' end
    if type(ally_ids)=='table' and ally_ids[target_id]==true then return 'ALLY_CONFIRMED' end
    return 'OTHER_CONFIRMED'
end
-- Source 1.13.4 BtSniperShootAction.run: `shoot_state` is aiming/shooting/cooldown.
-- `action='shoot'` by itself does NOT prove the current phase.
function M.sniper_phase14613(action,action_known,scratchpad)
    if action_known~=true or action~='shoot' or type(scratchpad)~='table' then
        return 'UNKNOWN'
    end
    local phase=scratchpad.shoot_state
    if phase=='aiming' then return 'AIMING_CONFIRMED' end
    if phase=='shooting' then return 'FIRING_CONFIRMED' end
    if phase=='cooldown' then return 'RECOVERING_CONFIRMED' end
    return 'UNKNOWN'
end
function M.new(now)
    now=now or function() return 0 end
    local recent=setmetatable({},{__mode='k'})
    local counters={reports=0,skipped=0,roster_reads=0,roster_hits=0,human_reads=0,human_hits=0}
    local roster_at,roster_manager,roster_units,roster_scene=nil,nil,nil,nil
    local native_players, native_at, native_manager, native_scene
    local control_at,control_manager,control_scene
    local control=setmetatable({},{__mode='k'})
    local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
    local api={}
    function api:human(player)
        local method=player and player.is_human_controlled
        if type(method)~='function' then return nil end
        local t=now()
        local managers=rawget(_G,'Managers')
        local manager=managers and managers.player
        local scene=managers and managers.state and managers.state.mission
        if t~=control_at or manager~=control_manager or scene~=control_scene then
            for member in pairs(control) do control[member]=nil end
            control_at,control_manager,control_scene=t,manager,scene
        end
        local unit=player.player_unit
        local row=control[player]
        if finite(t) and row and row.unit==unit and row.method==method then
            counters.human_hits=counters.human_hits+1
            return row.value
        end
        counters.human_reads=counters.human_reads+1
        local ok,value=pcall(method,player)
        if ok and type(value)=='boolean' then
            if finite(t) then control[player]={unit=unit,value=value,method=method} end
            return value
        end
    end
    -- Native PlayerManager:players() returns the live _players table. Readers
    -- never mutate it. New members inserted into the same table are visible
    -- immediately, even when the main clock has not advanced.
    function api:players52(t)
        if t==nil then t=now() end
        local mgr=rawget(_G,'Managers');local mp=mgr and mgr.player
        local scene=mgr and mgr.state and mgr.state.mission
        if not mp or type(mp.players)~='function' then return nil end
        if native_scene~=scene or native_manager~=mp or (finite(t) and finite(native_at) and t<native_at) then
            recent=setmetatable({},{__mode='k'});roster_units=nil;native_players=nil
        end
        if finite(t) and native_at==t and native_manager==mp and native_scene==scene and native_players
            and (type(mp)~='table' or rawget(mp,'_players')==nil or rawget(mp,'_players')==native_players) then
            counters.player_hits52=(counters.player_hits52 or 0)+1;return native_players
        end
        local ok,players=pcall(mp.players,mp);counters.roster_reads=counters.roster_reads+1
        native_at,native_manager,native_scene=t,mp,scene
        native_players=ok and type(players)=='table' and players or nil
        return native_players
    end
    function api:roster_units50(t)
        if t==nil then t=now() end
        local players=self:players52(t)
        if not players then roster_units=nil;return nil end
        local mgr=rawget(_G,'Managers');local mp=mgr and mgr.player
        local scene=mgr and mgr.state and mgr.state.mission
        -- The derived unit mapping must account for in-place membership changes,
        -- not merely old units whose player_unit field has changed.
        if finite(t) and roster_at==t and roster_manager==mp and roster_scene==scene and roster_units then
            local same,count=true,0
            for _,p in pairs(players) do
                if p and p.player_unit then
                    count=count+1;if roster_units[p.player_unit]~=p then same=false;break end
                end
            end
            if same then
                local previous=0;for unit,p in pairs(roster_units) do previous=previous+1;if p.player_unit~=unit then same=false;break end end
                if same and previous==count then counters.roster_hits=counters.roster_hits+1;return roster_units end
            end
        end
        local units={}
        for _,p in pairs(players) do if p and p.player_unit then units[p.player_unit]=p end end
        roster_at,roster_manager,roster_units,roster_scene=t,mp,units,scene
        return units
    end
    function api:owner54(unit)
        if not unit then return nil end
        local mgr=Managers and Managers.state and Managers.state.player_unit_spawn
        if mgr and type(mgr.owner)=='function' then
            local ok,p=pcall(mgr.owner,mgr,unit)
            if ok and p and p.player_unit==unit then return p end
        end
        local units=self:roster_units50()
        local p=units and units[unit]
        if p and p.player_unit==unit then return p end
    end
    function api:observe(attacker,victim,damage,local_owner)
        if not attacker or attacker==local_owner or not victim or
            type(damage)~='number' or damage~=damage or damage<=0 or damage>=math.huge then return false end
        local t=tonumber(now())
        if not t or t~=t or t==math.huge or t==-math.huge then counters.skipped=counters.skipped+1;return false end
        local units=self:roster_units50(t)
        if not units then counters.skipped=counters.skipped+1;return false end
        local player=units[attacker]
        if not player or player.player_unit~=attacker then counters.skipped=counters.skipped+1;return false end
        recent[victim]={at=t,damage=damage}
        counters.reports=counters.reports+1
        return true
    end
    function api:recent(victim)
        local mgr=rawget(_G,'Managers')
        if roster_scene~=(mgr and mgr.state and mgr.state.mission) or roster_manager~=(mgr and mgr.player) then return nil end
        local r=victim and recent[victim]
        if not r then return nil end
        local t=tonumber(now())
        if not t or t~=t or t==math.huge or t==-math.huge then return nil end
        local age=t-r.at
        if age<0 or age>0.35 then recent[victim]=nil;return nil end
        return {confirmed_ally_damage=r.damage,age=age}
    end
    -- Build teammate game-object IDs ONCE per native threat scan. The mapping is
    -- based on the actual player roster and replicated ID, not recent ally damage.
    function api:roster14613(local_unit)
        local managers=rawget(_G,'Managers')
        local state=managers and managers.state
        local sessions=state and state.game_session
        local spawner=state and state.unit_spawner
        local pm=managers and managers.player
        local game=rawget(_G,'GameSession')
        if not sessions or not spawner or not game or not local_unit then return nil end
        if type(sessions.game_session)~='function' or type(spawner.game_object_id)~='function' then return nil end
        local ok,gs=pcall(sessions.game_session,sessions)
        local idok,local_id=pcall(spawner.game_object_id,spawner,local_unit)
        if not ok or not gs or not idok or not local_id then return nil end
        local allies,victims,statuses={},{},{}
        local units=self:roster_units50(now())
        if not units then return nil end
        for unit,p in pairs(units) do
            if p.player_unit==unit and unit~=local_unit then
                local can,uid=pcall(spawner.game_object_id,spawner,unit)
                if can and uid then allies[uid]=true;victims[uid]=unit;statuses[uid]=self:ally_status22(unit) end
            end
        end
        return {gs=gs,spawner=spawner,local_id=local_id,allies=allies,victims22=victims,statuses22=statuses}
    end
    function api:target14613(enemy,roster)
        if not enemy or type(roster)~='table' then return 'UNKNOWN' end
        local game=rawget(_G,'GameSession')
        if not game then return 'UNKNOWN' end
        local ok,role,victim,target_id=pcall(function()
            local id=roster.spawner:game_object_id(enemy)
            if not id or not game.game_object_exists(roster.gs,id) then return 'UNKNOWN' end
            if game.has_game_object_field and
                not game.has_game_object_field(roster.gs,id,'target_unit_id') then return 'UNKNOWN' end
            local target_id=game.game_object_field(roster.gs,id,'target_unit_id')
            local nc=rawget(_G,'NetworkConstants')
            local role=M.classify_native14613(target_id,roster.local_id,roster.allies,
                nc and nc.invalid_game_object_id)
            local victim=role=='ALLY_CONFIRMED' and roster.victims22 and roster.victims22[target_id]
            return role,victim,target_id
        end)
        if ok then return role,victim,target_id end
        return 'UNKNOWN'
    end
    -- Read current exact native target identity without re-enumerating players.
    function api:target_matches22(enemy,victim,target_id)
        if not enemy or not victim or not target_id then return false end
        local ok,match=pcall(function()
            local state=Managers.state
            local gs=state.game_session:game_session()
            local spawner=state.unit_spawner
            local enemy_id=spawner:game_object_id(enemy)
            return gs and enemy_id and spawner:game_object_id(victim)==target_id
                and GameSession.game_object_exists(gs,enemy_id)
                and (not GameSession.has_game_object_field or GameSession.has_game_object_field(gs,enemy_id,'target_unit_id'))
                and GameSession.game_object_field(gs,enemy_id,'target_unit_id')==target_id
        end)
        return ok and match==true
    end
    function api:ally_status22(unit)
        if not unit or not ALIVE or not ALIVE[unit] then return nil end
        local ok,status,disabler=pcall(function()
            local ext=ScriptUnit.has_extension(unit,'unit_data_system')
            local cs=ext and ext:read_component('character_state')
            if not cs or type(cs.state_name)~='string' then return nil end
            local Status=require('scripts/utilities/attack/player_unit_status')
            if Status.is_knocked_down(cs) then return 'KNOCKED_DOWN' end
            if cs.state_name=='netted' then
                local disabled=ext:read_component('disabled_character_state')
                if disabled then
                    local netted,source=Status.is_netted(disabled)
                    if netted then return 'NETTED',source end
                end
                return 'NETTED',nil -- native character state, attribution unavailable
            end
            if Status.is_disabled(cs) or not Status.end_zone_conditions_fulfilled(cs) then return nil end
            return 'STANDING'
        end)
        if ok then return status,disabler end
    end
    -- Exact current native leaf phase, not a local-player threat or a damage receipt.
    -- On clients missing the action scratchpad, phase remains unknown.
    function api:ally_attack22(victim,family,action,known,sp,native_t,melee_leaf)
        if not victim or known~=true or type(sp)~='table' or not finite(native_t) then return nil end
        local pc=sp.perception_component
        if type(pc)~='table' or pc.target_unit~=victim then return nil end
        local function future(at) return finite(at) and at>=native_t and at-native_t<=10 end
        if family=='melee' and melee_leaf and not sp.finished_attack then
            if sp.attack_type=='sweep' and future(sp.stop_sweep_t) then
                return 'MELEE_SWEEP',future(sp.start_sweep_t) and sp.start_sweep_t or nil
            elseif future(sp.attack_timing) then return 'MELEE_WINDUP',sp.attack_timing end
        elseif family=='sniper' and action=='shoot' and pc.has_line_of_sight==true then
            if sp.shoot_state=='aiming' then return 'SNIPER_AIMING',future(sp.shoot_at_t) and sp.shoot_at_t or nil end
            if sp.shoot_state=='shooting' then return 'SNIPER_FIRING' end
        elseif family=='trapper' and action=='shoot_net' and sp.internal_state=='aiming' and future(sp.shoot_t) then
            return 'NET_AIMING',sp.shoot_t
        elseif family=='hound' and action=='leap' and (sp.state=='starting' or sp.state=='leaping') then
            return 'HOUND_LEAP'
        elseif family=='mutant' and action=='charge' and sp.state=='charging' and not sp.charge_aborted then
            return 'MUTANT_CHARGE'
        elseif (family=='ranged' or family=='flamer') and pc.has_line_of_sight==true then
            if sp.state=='aiming' and future(sp.aim_duration) then return 'RANGED_AIMING',sp.aim_duration end
            if sp.shooting==true and (sp.state=='shooting' or sp.state=='strafe_shooting') then return 'RANGED_FIRING' end
        end
    end
    function api:live_ally_attack22(rec)
        local ok,phase,impact=pcall(function()
            local be=ScriptUnit.has_extension(rec.unit,'behavior_system')
            if not be or not be.running_action then return nil end
            local name=be:running_action()
            if name~=rec.action then return nil end
            local sp=rawget(be,'_scratchpad')
            if be.brain then local brain=be:brain();if type(brain)=='table' then sp=rawget(brain,'_scratchpad') or sp end end
            local native_t=Managers.time:time('gameplay')
            return self:ally_attack22(rec.ally_victim22,rec.family,name,true,sp,native_t,rec.ally_melee_leaf22)
        end)
        if ok then return phase,impact end
    end
    function api:summary()
        return {reports=counters.reports,ignored=counters.skipped,roster_reads=counters.roster_reads,
            roster_hits=counters.roster_hits,player_hits52=counters.player_hits52 or 0,
            human_reads=counters.human_reads,human_hits=counters.human_hits}
    end
    function api:reset()
        recent=setmetatable({},{__mode='k'})
        roster_at,roster_manager,roster_units,roster_scene=nil,nil,nil,nil
        native_players,native_at,native_manager,native_scene=nil,nil,nil,nil
        control_at,control_manager,control_scene=nil,nil,nil
        for member in pairs(control) do control[member]=nil end
    end
    return api
end
return M
