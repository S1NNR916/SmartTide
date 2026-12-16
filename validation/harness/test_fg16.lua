-- Focused production coordinator contract test. Native input schema is from
-- pinned generator; native admission and equipment change are controlled
-- boundary observations, not actual grenade emission or a full native route.
local root,hroot,native,scenario=arg[1],arg[2],arg[3],arg[4]
local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local base=root..'/mods/SmartAbilities/scripts/mods/SmartAbilities/'
local code=read(base..'SmartAbilitiesActionCoordinator.lua')
local spec=read(native..'/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua')
local function balanced(label)
 local x=assert(spec:match(label..' = (%b{})'))
 return assert(load('return '..x))()
end
local tpl={name='frag_grenade',actions={action_aim={stop_input=assert(assert(spec:match('action_aim = (%b{})')):match('stop_input = "([^"]+)"'))}},action_inputs={block_cancel=balanced('block_cancel')}}
local Input=assert(loadfile(base..'SmartAbilitiesInputCommit.lua'))()
local function finite(x)return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge end
if scenario=='fg18_full_zealot_grenade_ability_zealot_throwing_knives' then
 local ranged=assert(loadfile(hroot..'/test_native_ranged143.lua'))('knife')
 local f=ranged.fixture('autogun_p1_m1')
 local knife=assert(f.knife)
 local action='grenade_ability_zealot_throwing_knives'
 local id,kind,raw='zealot_throwing_knives','grenade_ability','grenade_ability_pressed'
 local P=assert(loadfile(base..'SmartAbilitiesPolicy.lua'))()
 local core=root..'/mods/SmartCombatCore/scripts/mods/SmartCombatCore/'
 local compatibility=assert(loadfile(core..'SmartCombatAbilityCompatibility.lua'))().new({[id]=knife.definition},{})
 local tx={unit=f.player,target=f.target,def=P.registry[id],id=id,input_epoch24=1}
 local mod={_sa_tx=tx,_sa_look_seq=1,_intent_epoch=1,_active=true,
  smart_api={ability_compatibility=function()return compatibility end}}
 local lookup={[raw]=1}
 local cache={{false}}
 local function noop()end
 local point={x=0,y=10,z=.9}
 local vec_mt={__add=function(a,b)return {x=a.x+b.x,y=a.y+b.y,z=a.z+b.z}end}
 local deps=setmetatable({mod=mod,P=P,Input144=Input,finite=finite,n=function(v,d)return finite(v) and v or d end,
  native_now_next21=f.now,PV=assert(loadfile(base..'SmartAbilitiesPenanceView.lua'))(),
  Quaternion={yaw=function(r)return r.yaw end,pitch=function(r)return r.pitch end},
  Vector3=function(x,y,z)return {x=x,y=y,z=z} end,xyz=function(v)return v end,
  GrenadeTurn14621={pitch_reachable=function()return true end},
  smartpet_camera_busy=function()return false end,busy=function()return false end,defense=function()return false end,
  option=function(_,value)return value end,world=function()return {}end,los=function()return true end,
  pos=function(u)assert(u==tx.target);return setmetatable(point,vec_mt)end,
  comp=function(_,name)if name=='weapon_action' then return f.wa elseif name=='shooting_status' then return knife.status end end,
  ext=function(_,name)if name=='weapon_system' then return f.ext elseif name=='ability_system' then return knife.ability end end,
  call=function(object,method,...)return object[method](object,...)end,
  native_component_field=function(object,key)return object and object[key]end,
  h={now=f.now,camera=function()return {x=0,y=0,z=1.8},nil,{yaw=0,pitch=0} end,
   cache_get=function(c,l,k,i)return c[l[k]][i]end,
   cache_set=function(c,l,k,i,value)c[l[k]][i]=value;return true end},
  finish=function(_,out)error(out.why..': '..tostring(tx._sa_admission_reason24))end,
  bridge_observe146=noop,effect73_open=noop,bridge_emit146=noop,
  ability_reach143=noop,bump=noop,ability_61=noop},{__index=_G})
 local function bind(first,last,returned)
  local a=assert(code:find(first,1,true))
  local b=assert(code:find(last,a+1,true))
  return assert(load(code:sub(a,b-1)..'\nreturn '..returned,'@production-knife-route','t',deps))()
 end
 deps.native_admission24=bind('    local function native_admission24(', '    local function input(', 'native_admission24')
 deps.capture_native24=bind('    local function capture_native24(', '    local function ordinary_native_started24(', 'capture_native24')
 local started=bind('    local function quick_native_started24(', '    local function effect73_open(', 'quick_native_started24')
 local release,track,new_view=bind('    local function knife_release18(', '    mod:hook_safe("DefaultPlayerOrientation", "pre_update"', 'knife_release18,track_knife18,knife_view18')
 local camera_tick
 function mod:hook_safe(class,method,fn)
  assert(class=='DefaultPlayerOrientation' and method=='pre_update' and not camera_tick)
  camera_tick=fn
 end
 deps.track_knife18=track
 bind('    mod:hook_safe("DefaultPlayerOrientation", "pre_update"', '    local function next_penance_aim(', 'true')
 local function weapon()
  return {slot=f.wa.slot_name,template=f.template,action_name=f.wa.current_action_name,
   action_start_t=f.wa.start_t,action_context_id146=f.wa.action_context_id}
 end
 local runtime=assert(loadfile(base..'SmartAbilitiesInputRuntime.lua'))().bind(deps)
 local ctx={unit=f.player}
 local a={id24=id,pool=kind,max_charges=knife.definition.max_charges}
 assert(f.ext:action_input_is_currently_valid('weapon_action','wield',raw,f.now()),'native knife activation unavailable')
 runtime(tx,{owns=true,inputs={[raw]=true}},{smart_g_fov_dot=.996},ctx,weapon(),cache,lookup,1,f.now(),
  false,false,a,'start',nil,false,nil,false)
 assert(cache[1][1] and tx._sa_admission24=='ACCEPTED' and tx._sa_input_issued,'production G commit missing')
 f.step({[raw]=cache[1][1]})
 local w=weapon()
 assert(w.action_name==action and f.wa.used_input==raw and started(tx,w,f.now()),'native knife admission missing')
 local old_slot=f.wa.slot_name
 mod._sa_view=assert(new_view(tx,ctx,w))
 local orientation={yaw=0,pitch=0}
 local controller={_orientation=orientation}
 local followed,no_early,settled,terminal=false,true,nil,nil
 local initial_charges=knife.ability:remaining_ability_charges(kind)
 for _=1,80 do
  f.step({})
  if not settled then
   point.x=.5
   camera_tick(controller)
   local active=mod._sa_view~=nil
   followed=followed or active and math.abs(orientation.yaw)>.01
   if not active then settled=f.now() end
   if not knife.dispatch_t then no_early=no_early and active end
  end
  for _,event in ipairs(f.finished)do
   if event.action==action and event.context==w.action_context_id146 and event.start==w.action_start_t then terminal=event end
  end
  if terminal and f.wa.current_action_name=='none' then break end
 end
 local charges=knife.ability:remaining_ability_charges(kind)
 local depleted=compatibility:can_start(id,kind,knife.ability,f.ext,f.now())==false
 local release_receipt=release(tx._sa_native_stamp24,knife.status,w.action_start_t,f.now())
 local delay=settled and knife.dispatch_t and settled-knife.dispatch_t
 local ok=followed and no_early and release_receipt and f.shots()==1 and knife.context==w.action_context_id146
  and delay and delay>=0 and delay<=1/60+1e-6 and initial_charges==1 and charges==0 and depleted
  and terminal and terminal.reason=='action_complete' and f.wa.slot_name==old_slot
  and mod._sa_view==nil and tx._knife_view_finished18==true
 print(scenario..'|'..(ok and 'PASS' or 'FAIL')
  ..'|scope=PINNED_NATIVE_LUA_CONTROLLED_ENGINE_BOUNDARIES; admitted=true; native_context='..w.action_context_id146
  ..'; aim_followed='..tostring(followed)..'; no_early_yield='..tostring(no_early)
  ..'; release_receipt='..tostring(release_receipt)..'; release_to_view_settlement_s='..tostring(delay)
  ..'; native_dispatches='..f.shots()..'; charges='..initial_charges..'->'..charges
  ..'; exhausted_admission_denied='..tostring(depleted)..'; terminal='..tostring(terminal and terminal.reason)
  ..'; equipment_slot='..tostring(f.wa.slot_name)..'; hit_or_damage=UNOBSERVED')
 return
