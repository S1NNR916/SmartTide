local mod = get_mod("AutoLoot")

local Ammo = require("scripts/utilities/ammo")

local pickup = false
local pickup_target_unit = nil
local pickup_action_name = "interact_pressed"
local pickup_hold_required = false
local cooldown = 0.0
local proximity_target_unit = nil
local proximity_target_node = 0
local proximity_action_name = "interact_pressed"
local proximity_hold_required = false
local proximity_candidate_is_360 = false
local proximity_armed_until = 0
local local_used_deployed_ammo = setmetatable({}, { __mode = "k" })
local local_deployed_ammo_inflight = nil
local forced_deployed_ammo_until = setmetatable({}, { __mode = "k" })
local last_deployed_ammo_note_unit = nil
local last_deployed_ammo_note_reason = nil
local last_deployed_ammo_note_t = -100
local next_near_deployed_ammo_scan_t = 0
local last_near_deployed_ammo_note_t = -100

-- V4.3.43: authoritative AutoLoot path.
--
-- The V4.3.41 test proved that fixed-frame input injection can drive the local interactor,
-- but that same test used a client-only 360-degree target. Darktide's InteractorExtension
-- independently chooses the interaction target on client and server from the first-person
-- look direction. A target invented only by the client therefore cannot be authoritative:
-- the client can predict START while the dedicated server selects no target at all.
--
-- V4.3.42 then tried to inject before parsing through InputService._get. Runtime logging
-- proved that seam is not used by this HumanInputHandler path in the current build: requests
-- were queued but never CAPTURED. V4.3.43 uses the same fixed-frame input_cache seam already
-- used successfully by SmartDefense and SmartPetCommander, but ONLY for a target that
-- vanilla InteractorExtension selected itself. That makes client/server target selection
-- reproducible and keeps the synthetic E inside Darktide's normal fixed-frame input stream.
local auto_request_target_unit = nil
local auto_request_target_node = 0
local auto_request_action_name = "interact_pressed"
local auto_request_hold_required = false
local auto_request_proximity = false
local auto_request_expires_t = 0
local auto_request_press_delivered = false
local auto_request_delivery_t = 0
local auto_request_id = 0
local next_auto_request_id = 0
-- Native owner/extension witness. An expired local prediction is not a
-- negative authority acknowledgement; retain an exact-target fence.
local request_owner51,request_ext51,active_owner51,active_ext51
local fenced51=setmetatable({}, {__mode="k"})
local scene51,owner51
local function local_unit51()
    local pm=Managers and Managers.player
    local p=pm and pm.local_player_safe and pm:local_player_safe(1)
    return p and p.player_unit,p
end
local function witness51(unit)
    return unit and ALIVE[unit] and ScriptUnit.has_extension(unit,"interactee_system") or nil
end
local function fence51(unit,ext,owner,reason)
    if unit and ext and owner then fenced51[unit]={ext=ext,owner=owner,reason=reason} end
end
local function eligible51(unit,owner,ext)
    if not owner or not ext then return false end
    local previous=fenced51[unit]
    if previous and previous.ext==ext then return false end
    if previous then fenced51[unit]=nil end
    if type(ext.can_interact)~="function" then return false end
    local ok,ready=pcall(ext.can_interact,ext,owner)
    return ok and ready==true
end

-- V4.3.39: once Darktide accepts an AutoLoot interaction, keep a transaction-local
-- snapshot independent of HudElementInteraction. The HUD presentation can disappear or
-- refresh while a hold interaction is still active; dropping `pickup` there used to make
-- InteractorExtension see interact_hold=false and cancel the interaction before success.
local active_auto_target_unit = nil
local active_auto_target_node = 0
local active_auto_hold_required = false
local active_auto_action_name = "interact_pressed"
local active_auto_interaction_type = nil
local active_auto_started_t = 0
local active_auto_proximity = false
local active_auto_hold_logged = false
local active_auto_authority_deadline_t = 0
local active_auto_local_start_request_id = 0

-- Authority-safe interaction profile.
-- V4.3.43 deliberately does NOT invent client-only 360 targets. AutoLoot only acts on a
-- vanilla-selected eligible target, so the dedicated server can select the same object.
local INTERACT_COOLDOWN = 0.55
local AUTO_REQUEST_TTL = 0.90
local AUTO_HOLD_REQUEST_TTL = 2.00
local AUTO_DELIVERY_ACCEPT_WINDOW = 0.30
local AUTO_AUTHORITY_CONFIRM_GRACE = 1.25
local AUTO_AUTHORITY_CONFIRM_HOLD_GRACE = 1.75
local PROXIMITY_ARM_TTL = 0.25

local function main_time()
    local time_manager = Managers.time
    if time_manager and time_manager.time then
        local ok, t = pcall(time_manager.time, time_manager, "main")
        if ok and type(t) == "number" then
            return t
        end
    end

    return 0
