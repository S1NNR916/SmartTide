-- Responsibility: Marginal special activation, breaker and stance transition policy
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 5 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local policy18=mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleePolicy")
    mod._sms.policy18=policy18
    mod._sms.economy19=mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeEconomy")
    local ok19,native19=pcall(require,"scripts/settings/buff/buff_templates")
    mod._sms.economy19.configure(ok19 and native19 or nil)
    local Charge26=mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleePowerSwordCharge")
    mod._sms.power_charge26=Charge26.install(shared)
    mod._sms.stance18=policy18.new_stance()
    function mod._sms.transonic_transition_allowed18(ctx)
        local current=ctx.transonic_current_mode or mod._sms.transonic_runtime_mode(ctx)
        local desired=ctx.transonic_desired_mode or mod._sms.transonic_desired_mode(ctx)
        local allowed,reason=mod._sms.stance18:allow(tostring(ctx.template_name or ""),current,desired,
            tonumber(ctx.now) or _now())
        ctx.stance_reason18=reason
        return allowed
    end
    function mod._sms.best_breakpoint_action(actions, entries, special_active, ctx)
        local best_action, best_name, best = nil, nil, -math.huge
        for i = 1, #(entries or {}) do
            local item = entries[i]
            local action = actions[item.action_name]
            local value, features = mod._sms.attack_utility(action, special_active == true, ctx)
            if features and features.direct then
                local static = (tonumber(value) or -math.huge)
                    + mod._sms.log_value(features.attack) * 0.25
                    + mod._sms.log_value(features.armor) * ((ctx and ctx.hard_armor) and 0.35 or 0.08)
                if static > best then best, best_action, best_name = static, action, item.action_name end
            end
        end
        return best_action, best_name
    end

    -- Exact breakpoint calculation is deliberately OUTSIDE recursive search. At most one normal and
    -- one powered representative are sampled for a stable target every 0.5s. Recursive L/H scoring
    -- remains allocation-light and never calls DamageCalculation.calculate().
    function mod._sms.activation_breakpoint_probe(actions, current_action, ctx,before27,after27)
        if ctx and ctx.ordered_native27 then
            local a=before27 and before27.phase_frontier23
            local b=after27 and after27.phase_frontier23
            if not a or not b then return {phase_unknown22=true,reason='ORDERED_FRONTIER_UNKNOWN'} end
            -- No repeated-hit count from a single conditional powered swing.
            -- Only the actual same-origin projected first lethal comparison.
            return {normal_name=a.action_name,powered_name=b.action_name,
                normal_hits=a.projected_lethal and 1 or nil,powered_hits=b.projected_lethal and 1 or nil,
                normal_lethal=a.projected_lethal,powered_lethal=b.projected_lethal,
                normal_value=a.value,powered_value=b.value,conditional_frontier27=true}
        end
        if not ctx or not tonumber(ctx.target_health) or not (ctx.status and ctx.status.unit) then return nil end
        if ctx.breakpoint_probe_done then return ctx.breakpoint_probe end
        ctx.breakpoint_probe_done = true

        local entries = mod._sms.normal_moveset_entries(actions, current_action)
        if #entries == 0 then return nil end
        local normal_action, normal_name = mod._sms.best_breakpoint_action(actions, entries, false, ctx)
        local powered_action, powered_name = mod._sms.best_breakpoint_action(actions, entries, true, ctx)
        if not normal_action or not powered_action then return nil end

        if mod._sms.phase_comparison_unknown22(normal_action,false,ctx)
            or mod._sms.phase_comparison_unknown22(powered_action,true,ctx) then
            -- Do not publish a multi-hit breakpoint from initial-only HP.
            ctx.breakpoint_probe={phase_unknown22=true,reason='PHASE_COMPARISON_UNKNOWN'}
            return ctx.breakpoint_probe
        end
        local now = tonumber(ctx.now) or _now()
        local target = ctx.status.unit
        local hp = tonumber(ctx.target_health) or 0
        local cached = mod._smart_melee_breakpoint_probe
        local same = cached and cached.target == target and cached.template_name == tostring(ctx.template_name or "")
            and cached.normal_name == normal_name and cached.powered_name == powered_name
            and cached.armor_type == ctx.armor_type and cached.hit_zone == ctx.hit_zone
            and math.abs((tonumber(cached.hp) or -999999) - hp) < 0.5
            and now < (tonumber(cached.expires_t) or 0)
        if same then
            ctx.breakpoint_probe = cached
            return cached
        end

        local normal_damage = mod._sms.estimate_action_damage(normal_action, false, ctx)
        local powered_damage = mod._sms.estimate_action_damage(powered_action, true, ctx)
        local normal_hits, powered_hits = nil, nil
        if normal_damage and normal_damage > 0 and hp > 0 then normal_hits = math.max(1, math.ceil(hp / normal_damage - 1e-9)) end
        if powered_damage and powered_damage > 0 and hp > 0 then powered_hits = math.max(1, math.ceil(hp / powered_damage - 1e-9)) end
        local probe = {
            target = target, template_name = tostring(ctx.template_name or ""), hp = hp,
            armor_type = ctx.armor_type, hit_zone = ctx.hit_zone,
            normal_name = normal_name, powered_name = powered_name,
            normal_damage = normal_damage, powered_damage = powered_damage,
            normal_hits = normal_hits, powered_hits = powered_hits,
            expires_t = now + CFG.SMART_MELEE_BREAKPOINT_PROBE_INTERVAL,
        }
        mod._smart_melee_breakpoint_probe = probe
        ctx.breakpoint_probe = probe
        return probe
    end

    -- Compare the SAME real normal L/H component before and after activation. v4.5.28/29 compared
    -- the current component with the activation action node itself, which commonly has no L/H
    -- frontier and therefore rejected Arc Maul/Power Sword before an input could ever be emitted.
    local function valid146(value)
        return type(value)=='number' and value==value
            and value~=math.huge and value~=-math.huge
    end
    local function number146(value,default)
        value=tonumber(value)
        return valid146(value) and value or default
    end
    local function positive_gain146(after,before)
        after=tonumber(after);before=tonumber(before)
        return valid146(after) and valid146(before) and math.max(0,after-before) or 0
    end
    -- HOTFIX146_18: Force Greatsword wind slash is NOT a normal powered
    -- melee hit. Native 1.13.4 primes its wave on SPECIAL ACTIVATE;
    -- on_sweep_start / special_deactivate triggers the effect, with server-
    -- resolved damage. Follow-up L/H remain separate native actions. Use actual configured thresholds, visible forward
    -- candidates and the existing Core/Defense arbiter. This is a decision,
    -- never an assertion that the server produced a hit or any damage.
    function mod._sms.force_greatsword_wave146(ctx, activation)
        if type(ctx)~='table' or type(activation)~='table' then return nil end
        local name=tostring(ctx.template_name or '')
        if name~='forcesword_2h_p1_m1' and name~='forcesword_2h_p1_m2' then return nil end
        local template=ctx.weapon_template
        if type(template)~="table" then return nil end
        local resource=ctx.powered_resource146
        if not resource or resource.class~="WeaponSpecialKillCountCharges" or not resource.clear_on_activation
            or resource.template_name~=name or ctx.runtime_special_active
            or type(activation.charge_template)~="string" then return nil,"wave-resource-unknown-or-active" end
        local tweak=template.weapon_special_tweak_data
        local wave=type(tweak)=='table' and tweak.slash_settings or nil
        local thresholds=type(tweak)=='table' and tweak.thresholds or nil
        if template.weapon_special_class~='WeaponSpecialKillCountCharges'
            or activation.kind~='activate_special'
            or not template.actions or activation~=template.actions.action_activate_special
            or activation.start_input~='special_action'
            or type(wave)~='table' or type(thresholds)~='table' then return nil end
        local range=number146(wave.range,0)
        local dot=number146(wave.dot_check,-1)
        local width=number146(wave.thickness,0)
        local start_delay=number146(wave.start_time,-1)
        local activation_delay=number146(activation.activation_time,-1)
        if range<=0 or range>60 or dot<=0 or dot>1 or width<=0
            or start_delay<0 or activation_delay<0 then return nil end
        local low,middle,high=nil,nil,nil
        for i=1,math.min(#thresholds,8) do
            local entry=thresholds[i]
            local value=type(entry)=='table' and number146(entry.threshold,-1) or -1
            if value>=0 then
                if entry.name=='low' then low=value
                elseif entry.name=='middle' then middle=value
                elseif entry.name=='high' then high=value end
            end
        end
        if low~=0 or not middle or not high or middle<=low or high<=middle then return nil end
        if not valid146(resource.balance) or resource.balance<low
            or resource.balance>number146(tweak.max_charges,high) then return nil,"wave-balance-unknown" end
        -- Native readiness/defense admission is required even for a direct
        -- activation_marginal() caller outside the preferred-edge root.
        if ctx.special_ready==false or ctx.suppress_special or ctx.force_normal_attack
            or ctx.defense_admitted or ctx.defense_plan_available146
            or ctx.other_urgent141 then return nil end
        if not ctx.status or ctx.status.reachable~=true then return nil end
        local tti=number146(ctx.imminent_tti,math.huge)
        -- Conservative upper estimate: activation windup, proc start and a
        -- reaction margin. A known earlier impact belongs to Defense, not FGS.
        local scale=number146(ctx.time_scale27,1)
        if scale<=0 then return nil end
        local active_from=activation_delay/scale
        local charges=mod._sms.wave_balance_at146(resource,active_from)
        if not valid146(charges) or charges<low then return nil,"wave-projected-tier-unknown" end
        if tti<=active_from+start_delay+0.15 then return nil end
        local targets=ctx.targets
        if type(targets)~='table' then return nil end
        -- Exactly the source slash dot_check is authoritative. A nearby side
        -- target with dot=0.2 is NOT hit simply because it is <3 m away.
        -- Store at most five identities in locals: no per-evaluation `seen` table.
        local eligible,primary_confirmed=0,false
        local u1,u2,u3,u4,u5=nil,nil,nil,nil,nil
        for i=1,math.min(#targets,5) do
            local item=targets[i]
            local unit=type(item)=='table' and item.unit or nil
            local dist=type(item)=='table' and number146(item.distance,-1) or -1
            local bearing=type(item)=='table' and number146(item.bearing,-2) or -2
            local proven=type(item)=="table" and (item.primary==true and item.geometry_known146==true
                or item.primary~=true and item.visible==true and item.alive~=false)
            if unit~=nil and unit~=u1 and unit~=u2 and unit~=u3
                and unit~=u4 and unit~=u5 and proven
                and dist>=0.1 and dist<=range and bearing>=dot then
                eligible=eligible+1
                if eligible==1 then u1=unit elseif eligible==2 then u2=unit
                elseif eligible==3 then u3=unit elseif eligible==4 then u4=unit
                else u5=unit end
                if item.primary==true then primary_confirmed=true end
            end
        end
        -- The native primer chooses the highest configured tier at activation,
        -- including low at zero. Two distinct forward candidates already give
        -- the existing multi-target value policy a useful opportunity. Do not
        -- impose a second artificial tier/priority gate; the shared planner
        -- still compares the activation and its windup against ordinary L/H.
        -- A single-target wave advantage is not certified by this geometry-only
        -- estimate (exact direct comparison is a separate scheduled unit).
        local tier=charges>=high and 'high' or (charges>=middle and 'middle' or 'low')
        local level=wave.levels and wave.levels[tier]
        if not level or not level.damage_profile or type(level.buff_to_add)~='string' then
            return nil,"wave-tier-contract-unknown"
        end
        ctx.wave_tier146=tier
        -- R12 (Havoc 40 guide, native forcesword_force_slash_*): a middle/high
        -- wave (attack 450/850 vs low 100, armored 0.9, super_armor 0.7, 30 m
        -- range) is also the single-target tool against a confirmed elite,
        -- special, disabler or boss; a low wave stays a multi-target action.
        local st=ctx.status
        local single_r12=primary_confirmed and eligible==1 and tier~='low'
            and (st.elite==true or st.special==true or st.disabler==true
                or st.monster==true or st.captain==true)
        if not primary_confirmed or (eligible<2 and not single_r12) then return nil,"wave-opportunity-unavailable" end
        return {tier=tier,targets=eligible,charges=charges,
            score=math.min(8,3.3+eligible*0.7+(tier=='high' and 1.2 or tier=='middle' and 0.7 or 0)),
            projected_balance=0,active_from=active_from,expires=active_from+resource.active_duration,
            reason='SOURCE_1_13_4_ACTIVATION_WIND_SLASH',
            effect='UNKNOWN_SERVER_SIDE'}
    end

    function mod._sms.activation_marginal(actions, current_action, activated_action, ctx,state27)
        if ctx and ctx.ordered_native27 then
            local budget=ctx._planner_budget45
            local refused={useful=false,score=0,reason='ORDERED_ACTIVATION_UNKNOWN',phase_unknown22=true}
            if not budget or budget.stop() or ctx.suppress_special or ctx.special_ready~=true then return refused end
            local state=state27 or (current_action==ctx.root_action and {node=current_action,path={},elapsed=0,
                prev_hit_delay=0,contact_slot24=ctx.contact_slot24,powered=ctx.runtime_special_active,
                special_expiry=ctx.hammer146 and ctx.hammer146.expires})
            if not state or state.node~=current_action then return refused end
            local slot=state.contact_slot24
            local crowbar=ctx.template_name=="crowbar_p1_m1"
            if crowbar then
                if not slot or slot.class~="crowbar" or not slot.known or slot.live~=ctx.runtime_special_active
                    or state.node~=ctx.root_action or #state.path~=0 or slot.pending_activation then return refused end
            elseif slot and (not slot.known or slot.live) or not slot and state.powered then return refused end
            local before_mode=crowbar and slot.live or false
            local after_mode=not before_mode
            local action=actions[activated_action]
            if not action or (action.kind~='activate_special' and action.kind~='toggle_special') then return refused end
            -- Preserve current native Peril gate. Future unproven resource cost
            -- does not become an automatic activation opportunity.
            if action.charge_template then
                local pc=_local_player_ctx_raw();local ws=pc and _weapon_state(pc)
                local timing=mod._sms.action_timing
                if not ws or ws.template~=ctx.weapon_template or type(timing)~='table' or type(timing.immediate_peril146)~='function'
                    or timing.immediate_peril146(ws,pc,action,1)~=true then return refused end
            end
            local before=mod._sms.reachable_frontier_snapshot(actions,current_action,before_mode,ctx,state)
            if not before or before.phase_unknown22 or not before.phase_frontier23 then return refused end
            local best
            for _,edge in ipairs(mod._sms.decision_edges_readonly146(actions,current_action)) do
                if budget.stop() then return refused end
                if edge.action_name==activated_action and (edge.kind=='special' or edge.kind=='special_hold') then
                    local setup=mod._sms.ordered_setup_state27(actions,ctx,state,edge)
                    if setup and setup.powered==after_mode then
                        local after=mod._sms.reachable_frontier_snapshot(actions,activated_action,after_mode,ctx,setup)
                        if not crowbar and (not after or after.phase_unknown22) then
                            local idle=mod._sms.ordered_post_activation27(actions,ctx,setup)
                            if idle then after=mod._sms.reachable_frontier_snapshot(actions,activated_action,true,ctx,idle) end
                        end
                        if after and not after.phase_unknown22 and after.phase_frontier23 then
                            local a,b=before.phase_frontier23,after.phase_frontier23
                            local wins=b.projected_lethal and (not a.projected_lethal or b.projected_lethal<a.projected_lethal)
                                or not a.projected_lethal and not b.projected_lethal and b.value>a.value
                            if wins and (not best or b.value>best.after.value) then
                                local gain=math.max(0,b.value/math.max(.001,a.value)-1)
                                local lethal=b.projected_lethal and (not a.projected_lethal or b.projected_lethal<a.projected_lethal)
                                best={useful=true,score=math.min(6,math.max(.25,gain)+(lethal and 2 or 0)),
                                    breakpoint_gain=lethal and not a.projected_lethal and 1 or 0,
                                    aoe_gain=0,control_gain=0,armor_gain=0,safety_gain=0,future_gain=0,
                                    static_gain=math.max(0,b.value-a.value),before=before,after=after,
                                    probe=mod._sms.activation_breakpoint_probe(actions,current_action,ctx,before,after),
                                    activation_start27=setup.sweep_start23,activation_at27=setup.elapsed,
                                    activation_route27=edge,conditional_frontier27=true}
                                local slot=setup.contact_slot24
                                if slot and slot.class=='impact_cooldown' then
                                    best.impact_cooldown146={balance=slot.balance,recovery=slot.recovery,expires=slot.expiry,
                                        activation_at=setup.elapsed,action_start=setup.sweep_start23}
                                end
                            end
                        end
                    end
                end
            end
            -- No state-aware result is cached across a native route or time;
            -- the bounded per-decision phase cache includes both witnesses.
            return not budget.stop() and best or refused
        end
        local cache = ctx and ctx.activation_cache or nil
        -- Different activation nodes from the SAME root action must not share
        -- an approval (the old root-only key could authorise a second, illegal
        -- or resource-gated weapon special).
        local cache_key = tostring(current_action)..'\0'..tostring(activated_action)
        if cache and cache[cache_key] then return cache[cache_key] end

        local activation=actions and actions[activated_action]
        local resource=ctx and ctx.powered_resource146
        local impact_cooldown
        if resource and resource.class=="WeaponSpecialExplodeOnImpactCooldown" then
            -- The same fixed trigger, live flag, balance and recovery as
            -- contact_slot24. Do not separately debit a guessed scaled trigger.
            local slot=ctx.contact_slot24
            local budget=ctx._planner_budget45
            if slot and slot.class=='impact_cooldown' and slot.known and not slot.live
                and ctx.special_ready==true and current_action==ctx.root_action and budget then
                local state={node=current_action,path={},elapsed=0,prev_hit_delay=0,contact_slot24=slot}
                for _,edge in ipairs(mod._sms.decision_edges(actions,current_action)) do
                    if budget.stop() then break end
                    if edge.action_name==activated_action then
                        local step,scale,start,windup=mod._sms.combo_edge_time18(edge,activation,ctx,state)
                        if step and start~=nil then
                            local before=mod._sms.contact_slot_at24(slot,start,windup or start)
                            local setup=mod._sms.contact_setup25(before,activation,ctx,start,scale)
                            local at=setup and setup.pending_activation
                            local after=at and mod._sms.contact_slot_at24(setup,at)
                            if after and after.known and after.live and after.expiry and after.balance~=nil
                                and after.recovery~=nil and not budget.stop() then
                                impact_cooldown={balance=after.balance,recovery=after.recovery,expires=after.expiry,
                                    activation_at=at,action_start=start}
                                break
                            end
                        end
                    end
                end
            end
            if not impact_cooldown then
                local refused={useful=false,score=0,reason="impact-cooldown-activation-unavailable"}
                if cache then cache[cache_key]=refused end
                return refused
            end
        end
        if activation and activation.charge_template then
            local owner=_local_player_ctx_raw()
            local ws=owner and _weapon_state(owner)
            local timing=mod._sms.action_timing
            local safe,reason
            if timing and timing.immediate_peril146 and ws and ws.template and ws.template.actions==actions then
                safe,reason=timing.immediate_peril146(ws,owner,activation,1)
            end
            if safe~=true then
                local refused={useful=false,score=0,reason=reason or 'peril-owner-unknown'}
                if cache then cache[cache_key]=refused end
                return refused
            end
        end
        -- FGS wave value is native activation value, not powered swing damage.
        -- Avoid evaluating the normal frontier and exact breakpoints for an
        -- already-certified wave. Keep the powered frontier to preserve the
        -- follow-up aim action returned by preferred_special_edge().
        local template=ctx and ctx.weapon_template
        if template and template.weapon_special_class=="WeaponSpecialKillCountCharges" then
            local wave_fast146,why=mod._sms.force_greatsword_wave146(ctx,activation)
            if not wave_fast146 then
                local refused={useful=false,score=0,reason=why or "wave-opportunity-unavailable"}
                if cache then cache[cache_key]=refused end
                return refused
            end
            local after=mod._sms.reachable_frontier_snapshot(actions,current_action,false,ctx)
            local fast={useful=true,score=wave_fast146.score,breakpoint_gain=0,
                aoe_gain=0,control_gain=0,armor_gain=0,safety_gain=0,
                future_gain=0,static_gain=0,after=after,
                force_greatsword_wave146=wave_fast146,
                evidence='SOURCE_GEOMETRY_POLICY_ONLY_EFFECT_UNKNOWN'}
            if cache then cache[cache_key]=fast end
            return fast
        end
        local before = mod._sms.reachable_frontier_snapshot(actions, current_action, false, ctx)
        local after = mod._sms.reachable_frontier_snapshot(actions, current_action, true, ctx)
        if before.phase_unknown22 or after.phase_unknown22 then
            local unknown={useful=false,score=0,reason='PHASE_COMPARISON_UNKNOWN',phase_unknown22=true,
                before=before,after=after}
            if cache then cache[cache_key]=unknown end
            return unknown
        end
        local m = {
            useful = false, score = 0, breakpoint_gain = 0, aoe_gain = 0, control_gain = 0,
            armor_gain = 0, safety_gain = 0, future_gain = 0, static_gain = 0,
            before = before, after = after, impact_cooldown146=impact_cooldown,
        }
        local extra_targets = math.max(0, number146(ctx and ctx.cluster,0) - 1)
        local pressure = ctx and (ctx.incoming_horde or number146(ctx.melee_pressure,0)>=2)
        local before_attack = math.max(0.001,number146(before.attack,0))
        local after_attack = math.max(0,number146(after.attack,0))
        local ratio=number146(after_attack/before_attack,0)
        local before_value=number146(before.value,-math.huge)
        local after_value=number146(after.value,-math.huge)
        m.static_gain=positive_gain146(after_value,before_value)
        if extra_targets>0 then m.aoe_gain=positive_gain146(after.aoe,before.aoe) end
        if pressure then m.control_gain=positive_gain146(after.control,before.control) end
        -- UNKNOWN is non-beneficial, not a fabricated activation premium.
        if not valid146(tonumber(before.aoe)) or not valid146(tonumber(after.aoe)) then
            m.aoe_gain=0;m.aoe_unknown146=true
        end

        local probe_needed = extra_targets <= 0 or (ctx and (ctx.high or ctx.monster or ctx.hard_armor))
        local probe = probe_needed and mod._sms.activation_breakpoint_probe(actions, current_action, ctx) or nil
        m.probe = probe
        if probe and probe.normal_hits and probe.powered_hits then
            m.breakpoint_gain = math.max(0, probe.normal_hits - probe.powered_hits)
        end

        local tti = tonumber(ctx and ctx.imminent_tti)
        if pressure and tti and tti > 0 then
            local before_can_stop = (tonumber(before.hit_delay) or math.huge) + CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_PAD < tti
                and (tonumber(before.control) or 0) > 0
            local after_can_stop = (tonumber(after.hit_delay) or math.huge) + CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_PAD < tti
                and (tonumber(after.control) or 0) > 0
            if after_can_stop and not before_can_stop then m.safety_gain = 1 end
        end

        if ctx and ctx.hard_armor then
            local armor_before=number146(before.armor,0)
            local armor_after=number146(after.armor,0)
            if ratio>=1.12 or (valid146(tonumber(before.armor)) and
                valid146(tonumber(after.armor)) and armor_after>armor_before*1.12) then
                m.armor_gain=math.max(0,ratio-1)+positive_gain146(armor_after,armor_before)*0.25
            end
        end
        if number146(ctx and ctx.nearby_priority,0)>0 and (ratio>=1.20 or
            (valid146(tonumber(after.armor)) and valid146(tonumber(before.armor))
                and after.armor>before.armor*1.15)) then
            m.future_gain=math.min(2.0,number146(ctx.nearby_priority,0)*0.45+math.max(0,ratio-1))
        end

        local primary_gain = m.breakpoint_gain > 0 and math.min(5.0, m.breakpoint_gain * 2.0) or 0
        -- If exact damage is unavailable, only a genuinely hard target may use a conservative static
        -- powered gain. Ordinary 1-body trash never activates from raw damage alone.
        if primary_gain == 0 and (not probe or not probe.normal_hits or not probe.powered_hits)
            and ctx and (ctx.high or ctx.monster or ctx.hard_armor) and ratio >= 1.20 then
            primary_gain = math.min(2.5, (ratio - 1) * 2.0)
        end
        local aoe_score = extra_targets > 0 and math.min(4.5,
            (m.aoe_gain * 0.70 + math.max(0, m.static_gain) * 0.20) * math.min(extra_targets, 4)) or 0
        local control_score = pressure and math.min(3.5, m.control_gain * 0.32) or 0
        local armor_score = math.min(3.0, m.armor_gain * 1.35)
        local safety_score = m.safety_gain > 0 and 2.0 or 0
        m.score = number146(primary_gain + aoe_score + control_score
            + armor_score + safety_score + m.future_gain,0)
        m.useful = m.breakpoint_gain > 0 or aoe_score >= 0.30 or control_score >= 0.30
            or armor_score >= 0.25 or safety_score > 0 or m.future_gain >= 0.45

        -- Native-powered setups never improve a confirmed one-hit normal breakpoint
        -- against an isolated ordinary target. This protects Force/Power/Chain weapons
        -- from spending activation/peril merely for nominal overkill or look-ahead.
        if probe and probe.normal_hits==1 and extra_targets==0 and not pressure
            and ctx and not (ctx.high or ctx.monster or ctx.hard_armor or ctx.disabler) then
            m.useful=false
            m.score=0
            m.normal_one_hit_veto_broad146=true
        end

        -- Force-sword setup loses its value on ordinary bodies that normal
        -- attacks can already remove quickly. Group/static/control bonuses
        -- must not buy another charge against trash (observed client log).
        if tostring(ctx and ctx.template_name or ''):find('^forcesword')
            and not (ctx and (ctx.high or ctx.monster or ctx.hard_armor or ctx.disabler)) then
            local sustained=probe and tonumber(probe.normal_hits) and probe.normal_hits>=3
                and tonumber(probe.powered_hits) and probe.powered_hits<probe.normal_hits
            if not sustained then m.useful=false;m.score=0;m.force_sword_trash_veto146=true end
        end
        if cache then cache[cache_key] = m end
        return m
    end

    -- R17 Saw saw_p1_m1: native WeaponSpecialActivateToggle whose
    -- set_inactive_func accepts only manual_toggle, so the same
    -- action_special_coating_toggle (activation/deactivation_time 0.85,
    -- total 1.3, attack chain 0.875) turns the coating ON and OFF.
    -- special_active selects damage_profile_special_active (cutting_ap_am /
    -- smiter_ap_am): armored 0.75 vs 0.3, super_armor 0.35 vs 0.075, but
    -- unarmored 0.9 vs 1.1, berserker 0.7 vs 1.0, resistant 0.7 vs 0.8.
    -- One comparator for both directions: the live mode against the
    -- opposite mode on the current target, native DamageCalculation through
    -- the shared breakpoint probe, the ON side with the saw_rending_debuff
    -- ramp of its later hits. The stance18 dwell/confirmation is the shared
    -- hysteresis; the toggle is paid only when the fight lasts.
    local saw_probe_r17
    function mod._sms.saw_mode_marginal_r17(actions,action_name,edge,ctx,live)
        local function refused(reason) return {useful=false,score=0,reason=reason} end
        local toggle=type(actions)=='table' and type(edge)=='table' and actions[edge.action_name]
        local unit=type(ctx)=='table' and ctx.status and ctx.status.unit
        if type(live)~='boolean' or type(toggle)~='table' or toggle.kind~='toggle_special' or not unit then
            return refused('SAW_MODE_UNKNOWN')
        end
        local hp=number146(ctx.target_health,0)
        if hp<=0 then return refused('SAW_HEALTH_UNKNOWN') end
        -- The SAME representative L/H action in both modes: the mode only
        -- swaps its damage profile. Initial native contact damage; a sticky
        -- phase uses the same mode's profile, so the ratio stays comparable.
        local entries=mod._sms.normal_moveset_entries(actions,action_name)
        local action,name=mod._sms.best_breakpoint_action(actions,entries,live,ctx)
        if not action then return refused('SAW_ACTION_UNKNOWN') end
        local now=number146(ctx.now,_now())
        local p=saw_probe_r17
        if not (p and p.unit==unit and p.action==action and p.armor==ctx.armor_type and p.zone==ctx.hit_zone
            and math.abs(p.hp-hp)<0.5 and now<p.expires and now>=p.at) then
            local budget=ctx._planner_budget45
            if budget and budget.stop() then return refused('SAW_BUDGET') end
            local ok_n,normal=pcall(mod._sms.estimate_action_damage,action,false,ctx)
            local ok_p,powered=pcall(mod._sms.estimate_action_damage,action,true,ctx)
            p={unit=unit,action=action,name=name,armor=ctx.armor_type,zone=ctx.hit_zone,hp=hp,at=now,
                expires=now+CFG.SMART_MELEE_BREAKPOINT_PROBE_INTERVAL,
                normal=ok_n and number146(normal,0) or 0,powered=ok_p and number146(powered,0) or 0}
            if p.powered>0 and math.ceil(hp/p.powered-1e-9)>=2 and mod._sms.saw_rending_ramp_r17 then
                local r=mod._sms.saw_rending_ramp_r17(action,unit,nil,ctx)
                p.ramp_step=valid146(r) and r>1 and r or nil
            end
            saw_probe_r17=p
        end
        if p.normal<=0 or p.powered<=0 then return refused('SAW_DAMAGE_UNKNOWN') end
        local on_hits=math.max(1,math.ceil(hp/p.powered-1e-9))
        local ramp=p.ramp_step and on_hits>=2 and (1+(on_hits-1)*p.ramp_step)/on_hits or 1
        local on=p.powered*ramp
        on_hits=math.max(1,math.ceil(hp/on-1e-9))
        local off_hits=math.max(1,math.ceil(hp/p.normal-1e-9))
        local live_dmg,alt_dmg=live and on or p.normal,live and p.normal or on
        local live_hits,alt_hits=live and on_hits or off_hits,live and off_hits or on_hits
        -- A target the live mode removes with its next hit never pays the
        -- 0.875 s toggle before the following attack.
        if live_hits<=1 then return refused('SAW_LIVE_ONE_HIT') end
        local saved=live_hits-alt_hits
        local ratio=alt_dmg/live_dmg
        local useful=saved>=2 or saved>=1 and live_hits>=4 or saved>=0 and live_hits>=3 and ratio>=1.15
        local m={useful=useful,ratio_r17=ratio,saved_r17=saved,live_hits_r17=live_hits,alt_hits_r17=alt_hits,
            ramp_r17=ramp,breakpoint_gain=math.max(0,saved),aim_r17=name,
            reason=useful and 'SAW_MODE_GAIN' or 'SAW_MODE_HOLD'}
        m.score=useful and math.min(6,CFG.SMART_MELEE_SOLVER_MODE_SWITCH_COST
            +math.max(0,ratio-1)+math.max(0,saved)*0.5) or 0
        return m
    end

    -- Native 1.14.3 transonic_sword_transonic_knife_p1_m1: these actions'
    -- action_condition_func read inventory_slot_component.special_active
    -- (the *_special windups also keep the 0.5s sweep cadence gate that their
    -- base siblings share). No other L/H node is guarded by the slot bit.
    -- A projected mode is evaluated from this pinned source table; a native
    -- callback is never executed on hypothetical state.
    local transonic_slot_true_m02={action_special_deactivate=true,action_pushfollow_special=true,
        action_start_pushfollow_special_combo=true,action_light_pushfollow_special_combo=true}
    for _,name in ipairs({'action_start_1_special','action_light_1_special','action_heavy_1_special',
        'action_start_2_special','action_light_2_special','action_heavy_2_special',
        'action_start_3_special','action_light_3_special','action_start_4_special'}) do
        transonic_slot_true_m02[name]=true
    end
    function mod._sms.transonic_slot_guard_m02(actions,name)
        if transonic_slot_true_m02[name]~=true then return false end
        -- A listed node without its native guard is not this source graph.
        local action=type(actions)=='table' and actions[name]
        if type(action)~='table' or type(action.action_condition_func)~='function' then return nil end
        return true
    end
    -- First-valid native ordered link under a projected slot bit: an earlier
    -- sibling valid for the same bit shadows the link. Unknown is not valid.
    local function transonic_link_ok_m02(actions,owner,key,link,live)
        if type(owner)~='table' or type(key)~='string' or type(link)~='table' then return false end
        for _,candidate in ipairs(mod._sms.chain_entries(owner,key)) do
            local guard=mod._sms.transonic_slot_guard_m02(actions,candidate.action_name)
            if guard==nil or candidate.condition_func then return false end
            local valid=not guard or live
            if candidate==link then return valid end
            if valid then return false end
        end
        return false
    end
    local function transonic_route_ok_m02(actions,route,name,live)
        local guard=mod._sms.transonic_slot_guard_m02(actions,name)
        if guard==nil or guard and not live then return false end
        local source=actions[route.source_action]
        if route.start_action then
            guard=mod._sms.transonic_slot_guard_m02(actions,route.start_action)
            if guard==nil or guard and not live then return false end
            return transonic_link_ok_m02(actions,source,route.start_chain_key,route.start_entry,live)
                and transonic_link_ok_m02(actions,actions[route.start_action],route.chain_key,route.entry,live)
        end
        return transonic_link_ok_m02(actions,source,route.chain_key,route.entry,live)
    end
    -- L/H entries actually reachable from `node` while the slot holds `live`.
    -- Transitive: an entry counts only through a valid route whose source is
    -- the node or an already reachable attack. With transitive=false (a last
    -- confirmed graph during a transient node) each entry is filtered alone.
    function mod._sms.transonic_mode_entries_m02(actions,node,live,entries,transitive)
        local out={}
        if type(actions)~='table' or type(live)~='boolean' then return out end
        entries=entries or mod._sms.normal_moveset_entries(actions,node)
        local reach={[tostring(node)]=true};local added={}
        local changed,passes=true,0
        while changed and passes<8 do
            changed=false;passes=passes+1
            for _,item in ipairs(entries) do
                if not added[item] then
                    for _,route in ipairs(item.routes27 or {}) do
                        if (transitive==false or reach[route.source_action])
                            and transonic_route_ok_m02(actions,route,item.action_name,live) then
                            added[item]=true;out[#out+1]=item;reach[item.action_name]=true;changed=true
                            break
                        end
                    end
                end
            end
        end
        return out
    end

    -- Fatshark defines Transonic attunement semantically, not as a generic DPS toggle:
    -- Slayer -> Unarmoured/Infested/Maniac and sweeping cleave;
    -- Dueller -> Unyielding/Flak/Carapace and single-target finesse.
    -- The native slot bit is the authoritative mode: its action_condition_func
    -- selects the *_special (Dueller) graph when true and the base (Slayer)
    -- graph when false. The unconditional graph signature lists both, so an
    -- unknown slot bit is no mode and allows no automatic transition.
    function mod._sms.transonic_runtime_mode(ctx)
        if type(ctx)~='table' or type(ctx.slot_mode_m02)~='boolean' then return nil end
        return ctx.slot_mode_m02 and "dueller" or "slayer"
    end

    function mod._sms.transonic_desired_mode(ctx)
        if not ctx then return nil end
        local scene = ctx.scene
        if scene and (tonumber(scene.count) or 0) > 0 then
            local slayer = tonumber(scene.slayer) or 0
            local dueller = tonumber(scene.dueller) or 0
            local current = ctx.transonic_current_mode or mod._sms.transonic_runtime_mode(ctx)
            local hard=tonumber(scene.hard) or 0
            local boss=tonumber(scene.boss) or 0
            if dueller>0 and dueller>=slayer*1.25 and (hard>=2 or boss>0) then return "dueller" end
            if slayer>0 and slayer>=dueller*1.15 then return "slayer" end
            return current
        end
        return ctx.transonic_current_mode or mod._sms.transonic_runtime_mode(ctx)
    end

    function mod._sms.transonic_edge_matches_transition(edge, ctx)
        local current = ctx and ctx.transonic_current_mode or nil
        local desired = ctx and ctx.transonic_desired_mode or nil
        if not current or not desired or current == desired then return false end
        local live=ctx.slot_mode_m02
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        local name=edge and edge.action_name
        local action=type(actions)=='table' and actions[name]
        if type(live)~='boolean' or current~=(live and "dueller" or "slayer") or type(action)~='table'
            or (action.kind~='toggle_special' and action.kind~='toggle_special_with_block') then return false end
        -- Native toggles flip the bit read at start (special_active_at_start).
        -- The guarded deactivate is valid only while the slot is active.
        local guard=mod._sms.transonic_slot_guard_m02(actions,name)
        if guard==nil then return false end
        if guard then return live end
        -- The existing emission admission refuses this name on an active slot.
        if name=="action_special_activate" then return not live end
        -- A generic toggle (action_special_activate_default_start) flips either way.
        return true
    end

    -- DEV30: native toggle_special_with_block (Transonic activate and
    -- deactivate) runs Block.start_block_action, perfect window included,
    -- against melee for block_duration from its start. True when the
    -- committed attacker's blockable hit lands inside that window for a
    -- toggle starting `elapsed` planner seconds from now.
    function mod._sms.toggle_block_covers_dev30(action,ctx,elapsed)
        local window=type(action)=='table' and action.kind=='toggle_special_with_block'
            and tonumber(action.block_duration)
        local tti=type(ctx)=='table' and tonumber(ctx.imminent_tti)
        if not window or window<=0 or not tti or not ctx.incoming_unit then return false end
        local scale=math.max(.1,tonumber(ctx.time_scale27) or 1)
        local start=math.max(0,tonumber(elapsed) or 0)
        if tti<=start+.05 or tti+.05>=start+window/scale then return false end
        local rec=mod._summary and mod._summary.melee
        local pc=_local_player_ctx_raw()
        local ws=pc and _weapon_state(pc)
        return rec~=nil and rec.unit==ctx.incoming_unit and ws~=nil and ws.template==ctx.weapon_template
            and type(_blockability_proven)=='function' and _blockability_proven(pc,ws,rec)==true
    end
    function mod._sms.mode_switch_context_bonus(actions, current_action, next_action, special_active, ctx)
        if not mod._sms.is_transonic_mode_template(ctx) then return -6.0, nil, nil end
        local cache = ctx and ctx.mode_switch_cache or nil
        local cache_key = tostring(current_action)..'>'..tostring(next_action)..'|'..tostring(ctx and ctx.slot_mode_m02)
        if cache and cache[cache_key] then
            local c = cache[cache_key]
            ctx.transonic_current_mode = c.current_mode
            ctx.transonic_desired_mode = c.desired_mode
            return c.gain, c.before, c.after
        end

        -- Source-conditioned graphs: the current node under the live slot bit
        -- versus the actual transition node (its explicit follow-up L/H) under
        -- the projected opposite bit. No graph-name suffix guess.
        local current_mode = mod._sms.transonic_runtime_mode(ctx)
        if not current_mode then return -6.0, nil, nil end
        local live = current_mode == "dueller"
        local current_entries = mod._sms.transonic_mode_entries_m02(actions, current_action, live)
        if #current_entries == 0 and ctx and ctx.moveset_entries and #ctx.moveset_entries > 0 then
            -- During block/stance animation, use the last confirmed graph for this exact weapon.
            current_entries = mod._sms.transonic_mode_entries_m02(actions, current_action, live,
                ctx.moveset_entries, false)
        end
        local alternate_entries = mod._sms.transonic_mode_entries_m02(actions, next_action, not live)
        if #current_entries == 0 or #alternate_entries == 0 then return -6.0, nil, nil end
        local before = mod._sms.entries_frontier_snapshot(actions, current_entries, false, ctx)
        local after = mod._sms.entries_frontier_snapshot(actions, alternate_entries, false, ctx)
        local before_value = tonumber(before.value) or -math.huge
        local after_value = tonumber(after.value) or -math.huge
        if before_value == -math.huge or after_value == -math.huge then return -6.0, before, after end
        local gain = after_value - before_value

        if ctx and (ctx.high or ctx.monster or ctx.hard_armor) then
            local b = math.max(0.001, tonumber(before.attack) or 0)
            local a = math.max(0, tonumber(after.attack) or 0)
            gain = gain + math.max(-1.5, math.min(2.5, (a / b - 1) * 2.0))
                + math.max(-1.0, math.min(1.5, (after.armor - before.armor) * 0.25))
        end
        if ctx and ((tonumber(ctx.cluster) or 0) >= 2 or ctx.dense or ctx.incoming_horde) then
            local crowd = math.max(1, (tonumber(ctx.cluster) or 1) - 1)
            gain = gain + math.max(-2.0, math.min(3.0, (after.aoe - before.aoe) * 0.35 * crowd))
                + math.max(-1.5, math.min(2.0, (after.control - before.control) * 0.12))
        end

        local desired_mode = mod._sms.transonic_desired_mode(ctx)
        ctx.transonic_current_mode = current_mode
        ctx.transonic_desired_mode = desired_mode
        local transition=actions[next_action]
        local on=transition and tonumber(transition.total_time)
        local off=transition and tonumber(transition.total_time_deactivate)
        if current_mode and desired_mode and current_mode~=desired_mode and on and off
            and on>0 and off>0 and on<math.huge and off<math.huge then
            local scene=ctx.scene
            local s,d=tonumber(scene.slayer) or 0,tonumber(scene.dueller) or 0
            local advantage=desired_mode=='slayer' and s-d or d-s
            local share=math.max(0,advantage)/math.max(1,s+d)
            local scale=mod._sms.action_time_scale18 and mod._sms.action_time_scale18(ctx,transition)
                or math.max(.1,tonumber(ctx.time_scale27) or 1)
            local horizon=math.max(.75,CFG.SMART_MELEE_SOLVER_HORIZON)
            local lost=math.min(1,(on+off)/(scale*horizon))*math.max(0,before_value)
            if ctx.speed_remaining18 and ctx.speed_remaining18>0 then
                -- Setup spends part of an observed temporary attack-speed window.
                lost=lost+math.min(ctx.speed_remaining18,on/scale)/horizon*math.max(0,before_value)
            end
            -- DEV30: the switch itself guards a blockable hit of the
            -- committed attacker, so its block window is not lost offense.
            if mod._sms.toggle_block_covers_dev30(transition,ctx,0) then
                local covered=math.min(tonumber(transition.block_duration),live and off or on)/scale
                lost=math.max(0,lost-covered/horizon*math.max(0,before_value))
                ctx.transonic_block_credit_dev30=true
            end
            gain=gain+math.max(0,after_value)*share-lost
        else
            gain=-6.0
        end

        gain = math.max(-8.0, math.min(8.0, gain))
        if cache then cache[cache_key] = {
            gain = gain, before = before, after = after,
            current_mode = current_mode, desired_mode = desired_mode,
        } end
        return gain, before, after
    end

    function mod._sms.is_shock_maul_direct_special(action, edge, ctx)
        if not edge or (edge.kind ~= "special" and edge.kind ~= "special_hold") then return false end
        if type(action) ~= "table" or not _melee_action_direct_damage(action) then return false end
        if mod._sms.is_shock_maul_template(ctx) then return true end
        local desc = mod._sms.action_descriptor(action, edge.action_name)
        return action.activate_special_during_sweep == true
            or mod._sms._contains_any(desc, { "blunt_shock_active", "shockmaul", "shock_maul", "power_maul_p2" })
    end

end
