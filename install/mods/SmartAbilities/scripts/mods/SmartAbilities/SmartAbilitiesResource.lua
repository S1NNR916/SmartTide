-- HOTFIX142: resource-aware tactical economics, pure Lua 5.1.
-- Never changes native readiness/charges; finite G still requires its own policy.
local M = {}
local function finite(x)
    return type(x)=="number" and x==x and x~=math.huge and x~=-math.huge
end
local function num(x,default) return finite(x) and x or default end
local function regenerates(ability)
    return ability and finite(ability.regen_per_second) and ability.regen_per_second>0
end
local function full_regenerating(ability)
    if not regenerates(ability) then return false end
    if finite(ability.max_resource) then
        return ability.max_resource>0 and finite(ability.resource)
            and ability.resource>=ability.max_resource-.000001
    end
    return finite(ability.charges) and finite(ability.max_charges)
        and ability.max_charges>0 and ability.charges>=ability.max_charges
end
local function seconds_per_use(ability)
    if regenerates(ability) and finite(ability.resource_cost) and ability.resource_cost>0 then
        return ability.resource_cost/ability.regen_per_second
    end
    return num(ability.cooldown,40)
end
function M.capped_combat_window(ability,snapshot,id)
    return full_regenerating(ability)
        and num(snapshot.ready_in_combat and snapshot.ready_in_combat[id],0)
            >=math.min(6,math.max(2,seconds_per_use(ability)*.08))
end
function M.renewable_throw_payment(id,native,slot,pool,stats,charge_cost)
    if id~="psyker_throwing_knives" and id~="ogryn_grenade_friend_rock" then return nil end
    if not native or native.usage_cost_type~="charges" or slot~=pool or not stats
        or not finite(charge_cost) or charge_cost<=0 then return false end
    -- Both native releases pay one charge through ActionSpawnProjectile.
    -- Native consumption applies a separate pair of modifiers on the pool.
    local flat=stats[pool.."_resource_flat_consumed"] or 0
    local factor=stats[pool.."_resource_consumed_modifier"] or 1
    if not finite(flat) or not finite(factor) then return false end
    return math.max(0,(charge_cost+flat)*factor)
end
local function seconds_to_charge_after_use(ability)
    if not regenerates(ability) or not finite(ability.resource_cost) or ability.resource_cost<=0
        or not finite(ability.resource) or ability.resource<ability.resource_cost
        or not finite(ability.max_resource) or ability.max_resource<ability.resource_cost then return nil end
    local payment=ability.resource_payment
    if payment==nil then payment=ability.resource_cost end
    if not finite(payment) or payment<0 then return nil end
    local after_use=math.max(0,math.min(ability.max_resource,ability.resource-payment))
    local missing=math.max(0,ability.resource_cost-after_use)
    return missing/ability.regen_per_second
end
function M.replenishes_after_use(ability, seconds)
    local remaining=seconds_to_charge_after_use(ability)
    return remaining~=nil and remaining<=seconds
end
function M.scrier_start_peril(ability, peril)
    if not finite(peril) or peril<0 or peril>=1 then return nil end
    local vent=ability and num(ability.stance_vent,0) or 0
    return math.max(0,peril-vent)
end
function M.observe(state, snapshot, now, engaged)
    state=state or {}
    if not finite(now) or type(snapshot)~="table" then return state end
    snapshot.ready_in_combat=snapshot.ready_in_combat or {}
    local abilities=snapshot.abilities or {}
    -- NEXT24: readiness credit belongs to this live player/loadout/resource
    -- pool and monotonic observation interval, never to the ID alone.
    -- These fields are advisory context already supplied by the coordinator;
    -- no native resource, clock or input ownership is changed here.
    for id in pairs(state) do
        if abilities[id]==nil then
            state[id]=nil
            snapshot.ready_in_combat[id]=nil
        end
    end
    for id, a in pairs(abilities) do
        local r=state[id]
        if r and (r.unit~=snapshot.unit or r.signature~=snapshot.signature
            or r.pool~=(a and a.pool) or not finite(r.last_t)
            or now<r.last_t) then r=nil end
        r=r or {combat_ready_s=0,last_t=now,ready_combat_total=0,
            unit=snapshot.unit,signature=snapshot.signature,pool=a and a.pool}
        state[id]=r
        local elapsed=math.max(0,math.min(.55,now-num(r.last_t,now)))
        r.last_t=now
        local ready=a and a.ready==true and a.active==false
        local admitted=not (snapshot.native_start_allowed and snapshot.native_start_allowed[id]==false)
            and (not snapshot.weapon_busy or snapshot.ability_parallel and snapshot.ability_parallel[id]==true)
        local in_combat=engaged and admitted
        local renewing=regenerates(a)
        local spent=r.charges and finite(a.charges) and a.charges<r.charges
            or r.resource and finite(a.resource) and a.resource<r.resource-.000001
        if not ready or spent then
            r.combat_ready_s=0
        elseif r.ready and r.engaged and in_combat then
            -- Carry unused opportunities between encounters. Charge only the
            -- interval bracketed by ready, admitted combat samples.
            r.ready_combat_total=r.ready_combat_total+elapsed
            if r.renewing and renewing then r.combat_ready_s=math.min(60,r.combat_ready_s+elapsed) end
        end
        r.ready=ready
        r.engaged=in_combat
        r.renewing=renewing
        r.charges=a and finite(a.charges) and a.charges or nil
        r.resource=a and finite(a.resource) and a.resource or nil
        snapshot.ready_in_combat[id]=r.combat_ready_s
    end
    return state
