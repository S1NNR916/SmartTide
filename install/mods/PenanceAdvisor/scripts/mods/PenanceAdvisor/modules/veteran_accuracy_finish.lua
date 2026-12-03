-- Darktide Modpack v4.7.4: conservative, per-character finalization helper for
-- Veteran's Make Every Shot Count. No equip/crafting/backend writes.
-- Active assistance offers single-shot permission to the existing SmartAiming trigger.
local mod = get_mod("PenanceAdvisor")
local Ammo = require("scripts/utilities/ammo")
local Danger = require("scripts/utilities/danger")

mod.veteran_accuracy_finish = mod.veteran_accuracy_finish or {}
local API = mod.veteran_accuracy_finish
local PENANCE = "veteran_2_no_missed_shots_empty_ammo"
local REQUIRED_ACCURACY = 90
local PREFERRED_ACCURACY = 92
local MIN_SAFE_ACCURACY = 91
local MIN_SHOTS = 1
local NEAR_END_METERS = 12
local READ_INTERVAL = 0.25
local MIN_SHOT_GAP = 0.34
local MAX_UNCONFIRMED = 1.40

local memory = mod:persistent_table("veteran_accuracy_finish_v473", {})
memory.completed_characters = memory.completed_characters or {}
local run = {
    character_id = nil, session = nil, mission_serial = 0,
    in_mission = false, notified = false, manual_arm = false,
    waiting = nil, last_action_at = -100, next_read_at = 0,
    stopped = false, last = nil, offer = nil,
}

local function elapsed_now()
    local time_manager = Managers and Managers.time
    if time_manager and type(time_manager.time) == "function" then
        local ok, value = pcall(time_manager.time, time_manager, "main")
        if ok and type(value) == "number" then return value end
    end
    return (os and os.clock and os.clock()) or 0
end
local function option(name, default)
    local ok, value = pcall(mod.get, mod, name)
    if not ok or value == nil then return default end
    return value == true
end
local function safe_call(object, method, ...)
    if not object then return nil end
    -- Engine extension userdata can throw while reading a method itself.
    local ok_get, method_fn = pcall(function() return object[method] end)
    if not ok_get or type(method_fn) ~= "function" then return nil end
    local ok, a, b = pcall(method_fn, object, ...)
    if ok then return a, b end
    return nil
end
local function own_player()
    local pm = Managers and Managers.player
    if not pm or (type(pm._num_players) == "number" and pm._num_players <= 0) then
        return nil
    end
    -- Native local_player(1) is unsafe before a local peer exists.
    local player = safe_call(pm, "local_player_safe", 1)
    if not player or player.remote then return nil end
    if type(player.is_human_controlled) == "function" and safe_call(player, "is_human_controlled") ~= true then
        return nil
    end
    return player
end
local function game_is_hub()
    local game_mode = Managers and Managers.state and Managers.state.game_mode
    if not game_mode then return true end
    return safe_call(game_mode, "is_social_hub") == true or
        safe_call(game_mode, "is_prologue_hub") == true
end
local function mission_session()
    local state=Managers and Managers.state
    return state and state.game_mode
end
local function belongs_to_veteran(player)
    local profile = safe_call(player, "profile")
    if not profile then return nil end
    local archetype = profile.archetype
    if type(archetype) == "table" then archetype = archetype.name end
    if archetype ~= "veteran" then return nil end
    local cid = profile.character_id or profile.characterId
    return cid and tostring(cid) or nil
end
local function completed(player, cid)
    if memory.completed_characters[cid] == true then return true end
    local manager = Managers and Managers.achievements
    if not manager or type(manager.achievement_completed) ~= "function" then
        return nil -- unknown: never automate with stale achievement data
    end
    local ok, done = pcall(manager.achievement_completed, manager, player, PENANCE)
    if not ok or type(done) ~= "boolean" then return nil end
    if done then
        memory.completed_characters[cid] = true
        return true
    end
    return false
end
local function valid_difficulty()
    local mechanism = Managers and Managers.mechanism
    local mechanism_data = safe_call(mechanism, "mechanism_data")
    if not mechanism_data then return false end
    local challenge, resistance = mechanism_data.challenge, mechanism_data.resistance
    if not challenge or not resistance then return false end
    local ok, tier = pcall(Danger.danger_by_difficulty, challenge, resistance)
    return ok and tier and type(tier.index) == "number" and tier.index >= 4 or false
