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
-- These buffs start a timer only after a charge is missing. A timer is
-- evidence of opportunity cost, never credit towards native affordability.
local periodic={
    veteran_frag_grenade="frag_time",veteran_krak_grenade="krak_time",veteran_smoke_grenade="smoke_time",
    adamant_grenade="grenade_blitz_replenish_time",adamant_grenade_improved="grenade_blitz_replenish_time",
    adamant_shock_mine="mine_blitz_replenish_time",
}
function M.periodic_source(id,settings)
    local key=periodic[id]
    if not key or not settings then return end
    local veteran=id:sub(1,8)=="veteran_"
    local group
    if veteran then group=settings.veteran_2 and settings.veteran_2.offensive_1_3
    else group=settings.adamant and settings.adamant.disable_companion end
    local period=group and group[key]
    if finite(period) and period>0 then
        return veteran and "veteran_grenade_replenishment" or "adamant_grenade_replenishment",period
    end
end
local function renewable(a)
    return regenerates(a) or a and a.native_pool_enabled103==true and a.pool=="grenade_ability"
        and finite(a.periodic_seconds) and a.periodic_seconds>0
end
local function full_regenerating(ability)
    if not renewable(ability) then return false end
    if regenerates(ability) and finite(ability.max_resource) then
        return ability.max_resource>0 and finite(ability.resource)
            and ability.resource>=ability.max_resource-.000001
    end
    return finite(ability.charges) and finite(ability.max_charges)
        and ability.max_charges>0 and ability.charges>=ability.max_charges
end
-- 1.14.1 passive cost is discrete, separate from continuous native regen.
-- This is a read-only conditional estimate; never reserve or debit live Faith.
function M.passive_corruption51(unit,ability,settings)
    local unknown={state='UNKNOWN'}
    local ok,result=pcall(function()
        local buff=unit and ScriptUnit.has_extension(unit,'buff_system')
        local data=unit and ScriptUnit.has_extension(unit,'unit_data_system')
        if not buff or not data or data.is_resimulating or not ability
            or ScriptUnit.has_extension(unit,'ability_system')~=ability
            or type(buff.has_buff_using_buff_template)~='function' then return unknown end
        local active=buff:has_buff_using_buff_template('dauntless_passive_corruption_heal_on_interval')
        if active==false then return {state='INACTIVE',conditional_drain=0} end
        if active~=true then return unknown end
        local config=settings and settings.dauntless and settings.dauntless.dauntless_passive_corruption_heal_on_interval
        local health=ScriptUnit.has_extension(unit,'health_system')
        local heal_type=require('scripts/settings/damage/damage_settings').heal_types.buff_corruption_healing
        if not config or not health or not heal_type or type(health.can_heal_some_amount)~='function'
            or type(health.max_wounds)~='function' or not finite(config.corruption_heal_per_wound)
            or config.corruption_heal_per_wound<=0 or not finite(config.interval) or config.interval<=0
            or not finite(config.ability_resource_cost_per_heal) or config.ability_resource_cost_per_heal<0 then return unknown end
        local wounds=health:max_wounds()
        if not finite(wounds) or wounds<=0 then return unknown end
        local amount=config.corruption_heal_per_wound*wounds
        if not finite(amount) then return unknown end
        local eligible=health:can_heal_some_amount(amount,heal_type,true)
        if eligible==false then return {state='CURRENT_WOUND_INELIGIBLE',conditional_drain=0,eligible=false} end
        if eligible~=true or type(ability.has_enough_ability_resource)~='function' then return unknown end
        local affordable,cost=ability:has_enough_ability_resource('combat_ability',config.ability_resource_cost_per_heal)
        if type(affordable)~='boolean' or not finite(cost) or cost<0 then return unknown end
        -- can_heal_some_amount checks damage/wounds, not all blocking buffs.
        -- The native callback may pay even when actual healing returns zero.
        return {state=affordable and 'ELIGIBLE_FUNDED' or 'ELIGIBLE_WAITING_FUNDS',
            eligible=true,affordable=affordable,target_cost=cost,amount=amount,
            conditional_drain=cost/config.interval,interval=config.interval,
            healing_blocked=buff:has_keyword('prevent_all_healing') or buff:has_keyword('prevent_healing_corruption')}
    end)
    return ok and result or unknown
