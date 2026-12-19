-- Responsibility: Native ActionHandler-gated choice, scoring, bounded fallback and sequences
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 10 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- ETAP 3: Classify an unsuccessful decision from observed evidence rather
    -- than folding root/parser/budget/target failures into one misleading tag.
    -- This is diagnostic ONLY: it never licenses an input or bypasses geometry.
    function mod._sms.decision_fallback_reason146(actions, action_name, ctx, stats)
        ctx=ctx or {}
        local status=ctx.status
        if type(actions)~='table' or type(action_name)~='string'
            or type(actions[action_name])~='table' then
            return 'native-root-unavailable'
        end
        if type(status)~='table' or status.reachable~=true
            or status.structural_los=='HARD_BLOCKED' or status.hard_wall==true then
            return 'target-geometry-or-los-unverified'
        end
        local distance=tonumber(status.distance)
        if not distance or distance~=distance or distance<0
            or distance==math.huge then
            return 'target-distance-unverified'
        end
        local links=actions[action_name].allowed_chain_actions
        local parser=ctx.weapon_template and ctx.weapon_template.action_inputs
        if type(links)~='table' or not next(links) then
            -- Some idle roots are selected via action_input_hierarchy instead;
            -- without a native ActionHandler observation this is UNKNOWN.
            return 'root-chain-unobservable'
        end
        if type(parser)~='table' then return 'native-action-parser-unavailable' end
        local candidate=false
        local parser_found=false
        for key,entries in pairs(links) do
            if type(key)=='string' and type(entries)=='table' and next(entries)~=nil then
                candidate=true
                local setup=parser[key]
                if type(setup)=='table' and type(setup.input_sequence)=='table'
                    and type(setup.input_sequence[1])=='table' then
                    parser_found=true
                end
            end
        end
        if candidate and not parser_found then return 'native-chain-input-unverified' end
        if (tonumber(ctx._native_budget_denied146) or 0)>0 then
            return 'native-budget-denied'
        end
        if stats and stats.budget_stop45 then
            local budget=ctx._planner_budget45
            return budget and budget.reason42 or 'OPTIONAL_EVALUATION_DEFERRED'
        end
        if stats and (stats.evaluation_budget_hit_next15==true
            or stats.attempt_budget_hit_next15==true or stats.truncated==true) then
            return 'planner-budget-truncated-not-no-route'
        end
        if ctx.native_veto_reason16 then
            local native=mod._sms.native16
            local label=native and native.failure(ctx.native_veto_reason16) or 'OTHER_UNKNOWN'
            return 'native-veto:'..label
        end
        if (tonumber(stats and stats.evaluated) or 0)==0 then
            return 'no-legal-root-or-candidate'
        end
        if (tonumber(stats and stats.native) or 0)==0 then
            return 'no-native-damage-evidence'
        end
        return 'no-verified-first-hit'
    end
    local function plan_budget45(start_cpu)
        local api=mod.smart_api
        local stop,close,why
        if api and api.begin_family_optional then stop,close,why=api:begin_family_optional('SmartMelee',.003) end
        local budget45={close=close or function() end,reason42=why}
        budget45.stop=function()
            if budget45.native_exhausted==true then
                budget45.reason42='NATIVE_EVALUATION_QUOTA';return true
            end
            if not stop then budget45.reason42='BUDGET_PROVIDER_UNAVAILABLE';return true end
            local stopped,reason=stop()
            if stopped then budget45.reason42=reason or budget45.reason42 or 'OPTIONAL_EVALUATION_DEFERRED' end
            return stopped
        end
        return budget45
    end
    mod._sms.plan_budget45=plan_budget45
    -- DEV22: one current, conditional phase comparison for the direct
    -- special and ordinary root frontier. This is a forecast, never a new
    -- input owner. Reuse native damage buckets and the existing shared token.
    function mod._sms.phase_root_route23(actions,edge,powered,ctx,state27)
        local budget=ctx and ctx._planner_budget45
        if not budget or budget.stop() or type(actions)~='table' or type(edge)~='table'
            or state27 and type(state27.path)~='table' or edge.source_action~=(state27 and state27.node or ctx.root_action)
            or not ctx.status or not ctx.status.unit or not ctx.targets or not ctx.targets[1] then return nil end
        local action=actions[edge.action_name]
        if not action or action.kind~='sweep' or action.use_charge or edge._sms_charge_level
            or action.activate_special_during_sweep or ctx.combo27 then return nil end
        local timing=mod._sms.action_timing
        local pc=_local_player_ctx_raw()
        local ws=pc and _weapon_state(pc)
        if type(timing)~='table' or not ws or not ws.template or ws.template.actions~=actions
            or type(timing.native_admission146)~='function' or type(timing.fixed_time)~='function' then return nil end
        if ws.action_name~=ctx.root_action and not (ctx.root_action=='action_wield'
            and (ws.action_name==nil or ws.action_name=='none')) then return nil end
        local fixed=timing.fixed_time(ws,ctx.now)
        local first=edge.start_entry or edge.entry
        local key=edge.start_entry and edge.start_chain_key or edge.chain_key
        local expected=edge.start_action or edge.action_name
        if not first or not key or not expected or not fixed then return nil end
        -- Current first input is verified by the native owner, including
        -- actual idle hierarchy and first valid sibling; future windup links
        -- must be a single static supported branch. DEV24 owns other branches.
        local admitted,why=true,nil
        if not state27 or #state27.path==0 then admitted,why=timing.native_admission146(ws,pc,key,expected,fixed) end
        if admitted~=true and not (ctx.ordered_native27 and ctx.root_native_running18) then
            local rejected=admitted==false and (why=='native-base-branch-mismatch' or why=='native-input-rejected')
            return nil,rejected and 'NATIVE_REJECTED' or 'UNKNOWN'
        end
        if budget.stop() then return nil end
        local first_scale=mod._sms.action_time_scale18(ctx,actions[expected],0)
        if type(first_scale)~='number' or first_scale<=0 or first_scale==math.huge then return nil end
        local start=0
        if edge.start_action and not ctx.ordered_native27 then
            local windup=actions[edge.start_action]
            local link=edge.entry
            local links=windup and mod._sms.chain_entries(windup,edge.chain_key) or {}
            if #links~=1 or links[1]~=link or not link or link.condition_func
                or link.running_action_state_requirement or action.action_condition_func then return nil end
            local raw=timing.parser_raw(ws.template,edge.chain_key,pc)
            local chain=link.chain_time
            if type(chain)=='table' then chain=chain[raw] or chain.default end
            if chain==nil then chain=0 end
            if type(chain)~='number' or chain<0 or chain~=chain or chain==math.huge then return nil end
            local upper=link.chain_until
            if type(upper)=='table' then upper=upper[raw] or upper.default end
            if upper~=nil and (type(upper)~='number' or upper<0 or upper~=upper) then return nil end
            local hold=math.max(0,tonumber(edge._sms_charge_hold) or 0)
            local seq=timing.resolve_input_sequence21(ws.template,edge.chain_key,pc)
            local step=seq and seq[1]
            if not step or step.inputs or step.hold_input or step.input~=raw
                or (step.value~=true and step.value~=false) or #seq>2 then return nil end
            if #seq==2 and (seq[2].input~=raw or seq[2].auto_complete~=true or seq[2].value~=false) then return nil end
            local parser_hold=tonumber(step.duration) or 0
            if parser_hold<0 or parser_hold==math.huge or parser_hold~=parser_hold then return nil end
            -- Parser duration is fixed-clock; native chain window is scaled.
            local at=math.max(hold/first_scale,parser_hold)
            if at<chain/first_scale and not (upper and at<=upper/first_scale) then at=chain/first_scale end
            local total=tonumber(windup.total_time)
            if not total or at>=total/first_scale then return nil end
            start=at
        end
        local scale=mod._sms.action_time_scale18(ctx,action,start)
        local arrival27
        if ctx.contact_slot24 or ctx.ordered_native27 then
            local step,exact_scale,exact_start,_,_,arrival=mod._sms.combo_edge_time18(edge,action,ctx,
                state27 or {node=ctx.root_action,path={},elapsed=0,prev_hit_delay=0,contact_slot24=ctx.contact_slot24})
            if not step or type(exact_start)~='number' or type(exact_scale)~='number' or exact_scale<=0 then return nil,'UNKNOWN' end
            start=exact_start;scale=exact_scale;arrival27=arrival
            if ctx.ordered_native27 then
                if ctx.contact_slot24 then
                    if not arrival or not arrival.known then return nil,'UNKNOWN' end
                    local actual=mod._sms.contact_slot_power24(arrival)
                    if powered~=nil and powered~=actual then return nil,'UNKNOWN' end
                    powered=actual
                else
                    if state27 and #state27.path>0 then
                        if ctx.hammer146 then
                            if state27.powered and not state27.special_expiry then return nil,'UNKNOWN' end
                            powered=state27.powered==true and start<state27.special_expiry
                        elseif mod._sms.scoring_powered_m02(ctx) then return nil,'UNKNOWN'
                        else powered=false end
                    else powered=mod._sms.scoring_powered_m02(ctx) end
                end
            end
        end
        if type(scale)~='number' or scale<=0 or scale==math.huge then return nil end
        local impact=tonumber(action.damage_window_start)
        if not impact or impact<0 or impact==math.huge then return nil end
        local health={}
        for i=1,math.min(4,#ctx.targets) do
            local row=ctx.targets[i]
            local hp=row and tonumber(row.native_hp_next18 or row.hp)
            if not hp or hp<=0 or hp==math.huge then return nil end
            health[i]=hp
        end
        local geometry=ctx.status.action_geometry22
        if type(geometry)=='table' and not edge._sms_special_lane and (edge.kind=='light' or edge.kind=='heavy') then
            local proof=geometry[edge.action_name]
            if not proof or proof.action~=action then
                if not ctx.ordered_native27 or not state27 or #state27.path==0
                    or budget.stop() or type(mod._sms.frontier_geometry28)~='function'
                    or mod._sms.frontier_geometry28(ctx.status,ws,pc,ctx.now,action,edge.action_name)~=true then
                    return nil,'UNKNOWN'
                end
            end
        end
        local cache=ctx.phase_root_scalar23 or {};ctx.phase_root_scalar23=cache
        local cachekey=SmartMeleeDecisionEngine.variant_key17(edge,powered)..'|'..tostring(start)..'|'..tostring(scale)
        if ctx.ordered_native27 then
            cachekey=cachekey..'|'..mod._sms.contact_slot_key25(arrival27)..'|'..tostring(edge.source_action)
                ..'|'..tostring(edge.start_action)..'|'..tostring(edge.entry)..'|'..tostring(edge.start_entry)
                ..'|'..mod._sms.route_state_key27(state27)
        end
        if cache[cachekey] then return cache[cachekey] end
        local api={features=mod._sms.action_features,calibration=mod._sms.decision_calibration,
            sticky_contact22=mod._sms.sticky_contact22,forced_primary_abort22=mod._sms.forced_primary_abort22,
            damage=function(a,p,z,t,o) return mod._sms.decision_native_damage(a,p,z,ctx,t,o) end,
            impact_explosion_dev33=function(a,n,t) return mod._sms.impact_explosion_dev33(a,n,t,ctx) end,
            shout_cohort_dev35=function(a,t) return mod._sms.shout_cohort_dev35(a,t,ctx) end,
            native_reach=function(a,template)
                local reach=mod._sms.reach20
                return reach and reach:action(a,template) or nil
            end}
        local pred=SmartMeleeDecisionEngine.project(action,edge.action_name,powered,ctx,api,edge)
        if not pred or not pred.exact or budget.stop() then return nil end
        local contact=start+(tonumber(pred.impact_delay) or impact)/scale
        if ctx.contact_slot24 or ctx.ordered_native27 then
            local enter,exit=mod._sms.contact_window25(action,start,scale,ctx)
            local at=mod._sms.fixed_tick25(start+((tonumber(pred.impact_delay) or impact)
                -(action.action_time_offset or 0))/scale,ctx.fixed_step27,false)
            if not enter or not exit or not at then return nil,'UNKNOWN' end
            contact=math.max(enter,at)
            if contact>exit then return nil,'UNKNOWN' end
        end
        if not mod._sms.edge_safety(edge,action,pred.features,ctx,0,pred,contact) then return nil end
        local result=SmartMeleeDecisionEngine.phase_route_value23(action,pred,contact,scale,health,
            CFG.SMART_MELEE_SOLVER_HORIZON)
        if not result or budget.stop() then return nil end
        result.action_name=edge.action_name
        result.root=edge.source_action
        result.powered=powered==true
        local f=pred.features or {}
        result.attack27=tonumber(f.attack) or 0
        result.aoe27=math.max(tonumber(f.aoe) or 0,(tonumber(f.cleave_attack) or 0)+(tonumber(f.cleave_impact) or 0))
        result.control27=(tonumber(f.impact) or 0)+(tonumber(f.stagger) or 0)*2+(tonumber(f.chain_impact) or 0)
        result.armor27=tonumber(f.armor) or 0;result.reach27=tonumber(f.reach) or 0
        cache[cachekey]=result
        return result
    end

    function mod._sms.phase_root_frontier23(actions,root,powered,ctx)
        local budget=ctx and ctx._planner_budget45
        if not budget or budget.stop() or root~=ctx.root_action then return nil end
        local timing=mod._sms.action_timing
        local pc=_local_player_ctx_raw()
        local ws=pc and _weapon_state(pc)
        if not timing or not ws or not ws.template or ws.template.actions~=actions then return nil end
        local fixed=timing.fixed_time(ws,ctx.now)
        if not fixed then return nil end
        if type(timing.native_root_edges146)~='function' then return nil end
        local edges=timing.native_root_edges146(actions,root,ws,pc,fixed,mod._sms.decision_edges_readonly146)
        if type(edges)~='table' then return nil end
        local best,unknown
        for i=1,#edges do
            if budget.stop() then return nil end
            local e=edges[i]
            if not e._sms_special_lane and (e.kind=='light' or e.kind=='heavy' or e.kind=='push_follow_up') then
                local candidate,reason=mod._sms.phase_root_route23(actions,e,powered,ctx)
                if not candidate then
                    if reason~='NATIVE_REJECTED' then unknown=true end
                elseif not best or (candidate.projected_lethal and
                    (not best.projected_lethal or candidate.projected_lethal<best.projected_lethal))
                    or (not candidate.projected_lethal and not best.projected_lethal and candidate.value>best.value) then
                    best=candidate
                end
            end
        end
        -- A missing ordinary alternative cannot be silently scored as zero.
        return not unknown and best or nil
    end

    function mod._sms.decision_plan(actions, action_name, ctx, runtime_powered, budget45)
        if not ctx or not ctx.status or not ctx.status.unit or not HEALTH_ALIVE[ctx.status.unit]
            or not ctx.status.reachable then
            return nil,mod._sms.decision_fallback_reason146(actions,action_name,ctx)
        end
        local standalone=budget45==nil
        budget45=budget45 or plan_budget45()
        -- R18: the Smart Family budget clock (sub-ms), not 1 ms os.clock.
        local cpu45=mod.smart_time and mod.smart_time.cpu_clock and mod.smart_time.cpu_clock() or (os and os.clock)
        local start_cpu=cpu45 and cpu45()
        ctx._planner_budget45=budget45
        local function finish45(value,reason)
            if standalone then
                ctx._planner_budget45=nil
                if budget45.close()==false then value,reason=nil,'optional-context-retired21' end
            end
            if start_cpu then
                local elapsed=math.max(0,(cpu45()-start_cpu)*1000)
                local perf=mod._smart_melee_total45 or {count=0,sum=0,max_ms=0,over3=0}
                perf.count=perf.count+1;perf.sum=perf.sum+elapsed;perf.max_ms=math.max(perf.max_ms,elapsed)
                if elapsed>3 then perf.over3=perf.over3+1 end
                mod._smart_melee_total45=perf
                if perf.count%200==0 then
                    mod:info('SMARTMELEE45 TOTAL count=%d mean_cpu_ms=%.3f max_cpu_ms=%.3f over3ms=%d',perf.count,perf.sum/perf.count,perf.max_ms,perf.over3)
                end
            end
            return value,reason
        end
        local breed = _breed(ctx.status.unit)
        local weak = breed and breed.hit_zone_weakspot_types or nil
        ctx.head_weakspot = weak and weak.head ~= nil and weak.head ~= "shield" or false
        ctx.target_distance = tonumber(ctx.status.distance) or 99
        ctx.reticle_checked = ctx.status.reticle_checked == true
        ctx.reticle_hit_zone = ctx.status.reticle_hit_zone
        local zone = ctx.reticle_checked and ctx.reticle_hit_zone or nil
        ctx.focus_weakspot_zone = zone and weak and weak[zone] and weak[zone] ~= "shield" and zone or nil
        ctx.forward_extras = mod._sms.decision_forward_extras(ctx.status, ctx.now)
        -- Shared with the FGS wave gate: do not rescan a second time when a
        -- bounded forward candidate snapshot was already built this decision.
        ctx.targets = ctx.targets or mod._sms.decision_targets(ctx.status)
        -- The scoring variant is a separate field. Do not overwrite the live
        -- native slot mode (Transonic passes false here while its slot bit
        -- still selects the Dueller or Slayer graph).
        ctx.scoring_special_active_m02 = runtime_powered == true
        if not mod._sms.is_transonic_mode_template(ctx) then
            ctx.runtime_special_active = runtime_powered == true
        end
        local wave=ctx.powered_resource146
        if wave and wave.class=="WeaponSpecialKillCountCharges" then
            local values={}
            for i,target in ipairs(ctx.targets or {}) do
                values[i]=mod._sms.wave_kill_value146(wave,target.unit)
            end
            ctx.wave_kill_values146=values
        end
        if ctx.hammer146 then
            local facts={}
            for i,target in ipairs(ctx.targets or {}) do
                facts[i]=mod._sms.hammer_contact_target146(target.unit)
            end
            ctx.hammer_targets146=facts
        end
        -- Never let look-ahead treat a finite powered reserve as free infinite DPS.
        -- This is a RESOURCE rule, not an attack-choice whitelist.
        local charges = tonumber(ctx.special_charges)
        local required = math.max(1, tonumber(ctx.special_charge_required) or 1)
        if charges ~= nil and not (wave and wave.class=="WeaponSpecialKillCountCharges")
            and not ctx.unmetered_lane34 then
            local reserve = 0
            if mod._sms.is_mechanicus_power_sword_template(ctx) then
                reserve=(mod._sms.economy19 or mod._sms.policy18).reserve(ctx)
            end
            ctx.special_lane_budget = math.max(ctx.special_lane_committed and 1 or 0,
                math.max(0, math.floor((charges - reserve) / required)))
            if mod._sms.economy19 and mod._sms.is_mechanicus_power_sword_template(ctx) then
                local _,budget=mod._sms.economy19.reserve(ctx);ctx.special_lane_budget=budget
            end
            ctx.special_lane_spend_ok = ctx.special_lane_budget > 0 or ctx.special_lane_committed == true
        end
        local shared_api=mod.smart_api
        local solver_limits=shared_api and shared_api:solver_limits() or nil
        -- Reach is read from native sweep matrices, which are immutable for
        -- one planner call. The same action is projected repeatedly across
        -- combo branches; memoize ONLY within this decision, never by mark
        -- across weapon switches or later runtime frames.
        local reach_snapshot146={}
        local api = {
            depth = solver_limits and solver_limits.depth or 5,
            width = solver_limits and solver_limits.width or 8,
            horizon = solver_limits and solver_limits.horizon or 3.50,
            max_expanded = solver_limits and solver_limits.max_expanded or 125,
            stop45=budget45.stop,
            edges = mod._sms.decision_edges,
            tactical_score_next10=mod._sms.shared_ttk.tactical_score_next10,
            scene_next18=mod._sms.scene18.snapshot,
            immutable_scene38=true,
            sequence_distribution65=true,
            features = mod._sms.action_features,
            immutable_features35 = true, -- action_features is a template/armor/power snapshot
            time = mod._sms.edge_time,
            combo_time18 = (ctx.speed_remaining18 or ctx.contact_slot24 or ctx.ordered_native27) and mod._sms.combo_edge_time18,
            route_input28=mod._sms.route_input28,
            contact_slot_at24=mod._sms.contact_slot_at24,
            contact_slot_power24=mod._sms.contact_slot_power24,
            contact_slot_hit24=mod._sms.contact_slot_hit24,
            fixed_tick25=mod._sms.fixed_tick25,
            contact_window25=mod._sms.contact_window25,
            sticky_settings25=mod._sms.sticky_settings22,
            post_sticky_time22=mod._sms.post_sticky_edge_time22,
            safe = mod._sms.edge_safety,
            variants = mod._sms.decision_charge_variants,
            immutable_variants54 = true, -- pure edge/action/decision context; resource paths excluded in Engine
            recovery = mod._sms.decision_recovery,
            calibration = mod._sms.decision_calibration,
            native_reach = function(action, template)
                local reach=mod._sms.reach20
                if not reach or not template or type(action)~='table' then return nil end
                local prior=reach_snapshot146[action]
                if prior~=nil then return prior~=false and prior or nil end
                local measured=reach:action(action,template)
                if type(measured)~='number' or measured~=measured or measured<=0
                    or measured==math.huge then measured=nil end
                reach_snapshot146[action]=measured or false
                return measured
            end,
            damage = function(action, powered, zone, target, opts)
                return mod._sms.decision_native_damage(action, powered, zone, ctx, target, opts)
            end,
            sticky_contact22 = mod._sms.sticky_contact22,
            forced_primary_abort22 = mod._sms.forced_primary_abort22,
            fling_route_dev32 = mod._sms.fling_route_dev32,
            impact_explosion_dev33 = function(action, action_name, targets)
                return mod._sms.impact_explosion_dev33(action, action_name, targets, ctx)
            end,
            shout_cohort_dev35 = function(action, targets)
                return mod._sms.shout_cohort_dev35(action, targets, ctx)
            end,
        }
        -- R11 4: native stagger of the committed incoming attacker by the
        -- first-damage profile of a sweep. Memoized per action/variant within
        -- this decision only; the attacker and its running action are fixed.
        local interrupt_memo_r11={}
        api.interrupt_stagger_r11=function(action,powered,pred,index)
            local abort=pred and pred.forced_abort22==true or false
            local by_action=interrupt_memo_r11[action]
            if not by_action then by_action={};interrupt_memo_r11[action]=by_action end
            index=index==2 and 2 or index==3 and 3 or 1
            local key=(powered==true and 2 or 1)+(abort and 2 or 0)+4*(index-1)
            local known=by_action[key]
            if known==nil then
                local defense=mod._summary and mod._summary.melee
                known=mod._sms.interrupt_stagger_r11(action,powered,abort,ctx.incoming_unit,defense,index)
                if known==nil then known=0 end
                by_action[key]=known
            end
            if known==0 then return nil end
            return known
        end
        -- R11 7: native sweep victims (volume order, hit mass, aborts) over the
        -- decision's real scene (aimed primary first in slot 1), memoized per
        -- action and powered state as unit -> hit; residual-HP scenes look up
        -- their slot's unit. At most 16 native evaluations per decision and
        -- none once the shared budget is spent.
        local victims_r11,victims_count_r11={},0
        api.secondary_hit_r11=function(action,powered,index,targets)
            local row=type(targets)=='table' and targets[index]
            local unit=type(row)=='table' and row.unit
            if not unit or type(action)~='table' then return nil end
            local by_action=victims_r11[action]
            if not by_action then by_action={};victims_r11[action]=by_action end
            local key=powered==true and 2 or 1
            local known=by_action[key]
            if known==nil then
                known=false
                local scene=ctx.targets
                if type(scene)=='table' and victims_count_r11<16 and not budget45.stop() then
                    victims_count_r11=victims_count_r11+1
                    local slots=mod._sms.sweep_victims_r11(action,powered,scene,ctx.weapon_template)
                    if slots then
                        known={}
                        for slot,hit in pairs(slots) do
                            local victim=scene[slot]
                            if type(victim)=='table' and victim.unit then known[victim.unit]=hit end
                        end
                    end
                end
                by_action[key]=known
            end
            if not known then return nil end
            return known[unit]
        end
        -- MELEE02: source proof for a direct special sweep, memoized per
        -- action within this decision. Block/parry, toggle, special windup,
        -- projectile, utility, activation-during-sweep (owned by the shock
        -- special path) and unknown classes stay outside the Engine.
        local direct_m02={}
        api.direct_special_m02=function(edge,action)
            if type(edge)~='table' or edge.kind~='special' or type(action)~='table'
                or action.kind~='sweep' or ctx.special_lane_committed then return false end
            local known=direct_m02[action]
            if known==nil then
                local rules=mod._sms.weapon_exceptions
                known=not action.activate_special_during_sweep and not action.use_charge
                    and rules and type(rules.native_special_class146)=='function'
                    and rules.native_special_class146(action)=='direct'
                    and mod._sms.special_behavior(edge,action,actions,ctx)=='direct'
                    and not mod._sms.is_shock_maul_direct_special(action,edge,ctx) or false
                direct_m02[action]=known
            end
            return known
        end
        -- MELEE02 (checklist 6): a melee weapon-special hit applies the
        -- equipped native on-hit debuff (pickaxe, P2 sword). The Engine
        -- credits only LATER hits on the same unit inside the native duration;
        -- values come from the live target buffs, memoized for this call.
        local debuff_m02=mod._sms.special_debuff_m02 and mod._sms.special_debuff_m02(ctx)
        if debuff_m02 then
            local unit_factor_m02={}
            api.special_debuff_m02=function(edge,action,index)
                local profile=type(action)=='table' and action.kind=='sweep' and action.damage_profile
                local row=type(profile)=='table' and profile.weapon_special==true
                    and type(edge)=='table' and ctx.targets and ctx.targets[index]
                local unit=row and row.unit
                if not unit then return nil end
                if debuff_m02.per_action then return 'per_action',debuff_m02.duration end
                local factor=unit_factor_m02[unit]
                if factor==nil then factor=debuff_m02.factor(unit) or false;unit_factor_m02[unit]=factor end
                if not factor then return nil end
                return factor,debuff_m02.duration
            end
            if debuff_m02.per_action then
                -- Two native damage evaluations per zone; bounded to eight
                -- distinct (unit, action, powered) ratios per decision and
                -- skipped when the shared planner budget is spent.
                local scale_memo_m02,scale_count_m02={},0
                api.debuff_scale_m02=function(action,powered,index)
                    local row=ctx.targets and ctx.targets[index]
                    local unit=row and row.unit
                    if not unit or type(action)~='table' then return nil end
                    local per=scale_memo_m02[unit]
                    if not per then per={};scale_memo_m02[unit]=per end
                    local slot=per[action]
                    if not slot then slot={};per[action]=slot end
                    local key=powered==true and 2 or 1
                    local value=slot[key]
                    if value==nil then
                        value=false
                        if scale_count_m02<8 and not budget45.stop() then
                            scale_count_m02=scale_count_m02+1
                            value=debuff_m02.action_scale(action,powered,unit,row,ctx) or false
                        end
                        slot[key]=value
                    end
                    return value or nil
                end
            end
        end
        local timing146=mod._sms.action_timing
        if timing146 and timing146.native_condition146 then
            local pc146=_local_player_ctx_raw()
            local ws146=pc146 and _weapon_state and _weapon_state(pc146) or nil
            if ws146 and ws146.template and ws146.template.actions==actions then
                local fixed_t=timing146.fixed_time(ws146,ctx.now)
                -- Query native root action once per decision. Never score a
                -- windup that ActionHandler would replace on start_attack.
                if timing146.native_root_edges146 then
                    local original_edges146=api.edges
                    api.root_edges=function(graph,node)
                        return timing146.native_root_edges146(graph,node,ws146,pc146,fixed_t,original_edges146)
                    end
                end
                api.root_condition=function(edge,action)
                    local start146=edge.start_action and actions[edge.start_action]
                    if start146 and timing146.native_condition146(ws146,pc146,start146,fixed_t)==false then return false end
                    if timing146.native_admission146 and (not ws146.action_name or
                        ws146.action_name=='none' or ws146.action_name=='action_wield') then
                        local lane=edge._sms_special_lane and 'start_attack_special' or 'start_attack'
                        if edge.start_action and (edge.kind=='heavy' or edge.kind=='light') then
                            local admitted=timing146.native_admission146(ws146,pc146,lane,edge.start_action,fixed_t)
                            -- nil means no native handler is exposed; never treat
                            -- missing instrumentation as an invented rejection.
                            if admitted==false then return false end
                        end
                        -- MELEE02: the exact special sweep at the input boundary
                        -- (idle base hierarchy, or the running wield chain).
                        if edge.kind=='special' and not edge.start_action then
                            local admitted=timing146.native_admission146(ws146,pc146,
                                edge.chain_key or 'special_action',edge.action_name,fixed_t)
                            if admitted==false then return false end
                        end
                    end
                    -- An intermediate windup may change the scalar condition of
                    -- its eventual sweep; the ordered resolver handles it there.
                    if ctx.ordered_native27 and edge.start_action then return true end
                    return timing146.native_condition146(ws146,pc146,action,fixed_t)
                end
            end
        end
        -- NEXT22: restrict only the first normal action to this primary's
        -- source-legal native geometry. Subsequent combo geometry remains a
        -- forecast and is revalidated after each actual native transition.
        local root_geometry22=ctx.status and ctx.status.action_geometry22
        if type(root_geometry22)=='table' then
            local native_root_condition22=api.root_condition
            local special_geometry_m02={}
            api.root_condition=function(edge,action)
                if (edge.kind=='light' or edge.kind=='heavy') and not edge._sms_special_lane then
                    local proof=root_geometry22[edge.action_name]
                    if not proof or proof.action~=action then return false end
                elseif edge.kind=='special' then
                    -- MELEE02: the direct special root must cover the same
                    -- selected primary; no wider reach, no second selector.
                    local known=special_geometry_m02[action]
                    if known==nil then
                        local pc=_local_player_ctx_raw()
                        local ws=pc and _weapon_state and _weapon_state(pc)
                        known=ws and type(mod._sms.direct_root_geometry_m02)=='function'
                            and mod._sms.direct_root_geometry_m02(ctx.status,ws,pc,ctx.now,action,edge.action_name)~=nil
                            or false
                        special_geometry_m02[action]=known
                    end
                    if not known then return false end
                end
                if native_root_condition22 then return native_root_condition22(edge,action) end
                return true
            end
        end
        -- Shared risk correction is bounded and cannot legalize an illegal edge.
        if shared_api and shared_api:has_risk_planner() then
            local prediction=shared_api:risk_prediction(ctx.now)
            api.risk_adjustment=function(state,context,score)
                return shared_api:risk_adjust(score,prediction,state.elapsed,context,true)
            end
        end
        -- HOTFIX137: keep the shared risk planner and add a tiny Rager-only
        -- first-contact preference after legal native edge checks.
        if ctx.rager137 and mod._sms.contact_threat137 then
            local original_risk_adjustment = api.risk_adjustment
            api.risk_adjustment = function(state, context, score)
                if original_risk_adjustment then
                    local adjusted = original_risk_adjustment(state, context, score)
                    if type(adjusted) == 'number' then score = adjusted end
                end
                return mod._sms.contact_threat137.adjust_melee_score137(score, context, state, actions)
            end
        end
        if mod._sms.armor_breakpoints then
            api.armor_breakpoint=function(state,context)
                return mod._sms.armor_breakpoints.score(state,context)
            end
        end
        local effectiveness=(mod.smart_api and mod.smart_api:effectiveness())
        local global_ttk_allowed=not shared_api or shared_api:learning_policy(
            'melee:'..tostring(ctx.template_name)..'|armor:'..tostring(ctx.armor_type or 'unknown'))~=0
        if effectiveness and global_ttk_allowed and mod._sms.mechanism_enabled('smart_melee_global_ttk')
            and mod._sms.shared_ttk.should_track(ctx) then
            api.sequence_objective=function(state,context,dps,control_score)
                return mod._sms.shared_ttk.objective(state,context,dps,control_score,
                    effectiveness.effectiveness)
            end
        end
        if mod._sms.power_sword_ttk.should_track(ctx) then
            api.power_sword_objective=mod._sms.power_sword_ttk.objective
            if mod._sms.economy19 then
                ctx.resource_projection19=true
                api.resource_cost19=mod._sms.economy19.cost
                api.resource_admit19=mod._sms.economy19.admit
            end
        end
        if ctx.powered_resource146 then api.project_special_balance146=mod._sms.project_special_balance146 end
        if ctx.powered_resource146 and ctx.powered_resource146.cooldown then
            api.project_cooldown146=mod._sms.project_cooldown146
        end
        if ctx.wave_kill_values146 then api.project_wave146=mod._sms.project_wave146 end
        if ctx.hammer_targets146 then api.project_hammer146=mod._sms.project_hammer146 end
        local impact17=mod.smart_learning and mod.smart_learning.impact
        local sample17=impact17 and (tonumber(ctx.now) or 0)>=(mod._impact_melee_next17 or -100)
        if sample17 then mod._impact_melee_next17=(tonumber(ctx.now) or 0)+(ctx.combo27 and 4 or 1) end
        local native_prior17=sample17 and {} or nil
        local changed17=false
        local function clone_prediction17(pred)
            if not pred then return false end
            local c={};for k,v in pairs(pred) do c[k]=v end
            if pred.target_damage then c.target_damage={};for k,v in pairs(pred.target_damage) do c.target_damage[k]=v end end
            -- Only sampled shadow predictions need isolation from the
            -- calibrated primary variance; ordinary decisions allocate no copy.
            if pred.target_variance_next18 then c.target_variance_next18={};for k,v in pairs(pred.target_variance_next18) do c.target_variance_next18[k]=v end end
            return c
        end
        api.project = function(action, name, powered, context, edge)
            local effective_ctx=context or ctx
            local predicted = SmartMeleeDecisionEngine.project(action, name, powered, effective_ctx, api, edge)
            if native_prior17 then
                local scene=native_prior17[effective_ctx]
                if not scene then scene={};native_prior17[effective_ctx]=scene end
                scene[SmartMeleeDecisionEngine.variant_key17(edge,powered)]=clone_prediction17(predicted)
            end
            local expected17=predicted and predicted.expected
            local learn = mod.smart_learning
            local feedback22=mod._smart_outcomes22
            local new_feedback22=feedback22 and feedback22:active()
            if predicted and predicted.exact and learn and predicted.expected and not new_feedback22 then
                local lctx = { weapon = effective_ctx.template_name, armor = effective_ctx.armor_type,
                    distance = learn.bucket(effective_ctx.target_distance or (effective_ctx.targets and effective_ctx.targets[1] and effective_ctx.targets[1].distance), {2,3,5,8}),
                    shape = predicted.shape }
                local factor = learn.adjust('SmartMelee', lctx, name, 1, 0.08)
                if factor ~= 1 then
                    predicted.expected = predicted.expected * factor
                    predicted.primary = predicted.primary and predicted.primary * factor or nil
                    if predicted.target_damage then
                        for target_i, amount in pairs(predicted.target_damage) do
                            predicted.target_damage[target_i] = amount * factor
                        end
                    end
                end
            end
            if effectiveness and mod._sms.mechanism_enabled('smart_melee_global_ttk')
                and predicted and predicted.exact and not new_feedback22 then
                mod._sms.shared_ttk.adjust_prediction(predicted,effective_ctx,effectiveness.probability)
            end
            if new_feedback22 and predicted and predicted.exact then
                local valid22,value22=pcall(feedback22.apply_melee,feedback22,effective_ctx,edge,powered,predicted,
                    SmartMeleeDecisionEngine.expected_effective_damage_next15)
                if valid22 and value22 then predicted=value22 end
            end
            if predicted and expected17 and (math.abs(predicted.expected-expected17)>1e-8
                or predicted._outcome22 and predicted._outcome22.correction_applied) then changed17=true end
            return predicted
        end
        -- Outcome score is applied AFTER all native legality, resource,
        -- armor, TTK, and shared safety gates; it owns no input or timing.
        if mod.smart_tactics141 then
            api.outcome_adjust141=function(state,context,score)
                return mod.smart_tactics141.melee_score(score,context,state)
            end
        end
        if ctx.contact_slot24 and ctx.committed_sweep23 and not budget45.stop() then
            ctx.committed_forecast25=SmartMeleeDecisionEngine.committed_forecast25(actions,ctx,api)
        end
        local choose=SmartMeleeDecisionEngine.choose
        local combo27=mod._sms.power_sword_combo27
        if combo27 and combo27.matches(ctx) and mod._sms.power_charge26 and mod._sms.economy19 then
            choose=combo27.choose
            api.variants=function(edge,action,context,state)
                return combo27.variants(edge,context,mod._sms.power_charge26.candidates,mod._sms.economy19,state)
            end
            api.immutable_variants54=false
            ctx.combo27=true
        end
        local ok, choice, stats = pcall(choose, actions, action_name, ctx, api)
        if ok and type(stats)=="table" and stats.budget_stop45 then
            mod._smart_melee_budget_stops45=(mod._smart_melee_budget_stops45 or 0)+1
        end
        if start_cpu then
            local elapsed_ms = math.max(0, (cpu45() - start_cpu) * 1000)
            local perf = mod._smart_melee_perf or {count=0,sum=0,max_ms=0,fallbacks=0}
            perf.count=perf.count+1
            perf.sum=perf.sum+elapsed_ms
            perf.max_ms=math.max(perf.max_ms, elapsed_ms)
            if not choice then perf.fallbacks=perf.fallbacks+1 end
            mod._smart_melee_perf=perf
            if perf.count%200==0 then
                mod:info("SMARTMELEE PERF plans=%d mean_cpu_ms=%.3f max_cpu_ms=%.3f fallback=%d budget_denied=%d cooperative_stops=%d",
                    perf.count,perf.sum/perf.count,perf.max_ms,perf.fallbacks,
                    tonumber(mod._smart_melee_native_budget_blocked) or 0,tonumber(mod._smart_melee_budget_stops45) or 0)
            end
        end
        if not ok then
            if ctx.now >= (tonumber(mod._smart_melee_engine_error_next_t) or 0) then
                mod._smart_melee_engine_error_next_t = ctx.now + 30
                mod:warning("SMARTMELEE ENGINE fallback reason=%s", tostring(choice))
            end
            return finish45(nil,'decision-engine-error')
        end
        if not choice then
            local reason146=mod._sms.decision_fallback_reason146(actions,action_name,ctx,stats)
            local reasons146=mod._smart_melee_fallback_reasons146 or {}
            reasons146[reason146]=(reasons146[reason146] or 0)+1
            mod._smart_melee_fallback_reasons146=reasons146
            if type(get_mod)=='function' then
                local aim=get_mod('SmartAiming')
                if aim and type(aim._live_event146)=='function' then
                    aim._live_event146('FIRST_HIT_UNVERIFIED','native_zero_value',ctx.now)
                end
            end
            if ctx.now >= (tonumber(mod._smart_melee_engine_fallback_next_t) or 0) then
                mod._smart_melee_engine_fallback_next_t = ctx.now + 18
                mod:info("SMARTMELEE ENGINE fallback template=%s target=%s evaluated=%d native=%d denied=%d reason=%s",
                    tostring(ctx.template_name or "-"), tostring(ctx.status and ctx.status.name or "-"),
                    tonumber(stats and stats.evaluated) or 0, tonumber(stats and stats.native) or 0,
                    tonumber(ctx._native_budget_denied146) or 0,reason146)
            end
            return finish45(nil,reason146)
        end
        if type(get_mod)=='function' then
            local aim=get_mod('SmartAiming')
            if aim and type(aim._live_event146)=='function' then
                aim._live_event146('COMBO_SELECTED','native_planner_only',ctx.now)
            end
        end
        -- Diagnostic accounting is DECISION-only. An input pulse or a real
        -- hit must be verified by the existing independent native hooks.
        if mod._elite141_stats and choice.outcome_reason141 then
            local m=mod._elite141_stats
            m.selected_native_candidates=(m.selected_native_candidates or 0)+1
            local reason=choice.outcome_reason141
            if reason=='first-contact-lethal' then
                m.melee_first_lethal=(m.melee_first_lethal or 0)+1
            elseif reason=='enemy-hits-before-our-first-impact' then
                m.melee_avoid_late=(m.melee_avoid_late or 0)+1
            end
            if reason=='first-contact-lethal'
                and (tonumber(ctx.now) or 0)>=(mod._elite141_next_detail_t or 0) then
                mod._elite141_next_detail_t=(tonumber(ctx.now) or 0)+3.0
                m.decision_id=(m.decision_id or 0)+1
                mod:info('SMARTDECISION141 id=%d stage=DECISION owner=SmartMelee weapon=%s action=%s first_impact=%.3f incoming_tti=%.3f reason=%s native_action=UNCONFIRMED',
                    m.decision_id,tostring(ctx.template_name or '-'),
                    tostring(choice.first and choice.first.action_name or '-'),
                    tonumber(choice.first_impact_t141) or -1,
                    tonumber(ctx.imminent_tti) or -1,reason)
            end
        end
        -- Never spend a second budget on a shadow search; no comparison is
        -- required when the corrections did not change a projection.
        if sample17 and changed17 and not budget45.stop() then
            mod._impact_melee_next17=(tonumber(ctx.now) or 0)+(ctx.combo27 and 4 or 1)
            local shadow={};for k,v in pairs(api) do shadow[k]=v end
            local missing17=false
            shadow.project=function(action,name,powered,context,edge)
                local scene=native_prior17[context or ctx]
                local p=scene and scene[SmartMeleeDecisionEngine.variant_key17(edge,powered)]
                if p==nil then missing17=true;return nil end
                return p
            end
            local clock17=mod.smart_time and mod.smart_time.cpu_clock and mod.smart_time.cpu_clock() or (os and os.clock)
            local cpu17=clock17 and clock17()
            local safe17=shadow.safe
            shadow.safe=function(...)
                if budget45.stop() or cpu17 and clock17()-cpu17>.002 then missing17=true;return false end
                return safe17(...)
            end
            local valid17,before17=pcall(choose,actions,action_name,ctx,shadow)
            if valid17 and before17 and not missing17 and not budget45.stop() then
                local function sequence17(c)
                    local out={};for _,e in ipairs(c.sequence or {}) do
                        out[#out+1]=tostring(e.action_name)..':'..tostring(e._sms_charge_hold or 0)..':'..tostring(e._sms_special_lane==true)
                    end
                    return table.concat(out,'>')
                end
                choice._impact17={before=sequence17(before17),after=sequence17(choice),
                    applied=changed17,before_ttk=before17.target_ttk,after_ttk=choice.target_ttk}
                impact17.compare('SmartMelee',ctx.status.unit,choice._impact17.before,choice._impact17.after,
                    {applied=changed17,before_ttk=before17.target_ttk,after_ttk=choice.target_ttk,
                        comparable_pool='sampled_cached_native_projections'})
            else impact17.note('SmartMelee','comparison_unavailable') end
        end
        if choice.combo27 and ctx.now >= (mod._combo27_log_next or 0) then
            mod._combo27_log_next=ctx.now+1
            local parts={}
            for i,e in ipairs(choice.sequence or {}) do
                parts[i]=e.action_name..'@'..string.format('%.3f',tonumber(e._sms_charge_hold) or 0)
            end
            mod:info('SMARTMELEE COMBO32 path=%s dps_est=%.1f normal_dps_est=%s baseline=%s gain_pct=%s duration_real=%.3f spends=%d lethal=%s evaluated=%d expanded=%d limit=%d limited=%s',
                table.concat(parts,'>'),choice.expected_dps or 0,tostring(choice.baseline_dps27 or 'N/A'),
                tostring(choice.baseline_status28 or 'unavailable'),
                choice.gain28 and string.format('%.1f',choice.gain28*100) or 'N/A',
                choice.estimated_duration or 0,choice.spends27 or 0,tostring(choice.target_ttk_lethal),
                stats and stats.evaluated or 0,stats and stats.expanded or 0,
                stats and stats.expansion_limit or 0,tostring(stats and stats.budget27))
        end
        local first_prediction = choice.first_prediction
        -- The selected candidate must carry its existing verified forecast.
        -- No extra out-of-budget re-projection after the search.
        if not first_prediction or first_prediction.exact ~= true then return finish45(nil,'no-verified-first-hit') end
        choice.first_prediction=first_prediction
        if mod.smart_learning then
            mod.smart_learning.melee_proposed(ctx, choice)
        end
        if mod.smart_api and choice.first then
            mod.smart_api:publish('SmartMelee','melee',{
                weapon=tostring(ctx.template_name or 'unknown'),
                action=tostring(choice.first.action_name or 'unknown'),
                armor=tostring(ctx.armor_type or 'unknown'),
                predicted_ttk=tonumber(choice.target_ttk),
                predicted_dps=tonumber(choice.expected_dps),
                powered=choice.first._sms_forces_special_active==true,
                confirmed=false},.35,ctx.now)
            mod.smart_api:publish('SmartMelee','target',{
                source='melee',weapon=tostring(ctx.template_name or 'unknown'),
                distance=tonumber(ctx.target_distance),
                health=tonumber(ctx.target_health),
                armor=tostring(ctx.armor_type or 'unknown'),
                selected=true},.35,ctx.now)
        end
        if choice.objective=='target-ttk-and-dps' and choice.powered_step then
            local key=table.concat({tostring(ctx.template_name), tostring(choice.first.action_name),
                tostring(choice.powered_heavy_action),tostring(ctx.armor_type),
                tostring(math.floor((tonumber(ctx.target_health) or 0)/50))},'|')
            if key ~= mod._smart_melee_p3_ttk_diag
                and (tonumber(ctx.now) or _now()) >= (mod._smart_melee_p3_ttk_diag_next_t or 0) then
                mod._smart_melee_p3_ttk_diag=key
                mod._smart_melee_p3_ttk_diag_next_t=(tonumber(ctx.now) or _now()) + 15
                mod:info('SMARTMELEE P3 target=%s armor=%s first=%s powered_step=%s heavy_step=%s heavy_action=%s dps=%.1f estimated_ttk=%s lethal=%s',
                    tostring(ctx.status and ctx.status.name or '-'),tostring(ctx.armor_type or '-'),
                    tostring(choice.first.action_name),tostring(choice.powered_step),
                    tostring(choice.powered_heavy_step or '-'),tostring(choice.powered_heavy_action or '-'),
                    tonumber(choice.expected_dps) or 0,
                    tostring(choice.target_ttk and string.format('%.3f',choice.target_ttk) or '-'),
                    tostring(choice.target_ttk_lethal))
            end
        end
        -- MELEE02: label Engine-compared direct specials on plan-owned copies
        -- so the executor routes them as direct without re-deriving behavior.
        for i,e in ipairs(choice.sequence or {}) do
            if e.kind=='special' and api.direct_special_m02(e,actions[e.action_name]) then
                local c={};for k,v in pairs(e) do c[k]=v end
                c._sms_special_behavior='direct';c._sms_direct_m02=true
                if choice.first==e then choice.first=c end
                choice.sequence[i]=c
            end
        end
        return finish45({
            score = choice.score, sequence = choice.sequence, first = choice.first,
            aim_action_name = choice.first.action_name,
            aim_action = actions[choice.first.action_name],
            context = ctx, special_active = runtime_powered,
            scoring_special_active = runtime_powered,
            decision_engine = choice,
            target_ttk=choice.target_ttk, powered_heavy_step=choice.powered_heavy_step,
            powered_heavy_action=choice.powered_heavy_action,
        })
    end

    local function build_plan(ws,status,now,suppress_special,budget45,defense,speed_handler,speed_remaining)
        local actions = ws and ws.template and ws.template.actions or nil
        if type(actions) ~= "table" then return nil,'native-root-unavailable' end
        local action_name = ws.action_name
        if not action_name or not actions[action_name] then
            action_name = actions.action_wield and "action_wield" or nil
        end
        if not action_name then return nil,'native-root-unavailable' end
        local runtime_special_active = ws.slot_component and ws.slot_component.special_active == true or false
        local root42=ws.action_name==action_name and actions[action_name]
        local committed42=root42 and (root42.activate_special_during_windup==true or root42.start_input=='start_attack_special')
        local arc42=runtime_special_active and mod._sms.is_arc_maul_template({template_name=ws.template_name or ws.template.name})
        -- Preserve the two existing mandatory native cleanup/continuation
        -- lanes, never start new optional search on a denied scope.
        if budget45.stop() and not committed42 and not arc42 then
            return nil,budget45.reason42 or 'OPTIONAL_EVALUATION_DEFERRED'
        end
        local ctx = mod._sms.context(status,now,defense)
        ctx.shivs_simulation146=ws.action_simulation_generation
        ctx._planner_budget45=budget45
        -- Native block witness is keyed to the very same equipped weapon.
        -- Switching slots or templates invalidates the planner preference.
        if (ctx.defense_admitted==true and ctx.defense_witness_weapon146~=ws.template)
            or (ctx.defense_plan_available146==true and ctx.defense_plan_weapon146~=nil
                and ctx.defense_plan_weapon146~=ws.template) then
            ctx.defense_admitted=false
            ctx.defense_response_time=nil
            ctx.defense_plan_available146=false
            ctx.defense_plan_response_time146=nil
            ctx.defense_selected146=false
            ctx.defense_requested146=false
            ctx.defense_native_started146=false
            -- Do not leak an old request token or verified provenance into
            -- a different equipped weapon's native melee planner.
            ctx.defense_provenance_verified146=false
            ctx.defense_request_id146=nil
            ctx.defense_witness_weapon146=nil
            ctx.defense_plan_weapon146=nil
            ctx.defense_state146='WEAPON_CHANGED'
            ctx.defense_evidence146='WEAPON_CHANGED'
        end
        ctx.utility_cache = setmetatable({}, { __mode = "k" })
        ctx.frontier_cache = {}
        ctx.activation_cache = {}
        ctx.mode_switch_cache = {}
        ctx.root_action = action_name
        ctx.root_native_running18=ws.action_name==action_name
        ctx.timing_handler18= speed_handler
        ctx.speed_remaining18=speed_remaining
        ctx.action_time_scale18=mod._sms.action_time_scale18
        ctx.template_name = tostring(ws.template_name or (ws.template and (ws.template.name or ws.template.weapon_template)) or "")
        ctx.runtime_special_active = runtime_special_active
        -- Known native slot bit of this exact weapon state; nil is unknown.
        if ws.slot_component and type(ws.slot_component.special_active)=='boolean' then
            ctx.slot_mode_m02=ws.slot_component.special_active
        end
        local previous19=mod._smart_melee_plan
        if previous19 and previous19.context and previous19.context.template_name==ctx.template_name
            and previous19.context.status and status and previous19.context.status.unit==status.unit then
            if previous19.first and previous19.first.action_name==action_name and previous19.sequence and previous19.sequence[2] then
                ctx.preferred_action19=previous19.sequence[2].action_name
            elseif previous19.context.root_action==action_name and previous19.first then
                ctx.preferred_action19=previous19.first.action_name
            end
        end
        ctx.weapon_template=ws.template
        if mod._sms.native_manual_special_off18(ws.template,ctx.template_name) then
            ctx.persistent_mode_after_action18=mod._sms.persistent_mode_after_action18
        end
        local contact_class=ws.template.weapon_special_class
        ctx.special_contact_class23=contact_class
        -- Immutable scalar observation of the exact committed native sweep;
        -- the slot's current special flag remains the next-sweep authority.
        local timing23=mod._sms.action_timing
        if ws.action_name==action_name and actions[action_name].kind=='sweep' and timing23 then
            local owner23=_local_player_ctx_raw()
            local stage,sticky,_,hits,captured,aborted,detail=timing23.sweep_state143(ws,owner23,status and status.unit)
            if stage and type(captured)=='boolean' then
                local age=timing23.fixed_since21(ws,ws.action_start_t,now,ws.clock_generation)
                ctx.committed_sweep23={powered=captured,stage=stage,sticky=sticky==true,hits=hits,aborted=aborted,
                    relative_start=age and -age,template=ctx.template_name,
                    action=action_name,start=ws.action_start_t,clock=ws.clock_generation,
                    simulation=ws.action_simulation_generation,context=ws.action_context_id146,slot=ws.slot}
                local sample=ctx.committed_sweep23
                local fixed=timing23.fixed_time(ws,now)
                if detail and fixed then
                    sample.charge=detail.charge;sample.target_index=detail.target_index
                    sample.native_end=detail.ending and detail.ending-fixed
                    sample.all_aborted=detail.all_aborted
                    sample.sticky_match=detail.sticky_match==true
                    sample.target_not_hit=detail.target_not_hit==true
                    sample.sticky_zone=sample.sticky_match and detail.sticky_zone or nil
                    sample.sticky_start=sample.sticky_match and detail.sticky_start and detail.sticky_start-fixed or nil
                end
            end
        end
        local buffs
        if mod._sms.economy19 or contact_class=="WeaponSpecialDeactivateAfterNumActivations" then
            local pc=_local_player_ctx_raw();local u=pc and pc.unit
            local be=u and ScriptUnit.has_extension(u,"buff_system")
            if mod._sms.economy19 then ctx.power_live_stacks19=mod._sms.economy19.live_stacks(be) end
            if contact_class=="WeaponSpecialDeactivateAfterNumActivations" and be then
                buffs=be:stat_buffs()
            end
        end
        if runtime_special_active then
            ctx.special_contact_activations=
                mod._sms.native_contact_activations(ws.template,ws.slot_component,buffs)
        end
        ctx.runtime_special_active_start_t = ws.slot_component and tonumber(ws.slot_component.special_active_start_t) or nil
        ctx.runtime_special_active_time_domain21='fixed'
        local timing21=mod._sms.action_timing
        ctx.runtime_special_active_age21=timing21 and timing21.fixed_since21
            and timing21.fixed_since21(ws,ctx.runtime_special_active_start_t,now,ws.clock_generation) or nil
        local tweak=ws.template.weapon_special_tweak_data
        local duration=tweak and tweak.active_duration
        if (ctx.special_contact_activations or contact_class=="WeaponSpecialBlockCharges" and runtime_special_active)
            and type(duration)=="number" and duration>0 and duration<math.huge
            and type(ctx.runtime_special_active_age21)=="number" then
            ctx.special_contact_expiry=math.max(0,duration-ctx.runtime_special_active_age21)
            if contact_class=="WeaponSpecialDeactivateAfterNumActivations" then
                ctx.special_contact_duration=duration
            end
        end
        local root_settings = actions[action_name]
        ctx.cooldown_root_settings146=ws.action_name==action_name and root_settings or nil
        ctx.unmetered_lane34 = mod._sms.unmetered_lane_dev34(ws.template)
        ctx.special_lane_committed = type(root_settings) == "table"
            and (root_settings.activate_special_during_windup == true
                or tostring(root_settings.start_input or "") == "start_attack_special"
                -- DEV34: a chain-only special windup (start_input nil, Ogryn
                -- hammer windup 2) is committed only as the live native action.
                or (ctx.unmetered_lane34 and ws.action_name == action_name and root_settings.kind == "windup"
                    and type(root_settings.allowed_chain_actions) == "table"
                    and (root_settings.allowed_chain_actions.light_attack_special ~= nil
                        or root_settings.allowed_chain_actions.heavy_attack_special ~= nil))) or false
        local stable_moveset, stable_moveset_count, stable_moveset_entries = mod._sms.runtime_moveset_signature(ws)
        ctx.moveset_signature = stable_moveset
        ctx.moveset_count = stable_moveset_count
        ctx.moveset_entries = stable_moveset_entries
        local retry18=mod._powersword_retry18
        ctx.suppress_special = suppress_special == true or (retry18 and retry18.template==ctx.template_name
            and now<retry18.until_t) or false
        ctx.force_normal_attack = mod._smart_melee_force_normal_attack == true
        local transonic = mod._sms.is_transonic_mode_template(ctx)
        -- Transonic stance is not inventory special_active. Its actual L/H action graph is the state.
        local scoring_special_active = not transonic and runtime_special_active
        local special_state = mod._sms.runtime_special_state(ws,true)
        ctx.hammer146=special_state.hammer
        ctx.special_charges = special_state.charges
        ctx.special_max_charges = special_state.max_charges
        ctx.special_charge_required = special_state.required
        ctx.special_charge_gated = special_state.charge_gated
        ctx.special_ready = special_state.ready
        ctx.powered_resource146=special_state.resource
        if runtime_special_active then
            ctx.powered_resource_unknown146=(mod._sms.is_arc_maul_template(ctx) or contact_class=="WeaponSpecialCharging")
                and not special_state.resource
        end
        if mod._sms.is_crusher135 and mod._sms.is_crusher135(ws) then
            local current=actions[action_name]
            local kind=current and current.kind
            -- The single-use native charge is not a permanent damage mode.
            -- Do not prime it in the middle of a committed L/H chain.
            ctx.suppress_special=ctx.suppress_special or not mod._sms.crusher_special_ready135(ws)
                or kind=='windup' or kind=='block_windup' or kind=='sweep'
        end
        if mod._sms.is_mechanicus_power_sword_template(ctx) then
            ctx.special_reserve18,ctx.special_lane_budget=(mod._sms.economy19 or mod._sms.policy18).reserve(ctx)
            ctx.special_lane_spend_ok=ctx.special_lane_budget>0
        end
        -- The wave primer is activated here; sweep/deactivate can trigger its effect. Its
        -- immediate policy needs the native geometry snapshot BEFORE the
        -- generic L/H planner runs. Reuse the same three candidates below.
        if (ctx.template_name=='forcesword_2h_p1_m1'
                or ctx.template_name=='forcesword_2h_p1_m2')
            and ctx.powered_resource146 and ctx.powered_resource146.balance>=0
            and ctx.special_ready==true and not ctx.suppress_special
            and not ctx.force_normal_attack and status and status.unit
            and status.reachable==true then
            ctx.targets=mod._sms.decision_targets(status,4)
        end
        ctx.special_effect_score = mod._sms.weapon_special_effect_score(actions)
        local scale = tonumber(ws.time_scale) or 1
        if scale <= 0 then scale = 1 end
        ctx.root_elapsed = _sd_weapon_action_elapsed(ws, now) or 0
        ctx.time_scale27=scale
        ctx.fixed_step27=_fixed_step()
        ctx.root_real_elapsed27=mod._sms.power_charge26 and mod._sms.power_charge26.elapsed(ws,now)
            or ctx.root_elapsed/scale
        ctx.root_exact_elapsed24=timing21 and timing21.native_elapsed21 and timing21.native_elapsed21(ws,now) or nil
        ctx.root_used_input27=ws.action_used_input146
        local fixed25=timing21 and type(timing21.fixed_time)=='function' and timing21.fixed_time(ws,now)
        local native_step25=Managers and Managers.state and Managers.state.game_session
            and Managers.state.game_session.fixed_time_step
        ctx.fixed_identity25=type(fixed25)=='number' and type(native_step25)=='number' and native_step25>0
            and native_step25==ctx.fixed_step27 and ws.clock_generation~=nil
            and ws.action_simulation_generation~=nil
        if ctx.fixed_identity25 and ws.action_now_t~=fixed25 then ctx.fixed_identity25=false end
        if ctx.fixed_identity25 and ctx.root_native_running18 and ws.action then
            local ending=tonumber(ws.action.end_t)
            if ending and ending<math.huge then ctx.root_native_end25=ending-fixed25 end
        end
        ctx.contact_slot24=mod._sms.capture_contact_slot24(ws,ctx,buffs)
        ctx.ordered_native27=mod._sms.ordered_mark27(ctx.template_name)
        ctx.force_sword_interval27=mod._sms.force_interval27(ctx.template_name)
        if ctx.ordered_native27 and ctx.fixed_identity25 and timing21 and type(timing21.projected_branch_sample27)=='function' then
            local last,slide=timing21.projected_branch_sample27(ws,_local_player_ctx_raw(),fixed25)
            ctx.current_slide27=slide
            if ctx.contact_slot24 then ctx.contact_slot24.last_sweep_start27=last end
        end
        if ctx.contact_slot24 and ctx.fixed_identity25 and ctx.root_native_running18 and timing21 and type(timing21.setup_sample25)=='function' then
            local root25=actions[action_name]
            local sample25=timing21.setup_sample25(ws,_local_player_ctx_raw())
            if sample25 and ctx.root_exact_elapsed24 then
                ctx.contact_slot24=mod._sms.contact_current_setup25(ctx.contact_slot24,root25,ctx,sample25)
            end
        end

        -- Rank setup and direct special against the exact planner's legal
        -- first action using the existing search's common utility and timing.
        -- The exact L/H plan remains intact when its first action wins.
        local decided,reason
        if not budget45.stop() then
            decided,reason=mod._sms.decision_plan(actions,action_name,ctx,scoring_special_active,budget45)
        else
            reason=budget45.reason42 or 'OPTIONAL_EVALUATION_DEFERRED'
        end
        local function stopped()
            if budget45.native_exhausted then return nil,'native-budget-denied' end
            return nil,budget45.reason42 or 'OPTIONAL_EVALUATION_DEFERRED'
        end
        local kind=root_settings and root_settings.kind
        if decided and decided.aim_action and decided.aim_action.kind=="sweep" and not budget45.stop()
            and contact_class=="WeaponSpecialHitChargesDecreaseWithTime" and ctx.special_ready
            and kind=="wield" and now>=(mod._smart_melee_special_next_t or 0) then
            local link=root_settings.allowed_chain_actions and root_settings.allowed_chain_actions.special_action
            local name=link and link.action_name
            local rules=mod._sms.weapon_exceptions
            if name and rules and rules.sphere_shout142(ws,ctx,actions[name],HEALTH_ALIVE) then
                -- Keep the normal sweep as the reach/aim witness only. A
                -- fresh attack plan is required after native shout dispatch.
                local edge={kind="special",action_name=name,chain_key="special_action",
                    source_action=action_name,_sms_special_behavior="direct",sphere142=true}
                return {first=edge,sequence={edge},context=ctx,score=decided.score,
                    aim_action=decided.aim_action,aim_action_name=decided.aim_action_name,
                    special_active=false,scoring_special_active=false}
            end
        end
        local preferred,gain,aim,evidence
        local fallback_score,fallback_sequence,fallback_aim
        local finished_crowbar=ctx.template_name=='crowbar_p1_m1' and ctx.committed_sweep23
            and ctx.committed_sweep23.stage=='after_damage_window' and not ctx.committed_sweep23.sticky
        if kind~='windup' and kind~='block_windup' and (kind~='sweep' or finished_crowbar) then
            local active_arc=runtime_special_active and mod._sms.is_arc_maul_template(ctx)
            -- The active Arc policy can return a manual-off action without a
            -- target. Its resource-preserving exit needs no optional search.
            if not budget45.stop() or active_arc then
                preferred,gain,aim,evidence=mod._sms.preferred_special_edge(
                    actions,action_name,scoring_special_active,ctx,budget45.stop())
            end
        end
        if preferred and evidence and evidence.policy=='arc-manual-off' then
            return {score=gain,sequence={preferred},first=preferred,context=ctx,
                special_active=runtime_special_active,scoring_special_active=scoring_special_active}
        end
        if preferred and not budget45.stop() then
            local edges=decided and {decided.first,preferred} or nil
            local depth=CFG.SMART_MELEE_SOLVER_DEPTH
            local score,sequence,compared_aim=mod._sms.search(actions,action_name,scoring_special_active,ctx,
                decided and math.min(2,depth) or depth,0,{},
                {edges=edges,preferred=preferred,evidence=evidence,gain=tonumber(gain) or 0})
            if not decided then
                fallback_score,fallback_sequence,fallback_aim=score,sequence,compared_aim
            end
            aim=aim or compared_aim
            if not budget45.stop() and sequence[1]==preferred and aim and actions[aim] then
                return {
                    score=score,sequence=sequence,first=preferred,
                    aim_action_name=aim,aim_action=actions[aim],
                    context=ctx,special_active=runtime_special_active,
                    scoring_special_active=scoring_special_active,
                }
            end
        end

        if decided then
            local route=not budget45.stop() and mod._sms.chain_tactical_candidate146
                and mod._sms.chain_tactical_candidate146(ws,ctx,decided)
            if route and not budget45.stop() then
                decided.chain_route146=route
                decided.chain_source146='SOURCE_PARSER_PATH_NOT_EXECUTION_PROOF'
            end
            return decided
        end

        if budget45.stop() and not ctx.special_lane_committed then return stopped() end

        -- Original solver is the conservative fallback for missing native data and
        -- powered action lanes while the engine is unable to certify a legal attack.
        local lane, lane_score, lane_aim = mod._sms.preferred_special_attack_edge(actions, action_name, ctx)
        if lane and (ctx.special_lane_committed or not budget45.stop()) then
            return {
                score = tonumber(lane_score) or 0, sequence = { lane }, first = lane,
                aim_action_name = lane_aim, aim_action = lane_aim and actions[lane_aim] or nil,
                context = ctx, special_active = runtime_special_active, scoring_special_active = true,
            }
        end

        if budget45.stop() then return stopped() end
        local score,sequence,aim_action=fallback_score,fallback_sequence,fallback_aim
        if not sequence then
            score,sequence,aim_action=mod._sms.search(actions,action_name,scoring_special_active,ctx,
                CFG.SMART_MELEE_SOLVER_DEPTH,0,{})
        end
        if budget45.stop() then return stopped() end
        if #sequence==0 or not aim_action or not actions[aim_action] then
            local route=mod._sms.chain_tactical_candidate146(ws,ctx,nil)
            if budget45.stop() then return stopped() end
            if not route then return nil,reason or 'no-legal-root-or-candidate' end
            -- No conventional L/H lane (e.g. a shield-pistol's native bash).
            -- The executor must commit the exact source route or send no input.
            local edge={kind='native_route',action_name=route.goal}
            return {score=route.score,sequence={edge},first=edge,chain_route146=route,
                aim_action_name=route.goal,aim_action=route.action,context=ctx,
                special_active=runtime_special_active,scoring_special_active=scoring_special_active}
        end
        return {
            score = score,
            sequence = sequence,
            first = sequence[1],
            aim_action_name = aim_action,
            aim_action = aim_action and actions[aim_action] or nil,
            context = ctx,
            special_active = runtime_special_active,
            scoring_special_active = scoring_special_active,
        }
    end

    function mod._sms.build_plan(ws,status,now,suppress_special,defense,budget45,speed_handler,speed_remaining)
        local budget=budget45 or plan_budget45()
        if not budget45 and mod._sms.native_melee_timing18 then
            local _
            _,speed_handler,speed_remaining=mod._sms.native_melee_timing18()
        end
        local ok,plan,reason=pcall(build_plan,ws,status,now,suppress_special,budget,defense,speed_handler,speed_remaining)
        local deferred=not plan and (budget.reason42~=nil or budget.native_exhausted==true
            or reason=='planner-budget-truncated-not-no-route' or reason=='native-budget-denied')
        local valid,expired,close_reason=budget.close()
        if not ok then error(plan,0) end
        if plan and plan.context then
            plan.context.timing_handler18=nil
            plan.context.expired_scales18=nil
            plan.context._planner_budget45=nil
            plan.context.phase_root_scalar23=nil
            plan.context.committed_forecast25=nil
            plan.context.contact_slot24=nil
        end
        if valid==false then return nil,close_reason or 'CONTEXT_RETIRED',true end
        -- A terminated optional search need not discard the normal root
        -- already enumerated from this live handler by legal_root_probe_next22.
        -- Never turn a native veto, a stale probe or a special route into LMB.
        if not plan and status and status.source_generation22 and status.first_surface22
            and status.reachable and not status.hard_wall and status.structural_los~='HARD_BLOCKED'
            and (deferred or expired or reason=='no-legal-root-or-candidate'
                or reason=='no-native-damage-evidence' or reason=='no-verified-first-hit')
            and not (type(reason)=='string' and reason:find('native%-veto:'))
            and not mod._smart_melee_charge_lock and not mod._smart_melee_chain_tx146
            and mod._sms.primary_context_valid_next22(status,ws,_local_player_ctx_raw(),now) then
            local best
            for name,g in pairs(status.action_geometry22 or {}) do
                local edge=g.basic_edge
                if edge and (edge.kind=='light' or edge.kind=='heavy') and not edge._sms_special_lane
                    and g.class=='A' and g.action==ws.template.actions[name] and g.action.kind=='sweep'
                    and not g.action.activate_special_during_sweep and not g.action.use_charge
                    and (not best or g.value>best.value) then best=g end
            end
            if best then
                local first={}
                for k,v in pairs(best.basic_edge) do first[k]=v end
                local powered=ws.slot_component and ws.slot_component.special_active==true or false
                local context={status=status,template_name=ws.template_name,root_action=ws.action_name,
                    now=now,runtime_special_active=powered}
                return {first=first,sequence={first},score=best.value,aim_action=best.action,
                    aim_action_name=best.action_name,context=context,special_active=powered,
                    scoring_special_active=powered,basic_reason=reason or 'optional-search-ended'}
            end
        end
        if not plan and (deferred or expired) then
            return nil,budget.reason42 or close_reason or reason or 'OPTIONAL_EVALUATION_DEFERRED',true
        end
        return plan,reason
    end

    function mod._sms.plan_signature(plan)
        if not plan or not plan.sequence then return "none" end
        local out = {}
        for i = 1, math.min(5, #plan.sequence) do
            local e = plan.sequence[i]
            out[#out + 1] = tostring(e.kind) .. ":" .. tostring(e.action_name)
        end
        return table.concat(out, ">")
    end

end