end

local function derived_hold_action(action_name)
    if not action_name or action_name == "interact_pressed" then
        return "interact_hold"
    end
    if action_name:sub(-8) == "_pressed" then
        return action_name:sub(1, -9) .. "_hold"
    end
    return "interact_hold"
end

local function clear_auto_request()
    request_owner51,request_ext51=nil,nil
    auto_request_target_unit = nil
    auto_request_target_node = 0
    auto_request_action_name = "interact_pressed"
    auto_request_hold_required = false
    auto_request_proximity = false
    auto_request_expires_t = 0
    auto_request_press_delivered = false
    auto_request_delivery_t = 0
    auto_request_id = 0
end

local function input_cache_get(cache, lookup, name, index)
    local idx = lookup and lookup[name]
    local slot = idx and cache and cache[idx]
    return slot and slot[index]
end

local function input_cache_set(cache, lookup, name, index, value)
    local idx = lookup and lookup[name]
    local slot = idx and cache and cache[idx]
    if slot then
        slot[index] = value
        return true
    end
    return false
end

local function fresh_deployed_ammo_forced(unit)
    local until_t = unit and forced_deployed_ammo_until[unit] or nil
    return until_t ~= nil and main_time() <= until_t
end

local function external_interaction_owner_active(target_unit)
    -- SmartDefense AutoUseHPStimm always owns/suppresses interact while its syringe
    -- transaction is committed. A V4.4 crate-deploy transaction normally owns interact too,
    -- except for the exact freshly deployed Ammo Crate handed off to AutoLoot: allowing that
    -- one refill through during the post-placement tail is what makes self-refill immediate.
    local ok, smart_defense = pcall(get_mod, "SmartCombatCore")
    if not ok or not smart_defense then return false end
    if smart_defense._med_tx ~= nil then return true end
    if smart_defense._v44_transaction_active then
        local ok_b, busy = pcall(smart_defense._v44_transaction_active)
        if ok_b and busy and not fresh_deployed_ammo_forced(target_unit) then return true end
    end
    return false
end

local function local_interactor_target()
    local player_manager = Managers.player
    local player = player_manager and player_manager:local_player_safe(1)
    local player_unit = player and player.player_unit
    if not player_unit or not ALIVE[player_unit] then
        return nil, 0
    end

    local interactor = ScriptUnit.has_extension(player_unit, "interactor_system")
    if not interactor then
        return nil, 0
    end

    local unit = interactor:target_unit()
    local component = interactor._interaction_component
    local node = component and component.target_actor_node_index or 0
    return unit, node
end

local function arm_proximity_candidate(unit, node, interactee_extension, is_360)
    if not unit or not interactee_extension then
        return
    end
    proximity_target_unit = unit
    proximity_target_node = node or 0
    proximity_action_name = interactee_extension:interaction_input() or "interact_pressed"
    proximity_hold_required = interactee_extension:hold_required() == true
    proximity_candidate_is_360 = is_360 == true
    proximity_armed_until = main_time() + PROXIMITY_ARM_TTL
end

local function current_auto_candidate()
    local now = main_time()
    if proximity_target_unit and ALIVE[proximity_target_unit] and now <= (proximity_armed_until or 0) then
        return proximity_target_unit, proximity_target_node, proximity_action_name, proximity_hold_required, proximity_candidate_is_360
    end
    if pickup and pickup_target_unit and ALIVE[pickup_target_unit] then
        return pickup_target_unit, 0, pickup_action_name, pickup_hold_required, false
    end
    return nil
end

local function queue_interaction_request(target_unit, target_node, action_name, hold_required, is_proximity)
    if not target_unit or not ALIVE[target_unit] or cooldown > 0 or active_auto_target_unit then
        return false
    end

    local now = main_time()
    local owner=local_unit51()
    local ext=witness51(target_unit)
    if not eligible51(target_unit,owner,ext) then return false end
    if auto_request_target_unit and auto_request_press_delivered then
        return false
    end
    clear_auto_request()
    next_auto_request_id = next_auto_request_id + 1
    auto_request_id = next_auto_request_id
    request_owner51,request_ext51=owner,ext
    auto_request_target_unit = target_unit
    auto_request_target_node = target_node or 0
    auto_request_action_name = action_name or "interact_pressed"
    auto_request_hold_required = hold_required == true
    auto_request_proximity = is_proximity == true
    auto_request_expires_t = now + (hold_required and AUTO_HOLD_REQUEST_TTL or AUTO_REQUEST_TTL)
    auto_request_press_delivered = false
    auto_request_delivery_t = 0
    cooldown = INTERACT_COOLDOWN

    mod:info(
        "AutoLoot fixed input queued: id=%s unit=%s node=%s action=%s hold=%s proximity=%s",
        tostring(auto_request_id), tostring(target_unit), tostring(target_node or 0),
        tostring(auto_request_action_name), tostring(auto_request_hold_required),
        tostring(auto_request_proximity)
    )
    return true