end
if scenario=='fg18_full_adamant_combat_ability_adamant_stance' then
 local ranged=assert(loadfile(hroot..'/test_native_ranged143.lua'))('stance')
 local f=ranged.fixture('autogun_p1_m1')
 local stance=assert(f.stance)
 local id,kind,lane,raw='adamant_stance','combat_ability','combat_ability_action','combat_ability_pressed'
 local P=assert(loadfile(base..'SmartAbilitiesPolicy.lua'))()
 local PV=assert(loadfile(base..'SmartAbilitiesPenanceView.lua'))()
 local core=root..'/mods/SmartCombatCore/scripts/mods/SmartCombatCore/'
 local compatibility=assert(loadfile(core..'SmartCombatAbilityCompatibility.lua'))().new(
  {[id]=stance.definition},{[id]=stance.template})
 local observation={valid=true,schema_ok=true,ready=true,opportunity=true,geometry_ok=true,
  now=f.now(),unit=f.player,signature=id,weapon_slot=f.wa.slot_name}
 local plan={id=id,def=P.registry[id],pool=kind,
  charges_before=stance.ability:remaining_ability_charges(kind),
  resource_before=stance.ability:remaining_ability_resource(kind)}
 local tx=assert(P.begin(plan,observation))
 local mod={_sa_tx=tx,_active=true,smart_api={ability_compatibility=function()return compatibility end}}
 local lookup={[raw]=1}
 local cache={{false}}
 local completion,camera_tick
 local function noop()end
 local deps=setmetatable({mod=mod,P=P,Input144=Input,PV=PV,finite=finite,native_now_next21=f.now,
  AbilityTemplates24={[id]=stance.template},
  comp=function(_,name)if name==lane then return stance.component end end,
  ext=function(_,name)if name=='ability_system' then return stance.ability elseif name=='weapon_system' then return f.ext end end,
  call=function(object,method,...)return object[method](object,...)end,
  native_component_field=function(object,key)return object and object[key]end,
  h={cache_get=function(c,l,k,i)return c[l[k]][i]end,
   cache_set=function(c,l,k,i,value)c[l[k]][i]=value;return true end},
  finish=function(_,out)completion=out end,grenade_cancel25=noop,
  bridge_observe146=noop,effect73_open=noop,bridge_emit146=noop,
  ability_reach143=noop,bump=noop,ability_61=noop},{__index=_G})
 local function bind(first,last,returned)
  local a=assert(code:find(first,1,true))
  local b=assert(code:find(last,a+1,true))
  return assert(load(code:sub(a,b-1)..'\nreturn '..returned,'@production-stance-route','t',deps))()
 end
 deps.native_admission24=bind('    local function native_admission24(', '    local function input(', 'native_admission24')
 deps.capture_native24=bind('    local function capture_native24(', '    local function ordinary_native_started24(', 'capture_native24')
 local observed=bind('    local function ordinary_native_started24(', '    local function quick_native_started24(', 'ordinary_native_started24')
 function mod:hook_safe(class,method,fn)
  assert(class=='DefaultPlayerOrientation' and method=='pre_update' and not camera_tick)
  camera_tick=fn
 end
 bind('    mod:hook_safe("DefaultPlayerOrientation", "pre_update"', '    local function next_penance_aim(', 'true')

 local runtime=assert(loadfile(base..'SmartAbilitiesInputRuntime.lua'))().bind(deps)
 local a={id24=id,pool=kind,max_charges=stance.definition.max_charges,native_template24=id}
 local function apply(active,out)
  cache[1][1]=false
  runtime(active,out,observation,{unit=f.player},{},cache,lookup,1,f.now(),
   false,false,a,'start',nil,false,nil,false)
  return cache[1][1]
 end
 local component=stance.component
 local initial_context=component.action_context_id
 local weapon_slot=stance.inventory.wielded_slot
 assert(stance.ability:action_input_is_currently_valid(lane,'stance_pressed',raw,f.now()),'native stance activation unavailable')
 local pressed=apply(tx,P.step(tx,observation))
 assert(pressed and tx._sa_admission24=='ACCEPTED' and tx._sa_input_issued,
  'production F commit missing: '..tostring(tx._sa_admission_reason24 or completion and completion.why))
 f.step({[raw]=pressed})
 local native_context=component.action_context_id
 local start_t=component.start_t
 local orientation={yaw=.4,pitch=.2}
 local controller={_orientation=orientation}
 local camera_free=not PV.eligible({penance_id='test',target=f.target,def=plan.def},true)
 local repeated,settled_after_native=0,false
 for _=1,75 do
  camera_tick(controller)
  camera_free=camera_free and mod._sa_view==nil and orientation.yaw==.4 and orientation.pitch==.2
  a.action_template24=component.template_name
  a.action_name24=component.current_action_name
  a.previous_action24=component.previous_action_name
  a.action_start24=component.start_t
  a.action_context24=component.action_context_id
  a.action_end24=component.end_t
  a.action_scale24=component.time_scale
  observation.now=f.now()
  observation.native_busy=component.current_action_name~='none'
  observation.action_observed,observation.owned_native_terminal18=observed(tx,a,f.now())
  observation.confirmed_activation18=observation.owned_native_terminal18
  observation.resource_spent=stance.ability:remaining_ability_resource(kind)<plan.resource_before
  local out=P.step(tx,observation)
  if apply(tx,out) then repeated=repeated+1 end
  if completion then
   settled_after_native=observation.owned_native_terminal18==true and observation.resource_spent==true
   break
  end
  f.step({})
 end
 local receipts=stance.observation
 local start,terminal,pulse=receipts.starts[1],receipts.terminals[1],receipts.pulses[1]
 local charges=stance.ability:remaining_ability_charges(kind)
 local resource=stance.ability:remaining_ability_resource(kind)
 local settled=completion and completion.completed and completion.why=='native-observed' and not completion.restore
 local depleted=compatibility:can_start(id,kind,stance.ability,f.ext,f.now())==false
 local retry=assert(P.begin(plan,observation))
 local denied=not apply(retry,P.step(retry,observation)) and retry._sa_admission24=='DENIED'
 f.step({[raw]=cache[1][1]})
 local ok=settled and settled_after_native and native_context~=initial_context and component.current_action_name=='none'
  and start and start.context==native_context and start.t==start_t and start.raw==raw
  and terminal and terminal.context==native_context and terminal.reason=='action_complete'
  and pulse and pulse.name==stance.definition.ability_template_tweak_data.buff_to_add
  and pulse.context==native_context and pulse.t==start_t
  and #receipts.starts==1 and #receipts.terminals==1 and #receipts.pulses==1
  and #receipts.toughness==1 and receipts.toughness[1]=='ability_stance'
  and plan.charges_before==1 and charges==0 and resource==0 and depleted and denied
  and camera_free and repeated==0 and stance.inventory.wielded_slot==weapon_slot and f.wa.slot_name==weapon_slot
 print(scenario..'|'..(ok and 'PASS' or 'FAIL')
  ..'|scope=PINNED_NATIVE_LUA_CONTROLLED_ENGINE_BOUNDARIES; native_context='..tostring(native_context)
  ..'; activations='..#receipts.starts..'; charges='..plan.charges_before..'->'..charges
  ..'; resource='..plan.resource_before..'->'..resource..'; buff_dispatch='..tostring(pulse and pulse.name)
  ..'; toughness_dispatches='..#receipts.toughness..'; exhausted_admission_denied='..tostring(depleted and denied)
  ..'; native_terminal='..tostring(terminal and terminal.reason)..'; coordinator_settled='..tostring(settled_after_native)
  ..'; camera_lease_absent='..tostring(camera_free)..'; repeated_edges='..repeated..'; equipment_slot='..weapon_slot)
 return
