-- NEXT31: qualitative reward guidance from native pools and CURRENT offers.
-- Scores are dimensionless preferences, never damage, TTK, or extra modifiers.
local M={}
local function contains(t,name)for _,v in ipairs(type(t)=='table' and t or {})do if v==name then return true end end;return false end
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function active_stacks(observation)
 local totals,seen={},{}
 local buffs=observation.buffs
 if type(buffs)~='table' then return nil,'BUFF_LIST_INVALID' end
 local count=0
 for k in pairs(buffs) do
  if not finite(k) or k<1 or k~=math.floor(k) or k>#buffs then return nil end
  count=count+1
 end
 if count~=#buffs then return nil end
 for i=1,count do
  local b=buffs[i]
  if type(b)~='table' or type(b.name)~='string' or b.name=='' then return nil,'BUFF_RECORD_INVALID' end
  local stacks=b.stacks
  if not finite(stacks) or stacks<0 or stacks~=math.floor(stacks) then return nil end
  local id=b.instance_id
  if id==nil then id=b.instance end
  if not finite(id) or id<1 or id~=math.floor(id) or (b.instance_id~=nil and b.instance~=nil and b.instance_id~=b.instance) then
   return nil,'BUFF_INSTANCE_ID_INVALID'
  end
  local prior=seen[id]
  if prior then
   if prior.name~=b.name or prior.stacks~=stacks then return nil,'BUFF_INSTANCE_CONFLICT' end
  else
   if id~=nil then seen[id]=b end
   totals[b.name]=(totals[b.name] or 0)+stacks
   if not finite(totals[b.name]) then return nil end
  end
 end
 return totals
end
local function match(list,name,route,ability)
 if contains(list,name)then return true,route,ability end
end
-- Basic choices can draw from ALL families, not just the selected family.
-- Native MissionBuffsSelector._get_basic_buff_candidates_for_player owns this.
function M.legal_route(allowed,name,observation)
 allowed=allowed or {};observation=observation or {};local build=observation.build31 or {}
 local legendary=allowed.legendary_buffs or {}
 local ok,route,ability=match(legendary.generic,name,'GENERIC_LEGENDARY');if ok then return ok,route,ability end
 local cls=legendary[observation.class]
 if type(cls)=='table'then
  ok,route,ability=match(cls.generic,name,'CLASS_GENERIC');if ok then return ok,route,ability end
  ok,route,ability=match(cls.combat_ability and cls.combat_ability[build.combat_ability],name,'COMBAT_ABILITY',build.combat_ability);if ok then return ok,route,ability end
  ok,route,ability=match(cls.grenade_ability and cls.grenade_ability[build.grenade_ability],name,'GRENADE_ABILITY',build.grenade_ability);if ok then return ok,route,ability end
  for talent,list in pairs(cls.talent_specific or {})do
   if build.talents and build.talents[talent] and match(list,name,'TALENT',talent)then return true,'TALENT',talent end
  end
 end
 for family,data in pairs(allowed.buff_families or {})do
  if (type(allowed.available_family_builds)~='table' or contains(allowed.available_family_builds,family))
   and (contains(data.buffs,name) or contains(data.priority_buffs,name))then
   return true,family==observation.family and 'SELECTED_FAMILY_OR_BASIC' or 'ALL_FAMILIES_BASIC_POOL',family
  end
 end
 return false,'BUILD_REQUIREMENT_UNVERIFIED'
