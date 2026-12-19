-- Smart Melee Decision Engine 1.1 (modpack 4.5.35)
-- Live weapon-template action graph; bounded real-DamageCalculation adapter.
-- No camera input, no world mutation and no ability to force an unknown action.
-- Expected damage is NOT a measured DPS: collision geometry and chance-to-hit
-- require calibration from observed server-reported melee hits.
local Engine = {}
Engine.VERSION = "1.5.0-next18"
local min, max, abs = math.min, math.max, math.abs
local function number(v, fallback)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return fallback end
    return v
end
local function clamp(v, a, b) return max(a, min(b, number(v, a))) end
local function lower(s) return string.lower(tostring(s or "")) end
local function has(s, word) return string.find(s, word, 1, true) ~= nil end

function Engine.trajectory(action, name)
    if type(action) ~= "table" then return "unknown" end
    local parts = {lower(action.wounds_shape), lower(action.attack_direction_override),
        lower(action.anim_event), lower(action.anim_event_3p), lower(name)}
    if type(action.sweeps) == "table" then
        for i = 1, min(2, #action.sweeps) do
            local s = action.sweeps[i]
            if type(s) == "table" then parts[#parts + 1] = lower(s.matrices_data_location) end
        end
    end
    local s = table.concat(parts, "|")
    if has(s,"vertical") or has(s,"overhead") or has(s,"strikedown") or
       has(s,"attack_down") or has(s,"swing_down") or has(s,"left_down") or has(s,"right_down") then
        return "vertical"
    end
    if has(s,"stab") or has(s,"thrust") or has(s,"poke") or has(s,"pierce") or has(s,"forward") then
        return "thrust"
    end
    if has(s,"diagonal") or has(s,"45_slash") or has(s,"uppercut") then return "diagonal" end
    if has(s,"horizontal") or has(s,"swing_left") or has(s,"swing_right") or
       has(s,"attack_left") or has(s,"attack_right") or has(s,"left_light") or has(s,"right_light") then
        return "horizontal"
    end
    return "unknown"
end

-- Geometric PRIOR, explicitly uncertain, at the existing fixed view direction.
local HEAD_PRIORS={vertical=.76,thrust=.73,diagonal=.46,horizontal=.21,unknown=.26}
local BODY_PRIORS={vertical=.31,thrust=.12,diagonal=.15,horizontal=.06,unknown=.06}
function Engine.head_probability(shape, aim_zone, weakspot, distance, reach)
    if not weakspot or has(lower(aim_zone), "shield") then return 0 end
    local head = has(lower(aim_zone), "head")
    local priors = head and HEAD_PRIORS or BODY_PRIORS
    local p = priors[shape] or priors.unknown
    local d, r = number(distance, 99), number(reach, 2.4)
    if d > r + 0.35 then p = p * 0.25 elseif d > r then p = p * 0.60 end
    return clamp(p, 0, 0.85)
end

function Engine.calibrated_probability(prior, samples, hits)
    -- Bayesian shrinkage: a small set of lucky headshots may not overwhelm the prior.
    samples = max(0, number(samples, 0))
    hits = clamp(number(hits, 0), 0, samples)
    if samples < 3 then return prior end
    local weight = 10
    return clamp((weight * prior + hits) / (weight + samples), 0.025, 0.925)
end

local function geometric_visibility(shape, target, primary)
    if primary then return 1 end
    local bearing = number(target and target.bearing, -1)
    local lateral = number(target and target.lateral, 0)
    local cone = shape == "horizontal" and 0.45 or
                 (shape == "diagonal" and 0.62 or
                 (shape == "vertical" and 0.82 or (shape == "thrust" and 0.92 or 0.70)))
    if bearing < cone then return 0 end
    -- Cleave crosses more bodies on lateral sweeps, not all visible enemies automatically.
    local p = shape == "horizontal" and 0.55 or
              (shape == "diagonal" and 0.39 or
              (shape == "vertical" and 0.12 or 0.08))
    p = p * clamp((bearing - cone) / (1 - cone + 0.0001), 0, 1)
    if abs(lateral) > 2 then p = p * 0.35 end
    return clamp(p, 0, 0.55)
end

-- Expected *effective* health removed by a probabilistic hit. Clamp each
-- armor/weakspot outcome to the victim's remaining HP BEFORE averaging.
-- min(E[damage], hp) can falsely report a certain kill when only a rare
-- headshot is lethal; E[min(damage,hp)] is the correct expectation.
-- A visibility/sweep prior is not proof of server damage.
function Engine.expected_effective_damage_next15(body, head, weak, head_p, weak_p, hp, sight)
    body=max(0,number(body,0))
    head=max(0,number(head,body))
    weak=max(0,number(weak,body))
    head_p=clamp(head_p,0,1)
    weak_p=clamp(weak_p,0,1-head_p)
    sight=clamp(sight,0,1)
    local remaining=number(hp,nil)
    if remaining and remaining<=0 then return 0,0 end
    if not remaining then remaining=math.huge end
    -- Affine form preserves the exact HP endpoint when all native outcomes
    -- are lethal. Summing three weighted HP terms could produce HP-1 ulp,
    -- leaving an already-cleared forecast target alive throughout the search.
    -- No epsilon: genuinely nonlethal damage and contact probability survive.
    local capped_body=min(body,remaining)
    if head_p==0 and weak_p==0 then
        local expected=sight*capped_body
        return expected,max(0,sight*(capped_body*capped_body)-expected*expected)
    end
    local capped_head=min(head,remaining)
    local capped_weak=min(weak,remaining)
    local expected=sight*(capped_body+head_p*(capped_head-capped_body)
        +weak_p*(capped_weak-capped_body))
    local second=sight*((1-head_p-weak_p)*capped_body*capped_body
        +head_p*capped_head*capped_head+weak_p*capped_weak*capped_weak)
    return expected,max(0,second-expected*expected)
end

-- NEXT65: combine capped damage outcomes rather than capping against the
-- previous *mean* residual HP. This is a bounded independent-contact model,
-- not a measured kill probability or a native guarantee. At most 8 distinct
-- cumulative outcomes; unsupported/corrected inputs keep the existing model.
function Engine.advance_outcomes65(previous, prior_damage, pred, hp, at)
    if previous==false or not pred or pred.exact~=true
        or pred._outcome22 and pred._outcome22.correction_applied then return nil end
    local body=number(pred.native_body22,nil)
    local sight=number(pred.camera_alignment,nil)
    local ph=number(pred.head_probability,nil)
    local pw=number(pred.weak_probability22,nil)
    if not body or body<0 or not sight or sight<0 or sight>1
        or not ph or ph<0 or not pw or pw<0 or ph+pw>1
        or not hp or hp<=0 or hp==math.huge or prior_damage<0 or prior_damage>=hp then return nil end
    local head=number(pred.native_head22,nil)
    local weak=number(pred.native_weak22,nil)
    if ph>0 and (not head or head<0) or pw>0 and (not weak or weak<0) then return nil end
    head=head or body;weak=weak or body
    local expected,variance=Engine.expected_effective_damage_next15(body,head,weak,ph,pw,hp-prior_damage,sight)
    local observed=number(pred.primary,nil)
    local observed_variance=number(pred.target_variance_next18 and pred.target_variance_next18[1],nil)
    if not observed or not observed_variance
        or abs(observed-expected)>1e-7*max(1,expected)
        or abs(observed_variance-variance)>1e-7*max(1,variance) then return nil end
    local amounts={0,body,head,weak}
    local weights={1-sight,sight*(1-ph-pw),sight*ph,sight*pw}
    local values,masses={},{}
    local kill_mass=previous and previous.kill_mass or 0
    local kill_weighted=previous and previous.kill_weighted or 0
    local earliest=previous and previous.earliest or nil
    local overkill=previous and previous.overkill or 0
    local old_values=previous and previous.values
    local old_masses=previous and previous.masses
    local count=old_values and #old_values or 1
    for i=1,count do
        local before=old_values and old_values[i] or prior_damage
        local probability=old_masses and old_masses[i] or 1
        for j=1,(before>=hp and 1 or 4) do
            local weight=probability*(before>=hp and 1 or weights[j])
            if weight>0 then
                local raw=before+(before>=hp and 0 or amounts[j])
                if raw==math.huge then return nil end
                local value=min(hp,raw)
                local index
                for k=1,#values do if values[k]==value then index=k;break end end
                if not index then
                    if #values>=8 then return nil end
                    index=#values+1;values[index]=value;masses[index]=0
                end
                masses[index]=masses[index]+weight
                if before<hp and value==hp then
                    kill_mass=kill_mass+weight;kill_weighted=kill_weighted+weight*at
                    earliest=earliest or at
                    overkill=overkill+weight*max(0,raw-hp)
                end
            end
        end
    end
    local mean,second,total=0,0,0
    for i=1,#values do
        local v,p=values[i],masses[i]
        total=total+p;mean=mean+p*v;second=second+p*v*v
    end
    if total<=0 or abs(total-1)>1e-8 then return nil end
    local complete=#values==1 and values[1]==hp
    if complete then mean=hp;second=hp*hp;kill_mass=1 end
    if number(mean,nil)==nil or number(second,nil)==nil or number(overkill,nil)==nil then return nil end
    return {values=values,masses=masses,mean=min(hp,mean),variance=max(0,second-mean*mean),
        kill_mass=min(1,kill_mass),kill_weighted=kill_weighted,earliest=earliest,
        overkill=overkill,complete=complete}
end

local function measure_target(action, action_name, powered, ctx, api, target, index, shape, f, edge)
    target = target or {}
    local primary = index == 1
    local zone = primary and (ctx.reticle_checked and ctx.reticle_hit_zone or ctx.hit_zone)
        or target.hit_zone
    local shield = has(lower(zone), "shield") or target.shield == true
    local distance = number(target.distance, number(ctx.target_distance, 99))
    local forecast = number(target.future_distance73, distance)
    -- The motion forecast never awards extra reach: it only penalizes a
    -- confirmed retreat before the native damage window completes.
    if forecast > distance and forecast <= distance+0.66 then distance=forecast end
    local weak = primary and ctx.head_weakspot or target.head_weakspot
    local prior = Engine.head_probability(shape, zone, weak == true, distance, f.reach)
    local samples, hits
    if type(api.calibration) == "function" then
        samples, hits = api.calibration(action_name, shape, zone, distance, target, ctx)
    end
    local head_p = Engine.calibrated_probability(prior, samples, hits)
    if not primary then head_p = head_p * 0.35 end
    if shield then head_p = 0 end
    local sight_p = geometric_visibility(shape, target, primary)
    -- A real negative LOS/alive observation owns all combo branches. A broad
    -- forward-cone prior is not evidence of damage through a wall/corpse.
    local rejected_contact146=target.visible==false or target.alive==false
    if rejected_contact146 then sight_p=0 end
    if primary and ctx.reticle_checked and ctx.reticle_hit_zone == nil then
        sight_p = shape == "horizontal" and 0.46 or
            (shape == "diagonal" and 0.36 or (shape == "vertical" and 0.28 or 0.13))
    end
    if rejected_contact146 then sight_p=0 end
    local reach = number(f.reach, nil)
    -- A valid physical reach is a hard collision admission, not a damage falloff.
    -- Do not award hypothetical HP damage beyond a measured native envelope.
    -- If reach is missing, leave native uncertainty to the existing planner.
    -- R19: the primary's approach lead (closing target inside the sweep by
    -- its damage window, SmartAiming geometry, at most 1.2 m) is the only
    -- reach credit; a retreat forecast above still lengthens the distance.
    local lead19 = primary and clamp(number(target.approach_lead_r19, 0), 0, 1.2) or 0
    if f.reach_proven146 and reach and reach>0 and distance-lead19>reach+0.05 then
        return {exact=false,expected=0,reason='native-reach-outside',head_p=0}
    end
    local cleave = number(f.cleave_attack, 0)
    if not primary and cleave <= 0 then sight_p = 0 end
    if not primary then sight_p = sight_p * clamp(cleave / 10, 0, 1) end
    -- R11 7: where the native sweep victim model is available it replaces
    -- the forward-cone prior: inside the sweep volume and reached before the
    -- native hit mass runs out (or an abort) is a hit, otherwise none.
    if not primary and not rejected_contact146 and api.secondary_hit_r11 then
        local native_hit = api.secondary_hit_r11(action, powered, index, ctx.targets)
        if native_hit == true then sight_p = 1 elseif native_hit == false then sight_p = 0 end
    end
    -- Native damage is an expensive Lua/weapon-model evaluation. When live
    -- visibility or the actual selected sweep geometry excludes this unit,
    -- there is no damage to score; do not spend scarce source-call budget on
    -- 2-3 impossible secondary targets for every combo variant. This never
    -- converts a broadphase/geometry prior into a verified positive hit.
    if rejected_contact146 or (not primary and sight_p<=0) then
        return {exact=false,expected=0,head_p=0,
            reason=rejected_contact146 and 'native-target-not-visible146'
                or 'native-sweep-excludes-secondary146'}
    end
    if shield then
        -- Native positive damage through a shield is NOT proof that the body took HP damage.
        return {exact=false, expected=0, reason="shield-uncertain", head_p=0}
    end
    local charge = edge and edge._sms_charge_level
    local auto = edge and edge._sms_auto_completed
    local native_index=primary and edge and edge._sms_committed_target_index25 or index
    local opts = {target_index=native_index, charge_level=charge, auto_completed_action=auto, edge=edge}
    local body = api.damage(action, powered, "torso", target, opts)
    body = number(body, nil)
    -- A missing native body calculation is UNKNOWN, not evidence that only
    -- a head shot can damage the target. Do not promote a skipped/failed query.
    if body == nil then
        return {exact=false, expected=0, reason="no-native-body-evidence-next17", head_p=head_p}
    end
    -- The native armor calculation may legitimately report zero torso HP
    -- damage but positive damage for a verified exposed head. Query the
    -- head before deciding that the entire native action is ineffective.
    local head = nil
    local weak_zone = primary and ctx.focus_weakspot_zone or target.focus_weakspot_zone
    local weak_p = 0
    if weak_zone and weak_zone ~= "head" and weak_zone == zone then
        weak_p = clamp((shape == "thrust" and 0.65 or 0.30), 0, 1)
        head_p = 0
    end
    -- A selected non-head weakspot replaces head probability, so querying head
    -- here cannot change the expected damage and wastes a scalar budget slot.
    if body<=0 and not (primary and ctx.reticle_checked==true and
        (ctx.reticle_hit_zone=='head' or (weak_p>0 and ctx.reticle_hit_zone==weak_zone))) then
        return {exact=false,expected=0,reason='native-armor-zero-no-verified-damaging-zone-next17',head_p=head_p}
    end
    if head_p > 0.03 then head = number(api.damage(action, powered, "head", target, opts), nil) end
    local weak_damage = weak_p > 0 and number(api.damage(action, powered, weak_zone, target, opts), nil) or nil
    if head == nil then head_p = 0 end
    if weak_damage == nil then weak_p = 0 end
    if body <= 0 then
        -- With zero torso damage, a geometry-only head PRIOR is insufficient.
        -- Require the already verified reticle zone on this SAME target.
        -- Do not infer a damaging weakspot from another enemy or a hidden node.
        local verified_head = primary and ctx.reticle_checked == true
            and ctx.reticle_hit_zone == 'head' and head_p > 0 and number(head,0) > 0
        local verified_weak = primary and ctx.reticle_checked == true
            and ctx.reticle_hit_zone == weak_zone and weak_p > 0
            and number(weak_damage,0) > 0
        if not verified_head and not verified_weak then
            return {exact=false, expected=0,
                reason='native-armor-zero-no-verified-damaging-zone-next17',head_p=head_p}
        end
    end
    -- R16: an active native void shield clamps EVERY hit to its per-hit cap
    -- (overflow lost); the victim health here is the remaining shield.
    local cap16 = number(target.shield_cap_r16, nil)
    if cap16 then
        body = min(body, cap16)
        if head then head = min(head, cap16) end
        if weak_damage then weak_damage = min(weak_damage, cap16) end
    end
    local mean = body * (1 - head_p - weak_p) + number(head, body) * head_p +
        number(weak_damage, body) * weak_p
    local hp = number(target.hp, primary and ctx.target_health or nil)
    -- Expected health damage, not raw hit damage; never add more than the victim has.
    -- One calculation supplies both the mean and second moment. The same
    -- operation is used by the existing outcome bridge after calibration.
    local expected,variance=Engine.expected_effective_damage_next15(
        body,head,weak_damage,head_p,weak_p,hp,sight_p)
    return {exact=true, expected=expected, head_p=head_p, raw=mean, sight_p=sight_p,
        variance_next18=variance,
        body22=body,head22=head,weak22=weak_damage,weak_zone22=weak_zone,weak_p22=weak_p,
        reason="native-estimate",
        first_hit_reticle146=(primary and ctx.reticle_checked and
            ctx.reticle_hit_zone~=nil and not rejected_contact146) or false,
        first_hit_unverified146=(primary and ctx.reticle_checked and
            ctx.reticle_hit_zone==nil) or false}
end

-- DEV35: a native weapon_shout is valued by its own cone cohort, not by
-- sweep reach, trajectory, cleave or a head prior. Damage is the native
-- torso shout scalar at the root distance; target_index is the order the
-- front reaches the rows (dropoff lerp only, as natively). The impact is the
-- latest credited delivery. Unknown geometry stays non-exact.
function Engine.project_shout35(action, action_name, powered, ctx, api, edge, f)
    local targets = ctx.targets
    local rows = type(targets) == "table" and api.shout_cohort_dev35(action, targets) or nil
    if not rows then
        return {action=action_name, shape="shout", exact=false, relative=number(f.attack, 0), expected=nil,
            control=0, confidence="native-shout-geometry-unknown35", head_probability=0, features=f}
    end
    local order = {}
    for i = 1, min(#targets, 3) do
        if rows[i] and (i == 1 or targets[i].visible ~= false) then order[#order+1] = i end
    end
    table.sort(order, function(a, b) return rows[a].distance < rows[b].distance end)
    local contributions, variances, seen = {}, {}, {}
    local sum, evaluated, latest = 0, 0, nil
    for rank, i in ipairs(order) do
        local t = targets[i]
        local u = t.unit
        if u and not seen[u] then
            seen[u] = true
            local row = {}
            for k, v in pairs(t) do row[k] = v end
            row.distance = rows[i].distance
            local dmg = number(api.damage(action, powered, "torso", row,
                {target_index=rank, charge_level=edge and edge._sms_charge_level, edge=edge}), nil)
            if dmg and dmg > 0 then
                local cap16 = number(t.shield_cap_r16, nil)
                if cap16 then dmg = min(dmg, cap16) end
                local hp = number(t.hp, i == 1 and ctx.target_health or nil)
                local amount = hp and min(dmg, max(0, hp)) or dmg
                contributions[i] = amount
                variances[i] = 0
                sum = sum + amount
                evaluated = evaluated + 1
                latest = max(latest or 0, rows[i].delay)
            end
        end
    end
    for i = 1, min(#targets, 3) do
        if contributions[i] == nil then contributions[i] = 0; variances[i] = 0 end
    end
    local control = clamp((number(f.impact,0) + number(f.stagger,0)*2)/35, 0, 1)
    local primary_target = targets[1]
    if not rows[1] or (primary_target and primary_target.stagger_immune_r16) then control = 0 end
    return {action=action_name, shape="shout", expected=sum, primary=contributions[1],
        impact_delay=latest or number(action.shout_at_time, nil),
        target_damage=contributions, target_variance_next18=variances,
        relative=nil, head_probability=0, exact=true, control=control,
        impact=number(f.impact,0), cleave=0, reach=number(rows.range35, 0),
        camera_alignment=rows[1] and 1 or 0, evaluated_targets=evaluated,
        confidence="native-shout-geometry35", features=f, shout35=true}
end

function Engine.project(action, action_name, powered, ctx, api, edge)
    if type(action) ~= "table" or type(action_name)~="string" or type(ctx)~="table"
        or type(api)~="table" or type(api.features)~="function" then return nil end
    -- DEV32: a native target_finder that flings at action_end is valued by
    -- its damage_target terminal against the one precision target, with the
    -- impact at the finder's end. The first action stays the finder.
    local finder32, finder32_name
    if action.kind == "target_finder" then
        local fling, fling_name = api.fling_route_dev32 and api.fling_route_dev32(ctx.weapon_template, action)
        if not fling then return nil end
        finder32, finder32_name, action, action_name = action, action_name, fling, fling_name
    end
    local f = api.features(action, powered, ctx.armor_type)
    if not f or f.direct ~= true then return nil end
    if action.kind == "weapon_shout" and api.shout_cohort_dev35 then
        return Engine.project_shout35(action, action_name, powered, ctx, api, edge, f)
    end
    -- The generic action_reach() falls back to a tuning constant. ONLY the
    -- native swept collision-matrix envelope can prove physical exclusion.
    local physical=type(api.native_reach)=='function' and
        number(api.native_reach(action,ctx.weapon_template),nil) or nil
    if physical and physical>0 then
        local snapshots=api._sms_feature_snapshot35
        local record=snapshots and snapshots[f]
        local measured=record and record[physical]
        if not measured then
            measured={}
            for k,v in pairs(f) do measured[k]=v end
            measured.reach=physical
            measured.reach_proven146=true
            if snapshots then
                record=record or {};record[physical]=measured;snapshots[f]=record
            end
        end
        f=measured
    end
    -- The action graph is immutable for this decision. Attack shape is
    -- identical across charge/powered projections of the same named action.
    local shapes=api._sms_shape_cache_next15
    -- In a native weapon template every action_name is unique within the
    -- current decision; avoid a nested allocation for every action shape.
    local shape=shapes and shapes[action_name]
    if not shape then
        shape=Engine.trajectory(action,action_name)
        if shapes then shapes[action_name]=shape end
    end
    local targets = ctx.targets
    local primary_target = type(targets) == "table" and targets[1] or nil
    local p = measure_target(action, action_name, powered, ctx, api,
        primary_target, 1, shape, f, edge)
    if not p.exact then return {action=action_name, shape=shape, exact=false,
        relative=number(f.attack, 0), expected=nil, control=0, confidence=p.reason,
        head_probability=p.head_p, features=f} end
    local sticky22,sticky_status22
    if api.sticky_contact22 then
        local descriptor,reason=api.sticky_contact22(action,powered,ctx,primary_target)
        sticky_status22=reason
        if descriptor then
            local opts={target_index=1,charge_level=edge and edge._sms_charge_level,edge=edge,contact_phase22='sticky'}
            local normal=0
            if descriptor.count>1 then normal=number(api.damage(action,powered,descriptor.zone,primary_target,opts),nil) end
            opts.contact_phase22='sticky_last'
            local last=number(api.damage(action,powered,descriptor.zone,primary_target,opts),nil)
            local cap16=number(primary_target and primary_target.shield_cap_r16,nil)
            if cap16 and normal and last then normal,last=min(normal,cap16),min(last,cap16) end
            if normal and last then
                local events={}
                for i=1,descriptor.count do
                    events[i]={offset=descriptor.offsets[i],damage=(i==descriptor.count and last or normal)*clamp(number(p.sight_p,0),0,1)}
                end
                descriptor.events=events;sticky22=descriptor
            else
                -- Eligibility and lock remain meaningful when optional HP
                -- calculations expire; no zero-valued invented damage.
                descriptor.events={};sticky22=descriptor
                sticky_status22='OPTIONAL_PHASE_SCALAR_UNKNOWN'
            end
        end
    end
    local contributions = {p.expected}
    local variances_next18 = {p.variance_next18 or 0}
    local sum, evaluated_targets = p.expected, 1
    -- NEXT16 M13: one native victim cannot contribute twice to a sweep. A
    -- frame may contain the same unit as primary and as a collateral sensor
    -- candidate (or the same collateral unit twice). Double credit falsely
    -- inflates cleave damage and synthetic group TTK. Keep input slots stable
    -- for the TTK planner while explicitly zeroing duplicate victims.
    local primary_unit=primary_target and primary_target.unit
    local secondary_unit=nil
    local forced_abort22=api.forced_primary_abort22 and api.forced_primary_abort22(action,powered,primary_target,ctx)
    if type(targets) == "table" and not sticky22 and not forced_abort22 and not finder32
        and not (edge and edge._sms_committed_target_index25) then
        for i=2,min(#targets, 3) do
            local t = targets[i]
            local u = t and t.unit
            if t and (u == nil or (u~=primary_unit and u~=secondary_unit)) then
                if i==2 then secondary_unit=u end
                local m = measure_target(action, action_name, powered, ctx, api,
                    t, i, shape, f, edge)
                if m.exact then
                    contributions[i] = m.expected
                    variances_next18[i] = m.variance_next18 or 0
                    sum = sum + m.expected
                    evaluated_targets = evaluated_targets + 1
                end
            elseif t then
                contributions[i] = 0
            end
        end
    elseif number(ctx.forward_extras, 0) > 0 then
        -- An anonymous enemy count cannot be evaluated as actual HP damage.
        -- No fictitious percentage-based cleave multiplier is permitted.
    end
    -- DEV33: a powered ExplodeOnImpact[Cooldown] sweep blasts on its first
    -- living contact (the planner spends the contact after this sweep, so
    -- once per activation). Credited only when the primary hit lands, to
    -- rows the native radius bound covers, capped at each row's health.
    local blast33
    if powered and action.kind == "sweep" and not finder32 and api.impact_explosion_dev33 and type(targets) == "table" then
        blast33 = api.impact_explosion_dev33(action, action_name, targets)
        if blast33 then
            local landed = clamp(number(p.sight_p, 0), 0, 1)
            local credited = 0
            for i = 1, min(#targets, 3) do
                local raw = number(blast33[i], 0)
                local row = targets[i]
                if raw > 0 and type(row) == "table" then
                    local before = number(contributions[i], 0)
                    local add = landed * raw
                    local hp = number(row.hp, i == 1 and ctx.target_health or nil)
                    if hp then add = min(add, max(0, hp - before)) end
                    if add > 0 then
                        contributions[i] = before + add
                        variances_next18[i] = number(variances_next18[i], 0)
                        sum = sum + add
                        credited = credited + add
                    end
                end
            end
            blast33.credited33 = credited
        end
    end
    local control = clamp((number(f.impact,0) + number(f.stagger,0)*2)/35, 0, 1)
    -- R16: a void shield with toughness left is natively stagger immune.
    if primary_target and primary_target.stagger_immune_r16 then control = 0 end
    -- Separate sweeps have independent hit lists in native ActionSweep. Their
    -- combined damage is not all delivered at damage_window_start. Without
    -- collision matrices, credit their sum only at the end of that window.
    local impact_delay=number(action.damage_window_start,nil)
    if type(action.sweeps)=='table' and #action.sweeps>1
        and action.sweep_process_mode=='separate' and number(f.profile_count,1)>1 then
        impact_delay=number(action.damage_window_end,impact_delay)
    end
    if finder32 then
        impact_delay=number(finder32.total_time,0)+number(action.fire_time,0)
        action_name=finder32_name
    end
    return {action=action_name, shape=shape, expected=sum, primary=p.expected,
        impact_delay=impact_delay, sticky_contact22=sticky22, sticky_status22=sticky_status22,
        forced_abort22=forced_abort22==true,
        target_damage=contributions, target_variance_next18=variances_next18,
        relative=nil, head_probability=p.head_p,
        exact=true, control=control, impact=number(f.impact,0),
        cleave=number(f.cleave_attack,0), reach=number(f.reach,2.35),
        camera_alignment=p.sight_p, evaluated_targets=evaluated_targets,
        native_body22=p.body22,native_head22=p.head22,native_weak22=p.weak22,
        weak_zone22=p.weak_zone22,weak_probability22=p.weak_p22,
        confidence="native-damage+estimated-geometry", features=f,
        first_hit_reticle146=p.first_hit_reticle146,
        first_hit_unverified146=p.first_hit_unverified146,
        impact_blast33=blast33}
end

local function eligible(e, ctx, action, api)
    -- MELEE02: a source-proven direct special sweep is compared with L/H by
    -- the same native damage/time projection. The planner owns the proof
    -- (native class, special behavior, sweep kind); no name heuristics here.
    if e and e.kind=="special" then
        return type(api)=="table" and type(api.direct_special_m02)=="function"
            and not ctx.suppress_special and not ctx.force_normal_attack
            and type(action)=="table" and api.direct_special_m02(e,action,ctx)==true
    end
    if not e or (e.kind~="light" and e.kind~="heavy" and e.kind~="push_follow_up") then return false end
    if e._sms_special_lane == true and (ctx.suppress_special or ctx.force_normal_attack or
        ctx.special_lane_spend_ok == false or (ctx.special_ready == false and not ctx.special_lane_committed)) then
        return false
    end
    return true
end
local function variant_key(edge, powered)
    return tostring(edge.action_name).."|"..tostring(powered).."|"..
        tostring(edge._sms_charge_hold or 0).."|"..tostring(edge._sms_charge_level or "-").."|"..
        tostring(edge._sms_future_stacks19 or 0).."|"..tostring(edge._sms_projected_spend19 or 0).."|"..
        tostring(edge._sms_auto_completed == true)
end
Engine.variant_key17=variant_key
local function caps_copy(t)
    local o={}
    for k,v in pairs(t) do o[k]=v end
    return o
end
-- A projected ActionSweep owns only its own delayed events. The native
-- finish callback stops stickyness when another action interrupts it.
-- Keep terminal and continuing alternatives separate; a pending event is
-- never added twice or credited after the chosen native interruption.
function Engine.sticky_credit23(state, pending, cutoff, health, horizon)
    local out=caps_copy(state)
    out.damage=caps_copy(state.damage)
    out.kill_times_next10=caps_copy(state.kill_times_next10 or {})
    out.sticky_pending23=nil
    local idx=pending.target
    local hp=number(health[idx],math.huge)
    local amount=number(out.damage[idx],0)
    local last_kill=out.kill_times_next10[idx]
    local credited=false
    for _,event in ipairs(pending.events) do
        local at=pending.contact+event.offset
        -- At an equal-time chain boundary native update order is not a
        -- proven hit. Credit only strictly earlier fixed-step buckets.
        if at>=cutoff or at>=pending.native_end or at>horizon or amount>=hp then break end
        amount=min(hp,amount+event.damage);credited=true
        if amount>=hp then last_kill=at;break end
    end
    out.damage[idx]=amount
    out.kill_times_next10[idx]=last_kill
    out.primary_damage=number(out.damage[1],0)
    if credited and out.outcome_path65~=nil then out.outcome_path65=false end
    if idx==1 and last_kill and hp<math.huge and amount>=hp and not out.first_lethal_t then
        out.first_lethal_t=last_kill;out.first_lethal_step=#state.path
    end
    return out
end

-- Pure conditional scalar timeline shared by the sequence and one-edge
-- frontier. ActionSweep._start_hit_stickyness extends end_t only to duration,
-- not duration+extra. Natural expiry, target death and interruption are
-- different terminal conditions; no hypothetical dodge damage is credited.
function Engine.contact_timeline23(action,pred,contact,scale,health,horizon,state,exact_start)
    local impact=number(pred.impact_delay,nil)
    local total=number(action.total_time,nil)
    if not impact or not total or total<=0 or total==math.huge or scale<=0 then return nil end
    local start=number(exact_start,contact-impact/scale)
    local native_end=max(contact,start+total/scale)
    local sticky=pred.sticky_contact22
    if not sticky then return {native_end=native_end,release=contact,score_state=state,start=start} end
    native_end=max(native_end,contact+sticky.duration)
    local pending={events=sticky.events,target=pred.sticky_target22 or 1,contact=contact,native_end=native_end}
    local scored=Engine.sticky_credit23(state,pending,native_end,health,horizon)
    -- ALIVE and HEALTH_ALIVE are different native witnesses. A projected HP
    -- death clips value, but cannot prove immediate actor retirement. Use the
    -- uninterrupted lock envelope; expose the conditional dead-actor exit.
    local death=scored.kill_times_next10[pending.target]
    local lock=sticky.duration+sticky.extra
    local dead_exit=death and contact+math.ceil(max(sticky.dead_minimum,death-contact)/sticky.step)*sticky.step+sticky.step
    local release=min(native_end,contact+math.ceil(lock/sticky.step)*sticky.step+sticky.step)
    return {native_end=native_end,release=release,score_state=scored,start=start,
        pending=not sticky.lock and pending or nil,locked=sticky.lock==true,
        conditional_dead_exit23=dead_exit and min(native_end,dead_exit) or nil}
end

-- Compare a single complete native route using exactly the same projected
-- contact and delayed-event timeline as choose(). Initial and delayed damage
-- remain separate, and a projected kill never becomes a native hit receipt.
-- Forecast ONLY the already running, owner-verified sweep. No initial hit
-- is replayed after its native window or once the selected victim was hit.
-- The captured power selects phases; future actions read the live slot.
function Engine.committed_forecast25(actions,ctx,api)
    local s,slot=ctx.committed_sweep23,ctx.contact_slot24
    if not s or not slot or not slot.committed or slot.committed_action~=ctx.root_action
        or slot.committed_start~=s.relative_start or not ctx.fixed_identity25
        or not s.native_end or not s.relative_start or not ctx.targets or not ctx.targets[1]
        or not ctx.status or ctx.targets[1].unit~=ctx.status.unit or api.stop45 and api.stop45() then return nil end
    local action=actions[s.action]
    local scale,dt=ctx.time_scale27,ctx.fixed_step27
    if not action or action.kind~='sweep' or not dt or not scale or scale<=0 then return nil end
    local target=ctx.targets[1]
    local out={events={},native_end=s.native_end,powered=s.powered}
    if s.sticky then
        -- This is a captured native sticky victim/zone, not a new reticle
        -- abort forecast. Its past contact and past ticks are not credited.
        local settings=api.sticky_settings25 and api.sticky_settings25(action,s.powered)
        if not settings or not settings.damage or not s.sticky_match or not s.sticky_zone
            or not s.sticky_start or s.sticky_start>0 or not s.charge then return nil end
        local duration=number(settings.duration,nil)
        local count=number(settings.damage.instances,1)
        if not duration or duration<=0 or count<1 or count>16 or count%1~=0 then return nil end
        local extra=number(settings.extra_duration,0)
        out.lock_until=settings.disallow_chain_actions and math.min(s.native_end,s.sticky_start+duration+extra+dt) or nil
        local scalar={}
        for i=1,count do
            if api.stop45 and api.stop45() then return nil end
            local nominal=duration*.9/count*i
            local k=math.max(0,math.ceil((nominal-.00005)/dt)-1)
            local lo=math.floor(k*dt*10000+.5)/10000
            local hi=math.floor(math.min(duration,(k+1)*dt)*10000+.5)/10000
            if nominal>hi then k=k+1;lo=hi;hi=math.floor(math.min(duration,(k+1)*dt)*10000+.5)/10000 end
            local at=s.sticky_start+k*dt
            if lo<nominal and nominal<=hi and at>1e-7 and at<s.native_end then
                local phase=i==count and 'sticky_last' or 'sticky'
                local amount=scalar[phase]
                if amount==nil then
                    amount=api.damage(action,s.powered,s.sticky_zone,target,{target_index=1,
                        charge_level=s.charge,contact_phase22=phase})
                    if not number(amount,nil) then return nil end
                    scalar[phase]=amount
                end
                out.events[#out.events+1]={at=at,damage=math.max(0,amount)}
            end
        end
        return out
    end
    if s.stage~='before_damage_window' and s.stage~='during_damage_window' then return nil end
    -- Native _process_hit uses the current _target_index + 1. This is
    -- conditional remaining contact, not a replay of earlier victims.
    if not number(s.hits,nil) or s.hits<0 or not number(s.target_index,nil) or s.target_index<0
        or s.target_index%1~=0 or not s.target_not_hit or s.all_aborted~=false or not s.charge then return nil end
    local enter,exit=api.contact_window25(action,s.relative_start,scale,ctx)
    if not enter or not exit then return nil end
    local edge={action_name=s.action,_sms_charge_level=s.charge,
        _sms_committed_target_index25=s.target_index+1}
    local pred=Engine.project(action,s.action,s.powered,ctx,api,edge)
    if not pred or not pred.exact or api.stop45 and api.stop45() then return nil end
    local contact=api.fixed_tick25(s.relative_start+(number(pred.impact_delay,action.damage_window_start)
        -(action.action_time_offset or 0))/scale,dt,false)
    contact=math.max(dt,enter,contact)
    if contact>exit or contact>=s.native_end then return nil end
    local amount=number(pred.target_damage and pred.target_damage[1],0)
    if amount<=0 then return nil end
    out.events[1]={at=contact,damage=amount}
    out.contact=contact
    out.slot_after=api.contact_slot_hit24(slot,action,s.powered,ctx,pred,s.relative_start,contact,scale)
    local sticky=pred.sticky_contact22
    if sticky then
        out.native_end=math.max(out.native_end,contact+sticky.duration)
        out.lock_until=sticky.lock and math.min(out.native_end,contact+sticky.duration+sticky.extra+dt) or nil
        for _,event in ipairs(sticky.events) do
            out.events[#out.events+1]={at=contact+event.offset,damage=event.damage}
        end
    end
    return out
end

function Engine.committed_credit25(state,forecast,cutoff,health,horizon)
    if not forecast or not number(cutoff,nil) or cutoff<=0 then return state end
    -- An ambiguous hypothetical lock cannot authorize a future action or
    -- pay a special. Preserve the existing admitted continuation as UNKNOWN.
    if forecast.contact and forecast.contact<cutoff and forecast.lock_until and cutoff<forecast.lock_until then return state end
    local out=caps_copy(state)
    out.damage=caps_copy(state.damage)
    out.kill_times_next10=caps_copy(state.kill_times_next10 or {})
    if forecast.contact and forecast.contact<cutoff and forecast.slot_after then out.contact_slot24=forecast.slot_after end
    local hp=number(health[1],math.huge)
    local amount=number(out.damage[1],0)
    for _,event in ipairs(forecast.events) do
        if event.at>=cutoff or event.at>=forecast.native_end or event.at>horizon or amount>=hp then break end
        if event.at>0 then
            amount=min(hp,amount+event.damage)
            if amount>=hp then out.kill_times_next10[1]=event.at;out.first_lethal_t=event.at;out.first_lethal_step=0;break end
        end
    end
    out.damage[1]=amount;out.primary_damage=amount;out.committed_credit25=amount>number(state.damage[1],0)
    -- Existing outcome model only describes newly selected route damage.
    if amount>number(state.damage[1],0) then out.outcome_path65=false end
    return out
end

function Engine.phase_route_value23(action,pred,contact,scale,health,horizon)
    if type(action)~='table' or type(pred)~='table' or not pred.exact
        or type(health)~='table' or #health==0 or type(horizon)~='number'
        or type(contact)~="number" or not number(contact,nil) or contact<0 or contact>horizon
        or type(scale)~="number" or not number(scale,nil) or scale<=0 then return nil end
    local reason=pred.sticky_status22
    if pred.sticky_contact22 then
        if (reason~='CONDITIONAL_FORCED_ABORT' and reason~='CONDITIONAL_ARMOR_ABORT')
            or type(pred.sticky_contact22)~='table' or type(pred.sticky_contact22.events)~='table'
            or #pred.sticky_contact22.events~=pred.sticky_contact22.count then return nil end
    elseif reason and reason~='NO_STICKY' and reason~='PROP_DISALLOWED'
        and reason~='ZONE_DISALLOWED' and reason~='ARMOR_DISALLOWED'
        and reason~='CONTACT_DISALLOWED' then return nil end
    local state={damage={},kill_times_next10={},path={true}}
    local initial=0
    for i,hp in ipairs(health) do
        if not number(hp,nil) or hp<=0 then return nil end
        local amount=min(hp,max(0,number(pred.target_damage and pred.target_damage[i],0)))
        state.damage[i]=amount;initial=initial+amount
        if amount>=hp then state.kill_times_next10[i]=contact end
    end
    local timeline=Engine.contact_timeline23(action,pred,contact,scale,health,horizon,state)
    if not timeline then return nil end
    local result=timeline.score_state
    local useful=0
    for i,hp in ipairs(health) do useful=useful+min(hp,number(result.damage[i],0)) end
    local duration=max(.15,timeline.native_end)
    return {initial=initial,delayed=max(0,useful-initial),useful=useful,
        contact=contact,native_end=timeline.native_end,lock_until=timeline.release,
        conditional_dead_exit23=timeline.conditional_dead_exit23,
        projected_lethal=result.kill_times_next10[1],phase=reason,
        value=useful/duration,duration=duration,conditional=pred.sticky_contact22~=nil}
end

-- A first native damage WINDOW is a timeline forecast, not a confirmed hit.
-- Use it only as a bounded ranking guard against a known incoming action.
-- Eligibility, reach, first-contact and input remain with the native executor.
-- R11 4: a minion's native behavior tree evaluates its `stagger` node
-- (condition is_staggered) BEFORE `melee_combat`, so a stagger applied before
-- the attack's damage frame cancels the running melee attack. Melee attack
-- actions carry no `stagger_immune` (only climb/jump_across/open_door do).
-- interrupt_t is the projected time of a hit on the incoming attacker that
-- natively staggers or kills it; no_interrupt marks a verified hit on that
-- attacker whose native stagger projection found no stagger type.
local INTERRUPT_MARGIN_R11 = 0.10
local INTERRUPT_CREDIT_R11 = {kill=1.10, heavy=1.10, explosion=1.10, medium=1.08}
function Engine.precontact_threat_multiplier146(first_impact, full_duration, ctx,
        interrupt_t, interrupt_kind, no_interrupt)
    ctx = ctx or {}
    local tti = number(ctx.imminent_tti, nil)
    if not tti or tti <= 0 or tti > 1.25 then return 1, 'none' end
    if ctx.imminent_target_me == false or ctx.imminent_committed == false then
        return 1, 'uncommitted-or-other-target'
    end
    -- The scanner may carry a committed attack briefly after it ends.
    -- A stale threat must not make a legal armored-target heavy lose to a
    -- weak light merely because it had a shorter predicted first window.
    if ctx.incoming_fresh == false then return 1, 'stale-incoming-evidence' end
    local first = number(first_impact, nil)
    local total = number(full_duration, nil)
    if not first or first < 0 or not total or total < first then
        return .88, 'unverified-first-timing'
    end
    local cut = number(interrupt_t, nil)
    if cut and cut >= first and cut + INTERRUPT_MARGIN_R11 < tti then
        -- The incoming hit is cancelled natively: no defense pause, and the
        -- stagger duration is free combo time. Bounded ranking credit only.
        return INTERRUPT_CREDIT_R11[interrupt_kind] or 1.05,
            'native-interrupt-before-incoming-r11'
    end
    if first >= tti then
        local lateness = clamp((first - tti) / math.max(.15, tti), 0, 1)
        -- If the defense controller has supplied a *current, legal* response
        -- window, reduce enthusiasm for a melee that cannot reach first.
        -- This remains value-only: no new dodge/block input authority.
        local guard=number(ctx.defense_response_time,nil)
        if ctx.defense_admitted==true and guard and guard>=0 and guard<tti then
            -- Selected is NOT requested, requested is NOT native started,
            -- and native started does NOT prove a successful block/contact.
            local stage=ctx.defense_state146
            if stage=='NATIVE_BLOCK_STARTED' and ctx.defense_native_started146==true
                and ctx.defense_provenance_verified146==true then
                return ctx.incoming_proven==true and 0.68 or 0.78,
                    'native-defense-started-before-melee-first-window146'
            elseif stage=='BLOCK_REQUESTED' and ctx.defense_requested146==true then
                return ctx.incoming_proven==true and 0.78 or 0.84,
                    'native-defense-requested-not-started146'
            elseif stage=='BLOCK_SELECTED' and ctx.defense_selected146==true then
                return ctx.incoming_proven==true and 0.84 or 0.88,
                    'native-defense-selected-not-requested146'
            elseif stage==nil or stage=='LEGACY_PLAN_AVAILABLE' then
                -- A legacy/untyped admitted flag is not evidence of selection,
                -- an InputService write or native ActionHandler start. Keep
                -- only a bounded forecast penalty; do not infer a block.
                return 0.88,'legacy-untyped-defense-stage-unverified146'
            end
            return 0.88,'unverified-defense-stage146'
        end
        -- An unselected, native-legal plan may inform tentative comparison,
        -- but MUST NOT receive the selected-defense benefit or imply a block.
        local possible=number(ctx.defense_plan_response_time146,nil)
        if ctx.defense_plan_available146==true and possible and possible>=0
            and possible<tti then
            return 0.86,'native-defense-plan-available-not-selected146'
        end
        if ctx.incoming_proven==false then
            -- Heuristic TTI is not an observed hit and must have a bounded
            -- effect on scoring, without discarding a real imminent threat.
            return 0.90 - 0.08 * lateness, 'predicted-incoming-before-window'
        end
        return 0.84 - 0.16 * lateness, 'incoming-before-first-window'
    end
    if total > tti then
        -- An early projected sweep does NOT prove interruption of an enemy.
        -- R11 4: hitting the attacker first without a native stagger leaves
        -- its attack running into this combo.
        if no_interrupt == true then
            return ctx.incoming_proven == true and 0.88 or 0.92,
                'first-hit-no-native-stagger-r11'
        end
        return 0.94, 'incoming-during-combo-recovery'
    end
    return 1, 'attack-finishes-before-tti'
end

-- R11 4: record, once per path, the first projected hit that lands on the
-- committed incoming attacker before its native damage frame. The attacker
-- may be the primary or a modelled cleave victim (slots 1-3). Native
-- target_index is the sweep hit order: 1 when the attacker is this
-- projection's primary, otherwise the last modelled cleave slot (the
-- smallest modelled power share), so a secondary credit is never optimistic.
-- A verified no-stagger is recorded for a hit-index-1 projection only.
function Engine.interrupt_step_r11(state, next_state, ctx, api, action, powered, td, end_t, pred)
    next_state.interrupt_t_r11 = state.interrupt_t_r11
    next_state.interrupt_kind_r11 = state.interrupt_kind_r11
    next_state.no_interrupt_r11 = state.no_interrupt_r11
    if next_state.interrupt_t_r11 then return end
    local unit = ctx.incoming_unit
    local tti = number(ctx.imminent_tti, nil)
    local targets = ctx.targets
    if not unit or not tti or end_t >= tti or type(targets) ~= 'table' then return end
    local slots = min(#targets, 3)
    local k
    for i = 1, slots do
        local t = targets[i]
        if type(t) == 'table' and t.unit == unit then k = i; break end
    end
    local target = k and targets[k]
    if not target or number(td and td[k], 0) <= 0 then return end
    -- R16: on a void shield the projected "kill" is the shield break; it
    -- interrupts only where the native break forces a shield_broken stagger.
    if next_state.kill_times_next10[k]
        and (not target.shield_cap_r16 or target.shield_break_stagger_r16) then
        next_state.interrupt_t_r11, next_state.interrupt_kind_r11 = end_t, 'kill'
        return
    end
    local primary = pred and pred.projected_target
    local hit_index = (primary == unit or (primary == nil and k == 1)) and 1 or max(k, slots)
    local kind = api.interrupt_stagger_r11 and api.interrupt_stagger_r11(action, powered, pred, hit_index)
    if kind then
        next_state.interrupt_t_r11, next_state.interrupt_kind_r11 = end_t, kind
    elseif kind == false and hit_index == 1 then
        next_state.no_interrupt_r11 = true
    end
end

-- NEXT7: rank estimated quick finishes and multi-target eliminations in
-- addition to expected DPS. Only already evaluated native-damage paths may
-- receive this bonus; it does not invent collisions or confirm server kills.
-- O(4) bounded per candidate, even during a horde.
function Engine.lethal_speed_value_next7(state,ctx,health,base_score)
    local score=number(base_score,0)
    if not state or state.exact==nil or state.exact<=0 or score<=0 then return score end
    local hp=number(health and health[1],number(ctx and ctx.target_health,nil))
    local first=number(state.first_lethal_t,nil)
    local bonus=0
    local crowded=ctx and (ctx.dense==true or ctx.incoming_horde==true)
    if hp and hp>0 and hp<math.huge and first and first>0
        and number(state.primary_damage,0)>=hp then
        -- Earliest predicted lethal contact is more useful than overkill.
        -- For a lone poxwalker a fast Light can outrank a slightly higher-DPS
        -- Heavy; hordes still value true multi-target swing damage.
        -- NEXT7: a bounded, strictly decreasing first-lethal-time reward.
        -- The previous HP/first formula saturated at 50% of score for both
        -- 0.3s Light and 0.8s Heavy, masking the timing distinction.
        -- Normalize to a 0.55-second reference window, independent of the
        -- victim's HP scale, preserving the planner's other score terms.
        local weight=crowded and .10 or .50
        bonus=bonus+score*weight*(.55/(.55+first))
    end
    if crowded and type(ctx.targets)=='table' and type(state.damage)=='table' then
        local secondary=0
        for i=2,math.min(4,#ctx.targets) do
            local target=ctx.targets[i]
            local cap=number(health and health[i],nil)
            if target and target.visible==true and target.alive~=false
                and cap and cap>0 and cap<math.huge
                and number(state.damage[i],0)>=cap then
                secondary=secondary+cap
            end
        end
        if secondary>0 then
            bonus=bonus+math.min(score*.35,secondary*.20/math.max(.15,number(state.elapsed,1)))
        end
    end
    return score+bonus
end

local function sum_capped(damage, health)
    local s=0
    for i,value in pairs(damage) do
        if type(i)=="number" then
            s=s+min(number(value,0),number(health and health[i],math.huge))
        end
    end
    return s
end

-- A projected kill may promote a visible in-reticle neighbour for the next
-- legal action. This is planning only: the executor still requires real live
-- health, its canonical target sensor and native transition validation.
local function phase_scene(ctx,state,health)
    if not ctx.targets or #state.path==0 or number(state.damage[1],0)<number(health[1],math.huge) then
        return ctx,1,nil
    end
    local focus
    for i=2,#ctx.targets do
        local target=ctx.targets[i]
        if target and target.alive~=false and target.visible==true and number(target.bearing,-1)>=.985
            and number(state.damage[i],0)<number(health[i],math.huge) then focus=i;break end
    end
    if not focus then return ctx,1,nil end
    local view=caps_copy(ctx)
    local order={focus}
    -- A predicted defeated primary must not consume the next sweep's
    -- second hitmass slot. Keep original indices for damage accounting.
    for i=1,#ctx.targets do
        local target=ctx.targets[i]
        if i~=focus and target.alive~=false and number(state.damage[i],0)<number(health[i],math.huge) then
            order[#order+1]=i
        end
    end
    view.targets={}
    for i,original in ipairs(order) do view.targets[i]=ctx.targets[original] end
    local target=view.targets[1]
    view.status={unit=target.unit,distance=target.distance}
    view.target_health,view.target_distance=target.hp,target.distance
    view.hit_zone=target.hit_zone or 'torso'
    view.reticle_checked=false;view.reticle_hit_zone=nil
    view.focus_weakspot_zone=nil -- old primary's reticle cannot prove the neighbour's zone
    view.head_weakspot=target.head_weakspot
    return view,table.concat(order,","),order
end

-- NEXT8: heavy/special-charge variants cannot score damage before the
-- native hold gate has elapsed. A chain's chain_time is a permission window,
-- not a proof that the physical LMB charge has already been completed.
-- Preserve a legitimate in-progress windup, but never credit time spent idle
-- or wielding an unrelated action as completed charge.
function Engine.earliest_impact_step_next8(edge,action,ctx,actions,path_len,step)
    local hold=max(0,number(edge and edge._sms_charge_hold,0))
    if hold<=0 then return step end
    local scale=max(.1,number(ctx and ctx.time_scale27,1))
    local hit_scale=scale
    if ctx and ctx.action_time_scale18 then
        hit_scale=ctx.action_time_scale18(ctx,action)
        local source=actions and actions[edge.start_action or edge.source_action]
        if path_len>0 or edge.start_action or edge.source_action~=ctx.root_action then
            scale=ctx.action_time_scale18(ctx,source)
        end
    end
    local credited=0
    if path_len==0 and ctx and edge and edge.source_action==ctx.root_action
        and not edge.start_action then
        local root_action=type(actions)=='table' and actions[ctx.root_action] or nil
        local kind=root_action and root_action.kind or nil
        if kind=='windup' or kind=='charge' or kind=='windup_heavy' then
            credited=min(hold,max(0,number(ctx.root_elapsed,0)))
        end
    end
    local hit=max(0,number(action and action.damage_window_start,0))
    return max(step,max(0,hold-credited)/scale+hit/hit_scale)
end

-- Fair native evaluation budget: the first Light cannot be starved by
-- many Heavy charge variants (and conversely) in the initial graph layer.
function Engine.root_fair_edges_next10(edges)
    if type(edges)~='table' or #edges<2 then return edges end
    local seen,first={},{}
    for _,e in ipairs(edges) do
        if type(e)=='table' and (e.kind=='light' or e.kind=='heavy' or e.kind=='push_follow_up')
            and not first[e.kind] then first[e.kind]=e end
    end
    if not first.light or not first.heavy then return edges end
    local order={first.light,first.heavy}
    seen[first.light]=true;seen[first.heavy]=true
    for _,e in ipairs(edges) do if not seen[e] then order[#order+1]=e end end
    return order
end

-- NEXT35: root fairness across real charge variants, not just edge names.
function Engine.root_jobs35(edges,actions,ctx,api,state,variant_reader)
    local groups,first_family,max_count={},{},0
    local normal_light,normal_heavy
    for _,source in ipairs(Engine.root_fair_edges_next10(edges) or {}) do
        if api.stop45 and api.stop45() then break end
        local action=actions[source.action_name]
        if eligible(source,ctx,action,api) and type(action)=='table' and
            (type(api.root_condition)~='function' or api.root_condition(source,action,ctx)~=false) then
            local read=variant_reader or api.variants
            local variants=type(read)=='function' and read(source,action,ctx,state) or nil
            if type(variants)~='table' or #variants==0 then variants={source} end
            local family=source.kind or 'other'
            if source._sms_special_lane then family=family..'_powered' end
            local group={source=source,variants=variants,family=family}
            groups[#groups+1]=group
            if not first_family[family] then
                first_family[family]=group
                if family=='light' then normal_light=group end
                if family=='heavy' then normal_heavy=group end
            end
            max_count=max(max_count,#variants)
        end
    end
    local jobs={}
    local function add(group,index)
        jobs[#jobs+1]={source=group.source,variant=group.variants[index]}
    end
    -- Give each admitted action family one root evaluation before duplicate
    -- branches of the same family. A denied powered root cannot consume the
    -- first normal Light or Heavy slot, and resets/specials remain candidates.
    if normal_light then add(normal_light,1) end
    if normal_heavy then add(normal_heavy,1) end
    for _,group in ipairs(groups) do
        if api.stop45 and api.stop45() then break end
        if group~=normal_light and group~=normal_heavy and first_family[group.family]==group then add(group,1) end
    end
    for _,group in ipairs(groups) do
        if api.stop45 and api.stop45() then break end
        if first_family[group.family]~=group then add(group,1) end
    end
    for vi=2,max_count do
        if api.stop45 and api.stop45() then break end
        for _,group in ipairs(groups) do
            if api.stop45 and api.stop45() then break end
            if group.variants[vi] then add(group,vi) end
        end
    end
    return jobs
end

-- NEXT11: preserving a native combo is useful only if it does not sacrifice
-- a materially faster *known* lethal. An unconfirmed lethal is never treated
-- as a promise; this guard only compares source-evaluated timelines.
function Engine.continuation_worth_next11(best,continuation)
    if not best or not continuation or (tonumber(continuation.score) or -math.huge)
        < (tonumber(best.score) or 0)*.96 then return false end
    local fast=tonumber(best.first_lethal_t)
    local slow=tonumber(continuation.first_lethal_t)
    if fast and fast>0 and (not slow or slow-fast>math.max(.06,fast*.08)) then
        return false
    end
    return true
end

-- NEXT12: once every visible, known-HP enemy in this small native scene
-- has been *projected* eliminated, more simulated swings cannot improve its
-- time-to-clear. Preserve room for larger scenes and all unknown-HP targets.
-- This is search pruning only, not a real kill, input or server-effect ACK.
function Engine.scene_cleared_next12(state,ctx,health)
    if type(state)~='table' or type(state.path)~='table' or #state.path==0
        or type(ctx)~='table' or type(health)~='table' then return false end
    local targets=ctx.targets
    if type(targets)~='table' or #targets==0 then return false end
    local found=false
    for i=1,#targets do
        local target=targets[i]
        if target and target.alive~=false and target.visible~=false then
            local unit=target.unit
            local duplicate=false
            if unit~=nil then
                for j=1,i-1 do
                    local prior=targets[j]
                    if prior and prior.alive~=false and prior.visible~=false and prior.unit==unit then duplicate=true;break end
                end
            end
            if not duplicate then
                if i>3 then return false end -- the native projection only covers 3
                local hp=number(health[i],nil)
                if not hp or hp<=0 or hp==math.huge then return false end
                if number(state.damage and state.damage[i],0)+1e-6<hp then return false end
                found=true
            end
        end
    end
    return found
end

-- NEXT13: prefer the quicker, legal Light on a near-equivalent TTK only
-- when the existing native damage/armor model supports it. Unknown armor,
-- bounce/glance-prone damage or insufficient scene coverage never wins by speed
-- alone. A Heavy clearing more enemies remains superior regardless of windup.
function Engine.fast_near_tie_next13(best,candidate,ctx)
    if not best then return candidate end
    if not candidate or candidate==best then return best end
    local bp=best.path and best.path[1]
    local cp=candidate.path and candidate.path[1]
    if not bp or not cp or bp.kind~='heavy' or cp.kind~='light' then return best end
    if candidate.allowed19==false then return best end
    local bs=number(best.score,nil)
    local cs=number(candidate.score,nil)
    if not bs or not cs or bs<=0 or cs<bs*.94 then return best end
    local bpred=best.first_prediction141
    local cpred=candidate.first_prediction141
    if type(cpred)~='table' or cpred.exact~=true
        or number(cpred.expected,0)<=0 or type(cpred.features)~='table'
        or number(cpred.features.armor,nil)==nil then return best end
    -- NEXT17: the source-native damage model can report zero torso damage
    -- against armor while the verified, unobstructed head zone is positive.
    -- Never use an unverified head prior to circumvent an armor bounce gate.
    local native_body_ok=number(cpred.native_body22,0)>0
    local verified_head_only=ctx and ctx.reticle_checked==true
        and ctx.reticle_hit_zone=='head' and cpred.first_hit_reticle146==true
        and number(cpred.native_head22,0)>0
        and number(cpred.head_probability,0)>0
    if not native_body_ok and not verified_head_only then return best end
    if type(bpred)~='table' or bpred.exact~=true then return best end
    -- Native low-armor effectiveness is a possible bounce/glance even when
    -- the optional high-armor scene classification is absent. Keep the
    -- historical fail-closed gate unless a head contact is independently
    -- verified on this same opponent.
    if number(cpred.features.armor,0)<.20 and not verified_head_only then return best end
    local bsummary=best.tactical_next10
    local csummary=candidate.tactical_next10
    if not bsummary or not csummary
        or number(bsummary.estimated_kills,-1)~=number(csummary.estimated_kills,-2)
        or number(bsummary.known_live_targets,-1)~=number(csummary.known_live_targets,-2) then
        return best
    end
    local bt=number(best.first_lethal_t,nil)
    local ct=number(candidate.first_lethal_t,nil)
    if not bt or not ct or bt<=0 or ct<=0 or ct>bt*1.06 then return best end
    local bclear=number(bsummary.estimated_clear_time,nil)
    local cclear=number(csummary.estimated_clear_time,nil)
    if bclear and cclear and cclear>bclear*1.06 then return best end
    local bi=number(best.first_impact_t141,nil)
    local ci=number(candidate.first_impact_t141,nil)
    if not bi or not ci or ci>=bi-.06 then return best end
    return candidate
end

function Engine.choose(actions, root, ctx, api)
    if type(actions)~="table" or type(actions[root])~="table" or
        type(ctx)~="table" or type(api)~="table" or type(api.edges)~='function'
        or type(api.time)~='function' or type(api.project)~='function' or type(api.safe)~='function' then return nil end
    local depth_limit=clamp(api.depth or 5,1,6)
    local beam_width=clamp(api.width or 7,2,12)
    -- Crowd branches contend for the same native scalar budget. Keep three
    -- distinct root lanes (best, alternative kind and paid lane) rather
    -- than spending the horizon on near-identical residual paths.
    -- Offline oracle may explicitly retain the original wider beam.
    if not ctx.combo27 and not ctx.resource_projection19 and #(ctx.targets or {})>=3
        and api.reference_full_beam49~=true then beam_width=math.min(beam_width,3) end
    local horizon=clamp(api.horizon or 3.5,1,5)
    local max_expanded=clamp(api.max_expanded or 120,12,240)
    -- max_expanded counts only ACCEPTED branches. Previously hundreds of
    -- non-damaging source edges could exhaust CPU/native calls without
    -- increasing expanded at all. Bound *evaluations* separately.
    local max_evaluated=clamp(api.max_evaluated or max(48,max_expanded*2),48,320)
    -- Cached projections may be shared by many source edges; bounding only
    -- unique native calls cannot cap CPU spent on duplicate charge variants.
    local max_attempted=clamp(api.max_attempted or max(96,max_evaluated*4),96,1024)
    api._sms_shape_cache_next15={}
    api._sms_feature_snapshot35=api.immutable_features35==true and {} or nil
    ctx._native_primary_forecast_complete30=false
    local variants_read=api.variants
    local edges_read=api.edges
    local keys54
    if api.immutable_variants54==true and not ctx.resource_projection19 and not ctx.combo27 then
        local memo54,edges54={},{}
        edges_read=function(graph,node)
            local cached=edges54[node]
            if cached==nil then cached=api.edges(graph,node) or false;edges54[node]=cached end
            return cached or nil
        end
        if type(variants_read)=='function' then
            local read=variants_read
            variants_read=function(edge,action,context,state)
                local cached=memo54[edge]
                if cached==nil then cached=read(edge,action,context,state) or false;memo54[edge]=cached end
                return cached or nil
            end
        end
        keys54={}
    end
    local root_powered=ctx.runtime_special_active == true
    -- Separate damage-variant field (Transonic slot bit is a moveset mode).
    if ctx.scoring_special_active_m02~=nil then root_powered=ctx.scoring_special_active_m02==true end
    local power_resource=ctx.powered_resource146
    local active_minimum=power_resource and power_resource.active_minimum
    local heat_resource=power_resource and power_resource.heat_rate and power_resource
    local cooldown_resource=power_resource and power_resource.cooldown and power_resource
    local wave_resource=api.project_wave146 and power_resource
    local hammer=api.project_hammer146 and ctx.hammer146
    local shivs=ctx.template_name=="dual_shivs_p1_m1" or ctx.template_name=="dual_shivs_p1_m2"
    local hard_lockout=heat_resource and heat_resource.lockout_enabled and not heat_resource.soft_lockout
    local time_scale=number(ctx.time_scale27,1)
    if time_scale<=0 then time_scale=1 end
    time_scale=max(.1,time_scale)
    local beam={{node=root,powered=root_powered,elapsed=0,control=0,
        damage={},path={},exact=0,score=-math.huge,prev_hit_delay=0,
        special_contacts=ctx.special_contact_activations,special_expiry=ctx.special_contact_expiry,
        contact_slot24=ctx.contact_slot24,
        special_balance=power_resource and power_resource.balance,
        wave_armed=wave_resource and wave_resource.armed~=nil,
        special_recovery=cooldown_resource and cooldown_resource.recovery}}
    local best=nil
    local considered19={}
    local expanded=0
    local memo={}
    local reserve_limited35={}
    local stats={evaluated=0,expanded=0,native=0,fallback=0,
        scenes=#(ctx.targets or {}),evaluation_budget_hit_next15=false,
        max_evaluated_next15=max_evaluated,attempted_next15=0,
        max_attempted_next15=max_attempted,attempt_budget_hit_next15=false,
        timing_pruned_next29=0}
    local function stopped45()
        if api.stop45 and api.stop45() then stats.budget_stop45=true;return true end
        return false
    end
    local health={}
    local scene_memo38=api.scene_next18 and api.immutable_scene38==true and {} or nil
    local root_scene51={}
    if type(ctx.targets)=="table" and #ctx.targets>0 then
        for i=1,#ctx.targets do
            local row=ctx.targets[i]
            if type(row)~='table' then return nil end
            health[i]=number(row.hp,math.huge)
        end
    else health[1]=number(ctx.target_health,math.huge) end
    local probability65=api.sequence_distribution65==true and not ctx.combo27
        and not ctx.resource_projection19 and #(ctx.targets or {})==1
        and health[1]>0 and health[1]<math.huge
    local priority50=not ctx.combo27 and not ctx.resource_projection19 and #(ctx.targets or {})>=3
    local frontier50={}
    local seq50,live50=0,0
    local function higher50(a,b)
        return a.score>b.score or (a.score==b.score and a._frontier_order50<b._frontier_order50)
    end
    local function push50(item)
        seq50=seq50+1;item._frontier_order50=seq50
        if number(item.damage[1],0)<health[1] then live50=live50+1 end
        local i=#frontier50+1
        while i>1 do
            local parent=math.floor(i/2)
            if not higher50(item,frontier50[parent]) then break end
            frontier50[i]=frontier50[parent];i=parent
        end
        frontier50[i]=item
    end
    local function pop50()
        local n=#frontier50
        if n==0 then return nil end
        local item,tail=frontier50[1],frontier50[n]
        frontier50[n]=nil;n=n-1
        if n>0 then
            local i=1
            while i*2<=n do
                local j=i*2
                if j<n and higher50(frontier50[j+1],frontier50[j]) then j=j+1 end
                if not higher50(frontier50[j],tail) then break end
                frontier50[i]=frontier50[j];i=j
            end
            frontier50[i]=tail
        end
        if number(item.damage[1],0)<health[1] then live50=live50-1 end
        return item
    end
    for depth_iteration65=1,(priority50 and max_expanded+1 or depth_limit) do
        if stopped45() then break end
        local pool={}
        for _,state in ipairs(beam) do
            if expanded>=max_expanded or stats.evaluation_budget_hit_next15 or stopped45() then break end
            if #state.path<depth_limit and not state.sticky_terminal22 and not Engine.scene_cleared_next12(state,ctx,health) then
            -- One immutable scene order per beam state. It depends on this
            -- state's already-projected damage, not on each candidate edge.
            -- Reusing it within a decision avoids allocating the same focus
            -- target reorder and copying the same context for every variant.
            local projection_ctx,focus,order,scene_key
            if type(api.scene_next18)=='function' then
                -- Only the production residual-health scene opts in. Exact
                -- number keys avoid merging distinct near-lethal residuals.
                -- The scene uses only damage[1..3] and whether path is empty.
                if scene_memo38 and #state.path>0 then
                    local a,b,c=state.damage[1] or 0,state.damage[2] or 0,state.damage[3] or 0
                    local x=scene_memo38[a];if not x then x={};scene_memo38[a]=x end
                    local y=x[b];if not y then y={};x[b]=y end
                    local entry=y[c]
                    if entry then
                        projection_ctx,order,focus,scene_key=entry[1],entry[2],entry[3],entry[4]
                        stats.scene_reused38=(stats.scene_reused38 or 0)+1
                    else
                        projection_ctx,order,focus,scene_key=api.scene_next18(ctx,state,health,scene_memo38==nil)
                        y[c]={projection_ctx,order,focus,scene_key}
                    end
                else projection_ctx,order,focus,scene_key=api.scene_next18(ctx,state,health,scene_memo38==nil) end
            else
                projection_ctx,focus,order=phase_scene(ctx,state,health)
            end
            -- Never expand a forecast-dead primary toward a rear or hidden
            -- enemy when the current sensor cannot prove a legal next target.
            if projection_ctx then
            local edges=(#state.path==0 and api.root_edges or edges_read)(actions,state.node)
            local root_jobs=#state.path==0 and Engine.root_jobs35(edges,actions,ctx,api,state,variants_read) or nil
            if root_jobs then edges=root_jobs end
            for i=1,#(edges or {}) do
                if expanded>=max_expanded or stats.evaluation_budget_hit_next15 or stopped45() then break end
                local source=root_jobs and edges[i].source or edges[i]
                if root_jobs or (eligible(source,ctx,actions[source.action_name],api) and type(actions[source.action_name])=="table") then
                    local alternatives
                    if not root_jobs and type(variants_read)=='function' then
                        alternatives=variants_read(source,actions[source.action_name],ctx,state)
                    end
                    local variant_count=root_jobs and 1 or (type(alternatives)=='table' and #alternatives or 0)
                    if variant_count==0 then variant_count=1 end
                    for vi=1,variant_count do
                        if expanded>=max_expanded or stopped45() then break end
                        if stats.evaluated>=max_evaluated then
                            stats.evaluation_budget_hit_next15=true
                            break
                        end
                        if stats.attempted_next15>=max_attempted then
                            stats.evaluation_budget_hit_next15=true
                            stats.attempt_budget_hit_next15=true
                            break
                        end
                        stats.attempted_next15=stats.attempted_next15+1
                        local edge=root_jobs and edges[i].variant or ((type(alternatives)=='table' and #alternatives>0)
                            and alternatives[vi] or source)
                        if ctx.resource_projection19 then
                            edge=caps_copy(edge)
                            local paid=ctx.special_lane_committed and (#state.path==0 or
                                (state.path[1] and state.path[1]._sms_special_lane)) and 1 or 0
                            edge._sms_projected_spend19=math.max(0,(state.spent or 0)
                                +(edge._sms_special_lane and 1 or 0)-paid)
                        end
                        local action=actions[edge.action_name]
                        -- Each successor has its own interruption boundary;
                        -- do not mutate the shared source state or its scene.
                        local state,projection_ctx,focus,order,scene_key=state,projection_ctx,focus,order,scene_key
                        local base_step,impact_scale,interrupt_at23,sweep_start23,windup_request23,contact_tick25,arrival_slot27
                        if state.sticky_action_end22 then
                            if api.post_sticky_time22 then
                                base_step,impact_scale,interrupt_at23,sweep_start23,contact_tick25,arrival_slot27=api.post_sticky_time22(edge,action,ctx,state)
                                if edge.start_action then windup_request23=interrupt_at23 end
                            end
                            if not base_step then base_step=math.huge;impact_scale=1 end
                            if state.sticky_pending23 and interrupt_at23 then
                                state=Engine.sticky_credit23(state,state.sticky_pending23,interrupt_at23,health,horizon)
                                if type(api.scene_next18)=='function' then
                                    projection_ctx,order,focus,scene_key=api.scene_next18(ctx,state,health,true)
                                else
                                    projection_ctx,focus,order=phase_scene(ctx,state,health)
                                end
                                if not projection_ctx or Engine.scene_cleared_next12(state,ctx,health) then base_step=math.huge end
                            end
                        elseif api.combo_time18 then
                            base_step,impact_scale,sweep_start23,windup_request23,contact_tick25,arrival_slot27=api.combo_time18(edge,action,ctx,state)
                        end
                        if #state.path==0 and ctx.committed_forecast25 and sweep_start23~=nil then
                            local credited=Engine.committed_credit25(state,ctx.committed_forecast25,
                                interrupt_at23 or windup_request23 or sweep_start23,health,horizon)
                            if credited~=state then
                                state=credited
                                if api.combo_time18 then
                                    local new_step,new_scale,new_start,new_windup,new_contact,fresh=api.combo_time18(edge,action,ctx,state)
                                    if new_step~=base_step or new_scale~=impact_scale or new_start~=sweep_start23
                                        or new_windup~=windup_request23 or new_contact~=contact_tick25 then
                                        base_step=math.huge
                                    else arrival_slot27=fresh end
                                end
                                if state.committed_credit25 and number(state.damage[1],0)>=number(health[1],math.huge) then
                                    -- A current predicted kill is not actual target retirement.
                                    -- Do not promote a different victim for this first input.
                                    projection_ctx=nil
                                elseif type(api.scene_next18)=='function' then
                                    projection_ctx,order,focus,scene_key=api.scene_next18(ctx,state,health,true)
                                else projection_ctx,focus,order=phase_scene(ctx,state,health) end
                                if not projection_ctx or Engine.scene_cleared_next12(state,ctx,health) then base_step=math.huge;impact_scale=impact_scale or 1 end
                            end
                        end
                        local native_clock_plan=base_step~=nil
                        -- NEXT29: native timing supplies a lower bound before
                        -- costly damage/geometry projection. A later separate
                        -- sweep can only move impact forward. Do not spend the
                        -- existing projection budget on an unreachable horizon;
                        -- final source timing and api.safe still run below.
                        if not native_clock_plan then
                            impact_scale=ctx.action_time_scale18 and ctx.action_time_scale18(ctx,action) or time_scale
                            base_step=number(api.time(edge,action,ctx,state.elapsed),99)
                            local extra=number(edge._sms_charge_hold,0)-number(edge._sms_charge_baseline,0)
                            if extra>0 then
                                if #state.path==0 and edge.source_action==ctx.root_action and not edge.start_action then
                                    extra=math.max(0,number(edge._sms_charge_hold,0)
                                        -math.max(number(edge._sms_charge_baseline,0),number(ctx.root_elapsed,0)))
                                end
                                local hold_scale=time_scale
                                if ctx.action_time_scale18 and (#state.path>0 or edge.start_action or edge.source_action~=ctx.root_action) then
                                    hold_scale=ctx.action_time_scale18(ctx,actions[edge.start_action or edge.source_action])
                                end
                                base_step=base_step+extra/hold_scale
                            end
                        end
                        local earliest=base_step
                        if not native_clock_plan and (state.contact_slot24 or ctx.ordered_native27) and #state.path>0 then
                            -- Unknown projected departure cannot purchase another
                            -- modeled resource event. The actual legal root remains
                            -- eligible for the existing conservative fallback.
                            earliest=math.huge
                        elseif not native_clock_plan then
                            if #state.path>0 then earliest=max(0.055,earliest-state.prev_hit_delay) end
                            earliest=Engine.earliest_impact_step_next8(edge,action,ctx,actions,#state.path,earliest)
                        end
                        if earliest<=3 and state.elapsed+earliest<=horizon+0.001 then
                        local heat_before_start=heat_resource and state.special_balance+heat_resource.heat_rate*
                            max(0,earliest-number(action.damage_window_start,0)/impact_scale)
                        -- A native captured sweep may remain powered at contact after
                        -- expiry. Only exact start timestamps extend this forecast;
                        -- legacy timing without a verified start stays conservative.
                        local expiry_sample23=sweep_start23 or (state.elapsed+earliest)
                        local powered=edge._sms_forces_special_active==true
                            or state.powered and (state.special_contacts==nil or state.special_contacts>0)
                                and (not active_minimum or state.special_balance>=active_minimum)
                                and (not heat_resource or (heat_resource.heat_state~="lockout"
                                    and heat_resource.heat_state~="exploding"
                                    and (not hard_lockout or heat_before_start<1)))
                                and (not state.special_expiry or expiry_sample23<state.special_expiry)
                        local projected_balance=state.special_balance
                        local projected_recovery=state.special_recovery
                        local slot24=arrival_slot27 or (state.contact_slot24 and api.contact_slot_at24 and
                            api.contact_slot_at24(state.contact_slot24,sweep_start23,windup_request23 or sweep_start23))
                        if cooldown_resource and not slot24 and api.project_cooldown146 then
                            local start_at=sweep_start23 or state.elapsed+max(0,earliest-number(action.damage_window_start,0)/impact_scale)
                            local root=#state.path==0 and ctx.cooldown_root_settings146 or nil
                            projected_balance,projected_recovery,powered=api.project_cooldown146(cooldown_resource,state,
                                action,actions[edge.start_action],start_at,root)
                            if cooldown_resource.class=="WeaponSpecialExplodeOnImpactCooldown" then
                                powered=powered and (not state.special_contacts or state.special_contacts>0)
                                    and (not state.special_expiry or expiry_sample23<state.special_expiry)
                            end
                        end
                        if slot24 and api.contact_slot_power24 then
                            -- Only the already-running sweep was valued with its
                            -- immutable capture above. This is a NEW sweep start.
                            powered=api.contact_slot_power24(slot24)
                            if slot24.class=='impact_cooldown' then
                                projected_balance=slot24.balance;projected_recovery=slot24.recovery
                            end
                        end
                        -- The wave is dispatched by a proc. It is not powered L/H damage.
                        if wave_resource then powered=false end
                        if hammer and powered and not slot24 then
                            if #state.path==0 and number(hammer.finish_hits,0)>0 then
                                -- A non-aborting native character hit still spends on departure.
                                powered=false
                            elseif hammer.expires then
                                powered=state.elapsed+max(0,earliest-number(action.damage_window_start,0)/impact_scale)
                                    <hammer.expires
                            end
                        end
                        -- The same attack at 500 HP and at residual 50 HP
                        -- has different effective-damage/TTK breakpoints.
                        local key
                        if keys54 then
                            local k=keys54[edge]
                            if not k then k={};keys54[edge]=k end
                            local index=powered and 2 or 1
                            key=k[index]
                            if not key then key=variant_key(edge,powered);k[index]=key end
                        else key=variant_key(edge,powered) end
                        local scene_id=scene_memo38 and (#state.path==0 and not state.committed_credit25 and root_scene51 or projection_ctx) or (scene_key or focus or false)
                        local scene_memos=memo[scene_id]
                        if not scene_memos then scene_memos={};memo[scene_id]=scene_memos end
                        local reserve_scene=reserve_limited35[scene_id]
                        if not reserve_scene then reserve_scene={};reserve_limited35[scene_id]=reserve_scene end
                        -- A partial estimate made under the secondary reservation is
                        -- not a permanent negative when a later branch releases it.
                        local released35=order and focus~=1 and health[1] and health[1]<math.huge
                            and number(state.damage[1],0)>=health[1]
                        if released35 and reserve_scene[key] then
                            key=key..'|released_secondary_reserve35'
                            stats.reserve_reconsidered35=(stats.reserve_reconsidered35 or 0)+1
                        end
                        local pred=scene_memos[key]
                        if slot24 and not slot24.known and slot24.live then pred=false end
                        if ctx.ordered_native27 and #state.path>0 and ctx.contact_slot24
                            and (not slot24 or not slot24.known) then pred=false end
                        if pred==nil then
                            -- A source-backed foreground retarget in THIS
                            -- branch no longer needs the forecast-dead primary's
                            -- reserved scalar quota. Other live-primary branches
                            -- keep their reservation; the total cap is unchanged.
                            local prior_primary_complete30=ctx._native_primary_forecast_complete30
                            if order and focus~=1 and health[1] and health[1]<math.huge
                                and number(state.damage[1],0)>=health[1] then
                                ctx._native_primary_forecast_complete30=true
                            end
                            local skips_before=ctx._secondary_budget_skipped146 or 0
                            pred=api.project(action,edge.action_name,powered,projection_ctx,edge) or false
                            if (ctx._secondary_budget_skipped146 or 0)>skips_before then reserve_scene[key]=true end
                            ctx._native_primary_forecast_complete30=prior_primary_complete30
                            if pred and order and pred.target_damage then
                                pred=caps_copy(pred)
                                local remapped,variances={},{}
                                for i,amount in pairs(pred.target_damage) do
                                    local original=order[i] or i
                                    remapped[original]=amount
                                    variances[original]=number(pred.target_variance_next18 and
                                        pred.target_variance_next18[i],0)
                                end
                                pred.target_damage=remapped
                                pred.target_variance_next18=variances
                                local primary=projection_ctx.targets and projection_ctx.targets[1]
                                pred.projected_target=primary and primary.unit or nil
                                if pred.sticky_contact22 then pred.sticky_target22=order[1] or 1 end
                            end
                            scene_memos[key]=pred
                            stats.evaluated=stats.evaluated+1
                            if pred and pred.exact then stats.native=stats.native+1
                            else stats.fallback=stats.fallback+1 end
                        end
                        if power_resource and not heat_resource and not cooldown_resource
                            and not wave_resource and api.project_special_balance146 then
                            projected_balance=api.project_special_balance146(power_resource,projected_balance,action,powered)
                        end
                        if pred and pred~=false and pred.exact and (not power_resource or projected_balance~=nil)
                            and number(pred.expected,0)>0 and
                            (not edge._sms_special_lane or (state.spent or 0) < number(ctx.special_lane_budget,16)) then
                            local step=base_step
                            local impact_delay=number(pred.impact_delay,number(action.damage_window_start,.15))
                            local actual_contact25
                            if slot24 and sweep_start23 and api.contact_window25 and api.fixed_tick25 then
                                local enter,exit=api.contact_window25(action,sweep_start23,impact_scale,ctx)
                                if enter and exit then
                                    local fixed_contact=api.fixed_tick25(sweep_start23+(impact_delay-(action.action_time_offset or 0))/impact_scale,ctx.fixed_step27,false)
                                    if fixed_contact==nil then step=math.huge
                                    else
                                        actual_contact25=math.max(enter,fixed_contact,contact_tick25 or enter)
                                        if actual_contact25>exit then actual_contact25=nil;step=math.huge
                                        else step=math.max(.000001,actual_contact25-state.elapsed) end
                                    end
                                else step=math.huge end
                            else
                                -- DEV32: a finder has no damage window; its fling lands at the finder end.
                                local window_start=number(action.damage_window_start,action.kind=='target_finder' and 0 or impact_delay)
                                step=step+max(0,impact_delay-window_start)/impact_scale
                            end
                            -- Native chain_time is measured from action start, while our
                            -- accumulated time ends at each preceding impact.
                            if not native_clock_plan then
                                if #state.path>0 then step=max(0.055,step-state.prev_hit_delay) end
                                step=Engine.earliest_impact_step_next8(edge,action,ctx,actions,#state.path,step)
                            end
                            if state.hammer_contact then
                                step=max(step,state.hammer_contact.delay+impact_delay/impact_scale)
                            end
                            local end_t=state.elapsed+step
                            if step>0 and step<=3 and end_t<=horizon+0.001 and
                                api.safe(edge,action,pred.features,ctx,state.elapsed,pred,end_t) then
                                expanded=expanded+1
                                local contacts=state.special_contacts
                                local expiry=state.special_expiry
                                if heat_resource and api.project_special_balance146 then
                                    projected_balance=api.project_special_balance146(heat_resource,projected_balance,
                                        action,powered,step)
                                end
                                local expired_at_contact23=expiry and end_t>=expiry
                                if not slot24 and powered and contacts and action.kind=="sweep" then
                                    if not expired_at_contact23 then
                                        contacts=max(0,contacts-1)
                                        if ctx.special_contact_duration then expiry=end_t+ctx.special_contact_duration end
                                    else
                                        -- Captured power can survive expiry, but no
                                        -- fictitious live slot debit or refresh.
                                        contacts=0
                                    end
                                end
                                local retains_power,wave_armed,wave_dispatch,hammer_contact
                                if slot24 and api.contact_slot_hit24 then
                                    local actual_contact=actual_contact25
                                    slot24=api.contact_slot_hit24(slot24,action,powered,projection_ctx,pred,
                                        sweep_start23,actual_contact,impact_scale)
                                end
                                if hammer then
                                    if powered and action.kind=="sweep" then
                                        hammer_contact=api.project_hammer146(hammer,action,pred.target_damage or {pred.expected},
                                            ctx.hammer_targets146,end_t)
                                    end
                                    -- Advance only the state common to the contact cases.
                                    -- The miss may retain power, but cannot buy another projected powered hit.
                                    retains_power=powered and hammer.expires and end_t<hammer.expires
                                        and (not hammer_contact or hammer_contact.nonabort_retains
                                            and not hammer_contact.can_disorient)
                                elseif wave_resource then
                                    local start_at=end_t-max(0,impact_delay/impact_scale)
                                    projected_balance,wave_armed,wave_dispatch=api.project_wave146(wave_resource,
                                        state,action,start_at,end_t)
                                    retains_power=wave_armed
                                elseif heat_resource then
                                    retains_power=powered and (not hard_lockout or projected_balance<1)
                                elseif cooldown_resource then
                                    if cooldown_resource.class=="WeaponSpecialCooldownCharges" then
                                        retains_power=powered and not action.activate_special_during_sweep
                                    else
                                        retains_power=powered and (contacts==nil or contacts>0)
                                    end
                                elseif power_resource then
                                    retains_power=not active_minimum or projected_balance>=active_minimum
                                elseif contacts~=nil then
                                    retains_power=contacts>0
                                elseif ctx.persistent_mode_after_action18 then
                                    retains_power=ctx.persistent_mode_after_action18(action,pred.features.special_variant)
                                else
                                    retains_power=not pred.features.special_variant
                                end
                                if slot24 then
                                    contacts=slot24.remaining;expiry=slot24.expiry
                                    retains_power=api.contact_slot_power24(slot24)
                                    if slot24.class=='impact_cooldown' then
                                        projected_balance=slot24.balance;projected_recovery=slot24.recovery
                                    end
                                end
                                local next_state={node=edge.action_name,elapsed=end_t,
                                    contact_slot24=slot24,
                                    sweep_start23=sweep_start23,windup_request23=windup_request23,
                                    captured_powered23=powered==true,
                                    special_contacts=contacts,special_expiry=expiry,
                                    special_balance=projected_balance,
                                    special_recovery=projected_recovery,
                                    hammer_contact=hammer_contact,
                                    first_hammer_contact=state.first_hammer_contact or hammer_contact,
                                    wave_armed=wave_armed,
                                    wave_dispatch=state.wave_dispatch or (wave_dispatch and #state.path+1),
                                    powered=retains_power and (state.powered or cooldown_resource and powered)
                                        and not ctx.powered_resource_unknown146
                                        and not (expired_at_contact23 and not cooldown_resource and not slot24),
                                    spent=(state.spent or 0)+(edge._sms_special_lane and not ctx.unmetered_lane34 and 1 or 0),
                                    control=state.control+number(pred.control,0),
                                    primary_damage=number(state.primary_damage,0),
                                    first_lethal_t=state.first_lethal_t,
                                    first_lethal_step=state.first_lethal_step,
                                    exact=state.exact+1,damage=caps_copy(state.damage),
                                    damage_variance_next18=caps_copy(state.damage_variance_next18 or {}),
                                    kill_times_next10=caps_copy(state.kill_times_next10 or {}),path={},
                                    prediction=pred,prev_hit_delay=impact_delay/impact_scale,
                                    action_scale18=impact_scale,
                                    first_impact_t141=state.first_impact_t141 or end_t,
                                    first_prediction141=state.first_prediction141 or pred,
                                    debuff_m02=state.debuff_m02}
                                if slot24 then next_state.powered=api.contact_slot_power24(slot24) end
                                if ctx.ordered_native27 and action.kind~='sweep' and api.route_input28 then
                                    api.route_input28(next_state,ctx,edge)
                                end
                                if shivs and #state.path==1 then
                                    next_state.second_impact146=end_t
                                    next_state.second_prediction146=pred
                                else
                                    next_state.second_impact146=state.second_impact146
                                    next_state.second_prediction146=state.second_prediction146
                                end
                                local td=pred.target_damage or {pred.expected}
                                -- MELEE02: a native on-hit debuff applied by an
                                -- earlier weapon-special hit scales THIS later hit
                                -- on the same unit while its duration lasts. The
                                -- proc fires after its own hit: never credited to it.
                                local debuffs_m02=state.debuff_m02
                                local debuffed1_m02=false
                                for target_index,amount in pairs(td) do
                                    if type(target_index)=="number" then
                                        local scale_m02=1
                                        local entry_m02=debuffs_m02 and debuffs_m02[target_index]
                                        if entry_m02 and end_t<entry_m02.expiry then
                                            if entry_m02.factor=='per_action' then
                                                scale_m02=api.debuff_scale_m02 and api.debuff_scale_m02(action,powered,target_index) or 1
                                            else scale_m02=entry_m02.factor end
                                            if scale_m02>1 then
                                                if target_index==1 then debuffed1_m02=true end
                                                stats.debuff_credit_m02=(stats.debuff_credit_m02 or 0)+1
                                            end
                                        end
                                        next_state.damage[target_index]=number(next_state.damage[target_index],0)+number(amount,0)*scale_m02
                                        if api.special_debuff_m02 and number(amount,0)>0 then
                                            local factor,duration=api.special_debuff_m02(edge,action,target_index)
                                            if factor then
                                                if next_state.debuff_m02==debuffs_m02 then
                                                    next_state.debuff_m02=caps_copy(debuffs_m02 or {})
                                                end
                                                next_state.debuff_m02[target_index]={expiry=end_t+duration,factor=factor}
                                            end
                                        end
                                        -- Approximate independent swing uncertainty
                                        -- for tie/risk comparison ONLY, not a kill ACK.
                                        local v=number(pred.target_variance_next18 and
                                            pred.target_variance_next18[target_index],0)*scale_m02*scale_m02
                                        next_state.damage_variance_next18[target_index]=
                                            number(next_state.damage_variance_next18[target_index],0)+max(0,v)
                                        local hp=number(health[target_index],math.huge)
                                        if hp>0 and hp<math.huge and not next_state.kill_times_next10[target_index]
                                            and next_state.damage[target_index]>=hp then
                                            next_state.kill_times_next10[target_index]=end_t
                                        end
                                    end
                                end
                                -- Cumulative outcome evaluation is needed only when the
                                -- modeled path contains uncertainty. Deterministic paths
                                -- retain the original allocation-free progression.
                                if probability65 and not powered and not edge._sms_special_lane and not debuffed1_m02
                                    and (state.outcome_path65~=nil or
                                        number(next_state.damage_variance_next18[1],0)>0) then
                                    local outcome=Engine.advance_outcomes65(state.outcome_path65,
                                        number(state.damage[1],0),pred,health[1],end_t)
                                    next_state.outcome_path65=outcome or false
                                    if outcome then
                                        next_state.damage[1]=outcome.mean
                                        next_state.damage_variance_next18[1]=outcome.variance
                                        if not outcome.complete then
                                            next_state.kill_times_next10[1]=nil
                                            next_state.first_lethal_t=nil
                                            next_state.first_lethal_step=nil
                                        elseif not next_state.kill_times_next10[1] then
                                            next_state.kill_times_next10[1]=end_t
                                        end
                                        stats.probability_paths65=(stats.probability_paths65 or 0)+1
                                    else
                                        stats.probability_fallback65=(stats.probability_fallback65 or 0)+1
                                    end
                                elseif state.outcome_path65~=nil then
                                    -- A powered/resource transition is outside this bounded
                                    -- ordinary-target model. Never restart a distribution from
                                    -- its mean after such a transition.
                                    next_state.outcome_path65=false
                                end
                                Engine.interrupt_step_r11(state,next_state,ctx,api,action,powered,td,end_t,pred)
                                for j=1,#state.path do next_state.path[j]=state.path[j] end
                                next_state.path[#next_state.path+1]=edge
                                local sticky=pred.sticky_contact22
                                local timeline=Engine.contact_timeline23(action,pred,end_t,impact_scale,health,horizon,next_state,sweep_start23)
                                local continuing23
                                local scoring_end22=end_t
                                if sticky and timeline then
                                    local end_native=timeline.native_end
                                    local release=timeline.release
                                    -- A lockless source stays at its initial contact for
                                    -- expansion. Its terminal sibling gets the full
                                    -- uninterrupted forecast; a later chain only receives
                                    -- events strictly preceding that native input boundary.
                                    if timeline.pending and end_t<end_native then
                                        continuing23=caps_copy(next_state)
                                        continuing23.sticky_pending23=timeline.pending
                                        continuing23.sticky_action_start22=timeline.start
                                        continuing23.sticky_action_end22=end_native
                                        continuing23.sticky_lock_until22=end_t
                                    end
                                    next_state=timeline.score_state
                                    next_state.sticky_lock_until22=release
                                    next_state.sticky_terminal22=not timeline.locked or release>=end_native
                                    if not next_state.sticky_terminal22 then
                                        next_state.sticky_action_start22=timeline.start
                                        next_state.sticky_action_end22=end_native
                                    end
                                    scoring_end22=math.max(end_t,release)
                                    next_state.elapsed=scoring_end22
                                elseif sticky then
                                    -- Missing native duration cannot authorize a follow-up.
                                    next_state.sticky_terminal22=true
                                    next_state.sticky_timing_unknown23=true
                                end
                                next_state.primary_damage=number(next_state.damage[1],0)
                                if not next_state.first_lethal_t and number(health[1],math.huge)<math.huge
                                    and next_state.primary_damage>=health[1]
                                    and (not next_state.outcome_path65 or next_state.outcome_path65.complete) then
                                    next_state.first_lethal_t=next_state.kill_times_next10[1] or end_t
                                    next_state.first_lethal_step=#next_state.path
                                end
                                local raw=sum_capped(next_state.damage,health)
                                local recovery=type(api.recovery)=="function" and
                                    number(api.recovery(action,edge,ctx,hammer_contact),0.12) or 0.12
                                -- Terminal recovery uses the selected action's actual
                                -- end_t envelope. Do not add a generic recovery a
                                -- second time after the native sticky extension.
                                local duration=max(0.15,scoring_end22+max(0,recovery))
                                if timeline and not hammer_contact then duration=max(.15,timeline.native_end) end
                                local dps=raw/duration
                                local control_score=min(1.5,next_state.control*0.15)/duration
                                next_state.projected_duration=duration
                                next_state.expected_dps=dps
                                next_state.utility_score=control_score
                                next_state.score=dps+control_score
                                if type(api.sequence_objective)=='function' then
                                    local objective=api.sequence_objective(next_state,ctx,dps,control_score)
                                    if objective and number(objective.score,nil) then
                                        next_state.score=objective.score
                                        next_state.projected_ttk=objective.projected_ttk
                                        next_state.objective=objective.objective
                                    end
                                end
                                if type(api.power_sword_objective)=='function' then
                                    local objective=api.power_sword_objective(next_state,ctx,dps,control_score)
                                    if objective and number(objective.score,nil) then
                                        next_state.score=objective.score
                                        next_state.projected_ttk=objective.projected_ttk
                                        next_state.objective=objective.objective
                                    end
                                end
                                if type(api.tactical_score_next10)=='function' then
                                    local scored,detail=api.tactical_score_next10(
                                        next_state,ctx,health,next_state.score)
                                    if number(scored,nil) then
                                        next_state.score=scored
                                        next_state.tactical_next10=detail
                                    end
                                else
                                    next_state.score=Engine.lethal_speed_value_next7(
                                        next_state,ctx,health,next_state.score)
                                end
                                -- Bounded native breakpoint tie-break; no synthetic damage.
                                if type(api.armor_breakpoint)=='function' then
                                    local bonus=number(api.armor_breakpoint(next_state,ctx),0)
                                    next_state.score=next_state.score*(1+clamp(bonus,0,0.055))
                                end
                                if type(api.risk_adjustment)=='function' then
                                    local adjusted=api.risk_adjustment(next_state,ctx,next_state.score)
                                    if number(adjusted,nil) then next_state.score=adjusted end
                                end
                                if type(api.resource_cost19)=='function' then
                                    next_state.score=next_state.score*(1-clamp(api.resource_cost19(next_state,ctx),0,.5))
                                end
                                if wave_resource then
                                    local opportunity=0
                                    for target_index in pairs(next_state.kill_times_next10) do
                                        opportunity=opportunity+(ctx.wave_kill_values146[target_index] or 0)
                                    end
                                    next_state.wave_kill_value=min(opportunity,wave_resource.maximum-projected_balance)
                                    -- Rank a close resource opportunity without adding to the projected balance.
                                    next_state.score=next_state.score*(1+.02*next_state.wave_kill_value/wave_resource.maximum)
                                end
                                -- A verified *reticle zone* is not a confirmed hit,
                                -- but it is stronger preflight than an empty ray.
                                -- Apply a bounded ranking preference only, never
                                -- relax api.safe/native input legality or claim kills.
                                if #state.path==0 then
                                    next_state.first_hit_preflight146=pred.first_hit_reticle146
                                        and 'RETICLE_ZONE_VERIFIED' or
                                        (pred.first_hit_unverified146 and 'UNVERIFIED_RETICLE'
                                            or 'GEOMETRY_ONLY')
                                else
                                    next_state.first_hit_preflight146=state.first_hit_preflight146
                                end
                                if ctx.reticle_checked==true then
                                    if next_state.first_hit_preflight146=='RETICLE_ZONE_VERIFIED' then
                                        next_state.score=next_state.score*1.035
                                    elseif next_state.first_hit_preflight146=='UNVERIFIED_RETICLE' then
                                        next_state.score=next_state.score*0.92
                                    end
                                end
                                local survival_multiplier,risk_reason=
                                    Engine.precontact_threat_multiplier146(
                                        next_state.first_impact_t141,duration,ctx,
                                        next_state.interrupt_t_r11,next_state.interrupt_kind_r11,
                                        next_state.no_interrupt_r11)
                                next_state.score=next_state.score*survival_multiplier
                                next_state.precontact_risk146=risk_reason
                                -- Never convert a score to a synthetic dodge,
                                -- block, first-hit ACK or observed enemy stun.
                                if type(api.outcome_adjust141)=='function' then
                                    local adjusted,reason=api.outcome_adjust141(next_state,ctx,next_state.score)
                                    if number(adjusted,nil) then
                                        next_state.score=adjusted
                                        next_state.outcome_reason141=reason
                                    end
                                end
                                considered19[#considered19+1]=next_state
                                if continuing23 then
                                    -- Share scalar ranking only, not terminal damage or
                                    -- lethal state. The continuing branch is expanded
                                    -- under the same beam, deadline and native caps.
                                    continuing23.score=next_state.score
                                    continuing23.projected_duration=next_state.projected_duration
                                    continuing23.first_hit_preflight146=next_state.first_hit_preflight146
                                    pool[#pool+1]=continuing23
                                else
                                    pool[#pool+1]=next_state
                                end
                                if not best or next_state.score>best.score then best=next_state end
                            end
                        end
                        else
                            stats.timing_pruned_next29=stats.timing_pruned_next29+1
                        end
                    end
                end
            end
            end -- verified projected scene available NEXT18
            end -- terminal-scene search prune NEXT12
        end
        if #pool==0 and not priority50 then break end
        if (not priority50 and depth_iteration65==depth_limit)
            or expanded>=max_expanded or stats.evaluation_budget_hit_next15 or stats.budget_stop45 then
            stopped45()
            stats.terminal_beam_skipped65=true
            break
        end
        table.sort(pool,function(a,b)
            if a.score==b.score then return tostring(a.node)<tostring(b.node) end
            return a.score>b.score
        end)
        -- Bounded beam diversity: a high-immediate-DPS Heavy variant must
        -- not prune every low-immediate-damage Light setup before its legal
        -- follow-up can be evaluated. This is SEARCH coverage, not a Light
        -- preference in the final scoring or an extra input authority.
        if priority50 then
            -- Preserve promising continuation states without a width cut.
            -- Stable heap priority; original expansion, native and CPU caps.
            for i=#pool,1,-1 do if #pool[i].path<depth_limit then push50(pool[i]) end end
            local next50=pop50()
            if not next50 then break end
            beam={next50}
        elseif #pool<=beam_width then
            -- The sorted pool is exclusively owned by this depth. Reuse it
            -- rather than allocate/copy a second identical array.
            beam=pool
        else
            beam={}
            local selected={}
            local function admit(s)
                if s and not selected[s] and #beam<beam_width then
                    beam[#beam+1]=s
                    selected[s]=true
                end
            end
            admit(pool[1])
            if #beam<beam_width then
                local primary=pool[1].path[1] and pool[1].path[1].kind
                for _,candidate in ipairs(pool) do
                    if candidate.path[1] and candidate.path[1].kind~=primary then
                        admit(candidate)
                        break
                    end
                end
            end
            -- With a wider beam retain different paid/normal starting lanes,
            -- but never exceed the original beam_width / max_expanded budget.
            if #beam<beam_width then
                local kinds={}
                for _,s in ipairs(beam) do
                    local f=s.path[1]
                    kinds[tostring(f and f.kind)..'|'..tostring(f and f._sms_special_lane==true)]=true
                end
                for _,candidate in ipairs(pool) do
                    if #beam>=beam_width then break end
                    local f=candidate.path[1]
                    local kind=tostring(f and f.kind)..'|'..tostring(f and f._sms_special_lane==true)
                    if not kinds[kind] then admit(candidate);kinds[kind]=true end
                end
            end
            for _,candidate in ipairs(pool) do
                if #beam>=beam_width then break end
                admit(candidate)
            end
        end
        -- Once EVERY retained branch has already credited the original
        -- primary's full HP, the source-backed scene adapter cannot select it
        -- again. Reclaim its unused scalar quota for legal foreground retargets;
        -- the total native budget remains unchanged. This is forecast state,
        -- never an observed kill, input reservation or permission to attack.
        if not ctx._native_primary_forecast_complete30 and #beam>0
            and type(api.scene_next18)=='function'
            and health[1] and health[1]>0 and health[1]<math.huge then
            local complete=true
            for _,pending in ipairs(beam)do
                if number(pending.damage[1],0)<health[1] then complete=false;break end
            end
            if complete and priority50 and live50>0 then complete=false end
            if complete then
                ctx._native_primary_forecast_complete30=true
                stats.primary_budget_reclaimed30=true
            end
        end
        if expanded>=max_expanded or stats.evaluation_budget_hit_next15 or stopped45() then break end
    end
    stats.expanded=expanded
    if type(api.resource_admit19)=='function' then
        local baseline
        for _,s in ipairs(considered19) do
            if (s.spent or 0)==0 and (not baseline or s.score>baseline.score) then baseline=s end
        end
        best=nil
        for _,s in ipairs(considered19) do
            local ok,reason,gain=api.resource_admit19(s,ctx,baseline)
            s.allowed19=ok
            if ok and s.path[1] and s.path[1]._sms_special_lane then
                s.path[1]._sms_economy19={reason=reason,gain=gain,charges=ctx.special_charges,
                    target=ctx.status and ctx.status.unit,hp=ctx.target_health,at=ctx.now}
            end
            if ok and (not best or s.score>best.score) then
                best=s
                local e=s.path[1]
                if e and e._sms_special_lane then
                    e._sms_economy19={reason=reason,gain=gain,charges=ctx.special_charges,
                        target=ctx.status and ctx.status.unit,hp=ctx.target_health,at=ctx.now}
                end
            end
        end
    end
    if not best or #best.path==0 then return nil,stats end
    if ctx.preferred_action19 and (tonumber(ctx.imminent_tti) or 99)>.6 then
        local continuation
        for _,s in ipairs(considered19) do
            if s.allowed19~=false and s.path[1] and s.path[1].action_name==ctx.preferred_action19
                and (not continuation or s.score>continuation.score) then continuation=s end
        end
        if Engine.continuation_worth_next11(best,continuation) then
            best=continuation;best.continued19=true
        end
    end
    -- Apply AFTER native resource admission and continuation policy, so the
    -- final choice cannot resurrect a rejected/unauthorized synthetic action.
    if best.path[1] and best.path[1].kind=='heavy' then
        local champion=best
        for _,alternative in ipairs(considered19) do
            champion=Engine.fast_near_tie_next13(champion,alternative,ctx)
        end
        if champion~=best then best=champion;best.fast_tie_next13=true end
    end
    -- Explain WHY the current planner chose Light/Heavy. The alternatives
    -- are candidates actually evaluated by the same native source, not
    -- hypothetical attacks invented by a diagnostic layer. This is small,
    -- bounded O(max_expanded) work after the graph search is complete.
    local by_kind={}
    for _,candidate in ipairs(considered19) do
        local e=candidate.path and candidate.path[1]
        local kind=e and e.kind
        local v=number(candidate.score,nil)
        if candidate.allowed19~=false and v and
            (kind=='light' or kind=='heavy' or kind=='push_follow_up' or kind=='special') then
            local previous=by_kind[kind]
            if not previous or v>previous.score then
                by_kind[kind]={score=v,action=e.action_name,
                    first_hit=number(candidate.first_impact_t141,nil),
                    lethal_t=number(candidate.first_lethal_t,nil),
                    group_clear_t=candidate.tactical_next10 and
                        number(candidate.tactical_next10.estimated_clear_time,nil),
                    projected_dps=number(candidate.expected_dps,nil),
                    path_len=#candidate.path}
            end
        end
    end
    stats.family_comparison_next15=by_kind
    stats.winner_kind_next15=best.path[1] and best.path[1].kind
    stats.winner_score_next15=best.score
    -- Cached search edges belong to this decision; executor receives separate
    -- mutable occurrences even when the same edge appears twice in a combo.
    if keys54 then
        local path={}
        for i,e in ipairs(best.path) do path[i]=caps_copy(e) end
        best.path=path
    end
    local first=best.path[1]
    local powered_step, powered_heavy_step, powered_heavy_name
    for i, edge in ipairs(best.path) do
        if edge._sms_special_lane == true then
            powered_step=powered_step or i
            if edge.kind == 'heavy' and not powered_heavy_step then
                powered_heavy_step, powered_heavy_name=i,edge.action_name
            end
        end
    end
    return {first=first,sequence=best.path,score=best.score,continued19=best.continued19==true,
        target_ttk=best.first_lethal_t or best.projected_ttk,
        target_ttk_lethal=best.first_lethal_t~=nil,
        target_ttk_kill_step=best.first_lethal_step,
        target_kill_probability65=best.outcome_path65 and best.outcome_path65.kill_mass or nil,
        target_ttk_conditional65=best.outcome_path65 and best.outcome_path65.kill_mass>0
            and best.outcome_path65.kill_weighted/best.outcome_path65.kill_mass or nil,
        target_ttk_earliest65=best.outcome_path65 and best.outcome_path65.earliest or nil,
        target_expected_overkill65=best.outcome_path65 and best.outcome_path65.overkill or nil,
        target_probability_method65=best.outcome_path65 and 'bounded-independent-contact-estimate'
            or (best.outcome_path65==false and 'unavailable' or nil),
        powered_step=powered_step,powered_heavy_step=powered_heavy_step,
        powered_heavy_action=powered_heavy_name,
        wave_dispatch_forecast146=best.wave_dispatch,
        wave_kill_value146=best.wave_kill_value,
        hammer_contact_forecast146=best.first_hammer_contact,
        objective=best.objective or 'dps',
        expected_dps=best.expected_dps,utility_score=best.utility_score,
        expected_damage=sum_capped(best.damage,health),estimated_duration=best.elapsed,
        native_steps=best.exact,path_steps=#best.path,
        aim_action_name=first.action_name,first_prediction=best.first_prediction141,
        stats=stats,engine=Engine.VERSION,
        first_impact_t141=best.first_impact_t141,
        second_impact146=best.second_impact146,second_prediction146=best.second_prediction146,
        outcome_reason141=best.outcome_reason141 or 'baseline',
        precontact_risk146=best.precontact_risk146 or 'none',
        interrupt_t_r11=best.interrupt_t_r11,interrupt_kind_r11=best.interrupt_kind_r11,
        incoming_unit_r11=ctx.incoming_unit,
        first_hit_preflight146=best.first_hit_preflight146 or 'GEOMETRY_ONLY'},stats
end
return Engine
