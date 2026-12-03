-- Native Lua equipment projection for the existing Staff override cases.
-- Visual assets, animation, and non-weapon ability eligibility are boundaries.
return function(e)
 local base=e.nreq('scripts/settings/equipment/weapon_templates/base_template_settings')
 local axe_name='combataxe_p1_m3'
 local axe_path=e.catalog[axe_name].source
 local axe_wield=assert(e.source(axe_path):match('\n\taction_wield = (%b{})'))
 local axe_actions=table.clone(base.actions)
 axe_actions.action_wield=assert(load('return '..axe_wield,'@'..axe_path,'t',{BaseTemplateSettings=base}))()
 local axe={name=axe_name,actions=axe_actions,action_inputs=base.action_inputs,
  action_input_hierarchy=base.action_input_hierarchy}
 local primary,secondary='slot_primary','slot_secondary'
 local slots={}
 local transitions,starts,ends={},{},{}
 local visual_api=e.visual_contract
 local visual=e.visual
 local constants=e.source('scripts/settings/player_character/player_character_constants.lua')
 local quick=assert(load('return '..assert(constants:match('quick_wield_configuration = (%b{})'))))()
 local visual_path='scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout.lua'
 local visual_source=e.source(visual_path)
 local visual_env=setmetatable({PlayerUnitVisualLoadout=visual_api,quick_wield_configuration=quick,
  slot_configuration={},scroll_wield_order={},gamepad_pocketable_wield_configuration={}}, {__index=_G})
 assert(load(assert(visual_source:match('(function _unwield_slot%(.-\nend)')),
  '@'..visual_path..':_unwield_slot','t',visual_env))()
 e.extract(visual_path,'PlayerUnitVisualLoadout',{'slot_name_from_wield_input','wield_slot'},visual_env)
 visual_api.is_slot_of_type=function(slot,kind)return kind=='weapon' and slots[slot]~=nil end
 e.data_env.PlayerUnitVisualLoadout=visual_api

 local inventory=e.inventory
 local ext=e.weapon_extension
 local handler=e.handler
 local parser=e.parser
 visual.NO_WIELDED_SLOT='none'
 visual.weapon_template_from_slot=function(_,slot)return slots[slot].weapon_template end
 visual.can_wield=function(_,slot)return slots[slot]~=nil end
 visual.unwield_slot=function(_,slot)
  assert(inventory.wielded_slot==slot)
  transitions[#transitions+1]='unwield:'..slot
  inventory.wielded_slot='none'
 end
 visual.wield_slot=function(_,slot)
  assert(inventory.wielded_slot=='none')
  transitions[#transitions+1]='wield:'..slot
  inventory.wielded_slot=slot
 end
 ext._weapons=slots
 ext._unit=e.player
 ext._buff_extension=e.buff
 ext._alternate_fire_write_component=e.alternate_fire
 ext._weapon_tweak_templates_component={}
 ext._weapon_recoil_system={reset_recoil=e.noop}
 ext._remove_buffs,ext._apply_buffs=e.noop,e.noop
 local weapon_path='scripts/extension_systems/weapon/player_unit_weapon_extension.lua'
 local native_action=e.nreq('scripts/utilities/action/action')
 local ext_env=setmetatable({PlayerUnitWeaponExtension=ext,PlayerUnitVisualLoadout=visual_api,
  Action=native_action,buff_targets={on_unwield='on_unwield',on_wield='on_wield'},
  Wwise={set_state=e.noop},TRANSITION_TYPES={on_slot_wielded='on_slot_wielded'},
  action_params_temp={}}, {__index=_G})
 e.extract(weapon_path,'PlayerUnitWeaponExtension',{'_wielded_weapon','can_wield','on_slot_wielded',
  'on_slot_unwielded','_start_action','_fill_action_params','stop_action','set_wielded_weapon_weapon_special_active'},ext_env)
 local input_extension=handler._action_input_extension
 input_extension._action_input_parsers={weapon_action=parser}
 input_extension.clear_input_queue_and_sequences=function(_,id)
  assert(id=='weapon_action')
  parser:clear_input_queue_and_sequences()
 end
 local extension=ScriptUnit.extension
 ScriptUnit.extension=function(unit,kind)
  if unit==e.player then
   if kind=='action_input_system' then return input_extension end
   if kind=='animation_system' then return {inventory_slot_wielded=e.noop} end
  end
  return extension(unit,kind)
 end

 local action_prefix='scripts/extension_systems/weapon/actions/'
 local Unwield={super={start=e.noop}}
 local Wield={super={start=e.noop,finish=e.noop},fixed_update=e.noop}
 e.extract(action_prefix..'action_unwield.lua','ActionUnwield',{'start','fixed_update','finish','_next_slot'},
  setmetatable({ActionUnwield=Unwield,PlayerUnitVisualLoadout=visual_api,
   AimAssist={reset_ramp_multiplier=e.noop}},{__index=_G}))
 e.extract(action_prefix..'action_wield.lua','ActionWield',{'start','finish'},
  setmetatable({ActionWield=Wield},{__index=_G}))
 local ability={can_wield=function(_,slot)return slots[slot]~=nil end}
 for slot,template in pairs({[primary]=axe,[secondary]=e.template}) do
  local component=slot==secondary and e.slot_component or {special_active=false}
  e.components[slot]=component
  local objects=slot==secondary and e.objects or {}
  -- The native condition record shares live extension and component identities.
  local condition={}
  for key,value in pairs(e.condition) do condition[key]=value end
  condition.slot_name=slot
  condition.inventory_slot_component=component
  condition.ability_extension=ability
  condition.input_extension=e.input
  slots[slot]={weapon_template=template,inventory_slot_component=component,actions=objects,
   condition=condition}
  for name,methods in pairs({action_wield=Wield,action_unwield=Unwield}) do
   local settings=assert(template.actions[name])
   local object=setmetatable({_action_settings=settings,_player_unit=e.player,_inventory_component=inventory,
    _inventory_slot_component=component,_weapon_action_component=e.action_component,
    _weapon_template=template,_weapon_extension=ext,_weapon_tweak_templates_component=ext._weapon_tweak_templates_component,
    _action_unwield_component={},_peeking_component={},_alternate_fire_component=e.alternate_fire,
    _visual_loadout_extension=visual,_ability_extension=ability,_input_extension=e.input,
    allow_chain_actions=function()return true end,trigger_anim_event=e.noop,running_action_state=e.noop,
    action_settings=function()return settings end}, {__index=methods})
   function object:start(action_settings,t,scale,params)
    starts[#starts+1]={slot=slot,template=template.name,name=name,t=t,context=e.action_component.action_context_id,
     input=params.used_input}
    methods.start(self,action_settings,t,scale,params)
   end
   function object:finish(reason,data,t,elapsed)
    ends[#ends+1]={slot=slot,name=name,t=t,context=e.action_component.action_context_id,reason=reason}
    methods.finish(self,reason,data,t,elapsed)
   end
   objects[name]=object
  end
 end
 ext.weapon_template=function()return slots[inventory.wielded_slot].weapon_template end
 ext.condition_func_params=function(_,slot)return slots[slot or inventory.wielded_slot].condition end
 ext.action_input_is_currently_valid=function(_,id,key,raw,t)
  local active=slots[inventory.wielded_slot]
  return handler:action_input_is_currently_valid(id,active.weapon_template.actions,active.condition,t,key,raw)
 end
 handler._alternate_fire_component=e.alternate_fire
 e.parser_templates[axe_name]=axe
 return {slots=slots,transitions=transitions,starts=starts,ends=ends,inventory=inventory}
end
