-- Bounded competition between already admitted targets. No rays, camera writes,
-- input ownership or cross-frame damage cache. Values are conditional estimates.
local M={LIMIT=3}
local function finite(x)
    x=tonumber(x)
    return x and x==x and x>-math.huge and x<math.huge and x or nil
end
local function same_safety_tier(a,b)
    return a.tracking_only146~=true and b.tracking_only146~=true
        and (a.rescue_focus==true)==(b.rescue_focus==true)
        and (a.safe_burster97==true)==(b.safe_burster97==true)
        and (a.daemon_focus==true)==(b.daemon_focus==true)
        and (a.urgent_disabler==true)==(b.urgent_disabler==true)
        and (a.urgent_projectile==true)==(b.urgent_projectile==true)
end
local function same_tier(a,b)
    if not same_safety_tier(a,b) then return false end
    local ta,tb=tonumber(a.threat_tier146) or 0,tonumber(b.threat_tier146) or 0
    local ra,rb=tonumber(a.offense_rank14613) or 0,tonumber(b.offense_rank14613) or 0
    if ta<3 and tb<3 and ra<6 and rb<6
        and not (a.urgent_disabler or b.urgent_disabler or a.urgent_projectile or b.urgent_projectile) then
        return true
    end
    return ta==tb and ra==rb
        and (not a.threat_tti146 or not b.threat_tti146
            or ta<4
            or math.abs(a.threat_tti146-b.threat_tti146)<.12)
end
local function armor_scalar(source,armor)
    local attack=type(source)=='table' and source.attack
    local value=type(attack)=='table' and attack[armor]
    return finite(value)
end
local function suitability(wp,p)
    local dp=wp.priority_damage_profile18
    if type(dp)~='table' or not p.armor_type then return 1 end
    local target=dp.targets and dp.targets[1] or dp.default_target
    local ranged=target and target.armor_damage_modifier_ranged or dp.armor_damage_modifier_ranged
    local near=type(ranged)=='table' and armor_scalar(ranged.near,p.armor_type)
    local far=type(ranged)=='table' and armor_scalar(ranged.far,p.armor_type)
    local range=dp.ranges and dp.ranges.max
    local distance=finite(p.distance)
    local value
    if near and far and distance and type(range)=='table' and finite(range[2]) and range[2]>0 then
        local fraction=math.min(1,math.max(0,distance/range[2]))
        value=near+(far-near)*fraction
    else
        value=armor_scalar(target and target.armor_damage_modifier,p.armor_type)
            or armor_scalar(dp.armor_damage_modifier,p.armor_type) or near
    end
    -- This scalar orders which targets receive a complete native estimate.
    -- Rending, finesse, actual shell coverage and resources are evaluated there.
    return value and math.max(.06,math.min(2,value)) or 1
end
-- Shared comparator: no per-frame closure in the candidate-selection hot path.
local function better_value(p,value,other,other_value)
    return not other or value>other_value
        or (value==other_value and p.score<other.score)
