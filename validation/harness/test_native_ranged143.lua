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
local source_dependencies={};local boundary_dependencies={}
local graph_mode=arg[5]=='__branch_graph__'
local knife_scope=library=='knife'
local stance_scope=library=='stance'
if graph_mode or knife_scope or stance_scope then
 deps['scripts/utilities/attack/hit_zone']={hit_zone_names=enum()}
 -- Native slot wield inputs are structural parser inputs, not geometry.
 local constants_path='scripts/settings/player_character/player_character_constants.lua'
 local full=source(constants_path)
 local slots=assert(full:match('slot_configuration = (%b{})'))
 local initial=assert(full:match('local wield_inputs = (%b{})'))
 local w=assert(load('return '..initial))()
 local blocks={}
 for slot,definition in slots:gmatch('(slot_[%w_]+) = (%b{})') do
  if definition:find('wieldable = true',1,true) then
   local raw=definition:match('wield_inputs = (%b{})')
   if raw then
    local input=assert(load('return '..raw))()
    blocks[slot]=input
   end
  end
 end
 local names={};for k in pairs(blocks)do names[#names+1]=k end;table.sort(names)
 for _,slot in ipairs(names) do for _,input in ipairs(blocks[slot].pressed or {}) do w[#w+1]={input=input,value=true} end end
 local slot_configuration={slot_primary={},slot_secondary={}}
 if knife_scope then slot_configuration.slot_grenade_ability={wieldable=true,wield_inputs=assert(blocks.slot_grenade_ability)} end
 if stance_scope then slot_configuration.slot_combat_ability={wieldable=true,wield_inputs=assert(blocks.slot_combat_ability)} end
 deps[constants_path:sub(1,-5)]={wield_inputs=w,slot_configuration=slot_configuration}
 source_dependencies[constants_path]=true
end
local function nreq(path)
 if cache[path] then return cache[path] end
 if deps[path] then
  if graph_mode then boundary_dependencies[path..'.lua']=true end
  return deps[path]
 end
 if path:match('^scripts/settings/equipment/weapon_traits/weapon_traits_bespoke_') then
  if graph_mode then boundary_dependencies[path..'.lua']=true end
  return {__data={}}
 end
 assert(not loading[path],'native dependency cycle: '..path);loading[path]=true
 local code=source(path..'.lua')
 if graph_mode then source_dependencies[path..'.lua']=true end
 local fn=assert(load(code,'@'..path,'t',setmetatable({require=nreq},{__index=_G})))
 local ok,value=pcall(fn);loading[path]=nil
 if not ok then error(value,0) end
 assert(value~=nil,'native dependency returned nil: '..path);cache[path]=value;return value
end
local function modfile(name)return assert(loadfile(root..'/mods/SmartAiming/scripts/mods/SmartAiming/'..name..'.lua'))() end
local cycle,router,responsive,rates
if not graph_mode then
 cycle=modfile('SmartFireCycle');router=modfile('SmartTriggerRouter');responsive=modfile('ResponsiveTrigger')
 rates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates')
end
local function str(x)if x==nil then return 'UNKNOWN' end return tostring(x):gsub('[|\r\n]',' ') end
local function damage_action(a)
 local kind=tostring(a.kind or '')
 return a.fire_configuration~=nil or a.fire_configurations~=nil or kind=='spawn_projectile' or kind=='chain_lightning'
  or kind=='flamer_gas' or kind:find('shoot',1,true)~=nil
end
-- Native Lua controller boundary fixture. The native parser, ActionHandler,
-- action conditions, charge module and ActionShoot scheduling/ammo operations
-- run from the exact supplied source. Rendering/animation, physical geometry,
-- hit/damage, network, and equipment C++ are excluded, not observed as success.
local function controller_fixture(template,name,scope,archetype_name)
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
 local wa={};local slot={current_ammunition_clip={30},max_ammunition_clip={40},current_ammunition_clips_in_use={true},current_ammunition_reserve=200,special_active=false,free_ammunition_transfer=false,last_ammunition_usage=-100,reload_state='none'}
 local charge={charge_level=0,charge_start_time=0,max_charge=1}
 local shot={num_shots_fired=0,current_fire_config=1,fire_state='shot',fire_at_time=0,fire_last_t=0}
 local inv={wielded_slot='slot_secondary'};local alt={is_active=false};local sprint={is_sprinting=false,is_sprint_jumping=false,last_sprint_time=-100,cooldown=-100}
 local stamina={current_fraction=1}
 local components={stamina=stamina,weapon_action=wa,slot_secondary=slot,inventory=inv,alternate_fire=alt,sprint_character_state=sprint,character_state={state_name='walking'},action_module_charge=charge,action_shoot=shot,action_reload={},block={},dodge_character_state={},warp_charge={current_percentage=0,state='idle'},movement_state={method='walking'}}
 local ude={is_resimulating=false,read_component=function(_,k)return components[k] end,write_component=function(_,k)return components[k] end}
 local raw={};local input={get=function(_,k)return raw[k]==true end}
 local visual={slot_configuration_by_type=function()return {slot_secondary={}} end}
 local stats=setmetatable({charge_up_time=1,ranged_attack_speed=1,attack_speed=1,wield_speed=1},{__index=function()return 1 end})
 local buff={stat_buffs=function()return stats end,has_keyword=function()return false end,request_proc_event_param_table=noop}
 local ext,parser,h
 local ability_extension,knife_status,knife_receipt,stance_receipt
 ScriptUnit={extension=function(u,k)
   if k=='input_system' then return input elseif k=='unit_data_system' then return ude elseif k=='visual_loadout_system' then return visual elseif k=='buff_system' then return buff elseif k=='weapon_system' then return ext elseif k=='ability_system' then return ability_extension or {} end
  end,has_extension=function(u,k)
   if u~=player then return nil end
   if k=='action_input_system' then return {_action_input_parsers={weapon_action=parser}} end
   return ScriptUnit.extension(u,k)
  end}
 Managers={state={game_mode={infinite_ammo_reserve=function()return false end},game_session={fixed_time_step=dt},player_unit_spawn={owner=function()return player_obj end},extension={latest_fixed_t=function()return t end,latest_fixed_frame=function()return frame end}},time={time=function()return t end},stats={record_private=noop},input={is_using_gamepad=function()return false end}}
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
 deps['scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout']={is_slot_of_type=function(s,k)return s=='slot_secondary' and k=='weapon' end}
 local wtdep=deps['scripts/utilities/weapon/weapon_template'] or {};wtdep.current_weapon_template=function(c)if c.template_name==name then return template end end;deps['scripts/utilities/weapon/weapon_template']=wtdep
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
 local hd=data_env.weapon_action_data
 if scope=='reload_lifecycle' or scope=='special_lifecycle' or scope=='special_sweep' then
  local a=assert(handler_data_source:find('local function _get_toggle_special_total_time',1,true))
  local block=projection_table('action_kind_total_time_funcs')
  local b=assert(handler_data_source:find(block,1,true))
  local reload_states=nreq('scripts/extension_systems/weapon/utilities/reload_states')
  data_env.ReloadStates=reload_states
  if template.reload_template then reload_states.reset(template.reload_template,slot) end
  assert(load(handler_data_source:sub(a,b-1)..block,'@native-kind-total-times','t',data_env))()
 end
 assert(load(projection_table('action_kinds_with_inverted_timescale'),'@native-inverted','t',data_env))()
 -- Native conditional input functions; use exact native reload helpers when present.
 local cstart=assert(handler_data_source:find('local DEFAULT_NO_AMMO_DELAY_TIME',1,true))
 local cend=assert(handler_data_source:find('\n}',assert(handler_data_source:find('weapon_action_data.conditional_state_functions',cstart,true)),true))
 local reload_path='scripts/extension_systems/weapon/utilities/reload_states'
 local ok_reload,reload=pcall(nreq,reload_path);if ok_reload then data_env.ReloadStates=reload end
 assert(load(handler_data_source:sub(cstart,cend+1),'@native-conditional-inputs','t',data_env))()
 h=setmetatable({_unit=player,_registered_components={},_unit_data_extension=ude,_inventory_component=inv,_action_kind_condition_funcs=hd.action_kind_condition_funcs,_action_kind_total_time_funcs=hd.action_kind_total_time_funcs or {},_action_kinds_with_inverted_timescale=hd.action_kinds_with_inverted_timescale,_conditional_state_functions=hd.conditional_state_functions,_sprint_character_state_component=sprint,_lunge_character_state_component={is_lunging=false},_exploding_character_state_component={is_exploding=false},_action_module_target_finder_component={},_visual_loadout_extension=visual,_buff_extension=buff,_action_input_extension={set_active_slot=noop}},{__index=handler_class})
 visual.current_wielded_slot_scripts=noop
 if scope=='special_lifecycle' then visual.slot_configuration_by_type=function()return {slot_secondary={}} end end
 h:add_component('weapon_action');h:set_active_template('weapon_action',name,'slot_secondary')
 parser=setmetatable({},{__index=parser_class});parser:init(player,'weapon_action',wa,{action_input_type='weapon',templates={[name]=template}},1);parser:set_active_slot('slot_secondary')
 h._action_input_extension={set_active_slot=function(_,id,s)parser:set_active_slot(s)end,last_action_auto_completed=function()return parser:last_action_auto_completed()end,peek_next_input=function()return parser:peek_next_input()end,consume_next_input=function(_,id,tt)parser:consume_next_input(tt)end,action_transitioned_with_automatic_input=function(_,id,k,tt)parser:action_transitioned_with_automatic_input(k,tt)end}
 local cond={unit=player,unit_data_extension=ude,stamina_read_component=stamina,weapon_action_component=wa,inventory_slot_component=slot,inventory_read_component=inv,sprint_character_state_component=sprint,alternate_fire_component=alt,visual_loadout_extension=visual,action_shoot_component=shot,action_module_charge_component=charge,movement_state_component=components.movement_state,character_state_component=components.character_state,warp_charge_component=components.warp_charge,slot_name='slot_secondary'}
 local charge_templates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates')
 local function resolve(tpl)if type(tpl)~='table' then return tpl end;if tpl.lerp_basic~=nil then return tpl.lerp_basic end;local out={};for k,v in pairs(tpl)do out[k]=resolve(v)end;return out end
 -- Native PlayerUnitWeaponExtension:init sets last_shoot_action_t=0.
 ext={last_shoot_action_t=0,_action_handler=h,_inventory_component=inv,weapon_template=function()return template end,condition_func_params=function()return cond end,action_input_is_currently_valid=function(_,id,key,r,tt)return h:action_input_is_currently_valid(id,template.actions,cond,tt,key,r)end,
  _weapon_tweak_template=function(_,kind,k)return resolve(kind=='weapon_handling' and rates[k] or kind=='charge' and charge_templates[k])end,
  weapon_handling_template=function()local a=template.actions[wa.current_action_name];return resolve(a and a.weapon_handling_template and rates[a.weapon_handling_template]) end,
  charge_template=function()local a=template.actions[wa.current_action_name];return resolve(a and a.charge_template and charge_templates[a.charge_template])end}
 cond.weapon_extension=ext
 local ability_def,Ability,ability_env
 if knife_scope or stance_scope then
  local id=knife_scope and 'zealot_throwing_knives' or 'adamant_stance'
  local kind=knife_scope and 'grenade_ability' or 'combat_ability'
  local archetype=knife_scope and 'zealot' or 'adamant'
  local settings_path='scripts/settings/ability/player_abilities/abilities/'..archetype..'_abilities.lua'
  local ability=assert(source(settings_path):match(id..' = (%b{})'))
  local settings={}
  if stance_scope then
   settings.adamant_talent_settings=nreq('scripts/settings/talent/talent_settings_adamant').adamant
  end
  local definition=assert(load('return '..ability,'@'..settings_path,'t',settings))()
  definition.name=id
  ability_def=definition
  local constants=source('scripts/settings/player_character/player_character_constants.lua')
  local configuration=assert(load('return '..assert(constants:match('ability_configuration = (%b{})'))))()
  local network=source('scripts/network_lookup/network_constants.lua')
  local precision=assert(tonumber(network:match('NetworkConstants%.ability_resource_precision = (%d+)')))
  local ae=source('scripts/extension_systems/ability/player_unit_ability_extension.lua')
  local epsilon=assert(tonumber(ae:match('local EPSILON = ([%d.]+)')))
  Ability={}
  local ability_buff={stat_buffs=function()return {extra_max_amount_of_grenades=0}end,
   has_keyword=function()return false end,request_proc_event_param_table=noop}
  ability_env=setmetatable({PlayerUnitAbilityExtension=Ability,ability_configuration=configuration,
   RESOURCE_AMOUNT_PRECISION=precision,RESOURCE_AMOUNT_PRECISION_EPSILON=1/(precision*100),
   EPSILON=epsilon,EPSILON_INVERSE=1/(epsilon*100),buff_keywords=enum(),proc_events=enum(),
   temp_table={},action_params={}},{__index=_G})
  extract('scripts/extension_systems/ability/player_unit_ability_extension.lua','PlayerUnitAbilityExtension',
   {'ability_enabled','ability_name','ability_slot_by_ability_name','ability_type_by_ability_name',
    'can_use_ability','consume_ability_charge','consume_ability_resource','consume_ability_usage_cost',
    'get_ability_resource_cost_per_charge','get_num_ability_charges_to_use','get_slot_name',
    'get_target_ability_resource_pool','has_ability_type','has_enough_ability_charge_percentage',
    'max_ability_charges','max_ability_resource','remaining_ability_charges','remaining_ability_resource',
    'set_ability_resource','uses_ability_charges'},
   ability_env)
  math.round=function(value)return math.floor(value+.5)end
  Managers.telemetry_reporters={reporter=noop}
  ability_extension=setmetatable({_equipped_abilities={[kind]=definition},_equipped_abilities_component={[kind]=id},
   _ability_components={[kind]={enabled=true,active=false,num_charges=1,resource=(definition.resource_cost_per_charge or 1)*precision}},
   _buff_extension=ability_buff,_last_num_charges_used={},
   _proc_ability_resource_consumed_event=noop,_proc_ability_charge_consumed_event=noop},{__index=Ability})
 end
 if knife_scope then
  knife_status={num_shots=0,shooting_end_time=-100}
  knife_receipt={player=player_obj,ability=ability_extension,definition=ability_def,status=knife_status}
  cond.talent_extension={has_special_rule=function(_,rule)return rule=='zealot_throwing_knives'end}
 end
 if knife_scope or stance_scope then
  cond.ability_extension=ability_extension
  ext._weapons={slot_secondary={weapon_template=template}}
  extract('scripts/extension_systems/weapon/player_unit_weapon_extension.lua','PlayerUnitWeaponExtension',
   {'can_wield'},setmetatable({PlayerUnitWeaponExtension=ext},{__index=_G}))
  local visual_utility={}
  local slot_cfg=nreq('scripts/settings/player_character/player_character_constants').slot_configuration
  extract('scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout.lua','PlayerUnitVisualLoadout',
   {'slot_name_from_wield_input'},setmetatable({PlayerUnitVisualLoadout=visual_utility,
    slot_configuration=slot_cfg,scroll_wield_order={},gamepad_pocketable_wield_configuration={},
    quick_wield_configuration={}},{__index=_G}))
  data_env.PlayerUnitVisualLoadout=visual_utility
 end
 local ChargeModule=nreq('scripts/extension_systems/weapon/actions/modules/charge_action_module')
 local charge_obj=setmetatable({_weapon_extension=ext,_buff_extension=buff,_action_module_charge_component=charge},{__index=ChargeModule})
 local Charge={super={start=noop,finish=noop}};local ce=setmetatable({ActionCharge=Charge},{__index=_G})
 extract('scripts/extension_systems/weapon/actions/action_charge.lua','ActionCharge',{'start','fixed_update','finish','running_action_state'},ce)
 local ChargeAmmo={super=Charge};local cae=setmetatable({ActionChargeAmmo=ChargeAmmo,Ammo=Ammo},{__index=_G})
 extract('scripts/extension_systems/weapon/actions/action_charge_ammo.lua','ActionChargeAmmo',{'start','running_action_state'},cae)
 local Fixed=nreq('scripts/utilities/fixed_frame');package.loaded['scripts/utilities/fixed_frame']=Fixed;package.loaded['scripts/utilities/ammo']=Ammo
 local multi=nreq('scripts/settings/equipment/weapon_templates/multi_fire_modes')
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
  local base=(config~=nil and fc==config) or (not config and a.kind=='spawn_projectile')
  if a.kind=='spawn_projectile' and config and fc==nil then base=true end -- native single spawn action, no ActionShoot config parameter
  shot_identities[#shot_identities+1]=table.concat({an,tostring(type(selected)=='number' and selected or index),tostring(ident),tostring(described.family),tostring(described.cadence),tostring(slot.special_active==true),tostring(wa.start_t),tostring(wa.action_context_id),tostring(base)},',')
 end
 local function observed_identities()return table.concat(shot_identities,'~')end

 local effects={apply_weapon_recoil_rotation=function(_,_,_,_,_,rot)return rot end,add_recoil=noop,set_shooting=noop}
 local sway={apply_sway_rotation=function(_,_,rot)return rot end,add_immediate_sway=noop}
 local au={};extract('scripts/extension_systems/weapon/actions/utilities/action_utility.lua','ActionUtility',{'has_ammunition'},setmetatable({ActionUtility=au,Ammo=Ammo},{__index=_G}))
 if scope=='special_lifecycle' then extract('scripts/extension_systems/weapon/actions/utilities/action_utility.lua','ActionUtility',{'is_within_trigger_time'},setmetatable({ActionUtility=au,FixedFrame=Fixed,EPSILON=1e-05},{__index=_G})) end
 local se=setmetatable({ActionShoot=Shoot,MultiFireModes=multi,FixedFrame=Fixed,buff_keywords=deps['scripts/settings/buff/buff_settings'].keywords,proc_events={},special_rules={},DEFAULT_POWER_LEVEL=1,EMPTY_TABLE={},ActionUtility=au,Ammo=Ammo,Recoil=effects,Sway=sway,Spread={add_immediate_spread_from_shooting=noop},SmartTargeting={smart_targeting_template=noop},AimAssist={reset_ramp_multiplier=noop},_trigger_gear_sound=noop,Overheat={increase_immediate=function()error('heat C++ boundary unavailable')end}},{__index=_G})
 extract('scripts/extension_systems/weapon/actions/action_shoot.lua','ActionShoot',{'start','fixed_update','_update_delta_charge','_next_fire_state','_prepare_fire_config','_prepare_shooting','_spend_ammunition','_trigger_new_charge','_set_fire_state','_has_ammo','_current_ammo','_set_current_ammo','_current_ammunition_reserve','_fire_rate_settings','_scale_auto_fire_time_with_buffs','_fire_configurations'},se)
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
  if name=='flamer_p1_m1' then
   -- Native setup needs the actual target table. Load its source entry; no
   -- damage calculation or target acquisition is simulated as successful.
   local damage_path='scripts/settings/equipment/weapon_templates/flamers/settings_templates/flamer_damage_profile_templates.lua'
   local src=source(damage_path);local entry=assert(src:match('(damage_templates%.default_flamer_assault = %b{})'))
   local env=setmetatable({damage_templates={},damage_types=deps['scripts/settings/damage/damage_settings'].damage_types,gibbing_types=enum()},{__index=_G})
   assert(load(entry,'@'..damage_path,'t',env))()
   for _,a in pairs(template.actions) do if a.kind=='flamer_gas' then
    a.fire_configuration.flamer_gas_template.damage.impact.damage_profile=env.damage_templates.default_flamer_assault
   end end
   extract('scripts/extension_systems/weapon/actions/action_flamer_gas.lua','ActionFlamerGas',{'_setup_flame_data','start','fixed_update','_shoot','finish','running_action_state'},setmetatable({ActionFlamerGas=Flame,Ammo=Ammo,proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G}))
   setmetatable(Flame,{__index=Shoot})
  end
 end
 local Pellet={super=Shoot};setmetatable(Pellet,{__index=Shoot})
 local special_activations,special_deactivations,pellet_frames=0,0,0
 local has_ammo_special=false;for _,a in pairs(template.actions)do if a.activate_special_on_required_ammo then has_ammo_special=true end end
 local native_objects={}
 local Spawn
 if knife_scope then
  Spawn={super={start=noop,finish=noop}}
  local keywords=enum()
  local path='scripts/extension_systems/weapon/actions/utilities/action_utility.lua'
  local utility={}
  extract(path,'ActionUtility',{'is_within_trigger_time'},
   setmetatable({ActionUtility=utility,FixedFrame=Fixed,EPSILON=1e-5},{__index=_G}))
  extract('scripts/extension_systems/weapon/actions/action_spawn_projectile.lua','ActionSpawnProjectile',
   {'start','fixed_update','finish','_pay_for_projectile'},
   setmetatable({ActionSpawnProjectile=Spawn,ActionUtility=utility,keywords=keywords},{__index=_G}))
  local base={}
  extract('scripts/extension_systems/weapon/actions/action_base.lua','ActionBase',{'_consume_ability_usage_cost'},
   setmetatable({ActionBase=base},{__index=_G}))
  Spawn._consume_ability_usage_cost=base._consume_ability_usage_cost
 end
 local gauntlet_special=scope=='special_lifecycle' and name=='ogryn_gauntlet_p1_m1'
 local native_special_scope=scope=='special_lifecycle' and not gauntlet_special
 local push_dispatches,push_dispatch_t=0,nil
 local shield_bash=scope=='special_hold_sweep' and name=='shotpistol_shield_p1_m1'
 local push_scope=shield_bash or native_special_scope and (name=='flamer_p1_m1' or name:match('^laspistol_p1_m[13]$'))
 local Push,PushBase
 local push_vector
 if push_scope then
  local vector_mt={}
  local function vector(x,y,z)return setmetatable({x=x,y=y,z=z},vector_mt)end
  vector_mt.__add=function(a,b)return vector(a.x+b.x,a.y+b.y,a.z+b.z)end
  vector_mt.__mul=function(a,b)return vector(a.x*b,a.y*b,a.z*b)end
  push_vector=vector
  local stamina_templates=nreq('scripts/settings/stamina/weapon_stamina_templates')
  local st=shield_bash and assert(stamina_templates[template.stamina_template]) or stamina_templates.default
  archetype_name=archetype_name or (shield_bash and 'adamant' or 'veteran')
  local archetype=assert(nreq('scripts/settings/stamina/archetype_stamina_templates')[archetype_name])
  ude.archetype=function()return {name=archetype_name,stamina=archetype}end
  ext.stamina_template=function()return {stamina_modifier=st.stamina_modifier,push_cost=st.push_cost.lerp_basic}end
  local stamina_api={}
  extract('scripts/utilities/attack/stamina.lua','Stamina',{'drain','current_and_max_value'},
   setmetatable({Stamina=stamina_api,proc_events={}},{__index=_G}))
  Push={super={start=noop,finish=noop}}
  extract('scripts/extension_systems/weapon/actions/action_push.lua','ActionPush',{'start','fixed_update','finish','_push'},
   setmetatable({ActionPush=Push,Stamina=stamina_api,DEFAULT_POWER_LEVEL=500,proc_events={},
    LagCompensation={rewind_miliseconds=function()return 0 end},
    Quaternion={right=function()return vector(1,0,0)end},
    Vector3={down=function()return vector(0,0,-1)end,cross=function(a,b)
     return vector(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x)
    end},
    PushAttack={push=function()push_dispatches=push_dispatches+1;push_dispatch_t=t;return 0 end},
   },{__index=_G}))
  native_objects.push=Push
  if template.actions.action_psyker_push then
   PushBase={}
   local WarpCharge=nreq('scripts/utilities/warp_charge')
   extract('scripts/extension_systems/weapon/actions/action_weapon_base.lua','ActionWeaponBase',
    {'_pay_warp_charge_cost_immediate'},setmetatable({ActionWeaponBase=PushBase,WarpCharge=WarpCharge},{__index=_G}))
  end
 end
 local special_pellets=false
 if native_special_scope then for _,a in pairs(template.actions)do if a.kind=='shoot_pellets' and (a.fire_special_configuration or a.fire_special_configurations or a.fire_configuration and a.fire_configuration.shotshell_special) then special_pellets=true end end end
 if has_ammo_special or native_special_scope then
  -- This native template has an ammo-gated double-shot flag, not a separate
  -- weapon_special_class. Execute the exact extension method and pellet
  -- scheduler; the individual pellet physics/impact path is excluded.
  local Extension={};local env=setmetatable({PlayerUnitWeaponExtension=Extension,PlayerUnitVisualLoadout=deps['scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout'],proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G})
  extract('scripts/extension_systems/weapon/player_unit_weapon_extension.lua','PlayerUnitWeaponExtension',{'set_wielded_weapon_weapon_special_active'},env)
  slot.special_active_start_t=-100;slot.num_special_charges=0
  ext._buff_extension=buff;ext._weapons={slot_secondary={weapon_template=template,inventory_slot_component=slot}}
  if native_special_scope and template.weapon_special_class then
   local supported={WeaponSpecialActivateToggle='weapon_special_activate_toggle',WeaponSpecialFakeSeparateAmmoPool='weapon_special_fake_separate_ammo_pool'}
   local kind=assert(supported[template.weapon_special_class],'native special class not yet bound')
   local cls={};local klass=template.weapon_special_class
   extract('scripts/extension_systems/weapon/special_classes/'..kind..'.lua',klass,{'on_wieldable_slot_equipped','on_special_activation','on_special_deactivation'},setmetatable({[klass]=cls},{__index=_G}))
   local impl=setmetatable({_inventory_slot_component=slot,_tweak_data=template.weapon_special_tweak_data},{__index=cls})
   impl:on_wieldable_slot_equipped();ext._weapons.slot_secondary.weapon_special_implementation=impl
  end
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
 local AlternateFire={}
 local afenv=setmetatable({AlternateFire=AlternateFire,PlayerUnitPeeking={start=function()error('peeking boundary not modeled')end,stop=function()error('peeking boundary not modeled')end},Spread={add_immediate_spread=noop},Sway={add_immediate_sway=noop},proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G})
 extract('scripts/utilities/alternate_fire.lua','AlternateFire',{'start','stop'},afenv)
 local Aim={super={start=noop}};local Unaim={super={start=noop}}
 extract('scripts/extension_systems/weapon/actions/action_aim.lua','ActionAim',{'start','running_action_state'},setmetatable({ActionAim=Aim,AlternateFire=AlternateFire},{__index=_G}))
 extract('scripts/extension_systems/weapon/actions/action_unaim.lua','ActionUnaim',{'start'},setmetatable({ActionUnaim=Unaim,AlternateFire=AlternateFire},{__index=_G}))
 local special_sweep_scope=scope=='special_sweep' or scope=='special_hold_sweep' or gauntlet_special
 local sweep_windows={}
 local gauntlet_contact,gauntlet_hit,gauntlet_dispatch,gauntlet_penalty
 if special_sweep_scope then
  local Windup={super={start=noop,finish=noop}}
  extract('scripts/extension_systems/weapon/actions/action_windup.lua','ActionWindup',{'start','fixed_update','finish','_latest_chain_time'},setmetatable({ActionWindup=Windup,PROC_INTERVAL_DEFAULT=.25,proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G}))
  native_objects.windup=Windup
  -- Same native timing/window projection used by the existing melee harness.
  -- No C++ contact, damage, or weapon-special state is fabricated.
  local Window={};extract('scripts/extension_systems/weapon/actions/action_sweep.lua','ActionSweep',{'_reset_sweep_component','_is_within_damage_window','_exit_damage_window'},setmetatable({ActionSweep=Window},{__index=_G}))
  local Sweep={}
  Sweep.start=function(self,settings,t)
   assert(not settings.activate_special_during_sweep and not settings.toggle_special_on_during_sweep and not settings.toggle_special_off_during_sweep,'unsupported native stateful sweep')
   Window._reset_sweep_component(self);self._window_seen=false;self._window_complete=false
  end
  Sweep.fixed_update=function(self,dt,t,elapsed)
   local within,_,before=Window._is_within_damage_window(self,elapsed,self._action_settings,wa.time_scale)
   if within then
    self._window_seen=true;self._action_sweep_component.sweep_state='during_damage_window'
    if gauntlet_contact and not gauntlet_hit and self._action_settings.kind=='melee_explosive' then
     self:_process_hit(t,target,nil,{},self._action_settings)
    end
   end
   if self._window_seen and not within and not before and not self._window_complete then
    Window._exit_damage_window(self,t,0,false);self._window_complete=true;self._action_sweep_component.sweep_state='after_damage_window'
    sweep_windows[wa.action_context_id]={start=wa.start_t,t=t,action=wa.current_action_name}
   end
  end
  Sweep.finish=noop;native_objects.sweep=Sweep
  if gauntlet_special then
   -- The controlled boundary determines whether the sweep aborts on contact.
   -- The native special code owns the delay, dispatch call and ammunition.
   Sweep._process_hit=function(_,at,unit)
    assert(unit==target and not gauntlet_hit)
    gauntlet_hit={time=at,context=wa.action_context_id,aborted=gauntlet_contact=='abort'}
    return gauntlet_hit.aborted,false
   end
   local Explosive=setmetatable({super=Sweep},{__index=Sweep})
   local definition=assert(template.actions.action_execute_special)
   local power=nreq('scripts/settings/damage/power_level_settings').default_power_level
   local function record_explosion(_,_,_,_,owner,explosion,level,_,kind,_,_,_,origin_slot)
    assert(not gauntlet_dispatch and owner==player and origin_slot=='slot_secondary'
     and explosion==definition.explosion_template and level==power and kind=='explosion')
    gauntlet_dispatch={time=t,context=wa.action_context_id}
   end
   extract('scripts/extension_systems/weapon/actions/action_melee_explosive.lua','ActionMeleeExplosive',
    {'start','fixed_update','finish','_process_hit','_explode'},setmetatable({
     ActionMeleeExplosive=Explosive,Ammo=Ammo,ActionUtility=au,DEFAULT_POWER_LEVEL=power,
     Explosion={create_explosion=record_explosion},AttackSettings={attack_types={explosion='explosion'}},
     Quaternion={look=function(direction)return direction end},
    },{__index=_G}))
   Explosive._find_explosion_position_and_direction=function()return {},{}end
   buff.add_internally_controlled_buff=function(_,name,at)
    assert(name==definition.exploding_movement_speed_buff and not gauntlet_penalty)
    gauntlet_penalty=at
   end
   native_objects.melee_explosive=Explosive
  end
 end
 if native_special_scope then
  local Toggle={super={start=noop,finish=noop}}
  extract('scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua','ActionToggleWeaponSpecial',{'start','fixed_update','finish'},setmetatable({ActionToggleWeaponSpecial=Toggle,ActionUtility=au,WieldableSlotScripts=deps['scripts/extension_systems/visual_loadout/utilities/wieldable_slot_scripts']},{__index=_G}))
  native_objects.toggle_special=Toggle
  local Load={super={start=noop,finish=noop}}
  extract('scripts/extension_systems/weapon/actions/action_ranged_load_special.lua','ActionRangedLoadSpecial',{'start','fixed_update','finish','_reload','running_action_state'},setmetatable({ActionRangedLoadSpecial=Load,Ammo=Ammo,buff_proc_events=deps['scripts/settings/buff/buff_settings'].proc_events},{__index=_G}))
  native_objects.ranged_load_special=Load
 end
 if scope=='reload_fire' or scope=='reload_lifecycle' or scope=='resource_depletion' then
  local functions={reload_shotgun={'start','fixed_update','finish','_reload','running_action_state'}}
  if scope=='reload_lifecycle' then
   functions.reload_state={'start','fixed_update','_start_reload_state','finish','_update_functionality','_handle_state_transition'}
  end
  for kind,methods in pairs(functions)do
   local class_name=kind=='reload_state' and 'ActionReloadState' or 'ActionReloadShotgun'
   local class={super={start=noop,finish=noop}}
   local env=setmetatable({[class_name]=class,Ammo=Ammo,ReloadStates=data_env.ReloadStates,buff_proc_events={}}, {__index=_G})
   extract('scripts/extension_systems/weapon/actions/action_'..kind..'.lua',class_name,methods,env)
   native_objects[kind]=class
  end
 end
 if scope=='blocking_fire' or (scope=='reload_lifecycle' or scope=='mode_transition')
    and template.actions.action_block and template.actions.action_block.kind=='block_aiming' then
  local path='scripts/utilities/attack/block.lua'
  local block={}
  local window=assert(source(path):match('local PERFECT_BLOCK_WINDOW = ([^\r\n]+)'))
  extract(path,'Block',{'start_block_action','update_perfect_blocking'},
   setmetatable({Block=block,PERFECT_BLOCK_WINDOW=assert(load('return '..window))()},{__index=_G}))
  local native_block={super={start=noop,finish=noop}}
  extract('scripts/extension_systems/weapon/actions/action_block.lua','ActionBlock',
   {'start','fixed_update','finish','running_action_state'},setmetatable({ActionBlock=native_block,Block=block},{__index=_G}))
  native_objects.block=native_block
  local block_aim=setmetatable({super=native_block},{__index=native_block})
  extract('scripts/extension_systems/weapon/actions/action_block_aiming.lua','ActionBlockAiming',
   {'start','finish','running_action_state'},setmetatable({ActionBlockAiming=block_aim,
      AlternateFire=AlternateFire,AimAssist={reset_ramp_multiplier=noop}},{__index=_G}))
  native_objects.block_aiming=block_aim
  local block_unaim={super={start=noop},fixed_update=noop}
  extract('scripts/extension_systems/weapon/actions/action_block_unaim.lua','ActionBlockUnaim',
   {'start','finish'},setmetatable({ActionBlockUnaim=block_unaim,
      AlternateFire=AlternateFire,AimAssist={reset_ramp_multiplier=noop}},{__index=_G}))
  native_objects.block_unaim=block_unaim
 end
 local aim_tweak={};local aim_animation={anim_event_1p=noop,anim_event=noop}
 local objects={};local shoot_kinds={shoot_hit_scan=true,shoot_pellets=true,shoot_projectile=true}
 for an,a in pairs(template.actions)do
  local o={_action_settings=a,action_settings=function()return a end,allow_chain_actions=function()return true end,running_action_state=noop,trigger_anim_event=noop,
   _player_unit=player,_weapon_template=template,_weapon_extension=ext,_weapon_action_component=wa,_weapon_tweak_templates_component={},_charge_module=charge_obj,_action_module_charge_component=charge,_inventory_component=inv,_inventory_slot_component=slot,
   _alternate_fire_component=alt,_action_shoot_component=shot,_unit_data_extension=ude,_buff_extension=buff,_critical_strike_component={is_active=false},_shooting_status_component={num_shots=0},_recoil_control_component={},_first_person_component={position={},rotation={}},_shot_result={},_weapon_spread_extension={randomized_spread=function(_,rot)return rot end},_talent_extension={has_special_rule=function()return false end},_base_fire_configurations=a.fire_configurations or {a.fire_configuration},_fire_special_configurations=a.fire_special_configuration and {a.fire_special_configuration},_multi_fire_mode=a.multi_fire_mode or multi.single,
   _shoot=function()shot_requests=shot_requests+1 end,_start_warp_charge_action=noop,_pay_warp_charge_cost_immediate=noop,_add_heat=function(self)if ext:charge_template() and ext:charge_template().overheat_percent then error('heat transition not modeled')end end,_handle_shot_concluded_stats=noop,_muzzle_fx_source=noop,_reference_attachment_id=noop,_check_for_critical_strike=noop,_check_for_auto_critical_strike=noop,_check_for_auto_critical_strike_end=noop,_play_muzzle_smoke=noop,_play_shoot_sound=noop,_update_looping_shoot_sound=noop,_set_charge_animation_variable=noop,_update_sound_reflection=noop,_play_muzzle_flash_vfx=noop}
  local native_class=Spawn and an=='grenade_ability_zealot_throwing_knives' and Spawn or native_objects[a.kind]
  if native_class then
   setmetatable(o,{__index=native_class})
   o._visual_loadout_extension=visual
   o._action_reload_component=components.action_reload
   if special_sweep_scope then o._action_sweep_component={};o._weapon={};o._first_person_component={position={},rotation={}} end
   if gauntlet_special and a.kind=='melee_explosive' then o._is_server=true;o._player=player_obj end
   o._block_component=components.block
   if push_scope and a.kind=='push' then
    o._action_push_component={}
    o._locomotion_component={position=push_vector(0,0,0)}
    o._weapon={}
    o._play_push_particles=noop
    o._play_push_rumble=noop
    if PushBase then
     o._warp_charge_component=components.warp_charge
     o._pay_warp_charge_cost_immediate=PushBase._pay_warp_charge_cost_immediate
    end
   end
   o._movement_state_component=components.movement_state
   o._dodge_character_state_component=components.dodge_character_state
   o._dialogue_input={get_event_data_payload=noop,trigger_dialogue_event=noop}
   o._animation_extension={anim_event_1p=noop}
   o.running_action_state=native_class.running_action_state or noop
  end
  if Spawn and native_class==Spawn then
   o._action_component=shot -- ActionSpawnProjectile has its own field.
   o._is_server=true;o._player=player_obj;o._player.remote=false
   o._ability_extension=ability_extension;o._ability_type='grenade_ability'
   o._shooting_status_component=knife_status;o._charge_component=charge
   o._projectiles_fire_offsets={};o._projectiles_fired={};o._projectile_units={};o._projectile_locomotion_extensions={}
   o._proc_buffs=noop
   local projectile={}
   local extension=ScriptUnit.extension
   ScriptUnit.extension=function(u,k)if u==projectile and k=='locomotion_system' then return {} end;return extension(u,k)end
   o._spawn_projectile_unit=function()return projectile end
   o._fire_projectile=function(_,tt,unit)
    assert(unit==projectile)
    shot_requests=shot_requests+1
    knife_receipt.dispatch_t=tt
    knife_receipt.context=wa.action_context_id
   end
  end
  if a.kind=='aim' or a.kind=='unaim' or a.kind=='block_aiming' or a.kind=='block_unaim' then
   o._weapon_tweak_templates_component=aim_tweak;o._spread_control_component={};o._sway_control_component={};o._sway_component={};o._movement_state_component=components.movement_state;o._locomotion_component={};o._inair_state_component={};o._peeking_component={peeking_is_possible=false,is_peeking=false};o._first_person_extension={};o._animation_extension=aim_animation
   if a.kind=='aim' then o.running_action_state=Aim.running_action_state end
  end
  o.start=function(self,settings,tt,scale,params)
   started[#started+1]={action=an,t=tt,raw=params.used_input,context=wa.action_context_id,transition=wa.transition_type,previous=wa.previous_action_name}
   if native_class then native_class.start(self,settings,tt,scale,params)
   elseif a.kind=='flamer_gas_burst' then FlameBurst.start(self,settings,tt,scale,params)
   elseif a.kind=='flamer_gas' and name=='flamer_p1_m1' then Flame.start(self,settings,tt,scale,params)
   elseif a.kind=='charge_ammo' then ChargeAmmo.start(self,settings,tt,scale,params)
   elseif shoot_kinds[a.kind] then Shoot.start(self,settings,tt,scale,params)
   elseif a.kind=='aim' then Aim.start(self,settings,tt,scale,params)
   elseif a.kind=='unaim' then Unaim.start(self,settings,tt,scale,params)
   elseif a.kind=='reload_state' or a.kind=='reload_shotgun' then error('native reload execution outside fixture') end
  end
  o.fixed_update=function(self,dt0,tt,elapsed,fr)
   if native_class then return native_class.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='flamer_gas_burst' then return FlameBurst.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='flamer_gas' and name=='flamer_p1_m1' then return Flame.fixed_update(self,dt0,tt,elapsed,fr)
   elseif a.kind=='charge_ammo' then return Charge.fixed_update(self,dt0,tt,elapsed,fr)
   elseif shoot_kinds[a.kind] then return Shoot.fixed_update(self,dt0,tt,elapsed,fr) end
  end
  o.finish=function(self,reason,d,tt,elapsed)
   finished[#finished+1]={action=an,reason=reason,t=tt,context=wa.action_context_id,start=wa.start_t,elapsed=elapsed,transition=d and d.transition_type,new_kind=d and d.new_action_kind}
   if native_class then native_class.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='flamer_gas_burst' then FlameBurst.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='flamer_gas' and name=='flamer_p1_m1' then Flame.finish(self,reason,d,tt,elapsed)
   elseif a.kind=='charge_ammo' then Charge.finish(self,reason,d,tt,elapsed) end
  end
  if a.kind=='flamer_gas_burst' then
   o._is_server=false;o._target_damage_times={};o._target_hit_mass_lerp_t={};o._target_actors={};o._target_dot_stacks={};o._target_dot_damage_times={}
   o._action_module_position_finder_component={};o._action_flamer_gas_component={};o._block_component={}
   o._acquire_targets=function(self,tt)self._action_module_position_finder_component.position_valid=false end
   o._shoot=function(self,...)FlameBurst._shoot(self,...);shot_requests=shot_requests+1 end
   setmetatable(o,{__index=FlameBurst})
  elseif a.kind=='flamer_gas' and name=='flamer_p1_m1' then
   o._is_server=false;for _,k in ipairs({'_target_indexes','_target_hit_mass_lerp_t','_target_actors','_target_damage_times','_target_frame_counts','_target_dot_stacks'}) do o[k]={} end
   o._action_module_position_finder_component={};o._action_flamer_gas_component={};o._block_component={}
   o._acquire_targets=function(self,tt)self._action_module_position_finder_component.position_valid=false end
   o.running_action_state=Flame.running_action_state
   o._shoot=function(self,...)Flame._shoot(self,...);shot_requests=shot_requests+1 end
   setmetatable(o,{__index=Flame})
  elseif (has_ammo_special or special_pellets) and a.kind=='shoot_pellets' then
   o._action_shoot_pellets_component={num_pellets_fired=0};o._set_haptic_trigger_template=noop
   o._shoot=function(self,...)if self._action_shoot_pellets_component.num_pellets_fired==0 then shot_requests=shot_requests+1 end;pellet_frames=pellet_frames+1 end
   setmetatable(o,{__index=Pellet})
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
 local stance_parser,stance_handler
 if stance_scope then
  local lane='combat_ability_action'
  local ability_path='scripts/extension_systems/ability/player_unit_ability_extension.lua'
  local ability_source=source(ability_path)
  local fill=assert(ability_source:match('(local function _fill_action_params%(.-\nend)'))
  ability_env._fill_action_params=assert(load(fill..'\nreturn _fill_action_params','@'..ability_path,'t',ability_env))()
  extract(ability_path,'PlayerUnitAbilityExtension',
   {'_condition_func_params','action_input_is_currently_valid','update_ability_actions'},ability_env)

  local definition=ability_def
  local ability_template=nreq('scripts/settings/ability/ability_templates/'..definition.ability_template)
  deps['scripts/settings/ability/ability_templates/ability_templates'][definition.ability_template]=ability_template
  local ability_slot=ability_extension:get_slot_name('combat_ability')
  local stance_action='action_stance_change'
  local settings=assert(ability_template.actions[stance_action])
  components[lane]={}
  components.lunge_character_state={is_lunging=false}
  components.exploding_character_state={is_exploding=false}
  stance_parser=setmetatable({},{__index=parser_class})
  stance_parser:init(player,lane,components[lane],{ability_component_name='combat_ability',
   action_input_type='ability',templates={[definition.ability_template]=ability_template},
   action_extension=ability_extension},2)
  local action_input={
   set_active_slot=function(_,id,s)assert(id==lane);stance_parser:set_active_slot(s)end,
   last_action_auto_completed=function()return stance_parser:last_action_auto_completed()end,
   peek_next_input=function()return stance_parser:peek_next_input()end,
   consume_next_input=function(_,id,tt)assert(id==lane);stance_parser:consume_next_input(tt)end,
   action_transitioned_with_automatic_input=function(_,id,k,tt)assert(id==lane);stance_parser:action_transitioned_with_automatic_input(k,tt)end,
  }
  local extension=ScriptUnit.extension
  ScriptUnit.extension=function(u,k)if k=='action_input_system' then return action_input end;return extension(u,k)end
  local ability_data_path='scripts/settings/ability/ability_action_handler_data.lua'
  local ability_data=assert(load(source(ability_data_path),'@'..ability_data_path,'t',setmetatable({require=function(path)
   if path:find('scripts/extension_systems/ability/actions/',1,true)==1 then return path end
   return nreq(path)
  end},{__index=_G})))()
  local stance_path=assert(ability_data.actions[settings.kind])..'.lua'
  stance_handler=setmetatable({},{__index=handler_class})
  stance_handler:init(player,ability_data)
  stance_handler:extensions_ready(nil,player)
  stance_handler:add_component(lane)
  stance_handler:set_active_template(lane,definition.ability_template,ability_slot)

  local base={}
  local slot_source=source('scripts/settings/item/item_slot_settings.lua')
  local slot_def=assert(load('return '..assert(slot_source:match(ability_slot..' = (%b{})'))))()
  extract('scripts/extension_systems/weapon/actions/action_base.lua','ActionBase',
   {'start','finish','fixed_update','action_settings','allow_chain_actions','running_action_state',
    '_set_ability_type','_consume_ability_usage_cost'},
   setmetatable({ActionBase=base,ItemSlotSettings={[ability_slot]=slot_def}},{__index=_G}))
  local action_base=setmetatable({super=base},{__index=base})
  extract('scripts/extension_systems/weapon/actions/action_ability_base.lua','ActionAbilityBase',
   {'start','finish'},setmetatable({ActionAbilityBase=action_base},{__index=_G}))
  local stance=setmetatable({super=action_base},{__index=action_base})
  local observe={pulses={},toughness={},starts={},terminals={}}
  function buff:add_internally_controlled_buff(name,tt)
   observe.pulses[#observe.pulses+1]={name=name,t=tt,context=components[lane].action_context_id}
  end
  local talent={has_special_rule=function()return false end}
  extract(stance_path,'ActionStanceChange',{'start','finish'},setmetatable({ActionStanceChange=stance,
   Luggable={drop_luggable=noop},Vo={play_combat_ability_event=noop},special_rules=enum(),
   Toughness={recover_max_toughness=function(unit,reason)
    assert(unit==player)
    observe.toughness[#observe.toughness+1]=reason
   end}},{__index=_G}))
  local object=setmetatable({_action_settings=settings,_player_unit=player,_is_server=true,
   _inventory_component=inv,_ability_extension=ability_extension,_talent_extension=talent,
   _ability_template_tweak_data=definition.ability_template_tweak_data,trigger_anim_event=noop},{__index=stance})
  function object:start(action,tt,scale,params)
   stance.start(self,action,tt,scale,params)
   observe.starts[#observe.starts+1]={context=components[lane].action_context_id,t=tt,raw=params.used_input}
  end
  function object:finish(reason,data,tt,elapsed,action)
   stance.finish(self,reason,data,tt,elapsed,action)
   observe.terminals[#observe.terminals+1]={context=components[lane].action_context_id,t=tt,reason=reason}
  end
  ability_extension._action_handler=stance_handler
  ability_extension._unit_data_extension=ude
  ability_extension._input_extension=input
  ability_extension._talent_extension=talent
  ability_extension._abilities={[lane]={ability=definition,ability_type='combat_ability',slot_name=ability_slot,
   ability_template=ability_template,actions={[stance_action]=object}}}
  stance_receipt={ability=ability_extension,definition=definition,template=ability_template,
   component=components[lane],observation=observe,inventory=inv}
 end
 local function step(values)
  raw=values;parser:fixed_update(player,dt,t,frame);h:update_actions(frame,'weapon_action',cond,template.actions,objects,{slot_name='slot_secondary',player_unit=player,weapon={inventory_slot_component=slot,weapon_template=template}});h:fixed_update(dt,t,cond,frame)
  if stance_parser then
   stance_parser:fixed_update(player,dt,t,frame)
   ability_extension:update_ability_actions(frame)
   stance_handler:fixed_update(dt,t,ability_extension:_condition_func_params(),frame)
  end
  frame=frame+1;t=frame*dt
 end
 local mod={_cached_player=player_obj,_target={unit=target,distance=2,hit_zone='torso',template_name=name},_release_until=0,_stats={},_fire_cycle=cycle,_native_input146=NativeInput}
 function mod:info()end
 function mod:warning()end
 function mod:is_enabled()return true end
 function mod:persistent_table()return {} end
 function mod:io_dofile(p)return modfile(p:match('([^/]+)$'))end
 local keys={'action_one_pressed','action_one_hold','action_one_release','weapon_reload_pressed','weapon_reload_hold','action_two_pressed','action_two_hold','weapon_extra_pressed','quick_wield','weapon_extra_hold'}
 local lookup={};for i,k in ipairs(keys)do lookup[k]=i end
 local handler={_player=player_obj,_action_lookup=lookup}
 local service={};local physical={};local disabled=false;local ray=true
 local function cache_value(_,c,i,k)local v=c[lookup[k]];return v and v[i]==true or false,v end
 local shared={mod=mod,_read_component=function(_,k)return components[k]end,_player_is_local_human=function(p)return p==player_obj end,_safe_extension_resimulating=function(d)return d.is_resimulating end,_now=function()return t end,_input_bool=function(_,k)return physical[k]==true end,_physical_hold=function(_,k)return physical[k]==true,physical[k]~='UNKNOWN'end,_fire_input_allowed=function()return true end,_safe_setting=function(k,v)if k=='auto_fire' then return not disabled end;return v end,_smartdefense_busy=function()return false end,_companion_owns_view=function()return false end,_trigger_activation_ok19=function()return not disabled end,_health_alive=function()return true end,_weapon_is_ranged=function()return true end,_target_alive=function(u)return u==target end,_hook_camera=function()return {},{}end,_fire_alignment=function()return ray end,_direct_enemy19=function()return ray and target or nil end,_weapon_aim_profile=function()return {}end,FIRE_MANUAL_ACTIONS={'weapon_reload_pressed','weapon_reload_hold','weapon_extra_pressed','quick_wield','action_two_pressed'}}
 local lifecycle=NativeInput.new_lifecycle(shared,cache_value)
 local function tick(phys,controller)
  physical=phys or {};local c={};for i,k in ipairs(keys)do c[i]={[1]=physical[k]==true}end
  local owned=controller(c);local result={};for i,k in ipairs(keys)do result[k]=c[i][1] end
  step(result);return owned,result
 end
 local f={template=template,wa=wa,slot=slot,charge=charge,shot=shot,handler=handler,ext=ext,parser=parser,lifecycle=lifecycle,step=step,tick=tick,started=started,finished=finished,shared=shared,cache_value=cache_value,now=function()return t end,shots=function()return shot_requests end,Ammo=Ammo,keys=keys,player=player,target=target,alt=alt,mod=mod,service=service,block=components.block}
 function f:initialize_ammo(clip,reserve,max_clip)
  assert(#started==0,'native ammunition seed must precede input')
  slot.current_ammunition_clip[1]=clip
  slot.max_ammunition_clip[1]=max_clip
  slot.current_ammunition_reserve=reserve
 end
 function f:registered_tick(phys,callback)return tick(phys,function(c)return callback(handler,c,service,1)end)end
 function f:observed_identities()return observed_identities()end
 f.knife=knife_receipt
 f.stance=stance_receipt
 function f:sweep_observations()return sweep_windows end
 if gauntlet_special then
  function f:gauntlet_contact(contact)gauntlet_contact=contact end
  function f:gauntlet_observations()return gauntlet_hit,gauntlet_dispatch,gauntlet_penalty end
 end
 function f:special_observations()return special_activations,special_deactivations,pellet_frames end
 function f:push_observations()
  return push_dispatches,stamina.current_fraction,components.warp_charge.current_percentage,
   components.warp_charge.last_charge_at_t,push_dispatch_t
 end
 function f:push_charge_cost(action)
  local definition=charge_templates[action.charge_template]
  return definition and definition.warp_charge_percent or 0
 end
 function f:charge_tick(phys)return tick(phys,function(c)return lifecycle:tick(handler,c,service,1)end)end
 function f:external_native_stop(reason)
  h._alternate_fire_component=alt
  h._action_input_extension.clear_input_queue_and_sequences=function(_,id)assert(id=="weapon_action");parser:clear_input_queue_and_sequences()end
  h:stop_action('weapon_action',reason,nil,t,template.actions,objects,{slot_name='slot_secondary',player_unit=player,weapon={inventory_slot_component=slot,weapon_template=template}},cond)
 end
 function f:set_ray(v)ray=v end
 function f:set_disabled(v)disabled=v end
 function f:ledger()
  -- Controlled spatial input; no replacement of the actual native resolver,
  -- resource gate, target relation, controller or parser. Ray can be lost.
  local vecmt={__sub=function(a,b)return setmetatable({x=a.x-b.x,y=a.y-b.y,z=a.z-b.z},getmetatable(a))end}
  local function vec(x,y,z)return setmetatable({x=x,y=y,z=z},vecmt)end
  Vector3=setmetatable({zero=function()return vec(0,0,0)end,length=function(x)return math.sqrt(x.x*x.x+x.y*x.y+x.z*x.z)end},{__call=function(_,...)return vec(...)end})
  local origin,direction,point=vec(0,0,0),vec(0,1,0),vec(0,2,0)
  local side={enemy_units_lookup={[target]=true}}
  Managers.state.extension.system=function(_,k)if k=='side_system' then return {side_by_unit={[player]=side}} end end
  get_mod=function()return nil end
  WeaponTemplate=wtdep
  _G.Ammo=Ammo
  shared._normalize=function(v)return v end
  shared._hook_camera=function()return origin,direction end
  shared._shot_first_hit=function()if ray then return target,point,'torso' end end
  shared._current_center_first_hits=function(_,_,u)if ray and u==target then return true,target,point,'torso' end;return false end
  if scope=='special_hold_sweep' then
   shared._enemy_units=function()return ray and {target} or {} end
  end
  shared._candidate_point=function(x)if x and x.unit==target then return point end end
  shared._natural_weakspot=function()return false end
  shared._damage_cache_estimate=function()return nil end
  shared._breed=function(u)if u==target then return {name='fixture_enemy'},'fixture_enemy',{}end end
  shared._health_alive=function(u)return u==player or u==target end
  shared._armor_type=function()return 'unarmored' end
  shared._current_health=function()return 100 end
  shared._is_training_mode=function()return false end
  shared._shot_snapshot=function()return {ammo=Ammo.current_ammo_in_clips(slot),fire_t=shot.fire_last_t,ammo_t=slot.last_ammunition_usage}end
  shared._stop_fire_simulation=function()mod._fire_ticket=nil end
  shared._fire_note=noop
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
  modfile('SmartAimingTriggerAndLedger')(shared)
  function self:full_tick(phys)return tick(phys,function(c)return shared._inject_fire(handler,c,service,1)end)end
  return mod._trigger49
 end
 return f
end

local function run_charge_case(tpl,name,scenario)
 local manual_reload=scenario=='hard_override'
 local interrupted=scenario=='active_ray_lost' or scenario=='active_trigger_disable' or manual_reload
 local f=controller_fixture(tpl,name,(interrupted or scenario=='resource_depletion') and 'reload_lifecycle' or nil);local rt=f:ledger();local p=assert(f.mod._ranged_lifecycle146)
 local ticks,owned=0,0;local prior=p.tick
 p.tick=function(self,...)ticks=ticks+1;local r=prior(self,...);if r then owned=owned+1 end;return r end
 local NativeInput=modfile('SmartAimingNativeInput')
 local ads=scenario=='ads_root'
 local function physical(v)v=v or {};if ads then v.action_two_hold=true end;return v end
 local function enter_ads()
  f:set_disabled(true)
  for _=1,90 do
   local _,final=f:full_tick({action_two_hold=true})
   if f.alt.is_active and tpl.actions[f.wa.current_action_name] and tpl.actions[f.wa.current_action_name].kind=='aim'
    and final.action_two_hold==true then
    local route=NativeInput.charge_route(tpl,f.wa.current_action_name,true,
     NativeInput.live_validator(tpl,f.wa,f.ext,f.player,f.now()))
    if route then f:set_disabled(false);return route end
   end
  end
 end
 if ads and not enter_ads() then
  return nil,'native manual ADS charge root not available'
 end
 if scenario=='empty_ammo' then
  f:initialize_ammo(0,0,40)
  local clean=true
  for _=1,20 do
   local _,raw=f:full_tick({})
   clean=clean and not raw.action_one_pressed and not raw.action_one_hold and not raw.action_one_release
  end
  return clean and #f.started==0 and f.shots()==0 and not p.pending and not p.reload,
   'route_controller=NativeLifecycle146; clip=0; reserve=0; final_primary_denied='..tostring(clean)..'; starts='..#f.started
 end
 if scenario=='resource_depletion' then f:initialize_ammo(1,1,40) end
 local route=assert(NativeInput.charge_route(tpl,f.wa.current_action_name,ads,NativeInput.live_validator(tpl,f.wa,f.ext,f.player,f.now())),'no native charge route')
 local manual={action_one_pressed=true,action_one_hold=true}
 if scenario=='manual_existing' then
  f.step({action_one_hold=true});assert(f.wa.current_action_name==route.charge_name,'native manual root failed: '..f.wa.current_action_name)
  local _,r=f:full_tick(manual);assert(not p.pending and r.action_one_pressed and r.action_one_hold,'manual native charge captured')
  return true,'manual native charge untouched; context='..f.wa.action_context_id
 end
 local _,r=f:full_tick(physical(scenario=='initial_conflict' and manual or {}))
 if not p.pending then return false,'native start not requested; physical='..tostring(r.action_one_hold)..'; action='..f.wa.current_action_name end
 assert(f.wa.current_action_name==route.charge_name,'native parser did not start charge: '..f.wa.current_action_name)
 local ctx=f.wa.action_context_id;local start=f.wa.start_t
 local initial_receipt=p.pending
 local _,first=f:full_tick(physical({}));assert(p.pending,'no acknowledged charge owner')
 if interrupted then
  local acknowledged=p.pending.charge_context143==ctx and p.pending.charge_start143==start
    and p.pending.charge_component143==f.wa
  if not acknowledged then return nil,'exact charge ACK missing before boundary' end
  local physical_reload_preserved=false
  local before_clip,before_reserve=Ammo.current_ammo_in_clips(f.slot),f.slot.current_ammunition_reserve
  local reload_input_t=f.now()
  if manual_reload then
   local _,final=f:full_tick({weapon_reload_pressed=true,weapon_reload_hold=true})
   physical_reload_preserved=final.weapon_reload_pressed and final.weapon_reload_hold
    and not final.action_one_pressed and not final.action_one_release
   f:set_ray(false)
  elseif scenario=='active_ray_lost' then f:set_ray(false) else f:set_disabled(true) end
  local quiet,settled,charge_terminal=true,false,nil
  for i=1,420 do
   local _,raw=f:full_tick({})
   quiet=quiet and not raw.action_one_pressed and not raw.action_one_release and (not manual_reload and i==1 or not raw.action_one_hold)
   for _,event in ipairs(f.finished)do
    if event.context==ctx and event.start==start and event.action==route.charge_name then charge_terminal=event end
   end
   if charge_terminal and f.wa.current_action_name=='none' and not p.pending and not p.reload then settled=true;break end
  end
  local terminal_kind=charge_terminal and charge_terminal.new_kind
  if manual_reload then
   local admitted_reload,reload_terminal
   for _,event in ipairs(f.started)do
    if tpl.actions[event.action].kind==terminal_kind and event.context~=ctx and event.t==reload_input_t
     and (event.raw=='weapon_reload_pressed' or event.raw=='weapon_reload_hold') then admitted_reload=event end
   end
   for _,event in ipairs(f.finished)do
    if admitted_reload and event.context==admitted_reload.context and event.start==admitted_reload.t
     and event.action==admitted_reload.action then reload_terminal=event end
   end
   local clip_after,reserve_after=Ammo.current_ammo_in_clips(f.slot),f.slot.current_ammunition_reserve
   local paid=clip_after>before_clip and before_clip+before_reserve==clip_after+reserve_after
   return quiet and settled and physical_reload_preserved and admitted_reload and reload_terminal
    and reload_terminal.reason=='action_complete' and paid and not initial_receipt.released and f.shots()==0,
    'route_controller=NativeLifecycle146; active_ack='..tostring(acknowledged)
     ..'; charge_context='..ctx..'; terminal='..tostring(charge_terminal and charge_terminal.reason)
     ..'; physical_reload_preserved='..tostring(physical_reload_preserved)..'; reload_context='..tostring(admitted_reload and admitted_reload.context)
     ..'; reload_raw='..tostring(admitted_reload and admitted_reload.raw)..'; reload_terminal='..tostring(reload_terminal and reload_terminal.reason)
     ..'; clip='..before_clip..'->'..clip_after..'; reserve='..before_reserve..'->'..reserve_after
     ..'; stale_primary='..tostring(not quiet)..'; released='..tostring(initial_receipt.released==true)..'; emissions='..f.shots()
  end
  return quiet and settled and (terminal_kind=='reload_state' or terminal_kind=='reload_shotgun') and f.shots()==0,
   'route_controller=NativeLifecycle146; boundary='..scenario..'; active_ack='..tostring(acknowledged)
    ..'; charge_context='..ctx..'; terminal='..tostring(charge_terminal and charge_terminal.reason)
    ..'; next_native_kind='..tostring(terminal_kind)..'; quiet='..tostring(quiet)
    ..'; settled='..tostring(settled)..'; emissions='..f.shots()
 end
 if scenario=='existing_generation' then
  f.wa.action_context_id=ctx+1;f.wa.start_t=f.now();local _,r2=f:full_tick(manual)
  return not p.pending and r2.action_one_pressed and r2.action_one_hold,'external native generation changed; raw manual passthrough'
 end
 local emitted=false;local held=0;local released=false
 for i=1,180 do
  local phys=(scenario=='release_conflict' and i%2==0) and {action_one_release=true} or (scenario=='initial_conflict' and manual or {})
  local _,rr=f:full_tick(physical(phys))
  if f.wa.current_action_name==route.charge_name then
   if not rr.action_one_hold or rr.action_one_release then return false,'premature hold/release conflict' end;held=held+1
  elseif f.wa.current_action_name==route.shot_name then emitted=true;released=not rr.action_one_hold and not rr.action_one_release;break
  else break end
 end
 if not emitted then return false,'charge did not reach shoot action; action='..f.wa.current_action_name..'; hold_frames='..held end
 if scenario=='mode_transition' then
  local function exact_release(receipt,shot)
   return shot and receipt.released and receipt.release_fixed25==shot.t
    and receipt.charge_component143==f.wa and receipt.charge_context143~=shot.context
    and shot.action==receipt.route.shot_name and shot.raw==receipt.route.release_raw
  end
  local function ending(shot)
   for _,ev in ipairs(f.finished)do
    if ev.action==shot.action and ev.start==shot.t and ev.context==shot.context then return ev end
   end
  end
  local hip=f.started[#f.started]
  if not released or not exact_release(initial_receipt,hip) then return nil,'exact HIP release unavailable' end
  f:set_ray(false)
  local hip_terminal
  for _=1,180 do
   f:full_tick({})
   hip_terminal=ending(hip)
   if hip_terminal and not p.pending and f.wa.current_action_name=='none' then break end
  end
  if not hip_terminal or p.pending or f.wa.current_action_name~='none'
    or (p.stats.charge_fire_observed or 0)~=1 or f.shots()~=1 then return nil,'HIP charge owner did not settle' end
  local hip_ammo=f.Ammo.current_ammo_in_clips(f.slot)
  local armed=enter_ads()
  if not armed or armed.shot_name==hip.action then return nil,'independent native ADS route unavailable' end
  local count=#f.started
  f:set_ray(true)
  f:full_tick({action_two_hold=true})
  local ads_receipt=p.pending
  local root=f.started[#f.started]
  if not ads_receipt or root.action~=armed.charge_name or #f.started~=count+1 then
   return nil,'native ADS charge not admitted'
  end
  local shot,ads_terminal
  local preserved=true
  for _=1,360 do
   local _,final=f:full_tick({action_two_hold=true})
   preserved=preserved and final.action_two_hold==true
   local event=f.started[#f.started]
   if not shot and event.action==armed.shot_name and event.context~=hip.context then
    shot=event
    f:set_ray(false)
   end
   if shot then
    ads_terminal=ending(shot)
    if ads_terminal and not p.pending then break end
   end
  end
  f:set_disabled(true)
  for _=1,180 do
   f:full_tick({})
   if f.wa.current_action_name=='none' and not f.alt.is_active then break end
  end
  local ads_ammo=f.Ammo.current_ammo_in_clips(f.slot)
  return exact_release(ads_receipt,shot) and ads_receipt.charge_context143==root.context
    and ads_receipt.charge_start143==root.t and ads_terminal~=nil and not p.pending
    and (p.stats.charge_fire_observed or 0)==2 and f.shots()==2 and ads_ammo<hip_ammo and hip_ammo<30 and preserved
    and f.wa.current_action_name=='none' and not f.alt.is_active,
    'route_controller=NativeLifecycle146; hip='..hip.action..'; hip_context='..hip.context
     ..'; hip_terminal='..hip_terminal.reason..'; ads='..tostring(shot and shot.action)
     ..'; ads_context='..tostring(shot and shot.context)..'; ads_terminal='..tostring(ads_terminal and ads_terminal.reason)
     ..'; native_fire_acks='..(p.stats.charge_fire_observed or 0)..'; emissions='..f.shots()
     ..'; physical_ads_preserved='..tostring(preserved)..'; ammo=30->'..hip_ammo..'->'..ads_ammo
     ..'; native_shot_identities='..f:observed_identities()
 end
 if scenario=='resource_depletion' then
  local empty,refilled=false,false
  local clean=true
  f:set_ray(false)
  for _=1,420 do
   local _,raw=f:full_tick({})
   clean=clean and not raw.action_one_pressed and not raw.action_one_hold and not raw.action_one_release
   local ammo=f.Ammo.current_ammo_in_clips(f.slot)
   empty=empty or ammo==0
   refilled=empty and ammo==1 and f.slot.current_ammunition_reserve==0
   if refilled and f.wa.current_action_name=='none' and not p.pending and not p.reload then break end
  end
  local terminal
  for _,event in ipairs(f.finished)do if event.action==route.shot_name then terminal=event end end
  local ack=(p.stats.charge_fire_observed or 0)==1
  return released and f.shots()==1 and empty and refilled and terminal~=nil
    and terminal.reason=='new_interrupting_action' and terminal.new_kind=='reload_state'
    and f.wa.current_action_name=='none' and not p.pending and not p.reload and clean and ack,
   'route_controller=NativeLifecycle146; charge_context='..ctx..'; shot_context='..tostring(terminal and terminal.context)
    ..'; exhausted_clip='..tostring(empty)..'; native_reload_from_last_reserve='..tostring(refilled)
    ..'; native_emissions='..f.shots()..'; ack='..tostring(ack)
    ..'; terminal='..tostring(terminal and terminal.reason)..'; no_retry='..tostring(clean)
 end
 local ammo_before=30;f:full_tick(physical({}));f:set_disabled(true);for i=1,100 do f:full_tick({});if f.wa.current_action_name=='none' and not p.pending then break end end
 local shots=f.shots();local terminal=f.wa.current_action_name=='none';local ammo=f.Ammo.current_ammo_in_clips(f.slot)
 return released and shots==1 and ammo<ammo_before and terminal and owned>0 and (rt.stats.starts or 0)==0,'route_controller=NativeLifecycle146; route_owned='..owned..'; responsive_starts='..tostring(rt.stats.starts or 0)..'; slot=slot_secondary; charge_start='..start..'; charge_context='..ctx..'; hold_frames='..held..'; shots='..shots..'; ammo='..ammo..'; terminal='..tostring(terminal)..'; raw_release_protocol='..route.release_raw..'=false; native_shot_identities='..f:observed_identities()
end

local function source_ranged_lifecycle(f,tpl,trigger,scenario,push_action)
 local function wait_for(predicate,frames,physical)
  for _=1,frames do
   if predicate() then return true end
   f:full_tick(physical or {})
  end
  return predicate()==true
 end
 local function current()
  return tpl.actions[f.wa.current_action_name]
 end
 local function count(action)
  local n=0
  for _,event in ipairs(f.started)do if event.action==action then n=n+1 end end
  return n
 end
 local function finished(action)
  for _,event in ipairs(f.finished)do if event.action==action then return event end end
 end
 local function ammo()return f.Ammo.current_ammo_in_clips(f.slot) end
 local function primary(r)return r.action_one_pressed or r.action_one_hold or r.action_one_release end
 if scenario=='special_hold_sweep' then
  f:set_ray(false)
  local windup_name,windup
  for name,action in pairs(tpl.actions)do
   if action.kind=='windup' and action.start_input=='special_action_hold' then windup_name,windup=name,action;break end
  end
  if not windup then return nil,'native held-special windup absent' end
  local input=tpl.action_inputs[windup.start_input].input_sequence[1].input
  local lanes={}
  for _,follow in ipairs({'special_action_light','special_action_heavy'})do
   if windup.allowed_chain_actions[follow] then lanes[#lanes+1]={key=follow} end
  end
  local trigger_on_end=windup.conditional_state_to_action_input and windup.conditional_state_to_action_input.action_end
  if trigger_on_end then lanes[#lanes+1]={key=trigger_on_end.input_name,automatic=true} end
  local observed={}
  for _,lane in ipairs(lanes)do
   local follow=lane.key
   local link=assert(windup.allowed_chain_actions[follow])
   local is_push=tpl.actions[link.action_name].kind=='push'
   local prior_push,prior_stamina=f:push_observations()
   local prior_ammo=ammo()
   local prior=#f.started
   local legal=f.ext:action_input_is_currently_valid('weapon_action',windup.start_input,input,f.now())
   local _,final=f:full_tick({[input]=true})
   local start=f.started[#f.started]
   if not legal or final[input]~=true or #f.started~=prior+1 or start.action~=windup_name or start.raw~=input then
    return nil,'native held-special windup unavailable; action='..f.wa.current_action_name
   end
   if lane.automatic then
    local entered=wait_for(function()return #f.started>prior+1 end,100,{[input]=true})
    if not entered then return nil,'native automatic bayonet continuation unavailable' end
   else
    local duration=tpl.action_inputs[follow].input_sequence[1].duration or 0
    local chain_ready=wait_for(function()
     return f.now()-start.t>duration+1/60 and
      f.ext:action_input_is_currently_valid('weapon_action',follow,input,f.now())
    end,100,{[input]=true})
    if not chain_ready then return nil,'native held-special chain not ready: '..follow end
    local _,released=f:full_tick({})
    if released[input] then return false,'physical special release overwritten' end
   end
   local followup=f.started[#f.started]
   if #f.started~=prior+2 or followup.action~=link.action_name or followup.context==start.context
     or (lane.automatic and followup.raw~=nil) or (not lane.automatic and followup.raw~=input) then
    return nil,'native held-special release did not enter '..link.action_name..'; action='..f.wa.current_action_name
   end
   local terminal
   local settled=wait_for(function()
    for _,ev in ipairs(f.finished)do
     if ev.context==followup.context and ev.start==followup.t and ev.action==followup.action then terminal=ev end
    end
    return terminal~=nil and f.wa.current_action_name=='none' and not trigger.pending
   end,180)
   local window=f:sweep_observations()[followup.context]
   local dispatch,stamina,_,_,push_t=f:push_observations()
   local effect=is_push and dispatch==prior_push+1 and stamina<prior_stamina
      and push_t and push_t>=followup.t and terminal and push_t<=terminal.t
      or not is_push and window and window.start==followup.t and window.action==followup.action
   if not settled or terminal.reason~='action_complete' or not effect or f.shots()~=0
      or name=='shotpistol_shield_p1_m1' and ammo()~=prior_ammo then
    return false,'native held-special follow-up did not settle: '..follow
   end
   observed[#observed+1]=follow..(lane.automatic and '_automatic' or '')..'='..followup.action..':'
    ..start.context..'->'..followup.context..':'..terminal.reason..(is_push and ':push_dispatch_and_stamina' or ':sweep_window')
  end
  if tpl.actions.action_bash_start and #observed~=2 then return nil,'both native shield bash routes are required' end
  return #observed>0,'native_special_sweeps='..table.concat(observed,',')..'; physical_special_hold_release=true; native_windows='
   ..#observed..'; emissions=0; hit_or_damage=UNOBSERVED'
 elseif scenario=='special_sweep' then
  f:set_ray(false)
  local candidates={}
  for _,entry in ipairs(tpl.action_input_hierarchy)do
   local k=entry.input;local input=tpl.action_inputs[k];local first=input and input.input_sequence[1];local r=first and first.input
   if r and (r=='weapon_extra_pressed' or r=='weapon_extra_hold') and f.ext:action_input_is_currently_valid('weapon_action',k,r,f.now()) then
    for an,a in pairs(tpl.actions)do if a.start_input==k and (a.kind=='sweep' or a.kind=='windup') then candidates[an]=true end end
   end
  end
  if not next(candidates) then return nil,'no admitted direct sweep/windup route' end
  local _,r=f:full_tick({weapon_extra_pressed=true,weapon_extra_hold=true})
  local first=f.started[#f.started]
  if not first or not candidates[first.action] or not r.weapon_extra_pressed or not r.weapon_extra_hold then return nil,'native special input not admitted: '..tostring(first and first.action) end
  local action=tpl.actions[first.action];local shot=first
  if action.kind=='windup' then
   shot=nil
   local chained=wait_for(function()
    local x=f.started[#f.started]
    if x and x.context~=first.context and tpl.actions[x.action].kind=='sweep' then
     for _,edge in pairs(action.allowed_chain_actions or {})do if edge.action_name==x.action then shot=x;return true end end
    end
    return false
   end,180)
   if not chained then return nil,'native windup did not reach actual sweep' end
  end
  local term
  local complete=wait_for(function()
   for _,ev in ipairs(f.finished)do if ev.action==shot.action and ev.context==shot.context and ev.start==shot.t then term=ev end end
   return term~=nil and f.wa.current_action_name=='none' and not trigger.pending
  end,300)
  local window=f:sweep_observations()[shot.context]
  return complete and term.reason=='action_complete' and window and window.start==shot.t and window.action==shot.action and f.shots()==0,
   'special_kind=sweep; initial_action='..first.action..'; initial_context='..first.context..'; actual_sweep='..shot.action..'; native_context='..shot.context..'; native_start='..shot.t..'; native_window_completed='..tostring(window~=nil)..'; terminal='..tostring(term and term.reason)..'; no_hit_or_damage=UNOBSERVED; scope=CONTROLLED_NATIVE_LUA_WINDOW'
 elseif scenario=='special_lifecycle' then
  f:set_ray(false)
  local special=push_action or tpl.special_action_name
  local push=special and tpl.actions[special]
  if push and push.kind=='push' then
   local input=tpl.action_inputs[push.start_input].input_sequence[1].input
   local legal=f.ext:action_input_is_currently_valid('weapon_action',push.start_input,input,f.now())
   local prior,stamina_before,warp_before=f:push_observations()
   local _,raw=f:full_tick({[input]=true})
   local start=f.started[#f.started]
   if not legal or not start or start.action~=special or start.raw~=input or raw[input]~=true then
    return nil,'native weapon push was not admitted'
   end
   local done=wait_for(function()return finished(special)~=nil and f.wa.current_action_name=='none' end,180)
   local terminal=finished(special)
   local dispatches,stamina_after,warp_after,warp_t,dispatch_t=f:push_observations()
   local expected_warp=f:push_charge_cost(push)
   local warp_settled=warp_after==warp_before+expected_warp
   local dispatch_time=dispatch_t and dispatch_t-start.t
   local on_time=dispatch_time and dispatch_time>=push.damage_time-1e-6 and dispatch_time<=push.damage_time+1/60+1e-6
   if expected_warp>0 then warp_settled=warp_settled and warp_t==dispatch_t end
   return done and terminal.context==start.context and terminal.start==start.t and terminal.reason=='action_complete'
     and dispatches==prior+1 and stamina_after<stamina_before and f.shots()==0 and on_time and warp_settled,
    'scope=NATIVE_SPECIAL_PUSH; action='..special..'; native_context='..start.context
     ..'; native_dispatches='..(dispatches-prior)..'; stamina='..stamina_before..'->'..stamina_after
     ..'; warp='..warp_before..'->'..warp_after..'; warp_settled='..tostring(warp_settled)
     ..'; dispatch_time='..tostring(dispatch_time)..'; native_damage_time='..push.damage_time
     ..'; terminal='..tostring(terminal and terminal.reason)..'; hit_or_damage=UNOBSERVED'
  end
  local selected,key,raw
  local function choose(entries)
   for _,entry in ipairs(entries or {})do
    local k=entry.input;local input=tpl.action_inputs[k]
    local first=input and input.input_sequence[1];local r=first and first.input
    if r and (r=='weapon_extra_pressed' or r=='weapon_extra_hold') and f.ext:action_input_is_currently_valid('weapon_action',k,r,f.now()) then
     local a
     for an,settings in pairs(tpl.actions)do
      if settings.start_input==k and (settings.kind=='toggle_special' or settings.kind=='ranged_load_special') then a=an;break end
     end
     if a then return a,k,r end
    end
   end
  end
  selected,key,raw=choose(tpl.action_input_hierarchy)
  if not selected then return nil,'native toggle/load route unavailable; other special class not yet bound' end
  local a=tpl.actions[selected]
  if a.kind=='ranged_load_special' then f:initialize_ammo(2,8,4) end
  local before,reserve,charges=ammo(),f.slot.current_ammunition_reserve,f.slot.num_special_charges
  local _,r=f:full_tick({[raw]=true})
  local start=f.started[#f.started]
  if not start or start.action~=selected or start.raw~=raw or not r[raw] then return nil,'physical special admission mismatch' end
  local terminal
  local completed=wait_for(function()
   for _,ev in ipairs(f.finished)do if ev.action==selected and ev.context==start.context and ev.start==start.t then terminal=ev end end
   return terminal~=nil and f.wa.current_action_name=='none' and not trigger.pending
  end,480)
  local activations=f:special_observations()
  if not completed or not f.slot.special_active or activations~=1 then return nil,'native special transition/terminal incomplete; terminal='..tostring(terminal and terminal.reason)..'; active='..tostring(f.slot.special_active)..'; activations='..activations end
  if a.kind=='ranged_load_special' then
   local rs=a.reload_settings
   local spent=rs and (rs.cost or 0) or 0;local added=rs and (rs.refill_amount or 0) or 0
   local resource=ammo()==before+added and f.slot.current_ammunition_reserve==reserve-spent
   if tpl.weapon_special_class=='WeaponSpecialFakeSeparateAmmoPool' then resource=resource and f.slot.num_special_charges==charges-1 end
   if not resource then return nil,'native special load resource proof incomplete' end
   -- Firing the actual special shell is required for a loaded-shot special.
   local physical={action_one_pressed=true,action_one_hold=true}
   local n=#f.started;local _,shot_raw=f:full_tick(physical);local shot_event=f.started[#f.started]
   if #f.started<=n or not shot_event or shot_event.raw~='action_one_pressed' or not shot_raw.action_one_pressed then return nil,'loaded special shell not admitted' end
   local shot_terminal
   local shot_done=wait_for(function()for _,ev in ipairs(f.finished)do if ev.action==shot_event.action and ev.context==shot_event.context and ev.start==shot_event.t then shot_terminal=ev end end;return shot_terminal~=nil and f.wa.current_action_name=='none' and not trigger.pending end,480)
   local saw_special=false
   for token in f:observed_identities():gmatch('[^~]+')do local act,active,ctx=token:match('^([^,]+),[^,]+,[^,]+,[^,]+,[^,]+,([^,]+),[^,]+,([^,]+),[^,]+$');if act==shot_event.action and active=='true' and tonumber(ctx)==shot_event.context then saw_special=true end end
   return shot_done and saw_special and f.shots()==1 and not f.slot.special_active and ammo()<before+added,
    'special_kind='..a.kind..'; special_action='..selected..'; native_context='..start.context..'; native_start='..start.t..'; native_resource='..before..'->'..(before+added)..'->'..ammo()..'; reserve='..reserve..'->'..f.slot.current_ammunition_reserve..'; native_special_emission='..tostring(saw_special)..'; shot_context='..shot_event.context..'; terminal='..tostring(shot_done)..'; deactivated='..tostring(not f.slot.special_active)..'; native_shot_identities='..f:observed_identities()
  end
  -- A manual-toggle-only flashlight is a persistent native state, not a
  -- new shot configuration. Prove actual entry, timed transition, terminal.
  -- For a native deactivation input that exists, require its own native edge.
  local deactivated=false
  if a.deactivation_time~=nil then
   f:full_tick({});local _,rr=f:full_tick({[raw]=true})
   local off=f.started[#f.started]
   if off and off.context~=start.context and off.raw==raw and rr[raw] then
    deactivated=wait_for(function()return not f.slot.special_active and f.wa.current_action_name=='none' end,480)
   end
   if not deactivated then return nil,'native toggle deactivation not verified' end
  end
  return true,'special_kind='..a.kind..'; special_action='..selected..'; native_context='..start.context..'; native_start='..start.t..'; native_state_activation=true; native_deactivation='..tostring(deactivated)..'; terminal='..terminal.reason..'; physical_special_preserved=true; no_synthetic_fire='..tostring(f.shots()==0)..'; effect=STATE_ONLY_NO_HIT_OR_DAMAGE'
 elseif scenario=='reload_fire' or scenario=='reload_lifecycle' then
  local shot=tpl.actions.action_shoot_hip_from_reload
  local reload_fire=scenario=='reload_fire'
  if reload_fire and not shot then return nil,'source reload-fire branch absent' end
  f:initialize_ammo(reload_fire and 1 or 0,2,4)
  f:set_ray(false)
  local block=tpl.actions.action_block
  if block and block.kind=='block_aiming' then
   f:full_tick({action_two_hold=true})
   if not wait_for(function()return f.wa.current_action_name=='action_block' end,80,{action_two_hold=true}) then
    return nil,'native shield block did not provide preceding action'
   end
   if not wait_for(function()return f.wa.current_action_name=='none' and not f.block.is_blocking end,120) then
    return nil,'native shield block did not settle before reloading'
   end
  end
  local _,r=f:full_tick({weapon_reload_pressed=true,weapon_reload_hold=true})
  local active=current()
  if not (active and (active.kind=='reload_shotgun' or active.kind=='reload_state')) then
   return nil,'native manual reload did not start: '..f.wa.current_action_name
  end
  local reload_name=f.wa.current_action_name
  local reload_ctx=f.wa.action_context_id
  local initial=ammo()
  local initial_reserve=f.slot.current_ammunition_reserve
  local refill=wait_for(function()return ammo()>initial end,720)
  if not refill then return nil,'native reload did not transfer from reserve; action='..f.wa.current_action_name end
  local reloaded=ammo()
  local reserve=f.slot.current_ammunition_reserve
  if reload_fire then
   local target='action_shoot_hip_from_reload'
   local function legal_chain()
    local a=current()
    local link=a and a.allowed_chain_actions and a.allowed_chain_actions.shoot_pressed
    return link and link.action_name==target and
     f.ext:action_input_is_currently_valid('weapon_action','shoot_pressed','action_one_pressed',f.now())
   end
   if not wait_for(legal_chain,120) then
    return nil,'no legal native reload-fire chain after reserve transfer: '..f.wa.current_action_name
   end
   reload_name=f.wa.current_action_name
   reload_ctx=f.wa.action_context_id
   reloaded=ammo()
   reserve=f.slot.current_ammunition_reserve
   local _,fire=f:full_tick({action_one_pressed=true,action_one_hold=true})
   local start=f.started[#f.started]
   local entered=f.wa.current_action_name==target and start and start.raw=='action_one_pressed'
   local terminal=wait_for(function()return finished(target)~=nil and not trigger.pending end,300)
   local reload_finish=finished(reload_name)
   return entered and terminal and fire.action_one_pressed==true and f.shots()==1
    and ammo()==reloaded-1 and reserve==initial_reserve-(reloaded-initial)
    and reload_finish and reload_finish.reason=='new_interrupting_action' and not trigger.pending,
    'reload='..reload_name..'; reload_context='..reload_ctx..'; reserve='..initial_reserve..'->'..reserve
    ..'; ammo='..initial..'->'..reloaded..'->'..ammo()..'; action='..target
    ..'; native_context='..tostring(start and start.context)..'; native_start='..tostring(start and start.t)
    ..'; terminal='..tostring(terminal)..'; input=PHYSICAL_PRIMARY; native_shot_identities='..f:observed_identities()
  end
  local terminal=wait_for(function()return finished(reload_name)~=nil and f.wa.current_action_name=='none' and not trigger.pending end,720)
  return terminal and r.weapon_reload_pressed==true and ammo()>initial
   and f.slot.current_ammunition_reserve<initial_reserve and f.shots()==0,
   'action='..reload_name..'; native_context='..reload_ctx..'; ammo='..initial..'->'..ammo()
   ..'; reserve='..initial_reserve..'->'..f.slot.current_ammunition_reserve..'; terminal='..tostring(terminal)
 elseif scenario=='dual_special' then
  f:set_ray(false)
  local proven={}
  for _,side in ipairs({'right','right','left','left'})do
   local windup='action_special_twirl_'..side
   local attack='action_special_shoot_'..side
   local prior_count=#f.started
   local before=ammo()
   local _,special=f:full_tick({weapon_extra_hold=true})
   if special.weapon_extra_hold~=true then return false,'physical special hold lost' end
   if side=='left' then
    local ready=wait_for(function()return f.ext:action_input_is_currently_valid(
     'weapon_action','weapon_special','weapon_extra_hold',f.now()) end,120)
    if not ready then return nil,'native right-to-left twirl chain not legal' end
    f:full_tick({weapon_extra_hold=true})
   end
   if f.wa.current_action_name~=windup then return nil,'native twirl did not start: '..f.wa.current_action_name end
   if not wait_for(function()return f.ext:action_input_is_currently_valid(
     'weapon_action','shoot_pressed','action_one_pressed',f.now()) end,120) then
    return nil,'native twirl-to-fire chain denied: '..f.wa.current_action_name
   end
   local _,raw=f:full_tick({action_one_pressed=true,action_one_hold=true})
   local start=f.started[#f.started]
   if #f.started<=prior_count or not start or start.action~=attack or start.raw~='action_one_pressed'
      or raw.action_one_pressed~=true then return false,'special shot did not consume physical primary' end
   local terminal=wait_for(function()return f.wa.current_action_name=='none' and not trigger.pending end,180)
   if not terminal or ammo()~=before-1 then return false,'special shot terminal/resource transition absent' end
   for token in f:observed_identities():gmatch('[^~]+')do
    local action,index,context=token:match('^([^,]+),([^,]+),[^,]+,[^,]+,[^,]+,[^,]+,[^,]+,([^,]+)')
    if action==attack and tonumber(context)==start.context then proven[action..':'..index]=true end
   end
  end
  local exact=proven['action_special_shoot_left:1'] and proven['action_special_shoot_left:2']
   and proven['action_special_shoot_right:1'] and proven['action_special_shoot_right:2']
  return exact==true and f.shots()==4 and ammo()==26 and not trigger.pending,
   'twirl_routes=right,right,left,left; input=PHYSICAL_SPECIAL_AND_PRIMARY; shots='..f.shots()
   ..'; ammo='..ammo()..'; terminal='..tostring(f.wa.current_action_name=='none')
   ..'; native_shot_identities='..f:observed_identities()
 elseif scenario=='blocking_fire' then
  f:set_ray(false)
  local held={action_two_hold=true}
  if not wait_for(function()return f.block.is_blocking==true and f.wa.current_action_name=='action_block' end,80,held) then
   return nil,'native actionable block unavailable: '..f.wa.current_action_name
  end
  local block_ctx=f.wa.action_context_id
  local allowed=function()
   return f.ext:action_input_is_currently_valid('weapon_action','block_shoot_pressed','action_one_pressed',f.now())
  end
  if not wait_for(allowed,120,held) then return nil,'native block-to-fire chain denied' end
  local _,r=f:full_tick({action_two_hold=true,action_one_pressed=true,action_one_hold=true})
  local name='action_shoot_blocking'
  local start=f.started[#f.started]
  local entered=f.wa.current_action_name==name and start.raw=='action_one_pressed'
  local terminal=wait_for(function()return finished(name)~=nil and not trigger.pending and not f.block.is_blocking end,360)
  return entered and terminal and r.action_one_pressed and r.action_two_hold
   and start.context~=block_ctx and f.shots()==1 and ammo()==29 and not f.block.is_blocking,
   'block_context='..block_ctx..'; native_context='..tostring(start and start.context)..'; action='..name
   ..'; native_start='..tostring(start and start.t)..'; terminal='..tostring(terminal)..'; ammo='..ammo()
   ..'; input=PHYSICAL_BLOCK_AND_PRIMARY; native_shot_identities='..f:observed_identities()
 elseif scenario=='empty_ammo' or scenario=='resource_depletion' then
  local empty=scenario=='empty_ammo'
  f:initialize_ammo(empty and 0 or 1,0,40)
  local weapon_profile=f.shared._weapon_aim_profile(f.player)
  local expected=weapon_profile and weapon_profile.damage_action_name
  if empty then
   local clear=true
   for _=1,18 do local _,r=f:full_tick({});clear=clear and not primary(r) end
   return clear and ammo()==0 and f.shots()==0 and not trigger.pending,
    'empty_ammo=0; reserve=0; final_primary_denied='..tostring(clear)..'; shots='..f.shots()
    ..'; native_starts='..tostring(expected and count(expected) or 0)..'; terminal='..tostring(not trigger.pending)
  end
  if not expected then return nil,'no native single-round firing plan' end
  local emitted=wait_for(function()return f.shots()>0 end,100)
  local terminal=wait_for(function()return finished(expected)~=nil and not trigger.pending end,420)
  local no_retry=true
  for _=1,24 do local _,r=f:full_tick({});no_retry=no_retry and not primary(r) end
  local start=f.started[1]
  return emitted and terminal and no_retry and ammo()==0 and count(expected)==1 and f.shots()==1,
   'action='..expected..'; native_context='..tostring(start and start.context)..'; native_start='..tostring(start and start.t)
   ..'; ammo=1->'..ammo()..'; shots='..f.shots()..'; terminal='..tostring(terminal)
   ..'; no_new_primary='..tostring(no_retry)..'; native_shot_identities='..f:observed_identities()
 end
end

local function run_responsive_case(tpl,name,scenario)
 if scenario=='special_lifecycle' and name=='ogryn_gauntlet_p1_m1' then
  local routes={
   {label='loaded_abort',clip=1,contact='abort',dispatch=true},
   {label='empty_abort',clip=0,contact='abort'},
   {label='loaded_non_abort',clip=1,contact='continue'},
   {label='loaded_miss',clip=1},
  }
  local windup=assert(tpl.actions.action_start_special)
  local special=assert(tpl.actions.action_execute_special)
  local chain=assert(windup.allowed_chain_actions.special_action_execute)
  assert(chain.action_name=='action_execute_special' and special.kind=='melee_explosive')
  local receipts={}
  for _,route in ipairs(routes)do
   local f=controller_fixture(tpl,name,scenario);local trigger=f:ledger()
   f:initialize_ammo(route.clip,0,40)
   f:gauntlet_contact(route.contact)
   f:set_ray(false)
   local quiet=true
   local function tick(raw)
    local _,result=f:full_tick(raw)
    quiet=quiet and not result.action_one_pressed and not result.action_one_hold and not result.action_one_release
    return result
   end
   local legal=f.ext:action_input_is_currently_valid('weapon_action',windup.start_input,'weapon_extra_pressed',f.now())
   local pressed=tick({weapon_extra_pressed=true,weapon_extra_hold=true})
   local first=f.started[1]
   if not legal or not pressed.weapon_extra_pressed or not pressed.weapon_extra_hold or not first
    or first.action~='action_start_special' or first.raw~='weapon_extra_pressed' then
    return false,route.label..': native special windup missing'
   end
   local ready=false
   for _=1,150 do
    if f.ext:action_input_is_currently_valid('weapon_action','special_action_execute','weapon_extra_hold',f.now()) then
     ready=true;break
    end
    tick({weapon_extra_hold=true})
   end
   if not ready then return false,route.label..': native special release unavailable' end
   local released=tick({})
   local second=f.started[2]
   if released.weapon_extra_hold or not second or second.action~=chain.action_name
    or second.raw~='weapon_extra_hold' or second.context==first.context then
    return false,route.label..': native release did not advance to the explosive sweep'
   end
   for _=1,200 do
    tick({})
    if f.wa.current_action_name=='none' and not trigger.pending then break end
   end
   local windup_end,terminal=f.finished[1],f.finished[2]
   local window=f:sweep_observations()[second.context]
   local contact,dispatch,penalty=f:gauntlet_observations()
   local matching_contact=route.contact==nil and contact==nil or route.contact~=nil and contact and contact.context==second.context
    and contact.aborted==(route.contact=='abort') and contact.time>=second.t and window and contact.time<window.t
   local explosion=route.dispatch==true
   local exact_dispatch=explosion and dispatch and contact and dispatch.context==second.context
    and dispatch.time>contact.time+special.explosion_delay and terminal and dispatch.time<=terminal.t
    and penalty==dispatch.time and f.slot.last_ammunition_usage==dispatch.time
    or not explosion and dispatch==nil and penalty==nil
   local ammo=f.Ammo.current_ammo_in_clips(f.slot)
   if not quiet or #f.started~=2 or #f.finished~=2 or f.shots()~=0 or trigger.pending
    or f.wa.current_action_name~='none' or not windup_end or windup_end.context~=first.context
    or windup_end.reason~='new_interrupting_action' or windup_end.t~=second.t
    or not terminal or terminal.context~=second.context or terminal.start~=second.t or terminal.reason~='action_complete'
    or not window or window.start~=second.t or not matching_contact or not exact_dispatch
    or ammo~=route.clip-(explosion and special.ammunition_usage or 0) then
    return false,route.label..': native special contact, dispatch, cost or terminal did not settle'
   end
   receipts[#receipts+1]=route.label..'='..first.context..'->'..second.context
    ..',clip='..route.clip..'->'..ammo..',dispatch='..tostring(dispatch and dispatch.time)
  end
  return true,'native_special=action_execute_special; '..table.concat(receipts,'; ')
   ..'; terminal=action_complete; scope=CONTROLLED_NATIVE_LUA_CONTACT_BOUNDARY; damage=UNOBSERVED'
 end
 local f=controller_fixture(tpl,name,scenario);local trigger=f:ledger()
 if scenario=='special_lifecycle' and tpl.actions.action_psyker_push then
  local ordinary,ordinary_detail=source_ranged_lifecycle(f,tpl,trigger,scenario)
  local psyker=controller_fixture(tpl,name,scenario,'psyker')
  local powered,powered_detail=source_ranged_lifecycle(psyker,tpl,psyker:ledger(),scenario,'action_psyker_push')
  local detail=ordinary_detail..'; '..powered_detail
  if ordinary==false or powered==false then return false,detail end
  if ordinary==nil or powered==nil then return nil,detail end
  return true,detail
 end
 if scenario=='mode_transition' then
  if not tpl.alternate_fire_settings then return nil,'no native ADS mode; inspect other mode mechanisms separately' end
  local normal=f.shared._weapon_aim_profile(f.player)
  local ads_only=name=='ogryn_gauntlet_p1_m1'
  if not ads_only and (not normal or not responsive.supports(normal)) then return nil,'HIP controller not applicable to native profile' end
  local ads_preserved=true
  local function step_mode(phys)
   local _,final=f:full_tick(phys)
   if phys.action_two_hold then ads_preserved=ads_preserved and final.action_two_hold==true end
  end
  local function cycle_one(phys,expected)
   local initial=f.shots();local event,p,seen;local count=#f.started
   for _=1,360 do
    step_mode(phys);local pending=trigger.pending
    if pending and not p then p=pending end
    if not event then for j=count+1,#f.started do local a=f.started[j];if a.action==expected then event=a;break end end end
    if p and event and p.native_seen and p.native_start_t==event.t and p.native_context146==event.context
       and p.action_name==event.action and p.before_action_component146==f.wa then seen=true end
    if event and seen and f.shots()>initial then f:set_ray(false);break end
   end
   if not (event and seen and f.shots()>initial) then return nil,'missing native emission or exact ACK: '..tostring(expected) end
   local terminal
   for _=1,360 do
    step_mode(phys)
    for _,e in ipairs(f.finished) do if e.action==event.action and e.context==event.context and e.start==event.t then terminal=e end end
    if terminal and not trigger.pending then break end
   end
   if not terminal or trigger.pending then return nil,'old owner/terminal not settled: '..expected end
   return event,terminal
  end
  local first,term
  if ads_only then
   local input=modfile('SmartAimingNativeInput')
   for _=1,35 do step_mode({}) end
   if f.shots()~=0 or trigger.pending or f.alt.is_active or f.wa.current_action_name~='none'
      or input.fire_route(tpl,f.wa.current_action_name,'action_shoot_zoomed',
        input.live_validator(tpl,f.wa,f.ext,f.player,f.now())) then
    return false,'Gauntlet native projectile was available without ADS' end
  else
   first,term=cycle_one({},normal.damage_action_name);if not first then return nil,term end
  end
  f:set_disabled(true)
  local ads,ads_action,ads_context
  for _=1,120 do
   step_mode({action_two_hold=true})
   local p=f.shared._weapon_aim_profile(f.player)
   local active=tpl.actions[f.wa.current_action_name]
   if active and (active.kind=='aim' or active.kind=='block_aiming') and f.alt.is_active
     and p and responsive.supports(p)
     and (ads_only and p.damage_action_name=='action_shoot_zoomed'
       or not ads_only and p.damage_action_name~=normal.damage_action_name) then
    ads,ads_action,ads_context=p,f.wa.current_action_name,f.wa.action_context_id
    break
   end
  end
  if not ads then return nil,'native alternate mode not available after source terminal' end
  f:set_disabled(false);f:set_ray(true)
  local second,term2=cycle_one({action_two_hold=true},ads.damage_action_name)
  if not second then return nil,term2 end
  f:set_disabled(true)
  if ads_only then
   local unzoom,unzoom_terminal
   for _=1,240 do
    f:full_tick({})
    local event=f.started[#f.started]
    if event and event.action=='action_unzoom' then unzoom=event end
    local ended=f.finished[#f.finished]
    if unzoom and ended and ended.action==unzoom.action and ended.context==unzoom.context
       and ended.start==unzoom.t then unzoom_terminal=ended;break end
   end
   local returned=unzoom_terminal and unzoom_terminal.reason=='action_complete'
     and f.wa.current_action_name=='none' and not f.alt.is_active and not trigger.pending
   f:set_disabled(false);f:set_ray(true)
   for _=1,35 do step_mode({}) end
   return returned==true and ads_preserved and f.shots()==1 and not trigger.pending and second.context~=ads_context,
    'hip_projectile_denied=true; physical_ads='..tostring(ads_preserved)..'; ads_observed=true; ads_context='..ads_context
    ..'; shot_context='..second.context..'; shot_terminal='..term2.reason..'; unzoom_context='..tostring(unzoom and unzoom.context)
    ..'; returned_to_hip='..tostring(returned)..'; native_shot_identities='..f:observed_identities()
  end
  for _=1,240 do f:full_tick({});if f.wa.current_action_name=='none' then break end end
  local terminal=f.wa.current_action_name=='none' and not trigger.pending and not f.alt.is_active
  local block_settled=tpl.actions[ads_action].kind~='block_aiming' or not f.block.is_blocking
  return terminal and block_settled and ads_preserved and first.context~=second.context
   and ads_context~=first.context and ads_context~=second.context
   and first.action~=second.action and normal.mode_key~=ads.mode_key,
   'source_action='..first.action..'; source_context='..first.context..'; source_config='..tostring(normal.mode_key)..'; source_terminal='..term.reason
    ..'; ads_observed=true; physical_ads='..tostring(ads_preserved)..'; ads_action='..ads_action..'; ads_context='..ads_context
    ..'; destination_action='..second.action..'; destination_context='..second.context..'; destination_config='..tostring(ads.mode_key)
    ..'; destination_terminal='..term2.reason..'; terminal='..tostring(terminal)..'; exact_ack_both=true; native_shot_identities='..f:observed_identities()
 end

 local ads_depletion=name=='ogryn_gauntlet_p1_m1' and scenario=='resource_depletion'
 if (scenario=='resource_depletion' and not ads_depletion) or scenario=='empty_ammo' or scenario=='reload_lifecycle'
  or scenario=='reload_fire' or scenario=='blocking_fire' or scenario=='dual_special' or scenario=='special_lifecycle'
  or scenario=='special_sweep' or scenario=='special_hold_sweep' then return source_ranged_lifecycle(f,tpl,trigger,scenario) end
 if ads_depletion then f:initialize_ammo(1,0,40) end
 local ads=name=='ogryn_gauntlet_p1_m1' or scenario=='ads_root' or scenario=='ads_initial_conflict' or scenario=='alternating_ads'
 local conflict=scenario=='initial_conflict' or scenario=='ads_initial_conflict'
 local ads_enter,ads_t=false,nil
 local function with_ads(phys)
  phys=phys or {};if ads then phys.action_two_hold=true end;return phys
 end
 if ads then
  f:set_disabled(true)
  for i=1,90 do
   f:full_tick(with_ads({}))
   local active=tpl.actions[f.wa.current_action_name]
   if active and active.kind=='aim' and f.alt.is_active then ads_enter=true;ads_t=f.wa.start_t end
   local p=f.shared._weapon_aim_profile(f.player)
   if ads_enter and p and f.alt.is_active and responsive.supports(p) and p.resources and modfile('SmartAimingNativeInput').fire_route(tpl,f.wa.current_action_name,p.damage_action_name,modfile('SmartAimingNativeInput').live_validator(tpl,f.wa,f.ext,f.player,f.now())) then break end
  end
  f:set_disabled(false)
  if not ads_enter or not f.alt.is_active then return nil,'native manual ADS not resolved; action='..tostring(f.wa.current_action_name) end
 end
 local profile=f.shared._weapon_aim_profile(f.player)
 if not profile or not responsive.supports(profile) or not profile.resources then return nil,'native root not resolved to supported responsive mode; reason='..tostring(profile and profile.mode_reason)..'; mode='..tostring(profile and profile.mode and profile.mode.cadence) end
 local mode=profile.mode.cadence;local expected=profile.damage_action_name
 local required_cadence=scenario:match('^matrix_native_(%a+)$')
 if required_cadence and mode~=required_cadence then
  return nil,'current admitted root cadence='..tostring(mode)..'; requested cadence='..required_cadence
 end
 local raw=modfile('SmartAimingNativeInput').fire_route(tpl,f.wa.current_action_name,expected,modfile('SmartAimingNativeInput').live_validator(tpl,f.wa,f.ext,f.player,f.now()))
 if not raw then return nil,'native root not admitted' end
 if scenario=='physical_fallback_after_settle' then
  f:full_tick({})
  local receipt=trigger.pending
  local automatic=f.started[#f.started]
  if not receipt or not automatic or automatic.action~=expected then
   return nil,'automatic native start missing before handoff'
  end
  local acknowledged=false
  for _=1,240 do
   f:full_tick({})
   acknowledged=receipt.native_seen==true and receipt.native_start_t==automatic.t
    and receipt.before_action_component146==f.wa
   if acknowledged and f.shots()>0 then break end
  end
  if not acknowledged or f.shots()==0 then return nil,'automatic native ACK or emission missing' end
  f:set_ray(false)
  local function terminal(event)
   for _,finish in ipairs(f.finished)do
    if finish.action==event.action and finish.start==event.t and finish.context==event.context then return finish end
   end
  end
  local automatic_terminal
  for _=1,240 do
   f:full_tick({})
   automatic_terminal=terminal(automatic)
   if automatic_terminal and not trigger.pending and f.wa.current_action_name=='none' then break end
  end
  if not automatic_terminal or trigger.pending or f.wa.current_action_name~='none' then
   return false,'automatic native owner did not settle on a lost ray; mode='..mode
  end
  local prior_starts,prior_shots=#f.started,f.shots()
  local function unchanged(physical)
   local _,final=f:full_tick(physical)
   return not trigger.pending and (final.action_one_pressed==true)==(physical.action_one_pressed==true)
    and (final.action_one_hold==true)==(physical.action_one_hold==true)
    and (final.action_one_release==true)==(physical.action_one_release==true)
  end
  local quiet=unchanged({}) and #f.started==prior_starts
  local preserved=unchanged({action_one_pressed=true,action_one_hold=true})
  local manual=f.started[#f.started]
  if #f.started~=prior_starts+1 or manual.action~=expected or manual.context==automatic.context then
   return false,'physical LMB did not enter a new native context; mode='..mode
  end
  for _=1,4 do preserved=unchanged({action_one_hold=true}) and preserved end
  preserved=unchanged({action_one_release=true}) and preserved
  local manual_terminal
  for _=1,240 do
   quiet=unchanged({}) and quiet
   manual_terminal=terminal(manual)
   if manual_terminal and f.wa.current_action_name=='none' then break end
  end
  return preserved and quiet and manual_terminal~=nil and f.wa.current_action_name=='none'
   and f.shots()>prior_shots and #f.started==prior_starts+1,
   'mode='..mode..'; automatic_context='..automatic.context..'; automatic_ack='..tostring(acknowledged)
   ..'; automatic_terminal='..automatic_terminal.reason..'; physical_context='..manual.context
   ..'; physical_action='..manual.action..'; physical_raw='..tostring(manual.raw)
   ..'; physical_terminal='..tostring(manual_terminal and manual_terminal.reason)
   ..'; physical_edges_preserved='..tostring(preserved)..'; quiet_without_physical='..tostring(quiet)
   ..'; physical_emissions='..(f.shots()-prior_shots)..'; native_shot_identities='..f:observed_identities()
 end
 if scenario=='ray_lost' or scenario=='trigger_disable' then
  if scenario=='ray_lost' then f:set_ray(false) else f:set_disabled(true) end
  local denied=true;local count=#f.started
  for i=1,12 do
   local _,r=f:full_tick(with_ads({}));denied=denied and not r.action_one_pressed and not r.action_one_hold and not r.action_one_release and not trigger.pending
  end
  local stable=#f.started==count and f.shots()==0 and f.Ammo.current_ammo_in_clips(f.slot)==30
  return denied and stable,'branch='..scenario..'; final_primary_denied='..tostring(denied)..'; no_native_start='..tostring(stable)..'; mode='..mode..'; config='..tostring(profile.mode_key)..'; actual_profile=true'
 end
 if scenario=='alternating_hip' or scenario=='alternating_ads' then
  local a=tpl.actions[expected];if not a or a.multi_fire_mode~='alternating' or #(a.fire_configurations or {})~=2 then return nil,'native alternating graph unavailable' end
  local wanted=mode=='auto' and 3 or 2
  local confirmed=0;local max_frames=360
  for i=1,max_frames do
   if f.shots()>=wanted then f:set_ray(false) end
   local prior=trigger.pending
   f:full_tick(with_ads({}))
   if prior and prior.native_seen and not prior.counted_alternating then prior.counted_alternating=true;confirmed=confirmed+1 end
   if f.shots()>=wanted and not trigger.pending then break end
  end
  f:set_disabled(true);for _=1,240 do f:full_tick({});if f.wa.current_action_name=='none' then break end end
  local seen={};local seq={};local correct=true
  for token in f:observed_identities():gmatch('[^~]+')do
   local action,idx=token:match('^([^,]+),([^,]+),')
   if action==expected then seen[idx]=true;seq[#seq+1]=idx;correct=correct and (#seq==1 or seq[#seq]~=seq[#seq-1]) end
  end
  local terminal=f.wa.current_action_name=='none' and not trigger.pending
  return seen['1']==true and seen['2']==true and correct and confirmed>0 and terminal and f.shots()>=wanted,
   'mode='..mode..'; action='..expected..'; terminal='..tostring(terminal)..'; shots='..f.shots()..'; ammo='..f.Ammo.current_ammo_in_clips(f.slot)..'; alternating='..table.concat(seq,',')..'; confirmed='..confirmed..'; native_shot_identities='..f:observed_identities()
 end
 if scenario=='existing_owner' then
  -- Record the actual native resolver decision, without changing its inputs or result.
  local h=f.ext._action_handler
  local check=h._check_new_actions
  local decisions={}
  h._check_new_actions=function(self,data,actions,cond,t,dt,params)
   local old,ctx,st=f.wa.current_action_name,f.wa.action_context_id,f.wa.start_t
   local key,input=self._action_input_extension:peek_next_input(data.id)
   local out=table.pack(check(self,data,actions,cond,t,dt,params))
   if out[1] then decisions[#decisions+1]={old=old,context=ctx,start=st,t=t,destination=out[1],raw=out[3],transition=out[4],automatic=out[5],key=key,input=input} end
   return table.unpack(out,1,out.n)
  end
  f:set_ray(false)
  local _,physical=f:full_tick(with_ads({action_one_pressed=true,action_one_hold=true}))
  local started=f.started[#f.started]
  if not started or started.action~=expected or not (started.raw=='action_one_pressed' or started.raw=='action_one_hold')
   or not physical.action_one_pressed or trigger.pending then return nil,'native manual owner unavailable' end
  f:set_ray(true)
  local stop_observation
  local update_stop=h._update_stop_input
  h._update_stop_input=function(self,id,data,t,cond,params)
   local context,start,name=f.wa.action_context_id,f.wa.start_t,f.wa.current_action_name
   local key=self._action_input_extension:peek_next_input(data.id)
   local result=update_stop(self,id,data,t,cond,params)
   if name~='none' and f.wa.current_action_name=='none' then
    stop_observation={context=context,start=start,name=name,t=t,key=result or key}
   end
   return result
  end
  local retained=true
  local active_frames=0
  local old_end,next_start,decision,receipt,transition_input,shot_state,shot_count
  for _=1,240 do
   if f.wa.current_action_name~=expected or f.wa.action_context_id~=started.context then break end
   active_frames=active_frames+1
   local n,d=#f.started,#decisions
   shot_state,shot_count=f.shot.fire_state,f.shot.num_shots_fired
   local _,final=f:full_tick(with_ads({}))
   for _,event in ipairs(f.finished)do
    if event.action==expected and event.context==started.context and event.start==started.t then old_end=event;break end
   end
   if old_end then
    transition_input=final;receipt=trigger.pending
    if #f.started==n+1 then next_start=f.started[#f.started] end
    if #decisions==d+1 then decision=decisions[#decisions] end
    break
   end
   retained=retained and not trigger.pending and not final.action_one_pressed and not final.action_one_hold and not final.action_one_release
  end
  local category='UNKNOWN_TERMINAL'
  local ack,receipt_exact,legal=false,false,false
  local function primary(r)return r and (r.action_one_pressed or r.action_one_hold or r.action_one_release) end
  if old_end and old_end.reason=='action_complete' and not next_start and not receipt and not primary(transition_input) then
   category='ACTION_COMPLETE';legal=true
  elseif old_end and old_end.reason=='hold_input_released' and not next_start and not receipt and not primary(transition_input)
   and stop_observation and stop_observation.context==started.context and stop_observation.start==started.t
   and stop_observation.name==expected and stop_observation.t==old_end.t
   and stop_observation.key==tpl.actions[expected].stop_input then
   category='PHYSICAL_HOLD_RELEASED';legal=true
  elseif old_end and old_end.reason=='new_interrupting_action' and next_start and decision then
   local edge_key=decision.automatic or decision.key
   local chain=tpl.actions[expected].allowed_chain_actions and tpl.actions[expected].allowed_chain_actions[edge_key]
   local function contains(c)
    if not c then return false end
    if c.action_name then return c.action_name==next_start.action end
    for _,v in ipairs(c)do if v.action_name==next_start.action then return true end end
    return false
   end
   legal=old_end.transition=='chain' and next_start.transition=='chain' and decision.transition=='chain'
    and decision.old==expected and decision.context==started.context and decision.start==started.t
    and decision.t==old_end.t and next_start.t==old_end.t and decision.destination==next_start.action
    and next_start.context~=started.context and next_start.previous==expected and contains(chain)
    and old_end.new_kind==tpl.actions[next_start.action].kind and next_start.raw==decision.raw
   if legal then
    if receipt then
     receipt_exact=receipt.before_action146==expected and receipt.before_start146==started.t
      and receipt.before_context146==started.context and receipt.before_action_component146==f.wa
      and receipt.action_name==next_start.action and receipt.request_raw146==next_start.raw
      and receipt.request_native_t146==next_start.t and transition_input[next_start.raw]==true
     -- Native legal chain can be a new independent request only after the old shot cycle is terminal.
     local cycle_done=shot_state=='shot'
     if not receipt_exact or not cycle_done then
      category='UNAUTHORIZED_TAKEOVER';legal=false
     else
      f:full_tick(with_ads({}))
      ack=receipt.native_seen==true and receipt.native_start_t==next_start.t
      legal=ack;category=ack and 'LEGAL_NEW_INDEPENDENT_ACTION' or 'UNAUTHORIZED_TAKEOVER'
     end
    elseif primary(transition_input) then
     category='UNAUTHORIZED_TAKEOVER';legal=false
    else
     category=next_start.action==expected and 'LEGAL_SELF_CHAIN' or 'LEGAL_NATIVE_CHAIN'
    end
   else category='PREMATURE_INTERRUPTION' end
  end
  return active_frames>0 and retained and legal and f.shots()>0,
   'action='..expected..'; physical_owner=true; native_context='..started.context..'; native_start='..started.t
    ..'; active_frames='..active_frames..'; no_takeover='..tostring(retained and legal)
    ..'; terminal='..tostring(legal)..'; terminal_class='..category..'; actual_reason='..tostring(old_end and old_end.reason)
    ..'; elapsed='..tostring(old_end and old_end.elapsed)..'; old_fire_state='..tostring(shot_state)..'; old_shot_count='..tostring(shot_count)
    ..'; chain_key='..tostring(decision and (decision.automatic or decision.key))..'; new_action='..tostring(next_start and next_start.action)
    ..'; new_context='..tostring(next_start and next_start.context)..'; new_start='..tostring(next_start and next_start.t)
    ..'; transition_raw='..tostring(next_start and next_start.raw)..'; automatic_request='..tostring(receipt~=nil)
    ..'; exact_receipt='..tostring(receipt_exact)..'; native_ack='..tostring(ack)
    ..'; final_pressed='..tostring(transition_input and transition_input.action_one_pressed)
    ..'; final_hold='..tostring(transition_input and transition_input.action_one_hold)
    ..'; final_release='..tostring(transition_input and transition_input.action_one_release)
    ..'; native_shot_identities='..f:observed_identities()
    ..'; stats='..(function()local a={} for k,v in pairs(trigger.stats) do a[#a+1]=k..'='..tostring(v) end table.sort(a);return table.concat(a,',') end)()
    ..'; request_mode='..tostring(receipt and receipt.mode_key)..'; actual_mode='..tostring((f.shared._weapon_aim_profile(f.player) or {}).mode_key)
 end
 local want=mode=='auto' and 3 or mode=='burst' and profile.mode.max_shots or 1
 if type(want)~='number' or want<1 then return nil,'native burst count unavailable' end
 local initial=conflict and {action_one_pressed=true,action_one_hold=true} or {}
 f:full_tick(with_ads(initial))
 if not trigger.pending or f.wa.current_action_name~=expected then return false,'native start missing; mode='..mode..'; expected='..expected..'; action='..f.wa.current_action_name..'; reason='..tostring(f.mod._fire_gate_last_reason) end
 local started=f.wa.start_t;local ctx=f.wa.action_context_id;local p=trigger.pending
 if scenario=='native_generation' then
  for _=1,90 do if trigger.pending~=p or p.native_seen then break end;f:full_tick(with_ads({})) end
  local owner_state=trigger.pending==p and 'PENDING' or trigger.pending==nil and 'SETTLED' or 'CHANGED'
  if owner_state=='CHANGED' or not p.native_seen or f.wa.current_action_name~=expected or f.wa.action_context_id~=ctx or f.wa.start_t~=started then return nil,'native action no longer active at acknowledged generation boundary' end
  f:set_ray(false);f:external_native_stop('stunned')
  local ended
  for _,ev in ipairs(f.finished)do if ev.action==expected and ev.context==ctx and ev.start==started then ended=ev end end
  if not ended or ended.reason~='stunned' then return nil,'actual native engine-cancellation boundary unavailable' end
  local _,r=f:full_tick(with_ads({}))
  local clear=trigger.pending==nil and not r.action_one_pressed and not r.action_one_hold
  for _=1,120 do if f.wa.current_action_name=='none' or ads and f.alt.is_active and tpl.actions[f.wa.current_action_name] and tpl.actions[f.wa.current_action_name].kind=='aim' then break end;f:full_tick(with_ads({})) end
  local count=#f.started;f:set_ray(true)
  local second,receipt,ack
  for _=1,180 do
   f:full_tick(with_ads({}))
   if trigger.pending and trigger.pending~=p then receipt=trigger.pending end
   for j=count+1,#f.started do if f.started[j].action==expected then second=f.started[j];break end end
   if second and receipt and receipt.native_seen and receipt.native_start_t==second.t then ack=true;f:set_ray(false);break end
  end
  if not second or not ack then return nil,'next independent native generation not acknowledged; old_settled='..tostring(clear) end
  f:set_disabled(true);local end2
  for _=1,240 do
   f:full_tick({})
   for _,ev in ipairs(f.finished)do if ev.action==second.action and ev.context==second.context and ev.start==second.t then end2=ev end end
   if end2 and not trigger.pending and f.wa.current_action_name=='none' then break end
  end
  return clear and second.context~=ctx and second.t>started and receipt~=p and end2~=nil and not trigger.pending and f.wa.current_action_name=='none',
   'old_context='..ctx..'; old_start='..started..'; owner_at_change='..owner_state..'; native_cancel='..ended.reason..'; old_settled='..tostring(clear)..'; new_context='..second.context..'; new_start='..second.t..'; fresh_ack='..tostring(ack)..'; terminal='..tostring(end2 and end2.reason)..'; stale_primary=false'
 end
 local frames=0;local observed=false
 local pending_event=scenario=='active_pending_ray_lost' or scenario=='active_pending_trigger_disable'
  or scenario=='hard_override'
 if pending_event then
  local owned_before=trigger.pending==p and f.wa.current_action_name==expected
   and f.wa.start_t==started and f.wa.action_context_id==ctx and p.before_action_component146==f.wa
  if not owned_before then return nil,'no exact pending receipt for started native action' end
  local physical={}
  if scenario=='active_pending_ray_lost' then f:set_ray(false)
  elseif scenario=='active_pending_trigger_disable' then f:set_disabled(true)
  else physical.quick_wield=true end
  local _,adverse=f:full_tick(with_ads(physical))
  local no_input=not adverse.action_one_pressed and not adverse.action_one_hold
  local releases=adverse.action_one_release and 1 or 0
  local raw_keep=scenario~='hard_override' or adverse.quick_wield==true
  if scenario=='hard_override' then f:set_ray(false) end
  local settled=false
  for _=1,360 do
   local _,final=f:full_tick(with_ads({}))
   no_input=no_input and not final.action_one_pressed and not final.action_one_hold
   if final.action_one_release then releases=releases+1 end
   if not trigger.pending and f.wa.current_action_name=='none' then settled=true;break end
  end
  if not settled and ads and not trigger.pending and f.wa.current_action_name~=expected then
   for _=1,120 do f:full_tick({});if f.wa.current_action_name=='none' then settled=true;break end end
  end
  local exact_start,exact_terminal=0,false
  for _,event in ipairs(f.started)do
   if event.action==expected then exact_start=exact_start+1 end
  end
  for _,event in ipairs(f.finished)do
   if event.action==expected and event.context==ctx then exact_terminal=true end
  end
  return settled and no_input and releases<=1 and raw_keep and exact_start==1 and exact_terminal and f.shots()>0,
   'branch='..scenario..'; active_ack='..tostring(p.native_seen)..'; actual_native_start=true'
    ..'; pending_at_event=true; native_context='..ctx..'; native_start='..started
    ..'; native_starts='..exact_start..'; terminal='..tostring(settled and exact_terminal)
    ..'; no_new_primary='..tostring(no_input)..'; release_edges='..releases..'; hard_input_preserved='..tostring(raw_keep)
    ..'; action='..expected..'; mode='..mode..'; native_shot_identities='..f:observed_identities()
 end
 local active_event=scenario=='active_ray_lost' or scenario=='active_trigger_disable'
 if active_event then
  local confirmed=false
  for i=1,90 do
   f:full_tick(with_ads({}));frames=i
   if p.native_seen and f.wa.current_action_name==expected and f.wa.action_context_id==ctx and f.wa.start_t==started then confirmed=true;break end
   if not trigger.pending then break end
  end
  if not confirmed then return nil,'no confirmed active native generation at event; actual action='..f.wa.current_action_name end
  local native_before=#f.started;local shots_before=f.shots();local pending_before=trigger.pending==p
  if scenario=='active_ray_lost' then f:set_ray(false) else f:set_disabled(true) end
  local input_clear=true;local settled=false
  for i=1,240 do
   local _,rr=f:full_tick(with_ads({}))
   if not trigger.pending then input_clear=input_clear and not rr.action_one_pressed and not rr.action_one_hold end
   if not trigger.pending and f.wa.current_action_name=='none' then settled=true;break end
  end
  -- A native ADS action may legally persist; release physical ADS at the
  -- terminal boundary, without inventing a primary release.
  if not settled and ads and not trigger.pending and f.wa.current_action_name~=expected then for _=1,120 do f:full_tick({});if not trigger.pending and f.wa.current_action_name=='none' then settled=true;break end end end
  local starts=0;for _,r in ipairs(f.started)do if r.action==expected then starts=starts+1 end end
  local ammo=f.Ammo.current_ammo_in_clips(f.slot)
  return confirmed and settled and input_clear and starts==1 and f.shots()>=shots_before and ammo<=30,
   'branch='..scenario..'; active_ack='..tostring(confirmed)..'; pending_at_event='..tostring(pending_before)..'; native_context='..ctx..'; native_start='..started..'; native_starts='..starts..'; shots_before='..shots_before..'; shots='..f.shots()..'; ammo='..ammo..'; terminal='..tostring(settled)..'; no_new_primary='..tostring(input_clear)..'; action='..expected..'; mode='..mode..'; native_shot_identities='..f:observed_identities()
 end
 for i=1,240 do
  if f.shots()>=want and mode=='auto' then f:set_ray(false) end
  local phys=(conflict and (i==1 or i%3==0) and f.shots()<want) and {action_one_pressed=true,action_one_hold=true} or {}
  f:full_tick(with_ads(phys));frames=i;observed=observed or p.native_seen==true
  if not trigger.pending then break end
 end
 if trigger.pending then return false,'controller did not terminate; mode='..mode..'; shots='..f.shots() end
 if ads_depletion then
  local quiet,ads_preserved=true,true
  local same_receipt=observed and p.native_start_t==started and p.action_name==expected
   and p.before_action_component146==f.wa
  local action=assert(tpl.actions[expected])
  local native_denied=f.ext:action_input_is_currently_valid('weapon_action',action.start_input,
   'action_one_pressed',f.now())==false
  for _=1,90 do
   local _,final=f:full_tick(with_ads({}))
   quiet=quiet and not final.action_one_pressed and not final.action_one_hold
    and not final.action_one_release and not trigger.pending
   ads_preserved=ads_preserved and final.action_two_hold==true
  end
  local shot_terminal
  local starts=0
  for _,event in ipairs(f.started)do if event.action==expected then starts=starts+1 end end
  for _,event in ipairs(f.finished)do
   if event.context==ctx and event.start==started and event.action==expected then shot_terminal=event end
  end
  f:set_disabled(true)
  for _=1,120 do f:full_tick({});if f.wa.current_action_name=='none' and not f.alt.is_active then break end end
  local ammo=f.Ammo.current_ammo_in_clips(f.slot)
  return same_receipt and native_denied and quiet and ads_preserved and shot_terminal
   and shot_terminal.reason=='action_complete' and starts==1
   and f.shots()==1 and ammo==0 and f.slot.current_ammunition_reserve==0
   and f.wa.current_action_name=='none' and not f.alt.is_active,
   'action='..expected..'; context='..ctx..'; clip=1->'..ammo..'; reserve='..f.slot.current_ammunition_reserve
    ..'; native_terminal='..tostring(shot_terminal and shot_terminal.reason)..'; exact_ack='..tostring(same_receipt)
    ..'; native_empty_denied='..tostring(native_denied)..'; no_new_primary='..tostring(quiet)
    ..'; physical_ads='..tostring(ads_preserved)..'; emissions='..f.shots()
 end
 f:set_disabled(true)
 for i=1,240 do f:full_tick({});if f.wa.current_action_name=='none' then break end end
 local native_starts=0;for _,r in ipairs(f.started)do if r.action==expected then native_starts=native_starts+1 end end
 local terminal=f.wa.current_action_name=='none'
 local shots=f.shots();local ammo=f.Ammo.current_ammo_in_clips(f.slot)
 local a,d,pf=f:special_observations();local special_ok=not tpl.actions[expected].activate_special_on_required_ammo or (a==1 and d==1 and pf>0 and f.slot.special_active==false)
 return observed and terminal and shots==want and native_starts==1 and ammo<30 and special_ok,'mode='..mode..'; action='..expected..'; config='..tostring(profile.mode_key)..'; native_start='..started..'; context='..ctx..'; native_starts='..native_starts..'; shots='..shots..'; observed='..tostring(observed)..'; frames='..frames..'; ammo='..ammo..'; terminal='..tostring(terminal)..'; trigger_starts='..tostring(trigger.stats.starts)..'; before_start='..tostring(p.before_start146)..'; request_native='..tostring(p.request_native_t146)..'; native_seen='..tostring(p.native_seen)..'; reason='..tostring(trigger.stats.cancel_unconfirmed)..'; manual='..tostring(trigger.stats.cancel_manual)..'; special_activations='..a..'; special_deactivations='..d..'; pellet_frames='..pf..'; ads_observed='..tostring(ads_enter)..'; ads_start='..tostring(ads_t)..'; native_shot_identities='..f:observed_identities()
end

local function load_template(name,entry,scope)
 local full=source(entry.source);local stop=assert(full:find('weapon_template.anim_state_machine_3p',1,true),'no native animation marker')
 local suffix='';local stats=full:find('\nweapon_template.base_stats = {',1,true)
 if stats and stats<stop then
  local omitted=full:sub(stats,stop-1)
  assert(not omitted:find('weapon_template.action_inputs',1,true) and not omitted:find('weapon_template.action_input_hierarchy',1,true)
   and not omitted:match('weapon_template%.actions[%[%.]'),'native action graph inside stat metadata')
  local merge=omitted:match('table%.add_missing%(weapon_template%.actions, BaseTemplateSettings%.actions%)')
  if merge then suffix='\n'..merge end;stop=stats
 end
 if graph_mode then
  -- A source-only certificate is withheld if the omitted suffix can modify
  -- the graph. The one known base-action merge is executed, not inferred.
  local omitted=full:sub(stop)
  omitted=omitted:gsub('table%.add_missing%(weapon_template%.actions, BaseTemplateSettings%.actions%)','')
  local conditional=omitted:match('(weapon_template%.conditional_state_to_action_input = %b{})')
  if conditional then
   suffix=suffix..'\n'..conditional
   omitted=omitted:gsub('weapon_template%.conditional_state_to_action_input = %b{}','',1)
  end
  for _,field in ipairs({'actions','action_inputs','action_input_hierarchy','conditional_state_to_action_input'}) do
   assert(not omitted:match('weapon_template%.'..field..'%f[^%w_]'), 'unresolved graph field in suffix: '..field)
  end
  -- Do not let a later alias/reference escape this check.
  assert(not omitted:match('weapon_template%s*%['),'unresolved indexed template mutation')
  for _,key in ipairs({'ammo_template','weapon_special_class','special_action_name','sprint_ready_up_time'})do
   local assignment=full:match('\n(weapon_template%.'..key..' = [^\n]+)')
   if assignment then suffix=suffix..'\n'..assignment end
  end
  local reload=full:match('(weapon_template%.reload_template = [^\r\n]+)')
  if reload then suffix=suffix..'\n'..reload end
  local tweak=full:match('\n(weapon_template%.weapon_special_tweak_data = {%s*.-\n})')
  if tweak then suffix=suffix..'\n'..tweak end
  source_dependencies[entry.source]=true
 end
 if arg[5]=='responsive_special_lifecycle' or library=='specials143' then
  for _,key in ipairs({'ammo_template','weapon_special_class','special_action_name'})do local a=full:match('\n(weapon_template%.'..key..' = [^\n]+)');if a then suffix=suffix..'\n'..a end end
  local tweak=full:match('\n(weapon_template%.weapon_special_tweak_data = %b{})');if tweak then suffix=suffix..'\n'..tweak end
 end
 if library=='specials143' then
  for line in full:gmatch('\n(weapon_template%.weapon_special_tweak_data%.num_charges_%w[%w_]* = [^\r\n]+)') do
   suffix=suffix..'\n'..line
  end
 end
 if arg[5]=='responsive_special_hold_sweep' and name=='shotpistol_shield_p1_m1' then
  local stamina=assert(full:match('\n(weapon_template%.stamina_template = [^\r\n]+)'))
  suffix=suffix..'\n'..stamina
 end
 if scope=='reload_lifecycle' or arg[5]=='responsive_reload_lifecycle' or arg[5]=='responsive_special_sweep'
  or arg[5]=='charge_active_ray_lost' or arg[5]=='charge_active_trigger_disable'
  or arg[5]=='charge_resource_depletion' or arg[5]=='charge_hard_override' then
  local reload=full:match('(weapon_template%.reload_template = [^\r\n]+)')
  if reload then suffix=suffix..'\n'..reload end
 end
 local template=assert(load(full:sub(1,stop-1)..suffix..'\nreturn weapon_template','@'..entry.source,'t',setmetatable({require=nreq},{__index=_G})))()
 template.name=name
 if name=='ogryn_gauntlet_p1_m1' and (scope=='special_lifecycle' or arg[5]=='responsive_special_lifecycle') then
  local explosions=nreq('scripts/settings/equipment/weapon_templates/grenadier_gauntlets/settings_templates/grenadier_gauntlet_explosion_templates')
  if library=='specials143' then
   -- Register the actual keys just like scripts/settings/damage/explosion_templates.lua.
   for id,t in pairs(explosions.base_templates.__data) do t.name=id end
  end
  template.actions.action_execute_special.explosion_template=assert(explosions.base_templates.special_gauntlet_grenade)
 end
 local ads_settings=full:match('weapon_template%.alternate_fire_settings = (%b{})')
 if ads_settings then template.alternate_fire_settings=assert(load('return '..ads_settings,'@native-alternate-fire-settings','t',setmetatable({math=math,ProjectileTemplates=deps['scripts/settings/projectile/projectile_templates']},{__index=_G})))() end
 -- The prefix ends before animation metadata; recover these exact native
 -- template field assignments from the full supplied source.
 for _,k in ipairs({'burninating_template','size_of_flame_template'})do
  local v=full:match('weapon_template%.'..k..' = "([^"\r\n]+)"')
  if v then template[k]=v end
 end
 return template
end
-- Native graph certificate. Stable key ordering, explicit function source
-- locations, no use of candidate controller or runtime test outcomes.
if graph_mode then
 local function quote(v)
  return '"'..v:gsub('[%z\1-\31\\"]',function(c)
   if c=='\\' or c=='"' then return '\\'..c end
   return string.format('\\u%04x',c:byte())
  end)..'"'
 end
 local function json(v,active)
  local kind=type(v)
  if kind=='nil' then return 'null' end
  if kind=='boolean' then return tostring(v) end
  if kind=='number' then return v==math.huge and quote('INF') or v==-math.huge and quote('-INF') or tostring(v) end
  if kind=='string' then return quote(v) end
  if kind=='function' then local info=debug.getinfo(v,'S');return quote(info.source..':'..info.linedefined..':'..info.lastlinedefined) end
  assert(kind=='table','unsupported graph value: '..kind)
  active=active or {};assert(not active[v],'recursive graph table');active[v]=true
  local keys={};for k in pairs(v)do assert(type(k)=='string' or type(k)=='number','unsupported graph key');keys[#keys+1]=k end
  table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
  local rows={};for _,k in ipairs(keys)do rows[#rows+1]=quote(tostring(k))..':'..json(v[k],active) end
  active[v]=nil;return '{'..table.concat(rows,',')..'}'
 end
 local name=assert(arg[4]);local entry=assert(catalog[name]);local template=load_template(name,entry)
 local base=nreq('scripts/settings/equipment/weapon_templates/base_template_settings')
 local action_fields={'kind','start_input','stop_input','action_priority','allowed_chain_actions','action_condition_func','running_action_state_to_action_input','conditional_state_to_action_input','charge_template','weapon_handling_template','fire_configuration','fire_configurations','fire_special_configuration','fire_special_configurations','multi_fire_mode','uses_warp_charge','warp_charge_template','overload_module_class_name','target_finder_module_class_name','required_charge_level','activate_special_during_windup','activate_special_during_sweep','activate_special_on_required_ammo','activate_special','deactivate_special','toggle_special','damage_type_special_active','damage_profile_special_active','use_ammo','ammo_usage','ammo_cost','reload_settings','stop_alternate_fire','start_alternate_fire','special_active_at_start'}
 local graph_rates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates')
 local actions={}
 for an,a in pairs(template.actions)do
  local row={base_ability_or_wield=base.actions[an]==a,keys={}}
  for k in pairs(a)do row.keys[k]=true end
  for _,k in ipairs(action_fields)do
   if k=='fire_configuration' or k=='fire_configurations' or k=='fire_special_configuration' or k=='fire_special_configurations' then
    if a[k]~=nil then row[k]=true end
   elseif k=='damage_profile_special_active' then row[k]=a[k]~=nil or nil
   else row[k]=a[k] end
  end
  local handling=a.weapon_handling_template and graph_rates[a.weapon_handling_template]
  row.handling_resolved=not a.weapon_handling_template or handling~=nil
  row.fire_rate=handling and handling.fire_rate or nil
  actions[an]=row
 end
 local dependencies={};for path in pairs(source_dependencies)do dependencies[path]=true end
 -- Data-only placeholders are recorded, not silently counted as resolved
 -- engine behavior. All structural graph dependencies must be real.
 for path in pairs(boundary_dependencies)do dependencies[path]=dependencies[path] or false end
 local g={template=name,source=entry.source,slot=entry.slot,classification=entry.classification,
  actions=actions,inputs=template.action_inputs,hierarchy=template.action_input_hierarchy,
  conditional=template.conditional_state_to_action_input or {},
  ammo_template=template.ammo_template,reload_template=template.reload_template~=nil,
  special_class=template.weapon_special_class,special_action_name=template.special_action_name,
  special_tweak_data=template.weapon_special_tweak_data,alternate_fire=template.alternate_fire_settings~=nil,
  dependencies=dependencies,boundaries=boundary_dependencies}
 assert(type(g.inputs)=='table' and type(g.hierarchy)=='table' and next(g.actions) and next(g.inputs) and next(g.hierarchy),'incomplete native graph')
 print('BRANCH_GRAPH|'..name..'|'..json(g))
 return
end
if library=='specials143' then
 -- Separate declaration-only reader. Do not execute action conditions or
 -- infer damage from the symbolic identifiers on this boundary.
 deps['scripts/utilities/attack/hit_zone']={hit_zone_names=enum()}
 deps['scripts/settings/damage/damage_profile_templates']=setmetatable({},{__index=function(t,k)
  local v={name=k};t[k]=v;return v
 end})
 return load_template
end
if library=='library' or knife_scope or stance_scope then
 return {fixture=function(name,scope)return controller_fixture(load_template(name,assert(catalog[name]),scope),name,scope)end}
end
local function run(name,entry)
 local template=load_template(name,entry)
 if arg[5] then
  local scenario=arg[5]
  -- This is a player Blitz ability, not slot_secondary equipment. Retain all
  -- historical names, but do not execute an artificial secondary graph.
  if template.is_grenade_ability_weapon==true then
   local ability=source('scripts/settings/ability/player_abilities/abilities/broker_abilities.lua')
   local talent=source('scripts/settings/ability/archetype_talents/talents/broker_talents.lua')
   local slots=source('scripts/settings/player_character/player_character_constants.lua')
   assert(name=='missile_launcher' and ability:find('content/items/weapons/player/ranged/missile_launcher',1,true) and talent:find('ability = PlayerAbilities.broker_missile_launcher',1,true) and slots:find('grenade_ability = "slot_grenade_ability"',1,true),'unverified ability scope')
   print('CONTROLLER|'..name..'|'..scenario..'|NOT_APPLICABLE|native is_grenade_ability_weapon=true; broker_blitz_missile_launcher; ability charges; slot_grenade_ability; secondary fixture inappropriate; actual ability lifecycle NOT_VERIFIED')
   return nil
  end
  local fn=scenario:match('^charge_') and run_charge_case or scenario:match('^responsive_') and run_responsive_case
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
local names={};for name,e in pairs(catalog)do if e.classification=='PLAYER_RANGED' or (e.classification=='UNKNOWN' and (name=='missile_launcher' or name=='needlepistol_p1_m3'))then names[#names+1]=name end end;table.sort(names)
for _,name in ipairs(names) do if not arg[4] or arg[4]==name then
 local ok,result=pcall(run,name,catalog[name]);if not arg[5] then print('TEMPLATE|'..name..'|'..(ok and 'PASS_SOURCE_PROJECTION' or 'NOT_VERIFIED')..'|'..str(result)) elseif not ok then print('CONTROLLER|'..name..'|'..arg[5]..'|ERROR|'..str(result)) end
end end
