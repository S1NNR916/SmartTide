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
    local am = Managers and Managers.achievements
    if not am or type(am.achievement_completed) ~= "function"
        or type(am.achievement_definitions) ~= "function"
        or type(am._players) ~= "table" or not am.player_states
        or type(player.local_player_id) ~= "function" then return false end
    local ok, local_id = pcall(player.local_player_id, player)
    local record = ok and am._players[local_id] or nil
    return type(record) == "table" and record.state == am.player_states.ready
        and record.remote ~= true and type(record.completed) == "table"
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
        or next(runtime.definitions) == nil or type(runtime.completed_by_id) ~= "table"
        or type(runtime.is_blocked_by_id) ~= "table" then
        data.runtime = nil
        data.live_targets = 0
        data.last_error = "native_read_unavailable"
        data.last_scan_t = t
        data.force_refresh = false
        return false
    end
    data.runtime = runtime
    data.last_scan_t = t
    data.force_refresh = false
    data.last_error = nil
    local count = 0
    for id, finished in pairs(runtime.completed_by_id) do
        if finished == false and runtime.is_blocked_by_id[id] ~= true then count = count + 1 end
    end
    data.live_targets = count
    local builder = mod.smart_penance_preset_builder
    if builder and type(builder.observe_objectives) == "function" then
        builder.observe_objectives(runtime)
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
        or cid ~= data.character_id or not native_achievements_ready(player)
        or not data.runtime or data.force_refresh then return nil end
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
    if data.pending_attempts[id] and id~="cryptic_chordclaw_kills_combo"
        or not API.runtime_target_active(id) then return false end
    local def=data.runtime.definitions[id]
    if def.type=="direct_unlock" then return id=="veteran_2_unbounced_grenade_kills" end
    local stats=Managers and Managers.stats
    local stat=stats and stats._definitions and stats._definitions[def.stat_name]
    local player=local_player()
    local user_id=player and player:local_player_id()
    local user=stats and stats._users and stats._users[user_id]
    if not stat or not user or not user.config or not stats._session_config then return false end
    if not stat.include_condition then return true end
    local config=setmetatable({}, {__index=function(_,key)
        local value=user.config[key]
        if value~=nil then return value end
        return stats._session_config[key]
    end})
    local ok,allowed=pcall(stat.include_condition,stat,config)
    return ok and allowed==true
end

API.capture_attempt = function(id)
    if not API.runtime_attempt_available(id) then return end
    local r = data.runtime
    return {
        mission = data.mission_key, character = data.character_id,
        progress_value = r.progress_value_by_id and r.progress_value_by_id[id],
        progress_fraction = r.progress_fraction_by_id and r.progress_fraction_by_id[id],
        progress_target = r.progress_target_by_id and r.progress_target_by_id[id],
    }
end

API.note_attempt = function(id,before)
    if data.pending_attempts[id] or not API.runtime_attempt_available(id) then return false end
    local attempt=before or API.capture_attempt(id)
    if not attempt or attempt.mission~=data.mission_key or attempt.character~=data.character_id then return false end
    attempt.at=now()
    data.pending_attempts[id]=attempt
    return true
end

local effect_by_attempt = {
    adamant_enemies_killed_during_stance = {"adamant_hunt_stance"},
    broker_attacks_dodged_in_focus_mode = {"broker_focus_stance", "broker_focus_stance_improved"},
    broker_enemies_killed_with_focus_mode = {"broker_focus_stance", "broker_focus_stance_improved"},
    broker_deal_damage_in_punk_rage = {"broker_punk_rage_stance"},
    broker_stay_in_punk_rage = {"broker_punk_rage_stance"},
    ogryn_kills_during_barrage_threshold = {"ogryn_ranged_stance"},
    psyker_kills_during_overcharge_stance = {"psyker_overcharge_stance"},
}