end
local function ammo_state(player)
    local unit = player and player.player_unit
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension) ~= "function" then return nil end
    local ok, ext = pcall(ScriptUnit.has_extension, unit, "unit_data_system")
    if not ok or not ext then return nil end
    local slot = safe_call(ext, "read_component", "slot_secondary")
    local inventory = safe_call(ext, "read_component", "inventory")
    if not slot or not inventory or inventory.wielded_slot ~= "slot_secondary" then
        -- We can estimate readiness with the weapon stowed, but cannot fire it.
        if not slot then return nil end
    end
    local ok_clip, clip = pcall(Ammo.current_ammo_in_clips, slot)
    local ok_reserve, reserve = pcall(Ammo.current_ammo_in_reserve, slot)
    local ok_max, max_clip = pcall(Ammo.max_ammo_in_clips, slot)
    if not ok_clip or not ok_reserve or not ok_max or
        type(clip) ~= "number" or type(reserve) ~= "number" or
        type(max_clip) ~= "number" or max_clip <= 0 then return nil end
    if clip < 0 or reserve < 0 then return nil end
    local action=safe_call(ext,"read_component","weapon_action")
    return {clip = clip, reserve = reserve, total = clip + reserve,
        wielded = inventory and inventory.wielded_slot == "slot_secondary" or false,
        player_unit = unit, action = action, context = action and action.action_context_id,
        weapon = action and action.template_name}
end
local function action_ready(player)
    if not ScriptUnit or type(ScriptUnit.has_extension) ~= "function" then return false end
    local ok, ext = pcall(ScriptUnit.has_extension, player.player_unit, "unit_data_system")
    if not ok or not ext then return false end
    local movement = safe_call(ext, "read_component", "character_state")
    local action = safe_call(ext, "read_component", "weapon_action")
    if not movement or not action then return false end
    local state = movement.state_name
    if state ~= "walking" and state ~= "sprinting" and
        state ~= "dodging" and state ~= "sliding" then return false end
    local action_name = tostring(action.current_action_name or "")
    if action_name:find("reload", 1, true) or action_name:find("wield", 1, true) or
        action_name:find("vent", 1, true) or action_name:find("melee", 1, true) then
        return false
    end
    return true
end
local function stat_snapshot(player)
    local stats = Managers and Managers.stats
    if not stats or type(stats.read_user_stat) ~= "function" then return nil end
    local player_id = safe_call(player, "local_player_id")
    if not player_id then return nil end
    local function read(stat)
        local ok, value = pcall(stats.read_user_stat, stats, player_id, stat)
        return ok and type(value) == "number" and value or nil
    end
    local fired, missed, remaining = read("shots_fired"), read("shots_missed"), read("remaining_secondary_ammo")
    local accuracy=read("accuracy")
    if not fired or not missed or not remaining or fired < MIN_SHOTS or
        missed < 0 or missed > fired or remaining < 0 then return nil end
    return {fired = fired, missed = missed, remaining = remaining, native_accuracy = accuracy,
        hit = fired - missed, current_accuracy = 100 * (1 - missed / fired)}
end

-- Public deterministic calculation used by the offline regression tests.
API.projection = function(fired, missed, ammo, safety)
    if type(fired) ~= "number" or type(missed) ~= "number" or
        type(ammo) ~= "number" or fired < MIN_SHOTS or missed < 0 or
        missed > fired or ammo < 0 or ammo ~= math.floor(ammo) then return nil end
    local fraction = 100 * (fired - missed) / (fired + ammo)
    local threshold = type(safety) == "number" and safety or MIN_SAFE_ACCURACY
    return {predicted_accuracy = fraction, safe = fraction >= threshold,
        preferred_margin = fraction >= PREFERRED_ACCURACY,
        safety_threshold = threshold,
        shot_budget = math.max(0, math.floor((fired - missed) * 100 / threshold - fired)),
        final_possible = fraction >= REQUIRED_ACCURACY}
end

