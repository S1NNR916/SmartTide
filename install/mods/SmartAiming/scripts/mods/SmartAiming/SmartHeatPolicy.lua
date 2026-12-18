-- HOTFIX114: pure H40 staff-weave/plasma heat-and-shot decision policy.
-- The numbers are conservative admission estimates, NOT overrides of native limits.
local M = {}
local PLASMA = {
    plasmagun_p1_m1=true,
    plasmagun_p1_m2=true,
}
local function finite(v)
    return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge
end
local function clamp(v,a,b)
    return math.max(a,math.min(b,v))
end
local function upper(v,unknown)
    if finite(v) then return math.max(0,v) end
    if type(v)=='table' then
        local a=tonumber(v.lerp_basic)
        local b=tonumber(v.lerp_perfect)
        if finite(a) and finite(b) then return math.max(0,a,b) end
        if finite(a) then return math.max(0,a) end
        if finite(b) then return math.max(0,b) end
    end
    return unknown
end
function M.supported(name)
    return PLASMA[name]==true
end
function M.cost(kind, c)
    c=c or {}
    for _,key in ipairs({'fraction','already_charged','hold_after_full'}) do
        if c[key]~=nil then
            local v=tonumber(c[key])
            if not finite(v) or v<0 or (key~='hold_after_full' and v>1) then return nil end
        end
    end
    local stats=type(c.stats)=='table' and c.stats or {}
    local charge=type(c.charge)=='table' and c.charge or {}
    local fire=type(c.fire)=='table' and c.fire or {}
    local multiplier=upper(stats.overheat_amount,1)*upper(stats.overheat_over_time_amount,1)
    local immediate=upper(stats.overheat_amount,1)*upper(stats.overheat_immediate_amount,1)
    -- NEXT28 PLASMA-28-001: native Overheat integrates elapsed charge
    -- time. Full-charge heat is a per-second rate, not an extra partial-shot
    -- cost. Use this path only with live scalar weapon tweak templates.
    if finite(charge.overheat_percent) and finite(charge.full_charge_overheat_percent)
        and finite(charge.charge_duration) and charge.charge_duration>0
        and finite(fire.overheat_percent) then
        local up=tonumber(stats.charge_up_time) or 1
        local minimum=tonumber(charge.min_charge) or 0
        local goal=tonumber(c.fraction) or (kind=='primary'
            and tonumber(charge.fully_charged_charge_level) or nil) or 1
        if finite(up) and up>0 and finite(minimum) and minimum>=0 and minimum<1
            and finite(goal) and goal>=minimum and goal<=1 then
            local paid=clamp(tonumber(c.already_charged) or 0,minimum,goal)
            local total=charge.overheat_percent*(goal-minimum)/(1-minimum)*up*multiplier
            local remaining=charge.overheat_percent*(goal-paid)/(1-minimum)*up*multiplier
            local dwell=tonumber(c.hold_after_full) or 0
            if not finite(dwell) or dwell<0 then return nil end
            if goal>=1 then remaining=remaining+charge.full_charge_overheat_percent*dwell*multiplier end
            local critical_bound=kind=='secondary' and math.max(1,upper(stats.overheat_immediate_amount_critical_strike,1)) or 1
            local shot=fire.overheat_percent*(fire.use_charge==true and goal or 1)*immediate*critical_bound
            return clamp(remaining+shot,0,1.25),total,shot,'native-time-integration'
        end
    end
    -- Plasma's direct shot fires around its native 'fully_charged_charge_level' (0.525).
    -- The braced shot can deliberately charge close to full; never pretend a
    -- partial braced shot has the full-charge damage benefit.
    local fraction=kind=='secondary' and clamp(tonumber(c.fraction) or .85,.05,1)
        or clamp(tonumber(c.fraction) or .525,.05,1)
    local charge_default=kind=='secondary' and .15 or .09
    local full_default=kind=='secondary' and .02 or .025
    local fire_default=kind=='secondary' and .40 or .30
    local charge_cost=(upper(charge.overheat_percent,charge_default)*fraction
        +upper(charge.full_charge_overheat_percent,full_default)*fraction)*multiplier
    local shot_cost=upper(fire.overheat_percent,fire_default)*fraction*immediate
    -- The caller may give already elapsed charge fraction, which has already
    -- been paid on the live overheat meter; charge only the remaining interval.
    local paid=clamp(tonumber(c.already_charged) or 0,0,fraction)
    local remaining=charge_cost*(fraction-paid)/math.max(fraction,.001)
    return clamp(remaining+shot_cost,0,1.25),charge_cost,shot_cost