end
local function evaluate(c,p,wp,sampled_hp)
        local hp=sampled_hp or finite(c.health(p.unit))
        if not hp then return nil,'unknown_health' end
        if hp<=0 then return nil,'no_live_health' end
        local damage=finite(c.damage(p))
        if damage==nil or damage<0 then return nil,'unknown_damage' end
        if damage==0 then return nil,'native_zero_damage' end
        local b=c.ballistics.estimate(wp,p,c.probability,true)
        -- Pellet damage already includes the bounded native shell footprint.
        -- Use its conditional mean damage, never multiply it by pellet coverage
        -- again or advertise the pellet fraction as a kill probability.
        local shell=wp.pellet and finite(p.shell_coverage)
        if shell and shell>0 and wp.mode and finite(wp.mode.shot_interval) then
            b={hit_chance=1,cadence=wp.mode.shot_interval,
                startup=wp.mode.first_shot_delay or 0,conditional_shell=true}
        end
        if not b then return nil end
        local request={hp=hp,damage=damage,hit_chance=b.hit_chance,cadence=b.cadence,startup=b.startup}
        local resource=wp.resources
        if resource then
            request.magazine=resource.magazine;request.magazine_capacity=resource.magazine_capacity
            request.reload_time=resource.reload_time;request.first_reload_time=resource.first_reload_time
            request.total_shots=resource.total_shots
        end
        if b.burst_size then request.burst_size=b.burst_size;request.burst_extra=b.burst_extra end
        local estimate=c.effectiveness.ranged_ttk(request)
        if not estimate then return nil end
        local speed=finite(c.aim_speed) or 25
        local slew=math.max(0,finite(p.error) or 0)*180/math.pi/math.max(1,speed)
        local switch=c.old and c.old.unit~=p.unit and .075 or 0
        -- Empty clips and active reload are paid by the existing native resource
        -- projection; a spent reserve cannot be hidden by a threat bonus.
        local cost=estimate.ttk+slew+switch
        local weight=1+math.max(0,math.min(100,finite(p.priority102) or 0))/25
        local deadline=false
        local rec=c.threats and c.threats[p.unit]
        local age=rec and finite(rec.last_seen_t) and c.now-rec.last_seen_t
        local tti=rec and finite(rec.tti)
        -- A proxy stagger score never certifies an interrupt. Only a fresh,
        -- exact incoming contact and a conservative single-hit kill estimate
        -- can get deadline precedence; defense still owns the actual response.
        if rec and rec.unit==p.unit and age and age>=0 and age<=.25 and tti
            and rec.committed==true and rec.intersects==true and rec.target_me==true
            and rec.timing_confidence=='exact' and rec.safety_veto_proven==true
            and not b.conditional_shell and p.point_group=='center' and damage>=hp*1.05 and b.hit_chance>=.80 then
            deadline=slew+(b.startup or 0)+switch+.12<tti-age
        end
        local expected_shots=finite(estimate.expected_shots)
        local shots_to_kill=finite(estimate.shots_to_kill)
        local overkill=shots_to_kill and math.max(0,shots_to_kill*damage-hp)
        local useful_fraction=overkill and hp/(hp+overkill) or 1
        -- Score useful damage and expected ammo conservatively. Retain the
        -- existing time-to-effect and registered native threat as major terms.
        local efficiency=.90+.10*useful_fraction
        if expected_shots and resource and not resource.no_ammo_cost then
            efficiency=efficiency/(1+.025*math.max(0,expected_shots-1))
        end
        return {point=p,utility=weight*(estimate.kill_probability or 1)*efficiency/math.max(.06,cost+.075),cost=cost,
            useful_damage=hp,overkill=overkill,expected_shots=expected_shots,
            kill_probability=estimate.kill_probability,
            first_hit=slew+(b.startup or 0)+switch,deadline=deadline,
            shots=estimate.shots_to_kill,probability=not b.conditional_shell and b.hit_chance or nil,
            conditional_shell=b.conditional_shell==true}
    end
