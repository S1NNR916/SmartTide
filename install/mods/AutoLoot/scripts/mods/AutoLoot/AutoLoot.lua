local mod = get_mod("AutoLoot")
local Ammo = require("scripts/utilities/ammo")

-- OFFLINE41: one existing native-selection/input owner, no pickup clock.
-- A delivered edge is fenced by actual local fixed-frame/extension/context evidence.
-- No client target replacement (including nil), camera adjustment or native state write.
local S = { next_id=0, fences=setmetatable({}, {__mode="k"}),
    handoff=setmetatable({}, {__mode="k"}), used=setmetatable({}, {__mode="k"}) }
local local_used_deployed_ammo = S.used
local last_deployed_ammo_note_unit, last_deployed_ammo_note_reason
local last_deployed_ammo_note_t, next_near_deployed_ammo_scan_t, last_near_deployed_ammo_note_t = -100, 0, -100
local function local_unit51()
    local pm=Managers and Managers.player
    local p=pm and pm.local_player_safe and pm:local_player_safe(1)
    local u=p and p.player_unit
    if not u or not ALIVE or not ALIVE[u] then return nil end
    return u,p
end
local function witness51(unit)
    return unit and ALIVE and ALIVE[unit] and ScriptUnit.has_extension(unit,"interactee_system") or nil
end
local function finite41(v)
    return type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
local function native_node41(v)
    return finite41(v) and v>=0 and v%1==0
end
local function main_time()
    local tm=Managers and Managers.time
    if not tm or not tm.time then return nil end
    local ok,t=pcall(tm.time,tm,"main")
    return ok and finite41(t) and t or nil
end
local function input_cache_get(cache, lookup, name, index)
    local idx=lookup and lookup[name]
    local slot=idx and cache and cache[idx]
    if slot then return slot[index] end
end
local function input_cache_set(cache, lookup, name, index, value)
    local idx=lookup and lookup[name]
    local slot=idx and cache and cache[idx]
    if not slot then return false end
    slot[index]=value
    return true
end
local function fence51(tx,reason)
    if not tx or not tx.unit or not tx.ext or not tx.ctx then return end
    local previous=S.fences[tx.unit]
    -- An old callback cannot replace a newer transaction witness.
    if previous and previous.ext==tx.ext and previous.ctx==tx.ctx and previous.id>tx.id then return end
    tx.reason=reason
    S.fences[tx.unit]=tx
end
local function retire41(reason)
    fence51(S.pending,reason)
    fence51(S.active,reason)
    S.pending,S.active,S.selection,S.fixed=nil,nil,nil,nil
end
local function context41()
    local owner,player=local_unit51()
    local st=Managers and Managers.state
    local gs=st and st.game_session
    local spawner=st and st.unit_spawner
    local mission=st and st.mission
    local interactor=owner and ScriptUnit.has_extension(owner,"interactor_system")
    local handler=player and player.input_handler
    local human=interactor and interactor._input_extension and interactor._input_extension._human_unit_input
    if not owner or not player or not interactor or not handler or not human or human._input_handler~=handler
        or not mission or not gs or not spawner
        or not gs.game_session or not gs.is_server or not spawner.is_hot_join_sync_complete then
        retire41("CONTEXT_UNAVAILABLE")
        return nil
    end
    local session=gs:game_session()
    -- Native UnitSpawnerManager.init sets the hot-join flag only for an
    -- existing network session. Local authoritative games have no such flag.
    if spawner._game_session_manager~=gs or spawner._game_session~=session
        or (session~=nil and spawner:is_hot_join_sync_complete()~=true)
        or (session==nil and (gs:is_server()~=true or spawner._is_server~=true)) then
        retire41("SESSION_UNAVAILABLE");return nil
    end
    local c=S.ctx
    if not c or c.owner~=owner or c.player~=player or c.interactor~=interactor or c.mission~=mission
        or c.gs~=gs or c.spawner~=spawner or c.session~=session or c.handler~=handler then
        retire41("CONTEXT_REPLACED")
        if c and (c.mission~=mission or c.spawner~=spawner or c.gs~=gs or c.session~=session) then
            S.fences=setmetatable({}, {__mode="k"})
            S.handoff=setmetatable({}, {__mode="k"})
            -- Keep the weak table identity used by the existing ammo policy.
            for k in pairs(S.used) do S.used[k]=nil end
        end
        c={owner=owner,player=player,interactor=interactor,mission=mission,gs=gs,spawner=spawner,session=session,handler=handler}
        S.ctx=c
    end
    return c
end
local function local_interactor_target()
    local owner=local_unit51()
    local interactor=owner and ScriptUnit.has_extension(owner,"interactor_system")
    local component=interactor and interactor._interaction_component
    if not component then return nil,nil end
    return component.target_unit,component.target_actor_node_index,interactor,component
end
local function same41(tx,c,component)
    return tx and c and tx.ctx==c and component and tx.unit==component.target_unit
        and tx.node==component.target_actor_node_index and tx.kind==component.type
        and witness51(tx.unit)==tx.ext