end
-- Native Overheat.increase_over_time uses rate/duration below full charge
-- and a per-second full-charge rate at 1. Bound the next short interval
-- without charging past elapsed heat again. No mutation of native resources.
function M.charge_wait_cost04(charge,stats,seconds)
    if type(charge)~='table' or type(stats)~='table' or not finite(seconds) or seconds<0
        or not finite(charge.charge_duration) or charge.charge_duration<=0
        or not finite(charge.overheat_percent) or charge.overheat_percent<0
        or not finite(charge.full_charge_overheat_percent) or charge.full_charge_overheat_percent<0
        or not finite(stats.overheat_amount) or stats.overheat_amount<0
        or not finite(stats.overheat_over_time_amount) or stats.overheat_over_time_amount<0 then return end
    return math.max(charge.overheat_percent/charge.charge_duration,charge.full_charge_overheat_percent)
        *stats.overheat_amount*stats.overheat_over_time_amount*seconds
end
-- HOTFIX115: two native plasma marks, different AoE and penetration value.
-- The player deliberately holds the source-confirmed native secondary mode.
-- Damage may be unavailable at charge=0; that is not a zero-damage veto.
-- Geometry, actual charged ammo, heat and native readiness remain mandatory.
function M.manual_secondary(c)
    local state=tostring(c.state or '')
    return M.supported(c.weapon) and c.allow_secondary==true and c.live==true
        and c.visible==true and c.aligned==true and state~='exploding'
        and state~='lockout' and state~='soft_lockout'
