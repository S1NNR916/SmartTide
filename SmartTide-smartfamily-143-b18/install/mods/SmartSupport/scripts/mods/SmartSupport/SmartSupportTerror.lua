-- HOTFIX84: bounded, read-only analysis of native mission terror-event definitions.
-- Spawn points are encounter budgets, never a count of enemies.
local M = {VERSION=84, MAX_FILES=8, MAX_EVENTS=256, MAX_STEPS=256}

-- Finale event families verified against the exported 1.13.4 mission event files.
-- Prefixes are selectors, not guessed wave counts or fabricated event definitions.
local roots = {
    cm_archives={"event_scan_absconditum_final"},
    cm_habs={"event_habs_escape"},
    cm_raid={"event_raid_endevent"},
    core_research={"core_research_end_event"},
    dm_forge={"event_foundry_finale", "event_survive_trickle"},
    dm_propaganda={"event_demo_final"},
    dm_rise={"demo_survival", "demo_trickle_end"},
    dm_stockpile={"event_demo_stockpile_"},
    fm_armoury={"event_fortification_final", "event_gauntlet_armoury_final_wave"},
    fm_cargo={"event_fortification_"},
    fm_resurgence={"event_fort_resurgence_", "event_fort_ranged_flush", "event_fort_upper_flush", "event_fort_finale"},
    hm_cartel={"event_hack_data_center_", "event_data_center_escape"},
    hm_complex={"event_hacking_complex_", "event_complex_endevent"},
    hm_strain={"event_survival_strain", "event_survival_surveillance_elevator"},
    km_enforcer={"km_enforcer_kill_target"},
    km_enforcer_twins={"km_enforcer_twins_"},
    km_heresy={"km_heresy_kill_target", "event_fort_heresy"},
    km_station={"km_station_kill_target"},
    lm_cooling={"event_reactor_finale", "event_reactor_cooling"},
    lm_rails={"event_luggable_rails_looping"},
    lm_scavenge={"event_luggable_scavenge_", "event_scavenge_escape"},
    op_no_mans_land={"event_no_mans_land_bastion_end_spawn", "event_no_mans_land_bastion_pre_event"},
    op_train={"trickle_end", "last_trickle"},
    spillway={"spillway_wizard_"},
}
M.roots=roots

local function num(v,default)
    v=tonumber(v)
    if not v or v~=v or v==math.huge or v==-math.huge then return default or 0 end
    return v
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function safe_require(name)
    if type(require)~="function" then return nil end
    local ok,value=pcall(require,name)
    return ok and type(value)=="table" and value or nil
end
local function tags_present(tags,needle)
    if type(tags)~="table" then return false end
    for _,group in pairs(tags) do
        if type(group)=="table" then
            for _,tag in pairs(group) do
                if type(tag)=="string" and tag:find(needle,1,true) then return true end
            end
        elseif type(group)=="string" and group:find(needle,1,true) then
            return true
        end
    end
    return false
end
local function expand_random(random_events,group,enqueue)
    local variants=random_events[group]
    if type(variants)~="table" then return end
    -- Native random_events are alternating (event_name, weight) entries.
    for i=1,#variants,2 do
        local name=variants[i]
        if type(name)=="string" then enqueue(name) end
    end
end