end

local function clear_active_auto_interaction()
    active_owner51,active_ext51=nil,nil
    active_auto_target_unit = nil
    active_auto_target_node = 0
    active_auto_hold_required = false
    active_auto_action_name = "interact_pressed"
    active_auto_interaction_type = nil
    active_auto_started_t = 0
    active_auto_proximity = false
    active_auto_hold_logged = false
    active_auto_authority_deadline_t = 0
    active_auto_local_start_request_id = 0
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
    syringe_broker_pocketable = true,
}

local LARGE_POCKETABLE_TYPES = {
    ammo_cache_pocketable = true,
    medical_crate_pocketable = true,
}

local function is_ammo_pickup(hud_description)
    return hud_description == "loc_pickup_consumable_large_clip_01"
        or hud_description == "loc_pickup_consumable_small_clip_01"
end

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
    return core and (not core.is_enabled or core:is_enabled()) and core.smart_api or nil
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
    if not visual_loadout_extension then return false end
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
    if charges ~= nil and charges <= 0 then return false, "empty_crate" end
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
    if unit and ALIVE[unit]
        and Unit.has_data(unit, "pickup_type")
        and Unit.get_data(unit, "pickup_type") == "ammo_cache_deployable" then
        local player = Managers.player and Managers.player:local_player_safe(1)
        local player_unit = player and player.player_unit
        -- Report an accepted handoff to SmartDefense ONLY if an automatic refill
        -- is currently legitimate. Do not claim success for a disabled toggle,
        -- an empty/full weapon or a team-only crate deployment.
        local eligible, reason = should_use_deployed_ammo(player_unit, unit)
        if not eligible then
            note_deployed_ammo(unit, reason)
            return false
        end
        forced_deployed_ammo_until[unit] = main_time() + math.max(12.0, tonumber(seconds) or 7.0)
        -- Do not let an unrelated post-interaction debounce delay the crate we just placed.
        cooldown = 0
        if auto_request_target_unit and auto_request_target_unit ~= unit and not active_auto_target_unit
            and not auto_request_press_delivered then
            clear_auto_request()
        end
        -- Best case: the placement view still has the new crate as vanilla's exact target.
        -- Arm it immediately instead of waiting for the next HUD/proximity pass.
        local current_unit, current_node = local_interactor_target()
        if current_unit == unit then
            local ie = ScriptUnit.has_extension(unit, "interactee_system")
            if ie then
                arm_proximity_candidate(unit, current_node, ie, false)
            end
        end
        mod:info("AutoLoot prioritized eligible newly deployed ammo cache: unit=%s shortage>=65%%; vanilla target=%s; one auto-use max",
            tostring(unit), tostring(current_unit == unit))
        return true
    end
    return false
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
    return active_auto_target_unit ~= nil or auto_request_target_unit ~= nil or pickup == true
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
    if not ScriptUnit.has_extension(target_unit, "smart_tag_system") then return false end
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
        mod:info("AutoLoot team ammo ping: critical teammate near %s", tostring(Unit.get_data(best_unit, "pickup_type")))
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
    local current_charges, max_charges
    local shared = shared_api52()
    if shared and shared.forecast_ability52 then
        current_charges = shared:forecast_ability52(player_unit, "remaining_ability_charges", "grenade_ability")
        max_charges = shared:forecast_ability52(player_unit, "max_ability_charges", "grenade_ability")
    else
        local ability_extension = ScriptUnit.has_extension(player_unit, "ability_system")
        if not ability_extension then return false end
        current_charges = ability_extension:remaining_ability_charges("grenade_ability")
        max_charges = ability_extension:max_ability_charges("grenade_ability")
    end

    if current_charges == nil or max_charges == nil or max_charges <= 0 then
        return false
    end

    return current_charges < max_charges
end

local function starts_with(value, prefix)
    return type(value) == "string" and value:find(prefix, 1, true) == 1
end