end
local function forecast_regen51(ability)
    if not regenerates(ability) then return nil end
    local passive=ability.passive_corruption51
    if passive then
        if not finite(passive.conditional_drain) then return nil end
        local forecast=ability.regen_per_second-passive.conditional_drain
        -- Average conditional cost, not a promise of the next native tick.
        return forecast>0 and forecast or nil
    end
    return ability.regen_per_second
end
local function seconds_per_use(ability)
    local forecast=forecast_regen51(ability)
    if forecast and finite(ability.resource_cost) and ability.resource_cost>0 then
        return ability.resource_cost/forecast
    end
    if regenerates(ability) and ability.passive_corruption51 then return nil end
    return ability and finite(ability.cooldown) and ability.cooldown>0 and ability.cooldown or nil
end
-- Read-only healing variant opportunity from the exact native Prayer tracker.
-- The newest ring entry suffices to establish some recent damage; neither the
-- heal amount nor a revival is predicted as an outcome. No independent scan.
function M.prayer_healing_opportunity38(owner,recipient,params,tracker,t)
    if not owner or not recipient or not params or not finite(t) then return nil end
    local function ext(u,id) return ScriptUnit.has_extension(u,id) end
    local rb=ext(recipient,"buff_system")
    local data=ext(recipient,"unit_data_system")
    if not rb or rb._is_server~=true or not data or data.is_resimulating
        or type(rb.has_buff_using_buff_template)~="function" or type(rb.buffs)~="function"
        or type(rb.has_keyword)~="function" or type(data.read_component)~="function" then return nil end
    -- A capped foreign-owner healing buff refreshes its original context;
    -- our tracker is not a valid opportunity witness for that foreign cast.
    if rb:has_buff_using_buff_template("dauntless_ability_prayer_healing")==true then
        local buffs=rb:buffs()
        if type(buffs)~="table" then return nil end
        for i=1,#buffs do
            local buff=buffs[i]
            if buff:template_name()=="dauntless_ability_prayer_healing" and buff:owner_unit()~=owner then return nil end
        end
    end
    local cs=data:read_component("character_state")
    local status=require("scripts/utilities/attack/player_unit_status")
    if cs and status.is_knocked_down(cs) then
        local age=finite(cs.entered_t) and t-cs.entered_t
        if finite(age) and age>=0 and finite(params.revive_window) and age<=params.revive_window
            and ext(recipient,"fx_system") and ext(owner,"fx_system") then return "REVIVE_WINDOW" end
        return nil
    end
    local health=ext(recipient,"health_system")
    if not health or not cs or type(health.damage_taken)~="function" or type(health.permanent_damage_taken)~="function"
        or rb:has_keyword("prevent_all_healing")~=false
        or rb:has_keyword("prevent_healing_health")~=false then return nil end
    local damage,permanent=health:damage_taken(),health:permanent_damage_taken()
    if not finite(damage) or not finite(permanent) or damage<=permanent
        or not finite(params.damage_percentage) or params.damage_percentage<=0
        or not finite(params.damage_window) or params.damage_window<=0 then return nil end
    local b=type(tracker)=="table" and type(tracker.damage_buffers_by_unit)=="table" and tracker.damage_buffers_by_unit[recipient]
    if not b or not finite(b.size) or b.size<1 or b.size>128 or b.size%1~=0
        or not finite(b.head) or b.head<1 or b.head>128 or b.head%1~=0
        or not finite(b.total) or b.total<=0 or type(b.times)~="table" or type(b.amounts)~="table" then return nil end
    local last=(b.head-2)%128+1
    local when,amount=b.times[last],b.amounts[last]
    if finite(when) and when<=t and t-when<=params.damage_window and finite(amount) and amount>0 then
        -- The Prayer variant is ordinary healing, not the wound-clamped passive.
        -- 1.14.1 eligibility is only an opportunity, never a heal receipt.
        local kind=require("scripts/settings/damage/damage_settings").heal_types.buff
        local possible=amount*math.min(1,params.damage_percentage)
        if not kind or not finite(possible) or possible<=0 or type(health.can_heal_some_amount)~="function" then return nil end
        local ok,eligible=pcall(health.can_heal_some_amount,health,possible,kind,false)
        if ok and eligible==true then return "RECENT_HEALABLE_DAMAGE" end
    end
