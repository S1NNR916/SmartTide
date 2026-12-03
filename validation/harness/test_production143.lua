-- Production module tests; engine boundaries are controlled spatial fixtures.
local root,hroot,native=arg[1],arg[2],arg[3]
local function loadmod(module,name) return assert(loadfile(root..'/mods/'..module..'/scripts/mods/'..module..'/'..name..'.lua'))() end
local harness=assert(loadfile(hroot..'/native_bootstrap.lua'))(native)
local function run(name,fn,allow_unverified)
 if arg[4]=='__list__' then print('CASE|'..name..'|TEST');return end
 if arg[4] and arg[4]~=name then return end
 local ok,a,b=pcall(fn)
 print(name..'|'..(ok and (a==true and 'PASS' or a==nil and allow_unverified and 'NOT_VERIFIED' or 'FAIL') or 'ERROR')..'|'..tostring(ok and b or a):gsub('[\r\n|]',' '))
end
local RAD=math.pi/180
local mt={}
local function vec(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
mt.__add=function(a,b)return vec(a.x+b.x,a.y+b.y,a.z+b.z)end
mt.__sub=function(a,b)return vec(a.x-b.x,a.y-b.y,a.z-b.z)end
mt.__mul=function(a,b)if type(a)=='number' then a,b=b,a end;return vec(a.x*b,a.y*b,a.z*b)end
Vector3=setmetatable({length=function(v)return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z)end,x=function(v)return v.x end,y=function(v)return v.y end,z=function(v)return v.z end,dot=function(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end},{__call=function(_,...)return vec(...)end})
Vector3.distance=function(a,b)return Vector3.length(a-b)end
Vector3Box=function(v)return {unbox=function()return v end}end
math.mod_two_pi=function(a)return a%(2*math.pi)end
math.atan2=math.atan
math.clamp=function(x,lo,hi)return math.max(lo,math.min(hi,x))end
local function norm(v)local n=Vector3.length(v);if n>0 then return v*(1/n)end end
local function angle(a,b)local aa,bb=norm(a),norm(b);return aa and bb and math.acos(math.clamp(Vector3.dot(aa,bb),-1,1))end
-- Exact three pure math helpers from the production source, executed without
-- initializing unrelated settings/migrations. No substitute camera rotation.
local function math_helpers(s)
 local path=root..'/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua'
 local f=assert(io.open(path,'rb'));local code=f:read('*a');f:close()
 local funcs=assert(code:match('(    function _angle_delta%(cur, want%).-)%s+function _safe_setting'))
 assert(load('local PI,TWO_PI=math.pi,2*math.pi\n'..funcs,'@'..path,'t',s))()
end
local function world(opts)
 opts=opts or {};local w={time=10,player={},units={},positions={},enemy={},alive={},blocked={},rays=0,queries=0,profile=opts.profile or 'rage',buttons={},orientation={_orientation={yaw=0,pitch=0}},reach=opts.reach or 3,detect=opts.detect or 3.6}
 local f=opts.native;local m=opts.native_melee;local nf=f or m;local native_managers,native_script=Managers,ScriptUnit;local native_get_mod=get_mod
 if nf then w.player=nf.player;w.time=nf.now() end
 local p=w.player; w.positions[p]=vec(0,0,0);w.alive[p]=true
 local tpl={name='fixture_current_template',actions={idle={kind='wield'},sweep={kind='sweep',damage_window_start=.1,damage_window_end=.3}}}
 if nf then tpl=nf.template end
 w.template=tpl;w.action=nf and nf.wa or {template_name=tpl.name,current_action_name='idle',start_t=9,time_scale=1}
 function w:add(name,deg,d,z,blocked)
  local u=(nf and not self.native_target_added and nf.target) or {id=name}
  if nf then self.native_target_added=true end
  if m and u~=m.target then
   m.e.fixture_hp=m.e.fixture_hp or {}
   m.e.fixture_hp[u]=assert(m.e.sms.target_health(m.target))
  end
  self.positions[u]=vec(-math.sin(deg*RAD)*d,math.cos(deg*RAD)*d,z or 0)
  self.enemy[u]=true;self.alive[u]=true;self.blocked[u]=blocked;self.units[#self.units+1]=u
  return u
 end
 local mod=f and f.mod or {_cached_player={player_unit=p}}
 mod._last_final_yaw=0;mod._last_final_pitch=0;mod._stats={rays=0};mod._target=nil
 function mod:io_dofile(p)return assert(loadfile(root.."/mods/"..p..".lua"))()end
 local core={_active=true,_intent_epoch=1,_threat_cache={},_sms={reach20={action=function()return w.reach end}},daemonhost_policy={target_allowed=function(u)return w.enemy[u]==true and w.alive[u]==true end},smart_time={now=function()return w.time end}}
 core.smartmelee_close_sensor_envelope14624=function()return {player=p,reach=w.reach,detect_reach=w.detect,template=tpl}end
 -- The production sensor rejects non-melee equipment and every non-primary slot.
 -- An actual native ranged fixture must not advertise a fictitious melee envelope.
 if f then core.smartmelee_close_sensor_envelope14624=function()return nil end end
 if m then core=m.core end
 local feature={is_enabled=function()return true end,get=function(_,key)if key=='smart_melee_profile14614' then return w.profile elseif key=='smart_melee_aim_lmb_only20' then return opts.lmb_only end;return nil end}
 local s=setmetatable({mod=mod,RAD=RAD,DEG=180/math.pi,CFG={RECENT_MANUAL_HARD_DEG=3},_normalize=norm,_angle=angle,_now=function()return w.time end,_safe_setting=function(k,v)if k=='aim_profile80' then return w.profile end;return v end,_unit_pos=function(u)return w.positions[u]end,_target_alive=function(u)return w.alive[u]==true end,_health_alive=function(u)return w.alive[u]==true end,_breed=function(u)if w.enemy[u] then return {name='fixture_enemy',tags={}},'fixture_enemy',{}end end,_node_pos=function(u)return w.positions[u]end,_center_mass_point=function(u)return w.positions[u]end,_is_blocking_shield_zone=function(zone)return zone=='shield' end,_is_center_zone=function(zone)return zone=='torso' end,_companion_owns_view=function()return w.companion==true end,_smartdefense_busy=function()return w.defense==true end,_physical_hold=function(_,k)return w.buttons[k]==true,w.buttons[k]~= 'UNKNOWN' end,_read_component=function()return w.action end,_gameplay_not_hub=function()return not w.hub end,_input_service=function()return {}end,_input_bool=function(_,k)return w.buttons[k]==true end}, {__index=_G})
 if f then
  local keep={_read_component=true,_input_bool=true,_physical_hold=true,_safe_setting=true,_now=true}
  for k,v in pairs(s)do if not keep[k] then f.shared[k]=v end end
  s=f.shared
 end
 math_helpers(s)
 s._hook_camera=function()return w.positions[p],s._forward_from_yaw_pitch(w.orientation._orientation.yaw,w.orientation._orientation.pitch)end
 s._ray_first_hit=function(origin,point,u)
  w.rays=w.rays+1
  if w.blocked[u] or not w.alive[u] or Vector3.distance(point,w.positions[u])>.001 then return false,nil,nil,nil,'hard-wall146',false end
  return true,u,point,'torso','native-ray',true
 end
 if not f then s._weapon_aim_profile=function()return {template_name='fixture_ranged',mode={family='hitscan'},mode_key='fixture'}end end
 s._range_plan146=function()return {native=20,close_reach=20}end
 s._enemy_points=function()return {},0 end
 s._debug=function()end
 s._enemy_settings=function()return 18,50,720 end
 get_mod=function(n)if n=='SmartCombatCore' then return core elseif n=='SmartMelee' then return feature elseif n=='SmartAiming' and m then return mod elseif m and native_get_mod then return native_get_mod(n) end end
 local side={enemy_units_lookup=w.enemy,relation_units=function()return w.units end,relation_side_names=function(_,relation)if relation=='enemy' then return {'enemy'}end end}
 local broadphase={query=function(_,origin,radius,out,names)
  w.queries=w.queries+1;w.last_radius=radius
  if names[1]~='enemy' then return 0 end
  local count=0;for _,u in ipairs(w.units)do if Vector3.distance(origin,w.positions[u])<=radius then count=count+1;out[count]=u end end;return count
 end}
 Managers={state={extension={system=function(_,name)if name=='side_system' then return {side_by_unit={[p]=side},get_default_player_side_name=function()return 'player' end,get_side_from_name=function()return side end}elseif name=='broadphase_system' then return {broadphase=broadphase}end end}}}
 if nf then
  local spatial_system=Managers.state.extension.system
  Managers=native_managers
  Managers.state.extension=Managers.state.extension or {}
  local native_system=Managers.state.extension.system
  Managers.state.extension.system=function(self,key)return spatial_system(self,key) or native_system and native_system(self,key)end
 end
 HEALTH_ALIVE=w.alive
 core.trusted_players91={is_trusted_readonly=function(_,player)return player==mod._cached_player end}
 mod._team_death_fov={rear_clearance=function(_,t,own,trust)if w.deny_permission or not trust(own) then return 'DENY','fixture_denied' end;return 'ALLOW' end}
 mod._aim_priority102=loadmod('SmartAiming','SmartAimPriority')
 local ray_boundary=s._ray_first_hit
 ScriptUnit={has_extension=function(u,k)
  if k=='unit_data_system' and w.enemy[u] then return {breed=function()return {name='fixture_enemy',tags={}}end} end
  if k=='health_system' then return {is_alive=function()return w.alive[u]==true end}end
 end}
 if nf then
  local spatial_script=ScriptUnit
  ScriptUnit=native_script
  local has=ScriptUnit.has_extension
  ScriptUnit.has_extension=function(u,k)return has(u,k) or spatial_script.has_extension(u,k)end
 end
 local service=nf and nf.service or {};service._actions={}
 for _,key in ipairs({'action_one_pressed','action_one_hold','action_one_release','action_two_pressed','action_two_hold','weapon_extra_pressed','weapon_extra_hold','dodge','sprint','action_interact','combat_ability_pressed','grenade_ability_pressed'})do
  service._actions[key]={filter=true,eval_func=function()if w.buttons[key]=='UNKNOWN' then return nil end;return w.buttons[key]==true end}
 end
 function service:get(key)return w.buttons[key]==true end
 function service:has(key)return self._actions[key]~=nil end
 function service:is_null_service()return false end
 s._input_service=function()return service end
 mod._trigger_profile=loadmod('SmartAiming','SmartTriggerProfile')
 local native_ranged=f and s._weapon_is_ranged
 loadmod('SmartAiming','SmartAimingWeaponAndVisibility')(s)
 if f then s._weapon_is_ranged=native_ranged end
 s._ray_first_hit=ray_boundary -- controlled C++ ray boundary, not a target decision
 
 loadmod('SmartAiming','SmartAimingMeleeAssist')(s)
 loadmod('SmartAiming','SmartAimingTargetEvaluation')(s)
 loadmod('SmartAiming','SmartAimingTargetSelection')(s)
 w.s,w.mod,w.core,w.service=s,mod,core,service
 function w:turn(dt,constraints)
  local ok=s._melee_close360_turn14624(self.orientation,nil,p,nil,service,self.time,dt,constraints)
  mod._last_final_yaw=self.orientation._orientation.yaw;mod._last_final_pitch=self.orientation._orientation.pitch;self.time=self.time+dt;return ok
 end
 function w:error(u)local pos,fwd=s._hook_camera();return angle(fwd,self.positions[u]-pos)/RAD end
 function w:rear(incumbent,forced)
  -- Reach the actual local candidate producer captured by the production
  -- public selection callback; no reimplementation of its decision.
  local f=s._choose_candidate;local fn
  for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n=='rear360_candidate' then fn=v;break end end
  assert(fn,'actual rear360 candidate closure unavailable')
  local pos,fwd=s._hook_camera();local wp=s._weapon_aim_profile(p)
  return fn(pos,fwd,self.time,p,wp,s._range_plan146(wp),forced,incumbent)
 end
 return w
end
for _,deg in ipairs({0,30,-30,54,-54,55,-55,56,-56,60,-60,90,-90,135,-135,179,-179,180}) do
 run('melee_azimuth_'..tostring(deg),function()
  local w=world();local u=w:add('target',deg,2,0);local frames=0;local moved=0
  for i=1,120 do frames=i;if w:turn(1/60) then moved=moved+1 end;if w:error(u)<=18.01 then break end end
  return w:error(u)<=18.01 and w.mod._melee_close360_identity14624 and w.mod._melee_close360_identity14624.unit==u and (math.abs(deg)<=18 or moved>0),('azimuth=%s frames=%d moved=%d error=%.5f rays=%d reason=%s'):format(deg,frames,moved,w:error(u),w.rays,tostring(w.mod._melee_value14627_last_reason))
 end)
 run('ranged_sensor_azimuth_'..tostring(deg),function()
  local w=world();local u=w:add('target',deg,2,0);local c,why=w:rear()
  return c~=nil and c.unit==u and c.hit_zone=='torso' and c.tracking_only146~=true,('angle=%s rays=%d native_zone=%s reason=%s'):format(deg,w.rays,tostring(c and c.hit_zone),tostring(why))
 end)
end
for _,fps in ipairs({20,30,60,120,144,240})do run('melee_turn_fps_'..fps,function()
 local w=world();local u=w:add('target',180,2,.25);local frames=0;local dt=1/fps;local limit=1600*RAD*math.min(dt,1/30);local maxstep=0
 for i=1,fps*2 do local old=w.orientation._orientation.yaw;w:turn(dt);maxstep=math.max(maxstep,math.abs(w.s._angle_delta(old,w.orientation._orientation.yaw)));frames=i;if w:error(u)<=18.01 then break end end
 return w:error(u)<=18.01 and maxstep<=limit+1e-8,('fps=%d frames=%d time=%.5f error=%.5f max_yaw_step=%.5f'):format(fps,frames,frames*dt,w:error(u),maxstep/RAD)
end)end
run('melee_broadphase_radius_boundary',function()
 local details={};local good=true
 for _,r in ipairs({5.9,6.0,6.1,6.8}) do local w=world({reach=5.9,detect=r});local u=w:add('target',30,2);w:turn(1/60);good=good and w.queries==1 and w.last_radius<=6.000002 and w.mod._melee_close360_identity14624 and w.mod._melee_close360_identity14624.unit==u;details[#details+1]=r..':queries='..w.queries..',radius='..tostring(w.last_radius) end
 return good==true,table.concat(details,'; ')
end)
run('melee_closer_side_vs_far_front',function()
 local w=world();local far=w:add('far',0,2.8);local near=w:add('near',90,1.3);local moved=w:turn(1/60)
 return moved and w.mod._melee_close360_identity14624.unit==near,'selected='..tostring(w.mod._melee_close360_identity14624 and w.mod._melee_close360_identity14624.unit.id)
end)
run('melee_nearer_target_during_cached_plan',function()
 local w=world();local far=w:add('far',0,2.8);local near=w:add('near',90,1.3)
 w.mod._melee_target_status={unit=far,t=w.time,distance=2.8,reachable=true};w.core._smart_melee_plan={first={},aim_action=w.template.actions.sweep,context={status={unit=far},weapon_template=w.template}}
 local moved=w:turn(1/60);return moved and w.mod._melee_close360_identity14624.unit==near,'selected='..tostring(w.mod._melee_close360_identity14624 and w.mod._melee_close360_identity14624.unit.id)
end)
run('melee_nearer_target_during_commitment',function()
 local w=world();local far=w:add('far',0,2.8);local near=w:add('near',90,1.3)
 w.mod._melee_target_status={unit=far,t=w.time,distance=2.8,reachable=true};w.core._smart_melee_plan={first={},aim_action=w.template.actions.sweep,context={status={unit=far},weapon_template=w.template}}
 w.action.current_action_name='sweep';w.action.start_t=w.time-.2
 local moved=w:turn(1/60);return not moved and w.orientation._orientation.yaw==0,'native impact protected'
end)
run('melee_candidate_beyond_rotating_scan_batch',function()
 local w=world();for i=1,64 do w:add('far'..i,0,2.8) end;local near=w:add('near',90,1.2);local moved=w:turn(1/60)
 return moved and w.mod._melee_close360_identity14624.unit==near and w.rays<=16,'selected='..tostring(w.mod._melee_close360_identity14624 and w.mod._melee_close360_identity14624.unit.id)..'; rays='..w.rays
end)
run('melee_closer_occluded_target',function()
 local w=world();local far=w:add('far',30,2.7);w:add('occluded',90,1.2,0,true);w:turn(1/60)
 return w.mod._melee_close360_identity14624 and w.mod._melee_close360_identity14624.unit==far,'rays='..w.rays
end)
run('melee_warning_not_large_turn',function()
 local w=world();w:add('warning',90,3.3);return not w:turn(1/60) and w.orientation._orientation.yaw==0,'warning shell must not authorize 90 degree turn'
end)
run('melee_unauthorized_profile_360_rejected',function()local w=world({profile='legit'});w:add('rear',180,2);return not w:turn(1/60) and w.queries==0,'legit rejected before query'end)
run('melee_manual_mouse_yield',function()local w=world();w:add('rear',90,2);w.orientation._orientation.yaw=.1;local old=w.orientation._orientation.yaw;return not w:turn(1/60) and w.orientation._orientation.yaw==old,'physical yaw unchanged'end)
run('melee_native_rotation_constraints',function()local w=world();w:add('rear',90,2);w:turn(1/60,{yaw=.5,pitch=0});return math.abs(w.s._angle_delta(0,w.orientation._orientation.yaw))<=.5/60+1e-8,'yaw delta='..w.s._angle_delta(0,w.orientation._orientation.yaw)end)
run('ranged_nearer_passive_challenger',function()
 local w=world();local old=w:add('old',90,4);local near=w:add('near',-90,1.5);local incumbent=w:rear(nil,old);assert(incumbent);local c,why=w:rear(incumbent)
 return c~=nil and c.unit==near,'candidate='..tostring(c and c.unit.id)..'; reason='..tostring(why)..'; rays='..w.rays
end)
run('ranged_root_distance_priority',function()
 local w=world();local old=w:add('front',0,4);local near=w:add('side',90,1.5);local c=w:rear(nil,near);assert(c)
 local f={unit=old,distance=1.0,root_distance_next8=4,threat_tier146=0,offense_rank14613=0}
 return w.mod._rear360_prefer146(f,c)==true,'front camera distance=1; front root=4; rear root='..c.rear360_distance146
end)
run('ranged_rear_priority_safety',function()
 local w=world();local old=w:add('front',0,4);local near=w:add('rear',90,1.5);local c=w:rear(nil,near);assert(c)
 return w.mod._rear360_prefer146({unit=old,rescue_focus=true,distance=4,root_distance_next8=4},c)==false,'rescue preserved'
end)
run('ranged_unauthorized_profile_360_rejected',function()local w=world({profile='legit'});w:add('rear',180,2);local c=w:rear();return c==nil and w.rays==0,'legit denied'end)
run('ranged_trust_rejection',function()local w=world();w.deny_permission=true;w:add('rear',180,2);local c=w:rear();return c==nil and w.rays==0,'native permission denied by controlled trust boundary'end)
run('ranged_occluded_challenger',function()local w=world();local old=w:add('old',90,4);w:add('blocked',-90,1.5,0,true);local c=w:rear(nil,old);assert(c);return w:rear(c)==nil,'blocked challenger not admitted'end)
run('stale_horde_and_proven_record',function()
 local mod={_sms={},_summary={},_threat_cache={}}
 local s=setmetatable({mod=mod,_now=function()return 10 end},{__index=_G})
 loadmod('SmartMelee','SmartMeleeThreatContext')(s)
 local rec={unit={},last_seen_t=9.9,is_horde=true,safety_veto_proven=true,timing_confidence='exact',intersects=true,committed=true,target_me=true,tti=.6}
 mod._summary.melee=rec;local fresh=mod._sms.planning_defense142(10);rec.last_seen_t=9;local stale=mod._sms.planning_defense142(10)
 return fresh.incoming_horde==true and fresh.incoming_proven==true and stale.incoming_fresh==false and stale.incoming_horde==false and stale.incoming_proven==false and stale.imminent_tti==nil,('fresh=%s/%s stale=%s/%s'):format(tostring(fresh.incoming_horde),tostring(fresh.incoming_proven),tostring(stale.incoming_horde),tostring(stale.incoming_proven))
end)
run('melee_rotated_snapshot_requires_revalidation',function()
 local w=world();w:add('side',30,2);w.mod._melee_candidates_next22={items={{unit='old'}}};w.mod._melee_target_status={unit='old'}
 local moved=w:turn(1/60);return moved and w.mod._melee_candidates_next22==nil and w.mod._melee_target_status==nil,'old native contact snapshot invalidated after actual movement'
end)

-- Run the real Ledger context, FireGate, NativeInput readiness adapter,
-- router, ResponsiveTrigger and direct enemy policy together. The weapon
-- graph and action/shot component changes below are deliberately controlled
-- engine-boundary samples, not a reconstruction of ActionShoot or a real Mk.
local function fire_world()
 local w=world();local s,mod=w.s,w.mod
 local target=w:add('front',0,2);w.fire_target=target
 local tpl={actions={action_shoot={kind='shoot',start_input='shoot',fire_configuration={}}},action_inputs={shoot={input_sequence={{input='action_one_pressed',value=true}}}}}
 w.action={template_name='fixture_auto',current_action_name='none',start_t=-math.huge,time_scale=1,
  action_context_id=0,used_input='NO_RAW_INPUT'}
 w.shoot={num_shots_fired=0,fire_state='shooting',fire_last_t=0}
 w.slot={ammo=100,max=100,last_ammunition_usage=0}
 w.profile_data={template_name='fixture_auto',mode_key='hip_auto',damage_action_name='action_shoot',mode={cadence='auto',family='hitscan',native_lifecycle=true,shot_interval=.10},resources={magazine=100}}
 s._weapon_aim_profile=function()return w.profile_data end
 s._read_component=function(u,k)if u==w.player then if k=='weapon_action' then return w.action elseif k=='action_shoot' then return w.shoot elseif k=='slot_secondary' then return w.slot elseif k=='character_state' then return {state_name='walking'} end end end
 s._weapon_is_ranged=function(u)return u==w.player end
 s._player_is_local_human=function(p)return p==mod._cached_player end
 s._fire_input_allowed=function()return not w.disallowed end
 s._safe_extension_resimulating=function()return false end
 s._trigger_activation_ok19=function()return not w.inactive end
 s._shot_snapshot=function()return {ammo=w.slot.ammo,fire_t=w.shoot.fire_last_t,ammo_t=w.slot.last_ammunition_usage}end
 s._range_plan146=function()return {search=20}end
 s._shot_first_hit=function(pos,fwd,distance)
  local u=w.fire_target;local p=u and w.positions[u]
  if p and not w.blocked[u] and w.alive[u] and angle(fwd,p-pos)<.02 and Vector3.distance(p,pos)<=distance then return u,p,'torso' end
 end
 s._armor_type=function()return 'unarmored' end
 s._is_training_mode=function()return false end
 s._stop_fire_simulation=function()mod._fire_ticket=nil end
 s.CLOSE_BURSTER_NAMES={}
 s.FIRE_MANUAL_ACTIONS={'weapon_reload_pressed','weapon_reload_hold','weapon_extra_pressed','quick_wield'} -- controlled hard input subset
 s._fire_note=function()end
 s._safe_setting=function(k,v)if k=='auto_fire' then return not w.disabled end;return v end
 function mod:is_enabled()return true end
 function mod:info()end
 function mod:warning()end
 mod._fire_cycle=loadmod('SmartAiming','SmartFireCycle')
 mod._native_input146=loadmod('SmartAiming','SmartAimingNativeInput')
 Managers.state.extension.latest_fixed_t=function()return w.time end
 local fixed=assert(loadfile(native..'/scripts/utilities/fixed_frame.lua'))()
 package.loaded['scripts/utilities/fixed_frame']=fixed
 -- Native ammo component reads at a controlled C++ boundary; no ammo write by mod.
 Ammo={current_ammo_in_clips=function(slot)return slot.ammo end,max_ammo_in_clips=function(slot)return slot.max end}
 package.loaded['scripts/utilities/ammo']=Ammo
 WeaponTemplate={current_weapon_template=function(wa)if wa==w.action then return tpl end end}
 local orig=ScriptUnit.has_extension
 ScriptUnit.has_extension=function(u,k)
  if u==w.player and k=='weapon_system' then return {action_input_is_currently_valid=function(_,group,key,raw,t)return group=='weapon_action' and key=='shoot' and raw=='action_one_pressed' and t==w.time and w.action.current_action_name=='none' and not w.native_reject end} end
  return orig(u,k)
 end
 local service=w.service;service._actions.action_one_release={filter=true,eval_func=function()if w.buttons.action_one_release=='UNKNOWN' then return nil end;return w.buttons.action_one_release==true end}
 local handler={_player=mod._cached_player,_action_lookup={action_one_pressed=1,action_one_hold=2,action_one_release=3,weapon_reload_pressed=4}}
 loadmod('SmartAiming','SmartAimingTriggerAndLedger')(s)
 w.trigger=mod._trigger49
 function w:tick(press,hold,release,hard)
  self.buttons.action_one_pressed=press;self.buttons.action_one_hold=hold;self.buttons.action_one_release=release;self.buttons.weapon_reload_pressed=hard
  local cache={{press==true},{hold==true},{release==true},{hard==true}}
  local owned=self.trigger:tick({handler=handler,cache=cache,service=service,index=1})
  self.time=self.time+.05
  return owned,cache[1][1],cache[2][1],cache[3][1],cache[4][1]
 end
 function w:ack()
  local request=assert(self.trigger.pending)
  -- Controlled native start boundary. ActionHandler registers context 0,
  -- advances it on start and records the raw input consumed by that action.
  assert(request.request_raw146=='action_one_pressed')
  self.action.current_action_name='action_shoot';self.action.start_t=self.time
  self.action.action_context_id=self.action.action_context_id+1
  self.action.used_input=request.request_raw146
  self.shoot.num_shots_fired=0;self:tick(false,false,false)
  assert(self.trigger.pending and self.trigger.pending.native_seen,'native observation failed')
 end
 function w:start()
  local _,press,hold=self:tick(false,false,false);assert(press and hold and self.trigger.pending,'native start request missing');self:ack()
 end
 function w:shot()
  self.shoot.num_shots_fired=self.shoot.num_shots_fired+1;self.slot.ammo=self.slot.ammo-1;self.shoot.fire_last_t=self.time;self.slot.last_ammunition_usage=self.time;self.profile_data.resources.magazine=self.slot.ammo
 end
 return w
end
run('ranged_controller_confirmed_auto_primary_conflict',function()
 local w=fire_world();w:start();local p=w.trigger.pending;w:shot();local _,press,hold,release=w:tick(true,true,false)
 return w.trigger.pending==p and not press and hold and not release and w.trigger.stats.starts==1 and w.trigger.stats.shot_observed==1,'starts='..tostring(w.trigger.stats.starts)..'; pending='..tostring(w.trigger.pending~=nil)..'; final='..tostring(press)..'/'..tostring(hold)..'/'..tostring(release)..'; native shot observations='..tostring(w.trigger.stats.shot_observed)
end)
run('ranged_controller_confirmed_auto_release_conflict',function()
 local w=fire_world();w:start();local p=w.trigger.pending;local _,press,hold,release=w:tick(false,false,true)
 return w.trigger.pending==p and not press and hold and not release,'final='..tostring(press)..'/'..tostring(hold)..'/'..tostring(release)
end)
run('ranged_controller_manual_existing_action_passthrough',function()
 local w=fire_world();w.action.current_action_name='action_shoot';local _,press,hold,release=w:tick(true,true,false)
 return not w.trigger.pending and press and hold and not release,'existing manual native state not acquired'
end)
run('ranged_controller_auto_off_manual_passthrough',function()
 local w=fire_world();w.disabled=true;local _,press,hold,release=w:tick(true,true,false)
 return not w.trigger.pending and press and hold and not release,'disabled passthrough'
end)
run('ranged_controller_ray_lost_manual_passthrough',function()
 local w=fire_world();w:start();w.blocked[w.fire_target]=true;local _,press,hold,release=w:tick(true,true,false)
 return not w.trigger.pending and press and hold and not release,'no valid ray; physical input remains'
end)
run('ranged_controller_hard_reload_preemption',function()
 local w=fire_world();w:start();local _,press,hold,release,reload=w:tick(true,true,false,true)
 return not w.trigger.pending and press and hold and not release and reload,'hard reload untouched'
end)
run('ranged_controller_auto_long_observed_cadence',function()
 local w=fire_world();w:start();local p=w.trigger.pending;local n=0
 for i=1,40 do if i%2==0 then w:shot() end;local _,press,hold,release=w:tick(i%3==0,i%3==0,false);if w.trigger.pending~=p or press or not hold or release then break end;n=i end
 local shots=w.trigger.stats.native_counter_delta146 or 0
 return n==40 and shots==20 and w.trigger.stats.starts==1,'frames='..n..'; native counter delta='..shots..'; starts='..tostring(w.trigger.stats.starts)
end)
run('ranged_controller_generation_changed_passthrough',function()
 local w=fire_world();w:start();w.action.start_t=w.time;local _,press,hold,release=w:tick(true,true,false)
 return not w.trigger.pending and press and hold and not release,'new native generation not acquired'
end)
run('ranged_controller_unknown_primary_passthrough',function()
 local w=fire_world();w:start();local _,press,hold,release=w:tick(true,true,'UNKNOWN')
 return not w.trigger.pending and press and hold and not release,'unknown physical release blocks automatic arbitration'
end)

run('ranged_auto_admitted_manual_press_conflict',function()
 local w=fire_world();local _,press,hold,release=w:tick(true,true,false)
 local p=w.trigger.pending
 if p then w:ack() end
 return p~=nil and w.trigger.pending==p and p.native_seen==true and press and hold and not release and w.trigger.stats.starts==1 and w.trigger.stats.primary_initial_admitted143==1,'native_ack='..tostring(p and p.native_seen)..'; starts='..tostring(w.trigger.stats.starts)..'; primary='..tostring(press)..'/'..tostring(hold)..'/'..tostring(release)
end)
run('ranged_auto_not_admitted_manual_passthrough',function()
 local w=fire_world();w.native_reject=true;local _,press,hold,release=w:tick(true,true,false)
 return not w.trigger.pending and press and hold and not release,'native root veto retains physical input'
end)
run('ranged_auto_initial_ray_lost_passthrough',function()
 local w=fire_world();w.blocked[w.fire_target]=true;local _,press,hold,release=w:tick(true,true,false)
 return not w.trigger.pending and press and hold and not release,'ray veto retains physical input'
end)

-- Confirmed action-instance ownership through the actual responsive controller.
-- Source-shaped action fixture and controlled native observations, not a native Mk.
run('ranged_single_manual_conflict',function()
 local w=fire_world();w.profile_data.mode.cadence='single';w:start();local p=w.trigger.pending
 local _,press,hold,release=w:tick(true,true,false)
 local continued=w.trigger.pending==p and not press and hold and not release
 w:shot();local _,fp,fh,fr=w:tick(true,true,false)
 return continued and not w.trigger.pending and fp and fh and not fr and w.trigger.stats.starts==1 and w.trigger.stats.shot_observed==1,
 'single continuation='..tostring(continued)..'; terminal manual='..tostring(fp)..'/'..tostring(fh)..'/'..tostring(fr)..'; starts='..tostring(w.trigger.stats.starts)..'; shot='..tostring(w.trigger.stats.shot_observed)
end)
run('ranged_burst_manual_conflict',function()
 local w=fire_world();w.profile_data.mode.cadence='burst';w.profile_data.mode.max_shots=3;w:start();local p=w.trigger.pending
 local n=0
 for j=1,2 do w:shot();local _,press,hold,release=w:tick(true,true,j==2);if w.trigger.pending==p and not press and hold and not release then n=n+1 end end
 w:shot();w.shoot.fire_state='shot';local _,fp,fh,fr=w:tick(true,true,false)
 return n==2 and not w.trigger.pending and fp and fh and not fr and w.trigger.stats.starts==1 and w.trigger.stats.native_counter_delta146==3,
 'burst continuations='..n..'; terminal manual='..tostring(fp)..'/'..tostring(fh)..'/'..tostring(fr)..'; starts='..tostring(w.trigger.stats.starts)..'; counter='..tostring(w.trigger.stats.native_counter_delta146)
end)
run('ranged_auto_manual_mode_change',function()
 local w=fire_world();w:start();w.profile_data.mode_key='ads_auto';local _,p,h,r=w:tick(true,true,false)
 return not w.trigger.pending and p and h and not r,'mode identity changed; physical input preserved'
end)

-- B4: already first-surface admitted sensor candidates. No extra raycasts.
local function admitted_offer143(w)
 -- Execute the exact post-admission producer branch in the tested build, not a
 -- substitute B3 algorithm. Upstream C++ first surface is a controlled input.
 local path=root..'/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua'
 local f=assert(io.open(path,'rb'));local code=f:read('*a');f:close()
 local branch=assert(code:match("(if fast_melee and economic_ok and opts and type%(opts.candidates_next22%)=='table'.-\n%s+end)"))
 return assert(load('local shared=...;return function(pool,candidate,committed) local fast_melee,economic_ok=true,true;local opts={candidates_next22=pool,committed_unit143=committed} '..branch..' end','@'..path,'t',w.s))(w.s)
end
run('melee_bounded_candidate_pool_nearest_seventh',function()
 local w=world();local pool={};local offer=admitted_offer143(w)
 local near=w:add('nearest',0,.8)
 for i=1,7 do
  local u=i==7 and near or w:add('far'..i,0,1.8+i*.2)
  local dist=Vector3.length(w.positions[u]);offer(pool,{unit=u,smart_melee=true,melee_contact24=true,root_distance_next8=dist,distance=dist,score=dist,first_surface22=true})
 end
 local found=false;for _,c in ipairs(pool)do found=found or c.unit==near end
 return #pool==6 and found and w.rays==0,'pool='..#pool..'; nearest_retained='..tostring(found)..'; extra_rays='..w.rays
end)
run('melee_bounded_candidate_pool_preserves_safety',function()
 local w=world();local pool={};local offer=admitted_offer143(w)
 local rescue=w:add('rescue',0,2.7)
 offer(pool,{unit=rescue,smart_melee=true,melee_contact24=true,root_distance_next8=2.7,distance=2.7,score=2.7,rescue_focus=true})
 for i=1,10 do local d=1+i*.1;offer(pool,{unit=w:add('near'..i,0,d),smart_melee=true,melee_contact24=true,root_distance_next8=d,distance=d,score=d}) end
 local found=false;for _,c in ipairs(pool)do found=found or c.unit==rescue end
 return #pool==6 and found,'pool='..#pool..'; rescue_retained='..tostring(found)
end)
run('ranged_single_terminal_mode_boundary_observed',function()
 local w=fire_world();w.profile_data.mode.cadence='single';w.profile_data.mode.family='single-shell';w:start()
 w:shot();w.shoot.fire_state='shot';w.profile_data.mode_key='ordinary_shell'
 local _,p,h,r=w:tick(false,false,false)
 local s=w.trigger.stats
 return not w.trigger.pending and not p and not h and r and s.starts==1 and s.cancel_weapon_or_mode_changed==1 and s.single_terminal_mode_boundary143==1 and s.native_counter_delta146==1,
 'boundary='..tostring(s.single_terminal_mode_boundary143)..'; counter='..tostring(s.native_counter_delta146)..'; cancelled='..tostring(s.cancel_weapon_or_mode_changed)..'; release='..tostring(r)
end)
run('ranged_single_terminal_mode_boundary_reject_other_generation',function()
 local w=fire_world();w.profile_data.mode.cadence='single';w:start();w.action.start_t=w.time;w:shot();w.shoot.fire_state='shot';w.profile_data.mode_key='other'
 w:tick(false,false,false);local s=w.trigger.stats
 return not w.trigger.pending and (s.single_terminal_mode_boundary143 or 0)==0 and (s.native_counter_delta146 or 0)==0,'other generation never counted'
end)
run('ranged_primary_receipt_exact_provenance',function()
 local w=fire_world();w:start();local t=w.time;local _,p,h,r=w:tick(true,true,false)
 local a=w.mod._shot_auto_authorization13;local C=loadmod('SmartAiming','SmartAimingShotContext')
 local context=w.action.action_context_id
 local src=C.native_origin14615(a,w.player,w.profile_data.template_name,w.action.current_action_name,t,true,true,true,true,w.action.start_t,t,w.shoot,context)
 local stale=C.native_origin14615(a,w.player,w.profile_data.template_name,w.action.current_action_name,t+.05,true,true,true,true,w.action.start_t,t+.05,w.shoot,context)
 local other=C.native_origin14615(a,w.player,w.profile_data.template_name,w.action.current_action_name,t,true,true,true,true,w.action.start_t+.01,t,w.shoot,context)
 local same_tick=C.native_origin14615(a,w.player,w.profile_data.template_name,w.action.current_action_name,t,true,true,true,true,w.action.start_t,t,w.shoot,context+1)
 return not p and h and not r and src=='auto_trigger' and stale=='manual_unassisted'
  and other=='manual_unassisted' and same_tick=='manual_unassisted',
  'exact='..src..'; stale='..stale..'; other_generation='..other..'; same_tick_other_context='..same_tick
end)
run('melee_custom_profile_no_unauthorized_360',function()
 local w=world({profile='custom'});w:add('rear',180,2)
 return not w:turn(1/60) and w.queries==0,'custom profile preserves existing authorization gate'
end)

run('melee_bounded_candidate_pool_keeps_exact_owner',function()
 local w=world();local pool={};local offer=admitted_offer143(w);local owned=w:add('owned',0,2.9)
 for i=1,6 do local d=1+i*.1;offer(pool,{unit=w:add('near'..i,0,d),smart_melee=true,melee_contact24=true,root_distance_next8=d,distance=d,score=d},owned) end
 offer(pool,{unit=owned,smart_melee=true,melee_contact24=true,root_distance_next8=2.9,distance=2.9,score=2.9},owned)
 offer(pool,{unit=w:add('new',0,.8),smart_melee=true,melee_contact24=true,root_distance_next8=.8,distance=.8,score=.8},owned)
 local found=false;for _,c in ipairs(pool)do found=found or c.unit==owned end
 return #pool==6 and found,'verified owner retained in admitted pool; count='..#pool..'; found='..tostring(found)
end)
local function frontier143(w)
 local core=w.core;local s=w.s
 core.smart_time.generation=function()return 1 end
 core._sms.reach20=loadmod('SmartMelee','SmartMeleeReach').new(function()
  -- Controlled animation asset matrices, not native asset data. Actual reach
  -- and sweep-volume functions operate on these exact samples.
  return {[.1]={1,0,0,0,0,1,0,0,0,0,1,0,0,.7,0,1},[.3]={1,0,0,0,0,1,0,0,0,0,1,0,0,2.7,0,1}}
 end,{},function()return w.time end)
 local action=w.template.actions.sweep;action.sweeps={{matrices_data_location='content/fixture'}};action.use_sphere_sweep=true;action.sphere_radius=.3
 local cs=setmetatable({mod=core,_camera=function()return s._hook_camera()end,_unit_position=s._unit_pos,_breed=function(u)return {name='fixture_enemy'}end,_now=s._now},{__index=_G})
 core._sms.legal_root_probe_next22=function()return {actions={{action=action,action_name='sweep',kind='light',remaining=.4,reach=assert(core._sms.reach20:action(action,w.template))}}}end -- controlled already legal root; not native admission
 loadmod('SmartMelee','SmartMeleeTargetGeometry')(cs)
 loadmod('SmartAiming','SmartAimingMeleeTrigger')(s)
 local ws={melee=true,slot='slot_primary',template=w.template,template_name=w.template.name,action_name='idle',action_start_t=9,action_context_id146=1,clock_generation=1}
 local function item(u,d,score)
  return {unit=u,point_box=Vector3Box(w.positions[u]),first_surface22=true,los22='FIRST_SURFACE',smart_melee=true,melee_contact24=true,distance=d,root_distance_next8=d,error=0,score=score or d}
 end
 return ws,item,function(items)
  local snapshot=s._publish_melee_candidates_next22(items,ws,w.player,w.time)
  return core._sms.primary_target_next22(snapshot,ws,{unit=w.player},w.time,w.mod)
 end
end
run('melee_frontier_nearest_not_stale_value',function()
 local w=world();local ws,item,choose=frontier143(w)
 local old=w:add('old',0,1.3);local near=w:add('near',0,1.16)
 local first=choose({item(old,1.3)});assert(first and first.unit==old)
 local next=choose({item(old,1.3),item(near,1.16)})
 return next and next.unit==near,'geometry='..tostring(next and next.geometry22)..'; nearest='..tostring(next and next.unit==near)..'; reason='..tostring(next and next.reason22)
end)
run('melee_frontier_invalid_nearer_rejected',function()
 local w=world();local ws,item,choose=frontier143(w)
 local legal=w:add('legal',0,2);local illegal=w:add('outside',90,1)
 local selected=choose({item(illegal,1),item(legal,2)})
 return selected and selected.unit==legal,'invalid nearer rejected by actual geometry; selected_legal='..tostring(selected and selected.unit==legal)
end)

local function camera_world(melee,f,degree,m)
 -- Same spatial fixture, real registered orientation callback and controlled engine edges.
 local w=m and world({native_melee=m}) or (f and world({native=f}) or (melee and world() or fire_world()));local s,mod=w.s,w.mod
 local old=mod._cached_player
 s.PI=math.pi;s.TWO_PI=2*math.pi
 Vector3Box=function(v)return {unbox=function()return v end,store=function(_,next)v=next end}end
 if not m then w.core.smart_time.generation=function()return 1 end end
 function mod:is_enabled()return true end
 function mod:info()end
 function mod:warning()end
 function mod:command()end
 local callbacks={};function mod:hook_safe(class,method,fn)if class=='DefaultPlayerOrientation' and method=='pre_update' then callbacks.camera=fn elseif class=='HumanInputHandler' and method=='_parse_input' then callbacks.input=fn end end
 function mod:hook(class,method,fn)callbacks[tostring(class)..":"..method]=fn end
 s.CLASS=setmetatable({},{__index=function(_,k)return k end})
 local oldsetting=s._safe_setting
 s._safe_setting=function(k,v)
  if k=='objective_assist' or k=='dt88_enabled' or k=='corrupted_growths' then return false end
  if k=='auto_fire' then return not melee and (not f or oldsetting(k,v)) end
  if k=='activation_mode' then return 4 end
  return oldsetting(k,v)
 end
 -- Use exact production constants, avoiding initialization of saved setting migrations.
 local cf=assert(io.open(root..'/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua'));local cs=cf:read('*a');cf:close()
 local config_source=cs
 local constants=assert(config_source:match('(    CFG = %b{})'));assert(load(constants,'@camera_production_constants','t',s))()
 s._hook_context=function()return old,w.player,'controlled_local_orientation',nil end
 s._is_training_mode=function()return false end
 -- No objectives in this spatial scene. Actual production objective adapter is inactive.
 -- Corruptor is disabled for this scene. Load the only read scalar from its
 -- actual source; the disabled adapter never accesses explosion/liquid assets.
 local cf=assert(io.open(native..'/scripts/settings/corruptor/corruptor_settings.lua'));local cs=cf:read('*a');cf:close()
 package.loaded['scripts/settings/corruptor/corruptor_settings']={emerge_done_timing=tonumber(assert(cs:match('emerge_done_timing = ([%d.]+)')))}
 loadmod('SmartAiming','SmartAimingCorruptor')(s)
 if melee and not m then
  s._weapon_is_ranged=function()return false end
  s._stop_fire_simulation=function()mod._fire_ticket=nil end
  mod._fire_cycle=loadmod('SmartAiming','SmartFireCycle')
  s._fire_note=function()end
 else
  local profile=w.profile_data
  if f then w.action=f.wa;w.slot=f.slot;w.shoot=f.shot end
  s._range_plan146=function()return {search=20,native=20,native_far=20,close_reach=20,reason='controlled_range',family='hitscan'}end
  -- Ranged acquisition depends on the first-hit ray at the sampled camera pose;
  -- never preassign a candidate or final yaw.
  local function first_hit(pos,fwd,distance)
   w.rays=w.rays+1;local u,p,nearest
   for _,v in ipairs(w.units)do local q=w.positions[v];local d=Vector3.distance(q,pos)
    if w.alive[v] and not w.blocked[v] and d<=distance and angle(fwd,q-pos)<=.02 and (not nearest or d<nearest) then u,p,nearest=v,q,d end
   end
   return u,p,u and 'torso' or nil
  end
  s._shot_first_hit=first_hit
  s._current_center_first_hits=function(pos,fwd,target,reach)local u,p,z=first_hit(pos,fwd,reach);return u==target,u,p,z end
  s._objective_units=function()return {}end
  s._enemy_units=function()return w.units end
  s._current_health=function()return nil end
  s._hit_belongs_to_target=function(u,target)return u==target end
  s._natural_weakspot=function(_,zone)return zone=='head' end
  s._manual_head_limit=function()return .01 end
  s._armor_type=function()return 'unarmored' end
  s.Breed={is_minion=function(b)return b and b.name=='fixture_enemy' end}
  Unit=setmetatable({alive=function(u)return w.alive[u]==true end,has_node=function()return false end,
   get_data=function()return nil end},{__index=Unit})
  s._normalize=norm
  mt.__div=function(a,b)return vec(a.x/b,a.y/b,a.z/b)end
  s._zone_point=function(u)return w.positions[u]end
  if not f and not m then s._weapon_aim_profile=function()return profile end end
  local df=assert(io.open(root..'/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua'));local ds=df:read('*a');df:close()
  -- Exact production point selection functions, with controlled bone positions.
  for _,key in ipairs({'HEAD_NODES','BODY_NODES','HEAD_PRIORITY_EXCEPTIONS','CLOSE_BURSTER_NAMES'}) do
   assert(load(assert(config_source:match('    '..key..' = %b{}')),'@camera_source_constants','t',s))()
  end
  if f and (f.template.name:match('^lasgun_p2_') or f.template.name:match('^plasmagun_')
    or f.template.name:match('^forcestaff_')) then
   local first=assert(ds:find('    local function _damage_unavailable122(',1,true))
   local last=assert(ds:find('    function _staff_effect_forecast28(',first,true))
   assert(load(ds:sub(first,last-1),'@production-charge-damage-estimation','t',s))()
  end
  local funcs=assert(ds:match('(    function _enemy_points%(.-)\nend%s*$'))
  assert(load(funcs,'@camera_source_point_selection','t',s))()
  loadmod('SmartAiming','SmartAimingTargetEvaluation')(s)
  loadmod('SmartAiming','SmartAimingTargetSelection')(s)
  mod._tracking_runtime_services=loadmod('SmartAiming','SmartAimingTrackingController').new()
  local ext_before=ScriptUnit.has_extension
  if not f and not m then ScriptUnit.has_extension=function(u,k)
   if u==w.player and k=='unit_data_system' then return {read_component=function(_,n)if n=='weapon_action' then return w.action elseif n=='action_shoot' then return w.shoot elseif n=='slot_secondary' then return w.slot elseif n=='character_state' then return {state_name='walking'} end end} end
   return ext_before(u,k)
  end end
  if m then
   -- Native melee keeps its own Core and parser. Aiming only produces geometry.
   local first=assert(config_source:find('    function _action_damage_profiles(action)',1,true))
   local last=assert(config_source:find('    -- V4.5.21: a narrow profile',first,true))
   s.Action=m.shared.require('scripts/utilities/action/action')
   s.WeaponTemplate={current_weapon_template=function()return m.ws.template end}
   assert(load(config_source:sub(first,last-1),'@production-melee-profile','t',s))()
   s._safe_extension_component=function(ext,k)return ext:read_component(k)end
   loadmod('SmartAiming','SmartAimingWeaponAndVisibility')(s)
   s._ray_first_hit=function(origin,point,u) w.rays=w.rays+1;if w.blocked[u] or not w.alive[u] or Vector3.distance(point,w.positions[u])>.001 then return false,nil,nil,nil,'hard-wall146',false end;return true,u,point,'torso','native-ray',true end
   loadmod('SmartAiming','SmartAimingMeleeAssist')(s)
   loadmod('SmartAiming','SmartAimingTargetEvaluation')(s)
   loadmod('SmartAiming','SmartAimingTargetSelection')(s)
   s._stop_fire_simulation=function()mod._fire_ticket=nil end
   s._fire_note=function()end
   mod._fire_cycle=loadmod('SmartAiming','SmartFireCycle')
   mod._zone_policy19=loadmod('SmartAiming','SmartAimingZonePolicy')
   loadmod('SmartAiming','SmartAimingTrackingAndFire')(s)
   loadmod('SmartAiming','SmartAimingMeleeTrigger')(s)
   if m.equipment then
    s.require=m.shared.require
    s.Ammo=s.require('scripts/utilities/ammo')
    package.loaded['scripts/utilities/ammo']=s.Ammo
    package.loaded['scripts/utilities/fixed_frame']=s.require('scripts/utilities/fixed_frame')
    s._read_component=function(unit,key)
     local data=ScriptUnit.has_extension(unit,'unit_data_system')
     return data and data:read_component(key)
    end
    loadmod('SmartAiming','SmartAimingTriggerAndLedger')(s)
   end
  else
   loadmod('SmartAiming','SmartAimingTrackingAndFire')(s)
   loadmod('SmartAiming','SmartAimingTriggerAndLedger')(s)
  end
 end
 loadmod('SmartAiming','SmartAimingRuntimeAndLifecycle')(s)
 mod._config_logged=true
 w.camera_callback=assert(callbacks.camera,'production callback registration absent')
 if not melee and not f then w.alive[w.fire_target]=false end
 w.camera_target=w:add('camera_rear',degree or 135,m and 1.15 or 2)
 w.input_callback=callbacks.input
 if f then w.native=f;w.trigger=mod._trigger49 end
 w.camera_melee=melee
 return w
end

local function real_native_melee_camera_world(deg,name,mode)
 local v,b=Vector3,Vector3Box
 local lib=assert(loadfile(hroot..'/test143.lua'))('library')
 local m=lib.fixture(name or 'combataxe_p1_m3',mode)
 Vector3=v;Vector3Box=b;Vector3.zero=function()return vec(0,0,0)end
 local w=camera_world(true,nil,deg,m)
 m.shared._camera=function()return w.s._hook_camera()end
 m.shared._unit_position=function(u)return w.positions[u]end
 local original_breed=m.shared._breed
 m.shared._breed=function(u)if w.enemy[u] then return {name='fixture_horde',hit_zone_weakspot_types={head='weakspot'},tags={}},'fixture_horde',{} end;return original_breed(u)end
 w.melee_native=m
 if os.getenv('MELEE_CAMERA_TRACE') then
  local ok,a,b=pcall(m.core.smartmelee_close_sensor_envelope14624,m.now());print('ENVELOPE',ok,a,b,a and type(a)=='table' and a.reach)
  local x,y,z=m.core._sms.runtime_moveset_signature(m.ws);print('MOVESET',x,y,type(z),m.ws.slot,m.ws.melee,m.ws.action_name)
  local probe,why=m.core._sms.legal_root_probe_next22(m.ws,m.e.ctx,m.now());print('PROBE',probe,why)
  for _,ac in pairs(m.template.actions)do if ac.kind=='sweep' then print('REACH',ac.damage_window_start,m.core._sms.reach20:action(ac,m.template)) end end
  local ok2,hint=pcall(m.core.smartaim_melee_counter_hint,m.now());print('HINT',ok2,hint)
 end
 return w
end
local function native_camera_melee(deg,fps,w)
 w=w or real_native_melee_camera_world(deg);local m=w.melee_native;local e=m.e
 local next_camera=m.now();local front,plan,admission,started,terminal=false,false,false,false,false
 local identity=true;local gen;local n=0;local request;local disabled=false
 for i=1,360 do
  n=i;w.time=m.now()
  while next_camera<=w.time+1e-8 do
   w.camera_callback(w.orientation,math.min(next_camera,w.time),1/fps,w.service,nil,nil)
   next_camera=next_camera+1/fps
  end
  local count=#m.started
  local pre_action,pre_start,pre_context=m.wa.current_action_name,m.wa.start_t,m.wa.action_context_id
  m.step()
  local active=e.T.active;local selected=active and active.plan;local status=active and active.status
  if #m.started>count then
   local latest=m.started[#m.started]
   if not started then
    local sn=w.mod._melee_candidates_next22
    front=status and status.geometry22=='A' and sn and sn.generation==status.source_generation22
     and status.source_action22==pre_action and status.source_start_t22==pre_start
     and status.source_context_id22==pre_context and status.clock_generation22==e.clock
     and status.epoch22==e.mod._intent_epoch and status.source_player22==m.player
    plan=selected and selected.plan_generation22~=nil and selected.context.status.unit==w.camera_target
    gen=status and status.source_generation22
    request=e.mod._smart_melee_request21
    admission=active and active.owned and request and request.accepted_phases21.hold==true
     and request.input_source23=='melee_trigger' and active.request_id22==request.request_id21
     and (m.final_input('action_one_hold')==true or m.final_input('action_one_pressed')==true)
    identity=status and status.unit==w.camera_target and status.template22==m.template and status.source_slot22==m.ws.slot
     and request and request.owner_unit21==m.player and request.template_ref==m.template and request.slot21==m.ws.slot
     and request.clock_generation21==m.ws.clock_generation and request.simulation_generation21==m.ws.action_simulation_generation
     and request.epoch146==e.mod._intent_epoch and request.pre_context21==pre_context
     and request.pre_action21==pre_action and request.pre_start==pre_start
     and request.source_generation22==gen and request.decision_id22==status.decision_id22
    if not(front and plan and admission and identity) then return false,'native start without exact front plan/receipt; action='..latest.name..'; front='..tostring(front)..'; plan='..tostring(plan)..'; admission='..tostring(admission)..'; identity='..tostring(identity) end
   end
   if not started and w.on_melee_commit then w.on_melee_commit(request,status,selected,latest) end
   started=true
  end
  if w.observe_melee_commit then w.observe_melee_commit(m) end
  if started and not disabled and m.template.actions[m.wa.current_action_name] and m.template.actions[m.wa.current_action_name].kind=='sweep' then
   -- Disable further automatic decisions only after actual accepted release.
   local feature=get_mod('SmartMelee');local old=feature.get
   feature.get=function(self,k)if k=='smart_melee_trigger23' then return false end;return old(self,k)end
   disabled=true
  end
  local windows,completions=m.observed()
  if windows>0 and completions>0 and m.wa.current_action_name=='none' then terminal=true;break end
 end
 local windows,completions,early,errors=m.observed()
 local released=request and request.accepted_phases21.release==true
 local actual_sweep;for _,a in ipairs(m.started)do if m.template.actions[a.name].kind=='sweep' then actual_sweep=a.name;break end end
 local route_match=request and actual_sweep==request.action
 if os.getenv('MELEE_CAMERA_TRACE') then for _,a in ipairs(m.started)do print('NATIVE_ACTION',a.name,a.t,a.raw,a.auto)end;local rr=e.mod._smart_melee_request21;for _,r in ipairs({request,rr or {}})do print('RECEIPT',r.request_id21,r.action,r.accepted_phases21 and r.accepted_phases21.hold,r.accepted_phases21 and r.accepted_phases21.release,r.source_generation22,r.decision_id22,r.rejected_reason21)end end
 return front and plan and admission and started and terminal and identity and gen~=nil and released and route_match and windows>0 and early==0 and errors==0,
  'angle='..deg..'; fps='..fps..'; frames='..n..'; front='..tostring(front)..'; plan='..tostring(plan)..'; admission='..tostring(admission)..'; starts='..#m.started..'; completed_windows='..windows..'; native_completions='..completions..'; terminal='..tostring(terminal)..'; exact_identity='..tostring(identity)..'; source_generation='..tostring(gen)..'; release='..tostring(released)..'; requested_sweep='..tostring(request and request.action)..'; actual_sweep='..tostring(actual_sweep)..'; route_match='..tostring(route_match)..'; error='..tostring(e.last_error)..'; trigger_reason='..tostring(e.T.reason)..'; action='..m.wa.current_action_name..'; rays='..w.rays..'; template='..m.template.name..'; reach_boundary=CONTROLLED_ANIMATION_MATRICES'
end
local function real_native_camera_world(deg,name,scope)
 local v,b=Vector3,Vector3Box
 local specialized=name and (name:match('^plasmagun_') or name:match('^forcestaff_'))
 local fixture=specialized and '/native_projection/specialized/test_native_ranged143.lua'
  or '/test_native_ranged143.lua'
 local lib=assert(loadfile(hroot..fixture))('library')
 local f=lib.fixture(name or 'autogun_p1_m1',scope);f:ledger()
 Vector3=v;Vector3Box=b;Vector3.zero=function()return vec(0,0,0)end
 return camera_world(false,f,deg)
end
local function native_camera_ranged(deg,fps,w)
 w=w or real_native_camera_world(deg);local f=w.native
 local first,front,ack,final,owner=false,false,false,false,true
 local min_error=999;local shots_before=0;local n=0
 -- Orientation dt and native fixed simulation have separate domains.
 local next_camera=f.now();local p
 for i=1,360 do
  n=i;w.time=f.now()
  while next_camera<=w.time+1e-8 do
   w.camera_callback(w.orientation,next_camera,1/fps,w.service,nil,nil)
   next_camera=next_camera+1/fps
  end
  local target=w.mod._target
  local err=w:error(w.camera_target);min_error=math.min(min_error,err)
  local exact=target and target.unit==w.camera_target
  if exact and (target.rear_handoff_phase146=='VALIDATED_FRONT_HANDOFF' or (not target.rear360 and err<1.15)) then front=true end
  if first and ack and f.shots()>=3 then f:set_disabled(true) end
  local _,r=f:registered_tick({},assert(w.input_callback))
  local pending=w.trigger.pending
  if pending then
   owner=owner and pending.target==w.camera_target or owner and pending.target_unit==w.camera_target
   if pending.native_seen then ack=true end
   p=pending
  end
  if f.shots()>shots_before then first=true end
  if #f.started>0 and not front then return false,'native start before verified front; angle='..err..'; action='..f.wa.current_action_name end
  if first and ack and f.wa.current_action_name=='none' and not pending then final=true;break end
 end
 local actual=f.started[1]
 local exact_receipt=p and actual and p.player==f.player and p.weapon==f.template.name
  and p.action_name==actual.action and p.native_start_t==actual.t and p.native_context146==actual.context
  and p.before_action_component146==f.wa
 return front and first and final and #f.started==1 and f.shots()==3 and f.Ammo.current_ammo_in_clips(f.slot)==27 and p and p.native_seen and owner==true and exact_receipt==true,
  'angle='..deg..'; fps='..fps..'; native_frames='..n..'; front='..tostring(front)..'; shots='..f.shots()..'; native_actions='..#f.started..'; terminal='..tostring(final)..'; owner='..tostring(owner)..'; native_seen='..tostring(p and p.native_seen)..'; error='..min_error..'; rays='..w.rays..'; ammo='..f.Ammo.current_ammo_in_clips(f.slot)..'; pending_target='..tostring(p and (p.target==w.camera_target or p.target_unit==w.camera_target))..'; exact_receipt='..tostring(exact_receipt)..'; context='..tostring(actual and actual.context)..'; actual_action='..tostring(actual and actual.action)..'; template='..f.template.name
end
local function ranged_camera_transaction(w,unit,phys,on_ack,first_context)
 local f=w.native;local first=#f.started;local before=f.shots();local event,receipt,ack,front,terminal
 w.buttons=phys or {}
 local charge,plasma,staff=w.charge_runtime,w.plasma_runtime,w.staff_runtime
 local controller=charge or w.trigger
 local observed_before=charge and (charge.stats.charge_fire_observed or 0)
  or plasma and plasma.primary_ack or staff and staff.primary_ack
 local peril_before=staff and f.warp.current_percentage
 local ammo_before=(charge or plasma or w.ads_context or w.ammo_special) and f.Ammo.current_ammo_in_clips(f.slot)
 local charge_event
 local special_at_start
 for i=1,480 do
  w.time=f.now();w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  local target=w.mod._target;local err=w:error(unit)
  if target and target.unit==unit and (target.rear_handoff_phase146=='VALIDATED_FRONT_HANDOFF' or not target.rear360 and err<1.15) then front=true end
  local ok,err,final=pcall(f.registered_tick,f,phys or {},assert(w.input_callback))
  if not ok then
   if tostring(err):find('native reload execution outside fixture',1,true) then return nil,'Native reload continuation outside camera fixture: '..tostring(err) end
   error(err)
  end
  if w.ads_context and (not final.action_two_hold or not f.alt.is_active) then
   return nil,'Gauntlet physical ADS was lost during the camera transaction'
  end
  local p=plasma and plasma.primary_receipt143 or controller.pending
  if staff and staff.primary_pending_unit==unit and staff.primary_handler14609==f.handler and not receipt then
   p={target=unit,weapon=f.template.name,requested=staff.primary_pending_fixed146}
  end
  if not ack and p and p~=receipt and (p.target==unit or p.target_unit==unit) then receipt=p end
  if not event then
   for j=first+1,#f.started do
    local e=f.started[j]
    if charge then
     if not front then return nil,'native charge before validated camera front' end
     if receipt and e.action==receipt.route.charge_name and e.context==receipt.charge_context143
       and e.t==receipt.charge_start143 and e.raw==receipt.route.start_raw then charge_event=e end
     if charge_event and e.action==receipt.route.shot_name and e.context~=charge_event.context then event=e;break end
    elseif plasma then
     if not front then
      return nil,'native Plasma charge before validated camera front; action='..e.action
       ..'; angle='..w:error(unit)..'; handoff='..tostring(target and target.rear_handoff_phase146)
     end
     if receipt and e.action==receipt.action and e.raw==receipt.raw and e.t==receipt.fixed then charge_event=e end
     if charge_event and e.action=='action_shoot' and e.previous==charge_event.action
       and e.transition=='chain' and e.raw==nil and e.context~=charge_event.context then event=e;break end
    elseif e.raw=='action_one_pressed' or e.raw=='action_one_hold' then event=e;break end
   end
   if event and not front then
    return nil,'native action before validated camera front; action='..event.action
     ..'; angle='..w:error(unit)..'; handoff='..tostring(target and target.rear_handoff_phase146)
   end
  end
  local exact
  if receipt and event and receipt.weapon==f.template.name then
   if charge then
    exact=charge_event and receipt.charge_component143==f.wa and receipt.unit==f.player and receipt.ext==f.ext
     and receipt.released and event.raw==receipt.route.release_raw and event.t==receipt.release_fixed25
     and (charge.stats.charge_fire_observed or 0)==observed_before+1
   elseif plasma then
    exact=charge_event and receipt.component==f.wa and receipt.player==f.player and receipt.extension==f.ext
     and receipt.root_context==charge_event.context and receipt.root_start==charge_event.t
     and f.wa.action_context_id==event.context and f.wa.start_t==event.t
     and plasma.primary_ack==observed_before+1
   elseif staff then
    local action=event.action
    exact=(action=='rapid_left' or action=='action_shoot_flame')
     and event.raw=='action_one_pressed' and receipt.requested==event.t
     and f.wa.action_context_id==event.context and f.wa.start_t==event.t
     and staff.primary_ack==observed_before+1
   else
    exact=receipt.native_seen and receipt.native_start_t==event.t and receipt.native_context146==event.context
     and receipt.action_name==event.action
     and receipt.before_action_component146==f.wa and receipt.player==f.player
   end
  end
  if exact and not ack then
   ack=true
   if w.ammo_special then special_at_start=f.wa.special_active_at_start==true and f.wa.action_context_id==event.context end
   if on_ack then on_ack(receipt,event) end
  end
  if ack and event and f.shots()>before then f:set_disabled(true) end
  if event then for _,ev in ipairs(f.finished)do if ev.action==event.action and ev.context==event.context and ev.start==event.t then terminal=ev;break end end end
  if front and ack and terminal and not controller.pending and (not plasma or not plasma.primary_pending)
    and (not staff or not staff.primary_pending)
    and f.shots()>before then
   if first_context and event.context==first_context then return nil,'native context not advanced' end
   local proof=''
   if charge then
    local ammo_after=f.Ammo.current_ammo_in_clips(f.slot)
    if #f.started~=first+2 or f.shots()-before~=1 or ammo_after>=ammo_before then
     return nil,'unexpected Helbore native action or ammunition delta'
    end
    proof='; route_controller=NativeLifecycle146; charge_context='..charge_event.context
     ..'; native_charge_release_raw='..receipt.route.release_raw..'; ammo='..ammo_before..'->'..ammo_after
   elseif plasma then
    local ammo_after=f.Ammo.current_ammo_in_clips(f.slot)
    local cost=f.template.actions[event.action].ammunition_usage_min
    if not cost or ammo_after~=ammo_before-cost or f.shots()-before~=1 then
     return nil,'unexpected Plasma native shot or ammunition delta'
    end
    proof='; route_controller=SmartPlasmaController; charge_context='..charge_event.context
     ..'; native_fire_context='..event.context..'; ammo='..ammo_before..'->'..ammo_after
   elseif staff then
    if f.shots()-before~=1 or f.warp.current_percentage<=peril_before then
     return nil,'Staff primary emitted without the matching native peril payment'
    end
    proof='; route_controller=SmartStaffController; peril='..peril_before..'->'..f.warp.current_percentage
   elseif w.ads_context then
    local ammo_after=f.Ammo.current_ammo_in_clips(f.slot)
    if event.action~='action_shoot_zoomed' or event.context==w.ads_context or f.shots()-before~=1
      or ammo_after~=ammo_before-1 then return nil,'unexpected Gauntlet native shot or ammunition delta' end
    proof='; physical_ads=true; ads_context='..w.ads_context..'; ammo='..ammo_before..'->'..ammo_after
   elseif w.ammo_special then
    local cost=f.template.actions[event.action].ammunition_usage
    local ammo_after=f.Ammo.current_ammo_in_clips(f.slot)
    if not special_at_start or not cost or ammo_after~=ammo_before-cost or f.shots()-before~=1 then
     return nil,'ammo-gated shell did not settle with its matching native receipt and cost'
    end
    proof='; ammo_gated_special=true; ammo='..ammo_before..'->'..ammo_after
   end
   return {event=event,receipt=receipt,terminal=terminal,shots=f.shots()-before,front=true,proof=proof}
  end
 end
 local diagnostic=''
 if plasma or staff then
  local rear,reason=w:rear()
  local p=w.s._weapon_aim_profile(f.player)
  local actions={}
  for j=first+1,#f.started do
   local e=f.started[j]
   actions[#actions+1]=e.action..':'..tostring(e.raw)..':'..e.t
  end
  diagnostic='; angle_error='..w:error(unit)..'; rays='..w.rays..'; queries='..w.queries
   ..'; rear='..tostring(rear and rear.hit_zone)..'; rear_reason='..tostring(reason)
   ..'; profile='..tostring(p and p.mode_key)..'; scans='..tostring(w.mod._stats.scans)
   ..'; primary_ack='..(plasma or staff).primary_ack..'; actions='..table.concat(actions,',')
   ..'; receipt='..tostring(receipt and receipt.action)..'; charge='..tostring(charge_event and charge_event.action)
 end
 return nil,'camera transaction incomplete; front='..tostring(front)..'; action='..tostring(event and event.action)..'; ack='..tostring(ack)..'; terminal='..tostring(terminal and terminal.reason)..'; shots='..(f.shots()-before)..'; template='..f.template.name..diagnostic
end
local function prepare_ranged_camera(deg,name)
 local ammo_special=name=='shotgun_p2_m3'
 local scope=ammo_special and 'reload_lifecycle' or nil
 local w=real_native_camera_world(deg,name,scope);local f=w.native
 local support=loadmod('SmartAiming','ResponsiveTrigger').supports
 w.ammo_special=ammo_special
 w.camera_physical={}
 if name=='ogryn_gauntlet_p1_m1' then
  w.camera_physical.action_two_hold=true
  w.buttons=w.camera_physical
  f:set_disabled(true)
  local NativeInput=loadmod('SmartAiming','SmartAimingNativeInput')
  local aim_context,ready
  for _=1,90 do
   local _,final=f:registered_tick(w.camera_physical,assert(w.input_callback))
   local action=f.template.actions[f.wa.current_action_name]
   if f.alt.is_active and final.action_two_hold and action and action.kind=='aim' then
    aim_context=f.wa.action_context_id
   end
   local profile=w.s._weapon_aim_profile(f.player)
   local validate=NativeInput.live_validator(f.template,f.wa,f.ext,f.player,f.now())
   if aim_context and f.alt.is_active and final.action_two_hold and support(profile)
     and profile.damage_action_name=='action_shoot_zoomed'
     and NativeInput.fire_route(f.template,f.wa.current_action_name,profile.damage_action_name,validate) then
    ready=true
    break
   end
  end
  if not ready then return nil,'native Gauntlet ADS is unavailable for the camera pipeline' end
  w.ads_context=aim_context
  f:set_disabled(false)
 end
 local profile=w.s._weapon_aim_profile(f.player)
 if name:match('^lasgun_p2_') then
  local NativeInput=loadmod('SmartAiming','SmartAimingNativeInput')
  local valid=NativeInput.live_validator(f.template,f.wa,f.ext,f.player,f.now())
  if not profile or not NativeInput.charge_route(f.template,f.wa.current_action_name,false,valid) then
   return nil,'native Helbore charge root unavailable for the camera pipeline'
  end
  w.charge_runtime=assert(f.mod._ranged_lifecycle146)
 elseif name:match('^plasmagun_') then
  local NativeInput=loadmod('SmartAiming','SmartAimingNativeInput')
  local legal=NativeInput.live_validator(f.template,f.wa,f.ext,f.player,f.now())
  if not legal('shoot_charge','action_one_pressed','action_charge_direct') then
   return nil,'native Plasma quick-charge root unavailable for the camera pipeline'
  end
  w.plasma_runtime=f:controller()
 elseif name:match('^forcestaff_') then
  if not profile or not profile.damage_action then return nil,'native Staff primary profile unavailable' end
  w.staff_runtime=f:controller()
 elseif not profile or not support(profile) then return nil,'native profile requires a different controller/ADS setup' end
 return w
end
local function ranged_camera_side_rear(name)
 local sides={}
 for _,deg in ipairs({90,180}) do
  local w,why=prepare_ranged_camera(deg,name);if not w then return nil,why end
  if w.ads_context then
   local f=w.native
   local starts=#f.started
   local quiet=true
   for _=1,24 do
    w.time=f.now()
    w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
    local _,final=f:registered_tick(w.camera_physical,w.input_callback)
    quiet=quiet and final.action_two_hold and not final.action_one_pressed and not final.action_one_hold
   end
   local allowed,reason=w.mod._rear360_permission146(f.now())
   local stayed=math.abs(w:error(w.camera_target)-deg)<.0001 and not w.mod._target
   if allowed or reason~='manual-attack-input' or not stayed or not quiet or #f.started~=starts or f.shots()~=0 then
    return false,'physical ADS rear restriction failed; angle='..deg..'; permission='..tostring(reason)
   end
   sides[#sides+1]='angle='..deg..'; rear_permission='..reason..'; physical_ads=true; camera_unchanged=true; offensive_starts=0'
  else
   local actual,reason=ranged_camera_transaction(w,w.camera_target,w.camera_physical)
   if not actual then return nil,'angle='..deg..'; '..reason end
   sides[#sides+1]='angle='..deg..'; action='..actual.event.action..'; context='..actual.event.context..'; shots='..actual.shots..'; terminal='..actual.terminal.reason..'; rays='..w.rays..actual.proof
  end
 end
 if name=='ogryn_gauntlet_p1_m1' then return nil,table.concat(sides,'; ')..'; automatic_rear_offense=NOT_EXECUTED' end
 return true,table.concat(sides,'; ')..'; exact_front_and_ack_both=true; template='..name
end
local function ranged_camera_target_switch(name,retain_only)
 local angle=name=='ogryn_gauntlet_p1_m1' and 0 or 135
 local w,why=prepare_ranged_camera(angle,name);if not w then return nil,why end
 local old=w.camera_target;local new,was_pending,original_context,owner_state
 local controller=w.charge_runtime or w.trigger
 local old_target_at_ack,prior_transfers
 local first,reason=ranged_camera_transaction(w,old,w.camera_physical,function(p,e)
  original_context=e.context;was_pending=controller.pending==p
  old_target_at_ack=p.target==old or p.target_unit==old
  prior_transfers=w.trigger.stats.continuous_target_switch or 0
  if w.native.wa.action_context_id~=e.context or w.native.wa.start_t~=e.t or w.native.wa.current_action_name~=e.action then return end
  owner_state=was_pending and 'PENDING' or controller.pending==nil and 'SETTLED' or 'CHANGED'
  local origin,forward=w.s._hook_camera()
  local second_distance=w.staff_runtime and 2.4 or 1.3
  new=w:add('second_controlled_candidate',0,second_distance)
  w.positions[new]=origin+forward*second_distance
  if not retain_only then w.blocked[old]=true end
 end)
 if not first then return nil,reason end
 if not new or not owner_state or owner_state=='CHANGED' or retain_only and not was_pending then return nil,'no active exact camera transaction at candidate change' end
 if not old_target_at_ack then return nil,'original owner was not acknowledged' end
 local transferred=first.receipt.target==new or first.receipt.target_unit==new
 if transferred then
  local legal=not retain_only and first.receipt.mode=='auto' and first.receipt.native_seen
   and (w.trigger.stats.continuous_target_switch or 0)>prior_transfers
   and first.event.context==original_context and first.terminal.context==original_context
  if not legal then return nil,'unverified transfer of the original receipt' end
 elseif first.receipt.target~=old and first.receipt.target_unit~=old then
  return nil,'original receipt has an unexpected target'
 end
 if retain_only then return true,'original_context='..original_context..'; original_receipt_retained=true; competitor_observed=true; terminal='..first.terminal.reason..'; exact_native_ack=true; rays='..w.rays end
 w.native:set_disabled(false)
 local second,why2=ranged_camera_transaction(w,new,w.camera_physical,nil,original_context)
 if not second then return nil,why2 end
 return first.receipt~=second.receipt and first.event.context~=second.event.context and w.alive[old] and w.blocked[old] and w.rays>0,
  'old_context='..first.event.context..'; owner_at_change='..owner_state..'; old_terminal='..first.terminal.reason..'; legal_continuous_transfer='..tostring(transferred)..'; new_context='..second.event.context..'; new_terminal='..second.terminal.reason..'; actual_new_target=true; previous_target_alive=true; exact_native_ack_both=true; rays='..w.rays..first.proof..second.proof
end
local function camera_adverse(kind,scenario,name)
 local melee=kind=='melee'
 local function create(deg)return melee and real_native_melee_camera_world(deg,name) or real_native_camera_world(deg,name) end
 local function pipeline(w,deg)if melee then return native_camera_melee(deg,60,w) end;return native_camera_ranged(deg,60,w) end
 local w=create(135);local f=melee and w.melee_native or w.native
 local function frame(phys)
  w.time=f.now();w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  if melee then f.step(phys) else f:registered_tick(phys or {},assert(w.input_callback)) end
 end
 local first=w.camera_target
 if melee and scenario=='existing_commitment' then
  local competitor,request,identity,stable,frames=nil,nil,nil,true,0
  w.on_melee_commit=function(r,status,selected,event)
   local selected_unit=selected.context.status.unit
   local lock=f.core._smart_melee_charge_lock
   request=r
   local native_context=f.wa.action_context_id
   local native_start=f.wa.start_t
   identity=selected_unit==first and status.geometry22=='A' and lock
    and lock.request21==request and lock.target19==first and lock.plan==selected
    and request.owner_unit21==f.player and request.template_ref==f.template
    and request.slot21==f.ws.slot and request.source_generation22==status.source_generation22
    and selected.plan_generation22~=nil and request.epoch146==f.core._intent_epoch
    and request.clock_generation21==f.e.clock and request.simulation_generation21==f.e.simulation
    and native_context~=r.pre_context21 and native_start==event.t
   local _,forward=w.s._hook_camera()
   competitor=w:add('competing_front_target',20,0.94)
   w.positions[competitor]=forward*.94+vec(.16,0,0)
   f.e.fixture_hp={[competitor]=350}
  end
  w.observe_melee_commit=function(m)
   if not request then return end
   local action=m.template.actions[m.wa.current_action_name]
   local lock=m.core._smart_melee_charge_lock
   if action and action.kind=='windup' then
    frames=frames+1
    stable=stable and lock~=nil and lock.request21==request and lock.target19==first
    local aim=w.mod._melee_close360_identity14624
    stable=stable and (not aim or aim.unit~=competitor)
   end
  end
  local ok,why=pipeline(w,135)
  return ok and identity==true and stable and frames>0 and competitor~=nil,
   why..'; competitor_observed='..tostring(competitor~=nil)
    ..'; owned_windup_frames='..frames..'; retained='..tostring(stable)..'; receipt='..tostring(request and request.request_id21)
    ..'; committed_identity='..tostring(identity)
 end
 if scenario=='closer_side' or scenario=='closer_rear' or scenario=='candidate_permutation' or scenario=='precommit_retarget' then
  -- A second independently observed native-scene unit, not an assigned target.
  local deg=scenario=='closer_side' and 90 or scenario=='closer_rear' and 180 or -135
  if scenario=='precommit_retarget' then
   for _=1,3 do frame() end
   assert(#f.started==0,'already committed')
   local prev=w.mod._melee_close360_identity14624
   assert(prev and prev.unit==first,'prior selected rotation identity absent')
  end
  local near=w:add('second_controlled_unit',deg,melee and 1.05 or 1.25)
  if scenario=='precommit_retarget' then
   local origin,forward=w.s._hook_camera();w.positions[near]=origin+forward*1.05
   -- Previous unit remains alive but is no longer within native reach.
   w.positions[first]=w.positions[first]*3
  end
  if melee then f.e.fixture_hp={[near]=350} end
  if scenario=='candidate_permutation' then w.units[1],w.units[2]=w.units[2],w.units[1] end
  w.camera_target=near -- expected identity for assertions only
  local ok,why=pipeline(w,deg)
  return ok,why..'; alternative_target=true; previous_target_alive='..tostring(w.alive[first])
 end
 local original=w.positions[first]
 local moved=false
 if scenario=='ray_loss' or scenario=='target_death' then
  local yaw=w.orientation._orientation.yaw
  for _=1,4 do frame() end
  moved=w.orientation._orientation.yaw~=yaw
  if #f.started>0 or not moved then return false,'precondition rear rotation before first admission absent' end
 end
 if scenario=='occlusion' or scenario=='ray_loss' then w.blocked[first]=true
 elseif scenario=='reach_rejection' then
  if melee then
   local envelope=assert(f.core.smartmelee_close_sensor_envelope14624(f.now()),'native reach envelope unavailable')
   local outside=envelope.reach+math.min(.3,(envelope.detect_reach-envelope.reach)*.5)
   assert(outside>envelope.reach and outside<envelope.detect_reach,'no controlled reach shell')
   w.positions[first]=vec(0,outside,0)
   w.reach_witness={distance=outside,reach=envelope.reach,detect=envelope.detect_reach}
  else w.positions[first]=vec(-30,30,0)end
 elseif scenario=='target_death' then w.alive[first]=false
 elseif scenario=='ui_focus' then Managers.ui={using_input=function()return true end}
 elseif scenario=='manual_mouse' then
  -- Apply actual observed physical orientation changes, never desired yaw.
 else error('unsupported camera scenario '..scenario)end
 local yaw=w.orientation._orientation.yaw;local actual_movement=false
 for i=1,60 do
  if scenario=='manual_mouse' then w.orientation._orientation.yaw=(i%2==0 and 1 or -1)*.35 end
  local pre=w.orientation._orientation.yaw
  frame();actual_movement=actual_movement or pre~=w.orientation._orientation.yaw
 end
 local denied=#f.started==0 and (melee and not f.core._smart_melee_request21 or not melee and not w.trigger.pending)
 if scenario=='ui_focus' or scenario=='manual_mouse' then denied=denied and not actual_movement end
 if melee and scenario=='reach_rejection' then denied=denied and w.queries>0 and w.reach_witness.distance>w.reach_witness.reach and w.reach_witness.distance<w.reach_witness.detect end
 -- Separate positive control with the same actual pipeline; no resurrection
 -- or replay of a dead target or a stale accepted request.
 local positive=create(135);local ok,why=pipeline(positive,135)
 return denied and ok,'scenario='..scenario..'; no_native_start='..tostring(denied)..'; moved_before_loss='..tostring(moved)..'; moved_during_veto='..tostring(actual_movement)..'; rays='..w.rays..'; queries='..w.queries..'; reach='..tostring(w.reach_witness and w.reach_witness.reach)..'; distance='..tostring(w.reach_witness and w.reach_witness.distance)..'; detect='..tostring(w.reach_witness and w.reach_witness.detect)..'; positive_control='..tostring(ok)..'; '..why
end
for _,kind in ipairs({'melee','ranged'})do
 for _,sc in ipairs({'occlusion','closer_side','closer_rear','reach_rejection','candidate_permutation','ray_loss','target_death','manual_mouse','ui_focus'})do
  run(kind..'_full_native_camera_'..sc,function()return camera_adverse(kind,sc)end)
 end
end
local melee_registry=assert(loadfile(hroot..'/native_template_registry.lua'))()
local melee_names={};for name,entry in pairs(melee_registry)do if entry.classification=='PLAYER_MELEE' then melee_names[#melee_names+1]=name end end;table.sort(melee_names)
for _,name in ipairs(melee_names)do
 for _,sc in ipairs({'target_change','side_target','rear_target','reach_rejection'})do
  run('native_matrix_melee_'..name..'_'..sc,function()
   if sc=='target_change' then return camera_adverse('melee','precommit_retarget',name) end
   if sc=='reach_rejection' then return camera_adverse('melee',sc,name) end
   local deg=sc=='side_target' and 90 or 180
   return native_camera_melee(deg,60,real_native_melee_camera_world(deg,name))
  end)
 end
end
local ranged_names={}
for name,entry in pairs(melee_registry)do if (entry.slot=='slot_secondary' and entry.classification=='PLAYER_RANGED' or name=='needlepistol_p1_m3') then ranged_names[#ranged_names+1]=name end end
table.sort(ranged_names)
for _,name in ipairs(ranged_names)do
 run('native_matrix_ranged_'..name..'_side_rear',function()return ranged_camera_side_rear(name)end,true)
 run('native_matrix_ranged_'..name..'_target_switch',function()return ranged_camera_target_switch(name,false)end,true)
end
run('ranged_full_native_camera_existing_commitment',function()return ranged_camera_target_switch('autogun_p1_m1',true)end,true)
run('ranged_full_native_camera_weapon_switch',function()
 local name='forcestaff_p3_m1'
 local w,why=prepare_ranged_camera(135,name)
 if not w then return nil,why end
 local f=w.native
 local equipment=assert(f.equipment)
 local target=w.camera_target
 w.mod._wield_guard85=loadmod('SmartAiming','SmartAimingWeaponSwitch').new()
 w.s._weapon_is_ranged=function()return f.wa.slot_name=='slot_secondary'end
 f.set_primary_opportunity()
 local function tick(phys)
  w.buttons=phys or {}
  w.time=f.now()
  w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  return f:registered_tick(w.buttons,assert(w.input_callback))
 end
 local yaw=w.orientation._orientation.yaw
 local old_target
 for _=1,12 do
  tick()
  if w.mod._target and w.mod._target.unit==target and w.orientation._orientation.yaw~=yaw then
   old_target=w.mod._target;break
  end
 end
 if not old_target or #f.started~=0 then return nil,'pending rear camera turn before weapon input unavailable' end
 local quiet=true
 local function no_primary(raw)
  return not raw.action_one_pressed and not raw.action_one_hold and not raw.action_one_release
    and not raw.action_two_hold
 end
 local function switch(from,to)
  local before=#equipment.starts
  local _,physical=tick({quick_wield=true})
  if not physical.quick_wield or not no_primary(physical) then return nil end
  local uw,wi
  for _=1,180 do
   local _,raw=tick()
   quiet=quiet and no_primary(raw)
   local a,b=equipment.starts[before+1],equipment.starts[before+2]
   if a and a.name=='action_unwield' and a.input=='quick_wield' and a.slot==from then uw=a end
   if b and b.name=='action_wield' and b.slot==to then wi=b end
   if uw and wi and uw.context~=wi.context and f.wa.slot_name==to
       and equipment.inventory.wielded_slot==to and f.wa.template_name==wi.template
       and f.wa.current_action_name=='none' and not w.staff_runtime.owner then
    local old_end,new_end
    for _,event in ipairs(equipment.ends) do
     if event.context==uw.context and event.name==uw.name and event.reason=='unwield' then old_end=event end
     if event.context==wi.context and event.name==wi.name and event.reason=='action_complete' then new_end=event end
    end
    if old_end and new_end and old_end.t<=wi.t then return wi,new_end end
   end
  end
 end
 w.blocked[target]=true
 local primary=switch('slot_secondary','slot_primary')
 local returned,returned_end=switch('slot_primary','slot_secondary')
 local released=not w.mod._target or w.mod._target~=old_target
 if not primary or not returned or primary.context==returned.context or returned.template~=name
    or not quiet or not released or #equipment.starts~=4 or f.shots()~=0 then
  return false,'native quick wield, original camera owner retirement or primary silence not observed'
 end
 w.blocked[target]=false
 local next,detail=ranged_camera_transaction(w,target,{},nil,returned.context)
 if not next then return nil,detail end
 return next.event.t>=returned_end.t and next.event.context~=primary.context,
  'physical_quick_wield=true; old_camera_target_retired=true; no_stale_primary=true'
   ..'; primary_context='..primary.context..'; return_context='..returned.context
   ..'; next_native_context='..next.event.context..'; next_terminal='..next.terminal.reason..next.proof
end,true)
run('melee_full_native_camera_existing_commitment',function()return camera_adverse('melee','existing_commitment')end)
run('melee_full_native_camera_weapon_switch',function()
 local w=real_native_melee_camera_world(135,'combataxe_p1_m3','real_camera_equipment')
 local m=w.melee_native
 local function tick(phys)
  w.time=m.now()
  w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  m.step(phys)
 end
 local owner
 for _=1,360 do
  tick()
  local lock=m.core._smart_melee_charge_lock
  local witness=lock and lock.native_witness138
  if witness and witness.context==m.wa.action_context_id and witness.start==m.wa.start_t
     and lock.target19==w.camera_target and w.mod._melee_close360_identity14624
     and w.mod._melee_close360_identity14624.unit==w.camera_target then owner=lock.request21;break end
 end
 if not owner then return nil,'exact camera-owned native windup was unavailable' end
 local admitted,context
 for _=1,160 do
  local action=m.template.actions[m.wa.current_action_name]
  if action and action.kind=='sweep' and m.ext:action_input_is_currently_valid('weapon_action','wield','wield_2',m.now()+1/60) then
   admitted=true;context=m.wa.action_context_id;break
  end
  tick()
 end
 if not admitted then return nil,'native sweep wield window unavailable' end
 tick({wield_2=true})
 local physical=m.final_input('wield_2')==true
 local quiet=true
 local equip=m.equipment
 for _=1,240 do
  tick()
  quiet=quiet and not m.final_input('action_one_pressed') and not m.final_input('action_one_hold')
   and not m.final_input('action_one_release')
  if equip.finished and m.wa.current_action_name=='none' then break end
 end
 local unwield=m.native_actions.starts.action_unwield
 local settled=m.native_actions.finishes.action_unwield
 local wield=equip.started
 local camera_released=w.mod._melee_close360_identity14624==nil and m.core._smart_melee_charge_lock==nil
 return physical and quiet and camera_released and unwield and unwield.input=='wield_2'
  and settled and settled.reason=='unwield' and wield and wield.context~=context and wield.context~=unwield.context
  and equip.finished and equip.finished.reason=='action_complete' and m.wa.current_action_name=='none'
  and m.wa.slot_name=='slot_secondary' and m.wa.template_name==equip.template.name,
  'old_receipt='..owner.request_id21..'; old_context='..context..'; physical_wield='..tostring(physical)
  ..'; unwield_terminal='..tostring(settled and settled.reason)..'; new_context='..tostring(wield and wield.context)
  ..'; new_slot='..tostring(m.wa.slot_name)..'; new_template='..tostring(m.wa.template_name)
  ..'; wield_terminal='..tostring(equip.finished and equip.finished.reason)
  ..'; camera_released='..tostring(camera_released)..'; no_stale_primary='..tostring(quiet)
  ..'; visual='..table.concat(equip.transitions,',')
end,true)
run('melee_full_native_camera_defense_owner',function()
 local w=real_native_melee_camera_world(135,'combataxe_p1_m3','real_camera_guard')
 local m=w.melee_native
 local function finish_frame(tti,new_attack)
  w.time=m.now()
  w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  m.step(nil,tti,new_attack)
 end
 local initial_yaw=w.orientation._orientation.yaw
 finish_frame()
 if initial_yaw==w.orientation._orientation.yaw or not w.mod._melee_close360_identity14624 or #m.started~=0 then
  return nil,'prior camera rotation before native admission unavailable'
 end
 finish_frame(.15,true)
 local guard
 for frame=1,10 do
  finish_frame(math.max(.01,.15-frame/60))
  local witness=m.core._sms_native_block_witness146
  local current=m.template.actions[m.wa.current_action_name]
  if witness and witness.native_started and witness.provenance_verified146 and current and current.kind=='block' then
   guard={action=m.wa.current_action_name,id=m.wa.action_context_id,start=m.wa.start_t,request=witness.request_id146}
   break
  end
 end
 if not guard then
  return nil,'native defense did not acquire the action; active='..m.wa.current_action_name
 end
 local yaw=w.orientation._orientation.yaw
 local quiet,terminal,frames=true,nil,0
 for _=1,180 do
  local owned=m.native_actions.block.is_blocking==true and m.wa.action_context_id==guard.id
  finish_frame()
  if owned then
   frames=frames+1
   quiet=quiet and w.orientation._orientation.yaw==yaw and not m.final_input('action_one_pressed')
    and not m.final_input('action_one_hold')
  end
  terminal=m.native_actions.finishes[guard.action]
  if terminal and m.wa.current_action_name=='none' and not m.core._sd_block_watch then break end
 end
 if not terminal or terminal.context~=guard.id or terminal.start~=guard.start
    or m.core._sd_block_watch or not quiet or frames==0 then
  return false,'native guard settlement or camera yield not verified; guard_frames='..frames..'; quiet='..tostring(quiet)
 end
 local old=w.camera_target
 w.blocked[old]=true
 local origin,forward=w.s._hook_camera()
 local next_target=w:add('after_guard_target',0,1.05)
 w.positions[next_target]=origin+forward*1.05
 w.camera_target=next_target
 local offensive_context
 w.on_melee_commit=function()offensive_context=m.wa.action_context_id end
 local control,detail=native_camera_melee(0,60,w)
 return control and offensive_context~=nil and offensive_context~=guard.id,
  'defense_request='..guard.request..'; guard_context='..guard.id..'; guard_frames='..frames
  ..'; native_guard_terminal='..terminal.reason..'; camera_yield=true; no_stale_primary=true'
  ..'; subsequent_offensive_context='..tostring(offensive_context)..'; '..detail
end,true)
run('common_target_owner_committed_retention',function()return camera_adverse('melee','existing_commitment')end)
run('common_target_owner_exact_generation',function()return native_camera_melee(135,60)end)
run('common_target_owner_precommit_retarget',function()return camera_adverse('melee','precommit_retarget')end)
run('common_target_owner_native_terminal',function()return native_camera_melee(-135,144)end)
run('common_target_owner_manual_yield',function()return camera_adverse('melee','manual_mouse')end)
run('common_target_owner_geometry_rejection',function()return camera_adverse('melee','reach_rejection')end)
for _,fps in ipairs({20,30,60,120,144,240}) do
 for _,deg in ipairs({0,30,-30,54,-54,55,-55,56,-56,60,-60,90,-90,135,-135,179,-179,180}) do
  run('ranged_full_native_camera_'..fps..'_'..deg,function()return native_camera_ranged(deg,fps)end)
  run('melee_full_native_camera_'..fps..'_'..deg,function()return native_camera_melee(deg,fps)end)
 end
end
