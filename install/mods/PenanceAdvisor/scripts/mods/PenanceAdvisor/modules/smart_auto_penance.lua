-- v4.7.10.14: Combat-opportunity overlay stays READ-ONLY on the current character.
-- The separate builder owns saved/native build transactions under explicit policy.
-- It NEVER creates/activates/removes presets, edits talents, switches weapons,
-- fetches/equips inventory, or writes character/backend state.
-- ON (default): validated opportunities can supplement ordinary combat.
-- OFF: no penance opportunities are exposed to any consumer.
local mod = get_mod("PenanceAdvisor")
mod.smart_auto_penance = mod.smart_auto_penance or {}
local API = mod.smart_auto_penance

local SCAN_INTERVAL = 4.0
local ATTEMPT_VERIFY_DELAY = 12.0
local refresh_mortis31,detach_mortis31
local data = {
    character_id = nil, mission_key = nil, runtime = nil,
    last_scan_t = -10000, force_refresh = true,
    pending_attempts = {}, suspended_by_mission = {}, retry_after = {}, unsuccessful_attempts = {},
    live_targets = 0, last_error = nil,
}

local function now()
    local tm = Managers and Managers.time
    if tm and type(tm.time) == "function" then
        local ok, t = pcall(tm.time, tm, "main")
        if ok and type(t) == "number" then return t end
    end
    return os and os.clock and os.clock() or 0
end

local function enabled()
    local ok, value = pcall(mod.get, mod, "smart_auto_penance_mode")
    return ok and value == true
end

local function local_player()
    local pm = Managers and Managers.player
    if not pm or (type(pm._num_players) == "number" and pm._num_players <= 0)
        or type(pm.local_player_safe) ~= "function" then return nil end
    local ok, player = pcall(pm.local_player_safe, pm, 1)
    if not ok or not player or player.remote then return nil end
    return player
end

local function current_profile(player)
    if not player or type(player.profile) ~= "function" then return nil end
    local ok, profile = pcall(player.profile, player)
    return ok and profile or nil
end

local function character_id(profile)
    local id = profile and (profile.character_id or profile.characterId)
    return id ~= nil and tostring(id) or nil
end

local function class_name(profile)
    local archetype = profile and profile.archetype
    if type(archetype) == "table" then return archetype.name end
    return type(archetype) == "string" and archetype or nil
end

local function native_achievements_ready(player)
    return mod.cache_builder.ready_record66(player)~=nil
end

local function mission_key()
    local state = Managers and Managers.state
    local gm, gs = state and state.game_mode, state and state.game_session
    if gm then
        for _,method in ipairs({"is_social_hub", "is_prologue_hub"}) do
            if type(gm[method]) == "function" then
                local ok, result = pcall(gm[method], gm)
                if ok and result == true then return "hub" end
            end
        end
    end
    if not gm and not gs then return "no-session" end
    return tostring(gm) .. ":" .. tostring(gs)
end

local function clear_runtime()
    if detach_mortis31 then detach_mortis31() end
    data.mortis31=nil
    data.runtime = nil
    data.last_scan_t = -10000
    data.live_targets = 0
    data.pending_attempts = {}
    data.suspended_by_mission = {}
    data.retry_after = {}
    data.unsuccessful_attempts = {}
    data.force_refresh = true
end

local function refresh(player, t)
    if not enabled() or not native_achievements_ready(player)
        or not mod.cache_builder or type(mod.cache_builder.rebuild) ~= "function" then
        data.runtime = nil
        data.live_targets = 0
        data.last_scan_t = t
        data.force_refresh = false -- retry on the bounded cadence, never every frame
        return false
    end
    local ok, runtime = pcall(mod.cache_builder.rebuild, player)
    if not ok or type(runtime) ~= "table" or type(runtime.definitions) ~= "table"
        or next(runtime.definitions) == nil or not runtime.live_ready66 or type(runtime.completed_by_id) ~= "table"
        or type(runtime.is_blocked_by_id) ~= "table" then
        data.runtime = nil
        data.live_targets = 0
        data.last_error = "native_read_unavailable"
        data.last_scan_t = t
        data.force_refresh = false
        return false
    end
    local changed=data.runtime~=runtime
    data.runtime = runtime
    data.last_scan_t = t
    data.force_refresh = false
    data.last_error = nil
    if changed then
        local count=0
        for id,finished in pairs(runtime.completed_by_id) do
            if finished==false and runtime.is_blocked_by_id[id]~=true then count=count+1 end
        end
        data.live_targets=count
        local builder=mod.smart_penance_preset_builder
        if builder and type(builder.observe_objectives)=="function" then builder.observe_objectives(runtime) end
    end
    if refresh_mortis31 then refresh_mortis31(player,t) end
    return true
end

local function current_context()
    if not enabled() then return nil end
    local player = local_player()
    local profile = current_profile(player)
    local cid = character_id(profile)
    if not player or not cid or not class_name(profile)
        or cid ~= data.character_id or mission_key()~=data.mission_key
        or not native_achievements_ready(player)
        or not data.runtime or data.force_refresh or mod.cache_builder.published73(player)~=data.runtime then return nil end
    local current_t=now()
    if current_t < data.last_scan_t or current_t - data.last_scan_t > SCAN_INTERVAL + 1.5 then return nil end
    return player, profile, data.runtime
end

API.enabled = enabled

-- Kept for compatibility with old callers. These names are now intentionally
-- inert: no preset is ever created, selected, edited, retired or restored.
API.ensure_managed_preset = function() return nil end
API.managed_preset_id = function() return nil end

API.is_runtime_active = function()
    return current_context() ~= nil
end

API.runtime_target_active = function(id)
    if type(id) ~= "string" then return false end
    local player, profile, runtime = current_context()
    if not player then return false end
    local def = runtime.definitions[id]
    if type(def) ~= "table" or runtime.completed_by_id[id] ~= false
        or runtime.is_blocked_by_id[id] == true then return false end
    local app = mod.applicability
    if not app or type(app.archetype_for_definition) ~= "function"
        or app.archetype_for_definition(def) ~= class_name(profile) then return false end
    local am = Managers and Managers.achievements
    local ok, done = pcall(am.achievement_completed, am, player, id)
    if not ok or done ~= false then return false end
    return data.suspended_by_mission[id] ~= data.mission_key
        and now() >= (data.retry_after[id] or 0)
end

API.runtime_attempt_available = function(id)
    local pending=data.pending_attempts[id]
    if pending and (id~="cryptic_chordclaw_kills_combo" or #(pending.followups19 or {})>=3
        or now()-pending.captured_at>10)
        or not API.runtime_target_active(id) then return false end
    local def=data.runtime.definitions[id]
    if def.type=="direct_unlock" then return id=="veteran_2_unbounced_grenade_kills" end
    local stats=Managers and Managers.stats
    local player=local_player()
    local user_id=player and player:local_player_id()
    local user=stats and stats._users and stats._users[user_id]
    if not user or not user.config or not stats._session_config or not API.objective_component19 then return false end
    if def.type=="multi_stat" then
        if id~="cryptic_medicae_saves" and id~="cryptic_hacking_solves" then return false end
        for name in pairs(def.stats or {}) do
            if API.objective_component19(id,name,player.player_unit,true)~=nil then return true end
        end
        return false
    end
    return API.objective_component19(id,def.stat_name,player.player_unit,true)~=nil