local function proximity_candidate_enabled(unit, interactee_extension, player_unit)
    if not unit or not ALIVE[unit] or not interactee_extension then return false end

    local interaction_type = interactee_extension:interaction_type()
    local pickup_type = Unit.has_data(unit, "pickup_type") and Unit.get_data(unit, "pickup_type") or nil

    if interaction_type == "chest" then
        return mod:get("open_chests") == true
    end
    if interaction_type == "forge_material" then
        return mod:get("pickup_materials") == true
    end
    if interaction_type == "expeditions_currency" or interaction_type == "expeditions_loot" then
        return mod:get("pickup_expedition_materials") == true
    end

    -- Pocketables are now eligible for the same authority-safe "vanilla selected target"
    -- path as materials/chests. This does NOT restore client-only 360 target replacement.
    if pickup_type and STIMM_PICKUP_TYPES[pickup_type] then
        return mod:get("pickup_stimms") == true and slot_is_empty(player_unit, "slot_pocketable_small")
    end
    if pickup_type and LARGE_POCKETABLE_TYPES[pickup_type] then
        return mod:get("pickup_crates") == true and slot_is_empty(player_unit, "slot_pocketable")
    end

    if pickup_type == "ammo_cache_deployable" then
        local eligible, reason = should_use_deployed_ammo(player_unit, unit)
        note_deployed_ammo(unit, reason)
        return eligible
    end

    -- Loose ammo clips use the exact live pickup amount + Havoc modifier.
    if interaction_type == "ammunition" or pickup_type == "small_clip" or pickup_type == "large_clip" then
        return mod:get("pickup_ammo") == true
            and (pickup_type == "small_clip" or pickup_type == "large_clip")
            and should_pickup_ammo_for_player(player_unit, pickup_type)
    end

    -- Expedition small loot/currency/player-drops may expose pickup_type before (or instead
    -- of) the expedition interaction type. Heavy luggables are intentionally excluded.
    if mod:get("pickup_expedition_materials") == true and type(pickup_type) == "string" then
        if pickup_type == "expedition_loot_player_drop"
            or starts_with(pickup_type, "expedition_loot_small_")
            or starts_with(pickup_type, "expedition_currency_") then
            return true
        end
    end

    return false
end

mod:hook("InteractorExtension", "_find_interaction_object", function(func, self, interactor_unit)
    -- Remote interactor scans must not clear or arm the local transaction.
    if interactor_unit~=local_unit51() then return func(self,interactor_unit) end
    proximity_target_unit = nil
    proximity_target_node = 0
    proximity_action_name = "interact_pressed"
    proximity_hold_required = false
    proximity_candidate_is_360 = false

    local target_unit, target_node, focus_unit, focus_node = func(self, interactor_unit)

    -- If vanilla already selected an AutoLoot-eligible target (for example a chest the
    -- player is looking at), arm it directly from the interactee. Do not wait for the HUD.
    if target_unit then
        local interactee_extension = ScriptUnit.has_extension(target_unit, "interactee_system")
        if interactee_extension and proximity_candidate_enabled(target_unit, interactee_extension, interactor_unit) then
            arm_proximity_candidate(target_unit, target_node, interactee_extension, false)
        end
        return target_unit, target_node, focus_unit, focus_node
    end

    -- IMPORTANT: do NOT invent a 360-degree target here.
    --
    -- InteractorExtension.fixed_update runs on both the local client and the authoritative
    -- dedicated server. For human players both sides call their own _find_interaction_object()
    -- using first-person position/rotation. A client-only proximity target therefore diverges
    -- from the server target and can never complete reliably. V4.3.41's false local START and
    -- later manual-E completion are exactly that failure mode.
    --
    -- We intentionally leave vanilla's nil target unchanged. AutoLoot will arm as soon as the
    -- same chest/material becomes a normal Darktide interaction target (the forgiving vanilla
    -- near-line-of-sight cone still applies). This is the network-safe boundary: no key press is
    -- required, but target identity remains identical on client and server.
    return target_unit, target_node, focus_unit, focus_node
end)