end
function M.prayer_healing_tracker38(owner)
    local buff=owner and ScriptUnit.has_extension(owner,"buff_system")
    local talent=owner and ScriptUnit.has_extension(owner,"talent_system")
    local rule=require("scripts/settings/ability/special_rules_settings").special_rules.dauntless_prayer_healing
    if not buff or buff._is_server~=true or type(buff.buffs)~="function" or not talent
        or type(talent.has_special_rule)~="function" or not rule or talent:has_special_rule(rule)~=true then return nil end
    local buffs=buff:buffs()
    if type(buffs)~="table" then return nil end
    for i=1,#buffs do
        local b=buffs[i]
        if b:template_name()=="dauntless_ability_prayer_healing_tracker" then return b:template_data() end
    end
    -- Native revive does not require the damage tracker.
    return false
end
function M.capped_combat_window(ability,snapshot,id)
    -- Cap pressure ranks an already useful opportunity; no compulsory dwell.
    return full_regenerating(ability) and ability.ready==true and ability.active==false
end
function M.renewable_throw_payment(id,native,slot,pool,stats,charge_cost)
    if id~="psyker_throwing_knives" and id~="ogryn_grenade_friend_rock" then return nil end
    if not native or (native.usage_cost_type or "charges")~="charges" or slot~=pool or not stats
        or not finite(charge_cost) or charge_cost<=0 then return false end
    -- In 1.14 consume_ability_charge and consume_ability_charge_percentage
    -- call consume_ability_resource with ignore_stat_buffs=true. The charge
    -- accessor already supplies the native cost; do not apply pool modifiers.
    return charge_cost
end
local function seconds_to_charge_after_use(ability)
    if not regenerates(ability) or not finite(ability.resource_cost) or ability.resource_cost<=0
        or not finite(ability.resource) or ability.resource<0
        or not finite(ability.max_resource) or ability.max_resource<ability.resource_cost then return nil end
    local payment=ability.resource_payment
    if payment==nil then payment=ability.resource_cost end
    if not finite(payment) or payment<0 or ability.resource<payment then return nil end
    local after_use=math.max(0,math.min(ability.max_resource,ability.resource-payment))
    local missing=math.max(0,ability.resource_cost-after_use)
    if missing==0 then return 0 end
    local forecast=forecast_regen51(ability)
    return forecast and missing/forecast or nil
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
        local renewing=renewable(a)
        local known_charges=finite(a.charges) and finite(a.max_charges) and a.max_charges>0
        local same_capacity=known_charges and r.max_charges==a.max_charges
        local refill=same_capacity and finite(r.charges) and a.charges>r.charges
        local capacity_changed=known_charges and r.max_charges~=a.max_charges
        local spent=r.charges and finite(a.charges) and a.charges<r.charges
            or r.resource and finite(a.resource) and a.resource<r.resource-.000001
        if not ready or spent or capacity_changed then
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
        a.native_charge_refill103=refill and a.charges-r.charges or nil
        if known_charges then a.native_full_charges103=a.charges>=a.max_charges end
        r.charges=a and finite(a.charges) and a.charges or nil
        r.max_charges=known_charges and a.max_charges or nil
        r.resource=a and finite(a.resource) and a.resource or nil
        snapshot.ready_in_combat[id]=r.combat_ready_s
    end
    return state
