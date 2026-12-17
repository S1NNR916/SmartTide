-- Load native declarations with isolated placeholders for unrelated game services.
local function ability_module(name)
    return assert(loadfile(arg[1].."/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilities"..name..".lua"))()
end
local P=ability_module("Policy")
P.set_resource142(ability_module("Resource"))
local dummy={}
setmetatable(dummy,{__index=function()return dummy end,__call=function()return {allowed_chain_actions={}}end})
local env={table={add_missing=function()end},require=function()return dummy end,math=math,
    Vector3Box=function()return {}end,Vector3=function()return {}end}
local function weapon(name)
    local f=assert(loadfile(arg[2].."/scripts/settings/equipment/weapon_templates/combat_abilities/"..name..".lua","t",env))
    return f()
end
local function sample(id,slot,cost)
    local d=P.resolve_definition33(id,"dauntless",slot)
    local a={ready=true,active=false,slot=slot,pool="combat_ability",resource_kind33="resource",
        resource_kind38="resource",resource=cost,resource_payment=cost,max_resource=100,
        resolved_definition33=d,native_item_ok=true,native_slot24="slot_"..slot,native_pool_enabled103=true,
        banner_active143=false,drone_radius143=5}
    local s={valid=true,unit={},signature="equipped",class="dauntless",now=2,sample_t=2,quiet=1,normal_state=true,
        weapon_slot="slot_primary",abilities={[id]=a},automation_slot12={[id]={allowed=true}},
        native_start_allowed={[id]=true},enemies={},tti=4,allies_near=2}
    for i=1,4 do s.enemies[i]={unit={},alive=true,visible=true,engaged=true,x=0,y=3,z=0,dot=.98,distance=3} end
    return s,a,d
