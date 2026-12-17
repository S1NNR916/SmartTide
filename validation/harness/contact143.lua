-- Real template inputs, actual timing reader and request owner. Synthetic
-- parser positions, range, owner, non-critical damage and hit surfaces only.
local load_template=assert(loadfile("validation/harness/test_native_ranged143.lua"))("specials143")
local reg=assert(loadfile(arg[2].."/native_template_registry.lua"))()
local function module(owner,file)
    return assert(loadfile(arg[1].."/mods/"..owner.."/scripts/mods/"..owner.."/"..file..".lua"))()
end
local input=module("SmartAiming","SmartAimingNativeInput")
local defense=module("SmartDefense","SmartDefenseCombatDecisions")
local player,enemy={},{}
local ctx={unit=player}
local aim={smartdefense_ranged_special_routes25=input.native_special_routes25,_native_input146=input}
local heavy_only
local current,profile,trigger,first,clip,health,damage,ordinary
local function stop()return false end
local function yes()return true end
local function one()return 1 end
local core={_sms={},_smart_feature_enabled=yes,_sd_bump=function()end,smart_time={generation=one,simulation_generation=one},
    smart_api={run_family_optional=function(_,_,_,f)return f(stop)end}}
local env=setmetatable({mod=core,CFG={MOVE_CAPTURE_TTL=.1},HEALTH_ALIVE={[enemy]=true},
    _opt=yes,PI=math.pi,_camera=function()return {},{}end,get_mod=function()return aim end,
    require=function()return {current_ammo_in_clips=function()return clip end,armor_type=function()return "armored" end}end,
    ScriptUnit={has_extension=function(_,key)return current[key]end}},{__index=_G})
local se=setmetatable({mod=aim,_current_health=function()return health end,
    _damage_cache_estimate=function()return ordinary end,_weapon_aim_profile=function()return profile end},{__index=_G})
module("SmartAiming","SmartAimingTargetEvaluation")(se)
se._final_damage_candidates=function()return {{hit_zone="torso",armor_type="armored"}}end
module("SmartMelee","SmartMeleeSpecialSemantics")(env)
defense[4](env);defense[14](env)
core._sms.action_timing={fixed_time=one,native_admission146=function(_,_,key,_,_,raw)
    return trigger and key~=nil and raw~=nil
end}
core._sms.reach20={action=one}
core._sms.estimate_action_damage=function(a,_,d)
    assert(a.kind=="sweep" and d.armor_type=="armored" and d.hit_zone=="torso")
    if heavy_only and heavy_only~=a then return 1 end
    return damage
end
aim.smartmelee_trigger_target23=function()
    return {unit=enemy,geometry22="A",first_surface22=first,hit_zone="torso"}
end
aim.smartdefense_enemy_hint=function(_,ws,_,now,probe)
    assert(probe.direct143)
    if probe.held143 then return {unit=enemy,target_health=health} end
    local n=se._contact_ordinary72(player,{unit=enemy},{},"target",{},{},stop,now,ws)
    return {unit=enemy,contact_normal49=n,target_health=health}
end
-- Capture the existing DMF observers. The local handler and both component
-- proxies are deliberate stand-ins. No synthetic owner creates a second input.
local hooks,counts={},{}
function core:hook(_,key,f) hooks[key]=f end
core.hook_safe=core.hook
function core:io_dofile() return {apply_if_neutral=yes} end
core._sd_bump=function(k)counts[k]=(counts[k] or 0)+1 end
env.NetworkConstants={action_context_id={max=5}}
env.CFG.RANGED_PUSH_REQUEST_TTL=.25
env._now=one
math.index_wrapper=function(n,max)return (n-1)%max+1 end
module("SmartCombatCore","SmartCombatManualOverrides")(env)
CLASS={ActionSweep={finish=yes,server_correction_occurred=yes}}
local telemetry=module("SmartMelee","SmartMeleeSwingTelemetry")
assert(telemetry.install(core,function()return player end,stop,stop,stop))
local function receipt(request,wa,ws)
    local ext=current.weapon_system
    local reader=setmetatable({},{__index=wa})
    local data={read_component=function()return reader end,write_component=function()return wa end}
    local weapon={inventory_slot_component=ws.slot_component}
    ext._world={};ext._weapons={[ws.slot]=weapon};ext._unit_data_extension=data
    local a={_is_local_unit=true,_player_unit=player,_weapon=weapon,_inventory_component={wielded_slot=ws.slot},
        _action_settings=request.route.contact_settings,_unit_data_extension=data,_world=ext._world,
        _weapon_extension=ext,_weapon_template=ws.template,_inventory_slot_component=ws.slot_component,
        _weapon_action_component=reader}
    request.handler._registered_components={weapon_action={component=wa,running_action=a}}
    request.input_context25,request.input_fixed_t,request.input_raw25=4,1,request.route.raw_input
    request.unit,request.at=enemy,1
    if request.route.kind=="windup" then
        request.hold_written25,request.native_started,request.native_context25=true,true,5
        wa.previous_action_name=request.route.start_action;wa.transition_type="chain"
    end
    core._ranged_push_observation25=request
    wa.current_action_name=request.action;wa.start_t=1
    local start=hooks._reset_sweep_component
    wa.used_input="action_one_pressed";start(a);assert(not core._sweep_receipt143)
    wa.used_input=request.input_raw25;wa.action_context_id=1;start(a);assert(not core._sweep_receipt143)
    request.input_context25=5;data.is_resimulating=true;start(a);assert(not core._sweep_receipt143)
    data.is_resimulating=false;start(a);assert(core._sweep_receipt143 and not core._ranged_push_observation25)
    hooks.server_correction_occurred(a);assert(not core._sweep_receipt143)
    core._ranged_push_observation25=request;start(a)
    local function hit()return false,nil,3 end
    local x,y,z=hooks._do_damage_to_unit(hit,a,{},enemy)
    assert(x==false and y==nil and z==3)
    hooks._exit_damage_window(a,1.1,1,true)
    hooks._exit_damage_window(a,1.2,1,false)
    assert(hooks.finish(yes,a,"action_complete") and not core._sweep_receipt143)
    core._ranged_push_observation25=request;start(a)
    assert(hooks.finish(yes,a,"new_interrupting_action") and not core._sweep_receipt143)
