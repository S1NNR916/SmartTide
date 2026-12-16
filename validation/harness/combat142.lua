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