end
-- HOTFIX145 common USE/SAVE economics. Target-bound F still require the
-- production selector (reach/cone/corridor/boss reserve) and never receive a
-- targetless fallback. G remains governed by finite-ammo/peril policy.
function M.assess(def, ability, s, near, mid, id)
    if type(def)~="table" or def.slot~="combat_ability" or type(ability)~="table" or type(s)~="table" then
        return {decision="SAVE",reason="non-regenerating-policy"}
    end
    near=near or {};mid=mid or {}
    local age=num(s.ready_in_combat and s.ready_in_combat[id],0)
    local high=num(near.high,0);local total=num(near.unstaggered,num(near.total,0))
    local distant=num(mid.unstaggered,num(mid.total,0));local mh=num(mid.high,0)
    local allies=num(s.allies_near,0);local kind=def.kind
    local target_bound=kind=="claw" or kind=="charge" or kind=="target_dash" or kind=="ogryn_charge"
    local value=0;local eligible=false
    if kind=="claw" then
        value=high*8+total*2;eligible=high>=1 or total>=3
    elseif kind=="charge" or kind=="target_dash" or kind=="ogryn_charge" then
        value=mh*7+distant*1.8;eligible=mh>=1 or distant>=4
    elseif kind=="shout" or kind=="team_shout" or kind=="taunt" then
        value=high*6+total*2+(s.ally_danger and 10 or 0)
        eligible=total>=3 or high>=1 and total>=2 or s.ally_danger and total>=1
    elseif kind=="stance" or kind=="rage" then
        value=high*8+total*1.8;eligible=high>=1 or total>=4
    elseif kind=="ranged_stance" then
        value=mh*8+distant*1.7;eligible=s.weapon_slot=="slot_secondary" and (mh>=1 or distant>=2)
    elseif kind=="peril_shout" then
        value=num(s.peril,0)*16+high*5+total*1.5
        eligible=num(s.peril,0)>=.30 and (high>=1 or total>=3)
    elseif kind=="peril_stance" then
        local start=M.scrier_start_peril(ability,s.peril)
        value=mh*8+distant*1.6
        eligible=start and start<=.58 and num(s.toughness,1)>=.25 and (mh>=1 or distant>=4)
    elseif kind=="stealth" then
        -- Offensive setup against an elite is useful with adequate setup time;
        -- near catastrophe the existing rescue branches remain responsible.
        value=high*10+total*1.5+(s.ally_danger and 9 or 0)
        eligible=high>=1 and total>=2 and num(s.tti,999)>1.2
    elseif kind=="item_shield" then
        value=num(mid.shooters,0)*5+high*4+total+(s.ally_danger and 9 or 0)
        eligible=num(mid.shooters,0)>=3 and distant>=3
            or allies>=1 and (high>=2 or total>=5)
    elseif kind=="item_relic" then
        value=high*7+total*1.5+math.min(allies,3)*3
        eligible=allies>=1 and high>=2 and total>=3
            and not (s.until_death and s.until_death.status=="active" and not s.ally_danger)
    elseif kind=="item_stimm" then
        value=high*7+total*1.5+math.min(allies,3)*4
        eligible=allies>=1 and (high>=1 or total>=4)
    elseif kind=="drone" then
        value=high*7+total*1.5+math.min(allies,3)*4
        eligible=(allies>=1 and (high>=1 or total>=4)) or high>=2 and total>=3
    end
    local cooldown=seconds_per_use(ability)
    local renewable=regenerates(ability)
    local wait_cost=renewable and math.min(14,age*20/math.max(10,cooldown)) or 0
    local cap_cost=full_regenerating(ability) and 5 or 0
    local threshold=16
    local safe=num(s.tti,999)>num(def.budget,1)+.25
    local use=renewable and ability.ready==true and ability.active==false and safe and eligible
        and age>=math.min(6,math.max(2,cooldown*.08)) and value+wait_cost+cap_cost>=threshold
    return {decision=use and "USE_NOW" or "SAVE",reason=not safe and "defense-budget"
        or not eligible and "no-kind-value" or use and "valuable-regenerating-window" or "reserve-value",
        value=value,wait_cost=wait_cost,cap_cost=cap_cost,threshold=threshold,
        cooldown=cooldown,charges=ability.charges,max_charges=ability.max_charges,
        target_bound=target_bound,age=age}
