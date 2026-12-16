-- Hotfix11 / Darktide 1.13.3: single fail-closed daemonhost activation policy.
-- Read-only game state; NEVER wakes or damages a passive/alerted witch.
-- The game explicitly starts the boss encounter on aggro (not mere alert).
local M = {}
M.VERSION = "4.7.10.52"
-- 1.13.3 native breeds:
-- chaos_daemonhost_torment is the live-event Arch-Daemonhost (131067 HP
-- at difficulty 5); game spawns it with optional_aggro_state="aggroed".
-- Regular witches can be passive/alerted; this variant generally starts active.
-- Never infer state from the breed alone: ALWAYS check native aggro/encounter.
local DAEMONHOST_NAMES = {
    chaos_daemonhost=true,
    chaos_daemonhost_torment=true,
    chaos_mutator_daemonhost=true,
}
local stats = {active=0, passive=0, unknown=0, not_daemonhost=0, last_state="none"}
M.stats=stats

function M.is_daemonhost_breed(breed)
    if type(breed)~="table" then return false end
    return DAEMONHOST_NAMES[breed.name] == true or
        (type(breed.tags)=="table" and breed.tags.witch == true)
end
function M.breed(unit)
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension)~="function" then return nil end
    local ok,breed=pcall(function()
        local e=ScriptUnit.has_extension(unit,"unit_data_system")
        return e and e:breed()
    end)
    return ok and breed or nil
end
function M.is_daemonhost(unit, breed)
    return M.is_daemonhost_breed(breed or M.breed(unit))
end
local function native_alive(unit)
    if unit==nil then return false end
    if HEALTH_ALIVE and HEALTH_ALIVE[unit]==true then return true end
    local ok,alive=pcall(function()
        local e=ScriptUnit.has_extension(unit,"health_system")
        return e and e:is_alive()
    end)
    return ok and alive==true
end
local function encounter_started(unit)
    local ok,yes=pcall(function()
        local e=ScriptUnit.has_extension(unit,"boss_system")
        return e and (e._boss_encounter_started == true or e._start_boss_encounter == true)
    end)
    return ok and yes==true
end
local function native_aggro_state(unit)
    local ok,state=pcall(function()
        local bb=BLACKBOARDS and BLACKBOARDS[unit]
        return bb and bb.perception and bb.perception.aggro_state
    end)
    return ok and state or nil
end
-- Pure classifier is also used by regression tests; 'alerted' must never pass.
function M.classify(breed,alive,boss_started,aggro_state)
    if not M.is_daemonhost_breed(breed) then return "other" end
    if alive ~= true then return "dead_or_unknown" end
    if aggro_state=="passive" or aggro_state=="alerted" then return "sleeping_or_alerted" end
    if boss_started==true or aggro_state=="aggroed" then return "active" end
    return "unknown"
end
function M.status(unit,breed)
    local b=breed or M.breed(unit)
    if not M.is_daemonhost_breed(b) then return "other" end
    local state=M.classify(b,native_alive(unit),encounter_started(unit),native_aggro_state(unit))
    return state
end
function M.attackable(unit,breed)
    -- A missing sensor is a hard NO. The target's existence, proximity, tag,
    -- animation or replicated target_unit_id alone NEVER authorizes offense.
    return M.sample(unit,breed)=="active"
end
-- Narrow physical-input protection requires an actual live native contact.
-- Torment's source-spawned aggroed encounter is already active; no event-name
-- or Penance exception for ordinary passive/alerted Daemonhosts.
function M.manual_protected_contact34(unit,breed)
    local state=M.status(unit,breed)
    return state=='sleeping_or_alerted' or state=='unknown'
end
function M.target_allowed(unit,breed)
    return not M.is_daemonhost(unit,breed) or M.attackable(unit,breed)
end
function M.protected(unit,breed)
    return M.is_daemonhost(unit,breed) and not M.attackable(unit,breed)
end
-- HOTFIX12: strict offensive TIER, not merely a soft proximity score.
-- 0 = ordinary opponent, 1 = awakened Daemonhost, -1 = protected and forbidden.
-- Rescue and imminent defense live in the callers and ALWAYS outrank offense.
function M.offensive_tier(unit, breed)
    local b=breed or M.breed(unit)
    if not M.is_daemonhost_breed(b) then return 0 end
    return M.status(unit,b)=="active" and 1 or -1