end

-- Only read an exact native objective component. The authorized companion
-- multi-stat objectives are explicit; this does not enable deferred objectives.
local function finite19(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local mine_objective="adamant_time_enemies_electrocuted_by_shockmine"
local projectile_objective_routes={
    broker_enemies_hit_by_flash_grenade_1={broker_flash_grenade=true,broker_flash_grenade_improved=true},
    broker_enemies_hit_by_flash_grenade_2={broker_flash_grenade=true,broker_flash_grenade_improved=true},
    broker_enemies_killed_by_missile_launcher_1={broker_missile_launcher=true},
    broker_enemies_killed_by_missile_launcher_2={broker_missile_launcher=true},
    zealot_kills_with_fire_grenade={zealot_fire_grenade=true},
    ogryn_grenade_frag_group_of_enemies={ogryn_grenade_frag=true},
    veteran_krak_grenade_kills={veteran_krak_grenade=true},
    ogryn_grenade_rock_elites_or_specialists={ogryn_grenade_friend_rock=true},
    adamant_cluster_of_enemies_killed_with_grenade={adamant_grenade=true,adamant_grenade_improved=true},
    ogryn_2_killed_corruptor_with_grenade_impact={ogryn_grenade_box=true,ogryn_grenade_box_cluster=true},
    cryptic_arc_jumps={arc_grenade=true},
    cryptic_enemies_electrocuted={arc_grenade=true},
    cryptic_weapon_malfunction_on_elite_ranged={arc_grenade=true},
}
API.objective_component19=function(id,name,owner,unfinished)
    local player,profile,r=current_context()
    if not player or player.player_unit~=owner or type(name)~="string" then return nil end
    local def=r.definitions[id]
    local app=mod.applicability
    if not def or not app or app.archetype_for_definition(def)~=class_name(profile)
        or r.is_blocked_by_id[id]==true then return nil end
    if unfinished and not API.runtime_target_active(id) then return nil end
    local target,increasing
    if def.type=="multi_stat" then
        if id~="cryptic_medicae_saves" and id~="cryptic_hacking_solves" then return nil end
        local rule=def.stats and def.stats[name]
        if type(rule)~="table" then return nil end
        target,increasing=rule.target,rule.increasing
    elseif def.stat_name==name and (def.type=="increasing_stat" or def.type=="decreasing_stat") then
        target,increasing=def.target,def.type=="increasing_stat"
    else return nil end
    if not finite19(target) or type(increasing)~="boolean" then return nil end
    local sm=Managers and Managers.stats
    local key=player:local_player_id()
    local user=sm and sm._users and sm._users[key]
    if not sm or not sm._definitions or not sm._session_config or not user or not user.config
        or not sm:is_tracking_user(key) then return nil end
    local config=setmetatable({}, {__index=function(_,k)
        local v=user.config[k];if v~=nil then return v end;return sm._session_config[k]
    end})
    local stat_name,resolved=name,false
    for _=1,16 do
        local stat=sm._definitions[stat_name]
        if type(stat)~="table" then return nil end
        if type(stat.include_condition)=="function" then
            local ok,allowed=pcall(stat.include_condition,stat,config)
            if not ok or allowed~=true then return nil end
        end
        if type(stat.running_stat)~="string" then resolved=true;break end
        stat_name=stat.running_stat
    end
    if not resolved then return nil end
    local ok,value=pcall(sm.read_user_stat,sm,key,name)
    if not ok or not finite19(value) then return nil end
    if unfinished and (increasing and value>=target or not increasing and value<=target) then return nil end
    return value,target,increasing
end

API.capture_attempt = function(id,owner,slot,route,serial)
    if not API.runtime_attempt_available(id) then return end
    local player,_,r=current_context()
    if not player or owner~=player.player_unit or type(serial)~="number" or type(slot)~="string" then return end
    local ae=ScriptUnit.has_extension(owner,"ability_system")
    if not ae or ae:ability_name(slot)~=route then return end
    local def=r.definitions[id]
    local stat=def.stat_name
    local value,target,increasing=API.objective_component19(id,stat,owner,true)
    -- Direct unlock has no component counter. Keep native completion as a
    -- separate observation; unknown component never becomes aggregate credit.
    if def.type~="direct_unlock" and value==nil then return end
    return {objective=id,mission=data.mission_key,character=data.character_id,
        captured_at=now(),owner_token=tostring(owner),slot=slot,route=route,serial=serial,
        component=stat,component_value=value,component_target=target,component_increasing=increasing,
        direct_unlock=def.type=="direct_unlock"}
end

API.capture_charge_attempts19=function(owner,slot,route,serial)
    if slot~="combat_ability" then return nil end
    local player,profile=current_context()
    if not player or player.player_unit~=owner or class_name(profile)~="cryptic" then return nil end
    local rows={}
    for _,id in ipairs({"cryptic_use_one_ability_charge","cryptic_use_three_ability_charges"}) do
        local before=API.capture_attempt(id,owner,slot,route,serial)
        if before then rows[id]=before end
    end
    return next(rows) and rows or nil
end
API.charge_event_component19=function(before,owner)
    if not before or before.owner_token~=tostring(owner) or before.mission~=data.mission_key
        or before.character~=data.character_id then return nil end
    return API.objective_component19(before.objective,before.component,owner,false)
end

API.note_attempt = function(id,before,receipt)
    local player=current_context()
    local pending=data.pending_attempts[id]
    if not player or pending and (id~="cryptic_chordclaw_kills_combo"
        or #(pending.followups19 or {})>=3) then return false end
    if type(before)~="table" or before.objective~=id or before.mission~=data.mission_key
        or before.character~=data.character_id or type(before.captured_at)~="number"
        or type(receipt)~="table" or receipt.objective~=id or receipt.admitted~=true
        or receipt.native_action~=true or receipt.execution_reported~=true
        or type(receipt.serial)~="number" or type(receipt.started)~="number"
        or before.serial~=receipt.serial or before.route~=receipt.route or before.slot~=receipt.slot
        or before.owner_token~=receipt.owner_token or before.owner_token~=tostring(player.player_unit)
        or before.captured_at>receipt.started or receipt.started>now() then return false end
    if pending then
        if id~="cryptic_chordclaw_kills_combo" or before.captured_at-pending.captured_at>10
            or pending.receipt_serial==before.serial or pending.owner_token~=before.owner_token
            or pending.mission~=before.mission or pending.character~=before.character then return false end
        for _,previous in ipairs(pending.followups19 or {}) do
            if previous.receipt_serial==before.serial then return false end
        end
    end
    -- Keep only scalar local evidence in the existing pending map. This is
    -- an execution attempt, not a causal native objective effect receipt.
    before.at=now()
    before.receipt_serial=receipt.serial
    before.receipt_route=receipt.route
    before.settlement=receipt.settlement
    before.effect_attribution="UNKNOWN"
    -- Only a synchronous native StatsManager charge event with its exact
    -- component before/after can be causal. A target cost is not actual debit.
    local charge=receipt.charge_event19
    if type(charge)=="table" and before.slot=="combat_ability"
        and charge.serial==before.serial and charge.component==before.component
        and charge.event=="hook_ability_charges_consumed_from_ability_use"
        and charge.target==before.component_target and charge.increasing==before.component_increasing
        and finite19(charge.before) and finite19(charge.after) and charge.after==charge.before+1
        and ((id=="cryptic_use_one_ability_charge" and charge.native_target_cost==1)
            or (id=="cryptic_use_three_ability_charges" and finite19(charge.native_target_cost)
                and charge.native_target_cost>=2)) then
        before.effect_attribution="ATTRIBUTED_ATTEMPT_EFFECT"
        before.native_event19=charge.event
        before.native_event_before19=charge.before
        before.native_event_after19=charge.after
        before.native_target_cost19=charge.native_target_cost
        before.actual_debit19=finite19(receipt.actual_debit19) and receipt.actual_debit19 or nil
        before.payment19=receipt.payment19
    end
    local instance=receipt.effect_instance
    if type(instance)=="table" and finite19(instance.index) and finite19(instance.start) then
        if instance.kind=="buff" and type(instance.name)=="string" then
            before.effect_instance={kind="buff",name=instance.name,index=instance.index,start=instance.start,
                duration=finite19(instance.duration) and instance.duration or nil}
        elseif (instance.kind=="grenade_projectile" or instance.kind=="liquid")
            and instance.name=="broker_tox_grenade" and before.route=="broker_tox_grenade"
            and (id=="broker_enemies_affected_by_chem_bomb_1" or id=="broker_enemies_affected_by_chem_bomb_2")
            and type(instance.token)=="string" then
            before.effect_instance={kind=instance.kind,name=instance.name,index=instance.index,start=instance.start,token=instance.token}
        elseif type(instance.token)=="string" then
            local shield=instance.kind=="force_field" and id=="psyker_damage_blocked_with_shield"
                and (before.route=="psyker_force_field" or before.route=="psyker_force_field_dome")
            local personal=instance.kind=="personal_force_field" and id=="cryptic_force_field_ranged_attacks_protection"
                and before.route=="cryptic_force_field"
            local smoke=(instance.kind=="smoke_fog" or instance.kind=="smoke_projectile")
                and id=="veteran_smoke_grenade_engulfed" and before.route=="veteran_smoke_grenade"
            local mine=instance.kind=="shock_mine" and id==mine_objective and before.route=="adamant_shock_mine"
            local discharge=instance.kind=="discharge_explosion" and id=="cryptic_weapon_malfunction_on_elite_ranged"
                and before.route=="cryptic_discharge"
            local projectile=instance.kind=="objective_projectile" and projectile_objective_routes[id]
                and projectile_objective_routes[id][before.route]
            if shield or personal or smoke or mine or projectile or discharge then
                before.effect_instance={kind=instance.kind,index=instance.index,start=instance.start,token=instance.token}
            end
        end
    end
    if pending then
        if pending.receipt_serial==before.receipt_serial or pending.owner_token~=before.owner_token
            or pending.mission~=before.mission or pending.character~=before.character then return false end
        pending.followups19=pending.followups19 or {}
        for _,previous in ipairs(pending.followups19) do
            if previous.receipt_serial==before.receipt_serial then return false end
        end
        pending.followups19[#pending.followups19+1]=before
    else data.pending_attempts[id]=before end
    return true
end

-- B18 H/A continuation: an exact host liquid-entry event can be linked
-- only to the already captured objective and admitted throw serial. The
-- native statistic, not this observer, owns all actual progress.
API.note_liquid_event12=function(before,receipt)
    local player=current_context()
    if not player or type(before)~="table" or type(receipt)~="table" then return false end
    local id=before.objective
    local instance=receipt.effect_instance
    if (id~="broker_enemies_affected_by_chem_bomb_1" and id~="broker_enemies_affected_by_chem_bomb_2")
        or receipt.objective~=id or before.route~="broker_tox_grenade" or receipt.route~=before.route
        or before.slot~="grenade_ability" or receipt.slot~=before.slot or before.serial~=receipt.serial
        or before.owner_token~=receipt.owner_token or before.owner_token~=tostring(player.player_unit)
        or before.mission~=data.mission_key or before.character~=data.character_id
        or receipt.admitted~=true or receipt.native_action~=true or receipt.execution_reported~=true
        or not finite19(before.captured_at) or not finite19(receipt.started)
        or before.captured_at>receipt.started or receipt.started>now()
        or receipt.event~="hook_liquid_area_entering_buff_added_on_enemy" or receipt.area~="broker_tox_grenade"
        or receipt.buff~="broker_tox_grenade_in_liquid_buff" or receipt.component~=before.component
        or before.component~="broker_enemies_affected_by_chem_bomb" or receipt.target~=before.component_target
        or before.component_increasing~=true or receipt.increasing~=true
        or not finite19(receipt.before) or receipt.after~=receipt.before+1
        or type(instance)~="table" or instance.kind~="liquid" or instance.name~=receipt.area
        or not finite19(instance.index) or not finite19(instance.start) or type(instance.token)~="string" then return false end
    local ability=ScriptUnit.has_extension(player.player_unit,"ability_system")
    if not ability or ability:ability_name("grenade_ability")~=before.route then return false end
    local value,target,increasing=API.objective_component19(id,before.component,player.player_unit,false)
    if value~=receipt.after or target~=receipt.target or increasing~=true then return false end
    local pending=data.pending_attempts[id]
    if not pending then
        -- An already retired baseline cannot be resurrected by a late event.
        if before.receipt_serial~=nil or not API.note_attempt(id,before,receipt) then return false end
        pending=data.pending_attempts[id]
    end
    if not pending or pending.receipt_serial~=before.serial or pending.owner_token~=before.owner_token
        or pending.mission~=before.mission or pending.character~=before.character
        or pending.component~=before.component or pending.native_liquid_after12==receipt.after then return false end
    pending.effect_instance={kind="liquid",name=instance.name,index=instance.index,start=instance.start,token=instance.token}
    pending.effect_attribution="ATTRIBUTED_ATTEMPT_EFFECT"
    pending.native_event19=receipt.event
    pending.native_liquid_after12=receipt.after
    pending.native_liquid_events12=(pending.native_liquid_events12 or 0)+1
    return true
end

local effect_events13={
    cryptic_chordclaw_kills_combo={component="cryptic_chordclaw_kills_within_time",
        kind="buff",event="hook_elite_chordclaw_kills",slot="combat_ability",routes={cryptic_chordclaw=true}},
    veteran_2_weakspot_hits_during_volley_fire_alternate_fire={component="max_weakspot_hit_during_volley_fire_alternate_fire",
        kind="buff",event="hook_ranged_attack_concluded",slot="combat_ability",
        routes={veteran_combat_ability_stance=true,veteran_combat_ability_stance_improved=true}},
    veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire={component="max_elite_weakspot_kill_during_volley_fire_alternate_fire",
        kind="buff",event="hook_kill",slot="combat_ability",
        routes={veteran_combat_ability_stance=true,veteran_combat_ability_stance_improved=true}},
    ogryn_kills_during_barrage_threshold={component="kills_achieved_group_barrage_threshold",
        kind="buff",event="hook_ogryn_barrage_end",slot="combat_ability",
        tracker="ogryn_kills_during_barrage",routes={ogryn_ranged_stance=true}},
    cryptic_precision_stance_weakspot_kills={component="cryptic_precision_stance_weakspot_kills",
        kind="buff",event="hook_kill",slot="combat_ability",routes={cryptic_precision_stance=true}},
    zealot_elite_or_special_kills_with_shroudfield={component="zealot_elite_or_special_kills_with_shroudfield",
        kind="buff",event="hook_kill",slot="combat_ability",
        routes={zealot_invisibility=true,zealot_invisibility_improved=true}},
    adamant_enemies_killed_during_stance={component="adamant_enemies_killed_during_stance",
        kind="buff",event="hook_kill",slot="combat_ability",routes={adamant_stance=true}},
    cryptic_force_field_ranged_attacks_protection={component="cryptic_force_field_ranged_attacks_blocked",
        kind="personal_force_field",event="hook_crytic_force_field_hit",slot="grenade_ability",
        routes={cryptic_force_field=true}},
    psyker_damage_blocked_with_shield={component="psyker_shield_total_damage_taken",kind="force_field",
        event="hook_psyker_shield_damage_taken",slot="combat_ability",
        routes={psyker_force_field=true,psyker_force_field_dome=true}},
    veteran_smoke_grenade_engulfed={component="veteran_smoke_grenade_engulfed",kind="smoke_fog",
        event="hook_veteran_units_engulfed_smoke",slot="grenade_ability",routes={veteran_smoke_grenade=true}},
    [mine_objective]={component=mine_objective,kind="shock_mine",
        event="hook_adamant_time_enemy_electrocuted_by_shockmine",slot="grenade_ability",routes={adamant_shock_mine=true}},
}
local grenade_trackers15={
    broker_enemies_hit_by_flash_grenade_1={name="broker_flash_grenade_cluster_stagger_tracking_buff",component="broker_enemies_staggered_by_flash_grenade"},
    broker_enemies_hit_by_flash_grenade_2={name="broker_flash_grenade_cluster_stagger_tracking_buff",component="broker_enemies_staggered_by_flash_grenade"},
    zealot_kills_with_fire_grenade={name="zealot_enemies_engulfed_by_flames"},
    ogryn_grenade_frag_group_of_enemies={name="ogryn_kills_during_frag_grenade",
        component="ogryn_grenade_frag_group_of_enemies_killed"},
}
local projectile_events={
    broker_enemies_hit_by_flash_grenade_1="hook_broker_cluster_staggered_by_flash_grenade",
    broker_enemies_hit_by_flash_grenade_2="hook_broker_cluster_staggered_by_flash_grenade",
    zealot_kills_with_fire_grenade="hook_zealot_engulfed_enemies",
    ogryn_grenade_frag_group_of_enemies="hook_ogryn_frag_grenade",
    adamant_cluster_of_enemies_killed_with_grenade="hook_adamant_killed_cluster_of_enemies_with_grenade",
    cryptic_arc_jumps="hook_arc_grenade_chain_lightning_jump_triggered",
    cryptic_enemies_electrocuted="hook_buff",
    cryptic_weapon_malfunction_on_elite_ranged="hook_cryptic_weapon_malfunction_applied_elite_ranged",
}
for id,routes in pairs(projectile_objective_routes) do
    local component=id=="cryptic_weapon_malfunction_on_elite_ranged"
        and "cryptic_weapon_malfunction_applied_on_elite_ranged" or id
    if routes.broker_missile_launcher then component="broker_enemies_killed_by_missile_launcher" end
    local tracker=grenade_trackers15[id]
    effect_events13[id]={component=tracker and tracker.component or component,kind="objective_projectile",
        event=projectile_events[id] or "hook_kill",tracker=tracker and tracker.name,
        slot="grenade_ability",routes=routes}
end
local discharge_malfunction15={component="cryptic_weapon_malfunction_applied_on_elite_ranged",
    kind="discharge_explosion",event="hook_cryptic_weapon_malfunction_applied_elite_ranged",
    slot="combat_ability",routes={cryptic_discharge=true}}
API.note_effect_event13=function(before,receipt)
    local player=current_context()
    if not player or type(before)~="table" or type(receipt)~="table" then return false end
    local id=before.objective
    local spec=id=="cryptic_weapon_malfunction_on_elite_ranged" and before.route=="cryptic_discharge"
        and discharge_malfunction15 or effect_events13[id]
    local instance=receipt.effect_instance
    local arc_effect=id=="cryptic_arc_jumps" or id=="cryptic_enemies_electrocuted"
    local tracker=receipt.native_tracker15
    if spec and spec.tracker and (type(tracker)~="table" or tracker.name~=spec.tracker
        or not finite19(tracker.index) or not finite19(tracker.start) or type(tracker.token)~="string") then return false end
    if not spec or receipt.objective~=id or not spec.routes[before.route]
        or receipt.route~=before.route or before.slot~=spec.slot or receipt.slot~=before.slot
        or before.serial~=receipt.serial or before.owner_token~=receipt.owner_token
        or before.owner_token~=tostring(player.player_unit) or before.mission~=data.mission_key
        or before.character~=data.character_id or receipt.admitted~=true or receipt.native_action~=true
        or receipt.execution_reported~=true or not finite19(before.captured_at) or not finite19(receipt.started)
        or arc_effect and not finite19(receipt.native_effect_id14)
        or before.captured_at>receipt.started or receipt.started>now()
        or receipt.event~=spec.event or before.component~=spec.component or receipt.component~=spec.component
        or receipt.target~=before.component_target or before.component_increasing~=true
        or not finite19(receipt.amount) or receipt.amount<=0 or not finite19(receipt.before)
        or not finite19(receipt.after) or receipt.after<=receipt.before or receipt.after~=receipt.before+receipt.amount
        or type(instance)~="table" or instance.kind~=spec.kind or not finite19(instance.index)
        or not finite19(instance.start) or (spec.kind=="buff" and type(instance.name)~="string")
        or (spec.kind~="buff" and type(instance.token)~="string") then return false end
    local value,target,increasing=API.objective_component19(id,spec.component,player.player_unit,false)
    if value~=receipt.after or target~=receipt.target or increasing~=true then return false end
    local pending=data.pending_attempts[id]
    local function projectile_related(origin)
        local core=get_mod("SmartCombatCore")
        local settlement=core and core._sa_settlement19
        return instance.kind=="objective_projectile" and type(origin)=="table" and origin.kind==instance.kind
            and settlement and settlement.projectile_related14
            and settlement.projectile_related14(receipt.serial,instance,player.player_unit,origin)
    end
    local function matching_attempt()
        local head=data.pending_attempts[id]
        if head and head.receipt_serial==before.serial then return head end
        if id=="cryptic_chordclaw_kills_combo" and head then
            for _,followup in ipairs(head.followups19 or {}) do
                if followup.receipt_serial==before.serial then return followup end
            end
        end
    end
    pending=matching_attempt()
    if not pending then
        if before.receipt_serial~=nil then return false end
        if projectile_related(receipt.projectile_origin14) then receipt.effect_instance=receipt.projectile_origin14 end
        local added=API.note_attempt(id,before,receipt)
        receipt.effect_instance=instance
        if not added then return false end
        pending=matching_attempt()
    end
    local effect=pending and pending.effect_instance
    local repeatable=id==mine_objective or instance.kind=="objective_projectile"
        or instance.kind=="personal_force_field" or instance.kind=="buff" or instance.kind=="discharge_explosion"
    if not pending or pending.receipt_serial~=before.serial or pending.owner_token~=before.owner_token
        or pending.mission~=before.mission or pending.character~=before.character or pending.component~=spec.component
        or not effect or not repeatable and pending.native_child_events13
            and pending.native_child_events13[instance.index] then return false end
    local same=effect.kind==instance.kind and effect.index==instance.index
        and effect.start==instance.start and effect.token==instance.token
        and (instance.kind~="buff" or effect.name==instance.name)
    if not same and instance.kind=="smoke_fog" and effect.kind=="smoke_projectile" then
        local core=get_mod("SmartCombatCore")
        local settlement=core and core._sa_settlement19
        same=settlement and settlement.smoke_related13(receipt.serial,instance,player.player_unit,effect)
    elseif not same and instance.kind=="objective_projectile" then
        same=projectile_related(effect)
    end
    if not same then return false end
    if repeatable then
        -- Retain the last accepted readback without keeping affected units.
        -- The native Claw counter can legitimately decrease through its delayed expiry.
        if id~="cryptic_chordclaw_kills_combo" and pending.native_event_after19
            and receipt.before<pending.native_event_after19 then return false end
    else
        -- A native split throw can make two distinct fogs.
        if (pending.native_child_count13 or 0)>=(instance.kind=="smoke_fog" and 2 or 1) then return false end
        pending.native_child_events13=pending.native_child_events13 or {}
        pending.native_child_events13[instance.index]=true
        pending.native_child_count13=(pending.native_child_count13 or 0)+1
    end
    pending.effect_attribution="ATTRIBUTED_ATTEMPT_EFFECT"
    pending.native_event19=receipt.event
    pending.native_event_before19=receipt.before
    pending.native_event_after19=receipt.after
    if arc_effect then pending.native_effect_id14=receipt.native_effect_id14 end
    return true
end

local effect_by_attempt = {
    veteran_2_weakspot_hits_during_volley_fire_alternate_fire = {"veteran_combat_ability_stance_master","veteran_combat_ability_stance_master_increased_duration"},
    veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire = {"veteran_combat_ability_stance_master","veteran_combat_ability_stance_master_increased_duration"},
    veteran_infiltrate_supress = {"veteran_invisibility"},
    zealot_elite_or_special_kills_with_shroudfield = {"zealot_invisibility","zealot_invisibility_increased_duration"},
    cryptic_chordclaw_kills_combo = {"cryptic_chordclaw"},
    cryptic_precision_stance_weakspot_kills = {"cryptic_precision_stance_one_charge","cryptic_precision_stance_two_charges","cryptic_precision_stance_three_charges"},
    adamant_enemies_killed_during_stance = {"adamant_hunt_stance"},
    broker_attacks_dodged_in_focus_mode = {"broker_focus_stance", "broker_focus_stance_improved"},
    broker_enemies_killed_with_focus_mode = {"broker_focus_stance", "broker_focus_stance_improved"},
    broker_deal_damage_in_punk_rage = {"broker_punk_rage_stance"},
    broker_stay_in_punk_rage = {"broker_punk_rage_stance"},
    ogryn_kills_during_barrage_threshold = {"ogryn_ranged_stance"},
    psyker_kills_during_overcharge_stance = {"psyker_overcharge_stance"},
}

local function attempt_effect_active(id,attempt,unit)
    local instance=attempt.effect_instance
    if not unit or not ALIVE or not ALIVE[unit] or not instance then return false end
    if instance.kind=="buff" then
        local templates=effect_by_attempt[id]
        local allowed=false
        for _,name in ipairs(templates or {}) do if name==instance.name then allowed=true;break end end
        if not allowed then return false end
        local buff=ScriptUnit.has_extension(unit,"buff_system")
        local active=buff and buff._buffs_by_index and buff._buffs_by_index[instance.index]
        return active~=nil and active:template_name()==instance.name and active:start_time()==instance.start
    elseif (instance.kind=="liquid" or instance.kind=="grenade_projectile") and (id=="broker_enemies_affected_by_chem_bomb_1"
        or id=="broker_enemies_affected_by_chem_bomb_2") then
        local core=get_mod("SmartCombatCore")
        local settlement=core and core._sa_settlement19
        return settlement and type(settlement.liquid_active12)=="function"
            and settlement.liquid_active12(attempt.receipt_serial,instance,unit)==true or false
    elseif effect_events13[id] and (instance.kind==effect_events13[id].kind
        or id=="veteran_smoke_grenade_engulfed" and instance.kind=="smoke_projectile") then
        local core=get_mod("SmartCombatCore")
        local settlement=core and core._sa_settlement19
        return settlement and type(settlement.effect_active13)=="function"
            and settlement.effect_active13(attempt.receipt_serial,instance,unit)==true or false
    end
    return false
end

local function process_attempts(t)
    local r = data.runtime
    if not r or mod.cache_builder.published73(local_player())~=r then return end
    for id, attempt in pairs(data.pending_attempts) do
        if t - (attempt.at or t) >= ATTEMPT_VERIFY_DELAY and data.last_scan_t~=(attempt.checked_at or -10000) then
            attempt.checked_at=data.last_scan_t
            local completed=r.completed_by_id[id]
            local player=current_context()
            local owner=player and player.player_unit
            local value,target,increasing
            if owner and tostring(owner)==attempt.owner_token and attempt.mission==data.mission_key
                and attempt.character==data.character_id and attempt.component then
                value,target,increasing=API.objective_component19(id,attempt.component,owner,false)
            end
            local comparable=finite19(value) and finite19(attempt.component_value)
                and target==attempt.component_target and increasing==attempt.component_increasing
            local advanced=comparable and (increasing and value>attempt.component_value
                or not increasing and value<attempt.component_value)
            local direct_done=attempt.direct_unlock==true and owner and tostring(owner)==attempt.owner_token
                and attempt.mission==data.mission_key and attempt.character==data.character_id and completed==true
            local waiting_for_effect=false
            local same_owner=owner and tostring(owner)==attempt.owner_token and attempt.mission==data.mission_key
                and attempt.character==data.character_id
            if same_owner and not completed then
                waiting_for_effect=attempt_effect_active(id,attempt,owner)
                if waiting_for_effect then attempt.last_active_scan=data.last_scan_t end
                -- Allow a fresh read of native events emitted on effect exit.
                waiting_for_effect=waiting_for_effect or attempt.last_active_scan
                    and data.last_scan_t-attempt.last_active_scan<=SCAN_INTERVAL
            end
            if direct_done or advanced then
                attempt.readback="OBJECTIVE_ADVANCED_OBSERVED"
            else
                attempt.readback="UNKNOWN"
            end
            -- Native stat advance can be manual or teammate activity. No
            -- causal retry credit and no failure penalty from a missing or
            -- unchanged stat. Exact effect-instance attribution remains a
            -- separate coupled contract, not inferred from a local cast.
            if not waiting_for_effect then
                local next_attempt=attempt.followups19 and table.remove(attempt.followups19,1)
                if same_owner and next_attempt then
                    next_attempt.followups19=attempt.followups19
                    data.pending_attempts[id]=next_attempt
                else data.pending_attempts[id]=nil end
            end
        end
    end
end

-- NEXT31: native inclusion predicates and native stat receipts authorize
-- Mortis reward guidance. No progress counter, talent or inventory is written.
local function finite31(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function survival31()
    local gm=Managers and Managers.state and Managers.state.game_mode
    if not gm or type(gm.game_mode_name)~="function" then return false end
    local ok,name=pcall(gm.game_mode_name,gm);return ok and name=="survival"
end
local function clone31(t)
    if type(t)~="table" then return t end
    local out={};for k,v in pairs(t)do out[k]=type(v)=="table" and clone31(v) or v end;return out
end
detach_mortis31=function()
    local listener=data.mortis_listener31
    if listener and listener.manager and type(listener.manager.remove_listener)=="function" then
        pcall(listener.manager.remove_listener,listener.manager,listener.id)
    end
    data.mortis_listener31=nil
end
local function stat_contract31(def,player,profile)
    local sm=Managers and Managers.stats
    if not sm or type(sm._definitions)~="table" or type(sm._session_config)~="table"
        or type(sm._users)~="table" or type(player.local_player_id)~="function" then return nil,"NATIVE_STAT_CONTEXT_UNAVAILABLE" end
    local ok,key=pcall(player.local_player_id,player);local user=ok and sm._users[key]
    if not user or type(user.config)~="table" then return nil,"NATIVE_USER_CONFIG_UNAVAILABLE" end
    local config=setmetatable({}, {__index=function(_,k)
        local v=user.config[k];if v~=nil then return v end;return sm._session_config[k]
    end})
    if config.game_mode_name~="survival" or config.archetype_name~=class_name(profile) then return nil,"NATIVE_SESSION_CONFIG_MISMATCH" end
    local function resolve(name)
        local seen={};local stat=sm._definitions[name]
        for _=1,16 do
            if type(stat)~="table" then return nil,"NATIVE_STAT_DEFINITION_UNAVAILABLE" end
            if seen[name] then return nil,"NATIVE_RUNNING_STAT_CYCLE" end
            seen[name]=true
            if type(stat.running_stat)~="string" then
                if type(stat.include_condition)=="function" then
                    local included,yes=pcall(stat.include_condition,stat,config)
                    if not included then return nil,"NATIVE_INCLUDE_CONDITION_ERROR" end
                    if yes~=true then return nil,"NATIVE_INCLUDE_CONDITION_EXCLUDED" end
                end
                return {name=name,stat=stat}
            end
            name=stat.running_stat;stat=sm._definitions[name]
        end
        return nil,"NATIVE_RUNNING_STAT_BOUND_EXCEEDED"
    end
    local candidates={}
    if type(def.stat_name)=="string" then candidates[1]={name=def.stat_name}
    elseif def.type=="multi_stat" and type(def.stats)=="table" then
        if type(sm.read_user_stat)~="function" then return nil,"NATIVE_COMPONENT_READER_UNAVAILABLE" end
        local names={};for name in pairs(def.stats)do names[#names+1]=name end
        if #names>128 then return nil,"NATIVE_COMPONENT_BOUND_EXCEEDED" end
        table.sort(names)
        for _,name in ipairs(names)do
            local rule=def.stats[name]
            if type(name)~="string" or type(rule)~="table" or not finite31(rule.target)
                or type(rule.increasing)~="boolean" then return nil,"NATIVE_COMPONENT_DEFINITION_INVALID" end
            local read,value=pcall(sm.read_user_stat,sm,key,name)
            if not read or not finite31(value) then return nil,"NATIVE_COMPONENT_READBACK_UNAVAILABLE" end
            -- Exact native MultiStatAchievements.setup/get_progress predicate.
            local done=rule.increasing and rule.target<=value or not rule.increasing and value<=rule.target
            if not done then candidates[#candidates+1]={name=name,progress=value,target=rule.target,increasing=rule.increasing}end
        end
    elseif def.type=="meta" then return nil,"META_DEPENDENCY_AGGREGATE_ONLY"
    elseif def.type=="direct_unlock" then return nil,"DIRECT_UNLOCK_NO_NATIVE_STAT_CHANNEL"
    else return nil,"NATIVE_STAT_DESCRIPTOR_MISSING" end
    local names,events,components={},{},{}
    for _,candidate in ipairs(candidates)do
        local resolved,reason=resolve(candidate.name)
        if resolved then
            names[#names+1]=resolved.name;events[resolved.name]=true
            components[#components+1]={stat_name=candidate.name,running_stat_name=resolved.name,
                progress=candidate.progress,target=candidate.target,increasing=candidate.increasing,
                eligibility="NATIVE_INCLUDE_CONDITION_ALLOWED"}
            for i,trigger in ipairs(resolved.stat.triggers or {})do
                if i>64 then return nil,"NATIVE_TRIGGER_BOUND_EXCEEDED" end
                if type(trigger.id)=="string" then events[trigger.id]=true end
            end
        elseif reason~="NATIVE_INCLUDE_CONDITION_EXCLUDED" then return nil,reason
        elseif def.type~="multi_stat" then return nil,reason end
    end
    if #names==0 then return nil,"NO_ELIGIBLE_UNFINISHED_NATIVE_STAT" end
    return {stat_name=names[1],stat_names=names,events=events,components=components,key=key,manager=sm},"NATIVE_INCLUDE_CONDITION_ALLOWED"
end

local function equipped31(profile)
    local patterns={};local loadout=profile.loadout or {}
    for _,slot in ipairs({"slot_primary","slot_secondary"})do
        local item=loadout[slot];local name=type(item)=="table" and item.weapon_template
        if type(name)=="string" then patterns[name:gsub("_m%d+$","")]=true end
    end
    return patterns
end
local function requirements31(def,profile)
    local app=mod.applicability;local cls=class_name(profile);local talents=profile.talents or {}
    local required=app and type(app.talent_node_ids_for_definition)=="function" and app.talent_node_ids_for_definition(def,cls) or {}
    if #required>0 then
        local has=false;for _,key in ipairs(required)do if talents[key] then has=true;break end end
        if not has then return nil,"REQUIRED_NATIVE_TALENT_NOT_EQUIPPED" end
    end
    local weapon=app and type(app.weapon_pattern_for_definition)=="function" and app.weapon_pattern_for_definition(def)
    if weapon and not equipped31(profile)[weapon] then return nil,"REQUIRED_NATIVE_WEAPON_NOT_EQUIPPED" end
    return {talents=required,weapon=weapon}
end
local function relevant_action31(def)
    -- These are native effect/stat identities, not synthetic kill evidence.
    local id=tostring(def.id or "")..":"..tostring(def.stat_name or "")
    local hints={chordclaw={ability="cryptic_chordclaw",tags={melee=true,resource=true}},
        arc_jumps={ability="arc_grenade",tags={shock=true}},brain_burst={ability="psyker_smite",tags={resource=true}},
        throwing_knife={tags={resource=true}},grenade={tags={resource=true}},weakspot={tags={ranged=true}},
        reload={tags={ranged=true}},melee={tags={melee=true}},heavy={tags={melee=true}},stagger={tags={melee=true}},
        companion={tags={pet=true}},dog={tags={pet=true}},servo_skull={tags={pet=true}},toughness={tags={survival=true}}}
    local tags,ability={},nil
    for term,hint in pairs(hints)do if id:find(term,1,true)then
        ability=ability or hint.ability;for tag in pairs(hint.tags)do tags[tag]=true end
    end end
    return ability,tags
end
refresh_mortis31=function(player,t)
    if not survival31() then detach_mortis31();data.mortis31=nil;return end
    local profile=current_profile(player);local runtime=data.runtime
    if not profile or not runtime then return end
    local previous=data.mortis31 or {records={}};local records={};local ids={};local audit={}
    for id,def in pairs(runtime.definitions)do
        if type(id)=="string" and type(def)=="table" then ids[#ids+1]=id end
    end
    table.sort(ids)
    local app=mod.applicability;local applicability
    if app and type(app.compute_for_mission)=="function" then
        local ok,mission,difficulty,cls,weapon,group,talent=pcall(app.compute_for_mission,runtime,nil,class_name(profile),equipped31(profile),"horde",profile.talents or {},true,player)
        if ok then applicability={mission=mission,difficulty=difficulty,class=cls,weapon=weapon,talent=talent}end
    end
    local event_to_ids,listener_names={},{}
    for _,id in ipairs(ids)do
        local def=runtime.definitions[id]
        local cls=app and type(app.archetype_for_definition)=="function" and app.archetype_for_definition(def)
        local applicable=cls==class_name(profile) or (cls==nil and def.category=="mission_survival")
        local reason=not applicable and "NOT_CURRENT_CLASS_OR_MORTIS_OBJECTIVE" or nil
        if runtime.completed_by_id[id]~=false then
            applicable=false
            reason=runtime.completed_by_id[id]==true and "NATIVE_COMPLETION_ALREADY_DONE"
                or runtime.completion_reason_by_id and runtime.completion_reason_by_id[id] or "NATIVE_COMPLETION_READBACK_UNAVAILABLE"
        elseif runtime.is_blocked_by_id[id]==true then
            applicable=false;reason=def.type=="meta" and "META_DEPENDENCY_AGGREGATE_ONLY" or "NATIVE_PREREQUISITE_BLOCKED"
        end
        if applicability then
            for _,kind in ipairs({"mission","difficulty","class","weapon","talent"})do
                if applicable and applicability[kind] and applicability[kind][id]==false then
                    applicable=false;reason="NATIVE_APPLICABILITY_EXCLUDED_"..kind:upper()
                end
            end
        end
        local setup,contract
        if applicable then setup,reason=requirements31(def,profile)end
        if setup then contract,reason=stat_contract31(def,player,profile)end
        local value=runtime.progress_value_by_id and runtime.progress_value_by_id[id]
        local target=runtime.progress_target_by_id and runtime.progress_target_by_id[id]
        local review={id=id,definition_type=def.type,reason=reason,eligible=false}
        if contract and (not finite31(value) or value<0 or not finite31(target) or target<=0)then review.reason="NATIVE_PROGRESS_READBACK_UNAVAILABLE" end
        if contract and finite31(value) and finite31(target) and target>0 and value>=target then review.reason="NATIVE_PROGRESS_TARGET_ALREADY_REACHED" end
        if #audit<10000 then audit[#audit+1]=review end
        if contract and finite31(value) and value>=0 and finite31(target) and target>0 and value<target and #ids<=10000 then
            review.eligible=true;review.reason="NATIVE_INCLUDE_CONDITION_ALLOWED"
            local old=previous.records[id]
            -- No observed rate or progress receipt may cross a reset, a new
            -- goal target, or a clock discontinuity.
            if old and (not finite31(old.progress) or value<old.progress or target~=old.target or not finite31(previous.t) or t<previous.t) then old=nil end
            local event=old and old.event
            local eligibility="NATIVE_SOURCE_ELIGIBLE_PROGRESS_UNOBSERVED"
            if event and finite31(event.before) and value>event.before then eligibility="PROGRESS_CONFIRMED"
            elseif event and t-event.at>=ATTEMPT_VERIFY_DELAY then eligibility="NO_PROGRESS_OBSERVED_PAUSED"
            elseif old and old.mortis_eligibility=="PROGRESS_CONFIRMED" then eligibility=old.mortis_eligibility
            end
            local ability,tags=relevant_action31(def)
            for _,component in ipairs(contract.components)do
                local component_ability,component_tags=relevant_action31({id=id,stat_name=component.stat_name})
                ability=ability or component_ability
                for tag in pairs(component_tags)do tags[tag]=true end
            end
            local row={id=id,class=cls,progress=value,remaining=math.max(0,target-value),target=target,
                required_talent=setup.talents,required_ability=ability,required_weapon=setup.weapon,reward_tags=tags,
                game_mode="survival",mortis_eligibility=eligibility,source_legality="NATIVE_INCLUDE_CONDITION_ALLOWED",
                progress_before=event and event.before or (old and old.progress_before or value),progress_after=value,
                relevant_native_event=event and event.name,event=event,contract=contract,
                native_stat_components31=clone31(contract.components),
                progress_scope="CURRENT_CHARACTER_AND_MISSION",expected_effort="OPPORTUNITIES_UNKNOWN",compatible_other_penances={}}
            if old and finite31(old.progress) and value>old.progress and finite31(previous.t) and t>previous.t then
                row.observed_rate=(value-old.progress)/(t-previous.t)
            elseif old then row.observed_rate=old.observed_rate end
            if finite31(row.observed_rate) and row.observed_rate>0 then
                row.expected_seconds=row.remaining/row.observed_rate;row.expected_effort="OBSERVED_RATE_ESTIMATE_NOT_GUARANTEE"
            end
            row.priority=eligibility=="PROGRESS_CONFIRMED" and (8+math.min(8,(value/target)*8)) or 0
            records[id]=row
            for _,name in ipairs(contract.stat_names)do listener_names[name]=true;event_to_ids[name]=event_to_ids[name] or {};event_to_ids[name][id]=true end
            for name in pairs(contract.events)do listener_names[name]=true;event_to_ids[name]=event_to_ids[name] or {};event_to_ids[name][id]=true end
        end
    end
    data.mortis31={records=records,t=t,event_to_ids=event_to_ids,audit=audit,audit_truncated=#ids>10000}
    local names={};for name in pairs(listener_names)do names[#names+1]=name end;table.sort(names)
    if #names>128 then
        -- A partial listener set may miss a qualifying event; those objectives
        -- retain SOURCE_ELIGIBLE status until a real receipt is observed.
        while #names>128 do table.remove(names)end
    end
    local key=table.concat(names,"|");local sm=Managers and Managers.stats
    if not data.mortis_listener31 or data.mortis_listener31.key~=key or data.mortis_listener31.manager~=sm then
        detach_mortis31()
        if #names>0 and sm and type(sm.add_listener)=="function" then
            local ok,local_id=pcall(player.local_player_id,player)
            if ok then
                local added,listener=pcall(sm.add_listener,sm,local_id,names,function(_,stat_name,value)
                    local state=data.mortis31;local affected=state and state.event_to_ids[stat_name]
                    if affected then for id in pairs(affected)do
                        API.note_native_event31(id,{kind="stat_update",native_event=stat_name,native_confirmed=true,value=value})
                    end end
                end)
                if added and listener~=nil then data.mortis_listener31={id=listener,manager=sm,key=key}end
            end
        end
    end
end
API.note_native_event31=function(id,event)
    if not enabled() or not survival31() or type(event)~="table" or event.native_confirmed~=true then return false end
    if event.kind~="kill" and event.kind~="stagger" and event.kind~="hit" and event.kind~="ability_effect" and event.kind~="stat_update" then return false end
    local state=data.mortis31;local row=state and state.records[id]
    if not row or type(event.native_event)~="string" or (not row.contract.events[event.native_event] and event.native_event~=row.contract.stat_name) then return false end
    if row.mortis_eligibility=="NO_PROGRESS_OBSERVED_PAUSED" then return false end
    if not row.event or row.mortis_eligibility=="PROGRESS_CONFIRMED" then
        row.event={name=event.native_event,kind=event.kind,before=row.progress,at=now(),value=event.value}
    end
    return true
end
API.mortis_objectives31=function()
    local player=current_context()
    if not player or not survival31() or not data.mortis31 then return {} end
    local results={}
    for _,row in pairs(data.mortis31.records)do
        if row.mortis_eligibility~="NO_PROGRESS_OBSERVED_PAUSED" and data.suspended_by_mission[row.id]~=data.mission_key then
            local item={};for k,v in pairs(row)do if k~="contract" and k~="event" then item[k]=clone31(v)end end
            results[#results+1]=item
        end
    end
    table.sort(results,function(a,b)
        local ac=a.mortis_eligibility=="PROGRESS_CONFIRMED"
        local bc=b.mortis_eligibility=="PROGRESS_CONFIRMED"
        if ac~=bc then return ac end
        local ae=finite31(a.expected_seconds) and a.expected_seconds>=0 and a.expected_seconds or math.huge
        local be=finite31(b.expected_seconds) and b.expected_seconds>=0 and b.expected_seconds or math.huge
        if ac and ae~=be then return ae<be end
        if a.priority~=b.priority then return a.priority>b.priority end
        return a.id<b.id
    end)
    -- Keep every source-eligible objective for reward-specific ranking. Group
    -- by ability rather than scanning the whole list for every objective.
    local by_ability={}
    for _,a in ipairs(results)do if a.required_ability then
        local list=by_ability[a.required_ability] or {};by_ability[a.required_ability]=list;list[#list+1]=a.id
    end end
    for _,a in ipairs(results)do
        for _,id in ipairs(by_ability[a.required_ability] or {})do
            if a.id~=id then a.compatible_other_penances[#a.compatible_other_penances+1]=id end
        end
    end
    return results
end
API.mortis_progress31=function()return data.mortis31 and clone31((function()
    local out={};for id,row in pairs(data.mortis31.records)do out[#out+1]={id=id,status=row.mortis_eligibility,progress_before=row.progress_before,progress_after=row.progress_after,event=row.relevant_native_event}end;return out
end)()) or {}end

-- On-demand diagnostics keep exclusions separate from successful progress.
-- Never relabel UNKNOWN completion/ACK as a source-confirmed gameplay result.
API.mortis_context_report31=function()
    local player=current_context()
    if not player or not survival31() or not data.mortis31 then
        return {rows={},active=false,reason="CURRENT_NATIVE_MORTIS_CONTEXT_UNAVAILABLE"}
    end
    return {rows=clone31(data.mortis31.audit or {}),active=true,observed_at=data.mortis31.t,
        truncated=data.mortis31.audit_truncated==true,value_contract="READ_ONLY_NATIVE_ELIGIBILITY_REASONS"}
end

API.on_option_changed = function()
    clear_runtime()
end
-- Optional read-only native event filter. The native StatsManager alone owns
-- the stat update; this only requests the existing authoritative refresh.
API.holy_fire_observed32 = function(player, explosion, count, affected)
    if not enabled() or not player or player~=local_player() or player.remote
        or class_name(current_profile(player))~="dauntless"
        or type(explosion)~="table" or explosion.name~="dauntless_holy_grenade"
        or type(count)~="number" or count<1 or count>128 or count%1~=0
        or type(affected)~="table" then return false end
    for i=1,count do
        local liquid=affected[i]
        if liquid and type(liquid.area_template_name)=="function"
            and liquid:area_template_name()=="renegade_grenadier_fire_grenade" then
            return true
        end
    end
    return false
end

-- Native server buff proc counts damage received by an ally protected by
-- the owner's Prayer, not the cast or a buff application. Readback only.
API.prayer_protection_observed35 = function(player)
    return enabled() and player~=nil and player==local_player() and not player.remote
        and class_name(current_profile(player))=="dauntless"
end

API.request_refresh = function()
    data.force_refresh = true
end

API.status = function()
    return {
        enabled = enabled(),
        read_only = true, mode = "default+opportunities",
        runtime_active = API.is_runtime_active(),
        current_character = data.character_id,
        live_targets = data.live_targets,
        managed_preset_id = enabled() and mod.smart_penance_preset_builder and mod.smart_penance_preset_builder.managed_preset_id() or nil,
        planner_busy = enabled() and mod.smart_penance_preset_builder and mod.smart_penance_preset_builder.status().planner_busy or false,
        planner_updates = 0, active_backend_apply_inflight = false,
        restore_inflight = false, planner_last_error = data.last_error,
        targets = {}, plan = {}, suspended = data.suspended_by_mission, retry_after = data.retry_after,
        pending_attempts = data.pending_attempts,
    }
end

API.update = function(dt)
    -- No equipment APIs or backend mutations. Only native achievement reads.
    if not enabled() then
        if data.runtime or next(data.pending_attempts) then clear_runtime() end
        return
    end
    local player = local_player()
    local profile = current_profile(player)
    local cid = character_id(profile)
    if not cid then
        clear_runtime()
        data.character_id = nil
        data.mission_key = nil
        return
    end
    local key = mission_key()
    if cid ~= data.character_id or key ~= data.mission_key then
        clear_runtime()
        data.character_id = cid
        data.mission_key = key
    end
    local t = now()
    if data.last_time31 and t<data.last_time31 then clear_runtime() end
    data.last_time31=t
    local published=mod.cache_builder.published73(player)
    if data.force_refresh or t - data.last_scan_t >= SCAN_INTERVAL or published and published~=data.runtime then
        refresh(player, t)
    end
    process_attempts(t)
end
