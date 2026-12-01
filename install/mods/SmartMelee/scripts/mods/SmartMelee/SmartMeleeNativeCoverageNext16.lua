-- Smart Family NEXT16: source-backed, read-only classification of native melee protocols.
-- This module cannot write input, rotate the camera, start actions, or declare a HIT.
-- "supported" means only that the parser SHAPE is known; ActionHandler still
-- decides runtime admission and the server decides contact, damage and effect.
local M={VERSION='NEXT16',MAX_STEPS=5}
local allowed={
 -- Exact raw-input names from ActionInputParser (Darktide 1.13.4).
 -- *_released is not a parser raw key; do not classify it as executable.
 action_one_hold=true,action_one_pressed=true,action_one_release=true,
 action_two_hold=true,action_two_pressed=true,action_two_release=true,
 weapon_extra_hold=true,weapon_extra_pressed=true,weapon_extra_release=true,
}
local function finite(x)
 x=tonumber(x)
 if not x or x~=x or x==math.huge or x==-math.huge then return nil end
 return x
end
local function raw_spec(s,lookup)
 if type(s)~='table' or type(s.input)~='string' or not allowed[s.input]
  or type(s.value)~='boolean' or s.input_alias~=nil or s.hold_input_alias~=nil
  or s.condition_func~=nil or s.input_setting~=nil or s.inputs~=nil then
  return nil,'dynamic-or-unknown-raw-input'
 end
 if lookup and not lookup[s.input] then return nil,'raw-input-not-available' end
 if s.hold_input~=nil and (type(s.hold_input)~='string' or
    not allowed[s.hold_input] or (lookup and not lookup[s.hold_input])) then
  return nil,'unverified-guard-input'
 end
 local duration=s.duration==nil and 0 or finite(s.duration)
 if not duration or duration<0 or duration>2.0 then return nil,'invalid-hold-duration' end
 if s.time_window~=nil then
  local w=s.time_window==math.huge and math.huge or finite(s.time_window)
  if not w or w<=0 then return nil,'invalid-native-time-window' end
 end
 if s.auto_complete~=nil and type(s.auto_complete)~='boolean' then
  return nil,'invalid-native-auto-complete'
 end
 -- A declared duration owns the first native parser stage; the separate
 -- time_window applies to the following stage (if any).
 return {raw=s.input,value=s.value,guard=s.hold_input,duration=duration,
  time_window=s.time_window,auto_complete=s.auto_complete==true},'literal-parser-step'
end
-- Source: ActionInputParser._evaluate_input, Darktide 1.13.4. Only a
-- caller-provided, explicitly observed setting may select the conditional
-- raw key. This is a classification helper, not authority to inject input.
function M.select_observed_setting(step,observed)
 if type(step)~='table' then return nil,'invalid-parser-step' end
 local branch=step.input_setting
 if branch==nil then return step,'unconditional-source-step' end
 -- Without an observed setting preserve the old fail-closed contract.
 if type(observed)~='table' then
  return nil,'dynamic-input-setting-needs-native-branch'
 end
 if type(branch)~='table' or type(branch.setting)~='string'
     or branch.setting=='' or branch.setting_value==nil then
  return nil,'invalid-native-setting-branch'
 end
 if type(observed)~='table' or observed[branch.setting]==nil then
  return nil,'dynamic-input-setting-needs-native-branch'
 end
 local selected=observed[branch.setting]==branch.setting_value and branch or step
 local result={}
 for k,v in pairs(step) do result[k]=v end
 result.input_setting=nil
 if selected==branch then
  -- Time/guard are checked using the ORIGINAL input-sequence element.
  -- A setting changes _evaluate_input only, not _evaluate_element.
  result.input=branch.input
  result.inputs=branch.inputs
  result.input_alias=branch.input_alias
  result.input_mode=branch.input_mode
  result.value=branch.value
 end
 return result,selected==branch and 'observed-setting-override'
    or 'observed-setting-default'