end
local count=0
for _,id in ipairs({"autogun_p3_m1","autogun_p3_m2","autogun_p3_m3","stubrevolver_p1_m1","stubrevolver_p1_m2","galvanic_rifle_p1_m1","dual_autopistols_p1_m1",
    "autogun_p2_m1","autogun_p2_m2","autogun_p2_m3","ogryn_heavystubber_p1_m1","ogryn_heavystubber_p1_m2","ogryn_heavystubber_p1_m3"}) do
    local wt=load_template(id,reg[id])
    local p3=id:find("autogun_p3")
    local burst=id=="autogun_p3_m1" and 3 or id=="autogun_p3_m3" and 2 or 1
    heavy_only=nil
    core._sms.action_timing.chain_time=function(entry)return entry.chain_time end
    core._sms.action_timing.fixed_time=one
    local action=wt.actions.action_shoot_hip
    local wa={template_name=id,slot_name="slot_secondary",current_action_name="none",action_context_id=4,start_t=0,time_scale=1}
    local ws={ranged=true,template_name=id,template=wt,slot=wa.slot_name,action=wa,action_start_t=0,
        action_context_id146=4,action_name="none",slot_component={special_active=false},time_scale=1}
    local configs,lookup={},{}
    local i=0
    for key,v in pairs(wt.action_inputs) do
        i=i+1;lookup[key]=i;configs[key]={elements=v.input_sequence,action_input_name=key}
    end
    local parser={_action_component=wa,_unit=player,_action_component_name="weapon_action",_active_slot_name=ws.slot,
        _last_fixed_frame=60,_fixed_time_step=1/60,_ring_buffer_index=1,_hierarchy_position={{}},_MAX_HIERARCHY_DEPTH=1,
        _ACTION_INPUT_HIERARCHY={[id]=wt.action_input_hierarchy},_sequences={{{},{},{}}},
        _ACTION_INPUT_NETWORK_LOOKUP={[id]=lookup},_ACTION_INPUT_SEQUENCE_CONFIGS={[id]=configs},peek_next_input=function()end}
    current={unit_data_system={breed=function()return {}end},action_input_system={_action_input_parsers={weapon_action=parser}},
        weapon_system={_action_handler={_calculate_time_scale=one},_weapon_tweak_template=function()return {time_scale=1}end}}
    local auto=action.total_time==math.huge
    profile={known=true,native_collision_settings28=action,native_collision_template28=wt,native_collision_action28="none",
        action_context18=4,action_start18=0,native_collision_config28={},damage_action=action,native_state={name="hip"},
        resources={ammo_per_shot=1,nominal_admission_ammo=1},safe_max_native_range63=20,
        mode={family="hitscan",cadence=auto and "auto" or "single",timing_confidence="native-scaled-fixed",
            shot_interval=.1,first_shot_delay=0}}
    if burst>1 then
        profile.mode.cadence="burst";profile.mode.max_shots=burst
        if burst==2 then profile.mode.shot_interval=.08 end
    end
    trigger,first,clip,health,damage,ordinary=true,true,40,200,250,10
    local function offer()return core._sd_contact_offer49(ctx,ws,1)end
    local value=assert(offer(),id)
    assert(value.gain>0 and value.contact_rounds_upper52==0 and value.ordinary_rounds52==math.ceil(20/burst)*burst)
    if p3 then
        assert(value.timing.action_name=="action_bash")
        if burst==3 then clip=20;assert(not offer());clip=40 end
        heavy_only=wt.actions.action_bash_heavy
        value=assert(offer(),id.." heavy")
        assert(value.timing.action_name=="action_bash_heavy" and value.timing.start_wait>=.35)
    end
    ordinary=250;assert(not offer());ordinary=10
    trigger=false;assert(not offer());trigger=true
    clip=1;assert(not offer());clip=40
    aim._fire_ticket={};assert(not offer());aim._fire_ticket=nil
    core._dodge_request=true;assert(not offer());core._dodge_request=nil
    parser.peek_next_input=function()return "physical" end;assert(not offer());parser.peek_next_input=function()end
    profile.action_context18=5;assert(not offer());profile.action_context18=4
    first=false;assert(not offer());first=true
    assert(core._sd_request_contact49(ctx,ws,1))
    local request=core._ranged_push_context25
    assert(request.route.raw_input==(p3 and "weapon_extra_hold" or "weapon_extra_pressed") and request.scope49=="OFFENSIVE_CONTACT")
    assert(core._sd_ranged_start_current54(ctx,ws,request,value.timing))
    wa.action_context_id=5;assert(not core._sd_ranged_start_current54(ctx,ws,request,value.timing))
    if p3 then
        local r=request.route
        request.stage="hold";request.hold_fixed_t=1;request.hold_fixed_budget54=value.timing.hold_fixed_budget54
        wa.current_action_name=r.start_action;wa.start_t=1
        ws.action_name=r.start_action;ws.action_start_t=1;ws.action_context_id146=5;ws.action_used_input146=r.raw_input
        parser._hierarchy_position[1][1]=r.input_key
        local seq=parser._sequences[1]
        local n=lookup[r.follow_input_key]
        seq[1][n],seq[2][n],seq[3][n]=true,1,1
        core._sms.action_timing.native_chain_window146=function(_,e,_,passed)
            return passed>=e.chain_time,e.chain_time-passed
        end
        local waiting=assert(env._ranged_push_timing(ctx,ws,request))
        assert(waiting.waiting and not waiting.release and waiting.native_started)
        seq[2][n],seq[3][n]=2,1.26
        parser._last_fixed_frame=84;core._sms.action_timing.fixed_time=function()return 1.4 end
        local due=assert(env._ranged_push_timing(ctx,ws,request))
        assert(due.release and due.raw_value==false and core._sd_ranged_release_current54(ctx,ws,request,due))
        health=5
        assert(core._sd_contact_offer49(ctx,ws,1.4,request,due))
        first=false;assert(not core._sd_contact_offer49(ctx,ws,1.4,request,due));first=true
        parser.peek_next_input=function()return "physical" end
        assert(not core._sd_ranged_release_current54(ctx,ws,request,due))
    end
    core._ranged_push_request=false;core._ranged_push_context25=nil
    receipt(request,wa,ws)
    count=count+1
