-- Additional requested benchmarks, using the exact production fixture source.
-- Controlled Lua/C++ boundaries; not LIVE performance. No audit during timing.
local name=arg[4]
-- Optional controlled equal-work measurement: actual planner, separately
-- instrumented virtual budget clock; the real CPU timer remains unmodified.
-- Never include these results in the 340 production-deadline measurements.
if name=='__equal_work__' then
 local selected=assert(arg[5])
 local allowed={bench_full_build_plan=true,bench_full_special_build_plan=true,bench_full_update_plan=true,bench_native_decision_plan=true}
 assert(allowed[selected],'wrong equal-work scope')
 local file=assert(io.open(arg[2]..'/test143.lua','rb'));local code=file:read('*a');file:close()
 local anchor="    elseif mode:find('real_bench_',1,true)==1 then\n"
 local at=assert(code:find(anchor,1,true));local ending=at+#anchor-1
 local injected=[==[
     -- Controlled clock progression, NOT the production elapsed CPU clock.
     _G.SF_EQUAL_CLOCK_READS14=0
     e.s.os=setmetatable({clock=function()
       _G.SF_EQUAL_CLOCK_READS14=_G.SF_EQUAL_CLOCK_READS14+1
       return _G.SF_EQUAL_CLOCK_READS14*0.000001
     end},{__index=os})
]==]
 code=code:sub(1,ending)..injected..code:sub(ending+1)
 arg[4]=selected;arg[5]=nil
 assert(load(code,'@controlled_equal_work_14','t',_G))()
 print('CONTROLLED_EQUAL_WORK|'..selected..'|clock_step_s=0.000001; clock_reads='..tostring(_G.SF_EQUAL_CLOCK_READS14)..'; measured_cpu=REAL_PROCESS_CPU; production_deadline_measurement=false')
 return
end
-- Benchmarks of actual planner functions / exact key construction regions.
-- The line hook instrumentation is reported separately from uninstrumented timing.
if name=='runtime_special_state' or name=='moveset_signature' or name=='defense_key' or name=='state_key' then
 local f=assert(io.open(arg[2]..'/test143.lua','rb'));local code=f:read('*a');f:close()
 local needle="    elseif mode:find('real_bench_',1,true)==1 then"
 local addition=[==[
    elseif mode:find('real_scope_',1,true)==1 then
     local scope=mode:sub(12);local n=1000;local warmup=100;local verified=0
     local op
     if scope=='runtime_special_state' then
      op=function()local v=sms.runtime_special_state(e.ws);return type(v)=='table' and type(v.ready)=='boolean' end
     elseif scope=='moveset_signature' then
      op=function()local sig,count=sms.runtime_moveset_signature(e.ws);return type(sig)=='string' and type(count)=='number' end
     else
      set_incoming(true)
      local path=root..'/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua'
      local start_line,end_line,state_line
      local f=assert(io.open(path));local i=0
      for line in f:lines() do
       i=i+1
       if line:find("local defense_key=",1,true) then start_line=i end
       if line:find('local state_key = table.concat',1,true) then state_line=i end
       if state_line and not end_line and line:match('^        if transonic then') then end_line=i end
      end;f:close();assert(start_line and state_line and end_line)
      if scope=='defense_key' then end_line=state_line else start_line=state_line end
      -- Time the exact production region, including key field construction.
      -- Debug line hook overhead is included; this is instrumented scope timing.
      local entered,finished,elapsed,max_call=0,0,0,0
      local ts
      local function hook(_,line)
       if line~=start_line and line~=end_line then return end
       local info=debug.getinfo(2,'S')
       if not info or not info.source:find('SmartMeleePlanLifecycle.lua',1,true) then return end
       if line==start_line then if not ts then entered=entered+1;ts=os.clock() end
       elseif ts then local d=os.clock()-ts;elapsed=elapsed+d;max_call=math.max(max_call,d);finished=finished+1;ts=nil end
      end
      for _=1,warmup do cached() end
      collectgarbage('collect');debug.sethook(hook,'l')
      local ok,err=pcall(function()for _=1,n do cached() end end)
      debug.sethook();assert(ok,err);assert(entered==n and finished==n,'scope samples incomplete')
      return true,string.format('iterations=%d; verified=%d; cpu_s=%.9f; max_call_ms=%.6f; warmup=%d; scope=instrumented_production_region',n,finished,elapsed,max_call*1000,warmup)
     end
     for _=1,warmup do op() end
     local ok,detail=timed(function()if op() then verified=verified+1 end end,n,function()return verified end)
     return ok,detail..'; warmup='..warmup..'; scope=production_function'
]==]
 local pos=assert(code:find(needle,1,true));code=code:sub(1,pos-1)..addition..code:sub(pos)
 local dispatch=assert(code:find("\nif arg[4]=='__order__' then",1,true));code=code:sub(1,dispatch-1).."\nrun('"..name.."',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_scope_"..name.."')end)\n"..code:sub(dispatch)
 assert(load(code,'@planner_fixture_bench','t',_G))();return