-- Native 'objective:objective_units()' contains active mission targets. Only
-- recognize the final ESCAPE objective within 12 m of a live registered unit;
-- do not interpret a vague map-wide 'extract' label as permission to shoot.
local function near_final_extraction(player)
    local state_mgr = Managers and Managers.state
    local ext_mgr = state_mgr and state_mgr.extension
    if not ext_mgr or safe_call(ext_mgr, "has_system", "mission_objective_system") ~= true then return false end
    local sys = safe_call(ext_mgr, "system", "mission_objective_system")
    local objectives = safe_call(sys, "active_objectives")
    if type(objectives) ~= "table" then return false end
    local unit = player.player_unit
    if not unit or not Unit or not Vector3 then return false end
    local ok_player, origin = pcall(Unit.world_position, unit, 1)
    if not ok_player or not origin then return false end
    local has_escape_objective = false
    for objective in pairs(objectives) do
        local name = safe_call(objective, "name")
        local music = safe_call(objective, "music_wwise_state")
        local name_ok = type(name) == "string" and (
            name:find("_extract", 1, true) or name:find("_evac", 1, true) or
            name:find("_escape", 1, true) or name:find("_to_deck", 1, true))
        if name_ok and music == "escape_event" then
            has_escape_objective = true
            local units = safe_call(objective, "objective_units")
            if type(units) == "table" then
                for target in pairs(units) do
                    local ok_alive, alive = pcall(Unit.alive, target)
                    if ok_alive and alive then
                        local ok_pos, position = pcall(Unit.world_position, target, 1)
                        if ok_pos and position then
                            local ok_range, dist = pcall(function() return Vector3.length(position - origin) end)
                            if ok_range and type(dist) == "number" and dist <= NEAR_END_METERS then
                                return true, name, true
                            end
                        end
                    end
                end
            end
        end
    end
    return false, nil, has_escape_objective
end
local function in_controlled_loadout()
    local builder=mod.smart_penance_preset_builder
    return builder and builder.is_runtime_active and builder.is_runtime_active()==true
        and mod.smart_auto_penance and
        mod.smart_auto_penance.is_runtime_active and
        mod.smart_auto_penance.is_runtime_active() == true
end
local function ready_context()
    if not option("smart_auto_penance_mode", false) or
        not option("veteran_accuracy_finish_enabled", true) or game_is_hub() then return nil end
    local player = own_player()
    if not player or not player.player_unit or not in_controlled_loadout() then return nil end
    local cid = belongs_to_veteran(player)
    if not cid or completed(player, cid) ~= false or not valid_difficulty() then return nil end
    return player, cid
end
local function reset_mission_state(cid, session)
    run.character_id = cid
    run.session = session
    run.mission_serial = run.mission_serial + 1
    run.in_mission = true
    run.notified = false
    run.manual_arm = false
    run.waiting = nil
    run.offer = nil
    run.stopped = false
    run.last = nil
    run.last_action_at = -100
    run.next_read_at = 0
end
local function private_notice(projection, remaining)
    if run.notified then return end
    run.notified = true
    local msg
    if remaining == 0 then
        msg = string.format("Pokuty/Veteran: brak amunicji, celność %.1f%%. Ukończ misję bez odzyskania nabojów; zaliczenie potwierdza gra.", projection.predicted_accuracy)
    else
        msg = string.format("Pokuty/Veteran: zostało %d nabojów. Bez dalszych trafień szacowana celność to %.1f%% (margines %d%%, cel 92%%). Zaliczenie tylko po wygranej.",
            remaining, projection.predicted_accuracy, MIN_SAFE_ACCURACY)
    end
    -- mod:echo is only local client chat; NEVER send through the player chat API.
    mod:echo(msg)
end
local function waiting_finished(snapshot, ammo, current_time)
    local pending = run.waiting
    if not pending then return false end
    if pending.kind == "shoot" then
        if not pending.issued then return true end
        if not pending.released then return true end
        if snapshot.fired > pending.fired or ammo.total < pending.ammo then
            run.waiting = nil
            return false
        end
        if current_time - pending.started > MAX_UNCONFIRMED then
            run.waiting = nil
            run.stopped = true -- never inject an unconfirmed second shot
            return true
        end
        return true
    end
    if pending.kind == "reload" then
        if not pending.issued then return true end
        if ammo.clip > pending.clip then
            run.waiting = nil
            return false
        end
        if current_time - pending.started > MAX_RELOAD_TIME then
            run.waiting = nil
            run.stopped = true
        end
        return true
    end
    run.waiting = nil
    return false
end

