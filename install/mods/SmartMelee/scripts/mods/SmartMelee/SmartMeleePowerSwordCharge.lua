-- HOTFIX26. Mechanicus power-sword only. No hooks, native writes or new input owner.
-- The normal planner authorizes a spend. This refines an ALREADY PAID windup.
-- Native ActionWindup procs use unscaled fixed simulation time, unlike chain gates.
local M = {VERSION = '26.2'}
local min, max, abs = math.min, math.max, math.abs
local function number(v, default)
    v = tonumber(v)
    if v and v == v and v ~= math.huge and v ~= -math.huge then return v end
    return default
end
local function copy(t)
    local out = {}
    for k, v in pairs(t or {}) do out[k] = v end
    return out
end
function M.matches(ws)
    return type(ws) == 'table' and tostring(ws.template_name or ''):find('^powersword_p3') ~= nil
end
local function chain_time(entry, used, default)
    local t = type(entry) == 'table' and entry.chain_time
    if type(t) == 'table' then t = t[used] or t.default end
    return number(t, default)
end
local function entry(action, key)
    local e = action and action.allowed_chain_actions and action.allowed_chain_actions[key]
    return type(e) == 'table' and type(e.action_name) == 'string' and e or nil
end
function M.elapsed(ws, native_t, scaled_elapsed)
    local start = number(ws and ws.action_start_t, nil)
    local t = number(native_t, nil)
    if start and t and t - start >= -0.04 and t - start <= 6 then
        return max(0, t - start), 'fixed'
    end
    local scaled = number(scaled_elapsed, nil)
    if scaled then return max(0, scaled) / max(.1, number(ws and ws.time_scale, 1)), 'unscaled-fallback' end
    return nil, 'unavailable'
end
function M.schedule(windup, used, native, step)
    if not native or not windup or windup.kind ~= 'windup' then return nil end
    local first = 0
    for _, e in pairs(windup.allowed_chain_actions or {}) do
        first = max(first, chain_time(e, used, 0))
    end
    local interval = number(windup.proc_time_interval, .25)
    local count = number(native.max_stacks, 0)
    if first <= 0 or interval <= 0 or count < 1 then return nil end
    return {first = first, interval = interval, count = min(8, math.floor(count)),
        margin = max(.025, min(.05, number(step, 1/60) * 1.25))}
end
-- Candidates use the live windup graph, never an assumed Mk/combo action name.
function M.candidates(ws, windup, context, economy, elapsed, step)
    local actions = ws.template and ws.template.actions or {}
    local scale = max(.1, number(ws.time_scale, 1))
    local owns = false
    for _, key in ipairs(ws.template and ws.template.buffs and ws.template.buffs.on_equip or {}) do
        if key == 'windup_increases_special_power_default_parent' then owns = true end
    end
    local schedule = owns and M.schedule(windup, 'start_attack_special', economy and economy.native, step)
    local out = {}
    local live = max(0, number(context.power_live_stacks19, 0))
    local max_time = number(windup.total_time, 3) / scale - max(.05, number(step, 1/60) * 2)
    local inputs = ws.template and ws.template.action_inputs or {}
    local input = inputs.heavy_attack_special
    local heavy_min = input and input.input_sequence and input.input_sequence[1]
    heavy_min = max(0, number(heavy_min and heavy_min.duration, 0))
    local light_input = inputs.light_attack_special
    local light_window = light_input and light_input.input_sequence and light_input.input_sequence[1]
    light_window = number(light_window and light_window.time_window, math.huge)
    if input and type(input.input_sequence) == 'table' then
        local deadline = 0
        for _, part in ipairs(input.input_sequence) do
            deadline = deadline + max(0, number(part.duration, number(part.time_window, 0)))
        end
        if deadline > 0 then
            max_time = min(max_time, deadline - .06 - max(0, number(context.charge_input_lead26, 0)))
        end
    end
    local function add(kind, key, e, hold, stacks)
        local a = actions[e.action_name]
        if not a or a.kind ~= 'sweep' or hold > max_time then return end
        local edge = {kind=kind, chain_key=key, action_name=e.action_name,
            source_action=ws.action_name, entry=e, prep_time=chain_time(e, 'start_attack_special', 0),
            _sms_special_lane=true, _sms_forces_special_active=true, input_lane='weapon_extra',
            _sms_charge_hold=hold, _sms_charge_clock26='fixed', _sms_charge_deadline26=max_time,
            _sms_future_stacks19=max(live, stacks), _sms_projected_spend19=0,
            _sms_auto_completed=false}
        out[#out+1] = {edge=edge, action=a, hold=hold,
            stacks=edge._sms_future_stacks19,
            -- The following sweep may have a different time scale. These two
            -- durations conservatively use the current runtime scale as an estimate.
            hit=max(.01, number(a.damage_window_start, .15)/scale),
            recovery=max(number(a.damage_window_start, .15),
                chain_time(entry(a, 'start_attack_special'), 'heavy_attack_special', .45))/scale}
    end
    local light = entry(windup, 'light_attack_special')
    if light and elapsed + number(step, 1/60) < min(light_window, number(light.chain_until, math.huge)/scale) then
        add('light', 'light_attack_special', light, max(0, chain_time(light, 'start_attack_special', 0)/scale), live)
    end
    local heavy = entry(windup, 'heavy_attack_special')
    if heavy then
        local gate = max(heavy_min, chain_time(heavy, 'start_attack_special', 0)/scale)
        -- A zero-stack early heavy is a real option only before the first proc.
        if not schedule or gate + .025 < schedule.first then
            add('heavy', 'heavy_attack_special', heavy, gate + .025, live)
        end
        if schedule then
            for tier=1,schedule.count do
                local hold = max(gate, schedule.first+(tier-1)*schedule.interval+schedule.margin)
                add('heavy', 'heavy_attack_special', heavy, hold, tier)
            end
        end
    end
    return out, schedule
