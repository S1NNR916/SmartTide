-- Public v1 Smart Family API. The only cross-mod authority for shared state.
-- Individual planners retain their PRIVATE executor state, not global facts.
local M={}
local function now()
    local t=Managers and Managers.time
    if t and type(t.time)=='function' then
        local ok,v=pcall(t.time,t,'main')
        if ok and type(v)=='number' and v==v then return v end
    end
    return 0
end
local function load(core,file)
    local x=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/'..file)
    assert(type(x)=='table' and type(x.new)=='function',file..' factory missing')
    return x
end
function M.install(core)
    if core.smart_api then return core.smart_api end
    local state=load(core,'SmartCombatSharedState').new(now)
    local events=core._smart_shared_events or load(core,'SmartCombatEventBus').new()
    core._smart_shared_events=events
    local context=load(core,'SmartCombatContextProvider').new(core)
    -- P1 REV2 9: shared horde context (announced/approaching/present/ended/expired).
    local horde_mod=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatHordeContext')
    local horde=type(horde_mod)=='table' and type(horde_mod.new)=='function' and horde_mod.new() or nil
    core._smart_horde_context=horde
    if horde and not pcall(horde_mod.install_hooks,core,horde,now) then core._smart_horde_hooks_rev2=false end
    local stats={reads=0,publishes=0,invalidations=0}
    local last_scan=-100
    local api={VERSION='1.2.0-NEXT49',source='SmartCombatCore'}
    function api:time() return core.smart_time end
    function api:runtime() return core.smart_runtime_services end
    function api:begin_family_optional(owner,seconds)
        local runtime=self:runtime()
        local budget=runtime and runtime.budget
        if not budget or type(budget.begin_optional)~='function' then
            return function() return true,'BUDGET_PROVIDER_UNAVAILABLE' end,function() end,'BUDGET_PROVIDER_UNAVAILABLE'
        end
        local stop,token,why=budget:begin_optional(owner,seconds,'family')
        return stop,function() return budget:finish_optional(token) end,why
    end
    -- S03: synchronous optional work uses the existing family token. A
    -- deferred or failed optional comparison must not retain an open scope.
    function api:run_family_optional(owner,seconds,work)
        local stop,finish=self:begin_family_optional(owner,seconds)
        if stop() then finish();return nil end
        local ok,a,b,c,d,e=pcall(work,stop)
        local expired=stop()
        local valid,expired_at_close=finish()
        if not ok then
            stats.optional_errors18=(stats.optional_errors18 or 0)+1
            return nil
        end
        if expired or expired_at_close or valid==false then return nil end
        return a,b,c,d,e
    end
    function api:effectiveness() return core._smart_effectiveness end
    function api:shot_calibration()
        local e=core._smart_effectiveness;return e and e.shots or nil
    end
    function api:lifecycle() return core._smart_action_lifecycle end
    function api:ability_compatibility() return core._smart_ability_compatibility end
    function api:learning() return core.smart_learning end
    function api:learning_impact() return core._smart_learning_impact end
    function api:context(t) return context:get(t) end
    -- HORDE_CONTEXT_ONLY: context for ranking comparable options, never a veto.
    function api:horde_context_rev2(t) return horde and horde:get(t or now()) or nil end
    function api:horde_phase_rev2(t) return horde and horde:phase(t or now()) or 'none' end
    function api:horde_note_pressure_rev2(t,near) if horde then horde:note_pressure(t or now(),near) end end
    -- Fresh native commitment query for existing automatic writers. Unknown
    -- is a conservative new-start veto, never a modification of manual input.
    function api:reload_protection19(unit,cache,lookup,index,raw_pressed,source20)
        if type(core._reload_protection19)~="function" then return true,"reload-owner-unavailable19" end
        local ok,protected,reason=pcall(core._reload_protection19,unit,cache,lookup,index,raw_pressed,source20)
        if not ok then return true,"reload-read-error19" end
        return protected,reason
    end
    function api:forecast_local_player() return context:local_player() end
    function api:forecast_player_labels(player) return context:player_labels(player) end
    function api:forecast_player_build(player,include_talents) return context:player_build(player,include_talents) end
    function api:forecast_player_equipment(player) return context:player_equipment(player) end
    function api:forecast_native(unit,system,method,fresh) return context:read_native(unit,system,method,fresh) end
    function api:forecast_survival(unit) return context:survival(unit) end
    function api:forecast_protection(unit) return context:protection(unit) end
    function api:forecast_ability_vitals(unit,health,toughness) return context:ability_vitals(unit,health,toughness) end
    function api:forecast_health(unit,include_wounds,fresh,include_permanent)
        return context:health(unit,include_wounds,fresh,include_permanent)
    end
    function api:forecast_peril(unit,data) return context:peril(unit,data) end
    function api:forecast_ammo52(unit,fresh) return context:ammo52(unit,fresh) end
    function api:forecast_ability52(unit,method,pool,fresh) return context:ability_resource52(unit,method,pool,fresh) end
    function api:invalidate_resources52(unit) context:invalidate_resources52(unit) end
    function api:forecast_players52()
        local runtime=self:runtime();local team=runtime and runtime.team
        if team and team.players52 then return team:players52() end
        -- Startup before runtime services are installed: do not drop the roster.
        local manager=Managers and Managers.player
        if manager and type(manager.players)=='function' then
            local ok,players=pcall(manager.players,manager)
            if ok and type(players)=='table' then return players end
        end
    end
    function api:forecast_player_owner54(unit)
        local runtime=self:runtime();local team=runtime and runtime.team
        if team and team.owner54 then return team:owner54(unit),true end
        return nil,false
    end
    function api:forecast_player_human(player)
        local runtime=self:runtime()
        local team=runtime and runtime.team
        if team and team.human then return team:human(player),true end
        return nil,false
    end
    function api:forecast_distance(a,b) return context:distance(a,b) end
    function api:invalidate_forecast(unit) context:invalidate_unit(unit) end
    function api:native_read_summary() return context:summary() end
    -- The existing native threat array is exposed through a stable accessor.
    -- Its records are not copied so identity-dependent safety checks are unchanged.
    -- Feature consumers MUST treat them as read-only and check threat_freshness().
    function api:threats() return core._threat_ranked end
    function api:threat_scan_time() return core._last_scan_t end
    function api:local_attack_window14617(records,t)
        local prediction=core.smart_global_threat146
        if prediction and prediction.local_attack_window14617 then
            return prediction.local_attack_window14617(records,t)
        end
    end
    -- The same native scanner serves every controller; this is advisory,
    -- not a second input owner or an alternative fire-admission gate.
    function api:response_advice146(rec,t,validated_context)
        local rt=self:runtime()
        if not rt or not rt.action_advice146 then return 'UNKNOWN','NO_NATIVE_RUNTIME' end
        return rt:action_advice146(rec,t,validated_context)
    end
    -- Typed, stable capability methods. Feature mods never need to know the
    -- layout of SmartCombatRuntimeServices or its private solver internals.
    function api:solver_limits()
        local runtime=self:runtime()
        return runtime and runtime.budget and runtime.budget:solver_limits() or nil
    end
    function api:aim_scan_interval(base,is_disabler)
        local runtime=self:runtime()
        return runtime and runtime.budget and
            runtime.budget:aim_scan_interval(base,is_disabler) or base
    end
    function api:has_risk_planner()
        local runtime=self:runtime()
        return runtime~=nil and runtime.risk~=nil
    end
    function api:risk_prediction(t)
        local runtime=self:runtime()
        return runtime and runtime.risk and runtime:snapshot(t) or nil
    end
    function api:risk_adjust(score,prediction,elapsed,context,score_only)
        local runtime=self:runtime()
        if runtime and runtime.risk and prediction then
            if score_only and runtime.risk.adjust_score_only14617 then
                return runtime.risk.adjust_score_only14617(score,prediction,elapsed)
            end
            return runtime.risk.adjust_score(score,prediction,elapsed,context)
        end
        return score
    end
    function api:guard_can_resume(snapshot_time,native_ack,manual_block,scan_time)
        local runtime=self:runtime()
        if not runtime or not runtime.risk then return false end
        local prediction=runtime:snapshot(snapshot_time)
        return runtime.risk.guard_can_rejoin_attack(prediction,native_ack,
            manual_block,scan_time==runtime.last_scan_t)
    end
    function api:learning_policy(key)
        local runtime=self:runtime()
        return runtime and runtime.validator and runtime.validator:policy(key) or 1
    end
    function api:observe_validation(key,variant,succeeded,evidence)
        local runtime=self:runtime()
        return runtime and runtime.validator and
            runtime.validator:observe(key,variant,succeeded,evidence) or false
    end
    function api:outcome_request(...)
        local runtime=self:runtime()
        return runtime and runtime.outcomes and runtime.outcomes:request(...) or nil
    end
    function api:outcome_resolve(...)
        local runtime=self:runtime()
        if runtime and runtime.outcomes then return runtime.outcomes:resolve(...) end
        return nil
    end
    function api:ability_begin(tx)
        local runtime=self:runtime()
        return runtime and runtime.abilities and runtime.abilities:begin(tx) or nil
    end
    function api:ability_finish(tx,outcome)
        local runtime=self:runtime()
        return runtime and runtime.abilities and runtime.abilities:finish(tx,outcome) or nil
    end
    function api:submit_optional51(owner,key,fn)
        local runtime=self:runtime();local budget=runtime and runtime.budget
        return budget and budget.submit_optional51 and budget:submit_optional51(owner,key,fn) or false
    end
    function api:cancel_optional51(owner,key)
        local runtime=self:runtime();local budget=runtime and runtime.budget
        if budget and budget.cancel_optional51 then budget:cancel_optional51(owner,key) end
    end
    function api:threat_freshness(t)
        t=tonumber(t) or now()
        local scan=tonumber(core._last_scan_t)
        if not scan or scan<0 then return false,nil end
        return t>=scan-.1 and t-scan<=.30,math.max(0,t-scan)
    end
    function api:summary()
        return {version=self.VERSION,state=state:summary(),events=events:summary(),
            api_reads=stats.reads,publishes=stats.publishes,resets=stats.invalidations,native_reads=context:summary()}
    end
    -- Explicit diagnostics are kept out of update and native report callbacks.
    function api:integration_diagnostics()
        local result=self:summary()
        local runtime=self:runtime()
        local budget=runtime and runtime.budget
        local team=runtime and runtime.team
        local damage=core.smart_damage44
        result.optional=budget and budget:optional_summary() or nil
        result.roster=team and team:summary() or nil
        result.report=damage and damage.diagnostics and damage:diagnostics() or nil
        return result
    end
    function api:read(topic,t)
        stats.reads=stats.reads+1
        return state:read(topic,t)
    end
    function api:publish(owner,topic,facts,ttl,t)
        local ok=state:publish(topic,owner,facts,t or now(),ttl)
        if ok then
            stats.publishes=stats.publishes+1
            events:emit(owner,topic,facts)
        end
        return ok
    end
    function api:subscribe(owner,topic,callback)
        return events:subscribe(owner,topic,callback)
    end
    function api:observe_io_ability_effect(effect,amount)
        local feature=type(get_mod)=='function' and get_mod('SmartAbilities')
        if not feature or not feature:is_enabled() then return false end
        return events:emit('InformationOverload','observed_ability_effect',{effect=effect,amount=amount})
    end
    function api:unsubscribe54(owner,topic,callback)
        return events:unsubscribe(owner,topic,callback)
    end
    function api:reset(reason)
        state:reset();events:reset();context:reset();last_scan=-100
        if horde then horde:reset() end
        stats.invalidations=stats.invalidations+1
        if core._smart_action_lifecycle and core._smart_action_lifecycle.reset then
            core._smart_action_lifecycle:reset()
        end
        local runtime=core.smart_runtime_services
        if runtime then
            runtime.last_prediction=nil;runtime.last_scan_t=-100
            if runtime.team and runtime.team.reset then runtime.team:reset() end
            if runtime.budget and runtime.budget.reset then runtime.budget:reset() end
        end
    end
    core.smart_api=api
    events:subscribe('SmartAbilities','observed_ability_effect',function(_,_,facts)
        local consume=core._sa_io_ability_effect
        if consume then consume(facts) end
    end)
    local previous_update=core.update
    -- A stable callback per current budget; queued jobs keep their original
    -- budget even if runtime services are replaced. No callback on idle frames.
    local dispatch_budget,dispatch_callback
    local function dispatch_for(budget)
        if dispatch_budget~=budget then
            dispatch_budget=budget
            dispatch_callback=function(stop)
                events:drain(budget:event_limit(),stop)
                return events:pending51()>0
            end
        end
        return dispatch_callback
    end
    local function post_update(...)

        local scan=tonumber(core._last_scan_t) or -100
        if scan>=0 and scan~=last_scan then
            last_scan=scan
            local ranked=core._threat_ranked
            local summary=core._summary or {}
            api:publish('SmartCombatCore','threats',{
                count=type(ranked)=='table' and #ranked or 0,
                committed=summary.any_committed==true,
                melee_count=tonumber(summary.melee_count) or 0,
                ranged_count=tonumber(summary.ranged_count) or 0,
                scan_t=scan,clear=summary.any_committed==false
            },.30,scan)
        end
        -- Observation bus is non-critical; when under heavy load we process
        -- fewer events, but never throttle native urgent defense/input.
        local runtime=core.smart_runtime_services
        local budget=runtime and runtime.budget
        if dispatch_budget and dispatch_budget~=budget then
            dispatch_budget,dispatch_callback=nil,nil
        end
        if budget and budget.submit_optional51 then
            local queued=true
            local amount
            if events:pending51()>0 then
                queued=budget:submit_optional51('EventBus','dispatch',dispatch_for(budget))
                if not queued then amount=budget.event_limit and budget:event_limit() or 8 end
            end
            budget:drain_optional51()
            if not queued then
                local stop,token=budget:begin_optional('EventBus',.0005)
                events:drain(amount,stop);budget:finish_optional(token)
            end
        else
            local amount=budget and budget.event_limit and budget:event_limit() or 8
            if budget and budget.begin_optional then
                local stop,token=budget:begin_optional('EventBus',.0005)
                events:drain(amount,stop)
                budget:finish_optional(token)
            else
                events:drain(amount,budget and budget.optional_deadline and budget:optional_deadline(.0005))
            end
        end
        return ...
    end
    core.update=function(dt)
        context:begin_frame(true)
        -- Forward the actual return tuple, including nil positions, without
        -- constructing a temporary table on every update.
        if type(previous_update)=='function' then return post_update(previous_update(dt)) end
        return post_update()
    end
    local previous_changed=core.on_game_state_changed
    core.on_game_state_changed=function(...)
        local status,state_name=...
        -- Eagerly invalidate prior unit refs on departure. This is NOT a
        -- transfer of gameplay input or existing timeout policy.
        if status=='exit' and (state_name=='StateGameplay' or state_name=='StateGame') then
            api:reset('scene_exit')
        end
        if type(previous_changed)=='function' then return previous_changed(...) end
    end
    local previous_unload=core.on_unload
    core.on_unload=function(...)
        api:reset('unload')
        if type(previous_unload)=='function' then return previous_unload(...) end
    end
    return api
end
return M
