-- Isolated decisions, no game input or account operations.
local function module(owner,file)
    return assert(loadfile(arg[1].."/mods/"..owner.."/scripts/mods/"..owner.."/"..file..".lua"))()
end
do
    local R=module("SmartAbilities","SmartAbilitiesResource")
    local P=module("SmartAbilities","SmartAbilitiesPolicy")
    P.set_resource142(R)
    local id="veteran_frag_grenade"
    local a={ready=true,active=false,slot="grenade_ability",pool="grenade_ability",native_pool_enabled103=true,
        charges=3,max_charges=3,resource_kind38="charges",native_item_ok=true}
    local s={valid=true,now=4,sample_t=4,quiet=2,normal_state=true,weapon_slot="slot_primary",class="veteran",
        abilities={[id]=a},automation_slot12={[id]={allowed=true}},native_start_allowed={[id]=true},enemies={},tti=5}
    local settings={veteran_2={offensive_1_3={frag_time=60}},adamant={disable_companion={mine_blitz_replenish_time=90}}}
    local buff,period=R.periodic_source(id,settings)
    assert(buff=="veteran_grenade_replenishment" and period==60)
    assert(select(2,R.periodic_source("adamant_shock_mine",settings))==90)
    assert(not R.periodic_source("zealot_fire_grenade",settings))
    for i=1,3 do
        s.enemies[i]={unit={},alive=true,visible=true,engaged=true,x=0,y=10,z=0,dot=1,distance=10}
    end
    assert(#P.candidates(s,{})==0)
    a.periodic_seconds=period
    local plans,rejected=P.candidates(s,{})
    assert(#plans==1 and plans[1].strategy=="renewable_group",rejected[id] or rejected.global or "unexpected plan")
    assert(#P.candidates(s,{smart_ability_proactive142=false})==0)
    assert(not P.renewable_group(P.registry[id],{unstaggered=2}))
    for _,key in ipairs({"manual","busy","defense","reloading","ui"}) do
        s[key]=true
        assert(#P.candidates(s,{})==0)
        s[key]=nil
    end
    a.charges=2
    assert(#P.candidates(s,{})==0)
    a.charges=1
    assert(#P.candidates(s,{})==0)
    local f={ready=true,active=false,regen_per_second=1,resource_cost=30,resource=30,max_resource=30,max_charges=1,charges=1}
    local def={slot="combat_ability",kind="stance",budget=.5}
    assert(R.proactive(def,f,s,{high=1,unstaggered=1},{},"stance"))
    assert(not R.proactive(def,f,s,{},{},"stance"))
    f.active=true
    assert(not R.proactive(def,f,s,{high=1,unstaggered=1},{},"stance"))
    print("PASS resource policy, native talent intervals, selector and vetoes")
end
do
    local mod={hook=function()end,hook_safe=function()end}
    local config={}
    local env=setmetatable({mod=mod,_opt=function(k,d) if config[k]~=nil then return config[k] end return d end},{__index=_G})
    module("SmartPetCommander","SmartPetOrdersAndDetonation")(env)
    local admit=mod._det_value142
    assert(admit("high",2,2,1) and admit("generic",2,2,2))
    assert(not admit("generic",2,2,1) and not admit("high",1,2,7))
    assert(admit("boss",1,2,1) and admit("rescue",1,2,1))
    assert(not admit("captain",2,2,5) and not admit("high",0,2,2))
    config.dog_det_keep_charges=0
    assert(admit("high",1,1,1) and not admit("high",1,2,2) and admit("high",1,2,3))
    print("PASS mastiff capacity, cluster, reserve and rescue")
end
do
    local tempo=module("SmartMelee","SmartMeleeTempo")
    local a={enabled=true,melee=true,exact=true,soft=true,geometry=true,blockable=true,
        finish=.36,chain_wait=.4,lead=.08,tti=.6}
    assert(tempo.finish_window(a))
    a.tti=.50
    assert(not tempo.finish_window(a))
    a.tti=.6
    a.other_threat=true
    assert(not tempo.finish_window(a))
    local rec={family="melee",target_me=true,committed=true,intersects=true,is_horde=true,timing_confidence="exact"}
    local plan={wait=.08,lead=.06}
    for _,kind in ipairs({"windup","sweep"}) do
        assert(not tempo.guard_due(rec,kind,plan,.45,.18))
        assert(tempo.guard_due(rec,kind,plan,.22,.18))
        rec.hard_disabler=true
        assert(tempo.guard_due(rec,kind,plan,.45,.18))
        rec.hard_disabler=false
    end
    plan.too_late=true
    assert(tempo.guard_due(rec,"windup",plan,.45,.18))
    print("PASS finish, native guard budget and emergency priority")
end