end
local function tags(name,template)
 local t={}
 local words={melee={'melee','cleave','lunge','chordclaw'},ranged={'ranged','ammo','reload','penetration','weakspot'},
  survival={'toughness','health','damage_taken','immunity','corruption','wounds','dodge'},
  resource={'charge','cooldown','replenish','restore','no_ammo','infinite_ammo','uses_no_charge'},
  burn={'burn','fire','soulblaze'},shock={'shock','electr','arc_'},critical={'crit'},pet={'drone','servo_skull','detonate','companion'}}
 for key in pairs(type(template)=='table' and template.stat_buffs or {})do
  if type(key)=='string'then
   if key:find('ammo',1,true) or key:find('reload',1,true) then t.ammo=true end for tag,terms in pairs(words)do for _,term in ipairs(terms)do if key:find(term,1,true)then t[tag]=true;break end end end end
 end
 -- Explicit trigger tags come from native proc consumers.
 -- Generic legendary procs may have no stat_buffs entry. Their native
 -- on_hit/on_kill/wield conditions still determine build relevance.
 local generic_effects51={
  hordes_buff_weakspot_ranged_hit_always_stagger={ranged=true},
  hordes_buff_explode_enemies_on_ranged_kill={ranged=true},
  hordes_buff_bleeding_and_burning_on_melee_hit={melee=true,burn=true},
  hordes_buff_auto_clip_fill_while_melee={melee=true,ranged=true,ammo=true,resource=true},
 }
 for key,value in pairs(generic_effects51[name] or {}) do t[key]=value end
 if name=='hordes_buff_cryptic_chordclaw_kills_replenish_charge' then t.melee=true;t.resource=true end
 if name=='hordes_buff_cryptic_precision_stance_duration_extension_on_kill' then t.ranged=true;t.resource=true end
 return t
end
local family_tags={fire={burn=true,melee=true},electric={shock=true},elementalist={burn=true,shock=true},
 unkillable={survival=true},cowboy={ranged=true,resource=true},critical={critical=true},unstoppable={melee=true,survival=true}}