local function shield_damage_pending(unit)
    local ability=ScriptUnit.has_extension(unit,"ability_system")
    local combat=ability and ability._equipped_abilities and ability._equipped_abilities.combat_ability
    local equipped=combat and combat.name
    if equipped~="psyker_force_field" and equipped~="psyker_force_field_dome" then return false end
    local extension=Managers and Managers.state and Managers.state.extension
    local system=extension and extension:system("force_field_system")
    if not system then return false end
    for _,field in ipairs(system:get_extensions_by_owner_unit(unit)) do
        if field.owner_unit==unit and field._shape_override=="none"
            and field._sphere_shield==(equipped=="psyker_force_field_dome")
            and field.is_expired==false and field:remaining_duration()>0 then
            -- The native health extension publishes this shield's damage on exit.
            return true
        end
    end
    return false
end

local function attempt_effect_active(id)
    local templates = effect_by_attempt[id]
    if not templates and id ~= "broker_buff_allies_chem_field" and id ~= "psyker_damage_blocked_with_shield" then return false end
    local player = local_player()
    local unit = player and player.player_unit
    if not unit or not ALIVE or not ALIVE[unit] then return false end
    if id == "psyker_damage_blocked_with_shield" then return shield_damage_pending(unit) end
    if templates then
        local buff = ScriptUnit.has_extension(unit, "buff_system")
        for _, name in ipairs(templates) do
            if buff and buff:has_buff_using_buff_template(name) then return true end
        end
        return false
    end
    -- Native Stimm Field pauses its own cooldown while the owned proximity
    -- job exists. Ally duration is recorded when recipients leave the buff.
    local ability = ScriptUnit.has_extension(unit, "ability_system")
    return ability and ability:ability_name("combat_ability") == "broker_ability_stimm_field"
        and ability:is_ability_resource_regen_paused("combat_ability") == true
end

local function process_attempts(t)
    local r = data.runtime
    if not r then return end
    for id, attempt in pairs(data.pending_attempts) do
        if t - (attempt.at or t) >= ATTEMPT_VERIFY_DELAY and data.last_scan_t~=(attempt.checked_at or -10000) then
            attempt.checked_at=data.last_scan_t
            local completed=r.completed_by_id[id]
            local fraction = r.progress_fraction_by_id and r.progress_fraction_by_id[id]
            local value = r.progress_value_by_id and r.progress_value_by_id[id]
            local target = r.progress_target_by_id and r.progress_target_by_id[id]
            local same_target=type(target)=="number" and target>0 and target==attempt.progress_target
            local comparable=same_target and type(value)=="number" and type(attempt.progress_value)=="number"
            local comparable_fraction=same_target and type(fraction)=="number" and type(attempt.progress_fraction)=="number"
            local advanced=comparable and value>attempt.progress_value
                or comparable_fraction and fraction>attempt.progress_fraction
            local waiting_for_effect=false
            if not completed and not advanced then
                waiting_for_effect=attempt_effect_active(id)
                if waiting_for_effect then attempt.last_active_scan=data.last_scan_t end
                -- Allow a fresh read of native events emitted on effect exit.
                waiting_for_effect=waiting_for_effect or attempt.last_active_scan
                    and data.last_scan_t-attempt.last_active_scan<=SCAN_INTERVAL
            end
            if completed == true or advanced then
                data.suspended_by_mission[id] = nil
                data.retry_after[id] = nil
                data.unsuccessful_attempts[id] = nil
            elseif not waiting_for_effect and completed == false and (comparable or comparable_fraction) then
                -- Native effect windows and remote receipts can outlast the
                -- initial sample. Bound repeat spending without treating
                -- an unchanged or missing counter as a failed achievement.
                local previous=data.unsuccessful_attempts[id]
                local retries=previous and previous.count or 0
                if previous and comparable and type(previous.value)=="number" and value>previous.value then
                    retries=0
                end
                data.unsuccessful_attempts[id]={count=math.min(4,retries+1),value=value}
                local delay=id=="cryptic_chordclaw_kills_combo" and 4 or 8
                data.retry_after[id]=t+delay*2^math.min(3,retries)
            end
            if not waiting_for_effect then data.pending_attempts[id] = nil end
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
    if data.force_refresh or t - data.last_scan_t >= SCAN_INTERVAL then
        refresh(player, t)
    end
    process_attempts(t)
end
