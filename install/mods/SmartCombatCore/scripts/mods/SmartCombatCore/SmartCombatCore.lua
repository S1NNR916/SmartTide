-- One authority for native input, threats, feature arbitration and lifecycle.
-- Each physically separate feature is REQUIRED; a missing feature is fatal.
local mod = get_mod("SmartCombatCore")
-- P0-09: a DMF mod object can exist while its required installers are incomplete.
-- Invalidate the previous generation before any potentially failing installer.
mod._startup_ready39 = nil
local startup_generation39 = {}
-- R6 live log 2026-12-17: SmartMelee, SmartAbilities, SmartDefense and
-- SmartSupport modules run under this DMF identity. DMF keeps ONE hook per
-- mod and function, whatever its type (dmf hooks.lua create_hook): a later
-- registration of the same type replaces the earlier handler, and one of a
-- different type is dropped. ActionShootHitScan / Pellets / Projectile
-- `_shoot` and DefaultPlayerOrientation.pre_update silently lost a handler
-- (R6); ActionHandler.start_action had a `hook` (ability settlement) and a
-- `hook_safe` (consumable confirmation) owner (R8 audit). Every shared
-- function now gets one DMF `hook` that runs the wrapping handlers in
-- registration order, then the observers, with the original arguments.
-- kind: "hook" (fn(func,...) wraps the next handler) or "hook_safe" (fn(...)).
-- Pass the class by name: the registry key is the class name and method.
-- A re-executed Core file re-registers every owner; DMF replaces the same
-- identity's dispatcher, so the registry starts empty for this generation.
mod._smart_hook_mux_reg146 = nil
function mod._smart_hook_mux146(kind, class, method, key, fn)
    local reg = mod._smart_hook_mux_reg146
    if not reg then reg = {}; mod._smart_hook_mux_reg146 = reg end
    local id = tostring(class) .. "|" .. tostring(method)
    local entry = reg[id]
    if not entry then
        local order, fns, safe_order, safe_fns, warned = {}, {}, {}, {}, {}
        local unpack_r8 = unpack or table.unpack
        local function pack_r8(...) return { n = select("#", ...), ... } end
        entry = { order = order, fns = fns, safe_order = safe_order, safe_fns = safe_fns }
        reg[id] = entry
        mod:hook(class, method, function(func, ...)
            local n = #order
            local function step(i, ...)
                if i > n then return func(...) end
                return fns[order[i]](function(...) return step(i + 1, ...) end, ...)
            end
            if #safe_order == 0 then return step(1, ...) end
            local r = pack_r8(step(1, ...))
            for i = 1, #safe_order do
                local name = safe_order[i]
                local ok, err = pcall(safe_fns[name], ...)
                if not ok and (warned[name] or 0) < 3 then
                    warned[name] = (warned[name] or 0) + 1
                    mod:warning("SMARTHOOKMUX146 %s handler %s: %s", id, tostring(name), tostring(err))
                end
            end
            return unpack_r8(r, 1, r.n)
        end)
    end
    local order, fns = entry.order, entry.fns
    if kind == "hook_safe" then order, fns = entry.safe_order, entry.safe_fns end
    if not fns[key] then order[#order + 1] = key end
    fns[key] = fn
    return true
end
function mod._native_action_context_max39()
    -- The base require wrapper publishes a table to Mods.require_store ONLY
    -- after original_require returns successfully. A partial global alone is
    -- not a native initialization receipt. Do not require or repair the module.
    local constants = rawget(_G, "NetworkConstants")
    local framework = rawget(_G, "Mods")
    local store = type(framework)=="table" and framework.require_store
    local loaded = type(store)=="table" and store["scripts/network_lookup/network_constants"]
    if type(constants)~="table" or type(loaded)~="table" or loaded[#loaded]~=constants then return nil end
    local descriptor = constants.action_context_id
    local maximum = type(descriptor)=="table" and descriptor.max
    if type(maximum)~="number" or maximum~=maximum or maximum==math.huge
        or maximum<1 or maximum%1~=0 then return nil end
    return maximum
end
function mod._startup_provider39()
    local ready=mod._startup_ready39
    if ready~=startup_generation39 or type(ready.api)~="table" or ready.api~=mod._v47_f_api
        or type(ready.gate)~="table" or ready.gate~=mod._v47_f_gate
        or not ready.clock or ready.clock~=mod.smart_time then return nil end
    if type(ready.api.effect_forecast)~="function" or type(ready.api.new)~="function"
        or type(ready.api.capture)~="function" then return nil end
    return ready
end
-- NEXT21 clocks are available before any shared feature installer executes.
local time_next21=mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatTime")
assert(type(time_next21)=="table" and type(time_next21.install)=="function", "SmartCombatTime missing")
time_next21.install(mod)
local trusted91 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartTrustedPlayers")
assert(type(trusted91)=="table" and type(trusted91.install)=="function", "TrustedPlayers91 unavailable")
trusted91.install(mod)
-- One policy, used by every Smart* owner and auto-tagging. Safe if the native
-- boss/blackboard signal cannot be read: an unknown daemonhost remains protected.
mod.smart_emergency58 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartEmergency")
assert(type(mod.smart_emergency58)=="table" and type(mod.smart_emergency58.evaluate)=="function"
    and type(mod.smart_emergency58.assess_pressure)=="function", "HOTFIX58 shared crisis policy unavailable")
mod:info("SMARTEMERGENCY58 shared policy loaded, gameplay safety owners unchanged")
mod:info("HOTFIX140 ELITE loaded core-axis-preflight manual-priority native-commit-veto bounded-F-poll")
mod.smart_tactics141=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatTactics')
assert(type(mod.smart_tactics141)=='table' and
    type(mod.smart_tactics141.melee_score)=='function' and
    type(mod.smart_tactics141.hound_choice)=='function','HOTFIX141 tactics policy missing')
mod.smart_tactics141.time_next21=mod.smart_time
mod:info('HOTFIX141 ELITE INTELLIGENCE loaded native-counterfactual-melee hound-branch claw-economy aim-window')
mod:info('HOTFIX142 REAL ELITE COMBAT loaded native-claw-phase-lock F-ready-economy resource-aware-G')
mod:info('HOTFIX143 ULTIMATE COMBAT MASTERY loaded native-stab-boundary-retarget per-ability-reach-FG')
mod:info('HOTFIX144 REAL COMBAT PERFORMANCE loaded native-action-clock-retarget per-ability-input-atomic-transaction full-FG-seconds')
mod._native_effects_release146='HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL'
mod:info('SMARTNATIVE146 release=HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL build=146_27 config_schema=146 evidence=PRELIVE_UNVERIFIED_CLIENT_NATIVE_EFFECT')
mod.smart_survival14608=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatSurvival')
assert(type(mod.smart_survival14608)=='table' and type(mod.smart_survival14608.select)=='function',
    'HOTFIX146_08 survival policy unavailable')
mod.smart_survival14608.time_next21=mod.smart_time
mod._elite141_stats={melee_first_lethal=0,melee_avoid_late=0,
    hound_escape_requests=0,claw_low_value_skips=0,aim_deadline_downgrades=0,
    selected_native_candidates=0,decision_id=0}
local function show_elite141(reason)
    local m=mod._elite141_stats or {}
    mod:info('SMARTDECISION141 SUMMARY stage=DECISION_ONLY reason=%s id=%d evaluated=%d lethal=%d late=%d hound_escape_requested=%d claw_skipped=%d aim_deadline_downranked=%d native_actions=NOT_MEASURED',
        tostring(reason or 'manual'),m.decision_id or 0,m.selected_native_candidates or 0,
        m.melee_first_lethal or 0,m.melee_avoid_late or 0,m.hound_escape_requests or 0,
        m.claw_low_value_skips or 0,m.aim_deadline_downgrades or 0)
end
if type(mod.command)=='function' then
    mod:command('smart141_status','Show read-only HOTFIX141 decision counts (NOT native confirmations)',
        function() show_elite141('command') end)
end
local until_death24 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatUntilDeath")
assert(type(until_death24) == "table" and type(until_death24.new) == "function", "Until Death native state helper missing")
local fixed_frame24_ok, fixed_frame24 = pcall(require, "scripts/utilities/fixed_frame")
mod.smart_until_death24_policy = until_death24
mod.smart_until_death24 = until_death24.new({
    clock = function()
        if fixed_frame24_ok and fixed_frame24 and fixed_frame24.get_latest_fixed_time then
            local ok, t = pcall(fixed_frame24.get_latest_fixed_time)
            if ok then return t end
        end
        return nil
    end,
    epoch=function()
        local clock=mod.smart_time
        if clock then return clock:generation(),clock:simulation_generation() end
    end,
    buff_extension = function(unit)
        if not ScriptUnit or not ScriptUnit.has_extension then return nil end
        local ok, buff = pcall(ScriptUnit.has_extension, unit, "buff_system")
        return ok and buff or nil
    end,
    on_change = function(state, previous)
        if state.status ~= "unknown" and state.status ~= "absent" then
            mod:info("SMARTUNTILDEATH24 state=%s previous=%s native_template=%s remaining=%s",
                tostring(state.status), tostring(previous or "none"),
                tostring(state.template or "none"), tostring(state.remaining or "unknown"))
        end
    end,
})
mod.daemonhost_policy = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartDaemonhostPolicy")
assert(mod.daemonhost_policy and type(mod.daemonhost_policy.attackable)=="function", "SmartDaemonhostPolicy missing")
if type(mod.command)=="function" then
    mod:command("smartdaemon_status", "Show read-only Daemonhost activation classification", function()
        mod:info("%s", mod.daemonhost_policy.info())
    end)
end
local beast_install=mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartBeastPolicy")
assert(type(beast_install)=="function", "SmartBeastPolicy missing")
mod.beast_policy=beast_install(mod)
local damage44 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence")
damage44.install(mod)
local shared = setmetatable({mod = mod}, {__index = _G})
mod._smart_source_context = shared
local modules = {}
modules["SmartCombatCore"] = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatsAndInput")
modules["SmartDefense"] = mod:io_dofile("SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions")
modules["SmartMelee"] = mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatDecisions")
modules["SmartAbilities"] = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesCombatDecisions")
modules["SmartSupport"] = mod:io_dofile("SmartSupport/scripts/mods/SmartSupport/SmartSupportCombatDecisions")
local schedule = {
    {"SmartCombatCore", 1},
    {"SmartDefense", 2},
    {"SmartCombatCore", 3},
    {"SmartDefense", 4},
    {"SmartMelee", 5},
    {"SmartDefense", 6},
    {"SmartAbilities", 7},
    {"SmartSupport", 8},
    {"SmartCombatCore", 9},
    {"SmartMelee", 10},
    {"SmartCombatCore", 11},
    {"SmartDefense", 12},
    {"SmartMelee", 13},
    {"SmartDefense", 14},
    {"SmartCombatCore", 15},
    {"SmartDefense", 16},
    {"SmartCombatCore", 17},
    {"SmartSupport", 18},
    {"SmartCombatCore", 19},
    {"SmartMelee", 20},
    {"SmartCombatCore", 21},
}
for index, row in ipairs(schedule) do
    local module = modules[row[1]]
    local installer = module and module[row[2]]
    assert(type(installer) == "function", string.format("SmartCombatCore missing feature segment #%d", index))
    installer(shared)
    startup_generation39.segments=index
end

assert(startup_generation39.segments==#schedule and #schedule==21, "SmartCombatCore installer schedule incomplete")

-- Preserve all existing state handlers; only new observation state is cleared.
local previous_beast_state15=mod.on_game_state_changed
mod.on_game_state_changed=function(status,state_name,...)
    -- A summary at gameplay exit resets decision-only counters for the next mission.
    -- Nested GameplayInitStep* transitions are NOT an entire mission exit.
    -- The substring matcher reset these counters hundreds of times during loading.
    if status=='exit' and state_name=='StateGameplay' then
        show_elite141('gameplay_exit')
        local horde_rev2=mod._smart_horde_context
        if horde_rev2 and horde_rev2.summary then
            local h=horde_rev2:summary()
            mod:info('SMARTHORDE_REV2 hooks=%s announced=%d approached=%d present=%d ended=%d expired=%d',
                tostring(mod._smart_horde_hooks_rev2),h.announced or 0,h.approaching or 0,h.present or 0,h.ended or 0,h.expired or 0)
            horde_rev2:reset_stats()
        end
        if mod.smart_damage44 then
            local q=mod.smart_damage44:summary();local c=q.counters
            local shots13=mod._smart_native_shots13 and mod._smart_native_shots13.stats or {}
            mod:info('SMARTDAMAGE44 summary io=%d fallback=%d local=%d melee_correlated=%d melee_client_rpc=%d melee_manual=%d ranged_client_rpc=%d ranged_client_unpaired=%d',c.io_add or 0,c.fallback_add or 0,c.local_enemy_damage or 0,c.melee_correlated or 0,c.melee_correlated_client or 0,c.melee_manual or 0,c.ranged_client_rpc or 0,shots13.client_unpaired143 or 0)
            mod:info('SMARTHIT13_STAGES_R4 hitscan_calls=%d decoded=%d started=%d trace_ours=%d trace_other=%d exec_ours=%d client_skip=%d paired=%d unpaired=%d',
                shots13.hs_calls_r4 or 0,shots13.hs_decoded_r4 or 0,shots13.hs_started_r4 or 0,shots13.hs_trace_ours_r4 or 0,
                shots13.hs_trace_other_r4 or 0,shots13.hs_exec_ours_r4 or 0,shots13.hs_client_skip_r4 or 0,
                shots13.client_paired143 or 0,shots13.client_unpaired143 or 0)
            shots13.client_paired143=nil;shots13.client_unpaired143=nil -- per mission
            shots13.hs_calls_r4=nil;shots13.hs_decoded_r4=nil;shots13.hs_started_r4=nil;shots13.hs_trace_ours_r4=nil
            shots13.hs_trace_other_r4=nil;shots13.hs_exec_ours_r4=nil;shots13.hs_client_skip_r4=nil
            local function damage_line(scope,b)
                mod:info('SMARTDAMAGE44 scope=%s reports=%d reported=%.3f useful=%.3f overkill=%.3f unknown=%.3f shield=%.3f auto_reports=%d auto_useful=%.3f auto_overkill=%.3f auto_unknown=%.3f',scope,
                    b.reports or 0,b.reported or 0,b.useful or 0,b.overkill or 0,b.unknown or 0,b.shield_reported or 0,b.auto_reports or 0,b.auto_useful or 0,b.auto_overkill or 0,b.auto_unknown or 0)
            end
            damage_line('io_personal',q.io_personal)
            local sources={};for source in pairs(q.by_source) do sources[#sources+1]=source end;table.sort(sources)
            for _,source in ipairs(sources) do damage_line(source,q.by_source[source]) end
            local i=q.incidents;mod:info('SMARTDAMAGE44 incidents mutant=%d dog=%d net=%d down=%d dead=%d incoming_reported=%.3f attribution=UNKNOWN',
                i.mutant_charged or 0,i.dog_pounced or 0,i.trapper_netted or 0,i.knocked_down or 0,i.died or 0,q.incoming.reported or 0)
        end
        mod._elite141_stats={melee_first_lethal=0,melee_avoid_late=0,
            hound_escape_requests=0,claw_low_value_skips=0,
            aim_deadline_downgrades=0,selected_native_candidates=0,decision_id=0}
    end
    if status=="enter" and state_name=="StateGameplay" and mod.smart_damage44 then
        mod.smart_damage44:reset()
        mod.smart_damage44:install_hooks()
    end
    if status=="exit" or status=="enter" then
        mod.beast_policy:reset()
        if mod.smart_until_death24 then mod.smart_until_death24:reset() end
    end
    if previous_beast_state15 then return previous_beast_state15(status,state_name,...) end
end

-- SmartCombatCore loads first. Other feature mods exist only after DMF's full
-- registration pass, so initialize the learner on the all-mods-loaded event.
local previous_all_mods_loaded = mod.on_all_mods_loaded
mod.on_all_mods_loaded = function(...)
    if type(previous_all_mods_loaded) == "function" then
        previous_all_mods_loaded(...)
    end
    if mod.smart_damage44 then mod.smart_damage44:install_hooks() end
    -- Preserve the previous SmartDefense handshake checkbox when renaming its
    -- persistent setting ID. In particular, an explicit stored false wins.
    pcall(function()
        local all = Application.user_setting("mods_settings")
        local saved = type(all)=="table" and all.SmartDefense or nil
        if type(saved)=="table" and saved.cooperate_with_sskc ~= nil
            and saved.cooperate_with_smartpet == nil then
            local defense = get_mod("SmartDefense")
            if defense then defense:set("cooperate_with_smartpet",saved.cooperate_with_sskc) end
        end
    end)
    if not mod._defense_learning then
        local ok, err = pcall(function()
            local learning_module = mod:io_dofile("SmartDefense/scripts/mods/SmartDefense/SmartDefenseLearningModel")
            assert(type(learning_module) == "table" and type(learning_module.install) == "function",
                "SmartDefenseLearningModel missing")
            learning_module.install(mod)
        end)
        if not ok then
            mod:error("SmartDefenseLearningModel disabled for this session: %s", tostring(err))
        end
    end
    if not mod.smart_learning then
        local ok, err = pcall(function()
            local bootstrap = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatLearningBootstrap")
            assert(type(bootstrap)=='table' and type(bootstrap.install)=='function',
                "SmartCombatLearningBootstrap missing")
            bootstrap.install(mod)
        end)
        if not ok then mod:error("Smart Family Learning disabled: %s", tostring(err)) end
    end
    -- One shared read-only effectiveness service. It is independent of the
    -- legacy family learner, but uses the same safe state transitions.
    if not mod._smart_effectiveness then
        local ok, err = pcall(function()
            local math_module=mod:io_dofile(
                'SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatEffectiveness')
            local probability_module=mod:io_dofile(
                'SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatHitProbability')
            local telemetry_module=mod:io_dofile(
                'SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatOutcomeTelemetry')
            assert(type(math_module)=='table' and type(math_module.ranged_ttk)=='function')
            assert(type(probability_module)=='table' and type(probability_module.new)=='function')
            assert(type(telemetry_module)=='table' and type(telemetry_module.new)=='function')
            local probability=probability_module.new(mod)
            local telemetry=telemetry_module.new(probability)
            local service={effectiveness=math_module,probability=probability,telemetry=telemetry,impact=mod._smart_learning_impact}
            mod._smart_effectiveness=service
            local learner=mod.smart_learning
            if learner then
                local old_shot=learner.aim_shot
                if type(old_shot)=='function' then
                    learner.aim_shot=function(unit,weapon,distance,zone,armor,family)
                        old_shot(unit,weapon,distance,zone,armor,family)
                        distance=tonumber(distance)
                        if not mod._smart_native_shots13 then telemetry.shot(unit,{feature='SmartAiming',weapon=weapon,
                            distance=distance and (distance<6 and '1' or
                                distance<14 and '2' or distance<28 and '3' or '4') or 'unknown',
                            zone=zone,armor=armor,shape=family,scope='ranged_target'}) end
                    end
                end
                local old_report=learner.attack_report
                if type(old_report)=='function' then
                    learner.attack_report=function(victim,attacker,weakspot,damage,result,kind,owner,evidence)
                        old_report(victim,attacker,weakspot,damage,result,kind,owner,evidence)
                        -- The legacy telemetry has no exact ranged action ID. Native shot model owns ranged evidence.
                        if evidence and evidence.origin=="AUTO_NATIVE_SWEEP_CORRELATED" and evidence.primary then
                            telemetry.report(victim,attacker,weakspot,damage,result,kind,owner)
                        end
                    end
                end
                local old_flush=learner.flush
                if type(old_flush)=='function' then
                    learner.flush=function(force)
                        local r=old_flush(force)
                        probability.flush(force==true)
                        return r
                    end
                end
                local old_export=learner.export_data
                if type(old_export)=='function' then
                    learner.export_data=function()
                        local data=old_export()
                        data.damage_evidence44=mod.smart_damage44 and mod.smart_damage44:summary()
                        data.effectiveness={schema=1,probability=probability.export_data(),
                            telemetry=telemetry.summary(),math_version=math_module.VERSION}
                        return data
                    end
                end
                local old_reset=learner.reset_pending
                if type(old_reset)=='function' then
                    learner.reset_pending=function()
                        old_reset()
                        telemetry.reset()
                    end
                end
            end
        end)
        if not ok then
            mod._smart_effectiveness=nil
            mod:warning('SmartCombat effectiveness unavailable; original solvers preserved: %s',tostring(err))
        end
    end
    -- HOTFIX13 is an additive, separately versioned model. A failed optional
    -- observer must never disable the older melee/defense/effectiveness services.
    local aiming13=get_mod('SmartAiming')
    if mod._smart_effectiveness and not mod._smart_effectiveness.shots
        and aiming13 and type(aiming13._native_shot_context13)=='function' then
        local ok,err=pcall(function()
            local factory=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatShotCalibration')
            local native=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatNativeShotHooks')
            local shots=factory.new(mod)
            local aiming=get_mod('SmartAiming')
            assert(native.install(mod,shots,aiming),'native shot adapter unavailable')
            mod._smart_effectiveness.shots=shots
            mod._smart_effectiveness.probability.estimate_ranged=shots.estimate
            local learner=mod.smart_learning
            if learner then
                local old_flush=learner.flush
                if old_flush then learner.flush=function(force)
                    local result=old_flush(force);shots.flush(force==true);return result
                end end
                local old_export=learner.export_data
                if old_export then learner.export_data=function()
                    local data=old_export()
                    data.effectiveness=data.effectiveness or {}
                    data.effectiveness.shot_calibration=shots.export_data()
                    return data
                end end
                mod.smart_learning_export=learner.export_data
                local old_reset=learner.reset_pending
                if old_reset then learner.reset_pending=function()
                    shots.reset();shots.flush(true)
                    local status=shots.summary()
                    if (status.session_native_shots or 0)~=(mod._smarthit_last_summary13 or 0) then
                        mod._smarthit_last_summary13=status.session_native_shots or 0
                        mod:info('SMARTHIT13 CHECKPOINT cumulative_shots=%d local_complete=%d target_hit=%d target_miss=%d zone_hit=%d unknown=%d calibration_samples=%d contexts=%d auto=%d manual_assisted=%d manual_unassisted=%d server_matched=%d ambiguous=%d',
                            status.native_shots or 0,status.local_complete or 0,status.local_target_hit or 0,
                            status.local_target_miss or 0,status.local_zone_hit or 0,status.unknown or 0,
                            status.calibration_samples or 0,status.contexts or 0,
                            (status.cohort_auto_trigger or 0)+(status.cohort_auto_legacy or 0),
                            status.cohort_manual_assisted or 0,status.cohort_manual_unassisted or 0,
                            status.matched_reports or 0,status.ambiguous_reports or 0)
                    end
                    if mod._smart_native_shots13 then mod._smart_native_shots13.reset() end
                    old_reset()
                end end
            end
            local old_update=mod.update
            local next_tick=0
            mod.update=function(dt,...)
                if old_update then old_update(dt,...) end
                local managers=rawget(_G,'Managers')
                local tm=managers and managers.time
                local ok_t,t=false,nil
                if tm and type(tm.time)=='function' then ok_t,t=pcall(tm.time,tm,'main') end
                -- Do not depend on render FPS for evidence finalization.
                if ok_t and type(t)=='number' and t>=next_tick then
                    next_tick=t+.25;shots.tick()
                end
            end
        end)
        if not ok then mod:warning('SMARTHIT13 optional observer unavailable: %s',tostring(err)) end
    end

    -- The only shared action-lifecycle record belongs to SmartCombatCore.
    -- Feature mods must read it, never install duplicate ActionSweep hooks.
    if not mod._smart_action_lifecycle then
        local ok, err = pcall(function()
            local factory = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatActionLifecycle")
            assert(type(factory) == 'table' and type(factory.new) == 'function', 'missing action lifecycle')
            mod._smart_action_lifecycle = factory.new()
        end)
        if not ok then mod:warning("SMARTCOMBAT action lifecycle unavailable: %s", tostring(err)) end
    end
    -- Classify real F/G activation from native ability templates, not from a
    -- broad weapon_busy boolean or a hand-maintained class whitelist.
    if not mod._smart_ability_compatibility then
        local ok, err = pcall(function()
            local factory=mod:io_dofile(
                "SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatAbilityCompatibility")
            assert(type(factory)=='table' and type(factory.new)=='function', 'ability compatibility missing')
            local player_abilities=require('scripts/settings/ability/player_abilities/player_abilities')
            local templates=require('scripts/settings/ability/ability_templates/ability_templates')
            mod._smart_ability_compatibility=factory.new(player_abilities,templates)
        end)
        if not ok then mod:warning('SMARTCOMBAT ability compatibility unavailable: %s', tostring(err)) end
    end
    -- Named runtime services: one owner; the existing ActionSweep hook can now
    -- attach provenance to observed attacks, with no new native input hooks.
    if not mod.smart_runtime_services then
        local ok, err=pcall(function()
            local bootstrap=mod:io_dofile(
                'SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatRuntimeServices')
            assert(type(bootstrap)=='table' and type(bootstrap.install)=='function',
                'SmartCombatRuntimeServices unavailable')
            bootstrap.install(mod)
        end)
        if not ok then mod:warning('SMARTCOMBAT runtime services fallback: %s',tostring(err)) end
    end
    -- Single SmartCombatCore owner installs two read-only ActionSweep telemetry
    -- hooks. SmartMelee itself never installs input/orientation hooks.
    local telemetry = mod._sms and mod._sms.swing_telemetry
    if telemetry and type(telemetry.install) == "function" and not telemetry.installed then
        local function local_melee_unit()
            local mgr = Managers and Managers.player
            if not mgr or type(mgr.local_player_safe) ~= "function" then return nil end
            local ok, player = pcall(mgr.local_player_safe, mgr, 1)
            if ok and player and not player.__deleted and not player.remote then return player.player_unit end
            local _, unit = mod._registered_targeting_context18()
            return unit
        end
        local function enabled()
            local feature = get_mod("SmartMelee")
            return feature ~= nil and feature:is_enabled()
        end
        local function detailed_telemetry_enabled()
            local feature = get_mod("SmartMelee")
            if not feature or not feature:is_enabled() then return false end
            local ok, value = pcall(feature.get, feature, "smart_melee_swing_telemetry")
            return not ok or value ~= false
        end
        local ok, installed, reason = pcall(telemetry.install, mod,
            local_melee_unit,
            function() return mod._smart_melee_last_intent,mod._smart_melee_pending_intents_next14 end,
            enabled, detailed_telemetry_enabled)
        if not ok or installed ~= true then
            mod:warning("SMARTMELEE ActionSweep telemetry unavailable: %s",
                tostring(ok and reason or installed))
        end
    end
    -- Public, stable Smart Family API for every feature mod. No duplicate
    -- input hooks; transient data resets on scene exit while learning survives.
    if not mod.smart_api then
        local ok, err=pcall(function()
            local factory=mod:io_dofile(
                'SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatFeatureBridge')
            assert(type(factory)=='table' and type(factory.install)=='function',
                'SmartCombatFeatureBridge missing')
            factory.install(mod)
        end)
        if not ok then
            mod:error('SMARTCOMBAT required shared API unavailable: %s',tostring(err))
        end
    end
end

-- Publish only after the entire mod script (including later API hooks) exists.
-- on_all_mods_loaded is a later framework event; the segment-7 API and the
-- optional segment-21 settlement hook, when successfully installed, exists before dependent modules load.
assert(type(mod._v47_f_api)=="table" and type(mod._v47_f_api.effect_forecast)=="function"
    and type(mod._v47_f_api.new)=="function" and type(mod._v47_f_api.capture)=="function"
    and type(mod._v47_f_gate)=="table" and type(mod.smart_time)=="table",
    "SmartCombatCore required discharge provider incomplete")
startup_generation39.api=mod._v47_f_api
startup_generation39.gate=mod._v47_f_gate
startup_generation39.clock=mod.smart_time
local previous_unload39=mod.on_unload
mod.on_unload=function(...)
    mod._startup_ready39=nil
    if previous_unload39 then return previous_unload39(...) end
end
mod._startup_ready39=startup_generation39
mod:info("SMARTCORE_STARTUP39 segments=%d discharge_provider=READY ability_coordinator=%s",startup_generation39.segments,
    mod._sa_install_complete26==true and "READY" or "NOT_READY")