end
-- Bounded first-contact TTK forecast; only the current native graph may
-- link two actions. Every actual input still passes the existing live gate.
function M.plan_native28(wt,c,e)
    if not M.supported(wt and wt.name) or type(c)~='table' or type(e)~='table'
        or e.source~='native-plasma-forecast' or not finite(e.hp) or e.hp<=0
        or c.live~=true or c.aligned~=true or c.visible~=true or (c.cluster or 1)>1
        or not finite(c.heat) or c.heat<0 or not finite(c.ammo) or c.ammo<0 then return nil end
    local options={}
    for i=1,math.min(5,#(e.options or {})) do -- DEV38: quick + legal floor + 3 brace fractions
        local a=e.options[i]
        if a and finite(a.damage) and a.damage>0 and finite(a.cost) and a.cost>=0
            and finite(a.lead) and a.lead>=0 and finite(a.recovery) and a.recovery>=0 and finite(a.cast_start) and a.cast_start>=0
            and finite(a.ammo) and a.ammo>=0 and c.ammo>=a.ammo
            and c.heat+a.cost+.065<.95 and wt.actions[a.action_name]
            and wt.actions[a.entry_action] and (a.mode~='secondary' or c.allow_secondary==true) then
            options[#options+1]=a
        end
    end
    local best
    local function consider(a,b,ttk)
        if (c.urgent or c.disabler) and a.mode=='secondary' then return end
        local cost=a.cost+(b and b.cost or 0);local ammo=a.ammo+(b and b.ammo or 0)
        if c.heat+cost+.065>=.95 or ammo>c.ammo then return end
        if not best or ttk<best.ttk-.015 or (math.abs(ttk-best.ttk)<=.015
            and (ammo<best.ammo or (ammo==best.ammo and cost<best.cost))) then
            best={mode=a.mode,fraction=a.fraction,ttk=ttk,cost=a.cost,total_cost=cost,ammo=ammo,
                sequence=a.action_name..(b and (' -> '..b.action_name) or ''),
                source='native-plasma-two-action-forecast',scope='single-target-frozen-state',
                native_admission='REQUIRED_AT_COMMIT',effect='UNOBSERVED'}
        end
    end
    for _,a in ipairs(options) do
        if a.damage>=e.hp then consider(a,nil,a.lead) end
        for _,b in ipairs(options) do
            local link=wt.actions[a.action_name].allowed_chain_actions
            link=link and link[b.input]
            if a.damage<e.hp and a.damage+b.damage>=e.hp and type(link)=='table'
                and link.action_name==b.entry_action and not link.running_action_state_requirement then
                local wait=math.max(tonumber(link.chain_time) or 0,a.recovery)
                consider(a,b,math.max(a.lead,a.cast_start+wait+b.lead))
            end
        end
    end
    return best
end
function M.choose(c)
    c=c or {}
    if not M.supported(c.weapon) then return 'idle','unsupported_plasma' end
    local heat=tonumber(c.heat)
    if not finite(heat) or heat<0 or heat>1.2 then return 'idle','heat_unknown' end
    local state=tostring(c.state or '')
    if state=='exploding' or state=='lockout' or state=='soft_lockout' then
        return 'idle','overheat_lockout'
    end
    local ammo=tonumber(c.ammo)
    if not finite(ammo) or ammo<=0 then return 'idle','ammo_unavailable' end
    local build=c.build or {}
    local heat_scaling=build.plasma_heat_power or build.plasma_heat_crit
    -- Keep more heat if an equipped, verified blessing benefits from it;
    -- still reserve real native heat headroom and respect survivability.
    local vent_cap=heat_scaling and 0.63 or 0.49
    local primary=tonumber(c.primary_cost)
    -- Goal MUST leave enough room for at least one native quick shot.
    local vent_goal=finite(primary) and primary>0 and
        clamp(math.min(vent_cap,.92-primary-.08),.30,vent_cap) or .42
    if c.visible~=true or c.aligned~=true or c.live~=true then
        if heat>=(heat_scaling and .90 or .83) then
            return 'vent','safe_gap_cooling',vent_goal
        end
        return 'idle','no_verified_target'
    end
    local secondary=tonumber(c.secondary_cost)
    if not finite(primary) or primary<=0 then return 'idle','cost_unknown' end
    local plan=c.native_plan28
    if plan and plan.source=='native-plasma-two-action-forecast' then
        if plan.mode=='primary' and heat+primary+.065<.95 then
            return 'primary','native_ttk_forecast'
        elseif plan.mode=='secondary' and c.allow_secondary==true
            and finite(plan.ammo) and plan.ammo>=0 and ammo>=plan.ammo
            and finite(plan.cost) and plan.cost>=0 and heat+plan.cost+.065<.95 then
            return 'secondary','native_ttk_forecast'
        end
    end
    local urgent=c.disabler==true or c.urgent==true
    local group=math.max(1,tonumber(c.cluster) or 1)
    local m2=c.weapon=='plasmagun_p1_m2'
    local primary_safe=heat+primary+.055<.96
    local charged_group=m2 and group>=3 and c.moving~=true
        and c.group_native_evidence==true
    -- Never exchange a verified one-shot priority target for a speculative
    -- multi-kill based solely on geometric coverage.
    local shots=tonumber(c.breakpoint_shots)
    local urgent_kill=finite(shots) and shots>0
        and shots<=1 and (c.disabler or c.urgent)

    local high_target=c.boss==true or c.crusher==true or
        (c.elite==true and c.high_health==true and c.moving~=true)
    local charged_value=(charged_group or high_target) and not urgent and not urgent_kill
    if c.expected_quick_kills~=nil and c.expected_charged_kills~=nil
        and c.native_charge_seconds~=nil then
        local q=tonumber(c.expected_quick_kills)
        local h=tonumber(c.expected_charged_kills)
        local seconds=tonumber(c.native_charge_seconds)
        if finite(q) and finite(h) and finite(seconds) and seconds>0 then
            -- Source-verified upper bounds only. Times are not nominal FPS
            -- gains or observations from live server combat.
            local quick_rate=q/math.max(.2,tonumber(c.native_quick_seconds) or .35)
            local charge_rate=h/math.max(.2,seconds)
            if charge_rate<quick_rate*1.12 then charged_value=false end
        end
    end
    if (build.plasma_chain_power or build.plasma_chain_cool)
        and group<3 and not c.crusher and not c.boss then
        charged_value=false -- preserve Blaze Away short-shot chain
    end
    local high_heat_limit=(build.plasma_low_heat_charge and .50) or
        (m2 and .62 or .56)
    -- A selected native resource quote, not the maximum nominal charge cost.
    if c.allow_secondary==true and charged_value and c.secondary_resource_ok04==true
        and finite(secondary) and secondary>0
        and heat+secondary+.070<.92 and heat<high_heat_limit then
        return 'secondary',charged_group and 'm2_explosion_pack' or 'charged_heavy_window'
    end
    if primary_safe then
        return 'primary',urgent and 'urgent_quick_shot' or 'sustained_quick_chain'
    end
    if heat>=.55 then return 'vent','native_heat_headroom_needed',vent_goal end
    return 'idle','native_headroom_unavailable'
end
-- HOTFIX115: Only quell in a genuine future-shot budget deficit.
-- Do not turn [LMB,LMB] into forced low-Peril downtime on every staff.
function M.weave_goal(c)
    c=c or {}
    local peril=tonumber(c.peril)
    local count=tonumber(c.ack_since_weave) or 0
    local cost=tonumber(c.primary_cost)
    if not finite(peril) or not finite(cost) or cost<=0 then return nil,'unknown_budget' end
    if c.urgent==true or c.committed==true or c.secondary_value==true then
        return nil,'valuable_attack_or_emergency'
    end
    if count<2 or peril<.73 then return nil,'not_enough_pressure' end
    local keep_high=c.peril_crit==true or c.shriek_vent==true or c.peril_damage==true
    local needed=keep_high and 1 or 2
    if peril+needed*cost+.075<.94 then return nil,'shots_still_affordable' end
    local target=clamp(.94-needed*cost-.075,
        keep_high and .60 or .56,keep_high and .84 or .76)
    if peril-target<.04 then return nil,'no_useful_quell_gain' end
    return target,'future_native_shot_headroom'
end
function M.vent_eligible(c)
    c=c or {}
    local heat=tonumber(c.heat)
    local hp=tonumber(c.health_pct)
    local toughness=tonumber(c.toughness_pct)
    if not finite(heat) or heat<0 or heat>1.2 then return false,'heat_unknown' end
    if c.automatic~=true or c.venting_enabled~=true then return false,'off' end
    if c.player_action==true or c.charging==true or c.shooting==true then
        return false,'attack_or_manual_priority'
    end
    if c.action_supported~=true then return false,'native_vent_unavailable' end
    if heat<=.30 then return true,'no_self_damage_band' end
    -- Unknown toughness fails closed. Native plasma vent is a commitment of
    -- at least one second: no 0-frame tap / immediate reversal.
    if not finite(hp) or not finite(toughness) then return false,'survivability_unknown' end
    if hp<.60 then return false,'low_health' end
    if toughness<.43 then return false,'low_toughness' end
    if c.urgent==true and heat<.92 then return false,'urgent_target_first' end
    return true,'survivability_ok'
end
return M