end
local f=assert(io.open(arg[2]..'/test_production143.lua','rb'));local code=f:read('*a');f:close()
arg[4]='__benchmark_no_test__';_G.SF_BENCH_SCOPE=name
local addition=[==[
local scope=SF_BENCH_SCOPE
local function runbench(setup,op,expected,n,warmup)
 local w=setup()
 for i=1,warmup do op(w,i) end
 w=setup();local count=0;local t0=os.clock();local max_call=0;local rays0=w.rays or 0
 for i=1,n do local a=os.clock();local result=op(w,i);local delta=os.clock()-a;max_call=math.max(max_call,delta);if expected(result,w,i) then count=count+1 end end
 local cpu=os.clock()-t0
 print(scope..'|PASS|iterations='..n..'; verified='..count..'; cpu_s='..string.format('%.9f',cpu)..'; max_call_ms='..string.format('%.6f',max_call*1000)..'; warmup='..warmup..'; rays='..((w.rays or 0)-rays0)..'; scope=controlled_production_function')
end
if scope=='full_ranged_camera_callback' then
 -- Each episode has its own real native ActionHandler and orientation state;
 -- setup is excluded, and different verified work is reported, not normalized.
 local warm=real_native_camera_world(135);native_camera_ranged(135,60,warm)
 local elapsed,maxcall,verified,callbacks,rays,starts,shots,terminals,queries,cache=0,0,0,0,0,0,0,0,0,0
 local n=5
 for i=1,n do
  local w=real_native_camera_world(135);local before=os.clock();local ok,why=native_camera_ranged(135,60,w);local duration=os.clock()-before
  elapsed=elapsed+duration;maxcall=math.max(maxcall,duration);if ok then verified=verified+1 end
  callbacks=callbacks+(w.mod._stats.hook_calls or 0);rays=rays+w.rays;queries=queries+w.queries;cache=cache+(w.mod._stats.scan_throttled or 0)
  starts=starts+#w.native.started;shots=shots+w.native.shots();if w.native.wa.current_action_name=='none' and not w.trigger.pending then terminals=terminals+1 end
  print('CAMERA_EPISODE|'..i..'|'..tostring(ok)..'|'..why)
 end
 print(scope..'|PASS|iterations='..n..'; verified='..verified..'; cpu_s='..string.format('%.9f',elapsed)..'; max_call_ms='..string.format('%.6f',maxcall*1000)..'; warmup=1; callbacks='..callbacks..'; rays='..rays..'; candidate_queries='..queries..'; cache_reuse='..cache..'; native_actions='..starts..'; native_shots='..shots..'; terminals='..terminals..'; scope=registered_orientation_and_actual_input_native_scheduler; full_core_handoff='..(verified==n and 'PASS_CONTROLLED_SINGLE_TEMPLATE' or 'PARTIAL'))
elseif scope=='full_melee_camera_callback' then
 local warm=real_native_melee_camera_world(135);native_camera_melee(135,60,warm)
 local elapsed,maxcall,verified,callbacks,rays,starts,windows,terminals,queries,cache=0,0,0,0,0,0,0,0,0,0
 local n=5
 for i=1,n do
  local w=real_native_melee_camera_world(135);local before=os.clock();local ok,why=native_camera_melee(135,60,w);local duration=os.clock()-before
  elapsed=elapsed+duration;maxcall=math.max(maxcall,duration);if ok then verified=verified+1;terminals=terminals+1 end
  callbacks=callbacks+(w.mod._stats.hook_calls or 0);rays=rays+w.rays;queries=queries+w.queries;cache=cache+(w.melee_native.core._smart_melee_plan_cache_hits135 or 0)
  starts=starts+#w.melee_native.started;local count=w.melee_native.observed();windows=windows+count
  print('CAMERA_EPISODE|'..i..'|'..tostring(ok)..'|'..why)
 end
 print(scope..'|PASS|iterations='..n..'; verified='..verified..'; cpu_s='..string.format('%.9f',elapsed)..'; max_call_ms='..string.format('%.6f',maxcall*1000)..'; warmup=1; callbacks='..callbacks..'; rays='..rays..'; candidate_queries='..queries..'; cache_reuse='..cache..'; native_actions='..starts..'; completed_windows='..windows..'; terminals='..terminals..'; scope=registered_orientation_actual_planner_input_native_scheduler; full_core_handoff='..(verified==n and 'PASS_CONTROLLED_SINGLE_TEMPLATE' or 'PARTIAL'))
elseif scope=='local_broadphase' then
 runbench(function()local w=world();for i=1,64 do w:add('candidate'..i,i*11,1+(i%8)*.5)end;return w end,
 function(w)return #w.s._nearby_enemy_units146(w.player,5,w.positions[w.player],true)end,function(n)return n==64 end,1000,100)
elseif scope=='root_candidate_collection' then
 runbench(function()local w=world();w.mod._root_scratch={};w.mod._enemy_hostile_scratch={};w.s.CFG.ENEMY_ROOT_Z=0;w.s.CLOSE_BURSTER_NAMES={};w.s.Breed={is_minion=function(b)return b and b.name=='fixture_enemy' end};for i=1,32 do w:add('root'..i,(i-16)*2,2+(i%6)*.3)end;return w end,
 function(w)local p,f=w.s._hook_camera();return #w.s._collect_root_candidates(p,f,60*RAD,5,w.player,nil,16,nil,false,nil,nil,nil,nil,true)end,function(n)return n==16 end,1000,100)
elseif scope=='rear_candidate_revalidation' then
 runbench(function()local w=world();w.rear_unit=w:add('rear',120,2);return w end,
 function(w)local p,f=w.s._hook_camera();local c=w.mod._rear360_revalidate146(p,f,w.time,w.rear_unit);return c and c.unit==w.rear_unit end,function(x)return x==true end,1000,100)
elseif scope=='native_shot_observation' then
 runbench(function()local w=fire_world();local s=w.s;w.mod._stats.fire={};w.mod._fire_ledger={};w.mod._objectives={};s.FIRE_MANUAL_ACTIONS={};local old=ScriptUnit.has_extension;ScriptUnit.has_extension=function(u,k)if u==w.player and k=='unit_data_system' then return {read_component=function(_,n)if n=='weapon_action' then return w.action elseif n=='action_shoot' then return w.shoot elseif n=='slot_secondary' then return w.slot end end}end;return old(u,k)end;w.core.smart_api=nil;loadmod('SmartAiming','SmartAimingTrackingAndFire')(s);return w end,
 function(w,i)local before=w.s._shot_snapshot(w.player);w.shoot.fire_last_t=w.time;w.time=w.time+.05;w.mod._fire_observation={player_unit=w.player,target_unit=w.fire_target,template_name=w.action.template_name,objective=false,before=before,deadline=w.time+1,live_mode={family='hitscan',cadence='single',prediction=false}};w.s._observe_shot(w.time,w.service);return w.mod._fire_observation==nil end,function(x,w)return x and (w.mod._stats.fire.shot_observed or 0)>0 end,1000,100)
elseif scope=='geometry_rebind' then
 runbench(function()
  local w=world();local ws,item,choose=frontier143(w);local u=w:add('contact',0,1.3)
  local status=assert(choose({item(u,1.3)}));local prior=get_mod
  get_mod=function(name)if name=='SmartAiming' then return w.mod end;return prior(name)end
  w.ws,w.status,w.unit=ws,status,u;return w
 end,function(w,i)
  local status=w.core._sms.bind_primary_action_next22(w.status,w.ws,{unit=w.player},w.time,w.template.actions.sweep,'sweep',i)
  return status and status.geometry22=='A' and status.unit==w.unit and status.plan_generation22==i
 end,function(x)return x==true end,2000,100)
elseif scope=='candidate_ranking' then
 runbench(function()local w=world();w.c={error=30*RAD,distance=2,in_range=true,turn360_authorized143=true};return w end,
 function(w)local tier,score=w.s._melee_rank_value14627(w.c);return tier and score end,function(x)return type(x)=='number' end,20000,1000)
elseif scope=='planning_defense_breakdown' then
 runbench(function()local mod={_sms={},_summary={},_threat_cache={}};local s=setmetatable({mod=mod,_now=function()return 10 end},{__index=_G});loadmod('SmartMelee','SmartMeleeThreatContext')(s);mod._summary.melee={unit={},last_seen_t=9.9,is_horde=true,safety_veto_proven=true,timing_confidence='exact',intersects=true,committed=true,target_me=true,tti=.6};return {mod=mod}end,
 function(w)return w.mod._sms.planning_defense142(10)end,function(x)return type(x)=='table' and x.incoming_horde==true end,10000,500)
elseif scope=='existing_native_auto_hold' then
 runbench(function()local w=fire_world();w:start();w.slot.ammo=1000;w.profile_data.resources.magazine=1000;return w end,
 function(w,i)if i%2==0 then w:shot()end;local _,p,h,r=w:tick(false,false,false);return not p and h and not r end,function(x,w)return x and w.trigger.pending and w.trigger.stats.starts==1 end,400,40)
elseif scope=='manual_conflict_arbitration' then
 runbench(function()local w=fire_world();w:start();w.slot.ammo=1000;w.profile_data.resources.magazine=1000;return w end,
 function(w,i)if i%2==0 then w:shot()end;local _,p,h,r=w:tick(true,true,false);return not p and h and not r end,function(x,w)return x and w.trigger.pending and w.trigger.stats.starts==1 end,400,40)
elseif scope=='native_ranged_readiness' then
 local function find_upvalue(f,target,seen,depth)
  if type(f)~='function' or depth>6 or seen[f] then return end;seen[f]=true
  for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n==target and type(v)=='function' then return v end;if n=='api' and type(v)=='table' then local a=find_upvalue(v.context,target,seen,depth+1);if a then return a end elseif n~='_ENV' then local a=find_upvalue(v,target,seen,depth+1);if a then return a end end end
 end
 runbench(function()local w=fire_world();local fn
 for _,v in pairs(w.trigger)do fn=find_upvalue(v,'_native_pressed_ready55',{},0);if fn then break end end
 if not fn then local mt=getmetatable(w.trigger);for _,v in pairs(type(mt)=='table' and type(mt.__index)=='table' and mt.__index or {})do fn=find_upvalue(v,'_native_pressed_ready55',{},0);if fn then break end end end
 assert(fn,'readiness closure unavailable');w.ready_fn=fn;return w end,
 function(w)local ready,raw=w.ready_fn(w.player,w.profile_data);return ready and raw=='action_one_pressed'end,function(x)return x==true end,2000,100)
else error('unsupported scope '..tostring(scope))end
]==]
assert(load(code..'\n'..addition,'@production_fixture_bench','t',_G))()