end
local function grenade_aim_source()
 local start=assert(code:find('    local function grenade_aim_owned18(',1,true))
 local stop=assert(code:find('    local function grenade_continuation_anchor18(',start,true))
 return code:sub(start,stop-1)
end
if scenario=='fg18_grenade_admitted_location' then
 local start=assert(code:find('    local function grenade_continuation_anchor18(',1,true))
 local stop=assert(code:find('    local function projectile(',start,true))
 local aoe=assert(loadfile(base..'SmartAbilitiesAoE.lua'))()
 local anchor=assert(load(grenade_aim_source()..code:sub(start,stop-1)..'\nreturn grenade_continuation_anchor18',
  '@production-committed-location','t',setmetatable({AoE116=aoe,finite=finite},{__index=_G})))()
 local tx={phase='aim',anchor={x=1,y=4,z=0},throw_mode='overhand',def={kind='frag',weapon='frag_grenade'}}
 local ws={slot='slot_grenade_ability',template={name='frag_grenade'},action_name='action_aim',action_start_t=10,action_context_id146=7}
 local preflight=not anchor(tx,ws,10)
 tx._sa_grenade_aim18={fixed=9.9,context=6}
 local valid=anchor(tx,ws,10)==tx.anchor
 ws.action_context_id146=6
 local rejected_context=not anchor(tx,ws,10)
 ws.action_context_id146=7
 tx.penance_id='different-objective'
 local rejected_target_only=not anchor(tx,ws,10)
 print(scenario..'|'..(preflight and valid and rejected_context and rejected_target_only and 'PASS' or 'FAIL')
  ..'|scope=COORDINATOR_CONTINUATION_LOCATION_BOUNDARY; native_dispatch=NOT_EXECUTED')
 return