end
-- A missed local edge is not a successful pickup, nor proof of a server
-- rejection. Keep the fence and its history; only a fresh native selection
-- can qualify a limited retry of a still available single-use object.
local function fenced41(unit,ext,c,candidate)
    local f=S.fences[unit]
    if not f then return false end
    if f.ext~=ext or f.ctx.owner~=c.owner then S.fences[unit]=nil;return false end
    if not candidate or f.ctx~=c or f.node~=candidate.node or f.kind~=candidate.kind
        or not f.automatic or (f.attempts95 or 1)>=3 or not f.retry_at95
        or not candidate.fixed95 or candidate.fixed95<=f.frame then return true end
    local now=main_time()
    if not now or now<f.retry_at95 or ext:used()~=false or ext:active()~=true
        or ext._is_being_used~=false or ext._spawn_cooldown~=nil then return true end
    local ptype=Unit.has_data(unit,"pickup_type") and Unit.get_data(unit,"pickup_type") or nil
    -- Deployed ammo, other reusable objects and unknown contracts stay fenced.
    if ptype=="ammo_cache_deployable" then return true end
    local interaction=c.interactor:interaction(candidate.kind)
    local single=interaction and interaction.only_once and interaction:only_once()==true
    local override=ext._override_contexts and ext._override_contexts[candidate.kind]
    if override and override.only_once==true then single=true end
    if not single and (candidate.kind=="ammunition" or candidate.kind=="grenade") then
        -- Native charged pickup contract: only retry an actual single charge.
        local gid=c.session and c.spawner:game_object_id(unit)
        local ok,charges
        if gid~=nil then ok,charges=pcall(GameSession.game_object_field,c.session,gid,"charges") end
        single=ok==true and charges==1
    end
    if not single then
        local class=interaction and interaction._template and interaction._template.interaction_class_name
        local animation=ScriptUnit.has_extension(unit,"pickup_animation_system")
        -- Native Pickup/Pocketable stop consumes the actual physical object;
        -- the animation marks it used. On a client without that witness, keep
        -- an ambiguous attempt fenced until authoritative evidence arrives.
        if class=="pickup" or class=="pocketable" then
            single=animation and animation.pickup_animation_started
                and animation:pickup_animation_started()==false
                or not animation and c.gs:is_server()==true
        elseif class=="chest" then
            local chest=ScriptUnit.has_extension(unit,"chest_system")
            single=chest and chest.is_open and chest:is_open()==false
        end
    end
    if not single then return true end
    -- Never clear a success, manual takeover, observed server start or an
    -- unknown started operation. Correlated host cancellations are explicit.
    if f.authority_observed and not (f.host_correlated and
        (f.native_result=="stopped_holding" or f.native_result=="interaction_cancelled")) then return true end
    if not f.no_local_start95 and not f.host_correlated then return true end
    if f.start_seen95 and not f.host_correlated then return true end
    candidate.retry95=f
    return false
end
local function fresh_deployed_ammo_forced(unit,core,c)
    local h=unit and S.handoff[unit]
    -- Exact current placement transaction, not a time window or general bypass.
    return h~=nil and h.ctx==c and h.ext==witness51(unit) and h.tx==core._v44_tx and h.tx~=nil
end
local function external_interaction_owner_active(unit,c,handler,service)
    local core=get_mod("SmartCombatCore")
    if not core or not core.is_enabled or not core:is_enabled() or not core._startup_provider39
        or not core._startup_provider39() or type(core._v44_transaction_active)~="function" then return true end
    if core._sg_ui_guard_blocked==true then return true,nil,"UI_OWNER" end
    local ui=Managers and Managers.ui
    if not ui or not ui.using_input or ui:using_input() then return true,nil,"UI_OWNER" end
    if core._med_tx~=nil then return true,nil,"MEDICAL_OWNER" end
    local ok,busy=pcall(core._v44_transaction_active)
    if not ok or type(busy)~="boolean" or (busy and not fresh_deployed_ammo_forced(unit,core,c)) then return true end
    local puzzle=get_mod("SmartPuzzleSolver")
    if puzzle then
        if not puzzle.is_enabled then return true end
        if puzzle:is_enabled() then
            if type(puzzle.owns_input39)~="function" then return true end
            local okp,owned=pcall(puzzle.owns_input39,handler,service)
            if not okp or owned~=false then return true end
        end
    end
    return false,core
end
local function action_unlocked41(service,action)
    -- Mirrors InputService.get_with_filters alias matching without sampling input again.
    local ui=Managers and Managers.ui
    local locked=ui and ui.inputs_in_use and ui:inputs_in_use()
    local rule=service and service._actions and service._actions[action]
    if type(locked)~="table" or type(rule)~="table" or type(service._aliases)~="table" then return false end
    local aliases=service._aliases[rule.key_alias]
    if aliases==nil then return true end
    if type(aliases)~="table" then return false end
    for name in pairs(locked) do
        for _,alias in ipairs(aliases) do if name==alias then return false end end
    end
    return true
end
-- V4.3.45 simple ammo policy.
--
-- The decision is based on TOTAL ranged ammo currently missing (reserve + loaded clip):
--   * small clip: automatic at >=20% missing; 19-20% is accepted as a 1 pp near-threshold grace,
--   * large clip: automatic at >=40% missing; 39-40% is accepted as a 1 pp near-threshold grace,
--   * pickup waste is deliberately NOT part of the decision once the threshold/grace is met,
--   * deployed ammo cache: one automatic use per physical crate, only at >=65% total ammo
--     missing. A second use is always a manual player decision.
local SMALL_AMMO_MISSING_THRESHOLD = 0.20
local LARGE_AMMO_MISSING_THRESHOLD = 0.40
local AMMO_NEAR_THRESHOLD_GRACE = 0.01
local DEPLOYED_AMMO_MISSING_THRESHOLD = 0.65

local STIMM_PICKUP_TYPES = {
    syringe_power_boost_pocketable = true,
    syringe_speed_boost_pocketable = true,
    syringe_ability_boost_pocketable = true,
    syringe_corruption_pocketable = true,
}

local LARGE_POCKETABLE_TYPES = {
    ammo_cache_pocketable = true,
    medical_crate_pocketable = true,
}

local function ammo_missing_threshold(pickup_id)
    if pickup_id == "loc_pickup_consumable_large_clip_01" or pickup_id == "large_clip" then
        return LARGE_AMMO_MISSING_THRESHOLD
    end
    if pickup_id == "loc_pickup_consumable_small_clip_01" or pickup_id == "small_clip" then
        return SMALL_AMMO_MISSING_THRESHOLD
    end
    return nil
end

local function shared_api52()
    local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
    return core and core.is_enabled and core:is_enabled() and core._startup_provider39
        and core._startup_provider39() and core.smart_api or nil
end
local function players52(api)
    if api and api.forecast_players52 then return api:forecast_players52() end
    local pm=Managers and Managers.player
    return pm and pm.players and pm:players() or nil