local function score(name,template,observation,route,ability,is_family)
 local build=observation.build31 or {};local t=is_family and family_tags[name] or tags(name,template)
 t=t or {};local score=10;local why={'BUILD_CONTEXT_QUALITATIVE'}
 if route=='COMBAT_ABILITY' or route=='GRENADE_ABILITY' or route=='TALENT'then score=score+28;why[#why+1]='EQUIPPED_'..route end
 local ammo_compatible=not (t.ammo and type(build.secondary)=='string' and build.secondary:find('forcestaff_',1,true))
 if t.resource and ammo_compatible then score=score+12;why[#why+1]='NATIVE_RESOURCE_SUSTAIN' end
 if t.melee and build.primary then score=score+6;why[#why+1]='CURRENT_MELEE' end
 if t.ranged and build.secondary then
  if not build.secondary:find('forcestaff_',1,true) or not t.ammo then score=score+6;why[#why+1]='CURRENT_RANGED' end
 end
 if t.pet and (build.combat_ability=='adamant_area_buff_drone' or build.grenade_ability=='adamant_whistle' or build.grenade_ability=='cryptic_servo_skull_order' or build.grenade_ability=='cryptic_servo_skull_order_base')then score=score+8;why[#why+1]='NATIVE_COMPANION_BUILD' end
 if t.survival then score=score+4;why[#why+1]='SURVIVABILITY' end
 if finite(observation.health_fraction31) and observation.health_fraction31>=0 and observation.health_fraction31<.45 and t.survival then score=score+18;why[#why+1]='LOW_HEALTH' end
 if (observation.family=='fire' and t.burn) or (observation.family=='electric' and t.shock) or (observation.family=='critical' and t.critical)then score=score+7;why[#why+1]='SELECTED_FAMILY_SYNERGY' end
 local modifier=template and template.stat_buffs and template.stat_buffs.damage_taken_modifier
 if finite(modifier) and modifier>1 then
  score=score-18;why[#why+1]='NATIVE_DAMAGE_TAKEN_TRADEOFF'
 elseif finite(modifier) and modifier<1 then
  score=score+math.min(18,(1-modifier)*18);why[#why+1]='NATIVE_DAMAGE_TAKEN_MODIFIER'
 end
 if name=='hordes_buff_cryptic_dodge_costs_cooldown'then score=score-10;why[#why+1]='ABILITY_RESOURCE_TRADEOFF' end
 local resources=observation.resources31 or {}
 if not is_family and name=='hordes_buff_combat_ability_cooldown_on_kills'
     and finite(resources.combat_ability) and resources.combat_ability==0 then
    score=score+8;why[#why+1]='NATIVE_CURRENT_ABILITY_DEPLETED'
 end
 local objectives=observation.objectives31 or {}
 local seen={}
 for i=1,#objectives do
  local o=objectives[i]
  if type(o)=="table" and ((type(o.id)=='string' and o.id~='') or finite(o.id)) and not seen[o.id] and o.mortis_eligibility=='PROGRESS_CONFIRMED' and finite(o.remaining) and o.remaining>0 then
   local compatible=(ability and o.required_ability==ability) or (o.required_weapon and ((t.melee and o.required_weapon=='melee') or (t.ranged and o.required_weapon=='ranged')))
   if not compatible and type(o.reward_tags)=='table'then for tag,enabled in pairs(o.reward_tags)do if enabled and t[tag]then compatible=true;break end end end
   if compatible then local priority=tonumber(o.priority);if not finite(priority) then priority=8 end;seen[o.id]=true;score=score+math.min(24,math.max(2,priority));why[#why+1]='PENANCE_CONFIRMED:'..tostring(o.id) end
  end
 end
 return score,table.concat(why,';'),t
end
function M.rank(catalog,templates,allowed,names,observation,is_family,preference_bias)
 if type(names)~='table' or #names<1 or #names>8 then return nil,'NO_CURRENT_NATIVE_OFFER',{} end
 local offer_count=0
 for k,v in pairs(names) do
  if not finite(k) or k<1 or k>#names or k~=math.floor(k) or type(v)~='string' or v=='' then return nil,'NATIVE_OFFER_LIST_INVALID',{} end
  offer_count=offer_count+1
 end
 if offer_count~=#names then return nil,'NATIVE_OFFER_LIST_INVALID',{} end
 if type(observation)~='table' or observation.buff_list_complete~=true or (not is_family and type(observation.buffs)~='table') then return nil,'BUFF_OBSERVATION_INCOMPLETE',{} end
 local totals,invalid=active_stacks(observation)
 if not totals then return nil,invalid or 'BUFF_OBSERVATION_INVALID',{} end
 local results={};local best,best_score
 for index,name in ipairs(names)do
  local template=templates and templates[name];local registry=is_family and allowed and allowed.buff_families or catalog
  local legal,route,ability=false,'UNREGISTERED',nil
  if type(name)=='string' and registry and registry[name] then
   if is_family then
    if type(allowed.available_family_builds)=='table' and not contains(allowed.available_family_builds,name) then
     legal,route=false,'NATIVE_FAMILY_NOT_AVAILABLE'
    else legal,route=true,'NATIVE_FAMILY_SELECTOR' end
   elseif type(template)=='table' and template.buff_category=='hordes_buff'then legal,route,ability=M.legal_route(allowed,name,observation)end
  end
  if legal and not is_family and observation.excluded_rewards32 and observation.excluded_rewards32[name] then
   legal,route=false,'NATIVE_BACKEND_EXCLUDED'
  end
  local stacks=0
  if not is_family then stacks=totals and (totals[name] or 0) or nil end
  local cap=template and (template.max_stacks_cap or template.max_stacks)
  if legal and not is_family and (not stacks or (cap~=nil and (not finite(cap) or cap<0 or cap~=math.floor(cap))) or (finite(cap) and stacks>=cap))then legal,route=false,'ACTIVE_STACK_CAP_OR_UNKNOWN'end
  local row={index=index,name=name,legal=legal,route=route,required_ability=ability,score_kind='QUALITATIVE_NOT_DAMAGE',current_offer=true}
  row.native_state37={class=observation.class,family=observation.family,wave=observation.wave,
   offer_index=index,reward_id=name,route=route,required_ability=ability,observed_stacks=stacks,cap=cap,
   from='CURRENT_NATIVE_OFFER',to=legal and 'SELECTION_CANDIDATE_AWAIT_NATIVE_CONFIRMATION' or 'NOT_LEGAL'}
  if legal then
   row.score,row.reason,row.tags=score(name,template,observation,route,ability,is_family)
   if type(preference_bias)=='function' then
    local bias=preference_bias(name,route)
    if finite(bias) and bias~=0 then
     row.score=row.score+bias
     row.reason=row.reason..';USER_PREFERENCE'
    end
   end
   if not best or row.score>best_score then best,best_score=index,row.score end
  else row.reason=route end
  results[#results+1]=row
 end
 if not best then return nil,'NO_VERIFIED_LEGAL_CURRENT_OFFER',results end
 return best,results[best].reason,results
end
return M