end
if scenario=='fg18_knife_native_release_tracking' then
 local now=10
 local player,target={},{}
 local tx={unit=player,target=target,input_epoch24=3,def={kind='item_quick'}}
 local action={current_action_name='grenade_ability_zealot_throwing_knives',start_t=10,action_context_id=7}
 local status={num_shots=4,shooting_end_time=9.9}
 local orientation={yaw=0,pitch=0}
 local mod={_sa_tx=tx,_sa_look_seq=1,_intent_epoch=3}
 local coords={x=0,y=10,z=0}
 local mt={__add=function(a,b)return {x=a.x+b.x,y=a.y+b.y,z=a.z+b.z}end}
 local pv=assert(loadfile(base..'SmartAbilitiesPenanceView.lua'))()
 local clear,defending=true,false
 local own=setmetatable({mod=mod,finite=finite,native_component_field=function(obj,k)return obj[k]end,
  comp=function(unit,k)assert(unit==player);return k=='weapon_action' and action or status end,
  native_now_next21=function()return now end,PV=pv,GrenadeTurn14621={pitch_reachable=function()return true end},
  Vector3=function(x,y,z)return {x=x,y=y,z=z} end,xyz=function(v)return v end,
  smartpet_camera_busy=function()return false end,busy=function()return false end,option=function(_,v)return v end,
  defense=function()return defending end,
  h={camera=function()return {x=0,y=0,z=.9},nil,{yaw=0,pitch=0} end},
  Quaternion={yaw=function(r)return r.yaw end,pitch=function(r)return r.pitch end},
  n=function(v,fallback)return finite(v) and v or fallback end,
  pos=function(unit)assert(unit==target);return setmetatable(coords,mt)end,
  world=function()return {}end,los=function()return clear end},{__index=_G})
 local a=assert(code:find('    local function knife_release18(',1,true))
 local b=assert(code:find('    mod:hook_safe("DefaultPlayerOrientation", "pre_update"',a,true))
 local release,track,view=assert(load(code:sub(a,b-1)..'\nreturn knife_release18,track_knife18,knife_view18','@production-knife-receipt','t',own))()
 local ws={action_start_t=10,action_context_id146=7,slot='slot_secondary',template={}}
 local cs=assert(code:find('    local function capture_native24(',1,true))
 local ce=assert(code:find('    local function ordinary_native_started24(',cs,true))
 local capture=assert(load(code:sub(cs,ce-1)..'\nreturn capture_native24','@production-knife-input-stamp','t',own))()
 tx._sa_native_stamp24=capture(tx,{unit=player},nil,ws,9.98,{smart_g_fov_dot=.996})
 mod._sa_look_seq=2
 local no_reclaim=not view(tx,{},ws)
 mod._sa_look_seq=1
 local v=assert(view(tx,{},ws))
 local initial=track(v,orientation,{})
 coords.x=.5
 local followed=track(v,orientation,{}) and math.abs(orientation.yaw)>.01
 coords.x=1.2
 local original_cone=not track(v,orientation,{})
 coords.x=.5
 defending=true
 local defense_yield=not track(v,orientation,{})
 defending=false
 clear=false
 local occluded=not track(v,orientation,{})
 clear=true
 mod._sa_look_seq=2
 local manual_yield=not track(v,orientation,{})
 mod._sa_look_seq=1
 action.action_context_id=8
 local generation_yield=not track(v,orientation,{})
 action.action_context_id=7
 local native_code=read(native..'/scripts/extension_systems/weapon/actions/action_spawn_projectile.lua')
 local native_settings=read(native..'/scripts/settings/equipment/weapon_templates/base_template_settings.lua')
 local knife=assert(native_settings:match('grenade_ability_zealot_throwing_knives = (%b{})'))
 local fire_time=assert(tonumber(knife:match('fire_time = ([%d.]+)')))
 local start=assert(native_code:find('ActionSpawnProjectile.fixed_update = function',1,true))
 local stop=assert(native_code:find('\nend',start,true))
 local utility=read(native..'/scripts/extension_systems/weapon/actions/utilities/action_utility.lua')
 local us=assert(utility:find('ActionUtility.is_within_trigger_time = function',1,true))
 local ue=assert(utility:find('\nend',us,true))
 local ctx=setmetatable({ActionSpawnProjectile={},ActionUtility={},EPSILON=1e-5,
  FixedFrame={clamp_to_fixed_time=function(t)return math.floor(t*60+.5)/60 end}},{__index=_G})
 assert(load(utility:sub(us,ue+3),'@native-action-utility','t',ctx))()
 assert(load(native_code:sub(start,stop+3),'@native-projectile-fixed-update','t',ctx))()
 local fired,paid=0,0
 local running={_action_settings={fire_time=fire_time},_weapon_action_component={time_scale=1},
  _is_server=true,_player={remote=false},_projectiles_fired={false},_projectiles_fire_offsets={0},
  _projectile_units={{}},_projectile_locomotion_extensions={{}},_shooting_status_component=status,
  _fire_projectile=function()fired=fired+1 end,_pay_for_projectile=function()paid=paid+1 end}
 now=10+fire_time-.03
 ctx.ActionSpawnProjectile.fixed_update(running,1/60,now,fire_time-.03)
 local no_early=fired==0 and not release(tx._sa_native_stamp24,status,10,now)
 now=10+fire_time
 ctx.ActionSpawnProjectile.fixed_update(running,1/60,now,fire_time)
 local observed=release(tx._sa_native_stamp24,status,10,now) and fired==1 and paid==1
 local relinquished=not track(v,orientation,{})
 local ok=initial and followed and original_cone and no_reclaim and defense_yield
  and occluded and manual_yield and generation_yield and no_early and observed and relinquished
 print(scenario..'|'..(ok and 'PASS' or 'FAIL')..'|scope=NATIVE_PROJECTILE_FIXED_UPDATE_CONTROLLED_BOUNDARIES'
  ..'; following='..tostring(followed)..'; invalidation='..tostring(occluded)
  ..'; manual_yield='..tostring(manual_yield)..'; generation_yield='..tostring(generation_yield)
  ..'; committed_look_not_reclaimed='..tostring(no_reclaim)..'; original_cone='..tostring(original_cone)
  ..'; defense_yield='..tostring(defense_yield)
  ..'; no_early_release='..tostring(no_early)..'; native_dispatches='..fired..'; native_payment_calls='..paid
  ..'; camera_yield_on_observation='..tostring(relinquished)..'; native_fire_time_s='..fire_time)
 return