local function smart_aiming_is_busy()
    if type(get_mod) ~= "function" then return false end
    local sd = get_mod("SmartCombatCore")
    if sd and sd._active ~= false and (
        sd._sa_tx or sd._sa_restore or sd._dodge_request or sd._slide_request or
        sd._parry_request or elapsed_now() < (tonumber(sd._block_hold_until) or 0) or
        elapsed_now() < (tonumber(sd._input_veto_until) or 0)) then return true end
    local smart = get_mod("SmartAiming")
    if not smart then return false end
    local pending = smart._trigger49 and smart._trigger49.pending
    if smart._fire_ticket ~= nil or (pending ~= nil and pending ~= false) then return true end
    local target = smart._target
    if target and target.unit and not target.objective then
        -- If SmartAiming's own auto-fire is enabled, it owns that enemy. If
        -- auto-fire is OFF, our single-shot finalizer may fire at the player-
        -- facing target, within the same conservative miss budget. No snap.
        local ok, on = pcall(smart.get, smart, "auto_fire")
        if ok and on == true then return true end
    end
    return false
end

function API.arm_finale()
    local player, cid = ready_context()
    if not player then return end
    local session=mission_session()
    if not session then return end
    if run.character_id ~= cid or not run.in_mission or run.session ~= session then
        reset_mission_state(cid, session)
    end
    local _, _, escape_active = near_final_extraction(player)
    if not escape_active then return end -- never arm at mission start
    run.manual_arm = true
    -- A keybind arms the finalisation only during this mission. Mathematical
    -- and gameplay safety gates still apply; it cannot force a shot by itself.
end

local function stop_assistance(reason)
    run.waiting=nil
    run.offer=nil
    run.stopped=reason
end

local function settle_shot(stats,ammo,t)
    local pending=run.waiting
    if not pending then return end
    if ammo and (not ammo.wielded or ammo.action~=pending.action or ammo.weapon~=pending.weapon) then
        stop_assistance("equipment_changed")
        return
    end
    if stats and ammo then
        local fired=stats.fired-pending.fired
        local missed=stats.missed-pending.missed
        local spent=pending.total-ammo.total
        if pending.observed and fired==1 and (missed==0 or missed==1) and spent==1
            and stats.remaining==ammo.total and stats.native_accuracy==math.floor(stats.current_accuracy+.5) then
            run.waiting=nil
            return
        end
        if fired<0 or fired>1 or missed<0 or missed>1 or spent<0 or spent>1 then
            stop_assistance("native_counters_disagree")
            return
        end
    end
    if t-pending.started>MAX_UNCONFIRMED then stop_assistance("native_shot_unconfirmed") end
end

function API.offer_ready(unit,t)
    local offer=run.offer
    return mod:is_enabled() and option("smart_auto_penance_mode",false)
        and option("veteran_accuracy_finish_enabled",true) and option("veteran_accuracy_active_assist",false)
        and offer and not run.waiting and not run.stopped and run.session==mission_session()
        and unit==offer.ammo.player_unit and t>=offer.at and t-offer.at<=READ_INTERVAL+.05
end

function API.primary_offer(unit,profile,action,context,t)
    if not API.offer_ready(unit,t) then return end
    local offer=run.offer
    local mode=profile and profile.mode
    local native=profile and profile.damage_action
    if not mode or mode.family~="hitscan" or mode.cadence~="single" or mode.native_lifecycle
        or mode.configuration_unobserved146 or profile.special_active==true
        or not native or native.kind~="shoot_hit_scan" or native.ammunition_usage~=1
        or type(native.fire_configuration)~="table" or native.fire_configurations
        or not profile.resources or profile.resources.magazine~=offer.ammo.clip
        or offer.ammo.action~=action or type(context)~="number" or context~=offer.ammo.context
        or profile.template_name~=offer.ammo.weapon then return end
    return offer
end

function API.primary_requested(offer,t)
    if not offer or offer~=run.offer or not API.offer_ready(offer.ammo.player_unit,t) then return end
    run.offer=nil
    run.last_action_at=t
    run.waiting={token=offer,started=t,action=offer.ammo.action,weapon=offer.ammo.weapon,
        fired=offer.stats.fired,missed=offer.stats.missed,total=offer.ammo.total}
    return true
end

function API.primary_pending(offer,t)
    local pending=run.waiting
    return mod:is_enabled() and option("smart_auto_penance_mode",false)
        and option("veteran_accuracy_finish_enabled",true) and option("veteran_accuracy_active_assist",false)
        and pending and pending.token==offer and not run.stopped and run.session==mission_session()
        and t>=pending.started and t-pending.started<=MAX_UNCONFIRMED