end
-- A local same-charge comparison, not a guarantee of globally optimal combat.
-- First minimize lethal contact. Otherwise compare repeated-paid-attack TTK,
-- pricing refill gaps only for durable targets. All HP estimates come from native code.
function M.choose(candidates, args, damage)
    local hp = number(args.hp, nil)
    if not hp or hp <= 0 then return nil, 'unknown-hp' end
    local elapsed = max(0, number(args.elapsed, 0))
    local danger = number(args.tti, math.huge)
    local available = max(0, math.floor(number(args.charges, 0)/max(1, number(args.cost, 1))))
    local refill = max(0, number(args.refill, 0))
    local best, lethal
    local evaluated = 0
    for _, candidate in ipairs(candidates) do
        local wait = max(0, candidate.hold-elapsed)
        local impact = wait+candidate.hit
        if impact + .08 < danger then
            local d = number(damage(candidate), nil)
            evaluated = evaluated+1
            if d and d > 0 then
                local hits = max(1, math.ceil(hp/d-1e-9))
                local cycle = max(.1, candidate.hold+candidate.recovery)
                local burst = min(hits-1, available)
                local refill_cycle = args.durable and max(cycle, refill) or cycle
                local ttk = impact+burst*cycle+(hits-1-burst)*refill_cycle
                local pick = {candidate=candidate, damage=d, hits=hits, impact=impact, ttk=ttk,
                    hold=candidate.hold, stacks=candidate.stacks,
                    reason=hits==1 and 'earliest-lethal' or 'same-charge-ttk'}
                if hits == 1 then
                    if not lethal or impact < lethal.impact-1e-6 or
                        (abs(impact-lethal.impact)<=1e-6 and candidate.hold<lethal.hold) then lethal=pick end
                end
                if not best or ttk < best.ttk-1e-6 or
                    (abs(ttk-best.ttk)<=1e-6 and candidate.hold<best.hold) then best=pick end
            end
        end
    end
    -- One lethal blow is not necessarily the quickest kill. The former
    -- `lethal or best` rule could select a 1.2s Heavy instead of two legal
    -- 0.3s contacts. Prefer minimum projected TTK; use the one-hit route
    -- only inside a bounded near-tie to avoid unnecessary repeat inputs.
    local chosen=best
    if best and lethal and lethal.ttk<=best.ttk+.035 then chosen=lethal end
    if chosen then chosen.evaluated=evaluated end
    return chosen, chosen and chosen.reason or (evaluated==0 and #candidates>0 and 'unsafe-window' or 'no-safe-native-estimate')
end
function M.install(shared)
    local mod, sms = shared.mod, shared.mod._sms
    local R = {candidates=M.candidates}
    local function fixed_time()
        if mod.smart_time then return mod.smart_time:now('fixed') end
        local managers = shared.Managers or Managers
        local ext = managers and managers.state and managers.state.extension
        if ext and type(ext.latest_fixed_t)=='function' then
            local ok,t=pcall(ext.latest_fixed_t,ext)
            if ok and number(t,nil) then return t end
        end
    end
    function R.elapsed(ws, now)
        if sms.action_timing and sms.action_timing.native_elapsed21 then
            return sms.action_timing.native_elapsed21(ws,now)
        end
        return M.elapsed(ws,fixed_time(),shared._sd_weapon_action_elapsed(ws,now))
    end
    function R.prime(ws, now)
        local lock=mod._smart_melee_charge_lock
        if not M.matches(ws) or not lock or not lock.edge or not lock.edge._sms_special_lane then return end
        lock.pending26=true
        lock.source26=ws.action_name
        lock.source_start26=ws.action_start_t
        lock.selected_t=now
    end
    function R.saved_plan(ws, status, now)
        local lock=mod._smart_melee_charge_lock
        if not M.matches(ws) or not lock or not lock.plan or lock.template_name~=ws.template_name
            or not status or status.unit~=lock.target19 or not shared.HEALTH_ALIVE[status.unit] then return nil end
        local current=shared._current_action_settings(ws)
        if current and current.kind=='windup' and lock.edge and lock.edge._sms_special_lane then
            local _,e=shared._chain_wait(ws,lock.edge.chain_key,now,lock.edge.action_name)
            if e then return lock.plan end
        end
        if lock.pending26 and ws.action_name==lock.source26 and ws.action_start_t==lock.source_start26
            and now>=lock.selected_t and now-lock.selected_t<=.30 then return lock.plan end
        return nil
    end
    function R.cancel(cache, lookup, index, ws, now, reason)
        shared._smart_melee_suppress_lmb(cache,lookup,index)
        local wait,e=shared._chain_wait(ws,'block',now,'action_block')
        if e and wait and wait<=shared._fixed_step()*.8+.006 and lookup.action_two_hold then
            -- Native attack_cancel_special requires extra held + a block press.
            if lookup.weapon_extra_hold then shared._cache_set(cache,lookup,'weapon_extra_hold',index,true) end
            shared._cache_set(cache,lookup,'action_two_hold',index,true)
            if lookup.action_two_pressed then shared._cache_set(cache,lookup,'action_two_pressed',index,true) end
            for _,key in ipairs({'action_two_release','action_two_released'}) do
                if lookup[key] then shared._cache_set(cache,lookup,key,index,false) end
            end
        end
        mod._smart_melee_charge_lock=nil
        mod._smart_melee_plan_cache_key=nil
        if now>=(mod._power_charge_cancel_log26 or 0) then
            mod._power_charge_cancel_log26=now+1
            mod:info('SMARTMELEE CHARGE26 cancel reason=%s native_block=%s',reason,tostring(e~=nil))
        end
        return true
    end
    -- Return nil when normal execution should proceed, otherwise handled/result.
    function R.pending_input(cache,lookup,index,ws,status,now,ctx,auto)
        local lock=mod._smart_melee_charge_lock
        if not M.matches(ws) or not lock or not lock.edge or not lock.edge._sms_special_lane then return nil end
        if lock.template_name~=ws.template_name then mod._smart_melee_charge_lock=nil;return nil end
        local current=shared._current_action_settings(ws)
        if not lock.pending26 and lock.charge26 and current and current.kind=='windup'
            and ws.action_start_t~=lock.charge26.start_t then
            -- A skipped sweep observation must not carry an old release into a new windup.
            mod._smart_melee_charge_lock=nil;return nil
        end
        if not lock.pending26 and (not current or current.kind~='windup') then
            -- A completed swing is not a lost-target windup (its victim may have died).
            if lock.release_requested26 and current and current.kind=='sweep' then
                mod:info('SMARTMELEE CHARGE26 native-sweep actual=%s requested=%s match=%s',
                    tostring(ws.action_name),tostring(lock.edge.action_name),tostring(ws.action_name==lock.edge.action_name))
            end
            mod._smart_melee_charge_lock=nil
            return nil
        end
        -- A release already admitted by the single owner is not a fresh edge.
        -- Wait for native sweep/recovery; target churn cannot resend it.
        if not lock.pending26 and lock.release_requested26 then
            if now < lock.release_requested26 or now-lock.release_requested26 > 1 then
                mod._smart_melee_unresolved_windup146=mod._sms.unresolved_scope139(ctx,ws)
                mod._smart_melee_charge_lock=nil
            end
            return false
        end
        if lock.target19 and (not status or status.unit~=lock.target19 or not shared.HEALTH_ALIVE[lock.target19]) then
            return R.cancel(cache,lookup,index,ws,now,'target-changed-or-lost')
        end
        if not lock.pending26 then return nil end
        if current and current.kind=='windup' then lock.pending26=false; return nil end
        if ws.action_name~=lock.source26 or ws.action_start_t~=lock.source_start26 then
            mod._smart_melee_charge_lock=nil;return nil
        end
        if now<lock.selected_t or now-lock.selected_t>.30 then
            mod._smart_melee_force_normal_attack=true
            return R.cancel(cache,lookup,index,ws,now,'start-ack-timeout')
        end
        if auto and not mod._melee_trigger23:commit(ctx,ws,now,status,lock.plan.aim_action) then
            return R.cancel(cache,lookup,index,ws,now,'trigger-contact-lost')
        end
        shared._smart_melee_suppress_lmb(cache,lookup,index)
        if lookup.weapon_extra_hold then shared._cache_set(cache,lookup,'weapon_extra_hold',index,true) end
        return true
    end
    function R.refine(ws,status,now,player_ctx,plan,fresh_plan27)
        local windup=shared._current_action_settings(ws)
        if not M.matches(ws) or not windup or windup.kind~='windup'
            or not (windup.activate_special_during_windup or windup.start_input=='start_attack_special')
            or not plan or not plan.first or not plan.first._sms_special_lane
            or not status or not status.unit or not shared.HEALTH_ALIVE[status.unit] then return plan end
        local hp=sms.target_health and sms.target_health(status.unit)
        local elapsed=R.elapsed(ws,now)
        if not hp or hp<=0 or not elapsed then return plan end
        local existing=mod._smart_melee_charge_lock
        if existing and existing.release_requested26 then return existing.plan or plan end
        if fresh_plan27 and fresh_plan27.decision_engine and fresh_plan27.decision_engine.combo27
            and fresh_plan27.context and fresh_plan27.context.root_action==ws.action_name
            and fresh_plan27.first and fresh_plan27.first._sms_special_lane
            and fresh_plan27.context.status and fresh_plan27.context.status.unit==status.unit then
            plan=fresh_plan27
        end
        local context=copy(plan.context)
        context.status=status;context.target_health=hp;context.now=now
        context.template_name=ws.template_name;context.weapon_template=ws.template
        context.special_lane_committed=true
        -- Do not replace a verified horde/cleave decision with a single-victim
        -- lethal calculation. Its original executor still gets continuous hold
        -- and the corrected P3 clock; durable priority targets can be refined.
        local durable=context.monster or context.captain_like or context.hard_armor or context.high
        local crowd=context.dense or number(context.cluster,0)>=3
            or (type(context.targets)=='table' and #context.targets>1)
        if crowd and not durable then return plan end
        context.root_action=ws.action_name;context.root_elapsed=elapsed
        -- Read current pressure, not the TTI cached when this windup started.
        context.imminent_tti=nil
        local threat=mod._summary and mod._summary.melee
        if threat and threat.target_me and threat.committed and number(threat.tti,nil) then
            context.imminent_tti=threat.tti
        end
        local lock=mod._smart_melee_charge_lock
        if lock and lock.release_requested26 then return lock.plan or plan end
        context.charge_input_lead26=lock and max(0, now-(lock.selected_t or now)-elapsed) or 0
        local zone=status.reticle_checked and status.reticle_hit_zone or status.hit_zone or context.hit_zone
        if type(zone)~='string' or zone:find('shield',1,true) then return plan end
        if plan.decision_engine and plan.decision_engine.combo27 and plan.first._sms_combo27 then
            local edge=plan.first
            local left=max(0,number(edge._sms_charge_hold,0)-elapsed)
            local hit=number(plan.aim_action and plan.aim_action.damage_window_start,.15)/max(.1,number(ws.time_scale,1))
            if left+hit+.08>=number(context.imminent_tti,math.huge) then
                local cancelled=copy(plan);cancelled.power_charge26_cancel='combo27-unsafe-window';return cancelled
            end
            local saved=lock or {template_name=ws.template_name,selected_t=now,target19=status.unit}
            saved.kind=edge.kind;saved.edge=edge;saved.plan=plan;saved.pending26=false
            saved.charge26={target=status.unit,start_t=ws.action_start_t,action=ws.action_name,
                at=now,hp=hp,tti=context.imminent_tti,zone=zone,status_armor=status.armor_type}
            mod._smart_melee_charge_lock=saved
            return plan
        end
        local prior=lock and lock.charge26
        if prior and prior.start_t==ws.action_start_t and prior.action==ws.action_name
            and prior.target==status.unit then
            local hp_changed=hp<prior.hp-max(1,prior.hp*.08)
            local danger_changed=number(context.imminent_tti,99)<number(prior.tti,99)-.15
            local geometry_changed=zone~=prior.zone or status.armor_type~=prior.status_armor
            if now-prior.at<.12 or (not hp_changed and not danger_changed and not geometry_changed) then return lock.plan or plan end
        end
        if lock and lock.charge26_last_probe_t and now-lock.charge26_last_probe_t<.12 then return lock.plan or plan end
        if lock then lock.charge26_last_probe_t=now end
        local ext=player_ctx and player_ctx.unit and shared.ScriptUnit.has_extension(player_ctx.unit,'buff_system')
        context.power_live_stacks19=sms.economy19 and sms.economy19.live_stacks(ext)
        -- Missing native buff state is not permission to invent a charge multiplier.
        if context.power_live_stacks19==nil or not sms.economy19 or not sms.economy19.native then return plan end
        local live=sms.runtime_special_state(ws)
        local candidates=M.candidates(ws,windup,context,sms.economy19,elapsed,shared._fixed_step())
        context.hit_zone=zone
        context.reticle_checked=status.reticle_checked==true;context.reticle_hit_zone=status.reticle_hit_zone
        context.target_distance=status.distance
        context.armor_type=status.armor_type or context.armor_type
        -- The reticle can move from an armored body to a different head armor class.
        local breed=shared._breed and shared._breed(status.unit)
        if breed and shared.Armor and type(shared.Armor.armor_type)=='function' then
            local ok,armor=pcall(shared.Armor.armor_type,status.unit,breed,zone,'melee')
            if ok and armor~=nil then context.armor_type=armor end
        end
        context.special_charges=live.charges;context.special_charge_required=live.required
        local tweak=ws.template.weapon_special_tweak_data or {}
        local chosen,why=M.choose(candidates,{hp=hp,elapsed=elapsed,tti=context.imminent_tti,
            charges=live.charges,cost=live.required,
            refill=number(tweak.cooldown,0)+number(tweak.active_duration,0),
            durable=context.monster or context.captain_like or context.hard_armor or context.high},function(candidate)
            local ok,d=pcall(sms.estimate_action_damage,candidate.action,true,context,
                {target_index=1,auto_completed_action=false,edge=candidate.edge})
            return ok and d or nil
        end)
        if not chosen then
            if why=='unsafe-window' then
                local cancelled=copy(plan);cancelled.power_charge26_cancel=why;return cancelled
            end
            return plan
        end
        local edge=chosen.candidate.edge
        local result=copy(plan)
        result.first=edge;result.sequence={edge};result.context=context
        result.aim_action=chosen.candidate.action;result.aim_action_name=edge.action_name
        -- Do not attribute the old solver's prediction/sequence to this different move.
        result.decision_engine=nil;result.power_charge26=chosen
        result.target_ttk=nil;result.powered_heavy_step=nil;result.powered_heavy_action=nil
        local saved=lock or {template_name=ws.template_name,selected_t=now,target19=status.unit}
        saved.kind=edge.kind;saved.edge=edge;saved.plan=result;saved.pending26=false
        saved.charge26={target=status.unit,start_t=ws.action_start_t,action=ws.action_name,
            at=now,hp=hp,tti=context.imminent_tti,zone=zone,status_armor=status.armor_type}
        mod._smart_melee_charge_lock=saved
        mod._smart_melee_plan=result
        mod:info('SMARTMELEE CHARGE26 select action=%s kind=%s hold_real=%.3f stacks=%d hp=%.1f damage_est=%.1f hits_est=%d reason=%s',
            edge.action_name,edge.kind,chosen.hold,chosen.stacks,hp,chosen.damage,chosen.hits,chosen.reason)
        return result
    end
    return R
end
return M