function M.choose(c)
    local best,wp=c.best,c.weapon
    if not best or not wp then return best end
    -- A retained point may still be useful to tracking during reload, but its
    -- previous executable shot plan must not survive an exhausted ammunition pool.
    best.target_plan=nil
    local resource=wp.resources
    if resource and not resource.no_ammo_cost and resource.total_shots~=nil and resource.total_shots<=0 then
        return best
    end
    -- The existing staff controller owns the transaction. The camera owner
    -- only prefers its target if it passed this frame's ordinary admission.
    if c.commitment then
        for _,p in ipairs(c.candidates) do
            if p.unit==c.commitment and same_safety_tier(p,best) then
                p.target_plan={at=c.now,committed=true,previous_unit=c.old and c.old.unit,
                    switch_approved=true,reason='owned-staff-charge'}
                return p
            end
        end
    end
    local mode=wp.mode
    if not c.enabled or not wp.known or wp.attack_type=='melee'
        or not mode or (mode.family~='hitscan' and mode.family~='chain'
            and mode.family~='single-shell' and mode.family~='pellets')
        or not c.effectiveness or not c.ballistics then return best end
    local shortlist={best}
    local included={[best.unit]=true}
    local function add(p)
        if p and not included[p.unit] and same_tier(p,best) and #shortlist<M.LIMIT then
            included[p.unit]=true;shortlist[#shortlist+1]=p
        end
    end
    -- Always compare the live incumbent, then health/threat/geometry-ranked admitted challengers.
    -- No new discovery or LOS rays; maximum three native damage evaluations.
    for _,p in ipairs(c.candidates) do
        if c.old and p.unit==c.old.unit then add(p);break end
    end
    -- HOTFIX146 NEXT: identify the strongest two admitted challengers in ONE
    -- complete scan. Previously we re-read health/threat/geometry for the
    -- entire list once per free slot. The expensive native damage/TTK budget
    -- remains exactly three evaluations (best + old + strongest challengers).
    -- Do not truncate to the first three candidates or fabricate damage.
    local slots=M.LIMIT-#shortlist
    local first,second,first_value,second_value
    local sampled_health={}
    if slots>0 then
        for _,p in ipairs(c.candidates) do
            if not included[p.unit] and same_tier(p,best) then
                local hp=finite(c.health(p.unit))
                sampled_health[p.unit]=hp
                local weight=1+math.max(0,math.min(100,finite(p.priority102) or 0))/25
                local slew=math.max(0,finite(p.error) or 0)*180/math.pi/math.max(1,finite(c.aim_speed) or 25)
                local value=hp and hp>0 and suitability(wp,p)*weight/(hp*(1+slew)) or nil
                if value then
                -- Distinct units only, even when discovery yields two points
                -- on the same enemy. Preserve score tie-breaking and order.
                if first and first.unit==p.unit then
                    if better_value(p,value,first,first_value) then
                        first,first_value=p,value
                    end
                elseif second and second.unit==p.unit then
                    if better_value(p,value,second,second_value) then
                        second,second_value=p,value
                        if better_value(second,second_value,first,first_value) then
                            first,second=second,first
                            first_value,second_value=second_value,first_value
                        end
                    end
                elseif better_value(p,value,first,first_value) then
                    if slots>1 then second,second_value=first,first_value end
                    first,first_value=p,value
                elseif slots>1 and better_value(p,value,second,second_value) then
                    second,second_value=p,value
                end
                end
            end
        end
        add(first)
        if slots>1 then add(second) end
    end
    if #shortlist<2 then return best end
    local baseline,reason=evaluate(c,best,wp)
    -- A confirmed ineffective baseline may yield to a measurable admitted
    -- challenger in the same urgency tier. UNKNOWN is not such a witness.
    if not baseline and reason~='native_zero_damage' and reason~='no_live_health' then return best end
    local winner,incumbent=baseline,nil
    local incumbent_unusable=false
    local count=1
    if c.old and best.unit==c.old.unit then
        incumbent=baseline
        incumbent_unusable=not baseline and (reason=='native_zero_damage' or reason=='no_live_health')
    end
    for i=2,#shortlist do
        local p=shortlist[i]
        local record,rejection=evaluate(c,p,wp,sampled_health[p.unit]);count=count+1
        if c.old and p.unit==c.old.unit then
            incumbent=record
            incumbent_unusable=rejection=='native_zero_damage' or rejection=='no_live_health'
        end
        if record then
            if not winner or (record.deadline and not winner.deadline)
                or (record.deadline==winner.deadline and record.utility>winner.utility) then winner=record end
        end
    end
    if not winner then return best end
    if incumbent and not (winner.deadline and not incumbent.deadline)
        and (incumbent.deadline or winner.utility<=incumbent.utility*1.15) then winner=incumbent end
    if winner.utility<=0 then return best end
    winner.point.target_plan={at=c.now,previous_unit=c.old and c.old.unit,
        previous_evaluated=incumbent~=nil or incumbent_unusable,switch_approved=incumbent~=nil or incumbent_unusable,
        previous_utility=incumbent and incumbent.utility,utility=winner.utility,
        projected_time=winner.cost,first_hit=winner.first_hit,shots=winner.shots,
        expected_shots=winner.expected_shots,conditional_useful_damage=winner.useful_damage,
        conditional_overkill=winner.overkill,kill_probability=winner.kill_probability,
        probability=winner.probability,conditional_shell=winner.conditional_shell,
        deadline=winner.deadline,evaluated=count,
        reason=not baseline and 'verified-ineffective-baseline' or winner.deadline and 'estimated-lethal-before-contact' or 'bounded-target-value-per-time'}
    return winner.point
end
return M