end

function API.primary_settling(unit,t)
    local pending=run.waiting
    return pending and pending.token.ammo.player_unit==unit and API.primary_pending(pending.token,t)
end

function API.primary_observed(offer)
    if run.waiting and run.waiting.token==offer then run.waiting.observed=true end
end

function API.update(dt)
    if game_is_hub() then
        run.in_mission = false
        run.waiting = nil
        run.manual_arm = false
        run.offer = nil
        return
    end
    local t = elapsed_now()
    if t < run.next_read_at then return end
    run.next_read_at = t + READ_INTERVAL
    run.offer=nil
    local player, cid = ready_context()
    if not player then
        run.waiting = nil
        return
    end
    local session=mission_session()
    if not session then return end
    if not run.in_mission or run.character_id ~= cid or run.session ~= session then
        reset_mission_state(cid, session)
    end
    local stats = stat_snapshot(player)
    local ammo = ammo_state(player)
    if not option("veteran_accuracy_active_assist",false) then run.waiting=nil end
    settle_shot(stats,ammo,t)
    if not stats or not ammo then
        return
    end
    local remaining = ammo.total
    -- The penance reads remaining_secondary_ammo from the native stat; never
    -- assume it agrees with the weapon component after pickups/recovery.
    -- If they diverge, the safe response is to make NO automated shot.
    if stats.remaining ~= remaining or stats.native_accuracy~=math.floor(stats.current_accuracy+.5) then
        run.last = nil
        return
    end
    local prediction = API.projection(stats.fired, stats.missed, remaining)
    run.last = {stats = stats, ammo = ammo, projection = prediction, at = t}
    if not prediction then return end
    local near_exit, _, escape_active = near_final_extraction(player)
    if (near_exit or run.manual_arm and escape_active) and (remaining==0 or prediction.safe) then
        if remaining>0 or stats.native_accuracy and stats.native_accuracy>=REQUIRED_ACCURACY then
            private_notice(prediction, remaining)
        end
    end
    if remaining==0 and not run.waiting and not run.stopped and option("veteran_accuracy_active_assist",false) then
        stop_assistance("native_zero_ammo")
    end
    -- Require enough margin for this shot. Treating every remaining round as
    -- a miss would suppress legitimate progression during ordinary combat.
    local next_shot=API.projection(stats.fired,stats.missed,1)
    run.last.next_shot=next_shot
    if option("veteran_accuracy_active_assist",false) and (not escape_active or run.manual_arm)
        and not run.waiting and not run.stopped and t-run.last_action_at>=MIN_SHOT_GAP
        and ammo.wielded and ammo.clip>0 and next_shot and next_shot.safe then
        run.offer=run.last
    end
end

local function check_local_input(service, action)
    if not service then return false end
    local rule = service._actions and service._actions[action]
    if rule then
        local ok, pressed = pcall(function()
            if rule.filter then return rule.eval_func(rule.eval_obj, rule.eval_param) end
            local result = rule.default_func()
            local meta = InputService and InputService.ACTION_TYPES and InputService.ACTION_TYPES[rule.type]
            local combine = meta and meta.combine_func
            if combine and rule.callbacks then
                for _, callback in ipairs(rule.callbacks) do result = combine(result, callback()) end
            end
            return result
        end)
        if ok and pressed ~= nil then return pressed == true end
    end
    return false
end
local MANUAL_INPUTS = {
    "action_one_pressed", "action_one_hold", "action_two_pressed", "action_two_hold",
    "interact_pressed", "interact_hold", "weapon_reload_pressed",
    "combat_ability_pressed", "combat_ability_hold", "grenade_ability_pressed",
    "wield_1", "wield_2", "wield_3", "wield_4", "wield_5",
    "sprint_pressed", "weapon_extra_pressed",
}
function API.on_parse_input()
    return -- intentionally inactive in full-combat default mode
end

function API.status()
    return {in_mission = run.in_mission, character_id = run.character_id,
        mission_serial = run.mission_serial, notified = run.notified,
        manual_arm = run.manual_arm, stopped = run.stopped,
        waiting = run.waiting and run.waiting.kind or nil,
        snapshot = run.last}
end
