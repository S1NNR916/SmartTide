-- Load after DMF registers ALL feature mods; install no competing input hooks.
local M = {}
function M.install(core)
    if core.smart_learning then return core.smart_learning end
    local module = core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatLearningEngine')
    assert(type(module)=='table' and type(module.new)=='function','SmartCombatLearningEngine missing')
    local learning = module.new(core)
    core.smart_learning = learning
    -- NEXT45: fresh evidence epoch, old stores remain untouched and are not loaded.
    core:info("SMARTLEARN45 evidence_epoch=Evidence45 legacy_outcomes=ARCHIVED_NOT_USED native_timing=preserved")
    local ok17,impact17=pcall(function()
        local f=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartLearningImpact')
        return f.new(core)
    end)
    if ok17 then
        learning.impact=impact17;core._smart_learning_impact=impact17
        local previous_flush17=learning.flush
        learning.flush=function(force)
            local result=previous_flush17(force);impact17.tick(false);impact17.flush(force==true);return result
        end
    else core:warning('SMARTLEARN17 impact metrics unavailable: %s',tostring(impact17)) end
    local exporter = core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatLearningExport')

    -- Original block-timing learner retains authority; shared learner only
    -- evaluates confirmed outcomes and provides bounded auxiliary scoring.
    local prior_block = core._v44_note_block_request
    if type(prior_block)=='function' then
        core._v44_note_block_request = function(rec)
            local result = prior_block(rec)
            learning.defense_request(rec,'block')
            return result
        end
    end
    local prior_dodge = core._sd_note_dodge_decision
    if type(prior_dodge)=='function' then
        core._sd_note_dodge_decision = function(rec, decision, t)
            local result = prior_dodge(rec,decision,t)
            if decision == 'dodge-request' or decision == 'dodge-request-preempt'
                or decision == 'critical-retry' or decision == 'rear-W-slide'
                or decision == 'slide-fallback' then
                learning.defense_request(rec,'dodge')
            end
            return result
        end
    end
    -- Failed native blocks can request a slightly earlier block, but never
    -- relax an established safety margin. The original learning model and
    -- attack-family guards remain authoritative.
    local prior_family_bias = core._v44_family_bias
    if type(prior_family_bias) == 'function' then
        core._v44_family_bias = function(rec)
            local base = prior_family_bias(rec)
            if rec then rec._learning_lead17=tonumber(base) or 0 end
            if type(core._smart_setting_get) == 'function'
                and core._smart_setting_get('attack_family_learning') == false then
                if rec then rec._learning_lead17=0 end
                return base
            end
            if not rec then return base end
            local ctx = { family = rec.family or rec.action or rec.name,
                distance = learning.bucket(rec.distance, {2.5, 6}),
                profile_sig = learning.signature(core._sg_current_profile_key) }
            local opinion, count = learning.defensive_block_lead_opinion(ctx)
            if count < 3 or opinion >= 0 then return base end
            local result=math.min(0.045, (tonumber(base) or 0) + math.min(0.003, -opinion * 0.004))
            rec._learning_lead17=result
            return result
        end
    end
    local prior_defense_result = core._defense_learning_observe_result
    core._defense_learning_observe_result = function(attacker,result)
        -- NEXT23: preserve the Defense attribution veto through this existing
        -- adapter. nil retains legacy/no-adapter compatibility; false is an
        -- explicit unmatched/stale/uncommitted observation, never a reward.
        if type(prior_defense_result)=='function' and prior_defense_result(attacker,result)==false then return false end
        learning.defense_result(attacker,result)
    end
    local prior_flush = core._sg_flush_profiles
    if type(prior_flush)=='function' then
        core._sg_flush_profiles = function(force)
            local r = prior_flush(force)
            learning.flush(force == true)
            if force then learning.reset_pending() end
            return r
        end
    end
    local previous_change = core.on_game_state_changed
    core.on_game_state_changed = function(...)
        if type(previous_change)=='function' then previous_change(...) end
        local status, state_name = ...
        if state_name=='StateGameplay' and status=='exit' then
            learning.flush(true)
            learning.reset_pending()
        end
    end
    local previous_unload = core.on_unload
    core.on_unload = function(...)
        learning.flush(true)
        if type(previous_unload)=='function' then previous_unload(...) end
        if learning.impact then learning.impact.mission_end();learning.impact.flush(true) end
    end
    -- HOTFIX16: keep the existing in-mission online models and DMF persistence.
    -- Only the FULL DIAGNOSTIC EXPORT is deferred to a verified quiet Hub.
    -- Export chunks go to the existing console log, never to an extra file.
    local auto={mission_seen=false,pending=0,job=nil,hub_quiet=0,
        stream_clock=0,attempts=0,reason="none",completed=0}
    -- HOTFIX105: the giant SMARTLEARN|PART stream is a diagnostic COPY, not learning.
    -- The six adaptive models still flush to DMF independently in combat,
    -- mission-exit and unload paths above, even when automatic export is OFF.
    local function auto_export_enabled()
        return type(core.get)=="function" and core:get("smartlearn_auto_export")==true
    end
    local function hub_confirmed()
        if core._state_mission_combat==true then return false end
        local managers=rawget(_G,"Managers")
        local gm=managers and managers.state and managers.state.game_mode
        if not gm then return false end
        local ok,result=pcall(function()
            if type(gm.is_social_hub)=="function" and gm:is_social_hub() then return true end
            if type(gm.is_prologue_hub)=="function" and gm:is_prologue_hub() then return true end
            local name=type(gm.game_mode_name)=="function" and gm:game_mode_name() or nil
            return name=="hub" or name=="hub_ship" or name=="hub_singleplay"
                or name=="prologue_hub"
        end)
        if not ok or result~=true then return false end
        local ui=managers and managers.ui
        if ui and type(ui.has_active_view)=="function" then
            local valid,menu=pcall(ui.has_active_view,ui)
            if not valid or menu then return false end
        end
        return true
    end
    local function queue_mission()
        if not auto_export_enabled() then return end
        auto.pending=auto.pending+1
        auto.hub_quiet=0
        auto.attempts=0
        auto.reason="post-mission queued"
        core:info("SMARTLEARN AUTO16 queued missions=%d; persistent DMF models untouched",auto.pending)
    end
    local old_auto_game_change=core.on_game_state_changed
    core.on_game_state_changed=function(...)
        local status,state_name=...
        if state_name=="StateGameplay" and status=="exit" then
            if auto.mission_seen or core._state_mission_combat==true then queue_mission() end
            auto.mission_seen=false
            auto.hub_quiet=0
        end
        local result
        if type(old_auto_game_change)=="function" then result=old_auto_game_change(...) end
        if state_name=="StateGameplay" and status=="exit" and learning.impact then
            learning.impact.mission_end();learning.impact.flush(true)
        end
        return result
    end
    local old_auto_update=core.update
    if type(old_auto_update)=="function" then
        core.update=function(dt)
            if core._state_mission_combat==true then
                if not auto.mission_seen and learning.impact then learning.impact.mission_begin() end
                auto.mission_seen=true
                if auto.job then exporter.abort(core,auto.job,"mission resumed") end
                auto.job=nil
                auto.hub_quiet=0
                auto.stream_clock=0
            end
            local result=old_auto_update(dt)
            -- A user can disable the optional diagnostics mid-stream.
            if not auto_export_enabled() then
                if auto.job then exporter.abort(core,auto.job,"auto export disabled") end
                auto.job=nil;auto.pending=0;auto.hub_quiet=0;auto.stream_clock=0
                return result
            end
            local elapsed=type(dt)=="number" and math.max(0,math.min(dt,0.5)) or 0
            if auto.pending<=0 and not auto.job then return result end
            if not hub_confirmed() then
                auto.hub_quiet=0
                auto.stream_clock=0
                return result
            end
            auto.hub_quiet=auto.hub_quiet+elapsed
            -- Prefer a post-checkpoint report, but do not wait indefinitely for an unavailable model.
            local ready17=true
            if not auto.job and auto.hub_quiet>=5 and auto.hub_quiet<20 then
                local g=type(get_mod)=='function' and get_mod('SmartGraphics')
                if g and type(g.smart_graphics_report17)=='function' then
                    local valid,r=pcall(g.smart_graphics_report17)
                    if valid and type(r)=='table' then ready17=r.export_ready==true end
                end
            end
            if not auto.job and auto.hub_quiet>=5 and auto.attempts<3 and ready17 then
                auto.attempts=auto.attempts+1
                -- Active learning already happened in combat. Force the current
                -- snapshots into DMF memory, then export an inspectable copy.
                learning.flush(true)
                local job,err=exporter.prepare(core,learning,"full","auto-post-mission")
                if job then
                    auto.job=job
                    auto.reason="streaming to console.log"
                    core:info("SMARTLEARN AUTO16 start missions=%d parts=%d bytes=%d",
                        auto.pending,job.count,job.bytes)
                else
                    auto.reason=tostring(err)
                    core:warning("SMARTLEARN AUTO16 preparation failed: %s",auto.reason)
                    auto.hub_quiet=0
                end
            end
            if auto.job then
                auto.stream_clock=auto.stream_clock+elapsed
                if auto.stream_clock>=0.20 then
                    auto.stream_clock=0
                    local ok,done=pcall(exporter.pump,core,auto.job,16)
                    if not ok then
                        exporter.abort(core,auto.job,"stream error")
                        auto.reason=tostring(done)
                        core:warning("SMARTLEARN AUTO16 stream failed: %s",auto.reason)
                        auto.job=nil
                        auto.hub_quiet=0
                    elseif done then
                        core:info("SMARTLEARN AUTO16 complete missions=%d parts=%d",
                            auto.pending,auto.job.count)
                        auto.completed=auto.completed+1
                        auto.reason="completed"
                        auto.job=nil
                        auto.pending=0
                        auto.attempts=0
                        auto.hub_quiet=0
                    end
                end
            end
            return result
        end
    end
    core.smart_learning_auto_export_status=function()
        return {mission_seen=auto.mission_seen,pending=auto.pending,
            streaming=auto.job~=nil,completed=auto.completed,
            reason=auto.reason,hub_quiet=auto.hub_quiet,
            parts=auto.job and auto.job.count or 0,
            next_part=auto.job and auto.job.next_part or 0}
    end
    local old_auto_unload=core.on_unload
    core.on_unload=function(...)
        if auto.job then exporter.abort(core,auto.job,"mod unloaded") end
        if type(old_auto_unload)=="function" then return old_auto_unload(...) end
    end
    core.smart_learning_summary = learning.summary
    core.smart_learning_export = learning.export_data
    if type(core.command)=='function' then
        core:command('smartlearn_export', 'Smart Family: wpisz full lub summary; raport zapisze sie w lokalnym console.log',
            function(mode) exporter.emit(core, learning, mode=='full' and 'full' or 'summary') end)
    end
    core:info('SMARTLEARN 4.7.10.39 enabled: six persistent models, bounded online adaptation, evidence-only learning')
    return learning
end
return M
