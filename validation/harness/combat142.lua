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
do
    local f=assert(io.open(arg[2].."/scripts/settings/equipment/weapon_templates/mauls_2h/maul_2h_p1_m1.lua"))
    local src=f:read("*a")
    f:close()
    local function literal(label,env)
        local data=assert(src:match(label.." = (%b{})"))
        return assert(load("return "..data,nil,"t",env or {}))()
    end
    local native={DamageProfileTemplates={maul_2h_p1_m1_special_shout={}},damage_types={},
        BaseTemplateSettings={generate_wield_chain_actions=function()return {}end},buff_stat_buffs={}}
    local shout=literal("action_special_activation_1",native)
    local rule=module("SmartMelee","SmartMeleeWeaponExceptions")
    local tweak=literal("weapon_template%.weapon_special_tweak_data")
    tweak.num_charges_to_consume_on_activation=tweak.max_charges/tweak.activation_cost_divisor
    local template={weapon_special_class=src:match('weapon_special_class = "(%w+)"'),weapon_special_tweak_data=tweak,
        action_inputs={special_action=literal("action_inputs%.special_action"),
            special_action_release=literal("action_inputs%.special_action_release")},
        actions={action_special_activation_1=shout,action_special_activation_end=literal("action_special_activation_end")},
        action_input_hierarchy={{input="special_action"}}}
    local ext={_weapon_tweak_template=function(_,kind,name)
        assert(kind=="weapon_shout" and name==shout.weapon_shout_template)
        return {shape="sphere",close_radius=3}
    end}
    local slot={num_special_charges=tweak.max_charges,max_num_special_charges=tweak.max_charges,special_active=false}
    local ws={template=template,slot_component=slot,melee=true,action_name="none",weapon_extension19=ext}
    local ctx={status={unit={},distance=2,reachable=true},high=true,weapon_template=template}
    local alive={[ctx.status.unit]=true}
    local function useful()return rule.sphere_shout142(ws,ctx,shout,alive)end
    assert(useful())
    slot.special_active=true
    assert(not useful())
    slot.special_active=false
    ctx.status.distance=4
    assert(not useful())
    ctx.status.distance=2
    ctx.imminent_tti=.1
    assert(not useful())
    ctx.imminent_tti=nil
    local calls=0
    local sms={weapon_exceptions=rule,note_special_injected=function()end,special_input_buffer=function()return .5 end,
        action_timing={fixed_time=function()return 4 end,
            native_admission146=function(_,_,k,name,_,raw)
                return k=="special_action" and name=="action_special_activation_1" and raw=="weapon_extra_hold"
            end,
            native_input_duration146=function()return template.action_inputs.special_action_release.input_sequence[1].duration end}}
    local mod={_sms=sms,info=function()end}
    local env=setmetatable({mod=mod,HEALTH_ALIVE=alive,_now=function()return 4 end,_local_player_ctx_raw=function()return {} end,
        CFG={SMART_MELEE_SOLVER_SPECIAL_REARM=.2},_mark_injection=function()end,
        _sms_batch_write_next6=function(_,_,_,_,_,ops)
            assert(#ops==1 and ops[1].key=="weapon_extra_hold" and ops[1].value==true)
            calls=calls+1
            return true
        end},{__index=_G})
    local suppressed=0
    env._smart_melee_suppress_lmb=function()suppressed=suppressed+1 end
    env.require=function()return {}end
    module("SmartMelee","SmartMeleeSpecialSemantics")(env)
    module("SmartMelee","SmartMeleeSpecialInputTransactions")(env)
    local edge={kind="special",action_name="action_special_activation_1",chain_key="special_action",source_action="action_wield",
                _sms_special_behavior="direct",sphere142=true}
    local function send() return sms.special_input({},{weapon_extra_hold=1},1,4,edge,ws,ctx) end
    slot.num_special_charges=tweak.num_charges_to_consume_on_activation-1
    assert(not send() and calls==0 and suppressed==0)
    local activation={kind="special",_sms_special_behavior="activation"}
    local function activate()return sms.special_input({},{},1,4,activation,ws,ctx)end
    assert(not activate() and mod._smart_melee_special_admission146=="activation-slot-or-balance-unverified")
    slot.num_special_charges=tweak.max_charges
    slot.special_active=true
    assert(not activate() and mod._smart_melee_special_admission146=="already-active" and suppressed==0)
    slot.special_active=false
    ws.action_name="manual"
    for _,kind in ipairs({"activate_special","toggle_special","toggle_special_with_block"}) do
        template.actions.manual={kind=kind}
        mod._smart_melee_special_admission146=nil
        assert(not activate() and mod._smart_melee_special_admission146=="native-special-running")
    end
    ws.action_name="none";template.actions.manual=nil
    activation._sms_special_behavior="mode_toggle"
    ctx.runtime_special_active=true
    assert(not activate() and mod._smart_melee_special_admission146=="native-mode-changed" and suppressed==0)
    ctx.runtime_special_active=nil
    assert(send() and calls==1 and not mod._smart_melee_special_hold_action)
    assert(not send() and calls==1 and suppressed==1)
    print("PASS native maul definition, charge recheck, one hold and no extra press")
end
do
    local player,enemy={},{}
    local input={action_two_hold=true}
    local alt={is_active=true}
    local profile={known=true,attack_type='ranged',mode={family='hitscan'}}
    local rec={unit=enemy,alive=true,committed=true,target_me=true,intersects=true,tti=.22,last_seen_t=10}
    local core={_active=true,_threat_cache={[enemy]=rec},trusted_players91={is_trusted_readonly=function()return true end}}
    local mod={_cached_player={player_unit=player},_team_death_fov={rear_clearance=function()return 'ALLOW' end},
        _live_event146=function()end,_aim_priority102={compare_threat=function()end}}
    local pos=setmetatable({x=2,y=0,z=0},{__sub=function(a)return a end})
    local hit=true
    local env=setmetatable({mod=mod,get_mod=function()return core end,_safe_setting=function(_,d)return d end,
        _gameplay_not_hub=function()return true end,_activation_ok=function()return true end,
        _input_service=function()return input end,_input_bool=function(i,k)return i[k]end,
        _read_component=function()return alt end,_weapon_aim_profile=function()return profile end,
        _target_alive=function()return true end,_breed=function()return {},'horde',{} end,
        _unit_pos=function()return pos end,_center_mass_point=function()return pos end,
        Vector3={length=function()return 2 end},Vector3Box=function(v)return v end,_angle=function()return math.pi end,
        _ray_first_hit=function()return hit,nil,nil,'torso' end,_is_center_zone=function()return true end},{__index=_G})
    module('SmartAiming','SmartAimingTargetSelection')(env)
    local function rear() return mod._rear360_revalidate146(pos,pos,10,enemy) end
    assert(rear().rear_risk_tier146==5)
    hit=false;assert(not rear());hit=true
    input.action_one_hold=true;assert(not rear());input.action_one_hold=false
    profile.mode.charged=true;assert(not rear());profile.mode.charged=false
    alt.is_active=false;assert(not rear());alt.is_active=true
    input.action_two_hold=false -- toggle ADS
    rec.intersects=nil;assert(not rear());rec.intersects=true
    rec.tti=2;assert(not rear());rec.tti=.22
    rec.last_seen_t=9;assert(not rear());rec.last_seen_t=10
    assert(rear())
    print('PASS held and toggled ADS, live deadline, visibility, stale threat and manual fire')
    env.mod=core
    env.CFG={DODGE_REQUEST_TTL=.1}
    env._now=function()return 10 end
    env.HEALTH_ALIVE={[enemy]=true}
    module('SmartDefense','SmartDefenseCombatDecisions')[6](env)
    core._sd_dodge_receipt18={unit=player,at=10,epoch=0,threat={unit=enemy}}
    core._dodge_request=true
    core._dodge_request_t=10
    assert(core._sd_automatic_dodge_view57(player) and not core._sd_automatic_dodge_view57({}))
    rec.intersects=false;assert(not core._sd_automatic_dodge_view57(player));rec.intersects=true
    core._dodge_impact_deadline14615=10
    assert(not core._sd_automatic_dodge_view57(player) and not core._sd_dodge_receipt18.edge_fixed)
    print('PASS pre-input dodge ownership, identity and deadline without false acknowledgement')
end
do
    local oldget,oldquat,oldmod=get_mod,Quaternion,math.mod_two_pi
    math.mod_two_pi=function(a)return a%(2*math.pi)end
    Quaternion={inverse=function()return {}end,rotate=function(_,v)return v end}
    local function frame(x,y)return {1,0,0,0,0,1,0,0,0,0,1,0,x,y,0,1}end
    local mats={[.2]=frame(0,1),[.4]=frame(0,2)}
    local reach=module('SmartMelee','SmartMeleeReach').new(function()return mats end)
    local action={kind='sweep',damage_window_start=.2,damage_window_end=.4,action_time_offset=.1,
        sweeps={{matrices_data_location='content/test'}},use_sphere_sweep=true,sphere_radius=.05}
    local template={name='test',actions={cut=action,prepare={kind='windup',total_time=2,
        allowed_chain_actions={heavy_attack={chain_time=.6,action_name='cut'}},
        conditional_state_to_action_input={action_end={input_name='heavy_attack'}}}}}
    assert(reach:contains24(action,template,0,1,0))
    assert(not reach:contains24(action,template,0,1,0,.32))
    assert(reach:contains24(action,template,0,1.8,0,.32))
    local player,enemy,dead={},{},{}
    local fixed=10.05
    local core={_sms={reach20=reach,action_timing={chain_time=function(entry)return entry.chain_time end}},
        smart_time={now=function()return fixed end},_physical_rmb_held=false,_physical_rmb_t=10,
        daemonhost_policy={target_allowed=function()return true end}}
    local feature={is_enabled=function()return true end,get=function(_,key)
        if key=='smart_melee_aim_lmb_only20' then return true end end}
    get_mod=function(name)return name=='SmartCombatCore' and core or feature end
    local point=setmetatable({x=.18,y=1.8,z=0},{__sub=function(a)return a end})
    local wa={template_name='test',current_action_name='cut',start_t=10,action_context_id=7,time_scale=1}
    local swing={sweep_state='before_damage_window',sweep_aborted_t=0}
    local data={weapon_action=wa,action_sweep=swing,inventory={wielded_slot='slot_primary'},first_person={position={},rotation={}}}
    local mod={}
    local env={mod=mod,_read_component=function(_,name)return data[name]end,
        _smartdefense_busy=function()return false end,_companion_owns_view=function()return false end,
        _is_enemy_unit146=function()return true end,_health_alive=function(v)return v~=dead end,
        _breed=function()return {},'horde',{} end,_center_mass_point=function()return point end,
        _angle=function()return .1 end,_nearby_enemy_units146=function()return {dead,enemy}end,
        _ray_first_hit=function()return true,nil,point,'torso'end,_is_blocking_shield_zone=function()return false end,
        _angle_delta=function(a,b)return b-a end}
    module('SmartAiming','SmartAimingMeleeAssist')(env)
    module('SmartAiming','SmartAimingMeleeSweep')(env)
    local function tier(angle,urgent)
        return env._melee_rank_value14627({error=angle,distance=1.5,in_range=true,
            turn360_authorized143=true,imminent=urgent})
    end
    assert(tier(.05,false)<tier(math.pi,false) and tier(math.pi,true)<tier(.05,false))
    local owner={primary=true,template=template,slot='slot_primary',name='cut',started=10,id=7}
    local function turn()
        local o={_orientation={yaw=1,pitch=0}}
        mod._melee_sweep43:contact142(o,player,owner,{}, {},.01,10,{yaw=1})
        return math.abs(o._orientation.yaw-1)
    end
    assert(turn()>0 and turn()<=.010001)
    core._dodge_request=true;assert(turn()==0);core._dodge_request=false
    mod._last_final_yaw=.7;mod._last_final_pitch=0;assert(turn()==0);mod._last_final_yaw=nil
    wa.action_context_id=8;assert(turn()==0);wa.action_context_id=7
    fixed=10.2;swing.sweep_state='during_damage_window'
    owner.automatic=true;owner.target=dead;assert(turn()>0)
    local other={}
    env._nearby_enemy_units146=function()return {other,enemy}end
    assert(turn()>0 and mod._melee_sweep43.contact_focus143.target==enemy)
    env._health_alive=function(v)return v==other end
    assert(turn()>0 and mod._melee_sweep43.contact_focus143.target==other)
    point.x=0;assert(turn()==0);point.x=.18
    swing.sweep_aborted_t=10.1;assert(turn()==0);swing.sweep_aborted_t=0
    fixed=10.31;assert(turn()==0) -- offset has already closed the window
    owner.automatic=false;owner.name='prepare';wa.current_action_name='prepare';core._physical_lmb_held=true
    assert(turn()==0);fixed=10.7;assert(turn()>0)
    core._physical_lmb_held=false;assert(turn()==0)
    get_mod,Quaternion,math.mod_two_pi=oldget,oldquat,oldmod
    print('PASS manual and automatic contact, remaining volume, heavy opening, retarget, manual and dodge vetoes')
end
do
    local sms={_lifecycle_stat146={},_lifecycle_finite146=function(n)
        if type(n)=='number' and n==n and math.abs(n)<math.huge then return n end end}
    local env=setmetatable({mod={_sms=sms},require=function()return {}end,CFG={SMART_MELEE_SOLVER_MIN_STEP=.01}},{__index=_G})
    local hitzone='scripts/utilities/attack/hit_zone'
    local old=package.loaded[hitzone]
    package.loaded[hitzone]={}
    sms.action_timing=module('SmartMelee','SmartMeleeActionTiming')
    package.loaded[hitzone]=old
    for _,m in ipairs({'SpecialSemantics','NativeActionGraph','NativeChainRouting'}) do
        module('SmartMelee','SmartMelee'..m)(env)
    end
    local function eq(a,b)assert(a and math.abs(a-b)<.00001,tostring(a)..' expected '..b)end
    local from={kind='sweep',damage_window_start=.2,damage_window_end=.6,total_time=2}
    local setup={kind='activate_special',activation_time=.3,total_time=1,scale=2}
    local swing={kind='sweep',damage_window_start=.4,action_time_offset=.1,damage_window_end=.6,total_time=2,scale=.5}
    local template={actions={from=from,setup=setup,swing=swing}}
    local ws={melee=true,template=template,action_name='from',time_scale=1}
    local ctx={fixed_identity25=true,root_exact_elapsed24=.4,fixed_step27=.05,weapon_template=template,
        timing_handler18={_weapon_extension={},_buff_extension={},stats={},calculate=function(_,a)return a.scale end},
        status={unit={},distance=2,reachable=true},reticle_checked=true,reticle_hit_zone='torso',now=1}
    local path={{from='from',to='setup',key='special_action',raw='weapon_extra_pressed',value=true,
        native_link={action_name='setup',chain_time=.1}},
        {from='setup',to='swing',raw='action_one_hold',value=true,minimum_hold=.1,
        native_link={action_name='swing',chain_time={action_one_hold=.4,default=.9}}}}
    -- .30 to leave the existing sweep, .35 to observe activation, .10 raw hold, .60 to contact.
    eq(sms.route_contact142(ws,ctx,path),1.35)
    eq(sms.event_delay142({kind='push',damage_time=.2},2),.2)
    eq(sms.event_delay142({kind='weapon_shout',shout_at_time=.55},2),.55)
    eq(sms.edge_time({prep_time=0},swing,ctx,0),.6)
    assert(sms.edge_time({prep_time=0},{kind='sweep'},ctx,0)==math.huge)
    swing.scale=2;ctx.action_scales18=nil
    eq(sms.route_contact142(ws,ctx,path),.9)
    ctx.runtime_special_active=true;assert(not sms.route_contact142(ws,ctx,path));ctx.runtime_special_active=false
    ctx.fixed_identity25=false;assert(not sms.route_contact142(ws,ctx,path));ctx.fixed_identity25=true
    sms.native_chain_special_routes_next4=function()return {swing=path} end
    sms.verified_sweep_reach146=function()return 2.1 end
    sms.attack_utility=function()return 20,{direct=true} end
    ctx.imminent_tti=1.2;ctx.defense_plan_response_time146=.15
    eq(sms.chain_tactical_candidate146(ws,ctx).estimated_first_hit,.9)
    ctx.imminent_tti=1;assert(not sms.chain_tactical_candidate146(ws,ctx))
    ctx.imminent_tti=nil;ctx.defense_requested146=true;assert(not sms.chain_tactical_candidate146(ws,ctx))
    ctx.defense_requested146=false;ctx.timing_handler18=nil;assert(not sms.chain_tactical_candidate146(ws,ctx))
    print('PASS scaled multi-action routes, release time, prior sweep, cooldown state and defense deadline')
end
do
    local prev=math.index_wrapper
    local src=assert(io.open(arg[2]..'/scripts/foundation/utilities/math.lua'))
    assert(load(assert(src:read('*a'):match('(math%.index_wrapper = function.-\nend)'))))()
    src:close()
    local ctx={unit={},player={}}
    local item={item={}}
    local ext={_action_handler={},_weapons={slot_secondary=item}}
    local action={current_action_name='aim',start_t=1,action_context_id=8}
    local data={weapon_action=action,slot_secondary={special_active=false},
        inventory={wielded_slot='slot_secondary'},action_reload={has_refilled_ammunition=false}}
    function data:read_component(k)return self[k]end
    local ws={ranged=true,slot='slot_secondary',slot_component=data.slot_secondary,action=action,
        weapon_extension19=ext,template={action_inputs={special_action={buffer_time=.2}}},clock_generation=1,
        action_simulation_generation=1,action_start_t=1,action_context_id146=8,action_name='aim'}
    local mod={smart_time={generation=function()return 1 end,simulation_generation=function()return 1 end},
        _native_action_context_max39=function()return 8 end,_sd_bump=function()end,_smart_feature_enabled=function()return true end}
    local env=setmetatable({mod=mod,_unit_data=function()return data end,_fixed_step=function()return .05 end,
        _opt=function(_,d)return d end,ScriptUnit={has_extension=function()return ext end}},{__index=_G})
    module('SmartMelee','SmartMeleeRangedUtility')(env)
    local function blocked(t)return mod._sd_ranged_special_blocks_primary30(ctx.unit,t)end
    mod._sd_shotgun_injected135(ctx,ws,2,{},'load')
    assert(blocked(2.1))
    action.current_action_name='load';action.start_t=2;action.action_context_id=1;action.used_input='weapon_extra_pressed'
    ws.action_name='load';ws.action_start_t=2;ws.action_context_id146=1;ws.action_used_input146=action.used_input
    mod._sd_shotgun_observe135(ctx,ws,2.1,false,false)
    assert(blocked(3) and mod._shotgun_special_tx135.state=='loading')
    ext._weapons.slot_secondary={item={}};assert(not blocked(3));ext._weapons.slot_secondary=item
    data.action_reload.has_refilled_ammunition=true
    data.slot_secondary.special_active=true
    mod._sd_shotgun_observe135(ctx,ws,3,false,false)
    assert(not blocked(3) and mod._shotgun_special_tx135.state=='loaded')
    data.slot_secondary.special_active=false
    mod._sd_shotgun_observe135(ctx,ws,4,false,false)
    assert(not mod._shotgun_special_tx135)
    mod._sd_shotgun_injected135(ctx,ws,5,{},'load')
    mod._sd_shotgun_observe135(ctx,ws,6,false,false)
    assert(not blocked(6) and mod._shotgun_special_tx135.state=='unknown')
    ws.action_name='aim';ws.action_start_t=6;ws.action_context_id146=2
    mod._sd_shotgun_observe135(ctx,ws,6.1,false,false)
    assert(not mod._shotgun_special_tx135)
    math.index_wrapper=prev
    print('PASS shell loader admission, context wrap, item replacement, refill and unresolved outcome')
end

do
    local mod={io_dofile=function(_,path)
        return {VERSION="NEXT16",new=function()return {} end}
    end}
    local env=setmetatable({mod=mod},{__index=_G})
    module("SmartMelee","SmartMeleeWeaponCatalog")(env)
    module("SmartMelee","SmartMeleeThreatContext")(env)
    local sms=mod._sms
    local engine=module("SmartMelee","SmartMeleeDecisionEngine")
    local native=assert(io.open(arg[2].."/scripts/settings/equipment/weapon_templates/ogryn_power_mauls/settings_templates/ogryn_power_maul_damage_profile_templates.lua"))
    local src=native:read("*a")
    native:close()
    for _,kind in ipairs({"light_tank","heavy_tank","light_smiter","heavy_smiter"}) do
        local changes=assert(src:match("overrides.powermaul_2h_"..kind.."_active_m2 = (%b{})"))
        for _,k in ipairs({"attack","impact"}) do
            assert(changes:match('"cleave_distribution",%s*"'..k..'",%s*math.huge'))
        end
    end
    local p={cleave_distribution={attack=math.huge,impact=math.huge},power_distribution={attack=5,impact=2}}
    local f=sms.profile_features(p,"armored")
    f.direct=true; f.reach=3; f.aoe=0
    sms.action_features=function()return f end
    sms.phase_comparison_unknown22=function()return false end
    local action={kind="sweep",damage_window_start=.3}
    local ctx={cluster=2,targets={{unit={},distance=1,hp=100},{unit={},distance=1.5,hp=30,bearing=.95}}}
    local score=sms.attack_utility(action,true,ctx)
    assert(score>0 and score<math.huge and p.cleave_distribution.attack==math.huge)
    local function project()
        return engine.project(action,"action_heavy_1",true,ctx,{features=sms.action_features,
            damage=function(_,_,_,_,opts)return 80/opts.target_index end})
    end
    assert(project().evaluated_targets==2 and project().target_damage[2]<=30)
    ctx.targets[2].visible=false;assert(project().evaluated_targets==1)
    ctx.targets[2].visible=true;ctx.targets[2].shield=true;assert(project().evaluated_targets==1)
    ctx.targets[2].shield=false;ctx.targets[2].unit=ctx.targets[1].unit;assert(project().evaluated_targets==1)
    print("PASS unlimited native cleave, finite group utility and distinct visible victims")
end

do
    local mod={io_dofile=function()return {VERSION="NEXT16",new=function()return {} end}end}
    module("SmartMelee","SmartMeleeWeaponCatalog")(setmetatable({mod=mod},{__index=_G}))
    local features=mod._sms.profile_features
    local file=assert(io.open(arg[2].."/scripts/settings/damage/damage_profile_settings.lua"))
    local src=file:read("*a")
    file:close()
    local function lerp(key)
        local range=assert(src:match("\n%s*"..key.." = (%b{})"))
        return assert(load("return "..range,"damage range","t",{}))()
    end
    local first={power_distribution={attack=12,impact=3},armor_damage_modifier={attack={
        armored=lerp("lerp_0_75"),super_armor=0}}}
    local p={power_distribution={attack=4,impact=1},armor_damage_modifier={attack={armored=.2,unarmored=1}},
        targets={first,default_target={armor_damage_modifier={attack={armored=.15}}}}}
    local f=features(p,"armored")
    assert(f.attack==12 and f.impact==3 and f.armor==.75)
    first.armor_damage_modifier.attack.armored=lerp("lerp_0_6")
    assert(math.abs(features(p,"armored").armor-.6)<1e-8)
    assert(features(p,"super_armor").armor==0 and features(p,"unarmored").armor==1)
    p.targets[1]=nil
    assert(features(p,"armored").armor==.15 and features(p,"armored").attack==4)
    print("PASS first victim power, Mk armor override, zero, profile and default target fallback")
end

do
    local prev=HEALTH_ALIVE
    local unit,first,other,weapon={},{},{},{}
    HEALTH_ALIVE={[first]=true}
    local mod={_sms={same_owned_windup138=function()return true end}}
    local env=setmetatable({mod=mod},{__index=_G})
    module('SmartMelee','SmartMeleeTargetGeometry')(env)
    module('SmartMelee','SmartMeleeTrigger')(env)
    local trig=mod._melee_trigger23
    local ctx={unit=unit}
    local ws={template=weapon,action_name='windup',action_start_t=2,action_context_id146=4,clock_generation=2,slot='slot_primary'}
    local old={source_action22='windup',source_context_id22=4,source_start_t22=2,clock_generation22=2,
        source_at22=2.5,source_generation22=14,source_player22=unit,template22=weapon,source_slot22=ws.slot,
        unit=first,source_unit22=first,source_domain22='main',epoch22=0}
    trig.previous={owned=true,at=2.6,status=old,template=weapon,owner=unit,request_id22=1}
    local lock={target19=first,kind='heavy',edge={},request21={request_id21=1,input_source23='melee_trigger'}}
    local rival={unit=other}
    local function pick(t)return trig:windup_target143(ctx,ws,t,rival,lock)end
    assert(pick(2.61)==old and pick(2.69)==rival)
    lock.request21.request_id21=2;assert(pick(2.61)==rival);lock.request21.request_id21=1
    ws.action_context_id146=5;assert(pick(2.61)==rival);ws.action_context_id146=4
    HEALTH_ALIVE[first]=false;assert(pick(2.61)==rival)
    trig.reason='committed-target-changed'
    trig.enabled=function()return true end;trig.busy=function()return false end
    mod._smart_melee_charge_lock=lock
    assert(not trig:cancel_if_owned(ctx,ws,2.61,{known137=true,lmb=false,lmb_hold=false,lmb_release=false,
        rmb=false,rmb_pressed=false,special=false,special_hold=false,special_release=false,hard=false},{},{},1))
    HEALTH_ALIVE=prev
    print('PASS windup target proposal, sensor age, request and context loss, no block on target change')
end
do
    local cycle=module("SmartAiming","SmartFireCycle")
    local ranges=module("SmartAiming","SmartNativeRange")
    local router=module("SmartAiming","SmartTriggerRouter")
    local placeholder={}
    setmetatable(placeholder,{__index=function()return placeholder end,__call=function()return {}end})
    local env={settings=function(_,t)return t end,math=math,table={add_missing=function()end},require=function()return placeholder end}
    local beams=assert(loadfile(arg[2].."/scripts/settings/projectile/beam_templates.lua","t",env))()
    env.require=function(path)return path=="scripts/settings/projectile/beam_templates" and beams or placeholder end
    local f=assert(io.open(arg[2].."/scripts/settings/equipment/weapon_templates/melta_guns/meltagun_p1_m1.lua"))
    local src=f:read("*a"):gsub("^\239\187\191","")
    f:close()
    local wt=assert(load(assert(src:match("^(.-)weapon_template.anim_state_machine_3p")).." return weapon_template","@melta","t",env))()
    wt.name="meltagun_p1_m1"
    for _,length in ipairs({"short","long"}) do
        local charge="action_charge_"..length
        local name="action_shoot_"..length.."_beam"
        local key=wt.actions[charge].start_input
        local function validate(input,root)return input==key,root end
        local a,n=cycle.resolve(wt,"none",validate,{alternate_active=length=="long"})
        assert(n==name and a==wt.actions[name])
        assert(cycle.resolve(wt,charge)==a and cycle.resolve(wt,name)==a)
        assert(not cycle.resolve(wt,"action_shoot_braced_winddown",validate))
        assert(not cycle.resolve(wt,"none",function()return true,"wrong" end))
        local rate={auto_fire_time=.025}
        local wp={mode=cycle.describe(a,rate),damage_action_name=name}
        assert(wp.mode.family=="beam" and wp.mode.cadence=="pulse" and not cycle.continuous(a,rate))
        assert(ranges.plan(wp,55,true).search==20 and ranges.plan(wp,10,false).search==10)
        assert(router.route(true,wp,false)=="off" and router.route(true,wp,true)=="off")
        local wa={template_name=wt.name,current_action_name=name,start_t=10}
        local shot={fire_state="waiting_to_shoot",num_shots_fired=1,fire_last_t=10}
        local data={action_shoot=shot,weapon_action=wa,slot_secondary={}}
        local function yes()return true end
        local gate=module("SmartAiming","SmartAimingFireGate").new{
            is_ranged=yes,alive=yes,read_component=function(u,c)return u[c] end,
            current_weapon_template=function()return wt end,max_ammo_in_clips=function()return 3 end,
            current_ammo_in_clips=function()return 0 end}
        assert(gate(data,wt.name) and not gate(data,"other"))
        shot.fire_state="shot";assert(not gate(data))
        shot.fire_state="waiting_to_shoot";shot.num_shots_fired=0;assert(not gate(data))
        shot.num_shots_fired=1;wa.start_t=11;assert(not gate(data))
        wa.start_t=10;wa.current_action_name=charge;assert(not gate(data))
        wa.current_action_name=name;a.only_consume_ammo_on_first_shot=false;assert(not gate(data))
        a.only_consume_ammo_on_first_shot=true;assert(gate(data))
        local edge=wt.actions[charge].allowed_chain_actions.charged_enough
        edge.action_name="wrong";assert(not cycle.resolve(wt,charge));edge.action_name=name
    end
    print("PASS both Melta charge roots, automatic beams, 20m limit and no repeat injection")
end
do
    local env=setmetatable({mod={_sms={}},require=function()return {}end,CFG={},TWO_PI=2*math.pi},{__index=_G})
    module("SmartDefense","SmartDefenseCombatDecisions")[4](env)
    local push={kind="push",block_duration=.35,damage_time=.2,push_radius=2,outer_push_rad=1}
    env._push_action_settings=function() return push,"action_push",{wait=.15,action_name="action_push"} end
    for _,scale in ipairs({.5,1,2}) do
        local timing=env._push_timing({time_scale=scale})
        assert(timing.start_wait==.15 and timing.damage_time==.2 and timing.block_duration==.35)
    end
    push.damage_time=nil
    assert(env._push_timing({time_scale=2}).damage_time==0)
    print("PASS Defense push damage and guard clocks independent of prior swing speed")
end