-- V4.3.43 fixed-frame network input.
--
-- HumanInputHandler._parse_input has just populated the per-fixed-frame input cache when a
-- hook_safe callback runs. This is the same seam used by the pack's working SmartDefense and
-- SmartPetCommander automation. The cache is subsequently consumed by the player input
-- extension/prediction path. Crucially, V4.3.43 only injects when local InteractorExtension's
-- target is the exact vanilla-selected unit/node captured in the request; there is no client-
-- only 360 target anymore, so the dedicated server can resolve the same target from the same
-- first-person state.
mod:hook_safe("HumanInputHandler", "_parse_input", function(self, input_cache, input_service, index)
        local puzzle39=type(get_mod)=="function" and get_mod("SmartPuzzleSolver")
        if puzzle39 and puzzle39.owns_input39 and puzzle39.owns_input39(self,input_service) then return end
    local local_unit,player=local_unit51()
    if not local_unit or self._player~=player then return end
    local lookup = self._action_lookup
    if not lookup then
        return
    end

    local now = main_time()
    local target_unit = auto_request_target_unit

    if external_interaction_owner_active(target_unit) then
        return
    end

    -- Keep a hold-required AutoLoot transaction alive on the fixed-frame input path until
    -- InteracteeExtension.stopped() confirms the terminal result.
    if active_auto_target_unit and (active_owner51~=local_unit or witness51(active_auto_target_unit)~=active_ext51) then
        fence51(active_auto_target_unit,active_ext51,active_owner51,"CONTEXT_CHANGED")
        clear_active_auto_interaction();local_deployed_ammo_inflight=nil
    end
    if active_auto_target_unit and active_auto_hold_required then
        local hold_action = derived_hold_action(active_auto_action_name)
        if hold_action and lookup[hold_action] then
            input_cache_set(input_cache, lookup, hold_action, index, true)
            if not active_auto_hold_logged then
                active_auto_hold_logged = true
                mod:info(
                    "AutoLoot fixed hold active: unit=%s node=%s action=%s",
                    tostring(active_auto_target_unit), tostring(active_auto_target_node), tostring(hold_action)
                )
            end
        end
    end

    if not target_unit or active_auto_target_unit or now > (auto_request_expires_t or 0) then
        return
    end
    if not ALIVE[target_unit] or request_owner51~=local_unit or witness51(target_unit)~=request_ext51 then
        if auto_request_press_delivered then fence51(target_unit,request_ext51,request_owner51,"DELIVERED_CONTEXT_CHANGED") end
        clear_auto_request()
        return
    end

    -- Authority-safety gate: only press E if the live vanilla interactor still owns EXACTLY
    -- the requested target. This prevents pressing E on a door/revive/objective that replaced
    -- the loot target between scan and fixed frame.
    local current_target, current_node = local_interactor_target()
    if current_target ~= target_unit then
        return
    end
    if (auto_request_target_node or 0) > 0 and current_node ~= auto_request_target_node then
        return
    end

    local press_action = auto_request_action_name or "interact_pressed"
    if not auto_request_press_delivered and not eligible51(target_unit,request_owner51,request_ext51) then
        clear_auto_request();return
    end
    if not lookup[press_action] then
        mod:info(
            "AutoLoot fixed input missing action in cache: id=%s action=%s",
            tostring(auto_request_id), tostring(press_action)
        )
        clear_auto_request()
        return
    end

    if not auto_request_press_delivered then
        -- Physical E (or a higher-priority mod) wins. Do not claim its later START as ours.
        if input_cache_get(input_cache, lookup, press_action, index) then
            mod:info(
                "AutoLoot fixed input yielded to player: id=%s unit=%s node=%s action=%s",
                tostring(auto_request_id), tostring(target_unit), tostring(current_node), tostring(press_action)
            )
            clear_auto_request()
            cooldown = math.max(cooldown, 0.15)
            return
        end

        local hold_action = auto_request_hold_required and derived_hold_action(press_action) or nil
        if hold_action and lookup[hold_action] and input_cache_get(input_cache, lookup, hold_action, index) then
            mod:info(
                "AutoLoot fixed input yielded to player hold: id=%s unit=%s node=%s action=%s",
                tostring(auto_request_id), tostring(target_unit), tostring(current_node), tostring(hold_action)
            )
            clear_auto_request()
            cooldown = math.max(cooldown, 0.15)
            return
        end

        if input_cache_set(input_cache, lookup, press_action, index, true) then
            auto_request_press_delivered = true
            auto_request_delivery_t = now
            if hold_action and lookup[hold_action] then
                input_cache_set(input_cache, lookup, hold_action, index, true)
            end
            mod:info(
                "AutoLoot fixed input DELIVERED: id=%s unit=%s node=%s action=%s hold=%s proximity=%s",
                tostring(auto_request_id), tostring(target_unit), tostring(current_node), tostring(press_action),
                tostring(auto_request_hold_required), tostring(auto_request_proximity)
            )
        end
        return
    end

    -- While a hold-required request is waiting for interaction:start(), keep only the held
    -- state asserted; never repeat the one-frame pressed edge inside the same request.
    if auto_request_hold_required then
        local hold_action = derived_hold_action(press_action)
        if hold_action and lookup[hold_action] then
            input_cache_set(input_cache, lookup, hold_action, index, true)
        end
    end
end)


