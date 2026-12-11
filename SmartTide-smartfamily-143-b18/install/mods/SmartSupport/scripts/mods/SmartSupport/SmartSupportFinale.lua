-- HOTFIX82: native terror-event finale analysis; no invented enemy counts.
local M = {}
M.VERSION = 84

-- Every combat mission present in the supplied Darktide 1.13.4 MissionTemplates.
-- The objective identifiers are native and are not inferred from unordered tables.
-- Unknown/variable finales deliberately have a neutral forecast.
local profiles = {
    cm_archives = {kind="hold", objective="objective_cm_archives_absconditum_printing_progress"},
    cm_habs = {kind="variable"},
    cm_raid = {kind="hold", objective="objective_cm_raid_decode_refraction_field"},
    core_research = {kind="hold", objective="objective_core_research_excavation_decode"},
    dm_forge = {kind="defense", objective="objective_dm_forge_survive"},
    dm_propaganda = {kind="defense", objective="objective_dm_propaganda_survive"},
    dm_rise = {kind="defense", objective="objective_dm_rise_survive_two"},
    dm_stockpile = {kind="hold", objective="objective_dm_stockpile_wait_purge"},
    exp_wastes = {kind="variable"},
    fm_armoury = {kind="defense", objective="objective_fm_armoury_survive_final"},
    fm_cargo = {kind="defense", objective="objective_fm_cargo_survive_final"},
    fm_resurgence = {kind="defense", objective="objective_fm_resurgence_survive_end"},
    hm_cartel = {kind="hold", objective="objective_hm_cartel_plant_misinformation_data"},
    hm_complex = {kind="defense", objective="objective_hm_complex_final_event_running"},
    hm_strain = {kind="hold", objective="objective_hm_strain_override_pressure_3"},
    km_enforcer = {kind="boss", objective="objective_km_enforcer_eliminate_target"},
    km_enforcer_twins = {kind="boss", objective="objective_km_enforcer_twins_eliminate_twins"},
    km_heresy = {kind="boss", objective="objective_km_heresy_eliminate_target"},
    km_station = {kind="boss", objective="objective_km_station_eliminate_target"},
    lm_cooling = {kind="hold", objective="objective_lm_cooling_reactor"},
    lm_rails = {kind="hold", objective="objective_lm_rails_collect_cargo"},
    lm_scavenge = {kind="hold", objective="objective_lm_scavenge_send_assets"},
    op_no_mans_land = {kind="hold", objective="objective_op_no_mans_light_flare"},
    op_train = {kind="boss", objective="objective_flash_train_eliminate_target"},
    spillway = {kind="boss", objective="objective_spillway_endevent_eliminate_psyker_boss"},
    -- These are not ordinary PvE finale forecasts; do not reserve crates here.
    hub_ship = {kind="noncombat"},
    om_hub_01 = {kind="noncombat"},
    om_hub_02 = {kind="noncombat"},
    om_basic_combat_01 = {kind="noncombat"},
    tg_shooting_range = {kind="noncombat"},
    prologue = {kind="noncombat"},
    psykhanium = {kind="variable"},
}
M.profiles = profiles

local function safe_require(name)
    if type(require) ~= "function" then return nil end
    local ok, result = pcall(require, name)
    return ok and type(result) == "table" and result or nil
end
local function num(value, otherwise)
    value=tonumber(value)
    if not value or value~=value or value==math.huge or value==-math.huge then return otherwise end
    return value
end