end
local function start(s,a,d)
    local id=d.resolved_id33
    local plans,reject=P.candidates(s,{})
    assert(#plans==1,reject[id] or reject.global or id)
    local tx=assert(P.begin(plans[1],s))
    local o={unit=s.unit,signature=s.signature,now=s.now,valid=true,schema_ok=true,ready=true,
        native_start_allowed=true,opportunity=true,geometry_ok=true}
    local result=P.step(tx,o)
    assert(result.inputs[d.slot.."_pressed"]==true)
    tx._sa_input_issued=true
    return tx,o,result.inputs
end
for _,slot in ipairs({"grenade_ability","combat_ability"}) do
    for id,cost in pairs({dauntless_banner=100,dauntless_buff_drone=50}) do
        local s,a,d=sample(id,slot,cost)
        local w=weapon(d.weapon)
        assert(P.faith_graph143(d,w))
        w.actions.action_place.unit_template_name="different"
        assert(not P.faith_graph143(d,w))
        a.resource=cost-1;assert(#P.candidates(s,{})==0);a.resource=cost
        if id=="dauntless_banner" then
            a.banner_active143=true;assert(#P.candidates(s,{})==0);a.banner_active143=false
        else
            a.drone_radius143=1;assert(#P.candidates(s,{})==0);a.drone_radius143=5
        end
        local tx,o,keys=start(s,a,d)
        assert(keys[slot.."_hold"]==false and not keys.action_one_pressed)
        o.now=2.2;o.resource_spent=true;o.action_observed=true
        assert(not P.step(tx,o).done)
        o.now=2.4;o.native_receipt19={completed=true,ability_paid=true}
        assert(P.step(tx,o).completed)
        s.manual=true;assert(#P.candidates(s,{})==0)
    end
end
print("PASS Banner and Buff Drone graphs, both slot taps, shared Faith and receipt-only settlement")
for _,slot in ipairs({"grenade_ability","combat_ability"}) do
    local s,a,d=sample("dauntless_whip",slot,20)
    local w=weapon(d.weapon)
    assert(P.faith_graph143(d,w))
    a.whip_range143=5;a.whip_dot143=.55
    for _,e in ipairs(s.enemies) do e.dot=.8 end
    local tx,o,keys=start(s,a,d)
    assert(not keys[slot.."_hold"] and not keys.action_one_pressed)
    o.now=2.2;assert(not next(P.step(tx,o).inputs))
    a.whip_dot143=.95;assert(#P.candidates(s,{})==0)
    s.enemies[1].dot=.99;s.enemies[1].elite=true
    assert(#P.candidates(s,{})==1)
    s.enemies[1].visible=false;assert(#P.candidates(s,{})==0)
    s.enemies[1].visible=true;s.enemies[1].distance=6;assert(#P.candidates(s,{})==0)
    local e=s.enemies[1];s.enemies={e}
    e.dot=-.2;e.whip_dot=1;e.whip_forward=.03;e.distance=.03;e.elite=false
    s.attack_hold=true;s.smart_melee_lmb=true;s.tti=.5
    assert(#P.candidates(s,{})==1)
    s.smart_melee_lmb=false;assert(#P.candidates(s,{})==0)
    s.attack_hold=false;s.block_hold=true;assert(#P.candidates(s,{})==0)
    s.block_hold=false;e.whip_forward=-.01;assert(#P.candidates(s,{})==0)
    local C=assert(loadfile(arg[1].."/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatAbilityCompatibility.lua"))()
    local t=assert(loadfile(arg[2].."/scripts/settings/ability/ability_templates/dauntless_syringe_ability.lua"))()
    local item={name="dauntless_syringe",ability_template="dauntless_syringe_ability",
        inventory_item_name="content/items/weapons/player/dauntless_syringe_p1_m1"}
    local api=C.new({dauntless_syringe=item},{dauntless_syringe_ability=t})
    local ae={_abilities={[slot.."_action"]={ability=item,ability_template=t}},
        equipped_abilities=function()return {[slot]=item} end,ability_name=function()return item.name end,
        get_slot_name=function()return "slot_"..slot end}
    assert(api:equipment_transition12(item.name,slot,ae)=="slot_"..slot)
    item.inventory_item_name="wrong";assert(not api:equipment_transition12(item.name,slot,ae))
end
print("PASS native Whip automatic left chain, focused cone, distance and no repeated hold")
for _,slot in ipairs({"grenade_ability","combat_ability"}) do
    local s,a,d=sample("dauntless_syringe",slot,75)
    local w=weapon(d.weapon)
    assert(P.faith_graph143(d,w))
    w.actions.action_use_syringe.self_use_if_no_target=true
    assert(not P.faith_graph143(d,w))
    assert(#P.candidates(s,{})==0)
    local ally={unit={},hp=1}
    s.syringe_ally143=ally
    assert(#P.candidates(s,{})==0)
    ally.down=true
    for _,aim in ipairs({"action_aim_close","action_aim_lunge"}) do
        local tx,o,keys=start(s,a,d)
        assert(tx.target==ally.unit and not keys.action_one_pressed)
        o.now=2.2;o.own_weapon=true;o.native_receipt19={native_running=true,last_name=aim}
        assert(not next(P.step(tx,o).inputs))
        o.syringe_target143={}
        local changed=P.step(tx,o)
        assert(changed.done and changed.restore and not changed.completed)
        ally.down=false;ally.hp=.2
        tx,o=start(s,a,d)
        o.now=2.3;o.own_weapon=true;o.native_receipt19={native_running=true,last_name=aim}
        o.syringe_target143=ally.unit
        assert(P.step(tx,o).inputs.action_one_pressed)
        assert(not next(P.step(tx,o).inputs))
        o.resource_spent=true;assert(not P.step(tx,o).done)
        o.native_receipt19={completed=true,ability_paid=true}
        assert(P.step(tx,o).completed)
    end
end
print("PASS ally Syringe close/lunge, both slots, invalid recipient, exactly one selection and receipt")