end
for _,v in ipairs({"natural_terminal","missing_window","target_callback","penetration_stop","other_terminal","unresolved"}) do
    assert(counts["sweep_receipt143_"..v]==count,v)
end
assert(counts.sweep_receipt143_clip_unchanged==count*2 and not counts.sweep_receipt143_window_exit)
print("PASS direct Extra, late vetoes, native sweep callbacks, correction and terminal",count)

do
    local id="chainsword_2h_p2_m1"
    local wt=load_template(id,reg[id])
    local sms={_lifecycle_stat146=function()end,_lifecycle_finite146=tonumber}
    local env=setmetatable({mod={_sms=sms},_fixed_step=function()return 1/60 end,
        _now=one,_local_player_ctx_raw=function()return ctx end},{__index=_G})
    sms.action_timing=assert(loadfile(arg[1].."/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua","t",setmetatable({require=function()return {}end},{__index=_G})))()
    sms.action_timing.native_admission146=yes
    sms.action_timing.fixed_time=one
    module("SmartMelee","SmartMeleeNativeChainRouting")(env)
    for source,goal in pairs({action_wield="action_special_1",action_special_1="action_special_2",action_special_2="action_special_1"}) do
        local ws={template=wt,action_name=source,action={},melee=true}
        local routes,why=sms.native_chain_special_routes_next4(ws,nil,2,stop,{})
        local path=assert(routes and routes[goal],tostring(why).."/"..source)
        assert(#path==2 and path[1].raw=="weapon_extra_pressed")
        assert(path[2].key=="heavy_attack_special" and path[2].release and path[2].raw=="weapon_extra_hold")
        assert(path[2].minimum_hold==.35 and path[2].native_link.chain_time==.8)
    end
    print("PASS chainsword two-handed alternating special paths, press and owned hold/release")
end