-- This is a LOCAL prediction boundary, not an authority confirmation. V4.3.41 called it
-- "accepted", which was misleading: the latest test produced this callback immediately,
-- but the forge material remained until the player pressed E 3.5 s later. Authority-like
-- confirmation is the matching InteracteeExtension.stopped() callback below.
mod:hook_safe("InteractorExtension", "_start_interaction_timer", function(self, t)
    local interaction_component = self._interaction_component
    local target_unit = interaction_component and interaction_component.target_unit
    if not target_unit then
        return
    end

    local now = main_time()

    local delivery_age = now - (auto_request_delivery_t or 0)
    local auto_owned = auto_request_target_unit == target_unit
        and self._unit==request_owner51 and self._unit==local_unit51()
        and witness51(target_unit)==request_ext51
        and ((auto_request_target_node or 0)==0 or interaction_component.target_actor_node_index==auto_request_target_node)
        and auto_request_press_delivered
        and now <= (auto_request_expires_t or 0)
        and delivery_age >= 0
        and delivery_age <= AUTO_DELIVERY_ACCEPT_WINDOW
    if not auto_owned then
        return
    end

    -- Count only an AutoLoot-owned successful refill against this crate's automatic allowance.
    -- Manual uses remain entirely the player's decision and do not consume the one AutoLoot use.
    local local_player = Managers.player and Managers.player:local_player_safe(1)
    local local_unit = local_player and local_player.player_unit
    if local_unit and self._unit == local_unit and ALIVE[target_unit]
        and Unit.has_data(target_unit, "pickup_type")
        and Unit.get_data(target_unit, "pickup_type") == "ammo_cache_deployable" then
        local_deployed_ammo_inflight = target_unit
    end

    local accepted_request_id = auto_request_id

    local interactee_extension = ScriptUnit.has_extension(target_unit, "interactee_system")
    local hold_required = auto_request_hold_required
    local interaction_input = auto_request_action_name
    local interaction_type = nil
    local duration = nil

    if interactee_extension then
        local ok_hold, live_hold = pcall(interactee_extension.hold_required, interactee_extension)
        if ok_hold then hold_required = live_hold == true end

        local ok_input, live_input = pcall(interactee_extension.interaction_input, interactee_extension)
        if ok_input and live_input then interaction_input = live_input end

        local ok_type, live_type = pcall(interactee_extension.interaction_type, interactee_extension)
        if ok_type then interaction_type = live_type end

        local ok_duration, live_duration = pcall(interactee_extension.interaction_length, interactee_extension)
        if ok_duration then duration = live_duration end
    end

    active_owner51,active_ext51=request_owner51,request_ext51
    active_auto_target_unit = target_unit
    active_auto_target_node = interaction_component.target_actor_node_index or 0
    active_auto_hold_required = hold_required == true
    active_auto_action_name = interaction_input or "interact_pressed"
    active_auto_interaction_type = interaction_type
    active_auto_started_t = main_time()
    active_auto_proximity = auto_request_proximity == true
    active_auto_hold_logged = false
    active_auto_local_start_request_id = accepted_request_id
    local expected_duration = tonumber(duration) or 0
    active_auto_authority_deadline_t = active_auto_started_t + expected_duration
        + (active_auto_hold_required and AUTO_AUTHORITY_CONFIRM_HOLD_GRACE or AUTO_AUTHORITY_CONFIRM_GRACE)

    mod:info(
        "AutoLoot LOCAL START predicted: id=%s unit=%s node=%s type=%s input=%s hold=%s duration=%s proximity=%s delivery_age=%.3f",
        tostring(accepted_request_id),
        tostring(target_unit),
        tostring(active_auto_target_node),
        tostring(active_auto_interaction_type or "-"),
        tostring(active_auto_action_name),
        tostring(active_auto_hold_required),
        tostring(duration or "-"),
        tostring(active_auto_proximity),
        delivery_age
    )

    -- Ownership is now represented by active_auto_*; remove the one-shot request so a
    -- later physical E cannot be misclassified as the same AutoLoot transaction.
    clear_auto_request()
end)

-- InteracteeExtension.stopped is our strongest client-side confirmation that the interaction
-- completed through the game's interaction path. For instant forge materials it should
-- arrive quickly after the synthetic parser edge; a multi-second delay is treated as a
-- unknown authority path; wait for a native terminal observation or manual input.
mod:hook_safe("InteracteeExtension", "stopped", function(self, result, interactor_unit)
    local old=fenced51[self._unit]
    if old and old.ext==self and old.owner==interactor_unit then
        -- Explicit late terminal observation is the only way to release an
        -- unresolved request on the same physical extension. Success stays
        -- fenced; a genuine negative result may be re-evaluated natively.
        if result=="success" then old.reason="SUCCESS" elseif old.reason~="SUCCESS" and (result=="stopped_holding" or result=="interaction_cancelled") then fenced51[self._unit]=nil end
    end
    if not active_auto_target_unit or self._unit~=active_auto_target_unit
        or active_ext51~=self or active_owner51~=interactor_unit then return end
    if local_deployed_ammo_inflight and self._unit == local_deployed_ammo_inflight then
        if result == "success" then
            local_used_deployed_ammo[self._unit] = true
            forced_deployed_ammo_until[self._unit] = nil
        end
        mod:info("AutoLoot DEPLOYED AMMO auto-use outcome=%s counted_one_use=%s unit=%s",
            tostring(result), tostring(result == "success"), tostring(self._unit))
        local_deployed_ammo_inflight = nil
    end

    if not active_auto_target_unit or self._unit ~= active_auto_target_unit then
        return
    end

    local elapsed = math.max(0, main_time() - (active_auto_started_t or 0))
    mod:info(
        "AutoLoot AUTHORITY END: unit=%s node=%s type=%s result=%s elapsed=%.3f hold=%s proximity=%s",
        tostring(active_auto_target_unit),
        tostring(active_auto_target_node),
        tostring(active_auto_interaction_type or "-"),
        tostring(result),
        elapsed,
        tostring(active_auto_hold_required),
        tostring(active_auto_proximity)
    )

    -- Small post-stop debounce prevents a still-visible network object from being
    -- immediately re-pressed in the same visual frame; the game remains authoritative.
    cooldown = math.max(cooldown, result == "success" and 0.10 or 0.20)
    if result=="success" then fence51(self._unit,self,interactor_unit,"SUCCESS")
    elseif result~="stopped_holding" and result~="interaction_cancelled" then
        fence51(self._unit,self,interactor_unit,"TERMINAL_UNKNOWN")
    end
    clear_active_auto_interaction()
    clear_auto_request()
end)

