-- Same-unit native-ray admitted zones. HOTFIX17 compares prior vs calibrated
-- choices using the SAME candidates and guards, without extra raycasts/shots.
local M={}
local function finite(v,def)
    v=tonumber(v);return v and v==v and v~=math.huge and v~=-math.huge and v or def
end
function M.choose(candidates,baseline,weapon,old,service,ballistics,now,weakspot_opportunity)
    if type(candidates)~='table' or type(baseline)~='table' or type(weapon)~='table'
        or not service or not service.effectiveness or not ballistics then return nil end
    baseline._learning_impact17=nil;baseline._native_zone_ttk_next13=nil
    for _,p in ipairs(candidates) do p._learning_impact17=nil;p._native_zone_ttk_next13=nil end
    local guard=service.validator
    local prior_only=guard and guard:policy('aim:'..tostring(weapon.template_name))==0
    local hp=finite(baseline.target_health,nil)
    if not hp or hp<=0 or weapon.pellet or type(weapon.mode)~='table'
        or weapon.mode.prediction==false or not finite(baseline.damage_estimate,nil) then return nil end
    local effect,prob=service.effectiveness,service.probability
    local old_zone=old and old.unit==baseline.unit and old.hit_zone or nil
    local cache={};local prior_scores={};local live_scores={};local adjusted=false
    local function score(point,prior)
        if point.unit~=baseline.unit or not finite(point.damage_estimate,nil) or point.damage_estimate<=0 then return nil end
        -- Invocation-local memoization: identical immutable point/model/context,
        -- no cross-frame, target, buff, weapon or HP reuse.
        local scores=prior and prior_scores or live_scores
        local saved=scores[point]
        if saved~=nil then
            if saved==false then return nil end
            return saved[1],saved[2],saved[3]
        end
        local b=cache[point]
        if b==nil then b=ballistics.estimate(weapon,point,prob,true) or false;cache[point]=b end
        if not b then scores[point]=false;return nil end
        if finite(b.prior,nil) and math.abs(b.hit_chance-b.prior)>1e-8 then adjusted=true end
        local native22=finite(point.native_damage22,point.damage_estimate)
        if math.abs(native22-point.damage_estimate)>1e-8 then adjusted=true end
        local request={hp=hp,damage=prior and native22 or point.damage_estimate,
            hit_chance=prior and (b.prior or b.hit_chance) or b.hit_chance,cadence=b.cadence,startup=b.startup}
        local resource=weapon.resources
        if resource then
            request.magazine=resource.magazine;request.magazine_capacity=resource.magazine_capacity
            request.reload_time=resource.reload_time;request.first_reload_time=resource.first_reload_time
            request.total_shots=resource.total_shots
        end
        if b.burst_size then request.burst_size=b.burst_size;request.burst_extra=b.burst_extra end
        local estimate=effect.ranged_ttk(request)
        if not estimate then scores[point]=false;return nil end
        local degrees=math.max(0,finite(point.error,0)*180/math.pi-.15)
        local slew=degrees/math.max(1,finite(weapon.model_aim_speed,25))
        local switch=old_zone and old_zone~=point.hit_zone and .075 or 0
        local total=(estimate.ttk+slew+switch)/math.max(.0001,estimate.kill_probability or 1)
        -- NEXT13: reuse this already-computed native TTK in the subsequent
        -- same-target zone handoff. No second evaluation, raycast or action.
        if not prior or prior_only then point._native_zone_ttk_next13=total end
        scores[point]={total,estimate,b}
        return total,estimate,b
    end
    local function choose(prior)
        local bt,be,bb=score(baseline,prior)
        if not bt then return nil end
        local best,t,e,b=baseline,bt,be,bb
        for _,p in ipairs(candidates) do
            local pt,pe,pb=score(p,prior)
            if pt and pt<t then best,t,e,b=p,pt,pe,pb end
        end
        -- Same-breakpoint torso wins over an exposed limb when cost is comparable.
        -- Never invent a hidden torso: only independently ray-verified candidates enter.
        local region=weapon.zone_policy19 and weapon.zone_policy19.region
        if region and region(best.hit_zone,best.kind=='weakspot')=='limb' then
            for _,p in ipairs(candidates) do
                if region(p.hit_zone,p.kind=='weakspot')=='torso' then
                    local pt,pe,pb=score(p,prior)
                    if pt and pe.shots_to_kill<=e.shots_to_kill and pb.hit_chance>=b.hit_chance
                        and pt<=t+math.max(.12,t*.15) then best,t,e,b=p,pt,pe,pb end
                end
            end
        end
        if weakspot_opportunity and best.kind~='weakspot' then
            local limit=t+math.min(.035,t*.05)
            for _,p in ipairs(candidates) do
                if p.kind=='weakspot' then
                    local pt,pe,pb=score(p,prior)
                    if pt and pt<=limit and pe.shots_to_kill<=e.shots_to_kill
                        and pb.hit_chance>=b.hit_chance*.98
                        and (pe.kill_probability or 1)>=(e.kill_probability or 1) then
                        best,t,e,b=p,pt,pe,pb
                        limit=pt
                    end
                end
            end
        end
        if weapon.zone_policy19 then
            local selected,reason=weapon.zone_policy19.stabilize(candidates,best,old,weapon,now,
                function(p) return score(p,prior) end)
            if selected then
                local st,se,sb=score(selected,prior)
                if st and se and sb then best=selected;t,e,b=st,se,sb;best.zone_reason19=reason end
            end
        end
        return best,t,e,b,be
    end
    local best,t,e,b,base_estimate=choose(prior_only==true)
    local before,prior_t,prior_estimate
    if adjusted and not prior_only then before,prior_t,prior_estimate=choose(true) end
    if not best then return nil end
    if before then
        best._learning_impact17={before=before.hit_zone,after=best.hit_zone,applied=adjusted,
            before_ttk=prior_estimate.ttk,after_ttk=e.ttk,t=now,
            weapon=weapon.template_name,comparison='same-verified-zones-same-hysteresis'}
    end
    if best==baseline then return nil,true end
    best.damage_reason='shared-expected-ttk';best.damage_preferred=true;best.choice_reason='global_ttk_zone'
    best.shared_projected_ttk=e.ttk;best.shared_hit_chance=prior_only and (b.prior or b.hit_chance) or b.hit_chance
    local reported_damage=prior_only and finite(best.native_damage22,best.damage_estimate) or best.damage_estimate
    best.shared_expected_dps=(reported_damage or 0)*best.shared_hit_chance/math.max(.045,b.cadence or .16)
    best.shared_time_including_alignment=t;best.shared_ttk_baseline=base_estimate.ttk
    return best,true
end
return M
