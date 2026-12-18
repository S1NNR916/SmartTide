-- Responsibility: Bounded legal melee combo look-ahead and safety rules
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 7 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._sms.preferred_special_edge(actions, action_name, special_active, ctx, deactivate_only42)
        if not ctx or ctx.suppress_special or ctx.force_normal_attack then return nil end
        local edges = mod._sms.decision_edges(actions, action_name)
        for i = 1, #edges do
            local edge = edges[i]
            if edge.kind == "special" or edge.kind == "special_hold" then
                local target = actions[edge.action_name]
                local behavior = mod._sms.special_behavior(edge, target, actions, ctx)
                edge._sms_special_behavior = behavior
                if behavior == "deactivation" and mod._sms.is_arc_maul_template(ctx) then
                    local should, why = mod._sms.arc_should_deactivate(ctx)
                    if should and mod._sms.edge_safety(edge, target,
                        mod._sms.action_features(target, false, ctx.armor_type), ctx, 0) then
                        mod:info("SMARTMELEE ARC manual-off template=%s charges=%s reason=%s nearby=%d",
                            tostring(ctx.template_name), tostring(ctx.special_charges or "-"), why,
                            tonumber(ctx.scene and ctx.scene.count) or 0)
                        return edge, 3.0, nil, { useful = true, policy = "arc-manual-off", why = why }
                    end
                elseif not deactivate_only42 and behavior == "activation" and not special_active and ctx.special_ready ~= false then
                    local m = mod._sms.activation_marginal(actions, action_name, edge.action_name, ctx)
                        or {useful=false,score=0,reason='activation-evidence-unavailable'}
                    local resource_ok, arc_units, arc_target_units, arc_decisive = mod._sms.arc_activation_charge_policy(ctx, m)
                    local scene = ctx.scene or {}
                    local arc = mod._sms.is_arc_maul_template(ctx)
                    -- Arc lightning is uniquely valuable for shields and electrocuted clusters,
                    -- even if the generic normal-vs-powered static profile scorer misses the chain.
                    local arc_override = arc and (
                        (tonumber(scene.shield) or 0) > 0
                        or ((tonumber(scene.electrocuted) or 0) >= 2 and (tonumber(scene.tight_count) or 0) >= 2))
                    -- Non-finite marginal scores are always fail-closed,
                    -- even when tonumber(value) returns NaN instead of nil.
                    local useful = (m.useful==true or arc_override) and type(m.score)=='number'
                        and m.score==m.score and math.abs(m.score)<math.huge
                    if arc then
                        local arc_key = table.concat({ tostring(ctx.template_name), tostring(ctx.special_charges or "-"),
                            tostring(ctx.special_charge_required or "-"), tostring(arc_units), tostring(arc_target_units),
                            tostring(arc_decisive), tostring(resource_ok), tostring(useful),
                            tostring(scene.shield or 0), tostring(scene.electrocuted or 0) }, "|")
                        if arc_key ~= mod._smart_melee_arc_batch_diag then
                            mod._smart_melee_arc_batch_diag = arc_key
                            mod:info("SMARTMELEE ARC batch template=%s charges=%s required=%s units=%d target=%d decisive=%s useful=%s allow=%s shield=%d electro=%d",
                                tostring(ctx.template_name or ""), tostring(ctx.special_charges or "-"),
                                tostring(ctx.special_charge_required or "-"), tonumber(arc_units) or 0,
                                tonumber(arc_target_units) or 0, tostring(arc_decisive), tostring(useful),
                                tostring(resource_ok), tonumber(scene.shield) or 0, tonumber(scene.electrocuted) or 0)
                        end
                    end
                    if useful and resource_ok and mod._sms.edge_safety(edge, target,
                        mod._sms.action_features(target, true, ctx.armor_type), ctx, 0) then
                        return edge, m.score, m.after and m.after.action_name, m
                    end
                    local function diagnostic146(v)
                        v=tonumber(v)
                        return type(v)=='number' and v==v and math.abs(v)<math.huge and v or 0
                    end
                    local diag_key = table.concat({ tostring(ctx.template_name), tostring(edge.action_name), "activation",
                        tostring(useful), tostring(m.reason or "-"), tostring(ctx.wave_tier146 or "-"),
                        tostring(m.breakpoint_gain), string.format("%.2f",diagnostic146(m.aoe_gain)),
                        string.format("%.2f",diagnostic146(m.armor_gain)), string.format("%.2f",diagnostic146(m.static_gain)) }, "|")
                    if diag_key ~= mod._smart_melee_special_gate_diag then
                        mod._smart_melee_special_gate_diag = diag_key
                        mod:info("SMARTMELEE SPECIAL gate template=%s behavior=activation action=%s useful=%s bp=%s aoe=%.2f control=%.2f armor=%.2f future=%.2f static=%.2f reason=%s tier=%s",
                            tostring(ctx.template_name or ""), tostring(edge.action_name or "-"), tostring(useful),
                            tostring(m.breakpoint_gain or 0), diagnostic146(m.aoe_gain), diagnostic146(m.control_gain),
                            diagnostic146(m.armor_gain), diagnostic146(m.future_gain), diagnostic146(m.static_gain),
                            tostring(m.reason or "-"), tostring(ctx.wave_tier146 or "-"))
                    end
                elseif not deactivate_only42 and behavior == "direct" and mod._sms.is_shock_maul_direct_special(target, edge, ctx) then
                    local m = mod._sms.direct_primer_special_marginal(actions, action_name, edge, ctx)
                    local shock_ready = (tonumber(ctx.now) or _now()) >= (tonumber(mod._smart_melee_shock_next_t) or 0)
                    local diag_key = table.concat({ tostring(ctx.template_name), tostring(edge.action_name), "direct_primer",
                        tostring(m.useful), tostring(shock_ready), string.format("%.2f", m.score or 0),
                        string.format("%.2f", m.attack_ratio or 0) }, "|")
                    if diag_key ~= mod._smart_melee_special_gate_diag then
                        mod._smart_melee_special_gate_diag = diag_key
                        mod:info("SMARTMELEE SPECIAL primer template=%s action=%s policy=%s useful=%s cooldown_ok=%s score=%.2f attack_ratio=%.2f control=%.2f electrocuted=%s captain=%s monster=%s shield=%s",
                            tostring(ctx.template_name or ""), tostring(edge.action_name or "-"),
                            tostring(m.policy or "shock"), tostring(m.useful), tostring(shock_ready),
                            tonumber(m.score) or 0, tonumber(m.attack_ratio) or 0, tonumber(m.control) or 0,
                            tostring(m.electrocuted), tostring(m.captain), tostring(m.monster), tostring(m.shield))
                        if ctx.rager137 then
                            mod:info("SMARTMANIAC137 maul-special target=%s dist=%.2f prime=%s reason=%s safe_pending=%s",
                                tostring(ctx.rec and ctx.rec.name or ctx.status and ctx.status.name or '-'),
                                tonumber(ctx.status and ctx.status.distance) or 99,
                                tostring(m.rager_prime137), tostring(m.rager_reason137), tostring(shock_ready))
                        end
                    end
                    if shock_ready and m.useful and mod._sms.edge_safety(edge, target,
                        mod._sms.action_features(target, true, ctx.armor_type), ctx, 0) then
                        edge._sms_forces_special_active = true
                        return edge, m.score, edge.action_name, m
                    end
                elseif not deactivate_only42 and behavior=="mode_toggle" and ctx.template_name=="crowbar_p1_m1" then
                    local status=ctx.status
                    local victim=status and status.unit
                    if type(special_active)~="boolean" or special_active~=ctx.runtime_special_active
                        or not victim or not HEALTH_ALIVE[victim] or status.visible==false or status.reachable==false
                        or ctx.reticle_checked~=true or not ctx.ordered_native27 then return end
                    local m=mod._sms.activation_marginal(actions,action_name,edge.action_name,ctx)
                    local after=m and m.useful and m.after
                    local hit=after and actions[after.action_name]
                    local useful=hit and hit.kind=="sweep" and m.activation_route27
                        and m.activation_route27.entry==edge.entry and m.activation_route27.chain_key==edge.chain_key
                        and type(m.score)=="number" and m.score<math.huge and m.score>=CFG.SMART_MELEE_SOLVER_MODE_SWITCH_THRESHOLD
                        and type(after.hit_delay)=="number" and after.hit_delay>0 and after.hit_delay<math.huge
                        and mod._sms.edge_safety(edge,hit,nil,ctx,0,nil,after.hit_delay)
                    local desired=special_active
                    if useful then desired=not special_active end
                    if mod._sms.stance18:allow(ctx.template_name,special_active,desired,ctx.now,victim) and useful then
                        edge.crowbar_target143=victim
                        return edge,m.score,after.action_name,m
                    end
                elseif not deactivate_only42 and behavior=="mode_toggle" and ctx.template_name=="saw_p1_m1" then
                    -- R17: one comparator for both directions of the coating.
                    local status=ctx.status
                    local victim=status and status.unit
                    local m=victim and HEALTH_ALIVE[victim] and status.visible~=false and status.reachable~=false
                        and type(special_active)=="boolean" and special_active==ctx.runtime_special_active
                        and mod._sms.saw_mode_marginal_r17(actions,action_name,edge,ctx,special_active) or nil
                    local useful=m and m.useful==true and type(m.score)=="number" and m.score==m.score
                        and m.score>=CFG.SMART_MELEE_SOLVER_MODE_SWITCH_THRESHOLD and m.score<math.huge
                    local desired=special_active
                    if useful then desired=not special_active end
                    local allowed,why=false,'no-evidence'
                    if m then allowed,why=mod._sms.stance18:allow(ctx.template_name,special_active,desired,ctx.now,victim) end
                    local diag_key=table.concat({"saw_r17",tostring(special_active),tostring(useful),tostring(why),
                        tostring(m and m.reason or "-"),tostring(m and m.live_hits_r17 or "-"),tostring(m and m.alt_hits_r17 or "-")},"|")
                    if diag_key~=mod._smart_melee_special_gate_diag then
                        mod._smart_melee_special_gate_diag=diag_key
                        mod:info("SMARTMELEE SAW_R17 coating live=%s switch=%s gate=%s reason=%s hits=%s->%s ratio=%.2f ramp=%.2f armor=%s",
                            tostring(special_active),tostring(useful and allowed or false),tostring(why),
                            tostring(m and m.reason or "-"),tostring(m and m.live_hits_r17 or "-"),
                            tostring(m and m.alt_hits_r17 or "-"),tonumber(m and m.ratio_r17) or 0,
                            tonumber(m and m.ramp_r17) or 1,tostring(ctx.armor_type or "-"))
                    end
                    if useful and allowed and mod._sms.edge_safety(edge,target,
                        mod._sms.action_features(target,false,ctx.armor_type),ctx,0) then
                        edge.saw_target_r17=victim
                        return edge,m.score,m.aim_r17,m
                    end
                elseif not deactivate_only42 and behavior == "mode_toggle" and mod._sms.is_transonic_mode_template(ctx) then
                    local gain, _, after = mod._sms.mode_switch_context_bonus(actions, action_name, edge.action_name, false, ctx)
                    local edge_ok = mod._sms.transonic_edge_matches_transition(edge, ctx)
                    -- Always update hysteresis, including samples preferring the current stance.
                    local stable18=mod._sms.transonic_transition_allowed18(ctx)
                    local useful = edge_ok and gain >= CFG.SMART_MELEE_SOLVER_MODE_SWITCH_THRESHOLD and stable18
                    local scene = ctx.scene or {}
                    local diag_key = table.concat({ tostring(ctx.template_name), tostring(edge.action_name), "mode_toggle",
                        tostring(useful), tostring(edge_ok), tostring(ctx.stance_reason18), string.format("%.2f", gain or -99),
                        tostring(ctx.moveset_signature or "-"),
                        tostring(math.floor((tonumber(scene.slayer) or 0) * 2)),
                        tostring(math.floor((tonumber(scene.dueller) or 0) * 2)) }, "|")
                    if diag_key ~= mod._smart_melee_special_gate_diag then
                        mod._smart_melee_special_gate_diag = diag_key
                        mod:info("SMARTMELEE MODE32 scene template=%s action=%s gain=%.2f switch=%s edge_ok=%s reason=%s current=%s desired=%s slayer=%.2f dueller=%.2f total=%d graph=%s block_credit=%s",
                            tostring(ctx.template_name or ""), tostring(edge.action_name or "-"), tonumber(gain) or -99,
                            tostring(useful), tostring(edge_ok), tostring(ctx.stance_reason18 or "-"), tostring(ctx.transonic_current_mode or "-"),
                            tostring(ctx.transonic_desired_mode or "-"), tonumber(scene.slayer) or 0,
                            tonumber(scene.dueller) or 0, tonumber(scene.count) or 0,
                            tostring(ctx.moveset_signature or "-"), tostring(ctx.transonic_block_credit_dev30 == true))
                    end
                    if useful and mod._sms.edge_safety(edge, target,
                        mod._sms.action_features(target, false, ctx.armor_type), ctx, 0) then
                        return edge, gain, after and after.action_name, { useful = true, score = gain, after = after }
                    end
                end
            end
        end
        return nil
    end

    function mod._sms.edge_safety(edge, target, features, ctx, elapsed, prediction141, absolute_impact)
        if type(edge)~='table' or type(target)~='table' or type(ctx)~='table'
            or type(elapsed)~='number' or elapsed~=elapsed then return false end
        local tti = tonumber(ctx.imminent_tti)
        if not tti or tti <= 0 then return true end
        local scale=tonumber(ctx.time_scale27) or 1
        if scale~=scale or scale<=0 or scale==math.huge then scale=1 end
        scale=math.max(.1,scale)
        local hit_at = elapsed + mod._sms.edge_time(edge, target, ctx, elapsed)
            + math.max(0,(tonumber(edge and edge._sms_charge_hold) or 0)
                -(tonumber(edge and edge._sms_charge_baseline) or 0))/scale
        if type(absolute_impact)=='number' and absolute_impact==absolute_impact
            and absolute_impact>=0 and absolute_impact<math.huge then hit_at=absolute_impact end
        -- P3 combo search already converted native chain/charge clocks into a
        -- single absolute impact forecast. Keep the existing defense vetoes.
        if edge and edge._sms_combo27 and tonumber(edge._sms_impact27) then
            hit_at=edge._sms_impact27
        end
        if target and (_melee_action_direct_damage(target) or target.kind == "push") then
            -- We may intentionally attack through an ordinary horde swing only if our real hit/control
            -- window happens first. Elite/special/monster pressure is left to the defense arbiter.
            if ctx.incoming_horde and hit_at + CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_PAD < tti then return true end
            local policy141=mod.smart_tactics141
            if policy141 and prediction141 and elapsed==0 then
                local approved=policy141.verified_lethal_before_hit(ctx,prediction141,hit_at)
                if approved then return true end
            end
            return hit_at + CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_PAD < tti and not ctx.high
        end
        -- DEV30: a native toggle with block guards the committed attacker's
        -- blockable hit inside its block window; that is not a spent window.
        if mod._sms.toggle_block_covers_dev30 and mod._sms.toggle_block_covers_dev30(target,ctx,elapsed) then
            return true
        end
        -- Never spend an imminent-hit window on charging/revving/resetting. If there is enough time,
        -- look-ahead may still choose setup because the later powered path can repay the setup cost.
        local prepare=elapsed + (tonumber(edge.prep_time) or 0)/scale + 0.20
        if edge.kind=="reset" then prepare=math.max(prepare,hit_at) end
        return prepare < tti
    end

    function mod._sms.search(actions, action_name, special_active, ctx, depth, elapsed, seen, root_comparison, slot_state24, timing_state24)
        if depth <= 0 or elapsed >= CFG.SMART_MELEE_SOLVER_HORIZON then return 0, {}, nil end
        local budget=ctx._planner_budget45
        if budget and budget.stop() then return 0,{},nil end
        -- The direct primer has already passed the same-origin complete
        -- phase comparison and its native admission/resource/utility gates.
        -- Do not overwrite that comparison with initial-only recursive DPS.
        local evidence=root_comparison and root_comparison.evidence
        if elapsed==0 and evidence and evidence.phase_normal23 and evidence.phase_special23 then
            local edge=root_comparison.preferred
            local normal,special=evidence.phase_normal23,evidence.phase_special23
            local wins=(special.projected_lethal and (not normal.projected_lethal
                or special.projected_lethal<normal.projected_lethal))
                or (not normal.projected_lethal and special.value>normal.value)
            if edge and evidence.useful and wins and type(special.value)=="number"
                and math.abs(special.value)<math.huge and edge.action_name==special.action_name
                and (not budget or not budget.stop()) then
                return special.value,{edge},edge.action_name
            end
            return 0,{},nil
        end
        if elapsed==0 then slot_state24=ctx.contact_slot24 end
        local node_key = tostring(action_name) .. "|" .. tostring(special_active == true) .. "|" .. tostring(depth)
        if slot_state24 or ctx.ordered_native27 then
            -- Do not merge distinct native resource/exit timelines in the old 100ms memo bucket.
            node_key=node_key..'|'..mod._sms.contact_slot_key25(slot_state24)..'|'..tostring(elapsed)
                ..'|'..tostring(timing_state24 and timing_state24.sweep_start23)
                ..'|'..tostring(timing_state24 and timing_state24.action_scale18)
                ..'|'..tostring(timing_state24 and timing_state24.powered)..'|'..tostring(timing_state24 and timing_state24.special_expiry)
        end
        seen = seen or {}
        seen._memo = seen._memo or {}
        -- Two legal routes inside one tenth of a second can straddle a
        -- strike deadline or the expiry of a speed buff.
        local memo_key = node_key .. "|" .. tostring(elapsed)
        local cached = seen._memo[memo_key]
        if cached then return cached.score, cached.seq, cached.aim end
        if (seen[node_key] or 0) >= 2 then return -0.05, {}, nil end
        seen[node_key] = (seen[node_key] or 0) + 1

        local best_score, best_seq, best_aim = -math.huge, nil, nil
        local edges = root_comparison and root_comparison.edges or mod._sms.decision_edges(actions, action_name)
        local normal_best, normal_attack_best = mod._sms.frontier_value(actions, action_name, special_active == true, ctx,timing_state24)
        local normal_reachable = mod._sms.reachable_frontier_snapshot(actions, action_name, special_active == true, ctx,timing_state24).value

        for i = 1, #edges do
            if budget and budget.stop() then break end
            local edge = edges[i]
            local preferred=root_comparison and edge==root_comparison.preferred
            local target = actions[edge.action_name]
            local is_special = edge.kind == "special" or edge.kind == "special_hold"
            local behavior = is_special and mod._sms.special_behavior(edge, target, actions, ctx) or nil
            edge._sms_special_behavior = behavior
            local special_setup = behavior == "activation"
            local special_toggle = behavior == "mode_toggle"
            local special_lane = edge._sms_special_lane == true
            local next_special = special_active == true
            local skip = type(target)~='table' or (is_special and (behavior=='unknown' or behavior=='utility' or behavior=='parry')) or false
            -- The ordinary idle executor admits special or L/H roots, not a
            -- generic running-action reset. Do not rank that non-executable
            -- pseudo-root ahead of a legal attack. Native guard-associated
            -- routes and the independent mandatory defense owner are unchanged.
            if elapsed==0 and ctx.root_native_running18==false and edge.kind=='reset' then skip=true end

            -- Same first-action geometry gate as the native decision engine.
            -- Never impose the current pose on later hypothetical combo nodes.
            local root_geometry22=ctx and ctx.status and ctx.status.action_geometry22
            if elapsed==0 and type(root_geometry22)=='table' and not special_lane
                and (edge.kind=='light' or edge.kind=='heavy') then
                local proof=root_geometry22[edge.action_name]
                if not proof or proof.action~=target then skip=true end
            end

            if special_lane and ctx and (ctx.suppress_special or ctx.force_normal_attack
                or (mod._sms.is_mechanicus_power_sword_template(ctx)
                    and (not ctx.special_lane_committed or elapsed>0))
                or ctx.special_lane_spend_ok == false
                or (ctx.special_ready == false and ctx.special_lane_committed ~= true)) then
                skip = true
            elseif ctx and ctx.force_normal_attack
                and edge.kind ~= "light" and edge.kind ~= "heavy" and edge.kind ~= "reset" then
                -- Mandatory post-special fallback: only a normal L/H edge may finish it. A reset is
                -- allowed solely to reach that L/H lane from the current runtime action node.
                skip = true
            elseif is_special and ctx and ctx.suppress_special then
                -- A just-fired special is waiting for a real post-condition. Special cannot recurse.
                skip = true
            elseif behavior == "parry" or behavior == "deactivation" then
                -- Manual-off of Arc is a root-only decision, never a hypothetical search branch.
                skip = true
            elseif special_toggle then
                -- Mode switches are real runtime transactions, not search-tree flips.
                -- Only preferred_special_edge may authorize a transonic switch.
                if (mod._sms.is_transonic_mode_template(ctx) or ctx.template_name=="crowbar_p1_m1"
                    or ctx.template_name=="saw_p1_m1") and not preferred then skip = true end
                -- Transonic stance is carried by the runtime action graph itself. Do not manufacture
                -- a stance transition by flipping inventory_slot_component.special_active.
                if not mod._sms.is_transonic_mode_template(ctx) then next_special = not next_special end
            elseif special_setup then
                if next_special or (ctx and ctx.special_ready == false) then skip = true else next_special = true end
            elseif special_lane and edge._sms_forces_special_active == true then
                -- DEV34: an ordinary destination on the special lane stays unpowered.
                next_special = true
            end

            local marginal = nil
            if not skip and special_setup then
                marginal = preferred and root_comparison.evidence
                    or mod._sms.activation_marginal(actions, action_name, edge.action_name, ctx,timing_state24)
                -- Every activation is fail-closed on useful combat gain. Charge/full meter alone is
                -- never value; ordinary single-target overkill cannot buy an activation either.
                if not preferred and (not marginal or not marginal.useful) then skip = true end
                -- The fallback tree is NOT allowed to bypass the root-only Arc charge,
                -- target-presence and failed-activation cooldown gates. Otherwise the solver
                -- selects another special just after preferred_special_edge correctly rejected it.
                if not skip and not preferred and mod._sms.is_arc_maul_template(ctx) then
                    local allowed = mod._sms.arc_activation_charge_policy(ctx, marginal)
                    if not allowed then skip = true end
                end
            end

            if not skip then
                local eval_special = edge._sms_forces_special_active == true and true or next_special
                local slot24,start24,scale24,windup24,exact_step24,event25
                local eval_ctx=ctx
                local current_terminal25=false
                if slot_state24 or ctx.ordered_native27 then
                    local timing=timing_state24 or {node=action_name,path={},elapsed=elapsed,prev_hit_delay=0,contact_slot24=slot_state24}
                    exact_step24,scale24,start24,windup24,event25,slot24=mod._sms.combo_edge_time18(edge,target,ctx,timing)
                    local source=slot_state24
                    if elapsed==0 and ctx.committed_forecast25 and start24~=nil then
                        local credited=mod._sms.decision_engine.committed_credit25(
                            {path={},damage={},contact_slot24=source},ctx.committed_forecast25,
                            windup24 or start24,{ctx.target_health},CFG.SMART_MELEE_SOLVER_HORIZON)
                        source=credited.contact_slot24
                        local checked={};for k,v in pairs(timing) do checked[k]=v end
                        checked.contact_slot24=source
                        local step,scale,start,windup,event,arrival=mod._sms.combo_edge_time18(edge,target,ctx,checked)
                        if step==exact_step24 and scale==scale24 and start==start24 and windup==windup24 and event==event25 then slot24=arrival
                        else exact_step24=nil;slot24=nil;current_terminal25=true end
                        local hp=tonumber(ctx.target_health)
                        local amount=credited.damage and credited.damage[1] or 0
                        if hp and amount>0 and amount<hp then
                            local view=mod._sms.scene18.snapshot(ctx,credited,{hp},false)
                            if view then
                                eval_ctx=view;eval_ctx.utility_cache={}
                            end
                        elseif hp and amount>=hp then
                            -- Do not switch a real target on a predicted death.
                            current_terminal25=true
                        end
                    end
                    if slot_state24 and target.kind=='sweep' then eval_special=mod._sms.contact_slot_power24(slot24)
                    elseif ctx.hammer146 and timing_state24 and start24~=nil and target.kind=='sweep' then
                        eval_special=timing_state24.powered==true and timing_state24.special_expiry~=nil
                            and start24<timing_state24.special_expiry
                    end
                end
                local immediate, features, damage = mod._sms.attack_utility(target, eval_special, eval_ctx)
                local step_time = exact_step24 or mod._sms.edge_time(edge, target, ctx, elapsed)
                if type(step_time)=='number' and step_time==step_time and step_time>0 and step_time<math.huge
                    and not (ctx.ordered_native27 and elapsed>0 and not exact_step24)
                    and not (damage and damage.phase_unknown22 and behavior == "direct" and not preferred)
                    and mod._sms.edge_safety(edge, target, features, ctx, elapsed) then
                    if edge.kind == "reset" then immediate = immediate - CFG.SMART_MELEE_SOLVER_RESET_COST end
                    if special_setup then
                        immediate = immediate - CFG.SMART_MELEE_SOLVER_SPECIAL_SETUP_COST
                        local after_value = marginal and marginal.after and marginal.after.value or (not ctx.ordered_native27 and mod._sms.reachable_frontier_snapshot(actions, action_name, true, ctx).value) or -math.huge
                        if after_value > -math.huge and normal_reachable > -math.huge then
                            local gain = after_value - normal_reachable
                            if gain > 0 then immediate = immediate + gain * CFG.SMART_MELEE_SOLVER_SETUP_GAIN_WEIGHT end
                        end
                        if marginal and type(marginal.score)=='number' then immediate = immediate + marginal.score end
                    elseif special_toggle then
                        immediate = immediate - CFG.SMART_MELEE_SOLVER_MODE_SWITCH_COST
                        local mode_gain = preferred and (edge.crowbar_target143 or edge.saw_target_r17) and root_comparison.gain
                            or mod._sms.mode_switch_context_bonus(actions, action_name, edge.action_name, next_special, ctx)
                        immediate = immediate + mode_gain
                    end

                    if edge.kind == "push" then
                        local crowd = math.max(1, tonumber(ctx.cluster) or 1)
                        immediate = immediate + math.min(2.5, crowd * 0.35)
                        if not ctx.dense and not ctx.incoming_horde then immediate = immediate - 1.0 end
                    end
                    if behavior == "direct" and preferred then
                        local utility_gain=root_comparison.evidence and root_comparison.evidence.utility_gain or 0
                        immediate=immediate+math.max(0,root_comparison.gain-math.max(0,utility_gain))
                    elseif behavior == "direct" then
                        immediate = immediate - mod._sms.direct_special_penalty(edge, target, features, immediate,
                            normal_best, normal_attack_best, ctx)
                    end

                    local consumed_special = next_special
                    if not slot_state24 and features and features.direct and next_special and not special_toggle then
                        if ctx.persistent_mode_after_action18 then
                            consumed_special=ctx.persistent_mode_after_action18(target,features.special_variant)
                        else
                            -- Other powered variants may be consumed on contact.
                            consumed_special=not features.special_variant
                        end
                    end
                    if not exact_step24 and preferred and (special_setup or special_toggle)
                        and type(target.total_time)=='number' and target.total_time<math.huge then
                        local projected=mod._sms.action_time_scale18(ctx,target,elapsed)
                        step_time=math.max(step_time,target.total_time/projected)
                    end
                    if not slot_state24 and special_setup and marginal and marginal.impact_cooldown146 then
                        consumed_special=step_time<marginal.impact_cooldown146.expires
                    end
                    local next_slot24,next_timing24
                    if slot24 and start24~=nil and event25~=nil then
                        if target.kind=='sweep' then
                            -- Use the same native conditional abort/sticky descriptors.
                            -- Unsupported delayed damage stays terminal in this fallback.
                            local pred={}
                            for k,v in pairs(damage or {}) do pred[k]=v end
                            local victim=ctx.targets and ctx.targets[1] or ctx.status
                            pred.forced_abort22=mod._sms.forced_primary_abort22(target,eval_special,victim,ctx)
                            if not budget or not budget.stop() then
                                pred.sticky_contact22=mod._sms.sticky_contact22(target,eval_special,ctx,victim)
                            end
                            next_slot24=mod._sms.contact_slot_hit24(slot24,target,eval_special,ctx,pred,start24,event25,scale24)
                        else
                            next_slot24=mod._sms.contact_setup25(slot24,target,ctx,start24,scale24)
                        end
                        if next_slot24 then
                            -- The next request must advance the same pending activation,
                            -- exit and finish; do not assume completion at input time.
                            local advanced=mod._sms.contact_slot_at24(next_slot24,elapsed+step_time)
                            consumed_special=mod._sms.contact_slot_power24(advanced)
                            next_slot24=advanced
                            next_timing24={node=edge.action_name,path={true},elapsed=elapsed+step_time,
                                sweep_start23=start24,action_scale18=scale24,prev_hit_delay=0,contact_slot24=next_slot24}
                        end
                    end
                    local future, tail, future_aim = 0, {}, nil
                    -- A non-sweep setup with unsupported activation timing is
                    -- still an admitted root candidate, not an invented charge.
                    if ctx.ordered_native27 and not slot_state24 and exact_step24 and start24~=nil then
                        if ctx.hammer146 and target.kind~='sweep' then
                            local prior=timing_state24 or {node=action_name,path={},elapsed=elapsed,
                                prev_hit_delay=0,powered=special_active,special_expiry=ctx.hammer146.expires}
                            next_timing24=mod._sms.ordered_setup_state27(actions,ctx,prior,edge)
                            if next_timing24 then consumed_special=next_timing24.powered end
                        else
                            next_timing24={node=edge.action_name,path={true},elapsed=elapsed+step_time,
                                sweep_start23=start24,action_scale18=scale24,prev_hit_delay=0,powered=consumed_special}
                            -- Existing native hammer contact projection remains
                            -- authoritative; no invented second powered fallback hit.
                            if ctx.hammer146 then next_timing24=nil end
                        end
                    end
                    if next_timing24 and ctx.ordered_native27 and target.kind~='sweep'
                        and not mod._sms.route_input28(next_timing24,ctx,edge) then next_timing24=nil end
                    local resource_continue=(not slot_state24 or next_slot24 and next_slot24.known)
                        and (not ctx.ordered_native27 or next_timing24~=nil)
                    if resource_continue and not current_terminal25 and not (damage and damage.phase_unknown22) and elapsed + step_time < CFG.SMART_MELEE_SOLVER_HORIZON then
                        future, tail, future_aim = mod._sms.search(actions, edge.action_name, consumed_special,
                            ctx, depth - 1, elapsed + step_time, seen,nil,next_slot24,next_timing24)
                    end
                    local speed_weight = 1 / math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP, step_time)
                    local future_discount = (special_setup or special_toggle)
                        and CFG.SMART_MELEE_SOLVER_SPECIAL_FUTURE_DISCOUNT
                        or CFG.SMART_MELEE_SOLVER_DISCOUNT
                    local score = immediate * math.min(2.2, 0.55 + speed_weight * 0.28)
                        + future_discount * future
                    if score > best_score and score < math.huge then
                        best_score = score
                        best_seq = { edge }
                        for j = 1, #tail do best_seq[#best_seq + 1] = tail[j] end
                        best_aim = (_melee_action_direct_damage(target) and edge.action_name) or future_aim
                    end
                end
            end
        end
        seen[node_key] = seen[node_key] - 1
        -- The caller keeps any already certified exact choice. An interrupted
        -- fallback/special comparison cannot publish a partial winner.
        if budget and budget.stop() then return 0,{},nil end
        if not best_seq then
            seen._memo[memo_key] = { score = -0.5, seq = {}, aim = nil }
            return -0.5, {}, nil
        end
        seen._memo[memo_key] = { score = best_score, seq = best_seq, aim = best_aim }
        return best_score, best_seq, best_aim
    end

end
