-- Source-level projection plus explicitly selected native Lua controller execution.
-- Engine C++ effects remain outside the controlled fixture.
local library=...
local root,hroot,native=arg[1],arg[2],arg[3]
local catalog=assert(loadfile(hroot..'/native_template_registry.lua'))()
local function source(path)
 local f=assert(io.open(native..'/'..path,'rb'));local s=f:read('*a');f:close();return (s:gsub('^\239\187\191',''))
end
settings=function(_,t)return t end
local tbl=source('scripts/foundation/utilities/table.lua')
-- Load native table operations instead of inventing graph transformations.
assert(load(tbl,'@native/table.lua','t',_G))()
Script={new_array=function()return {}end}
-- Asset-data constructors; these values are never used as geometry or rays.
Vector3=function(x,y,z)return {x=x,y=y,z=z} end
Vector3Box=function(x,y,z)return {x=x,y=y,z=z} end
QuaternionBox=function(...)return {...}end
Quaternion={identity=function()return {}end}
Unit={}
local native_math=source('scripts/foundation/utilities/math.lua')
assert(load(assert(native_math:match('(math%.degrees_to_radians = math%.rad)')),'@native-math','t',_G))()
Color=function(...)return {...}end
local function enum()return setmetatable({}, {__index=function(_,k)return k end})end
-- Boundary modules whose values are not evaluated by the projection. No
-- substituted action conditions. Damage/asset metadata omitted; reload,
-- hitscan, shotshell, hierarchy, base template and rates are native Lua.
local deps={
 ['scripts/settings/equipment/haptic_trigger_templates']={ranged={},melee={}},
 ['scripts/settings/equipment/weapon_templates/weapon_trait_templates/weapon_trait_templates']={},
 ['scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings']={template_types=enum()},
 ['scripts/settings/damage/damage_profile_templates']={},
 ['scripts/settings/projectile/projectile_templates']={},
 ['scripts/settings/damage/damage_settings']={damage_types=enum()},
 ['scripts/settings/damage/armor_settings']={types=enum()},
 ['scripts/settings/damage/explosion_templates']={},
 ['scripts/settings/damage/herding_templates']={},
 ['scripts/settings/wounds/wounds_settings']={shapes=enum()},
 ['scripts/settings/ability/special_rules_settings']={special_rules=enum()},
 ['scripts/settings/buff/buff_settings']={stat_buffs=enum(),keywords=enum(),proc_events=enum(),group_keywords=enum(),group_to_keywords={}},
 ['scripts/settings/player_character/player_character_constants']={wield_inputs={},slot_configuration={slot_secondary={}}},
 ['scripts/settings/equipment/footstep/footstep_intervals_templates']={},
 ['scripts/settings/equipment/smart_targeting_templates']={},
 ['scripts/settings/equipment/aim_assist_templates']={},
 ['scripts/settings/effects/line_effects']={},
 ['scripts/settings/equipment/flashlight_templates']={},
 ['scripts/settings/equipment/holo_sight_templates']={},
 ['scripts/settings/equipment/weapon_bar_ui_description_templates']={},
 ['scripts/utilities/ammo']={},
}
local cache={};local loading={}
local function nreq(path)
 if cache[path] then return cache[path] end
 if deps[path] then return deps[path] end
 if path:match('^scripts/settings/equipment/weapon_traits/weapon_traits_bespoke_') then return {__data={}} end
 assert(not loading[path],'native dependency cycle: '..path);loading[path]=true
 local code=source(path..'.lua')
 local fn=assert(load(code,'@'..path,'t',setmetatable({require=nreq},{__index=_G})))
 local ok,value=pcall(fn);loading[path]=nil
 if not ok then error(value,0) end
 assert(value~=nil,'native dependency returned nil: '..path);cache[path]=value;return value
end
-- Only the previously incomplete full-charge cases opt into this native
-- effect projection. Existing successful stress cases keep their original inputs.
local requested_case=arg[5] or ''
local equipment_override=requested_case=='specialized_adaptive_manual_override'
 or library=='library' and arg[4]=='ranged_full_native_camera_weapon_switch'