end
-- HOTFIX145 common USE/SAVE economics. Target-bound F still require the
-- production selector (reach/cone/corridor/boss reserve) and never receive a
-- targetless fallback. G remains governed by finite-ammo/peril policy.
function M.assess(def, ability, s, near, mid, id)
    if type(def)~="table" or type(ability)~="table" or type(s)~="table"
        or (def.slot~="combat_ability" and not (def.slot=="grenade_ability" and ability.resource_kind38=="resource")) then
        return {decision="SAVE",reason="non-regenerating-policy"}
    end
    near=near or {};mid=mid or {}
    local age=num(s.ready_in_combat and s.ready_in_combat[id],0)
    local high=num(near.high,0);local total=num(near.unstaggered,num(near.total,0))
    local distant=num(mid.unstaggered,num(mid.total,0));local mh=num(mid.high,0)
    local allies=num(s.allies_near,0);local kind=def.kind
    local target_bound=def.throwable==true or kind=="claw" or kind=="charge" or kind=="target_dash" or kind=="ogryn_charge"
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
        -- R5 audit: the native stimm field also buffs its owner.
        eligible=(allies>=1 and (high>=1 or total>=4)) or high>=1 and total>=3 or total>=6
    elseif kind=="drone" then
        value=high*7+total*1.5+math.min(allies,3)*4
        eligible=(allies>=1 and (high>=1 or total>=4)) or high>=2 and total>=3
    elseif kind=="dauntless_prayer" then
        -- Advisory economy only: do not open a second utility route. The
        -- existing Prayer candidate remains responsible for native recipients.
        target_bound=true
        value=high*4+total*2+(ability.prayer_ally_pressure33==true and 12 or 0)
        eligible=ability.prayer_healing_opportunity38=="REVIVE_WINDOW"
            or ability.prayer_healing_opportunity38=="RECENT_HEALABLE_DAMAGE"
            or ability.prayer_ally_pressure33==true
    end
    local cooldown=seconds_per_use(ability)
    local renewable=regenerates(ability)
    local wait_cost=renewable and finite(cooldown) and cooldown>0 and math.min(14,age*20/cooldown) or 0
    -- If a full bar buys a useful action, let that action compete now.
    -- Target-dependent actions still need their own positive selector.
    local cap_cost=full_regenerating(ability) and (target_bound and 5 or 8) or 0
    local threshold=16
    local safe=num(s.tti,999)>num(def.budget,1)+.25
    local protected=s.reloading==true or s.reload_protected19==true
    local manual=s.manual==true or s.ui==true
    local use=renewable and ability.ready==true and ability.active==false and safe and eligible
        and not protected and not manual and s.defense~=true and s.busy~=true
        and value+wait_cost+cap_cost>=threshold
    local reason=protected and "PROTECTED_RELOAD" or manual and "MANUAL_OWNER"
        or ability.active==true and "NATIVE_EFFECT_ALREADY_ACTIVE"
        or ability.active~=false and "UNKNOWN_NATIVE_EVIDENCE"
        or ability.ready~=true and "NATIVE_RESTRICTION"
        or not safe and "NATIVE_RESTRICTION"
        or not eligible and "NO_CURRENT_BENEFIT"
        or use and (cap_cost>0 and "RESOURCE_CAP_WASTE" or "USEFUL_OPPORTUNITY")
        or "NO_CURRENT_BENEFIT"
    return {decision=use and "USE_NOW" or "SAVE",reason=reason,
        value=value,wait_cost=wait_cost,cap_cost=cap_cost,threshold=threshold,
        cooldown=cooldown,charges=ability.charges,max_charges=ability.max_charges,
        target_bound=target_bound,age=age}
end
function M.proactive(def, ability, s, near, mid, id)
    -- Use actual snapshot readiness and lifetime. The existing candidate
    -- still owns geometry, manual intent and final native admission.
    local a=M.assess(def,ability,s,near,mid,id)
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
    if def.dynamic_slot and a and a.resource_kind33=="resource" and a.pool=="combat_ability" then
        return full_regenerating(a) and 8 or 0
    end
    if def.slot=="combat_ability" then
        local cycle=seconds_per_use(a)
        local waiting=regenerates(a) and cycle and math.min(22,22*age/cycle) or 0
        if full_regenerating(a) then
            waiting=waiting+(max_charges and max_charges>1 and 18 or 8)
        end
        return waiting+M.mortis_priority31(plan,s)
    end
    if (def.slot=="grenade_ability" or def.slot=="pocketable_ability") and a
        and a.ready==true and a.active==false and full_regenerating(a) then
        local cycle=a.periodic_seconds or seconds_per_use(a)
        local urgency=cycle and math.min(22,22*age/cycle) or 0
        return 8+urgency+M.mortis_priority31(plan,s)
    end
    if def.slot=="grenade_ability" and a and a.resource_kind38=="resource" then
        -- This is a ranking adjustment only. No targetless use, no future credit.
        return (full_regenerating(a) and 8 or 0)+M.mortis_priority31(plan,s)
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
    return full_regenerating(a) and a.ready==true and a.active==false