function M.analyze(name,mission,provided)
    local out={known=false, verified=false, confidence="none", files=0, total_events=0,
        roots=0, analyzed_events=0, spawn_actions=0, spawn_points=0,
        elite_actions=0, special_actions=0, horde_actions=0, ranged_actions=0,
        monster_actions=0, ogryn_actions=0, trickle_actions=0,
        repeating=false, graph_cycle=false, max_delay=0}
    local files=mission and mission.terror_event_templates
    if type(files)~="table" or #files==0 then return out end
    local events,random_events={},{}
    for i=1,math.min(#files,M.MAX_FILES) do
        local file=files[i]
        if type(file)=="string" and file:match("^terror_events_[%w_]+$") then
            local data=provided and provided[file]
                or safe_require("scripts/settings/terror_event/terror_event_templates/"..file)
            if type(data)=="table" and type(data.events)=="table" then
                out.files=out.files+1
                for key,entry in pairs(data.events) do
                    if type(key)=="string" and type(entry)=="table" then
                        events[key]=entry
                        out.total_events=out.total_events+1
                    end
                end
                for key,entry in pairs(data.random_events or {}) do
                    if type(key)=="string" and type(entry)=="table" then random_events[key]=entry end
                end
            end
        end
    end
    if out.files==0 then return out end
    local prefixes=roots[name]
    if type(prefixes)~="table" then
        -- Expedition/procedural missions cannot be assigned a fixed finale.
        out.known=true
        return out
    end
    local pending,seen,visiting={}, {}, {}
    local function enqueue(key)
        if events[key] and not seen[key] then
            seen[key]=true
            if #pending<M.MAX_EVENTS then pending[#pending+1]=key end
        end
    end
    local keys={}
    for key in pairs(events) do keys[#keys+1]=key end
    table.sort(keys)
    for i=1,#keys do
        local key=keys[i]
        for j=1,#prefixes do
            if key:sub(1,#prefixes[j])==prefixes[j] then
                out.roots=out.roots+1
                enqueue(key)
                break
            end
        end
    end
    if out.roots==0 then return out end
    local edges={}
    local index=1
    while index<=#pending and index<=M.MAX_EVENTS do
        local key=pending[index]
        index=index+1
        local actions=events[key]
        local children={}
        for ai=1,math.min(#actions,M.MAX_STEPS) do
            local action=actions[ai]
            if type(action)=="table" then
                local kind=action[1]
                if kind=="spawn_by_points" or kind=="spawn_by_breed_name" then
                    out.spawn_actions=out.spawn_actions+1
                    out.spawn_points=out.spawn_points+math.max(0,num(action.points))
                    local breed=type(action.breed_name)=="string" and action.breed_name or ""
                    if tags_present(action.breed_tags,"elite") or breed:find("elite",1,true) then
                        out.elite_actions=out.elite_actions+1
                    end
                    if tags_present(action.breed_tags,"special") or breed:find("special",1,true) then
                        out.special_actions=out.special_actions+1
                    end
                    if tags_present(action.breed_tags,"horde") or breed:find("horde",1,true) or breed:find("poxwalker",1,true) then
                        out.horde_actions=out.horde_actions+1
                    end
                    if tags_present(action.breed_tags,"ranged") or tags_present(action.breed_tags,"far") then
                        out.ranged_actions=out.ranged_actions+1
                    end
                    if tags_present(action.breed_tags,"monster") or breed:find("boss",1,true) then
                        out.monster_actions=out.monster_actions+1
                    end
                    if tags_present(action.breed_tags,"ogryn") or breed:find("ogryn",1,true) then
                        out.ogryn_actions=out.ogryn_actions+1
                    end
                elseif kind=="try_inject_special_minion" then
                    out.special_actions=out.special_actions+1
                elseif kind=="start_terror_trickle" then
                    out.trickle_actions=out.trickle_actions+1
                elseif kind=="restart_when" then
                    out.repeating=true
                end
                if kind=="delay" or kind=="continue_when" then
                    out.max_delay=math.max(out.max_delay,math.max(0,num(action.duration)))
                end
                if kind=="start_terror_event" or kind=="start_random_terror_event" then
                    local child=action.start_event_name
                    if type(child)=="string" then
                        if child==key then out.repeating=true end
                        if events[child] then
                            children[#children+1]=child
                            enqueue(child)
                        elseif random_events[child] then
                            expand_random(random_events,child,function(option)
                                children[#children+1]=option
                                enqueue(option)
                            end)
                        end
                    end
                end
            end
        end
        edges[key]=children
        out.analyzed_events=out.analyzed_events+1
    end
    -- A cycle in the directed graph indicates a potential repeating chain.
    local visited,active={},{}
    local function walk(start)
        local stack={{node=start, index=1}}
        active[start]=true
        while #stack>0 do
            local frame=stack[#stack]
            local outgoing=edges[frame.node] or {}
            if frame.index>#outgoing then
                active[frame.node]=nil
                visited[frame.node]=true
                stack[#stack]=nil
            else
                local child=outgoing[frame.index]
                frame.index=frame.index+1
                if active[child] then
                    out.graph_cycle=true
                    out.repeating=true
                    return
                end
                if edges[child] and not visited[child] then
                    active[child]=true
                    stack[#stack+1]={node=child,index=1}
                end
            end
        end
    end
    for key in pairs(edges) do if not visited[key] then walk(key) end end
    out.known=true
    out.verified=out.analyzed_events>0 and out.spawn_actions+out.special_actions+out.trickle_actions>0
    out.confidence=out.verified and "native" or "partial"
    out.avg_points=out.analyzed_events>0 and out.spawn_points/out.analyzed_events or 0
    return out
end

-- A planning score, not a measurement of spawned enemies or actual future damage.
-- Only native event metadata and confirmed run settings may raise confidence.
function M.forecast(metrics,kind,duration,environment,phase)
    if kind=="noncombat" or kind=="variable" then return 1,false end
    if phase=="completed" then return 1,false end
    if type(metrics)~="table" or not metrics.verified then return 1,false end
    local p=kind=="defense" and 1.17 or (kind=="boss" and 1.12 or 1.08)
    p=p+math.min(0.20, (metrics.avg_points or 0)/180)
    p=p+math.min(0.10, (metrics.horde_actions or 0)*0.012)
    p=p+math.min(0.12, (metrics.elite_actions or 0)*0.018)
    p=p+math.min(0.12, (metrics.special_actions or 0)*0.014)
    p=p+math.min(0.06, (metrics.trickle_actions or 0)*0.014)
    if metrics.repeating then p=p+0.13 end
    if num(duration)>=90 then p=p+0.12 end
    if num(duration)>=180 then p=p+0.05 end
    environment=type(environment)=="table" and environment or {}
    local challenge=num(environment.challenge,0)
    if challenge>=1 and challenge<=8 then p=p+clamp((challenge-3)*0.05,-0.07,0.15) end
    local havoc=num(environment.havoc,0)
    if havoc>0 then p=p+clamp(havoc/40*0.20,0,0.20) end
    local mutators=environment.mutators
    if type(mutators)=="table" then
        local modifier=0
        for name,enabled in pairs(mutators) do
            if enabled and type(name)=="string" then
                if name:find("more_special",1,true) or name:find("waves_of_special",1,true)
                    or name:find("monster_special",1,true) then
                    modifier=modifier+0.08
                elseif name:find("more_horde",1,true) or name:find("more_alive",1,true)
                    or name:find("extra_trickle",1,true) or name:find("hunting_grounds",1,true) then
                    modifier=modifier+0.06
                end
            end
        end
        p=p+math.min(modifier,0.20)
    end
    if phase=="extraction" then
        -- No assumption that the completed finale is still ahead of the party.
        p=math.min(p,1.20)
    end
    p=clamp(p,1,2.05)
    local sustained=(kind=="defense" and num(metrics.analyzed_events)>=2
        and num(metrics.spawn_actions)>=6)
        or (kind=="boss" and num(metrics.analyzed_events)>=4 and num(metrics.elite_actions)>=3)
    local long=(num(duration)>=90 or metrics.repeating and num(metrics.analyzed_events)>=3
        or sustained) and (kind=="defense" or kind=="hold" or kind=="boss")
    return p,long
end

return M