end
function M.inspect(template,key,lookup,live_settings)
 local inputs=type(template)=='table' and template.action_inputs
 local def=type(inputs)=='table' and inputs[key]
 local seq=type(def)=='table' and def.input_sequence
 if type(seq)~='table' or #seq<1 or #seq>M.MAX_STEPS then
  return nil,'native-sequence-absent-or-unsupported'
 end
 local out={key=key,steps={},raw_inputs={},auto_complete=false,
  parser_literal=true,held={},requires_runtime=true,setting_observed=live_settings~=nil}
 for i=1,#seq do
  local s,reason=M.select_observed_setting(seq[i],live_settings)
  if not s then return nil,reason end
  if s.inputs~=nil then
   if type(s.inputs)~='table' or #s.inputs<2 or #s.inputs>3
    or (s.input_mode~=nil and s.input_mode~='all' and s.input_mode~='any')
    or s.input~=nil or s.value~=nil or s.condition_func~=nil
    or s.input_alias~=nil or s.hold_input~=nil then
    return nil,'unsupported-nested-inputs'
   end
   if s.time_window~=nil and not (s.time_window==math.huge or
      (finite(s.time_window) and finite(s.time_window)>0)) then
    return nil,'invalid-native-time-window'
   end
   if s.duration~=nil and not (finite(s.duration) and
       finite(s.duration)>=0 and finite(s.duration)<=2.0) then
    return nil,'invalid-hold-duration'
   end
   local op={kind='nested',mode=s.input_mode or 'any',members={},
     time_window=s.time_window,duration=s.duration}
   local unique={}
   for j=1,#s.inputs do
    local e,reason=raw_spec(s.inputs[j],lookup)
    if not e then return nil,reason end
    if unique[e.raw] then return nil,'duplicate-nested-raw' end
    unique[e.raw]=true
    op.members[#op.members+1]=e
    out.raw_inputs[e.raw]=true
   end
   -- An OR is not permission to write unowned keys. Callers must still
   -- verify the exact ownership of every member before requesting the batch.
   out.steps[#out.steps+1]=op
  else
   local entry,reason=raw_spec(s,lookup)
   if not entry then return nil,reason end
   out.steps[#out.steps+1]=entry
   out.raw_inputs[entry.raw]=true
   out.auto_complete=out.auto_complete or entry.auto_complete
  end
 end
 return out,'native-parser-shape-known-runtime-unverified'
end
function M.attack(template,key,lookup,live_settings)
 local kind
 if key=='start_attack' or key=='start_attack_special' then kind='start' end
 if key=='light_attack' or key=='light_attack_special' then kind='light' end
 if key=='heavy_attack' or key=='heavy_attack_special' then kind='heavy' end
 if not kind then return nil,'not-native-LH-input' end
 local p,reason=M.inspect(template,key,lookup,live_settings)
 if not p then return nil,reason end
 local expected=key:find('_special',1,true) and 'weapon_extra_hold' or 'action_one_hold'
 local first,second=p.steps[1],p.steps[2]
 if not first or first.kind=='nested' or first.raw~=expected then
  return nil,'attack-source-raw-not-supported'
 end
 if kind=='start' and #p.steps==1 and first.value==true then
  p.kind='start';p.raw=first.raw;p.min_hold=0;return p,'native-start'
 end
 if kind=='light' and #p.steps==1 and first.value==false then
  p.kind='light';p.raw=first.raw;p.min_hold=0;return p,'native-light-release'
 end
 if kind=='heavy' and #p.steps==2 and second and second.kind~='nested'
  and first.value==true and second.value==false and first.raw==second.raw then
  local declared=template.action_inputs[key].input_sequence[1].duration
  if declared==nil then return nil,'heavy-hold-duration-not-declared' end
  p.kind='heavy';p.raw=first.raw;p.min_hold=first.duration
  -- The first segment's auto-complete never authorizes an invented release.
  p.native_auto_complete=first.auto_complete or second.auto_complete
  return p,'native-heavy-hold-release'
 end
 return nil,'native-attack-sequence-not-proven'
end
local function links(settings,key)
 local allowed_chain=settings and settings.allowed_chain_actions
 local entry=allowed_chain and allowed_chain[key]
 if type(entry)~='table' then return nil end
 if type(entry.action_name)=='string' then return {entry} end
 if #entry<=0 then return nil end
 return entry
end
function M.transition(template,from,key,to,lookup,live_settings)
 local actions=type(template)=='table' and template.actions
 if type(actions)~='table' or type(actions[from])~='table'
  or type(actions[to])~='table' then return false,'unknown-native-action' end
 local entries=links(actions[from],key)
 if not entries then return false,'no-source-chain-link' end
 local matches=0
 for i=1,#entries do
  if entries[i].action_name==to then matches=matches+1 end
 end
 if matches==0 then return false,'action-not-in-native-chain' end
 if matches>1 then return false,'ambiguous-duplicate-native-edge' end
 local protocol,why=M.inspect(template,key,lookup,live_settings)
 if not protocol then return false,why end
 return true,'native-chain-and-parser-shape-runtime-unverified',protocol
end
function M.push_follow(template,from,follow,lookup)
 local ok,reason,p=M.transition(template,from,'push_follow_up',follow,lookup)
 if not ok then return false,reason end
 -- A follow-up is only a counter when it produces damage and can return to
 -- a native guard. A push-only animation must not acquire attack authority.
 local settings=template.actions[follow]
 local damage=settings.damage_profile~=nil or settings.damage_profiles~=nil
  or (settings.kind=='sweep' and (settings.sweeps~=nil or settings.damage_window_start~=nil))
 if not damage then return false,'followup-has-no-source-damage' end
 local block=links(settings,'block')
 if not block or #block~=1 or type(template.actions[block[1].action_name])~='table' then
  return false,'reblock-chain-ambiguous-or-missing'
 end
 local guard=M.inspect(template,'block',lookup)
 if not guard then return false,'reblock-parser-unavailable' end
 return true,'native-push-follow-reblock-source-only',p
end
function M.sweep(action,proof)
 if type(action)~='table' or action.kind~='sweep' then
  return false,'not-native-sweep'
 end
 if proof and (proof.visible==false or proof.alive==false or
  proof.hard_wall==true or proof.structural_los=='HARD_BLOCKED') then
  return false,'native-contact-geometry-denied'
 end
 local sweeps=action.sweeps
 if type(sweeps)~='table' and action.damage_window_start==nil then
  return false,'native-sweep-window-unobservable'
 end
 if proof and proof.range~=nil and proof.distance~=nil then
  local r,d=finite(proof.range),finite(proof.distance)
  if not r or not d or r<0 or d<0 then return false,'invalid-native-reach' end
  if proof.reach_verified==true and d>r+.05 then return false,'beyond-proven-native-reach' end
 end
 return true,'native-sweep-possible-not-contact-proof'
end
-- Ranged contact is owned by SmartAiming/SmartAbilities. Preserve exact
-- candidate names and parser availability for that owner; read only.
function M.ranged_contact_catalog(template,lookup,observed_settings)
 local actions=type(template)=='table' and template.actions
 local candidates={}
 if type(actions)~='table' then return candidates end
 for name,action in pairs(actions) do
  if type(action)=='table' and (action.kind=='push' or
    action.kind=='sweep' or action.kind=='melee' or action.kind=='melee_attack') then
   local input=type(action.start_input)=='string' and action.start_input or nil
   local proof,reason=nil,'native-start-input-unknown'
   if input then proof,reason=M.inspect(template,input,lookup,observed_settings) end
   candidates[#candidates+1]={name=name,kind=action.kind,
    parser_key=input,parser_known=proof~=nil,parser_reason=reason,
    owned_by='RANGED_OWNER',runtime_admission='UNVERIFIED'}
  end
 end
 table.sort(candidates,function(a,b)return tostring(a.name)<tostring(b.name) end)
 return candidates
end
function M.ranged_contact(template,slot)
 if slot~='slot_secondary' then return 'NOT_RANGED_SLOT','not-ranged-slot' end
 local actions=type(template)=='table' and template.actions
 if type(actions)~='table' then return 'UNVERIFIED','no-action-table' end
 local counts={push=0,sweep=0,other=0}
 for _,settings in pairs(actions) do
  if type(settings)=='table' then
   local kind=settings.kind
   if kind=='push' then counts.push=counts.push+1
   elseif kind=='sweep' or kind=='melee' or kind=='melee_attack' then
    counts.sweep=counts.sweep+1
   end
  end
 end
 if counts.push+counts.sweep==0 then return 'NO_NATIVE_CONTACT','no-ranged-contact-action',counts end
 -- Observation only: SmartAiming/SmartAbilities/SmartCombatCore still own this
 -- slot. SmartMelee never synthesizes secondary-slot LMB/RMB from this result.
 return 'DELEGATED_TO_RANGED_OWNER','source-contact-candidate-not-runtime-verified',counts,
   M.ranged_contact_catalog(template)
end
function M.failure(reason)
 local s=tostring(reason or 'unknown')
 if s:find('budget',1,true) or s:find('truncated',1,true) then return 'BUDGET_TRUNCATED' end
 if s:find('parser',1,true) or s:find('input',1,true) or s:find('raw',1,true) then
  return 'PARSER_OR_RAW_INPUT_UNVERIFIED' end
 if s:find('root',1,true) or s:find('handler',1,true) then return 'ACTION_HANDLER_UNVERIFIED' end
 if s:find('geometry',1,true) or s:find('reach',1,true) or s:find('los',1,true) then
  return 'GEOMETRY_UNVERIFIED' end
 if s:find('manual',1,true) or s:find('owner',1,true) or s:find('defense',1,true) then
  return 'OWNERSHIP_VETO' end
 return 'OTHER_UNKNOWN'
end
return M
