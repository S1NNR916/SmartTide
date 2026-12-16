-- Global, target-aware TTK/DPS adapter for all native melee weapon graphs.
-- Does not replace SmartMeleeDecisionEngine, special-lane budgets or native
-- damage calculations. Mechanicus Power Sword keeps its specialist objective.
local M={}
-- Three source candidates at most. Avoid allocating two per-branch hash maps
-- to reject duplicate native-unit identities. A missing identity is not proof
-- of duplication; unknown targets must remain visible to the TTK objective.
local function distinct_native_target_next18(targets,i)
    local target=targets[i]
    local unit=target and target.unit
    if unit==nil then return true end
    for j=1,i-1 do
        local previous=targets[j]
        if previous and previous.unit==unit then return false end
    end
    return true
end
-- NEXT10: compare time-to-eliminate for each *native-damage-evaluated* enemy.
-- Expected sweep geometry is uncertain; no estimated kill is server evidence.
-- O(3) per branch. The weapon's native damage model already handles armor.
function M.tactical_score_next10(state,ctx,health,base_score)
    local base=tonumber(base_score)
    if not base or base~=base or base==math.huge or base==-math.huge then return base_score end
    if type(state)~='table' or (tonumber(state.exact) or 0)<1
        or type(state.damage)~='table' or type(ctx)~='table'
        or type(ctx.targets)~='table' or type(health)~='table' then return base end
    local duration=tonumber(state.projected_duration) or ((tonumber(state.elapsed) or 0)+.12)
    if duration<=0 or duration~=duration or duration==math.huge then return base end
    -- NEXT12: distinguish all known, visible, alive enemies from targets for
    -- which a native damage call returned a number. A missed secondary must
    -- count as 0 expected progress, never silently disappear from the scene.
    local rate,known_live,evaluated,lethal=0,0,0,0
    local last_kill=0
    local scene_hp=0
    local uncertainty_ratio,variance_count=0,0
    for i=1,math.min(3,#ctx.targets) do
        local target=ctx.targets[i]
        local distinct=distinct_native_target_next18(ctx.targets,i)
        local hp=tonumber(health[i])
        local v=tonumber(state.damage_variance_next18 and state.damage_variance_next18[i])
        if distinct and hp and hp>0 and hp<math.huge and v and v>=0 and v<math.huge then
            uncertainty_ratio=uncertainty_ratio+math.min(2,math.sqrt(v)/hp)
            variance_count=variance_count+1
        end
        if target and distinct and target.alive~=false and target.visible~=false then
            local raw_damage=tonumber(state.damage[i])
            if hp and hp>0 and hp<math.huge then
                known_live=known_live+1
                local weight=(i==1 and (ctx.high or ctx.disabler or ctx.monster)) and 1.18 or 1
                scene_hp=scene_hp+weight*hp
                if raw_damage and raw_damage>=0 and raw_damage<math.huge then
                    evaluated=evaluated+1
                end
                local delivered=math.min(hp,math.max(0,raw_damage or 0))
                local kill_at=tonumber(state.kill_times_next10 and state.kill_times_next10[i])
                if delivered>=hp and kill_at and kill_at>0 and kill_at<math.huge then
                    rate=rate+weight*hp/math.max(.16,kill_at+.10)
                    last_kill=math.max(last_kill,kill_at)
                    lethal=lethal+1
                else
                    -- Unfinished armor targets keep their native-HP progress.
                    rate=rate+weight*delivered/math.max(.16,duration)
                end
            end
        end
    end
    if known_live==0 then return base end
    -- Head/torso outcome variability matters: two paths with similar expected
    -- TTK need not have similar probability of arriving at that result. A
    -- small bounded penalty prefers a reliable Light finisher over a rare,
    -- high-overkill head-only Heavy; it never vetoes an armored legal attack.
    local reliability_factor=1
    if variance_count>0 then
        reliability_factor=1-math.min(.10,.055*uncertainty_ratio/variance_count)
    end
    local evidence={estimated_kills=lethal,native_health_evaluated=evaluated,
        known_live_targets=known_live,method='native-armor-health-timeline-next18',
        uncertainty_penalty_next18=1-reliability_factor}
    if lethal==known_live then
        -- For one target this is exactly the original fast-lethal score.
        -- For a horde, optimize clearance time as well as the cadence of
        -- intermediate kills: a single 0.1s kill cannot dominate a route
        -- that clears all three by 0.4s instead of 1.0s.
        local clear_rate=scene_hp/math.max(.16,last_kill+.10)
        evidence.method='estimated-full-scene-clear-next12'
        evidence.estimated_clear_time=last_kill
        return (clear_rate*.65+rate*.35)*reliability_factor,evidence
    end
    local weight=lethal>0 and .92 or .68
    -- More actual estimated eliminations in the same bounded scene are useful,
    -- but retain a first-kill/armor-progress incentive when a full clear is
    -- not yet reachable within the search horizon.
    local breadth=lethal>0 and (.75+.25*lethal/known_live) or 1
    evidence.method='estimated-partial-scene-next12'
    return (base*(1-weight)+rate*weight*breadth)*reliability_factor,evidence
end
function M.should_track(ctx)
    if type(ctx)~='table' then return false end
    local hp=tonumber(ctx.target_health)
    return hp~=nil and hp>0 and hp<math.huge and ctx.targets~=nil
end
function M.objective(state,ctx,dps,control_score,effectiveness)
    if type(effectiveness)~='table' or type(effectiveness.melee_objective)~='function' then return nil end
    return effectiveness.melee_objective(state,ctx,dps,control_score)
end
function M.adjust_prediction(prediction,ctx,probability)
    if type(prediction)~='table' or prediction.exact~=true or
        type(probability)~='table' or type(probability.estimate)~='function' or
        not tonumber(prediction.camera_alignment) then return prediction end
    -- A local sweep's any-contact rate is only a bounded prior adjustment;
    -- it cannot establish target-specific hit chance, armor or HP damage.
    local prior=math.max(0.05,math.min(0.95,prediction.camera_alignment))
    local distance=tonumber(ctx.target_distance) or 99
    local p,samples,evidence=probability.estimate({feature='SmartMelee',
        weapon=ctx.template_name,armor=ctx.armor_type,zone='-',shape=prediction.shape,
        distance=distance<2 and '1' or (distance<3 and '2' or (distance<5 and '3' or '4')),
        scope='melee_sweep_any_contact'},prior)
    if evidence~='bounded-calibrated' or samples<12 then return prediction end
    local factor=math.max(0.90,math.min(1.10,p/prior))
    if factor==1 then return prediction end
    prediction.expected=prediction.expected*factor
    if prediction.primary then prediction.primary=prediction.primary*factor end
    for k,value in pairs(prediction.target_damage or {}) do
        prediction.target_damage[k]=value*factor
    end
    prediction.probability_calibrated=true
    return prediction
end
-- Weapon-resource-specific objective belongs to the shared TTK decision
-- layer; the native charged combo graph remains in PowerSwordCombo.
do
    local P3={}

    local function num(v, default)
        v=tonumber(v)
        if v and v==v and v~=math.huge and v~=-math.huge then return v end
        return default
    end
    local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
    function P3.objective(state, ctx, dps, control_score)
        local hp=num(ctx and ctx.target_health,nil)
        local elapsed=num(state and state.elapsed,0)
        local primary=math.max(0,num(state and state.primary_damage,0))
        if not hp or hp <= 0 or elapsed <= 0 then
            return {score=dps+control_score, kill_time=nil, projected_ttk=nil,
                primary_damage=primary, objective='dps-only'}
        end
        local kill_at=num(state.first_lethal_t,nil)
        -- Overkill is not additional health removed from the chosen victim.
        local effective_primary=math.min(primary,hp)
        local dps_primary=effective_primary/math.max(0.15,elapsed)
        local progress=clamp(effective_primary/hp,0,1)
        local priority=(ctx.monster or ctx.captain_like or ctx.hard_armor or ctx.high or ctx.disabler)
            and 0.76 or (ctx.dense or ctx.incoming_horde) and 0.26 or 0.57
        -- Stagger/control remains beneficial; pressure-heavy crowds favor AOE DPS.
        local score = (1-priority)*dps + priority*dps_primary + control_score
        local projected = hp/math.max(dps_primary,0.001)
        if kill_at then
            -- Prioritize earliest lethal contact, not the time spent finishing later
            -- attacks after the victim is already down. HP/sec is in DPS units.
            local lethal_efficiency=hp/math.max(0.15,kill_at)
            score=score + priority*(lethal_efficiency*0.72)
        else
            -- Partial progress is not a confirmed kill; avoid treating a tiny first
            -- hit as infinite future DPS or manufacturing an exact TTK.
            score=score + priority*dps_primary*progress*0.10
        end
        local spent=math.max(0,num(state.spent,0))
        local charges=math.max(0,num(ctx.special_charges,0))
        -- Conservative shadow price for losing stored passive power (5%/charge in 1.13.3).
        -- NOT a claim that final damage scales linearly or that exact future TTK is known.
        local cost=math.min(.20,.05*spent/math.max(1,1+.05*charges))
        if not ctx.resource_projection19 then score=score*(1-cost) end
        return {score=score,resource_cost=cost,kill_time=kill_at,projected_ttk=kill_at or
            (primary>0 and clamp(projected,elapsed,30) or nil),
            primary_damage=effective_primary, objective='target-ttk-and-dps'}
    end
    function P3.should_track(ctx)
        local name=tostring(ctx and ctx.template_name or ''):lower()
        return name:find('powersword_p3',1,true) ~= nil
    end
    M.power_sword_p3=P3
end
-- Bounded native armor-breakpoint tie-breaker belongs to TTK scoring,
-- not a separate runtime dependency or a second damage model.
do
    local Armor={}

    local function finite(x)
        x=tonumber(x)
        return x and x==x and x~=math.huge and x~=-math.huge and x or nil
    end
    function Armor.score(state,ctx)
        if type(state)~='table' or type(ctx)~='table' then return 0,nil end
        local hp=finite(ctx.target_health)
        local damage=finite(state.primary_damage)
        local duration=finite(state.elapsed)
        if not hp or hp<=0 or not damage or damage<=0 or not duration or duration<=0 then return 0,nil end
        local pred=state.prediction
        if not pred or pred.exact~=true then return 0,nil end
        local armor=tostring(ctx.armor_type or ''):lower()
        local tough=ctx.hard_armor==true or armor:find('super_armor',1,true) or
            armor:find('resistant',1,true) or armor:find('armored',1,true)
        local ratio=damage/hp
        local bonus=0
        if ratio>=1 and state.first_lethal_t then
            -- Prefer the SHORTEST first lethal impact, not overkill damage.
            bonus=math.min(0.050,0.010+0.013/math.max(0.2,state.first_lethal_t))
        elseif tough then
            -- Impact/stagger can make a nonlethal chain safer and allow follow-up.
            local control=math.max(0,math.min(1,finite(state.control) or 0))
            bonus=0.010*control*math.min(1,ratio)
        end
        if ctx.dense or ctx.incoming_horde then bonus=bonus*0.40 end
        return math.min(0.055,bonus),{armor=armor,first_lethal=state.first_lethal_t,
            estimated_ratio=math.min(3,ratio),tough=not not tough}
    end
    M.armor_breakpoints=Armor
end
return M