-- Testable projection from native templates. Static mission and wave metadata
-- is read once at join; no terror-event callbacks are executed.
function M.identify(mission, templates, objectives, terror_module, environment)
    local name=tostring(mission or "")
    local native=templates and templates[name]
    local original=profiles[name]
    local p=original and {
        kind=original.kind,objective=original.objective,name=name,known=true,
        pressure=1,objective_verified=false,long_finale=false,
    } or {kind="variable",name=name,known=false,pressure=1,long_finale=false}
    if original and original.objective and native then
        local group=objectives and objectives[native.objectives]
        local entry=group and group.objectives and group.objectives[original.objective]
        if entry then
            p.duration=num(entry.duration,nil)
            if not p.duration and type(entry.duration_by_difficulty)=="table" then
                local challenge=num(environment and environment.initial_challenge,nil)
                    or num(environment and environment.challenge,nil)
                if challenge and challenge>0 then
                    local index=math.min(#entry.duration_by_difficulty,math.max(1,math.floor(challenge)))
                    p.duration=num(entry.duration_by_difficulty[index],nil)
                end
            end
            p.objective_verified=true
        else
            p.kind="variable"
            p.objective=nil
        end
    end
    if terror_module and type(terror_module.analyze)=="function" and native
        and p.kind~="noncombat" then
        p.terror=terror_module.analyze(name,native)
        if type(terror_module.forecast)=="function" then
            p.pressure,p.long_finale=terror_module.forecast(
                p.terror,p.kind,p.duration,environment,"approach")
        end
    end
    return p
end

local function objective_snapshot(finale_objective)
    local names={}
    local remaining=nil
    local state=Managers and Managers.state
    local ext=state and state.extension
    local ok,sys=pcall(function() return ext and ext:system("mission_objective_system") end)
    if not ok or not sys or type(sys.active_objectives)~="function" then return nil,nil end
    local good,active=pcall(sys.active_objectives,sys)
    if not good or type(active)~="table" then return nil,nil end
    for objective in pairs(active) do
        if objective and type(objective.name)=="function" then
            local named,name=pcall(objective.name,objective)
            if named and type(name)=="string" then
                names[name]=true
                if name==finale_objective and type(objective.get_time_left)=="function" then
                    local ok_time,value=pcall(objective.get_time_left,objective)
                    if ok_time then
                        local secs=num(value,nil)
                        if secs and secs>=0 then remaining=secs end
                    end
                end
            end
        end
    end
    return names,remaining
end

local function is_extraction(name)
    return name:find("extract",1,true) or name:find("evac",1,true)
        or name:find("escape",1,true) or name:find("board_transport",1,true)
end

-- completed may only be inferred from an ACTUALLY OBSERVED active finale.
-- A late join during extraction can still be recognized from the active objective.
function M.phase(profile, active, seen_final)
    if not profile or profile.kind=="noncombat" then return "none" end
    -- Missing client objective data is UNKNOWN, never proof that finale has not started.
    if type(active)~="table" then return "unknown" end
    for name,enabled in pairs(active) do
        if enabled and type(name)=="string" and is_extraction(name) then
            return "extraction"
        end
    end
    if not profile.objective or profile.objective_verified~=true then return "unknown" end
    if active[profile.objective] then return "final" end
    if seen_final then return "completed" end
    return "approach"
end

local function get_runtime_environment()
    local context={challenge=nil,initial_challenge=nil,havoc=nil,mutators=nil}
    local state=Managers and Managers.state
    if not state then return context end
    local difficulty=state.difficulty
    if difficulty and type(difficulty.get_challenge)=="function" then
        local ok,value=pcall(difficulty.get_challenge,difficulty)
        if ok then context.challenge=num(value,nil) end
        if type(difficulty.get_initial_challenge)=="function" then
            local initial,entry=pcall(difficulty.get_initial_challenge,difficulty)
            if initial then context.initial_challenge=num(entry,nil) end
        end
    end
    local mutators=state.mutator
    if mutators and type(mutators.all_activated_mutators)=="function" then
        local ok,list=pcall(mutators.all_activated_mutators,mutators)
        if ok and type(list)=="table" then
            context.mutators={}
            for name,instance in pairs(list) do
                if type(name)=="string" and instance then
                    local active=true
                    if type(instance)=="table" and type(instance.is_active)=="function" then
                        local ok_active,val=pcall(instance.is_active,instance)
                        active=ok_active and val==true
                    end
                    if active then context.mutators[name]=true end
                end
            end
        end
    end
    local game_mode=state.game_mode
    if game_mode and type(game_mode.game_mode)=="function" then
        local ok,mode=pcall(game_mode.game_mode,game_mode)
        if ok and mode and type(mode.extension)=="function" then
            local good,extension=pcall(mode.extension,mode,"havoc")
            if good and extension and type(extension.get_current_rank)=="function" then
                local valid,rank=pcall(extension.get_current_rank,extension)
                if valid then context.havoc=num(rank,nil) end
            end
        end
    end
    return context
end
M.runtime_environment=get_runtime_environment

local function environment_key(env)
    local names={}
    for name in pairs(env.mutators or {}) do names[#names+1]=name end
    table.sort(names)
    return tostring(env.challenge or "?").."/"..tostring(env.havoc or "?")
        .."/"..table.concat(names,",")
end

function M.new(terror_module)
    local state={name=nil,session=nil,cached=nil,templates=nil,objectives=nil,
        last_check=-100,last_environment_check=-100,environment_key=nil,
        environment={},phase="unknown",seen_final=false,remaining=nil,
        init_count=0, event_scan_count=0}
    function state:reset()
        self.name=nil;self.session=nil;self.cached=nil
        self.last_check=-100;self.last_environment_check=-100
        self.environment_key=nil;self.environment={}
        self.phase="unknown";self.seen_final=false;self.remaining=nil
    end
    function state:current(t)
        local mgr=Managers and Managers.state and Managers.state.mission
        if not mgr or type(mgr.mission_name)~="function" then return nil end
        local ok,name=pcall(mgr.mission_name,mgr)
        if not ok or type(name)~="string" or name=="" then return nil end
        local sid
        if type(mgr.num_missions_started)=="function" then
            local good,value=pcall(mgr.num_missions_started,mgr)
            if good then sid=value end
        end
        t=num(t,0)
        if self.name~=name or (sid and sid~=self.session) then
            self.name=name
            self.session=sid
            self.phase="unknown";self.seen_final=false;self.remaining=nil
            self.environment=get_runtime_environment()
            self.environment_key=environment_key(self.environment)
            self.templates=self.templates or safe_require("scripts/settings/mission/mission_templates")
            self.objectives=self.objectives or safe_require("scripts/settings/mission_objective/mission_objective_templates")
            local native
            if type(mgr.mission)=="function" then
                local valid,value=pcall(mgr.mission,mgr)
                if valid and type(value)=="table" then native=value end
            end
            native=native or (self.templates and self.templates[name])
            -- Do not create new global game state, and do not mutate native templates.
            self.cached=M.identify(name,{[name]=native},self.objectives,terror_module,self.environment)
            self.init_count=self.init_count+1
            if self.cached and self.cached.terror then self.event_scan_count=self.event_scan_count+1 end
            self.last_check=-100;self.last_environment_check=t
        end
        if t-self.last_check>=2.5 then
            self.last_check=t
            local active,remaining=objective_snapshot(self.cached and self.cached.objective)
            self.remaining=remaining
            if self.cached and self.cached.objective and active[self.cached.objective] then
                self.seen_final=true
            end
            self.phase=M.phase(self.cached,active,self.seen_final)
        end
        if t-self.last_environment_check>=5 then
            self.last_environment_check=t
            local updated=get_runtime_environment()
            local key=environment_key(updated)
            if self.environment_key~=key then
                self.environment=updated
                self.environment_key=key
            end
        end
        local p=self.cached
        if not p then return nil end
        local pressure,long_finale=p.pressure,p.long_finale
        if terror_module and type(terror_module.forecast)=="function" and p.terror then
            pressure,long_finale=terror_module.forecast(
                p.terror,p.kind,p.duration,self.environment,self.phase)
        end
        return {
            name=p.name,kind=p.kind,known=p.known,objective=p.objective,
            objective_verified=p.objective_verified,duration=p.duration,
            remaining=self.phase=="final" and self.remaining or nil,
            phase=self.phase,pressure=pressure,long_finale=long_finale,
            terror=p.terror,challenge=self.environment.challenge,
            havoc=self.environment.havoc,verified=p.terror and p.terror.verified or false,
        }
    end
    return state
end

return M
