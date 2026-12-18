-- Responsibility: Finite charges, primer value, prefer special under explicit resource constraints
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 6 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local disorientation=require("scripts/settings/damage/disorientation_settings").disorientation_templates
    function mod._sms.cooldown_activation146(resource,balance,elapsed,reserve)
        if balance<resource.activation_debit+(reserve or 0) then return end
        return balance-resource.activation_debit,elapsed+resource.active_duration+resource.cooldown
    end

    function mod._sms.project_cooldown146(resource,state,action,windup,elapsed,root,reserve)
        local balance,recovery=state.special_balance,state.special_recovery
        -- Refill is a hypothesis only after a projected departure. The first
        -- edge still starts from the actual current slot count.
        if #state.path>0 and resource.recovery and recovery and elapsed>=recovery and balance<resource.maximum then
            local recovered=math.min(resource.maximum-balance,1+math.floor((elapsed-recovery)/resource.cooldown))
            balance=balance+recovered
            recovery=recovery+recovered*resource.cooldown
        end
        local active=state.powered and (not state.special_expiry or elapsed<state.special_expiry)
        if root and resource.class=="WeaponSpecialCooldownCharges" then
            if root.activate_special_during_sweep or root.activate_special_during_windup
                and (not root.keep_special_active_on_sweep_chain_from_windup or (windup or action).kind~="sweep") then
                active=false
            end
        end
        if resource.class=="WeaponSpecialCooldownCharges" and not active
            and (action.activate_special_during_sweep or windup and windup.activate_special_during_windup) then
            balance,recovery=mod._sms.cooldown_activation146(resource,balance,elapsed,reserve)
            active=balance~=nil
        end
        return balance,recovery,active
    end

    function mod._sms.project_special_balance146(resource,balance,action,powered,elapsed)
        if resource.heat_rate then
            if not powered or resource.heat_state=="lockout" or resource.heat_state=="exploding" then return balance end
            local sweep_heat=action.kind=="sweep" and balance<1 and resource.heat_state~="soft_lockout"
                and resource.sweep_heat or 0
            return math.min(1,balance+resource.heat_rate*elapsed+sweep_heat)
        end
        -- Native shout spends at dispatch. A shield block can replenish the
        -- actual slot, but no predicted block or passive tick buys an input.
        local debit=0
        if action.kind=="sweep" and powered and resource.sweep_debit then
            debit=resource.sweep_debit
        elseif action.kind=="weapon_shout" then
            local activation=action.ignore_activation_charges and 0 or resource.activation_debit
            if resource.class=="WeaponSpecialBlockCharges" and balance<activation then return end
            debit=activation+(powered and resource.shout_debit or 0)
        end
        return math.max(0,balance-debit)
    end

    function mod._sms.wave_balance_at146(resource,elapsed)
        if resource.decay and elapsed>=resource.decay then
            local ticks=1+math.floor((elapsed-resource.decay)/resource.decay_interval)
            return math.max(0,resource.balance-ticks*resource.decay_debit)
        end
        return resource.balance
    end

    function mod._sms.project_wave146(resource,state,action,start_at,end_at)
        local armed=state.wave_armed and start_at<resource.expires
        local dispatch=armed and action.kind=="sweep"
        return mod._sms.wave_balance_at146(resource,end_at),armed and not dispatch and end_at<resource.expires,dispatch
    end

    function mod._sms.project_hammer146(resource,action,damage,targets,impact_t)
        local contacts,finish_hits,abort_possible,forced_abort,unknown_target=0,false,false,false,false
        local forced_tags=action.force_abort_breed_tags_special_active or action.force_abort_breed_tags
        for i,amount in pairs(damage) do
            local facts=targets[i]
            if amount>0 then
                contacts=contacts+1
                if facts then
                    finish_hits=finish_hits or facts.character
                    if not facts.hazard then
                        abort_possible=true
                        for _,tag in ipairs(forced_tags or {}) do
                            if facts.tags and facts.tags[tag] then forced_abort=true;break end
                        end
                    end
                else unknown_target=true end
            end
        end
        local template=disorientation[action.disorientation_type or resource.disorientation]
        local can_disorient=abort_possible and (not resource.expires or impact_t<resource.expires)
        local stun=can_disorient and template and template.stun
        -- Armor, hit mass and the native headshot override can change a sweep
        -- abort. Keep the two contact cases and the miss available for readback.
        local delay=stun and tonumber(stun.action_delay) or 0
        local extension=contacts*resource.extra
        local active=resource.expires and impact_t<resource.expires or false
        return {miss_retains=active,
            nonabort_retains=active and resource.only_abort and not finish_hits and not unknown_target,
            can_disorient=can_disorient,source_forced_abort=forced_abort,
            delay=delay,extension=extension}
    end
    function mod._sms.arc_activation_charge_policy(ctx, marginal)
        if not mod._sms.is_arc_maul_template(ctx) then return true, 0, 0, false end
        -- Refuse unknown/nonfinite charges, disabled special slots and an
        -- unreachable primary. Nearby 360-degree scene members are NOT proof
        -- that the equipped weapon can reach the selected target.
        local raw_required=tonumber(ctx and ctx.special_charge_required)
        local raw_charges=tonumber(ctx and ctx.special_charges)
        if not ctx or not ctx.status or ctx.status.reachable~=true
            or ctx.special_ready==false
            or not raw_charges or raw_charges~=raw_charges
            or raw_charges==math.huge or raw_charges==-math.huge
            or raw_charges<0
            or not raw_required or raw_required~=raw_required
            or raw_required==math.huge or raw_required==-math.huge or raw_required<=0 then
            return false,0,0,false
        end
        local required=raw_required
        local charges=raw_charges
        local units=math.floor(charges / required + 1e-9)
        local scene = ctx and ctx.scene or {}
        local groups = tonumber(scene.tight_count) or tonumber(ctx and ctx.cluster) or 0
        local electro = tonumber(scene.electrocuted) or 0
        local critical = ctx and (ctx.monster or ctx.captain_like or ctx.hard_armor or ctx.disabler)
            or (tonumber(scene.boss) or 0) > 0 or (tonumber(scene.shield) or 0) > 0
        local prime_chain = electro >= 2 and groups >= 2
        local target_units = (critical or prime_chain) and 1 or (groups >= 3 and 2 or 3)
        local probe = marginal and marginal.probe or nil
        local normal_hits = probe and tonumber(probe.normal_hits) or nil
        local powered_hits = probe and tonumber(probe.powered_hits) or nil
        local decisive = (tonumber(marginal and marginal.safety_gain) or 0) > 0
            or (ctx and ctx.disabler and (tonumber(marginal and marginal.breakpoint_gain) or 0) > 0)
            or (normal_hits and powered_hits and powered_hits < normal_hits
                and (powered_hits == 1 and normal_hits <= 4 or normal_hits <= 3))
        -- Native Arc Maul replenishes through hits AND passive timed charges.
        -- A source-confirmed marginal gain need not save three activation units.
        local wt=ctx.weapon_template
        local tweak=wt and wt.weapon_special_tweak_data
        local renewable=wt and wt.weapon_special_class=="WeaponSpecialHitCharges"
            and tweak and tweak.num_charges_to_activate==required
            and type(tweak.passive_charge_add_interval)=="number" and tweak.passive_charge_add_interval>0
            and type(tweak.passive_num_charges_to_add)=="number" and tweak.passive_num_charges_to_add>0
            and type(tweak.hit_num_charges_to_add)=="number" and tweak.hit_num_charges_to_add>0
        local gain=marginal and marginal.score
        if decisive or renewable and marginal and marginal.useful==true
            and type(gain)=="number" and gain==gain and gain>0 and gain<math.huge then
            target_units=1
        end
        local cooldown = tonumber(mod._smart_melee_arc_cooldown_t) or 0
        local now = tonumber(ctx and ctx.now) or _now()
        -- Never block real attacks to energise without a fresh, aimable target.
        -- The scene counter covers the 360-degree combat bubble; a missing target
        -- makes the preparation transaction inapplicable, not an LMB replacement.
        local has_target = ctx.status.unit ~= nil and ctx.status.reachable==true
        local in_combat = (tonumber(scene.count) or 0) > 0
        local ready = now >= cooldown and has_target and in_combat
        return units >= target_units and ready, units, target_units, decisive
    end

    function mod._sms.direct_primer_special_marginal(actions, current_action, edge, ctx)
        local target = edge and actions and actions[edge.action_name] or nil
        if type(target) ~= "table" or not mod._sms.is_shock_maul_direct_special(target, edge, ctx) then
            return { useful = false, score = 0 }
        end
        local special_value, sf, special_damage = mod._sms.attack_utility(target, true, ctx)
        local normal_value, normal_attack, _, normal_unknown, normal_phase = mod._sms.frontier_value(actions, current_action, false, ctx)
        local phased_normal23,phased_special23
        if normal_unknown or (special_damage and special_damage.phase_unknown22) then
            phased_normal23=normal_phase or mod._sms.phase_root_frontier23(actions,current_action,false,ctx)
            phased_special23=mod._sms.phase_root_route23(actions,edge,true,ctx)
            if not phased_normal23 or not phased_special23 then
                return {useful=false,score=0,reason='PHASE_COMPARISON_UNKNOWN',phase_unknown22=true}
            end
            -- Both alternatives use the same initial/delayed native scalar
            -- and decision origin. Preserve separate initial lethal evidence.
            normal_value=mod._sms.log_value(phased_normal23.value)
            special_value=mod._sms.log_value(phased_special23.value)
        end
        special_value = tonumber(special_value) or -math.huge
        normal_value = tonumber(normal_value) or -math.huge
        local utility_gain = (special_value > -math.huge and normal_value > -math.huge) and (special_value - normal_value) or 0
        local control = (tonumber(sf and sf.impact) or 0) + (tonumber(sf and sf.stagger) or 0) * 2
        local attack = tonumber(sf and sf.attack) or 0
        local attack_ratio = normal_attack and normal_attack > 0 and attack / normal_attack or 1
        local pressure = ctx and (ctx.incoming_horde or (tonumber(ctx.melee_pressure) or 0) >= 2)
        local hard = ctx and (ctx.high or ctx.monster or ctx.hard_armor)
        local captain = ctx and ctx.captain_like == true
        local monster = ctx and ctx.monster == true
        local electrocuted = ctx and ctx.target_electrocuted == true
        local armor = string.lower(tostring(ctx and ctx.armor_type or ""))
        local shield = string.find(armor, "void_shield", 1, true) ~= nil
        local crowd = math.max(0, (tonumber(ctx and ctx.cluster) or 0) - 1)
        local p1 = mod._sms.is_shock_maul_p1_template(ctx)
        local rager_prime137, rager_why137 = false, 'not-rager'
        if p1 and mod._sms.contact_threat137 then
            rager_prime137, rager_why137 = mod._sms.contact_threat137.maul_prime(ctx)
        end
        local p2 = mod._sms.is_shock_maul_p2_template(ctx)

        local score = math.max(0, utility_gain)
        local useful = false
        local policy = p1 and "p1-sticky" or (p2 and "p2-primer" or "shock")

        if p1 then
            -- Agni p1 is itself a sticky multi-tick special (five weapon-special damage instances in
            -- the live template). It is expensive in animation time, so reserve it for durable bodies.
            if captain or monster or shield then score = score + 4.5 end
            if hard then score = score + math.max(0, attack_ratio - 0.80) * 1.0 + math.min(1.5, control * 0.06) end
            if rager_prime137 then score = score + 2.10 end
            useful = captain or monster or shield
                or (hard and (utility_gain >= 0.10 or attack_ratio >= 0.92 or control >= 3.0))
                or (ctx and ctx.high and control >= 3.2 and attack_ratio >= 0.95)
                or (electrocuted and (hard or (ctx and ctx.high)))
                or rager_prime137
        else
            -- Arbites p2 lowers ordinary hit Damage/Cleave but its primer applies a much stronger
            -- stun/DoT when the target is already Electrocuted. Use the basic primer on bosses as
            -- well, but do not spam it into unprimed trash.
            if captain or monster or shield then score = score + 4.0 end
            if electrocuted then score = score + (hard and 3.0 or 1.25) end
            if hard then score = score + math.max(0, attack_ratio - 0.85) * 0.7 + math.min(1.5, control * 0.07) end
            if pressure then score = score + math.min(1.8, control * 0.09) end
            if crowd > 0 then score = score + math.min(1.2, crowd * 0.30) end
            useful = captain or monster or shield
                or (electrocuted and (hard or pressure or crowd >= 1))
                or (hard and control >= 3.0)
                or (ctx and ctx.high and control >= 3.2)
                or (pressure and control >= 4.0 and crowd >= 1)
                or (crowd >= 2 and control >= 3.0)
        end

        if phased_special23 and phased_normal23 then
            -- Do not select a slower complete route solely because its raw
            -- static damage was higher. Existing mandatory defense is separate.
            local normal_kill=phased_normal23.projected_lethal
            local special_kill=phased_special23.projected_lethal
            local wins=(special_kill and (not normal_kill or special_kill<normal_kill))
                or (not normal_kill and phased_special23.value>phased_normal23.value)
            if not wins then useful=false;score=0 end
        end
        return { useful = useful, score = math.min(6.5, score), utility_gain = utility_gain,
            phase_normal23=phased_normal23,phase_special23=phased_special23,
            control = control, attack_ratio = attack_ratio, electrocuted = electrocuted,
            captain = captain, monster = monster, shield = shield, policy = policy,
            rager_prime137 = rager_prime137, rager_reason137 = rager_why137 }
    end

    -- Native powered attack lane (Power Sword p3). Exact damage is sampled only here at the root,
    -- at the same 0.5s throttle as breakpoint probing; recursive search remains allocation-light.
    function mod._sms.preferred_special_attack_edge(actions, action_name, ctx)
        if not ctx or ctx.suppress_special or ctx.force_normal_attack then return nil end
        if ctx.special_ready == false and ctx.special_lane_committed ~= true then return nil end
        local edges = mod._sms.decision_edges(actions, action_name)
        local best_edge, best_value, best_features = nil, -math.huge, nil
        local p3 = mod._sms.is_mechanicus_power_sword_template(ctx)
        local scene = ctx.scene or {}
        local durable = ctx.monster or ctx.captain_like or ctx.hard_armor
            or (tonumber(scene.boss) or 0) > 0 or (tonumber(scene.hard) or 0) > 0
        local elite = ctx.high or (tonumber(scene.elite) or 0) > 0
        for i = 1, #edges do
            local edge = edges[i]
            if edge._sms_special_lane and (edge.kind == "light" or edge.kind == "heavy") then
                -- DEV34: value the destination with its native power state.
                local value, features = mod._sms.attack_utility(actions[edge.action_name],
                    edge._sms_forces_special_active == true, ctx)
                value = tonumber(value) or -math.huge
                if p3 and edge.kind == "heavy" then
                    -- Buff windup is not reflected in static sweep damage templates.
                    -- The native downward Strikedown finisher is action_heavy_3_special.
                    value = value + (durable and 1.55 or (elite and 0.75 or 0.15))
                    if durable and edge.action_name == "action_heavy_3_special" then
                        value = value + 1.20
                    end
                end
                if features and features.direct and value > best_value then
                    best_edge, best_value, best_features = edge, value, features
                end
            end
        end
        if not best_edge then return nil end
        -- Once start_attack_special has entered its windup, finish the native transaction even if
        -- the charge was already consumed on activation. This does NOT authorize a new charge spend.
        if ctx.special_lane_committed then
            best_edge._sms_special_lane_diag = { useful = true, score = 0, breakpoint_gain = 0,
                utility_gain = 0, attack_ratio = 1, committed = true, reserve = -1, post_charges = -1 }
            return best_edge, 0, best_edge.action_name, best_edge._sms_special_lane_diag
        end

        local normal_value, normal_attack, _, normal_unknown, normal_phase = mod._sms.frontier_value(actions, action_name, false, ctx)
        local phased_normal23,phased_special23
        if normal_unknown or mod._sms.phase_comparison_unknown22(actions[best_edge.action_name],true,ctx) then
            phased_normal23=normal_phase or mod._sms.phase_root_frontier23(actions,action_name,false,ctx)
            phased_special23=mod._sms.phase_root_route23(actions,best_edge,true,ctx)
            if not phased_normal23 or not phased_special23 then
                return nil,0,nil,{useful=false,score=0,reason='PHASE_COMPARISON_UNKNOWN',phase_unknown22=true}
            end
            normal_value=mod._sms.log_value(phased_normal23.value)
            best_value=mod._sms.log_value(phased_special23.value)
        end
        normal_value = tonumber(normal_value) or -math.huge
        local utility_gain = (normal_value > -math.huge and best_value > -math.huge) and (best_value - normal_value) or 0
        local hard = ctx.high or ctx.monster or ctx.hard_armor or ctx.captain_like
        local crowd = math.max(0, (tonumber(ctx.cluster) or 0) - 1)
        local pressure = ctx.incoming_horde or (tonumber(ctx.melee_pressure) or 0) >= 2
        local attack = tonumber(best_features and best_features.attack) or 0
        local attack_ratio = normal_attack and normal_attack > 0 and attack / normal_attack or 1
        local breakpoint_gain = 0
        local normal_hits, special_hits

        if not phased_special23 and tonumber(ctx.target_health) and ctx.status and ctx.status.unit then
            local now = tonumber(ctx.now) or _now()
            local cached = mod._smart_melee_special_lane_probe
            local same = cached and cached.target == ctx.status.unit
                and cached.template == ctx.weapon_template and cached.root == action_name
                and cached.template_name == tostring(ctx.template_name or "")
                and cached.special_name == best_edge.action_name
                and cached.moveset == ctx.moveset_signature and cached.power == ctx.power_live_stacks19
                and cached.armor_type == ctx.armor_type and cached.hit_zone == ctx.hit_zone
                and cached.clock == ctx.status.clock_generation22 and cached.epoch == ctx.status.epoch22
                and type(cached.at)=='number' and now >= cached.at and now < cached.expires_t
            local probe = cached
            if not same then
                local entries = mod._sms.normal_moveset_entries(actions, action_name)
                local normal_action, normal_name = mod._sms.best_breakpoint_action(actions, entries, false, ctx)
                local special_action = actions[best_edge.action_name]
                local nd = normal_action and mod._sms.estimate_action_damage(normal_action, false, ctx) or nil
                local sd = special_action and mod._sms.estimate_action_damage(special_action, true, ctx) or nil
                probe = {
                    target = ctx.status.unit, template_name = tostring(ctx.template_name or ""),
                    template = ctx.weapon_template, root = action_name, moveset = ctx.moveset_signature,
                    power = ctx.power_live_stacks19, at = now,
                    clock = ctx.status.clock_generation22, epoch = ctx.status.epoch22,
                    normal_name = normal_name, special_name = best_edge.action_name,
                    normal_damage = nd, special_damage = sd, armor_type = ctx.armor_type, hit_zone = ctx.hit_zone,
                    expires_t = now + CFG.SMART_MELEE_BREAKPOINT_PROBE_INTERVAL,
                }
                mod._smart_melee_special_lane_probe = probe
            end
            local hp=tonumber(ctx.target_health)
            local normal,special=probe.normal_damage,probe.special_damage
            if hp>0 and hp<math.huge then
                if normal and normal>0 and normal<math.huge then normal_hits=math.max(1,math.ceil(hp/normal-1e-9)) end
                if special and special>0 and special<math.huge then special_hits=math.max(1,math.ceil(hp/special-1e-9)) end
            end
            if normal_hits and special_hits then breakpoint_gain=math.max(0,normal_hits-special_hits) end
        end

        local charges = math.max(0, tonumber(ctx.special_charges) or 0)
        local required = math.max(1, tonumber(ctx.special_charge_required) or 1)
        local post_charges = math.max(0, charges - required)
        local boss_or_hard = ctx.monster or ctx.captain_like or ctx.hard_armor
        local p3_resource = mod._sms.is_mechanicus_power_sword_template(ctx)
        local reserve = 0
        if p3_resource then
            -- Every stored p3 charge also supports the weapon's passive melee-power economy.
            -- Spending is therefore an opportunity cost, not a free powered hit: ordinary targets
            -- HOTFIX18 keeps 5/6 for ordinary/crowd, 4 for elite/special, 3 for boss/hard armor.
            reserve=(mod._sms.economy19 or mod._sms.policy18).reserve(ctx)
        end

        local decisive = ctx.disabler and breakpoint_gain > 0
            or (normal_hits and special_hits and special_hits < normal_hits
                and ctx.high and (special_hits == 1 or normal_hits <= 3))
        local reserve_ok = post_charges >= reserve
        -- No fallback may override the reserve rejected by the exact planner.
        -- Critical defense owns its own native actions; this is offensive L/H.

        local meaningful
        if not p3_resource then
            meaningful = breakpoint_gain > 0 or utility_gain >= 0.35 or attack_ratio >= 1.18
        elseif boss_or_hard then
            meaningful = breakpoint_gain >= 2
                or (breakpoint_gain >= 1 and normal_hits and normal_hits <= 4)
                or utility_gain >= 0.75 or attack_ratio >= 1.30
        elseif ctx.high or ctx.disabler then
            meaningful = (breakpoint_gain >= 1 and normal_hits and normal_hits <= 4)
                or utility_gain >= 0.65 or attack_ratio >= 1.28
        elseif crowd > 0 or pressure then
            meaningful = utility_gain >= 0.75
                or (breakpoint_gain > 0 and normal_hits and normal_hits <= 3)
        else
            meaningful = utility_gain >= 0.90
                or (breakpoint_gain > 0 and normal_hits and normal_hits <= 3 and special_hits and special_hits <= 2)
        end
        local useful = reserve_ok and meaningful
        if p3_resource and mod._sms.economy19 then
            local allowed,reason=mod._sms.economy19.fallback(ctx,normal_hits,special_hits,attack_ratio)
            useful=allowed==true
            if useful then best_edge._sms_economy19={reason=reason,charges=ctx.special_charges,
                target=ctx.status and ctx.status.unit,hp=ctx.target_health,at=ctx.now} end
        end
        if phased_special23 then
            local nk,sk=phased_normal23.projected_lethal,phased_special23.projected_lethal
            local wins=(sk and (not nk or sk<nk)) or (not nk and phased_special23.value>phased_normal23.value)
            useful=useful and wins==true
        end
        local score = math.min(6.0, breakpoint_gain * 1.6 + math.max(0, utility_gain)
            + (boss_or_hard and math.max(0, attack_ratio - 1) * 1.5 or 0))
        local diag = { useful = useful, score = score, breakpoint_gain = breakpoint_gain,
            utility_gain = utility_gain, attack_ratio = attack_ratio, reserve = reserve,
            post_charges = post_charges, decisive = decisive, meaningful = meaningful, p3_resource = p3_resource,
            normal_hits = normal_hits, special_hits = special_hits,
            phase_normal23=phased_normal23,phase_special23=phased_special23 }
        best_edge._sms_special_lane_diag = diag

        local diag_key = table.concat({ tostring(ctx.template_name), tostring(best_edge.action_name), tostring(charges),
            tostring(reserve), tostring(post_charges), tostring(breakpoint_gain), string.format("%.2f", utility_gain),
            tostring(useful), tostring(normal_hits or "-"), tostring(special_hits or "-") }, "|")
        if not useful and diag_key ~= mod._smart_melee_special_lane_gate_diag then
            mod._smart_melee_special_lane_gate_diag = diag_key
            mod:info("SMARTMELEE SPECIAL-LANE gate template=%s action=%s charges=%s post=%s reserve=%s bp=%s hits=%s->%s gain=%.2f meaningful=%s spend=%s",
                tostring(ctx.template_name or ""), tostring(best_edge.action_name or "-"), tostring(charges),
                tostring(post_charges), tostring(reserve), tostring(breakpoint_gain), tostring(normal_hits or "-"),
                tostring(special_hits or "-"), tonumber(utility_gain) or 0, tostring(meaningful), tostring(useful))
        end
        return useful and best_edge or nil, score, best_edge.action_name, diag
    end

    -- NEXT19: the Arc Maul is a persistent, multi-target combat mode.
    -- Its native source consumes one batch per qualifying powered sweep and regenerates only
    -- while inactive. An isolated target dropping out of reach is never enough
    -- reason to toggle off and then spend another 1.3s activating it again.
    local ArcModeNext19=mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeArcModeEconomy")
    mod._sms.arc_mode_next19=ArcModeNext19
    function mod._sms.arc_should_deactivate(ctx,at,ws)
        if not mod._sms.is_arc_maul_template(ctx) or ctx.runtime_special_active ~= true then
            mod._smart_melee_arc_quiet146=nil
            return false, "inactive"
        end
        local pctx = _local_player_ctx_raw and _local_player_ctx_raw() or nil
        local player = pctx and pctx.unit
        ws=ws or (pctx and _weapon_state(pctx))
        local slot=ws and ws.slot_component
        if not player or not ws or ws.template~=ctx.weapon_template or not slot or slot.special_active~=true then
            mod._smart_melee_arc_quiet146=nil
            return false,"arc-mode-owner-unavailable"
        end
        if ws.action_name~="none" or mod._physical_lmb_held==true or mod._physical_rmb_held==true
            or mod._auto_block_required or mod._dodge_request then
            mod._smart_melee_arc_quiet146=nil
            return false,"native-combat-or-manual-input"
        end
        local mode_start=tonumber(slot.special_active_start_t)
        local charges=slot.num_special_charges
        local timing=mod._sms.action_timing
        local active_age=timing and timing.fixed_since21(ws,mode_start,nil,ws.clock_generation)
        if not mode_start or not active_age or type(charges)~='number'
            or charges~=charges or charges<0 or charges==math.huge then
            mod._smart_melee_arc_quiet146=nil
            return false,"native-mode-start-unavailable"
        end
        local scope=mod._smart_melee_arc_quiet146
        if not scope or scope.unit~=player or scope.template~=ws.template or scope.slot~=ws.slot
            or scope.start~=mode_start or scope.clock~=ws.clock_generation
            or scope.simulation~=ws.action_simulation_generation or scope.epoch~=(mod._intent_epoch or 0) then
            scope={unit=player,template=ws.template,slot=ws.slot,start=mode_start,
                clock=ws.clock_generation,simulation=ws.action_simulation_generation,epoch=mod._intent_epoch or 0}
            mod._smart_melee_arc_quiet146=scope
        end
        local now = at or tonumber(ctx.now) or _now()
        local core = get_mod and get_mod("SmartCombatCore") or nil
        local cache = core and core._threat_cache or nil
        -- Core._scan writes last_seen_t and _last_scan_t in MAIN time.
        -- NEXT19's gameplay read silently discarded fresh records after an
        -- epoch offset. Keep sensor freshness in the producer's actual domain.
        local sensor_now = now
        if core and core.smart_time then sensor_now=core.smart_time:now('main') end
        -- A suspended Core scan cannot certify an empty engagement corridor.
        local last_scan = core and tonumber(core._last_scan_t) or nil
        if not last_scan or last_scan ~= last_scan or now < last_scan
            or now - last_scan > 1.0 then
            sensor_now = nil
        end
        local live=setmetatable({special_charges=charges,
            runtime_special_active_age21=active_age},{__index=ctx})
        local should, reason, quiet_since, detail = ArcModeNext19.should_deactivate(
            live, now, cache, player, scope.since,nil,sensor_now)
        scope.since=quiet_since
        if should then
            local key=tostring(ctx.template_name).."|"..tostring(live.special_charges)
            if mod._smart_melee_arc_off_next19_log ~= key then
                mod._smart_melee_arc_off_next19_log=key
                mod:info("SMARTMELEE ARC_NEXT19 OFF_ALLOWED template=%s charge=%s quiet=%.2f threshold=%.2f powered_swings=%s source=NATIVE_1.13.4_LIVE_UNVERIFIED",
                    tostring(ctx.template_name),tostring(live.special_charges),
                    tonumber(detail and detail.quiet_for) or 0,
                    tonumber(detail and detail.needed) or 0,
                    tostring(detail and detail.swings))
            end
        end
        return should, reason
    end

end
