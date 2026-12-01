-- Single bootstrap for versioned combat services. No new input or orientation
-- hooks; all consumers share existing SmartCombatCore scanner and witnesses.
local M={}
local function clock(strict)
    local mt=rawget(_G,'Managers')
    mt=mt and mt.time
    if mt and type(mt.time)=='function' then
        local ok,t=pcall(mt.time,mt,'main')
        if ok and type(t)=='number' then return t end
    end
    if strict then return nil end
    return 0
end
local function load(core,name)
    local x=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/'..name)
    assert(type(x)=='table',name..' missing')
    return x
end
function M.install(core)
    if core.smart_runtime_services then return core.smart_runtime_services end
    local threat=load(core,'SmartCombatThreatPrediction')
    if threat.set_time_contract_next21 then threat.set_time_contract_next21(core.smart_time) end
    local risk=load(core,'SmartCombatRiskPlanner')
    local budget=load(core,'SmartCombatPerformanceBudget').new()
    local outcome=load(core,'SmartCombatOutcomeVerifier').new({now=clock})
    local validator=load(core,'SmartCombatLearningValidator').new(core)
    local team=load(core,'SmartCombatTeamAwareness').new(function() return clock(true) end)
    local abilities=core:io_dofile('SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesOutcomeVerifier').new(outcome)
    local services={threat_module=threat,risk=risk,budget=budget,
        outcomes=outcome,validator=validator,team=team,abilities=abilities,
        last_prediction=nil,last_scan_t=-100}
    function services:snapshot(t)
        t=tonumber(t) or clock()
        local scan=tonumber(core._last_scan_t) or -100
        if scan~=self.last_scan_t or t<(self.last_snapshot_t or -100) or t-(self.last_snapshot_t or -100)>0.30 then
            self.last_scan_t=scan
            self.last_snapshot_t=t
            -- Snapshot is unknown if no fresh scan is available: cannot
            -- misclassify a missing replica as proof the area is safe.
            if t<scan or t-scan>0.25 then
                self.last_prediction={uncertain=true,clear=false,count=0}
                -- Do not retain a last-known global specialist as if this
                -- were a current native attack after scanner suspension.
                self.last_global_threat146=nil
                self.last_global_scan146=nil
            else
                self.last_prediction=threat.project(core._threat_ranked,t,16)
                local aim=type(get_mod)=='function' and get_mod('SmartAiming')
                local policy=aim and aim._aim_priority102
                self.last_global_threat146=threat.best_global146(core._threat_ranked,t,policy,16)
                self.last_global_scan146=scan
            end
        end
        return self.last_prediction
    end
    function services:summary()
        local t=clock()
        local scan=tonumber(core._last_scan_t)
        local current=core._active==true and scan and t>=scan and t-scan<=0.25
            and self.last_global_scan146==scan and self.last_global_threat146
        return {schema=1,threat=current and self.last_prediction or {uncertain=true,clear=false},
            global_threat146=current and {
                score=self.last_global_threat146.score,
                tier=self.last_global_threat146.tier,
                zone=self.last_global_threat146.zone,
                reason=self.last_global_threat146.reason,
                evidence='NATIVE_THREAT_CACHE_ONLY'} or {evidence='UNKNOWN'},
            performance=budget:summary(),outcomes=outcome:summary(),
            validation=validator:summary(),team=team:summary(),abilities=abilities:summary()}
    end
    -- Read-only timing arbitration over a single native record; consumers
    -- supply weapon-specific actual legal action clocks, never guessed DPS.
    function services:action_advice146(record,now,context)
        now=tonumber(now) or clock()
        local scan=tonumber(core._last_scan_t)
        if core._active~=true or not scan or now<scan or now-scan>0.25 then
            return 'UNKNOWN','STALE_GLOBAL_SCANNER'
        end
        if not record or not record.unit
            or not core._threat_cache or core._threat_cache[record.unit]~=record then
            return 'UNKNOWN','RECORD_IDENTITY_NOT_CURRENT'
        end
        return threat.response146(record,now,context)
    end
    -- Native scanner is the single source of real attack phase/TTI. Other
    -- modules may read this bridge but cannot mutate its records or own inputs.
    core.smart_global_threat146=threat
    core.smart_runtime_services=services
    if core._smart_effectiveness then
        core._smart_effectiveness.validator=validator
    end
    local original_update=core.update
    local next_hub_checkpoint=clock()+60
    if type(original_update)=='function' then
        core.update=function(dt)
            local t=clock()
            local ranked=core._threat_ranked
            budget:tick(t,dt,type(ranked)=='table' and #ranked or 0)
            local value=original_update(dt)
            -- Never write to disk in combat; one small guarded checkpoint per
            -- minute in a confirmed noncombat hub, plus mandatory exit flush.
            if t>=next_hub_checkpoint and core._state_mission_combat==false then
                next_hub_checkpoint=t+60
                validator:flush(true)
            end
            return value
        end
    end
    local previous_unload=core.on_unload
    core.on_unload=function(...)
        validator:flush(true)
        if type(previous_unload)=='function' then return previous_unload(...) end
    end
    local previous_game_change=core.on_game_state_changed
    core.on_game_state_changed=function(...)
        local status,state_name=...
        if state_name=='StateGameplay' and status=='exit' then
            validator:flush(true)
            outcome:reset()
            team:reset()
            budget:reset()
        end
        if type(previous_game_change)=='function' then return previous_game_change(...) end
    end
    local learning=core.smart_learning
    if learning then
        local old_export=learning.export_data
        if type(old_export)=='function' then
            learning.export_data=function(...)
                local data=old_export(...)
                if type(data)=='table' then
                    data.combat_runtime_services=services:summary()
                    data.combat_validation=validator:export_data()
                end
                return data
            end
        end
        local old_report=learning.attack_report
        if type(old_report)=='function' then
            learning.attack_report=function(victim,attacker,weakspot,damage,result,kind,owner,evidence)
                local value=old_report(victim,attacker,weakspot,damage,result,kind,owner,evidence)
                if not evidence then return value end
                if evidence.enemy and evidence.positive and attacker and owner and attacker~=owner then
                    team:observe(attacker,victim,damage,owner)
                elseif evidence.origin=='AUTO_NATIVE_SWEEP_CORRELATED' then
                    outcome:report('melee',true,'local_native_auto_melee_report')
                end
                -- Ranged success requires the existing native shot/contact model, not a target+time guess.
                return value
            end
        end
    end
    if core.info then core:info('SMARTCOMBAT runtime services: evidence, risk, threats, performance and validation services ready') end
    return services
end
return M