end
-- One advisory Focus deferral, owned by the existing F/G scheduler. The
-- native admission and payment remain in the coordinator/settlement owner.
function M.focus_wait_owner11(record,s)
    if not record or not s or s.weapon_slot~="slot_secondary" or not record.refs
        or not record.refs.unit or not record.refs.equipment then return false end
    local affinity=s.automation_slot12 and s.automation_slot12[record.id]
    if not affinity or affinity.allowed~=true then return false end
    local a=s.abilities and s.abilities[record.id]
    return record.refs.unit==s.unit and record.refs.equipment==s.focus_equipment11
        and record.signature==s.signature and record.epoch==s.input_epoch
        and record.clock==s.clock_generation and record.simulation==s.simulation_generation
        and a and a.ready==true and a.active==false and a.focus_refill11==true
end
function M.focus_timing11(previous,s,plan)
    if s.focus_reload11 or s.reloading or s.reload_protected19 then
        return true,nil,"focus-reload-deferred19"
    end
    local id=plan.id
    local a=s.abilities and s.abilities[id]
    local affinity=s.automation_slot12 and s.automation_slot12[id]
    if s.weapon_slot~="slot_secondary" or not affinity or affinity.allowed~=true then
        return false,nil,"focus-slot-retired12"
    end
    if not a or a.ready~=true or a.active~=false or a.focus_refill11~=true
        or not s.focus_ammo_known11 or not s.focus_equipment11 then
        return false,nil,"focus-immediate-native-timing-unknown11"
    end
    if s.ally_danger or (s.emergency58 and (s.emergency58.rank or 0)>0)
        or (s.health or 0)<=.55 or (s.toughness or 0)<=.55 or plan.penance_id
        or plan.emergency58 or plan.beast_rescue then
        return false,nil,"focus-immediate-urgent11"
    end
    local f=s.focus_timing11
    if not f or not finite(f.cost) or f.cost<=0 or not finite(f.interval) or f.interval<=0
        or not finite(f.activation_time) or f.activation_time<=0
        or not finite(s.ranged_clip) or not finite(s.now) or not finite(s.weapon_native_context_id)
        or not finite(s.weapon_native_start_t) or not s.native_start_allowed
        or s.native_start_allowed[id]~=true then
        return false,nil,"focus-immediate-native-timing-unknown11"
    end
    local emissions=math.floor(s.ranged_clip/f.cost)
    if emissions<=1 then return false,nil,"focus-one-emission-boundary11" end
    local wait=(emissions-1)*f.interval
    -- Defer only an imminent boundary whose forecast is shorter than the
    -- selected native stance activation itself. Never wait out a large clip.
    if not finite(wait) or wait<=0 or wait>f.activation_time or (s.tti or 0)<=wait+f.activation_time then
        return false,nil,"focus-immediate-boundary-not-imminent11"
    end
    if M.focus_wait_owner11(previous,s) and previous.id==id then
        -- A changed action/target invalidates the forecast, not the original
        -- deadline. No repeated postponement on each shot or new frame.
        if previous.action~=s.weapon_native_context_id or previous.started~=s.weapon_native_start_t
            or previous.refs.target~=f.target or s.now>=previous.deadline then
            return false,previous,"focus-wait-retired-or-expired11"
        end
        return true,previous,"focus-intentionally-deferred11"
    end
    local r={id=id,signature=s.signature,epoch=s.input_epoch,clock=s.clock_generation,
        simulation=s.simulation_generation,action=s.weapon_native_context_id,started=s.weapon_native_start_t,
        created=s.now,deadline=s.now+wait,
        refs=setmetatable({unit=s.unit,equipment=s.focus_equipment11,target=f.target},{__mode="v"})}
    return true,r,"focus-intentionally-deferred11"
end
return M