function mod.update(dt)
    local current_scene=Managers and Managers.state and Managers.state.mission
    local current_owner,player=local_unit51()
    if scene51 and not current_scene then
        if auto_request_press_delivered then fence51(auto_request_target_unit,request_ext51,request_owner51,"SCENE_UNKNOWN") end
        fence51(active_auto_target_unit,active_ext51,active_owner51,"SCENE_UNKNOWN")
        clear_auto_request();clear_active_auto_interaction();local_deployed_ammo_inflight=nil
        return
    end
    if scene51~=current_scene then
        scene51=current_scene;fenced51=setmetatable({}, {__mode="k"})
        clear_auto_request();clear_active_auto_interaction();local_deployed_ammo_inflight=nil
        proximity_target_unit=nil;pickup_target_unit=nil;pickup=false
    elseif owner51~=current_owner then
        if auto_request_press_delivered then fence51(auto_request_target_unit,request_ext51,request_owner51,"OWNER_CHANGED") end
        fence51(active_auto_target_unit,active_ext51,active_owner51,"OWNER_CHANGED")
        clear_auto_request();clear_active_auto_interaction();local_deployed_ammo_inflight=nil
    end
    owner51=current_owner
    if not current_owner then return end
    if cooldown > 0 then
        cooldown = math.max(0, cooldown - dt)
    end

    local now = main_time()
    teammate_ammo_ping_tick(now,current_owner,player)
    nearby_deployed_ammo_diagnostic(now)

    -- A local predicted START without a timely server/interactee completion is not success.
    -- Clear synthetic ownership and fence the ambiguous result. This is the exact case seen in the v4.3.41
    -- test where forge_material LOCAL START happened at 05:42:24 but the item stayed until
    -- the player's manual E at 05:42:27.
    if active_auto_target_unit and active_auto_authority_deadline_t > 0
        and now > active_auto_authority_deadline_t then
        mod:info(
            "AutoLoot NO AUTHORITY CONFIRM: id=%s unit=%s node=%s type=%s age=%.3f; fenced until terminal native observation",
            tostring(active_auto_local_start_request_id), tostring(active_auto_target_unit),
            tostring(active_auto_target_node), tostring(active_auto_interaction_type or "-"),
            math.max(0, now - (active_auto_started_t or now))
        )
        fence51(active_auto_target_unit,active_ext51,active_owner51,"AUTHORITY_UNKNOWN")
        local_deployed_ammo_inflight=nil
        clear_active_auto_interaction()
        clear_auto_request()
        cooldown = math.min(cooldown, 0.10)
    end

    -- A request that never became a local interaction must not stay armed forever. If the
    -- original parser captured our edge but no local START followed, report it explicitly.
    if auto_request_target_unit and not active_auto_target_unit and now > (auto_request_expires_t or 0) then
        if auto_request_press_delivered then
            mod:info(
                "AutoLoot fixed input expired without LOCAL START: id=%s unit=%s node=%s action=%s age=%.3f",
                tostring(auto_request_id), tostring(auto_request_target_unit), tostring(auto_request_target_node),
                tostring(auto_request_action_name), math.max(0, now - (auto_request_delivery_t or now))
            )
            fence51(auto_request_target_unit,request_ext51,request_owner51,"DELIVERED_NO_START")
        end
        clear_auto_request()
    end

    local target_unit, target_node, action_name, hold_required, is_proximity = current_auto_candidate()
    if target_unit and not active_auto_target_unit and cooldown <= 0 then
        -- Do not hammer the same target while an unexpired request is already in flight.
        if not auto_request_target_unit or now > (auto_request_expires_t or 0) or auto_request_target_unit ~= target_unit then
            queue_interaction_request(target_unit, target_node, action_name, hold_required, is_proximity)
        end
    end
end

mod.on_disabled=function()
    if auto_request_press_delivered then fence51(auto_request_target_unit,request_ext51,request_owner51,"DISABLED") end
    fence51(active_auto_target_unit,active_ext51,active_owner51,"DISABLED")
    clear_auto_request();clear_active_auto_interaction();local_deployed_ammo_inflight=nil
    proximity_target_unit=nil;pickup_target_unit=nil;pickup=false
end

