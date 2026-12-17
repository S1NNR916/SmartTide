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
    return damage
end
aim.smartmelee_trigger_target23=function()
    return {unit=enemy,geometry22="A",first_surface22=first,hit_zone="torso"}
end
aim.smartdefense_enemy_hint=function(_,ws,_,now,probe)
    assert(probe.direct143)
    local n=se._contact_ordinary72(player,{unit=enemy},{},"target",{},{},stop,now,ws)
    return {unit=enemy,contact_normal49=n,target_health=health}
end
local count=0
for _,id in ipairs({"stubrevolver_p1_m1","stubrevolver_p1_m2","galvanic_rifle_p1_m1","dual_autopistols_p1_m1",
    "autogun_p2_m1","autogun_p2_m2","autogun_p2_m3","ogryn_heavystubber_p1_m1","ogryn_heavystubber_p1_m2","ogryn_heavystubber_p1_m3"}) do
    local wt=load_template(id,reg[id])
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
    trigger,first,clip,health,damage,ordinary=true,true,40,200,250,10
    local function offer()return core._sd_contact_offer49(ctx,ws,1)end
    local value=assert(offer(),id)
    assert(value.gain>0 and value.contact_rounds_upper52==0 and value.ordinary_rounds52==20)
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
    assert(request.route.raw_input=="weapon_extra_pressed" and request.scope49=="OFFENSIVE_CONTACT")
    assert(core._sd_ranged_start_current54(ctx,ws,request,value.timing))
    wa.action_context_id=5;assert(not core._sd_ranged_start_current54(ctx,ws,request,value.timing))
    core._ranged_push_request=false;core._ranged_push_context25=nil
    count=count+1
end
print("PASS direct Extra vs ordinary fire, independent ownership and late vetoes",count)
