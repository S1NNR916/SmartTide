local load_template=assert(loadfile("validation/harness/test_native_ranged143.lua"))("specials143")
local reg=assert(loadfile(arg[2].."/native_template_registry.lua"))()
local function module(file)
    return assert(loadfile(arg[1].."/mods/SmartMelee/scripts/mods/SmartMelee/"..file..".lua","t",setmetatable({require=function()return {}end},{__index=_G})))()
end
local id='crowbar_p1_m1'
local wt=load_template(id,reg[id])
local sms={weapon_exceptions=module('SmartMeleeWeaponExceptions')}
local mod={_sms=sms,io_dofile=function(_,p)return module(p:match('([^/]+)$'))end}
local shared=setmetatable({mod=mod,CFG={},require=function()return {}end},{__index=_G})
for _,key in ipairs({'WeaponCatalog','SpecialSemantics','NativeActionGraph','ActivationPolicy','ChainSearch'}) do module('SmartMelee'..key)(shared) end
local actions=wt.actions
local ctx={template_name=id,weapon_template=wt,fixed_identity25=true,fixed_step27=1/60,
    ordered_native27=sms.ordered_mark27(id)}
assert(ctx.ordered_native27)
local seen=0
for _,active in ipairs({true,false}) do
    local ws={template=wt,slot_component={special_active=active}}
    local slot=assert(sms.capture_contact_slot24(ws,ctx,{}))
    assert(slot.known and slot.live==active and slot.class=="crowbar")
    for number=1,2 do
        local root="action_special_activate_"..number
        local action=actions[root]
        local pending=assert(sms.contact_setup25(slot,action,ctx,0,1.2))
        local t=active and .1 or 0
        assert(math.abs(pending.pending_activation-t)<1e-6)
        if active then assert(sms.contact_slot_at24(pending,.09).live) end
        local flipped=sms.contact_slot_at24(pending,t)
        assert(flipped.known and flipped.live~=active and slot.live==active)
        local at=.5/1.2
        local projected=sms.contact_slot_before_request26(flipped,at)
        local links=sms.chain_entries(action,"start_attack")
        assert(#links==2)
        for i,link in ipairs(links) do
            local dest=actions[link.action_name]
            local valid=not dest.action_condition_func or dest.action_condition_func(dest,
                {inventory_slot_component={special_active=not active}})
            assert(valid==(i==2 or not active))
            local function first(state,elapsed)
                return sms.projected_chain_first26(action,"start_attack",link,link.action_name,
                    "action_one_hold",elapsed,1.2,ctx,state,elapsed)
            end
            assert(not first(projected,at-.01) and not first({known=false},at))
            assert(first(projected,at)==(i==(active and 2 or 1)))
            for _,key in ipairs({"light_attack","heavy_attack"}) do
                local branch=dest.allowed_chain_actions[key]
                local sweep=actions[branch.action_name]
                local power=number==2 and i==1 and key=="heavy_attack" and 600 or 550
                assert(sweep.power_level==power and sweep.kind=="sweep" and not sweep.start_input)
                local valid=sms.projected_chain_first26(dest,key,branch,branch.action_name,
                    "action_one_hold",branch.chain_time,1,ctx,projected,at+branch.chain_time)
                assert(valid==(i==2 or not active))
                seen=seen+1
            end
        end
    end
end
print("PASS Crowbar ordered left/right chains, toggle clocks, generated powers and unknown guards",seen)