local function arm_pickup(active_presentation_data)
    local interactee_extension = active_presentation_data and active_presentation_data.interactee_extension
    if not interactee_extension then
        return
    end

    pickup = true
    pickup_target_unit = active_presentation_data.interactee_unit
    pickup_action_name = interactee_extension:interaction_input() or "interact_pressed"
    pickup_hold_required = interactee_extension:hold_required() == true
end

mod:hook_safe("HudElementInteraction", "update", function(self)
    -- Stale-interaction protection: every HUD update starts from OFF.
    pickup = false
    pickup_target_unit = nil
    pickup_action_name = "interact_pressed"
    pickup_hold_required = false

    local active_presentation_data = self._active_presentation_data
    if not active_presentation_data then
        return
    end

    local interactor_extension = active_presentation_data.interactor_extension
    if not interactor_extension then
        return
    end

    local hud_description = interactor_extension:hud_description()
    local interactee_unit = active_presentation_data.interactee_unit
    local pickup_type = interactee_unit and Unit.has_data(interactee_unit, "pickup_type")
        and Unit.get_data(interactee_unit, "pickup_type") or nil

    local player = Managers.player:local_player(1)
    local player_unit = player and player.player_unit

    -- Type-aware fallback first: these items are reliable even if a particular localization
    -- key changes or the HUD description is absent for one frame.
    if player_unit and pickup_type and STIMM_PICKUP_TYPES[pickup_type]
        and mod:get("pickup_stimms") and slot_is_empty(player_unit, "slot_pocketable_small") then
        arm_pickup(active_presentation_data)
        return
    end
    if player_unit and pickup_type and LARGE_POCKETABLE_TYPES[pickup_type]
        and mod:get("pickup_crates") and slot_is_empty(player_unit, "slot_pocketable") then
        arm_pickup(active_presentation_data)
        return
    end
    if player_unit and pickup_type == "ammo_cache_deployable"
        and should_use_deployed_ammo(player_unit, interactee_unit) then
        arm_pickup(active_presentation_data)
        return
    end

    if not hud_description then return end

    -- Chests: automatically open while the chest is the normal OR bounded proximity target.
    if mod:get("open_chests") and hud_description == "loc_chest" then
        arm_pickup(active_presentation_data)
        return
    end

    -- Standard crafting materials: always collect while targeted/in vanilla range.
    if mod:get("pickup_materials")
        and (hud_description == "loc_pickup_small_metal"
            or hud_description == "loc_pickup_large_metal"
            or hud_description == "loc_pickup_small_platinum"
            or hud_description == "loc_pickup_large_platinum") then
        arm_pickup(active_presentation_data)
        return
    end

    -- Expedition materials / loot: always collect while targeted/in vanilla range.
    if mod:get("pickup_expedition_materials")
        and (hud_description:find("loc_expeditions_pickup_loot_quality_", 1, true)
            or hud_description:find("loc_expeditions_pickup_currency_quality_", 1, true)
            or hud_description == "loc_expeditions_pickup_loot_player_drop") then
        arm_pickup(active_presentation_data)
        return
    end

    if not player_unit then return end

    local visual_loadout_extension = ScriptUnit.extension(player_unit, "visual_loadout_system")

    local pocketable_template = visual_loadout_extension:weapon_template_from_slot("slot_pocketable")
    local stimm_template = visual_loadout_extension:weapon_template_from_slot("slot_pocketable_small")

    -- Localization fallback for medical / ammo crate: pick up only when the large pocketable slot is empty.
    if mod:get("pickup_crates")
        and not pocketable_template
        and (hud_description == "loc_pickup_pocketable_medical_crate_01"
            or hud_description == "loc_pickup_pocketable_ammo_crate_01") then
        arm_pickup(active_presentation_data)
        return
    end

    -- Stimms: pick up only when the small pocketable slot is empty.
    if mod:get("pickup_stimms")
        and not stimm_template
        and (hud_description == "loc_pickup_pocketable_01"
            or hud_description == "loc_pickup_syringe_pocketable_02"
            or hud_description == "loc_pickup_syringe_pocketable_03"
            or hud_description == "loc_pickup_syringe_pocketable_04") then
        arm_pickup(active_presentation_data)
        return
    end

    -- Loose ammo: small >=20% missing (19% grace), large >=40% missing (39% grace); no waste veto.
    if mod:get("pickup_ammo") and is_ammo_pickup(hud_description) then
        if should_pickup_ammo_for_player(player_unit, hud_description) then
            arm_pickup(active_presentation_data)
            return
        end
    end

    -- Grenades: pick up whenever the current grenade/blitz charge count is below max.
    if mod:get("pickup_grenades")
        and (hud_description == "loc_pickup_consumable_small_grenade_01"
            or hud_description == "loc_pickup_consumable_large_grenade_01")
        and should_pickup_grenade(player_unit) then
        arm_pickup(active_presentation_data)
        return
    end
end)
