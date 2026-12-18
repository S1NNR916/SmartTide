-- Responsibility: Read-only runtime catalog, strategic planner initialization and audit diagnostics
-- Refactored from SmartMeleeNativeChainSolver_08.lua, source lines 1108-1254; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._sms.weapon_special_edge_summary(actions)
        local cached = mod._sms.weapon_diag_cache[actions]
        if cached then return cached end
        local special_edges, direct_specials, special_lanes = 0, 0, 0
        local shock_hint = false
        for action_name, action in pairs(actions or {}) do
            if type(action) == "table" then
                local keys = { "special_action", "special_action_hold" }
                for i = 1, #keys do
                    local entries = mod._sms.chain_entries(action, keys[i])
                    special_edges = special_edges + #entries
                    for j = 1, #entries do
                        local target = actions[entries[j].action_name]
                        if type(target) == "table" and _melee_action_direct_damage(target) then direct_specials = direct_specials + 1 end
                    end
                end
                special_lanes = special_lanes + #mod._sms.chain_entries(action, "start_attack_special")
                local desc = mod._sms.action_descriptor(action, action_name)
                if action.activate_special_during_sweep == true
                    or mod._sms._contains_any(desc, { "blunt_shock_active", "shockmaul", "power_maul_p2" }) then
                    shock_hint = true
                end
            end
        end
        local out = { special_edges = special_edges, direct_specials = direct_specials,
            special_lanes = special_lanes, shock_hint = shock_hint }
        mod._sms.weapon_diag_cache[actions] = out
        return out
    end

    -- V4.5.34: all-weapon, live-template decision engine. Kept separate to permit
    -- deterministic mock-based tests and to avoid changing defense/special transactions.
    SmartMeleeDecisionEngine = mod:io_dofile(
        "SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine")
    -- Shared immutable state for the generic and Power Sword plan branches.
    mod._sms.scene18=mod:io_dofile(
        'SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatScene')
    assert(type(mod._sms.scene18)=='table' and
        type(mod._sms.scene18.snapshot)=='function',
        'NEXT18 native melee scene contract unavailable')
    if type(SmartMeleeDecisionEngine) ~= "table" or type(SmartMeleeDecisionEngine.choose) ~= "function" then
        error("SmartDefense: decision engine module missing or invalid")
    end
    mod._sms.decision_engine = SmartMeleeDecisionEngine
    mod._sms.shared_ttk=mod:io_dofile(
        'SmartMelee/scripts/mods/SmartMelee/SmartMeleeTTKPlanner')
    assert(type(mod._sms.shared_ttk)=='table' and
        type(mod._sms.shared_ttk.power_sword_p3)=='table' and
        type(mod._sms.shared_ttk.power_sword_p3.objective)=='function',
        'SmartMeleeTTKPlanner P3 objective unavailable')
    mod._sms.power_sword_ttk=mod._sms.shared_ttk.power_sword_p3
    mod._sms.power_sword_combo27=mod:io_dofile(
        'SmartMelee/scripts/mods/SmartMelee/SmartMeleePowerSwordCombo')
    mod._sms.armor_breakpoints=mod._sms.shared_ttk.armor_breakpoints
    assert(type(mod._sms.armor_breakpoints)=='table' and
        type(mod._sms.armor_breakpoints.score)=='function',
        'SmartMeleeTTKPlanner armor-breakpoint objective unavailable')
    assert(type(mod._sms.shared_ttk)=='table' and type(mod._sms.shared_ttk.objective)=='function',
        'SmartMeleeTTKPlanner missing')
    mod._smart_melee_native_damage_cache = nil
    mod._smart_melee_forward_cache = nil

    -- One-time runtime catalogue audit: technical template IDs, all melee-like action
    -- definitions and missing direction hints. This does not claim animation-asset coverage.
    function mod._sms.audit_melee_catalog_once()
        if mod._smart_melee_catalog_checked then return end
        mod._smart_melee_catalog_checked=true
        local ok,registry=pcall(require,"scripts/settings/equipment/weapon_templates/weapon_templates")
        if not ok or type(registry)~="table" then
            mod:warning("SMARTMELEE COVERAGE catalog=unavailable reason=%s",tostring(registry))
            return
        end
        local templates,attack_actions,known_shapes,without_shape,with_chains=0,0,0,0,0
        local examples={}
        for key,template in pairs(registry) do
            if type(template)=="table" and type(template.actions)=="table" then
                local actions=template.actions
                local damage_count,directions,chains=0,0,0
                for name,a in pairs(actions) do
                    if type(a)=="table" and _melee_action_direct_damage(a) then
                        damage_count=damage_count+1
                        if SmartMeleeDecisionEngine.trajectory(a,name)~="unknown" then
                            directions=directions+1
                        end
                    end
                    if type(a)=="table" and type(a.allowed_chain_actions)=="table" then
                        chains=chains+1
                    end
                end
                -- Distinguish the catalogue of action-bearing melee templates from guns
                -- using the same generic attack type. A generic 'melee' side-bash on a
                -- ranged weapon must not count as a full melee template.
                local keyword_melee=false
                if type(template.keywords)=="table" then
                    for k,v in pairs(template.keywords) do
                        if k=="melee" and v==true or v=="melee" then keyword_melee=true end
                    end
                end
                local name=string.lower(tostring(key))
                local likely_melee=keyword_melee or (damage_count>=2 and chains>=2 and
                    not string.find(name,"lasgun",1,true) and
                    not string.find(name,"autogun",1,true) and
                    not string.find(name,"bolter",1,true) and
                    not string.find(name,"pistol",1,true))
                if likely_melee then
                    templates=templates+1
                    attack_actions=attack_actions+damage_count
                    known_shapes=known_shapes+directions
                    without_shape=without_shape+(damage_count-directions)
                    if chains>0 then with_chains=with_chains+1 end
                    if directions<damage_count and #examples<6 then
                        examples[#examples+1]=tostring(key)
                    end
                end
            end
        end
        mod._smart_melee_catalog_totals={templates=templates,damage_actions=attack_actions,
            shape_hints=known_shapes,without_shape=without_shape,graphs=with_chains}
        mod:info("SMARTMELEE COVERAGE source=runtime-templates templates=%d melee_damage_actions=%d shape_hints=%d unknown_shapes=%d graph_templates=%d examples=%s",
            templates,attack_actions,known_shapes,without_shape,with_chains,table.concat(examples,","))
    end

    function mod._sms.log_engine_summary(reason)
        if (reason=='state-gameplay-exit' or reason=='mod-unload')
            and mod._smart_melee_summary_flushed_next10 then return end
        if reason=='game-state-exit' or reason=='state-gameplay-exit'
            or reason=='mod-unload' then mod._smart_melee_summary_flushed_next10=true end
        local sh=mod._shockmaul61 or {}
        mod:info("SMARTSHOCKMAUL137 [%s] direct_issued=%d native_action_started=%d unconfirmed=%d cancelled=%d pending=%s verification=live-weapon-action-not-hit",
            tostring(reason),sh.direct_issued137 or 0,sh.direct_started137 or 0,
            sh.direct_unconfirmed137 or 0,sh.direct_cancelled137 or 0,
            tostring(mod._smart_melee_shock_pending137~=nil))
        mod:info("SMARTSHOCKMAUL61 [%s] auto_injections=%d native_special_ack=%d unknown_timeout=%d native_maul_hit_reports=%d shock_profile_hits=%d electrocuted_at_hit=%d recent_auto_temporal_hits=%d attribution=temporal_only_not_proven_manual_unknown",
            tostring(reason),sh.auto_inject or 0,sh.native_ack or 0,sh.unconfirmed or 0,
            sh.native_hit_reports or 0,sh.shock_profile_hits or 0,
            sh.electrocuted_on_hit or 0,sh.auto_temporal_hits or 0)
        local p=mod._smart_melee_perf or {}
        local cal=mod._smart_melee_hit_calibration or {}
        local samples,weak,damage,variants=0,0,0,0
        for _,v in pairs(cal) do
            variants=variants+1
            samples=samples+(tonumber(v.count) or 0)
            weak=weak+(tonumber(v.weak) or 0)
            damage=damage+(tonumber(v.damage) or 0)
        end
        mod:info("SMARTMELEE SUMMARY reason=%s plans=%d cpu_mean_ms=%.3f cpu_max_ms=%.3f fallbacks=%d native_budget_denied=%d real_auto_melee_samples=%d observed_weakspot_rate=%.3f observed_hp_damage=%.1f learned_variants=%d",
            tostring(reason),tonumber(p.count) or 0,
            (tonumber(p.count) or 0)>0 and (tonumber(p.sum) or 0)/p.count or 0,
            tonumber(p.max_ms) or 0,tonumber(p.fallbacks) or 0,
            tonumber(mod._smart_melee_native_budget_blocked) or 0,
            math.floor(samples),samples>0 and weak/samples or 0,damage,variants)
        -- REV2 10.1: per-mission reasons why the automatic melee trigger did
        -- not act (previously only via a manual console command). Top 10,
        -- cleared after the once-per-mission flush. Diagnostics only.
        local trigger=mod._melee_trigger23
        if type(trigger)=='table' and type(trigger.blocked)=='table' then
            local function top_rev2(rows,limit)
                local list={}
                for k,v in pairs(rows or {}) do if type(v)=='number' then list[#list+1]={k=tostring(k),v=v} end end
                table.sort(list,function(x,y) if x.v~=y.v then return x.v>y.v end return x.k<y.k end)
                local out={}
                for i=1,math.min(limit,#list) do out[i]=list[i].k..':'..tostring(list[i].v) end
                return #out>0 and table.concat(out,',') or 'none'
            end
            mod:info('SMARTMELEE TRIGGER_DENY_REV2 reason=%s top=%s no_plan=%s',tostring(reason),
                top_rev2(trigger.blocked,10),top_rev2(trigger.plan_reasons142,6))
            if reason~='mod-unload' then trigger.blocked={};trigger.plan_reasons142=nil end
            local refusals=mod._smart_melee_special_refusals_rev2
            local rows={}
            if type(refusals)=='table' then for k,v in pairs(refusals) do if k~='n' then rows[k]=v end end end
            mod:info('SMARTMELEE SPECIAL_REFUSAL_REV2 reason=%s frames_top=%s',tostring(reason),top_rev2(rows,10))
            if reason~='mod-unload' then mod._smart_melee_special_refusals_rev2=nil end
        end
        local services=mod.smart_runtime_services
        local budget=services and services.budget
        local snapshot=budget and budget.optional_summary and budget:optional_summary()
        local function compact42(rows)
            local keys={};for k in pairs(rows or {}) do keys[#keys+1]=k end;table.sort(keys)
            local out={};for _,k in ipairs(keys) do out[#out+1]=k..':'..tostring(rows[k]) end
            return table.concat(out,',')
        end
        local attempts=mod._smart_melee_attempts42 or {}
        local count=attempts.count or 0
        mod:info('SMARTMELEE BUDGET42 reason=%s provider=%s attempts=%d prep_mean_ms=%.3f prep_max_ms=%.3f planner=%s melee_scope=%s shared_scope=%s',
            tostring(reason),snapshot and 'READY' or 'UNAVAILABLE',count,
            count>0 and (attempts.prep_ms or 0)/count or 0,attempts.max_prep_ms or 0,
            compact42(mod._smart_melee_plan_reasons42),
            compact42(snapshot and snapshot.melee_reasons42),compact42(snapshot and snapshot.reasons42))
        -- R11 14: session totals already kept by the shared budget. Long main
        -- frames next to small mod scope times point to engine, renderer, GC
        -- or network (read with the engine stall and Panic lines), not mods.
        local frame_state=budget and budget.summary and budget:summary()
        if frame_state and snapshot then
            local names={};for name in pairs(snapshot.owners or {}) do names[#names+1]=name end
            table.sort(names)
            local rows={}
            for _,name in ipairs(names) do
                local row=snapshot.owners[name]
                rows[#rows+1]=string.format('%s:%d/%.1f/%.2f',name,row.calls or 0,
                    (row.total_s or 0)*1000,(row.max_s or 0)*1000)
            end
            mod:info('SMARTPERF_R11 scope=SESSION frames=%d long_frames_gt37ms=%d tier=%s optional_cpu_owner_calls/total_ms/max_ms=%s shared_cap_ms=3',
                tonumber(frame_state.frames) or 0,tonumber(frame_state.long_frames) or 0,
                tostring(frame_state.tier),table.concat(rows,','))
        end
        local reports=mod._smart_melee_report_stats_next10 or {}
        -- R11 13: the terms add up to local_melee_damage.
        mod:info('SMARTMELEE NATIVE_REPORT next10 local_melee_damage=%d matched_auto=%d auto_collateral=%d manual=%d non_auto_window=%d unmatched=%d attribution=observed-native-start+target+epoch server_effect=UNKNOWN',
            reports.native_owned or 0,reports.matched_auto or 0,reports.matched_auto_collateral_next13 or 0,
            reports.manual_assist_next11 or 0,reports.non_auto_r11 or 0,reports.unmatched or 0)
        local roles=reports.manager_roles143 or {}
        mod:info('SMARTMELEE REPORT_SCOPE143 client_manager=%d host_manager=%d unknown_manager=%d client_rpc_auto=%d attribution=exact_scope+client_recent_exact_contact',
            roles.CLIENT_MANAGER or 0,roles.HOST_MANAGER or 0,roles.UNKNOWN or 0,reports.matched_auto_client143 or 0)
        local reasons=reports.reasons_next11 or {}
        local keys={};for reason in pairs(reasons) do keys[#keys+1]=reason end
        table.sort(keys)
        local details={}
        for _,reason in ipairs(keys) do details[#details+1]=reason..':'..tostring(reasons[reason]) end
        mod:info('SMARTMELEE DAMAGE_ATTRIBUTION_NEXT11 observed_local_damage=%d auto=%d auto_collateral=%d manual_assist=%d non_auto_window=%d unmatched_reasons=%s',
            reports.native_owned or 0,reports.matched_auto or 0,reports.matched_auto_collateral_next13 or 0,
            reports.manual_assist_next11 or 0,reports.non_auto_r11 or 0,table.concat(details,','))
        local ledger=mod._smart_melee_pending_intents_next14
        local pending,observed=0,0
        if type(ledger)=='table' then
            pending=#ledger
            for _,i in ipairs(ledger) do if i.observed==1 then observed=observed+1 end end
        end
        mod:info('SMARTMELEE CORRELATION_NEXT14 confirmed_buffer=%d observed_native_in_buffer=%d auto_primary_reports=%d auto_collateral_reports=%d max_buffer=%d exact_parser_only=true server_effect=UNKNOWN',
            pending,observed,reports.matched_auto or 0,
            reports.matched_auto_collateral_next13 or 0,
            mod._smart_melee_pending_max_next14 or 0)
        local pipeline=mod._sms.pipeline_summary_r3 and mod._sms.pipeline_summary_r3()
        if pipeline then
            local function aggregate(values)
                local keys,out={},{}
                for key in pairs(values) do keys[#keys+1]=key end
                table.sort(keys)
                for _,key in ipairs(keys) do out[#out+1]=key..':'..tostring(values[key]) end
                return table.concat(out,',')
            end
            mod:info('SMARTMELEE PIPELINE_R3 scope=CONTEXT_RESET_INTERVAL counts=EVENTS_NOT_UNIQUE_ACTIONS stages=%s rejected_reasons=%s owned_cancel_reasons=%s',
                aggregate(pipeline.stages),aggregate(pipeline.rejections),aggregate(pipeline.cancels))
            -- R11 13: chain transition writes after the native opening.
            local late=pipeline.late_r11
            if type(late)=='table' and late.n>0 then
                mod:info('SMARTMELEE CHAIN_LATE_R11 writes=%d on_native_frame=%d late_le_100ms=%d late_gt_100ms=%d mean_late=%.3f max_late=%.3f scope=chain_transitions_idle_roots_excluded',
                    late.n,late.on_frame,late.le100,late.gt100,late.sum/late.n,late.max)
            end
        end
        -- DEV33: powered impact-class sweeps whose first-contact blast was priced.
        local blast33=mod._smart_melee_impact_blast_dev33
        if type(blast33)=='table' and blast33.decisions>0 then
            mod:info('SMARTMELEE IMPACT_BLAST_DEV33 decisions=%d primary_close=%d primary_outer=%d secondary_rows=%d extra_armor=%d scope=priced_not_observed',
                blast33.decisions,blast33.primary_close,blast33.primary_outer,blast33.secondary,blast33.extra)
        end
        local tele = mod._sms.swing_telemetry and mod._sms.swing_telemetry.summary()
        if tele then
            mod:info("SMARTMELEE SWEEP native_local=%d contact_count=%d aborted=%d owner_unknown=%d state_waits=%d state_fallbacks=%d",
                tele.local_windows, tele.hits, tele.aborted, tele.unattributed,
                mod._sms_state_waits or 0, mod._sms_state_fallbacks or 0)
            mod:info('SMARTMELEE LOCAL_CONTACT143 calls=%d returns=%d owned_returns=%d route_owned_returns=%d evidence=LOCAL_NATIVE_CALL_NOT_DAMAGE',
                tele.local_contact_calls143 or 0,tele.local_contact_returns143 or 0,
                tele.owned_contact_returns143 or 0,tele.owned_route_contact_returns143 or 0)
            local function counts43(rows)
                local keys,out={},{}
                for key in pairs(rows or {}) do keys[#keys+1]=key end
                table.sort(keys)
                for _,key in ipairs(keys) do out[#out+1]=key..':'..tostring(rows[key]) end
                return table.concat(out,',')
            end
            mod:info('SMARTMELEE CONTACT43 wrappers=%s report_scope=%s',counts43(tele.contact_reasons43),counts43(tele.report_reasons43))
            mod:info('SMARTMELEE TERMINAL43 native_contact_count=%d classifications=%s historical_aborted=COMBINED_CENSOR_NOT_INTERRUPTION',
                tele.observed_contacts43 or 0,counts43(tele.termination43))
            mod:info('SMARTMELEE LOCAL_NATIVE next10 windows=%d contacts=%d unattributed=%d auto_owned_windows=%d server_effect=%s',
                tele.local_native_windows_next10 or 0,
                tele.local_native_contacts_next10 or 0,
                tele.unmatched_native_next10 or 0,
                tele.local_windows or 0,tostring(tele.server_effect_next10 or 'UNKNOWN'))
            -- Bounded per-weapon native sweep evidence, not server damage or planner performance.
            local rows=tele.weapon_rows_r3 or {}
            local weapons={};for name in pairs(rows) do weapons[#weapons+1]=name end;table.sort(weapons)
            for _,name in ipairs(weapons) do
                local r=rows[name]
                mod:info('SMARTMELEE WEAPON_RUNTIME_R3 weapon=%s starts=%d auto_starts=%d manual_starts=%d unknown_starts=%d light=%d heavy=%d special=%d push_follow_up=%d unknown_kind=%d finished=%d auto_finished=%d complete_contacts=%d aborted=%d censored=%d identity_lost=%d replaced=%d invalid_hits=%d finish_unknown=%d auto_aborted=%d unresolved=%d server_damage=UNKNOWN',
                    name,r.starts,r.auto_starts,r.manual_starts,r.unknown_starts,r.light,r.heavy,r.special,r.push_follow_up,r.unknown_kind,r.finished,r.auto_finished,r.complete_contacts,r.aborted,r.censored,r.identity_lost,r.replaced,r.invalid_hits,r.finish_unknown,r.auto_aborted,
                    r.starts-r.finished-r.censored-r.identity_lost-r.replaced)
            end
            local why=tele.reason_counts_next11 or {}
            local keys={}
            for reason in pairs(why) do keys[#keys+1]=reason end
            table.sort(keys)
            local details={}
            for _,reason in ipairs(keys) do
                details[#details+1]=reason..':'..tostring(why[reason])
            end
            mod:info('SMARTMELEE ATTRIBUTION_NEXT11 local_native=%d reason_counts=%s note=PROOF_ONLY_NOT_SERVER_EFFECT',
                tele.local_native_windows_next10 or 0,table.concat(details,','))
        end
    end


end