end
function M.offensive_priority(unit,breed,ordinary_score)
    local tier=M.offensive_tier(unit,breed)
    if tier<0 then return nil end -- not a valid attack candidate
    local score=tonumber(ordinary_score) or 0
    if score<=0 then return 0 end -- preserves native range/geometry/readiness veto
    return tier==1 and math.max(350,score+250) or score
end
function M.prefer_for_offense(candidate_unit, previous_unit, candidate_breed, previous_breed)
    return M.offensive_tier(candidate_unit,candidate_breed) > M.offensive_tier(previous_unit,previous_breed)
end

-- Radial/area-of-effect veto. A dormant or not-yet-confirmed Daemonhost is
-- protected even when absent from the combat threat cache (which happens often).
-- Used only on an actual action proposal; it is NOT an every-frame broadphase.
function M.sleeping_near(center, radius)
    if not center or type(radius)~="number" or radius < 0 then return true end
    local ok, value = pcall(function()
        local origin = center
        if Unit and type(Unit.world_position)=="function" then
            local good,position=pcall(Unit.world_position,center,1)
            if good and position then origin=position end
        end
        if not (origin and origin.x and origin.y and origin.z) then return true end
        local ext=Managers and Managers.state and Managers.state.extension
        local sides=ext and ext:system("side_system")
        local side=sides and sides:get_side_from_name(sides:get_default_player_side_name())
        local enemies=side and side:relation_units("enemy")
        if type(enemies)~="table" then return true end
        local r2=radius*radius
        for i=1,#enemies do
            local e=enemies[i]
            if e and M.is_daemonhost(e) and not M.attackable(e) then
                local livep=Unit and Unit.world_position and Unit.world_position(e,1)
                if not livep then return true end
                local dx,dy,dz=livep.x-origin.x,livep.y-origin.y,livep.z-origin.z
                if dx*dx+dy*dy+dz*dz<=r2 then return true end
            end
        end
        return false
    end)
    return not ok or value==true
end

function M.sample(unit,breed)
    local state=M.status(unit,breed)
    if state=="active" then stats.active=stats.active+1
    elseif state=="sleeping_or_alerted" then stats.passive=stats.passive+1
    elseif state=="unknown" or state=="dead_or_unknown" then stats.unknown=stats.unknown+1
    else stats.not_daemonhost=stats.not_daemonhost+1 end
    if state~=stats.last_state then stats.last_state=state end
    return state
end
-- Torment's native nova deals radial damage at StateEmit.enter (6 m).
-- Scratchpad telegraph_duration_t is a game-world timestamp, not a cooldown.
-- Never turn the mere availability of this boss skill into a dodge request.
function M.nova_threat(unit,action,scratchpad,t,distance,height_difference)
    if action~="warp_nova" or not M.attackable(unit) then return nil end
    distance=tonumber(distance) or math.huge
    if distance>6.25 or distance<=0 or math.abs(tonumber(height_difference) or 0)>3.0 then
        return nil
    end
    if type(scratchpad)~="table" then return nil end
    local deadline=tonumber(scratchpad.telegraph_duration_t)
    local wave=tonumber(scratchpad.wave_index)
    -- AI action timers use gameplay time; Core's main clock is not a substitute.
    local tm=Managers and Managers.time
    if not tm or type(tm.time)~="function" then return nil end
    local ok_game,game_t=pcall(tm.time,tm,"gameplay")
    if not ok_game or type(game_t)~="number" then return nil end
    t=game_t
    -- Three native waves: 2 / 0.75 / 1 second of telegraph. A prior
    -- deadline during the emitting state means the current hit is over.
    if not wave or wave<1 or wave>3 or not deadline then return nil end
    local remaining=deadline-t
    if remaining<=0.015 or remaining>2.05 then return nil end
    return "torment_nova",remaining,"native-torment-nova-telegraph",wave
end

function M.info()
    return string.format("SMART DAEMONHOST policy=%s active_probes=%d passive_probes=%d unknown_probes=%d last=%s (probes, not distinct enemies)",
        M.VERSION,stats.active,stats.passive,stats.unknown,stats.last_state)
end
return M