end
local function ammo_slot_standalone52(unit_data,visual,slot)
    local component=unit_data:read_component(slot)
    local template=type(visual.weapon_template_from_slot)=='function' and visual:weapon_template_from_slot(slot)
    local hud=type(template)=='table' and template.hud_configuration
    if type(hud)=='table' and hud.uses_ammunition==false then return nil,'NOT_APPLICABLE' end
    if not component then return nil,'UNKNOWN' end
    local function valid(v) return type(v)=='number' and v>=0 and v<math.huge end
    local max_reserve=Ammo.max_ammo_in_reserve(component)
    if not valid(max_reserve) or max_reserve==0 then return nil,'UNKNOWN' end
    local reserve=Ammo.current_ammo_in_reserve(component)
    local clip=Ammo.current_ammo_in_clips(component)
    local max_clip=Ammo.max_ammo_in_clips(component)
    if not valid(reserve) or not valid(clip) or not valid(max_clip) then return nil,'UNKNOWN' end
    local max_total,total=max_reserve+max_clip,reserve+clip
    if not valid(max_total) or not valid(total) or max_total<=0 or max_total<max_reserve
        or max_total<max_clip or total<reserve or total<clip then return nil,'UNKNOWN' end
    return {slot=slot,reserve=reserve,max_reserve=max_reserve,clip=clip,max_clip=max_clip,
        current_total=total,max_total=max_total,missing_ratio=math.max(0,math.min(1,1-total/max_total)),
        reserve_room=math.max(0,max_reserve-reserve),state='KNOWN'},'KNOWN'
end
local function ammo_state_for_player(player_unit,forecast)
    local api=shared_api52()
    if api and api.forecast_ammo52 then return api:forecast_ammo52(player_unit,not forecast) end
    if not player_unit or (ALIVE and not ALIVE[player_unit])
        or (HEALTH_ALIVE and not HEALTH_ALIVE[player_unit]) then return nil,'UNKNOWN','UNKNOWN' end
    local unit_data=ScriptUnit.has_extension(player_unit,'unit_data_system')
    local visual=ScriptUnit.has_extension(player_unit,'visual_loadout_system')
    if not unit_data or not visual then return nil,'UNKNOWN','UNKNOWN' end
    local non_ammo=0
    for i=1,2 do
        local slot=i==1 and 'slot_primary' or 'slot_secondary'
        local ok,value,status=pcall(ammo_slot_standalone52,unit_data,visual,slot)
        if ok and value then return value,'NATIVE_READ','KNOWN' end
        if ok and status=='NOT_APPLICABLE' then non_ammo=non_ammo+1 end
    end
    local status=non_ammo==2 and 'NOT_APPLICABLE' or 'UNKNOWN'
    return nil,status,status
end

local function should_pickup_ammo_for_player(player_unit, pickup_id)
    local missing_threshold = ammo_missing_threshold(pickup_id)
    if not missing_threshold then return false end

    local state = ammo_state_for_player(player_unit)
    if not state or state.reserve_room <= 0 then return false end

    -- One percentage point of tolerance exists only to avoid cancelling a pickup at the
    -- boundary because of rounding / a single round. There is no pickup-waste veto.
    return state.missing_ratio + 1e-6 >= missing_threshold - AMMO_NEAR_THRESHOLD_GRACE
end

local function slot_is_empty(player_unit, slot_name)
    local visual_loadout_extension = player_unit and ScriptUnit.has_extension(player_unit, "visual_loadout_system")
    if not visual_loadout_extension or not visual_loadout_extension.weapon_template_from_slot then return false end
    return visual_loadout_extension:weapon_template_from_slot(slot_name) == nil
end

local function deployed_ammo_charges(unit)
    local gs_manager = Managers.state and Managers.state.game_session
    local spawner = Managers.state and Managers.state.unit_spawner
    local game_session = gs_manager and gs_manager:game_session()
    if not game_session or not spawner or not unit or not ALIVE[unit] then return nil end
    local ok_id, game_object_id = pcall(spawner.game_object_id, spawner, unit)
    if not ok_id or not game_object_id then return nil end
    local ok_charges, charges = pcall(GameSession.game_object_field, game_session, game_object_id, "charges")
    if not ok_charges or type(charges) ~= "number" then return nil end
    return charges
end

local function should_use_deployed_ammo(player_unit, unit)
    if mod:get("pickup_ammo") ~= true then return false, "loose_ammo_toggle_off" end
    if mod:get("auto_use_deployed_ammo") ~= true then return false, "crate_toggle_off" end
    if local_used_deployed_ammo[unit] then return false, "already_used_once" end
    local state,source = ammo_state_for_player(player_unit)
    if not state then return false, source=="NOT_APPLICABLE" and "no_ammunition_weapon" or "no_ranged_ammo_state" end
    if state.reserve_room <= 0 then return false, "reserve_full" end
    local charges = deployed_ammo_charges(unit)
    if not finite41(charges) or charges%1~=0 then return false, "unknown_crate_charges" end
    if charges <= 0 then return false, "empty_crate" end
    -- Even when SmartDefense just placed the crate, do not spend a team charge
    -- merely because a handoff is fresh: the player's >=65% shortage remains
    -- mandatory. The handoff only gives this exact eligible crate priority.
    if state.missing_ratio + 1e-6 < DEPLOYED_AMMO_MISSING_THRESHOLD then
        return false, "below_65pct_missing"
    end
    return true, "eligible"
end

local function note_deployed_ammo(unit, reason)
    local now = main_time()
    if now==nil then return end
    if unit == last_deployed_ammo_note_unit and reason == last_deployed_ammo_note_reason
        and now - last_deployed_ammo_note_t < 8.0 then return end
    last_deployed_ammo_note_unit = unit
    last_deployed_ammo_note_reason = reason
    last_deployed_ammo_note_t = now
    mod:info("AutoLoot DEPLOYED AMMO target=%s decision=%s vanilla_selected=true remaining_charges=%s auto_once_used=%s",
        tostring(unit), tostring(reason), tostring(deployed_ammo_charges(unit)),
        tostring(local_used_deployed_ammo[unit] == true))
end

