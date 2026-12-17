local load_template=assert(loadfile("validation/harness/test_native_ranged143.lua"))("specials143")
local reg=assert(loadfile(arg[2].."/native_template_registry.lua"))()
local function module(file)
    return assert(loadfile(arg[1].."/mods/SmartMelee/scripts/mods/SmartMelee/"..file..".lua","t",setmetatable({require=function()return {}end},{__index=_G})))()
end
local id='crowbar_p1_m1'
local wt=load_template(id,reg[id])
local sms={weapon_exceptions=module('SmartMeleeWeaponExceptions')}
local mod={_sms=sms,io_dofile=function(_,p)return module(p:match('([^/]+)$'))end}
local shared=setmetatable({mod=mod,CFG={SMART_MELEE_SOLVER_RESET_COST=.18,SMART_MELEE_SOLVER_DEPTH=6,SMART_MELEE_SOLVER_HORIZON=2.6,SMART_MELEE_SOLVER_MODE_SWITCH_THRESHOLD=.55,SMART_MELEE_SOLVER_MIN_STEP=.08},require=function()return {}end},{__index=_G})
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
-- Real graph, parser declarations, projected state, timing and stance policy.
-- Native root admission and post-contact utility are controlled observations.
local victim,other={},{}
local ws={template=wt,slot_component={},action_name="none"}
shared.HEALTH_ALIVE={[victim]=true,[other]=true}
shared._local_player_ctx_raw=function()return {}end
shared._weapon_state=function()return ws end
ctx.status={unit=victim};ctx.reticle_checked=true
ctx.root_action="action_wield";ctx.root_native_running18=false;ctx.timing_handler18=true
ctx.time_scale27=1;ctx.special_ready=true;ctx.persistent_mode_after_action18=sms.persistent_mode_after_action18
ctx._planner_budget45={stop=function()return false end}
sms.action_time_scale18=function(_,a)return a.kind=="toggle_special" and 1.2 or 1 end
local function seq(w,k)return w.action_inputs[k] and w.action_inputs[k].input_sequence end
sms.action_timing={fixed_time=function()return 1 end,
    native_admission146=function(_,_,k,name)
        if k=="special_action" then return name=="action_special_activate_1" end
        return k=="start_attack" and name==(ctx.runtime_special_active and "action_melee_start_left_special" or "action_melee_start_left")
    end,resolve_input_sequence21=seq,parser_raw=function(w,k)return seq(w,k) and seq(w,k)[1].input end,
    native_root_edges146=function(a,name,_,_,_,read)return read(a,name)end}
local improve=true
sms.phase_root_route23=function(a,e,_,context,state)
    local action=a[e.action_name]
    if action.kind~="sweep" then return end
    local step,_,_,_,contact,slot=sms.combo_edge_time18(e,action,context,state)
    if not step or not slot or not slot.known then return end
    assert((e.action_name:find("_special")~=nil)==slot.live,e.action_name)
    local alternate=slot.live~=context.runtime_special_active
    if alternate then assert(contact>.5/1.2 and e.action_name:find("_from_activate")) end
    return {action_name=e.action_name,contact=contact,value=alternate and (improve and 3 or .8) or 1}
end
for _,active in ipairs({true,false}) do
    ctx.runtime_special_active=active
    ws.slot_component.special_active=active
    ctx.contact_slot24=sms.capture_contact_slot24(ws,ctx,{})
    sms.stance18=sms.policy18.new_stance()
    local function choose(now,u)
        ctx.now=now;ctx.status.unit=u
        return sms.preferred_special_edge(actions,ctx.root_action,active,ctx)
    end
    assert(not choose(0,victim))
    assert(not choose(1,victim))
    assert(not choose(1.6,other))
    local edge,gain,aim,marginal=choose(2.1,other)
    assert(edge and edge.crowbar_target143==other and gain>=.55 and aim:find("_from_activate"))
    assert(marginal.before.value==1 and marginal.after.value==3 and marginal.probe.conditional_frontier27)
    sms.stance18:attempt(id,2.1)
    assert(not choose(2.2,other))
    improve=false;assert(not choose(3.6,other) and not choose(4.5,other))
    improve=true;assert(not choose(4.6,other))
    shared.HEALTH_ALIVE[other]=false;assert(not choose(5.2,other));shared.HEALTH_ALIVE[other]=true