if equipment_override then
 local constants=source('scripts/settings/player_character/player_character_constants.lua')
 local projected=deps['scripts/settings/player_character/player_character_constants']
 projected.wield_inputs=assert(load('return '..assert(constants:match('local wield_inputs = (%b{})'))))()
 for _,slot_name in ipairs({'slot_primary','slot_secondary'}) do
  local slot=assert(load('return '..assert(constants:match(slot_name..' = (%b{})'))))()
  projected.slot_configuration[slot_name]=slot
  for _,input_name in ipairs(slot.wield_inputs.pressed) do
   projected.wield_inputs[#projected.wield_inputs+1]={input=input_name,value=true}
  end
 end
end
local adaptive_boundary=requested_case:match('^specialized_adaptive_(target_value_%a+)$')
local staff_mode_transition=requested_case=='specialized_adaptive_mode_transition'
local staff_resource_depletion=requested_case=='specialized_adaptive_resource_depletion'
local replace_charge=requested_case=='specialized_adaptive_native_generation'
 or (arg[4]=='forcestaff_p4_m1' and requested_case=='specialized_adaptive_native_rejection')
local forecast_scenarios={
 specialized_adaptive_repeated_cycles=true, specialized_adaptive_manual_override=true,
 specialized_adaptive_native_rejection=true, specialized_active_trigger_disable17=true,
 specialized_adaptive_primary_sufficient=true, specialized_adaptive_stronger_partial_charge=true,
 specialized_adaptive_full_charge_high_value=true, specialized_adaptive_resource_depletion=true,
}
local forecast16=adaptive_boundary or replace_charge or staff_mode_transition or forecast_scenarios[requested_case]
 or equipment_override
 or (arg[4]=='forcestaff_p3_m1' and requested_case=='specialized_adaptive_partial_low')
 or (arg[4]=='forcestaff_p1_m1' and (requested_case:match('^specialized_charged_')
  or requested_case=='specialized_adaptive_partial_low' or requested_case=='specialized_adaptive_target_loss'))
local function forecast_templates16()
 for _,path in ipairs({'scripts/settings/damage/armor_settings','scripts/settings/damage/damage_settings',
  'scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings','scripts/settings/wounds/wounds_settings'})do deps[path]=nil;cache[path]=nil end
 local dp=deps['scripts/settings/damage/damage_profile_templates']
 local base='scripts/settings/equipment/weapon_templates/force_staffs/settings_templates/'
 nreq('scripts/utilities/weapon_tweaks').extract_weapon_tweaks(base..'force_staff_damage_profile_templates',dp,{})
 for name,profile in pairs(dp)do profile.name=name end
 local ex=deps['scripts/settings/damage/explosion_templates']
 nreq('scripts/utilities/weapon_tweaks').extract_weapon_tweaks(base..'force_staff_explosion_templates',ex,{})
 local locomotion=nreq('scripts/settings/projectile_locomotion/templates/weapon_projectile_locomotion_templates')
 local projectiles=deps['scripts/settings/projectile/projectile_templates']
 local ps=source('scripts/settings/projectile/player_projectile_templates.lua')
 local env=setmetatable({projectile_templates=projectiles,ProjectileLocomotionTemplates=locomotion,
  DamageProfileTemplates=dp,ExplosionTemplates=ex,damage_types=nreq('scripts/settings/damage/damage_settings').damage_types,
  projectile_types=nreq('scripts/settings/projectile/projectile_settings').projectile_types},{__index=_G})
 for _,key in ipairs({'force_staff_ball','force_staff_ball_heavy'})do
  assert(load(assert(ps:match('(projectile_templates%.'..key..' = %b{})')),'@native-projectile:'..key,'t',env))()
 end
end
local function modfile(name)return assert(loadfile(root..'/mods/SmartAiming/scripts/mods/SmartAiming/'..name..'.lua'))() end
local cycle=modfile('SmartFireCycle');local router=modfile('SmartTriggerRouter');local responsive=modfile('ResponsiveTrigger')
local rates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates')
local function str(x)if x==nil then return 'UNKNOWN' end return tostring(x):gsub('[|\r\n]',' ') end
local function find_controller(fn,name,visited)
 if type(fn)~='function' or visited[fn] then return end
 visited[fn]=true
 for i=1,100 do
  local key,value=debug.getupvalue(fn,i)
  if not key then break end
  if key==name then return value end
  if key~='_ENV' then
   local found=find_controller(value,name,visited)
   if found then return found end
  end
 end
end
local function damage_action(a)
 local kind=tostring(a.kind or '')
 return a.fire_configuration~=nil or a.fire_configurations~=nil or kind=='spawn_projectile' or kind=='chain_lightning'
  or kind=='flamer_gas' or kind:find('shoot',1,true)~=nil
end
-- Native Lua controller boundary fixture. The native parser, ActionHandler,
-- action conditions, charge module and ActionShoot scheduling/ammo operations
-- run from the exact supplied source. Rendering/animation, physical geometry,
-- hit/damage, network, and equipment C++ are excluded, not observed as success.
local function controller_fixture(template,name)
 local NativeInput=modfile('SmartAimingNativeInput')
 local function noop()end
 local function extract(path,klass,methods,env)
  local text=source(path)
  for _,method in ipairs(methods)do
   local body=assert(text:match('('..klass..'%.'..method..' = function.-\nend)'),klass..'.'..method)
   assert(load(body,'@'..path..':'..method,'t',env))()
  end
 end
 local dt=1/60; local frame=600;local t=frame*dt
 local player,target={},{};local player_obj={player_unit=player,is_human_controlled=function()return true end}
 local wa={};local slot={current_ammunition_clip={30},max_ammunition_clip={40},current_ammunition_clips_in_use={true},current_ammunition_reserve=200,special_active=false,free_ammunition_transfer=false,last_ammunition_usage=-100,reload_state='none',overheat_current_percentage=.1,overheat_state='idle',overheat_last_charge_at_t=-100,__name='slot_secondary'}
 local charge={charge_level=0,charge_start_time=0,max_charge=1}
 local shot={num_shots_fired=0,current_fire_config=1,fire_state='shot',fire_at_time=0,fire_last_t=0}
 local inv={wielded_slot='slot_secondary'};local alt={is_active=false};local sprint={is_sprinting=false,is_sprint_jumping=false,last_sprint_time=-100,cooldown=-100}
 local components={weapon_action=wa,slot_secondary=slot,inventory=inv,alternate_fire=alt,sprint_character_state=sprint,character_state={state_name='walking'},action_module_charge=charge,action_shoot=shot,warp_charge={current_percentage=.1,starting_percentage=.1,state='idle',last_charge_at_t=-100},movement_state={method='walking'}}
 components.action_module_target_finder={};components.first_person={};components.combat_ability_action={};components.grenade_ability_action={}
 local targeting_reads=0;local targeting_data={};local controlled_target_observation
 local blast_scope=name=='forcestaff_p1_m1' and ((arg[5] or ''):match('^specialized_charged_') or (arg[5] or ''):match('^specialized_adaptive_') or arg[5]=='specialized_marker17' or arg[5]=='specialized_active_trigger_disable17')
 local hooks17={}
 local lightning_scope=name=='forcestaff_p3_m1' and ((arg[5] or ''):match('^specialized_charged_') or (arg[5] or ''):match('^specialized_adaptive_') or arg[5]=='specialized_active_trigger_disable17')
 local targeting_extension={targeting_data=function()
  targeting_reads=targeting_reads+1
  if controlled_target_observation then targeting_data.unit=controlled_target_observation() end
  return targeting_data
 end}
 local chain_stats={root_observations=0,jump_steps=0,attack_requests=0,broadphase_queries=0,emission_context=nil,emission_start=nil}
 local function vec(x,y,z)return setmetatable({x=x,y=y,z=z},{__sub=function(a,b)return vec(a.x-b.x,a.y-b.y,a.z-b.z)end,__add=function(a,b)return vec(a.x+b.x,a.y+b.y,a.z+b.z)end,__mul=function(a,b)if type(a)=='number' then a,b=b,a end;return vec(a.x*b,a.y*b,a.z*b)end})end
 local function length(v)return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z)end
 local fixture_vector=setmetatable({zero=function()return vec(0,0,0)end,length=length,
  length_squared=function(v)return v.x*v.x+v.y*v.y+v.z*v.z end,
  distance_squared=function(a,b)local d=a-b;return d.x*d.x+d.y*d.y+d.z*d.z end,
  flat=function(v)return vec(v.x,v.y,0)end,
  normalize=function(v)local n=length(v);return n>0 and vec(v.x/n,v.y/n,v.z/n) or vec(0,0,0)end,
  forward=function()return vec(0,1,0)end}, {__call=function(_,...)return vec(...)end})
 if blast_scope then
  fixture_vector.up=function()return vec(0,0,1)end;fixture_vector.right=function()return vec(1,0,0)end
  fixture_vector.dot=function(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end
  fixture_vector.direction_length=function(v)return fixture_vector.normalize(v),length(v) end
  Vector3=fixture_vector;Vector3Box=function(v)return {unbox=function()return vec(v.x,v.y,v.z)end}end
  Quaternion=setmetatable({identity=function()return {}end,forward=function()return fixture_vector.normalize(vec(0,2,-1.5))end,multiply=function(a,b)return a end},{__call=function()return {}end})
  components.first_person={position=vec(0,0,1.5),rotation={}};components.locomotion={position=vec(0,0,0)};components.action_module_position_finder={position=vec(0,0,0),position_valid=false}
  PhysicsWorld={raycast=function(_,pos,dir,dist)
   -- Engine collision boundary: intersection with a controlled horizontal plane, not a preselected marker.
   if dir.z<0 then local d=-pos.z/dir.z;if d>=0 and d<=dist then return true,pos+dir*d,d,vec(0,0,1),nil end end
   return false
  end}
 end
 if lightning_scope then
  Vector3=fixture_vector;Quaternion.rotate=function(_,v)return v end
  POSITION_LOOKUP={[player]=vec(0,0,0),[target]=vec(0,2,0)}
  HEALTH_ALIVE={[player]=true,[target]=true};ALIVE=HEALTH_ALIVE
 end
 local ude={is_resimulating=false,read_component=function(_,k)return components[k] end,write_component=function(_,k)return components[k] end}
 local raw={};local input={get=function(_,k)return raw[k]==true end}
 local visual={slot_configuration_by_type=function()return {slot_secondary={}} end}
 local stats={charge_up_time=1,ranged_attack_speed=1,attack_speed=1,wield_speed=1}
 if not forecast16 then setmetatable(stats,{__index=function()return 1 end}) else
  local bs=source('scripts/settings/buff/buff_settings.lua')
  local types=assert(load('return '..assert(bs:match('buff_settings.stat_buff_types = (%b{})'))))()
  local defaults=assert(load('return '..assert(bs:match('buff_settings.stat_buff_base_values = (%b{})'))))()
  for key,kind in pairs(types)do stats[key]=assert(defaults[kind])end
  local arch=source('scripts/settings/archetype/archetypes/psyker_archetype.lua')
  local crit=assert(tonumber(arch:match('base_critical_strike_chance = ([%d.]+)')))
  player_obj.profile=function()return {archetype={base_critical_strike_chance=crit}}end
 end
 local buff={stat_buffs=function()return stats end,has_keyword=function()return false end,keywords=function()return {}end,request_proc_event_param_table=noop}
 local ext,parser,h
 ScriptUnit={extension=function(u,k)
   if k=='input_system' then return input elseif k=='unit_data_system' then return ude elseif k=='visual_loadout_system' then return visual elseif k=='buff_system' then return buff elseif k=='weapon_system' then return ext elseif k=='ability_system' then return {} elseif k=='smart_targeting_system' then return targeting_extension end
  end,has_extension=function(u,k)
   if u~=player then return nil end
   if k=='action_input_system' then return {_action_input_parsers={weapon_action=parser}} end
   return ScriptUnit.extension(u,k)
  end}
 Managers={state={game_session={fixed_time_step=dt},player_unit_spawn={owner=function()return player_obj end},extension={latest_fixed_t=function()return t end,latest_fixed_frame=function()return frame end}},time={time=function()return t end},stats={record_private=noop},input={is_using_gamepad=function()return false end}}
 class=function()return {}end
 NetworkConstants={fixed_time_offset_unset=assert(load('return '..assert(source('scripts/network_lookup/network_constants.lua'):match('NetworkConstants%.fixed_time_offset_unset = ([^\r\n]+)'))))(),action_context_id={max=255},action_combo_count={max=255},action_time_scale={min=.1,max=4},fixed_frame_offset_start_t_5bit={min=-31},ammunition_clip_array={max_size=1}}
 math.clamp=function(x,lo,hi)return math.max(lo,math.min(hi,x))end
 math.clamp01=function(x)return math.clamp(x,0,1)end
 math.round=function(x)return math.floor(x+.5)end
 math.sign=function(x)return x<0 and -1 or (x>0 and 1 or 0)end
 math.lerp=function(a,b,x)return a+(b-a)*x end
 assert(load(assert(source('scripts/foundation/utilities/math.lua'):match('(math%.index_wrapper = function.-\nend)'))))()
 Unit.animation_find_variable=function()return nil end
 local native_ammo=deps['scripts/utilities/ammo']
 if not native_ammo.current_ammo_in_clips then
  local env=setmetatable({require=function(p)if p=='scripts/settings/dialogue/dialogue_settings' then return {} end;return nreq(p)end},{__index=_G})
  local a=assert(load(source('scripts/utilities/ammo.lua'),'@native-ammo','t',env))()
  for k,v in pairs(a)do native_ammo[k]=v end
 end
 local Ammo=native_ammo
 local Sprint={};extract('scripts/extension_systems/character_state_machine/character_states/utilities/sprint.lua','Sprint',{'is_sprinting'},setmetatable({Sprint=Sprint},{__index=_G}))
 deps['scripts/extension_systems/character_state_machine/character_states/utilities/sprint']=Sprint
 deps['scripts/settings/ability/ability_templates/ability_templates']={}
 local visual_contract={is_slot_of_type=function(s,k)return s=='slot_secondary' and k=='weapon' end}
 deps['scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout']=visual_contract
 local parser_templates={[name]=template}
 local wtdep=deps['scripts/utilities/weapon/weapon_template'] or {}
 wtdep.current_weapon_template=function(c)return parser_templates[c.template_name] end
 deps['scripts/utilities/weapon/weapon_template']=wtdep
 deps['scripts/extension_systems/visual_loadout/utilities/wieldable_slot_scripts']={}
 local handler_class=nreq('scripts/utilities/action/action_handler')
 local parser_class=nreq('scripts/extension_systems/action_input/action_input_parser')
 local handler_data_source=source('scripts/settings/equipment/weapon_action_handler_data.lua')
 local function projection_table(field)
  local p=assert(handler_data_source:find('weapon_action_data.'..field..' = {',1,true));local e=assert(handler_data_source:find('\n}',p,true));return handler_data_source:sub(p,e+1)
 end
 local before=assert(handler_data_source:find('local function _ammo_check',1,true))
 local end_before=assert(handler_data_source:find('weapon_action_data.action_kind_total_time_funcs',before,true))
 local data_env=setmetatable({weapon_action_data={},Ammo=Ammo,Sprint=Sprint,Vo={out_of_ammo_event=noop},WeaponTemplate=wtdep,BuffSettings=deps['scripts/settings/buff/buff_settings']},{__index=_G})
 -- Native kind predicates and their actual local helper functions. No action
 -- kind predicate is replaced with true. Unsupported calls raise and are logged.
 assert(load(handler_data_source:sub(before,end_before-1),'@native-kind-conditions','t',data_env))()
 if lightning_scope then
  local raw_slot=assert(source("scripts/settings/item/item_slot_settings.lua"):match("slot_secondary = (%b{})"))
  data_env.ItemSlotSettings={slot_secondary=assert(load("return "..raw_slot))()}
 end
 local hd=data_env.weapon_action_data
 assert(load(projection_table('action_kinds_with_inverted_timescale'),'@native-inverted','t',data_env))()
 -- Native conditional input functions; use exact native reload helpers when present.
 local cstart=assert(handler_data_source:find('local DEFAULT_NO_AMMO_DELAY_TIME',1,true))
 local cend=assert(handler_data_source:find('\n}',assert(handler_data_source:find('weapon_action_data.conditional_state_functions',cstart,true)),true))
 local reload_path='scripts/extension_systems/weapon/utilities/reload_states'
 local ok_reload,reload=pcall(nreq,reload_path);if ok_reload then data_env.ReloadStates=reload end
 if template.reload_template then
  assert(ok_reload,reload)
  reload.reset(template.reload_template,slot)
  Managers.state.game_mode={infinite_ammo_reserve=function()return false end}
  local a=assert(handler_data_source:find('local function _get_toggle_special_total_time',1,true))
  local block=projection_table('action_kind_total_time_funcs')
  local b=assert(handler_data_source:find(block,1,true))
  assert(load(handler_data_source:sub(a,b-1)..block,'@native-kind-total-times','t',data_env))()
 end
 assert(load(handler_data_source:sub(cstart,cend+1),'@native-conditional-inputs','t',data_env))()
 h=setmetatable({_unit=player,_registered_components={},_unit_data_extension=ude,_inventory_component=inv,_action_kind_condition_funcs=hd.action_kind_condition_funcs,_action_kind_total_time_funcs=hd.action_kind_total_time_funcs or {},_action_kinds_with_inverted_timescale=hd.action_kinds_with_inverted_timescale,_conditional_state_functions=hd.conditional_state_functions,_sprint_character_state_component=sprint,_lunge_character_state_component={is_lunging=false},_exploding_character_state_component={is_exploding=false},_action_module_target_finder_component=components.action_module_target_finder,_visual_loadout_extension=visual,_buff_extension=buff,_action_input_extension={set_active_slot=noop}},{__index=handler_class})
 visual.current_wielded_slot_scripts=noop
 h:add_component('weapon_action');h:set_active_template('weapon_action',name,'slot_secondary')
 parser=setmetatable({},{__index=parser_class})
 local function init_parser()
  parser:init(player,'weapon_action',wa,{action_input_type='weapon',templates=parser_templates},1)
  parser:set_active_slot('slot_secondary')
 end
 if not equipment_override then init_parser() end
 h._action_input_extension={set_active_slot=function(_,id,s)parser:set_active_slot(s)end,last_action_auto_completed=function()return parser:last_action_auto_completed()end,peek_next_input=function()return parser:peek_next_input()end,consume_next_input=function(_,id,tt)parser:consume_next_input(tt)end,action_transitioned_with_automatic_input=function(_,id,k,tt)parser:action_transitioned_with_automatic_input(k,tt)end}
 local cond={unit=player,weapon_action_component=wa,inventory_slot_component=slot,inventory_read_component=inv,sprint_character_state_component=sprint,alternate_fire_component=alt,visual_loadout_extension=visual,action_shoot_component=shot,action_module_charge_component=charge,movement_state_component=components.movement_state,character_state_component=components.character_state,warp_charge_component=components.warp_charge,slot_name='slot_secondary'}
 local charge_templates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates')
 local function resolve(tpl)if type(tpl)~='table' then return tpl end;if tpl.lerp_basic~=nil then return tpl.lerp_basic end;local out={};for k,v in pairs(tpl)do out[k]=resolve(v)end;return out end
 ext={last_shoot_action_t=-100,_action_handler=h,_inventory_component=inv,weapon_template=function()return template end,condition_func_params=function()return cond end,action_input_is_currently_valid=function(_,id,key,r,tt)return h:action_input_is_currently_valid(id,template.actions,cond,tt,key,r)end,
  _weapon_tweak_template=function(_,kind,k)return resolve(kind=='weapon_handling' and rates[k] or kind=='charge' and charge_templates[k])end,
  weapon_handling_template=function()local a=template.actions[wa.current_action_name];return resolve(a and a.weapon_handling_template and rates[a.weapon_handling_template]) end,
  charge_template=function()local a=template.actions[wa.current_action_name];return resolve(a and a.charge_template and charge_templates[a.charge_template])end}
 cond.weapon_extension=ext
 local ChargeModule=nreq('scripts/extension_systems/weapon/actions/modules/charge_action_module')
 local charge_obj=setmetatable({_weapon_extension=ext,_buff_extension=buff,_action_module_charge_component=charge},{__index=ChargeModule})
 local Charge={super={start=noop,finish=noop}};local ce=setmetatable({ActionCharge=Charge},{__index=_G})
 extract('scripts/extension_systems/weapon/actions/action_charge.lua','ActionCharge',{'start','fixed_update','finish','running_action_state'},ce)
 local ChargeAmmo={super=Charge};local cae=setmetatable({ActionChargeAmmo=ChargeAmmo,Ammo=Ammo},{__index=_G})
 extract('scripts/extension_systems/weapon/actions/action_charge_ammo.lua','ActionChargeAmmo',{'start','running_action_state'},cae)
 local Fixed=nreq('scripts/utilities/fixed_frame');package.loaded['scripts/utilities/fixed_frame']=Fixed;package.loaded['scripts/utilities/ammo']=Ammo
 local multi=nreq('scripts/settings/equipment/weapon_templates/multi_fire_modes')
 local Overheat=nreq('scripts/utilities/overheat');local WarpCharge=nreq('scripts/utilities/warp_charge')
 local Overload={super=Charge};extract('scripts/extension_systems/weapon/actions/action_overload_charge.lua','ActionOverloadCharge',{'start','fixed_update','finish','running_action_state'},setmetatable({ActionOverloadCharge=Overload},{__index=_G}))
 local heatmodule=nreq('scripts/extension_systems/weapon/actions/modules/overheat_action_module')
 local warpmodule=nreq('scripts/extension_systems/weapon/actions/modules/warp_charge_action_module')
 -- Actual native target-finder charge class and both modules. The isolated
 -- geometry boundary has no acquired engine target; native targeting methods
 -- run on this empty observation, and are not credited with target acquisition.
 local OverloadTargetFinder={super=Charge};setmetatable(OverloadTargetFinder,{__index=Charge})
 local target_class_path='scripts/extension_systems/weapon/actions/action_overload_charge_target_finder.lua'
 local target_modules={}
 local native_smart_targeting={}
 if lightning_scope then
  -- Exact source template, including actual precision range/cone. Only the
  -- engine ray observation is controlled; the native target module writes its
  -- own component after testing HEALTH_ALIVE and actual distance.
  local path='scripts/settings/equipment/smart_targeting_templates.lua'
  local text=source(path)
  local block=assert(text:match('(smart_targeting_templates%.force_staff_p1_single_target = %b{})'))
  local defaults=assert(text:match('(local DEFAULT_AUTO_AIM_SETTINGS = %b{})'))
  local e=setmetatable({smart_targeting_templates={},Range=nreq('scripts/utilities/range')},{__index=_G})
  assert(load('local function _degrees_to_radians(d)return d*0.0174532925 end\nlocal TORSO="enemy_aim_target_02"\n'..defaults..'\n'..block,'@'..path,'t',e))()
  template.smart_targeting_template=e.smart_targeting_templates.force_staff_p1_single_target
  native_smart_targeting=nreq('scripts/utilities/smart_targeting')
 end
 local target_factory={psyker_smite_targeting={'psyker_smite_targeting_action_module','PsykerSmiteTargetingActionModule'},smart_target_targeting={'smart_target_targeting_action_module','SmartTargetingActionModule'}}
 local module_names={}
 for _,a in pairs(template.actions) do
  if a.kind=='overload_charge_target_finder' then
   local kind=a.target_finder_module_class_name
   if not target_modules[kind] then
    local spec=assert(target_factory[kind],'unimplemented native targeting module '..tostring(kind));local cls={}
    extract('scripts/extension_systems/weapon/actions/modules/'..spec[1]..'.lua',spec[2],{'init','start','fixed_update','finish'},setmetatable({[spec[2]]=cls,SmartTargeting=native_smart_targeting,EMPTY_TABLE={}},{__index=_G}))
    target_modules[kind]=cls;module_names[kind]=true
   end
  end
 end
 extract(target_class_path,'ActionOverloadChargeTargetFinder',{'start','fixed_update','finish'},setmetatable({ActionOverloadChargeTargetFinder=OverloadTargetFinder},{__index=_G}))
 local BlastCharge={super=Charge};local BlastModule;local ExplosionAction={super={start=noop,finish=noop}}
 local blast_observations={updates=0,emissions=0}
 if blast_scope then
  local ballistic=nreq('scripts/extension_systems/weapon/actions/utilities/ballistic_raycast')
  BlastModule={};extract('scripts/extension_systems/weapon/actions/modules/ballistic_raycast_position_finder_action_module.lua','BallisticRaycastPostionFinderActionModule',{'init','start','fixed_update','finish'},setmetatable({BallisticRaycastPostionFinderActionModule=BlastModule,BallisticRaycast=ballistic},{__index=_G}))
  extract('scripts/extension_systems/weapon/actions/action_overload_charge_position_finder.lua','ActionOverloadChargePositionFinder',{'start','fixed_update','finish'},setmetatable({ActionOverloadChargePositionFinder=BlastCharge},{__index=_G}))
  local boundary={create_explosion=function(_,_,position,_,_,_,_,level)blast_observations.emissions=blast_observations.emissions+1;blast_observations.level=level;blast_observations.position=position;blast_observations.context=wa.action_context_id;blast_observations.start=wa.start_t end}
  extract('scripts/extension_systems/weapon/actions/action_trigger_explosion.lua','ActionExplosion',{'start','_explode','finish'},setmetatable({ActionExplosion=ExplosionAction,Explosion=boundary,AttackSettings={attack_types={explosion='explosion'}},DEFAULT_POWER_LEVEL=1},{__index=_G}))
 end
 data_env.Overheat=Overheat;data_env.WarpCharge=WarpCharge
 local ReloadState
 if template.reload_template then
  ReloadState={super={start=noop,finish=noop}}
  extract('scripts/extension_systems/weapon/actions/action_reload_state.lua','ActionReloadState',
   {'start','fixed_update','_start_reload_state','finish','_update_functionality','_handle_state_transition'},
   setmetatable({ActionReloadState=ReloadState,ReloadStates=reload,Overheat=Overheat,buff_proc_events={}},{__index=_G}))
 end
 local VentWarp={super={start=noop}};local VentHeat={super={start=noop}}
 local vent_warp_path='scripts/extension_systems/weapon/actions/action_vent_warp_charge.lua'
 local vo_threshold=assert(tonumber(source(vent_warp_path):match('local vo_threshold = ([%d.]+)')))
 extract(vent_warp_path,'ActionVentWarpCharge',{'start','fixed_update','finish','running_action_state'},
  setmetatable({ActionVentWarpCharge=VentWarp,WarpCharge=WarpCharge,vo_threshold=vo_threshold,
   Vo={play_combat_ability_event=noop},special_rules=deps['scripts/settings/ability/special_rules_settings'].special_rules},{__index=_G}))
 extract('scripts/extension_systems/weapon/actions/action_vent_overheat.lua','ActionVentOverheat',{'start','fixed_update','finish','running_action_state','_deal_damage'},setmetatable({ActionVentOverheat=VentHeat,Overheat=Overheat},{__index=_G}))
 if name:match('^forcestaff') then
  local archetypes=nreq('scripts/settings/warp_charge/archetype_warp_charge_templates')
  local warp_templates=nreq('scripts/settings/warp_charge/weapon_warp_charge_templates')
  local old_profile=player_obj.profile
  player_obj.profile=function()local profile=old_profile and old_profile() or {archetype={}};profile.archetype.warp_charge=assert(archetypes.psyker);return profile end
  ext.warp_charge_template=function()return resolve(assert(warp_templates[template.warp_charge_template or 'default']))end
 end
 Managers.event={trigger=noop}
 local Base={};extract('scripts/extension_systems/weapon/actions/action_weapon_base.lua','ActionWeaponBase',{'_start_warp_charge_action','_pay_warp_charge_cost_immediate'},setmetatable({ActionWeaponBase=Base,WarpCharge=WarpCharge},{__index=_G}))

 local Shoot={super={start=noop}}
 local shot_requests,started,finished=0,{},{}
 local shot_identities={}
 local function observe_damage_action(an,a,fc)
  -- Called at the actual scheduler's emission boundary, before the next
  -- barrel index is selected. Never use a requested profile as execution.
  local index=type(a.fire_configurations)=='table' and #a.fire_configurations>1 and shot.current_fire_config or 1
  local config,selected=cycle.active_configuration146(a,index)
  local described=cycle.live_description(a,nil,ext,wa,player,wa.start_t,an)
  if type(described)~='table' then return end
  local ident=cycle.configuration_identity29(a,described)
  local base=(config~=nil and fc==config) or (not config and (a.kind=='spawn_projectile' or (a.kind=='trigger_explosion' and blast_scope and blast_observations.context==wa.action_context_id) or (a.kind=='chain_lightning' and lightning_scope and chain_stats.attack_requests>0 and chain_stats.emission_context==wa.action_context_id)))
  if a.kind=='spawn_projectile' and config and fc==nil then base=true end -- native single spawn action, no ActionShoot config parameter
  shot_identities[#shot_identities+1]=table.concat({an,tostring(a.kind=='chain_lightning' and 'UNKNOWN' or (type(selected)=='number' and selected or index)),tostring(ident),tostring(described.family),tostring(described.cadence),tostring(slot.special_active==true),tostring(wa.start_t),tostring(wa.action_context_id),tostring(base)},',')
 end
 local function observed_identities()return table.concat(shot_identities,'~')end

 local effects={apply_weapon_recoil_rotation=function(_,_,_,_,_,rot)return rot end,add_recoil=noop,set_shooting=noop}
 local sway={apply_sway_rotation=function(_,_,rot)return rot end,add_immediate_sway=noop}
 local au={};extract('scripts/extension_systems/weapon/actions/utilities/action_utility.lua','ActionUtility',{'has_ammunition','is_within_trigger_time'},setmetatable({ActionUtility=au,Ammo=Ammo,FixedFrame=Fixed,EPSILON=1e-05},{__index=_G}))
 local se=setmetatable({ActionShoot=Shoot,MultiFireModes=multi,FixedFrame=Fixed,buff_keywords=deps['scripts/settings/buff/buff_settings'].keywords,proc_events={},special_rules={},DEFAULT_POWER_LEVEL=1,EMPTY_TABLE={},ActionUtility=au,Ammo=Ammo,Recoil=effects,Sway=sway,Spread={add_immediate_spread_from_shooting=noop},SmartTargeting={smart_targeting_template=noop},AimAssist={reset_ramp_multiplier=noop},_trigger_gear_sound=noop,Overheat=Overheat},{__index=_G})
 extract('scripts/extension_systems/weapon/actions/action_shoot.lua','ActionShoot',{'start','fixed_update','_update_delta_charge','_next_fire_state','_prepare_fire_config','_prepare_shooting','_spend_ammunition','_add_heat','_trigger_new_charge','_set_fire_state','_has_ammo','_current_ammo','_set_current_ammo','_current_ammunition_reserve','_fire_rate_settings','_scale_auto_fire_time_with_buffs','_fire_configurations'},se)
 local Spawn={super={start=noop,finish=noop}}
 extract('scripts/extension_systems/weapon/actions/action_spawn_projectile.lua','ActionSpawnProjectile',{'start','fixed_update','finish','running_action_state','_pay_for_projectile'},setmetatable({ActionSpawnProjectile=Spawn,ActionUtility=au,keywords=deps['scripts/settings/buff/buff_settings'].keywords,proc_events={},Vo={play_combat_ability_event=noop},DEFAULT_FIRE_TIME=.1,ALL_CLIENTS=false,SYNC_TO_CLIENTS=true},{__index=_G}))
 -- Real client-side burst class; physical ray acquisition and rendering are
 -- explicit omitted engine/geometry boundaries (no hits or damage fabricated).
 local FlameBurst={super=Shoot};local Flame={super=Shoot};Shoot.super.finish=noop
 if template.burninating_template and template.size_of_flame_template then
  local burns=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_burninating_templates')
  local sizes=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_size_of_flame_templates')
  ext.burninating_template=function()return resolve(assert(burns[template.burninating_template]))end
  ext.size_of_flame_template=function()return resolve(assert(sizes[template.size_of_flame_template]))end
  extract('scripts/extension_systems/weapon/actions/action_shoot.lua','ActionShoot',{'finish'},se)
  extract('scripts/extension_systems/weapon/actions/action_flamer_gas_burst.lua','ActionFlamerGasBurst',{'_setup_flame_data','start','fixed_update','_shoot','finish'},setmetatable({ActionFlamerGasBurst=FlameBurst,proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G}))
  setmetatable(FlameBurst,{__index=Shoot})
  if name=='forcestaff_p2_m1' then
   local damage_path='scripts/settings/equipment/weapon_templates/force_staffs/settings_templates/force_staff_damage_profile_templates.lua'
   local src=source(damage_path)
   local armor=assert(src:match('(local assault_warpfire_armor_mod = %b{})'))
   local entry=assert(src:match('(damage_templates%.default_warpfire_assault = %b{})'))
   local env=setmetatable({damage_templates={},gibbing_types=enum(),armor_types=nreq('scripts/settings/damage/armor_settings').types},{__index=_G})
   assert(load(armor..'\n'..entry,'@'..damage_path,'t',env))()
   for _,a in pairs(template.actions) do if a.kind=='flamer_gas' then
    if not forecast16 then a.fire_configuration.flamer_gas_template.damage.impact.damage_profile=env.damage_templates.default_warpfire_assault end
   end end
   extract('scripts/extension_systems/weapon/actions/action_flamer_gas.lua','ActionFlamerGas',{'_setup_flame_data','start','fixed_update','_shoot','finish','running_action_state'},setmetatable({ActionFlamerGas=Flame,Ammo=Ammo,proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G}))
   setmetatable(Flame,{__index=Shoot})
  end
 end
 local Lightning={super={start=noop,finish=noop}}
 local chain_module,chain_node
 if lightning_scope then
  local function local_class()
   local c={};function c:new(...)local o=setmetatable({},{__index=c});o:init(...);return o end;return c
  end
  local chain_path='scripts/utilities/action/chain_lightning'
  local boundary={
   ['scripts/utilities/attack/attack']={},
   ['scripts/settings/damage/attack_settings']={attack_types=enum()},
   ['scripts/utilities/attack/hit_zone']={},
   ['scripts/utilities/minion_state']={},
  }
  local function chain_require(path)return boundary[path] or nreq(path)end
  chain_module=assert(load(source(chain_path..'.lua'),'@'..chain_path,'t',setmetatable({require=chain_require},{__index=_G})))()
  -- No fabricated Attack.execute return, damage, or hit. Observe the actual
  -- native _deal_damage dispatch at the last available Lua boundary.
  chain_module.execute_attack=function(victim,attacker,power,charge_level,depth,number,direction,profile,damage_type)
   assert(attacker==player and victim==target and depth==1 and profile==template.actions.action_shoot_charged.damage_profile and damage_type==template.actions.action_shoot_charged.damage_type)
   assert(type(charge_level)=='number' and charge_level>=0 and charge_level<=1)
   chain_stats.attack_requests=chain_stats.attack_requests+1
   chain_stats.consumed_charge16=charge_level
   chain_stats.emission_context=wa.action_context_id;chain_stats.emission_start=wa.start_t
   shot_requests=shot_requests+1;observe_damage_action('action_shoot_charged',template.actions.action_shoot_charged,nil)
  end
  local queue=assert(load(source('scripts/foundation/utilities/grow_queue.lua'),'@native/grow_queue.lua','t',setmetatable({class=local_class},{__index=_G})))()
  chain_node=assert(load(source('scripts/utilities/action/chain_lightning_target.lua'),'@native/chain_lightning_target.lua','t',setmetatable({class=local_class,require=function(k)if k==chain_path then return chain_module elseif k=='scripts/foundation/utilities/grow_queue' then return queue end;return nreq(k)end},{__index=_G})))()
  local path='scripts/extension_systems/weapon/actions/action_chain_lightning.lua'
  local text=source(path)
  local keys=assert(text:match('(local ACTION_MODULE_TARGET_FINDER_COMPONENT_KEYS = %b{})'))
  local random_range=assert(text:match('(local DEFAULT_POWER_LEVEL_RANDOM_RANGE = %b{})'))
  local env=setmetatable({ActionChainLightning=Lightning,ChainLightning=chain_module,ChainLightningTarget=chain_node,
   keywords=deps['scripts/settings/buff/buff_settings'].keywords,special_rules=deps['scripts/settings/ability/special_rules_settings'].special_rules,
   PROC_EVENTS={},DEFAULT_POWER_LEVEL_RANDOM_RANGE=assert(load(random_range..'\nreturn DEFAULT_POWER_LEVEL_RANDOM_RANGE'))(),
   ACTION_MODULE_TARGET_FINDER_COMPONENT_KEYS=assert(load(keys..'\nreturn ACTION_MODULE_TARGET_FINDER_COMPONENT_KEYS'))(),
   BREADTH_FIRST_VALIDATION=chain_module.breadth_first_validation_functions,DEPTH_FIRST_VALIDATION=chain_module.depth_first_validation_functions,
   Vector3_normalize=fixture_vector.normalize,Vector3_flat=fixture_vector.flat},{__index=_G})
  -- Read native default power rather than introducing a synthetic value.
  local power_source=source('scripts/settings/damage/power_level_settings.lua')
  env.DEFAULT_POWER_LEVEL=assert(tonumber(power_source:match('default_power_level = (%d+)')))
  for _,m in ipairs({'_on_add_func','_on_remove_func'})do
   assert(load(assert(text:match('(function '..m..'%s*%b().-\nend)')),'@'..path..':'..m,'t',env))()
  end
  extract(path,'ActionChainLightning',{'start','fixed_update','finish','running_action_state','_create_chain_root_node','_clear_initial_targets','_handle_modules_and_components_start','_handle_modules_and_components_finish','_handle_buffs_start','_handle_buffs_finish','_find_root_targets','_validate_targets','_find_new_targets','_find_new_chain_targets','_deal_damage'},env)
  local raw_root=Lightning._find_root_targets
  Lightning._find_root_targets=function(self,...)raw_root(self,...);if self._chain_root_node:num_children()>0 then chain_stats.root_observations=chain_stats.root_observations+1 end end
  local raw_jump=Lightning._find_new_targets
  Lightning._find_new_targets=function(self,tt,...)local before=self._next_jump_time;raw_jump(self,tt,...);if self._next_jump_time>before then chain_stats.jump_steps=chain_stats.jump_steps+1 end end
  -- Use the actual damage profile source for the native randomized power
  -- distribution. The profile is not used to calculate/claim damage here.
  local damage_path='scripts/settings/equipment/weapon_templates/force_staffs/settings_templates/force_staff_damage_profile_templates.lua'
  local ds=source(damage_path);local entry=assert(ds:match('(damage_templates%.default_chain_lighting_attack = %b{})'))
  local denv=setmetatable({damage_templates={},armor_types=enum(),damage_lerp_values=enum(),damage_types=enum(),gibbing_types=enum(),gibbing_power=enum(),GibbingSettings={gibbing_power=enum(),gibbing_types=enum(),gibbing_thresholds=enum(),gib_push_force=enum()},PowerLevelSettings={boost_curves=enum()}},{__index=_G})
  assert(load(entry,'@'..damage_path,'t',denv))();if not forecast16 then template.actions.action_shoot_charged.damage_profile=denv.damage_templates.default_chain_lighting_attack end
 end
 local Pellet={super=Shoot};setmetatable(Pellet,{__index=Shoot})
 local special_activations,special_deactivations,pellet_frames=0,0,0
 if name=='shotgun_p2_m3' then
  -- This native template has an ammo-gated double-shot flag, not a separate
  -- weapon_special_class. Execute the exact extension method and pellet
  -- scheduler; the individual pellet physics/impact path is excluded.
  local Extension={};local env=setmetatable({PlayerUnitWeaponExtension=Extension,PlayerUnitVisualLoadout=deps['scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout'],proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G})
  extract('scripts/extension_systems/weapon/player_unit_weapon_extension.lua','PlayerUnitWeaponExtension',{'set_wielded_weapon_weapon_special_active'},env)
  slot.special_active_start_t=-100;slot.num_special_charges=0
  ext._buff_extension=buff;ext._weapons={slot_secondary={weapon_template=template,inventory_slot_component=slot}}
  ext._wielded_weapon=function(self,inventory,weapons)return assert(weapons[inventory.wielded_slot])end
  ext.set_wielded_weapon_weapon_special_active=function(self,tt,want,reason)
   local before=slot.special_active
   Extension.set_wielded_weapon_weapon_special_active(self,tt,want,reason)
   if not before and slot.special_active then special_activations=special_activations+1 elseif before and not slot.special_active then special_deactivations=special_deactivations+1 end
  end
  local pellet_source=source('scripts/extension_systems/weapon/actions/action_shoot_pellets.lua')
  local pe=setmetatable({ActionShootPellets=Pellet},{__index=_G})
  assert(load(assert(pellet_source:match('(function _shotshell_template%(.-\nend)')),'@native_shotshell','t',pe))()
  extract('scripts/extension_systems/weapon/actions/action_shoot_pellets.lua','ActionShootPellets',{'_count_number_of_pellets_fired_this_frame','_next_fire_state','_prepare_shooting'},pe)
 end
 ext.recoil_template=noop;ext.sway_template=noop;ext.spread_template=noop
 local objects={};local shoot_kinds={shoot_hit_scan=true,shoot_pellets=true,shoot_projectile=true}
 for an,a in pairs(template.actions)do
  local o={_action_settings=a,action_settings=function()return a end,allow_chain_actions=function()return true end,running_action_state=noop,trigger_anim_event=noop,
   _player_unit=player,_is_server=false,_charge_component=charge,_fx_sources={},_fx_extension=setmetatable({},{__index=function()return noop end}),_proc_buffs=noop,_weapon_template=template,_weapon_extension=ext,_weapon_action_component=wa,_weapon_tweak_templates_component={},_charge_module=charge_obj,_action_module_charge_component=charge,_inventory_component=inv,_inventory_slot_component=slot,
   _alternate_fire_component=alt,_action_component=shot,_unit_data_extension=ude,_buff_extension=buff,_critical_strike_component={is_active=false},_shooting_status_component={num_shots=0},_recoil_control_component={},_first_person_component={position={},rotation={}},_shot_result={},_weapon_spread_extension={randomized_spread=function(_,rot)return rot end},_talent_extension={has_special_rule=function()return false end},_base_fire_configurations=a.fire_configurations or {a.fire_configuration},_fire_special_configurations=a.fire_special_configuration and {a.fire_special_configuration},_multi_fire_mode=a.multi_fire_mode or multi.single,
   _shoot=function()shot_requests=shot_requests+1 end,_warp_charge_component=components.warp_charge,_start_warp_charge_action=Base._start_warp_charge_action,_pay_warp_charge_cost_immediate=Base._pay_warp_charge_cost_immediate,_add_heat=Shoot._add_heat,_handle_shot_concluded_stats=noop,_muzzle_fx_source=noop,_reference_attachment_id=noop,_check_for_critical_strike=noop,_check_for_auto_critical_strike=noop,_check_for_auto_critical_strike_end=noop,_play_muzzle_smoke=noop,_play_shoot_sound=noop,_update_looping_shoot_sound=noop,_set_charge_animation_variable=noop,_update_sound_reflection=noop,_play_muzzle_flash_vfx=noop}
  if a.kind=='vent_overheat' or a.kind=='vent_warp_charge' then
   o._player=player_obj;o._vent_fx_source_name='controlled_cosmetic_boundary'
   if a.kind=='vent_overheat' and a.venting_fx and a.venting_fx.looping_vfx_alias then components[a.venting_fx.looping_vfx_alias]={spawner_name='n/a'} end
  end
  if a.kind=='reload_state' and ReloadState then
   setmetatable(o,{__index=ReloadState})
   o._action_reload_component={}
   o._animation_extension={anim_event_1p=noop}
   o._dialogue_input={get_event_data_payload=noop,trigger_dialogue_event=noop}
  end
  if a.kind=='overload_charge' or a.kind=='overload_charge_target_finder' or (blast_scope and a.kind=='overload_charge_position_finder') then
   local m=a.overload_module_class_name=='overheat' and heatmodule or a.overload_module_class_name=='warp_charge' and warpmodule
   if m then o._overload_module=setmetatable({},{__index=m});o._overload_module:init(false,player,a,slot) end
   if blast_scope and a.kind=='overload_charge_position_finder' then
    o._position_finder_module=setmetatable({},{__index=BlastModule});o._position_finder_module:init(false,{},player,components.action_module_position_finder,a)
   end
   if a.kind=='overload_charge_target_finder' then
    assert(o._overload_module,'native overload module absent')
    local cls=assert(target_modules[a.target_finder_module_class_name]);o._targeting_module=setmetatable({},{__index=cls})
    o._targeting_module:init(false,nil,player,components.action_module_target_finder,a)
   end
  end
  if a.kind=='spawn_projectile' and a.use_charge then
   o._pay_warp_charge_cost_immediate=function(self,tt,level)
    local event=started[#started];if event and event.action==an and event.context==wa.action_context_id then event.consumed_charge16=level end
    return Base._pay_warp_charge_cost_immediate(self,tt,level)
   end
  end
  if blast_scope and a.kind=='trigger_explosion' then
   o._is_server=true;o._action_module_position_finder_component=components.action_module_position_finder;o._explode=ExplosionAction._explode
   o._pay_warp_charge_cost_immediate=function(self,tt,level)started[#started].consumed_charge16=level;return Base._pay_warp_charge_cost_immediate(self,tt,level) end
  end
  o.start=function(self,settings,tt,scale,params)
   started[#started+1]={action=an,t=tt,raw=params.used_input,context=wa.action_context_id,
    previous=wa.previous_action_name,transition=wa.transition_type,charge_at_transition16=charge.charge_level}
   if blast_scope and a.kind=='overload_charge_position_finder' then BlastCharge.start(self,settings,tt,scale,params)
   elseif blast_scope and a.kind=='trigger_explosion' then ExplosionAction.start(self,settings,tt,scale,params);shot_requests=shot_requests+1;observe_damage_action(an,a,nil)
   elseif lightning_scope and a.kind=='chain_lightning' then Lightning.start(self,settings,tt,scale,params)
   elseif a.kind=='flamer_gas_burst' then FlameBurst.start(self,settings,tt,scale,params)
   elseif a.kind=='flamer_gas' and name=='forcestaff_p2_m1' then Flame.start(self,settings,tt,scale,params);started[#started].stream_start17=charge.charge_level
   elseif a.kind=='vent_warp_charge' then VentWarp.start(self,settings,tt,scale,params)
   elseif a.kind=='vent_overheat' then VentHeat.start(self,settings,tt,scale,params)
   elseif a.kind=='reload_state' and ReloadState then ReloadState.start(self,settings,tt,scale,params)
   elseif a.kind=='charge_ammo' then ChargeAmmo.start(self,settings,tt,scale,params)
   elseif a.kind=='overload_charge_target_finder' then OverloadTargetFinder.start(self,settings,tt,scale,params)
   elseif a.kind=='overload_charge' then Overload.start(self,settings,tt,scale,params)
   elseif a.kind=='charge' then Charge.start(self,settings,tt,scale,params)
   elseif a.kind=='spawn_projectile' then Spawn.start(self,settings,tt,scale,params)
   elseif shoot_kinds[a.kind] then Shoot.start(self,settings,tt,scale,params)
   elseif a.kind=='aim' then alt.is_active=true
   elseif a.kind=='unaim' then alt.is_active=false
   elseif a.kind=='reload_state' or a.kind=='reload_shotgun' then error('native reload execution outside fixture') end
  end
  o.fixed_update=function(self,dt0,tt,elapsed,fr)
   if blast_scope and a.kind=='overload_charge_position_finder' then
    BlastCharge.fixed_update(self,dt0,tt,elapsed,fr);blast_observations.updates=blast_observations.updates+1
    if hooks17.fixed_update then hooks17.fixed_update(self,dt0,tt,elapsed,fr) end
   elseif lightning_scope and a.kind=='chain_lightning' then return Lightning.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='flamer_gas_burst' then return FlameBurst.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='flamer_gas' and name=='forcestaff_p2_m1' then return Flame.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='vent_warp_charge' then return VentWarp.fixed_update(self,dt0,tt,elapsed)
   elseif a.kind=='vent_overheat' then return VentHeat.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='reload_state' and ReloadState then return ReloadState.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='charge_ammo' or a.kind=='charge' then return Charge.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='overload_charge_target_finder' then return OverloadTargetFinder.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='overload_charge' then return Overload.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='spawn_projectile' then local before=self._shooting_status_component.num_shots;Spawn.fixed_update(self,dt0,tt,elapsed);local delta=self._shooting_status_component.num_shots-before;shot_requests=shot_requests+delta;if delta>0 then observe_damage_action(an,a,nil) end;return
   elseif shoot_kinds[a.kind] then return Shoot.fixed_update(self,dt0,tt,elapsed,fr) end
  end
  o.finish=function(self,reason,d,tt,elapsed)
   finished[#finished+1]={action=an,reason=reason,t=tt,context=wa.action_context_id,start=wa.start_t}
   if blast_scope and a.kind=='overload_charge_position_finder' then BlastCharge.finish(self,reason,d,tt,elapsed)
   elseif blast_scope and a.kind=='trigger_explosion' then ExplosionAction.finish(self,reason,d,tt,elapsed)
   elseif lightning_scope and a.kind=='chain_lightning' then Lightning.finish(self,reason,d,tt,elapsed,a)
   elseif a.kind=='flamer_gas_burst' then FlameBurst.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='flamer_gas' and name=='forcestaff_p2_m1' then for i=#started,1,-1 do if started[i].action==an and started[i].context==wa.action_context_id then started[i].stream_residual17=charge.charge_level;break end end;Flame.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='vent_warp_charge' then VentWarp.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='vent_overheat' then VentHeat.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='reload_state' and ReloadState then ReloadState.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='charge_ammo' or a.kind=='charge' then Charge.finish(self,reason,d,tt,elapsed) elseif a.kind=='overload_charge_target_finder' then OverloadTargetFinder.finish(self,reason,d,tt,elapsed,a) elseif a.kind=='overload_charge' then Overload.finish(self,reason,d,tt,elapsed) elseif a.kind=='spawn_projectile' then Spawn.finish(self,reason,d,tt,elapsed) end
  end
  if lightning_scope and a.kind=='chain_lightning' then
   o._is_server=true;o._action_settings=a;o._targeting_module_component=components.action_module_target_finder
   local cls=assert(target_modules[a.target_finder_module_class_name]);o._targeting_module=setmetatable({},{__index=cls})
   o._targeting_module:init(true,nil,player,components.action_module_target_finder,a)
   o._temp_targets={};o._hit_units={};o._next_jump_time=0
   o._func_context={action_settings=a,buff_extension=buff,hit_units=o._hit_units,player_unit=player}
   o._play_shoot_sound=noop;o._start_looping_shoot_sound=noop;o._play_jump_sound=noop
   o._first_person_component.rotation={};o._jump_on_add_func=noop
   setmetatable(o,{__index=Lightning});o:_create_chain_root_node(a);o.running_action_state=Lightning.running_action_state
  elseif a.kind=='flamer_gas_burst' then
   o._is_server=false;o._target_damage_times={};o._target_hit_mass_lerp_t={};o._target_actors={};o._target_dot_stacks={};o._target_dot_damage_times={}
   o._action_module_position_finder_component={};o._action_flamer_gas_component={};o._block_component={}
   o._acquire_targets=function(self,tt)self._action_module_position_finder_component.position_valid=false end
   o._shoot=function(self,...)FlameBurst._shoot(self,...);shot_requests=shot_requests+1 end
   setmetatable(o,{__index=FlameBurst})
  elseif a.kind=='flamer_gas' and name=='forcestaff_p2_m1' then
   o._is_server=false;for _,k in ipairs({'_target_indexes','_target_hit_mass_lerp_t','_target_actors','_target_damage_times','_target_frame_counts','_target_dot_stacks'}) do o[k]={} end
   o._action_module_position_finder_component={};o._action_flamer_gas_component={};o._block_component={}
   o._acquire_targets=function(self,tt)self._action_module_position_finder_component.position_valid=false end
   o.running_action_state=Flame.running_action_state
   o._update_delta_charge=function(self,fc,step)
    local before=charge.charge_level;Shoot._update_delta_charge(self,fc,step)
    local ev=started[#started];if ev and ev.context==wa.action_context_id then ev.stream_consumed17=(ev.stream_consumed17 or 0)+math.max(0,before-charge.charge_level) end
   end
   o._shoot=function(self,...)Flame._shoot(self,...);shot_requests=shot_requests+1;local ev=started[#started];if ev and ev.context==wa.action_context_id and ev.first_stream_charge17==nil then ev.first_stream_charge17=select(4,...) end end
   setmetatable(o,{__index=Flame})
  elseif name=='shotgun_p2_m3'  and a.kind=='shoot_pellets' then
   o._action_shoot_pellets_component={num_pellets_fired=0};o._set_haptic_trigger_template=noop
   o._shoot=function(self,...)if self._action_shoot_pellets_component.num_pellets_fired==0 then shot_requests=shot_requests+1 end;pellet_frames=pellet_frames+1 end
   setmetatable(o,{__index=Pellet})
  elseif a.kind=='vent_warp_charge' then o.running_action_state=VentWarp.running_action_state
  elseif a.kind=='vent_overheat' then o.running_action_state=VentHeat.running_action_state;o._deal_damage=VentHeat._deal_damage
  elseif a.kind=='overload_charge_target_finder' or (blast_scope and a.kind=='overload_charge_position_finder') then o.running_action_state=Charge.running_action_state
  elseif a.kind=='overload_charge' then o.running_action_state=Overload.running_action_state
  elseif a.kind=='charge' then o.running_action_state=Charge.running_action_state
  elseif a.kind=='spawn_projectile' then setmetatable(o,{__index=Spawn});o.running_action_state=Spawn.running_action_state
  elseif a.kind=='charge_ammo' then o.running_action_state=ChargeAmmo.running_action_state
  elseif shoot_kinds[a.kind] then setmetatable(o,{__index=Shoot}) end
  local original_shoot=o._shoot
  if original_shoot then
   o._shoot=function(self,...)
    local count=shot_requests
    local out=table.pack(original_shoot(self,...))
    if shot_requests>count then observe_damage_action(an,a,select(6,...)) end
    return table.unpack(out,1,out.n)
   end
  end
  objects[an]=o
 end
 local equipment
 if equipment_override then
  local setup=assert(loadfile(hroot..'/staff_equipment18.lua'))()
  equipment=setup{nreq=nreq,source=source,catalog=catalog,extract=extract,noop=noop,player=player,
   visual=visual,visual_contract=visual_contract,data_env=data_env,weapon_extension=ext,handler=h,
   inventory=inv,parser=parser,template=template,parser_templates=parser_templates,slot_component=slot,
   components=components,objects=objects,condition=cond,action_component=wa,buff=buff,alternate_fire=alt,input=input}
  init_parser()
 end
 local default_weapon={inventory_slot_component=slot,weapon_template=template,actions=objects,condition=cond}
 local function step(values)
  local weapon=equipment and equipment.slots[inv.wielded_slot] or default_weapon
  raw=values
  parser:fixed_update(player,dt,t,frame)
  h:update_actions(frame,'weapon_action',weapon.condition,weapon.weapon_template.actions,weapon.actions,
   {slot_name=inv.wielded_slot,player_unit=player,weapon=weapon})
  h:fixed_update(dt,t,weapon.condition,frame)
  frame=frame+1;t=frame*dt
 end
 local mod={_cached_player=player_obj,_target={unit=target,distance=2,hit_zone='torso',template_name=name},_release_until=0,_stats={},_fire_cycle=cycle,_native_input146=NativeInput}
 if blast_scope then function mod:hook_safe(class,method,fn)if class=='ActionOverloadChargePositionFinder' then hooks17[method]=fn end end end
 function mod:info()end
 function mod:warning()end
 function mod:is_enabled()return true end
 function mod:persistent_table()return {} end
 function mod:io_dofile(p)return modfile(p:match('([^/]+)$'))end
 local keys={'action_one_pressed','action_one_hold','action_one_release','weapon_reload_pressed','weapon_reload_hold','action_two_pressed','action_two_hold','weapon_extra_pressed','weapon_extra_hold','weapon_extra_release','weapon_reload_release','quick_wield'}
 local lookup={};for i,k in ipairs(keys)do lookup[k]=i end
 local handler={_player=player_obj,_action_lookup=lookup}
 local service={};local physical={};local disabled=false;local ray=true
 local function cache_value(_,c,i,k)local v=c[lookup[k]];return v and v[i]==true or false,v end
 local shared={mod=mod,_read_component=function(_,k)return components[k]end,_player_is_local_human=function(p)return p==player_obj end,_safe_extension_resimulating=function(d)return d.is_resimulating end,_now=function()return t end,_input_bool=function(_,k)return physical[k]==true end,_physical_hold=function(_,k)return physical[k]==true,physical[k]~='UNKNOWN'end,_fire_input_allowed=function()return true end,_safe_setting=function(k,v)if k=='auto_fire' then return not disabled end;return v end,_smartdefense_busy=function()return false end,_companion_owns_view=function()return false end,_trigger_activation_ok19=function()return not disabled end,_health_alive=function()return true end,_weapon_is_ranged=function()return true end,_target_alive=function(u)return u==target end,_hook_camera=function()return {},{}end,_fire_alignment=function()return ray end,_direct_enemy19=function()return ray and target or nil end,_weapon_aim_profile=function()return {}end,FIRE_MANUAL_ACTIONS={'weapon_reload_pressed','weapon_reload_hold','weapon_extra_pressed','quick_wield','action_two_pressed'}}
 local lifecycle=NativeInput.new_lifecycle(shared,cache_value)
 local function tick(phys,controller)
  physical=phys or {};local c={};for i,k in ipairs(keys)do c[i]={[1]=physical[k]==true}end
  local owned=controller(c);local result={};for i,k in ipairs(keys)do result[k]=c[i][1] end
  local before_charge=charge.charge_level;local before_count=#started
  step(result);if #started>before_count and result.action_one_pressed then started[#started].charge_at_legal_fire_request17=before_charge end;return owned,result
 end
 local f={template=template,wa=wa,slot=slot,charge=charge,shot=shot,handler=handler,ext=ext,parser=parser,lifecycle=lifecycle,step=step,tick=tick,started=started,finished=finished,shared=shared,cache_value=cache_value,now=function()return t end,shots=function()return shot_requests end,Ammo=Ammo,keys=keys,player=player,target=target,alt=alt,mod=mod,service=service,warp=components.warp_charge,equipment=equipment}
 function f:registered_tick(phys,callback)return tick(phys,function(c)return callback(handler,c,service,1)end)end
 function f:controller()return assert(find_controller(shared._inject_fire,name:match('^forcestaff_') and 'staff69' or 'plasma114',{}))end
 function f:targeting_observations()return targeting_reads,components.action_module_target_finder.target_unit_1 end
 function f:chain_observations()return chain_stats end
 function f:blast_observations()return blast_observations end
 function f:observed_identities()return observed_identities()end
 function f:special_observations()return special_activations,special_deactivations,pellet_frames end
 function f:charge_tick(phys)return tick(phys,function(c)return lifecycle:tick(handler,c,service,1)end)end
 function f:set_ray(v)ray=v end
 function f:set_disabled(v)disabled=v end
 function f:ledger()
  -- Controlled spatial input; no replacement of the actual native resolver,
  -- resource gate, target relation, controller or parser. Ray can be lost.
  Vector3=fixture_vector
  local origin,direction,point=vec(0,0,0),vec(0,1,0),vec(0,2,0)
  if blast_scope then origin=components.first_person.position;direction=Quaternion.forward() end
  local side={enemy_units_lookup={[target]=true}}
  Managers.state.extension.system=function(_,k)
   if k=='side_system' then return {side_by_unit={[player]=side}} end
   if lightning_scope and k=='broadphase_system' then
    return {broadphase={query=function(_,pos,radius,out,names)
     chain_stats.broadphase_queries=chain_stats.broadphase_queries+1
     -- Single controlled world target; return only geometrically present
     -- entities, no fabricated additional victims or damage results.
     if HEALTH_ALIVE[target] and Vector3.distance_squared(pos,point)<=radius*radius then out[1]=target;return 1 end
     return 0
    end}}
   end
  end
  if lightning_scope then
   side.relation_side_names=function(_,relation)assert(relation=='enemy');return {'controlled_enemy'}end
   controlled_target_observation=function()
    local tpl=native_smart_targeting.smart_targeting_template(t,wa,components.combat_ability_action,components.grenade_ability_action)
    local pt=tpl and tpl.precision_target
    if not pt or not ray or not HEALTH_ALIVE[target] then return nil end
    local delta=point-origin;local distance=Vector3.length(delta)
    local facing=math.acos(math.clamp((direction.x*delta.x+direction.y*delta.y+direction.z*delta.z)/distance,-1,1))
    if distance>=pt.min_range and distance<pt.max_range and facing<=pt.max_angle then return target end
   end
  end
  get_mod=function()return nil end
  WeaponTemplate=wtdep
  _G.Ammo=Ammo
  shared._normalize=function(v)return v end
  shared._hook_camera=function()return origin,direction end
  shared._shot_first_hit=function()if ray then return target,point,'torso' end end
  shared._current_center_first_hits=function(_,_,u)if ray and u==target then return true,target,point,'torso' end;return false end
  shared._candidate_point=function(x)if x and x.unit==target then return point end end
  shared._unit_pos=function(u)if u==target then return point elseif u==player then return origin end end
  shared._ray_first_hit=function(_,_,u)if ray and u==target then return true,target,point,'torso' end;return false end
  shared._enemy_units=function()return {target}end
  shared._angle=function(a,b)local d=(a.x*b.x+a.y*b.y+a.z*b.z)/(Vector3.length(a)*Vector3.length(b));return math.acos(math.clamp(d,-1,1))end
  shared._enemy_settings=function()return 6 end
  shared._natural_weakspot=function()return false end
  shared._damage_cache_estimate=function()return nil end
  shared._breed=function(u)if u==target then local tags=f.priority_tags or (f.priority_target and {elite=true,monster=true} or {});return {name='fixture_enemy',tags=tags},'fixture_enemy',tags end end
  shared._health_alive=function(u)return u==player or u==target end
  shared._armor_type=function()return 'unarmored' end
  shared._current_health=function()return 100 end
  shared._is_training_mode=function()return false end
  shared._shot_snapshot=function()return {ammo=Ammo.current_ammo_in_clips(slot),fire_t=shot.fire_last_t,ammo_t=slot.last_ammunition_usage}end
  shared._stop_fire_simulation=function()mod._fire_ticket=nil end
  shared._fire_note=noop
  shared._observe_shot=noop
  shared._input_service=function()return service end
  shared._range_plan146=function()return {search=20}end
  shared.CLOSE_BURSTER_NAMES={}
  shared.CFG={}
  -- Run the existing production profile function and its local helpers as a
  -- contiguous source scope, without executing unrelated settings migrations.
  local profile_path=root..'/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua'
  local pf=assert(io.open(profile_path,'rb'));local code=pf:read('*a');pf:close()
  local first=assert(code:find('    function _action_damage_profiles(action)',1,true))
  local last=assert(code:find('    -- V4.5.21: a narrow profile',first,true))
  Action=nreq('scripts/utilities/action/action')
  setmetatable(shared,{__index=_G})
  assert(load(code:sub(first,last-1),'@production-profile-scope','t',shared))()
  if forecast16 then
   -- Controlled no-buff, non-critical target at a source-derived native health
   -- boundary. Only damage-relevant breed fields are projected; animation,
   -- navmesh, engine hit physics and actual damage delivery remain unavailable.
   local bname=blast_scope and 'chaos_ogryn_bulwark' or 'chaos_ogryn_executor'
   local bs=source('scripts/settings/breed/breeds/chaos/'..bname..'_breed.lua')
   local hs=source('scripts/settings/difficulty/minion_difficulty_settings.lua')
   local hp_value=hs:match(bname..' = (%b{})') or hs:match(bname..' = (_elite_health_steps%b())')
   local he=assert(hs:match('(local function _elite_health_steps%(.-\nend)'))
   local hp=assert(load(he..'\nreturn '..assert(hp_value)))()[1]
   local armor=nreq('scripts/settings/damage/armor_settings')
   local breeds=nreq('scripts/settings/breed/breed_settings')
   local weak=nreq('scripts/settings/damage/weakspot_settings')
   local zones=nreq('scripts/utilities/attack/hit_zone')
   local benv=setmetatable({armor_types=armor.types,breed_types=breeds.types,breed_tags=breeds.tags,
    hit_zone_names=zones.hit_zone_names,weakspot_types=weak.types},{__index=_G})
   local function native_field(field)
    local value=bs:match('\n\t'..field..' = (%b{})') or bs:match('\n\t'..field..' = ([^,\n]+),')
    return value and assert(load('return '..value,'@native-breed:'..field,'t',benv))()
   end
   local breed={name=bname,breed_type=native_field('breed_type'),tags=native_field('tags'),armor_type=native_field('armor_type'),
    hitzone_armor_override=native_field('hitzone_armor_override'),hit_zone_weakspot_types=native_field('hit_zone_weakspot_types'),
    hit_zone_damage_multiplier=native_field('hit_zone_damage_multiplier'),damage_multiplier=native_field('damage_multiplier')}
   local human=source('scripts/settings/breed/breeds/human_breed.lua')
   local player_breed={name='human',breed_type=assert(load('return '..assert(human:match('breed_type = ([^,\n]+),')),'@native-human-type','t',benv))()}
   deps['scripts/settings/breed/breeds']={[bname]=breed,human=player_breed}
   local havoc=source('scripts/settings/havoc/havoc_mutator_local_settings.lua')
   deps['scripts/settings/havoc/havoc_mutator_local_settings']={mutator_havoc_rotten_armor={breed_armor_type_overrides=assert(load('return '..assert(havoc:match('breed_armor_type_overrides = (%b{})'))))()}}
   BLACKBOARDS={};HEALTH_ALIVE={[player]=true,[target]=true};ALIVE=HEALTH_ALIVE
   -- Inferno: 10% of native executor health is 135 HP. The actual
   -- conditional effect range for this armor is 103.425 at .65 and 138.425 at 1.
   -- Keep the original .25 probe available through the explicit argument.
   local default_fraction16=.25
   if arg[5]=='specialized_adaptive_partial_low' and name=='forcestaff_p3_m1' then default_fraction16=.12
   elseif arg[5]=='specialized_adaptive_primary_sufficient' then default_fraction16=.005
   elseif arg[5]=='specialized_adaptive_stronger_partial_charge' then default_fraction16=({forcestaff_p1_m1=.19,forcestaff_p2_m1=.05,forcestaff_p3_m1=.18,forcestaff_p4_m1=.15})[name] or .25
   elseif name=='forcestaff_p2_m1' and arg[5]=='specialized_adaptive_full_charge_high_value' then default_fraction16=.10 end
   local health_fraction16=tonumber(arg[6]) or default_fraction16
   if replace_charge or arg[5]=='specialized_adaptive_repeated_cycles' or arg[5]=='specialized_adaptive_manual_override' or arg[5]=='specialized_adaptive_native_rejection' then
    health_fraction16=({forcestaff_p1_m1=.09,forcestaff_p2_m1=.05,forcestaff_p3_m1=.12,forcestaff_p4_m1=.15})[name]
   end
   if adaptive_boundary then
    -- Voidstrike's native .35 effect forecast is about 175 HP against
    -- this breed. The 10% and 20% observed health states straddle it.
    local low=({forcestaff_p1_m1=.09,forcestaff_p2_m1=.05,forcestaff_p3_m1=.12,forcestaff_p4_m1=.10})[name]
    local high=({forcestaff_p1_m1=.30,forcestaff_p2_m1=.10,forcestaff_p3_m1=.18,forcestaff_p4_m1=.20})[name]
    health_fraction16=adaptive_boundary=='target_value_increase' and low or high
    f.apply_health_boundary=function()
     health_fraction16=adaptive_boundary=='target_value_increase' and high or low
     return hp*health_fraction16
    end
   end
   if equipment then f.set_primary_opportunity=function()health_fraction16=.005 end end
   if staff_mode_transition or staff_resource_depletion then
    health_fraction16=.005
   end
   if staff_mode_transition then
    f.enter_secondary_context=function()
     health_fraction16=({forcestaff_p1_m1=.09,forcestaff_p2_m1=.05,
      forcestaff_p3_m1=.12,forcestaff_p4_m1=.15})[name]
     return hp*health_fraction16
    end
   end
   assert(health_fraction16>0 and health_fraction16<=1)
   local target_health={current_health=function()return hp*health_fraction16 end,current_health_percent=function()return health_fraction16 end}
   if adaptive_boundary then shared._current_health=target_health.current_health end
   local prev_has=ScriptUnit.has_extension
   ScriptUnit.has_extension=function(u,k)
    if u==target then if k=='health_system' then return target_health end;return nil end
    return prev_has(u,k)
   end
   shared._breed=function(u)if u==target then return breed,bname,breed.tags elseif u==player then return player_breed,'human',{} end end
   local wtsettings=nreq('scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings')
   ext.damage_profile_lerp_values=function()return {[wtsettings.DEFAULT_LERP_VALUE]=wtsettings.DEFAULT_FALLBACK_LERP_VALUE}end
   shared.Action=Action;shared.ArmorSettings=armor;shared.Armor=nreq('scripts/utilities/attack/armor')
   shared.AttackSettings=nreq('scripts/settings/damage/attack_settings')
   shared.Weakspot=nreq('scripts/utilities/attack/weakspot')
   shared.DamageProfile=nreq('scripts/utilities/attack/damage_profile')
   shared.DamageCalculation=nreq('scripts/utilities/attack/damage_calculation')
   package.loaded['scripts/settings/action/action_handler_settings']=nreq('scripts/settings/action/action_handler_settings')
   package.loaded['scripts/settings/equipment/weapon_action_handler_data']=hd
   modfile('SmartAimingDamageAndWeakspots')(shared)
   local df,ef=shared._staff_damage_forecast28,shared._staff_effect_forecast28
   local obs,seen={},{}
   local function record16(v) if not seen[v] then seen[v]=true;obs[#obs+1]=v end end
   local old_info=mod.info;mod.info=function(self,fmt,...)if fmt:find('SMARTDAMAGE122',1,true) then print('NATIVE_FORECAST_DIAGNOSTIC16',string.format(fmt,...))end;return old_info(self,fmt,...)end
   shared._staff_damage_forecast28=function(...)
    local a,b=df(...);local args={...};record16('damage:'..tostring(args[4])..':'..tostring(args[5])..':'..tostring(a));return a,b
   end
   shared._staff_effect_forecast28=function(...)
    local a=ef(...);local args={...};record16('effect:'..tostring(args[4])..':'..tostring(args[5])..':'..tostring(a and a.damage_min));return a
   end
   local previous_load=mod.io_dofile
   function mod:io_dofile(path)
    local result=previous_load(self,path)
    if path:match('SmartStaffPolicy$') and type(result.plan_native28)=='function' then
     local plan=result.plan_native28
     result.plan_native28=function(wt,d,e)
      local chosen=plan(wt,d,e)
      local items={}
      local function item(x) if x then items[#items+1]=table.concat({x.mode,tostring(x.fraction),tostring(x.damage),tostring(x.lead),tostring(x.cost),tostring(x.stream_seconds)},':') end end
      item(e.primary);for _,v in ipairs(e.secondaries or {}) do item(v)end
      record16('plan:hp='..tostring(e.hp)..':peril='..tostring(e.peril)..':options='..table.concat(items,'/')..':selected='..tostring(chosen and chosen.mode)..':'..tostring(chosen and chosen.fraction)..':ttk='..tostring(chosen and chosen.ttk)..':sequence='..tostring(chosen and chosen.sequence))
      return chosen
     end
    end
    return result
   end
   f.forecast16=obs;f.forecast_hp16=hp*health_fraction16
   print('NATIVE_FORECAST_SETUP16',bname,hp,breed.armor_type,'health_fraction',health_fraction16,'native damage/effect functions; no engine damage')
  end
  modfile('SmartAimingTriggerAndLedger')(shared)
  function self:full_tick(phys)return tick(phys,function(c)return shared._inject_fire(handler,c,service,1)end)end
  return mod._trigger49
 end
 return f
end

local function run_charge_case(tpl,name,scenario)
 local f=controller_fixture(tpl,name);f:ledger();local p=assert(f.mod._ranged_lifecycle146)
 local route=assert(modfile('SmartAimingNativeInput').charge_route(tpl,'none',false,modfile('SmartAimingNativeInput').live_validator(tpl,f.wa,f.ext,f.player,f.now())),'no native charge route')
 local manual={action_one_pressed=true,action_one_hold=true}
 if scenario=='manual_existing' then
  f.step({action_one_hold=true});assert(f.wa.current_action_name==route.charge_name,'native manual root failed: '..f.wa.current_action_name)
  local _,r=f:full_tick(manual);assert(not p.pending and r.action_one_pressed and r.action_one_hold,'manual native charge captured')
  return true,'manual native charge untouched; context='..f.wa.action_context_id
 end
 local _,r=f:full_tick(scenario=='initial_conflict' and manual or {})
 if not p.pending then return false,'native start not requested; physical='..tostring(r.action_one_hold)..'; action='..f.wa.current_action_name end
 assert(f.wa.current_action_name==route.charge_name,'native parser did not start charge: '..f.wa.current_action_name)
 local ctx=f.wa.action_context_id;local start=f.wa.start_t
 local _,first=f:full_tick({});assert(p.pending,'no acknowledged charge owner')
 if scenario=='existing_generation' then
  f.wa.action_context_id=ctx+1;f.wa.start_t=f.now();local _,r2=f:full_tick(manual)
  return not p.pending and r2.action_one_pressed and r2.action_one_hold,'external native generation changed; raw manual passthrough'
 end
 local emitted=false;local held=0;local released=false
 for i=1,180 do
  local phys=(scenario=='release_conflict' and i%2==0) and {action_one_release=true} or (scenario=='initial_conflict' and manual or {})
  local _,rr=f:full_tick(phys)
  if f.wa.current_action_name==route.charge_name then
   if not rr.action_one_hold or rr.action_one_release then return false,'premature hold/release conflict' end;held=held+1
  elseif f.wa.current_action_name==route.shot_name then emitted=true;released=not rr.action_one_hold and not rr.action_one_release;break
  else break end
 end
 if not emitted then return false,'charge did not reach shoot action; action='..f.wa.current_action_name..'; hold_frames='..held end
 local ammo_before=30;f:full_tick({});f:set_disabled(true);for i=1,100 do f:full_tick({});if f.wa.current_action_name=='none' and not p.pending then break end end
 local shots=f.shots();local terminal=f.wa.current_action_name=='none';local ammo=f.Ammo.current_ammo_in_clips(f.slot)
 return released and shots==1 and ammo<ammo_before and terminal,'charge_start='..start..'; charge_context='..ctx..'; hold_frames='..held..'; shots='..shots..'; ammo='..ammo..'; terminal='..tostring(terminal)..'; raw_release_protocol='..route.release_raw..'=false; native_shot_identities='..f:observed_identities()
end

local function run_responsive_case(tpl,name,scenario)
 local f=controller_fixture(tpl,name);local trigger=f:ledger()
 local profile=f.shared._weapon_aim_profile(f.player)
 if not profile or not responsive.supports(profile) or not profile.resources then return nil,'native root not resolved to supported responsive mode; reason='..tostring(profile and profile.mode_reason)..'; mode='..tostring(profile and profile.mode and profile.mode.cadence) end
 local mode=profile.mode.cadence;local expected=profile.damage_action_name
 local raw=modfile('SmartAimingNativeInput').fire_route(tpl,'none',expected,modfile('SmartAimingNativeInput').live_validator(tpl,f.wa,f.ext,f.player,f.now()))
 if not raw then return nil,'native root not admitted' end
 local want=mode=='auto' and 3 or mode=='burst' and profile.mode.max_shots or 1
 if type(want)~='number' or want<1 then return nil,'native burst count unavailable' end
 local initial=scenario=='initial_conflict' and {action_one_pressed=true,action_one_hold=true} or {}
 f:full_tick(initial)
 if not trigger.pending or f.wa.current_action_name~=expected then return false,'native start missing; mode='..mode..'; expected='..expected..'; action='..f.wa.current_action_name..'; reason='..tostring(f.mod._fire_gate_last_reason) end
 local started=f.wa.start_t;local ctx=f.wa.action_context_id;local p=trigger.pending
 local frames=0;local observed=false
 for i=1,240 do
  if f.shots()>=want and mode=='auto' then f:set_ray(false) end
  local phys=(scenario=='initial_conflict' and (i==1 or i%3==0) and f.shots()<want) and {action_one_pressed=true,action_one_hold=true} or {}
  f:full_tick(phys);frames=i;observed=observed or p.native_seen==true
  if not trigger.pending then break end
 end
 if trigger.pending then return false,'controller did not terminate; mode='..mode..'; shots='..f.shots() end
 f:set_disabled(true)
 for i=1,240 do f:full_tick({});if f.wa.current_action_name=='none' then break end end
 local native_starts=0;for _,r in ipairs(f.started)do if r.action==expected then native_starts=native_starts+1 end end
 local terminal=f.wa.current_action_name=='none'
 local shots=f.shots();local ammo=f.Ammo.current_ammo_in_clips(f.slot)
 local a,d,pf=f:special_observations();local special_ok=name~='shotgun_p2_m3' or (a==1 and d==1 and pf>0 and f.slot.special_active==false)
 return observed and terminal and shots==want and native_starts==1 and ammo<30 and special_ok,'mode='..mode..'; action='..expected..'; config='..tostring(profile.mode_key)..'; native_start='..started..'; context='..ctx..'; native_starts='..native_starts..'; shots='..shots..'; observed='..tostring(observed)..'; frames='..frames..'; ammo='..ammo..'; terminal='..tostring(terminal)..'; trigger_starts='..tostring(trigger.stats.starts)..'; before_start='..tostring(p.before_start146)..'; request_native='..tostring(p.request_native_t146)..'; native_seen='..tostring(p.native_seen)..'; reason='..tostring(trigger.stats.cancel_unconfirmed)..'; manual='..tostring(trigger.stats.cancel_manual)..'; special_activations='..a..'; special_deactivations='..d..'; pellet_frames='..pf
end

local function native_vent(tpl,f,mode)
  local a=tpl.actions.action_vent;assert(a and (a.kind=='vent_overheat' or a.kind=='vent_warp_charge'))
  local raw=assert(tpl.action_inputs[a.start_input].input_sequence[1].input)
  local function value()return mode=='staff' and f.warp.current_percentage or f.slot.overheat_current_percentage end
  local function state()return mode=='staff' and f.warp.state or f.slot.overheat_state end
  local before,shots_before=value(),f.shots();f:set_disabled(true)
  local legal=f.ext:action_input_is_currently_valid('weapon_action',a.start_input,raw,f.now())
  local started,minimum,decreasing,kept,terminal= nil,before,false,true,nil
  for _=1,1200 do
   local _,final=f:full_tick({[raw]=true})
   kept=kept and final[raw]==true
   if not started and f.wa.current_action_name=='action_vent' then started=f.started[#f.started] end
   if started then
    minimum=math.min(minimum,value());decreasing=decreasing or state()=='decreasing'
    for _,event in ipairs(f.finished)do if event.action==started.action and event.context==started.context then terminal=event;break end end
    if terminal or value()<=0 then break end
   end
  end
  for _=1,180 do
   if f.wa.current_action_name=='none' and state()=='idle' then break end
   f:full_tick({})
  end
  for _,event in ipairs(f.finished)do if started and event.action==started.action and event.context==started.context then terminal=event;break end end
  local ready=f.wa.current_action_name=='none' and state()=='idle'
  local primary_legal=false
  for _,action in pairs(tpl.actions)do
   local def=action.start_input and tpl.action_inputs[action.start_input]
   local r=def and def.input_sequence[1].input
   if r=='action_one_pressed' or r=='action_one_hold' then primary_legal=primary_legal or f.ext:action_input_is_currently_valid('weapon_action',action.start_input,r,f.now()) end
  end
  return legal and started~=nil and started.context>0 and started.raw==raw and kept and decreasing and minimum<before and minimum<=0 and terminal~=nil and ready and primary_legal and f.shots()==shots_before,
   'native_vent_kind='..a.kind..'; legal_input='..tostring(legal)..'; raw='..raw..'; context='..tostring(started and started.context)..'; native_resource='..before..'->'..minimum..'; decreasing='..tostring(decreasing)..'; terminal='..tostring(terminal and terminal.reason)..'; ready='..tostring(ready)..'; primary_legal='..tostring(primary_legal)..'; physical_preserved='..tostring(kept)..'; emissions='..(f.shots()-shots_before)
 end

local function run_specialized_case(tpl,name,scenario)
 local f=controller_fixture(tpl,name);local rt=f:ledger()
 local w=f.mod;local mode=name:match('^plasmagun') and 'plasma' or name:match('^forcestaff') and 'staff'
 if not mode then return nil,'not specialized' end
 if scenario=='vent_lifecycle' then
  -- Start within the native safe resource range.
  if mode=='staff' then f.warp.current_percentage=.25
  else f.slot.overheat_current_percentage=math.min(.25,tpl.overheat_configuration.thresholds.low*.5) end
  return native_vent(tpl,f,mode)
 end
 if scenario=='reload_lifecycle' and mode=='plasma' then
  local action=assert(tpl.actions.action_reload)
  local raw=assert(tpl.action_inputs[action.start_input].input_sequence[1].input)
  local function ammo()return f.Ammo.current_ammo_in_clips(f.slot)end
  f.Ammo.set_current_ammo_in_clips(f.slot,4)
  f.slot.current_ammunition_reserve=9
  f:set_ray(false)
  local legal=f.ext:action_input_is_currently_valid('weapon_action',action.start_input,raw,f.now())
  local _,final=f:full_tick({[raw]=true})
  local entered=f.started[#f.started]
  if not legal or not final[raw] or not entered or entered.action~='action_reload' or entered.raw~=raw then
   return nil,'physical plasma reload did not enter the native reload action'
  end
  local terminal,removed=nil,false
  for _=1,720 do
   f:full_tick({})
   removed=removed or ammo()==0 and f.slot.current_ammunition_reserve==13
   for _,event in ipairs(f.finished)do
    if event.context==entered.context and event.start==entered.t and event.action==entered.action then terminal=event end
   end
   if terminal and f.wa.current_action_name=='none' then break end
  end
  return terminal~=nil and terminal.reason=='action_complete' and f.wa.current_action_name=='none'
   and removed and ammo()==13 and f.slot.current_ammunition_reserve==0 and f.slot.overheat_current_percentage==0
   and f.shots()==0 and not rt.pending,
   'action='..entered.action..'; native_context='..entered.context..'; removed='..tostring(removed)
   ..'; clip=4->'..ammo()..'; reserve=9->'..f.slot.current_ammunition_reserve..'; heat=.1->'..f.slot.overheat_current_percentage
   ..'; terminal='..tostring(terminal and terminal.reason)..'; emissions='..f.shots()
 end
 local ctrl=f:controller()
 assert(ctrl,"missing actual controller")
 if mode=='plasma' and scenario=='mode_transition' then
  local function event(events,action)
   for _,entry in ipairs(events)do if entry.action==action then return entry end end
  end
  local function ammo()return f.Ammo.current_ammo_in_clips(f.slot)end
  local initial_ammo=ammo()
  local primary,primary_end
  for _=1,240 do
   f:full_tick({})
   if f.shots()==1 and ctrl.primary_ack==1 then
    primary=event(f.started,'action_shoot')
    f:set_ray(false)
   end
   primary_end=event(f.finished,'action_shoot')
   if primary and primary_end and not ctrl.primary_pending and f.wa.current_action_name=='none' then break end
  end
  local quick_root=event(f.started,'action_charge_direct')
  if not quick_root or not primary or not primary_end or primary_end.context~=primary.context
    or primary_end.start~=primary.t or f.wa.current_action_name~='none' or f.shots()~=1 or ctrl.primary_pending then
   return nil,'native automatic quick shot did not settle before the physical mode change'
  end
  local primary_ammo=ammo()
  f:set_ray(true)
  local brace,secondary,secondary_end
  local preserved=true
  for _=1,360 do
   local _,final=f:full_tick({action_two_hold=true})
   preserved=preserved and final.action_two_hold==true
   brace=brace or event(f.started,'action_charge')
   if f.shots()==2 and ctrl.charged_ack==1 then
    secondary=event(f.started,'action_shoot_charged')
    f:set_ray(false)
   end
   secondary_end=event(f.finished,'action_shoot_charged')
   if secondary and secondary_end and not ctrl.secondary_pending then break end
  end
  f:set_disabled(true)
  for _=1,180 do
   f:full_tick({})
   if f.wa.current_action_name=='none' then break end
  end
  return preserved and brace~=nil and brace.raw=='action_two_hold'
     and secondary~=nil and secondary.raw=='action_one_pressed' and secondary.context~=primary.context
     and secondary.t>primary_end.t and secondary_end~=nil and secondary_end.context==secondary.context
     and secondary_end.start==secondary.t and f.shots()==2 and ctrl.primary_ack==1 and ctrl.charged_ack==1
     and initial_ammo>primary_ammo and primary_ammo>ammo() and f.wa.current_action_name=='none' and not rt.pending,
   'route_controller=SmartPlasmaController; quick_root_context='..quick_root.context
    ..'; quick_shot_context='..primary.context..'; quick_terminal='..primary_end.reason
    ..'; physical_brace_context='..tostring(brace and brace.context)..'; charged_context='..tostring(secondary and secondary.context)
    ..'; charged_terminal='..tostring(secondary_end and secondary_end.reason)..'; preserved='..tostring(preserved)
    ..'; quick_ack='..tostring(ctrl.primary_ack)..'; charged_ack='..tostring(ctrl.charged_ack)
    ..'; ammo='..initial_ammo..'->'..primary_ammo..'->'..ammo()..'; native_shot_identities='..f:observed_identities()
 end
 if mode=='plasma' and (scenario=='active_ray_lost' or scenario=='active_trigger_disable' or scenario=='hard_override') then
  f.priority_target=true
  f.mod._target.breakpoint_shots=3
  local brace
  for _=1,90 do
   local _,final=f:full_tick({})
   local event=f.started[#f.started]
   if ctrl.owns_brace and final.action_two_hold and event and event.action=='action_charge'
     and event.context==f.wa.action_context_id and event.t==f.wa.start_t then brace=event end
   if brace and f.charge.charge_level>.12 then break end
  end
  if not brace or not ctrl.owns_brace or f.charge.charge_level<=.12 or f.shots()~=0 then
   return nil,'exact automatic native brace not observed before boundary'
  end
  local fraction=f.charge.charge_level
  local ammo=f.Ammo.current_ammo_in_clips(f.slot)
  if scenario=='hard_override' then
   local reload=assert(tpl.actions.action_reload)
   local raw=assert(tpl.action_inputs[reload.start_input].input_sequence[1].input)
   local legal=f.ext:action_input_is_currently_valid('weapon_action',reload.start_input,raw,f.now())
   local _,final=f:full_tick({[raw]=true,action_two_hold=true})
   local override=f.started[#f.started]
   if not legal or final[raw]~=true or final.action_one_pressed or final.action_two_hold~=true
      or not override or override.action~='action_reload' or override.raw~=raw or override.context==brace.context then
    return nil,'physical reload did not replace the exact native brace; legal='..tostring(legal)
     ..'; native='..tostring(override and override.action)..'; physical_preserved='..tostring(final[raw])
   end
   f:set_ray(false)
   local ended,settled
   local quiet=true
   for _=1,720 do
    local _,keys=f:full_tick({})
    quiet=quiet and not keys.action_one_pressed and not keys.action_one_hold
      and not keys.action_one_release and not keys.action_two_hold
    for _,event in ipairs(f.finished)do
     if event.context==brace.context and event.start==brace.t and event.action==brace.action then ended=event end
     if event.context==override.context and event.start==override.t and event.action==override.action then settled=event end
    end
    if ended and settled and f.wa.current_action_name=='none' then break end
   end
   return quiet and ended~=nil and ended.reason=='new_interrupting_action'
    and settled~=nil and settled.reason=='action_complete'
    and f.wa.current_action_name=='none' and not ctrl.owns_brace and not ctrl.secondary_pending
    and (ctrl.charged_ack or 0)==0 and f.shots()==0 and f.Ammo.current_ammo_in_clips(f.slot)>ammo,
    'route_controller=SmartPlasmaController; action='..override.action..'; physical='..raw..'; old_context='..brace.context
    ..'; new_context='..override.context..'; old_terminal='..tostring(ended and ended.reason)
    ..'; new_terminal='..tostring(settled and settled.reason)..'; no_stale_edges='..tostring(quiet)..'; emissions='..f.shots()
    ..'; ammo='..ammo..'->'..f.Ammo.current_ammo_in_clips(f.slot)
  end
  if scenario=='active_ray_lost' then f:set_ray(false) else f:set_disabled(true) end
  local quiet,terminal=true,nil
  for _=1,90 do
   local _,final=f:full_tick({})
   quiet=quiet and not final.action_one_pressed and not final.action_one_hold
    and not final.action_one_release and not final.action_two_hold
   for _,event in ipairs(f.finished)do
    if event.context==brace.context and event.start==brace.t and event.action==brace.action then terminal=event end
   end
  end
  return quiet and terminal~=nil and terminal.reason=='hold_input_released' and f.wa.current_action_name=='none'
   and not ctrl.owns_brace and not ctrl.secondary_pending and (ctrl.charged_ack or 0)==0
   and f.shots()==0 and f.Ammo.current_ammo_in_clips(f.slot)==ammo and #f.started==1,
   'route_controller=SmartPlasmaController; boundary='..scenario..'; active_native_brace=true; context='..brace.context
   ..'; fraction='..fraction..'; terminal='..tostring(terminal and terminal.reason)..'; no_stale_edges='..tostring(quiet)
   ..'; final_owner='..tostring(ctrl.owns_brace)..'; charged_ack='..tostring(ctrl.charged_ack)..'; emissions='..f.shots()
 end
 if (scenario=='empty_ammo' or scenario=='resource_depletion') and mode=='plasma' then
  local initial=scenario=='resource_depletion' and assert(tpl.actions.action_shoot.ammunition_usage_min) or 0
  local function ammo()return f.Ammo.current_ammo_in_clips(f.slot)end
  f.Ammo.set_current_ammo_in_clips(f.slot,initial)
  f.slot.current_ammunition_reserve=0
  local shot,terminal
  if initial>0 then
   for _=1,240 do
    f:full_tick({})
    for _,event in ipairs(f.started)do if event.action=='action_shoot' then shot=shot or event end end
    for _,event in ipairs(f.finished)do
     if shot and event.context==shot.context and event.start==shot.t and event.action==shot.action then terminal=event end
    end
    if terminal and not ctrl.primary_pending then break end
   end
   if not shot or not terminal or (ctrl.primary_ack or 0)~=1 or f.shots()~=1 or ammo()~=0 then
    return false,'last native plasma shot not settled; ammo='..ammo()..'; ack='..tostring(ctrl.primary_ack)..'; emissions='..f.shots()
   end
  end
  local direct,brace=tpl.actions.action_charge_direct,tpl.actions.action_charge
  local function denied(action)
   local raw=tpl.action_inputs[action.start_input].input_sequence[1].input
   return f.ext:action_input_is_currently_valid('weapon_action',action.start_input,raw,f.now())==false
  end
  local prior_starts,prior_shots=#f.started,f.shots()
  local quiet=true
  for _=1,150 do
   local _,final=f:full_tick({})
   quiet=quiet and not final.action_one_pressed and not final.action_one_hold and not final.action_one_release
    and not final.action_two_hold and not ctrl.primary_pending and not rt.pending
  end
  local direct_denied,brace_denied=denied(direct),denied(brace)
  return quiet and direct_denied and brace_denied and #f.started==prior_starts and f.shots()==prior_shots
   and f.wa.current_action_name=='none' and ammo()==0 and f.slot.current_ammunition_reserve==0,
   'route_controller=SmartPlasmaController; clip='..initial..'->'..ammo()..'; reserve=0'
   ..'; shot_context='..tostring(shot and shot.context)..'; ack='..tostring(ctrl.primary_ack)
   ..'; terminal='..tostring(terminal and terminal.reason)..'; emissions='..f.shots()
   ..'; direct_denied='..tostring(direct_denied)..'; brace_denied='..tostring(brace_denied)..'; quiet='..tostring(quiet)
 end
 local owned=0;local tick=ctrl.tick
 ctrl.tick=function(self,...)local r=tick(self,...);if r then owned=owned+1 end;return r end
 if scenario=='adaptive_high_peril' then
  f.priority_target=true;f.mod._target.breakpoint_shots=3;f.shared._current_health=function()return 1500 end
  local model=assert(modfile('SmartStaffPolicy').model(name));f.warp.current_percentage=.88;f.warp.starting_percentage=.88
  local unsafe_requests,charged=0,false
  for _=1,120 do
   local _,raw=f:full_tick({})
   if f.wa.current_action_name==model.charge_action then charged=true end
   if f.wa.current_action_name==model.fire_action then unsafe_requests=unsafe_requests+1 end
  end
  return not charged and unsafe_requests==0 and f.shots()==0 and not ctrl.owner,
   'initial_peril=.88; actual_peril='..f.warp.current_percentage..'; native_secondary_starts='..unsafe_requests..'; charge_admitted='..tostring(charged)..'; owner='..tostring(ctrl.owner)..'; emissions='..f.shots()..'; native_action='..f.wa.current_action_name
 end
 local conflict15=scenario:match('^charged_physical_')
 if adaptive_boundary or replace_charge or staff_mode_transition or staff_resource_depletion or scenario=='adaptive_manual_override' or scenario=='adaptive_repeated_cycles'
   or scenario=='adaptive_native_rejection' or scenario=='charged_lifecycle' or scenario=='charged_manual_owner' or scenario=='adaptive_partial_low' or scenario=='adaptive_target_loss' or conflict15 or scenario=='adaptive_full_charge_high_value' or scenario=='adaptive_stronger_partial_charge' or scenario=='active_trigger_disable17' then
  local automatic=scenario~='charged_manual_owner' and mode=='staff'
  if automatic then
   -- Controlled high-priority enemy facts; production policy and all native
   -- gates remain unchanged. No engine hit/target acquisition is fabricated.
   f.priority_target=true
   f.mod._target.breakpoint_shots=3
   if not forecast16 then f.shared._current_health=function()return 1500 end end
   if scenario=='adaptive_partial_low' and not forecast16 then f.priority_tags={elite=true};f.shared._current_health=function()return 350 end end
  end
  local model=mode=='staff' and assert(modfile('SmartStaffPolicy').model(name)) or nil
  local attack=model and model.fire_action or 'action_shoot_charged'
  local charge_root=model and model.charge_action or 'action_charge'
  assert(tpl.actions[charge_root] and tpl.actions[attack], 'missing native charge graph')
  local primary,primary_end,primary_shots,secondary_hp
  local function native_primary()
   local start,terminal
   local prior_peril=f.warp.current_percentage
   local prior_ack,prior_shots,prior_starts=ctrl.primary_ack,f.shots(),#f.started
   for _=1,240 do
    f:full_tick({})
    if ctrl.primary_ack==prior_ack+1 and f.shots()>prior_shots then
     for index=prior_starts+1,#f.started do
      local ev=f.started[index]
      local a=tpl.actions[ev.action]
      if ev.action~=attack and a and (a.kind=='spawn_projectile' or a.kind=='flamer_gas_burst') then
       start=ev
       break
      end
     end
     f:set_ray(false)
    end
    for _,ev in ipairs(f.finished)do
     if start and start.action==ev.action and start.context==ev.context and start.t==ev.start then terminal=ev end
    end
    if terminal and not ctrl.primary_pending and f.wa.current_action_name=='none' then break end
   end
   if not start or start.raw~='action_one_pressed' or not terminal or terminal.reason~='action_complete'
    or ctrl.owner or ctrl.primary_pending or f.wa.current_action_name~='none'
    or f.warp.current_percentage<=prior_peril or f.shots()~=prior_shots+1 or #f.started~=prior_starts+1 then
    return nil, 'native Staff primary incomplete; prior_peril='..prior_peril..'; peril='..f.warp.current_percentage
     ..'; ack='..ctrl.primary_ack..'; shots='..f.shots()..'; action='..f.wa.current_action_name
   end
   return start,terminal
  end
  if staff_mode_transition or staff_resource_depletion then
   if staff_resource_depletion then
    local initial
    for step=50,180 do
     local sample=step*.005
     f.warp.current_percentage=sample
     local safe=ctrl:primary_permit(f.player,f.wa)
     if safe then initial=sample elseif initial then break end
    end
    if not initial then return nil,'no legal native primary peril budget' end
    f.warp.current_percentage=initial
    f.warp.starting_percentage=initial
   end
   local opening_peril=f.warp.current_percentage
   primary,primary_end=native_primary()
   if not primary then return nil,primary_end end
   primary_shots=f.shots()
   if staff_resource_depletion then
    local spent_peril=f.warp.current_percentage
    local permitted,why,cost=ctrl:primary_permit(f.player,f.wa)
    if permitted or why~='primary_fallback_cap' then
     return nil,'first native primary did not reach the synthetic peril guard; reason='..tostring(why)
    end
    local starts_before,acks_before,vetoes=#f.started,ctrl.primary_ack,ctrl.primary_veto
    local quiet=true
    f:set_ray(true)
    for _=1,60 do
     local _,final=f:full_tick({})
     quiet=quiet and not final.action_one_pressed and not final.action_one_hold
      and not final.action_one_release and not final.action_two_hold
    end
    local gated=quiet and #f.started==starts_before and f.shots()==primary_shots and ctrl.primary_ack==acks_before
     and ctrl.primary_veto>vetoes and not ctrl.owner and not ctrl.primary_pending
    f:set_ray(false)
    local quelled,quell_detail=native_vent(tpl,f,mode)
    local low_peril=f.warp.current_percentage
    f:set_disabled(false)
    f:set_ray(true)
    local next_shot,next_end=native_primary()
    return gated and quelled and next_shot~=nil and next_shot.context~=primary.context
     and next_shot.t>primary_end.t and f.shots()==2 and ctrl.primary_ack==2,
     'route_controller=SmartStaffController; native_primary_cost='..tostring(cost)
      ..'; peril='..opening_peril..'->'..spent_peril..'->'..low_peril..'->'..f.warp.current_percentage
      ..'; first_context='..primary.context..'; first_terminal='..primary_end.reason
      ..'; fallback_guard='..tostring(gated)..'; guard_reason='..tostring(why)..'; '..quell_detail
      ..'; new_context='..tostring(next_shot and next_shot.context)..'; new_terminal='..tostring(next_shot and next_end.reason or next_end)
      ..'; acks='..ctrl.primary_ack..'; total_emissions='..f.shots()
   end
   secondary_hp=f.enter_secondary_context()
   f:set_ray(true)
  end
  local staff_acks={}
  local previous_live=w._live_event146
  if mode=='staff' then
   w._live_event146=function(event,reason,t,peril)
    if event=='FIRE_ACK' and reason=='staff_native_action' and ctrl.confirmed and f.wa.current_action_name==attack then
     staff_acks[#staff_acks+1]={context=f.wa.action_context_id,start=f.wa.start_t,t=t,peril=peril}
    end
    if previous_live then return previous_live(event,reason,t,peril) end
   end
  end
  local charge_start,charge_context,requested,executed,max_level,physical_preserved,owner= nil,nil,0,nil,0,true,false
  local selected_goal,initial_goal16,loss_terminal
  local initial_heat=f.slot.overheat_current_percentage
  local initial_peril=f.warp.current_percentage
  local conflict_frames,masked_frames,release_frames=0,0,0
  local hp_after,goal_at_change
  local cycles={}
  local rejected,vent_detail
  local rejected_charge_context,rejection_context,rejection_terminal
  local vent=tpl.actions.action_vent
  local vent_raw=vent and tpl.action_inputs[vent.start_input].input_sequence[1].input
  local charge_direction=adaptive_boundary=='target_value_increase' and 1 or -1
  for frame=1,330 do
   local physical=automatic and {} or {action_two_hold=true}
   if conflict15 then
    if scenario=='charged_physical_hold' then physical={action_one_pressed=frame==1,action_one_hold=true}
    elseif scenario=='charged_physical_click' then physical={action_one_pressed=frame%2==1,action_one_hold=frame%2==1,action_one_release=frame%2==0}
    elseif scenario=='charged_physical_release' then physical={action_one_release=charge_start~=nil}
    end
   end
   local _,raw=f:full_tick(physical)
   if conflict15 and (physical.action_one_pressed or physical.action_one_hold or physical.action_one_release) then
    conflict_frames=conflict_frames+1
    if not raw.action_one_pressed and not raw.action_one_hold and not raw.action_one_release then masked_frames=masked_frames+1 end
    if physical.action_one_release then release_frames=release_frames+1 end
   end
   physical_preserved=physical_preserved and (automatic or raw.action_two_hold==true)
   owner=owner or ctrl.owner==true
   if ctrl.owner and ctrl.goal then initial_goal16=initial_goal16 or ctrl.goal;selected_goal=ctrl.goal end
   if not charge_start and f.wa.current_action_name==charge_root then
    charge_start,charge_context=f.wa.start_t,f.wa.action_context_id
    if scenario=='adaptive_native_rejection' and not rejection_context then
     rejected=f.ext:action_input_is_currently_valid('weapon_action',model.fire_input,'action_one_pressed',f.now())==false
       and raw.action_one_pressed~=true and #staff_acks==0 and f.shots()==0
    end
   end
   if charge_start then max_level=math.max(max_level,f.charge.charge_level or 0) end
   if replace_charge and not rejection_context
     and ctrl.owner and f.wa.current_action_name==charge_root and raw.action_one_pressed~=true
     and ctrl.charge_start==charge_start and not ctrl.charge_native_pending_t
     and f.ext:action_input_is_currently_valid('weapon_action',vent.start_input,vent_raw,f.now()) then
    local old_context,old_start=charge_context,charge_start
    local _,handoff=f:full_tick({[vent_raw]=true,action_two_hold=true})
    local quelling=f.started[#f.started]
    if not quelling or quelling.action~='action_vent' or quelling.raw~=vent_raw or not handoff[vent_raw]
       or handoff.action_one_pressed or #staff_acks~=0 or f.shots()~=0 then
     return nil,'physical Quell did not replace the exact native charge before release'
    end
    rejection_context=quelling.context
    rejected_charge_context=old_context
    rejected=f.ext:action_input_is_currently_valid('weapon_action',model.fire_input,'action_one_pressed',f.now())==false
    f:set_ray(false)
    local charge_end,vent_end
    local quiet=true
    for _=1,240 do
     local _,final=f:full_tick({})
     quiet=quiet and not final.action_one_pressed and not final.action_one_hold and not final.action_one_release
     for _,ev in ipairs(f.finished)do
      if ev.action==charge_root and ev.context==old_context and ev.start==old_start then charge_end=ev end
      if ev.action==quelling.action and ev.context==quelling.context and ev.start==quelling.t then vent_end=ev end
     end
     if charge_end and vent_end and not ctrl.owner and f.wa.current_action_name=='none' then break end
    end
    if not rejected or not quiet or not charge_end or charge_end.reason~='new_interrupting_action'
      or not vent_end or ctrl.owner or f.wa.current_action_name~='none'
      or #staff_acks~=0 or f.shots()~=0 then return false,'native denial or Quell settlement incomplete' end
    rejection_terminal=vent_end.reason
    initial_peril=f.warp.current_percentage
    charge_start,charge_context,max_level=nil,nil,0
    f:set_ray(true)
   end
   if adaptive_boundary and not hp_after and owner and charge_start and max_level>.10 then
    goal_at_change=ctrl.goal
    hp_after=f.apply_health_boundary()
   end
   if scenario=='adaptive_manual_override' and owner and charge_start and max_level>.10 then
    local equipment=assert(f.equipment)
    local _,physical=f:full_tick({quick_wield=true})
    f:set_ray(false)
    local stale=0
    local function settle(slot,from)
     local begin,terminal,unwield,unwield_end
     for _=1,180 do
      local _,final=f:full_tick({})
      if final.action_two_hold or final.action_one_pressed or final.action_one_hold or final.action_one_release then
       stale=stale+1
      end
      for _,event in ipairs(equipment.starts) do
       if event.name=='action_unwield' and event.slot==from and event.input=='quick_wield' then unwield=event end
       if event.name=='action_wield' and event.slot==slot then begin=event end
      end
      for _,event in ipairs(equipment.ends) do
       if unwield and event.name=='action_unwield' and event.slot==from and event.context==unwield.context
        and event.reason=='unwield' then unwield_end=event end
       if begin and event.name=='action_wield' and event.slot==slot and event.context==begin.context
        and event.reason=='action_complete' then terminal=event end
      end
      if terminal and equipment.inventory.wielded_slot==slot and f.wa.slot_name==slot
       and f.wa.template_name==begin.template and f.wa.current_action_name=='none' and not ctrl.owner then
       if unwield_end and unwield.context~=begin.context and unwield_end.t<=begin.t then return begin,terminal end
       break
      end
     end
    end
    local alternate=settle('slot_primary','slot_secondary')
    local ended
    for _,ev in ipairs(f.finished) do
     if ev.action==charge_root and ev.context==charge_context and ev.start==charge_start then ended=ev end
    end
    if not alternate or not ended or ended.t>alternate.t or alternate.context==charge_context
     or alternate.template==name or not physical.quick_wield or physical.action_one_pressed
     or physical.action_two_hold or f.shots()~=0 or #staff_acks~=0 then
     return 'NOT_VERIFIED','physical_quick_wield_preserved='..tostring(physical.quick_wield)
      ..'; equipment_switch='..(alternate and 'OBSERVED' or 'NOT_OBSERVED')
      ..'; native_charge_context='..charge_context..'; native_settlement='..tostring(ended and ended.reason)
      ..'; synthetic_frames_after_override='..stale..'; ack='..#staff_acks..'; emissions='..f.shots()
    end
    local _,back_edge=f:full_tick({quick_wield=true})
    local returned,returned_end=settle('slot_secondary','slot_primary')
    local transitions=table.concat(equipment.transitions,',')
    local settled=back_edge.quick_wield and returned and returned.template==name and returned.context~=alternate.context
     and transitions=='unwield:slot_secondary,wield:slot_primary,unwield:slot_primary,wield:slot_secondary'
     and stale==0 and #equipment.starts==4 and f.shots()==0 and #staff_acks==0
    if not settled then return 'NOT_VERIFIED','native return or physical handoff incomplete; transitions='..transitions end
    f.set_primary_opportunity()
    f:set_ray(true)
    local followup,end_or_reason=native_primary()
    if not followup then return 'NOT_VERIFIED',end_or_reason end
    local independent=followup.context~=charge_context and followup.context~=returned.context
     and followup.t>=returned_end.t and f.shots()==1
    return independent,'scope=NATIVE_LUA_EQUIPMENT_AND_STAFF_CONTROLLED_ASSETS; physical_quick_wield_preserved=true'
     ..'; equipment_switch=OBSERVED; native_charge_context='..charge_context..'; native_settlement='..ended.reason
     ..'; new_slot='..alternate.slot..'; new_template='..alternate.template..'; new_context='..alternate.context
     ..'; returned_context='..returned.context..'; independent_action='..followup.action..'; independent_context='..followup.context
     ..'; independent_native_ack='..tostring(independent)..'; terminal='..end_or_reason.reason..'; emissions='..f.shots()
   end
   if (scenario=='adaptive_target_loss' or scenario=='active_trigger_disable17') and owner and charge_start and max_level>.10 then
    if scenario=='active_trigger_disable17' then f:set_disabled(true) else f:set_ray(false);f.mod._target=nil end
    local finish_attack,followup,settled,stale=nil,nil,false,0
    for _=1,600 do
     local _,final=f:full_tick({})
     for _,ev in ipairs(f.finished)do
      if ev.action==charge_root and ev.context==charge_context then loss_terminal=ev end
      if followup and ev.action==attack and ev.context==followup.context then finish_attack=ev end
     end
     for _,ev in ipairs(f.started)do if ev.action==attack and ev.context~=charge_context then followup=followup or ev end end
     if loss_terminal and not ctrl.owner and f.wa.current_action_name=='none' and (not followup or finish_attack) then settled=true;break end
    end
    local starts_before=#f.started
    for _=1,30 do local _,final=f:full_tick({});if final.action_one_pressed or final.action_one_hold or final.action_two_hold then stale=stale+1 end end
    local stable=settled and #f.started==starts_before and stale==0 and not ctrl.owner and f.wa.current_action_name=='none'
    local cancel_ok=loss_terminal and not followup and #staff_acks==0 and f.shots()==0
    local continue_ok=scenario=='active_trigger_disable17' and loss_terminal and loss_terminal.reason=='new_interrupting_action' and followup and finish_attack and #f.started==2 and #staff_acks==1 and staff_acks[1].context==followup.context and f.shots()>0
    return stable and (cancel_ok or continue_ok)==true,
     'selected_goal='..tostring(selected_goal)..'; actual_charge='..max_level..'; charge_context='..charge_context..'; boundary='..scenario..'; native_terminal='..tostring(loss_terminal and loss_terminal.reason)..'; followup_context='..tostring(followup and followup.context)..'; followup_terminal='..tostring(finish_attack and finish_attack.reason)..'; owner_settled='..tostring(not ctrl.owner)..'; ack='..#staff_acks..'; emissions='..f.shots()..'; native_starts='..#f.started..'; stale_inputs='..stale
   end
   if raw.action_one_pressed or raw.action_one_release then requested=requested+1 end
   if f.wa.current_action_name==attack then
    executed=f.started[#f.started]
    if scenario~='adaptive_repeated_cycles' or #cycles>0 then break end
    local first_start=executed
    local first_terminal,first_ack
    local shots_before=0
    for _=1,420 do
     f:full_tick({})
     for _,ack in ipairs(staff_acks)do
      if ack.context==first_start.context and ack.start==first_start.t then first_ack=ack end
     end
     if first_ack and f.shots()>shots_before then f:set_ray(false) end
     for _,ev in ipairs(f.finished)do
      if ev.action==attack and ev.context==first_start.context and ev.start==first_start.t then first_terminal=ev end
     end
     if first_terminal and not ctrl.owner and f.wa.current_action_name=='none' then break end
    end
    if not first_terminal or not first_ack or f.shots()<=shots_before or ctrl.owner then
     return nil,'first cycle incomplete; terminal='..tostring(first_terminal and first_terminal.reason)..'; ack='..tostring(first_ack~=nil)..'; shots='..f.shots()..'; owner='..tostring(ctrl.owner)
    end
    cycles[1]={start=first_start,terminal=first_terminal,charge_context=charge_context,
      peril=f.warp.current_percentage,shots=f.shots()}
    if name=='forcestaff_p3_m1' then
     local settled,detail=native_vent(tpl,f,mode)
     if not settled then return nil,'inter-cycle native quell unconfirmed; '..detail end
     vent_detail=detail
     f:set_disabled(false)
    end
    f:set_ray(true)
    charge_start,charge_context,executed,max_level=nil,nil,nil,0
   end
  end
  if forecast16 then print('NATIVE_FORECAST_CALLS16',f.forecast_hp16,table.concat(f.forecast16 or {},','),'selected',tostring(selected_goal)) end
  if not executed or not charge_start then
   -- Observe the real decision for the historical physical-RMB scenario.
   local decide=find_controller(tick,'decision',{});local origin,forward=f.shared._hook_camera()
   local observed=decide and decide(f.player,f.player,model,f.mod._target,origin,forward,false,f.ext,tpl,f.wa,f.warp.current_percentage) or {}
   local manual_detail='; manual_policy_use='..tostring(observed.use)..'; manual_policy_reason='..tostring(observed.reason)..'; manual_policy_goal='..tostring(observed.fraction)..'; manual_peril='..tostring(f.warp.current_percentage)
   if scenario=='charged_manual_owner' then
    local manual_ok=charge_start~=nil and max_level>0 and requested==0 and physical_preserved and not owner and observed.use==false
    f:set_disabled(true)
    local terminal
    for _=1,240 do
     f:full_tick({})
     for _,ev in ipairs(f.finished)do if ev.action==charge_root and ev.context==charge_context then terminal=ev;break end end
     if terminal then break end
    end
    return manual_ok and terminal~=nil and f.wa.current_action_name=='none' and #staff_acks==0 and f.shots()==0,'physical_charge_preserved='..tostring(physical_preserved)..'; charge_root='..charge_root..'; native_context='..tostring(charge_context)..'; charge_level='..max_level..'; terminal='..tostring(terminal and terminal.reason)..'; requests='..requested..'; ack='..#staff_acks..manual_detail
   end
   return nil,'charged branch not entered; action='..f.wa.current_action_name..'; requests='..requested
    ..'; charge_root='..charge_root..'; charge_kind='..tostring(tpl.actions[charge_root].kind)..'; charge_start='..tostring(charge_start)..'; charge_context='..tostring(charge_context)..'; charge_level='..max_level..'; controller='..mode..'; handled_frames='..owned..'; actual_controller_owner='..tostring(ctrl.owner)..'; ever_owned='..tostring(owner)..'; staff_ack_events='..#staff_acks..'; native_targeting_reads='..f:targeting_observations()..manual_detail
  end
  -- Let the native action advance once while its controller can observe the
  -- admitted receipt. Drop only the physical RMB used to enter charge.
  local exact_terminal
  for _=1,420 do
   f:full_tick({})
   if automatic and f.shots()>0 and #staff_acks>0 and not (name=='forcestaff_p2_m1' and scenario=='adaptive_full_charge_high_value') then f:set_ray(false) end
   for _,ev in ipairs(f.finished)do if ev.action==attack and ev.context==executed.context then exact_terminal=ev;break end end
   if automatic and exact_terminal then break end
   if f.wa.current_action_name=='none' and f.shots()>0 then break end
  end
  local terminal=f.wa.current_action_name=='none' and (not automatic or exact_terminal~=nil)
  local exact_emission=false
  for token in f:observed_identities():gmatch('[^~]+')do
   local a,i,id,family,cadence,special,start,context,base=token:match('^([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+)$')
   if a==attack and tonumber(context)==executed.context and start==tostring(executed.t) and base=='true' then exact_emission=true end
  end
  local acks=mode=='plasma' and ctrl.charged_ack or 0
  if mode=='staff' then
   for _,ack in ipairs(staff_acks) do
    if ack.context==executed.context and ack.start==executed.t and ack.t>=executed.t then acks=acks+1 end
   end
  end
  local chain=f:chain_observations()
  local chain_ok=tpl.actions[attack].kind~='chain_lightning' or (chain.root_observations>0 and chain.jump_steps>0 and chain.attack_requests>0 and chain.emission_context==executed.context and chain.emission_start==executed.t)
  local consumed16=tpl.actions[attack].kind=='chain_lightning' and chain.consumed_charge16 or executed.consumed_charge16
  local stream_equivalent17=tpl.actions[attack].kind=='flamer_gas' and executed.stream_consumed17 and executed.stream_consumed17>0 and executed.first_stream_charge17~=nil and executed.stream_start17 and executed.stream_residual17 and math.abs(executed.stream_start17-executed.stream_consumed17-executed.stream_residual17)<0.000001 and f.charge.charge_level==0
  local full_native17=executed.charge_at_transition16==1 and (consumed16==1 or stream_equivalent17)
  local inputs=mode=='plasma' and ctrl.charged_in or requested
  local heat=f.slot.overheat_current_percentage
  local peril=f.warp.current_percentage
  local boundary_ok=not adaptive_boundary or hp_after and goal_at_change and selected_goal
   and (selected_goal-goal_at_change)*charge_direction>.01 and (ctrl.native_damage_calls28 or 0)>0
  local first_cycle=cycles[1]
  local cycle_ok=scenario~='adaptive_repeated_cycles' or first_cycle and first_cycle.charge_context~=charge_context
   and first_cycle.start.context~=executed.context and first_cycle.start.t<executed.t and f.shots()>first_cycle.shots
  local partial_ok=not (scenario=='adaptive_partial_low' and name=='forcestaff_p3_m1')
   or selected_goal and selected_goal>0 and selected_goal<.65
    and type(consumed16)=='number' and consumed16>0 and consumed16<.65 and (ctrl.native_damage_calls28 or 0)>0
  return terminal and boundary_ok and cycle_ok and partial_ok and chain_ok
   and (not staff_mode_transition or executed.context~=primary.context and executed.t>primary_end.t
    and f.shots()>primary_shots and acks==1)
   and (scenario~='adaptive_native_rejection' or rejected==true and acks==1 and f.shots()>0)
   and (not replace_charge or rejection_context and charge_context~=rejected_charge_context and acks==1 and f.shots()>0)
   and owned>0 and max_level>0 and requested>0 and physical_preserved and (not automatic or owner and exact_emission)
   and executed.context~=charge_context and f.shots()>0 and (acks or 0)>0
   and (not conflict15 or conflict_frames>0 and masked_frames>=conflict_frames-1 and inputs==1)
   and (scenario~='adaptive_full_charge_high_value' or selected_goal==1 and full_native17 and ctrl.native_forecasts28 and ctrl.native_forecasts28>0)
   and (scenario~='adaptive_stronger_partial_charge' or selected_goal and selected_goal>.35 and selected_goal<1 and executed.charge_at_transition16>.35 and executed.charge_at_transition16<1 and ctrl.native_forecasts28 and ctrl.native_forecasts28>0)
   and ((mode=='plasma' and heat>initial_heat and f.Ammo.current_ammo_in_clips(f.slot)<30)
     or (mode=='staff' and peril>initial_peril)),
   'route_controller='..(mode=='staff' and 'SmartStaffController' or 'SmartPlasmaController')
    ..(mode=='staff' and '; handled_frames=' or '; route_owned=')..owned..'; responsive_starts='..tostring(rt and rt.stats.starts or 0)
    ..'; conflict_frames='..conflict_frames..'; masked_frames='..masked_frames..'; physical_release_frames='..release_frames
    ..'; charge_at_legal_fire_request17='..tostring(executed.charge_at_legal_fire_request17)..'; stream_start17='..tostring(executed.stream_start17)..'; stream_residual17='..tostring(executed.stream_residual17)..'; stream_consumed17='..tostring(executed.stream_consumed17)..'; first_stream_charge17='..tostring(executed.first_stream_charge17)..'; stream_charge_final17='..tostring(f.charge.charge_level)..'; blast_updates17='..f:blast_observations().updates..'; blast_emissions17='..f:blast_observations().emissions
    ..'; early_native_release_rejected='..tostring(rejected)..'; inter_cycle_vent='..tostring(vent_detail)..'; health_before='..tostring(f.forecast_hp16)..'; health_after='..tostring(hp_after)
    ..'; rejected_charge_context='..tostring(rejected_charge_context)..'; native_rejection_vent_context='..tostring(rejection_context)
    ..'; final_charge_context='..tostring(charge_context)
    ..'; native_rejection_vent_terminal='..tostring(rejection_terminal)
    ..'; prior_primary_context='..tostring(primary and primary.context)
    ..'; prior_primary_raw='..tostring(primary and primary.raw)
    ..'; prior_primary_terminal='..tostring(primary_end and primary_end.reason)
    ..'; prior_primary_emissions='..tostring(primary_shots)..'; secondary_target_health='..tostring(secondary_hp)
    ..'; goal_at_health_change='..tostring(goal_at_change)..'; first_cycle_context='..tostring(first_cycle and first_cycle.start.context)
    ..'; first_cycle_terminal='..tostring(first_cycle and first_cycle.terminal.reason)
    ..'; first_cycle_peril='..tostring(first_cycle and first_cycle.peril)
    ..'; initial_goal16='..tostring(initial_goal16)..'; selected_goal='..tostring(selected_goal)..'; maximum_observed_charge16='..tostring(max_level)..'; native_transition_charge16='..tostring(executed.charge_at_transition16)..'; native_consumed_charge16='..tostring(consumed16)..'; forecast_calls16='..tostring(ctrl.native_damage_calls28)..'; initial_peril='..initial_peril..'; slot=slot_secondary; action='..attack..'; charge_start='..charge_start..'; charge_level='..max_level
    ..'; native_start='..executed.t..'; native_context='..executed.context..'; shots='..f.shots()
    ..'; heat='..heat..'; peril='..peril..'; ammo='..f.Ammo.current_ammo_in_clips(f.slot)
    ..'; terminal='..tostring(terminal)..'; inputs='..tostring(inputs)..'; ack='..tostring(acks)
    ..'; actual_rmb='..tostring(not automatic and physical_preserved)..'; automatic_owner='..tostring(automatic and owner)..'; exact_terminal='..tostring(exact_terminal and exact_terminal.reason)..'; chain_root_observations='..chain.root_observations..'; chain_jump_steps='..chain.jump_steps..'; chain_attack_dispatches='..chain.attack_requests..'; chain_broadphase_queries='..chain.broadphase_queries..'; hit_or_damage=UNOBSERVED; native_shot_identities='..f:observed_identities()
 end
 local p=0;local trace={};local old=f.wa.current_action_name;local first
 if scenario=='manual_existing' then f.step({action_one_pressed=true,action_one_hold=true});old=f.wa.current_action_name end
 for i=1,240 do
  local phys={}
  if scenario=='initial_conflict' and i==1 or (scenario=='primary_hold_conflict' or scenario=='primary_release_conflict') and i==1 then
   phys={action_one_pressed=true,action_one_hold=true}
  elseif scenario=='primary_hold_conflict' and i>1 then phys={action_one_hold=true}
  elseif scenario=='primary_release_conflict' and i==2 then phys={action_one_release=true} end
  if scenario=='primary_hold_late' and i>1 then phys={action_one_hold=true} end
  if scenario=='primary_generation_changed' then
   if i==1 then phys={action_one_pressed=true,action_one_hold=true} end
   if i==3 then
    local ctx=f.wa.action_context_id;assert(ctrl.primary_pending and ctrl.primary_receipt143 and ctrl.primary_receipt143.root_context==ctx,'missing confirmed root identity')
    -- Controlled native generation boundary; never count a fabricated shot.
    f.wa.action_context_id=ctx+1
    local _,r=f:full_tick({action_one_hold=true})
    return ctrl.primary_pending==nil and ctrl.primary_receipt143==nil and ctrl.primary_ack==0 and r.action_one_hold==true,'new native context; receipt cancelled; physical hold preserved'
   end
  end
  local _,r=f:full_tick(phys)
  if f.wa.current_action_name~=old then trace[#trace+1]=i..':'..f.wa.current_action_name;old=f.wa.current_action_name end
  if f.shots()>0 then first=i;f:full_tick({});break end
 end
 f:set_disabled(true)
 for i=1,120 do f:full_tick({});if f.wa.current_action_name=='none' then break end end
 local inputs=ctrl.primary_inputs or ctrl.primary_in or 0;local ack=ctrl.primary_ack or 0
 if forecast16 then print('NATIVE_FORECAST_CALLS16',f.forecast_hp16,table.concat(f.forecast16 or {},',')) end
 local primary_ok=scenario~='adaptive_primary_sufficient' or table.concat(f.forecast16 or {},','):find('selected=primary:',1,true)~=nil
 local own_ok=scenario=='manual_existing' and inputs==0 and ack==0 or scenario~='manual_existing' and inputs==1 and ack==1
 return primary_ok and (scenario=='manual_existing' or owned>0) and (not rt or (rt.stats.starts or 0)==0) and first~=nil and own_ok and f.shots()==1 and f.wa.current_action_name=='none' and (mode=='plasma' and f.slot.overheat_current_percentage>.1 or mode=='staff' and f.warp.current_percentage>.1),'route_controller='..(mode=='staff' and 'SmartStaffController' or 'SmartPlasmaController')..'; route_owned='..owned..'; responsive_starts='..tostring(rt and rt.stats.starts or 0)..'; slot=slot_secondary; mode='..mode..'; shots='..f.shots()..'; heat='..f.slot.overheat_current_percentage..'; peril='..f.warp.current_percentage..'; ammo='..f.Ammo.current_ammo_in_clips(f.slot)..'; terminal='..f.wa.current_action_name..'; inputs='..inputs..'; ack='..ack..'; trace='..table.concat(trace,',')..'; native_shot_identities='..f:observed_identities()
end
local function load_template(name,entry)
 if forecast16 then forecast_templates16() end
 local full=source(entry.source);local stop=assert(full:find('weapon_template.anim_state_machine_3p',1,true),'no native animation marker')
 local suffix='';local stats=full:find('\nweapon_template.base_stats = {',1,true)
 if stats and stats<stop then
  local omitted=full:sub(stats,stop-1)
  assert(not omitted:find('weapon_template.action_inputs',1,true) and not omitted:find('weapon_template.action_input_hierarchy',1,true)
   and not omitted:match('weapon_template%.actions[%[%.]'),'native action graph inside stat metadata')
  local merge=omitted:match('table%.add_missing%(weapon_template%.actions, BaseTemplateSettings%.actions%)')
  if merge then suffix='\n'..merge end;stop=stats
 end
 if (arg[5]=='specialized_reload_lifecycle' or arg[5]=='specialized_hard_override') and name:match('^plasmagun') then
  suffix=suffix..'\n'..assert(full:match('(weapon_template%.reload_template = [^\r\n]+)'))
 end
 local template=assert(load(full:sub(1,stop-1)..suffix..'\nreturn weapon_template','@'..entry.source,'t',setmetatable({require=nreq},{__index=_G})))()
 template.name=name
 -- The prefix ends before animation metadata; recover these exact native
 -- template field assignments from the full supplied source.
 for _,k in ipairs({'burninating_template','size_of_flame_template','warp_charge_template'})do
  local v=full:match('weapon_template%.'..k..' = "([^"\r\n]+)"')
  if v then template[k]=v end
 end
 if arg[5]=='specialized_vent_lifecycle' and name:match('^plasmagun') then
  local block=assert(full:match('(weapon_template%.overheat_configuration = {.-\n})'))
  local ds=nreq('scripts/settings/damage/damage_settings')
  assert(load(block,'@native overheat_configuration','t',setmetatable({weapon_template=template,DamageProfileTemplates=deps['scripts/settings/damage/damage_profile_templates'],damage_types=ds.damage_types,BuffSettings=deps['scripts/settings/buff/buff_settings'],ExplosionTemplates=deps['scripts/settings/damage/explosion_templates']},{__index=_G})))()
 end
 return template
end
local function run(name,entry)
 local template=load_template(name,entry)
 if arg[5] then
  local scenario=arg[5];local fn=scenario:match('^charge_') and run_charge_case or scenario:match('^responsive_') and run_responsive_case or scenario:match('^specialized_') and run_specialized_case
  assert(fn,'unknown controller scenario')
  local ok,pass,detail=xpcall(function()return fn(template,name,scenario:match('^[^_]+_(.+)$'))end,debug.traceback)
  print('CONTROLLER|'..name..'|'..scenario..'|'..(ok and (pass==nil and 'NOT_VERIFIED' or pass and 'PASS' or 'FAIL') or 'ERROR')..'|'..str(ok and detail or pass))
  return nil
 end
 assert(type(template.actions)=='table' and type(template.action_inputs)=='table' and type(template.action_input_hierarchy)=='table','native action prefix incomplete')
 local base=nreq('scripts/settings/equipment/weapon_templates/base_template_settings')
 local actions={};for action,a in pairs(template.actions) do if damage_action(a) and base.actions[action]~=a then actions[#actions+1]=action end end;table.sort(actions)
 assert(#actions>0,'no native damage actions in loaded prefix')
 local count,classified=0,0
 for _,action_name in ipairs(actions) do
  local a=template.actions[action_name]
  local handling=a.weapon_handling_template and rates[a.weapon_handling_template]
  local rate=handling and handling.fire_rate
  local rate_kind=rate and type(rate.auto_fire_time)=='table' and 'SOURCE_LERP_BASIC' or 'SOURCE_LITERAL'
  if rate and type(rate.auto_fire_time)=='table' then
   local actual={};for k,v in pairs(rate)do actual[k]=v end;actual.auto_fire_time=rate.auto_fire_time.lerp_basic;rate=actual
  end
  local configs=type(a.fire_configurations)=='table' and #a.fire_configurations or 1
  if configs<1 then configs=1 end
  for i=1,configs do
   local config,index=cycle.active_configuration146(a,i)
   if not config then index=nil end
   local act=a
   if config and a.fire_configurations then act={};for k,v in pairs(a)do act[k]=v end;act.fire_configuration=config;act.fire_configurations=nil end
   local mode=cycle.describe(act,rate);mode.configuration_index146=index
   -- If the handling rate or actual config is unavailable, the source
   -- projection cannot assert the runtime cadence or controller ownership.
   local known=mode.family~='unknown' and mode.cadence~='unknown'
   if a.weapon_handling_template and not handling then known=false end
   if a.fire_configurations and not config then known=false end
   if not known then mode.cadence='unknown' end
   local route=known and router.route(true,{mode=mode,damage_action_name=action_name},false,responsive.supports) or 'UNKNOWN'
   local identity=cycle.configuration_identity29(a,mode)
   local input=template.action_inputs[a.start_input];local raw={}
   for _,step in ipairs(input and input.input_sequence or {}) do raw[#raw+1]=str(step.input)..':'..str(step.value) end
   count=count+1;if known then classified=classified+1 end
   print(table.concat({'MODE',name,action_name,str(index),str(identity),str(a.kind),str(a.start_input),table.concat(raw,','),str(a.stop_input),str(a.weapon_handling_template),rate_kind,str(mode.family),str(mode.cadence),str(mode.max_shots),str(mode.shot_interval),str(mode.first_shot_delay),str(route),known and 'SOURCE_ACTION_PROJECTION' or 'NOT_VERIFIED'},'|'))
  end
 end
 return 'actions='..#actions..'; configurations='..count..'; classified='..classified
end
if library=='library' then
 return {fixture=function(name)return controller_fixture(load_template(name,assert(catalog[name])),name)end}
end
local names={};for name,e in pairs(catalog)do if e.classification=='PLAYER_RANGED' or (e.classification=='UNKNOWN' and (name=='missile_launcher' or name=='needlepistol_p1_m3'))then names[#names+1]=name end end;table.sort(names)
for _,name in ipairs(names) do if not arg[4] or arg[4]==name then
 local ok,result=pcall(run,name,catalog[name]);if not arg[5] then print('TEMPLATE|'..name..'|'..(ok and 'PASS_SOURCE_PROJECTION' or 'NOT_VERIFIED')..'|'..str(result)) elseif not ok then print('CONTROLLER|'..name..'|'..arg[5]..'|ERROR|'..str(result)) end
end end