-- SmartDefense calls this only for the exact new ammo crate it just confirmed as placed.
-- It does not interact directly; AutoLoot still uses the normal authority-confirmed E path.
function mod.prioritize_deployed_ammo(unit, seconds)
    local c=context41()
    local core=get_mod("SmartCombatCore")
    local tx=core and core._v44_tx
    local ext=witness51(unit)
    if not mod:is_enabled() or not c or not core or not core.is_enabled or not core:is_enabled()
        or not core._startup_provider39 or not core._startup_provider39() or not tx or not ext or not Unit.has_data(unit,"pickup_type")
        or Unit.get_data(unit,"pickup_type")~="ammo_cache_deployable" then return false end
    local eligible,reason=should_use_deployed_ammo(c.owner,unit)
    if not eligible then note_deployed_ammo(unit,reason);return false end
    S.handoff[unit]={ctx=c,ext=ext,tx=tx}
    -- No cooldown reset, no target substitution. The next valid parser opportunity uses
    -- the original selected unit/node and the same exact native category policy.
    return true
end

-- Public read-only cooperation API used by SmartDefense 4.4 and the teammate ammo ping.
-- It never changes pickup ownership or the user's thresholds.
function mod.ammo_state(player_unit)
    return ammo_state_for_player(player_unit)
end

function mod.would_pickup_ammo(player_unit, pickup_id)
    -- Public intent API: include the user's AutoLoot ammo toggle, not only the threshold math.
    return mod:get("pickup_ammo") == true and should_pickup_ammo_for_player(player_unit, pickup_id)
end

function mod.smart_action_busy()
    return S.pending~=nil or S.active~=nil
end

-- V4.4 critical-teammate ammo ping. This is deliberately informational only:
--   * own AutoLoot decision always wins,
--   * <=25% ammo teammate, pickup physically near that teammate,
--   * max one automatic ping per teammate / 60 s,
--   * the same loose-ammo unit is never auto-pinged twice.
local TEAM_AMMO_CRITICAL_REMAINING = 0.25
local TEAM_AMMO_PING_RADIUS = 7.0
local TEAM_AMMO_PING_COOLDOWN = 60.0
local TEAM_AMMO_PING_SCAN = 0.40
local teammate_last_ammo_ping = setmetatable({}, { __mode = "k" })
local ammo_unit_pinged = setmetatable({}, { __mode = "k" })
local next_team_ammo_ping_scan_t = 0

local function unit_position_safe(unit)
    if not unit or not ALIVE[unit] then return nil end
    local ok, p = pcall(Unit.world_position, unit, 1)
    return ok and p or nil
end

local function native_ping_unit(player_unit, target_unit)
    if not player_unit or not target_unit or not ALIVE[target_unit] then return false end
    local ext_mgr = Managers.state and Managers.state.extension
    local smart_tag_system = ext_mgr and ext_mgr:system("smart_tag_system") or nil
    if not smart_tag_system or not smart_tag_system.set_contextual_unit_tag then return false end
    local compat=get_mod("DT13Compat")
    if not compat or not compat.smarttag_context_admit35
        or not compat.smarttag_context_admit35(player_unit,target_unit,smart_tag_system,false) then return false end
    local ok, result = pcall(smart_tag_system.set_contextual_unit_tag, smart_tag_system, player_unit, target_unit, false)
    return ok and result ~= false
end