end
function M.proactive(def, ability, s, near, mid, id)
    -- Historical API is an opportunity predicate; candidate() owns readiness.
    -- Keep assess() strict for consumers needing a complete USE/SAVE decision.
    local opportunity={}
    for k,v in pairs(ability or {}) do opportunity[k]=v end
    opportunity.ready=true;opportunity.active=false
    local a=M.assess(def,opportunity,s,near,mid,id)
    if a.decision~="USE_NOW" or a.target_bound then return nil end
    return "ready-time-opportunity142",60+a.value+a.wait_cost+a.cap_cost
end
-- NEXT31: a confirmed native resource increase can prioritize an ALREADY
-- legal candidate. This is a bounded scheduling preference, never another
-- damage multiplier, promised future charge or proof of a kill.
function M.mortis_priority31(plan,s)
    if type(plan)~='table' or type(plan.def)~='table' or type(s)~='table' then return 0 end
    local view=s.mortis31
    if type(view)~='table' or view.active~=true or view.unit~=s.unit or s.unit==nil
        or view.value_contract~='NATIVE_OWNERS_APPLY_MODIFIERS_ONCE'
        or not finite(s.now) or not finite(view.observed_at)
        or s.now<view.observed_at or s.now-view.observed_at>.5 then return 0 end
    local loop=type(view.charge_loops)=='table' and view.charge_loops[plan.def.slot]
    local ability=s.abilities and s.abilities[plan.id]
    if type(loop)~='table' or loop.active~=true or loop.ability_id~=plan.id
        or loop.confirmation~='NATIVE_CHARGE_READBACK'
        or type(loop.source_buff)~='string' or loop.source_buff==''
        or not finite(loop.charges) or not finite(loop.previous_charges)
        or not finite(loop.delta) or loop.delta<=0 or loop.previous_charges<0
        or math.abs(loop.charges-loop.previous_charges-loop.delta)>.000001
        or type(ability)~='table' or ability.ready~=true or ability.active~=false
        or not finite(ability.charges) or ability.charges<=0
        or ability.charges~=loop.charges then return 0 end
    if ability.max_charges~=nil and (not finite(ability.max_charges) or ability.max_charges<ability.charges) then return 0 end
    return 8
end
function M.priority_bonus(plan,s)
    if type(plan)~="table" or type(plan.def)~="table" then return 0 end
    local def=plan.def
    local a=s and s.abilities and s.abilities[plan.id]
    local max_charges=a and num(a.max_charges,nil)
    local charges=a and num(a.charges,nil)
    local age=num(s and s.ready_in_combat and s.ready_in_combat[plan.id],0)
    if def.slot=="combat_ability" then
        local waiting=regenerates(a) and math.min(22,age*.4) or 0
        if full_regenerating(a) then
            waiting=waiting+(max_charges and max_charges>1 and 18 or 8)
        end
        return waiting+M.mortis_priority31(plan,s)
    end
    if def.slot=="grenade_ability" and charges and max_charges and max_charges>=1 then
        -- In a genuinely good G opportunity, choose finite resources carefully.
        -- Existing native safety, trajectory and last-charge reservation still apply.
        if charges==1 and not full_regenerating(a) then return -12+M.mortis_priority31(plan,s) end
        if charges>=max_charges then return 6+M.mortis_priority31(plan,s) end
    end
    return M.mortis_priority31(plan,s)
end
function M.cap_pressure(a,age)
    return full_regenerating(a) and num(age,0)>=5
end
return M
