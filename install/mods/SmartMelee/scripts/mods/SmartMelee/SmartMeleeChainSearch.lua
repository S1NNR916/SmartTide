-- Responsibility: Bounded legal melee combo look-ahead and safety rules
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 7 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._sms.preferred_special_edge(actions, action_name, special_active, ctx)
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
                elseif behavior == "activation" and not special_active and ctx.special_ready ~= false then
                    local m = mod._sms.activation_marginal(actions, action_name, edge.action_name, ctx)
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
                    local useful = (m.useful==true and type(m.score)=='number'
                        and m.score==m.score and math.abs(m.score)<math.huge) or arc_override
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
                        tostring(useful), tostring(m.breakpoint_gain), string.format("%.2f",diagnostic146(m.aoe_gain)),
                        string.format("%.2f",diagnostic146(m.armor_gain)), string.format("%.2f",diagnostic146(m.static_gain)) }, "|")
                    if diag_key ~= mod._smart_melee_special_gate_diag then
                        mod._smart_melee_special_gate_diag = diag_key
                        mod:info("SMARTMELEE SPECIAL gate template=%s behavior=activation action=%s useful=%s bp=%s aoe=%.2f control=%.2f armor=%.2f future=%.2f static=%.2f",
                            tostring(ctx.template_name or ""), tostring(edge.action_name or "-"), tostring(useful),
                            tostring(m.breakpoint_gain or 0), diagnostic146(m.aoe_gain), diagnostic146(m.control_gain),
                            diagnostic146(m.armor_gain), diagnostic146(m.future_gain), diagnostic146(m.static_gain))
                    end
                elseif behavior == "direct" and mod._sms.is_shock_maul_direct_special(target, edge, ctx) then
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
                elseif behavior == "mode_toggle" and mod._sms.is_transonic_mode_template(ctx) then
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
                        mod:info("SMARTMELEE MODE32 scene template=%s action=%s gain=%.2f switch=%s edge_ok=%s reason=%s current=%s desired=%s slayer=%.2f dueller=%.2f total=%d graph=%s",
                            tostring(ctx.template_name or ""), tostring(edge.action_name or "-"), tonumber(gain) or -99,
                            tostring(useful), tostring(edge_ok), tostring(ctx.stance_reason18 or "-"), tostring(ctx.transonic_current_mode or "-"),
                            tostring(ctx.transonic_desired_mode or "-"), tonumber(scene.slayer) or 0,
                            tonumber(scene.dueller) or 0, tonumber(scene.count) or 0,
                            tostring(ctx.moveset_signature or "-"))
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
        -- Never spend an imminent-hit window on charging/revving/resetting. If there is enough time,
        -- look-ahead may still choose setup because the later powered path can repay the setup cost.
        return elapsed + (tonumber(edge.prep_time) or 0)/scale + 0.20 < tti
    end

    function mod._sms.search(actions, action_name, special_active, ctx, depth, elapsed, seen, root_comparison)
        if depth <= 0 or elapsed >= CFG.SMART_MELEE_SOLVER_HORIZON then return 0, {}, nil end
        local budget=ctx._planner_budget45
        if budget and budget.stop() then return 0,{},nil end
        local node_key = tostring(action_name) .. "|" .. tostring(special_active == true) .. "|" .. tostring(depth)
        seen = seen or {}
        seen._memo = seen._memo or {}
        local bucket = math.floor((tonumber(elapsed) or 0) * 10 + 0.5)
        local memo_key = node_key .. "|" .. tostring(bucket)
        local cached = seen._memo[memo_key]
        if cached then return cached.score, cached.seq, cached.aim end
        if (seen[node_key] or 0) >= 2 then return -0.05, {}, nil end
        seen[node_key] = (seen[node_key] or 0) + 1

        local best_score, best_seq, best_aim = -math.huge, nil, nil
        local edges = root_comparison and root_comparison.edges or mod._sms.decision_edges(actions, action_name)
        local normal_best, normal_attack_best = mod._sms.frontier_value(actions, action_name, special_active == true, ctx)
        local normal_reachable = mod._sms.reachable_frontier_snapshot(actions, action_name, special_active == true, ctx).value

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
            local skip = is_special and (behavior=='unknown' or behavior=='utility' or behavior=='parry') or false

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
                if mod._sms.is_transonic_mode_template(ctx) and not preferred then skip = true end
                -- Transonic stance is carried by the runtime action graph itself. Do not manufacture
                -- a stance transition by flipping inventory_slot_component.special_active.
                if not mod._sms.is_transonic_mode_template(ctx) then next_special = not next_special end
            elseif special_setup then
                if next_special or (ctx and ctx.special_ready == false) then skip = true else next_special = true end
            elseif special_lane then
                next_special = true
            end

            local marginal = nil
            if not skip and special_setup then
                marginal = preferred and root_comparison.evidence
                    or mod._sms.activation_marginal(actions, action_name, edge.action_name, ctx)
                -- Every activation is fail-closed on useful combat gain. Charge/full meter alone is
                -- never value; ordinary single-target overkill cannot buy an activation either.
                if not marginal.useful and not preferred then skip = true end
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
                local immediate, features = mod._sms.attack_utility(target, eval_special, ctx)
                local step_time = mod._sms.edge_time(edge, target, ctx, elapsed)
                if mod._sms.edge_safety(edge, target, features, ctx, elapsed) then
                    if edge.kind == "reset" then immediate = immediate - CFG.SMART_MELEE_SOLVER_RESET_COST end
                    if special_setup then
                        immediate = immediate - CFG.SMART_MELEE_SOLVER_SPECIAL_SETUP_COST
                        local after_value = mod._sms.reachable_frontier_snapshot(actions, action_name, true, ctx).value
                        if after_value > -math.huge and normal_reachable > -math.huge then
                            local gain = after_value - normal_reachable
                            if gain > 0 then immediate = immediate + gain * CFG.SMART_MELEE_SOLVER_SETUP_GAIN_WEIGHT end
                        end
                        if marginal then immediate = immediate + marginal.score end
                    elseif special_toggle then
                        immediate = immediate - CFG.SMART_MELEE_SOLVER_MODE_SWITCH_COST
                        local mode_gain = mod._sms.mode_switch_context_bonus(
                            actions, action_name, edge.action_name, next_special, ctx)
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
                    if features and features.direct and next_special and not special_toggle then
                        if ctx.persistent_mode_after_action18 then
                            consumed_special=ctx.persistent_mode_after_action18(target,features.special_variant)
                        else
                            -- Other powered variants may be consumed on contact.
                            consumed_special=not features.special_variant
                        end
                    end
                    if preferred and (special_setup or special_toggle)
                        and type(target.total_time)=='number' and target.total_time<math.huge then
                        step_time=math.max(step_time,target.total_time/ctx.time_scale27)
                    end
                    if special_setup and marginal and marginal.impact_cooldown146 then
                        consumed_special=step_time<marginal.impact_cooldown146.expires
                    end
                    local future, tail, future_aim = 0, {}, nil
                    if elapsed + step_time < CFG.SMART_MELEE_SOLVER_HORIZON then
                        future, tail, future_aim = mod._sms.search(actions, edge.action_name, consumed_special,
                            ctx, depth - 1, elapsed + step_time, seen)
                    end
                    local speed_weight = 1 / math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP, step_time)
                    local future_discount = (special_setup or special_toggle)
                        and CFG.SMART_MELEE_SOLVER_SPECIAL_FUTURE_DISCOUNT
                        or CFG.SMART_MELEE_SOLVER_DISCOUNT
                    local score = immediate * math.min(2.2, 0.55 + speed_weight * 0.28)
                        + future_discount * future
                    if score > best_score then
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