local function human_teammates(lp, shared)
    local out = {}
    local players = players52(shared)
    if not players then return out end
    for _, p in pairs(players) do
        local u = p and p.player_unit
        if p ~= lp and u and ALIVE[u] then
            local human, handled
            if shared and shared.forecast_player_human then
                human, handled = shared:forecast_player_human(p)
            end
            if not handled and p.is_human_controlled then
                local ok, value = pcall(p.is_human_controlled, p)
                human = ok and value == true
            end
            if human == true then out[#out + 1] = { player = p, unit = u } end
        end
    end
    return out
end

local function teammate_ammo_ping_tick(now_t, player_unit, lp)
    if mod:get("critical_teammate_ammo_ping") == false then return end
    if now_t < next_team_ammo_ping_scan_t then return end
    next_team_ammo_ping_scan_t = now_t + TEAM_AMMO_PING_SCAN

    if not player_unit or not ALIVE[player_unit] then return end

    local ext_mgr = Managers.state and Managers.state.extension
    local interactee_system = ext_mgr and ext_mgr:system("interactee_system") or nil
    local map = interactee_system and rawget(interactee_system, "_unit_to_extension_map") or nil
    if not map then return end

    local shared = shared_api52()
    local teammates = human_teammates(lp, shared)
    if #teammates == 0 then return end
    -- One coherent ammo/position snapshot per player per informational scan.
    -- Do not repeat a native inventory read for every loose-ammo object.
    local eligible={}
    for i=1,#teammates do
        local item=teammates[i]
        if now_t-(teammate_last_ammo_ping[item.player] or -100)>=TEAM_AMMO_PING_COOLDOWN then
            local a=ammo_state_for_player(item.unit,true)
            if a and a.max_total>0 and a.current_total/a.max_total<=TEAM_AMMO_CRITICAL_REMAINING+1e-6 then
                eligible[#eligible+1]=item
            end
        end
    end
    if #eligible==0 then return end
    local own=ammo_state_for_player(player_unit,true)
    local function own_would_pickup(ptype)
        local threshold=ammo_missing_threshold(ptype)
        return mod:get('pickup_ammo')==true and own and threshold and own.reserve_room>0
            and own.missing_ratio+1e-6>=threshold-AMMO_NEAR_THRESHOLD_GRACE
    end
    local function distance(a,b)
        if shared and shared.forecast_distance then
            local d=shared:forecast_distance(a,b)
            if d~=nil then return d end
        end
        local x,y=unit_position_safe(a),unit_position_safe(b)
        return x and y and Vector3.distance(x,y) or nil
    end

    -- Pick at most one target per scan. Large ammo wins, then nearest to the critical player.
    local best_unit, best_player, best_score = nil, nil, -math.huge
    for unit in pairs(map) do
        if unit and ALIVE[unit] and not ammo_unit_pinged[unit] and Unit.has_data(unit, "pickup_type") then
            local ptype = Unit.get_data(unit, "pickup_type")
            if (ptype == "small_clip" or ptype == "large_clip")
                and not own_would_pickup(ptype) then
                for i=1,#eligible do
                    local item=eligible[i]
                    local d=distance(unit,item.unit)
                    if d and d<=TEAM_AMMO_PING_RADIUS then
                        local score=(ptype=="large_clip" and 100 or 0)+(TEAM_AMMO_PING_RADIUS-d)
                        if score>best_score then best_unit,best_player,best_score=unit,item.player,score end
                    end
                end
            end
        end
    end

    if best_unit and best_player and native_ping_unit(player_unit, best_unit) then
        ammo_unit_pinged[best_unit] = true
        teammate_last_ammo_ping[best_player] = now_t
        mod:info("AutoLoot team ammo ping requested: critical teammate near %s", tostring(Unit.get_data(best_unit, "pickup_type")))
    end
end

-- Read-only diagnostic: a crate near the player is not a valid AutoLoot target
-- unless the game's OWN interactor selects it. Never replace that client/server target.
-- Scan at most once per 2 seconds, log at most once per 15 seconds when eligible.
local function nearby_deployed_ammo_diagnostic(now_t)
    if now_t < next_near_deployed_ammo_scan_t then return end
    next_near_deployed_ammo_scan_t = now_t + 2.0
    if now_t - last_near_deployed_ammo_note_t < 15.0 then return end
    if mod:get("pickup_ammo") ~= true or mod:get("auto_use_deployed_ammo") ~= true then return end
    local pm = Managers.player
    local player = pm and pm:local_player_safe(1)
    local player_unit = player and player.player_unit
    local state = ammo_state_for_player(player_unit)
    if not state or state.reserve_room <= 0 or state.missing_ratio + 1e-6 < DEPLOYED_AMMO_MISSING_THRESHOLD then return end
    local player_position = unit_position_safe(player_unit)
    if not player_position then return end
    local ext = Managers.state and Managers.state.extension
    local interactee = ext and ext:system("interactee_system")
    local map = interactee and rawget(interactee, "_unit_to_extension_map")
    if not map then return end
    local current_target = local_interactor_target()
    for unit in pairs(map) do
        if unit and ALIVE[unit] and unit ~= current_target
            and Unit.has_data(unit, "pickup_type") and Unit.get_data(unit, "pickup_type") == "ammo_cache_deployable" then
            local pos = unit_position_safe(unit)
            if pos and Vector3.distance(player_position, pos) <= 3.0 then
                local eligible = should_use_deployed_ammo(player_unit, unit)
                if eligible then
                    last_near_deployed_ammo_note_t = now_t
                    mod:info("AutoLoot DEPLOYED AMMO nearby but NOT selected by vanilla interactor (<=3m); face crate for server-authoritative auto E; unit=%s", tostring(unit))
                    return
                end
            end
        end
    end
end

local function should_pickup_grenade(player_unit)
    local a=ScriptUnit.has_extension(player_unit,"ability_system")
    if not a or not a.ability_is_equipped or not a.equipped_ability_name or not a.uses_ability_charges
        or not a.remaining_ability_charges or not a.max_ability_charges then return false end
    local slot="grenade_ability"
    local equipped=a:ability_is_equipped(slot)
    local name=a:equipped_ability_name(slot)
    if type(equipped)~="table" or type(name)~="string" or equipped.name~=name
        or a:uses_ability_charges(slot)~=true then return false end
    local current,maximum=a:remaining_ability_charges(slot),a:max_ability_charges(slot)
    return native_node41(current) and native_node41(maximum) and maximum>0 and current<maximum
    -- Disabled ability and talent restrictions are additionally checked by native
    -- interactor:can_interact -> GrenadeInteraction.interactor_condition_func.
end
local FREE_EXPEDITION={expedition_currency_small_tier_1="expeditions_currency",expedition_currency_small_tier_2="expeditions_currency",
    expedition_loot_small_tier_1="expeditions_loot",expedition_loot_small_tier_2="expeditions_loot",
    expedition_loot_small_tier_3="expeditions_loot",expedition_loot_player_drop="expeditions_loot"}
local MATERIALS={small_metal=true,large_metal=true,small_platinum=true,large_platinum=true}
local function known_free41(unit,ptype,kind)
    local mechanism=Managers and Managers.mechanism
    local name=mechanism and mechanism.mechanism_name and mechanism:mechanism_name()
    if type(name)~="string" or name=="" then return false end
    local manager=Managers.state and Managers.state.game_mode
    local gm=manager and manager.game_mode and manager:game_mode()
    local mode=gm and gm.name and gm:name()
    if type(mode)~="string" or mode=="" then return false end
    if name~="expedition" and mode~="expedition" then return true end
    if name~="expedition" or mode~="expedition" then return false end
    if not gm or not gm.is_store_product or not gm.get_active_safe_zone_section or not gm.in_safe_zone
        or not gm._store_handler or not gm._generation_handler then return false end
    if gm:is_store_product(unit)~=false then return false end
    local section=gm:get_active_safe_zone_section()
    local safe=gm:in_safe_zone()
    -- Native selection can be refreshed after the input parser. Inside a store
    -- or an unqualified transition, do not risk an E intended for a free object
    -- being consumed by a paid target. Outside that zone, distinguish identities.
    if safe~=false then return false end
    -- A false store lookup can precede registration RPCs. Inside an active/unknown
    -- store context, an identity offered by that section is not proven free.
    if section then
        local products=section.store_info and section.store_info.pickups
        if type(products)~="table" then return false end
        if products[kind]==nil and (not ptype or products[ptype]==nil) then return true end
        -- Sold identity is not proof of a paid instance. The host can establish
        -- a complete stocked map; on clients only a positive non-store origin
        -- is sufficient, since registration RPCs may still be missing.
        if gm._store_handler._is_server==true and section.store_stocked==true then return true end
        local origin=Unit.has_data(unit,"pickup_spawner_unit") and Unit.get_data(unit,"pickup_spawner_unit") or nil
        if not origin and Unit.level(unit) then origin=unit end
        if not origin or not ALIVE[origin] or type(section.store_units)~="table" then return false end
        for _,store_unit in ipairs(section.store_units) do
            if not ALIVE[store_unit] or store_unit==origin or store_unit==unit then return false end
        end
        return Unit.level(origin)~=nil
    end
    -- No current section and positively resumed gameplay: native store lookup has
    -- no active purchase map. Unknown safe-zone state is not free evidence.
    return safe==false
end
local function proximity_candidate_enabled(unit,ext,owner)
    if not owner or not unit or witness51(unit)~=ext then return false end
    local kind=ext:interaction_type()
    local ptype=Unit.has_data(unit,"pickup_type") and Unit.get_data(unit,"pickup_type") or nil
    if not known_free41(unit,ptype,kind) then return false end
    if kind=="chest" then
        return mod:get("open_chests")==true and ScriptUnit.has_extension(unit,"chest_system")~=nil
    end
    if kind=="forge_material" then return MATERIALS[ptype]==true and mod:get("pickup_materials")==true end
    if ptype and FREE_EXPEDITION[ptype]==kind then return mod:get("pickup_expedition_materials")==true end
    if kind=="grenade" and ptype=="small_grenade" then
        return mod:get("pickup_grenades")==true and should_pickup_grenade(owner)
    end
    if kind=="pocketable" and STIMM_PICKUP_TYPES[ptype] then
        return mod:get("pickup_stimms")==true and slot_is_empty(owner,"slot_pocketable_small")
    end
    if kind=="pocketable" and LARGE_POCKETABLE_TYPES[ptype] then
        return mod:get("pickup_crates")==true and slot_is_empty(owner,"slot_pocketable")
    end
    if kind=="ammunition" and ptype=="ammo_cache_deployable" then
        local eligible,reason=should_use_deployed_ammo(owner,unit)
        note_deployed_ammo(unit,reason)
        return eligible
    end
    if kind=="ammunition" and (ptype=="small_clip" or ptype=="large_clip") then
        return mod:get("pickup_ammo")==true and should_pickup_ammo_for_player(owner,ptype)
    end
    return false
end
local function arm_proximity_candidate(unit,node,ext,c)
    if not c or not unit or not native_node41(node) or not ext or witness51(unit)~=ext
        or not proximity_candidate_enabled(unit,ext,c.owner) then return end
    local token=S.fixed
    S.selection={ctx=c,unit=unit,node=node,ext=ext,kind=ext:interaction_type(),
        fixed95=token and token.ctx==c and not token.resim and token.frame or nil}
end
local function eligible51(tx,c,component)
    if not same41(tx,c,component) or component.state~="waiting_to_interact"
        or not proximity_candidate_enabled(tx.unit,tx.ext,c.owner) then return false end
    tx.retry95=nil
    local e=tx.ext
    if e:is_electrified()~=false or e:ui_interaction() or e:infinite_interaction() then return false end
    local origin=Unit.has_data(tx.unit,"pickup_spawner_unit") and Unit.get_data(tx.unit,"pickup_spawner_unit")
    local chest=origin and ALIVE[origin] and ScriptUnit.has_extension(origin,"chest_system")
    if chest and (e:active()~=true or e._spawn_cooldown~=nil
        or type(chest._locked_pickups)=="table" and chest._locked_pickups[e]~=nil) then return false end
    local i=c.interactor
    if i:can_interact(tx.unit,tx.kind)~=true then return false end
    local interaction=i:interaction(tx.kind)
    -- Native class input, not translated HUD description or a guessed override.
    if not interaction or interaction:interaction_input()~="interact_pressed" or e:interaction_input()~="interact_pressed" then return false end
    local hold=e:hold_required()
    if type(hold)~="boolean" or fenced41(tx.unit,tx.ext,c,tx) then return false end
    tx.hold=hold
    return true
end
local function current_auto_candidate(c)
    local component=c.interactor._interaction_component
    local s=S.selection
    if same41(s,c,component) and component.state=="waiting_to_interact" then return s,component end
end
local function queue_interaction_request(candidate,c,handler,frame)
    if S.pending or S.active then return nil end
    S.next_id=S.next_id+1
    local tx={id=S.next_id,ctx=c,unit=candidate.unit,node=candidate.node,ext=candidate.ext,
        kind=candidate.kind,hold=candidate.hold,handler=handler,frame=frame,automatic=true,
        attempts95=candidate.retry95 and (candidate.retry95.attempts95 or 1)+1 or 1}
    S.pending=tx
    return tx
end
-- Preserve the exact four-return native selection contract including nil and zero.
local function observe_selection41(func,self,unit,...)
    local target,node,focus,focus_node=func(self,unit,...)
    if unit==local_unit51() then
        local c=context41()
        if c and c.interactor==self then
            -- Departure alone neither proves a failed attempt nor resets its
            -- budget. Native requalification below works without aim-away.
            S.selection=nil
            if target then arm_proximity_candidate(target,node,witness51(target),c) end
        end
    end
    return target,node,focus,focus_node
end
mod:hook("InteractorExtension","_find_interaction_object",observe_selection41)
mod:hook("InteractorExtension","_find_interaction_object_3p",observe_selection41)
-- A HUD presentation is only supplementary: it must match the current native
-- selection and actual component, never supply a wildcard actor node.
local function arm_pickup(data)
    local c=context41()
    local component=c and c.interactor._interaction_component
    if not component or component.state~="waiting_to_interact" or c.interactor._show_interaction_ui~=true
        or data.interactor_extension~=c.interactor or data.interactee_unit~=component.target_unit
        or data.interactee_extension~=witness51(component.target_unit) then return end
    -- Only a native component can supply the actual actor node. A focus-only HUD
    -- prompt or stale presentation never supplies a candidate.
    if not current_auto_candidate(c) then
        arm_proximity_candidate(component.target_unit,component.target_actor_node_index,data.interactee_extension,c)
    end
end
mod:hook_safe("HudElementInteraction","update",function(self)
    local data=self._active_presentation_data
    if data then arm_pickup(data) end
end)

mod:hook_safe("HumanInputHandler","_parse_input",function(self,cache,service,index)
    local c=context41()
    if not c or self~=c.handler or self._player~=c.player or self._input_cache~=cache
        or not native_node41(self._frame) or self._frame==0 or not native_node41(index) or index==0
        or not self._buffer_index or self:_buffer_index(self._frame)~=index then return end
    local component=c.interactor._interaction_component
    local ud=c.interactor._unit_data_extension
    if not component or not ud or ud.is_resimulating~=false then return end
    local lookup=self._action_lookup
    if not lookup then return end
    local press,hold=input_cache_get(cache,lookup,"interact_pressed",index),input_cache_get(cache,lookup,"interact_hold",index)
    if press==true or hold==true then
        -- Manual E wins and may own a later same-target receipt. Never reattribute it.
        local f=component.target_unit and S.fences[component.target_unit]
        if f and f.ctx==c then f.automatic=false end
        if S.pending then S.pending.automatic=false;fence51(S.pending,"MANUAL_TAKEOVER") end
        if S.active then S.active.automatic=false;fence51(S.active,"MANUAL_TAKEOVER") end
        S.pending,S.active=nil,nil
        return
    end
    local active=S.active
    if active and (not same41(active,c,component) or component.state~="is_interacting") then
        fence51(active,"LOCAL_TERMINAL_UNKNOWN");S.active=nil;active=nil
    end
    if S.pending then return end -- one edge, until native frame consumes or retires it
    local candidate=not active and current_auto_candidate(c) or nil
    local tx=active or candidate
    if not tx then return end
    local blocked,core,block_reason=external_interaction_owner_active(tx.unit,c,self,service)
    if blocked or press~=false or hold~=false or not action_unlocked41(service,"interact_pressed") then
        local reason=block_reason or (blocked and "OTHER_NATIVE_OWNER" or "UI_OR_INPUT_LOCK")
        if S.last_admission65~=reason then
            S.last_admission65=reason;mod:info("AutoLoot65 admission=%s",reason)
        end
        if active then fence51(active,"OWNER_OR_UI_YIELD");S.active=nil end
        return
    end
    -- Reload/ADS are not interaction owners. The native interactor and
    -- filtered E input decide whether an interaction starts; its own action
    -- consequences (including native reload cancellation) are untouched.
    local api=core.smart_api
    if active then
        -- The native duration/continuation remains authoritative; no elapsed-time cap.
        if active.hold and active.ext:hold_required()==true then
            if action_unlocked41(service,"interact_hold") then
                input_cache_set(cache,lookup,"interact_hold",index,true)
            else
                fence51(active,"UI_HOLD_YIELD");S.active=nil
            end
        end
        return
    end
    if not candidate or not eligible51(candidate,c,component) then
        if S.last_admission65~="NATIVE_INTERACTION_NOT_ADMITTED" then
            S.last_admission65="NATIVE_INTERACTION_NOT_ADMITTED"
            mod:info("AutoLoot65 admission=NATIVE_INTERACTION_NOT_ADMITTED")
        end
        return
    end
    if candidate.hold and not action_unlocked41(service,"interact_hold") then return end
    local request=queue_interaction_request(candidate,c,self,self._frame)
    if request and input_cache_set(cache,lookup,"interact_pressed",index,true) then
        request.cache_index=index
        if request.hold then input_cache_set(cache,lookup,"interact_hold",index,true) end
        local ud=ScriptUnit.has_extension(c.owner,"unit_data_system")
        local af_ok,af=pcall(function() return ud and ud:read_component("alternate_fire") end)
        if not af_ok then af=nil end
        local reload_ok,reload65,why65=pcall(function()
            if api and api.reload_protection19 then return api:reload_protection19(c.owner,cache,lookup,index) end
        end)
        if not reload_ok then reload65=nil;why65="diagnostic_unavailable" end
        S.last_admission65=nil
        mod:info("AutoLoot65 admission=NATIVE_E_ADMITTED ads=%s reload=%s reload_evidence=%s",tostring(af and af.is_active==true),tostring(reload65),tostring(why65))
        mod:info("AutoLoot41 DELIVERED id=%s frame=%s unit=%s node=%s type=%s",tostring(request.id),tostring(request.frame),tostring(request.unit),tostring(request.node),request.kind)
    else
        S.pending=nil
    end
end)

-- Native fixed_update defines the consumed frame. Do not equate render/HUD time
-- or the parser ring index with a network acknowledgement. Return arity preserved.
local function pack41(...) return {n=select("#",...),...} end
mod:hook("InteractorExtension","fixed_update",function(func,self,unit,dt,t,frame,context)
    local c=unit==local_unit51() and context41() or nil
    if not c or c.interactor~=self then return func(self,unit,dt,t,frame,context) end
    local resim=self._unit_data_extension and self._unit_data_extension.is_resimulating
    local token={ctx=c,frame=frame,resim=resim~=false,timer_seen95=false}
    S.fixed=token
    local result=pack41(func(self,unit,dt,t,frame,context))
    if S.fixed==token then S.fixed=nil end
    if S.ctx==c and not token.resim then
        local pending=S.pending
        if pending and pending.ctx==c and finite41(frame) and frame>=pending.frame then
            local now=main_time()
            -- Only an actually consumed exact fixed frame with no native
            -- timer/start observation can qualify a missed local edge.
            if frame==pending.frame and not token.timer_seen95 and not pending.start_seen95
                and not pending.authority_observed and now then
                pending.no_local_start95=true
                pending.retry_at95=now+0.5*(pending.attempts95 or 1)
            end
            fence51(pending,"DELIVERED_NO_QUALIFIED_START");S.pending=nil
        end
        local active=S.active
        local component=self._interaction_component
        if active and active.ctx==c and (not same41(active,c,component) or component.state~="is_interacting") then
            fence51(active,"LOCAL_TERMINAL_UNKNOWN");S.active=nil
        end
    end
    return unpack(result,1,result.n)
end)
mod:hook_safe("InteractorExtension","_start_interaction_timer",function(self,t)
    local tx,token=S.pending,S.fixed
    local c=S.ctx
    if token and c and self==c.interactor and token.ctx==c then token.timer_seen95=true end
    local component=self._interaction_component
    local human=self._input_extension and self._input_extension._human_unit_input
    if not tx or not token or not c or token.resim or token.ctx~=c or self~=c.interactor
        or not human or human._input_handler~=tx.handler or human._frame~=token.frame
        or token.frame~=tx.frame or tx.handler:_buffer_index(token.frame)~=tx.cache_index
        or input_cache_get(tx.handler._input_cache,tx.handler._action_lookup,"interact_pressed",tx.cache_index)~=true
        or not same41(tx,c,component) then return end
    S.pending=nil;S.active=tx;tx.started=true
    mod:info("AutoLoot41 LOCAL_START id=%s frame=%s unit=%s node=%s",tostring(tx.id),tostring(tx.frame),tostring(tx.unit),tostring(tx.node))
end)
-- Observe starts even when the stricter local timer attribution failed.
-- Client RPC starts carry no request nonce; they veto retry, not prove ownership.
mod:hook_safe("InteracteeExtension","started",function(self,owner)
    local c=S.ctx
    local unit=self and self._unit
    if not c or owner~=c.owner or not unit then return end
    for _,tx in pairs({S.pending,S.active,S.fences[unit]}) do
        if tx.ctx==c and tx.ext==self and tx.unit==unit then
            tx.start_seen95=true;tx.retry_at95=nil
        end
    end
end)
local function observe_terminal41(ext,owner,result,origin)
    local c=S.ctx
    local unit=ext and ext._unit
    if not c or not unit or not owner or owner~=c.owner then return end
    local tx=S.active
    if not tx or tx.unit~=unit or tx.ext~=ext or tx.ctx~=c then
        tx=S.fences[unit]
        if not tx or tx.ext~=ext or tx.ctx~=c then
            tx=S.pending
            if not tx or tx.unit~=unit or tx.ext~=ext or tx.ctx~=c then return end
        end
    end
    -- Native RPC contains no AutoLoot nonce. Record exact owner/object result,
    -- not guaranteed attribution after manual takeover or ambiguous prediction.
    if origin=="LOCAL_CANCEL" then
        fence51(tx,"LOCAL_CANCEL_UNKNOWN")
    else
        if tx.authority_observed then return end
        tx.authority_observed=true
        tx.native_result=result
        tx.host_correlated=origin=="HOST_NATIVE_STOP" and S.active==tx and S.fixed~=nil and S.fixed.ctx==c
        tx.retry_at95=nil
        if tx.host_correlated and tx.automatic and tx.started
            and (result=="stopped_holding" or result=="interaction_cancelled") then
            local now=main_time()
            if now then tx.retry_at95=now+0.5*(tx.attempts95 or 1) end
        end
        -- A late result for the earlier fence may race a newly delivered edge.
        -- It must not be reinterpreted as a second automatic success.
        local pending=S.pending
        if pending and pending~=tx and pending.unit==unit and pending.ext==ext and pending.ctx==c then
            pending.authority_observed=true;pending.automatic=false;pending.retry_at95=nil
            pending.native_result=result;fence51(pending,"NATIVE_TERMINAL_OVERLAP95");S.pending=nil
        else
            fence51(tx,result=="success" and "NATIVE_SUCCESS" or "NATIVE_TERMINAL")
        end
        if tx.started and tx.automatic and result=="success" and ALIVE[unit]
            and Unit.has_data(unit,"pickup_type") and Unit.get_data(unit,"pickup_type")=="ammo_cache_deployable" then
            S.used[unit]=true;S.handoff[unit]=nil
        end
        mod:info("AutoLoot41 NATIVE_TERMINAL id=%s origin=%s result=%s auto_start=%s",tostring(tx.id),origin,tostring(result),tostring(tx.started==true and tx.automatic==true))
    end
    if S.active==tx then S.active=nil end
    if S.pending==tx then S.pending=nil end
    -- Client RPCs never authorize retry of a started unknown transaction.
    -- A different eligible object is never delayed by this fence.
end
mod:hook_safe("InteracteeExtension","stopped",function(self,result,owner)
    if self._is_server==true then observe_terminal41(self,owner,result,"HOST_NATIVE_STOP") end
end)
mod:hook("InteracteeSystem","rpc_interaction_stopped",function(func,self,channel,unit_id,is_level_unit,owner_id,result_id)
    local c=context41()
    local manager=Managers.state and Managers.state.extension
    if not c or self._is_server~=false or not manager or not manager.system
        or manager:system("interactee_system")~=self then
        return func(self,channel,unit_id,is_level_unit,owner_id,result_id)
    end
    local spawner=c.spawner
    local unit=spawner:unit(unit_id,is_level_unit)
    local owner=spawner and owner_id~=-1 and spawner:unit(owner_id) or nil
    local ext=unit and self._unit_to_extension_map and self._unit_to_extension_map[unit]
    local result_name=NetworkLookup and NetworkLookup.interaction_result and NetworkLookup.interaction_result[result_id]
    local result=pack41(func(self,channel,unit_id,is_level_unit,owner_id,result_id))
    if c and S.ctx==c and ext and result_name then observe_terminal41(ext,owner,result_name,"SERVER_RPC") end
    return unpack(result,1,result.n)
end)
mod:hook("InteractorExtension","cancel_interaction",function(func,self,t)
    local c=S.ctx
    local tx=S.active
    local qualified=c and self==c.interactor and self._is_server==false
        and same41(tx,c,self._interaction_component) and self:is_interacting()==true
    local result=pack41(func(self,t))
    if qualified and S.ctx==c and S.active==tx and self:is_interacting()==false then
        observe_terminal41(tx.ext,c.owner,"interaction_cancelled","LOCAL_CANCEL")
    end
    return unpack(result,1,result.n)
end)
-- Piggyback on the existing informational scan cadence; only our own exact
-- bookkeeping is inspected, never another world scan or an admission delay.
local function prune41()
    local cursor=S.prune_cursor
    if cursor and S.fences[cursor]==nil then cursor=nil end
    for _=1,32 do
        local unit,f=next(S.fences,cursor)
        if not unit then cursor=nil;break end
        if witness51(unit)~=f.ext then
            S.fences[unit]=nil;S.handoff[unit]=nil;cursor=nil
        else cursor=unit end
    end
    S.prune_cursor=cursor
end
function mod.update(dt)
    local c=context41()
    if not c then return end
    local now=main_time()
    if now~=nil then
        if now>=next_near_deployed_ammo_scan_t then prune41() end
        teammate_ammo_ping_tick(now,c.owner,c.player)
        nearby_deployed_ammo_diagnostic(now)
    end
end
mod.on_disabled=function() retire41("DISABLED") end
mod.on_unload=function() retire41("UNLOAD") end