end
local keys={'action_one_hold','action_two_pressed','wield_1','wield_2','wield_previous','quick_wield'}
local cache,lookup={},{}
for i,key in ipairs(keys)do lookup[key]=i;cache[i]={false}end
local h={cache_get=function(c,l,k,i)return c[l[k]][i]end,cache_set=function(c,l,k,i,v)c[l[k]][i]=v;return true end}
local mod={_intent_epoch=3};local finished,requested,released={},{},{};local valid=true;local clock=10
local env=setmetatable({mod=mod,finite=finite,h=h,Input144=Input,
 own_weapon=function(ws,d)return ws.template.name==d.weapon end,
 native_now_next21=function()return clock end,ext=function()return {}end,
 call=function(_,method,domain,input,raw,t)
  assert(method=='action_input_is_currently_valid' and domain=='weapon_action' and t==clock)
  requested[#requested+1]={input,raw};return valid
 end,
 view_release=function(tx,t,why)released[#released+1]={tx=tx,t=t,why=why} end,
 finish=function(tx,out,t)finished[#finished+1]={why=out.why,restore=out.restore,t=t} end},{__index=_G})
local a=assert(code:find('    local function grenade_cancel25(',1,true))
local b=assert(code:find('    -- Keep the final commit',a,true))
local cancel=assert(load(grenade_aim_source()..code:sub(a,b-1)..'\nreturn grenade_cancel25','@production-grenade_cancel25','t',env))()
local unit={};local ctx={unit=unit};local ws={slot='slot_grenade_ability',template=tpl,action_name='action_aim',action_start_t=9.7,action_context_id146=7}
local tx={def={throwable=true,weapon=tpl.name},unit=unit,signature='fixture',input_epoch24=3,_sa_input_issued=true,throw_mode='overhand',previous='slot_primary',phase='aim',
 _sa_grenade_aim18={fixed=9.65,context=6}}
local s={valid=true,unit=unit,signature='fixture',manual=true,physical_weapon_cancel16=true}
local out={why='manual-takeover',restore=false,completed=false}
local key=scenario:find('quick_wield',1,true) and 'quick_wield' or 'wield_previous'
cache[lookup[key]][1]=true
local function val(k)return cache[lookup[k]][1]end
local function tick(now)
 clock=now;return cancel(tx,out,s,ctx,ws,cache,lookup,1,now,false,false)
end
if scenario=='fg18_native_overhand_camera_cancel' then
 -- Route the real coordinator cache through the pinned native stop handler.
 -- The input queue and effects are controlled boundaries, the native timing
 -- test, stop consumption and action-component settlement execute in Lua.
 local handler=read(native..'/scripts/utilities/action/action_handler.lua')
 local function bind(name)
  local start=assert(handler:find('ActionHandler.'..name..' = function',1,true))
  local body=assert(handler:find('function',start,true))
  local last=assert(handler:find('\nend',body,true))
  return assert(load('return '..handler:sub(body,last+3),'@native-action_handler','t',setmetatable({EMPTY_TABLE={}},{__index=_G})))()
 end
 local stop,valid_input=bind('_update_stop_input'),bind('action_input_is_currently_valid')
 local aim=assert(spec:match('action_aim = (%b{})'))
 tpl.actions.action_aim.minimum_hold_time=assert(tonumber(aim:match('minimum_hold_time = ([%d.]+)')))
 local component={start_t=ws.action_start_t,current_action_name='action_aim',action_context_id=ws.action_context_id146}
 local data={id='weapon_action',component=component,running_action={
  action_settings=function()return tpl.actions.action_aim end,
  running_action_state=function()end,
  finish=function(_,reason)assert(reason=='hold_input_released')end,
 }}
 local consumed,unexpected=0,0
 local native_handler={_registered_components={weapon_action=data},_finish_action=bind('_finish_action'),
  _anim_end_event=function()end,_buff_extension={request_proc_event_param_table=function()end},
  _action_input_extension={
   peek_next_input=function()
    if not val('action_one_hold') then unexpected=unexpected+1;return 'aim_released' end
    return val('action_two_pressed') and 'block_cancel' or nil
   end,
   consume_next_input=function()consumed=consumed+1 end,
  },
 }
 env.call=function(_,method,domain,input,raw,t)
  assert(method=='action_input_is_currently_valid' and raw=='action_two_pressed')
  return valid_input(native_handler,domain,tpl.actions,{},t,input,raw)
 end
 cache[lookup[key]][1]=false
 s.manual=false;s.physical_weapon_cancel16=false
 out.why='physical-look-takeover'
 local started=tick(10)
 local camera=#released==1 and released[1].tx==tx and released[1].t==10
 stop(native_handler,'weapon_action',data,10,{}, {})
 ws.action_name=component.current_action_name
 tick(10.02)
 local settled=consumed==1 and unexpected==0 and not data.running_action and not tx._sa_cancel25
  and #finished==1 and finished[1].restore==false and not val('action_one_hold')
 local ok=started==true and camera and settled
 print(scenario..'|'..(ok and 'PASS' or 'FAIL')
  ..'|scope=NATIVE_LUA_STOP_HANDLER_CONTROLLED_QUEUE; native_cancel_consumed='..consumed
  ..'; native_terminal='..component.current_action_name..'; context='..component.action_context_id
  ..'; unintended_throw_edges='..unexpected..'; camera_release_on_cancel='..tostring(camera)
  ..'; coordinator_settlement='..tostring(settled)..'; cancellation_settlement_s=0.02')
 return
end
local first=tick(10)
local initial=first==true and tx._sa_cancel25~=nil and val('action_one_hold') and val(key) and not val('action_two_pressed') and #requested==0
local ok=false;local tail=''
if initial then
 cache[lookup[key]][1]=false;s.manual=false;s.physical_weapon_cancel16=false
 if scenario=='fg16_cancel_generation_handoff' then
  ws.action_context_id146=8;cache[lookup.action_one_hold][1]=true
  tick(10.02);ok=not tx._sa_cancel25 and #finished==1 and finished[1].restore==false and val('action_one_hold') and #requested==0
 elseif scenario=='fg16_cancel_pending_no_restore' then
  valid=false
  for i=1,16 do tick(10+i*.1)end
  ok=tx._sa_cancel25~=nil and val('action_one_hold') and not val('wield_1') and not val('wield_2') and #finished==0
  for _,r in ipairs(requested)do ok=ok and r[1]=='block_cancel' end
 else
  ws.action_name='none';tick(10.02)
  ok=not tx._sa_cancel25 and #finished==1 and finished[1].restore==false and finished[1].why=='manual-takeover' and not val('action_one_hold')
 end
 tail='; pending='..tostring(tx._sa_cancel25~=nil)..'; finished='..#finished..'; hold='..tostring(val('action_one_hold'))..'; native_admission_queries='..#requested
end
print(scenario..'|'..(ok and 'PASS' or 'FAIL')..'|scope=COORDINATOR_INPUT_CONTRACT_ONLY; physical_key='..key..'; initial_owned_hold_preserved='..tostring(initial)..'; native_schema=grenade_weapon_template_generator; emission=NOT_EXECUTED; engine_boundary=CONTROLLED'..tail)