end
print("PASS Crowbar keep/switch utility, target stability, replay cooldown and dead victim")
module("SmartMeleeSpecialLifecycle")(shared)
module("SmartMeleeSpecialPostState")(shared)
mod.info=function()end
shared.NetworkConstants={action_context_id={max=8}}
math.index_wrapper=function(n,max)return (n-1)%max+1 end
sms.observe_direct_recovery146=function()end
sms.observe_special_followup146=function()end
sms.special_event146=function()end
sms.runtime_moveset_signature=function()return "changed",1 end
ws.template_name=id;ws.slot="slot_primary";ws.action_used_input146="weapon_extra_pressed"
ws.action_name="action_special_activate_1";ws.action_start_t=2;ws.action_now_t=2.1
for _,active in ipairs({true,false}) do
    ws.action={special_active_at_start=active};ws.slot_component.special_active=active
    local tx={behavior="mode_toggle",template_name=id,pre_active=active,pre_context135=8,
        pre_action="none",pre_action_start146=-math.huge,pre_fixed146=2,native_kind146="toggle_special",
        special_action=ws.action_name,pre_moveset="old",injected_t=2,ack_deadline_t=3}
    mod._smart_melee_special_post=tx
    ws.action_context_id146=2;sms.special_post_policy(ws,2)
    assert(not tx.native_seen146 and mod._smart_melee_special_post==tx)
    ws.action_context_id146=1;sms.special_post_policy(ws,2.01)
    assert(tx.native_seen146 and mod._smart_melee_special_post==tx)
    ws.slot_component.special_active=not active
    sms.special_post_policy(ws,2.11)
    assert(not mod._smart_melee_special_post and mod._smart_melee_special_followup146.observed_active==not active)
    mod._smart_melee_special_followup146=nil
end
print("PASS Crowbar wrap-safe start and slot flip, no ACK from moveset or elapsed time")
-- ActionWeaponBase receives PlayerUnitWeaponExtension's read proxy, while
-- the registered ActionHandler lane retains the separate write proxy.
local player={}
local write={start_t=2,slot_name=ws.slot,action_context_id=1,end_t=3,special_active_at_start=true}
local read=setmetatable({},{__index=write})
local data={read_component=function()return read end,write_component=function()return write end}
local lane={component=write}
local ext={_unit_data_extension=data,_weapon_action_component=read,_action_handler={_registered_components={weapon_action=lane}}}
local environment=setmetatable({require=function()return {}end,ScriptUnit={has_extension=function(unit,key)
    if unit==player then return key=="weapon_system" and ext or key=="unit_data_system" and data end
end}},{__index=_G})
local timing=assert(loadfile(arg[1].."/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua","t",environment))()
local second="forcesword_p1_m1"
local force=load_template(second,reg[second])
local activate
for k,a in pairs(force.actions)do if a.kind=="activate_special" then activate=k;break end end
assert(activate)
for _,pair in ipairs({{wt,"action_special_activate_1"},{force,activate}}) do
    ws.template,ws.action_name=pair[1],pair[2]
    write.current_action_name=ws.action_name;ws.action=read
    lane.running_action={_weapon_template=ws.template,_action_settings=ws.template.actions[ws.action_name],
        _player_unit=player,_unit_data_extension=data,_weapon_extension=ext,_weapon_action_component=read}
    local function sample()return timing.setup_sample25(ws,{unit=player})end
    local actual=assert(sample())
    assert(actual.powered and actual.ending==3)
    write.action_context_id=2;assert(not sample());write.action_context_id=1
    data.is_resimulating=true;assert(not sample());data.is_resimulating=false
    lane.component=read;assert(not sample());lane.component=write
    lane.running_action._weapon_action_component={};assert(not sample())
end
print("PASS native activate/toggle reads, registered writer, stale context and resimulation")
