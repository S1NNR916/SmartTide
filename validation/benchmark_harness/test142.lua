local root,native=arg[1],arg[2]
local function loadmod(module,name) return assert(loadfile(root..'/mods/'..module..'/scripts/mods/'..module..'/'..name..'.lua'))() end
local function run(name,fn)
 if (arg[4] and arg[4]~=name) or (not arg[4] and name:match("^bench_")) then return end
 local ok,result,detail=pcall(fn)
 print(name..'|'..(ok and (result==true and 'PASS' or 'FAIL') or 'ERROR')..'|'..tostring(ok and detail or result):gsub('[\r\n|]',' '))
end
settings=function(_,t)return t end
local native_inputs=assert(loadfile(native..'/input_handler_settings.lua'))()
local keys={}
for _,group in ipairs({native_inputs.actions,native_inputs.ephemeral_actions}) do for _,key in ipairs(group) do keys[#keys+1]=key end end
local function env()
 local unit,target={},{}
 local e={now=10,clock=1,simulation=1,plan_available=true,status_available=true,unit=unit,target=target}
 local mod={_active=true,_sms={},_intent_epoch=1,_physical_lmb_held=false,_physical_rmb_held=false,_smart_melee_rmb_mode=true}
 local clock={generation=function()return e.clock end,simulation_generation=function()return e.simulation end}
 mod.smart_time=clock
 mod._smart_feature_enabled=function()return true end
 mod.error=function(_,fmt,v)e.last_error=tostring(v) end
 mod.daemonhost_policy={sleeping_near=function()return false end}
 function mod:io_dofile(p)return assert(loadfile(root..'/mods/'..p..'.lua'))() end
 local hooks={};function mod:hook_safe(_,n,fn)hooks[n]=fn end
 local feature={is_enabled=function()return true end,get=function()return nil end}
 local sensor={is_enabled=feature.is_enabled,smartmelee_trigger_target23=function(_,s)return s end}
 get_mod=function(n)if n=='SmartMelee' then return feature elseif n=='SmartAiming' then return sensor end end
 ScriptUnit={has_extension=function(u,k)if k=='unit_data_system' then return {is_resimulating=false,read_component=function(_,n)if n=='character_state' then return {state_name='walking'} end end} end end}
 HEALTH_ALIVE={[unit]=true,[target]=true}; Managers={time={time=function()return e.now end}}
 local ctx={unit=unit}
 local template={name='fixture_source_shaped',actions={root={kind='wield'},windup={kind='windup'},sweep={kind='sweep',damage_window_start=.1,damage_window_end=.3}},action_inputs={start_attack={input_sequence={{input='action_one_hold'}}},heavy_attack={input_sequence={{input='action_one_release'}}}}}
 template.actions.windup.allowed_chain_actions={heavy_attack={action_name='sweep',chain_time=.2}}
 local ws={melee=true,slot='slot_primary',template=template,template_name=template.name,time_scale=1}
 function e:snapshot(name,start,id,raw)
  ws.action_name=name;ws.action_start_t=start;ws.action_context_id146=id;ws.action_used_input146=raw;ws.clock_generation=e.clock;ws.action_simulation_generation=e.simulation
  ws.action={current_action_name=name,start_t=start,action_context_id=id,used_input=raw,time_scale=1}
 end
 e:snapshot('root',9,1,'NO_RAW_INPUT')
 local edge={kind='heavy',action_name='sweep',start_action='windup',chain_key='heavy_attack',start_chain_key='start_attack'}
 local function status()return {unit=target,t=e.now,distance=1,reachable=true} end
 local plan={first=edge,aim_action=template.actions.sweep,aim_action_name='sweep',context={status=status()}}
 local function cache_get(c,l,k,i)return l[k] and c[l[k]] and c[l[k]][i] end
 -- Preserve false: native cache reader returns the exact boolean.
 local function get(c,l,k,i)local a=l[k];if a and c[a] then return c[a][i] end end
 local function put(c,l,k,i,v)if not l[k] then return false end;c[l[k]][i]=v;return true end
 local s=setmetatable({mod=mod,CFG={SMART_MELEE_RMB_ATTACK_REARM=.05,BLOCK_RESERVATION_MAX=.5},
 _local_player_ctx_raw=function()return ctx end,_current_action_settings=function(w)return w.template.actions[w.action_name] end,
 _chain_wait=function(w,k,t,a)if w.action_name=='windup' and k=='heavy_attack' and a=='sweep' then return .1,w.template.actions.windup.allowed_chain_actions.heavy_attack end end,
 _fixed_step=function()return 1/60 end,_current_mission_combat_state=function()return true end,_training_counter_mode=function()return true end,
 _camera=function()return {x=0,y=0,z=0},{x=1,y=0,z=0} end,_unit_position=function()return {x=0,y=0,z=0} end,
 _cache_get=get,_cache_set=put,_is_hard_user_override=function()return false end,_mark_injection=function()end,
 SmartMeleeDecisionEngine={trajectory=function()return 'fixture' end},_now=function()return e.now end}, {__index=_G})
 local sms=mod._sms
 sms.status=function()if e.status_available then return status() end end
 sms.scene_snapshot=function()return nil end;sms.update_plan=function()if e.plan_available then return plan end end
 sms.reach20={action=function()return 2 end};sms.note_normal_attack_injected=function()end;sms.trace_swing146=function(stage) e.last_trace=stage end
 sms.swing_outcome146=function()end
 sms.action_timing={fixed_time=function()return e.now end,native_attack_protocol146=function(_,k)return true,k=='start_attack' and 'action_one_hold' or 'action_one_release' end}
 loadmod('SmartMelee','SmartMeleeChargeAndExecutionState')(s)
 loadmod('SmartMelee','SmartMeleeAttackExecutor')(s)
 loadmod('SmartMelee','SmartMeleeNativeInputPrimitives')(s)
 loadmod('SmartMelee','SmartMeleeTrigger')(s)
 loadmod('SmartCombatCore','SmartCombatMeleeContractsNext6').install(mod,function()return e.now end)
 e.mod,e.s,e.sms,e.ws,e.ctx,e.edge,e.plan,e.hooks=mod,s,sms,ws,ctx,edge,plan,hooks
 e.T=mod._melee_trigger23;e.status=status
 e.physical={known137=true,lmb=false,lmb_hold=false,lmb_release=false,rmb=false,rmb_pressed=false,special=false,special_hold=false,special_release=false,hard=false}
 e.service={is_null_service=function()return false end}
 function e:cache()
  local c,l={},{};for i,k in ipairs(keys) do l[k]=i;c[i]={[1]=false} end;return c,l
 end
 function e:request()return e.T:request(ctx,ws,e.now,e.physical,e.service,false) end
 function e:start()
  e.T:begin_frame();assert(e:request(),e.last_error or e.T.reason)
  local request=sms.request_attack21(ws,edge,e.now,plan)
  local lock={template_name=ws.template_name,kind=edge.kind,edge=edge,plan=plan,request21=request,selected_t=e.now,selected_fixed_t21=e.now,clock_generation21=e.clock,simulation137=e.simulation,owner137=unit,slot=ws.slot,target19=target}
  mod._smart_melee_charge_lock=lock
  local c,l=e:cache();assert(s._smart_melee_press_attack(c,l,1,e.now,true,ws,edge,request),'start batch rejected')
  assert(request.accepted_phases21.hold,'hold receipt missing')
  if sms.settle_charge_frame139 then sms.settle_charge_frame139(ctx,ws,e.now,c,1,l) end
  e.T:executed(true)
  return lock,request,c,l
 end
 function e:windup()
  e.now=10.05;e:snapshot('windup',10.02,2,'action_one_hold');e.T:begin_frame()
  assert(e:request(),e.last_error or e.T.reason)
  local lock=mod._smart_melee_charge_lock
  assert(sms.same_owned_windup138(lock,ctx,ws),'missing actual witness')
  local c,l=e:cache();assert(s._sms_batch_write_next6(c,l,1,e.now,ws,{{key='action_one_hold',value=true}},lock.request21),'hold refresh rejected')
  if sms.settle_charge_frame139 then sms.settle_charge_frame139(ctx,ws,e.now,c,1,l) end
  e.T:executed(true)
  return lock,c,l
 end
 return e
end
run('heavy_pending_native_start_survives',function()
 local e=env();local lock=e:start();e.now=10.02;e.plan_available=false;e.T:begin_frame();local ok,why=e:request()
 return ok==true and e.mod._smart_melee_charge_lock==lock and not lock.input_lost138,'pending root; new planner=nil; '..tostring(why or e.T.reason)
end)
run('heavy_owned_windup_identity',function()local e=env();local lock=e:start();e:windup();return e.sms.same_owned_windup138(lock,e.ctx,e.ws)==true,'real production witness; native component readback simulated' end)
run('heavy_missing_new_plan',function()
 local e=env();local lock=e:start();e.plan_available=false;e.now=10.02;e.T:begin_frame();local ok=e:request();local c,l=e:cache()
 if not ok then e.T:cancel_if_owned(e.ctx,e.ws,e.now,e.physical,c,l,1) end
 return ok==true and not lock.input_lost138 and e.mod._smart_melee_charge_lock==lock,'planner nil before native start; '..e.T.reason
end)
run('heavy_same_target_status_restored',function()
 local e=env();local lock=e:start();e:windup();e.status_available=false;e.now=10.06;e.T:begin_frame();local ok=e:request();local c,l=e:cache();if not ok then e.T:cancel_if_owned(e.ctx,e.ws,e.now,e.physical,c,l,1) end
 e.status_available=true;e.now=10.07;e.T:begin_frame();local resumed=e:request();return not resumed and lock.input_lost138==true,'missing target causes skipped HOLD; no replay after restored status'
end)
for _,case in ipairs({{'heavy_real_manual_takeover','manual'},{'heavy_real_defense_takeover','defense'},{'heavy_input_relinquished_no_replay','manual'}}) do run(case[1],function()
 local e=env();local lock=e:start();e:windup();e.now=10.06;e.T:begin_frame()
 if case[2]=='manual' then e.physical.rmb=true else e.mod._auto_block_required=true end
 local admitted=e:request();local c,l=e:cache();e.T:cancel_if_owned(e.ctx,e.ws,e.now,e.physical,c,l,1)
 e.physical.rmb=false;e.mod._auto_block_required=false;e.now=10.07;e.T:begin_frame();local again=e:request()
 return not admitted and not again and lock.input_lost138==true,'takeover then retry; '..e.T.reason
end) end
for _,case in ipairs({{'heavy_pending_start_clock_change','clock'},{'heavy_pending_start_simulation_change','simulation'}}) do run(case[1],function()
 local e=env();local lock=e:start();e[case[2]]=2;e.now=10.02;e:snapshot('root',9,1,'NO_RAW_INPUT');e.sms.observe_charge_lifecycle138(e.ctx,e.ws,e.now)
 return e.mod._smart_melee_charge_lock~=lock,'old scope must end'
end) end
run('attack_receipt_wrong_slot',function()
 local e=env();local lock,r=e:start();e.ws.slot='slot_secondary';e.sms.attack_input_result21(e.ws,e.now,{{key='action_one_hold',value=false}},true,'fixture accepted',r)
 return r.accepted_phases21.release~=true,'stale receipt must not attach to different slot'
end)
run('attack_receipt_wrong_request',function()
 local e=env();local lock,r=e:start();local other={};e.sms.attack_input_result21(e.ws,e.now,{{key='action_one_hold',value=false}},true,'fixture accepted',other)
 return r.accepted_phases21.release~=true,'producer token mismatch'
end)
run('attack_receipt_wrong_native_context',function()
 local e=env();local lock,r=e:start();e:snapshot('windup',10.02,7,'action_one_hold');e.now=10.05;e.sms.attack_input_result21(e.ws,e.now,{{key='action_one_hold',value=false}},true,'fixture accepted',r)
 return r.accepted_phases21.release~=true,'unbound native context'
end)
run('release_fence_scope_change',function()
 local e=env();local ws=e.ws;local r={template=ws.template_name,template_ref=ws.template,slot=ws.slot,owner138=e.unit,epoch=1,action=ws.action_name,start=ws.action_start_t,context138=ws.action_context_id146,clock138=1,simulation138=1,at=e.now}
 e.mod._smart_melee_release_receipt46=r;e.clock=2;ws.clock_generation=2
 return e.sms.observe_release_fence138(e.ctx,ws,e.now)~=true,'clock generation change'
end)
for _,case in ipairs({{'unresolved_windup_epoch_change','epoch'},{'unresolved_windup_simulation_change','simulation'}}) do run(case[1],function()
 local e=env();local ws=e.ws;local r={template=ws.template_name,template_ref=ws.template,slot=ws.slot,owner138=e.unit,epoch=1,action=ws.action_name,start=ws.action_start_t,context138=ws.action_context_id146,clock138=1,simulation138=1,at=e.now}
 e.mod._smart_melee_release_receipt46=r;e.now=11.2;e.sms.observe_release_fence138(e.ctx,ws,e.now);local u=e.mod._smart_melee_unresolved_windup146;assert(u,'no unresolved record')
 if case[2]=='epoch' then e.mod._intent_epoch=2 else e.simulation=2;ws.action_simulation_generation=2 end
 local same=e.sms.same_unresolved139 and e.sms.same_unresolved139(u,e.ctx,ws) or (not e.sms.same_unresolved139 and u.template_name==ws.template_name and u.slot==ws.slot and u.action_name==ws.action_name and u.action_start_t==ws.action_start_t and u.context138==ws.action_context_id146)
 return not same,'expired release fence cannot cross scope'
end) end
local function closure(fn,name)for i=1,100 do local n,v=debug.getupvalue(fn,i);if not n then break end;if n==name then return v end end error('missing upvalue '..name) end
local function phys_env()
 local e=env();PlayerCharacterConstants={wield_inputs={}}
 for _,k in ipairs(keys) do if k:match('^wield_') or k=='quick_wield' then table.insert(PlayerCharacterConstants.wield_inputs,{input=k}) end end
 loadmod('SmartCombatCore','SmartCombatInputAndLifecycle_02')(e.s)
 local cb=e.hooks._parse_input
 local ok,inner=pcall(closure,cb,'parse_input140');if ok then cb=inner end
 return e,closure(cb,'physical_edge138'),closure(cb,'manual_trigger_override23')
end
run('native_physical_optional_alias_absent',function()local e,f=phys_env();local c,l=e:cache();return f(c,l,1,'action_one_release','action_one_released')==false and l.action_one_released==nil,'native handler settings; no synthetic alias' end)
run('native_physical_required_slot_missing',function()local e,f=phys_env();local c,l=e:cache();l.action_one_release=nil;l.action_one_released=#c+1;c[#c+1]={[1]=false};return f(c,l,1,'action_one_release','action_one_released')==nil,'optional false cannot replace missing required native slot' end)
run('native_hard_required_slot_missing',function()local e,_,f=phys_env();local c,l=e:cache();l.dodge=nil;return f(c,l,1)==nil,'hard-input snapshot missing real dodge channel' end)
run('native_hard_neutral',function()local e,_,f=phys_env();local c,l=e:cache();return f(c,l,1)==false,'real native channel list, neutral' end)
local function defense(e)
 local parts=loadmod('SmartDefense','SmartDefenseCombatDecisions');for _,i in ipairs({2,4,6,12,14,16}) do parts[i](e.s) end
end
run('expired_defense_reservation',function()local e=env();defense(e);local rec={unit=e.target,tti=.15,committed=true,intersects=true,action='melee_attack',action_start_t=9.9};e.s._reserve_block(rec,e.now);e.mod._threat_cache={[e.target]=rec};e.mod._v47_independent_veto134=12;e.mod._sd_expire_reservation_r7(11,e.ctx,e.ws);return e.mod._pending_block_unit==nil and e.mod._input_veto_until==12,'expired reservation; unrelated veto survives' end)
run('same_unit_new_attack_reservation',function()local e=env();defense(e);local rec={unit=e.target,tti=.15,committed=true,intersects=true,action='melee_attack',action_start_t=9.9};e.s._reserve_block(rec,e.now);local nextrec={unit=e.target,tti=.15,committed=true,intersects=true,action='melee_attack',action_start_t=10.01};e.mod._threat_cache={[e.target]=nextrec};e.mod._sd_expire_reservation_r7(10.03,e.ctx,e.ws);return e.mod._pending_block_unit==nil,'same unit and action name; new start time' end)
local function observed_sweep()
 local e=env();local lock,r=e:start();e:windup();e.now=10.24;e.T:begin_frame();assert(e:request(),e.last_error or e.T.reason);local c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r),'release frame hold denied')
 local ops={{key='action_one_hold',value=false},{key='action_one_release',value=true}}
 assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,ops,r),'release batch rejected');assert(r.accepted_phases21.release,'missing release receipt')
 e.sms.note_attack_intent(e.ws,e.edge,e.now,e.plan,r);e.sms.swing_input_written146(e.ws,e.edge,e.now,'action_one_release')
 assert(e.mod._smart_melee_last_intent and e.mod._smart_melee_last_intent.event_id,'missing release event')
 CLASS={ActionSweep={}};local tele=loadmod('SmartMelee','SmartMeleeSwingTelemetry');e.sms.swing_telemetry=tele
 assert(tele.install(e.mod,function()return e.unit end,function()return e.mod._smart_melee_last_intent,e.mod._smart_melee_pending_intents_next14 end,function()return true end,function()return false end))
 e.now=10.25;e:snapshot('sweep',10.25,3,'action_one_release');local action={_player_unit=e.unit,_weapon_template=e.ws.template,_weapon_action_component=e.ws.action,_action_settings=e.ws.template.actions.sweep}
 e.hooks._reset_sweep_component(action)
 return e,tele,action
end
run('owned_sweep_actual_observer',function()local e,tele=observed_sweep();local ok,why=tele.owns_active_sweep_r8(e.ctx,e.ws,e.mod._intent_epoch,e.mod.smart_time);return ok==true,'actual reset hook; '..tostring(why)..'; engine readback fixture' end)
run('finish_observer_completion_fixture',function()local e,tele,a=observed_sweep();assert(tele.owns_active_sweep_r8(e.ctx,e.ws,e.mod._intent_epoch,e.mod.smart_time));e.now=10.56;e.hooks._exit_damage_window(a,e.now,1,false);local s=tele.summary();return s.local_windows==1 and s.hits==1 and not tele.owns_active_sweep_r8(e.ctx,e.ws,e.mod._intent_epoch,e.mod.smart_time),'actual exit hook invoked with simulated native completion; no game engine' end)
run('finish_policy_actual_function_fixture',function()
 local e,tele,a=observed_sweep();defense(e)
 e.s._opt=function(_,default)return default end
 loadmod('SmartCombatCore','SmartCombatThreatEvidence_02')(e.s)
 e.now=10.45;e.mod._smart_melee_rmb_mode=false;e.T:begin_frame()
 e.s._sd_weapon_action_elapsed=function(w,t)return t-w.action_start_t end
 e.s._reaction_lead=function()return .05 end
 e.s._chain_wait=function()return .1,{} end
 e.s._blockability_proven=function()return true end
 e.s.CFG.SMART_MELEE_RMB_BASE_REACH=2;e.s.CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_HALF_ANGLE=45
 local vmt={__sub=function(a,b)return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end}
 e.s._unit_position=function(u)return setmetatable({x=u==e.unit and 0 or 1,y=0,z=0},vmt) end
 Vector3={length=function(v)return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z) end};e.s._angle_between=function()return 0 end
 local rec={unit=e.target,tti=.5,timing_confidence='exact',is_horde=true,family='melee',target_me=true,committed=true,intersects=true}
 e.mod.smart_api={threats=function()return {rec} end}
 local ok,why=e.mod._melee49_finish(e.ctx,e.ws,rec,e.now)
 return ok==true and e.mod._sd_stats.melee49_finish_sweep==1,'actual finish policy and ownership mode, not Core arbiter; '..tostring(why)
end)
local function route_env()
 local e=env();local sms=e.sms
 sms._lifecycle_stat146=function()end;sms._lifecycle_finite146=function(v)if type(v)=='number' and v==v and v~=math.huge and v~=-math.huge then return v end end
 sms.special_event146=function()end
 sms.action_timing.native_elapsed21=function(w,t)return t-w.action_start_t end
 sms.action_timing.native_admission146=function()return true end
 sms.action_timing.native_chain_window146=function()return true end
 e.ws.template.action_inputs.special_action={input_sequence={{input='weapon_extra_pressed',value=true}}}
 e.ws.template.actions.root.allowed_chain_actions={special_action={action_name='sweep',chain_time=0}}
 loadmod('SmartMelee','SmartMeleeNativeChainRouting')(e.s)
 e.T:begin_frame();assert(e:request(),e.last_error or e.T.reason)
 local c,l=e:cache()
 local path=sms.native_chain_route146(e.ws,'sweep',l,2);assert(path and #path>0,'no parser-backed path')
 local ok,why=sms.begin_native_chain146(e.ws,path,'sweep',e.status(),e.now);assert(ok,why)
 local function writer(k,v)return e.s._cache_set(c,l,k,1,v) end
 local function batch(ops,tx)return e.mod.smartmelee_input_batch_next6(c,l,1,e.ws,ops,e.now,{ctx=e.ctx,epoch=1,slot=e.ws.slot,template=e.ws.template,native_admitted=true,release_route=tx}) end
 local wrote=sms.native_chain_tick146(e.ws,e.status(),e.now,l,writer,batch)
 assert(wrote==true,'route input not written')
 assert(c[l.weapon_extra_pressed][1]==true,'missing actual cache write')
 return e,c,l
end
run('heavy_native_route_next_plan_denied',function()
 local e,c,l=route_env();local tx=e.mod._smart_melee_chain_tx146
 e.T:executed(true);e.T:begin_frame();e.T:deny('no-plan');e.now=10.02;e.T:cancel_if_owned(e.ctx,e.ws,e.now,e.physical,c,l,1)
 return e.mod._smart_melee_chain_tx146==tx and tx.phase=='AWAIT_START','accepted direct route awaiting actual readback; ordinary denial'
end)
run('attack_receipt_native_route',function()
 local e=route_env();local tx=e.mod._smart_melee_chain_tx146
 CLASS={ActionSweep={}};local tele=loadmod('SmartMelee','SmartMeleeSwingTelemetry');e.sms.swing_telemetry=tele
 assert(tele.install(e.mod,function()return e.unit end,function()return nil,nil end,function()return true end,function()return false end))
 e.now=10.03;e:snapshot('sweep',10.02,2,'weapon_extra_pressed');local a={_player_unit=e.unit,_weapon_template=e.ws.template,_weapon_action_component=e.ws.action,_action_settings=e.ws.template.actions.sweep}
 e.hooks._reset_sweep_component(a);local ok,why=tele.owns_active_sweep_r8(e.ctx,e.ws,1,e.mod.smart_time)
 return ok==true,'actual route planner, tick and observer; simulated native admission/readback; '..tostring(why)
end)
run('pending_executor_hold_refresh',function()
 local e=env();local lock,r=e:start();e.now=10.02;e.plan_available=false;e.T:begin_frame()
 local ok=e:request();if not ok then return false,'no admission on pending existing plan' end
 e.sms.action_timing.native_admission146=function()return true end
 local c,l=e:cache();local used=e.s._smart_melee_apply_input(c,l,1,e.now,e.ctx,e.ws,false,e.physical)
 if e.sms.settle_charge_frame139 then e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l) end
 return used==true and c[l.action_one_hold][1]==true and c[l.action_one_pressed][1]==false and not lock.input_lost138 and e.mod._smart_melee_charge_lock==lock,'actual executor refresh; no repeated pressed; simulated admission'
end)
run('pending_executor_native_denial',function()
 local e=env();loadmod('SmartMelee','SmartMeleeSpecialLifecycle')(e.s);loadmod('SmartMelee','SmartMeleeNativeChainRouting')(e.s);local lock,r=e:start();e.now=10.02;e.T:begin_frame();assert(e:request(),e.last_error or e.T.reason)
 e.sms.action_timing.native_admission146=function()return false,'fixture-native-veto' end
 local c,l=e:cache();local used=e.s._smart_melee_apply_input(c,l,1,e.now,e.ctx,e.ws,false,e.physical)
 if e.sms.settle_charge_frame139 then e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l) end
 return not used and c[l.action_one_hold][1]==false and lock.input_lost138==true,'real production executor denies synthetic HOLD on negative admission'
end)
run('guard_batch_not_attack_receipt',function()
 local e=env();local lock,r=e:start();local _,c,l=e:windup()
 local ok=e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_two_hold',value=true}})
 return ok==true and r.accepted_phases21.release~=true,'guard batch is not an attack release receipt'
end)
run('same_unit_new_native_scratchpad_attack',function()
 local e=env();defense(e)
 local rec={unit=e.target,tti=.15,committed=true,intersects=true,action='melee_attack',_v47_attack_episode=1,scratchpad={attack_event='attack_a',attack_index=1,start_time=9.9,attack_timing=10.15}}
 e.s._reserve_block(rec,e.now);e.mod._threat_cache={[e.target]=rec};rec.scratchpad.start_time=10.01;rec.scratchpad.attack_timing=10.18;e.mod._sd_expire_reservation_r7(10.03,e.ctx,e.ws)
 return e.mod._pending_block_unit==nil,'same cached record mutated; native scratchpad fields from BtMeleeAttackAction'
end)

-- Additional 140 fixtures. The following exercises the *actual* arbiter,
-- not a duplicate finish decision. Engine-owned geometry and clocks are bounded.
local function arbiter_context(e)
 e.mod.smart_time.record_elapsed=function(_,rec,t) if rec.last_seen_t then return t-rec.last_seen_t end end
 defense(e)
 e.s._opt=function(k,default) if k=='adaptive_block_timing' then return false end;return default end
 loadmod('SmartCombatCore','SmartCombatThreatEvidence_02')(e.s)
 loadmod('SmartCombatCore','SmartCombatInputArbitration')(e.s)
 e.s._weapon_state=function()return e.ws end
 e.s._local_player_ctx=function()return e.ctx end
 e.s._skill_active_from_smartpet=function()return nil end
 e.mod._sg_ui_guard_active=function()return false end
 e.s._sd_weapon_action_elapsed=function(w,t)return t-w.action_start_t end
 e.s._reaction_lead=function()return .05 end
 e.s._chain_wait=function(w,k,t,a,offset) if k=='block' and a=='action_block' then return .1,{} end end
 e.s._blockability_proven=function()return true end
 e.s.CFG.SMART_MELEE_RMB_BASE_REACH=2;e.s.CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_HALF_ANGLE=45
 local vmt={__sub=function(a,b)return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end}
 e.s._unit_position=function(u)return setmetatable({x=u==e.unit and 0 or 1,y=0,z=0},vmt) end
 Vector3={length=function(v)return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z) end};e.s._angle_between=function()return 0 end
 local rec={unit=e.target,tti=.5,timing_confidence='exact',is_horde=true,family='melee',target_me=true,committed=true,intersects=true}
 e.mod.smart_api={threats=function()return {rec} end}
 e.mod._summary={immediate=rec,melee=rec,melee_count=1};e.mod._threat_cache={[e.target]=rec}
 return rec
end
run('finish_accepted_actual_arbiter',function()
 local e,tele,a=observed_sweep();local rec=arbiter_context(e)
 e.now=10.45;e.mod._smart_melee_rmb_mode=false;e.T:begin_frame()
 assert(tele.owns_active_sweep_r8(e.ctx,e.ws,1,e.mod.smart_time),'observer not owned')
 e.s._arbiter(e.now,e.ctx)
 return e.mod._sd_stats.melee49_finish_sweep==1 and not e.mod._auto_block_required and not e.mod._pending_block_unit and not e.mod._sd_block_watch and (e.mod._input_veto_until or 0)<=e.now and (e.mod._block_hold_until or 0)<=e.now,
  'actual top-threat arbiter; finish_sweep_frames='..tostring(e.mod._sd_stats.melee49_finish_sweep)..'; no block/watch/veto/pulse; simulated engine readback'
end)
run('heavy_final_cache_hold_confirmed',function()
 local e=env();local lock,r=e:start();e.now=10.02;e.T:begin_frame();assert(e:request(),e.T.reason)
 local c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r))
 e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l)
 return not lock.input_lost138 and lock.last_hold_frame139==e.T.frame139 and c[l.action_one_hold][1]==true,'valid batch and final cache, same producer'
end)
run('heavy_hold_overwritten_after_executor',function()
 local e=env();local lock,r=e:start();e.now=10.02;e.T:begin_frame();assert(e:request(),e.T.reason)
 local c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r))
 -- Boundary models a later Core write (e.g. protect_manual_attack), using
 -- the real cache setter, not direct modification of the owner or receipt.
 assert(e.s._cache_set(c,l,'action_one_hold',1,false))
 e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l)
 return lock.input_lost138==true and c[l.action_one_hold][1]==false,'accepted batch then actual cache setter clears channel before settlement; not full Core reachability proof'
end)
run('heavy_claim_other_input_owner',function()
 local e=env();local lock,r=e:start();e.now=10.02;e.T:begin_frame();assert(e:request(),e.T.reason)
 local c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r))
 -- A generic batch cannot credit the earlier attack request for its write.
 assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}}))
 e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l)
 return lock.input_lost138==true,'real generic batch replaces ownership evidence; engine reachability not established'
end)
run('same_attack_updated_prediction',function()
 local e=env();defense(e)
 local rec={unit=e.target,tti=.15,committed=true,intersects=true,action='melee_attack',_v47_attack_episode=1,scratchpad={attack_event='attack_a',attack_index=1,start_time=9.9,attack_timing=10.15}}
 e.s._reserve_block(rec,e.now);e.mod._threat_cache={[e.target]=rec};rec.scratchpad.attack_timing=10.18;rec.tti=.16;e.mod._sd_expire_reservation_r7(10.03,e.ctx,e.ws)
 return e.mod._pending_block_unit==e.target,'same stable native identity, changed dynamic attack_timing'
end)
run('heavy_no_new_plan_during_owned_windup',function()
 local e=env();local lock,r=e:start();e:windup();e.plan_available=false
 for i=1,5 do
  e.now=10.05+i/60;e.T:begin_frame();assert(e:request(),e.T.reason)
  local c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r))
  e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l);e.T:executed(true)
  assert(not lock.input_lost138 and lock.request21==r,'owner lost')
 end
 return e.sms.same_owned_windup138(lock,e.ctx,e.ws)==true,'five owned HOLD callback fixtures; native readback/admission simulated'
end)
run('native_handler_reinitialization',function()
 local e=env();local lock,r=e:start();local c,l=e:cache();local handler={_frame=600}
 e.T:begin_frame(handler,c,1);e.now=10.02;assert(e:request(),e.T.reason)
 assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r));e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l)
 local other={_frame=600};e.T:begin_frame(other,c,1)
 return lock.input_lost138==true,'different handler identity; no inherited held input'
end)
run('native_cache_index_wrap',function()
 local e=env();local lock,r=e:start();local c,l=e:cache();local handler={_frame=600}
 for i=1,2 do
  local ix=i==1 and 2 or 1;handler._frame=599+i;e.now=10+i/60;e.T:begin_frame(handler,c,ix);assert(e:request(),e.T.reason)
  for _,v in ipairs(c) do v[ix]=false end
  assert(e.s._sms_batch_write_next6(c,l,ix,e.now,e.ws,{{key='action_one_hold',value=true}},r));e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,ix,l)
 end
 return not lock.input_lost138,'same handler/cache, adjacent fixed frame, ring index wraps'
end)
run('finish_real_core_input_pipeline',function()
 local e,tele,a=observed_sweep();arbiter_context(e)
 e.now=10.45;e.plan_available=false;e.mod._smart_melee_rmb_mode=false
 e.mod.smart_time.poll=function()end
 e.s._training_counter_mode=function()return false end
 e.s._check_input_schema=function()end -- schema validated in physical contract tests
 e.s._scan=function(t) e.s._arbiter(t,e.ctx) end -- controlled scanner boundary; actual arbiter
 e.s._auto_med_note_player_activity=function()end -- no support transaction
 PlayerCharacterConstants={wield_inputs={}}
 for _,k in ipairs(keys) do if k:match('^wield_') or k=='quick_wield' then table.insert(PlayerCharacterConstants.wield_inputs,{input=k}) end end
 loadmod('SmartCombatCore','SmartCombatInputAndLifecycle_02')(e.s)
 local c,l=e:cache();local handler={_frame=627,_player={player_unit=e.unit},_action_lookup=l}
 e.hooks._parse_input(handler,c,e.service,1)
 local owned=tele.owns_active_sweep_r8(e.ctx,e.ws,1,e.mod.smart_time)
 return owned==true and e.mod._sd_stats.melee49_finish_sweep==1 and not e.mod._pending_block_unit and c[l.action_two_hold][1]==false and c[l.action_two_pressed][1]==false,
 'actual Core parse callback and actual arbiter through scanner fixture; counter='..tostring(e.mod._sd_stats.melee49_finish_sweep)..'; engine state simulated'
end)
local function native_handler_fixture(e)
 local nr=assert(arg[3],'native source root required')
 local function source(p)local f=assert(io.open(nr..'/'..p,'rb'));local s=f:read('*a');f:close();return (s:gsub('^\239\187\191','')) end
 local constant=source('scripts/network_lookup/network_constants.lua'):match('NetworkConstants%.fixed_time_offset_unset = ([^\r\n]+)')
 NetworkConstants={fixed_time_offset_unset=assert(load('return '..constant))(),action_context_id={max=255},action_combo_count={max=255},action_time_scale={min=.1,max=4}}
 -- Network.type_info is engine-owned; widths/limits here are fixture bounds,
 -- not claims about the engine's bit allocation. Exact native wrap function.
 local math_source=source('scripts/foundation/utilities/math.lua')
 assert(load(assert(math_source:match('(math%.index_wrapper = function.-\nend)'))))()
 math.clamp=function(x,lo,hi)return math.max(lo,math.min(hi,x))end
 math.degrees_to_radians=math.rad
 table.clear=function(t)for k in pairs(t)do t[k]=nil end end
 table.enum=function(...)local t={};for _,v in ipairs({...})do t[v]=v end;return t end
 local registry={}
 local function native_require(p)
  if registry[p] then return registry[p] end
  local f=assert(load(source(p..'.lua'),'@'..p,'t',setmetatable({require=native_require,class=function()return {} end},{__index=_G})))
  local v=f();registry[p]=v;return v
 end
 local deps={
 ['scripts/settings/ability/ability_templates/ability_templates']={},
 ['scripts/utilities/ammo']={},
 ['scripts/settings/buff/buff_settings']={stat_buffs={},proc_events={},group_keywords={},group_to_keywords={}},
 ['scripts/settings/player_character/player_character_constants']={wield_inputs={}},
 ['scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout']={is_slot_of_type=function()return true end},
 ['scripts/extension_systems/character_state_machine/character_states/utilities/sprint']={},
 ['scripts/utilities/weapon/weapon_template']={current_weapon_template=function()return e.ws.template end},
 ['scripts/extension_systems/visual_loadout/utilities/wieldable_slot_scripts']={}}
 for k,v in pairs(deps)do registry[k]=v end
 local ah=native_require('scripts/utilities/action/action_handler')
 local comp={};local h=setmetatable({_registered_components={},_unit_data_extension={write_component=function()return comp end,read_component=function()return {special_active=false}end},_action_input_extension={set_active_slot=function()end,last_action_auto_completed=function()return false end},_action_kind_total_time_funcs={},_inventory_component={wielded_slot=e.ws.slot},_visual_loadout_extension={current_wielded_slot_scripts=function()end},_buff_extension={stat_buffs=function()return {}end,request_proc_event_param_table=function()end}}, {__index=ah})
 h:add_component('weapon_action');h:set_active_template('weapon_action',e.ws.template_name,e.ws.slot)
 local function readback()
  e.ws.action=comp;e.ws.action_name=comp.current_action_name;e.ws.action_start_t=comp.start_t;e.ws.action_context_id146=comp.action_context_id;e.ws.action_used_input146=comp.used_input;e.ws.time_scale=comp.time_scale
 end
 readback()
 return h,comp,readback,native_require,registry,source
end
run('neutral_native_component_initial_state',function()
 local e=env();local h,comp,readback=native_handler_fixture(e)
 assert(comp.start_t==-math.huge and comp.action_context_id==0 and comp.current_action_name=='none')
 local lock,r=e:start();e.plan_available=false;e.now=10.02;e.T:begin_frame()
 local admitted=e:request()
 return admitted==true and e.mod._smart_melee_charge_lock==lock and not lock.input_lost138,
 'actual native ActionHandler.add_component/set_active_template; native unset; request and pending; engine limits bounded'
end)
run('neutral_after_completed_action',function()
 local e=env();local h,comp,readback=native_handler_fixture(e)
 local setting=e.ws.template.actions.root;setting.total_time=.1;setting.kind='windup'
 local object={start=function()end,action_settings=function()return setting end,fixed_update=function()return false end,finish=function()end}
 h:start_action('weapon_action',{root=object},'root',{slot_name=e.ws.slot},setting,'NO_RAW_INPUT',9,'start',nil,false,false)
 h:fixed_update(1/60,9.2,nil,552);readback()
 assert(comp.current_action_name=='none' and comp.previous_action_name=='root' and comp.start_t==9 and comp.end_t==9.2)
 local lock=e:start();e.plan_available=false;e.now=10.02;e.T:begin_frame()
 return e:request()==true and not lock.input_lost138,'actual native start_action/fixed_update/_finish_action; action object engine boundary; post-action neutral'
end)
local function guard_fixture(e)
 e=e or env()
 local rec=arbiter_context(e)
 rec.action='melee_attack';rec.name='fixture_horde'
 rec.action_start_t=9.85;rec.dynamic=true;rec.last_seen_t=e.now
 rec.tti=.10
 e.mod._threat_ranked={rec}
 e.mod._sg_prepare_block_profile=function()end
 e.mod._sg_flight_event=function()end
 e.mod._sd_request_shotgun_special=nil
 e.mod.smart_global_threat146={block_fallback_choice14615=function()end,remaining146=function(r,t)
  if r and r.tti and r.last_seen_t then local left=r.tti+r.last_seen_t-t;if left>0 then return left end end
 end}
 e.mod.smart_api.threat_scan_time=function()return e.scan end
 e.mod.smart_api.outcome_request=function()end
 e.mod.smart_api.guard_can_resume=function()return false end
 e.s._block_minimum_hold=function()return .08 end
 e.s._is_heavy_uncertain=function()return false end
 e.s._dodge_tti_limit=function()return .06 end
 e.mod._sd_high_confidence_auto_block=function(_,_,r) return r and r.committed and r.intersects end
 local cfg=e.s.CFG
 cfg.BLOCK_CHAIN_THREAT_TTI=.40;cfg.BLOCK_CHAIN_AFTER_HIT=.12
 cfg.BLOCK_REARM_GAP=.02;cfg.BLOCK_POST_HIT_GRACE=.04
 cfg.MELEE_SINGLE_BLOCK_HOLD=.15;cfg.MELEE_MULTI_BLOCK_HOLD=.24
 cfg.BLOCK_ACK_RETRY_SEC=.07;cfg.BLOCK_ACK_FAIL_SEC=.17
 cfg.GUARD_RELEASE_SCAN_MAX_AGE=.2;cfg.GUARD_RELEASE_SCAN_GAP=.02
 cfg.GUARD_RELEASE_THREAT_CLEAR_GRACE=.05;cfg.GUARD_RELEASE_NATIVE_MARGIN=.035
 cfg.GUARD_RELEASE_EXACT_IMPACT_GRACE=.05;cfg.GUARD_RELEASE_MIN_SCANS=2
 cfg.MELEE_COUNTER_BLOCK_INPUT_TTL=.2;cfg.MELEE_MONITOR_TTI=.55;cfg.MELEE_MULTI_TTI=.45
 e.scan=e.now
 return e,rec
end

local function timed(fn, n, successes)
 collectgarbage('collect')
 if os.getenv('ALLOC142') then
  collectgarbage('stop')
  local before=collectgarbage('count')
  for i=1,n do fn(i) end
  local delta=collectgarbage('count')-before
  collectgarbage('restart')
  return true,string.format('iterations=%d; retained_kib_gc_stopped=%.3f; verified=%s',n,delta,tostring(successes()))
 end
 local start=os.clock()
 local max_ms,over3=0,0
 for i=1,n do
  local call_start=os.clock()
  fn(i)
  local elapsed=(os.clock()-call_start)*1000
  max_ms=math.max(max_ms,elapsed)
  if elapsed>3 then over3=over3+1 end
 end
 return true,string.format('iterations=%d; cpu_s=%.6f; max_call_ms=%.3f; over3_ms=%d; verified=%s',
  n,os.clock()-start,max_ms,over3,tostring(successes()))
end

local function native_axe_pipeline(use_executor,weapon,mode)
 local real=mode and mode:match('^real_')~=nil
 local e=env();local h,comp,readback,nreq,reg,source=native_handler_fixture(e)
 local function clone(x) if type(x)~='table' then return x end local n={};for k,v in pairs(x)do n[k]=clone(v)end;return n end
 table.clone=clone;table.add_missing=function(a,b)for k,v in pairs(b)do if a[k]==nil then a[k]=v end end;return a end
 table.merge=function(a,b)for k,v in pairs(b)do a[k]=v end;return a end
 table.keys=function(a)local t={};for k in pairs(a)do t[#t+1]=k end;return t end
 Script={new_array=function()return {}end};NetworkConstants.fixed_frame_offset_start_t_5bit={min=-31}
 local function names()return setmetatable({}, {__index=function(_,k)return k end})end
 local function regset(p,v)reg[p]=v end
 regset('scripts/settings/player_character/player_character_constants',{wield_inputs={},slot_configuration={slot_primary={}}})
 regset('scripts/settings/projectile/projectile_templates',{})
 regset('scripts/settings/ability/special_rules_settings',{special_rules=names()})
 regset('scripts/settings/equipment/haptic_trigger_templates',{ranged={},melee={}})
 regset('scripts/settings/equipment/action_sweep_settings',{default_hit_zone_priority={},hit_anim_types=names()})
 regset('scripts/settings/damage/damage_profile_templates',{})
 regset('scripts/settings/damage/damage_settings',{damage_types=names()})
 regset('scripts/settings/equipment/footstep/footstep_intervals_templates',{})
 regset('scripts/settings/damage/herding_templates',{})
 regset('scripts/utilities/attack/hit_zone',{hit_zone_names=names()})
 regset('scripts/settings/equipment/smart_targeting_templates',{})
 regset('scripts/settings/equipment/weapon_traits/weapon_traits_bespoke_combataxe_p1',{})
 regset('scripts/settings/equipment/weapon_templates/weapon_trait_templates/weapon_trait_templates',{})
 regset('scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings',{template_types=names()})
 regset('scripts/settings/wounds/wounds_settings',{shapes=names()})
 -- Exact native prefix: input setup, hierarchy, actions, chain definitions.
 -- Unused asset/damage/talent dependencies are bounded placeholders. No
 -- timing/graph/sequence values are substituted, no damage simulation.
 local paths={combataxe_p1_m3='combat_axes',powermaul_p1_m2='power_mauls',
  powermaul_2h_p1_m2='power_mauls_2h',chainaxe_p1_m1='chain_axes',powermaul_p3_m1='power_mauls',
  powersword_p1_m1='power_swords',forcesword_p1_m1='force_swords'}
 weapon=weapon or 'combataxe_p1_m3'
 local base='scripts/settings/equipment/'
 for _,trait in ipairs({'powermaul_p1','powermaul_2h_p1','chainaxe_p1','powersword_p1','forcesword_p1','powermaul_p3'}) do
  regset(base..'weapon_traits/weapon_traits_bespoke_'..trait,{})
 end
 regset('scripts/settings/damage/armor_settings',{types=names()})
 regset('scripts/settings/damage/explosion_templates',{})
 regset(base..'aim_assist_templates',{})
 local path=base..'weapon_templates/'..assert(paths[weapon])..'/'..weapon..'.lua' 
 local full=source(path);local stop=assert(full:find('weapon_template.anim_state_machine_3p',1,true))
 local source_suffix=''
 if real then
  for _,field in ipairs({'sprint_ready_up_time','weapon_special_class'}) do
   local assignment=full:match('\n(weapon_template%.'..field..' = [^\n]+)')
   if assignment then source_suffix=source_suffix..'\n'..assignment end
  end
  local tweak=full:match('\n(weapon_template%.weapon_special_tweak_data = {%s*.-\n})')
  if tweak then
   source_suffix=source_suffix..'\n'..tweak
   for assignment in full:gmatch('\n(weapon_template%.weapon_special_tweak_data%.[%w_]+ = [^\n]+)') do
    source_suffix=source_suffix..'\n'..assignment
   end
  end
 end
 local tpl=assert(load(full:sub(1,stop-1)..source_suffix..'\nreturn weapon_template','@'..path,'t',setmetatable({require=nreq},{__index=_G})))()
 tpl.name=weapon;e.ws.template=tpl;e.ws.template_name=tpl.name;h:set_active_template('weapon_action',tpl.name,e.ws.slot);readback()
 local function choose_edge(kind)
  local key=kind..'_attack'
  local starts=tpl.actions.action_wield.allowed_chain_actions.start_attack
  local start=(starts.action_name and starts or starts[mode=='special_heavy' and 1 or #starts]).action_name
  local entry=tpl.actions[start].allowed_chain_actions[key]
  e.edge.kind,e.edge.start_action,e.edge.action_name,e.edge.chain_key=kind,start,assert(entry).action_name,key
  e.plan.aim_action=tpl.actions[e.edge.action_name];e.plan.aim_action_name=e.edge.action_name
 end
 if not real then choose_edge('heavy') end
 local timing=loadmod('SmartMelee','SmartMeleeActionTiming');e.sms.action_timing.native_attack_protocol146=timing.native_attack_protocol146
 e.s._chain_wait=function(w,k,t,a) local cur=w.template.actions[w.action_name];local en=cur and cur.allowed_chain_actions and cur.allowed_chain_actions[k];if en and en.action_name==a then return math.max(0,(en.chain_time or 0)-(t-w.action_start_t)),en end end
 local cache,lookup=e:cache();local current_cache=cache;local current_lookup=lookup
 local old_script=ScriptUnit;ScriptUnit.extension=function(_,kind)if kind=='input_system' then return {get=function(_,k) local j=current_lookup[k];return j and current_cache[j][1]==true or false end} elseif kind=='unit_data_system' then return {read_component=function()return {cooldown=-100}end} end end
 Managers.state={game_session={fixed_time_step=1/60},player_unit_spawn={owner=function()return {is_human_controlled=function()return true end}end}}
 reg['scripts/extension_systems/character_state_machine/character_states/utilities/sprint'].is_sprinting=function()return false end
 local parser_class=nreq('scripts/extension_systems/action_input/action_input_parser');local parser=setmetatable({}, {__index=parser_class})
 parser:init(e.unit,'weapon_action',comp,{action_input_type='weapon',templates={[tpl.name]=tpl}},1);parser:set_active_slot(e.ws.slot)
 h._action_input_extension={set_active_slot=function(_,id,slot)parser:set_active_slot(slot)end,last_action_auto_completed=function()return parser:last_action_auto_completed()end,peek_next_input=function()return parser:peek_next_input()end,consume_next_input=function(_,id,t)parser:consume_next_input(t)end,action_transitioned_with_automatic_input=function(_,id,k,t)parser:action_transitioned_with_automatic_input(k,t)end}
 h._action_kind_condition_funcs={};h._conditional_state_functions={};h._sprint_character_state_component={last_sprint_time=-100};h._lunge_character_state_component={is_lunging=false};h._exploding_character_state_component={is_exploding=false};h._action_module_target_finder_component={}
 CLASS={ActionSweep={}};local tele=loadmod('SmartMelee','SmartMeleeSwingTelemetry');e.sms.swing_telemetry=tele
 assert(tele.install(e.mod,function()return e.unit end,function()return e.mod._smart_melee_last_intent,e.mod._smart_melee_pending_intents_next14 end,function()return true end,function()return false end))
 local sweep_native={};local sws=source('scripts/extension_systems/weapon/actions/action_sweep.lua');for _,name in ipairs({'_reset_sweep_component','_is_within_damage_window','_exit_damage_window'})do local body=assert(sws:match('(ActionSweep%.'..name..' = function.-\nend)'));assert(load(body,'@native ActionSweep.'..name,'t',setmetatable({ActionSweep=sweep_native},{__index=_G})))()end
 local objects={};local started={};local completed=false;local damage_completed=false;local sweep_obj
 local completed_sweeps,cancelled_windups,block_ends=0,0,0
 local window_completions,early_sweeps,guard_without_owner,linked_starts=0,0,0,0
 local native_transitions={}
 for name,setting in pairs(tpl.actions)do objects[name]={_player_unit=e.unit,_weapon_template=tpl,_weapon_action_component=comp,_action_settings=setting,_weapon={},_action_sweep_component={},_first_person_component={position={},rotation={}},action_settings=function()return setting end,allow_chain_actions=function()return true end,running_action_state=function()end,trigger_anim_event=function()end,start=function(self,settings,t,scale,params)
   started[#started+1]={name=name,t=t,raw=params.used_input,auto=params.auto_completed};readback()
   if real then
    native_transitions[#native_transitions+1]={math.floor(t*60+.5), name,settings.kind,params.used_input or '',
      comp.previous_action_name or '',comp.action_context_id}
   end
   if settings.kind=='sweep' then damage_completed=false;sweep_obj=self;Quaternion={identity=function()return {}end};if not real then Vector3={zero=function()return {}end} end;sweep_native._reset_sweep_component(self);e.hooks._reset_sweep_component(self) end
  end,fixed_update=function(self,dt,t,elapsed,frame)
   if setting.kind=='sweep' then local inside,_,before=sweep_native._is_within_damage_window(self,elapsed,setting,comp.time_scale);if not inside and not before and not damage_completed then damage_completed=true;window_completions=window_completions+1;sweep_native._exit_damage_window(self,t,0,false);e.hooks._exit_damage_window(self,t,0,false) end end;return false end,
  finish=function(_,reason)
   if setting.kind=='sweep' and not damage_completed and reason=='new_interrupting_action' then early_sweeps=early_sweeps+1 end
   if setting.kind=='sweep' and reason=='action_complete' then completed=true;completed_sweeps=completed_sweeps+1 end
   if setting.kind=='windup' and reason=='new_interrupting_action' and e.mod._auto_block_required then cancelled_windups=cancelled_windups+1 end
   if setting.kind=='block' and reason=='hold_input_released' then block_ends=block_ends+1 end
  end} end
 local params={slot_name=e.ws.slot};local cond={weapon_extension={last_sweep_action_t=-100},weapon_action_component=comp,
  inventory_slot_component={special_active=mode=='special_heavy' or mode=='real_powered' or mode=='real_arc_off'},movement_state_component={method='walking'}}
 e.ws.slot_component=cond.inventory_slot_component
 if real then
  h._unit_data_extension.read_component=function()return cond.inventory_slot_component end
  local tweak=tpl.weapon_special_tweak_data or {}
  cond.inventory_slot_component.num_special_charges=tweak.num_charges_to_consume_on_activation
    or tweak.num_charges_to_activate
 end
 local function tick(frame,c,l)
  e.now=frame/60;current_cache,current_lookup=c,l
  parser:fixed_update(e.unit,1/60,e.now,frame)
  h:update_actions(frame,'weapon_action',cond,tpl.actions,objects,params)
  h:fixed_update(1/60,e.now,cond,frame);readback()
 end
 local lock,r,c,l;local sweep_frame
 if use_executor then
  loadmod('SmartMelee','SmartMeleeSpecialLifecycle')(e.s);loadmod('SmartMelee','SmartMeleeNativeChainRouting')(e.s)
  local ext={_action_handler=h,condition_func_params=function()return cond end,action_input_is_currently_valid=function(_,id,key,raw,t)return h:action_input_is_currently_valid(id,tpl.actions,cond,t,key,raw)end}
  local old=ScriptUnit.has_extension;ScriptUnit.has_extension=function(u,k)if k=='weapon_system' then return ext elseif k=='unit_data_system' then return {is_resimulating=false,read_component=function(_,n)if n=='character_state' then return {state_name='walking'} elseif n=='sprint_character_state' then return {last_sprint_time=-100,is_sprinting=false}end end} else return old(u,k) end end
  timing.clock21={now=function()return e.now end};e.sms.action_timing=timing;e.s._sd_weapon_action_elapsed=function(w,t)return t-w.action_start_t end
  if mode then
   local chain_wait=e.s._chain_wait
   local _,rec=guard_fixture(e)
   local position=e.s._unit_position
   -- Same fixed-input callback as production. Threat scanning and geometry
   -- are supplied at the boundary, separately from the production arbiter.
   e.s._chain_wait=chain_wait
   e.s._unit_position=position
   Vector3.zero=function()return {}end
   e.s._block_minimum_hold=function(w)return w.template.actions.action_block.minimum_hold_time or 0 end
   e.mod.smart_global_threat146=loadmod('SmartCombatCore','SmartCombatThreatPrediction')
   e.mod.smart_api.outcome_resolve=function()end
   e.mod.smart_api.publish=function()end
   e.mod.smart_api.lifecycle=function()end
   e.mod.smart_api.effectiveness=function()end
   e.mod.smart_api.learning=function()end
   e.mod.info=function()end
   e.s._dbg=function()end
   e.mod.hook=function()end
   loadmod('SmartCombatCore','SmartCombatInputAndLifecycle_01')(e.s)
   e.s._training_counter_mode=function()return false end
   e.mod.smart_time.poll=function()end
   e.mod.smart_time.now=function()return e.now end
   e.s._check_input_schema=function()end
   e.s._scan=function()end
   e.s._auto_med_note_player_activity=function()end
   e.s._push_timing=function()return nil end
   local fixture
   if real then
    fixture=assert(loadfile(native..'/real_planner_fixture.lua'))()(e,nreq,reg,loadmod)
    timing=e.sms.action_timing
    e.sms.swing_telemetry=tele
   end
   e.s.CFG.BLOCK_ACK_DODGE_TTI=.20
   e.s.CFG.MELEE_SINGLE_BLOCK_HOLD=.31
   e.s.CFG.BLOCK_CHAIN_AFTER_HIT=.22
   PlayerCharacterConstants={wield_inputs={}}
   for _,k in ipairs(keys) do if k:match('^wield_') or k=='quick_wield' then table.insert(PlayerCharacterConstants.wield_inputs,{input=k}) end end
   loadmod('SmartCombatCore','SmartCombatInputAndLifecycle_02')(e.s)
   local input_handler={_player={player_unit=e.unit}}
   local frame=599
   if real then
    e.now=10
    e.mod._summary={}
    e.mod._threat_ranked={}
    -- Within one fixed pass, Core takes a fresh physical snapshot before the
    -- scanner callback. Render-triggered arbitration is tested separately.
    if mode=='real_same_snapshot' then
     e.s._scan=function(t) e.s._arbiter(t,e.ctx) end
    end
   end
   local keywords={}
   if mode=='protection' then
    Managers.player={local_player_safe=function()return input_handler._player end}
    local buff={_keywords=keywords,has_keyword=function(_,key)return keywords[key]==true end,stat_buffs=function()return {}end}
    local health={is_unkillable=function()return false end,is_invulnerable=function()return false end}
    local unit_data={breed=function()return {hit_reaction_keys={push_template='push_template',disorientation_type='disorientation'}} end}
    local previous=ScriptUnit.has_extension
    ScriptUnit.has_extension=function(unit,kind)
     if unit==e.unit and kind=='buff_system' then return buff end
     if unit==e.unit and kind=='health_system' then return health end
     local ext=previous(unit,kind)
     if ext and kind=='unit_data_system' then ext.breed=unit_data.breed end
     return ext
    end
    local provider=loadmod('SmartCombatCore','SmartCombatContextProvider').new(e.mod,function()return e.now end)
    e.mod.smart_api.forecast_protection=function(_,unit)return provider:protection(unit)end
    e.s._damage_profile_from_rec=function(r)return r.fixture_profile or {}end
    e.s._unit_data=function(unit)return ScriptUnit.has_extension(unit,'unit_data_system')end
    math.round=function(n)return math.floor(n+.5)end
    e.mod._sd_high_confidence_auto_block=function(ctx,_,r)
     return r and r.committed and r.intersects and not e.mod._sd_protected_ordinary_r7(ctx,r)
    end
   end
   local fixed_cache,fixed_lookup=e:cache()
   local active,stale,errors=0,0,0
   local denials={}
   local negative_hits=0
   local preference_matches=0
   local physical_takeovers=0
   local lost_without_defense=0
   local active_impact
   local owner_released,native_block_verified,next_after_block=0,0,0
   local function step(tti,new_attack,physical)
    frame=frame+1;e.now=frame/60;e.scan=e.now;e.mod._last_scan_t=e.now
    if new_attack then
     rec.action_start_t=e.now
     if not e.mod._sd_block_watch then active_impact=e.now+tti end
    end
    rec.last_seen_t=e.now;rec.tti=tti
    rec.action_known=true;rec.runtime_committed=tti~=nil
    rec.committed=tti~=nil;rec.intersects=tti~=nil
    if tti then
     e.mod._threat_ranked={rec}
     e.mod._summary={immediate=rec,melee=rec,melee_count=1}
     if mode=='real_finish_secondary' then
      -- Top-ranked sensor record points at another player. It must not mask
      -- the separate melee contact threatening this player.
      e.mod._summary.immediate={unit={},family='ranged',target_me=false,
       committed=true,intersects=false,tti=1,last_seen_t=e.now}
     end
    else
     e.mod._threat_ranked={}
     e.mod._summary={}
    end
    e.mod.smart_api.threats=function()return e.mod._threat_ranked end
    local was=e.mod._sd_block_watch
    local before_action=comp.current_action_name
    if mode~='real_same_snapshot' and mode~='real_planner_executor' then e.s._arbiter(e.now,e.ctx) end
    c,l=fixed_cache,fixed_lookup
    for _,values in ipairs(c) do values[1]=false end
    input_handler._frame,input_handler._action_lookup=frame,l
    if physical then
     for key,value in pairs(physical) do
      if value=='missing' then l[key]=nil else c[l[key]][1]=value end
     end
    end
    local hit_before=e.mod._smart_melee_plan_cache_hits135 or 0
    e.hooks._parse_input(input_handler,c,e.service,1)
    if real and (e.mod._smart_melee_plan_cache_hits135 or 0)>hit_before
        and not e.mod._smart_melee_plan then negative_hits=negative_hits+1 end
    local prediction=real and e.T.active and e.T.active.plan
    if prediction and prediction.context and prediction.context.preferred_action19==prediction.first.action_name then
     preference_matches=preference_matches+1
    end
    if real and os.getenv('PLAN_TRACE') then
     local p=e.T.active and e.T.active.plan
     local route=e.mod._smart_melee_chain_tx146
     print('FRAME',frame,before_action,p and p.first.kind,p and p.first.action_name,
      p and p.decision_engine~=nil,p and p.context and p.context.preferred_action19,
      route and route.goal,c[l.action_two_hold][1],c[l.weapon_extra_pressed][1],
      e.mod._smart_melee_exact_reason146)
    end
    local watch=e.mod._sd_block_watch
    if real and physical and physical.action_two_hold==true and e.mod._physical_rmb_held and c[l.action_two_hold][1] then
     physical_takeovers=physical_takeovers+1
    end
    if was and not watch then owner_released=owner_released+1 end
    if watch and watch.confirmed and not watch.counted_fixture then
     watch.counted_fixture=true;native_block_verified=native_block_verified+1
    end
    if e.mod._auto_block_active then
     active=active+1
     if not tti and (not active_impact or e.now>active_impact+e.s.CFG.GUARD_RELEASE_EXACT_IMPACT_GRACE)
         and (not watch or not watch.confirmed_t or e.now-watch.confirmed_t>=e.s._block_minimum_hold(e.ws)+.035) then
      stale=stale+1
     end
    end
    if e.T.reason and e.T.reason~='eligible' then
     denials[e.T.reason]=(denials[e.T.reason] or 0)+1
    end
    errors=math.max(errors,e.T.stats.errors)
    tick(frame,c,l)
    if real and before_action~=comp.current_action_name then
     if comp.current_action_name=='action_block' and not tti and not watch and not physical then
      guard_without_owner=guard_without_owner+1
     end
     if tpl.actions[before_action] and tpl.actions[before_action].kind=='sweep'
        and tpl.actions[comp.current_action_name] and tpl.actions[comp.current_action_name].kind=='windup'
        and damage_completed then linked_starts=linked_starts+1 end
    end
    if os.getenv("TRACE141") then print("TRACE",frame,before_action,comp.current_action_name,e.T.reason,e.last_trace,c[l.action_one_hold][1],c[l.action_one_release][1],e.mod._smart_melee_native_veto146,e.mod._smart_melee_charge_lock and e.mod._smart_melee_charge_lock.relinquished_reason138,e.last_error,e.mod._auto_block_required,e.mod._sd_block_watch and e.mod._sd_block_watch.sent_t,c[l.action_two_hold][1],parser:peek_next_input()) end
   end
   local function wait_for(predicate,max_frames)
    for _=1,max_frames do
     if predicate() then return true end
     step()
    end
    return predicate()
   end
   local function start_attack(kind)
    choose_edge(kind);e.plan_available=true
    assert(wait_for(function()return comp.current_action_name==e.edge.start_action end,75),
     weapon..' no native '..kind..' start: '..tostring(e.T.reason)..' action='..comp.current_action_name)
    e.plan_available=false
   end
   local function complete_attack(kind)
    local count=completed_sweeps
    start_attack(kind)
    assert(wait_for(function()return comp.current_action_name==e.edge.action_name end,120),
     weapon..' no native '..kind..' release: '..tostring(e.T.reason)..' action='..comp.current_action_name)
    local owned,why=tele.owns_active_sweep_r8(e.ctx,e.ws,e.mod._intent_epoch,e.mod.smart_time)
    if not owned then lost_without_defense=lost_without_defense+1 end
    assert(owned,'native sweep receipt missing: '..tostring(why))
    assert(wait_for(function()return completed_sweeps>count and comp.current_action_name=='none' end,130),
     weapon..' native sweep did not complete')
   end
   if real then
    if not mode:find('real_bench_',1,true) then
     e.s.os=setmetatable({clock=function()return 0 end},{__index=os})
    end
    local resume_frames=-1
    local sms=e.sms
    local function cached()
     return sms.update_plan(e.ws,sms.status(e.now,e.ws,e.ctx),e.now)
    end
    local function set_incoming(active)
     rec.tti=active and .018 or nil
     rec.safety_veto_proven=true
     rec.last_seen_t=e.now;rec.committed=active;rec.runtime_committed=active
     rec.intersects=active;rec.target_me=true;rec.action_known=true
     e.mod._last_scan_t=e.now
     e.mod._summary={melee=rec,melee_count=1,immediate=rec}
    end
    if mode:find('real_bench_',1,true)==1 then
     local iterations=tonumber(os.getenv('BENCH_ITERATIONS')) or 140
     local confirmed=0
     local iterations_fast=iterations*5
     local positive
     for _=1,4 do
      positive=cached()
      if positive then break end
      e.now=e.now+.051
     end
     assert(positive and positive.context,'planner warmup produced no plan')
     local function add(value) if value then confirmed=confirmed+1 end end
     local function successes() return confirmed end
     local actions,ws=tpl.actions,e.ws
     if mode=='real_bench_build' or mode=='real_bench_full_special' then
      if mode=='real_bench_full_special' then fixture.set_hp(475);fixture.set_powered_factor(2.4) end
      local status=sms.status(e.now,ws,e.ctx)
      return timed(function() add(sms.build_plan(ws,status,e.now)) end,iterations,successes)
     elseif mode=='real_bench_update' then
      return timed(function()
       e.mod._smart_melee_plan_cache_key=nil
       add(cached())
      end,iterations,successes)
     elseif mode=='real_bench_decision' then
      return timed(function()
       local ctx=sms.context(sms.status(e.now,ws,e.ctx),e.now)
       ctx.root_action='action_wield';ctx.weapon_template=tpl;ctx.template_name=weapon
       ctx.time_scale27=1;ctx.fixed_step27=1/60;ctx.root_elapsed=0;ctx.utility_cache={}
       ctx.frontier_cache={};ctx.activation_cache={}
       add(sms.decision_plan(actions,'action_wield',ctx,false))
      end,iterations,successes)
     elseif mode=='real_bench_positive' then
      return timed(function() add(cached()==positive) end,iterations_fast,successes)
     elseif mode=='real_bench_negative' then
      set_incoming(true)
      e.mod._smart_melee_plan_cache_key=nil
      assert(cached()==nil,'negative cache warmup succeeded unexpectedly')
      local hits=e.mod._smart_melee_plan_cache_hits135 or 0
      return timed(function() add(cached()==nil and (e.mod._smart_melee_plan_cache_hits135 or 0)>hits) end,iterations_fast,successes)
     elseif mode=='real_bench_special' or mode=='real_bench_search' then
      fixture.set_hp(475)
      fixture.set_powered_factor(2.4)
      local p=cached()
      assert(p and p.context,'special comparison has no context')
      local root=p.context.root_action
      local preferred,gain,_,evidence=sms.preferred_special_edge(actions,root,false,p.context)
      if mode=='real_bench_special' then
       assert(preferred and evidence,'special comparison has no preferred candidate')
       return timed(function()
        local _,sequence=sms.search(actions,root,false,p.context,2,0,{},
          {edges={p.first,preferred},preferred=preferred,gain=gain,evidence=evidence})
        add(#sequence>0)
       end,iterations,successes)
      end
      return timed(function()
       local _,sequence=sms.search(actions,root,false,p.context,e.s.CFG.SMART_MELEE_SOLVER_DEPTH,0,{})
       add(#sequence>0)
      end,iterations,successes)
     elseif mode=='real_bench_core' then
      return timed(function()
       step()
      end,iterations_fast,function() return window_completions end)
     elseif mode=='real_bench_existing' then
      step()
      local witness=e.mod._smart_melee_charge_lock
      assert(witness and witness.plan,'existing intent has no admitted plan')
      return timed(function()
       add(e:request() and e.T.active.plan==witness.plan)
      end,iterations_fast,successes)
     elseif mode=='real_bench_route' then
      assert(wait_for(function()
       local action=tpl.actions[comp.current_action_name]
       return action and action.kind=='sweep'
      end,120),'no active sweep for route benchmark')
      local p=cached()
      assert(p and p.context,'route has no full plan context')
      local count=0
      for _ in pairs(sms.native_chain_special_routes_next4(ws,nil,4) or {}) do count=count+1 end
      assert(count>0,'source graph has no parser-backed special route')
      return timed(function() add(sms.native_chain_special_routes_next4(ws,nil,4)~=nil) end,iterations,successes)
     elseif mode=='real_bench_guard_active' or mode=='real_bench_guard_terminal' then
      step(.15,true)
      step(.15-1/60)
      local watch=e.mod._sd_block_watch
      assert(watch and watch.confirmed,'native ACK absent')
      local hold=e.mod._block_hold_until
      local hold_reason=e.mod._block_hold_reason
      if mode=='real_bench_guard_terminal' then
       e.mod._summary={};e.mod._threat_ranked={};e.now=hold+.01
      end
      return timed(function()
       if mode=='real_bench_guard_active' then
        e.s._arbiter(e.now,e.ctx)
        add(e.mod._sd_block_watch==watch)
       else
        e.mod._sd_block_watch=watch;e.mod._block_hold_until=hold
        e.mod._block_hold_reason=hold_reason;e.mod._auto_block_required=true
        e.s._arbiter(e.now,e.ctx)
        add(not e.mod._sd_block_watch and not e.mod._auto_block_required)
       end
      end,iterations_fast,successes)
     end
     error('unknown benchmark mode')
    elseif mode=='real_cache' or mode=='real_no_plan_reason' or mode=='real_positive_cache' then
     local initial_context=comp.action_context_id
     local initial_native_action=comp.current_action_name
     set_incoming(mode~='real_positive_cache')
     local first,first_reason=cached()
     if mode=='real_no_plan_reason' then
      e.T:begin_frame()
      local admitted=e:request()
      return not first and not admitted and e.T.reason=='no-plan' and
       type(first_reason)=='string' and e.T.plan_reason142==first_reason,
       'plan='..tostring(first and first.first.kind)..'; final_reason='..tostring(first_reason)..
       '; trigger='..tostring(e.T.reason)..'; trigger_detail='..tostring(e.T.plan_reason142)
     end
     local before=e.mod._smart_melee_plan_cache_hits135 or 0
     local same=cached()
     local repeated=(e.mod._smart_melee_plan_cache_hits135 or 0)>before and same==first
     e.now=e.now+1/120
     set_incoming(mode=='real_positive_cache')
     local second,second_reason=cached()
     local correct=mode=='real_cache' and not first and second~=nil
      or mode=='real_positive_cache' and first~=nil and not second
     return repeated and correct and initial_context==comp.action_context_id
       and initial_native_action==comp.current_action_name,
      'first='..tostring(first and first.first.kind)..'; first_reason='..tostring(first_reason)..
      '; same_input_cache_hit='..tostring(repeated)..'; second='..tostring(second and second.first.kind)..
      '; second_reason='..tostring(second_reason)..'; native_context='..comp.action_context_id..'; delta_s=0.00833'
    elseif mode=='real_arc_off' then
     e.mod._threat_cache={}
     e.mod._smart_melee_arc_clear_since_t=e.now-40
     e.mod._last_scan_t=e.now
     local plan=sms.update_plan(e.ws,nil,e.now)
     return plan and plan.first._sms_special_behavior=='deactivation' and plan.aim_action==nil,
      'active='..tostring(cond.inventory_slot_component.special_active)..
      '; charges='..tostring(cond.inventory_slot_component.num_special_charges)..
      '; source_class='..tostring(tpl.weapon_special_class)..
      '; first='..tostring(plan and plan.first.action_name)..'; target=none'
    elseif mode=='real_context_changed' then
     local first=cached()
     assert(first and first.context.root_action=='action_wield','missing planner root')
     step()
     assert(tpl.actions[comp.current_action_name].kind=='windup','native start not observed')
     local second=cached()
     return second and first~=second and second.context.root_action==comp.current_action_name,
      'first_root='..first.context.root_action..'; next_root='..tostring(second and second.context.root_action)..
      '; native_context='..comp.action_context_id
    elseif mode=='real_budget' then
     local cpu_calls=0
     e.s.os=setmetatable({clock=function() cpu_calls=cpu_calls+1;return cpu_calls*.004 end},{__index=os})
     local plan,reason=cached()
     return not plan and reason=='planner-budget-cooperative-stop',
      'clock_injected_at_os_boundary=true; plan='..tostring(plan and plan.first.kind)..
      '; reason='..tostring(reason)..'; clock_calls='..cpu_calls
    elseif mode=='real_fallback_budget' then
     e.damage_available=false
     local elapsed=0
     local visited=0
     e.s.os=setmetatable({clock=function()return elapsed end},{__index=os})
     debug.sethook(function()
      if debug.getinfo(2,'f').func==sms.search then visited=visited+1;elapsed=.004 end
     end,'c')
     local ok,plan,reason=pcall(cached)
     debug.sethook()
     assert(ok,plan)
     return visited>0 and not plan and reason=='planner-budget-cooperative-stop',
      'fallback_entries='..visited..'; plan='..tostring(plan and plan.first.kind)..'; reason='..tostring(reason)
    elseif mode=='real_fresh_physical' then
     step(.15,true)
     step(.15-1/60)
     assert(e.mod._sd_block_watch and e.mod._sd_block_watch.confirmed,'native ACK missing')
     step(.15-2/60,false,{action_two_hold=true})
     return not e.mod._sd_block_watch and e.mod._physical_rmb_held==true and c[l.action_two_hold][1]==true,
      'terminal_watch='..tostring(not e.mod._sd_block_watch)..'; physical_rmb='..tostring(e.mod._physical_rmb_held)..
      '; raw_preserved='..tostring(c[l.action_two_hold][1])..'; action='..comp.current_action_name
    elseif mode:find('real_finish',1,true)==1 then
     local function late_sweep()
      local action=tpl.actions[comp.current_action_name]
      return action and action.kind=='sweep'
       and action.damage_window_end-(e.now-comp.start_t)>0.075
       and action.damage_window_end-(e.now-comp.start_t)<=0.12
     end
     assert(wait_for(late_sweep,150),'native sweep never reached finish window')
     local prior_window=window_completions
     local prior_full=completed_sweeps
     if mode=='real_finish_hard' then
      rec.hard_disabler=true
     end
     step(.50,true)
     local stats=e.mod._sd_stats
     local accepted=stats.melee49_finish_sweep or 0
     local calls=stats.melee49_finish_calls or 0
     local rejected=stats.melee49_finish_rejected_hard_threat or 0
     -- Fixture removes the target only after finish was evaluated, so the
     -- current sweep can end naturally without chaining into the next one.
     e.status_available=false
     local full=wait_for(function() return completed_sweeps>prior_full end,100)
     return calls>0 and (mode=='real_finish_hard' and accepted==0 and rejected>0
       or mode~='real_finish_hard' and accepted==1 and full and window_completions>prior_window),
      'calls='..calls..'; accepted='..accepted..'; rejected_hard='..rejected..
      '; native_window_completed='..tostring(window_completions>prior_window)..'; native_action_completed='..tostring(full)
    elseif mode=='real_special_compare' then
     fixture.set_hp(25)
     local low=cached()
     fixture.set_hp(475)
     fixture.set_powered_factor(2.4)
     local high=cached()
     local first=high and high.first
     local root=tpl.actions.action_wield
     local offered=0
     for _,edge in ipairs(sms.decision_edges(tpl.actions,'action_wield')) do
      if edge.kind=='special' or edge.kind=='special_hold' or edge._sms_special_lane then offered=offered+1 end
     end
     local preferred,gain,_,evidence
     if high then
      preferred,gain,_,evidence=sms.preferred_special_edge(tpl.actions,'action_wield',false,high.context)
     end
     return low and (low.first.kind=='light' or low.first.kind=='heavy')
      and first and offered>0 and root~=nil and tpl.actions[first.action_name]~=nil,
      weapon..'; one_hit_target='..tostring(low and low.first.action_name)..
      '; sustained_target='..tostring(first and first.action_name)..'; special_candidates='..offered..
      '; preferred_special='..tostring(preferred and preferred.action_name)..'; gain='..tostring(gain)..
      '; native_breakpoint_gain='..tostring(evidence and evidence.breakpoint_gain)..
      '; damage=controlled_fixture'
    elseif mode=='real_powered' or mode=='real_commitment' then
     if mode=='real_powered' then fixture.set_powered_factor(4);fixture.set_hp(1500) end
     local planned=cached()
     assert(planned and planned.first,'first plan absent')
     step()
     local lock=e.mod._smart_melee_charge_lock
     assert(lock and lock.plan and lock.plan.first,'existing commitment not created')
     local generation=e.mod._smart_melee_plan_generation22
     local entered=wait_for(function()
      local action=tpl.actions[comp.current_action_name]
      return action and action.kind=='sweep'
     end,100)
     local actual=comp.current_action_name
     return entered and actual==lock.plan.first.action_name
      and e.mod._smart_melee_plan_generation22==generation
      and (mode~='real_powered' or cond.inventory_slot_component.special_active
       and tpl.actions[started[1].name].action_condition_func~=nil),
      'selected='..planned.first.action_name..'; actual='..actual..'; powered='..tostring(cond.inventory_slot_component.special_active)..
      '; windup='..started[1].name..'; lane='..tostring(planned.first._sms_special_lane==true)..'; existing_plan_reused='..
      tostring(e.mod._smart_melee_plan_generation22==generation)
    end
    local function detail()
     local row={}
     for why,n in pairs(denials) do row[#row+1]=why..':'..n end
     table.sort(row)
     local n=#started
     if os.getenv('COMBO_CSV') then
      for _,t in ipairs(native_transitions) do
       print('TRANSITION,'..weapon..','..table.concat(t,','))
      end
     end
     return string.format('%s; frames=%d; starts=%d; completed_windows=%d; full_native_completions=%d; linked_starts=%d; early_sweeps=%d; unneeded_guard_starts=%d; plans=%d; cache_hits=%d; guard_ack=%d; guard_terminal=%d; native_guard_exits=%d; finish_calls=%d; finish=%d; stale_guard_frames=%d; resume_frames=%d; errors=%d; error=%s; action=%s; denials=%s',
      weapon,frame-599,n,window_completions,completed_sweeps,linked_starts,early_sweeps,guard_without_owner,e.mod._smart_melee_plan_generation22 or 0,
      e.mod._smart_melee_plan_cache_hits135 or 0,native_block_verified,owner_released,block_ends,
      (e.mod._sd_stats or {}).melee49_finish_calls or 0,(e.mod._sd_stats or {}).melee49_finish_sweep or 0,stale,resume_frames,errors,tostring(e.last_error),
      comp.current_action_name,table.concat(row,','))..'; negative_hits='..negative_hits..'; preferred_matches='..preference_matches..'; manual_frames='..physical_takeovers
    end
    if mode=='real_long' then
     local schedule={ [100]=true,[310]=true,[520]=true }
     local threat_start
     for i=1,750 do
      if schedule[i] then threat_start=i end
      local tti=threat_start and .26-(i-threat_start)/60 or 0
      if i>=650 and i<=666 then step(nil,false,{action_two_hold=true})
      else step(tti>0 and tti or nil,schedule[i]) end
     end
     return window_completions>=12 and linked_starts>=8 and native_block_verified>=2
       and owner_released>=2 and block_ends>=2 and physical_takeovers==17
       and guard_without_owner==0 and errors==0,
       detail()
    end
    if mode=='real_transitions' or mode=='real_preferred' or mode=='real_planner_executor' then
     local completed=wait_for(function() return window_completions>=6 end,620)
     return completed and linked_starts>=3 and errors==0 and early_sweeps==0
      and (mode~='real_preferred' or preference_matches>0),
      detail()
    end
    if not wait_for(function() return window_completions>=2 end,300) then return false,detail() end
    local before=window_completions
    step(.15,true)
    for j=1,13 do step(.15-j/60>0 and .15-j/60 or nil) end
    if not wait_for(function() return block_ends>0 and not e.T:busy(e.now) end,100) then return false,detail() end
    local terminal=frame
    local count=#started
    if not wait_for(function() return #started>count end,120) then return false,detail() end
    resume_frames=frame-terminal
    local resumed=wait_for(function() return window_completions>=before+4 end,420)
    return resumed and errors==0 and native_block_verified==1 and owner_released==1
      and guard_without_owner==0 and early_sweeps==0,detail()
   elseif mode=='light' then
    complete_attack('light')
    return errors==0,weapon..'; completed_native_light='..completed_sweeps
   elseif mode=='manual' or mode=='unknown' then
    start_attack('heavy')
    local lost=e.mod._smart_melee_charge_lock
    if mode=='manual' then step(nil,false,{action_two_hold=true})
    else step(nil,false,{action_one_release='missing'}) end
    local physical_held=c[l.action_two_hold][1]
    if mode=='unknown' then l.action_one_release=assert(lookup.action_one_release) end
    step()
    local resumed=c[l.action_one_hold][1]
    return lost and lost.input_lost138==true and not resumed and physical_held==(mode=='manual'),
     tostring(mode)..'; previous_hold_lost='..tostring(lost and lost.input_lost138)..'; resumed='..tostring(resumed)..'; physical_rmb='..tostring(physical_held)
   elseif mode=='unconfirmed' then
    h._action_kind_condition_funcs.block=function()return false end
    e.plan_available=false
    step(.15,true)
    local watch=e.mod._sd_block_watch
    assert(watch and watch.sent_t and not watch.confirmed,'expected actual input write without native block')
    local expires=e.mod._block_hold_until
    while e.now<expires+.03 do step() end
    local terminal=e.mod._sd_block_watch==nil and not e.mod._auto_block_required and not e.T:busy(e.now)
    return terminal and native_block_verified==0 and block_ends==0,
     'sent=true; native_ack='..native_block_verified..'; watch_terminal='..tostring(terminal)
   elseif mode=='protection' then
    e.plan_available=false
    step(.15,true)
    assert(comp.current_action_name=='action_block','native guard did not start')
    step(.15-1/60)
    local watch=e.mod._sd_block_watch
    assert(watch and watch.confirmed,'native block receipt missing')
    keywords.unkillable=true
    local protection=e.mod.smart_api:forecast_protection(e.unit)
    assert(protection.state=='ACTIVE_DEATH_PROTECTION' and not protection.damage_immune)
    rec.fixture_profile={push_template='fixture-native-push'}
    local still_protected=e.mod._sd_protected_ordinary_r7(e.ctx,rec)
    rec.fixture_profile={}
    local proves_soft=e.mod._sd_protected_ordinary_r7(e.ctx,rec)
    step(.15-2/60)
    local minimum_preserved=e.mod._sd_block_watch==watch and c[l.action_two_hold][1]==true
    assert(wait_for(function()return comp.current_action_name=='none' end,70),'guard did not finish')
    local released=e.mod._sd_block_watch==nil and not e.mod._auto_block_required and (e.mod._input_veto_until or 0)<=e.now
    keywords.unkillable=nil
    assert(e.mod.smart_api:forecast_protection(e.unit).state=='NORMAL','expired protection still active')
    step() -- observed one native release frame before the next incoming swing
    step(.15,true)
    local restarted=comp.current_action_name=='action_block'
    return minimum_preserved and released and proves_soft and not still_protected and restarted,
     'native_hold_preserved='..tostring(minimum_preserved)..'; terminal='..tostring(released)
      ..'; soft_policy='..tostring(proves_soft)..'; displacement_excluded='..tostring(not still_protected)
      ..'; guard_after_expiry='..tostring(restarted)
   elseif mode=='weapon' or mode=='special_heavy' then
    complete_attack('heavy')
    return errors==0,weapon..'; sweep='..e.edge.action_name..'; completed_native_heavy='..completed_sweeps..'; core=all_input_frames'
   end
   local max_release_to_start=0
   for _=1,3 do
    complete_attack('heavy')
    start_attack('heavy')
    step(.15,true)
    if comp.current_action_name~='action_block' then step(.15-1/60) end
    assert(comp.current_action_name=='action_block','native block start missing: '..comp.current_action_name)
    for j=1,13 do
     if j==4 then step(.32,true)
     elseif j>4 then step(.32-(j-4)/60)
     else step(.15-j/60) end
    end
    assert(wait_for(function()return comp.current_action_name=='none' end,120),'block release not accepted by native parser')
    assert(not e.mod._auto_block_required and not e.T:busy(e.now),'terminal owner still busy')
    local release_frame=frame
    complete_attack('heavy')
    local last_start=started[#started-1]
    max_release_to_start=math.max(max_release_to_start,math.floor(last_start.t*60+.5)-release_frame)
    next_after_block=next_after_block+1
   end
   local d={}
   for why,count in pairs(denials) do d[#d+1]=why..':'..count end
   table.sort(d)
   return errors==0 and block_ends==3 and native_block_verified==3 and next_after_block==3
      and completed_sweeps==6 and cancelled_windups==3 and owner_released==3 and lost_without_defense==0,
    string.format('frames=%d;guard_frames=%d;stale_guard_frames=%d;native_completions=%d;cancelled_windups=%d;native_block_ends=%d;native_block_ack=%d;owner_released=%d;next_after_defense=%d;max_release_to_start_frames=%d;unjustified_offense_loss=%d;errors=%d;denials=%s',
     frame-599,active,stale,completed_sweeps,cancelled_windups,block_ends,native_block_verified,owner_released,next_after_block,max_release_to_start,lost_without_defense,errors,table.concat(d,','))
  end
  local function execute(frame)
   e.now=frame/60;e.T:begin_frame();if not e:request() then return false,'trigger:'..tostring(e.T.reason) end
   c,l=e:cache();local used=e.s._smart_melee_apply_input(c,l,1,e.now,e.ctx,e.ws,false,e.physical)
   if not used then return false,'executor:'..tostring(e.mod._smart_melee_native_veto146)..':'..tostring(e.last_trace) end
   e.T:executed(used);e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l);return true
  end
  local ok,why=execute(600);if not ok then return false,'neutral '..why end
  lock=e.mod._smart_melee_charge_lock;r=lock and lock.request21;assert(lock and r and r.accepted_phases21.hold,'executor no commitment')
  e.plan_available=false
  ok,why=execute(601);if not ok then return false,'pending '..why end;tick(601,c,l);assert(comp.current_action_name==e.edge.start_action)
  for frame=602,650 do
   ok,why=execute(frame);if not ok then return false,'windup frame '..frame..' '..why end;tick(frame,c,l)
   if comp.current_action_name==e.edge.action_name then sweep_frame=frame;break end
  end
  assert(sweep_frame and r.accepted_phases21.release==true,'executor did not release')
 else
  lock,r,c,l=e:start();e.plan_available=false
  e.now=601/60;e.T:begin_frame();if not e:request() then return false,'pending native root rejected: '..tostring(e.T.reason) end
  c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r));e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l);e.T:executed(true)
  tick(601,c,l);assert(comp.current_action_name==e.edge.start_action,'native start not produced: '..comp.current_action_name)
  for frame=602,627 do
   e.now=frame/60;e.T:begin_frame();assert(e:request(),'owned windup lost: '..tostring(e.T.reason));assert(e.sms.same_owned_windup138(lock,e.ctx,e.ws),'no native witness')
   c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r));e.sms.settle_charge_frame139(e.ctx,e.ws,e.now,c,1,l);e.T:executed(true);tick(frame,c,l)
  end
  e.now=628/60;e.T:begin_frame();assert(e:request(),e.T.reason);c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=false},{key='action_one_release',value=true}},r))
  e.sms.note_attack_intent(e.ws,e.edge,e.now,e.plan,r);e.sms.swing_input_written146(e.ws,e.edge,e.now,'action_one_hold');assert(r.accepted_phases21.release==true and e.mod._smart_melee_last_intent.event_id)
  tick(628,c,l);sweep_frame=628
 end
 assert(comp.current_action_name==e.edge.action_name,'native release did not start sweep: '..comp.current_action_name);assert(comp.used_input=='action_one_hold','native raw mismatch');assert(tele.owns_active_sweep_r8(e.ctx,e.ws,1,e.mod.smart_time),'observer not owned')
 -- Full production arbiter and actual Core callback on same native component.
 local rec=arbiter_context(e);e.mod.smart_api.lifecycle=function()end;e.mod.smart_api.effectiveness=function()end;e.mod.smart_api.learning=function()end;rec.tti=.6;local finish_frame=sweep_frame+12;e.now=finish_frame/60;e.mod._smart_melee_rmb_mode=false;e.mod.smart_time.poll=function()end;e.s._training_counter_mode=function()return false end;e.s._check_input_schema=function()end;e.s._scan=function(t)e.s._arbiter(t,e.ctx)end;e.s._auto_med_note_player_activity=function()end
 PlayerCharacterConstants={wield_inputs={}};loadmod('SmartCombatCore','SmartCombatInputAndLifecycle_02')(e.s)
 c,l=e:cache();local input_handler={_frame=finish_frame,_player={player_unit=e.unit},_action_lookup=l};e.hooks._parse_input(input_handler,c,e.service,1)
 local finish=e.mod._sd_stats.melee49_finish_sweep or 0;assert(finish==1,'actual arbiter refused finish: '..tostring(finish));assert(not e.mod._pending_block_unit and c[l.action_two_hold][1]==false,'block after finish')
 tick(finish_frame,c,l)
 local final_frame=sweep_frame+92;for frame=finish_frame+1,final_frame do c,l=e:cache();tick(frame,c,l)end
 assert(damage_completed and completed and comp.current_action_name=='none','native completion missing');assert(not tele.owns_active_sweep_r8(e.ctx,e.ws,1,e.mod.smart_time),'stale sweep ownership')
 e.sms.observe_charge_lifecycle138(e.ctx,e.ws,e.now);assert(e.mod._smart_melee_charge_lock==nil,'stale charge lock')
 -- Next legal start through actual native parser+handler. Physical user input
 -- boundary, not a fabricated ACK; synthetic next planning not asserted.
 c,l=e:cache()
 if use_executor then
  e.plan_available=true;e.now=(final_frame+1)/60;e.mod._summary={};e.mod._threat_cache={};e.mod.smart_api.threats=function()return {}end
  input_handler._frame=final_frame+1;input_handler._action_lookup=l
  e.hooks._parse_input(input_handler,c,e.service,1)
  assert(c[l.action_one_hold][1]==true,'next auto start not committed: '..tostring(e.T.reason))
 else c[l.action_one_hold][1]=true end
 tick(final_frame+1,c,l);assert(comp.current_action_name==e.edge.start_action,'next native action not started')
 return true,'native combataxe_p1_m3 action graph; actual parser+handler, real reset/exit methods and hooks, real Core callback+arbiter; finish='..finish..'; native completion+next '..(use_executor and 'Core auto' or 'physical')..' start; engine action-object/geometry boundaries; executor='..tostring(use_executor==true)
end
run('native_axe_pipeline',function()return native_axe_pipeline(false)end)
run('native_axe_executor_pipeline',function()return native_axe_pipeline(true)end)
run('native_core_light_pipeline',function()return native_axe_pipeline(true,'combataxe_p1_m3','light')end)
run('native_core_manual_takeover',function()return native_axe_pipeline(true,'combataxe_p1_m3','manual')end)
run('native_core_unknown_input',function()return native_axe_pipeline(true,'combataxe_p1_m3','unknown')end)
run('native_core_block_unconfirmed',function()return native_axe_pipeline(true,'combataxe_p1_m3','unconfirmed')end)
run('native_core_protection_lifecycle',function()return native_axe_pipeline(true,'combataxe_p1_m3','protection')end)
run('native_core_chainaxe_special_heavy',function()return native_axe_pipeline(true,'chainaxe_p1_m1','special_heavy')end)
run('native_core_multi_cycles',function()return native_axe_pipeline(true,'combataxe_p1_m3','multi')end)
for _, weapon_name in ipairs({'powermaul_p1_m2','powermaul_2h_p1_m2','chainaxe_p1_m1','powersword_p1_m1','forcesword_p1_m1'}) do
 run('native_core_heavy_'..weapon_name,function()return native_axe_pipeline(true,weapon_name,'weapon')end)
end
run('bench_reservation',function()
 local e=env();defense(e)
 local rec={unit=e.target,tti=.15,committed=true,intersects=true,action='melee_attack',_v47_attack_episode=1,scratchpad={attack_event='attack_a',attack_index=1,start_time=9.9,attack_timing=10.15}}
 e.s._reserve_block(rec,e.now);e.mod._threat_cache={[e.target]=rec}
 local function loop(n) for _=1,n do e.mod._sd_expire_reservation_r7(10.03,e.ctx,e.ws) end end
 loop(1000);collectgarbage('collect');local a=os.clock();loop(20000);local sec=os.clock()-a
 collectgarbage('collect');collectgarbage('stop');local before=collectgarbage('count');loop(20000);local kb=collectgarbage('count')-before;collectgarbage('restart')
 return e.mod._pending_block_unit==e.target,string.format('iterations=20000;cpu_s=%.8f;allocated_kib_proxy=%.3f',sec,kb)
end)

local function guard_forecast(same_attack)
 local e,rec=guard_fixture()
 e.s._arm_block_hold(e.now,rec,false,.10)
 local watch=e.mod._sd_block_watch
 local old=e.mod._block_hold_until
 -- Live cache refresh mutates the same record. Change generation only for a new attack.
 e.now=e.now+.05;e.scan=e.now;rec.last_seen_t=e.now;rec.tti=.33
 if not same_attack then rec.action_start_t=e.now end
 e.mod._summary.immediate=nil
 e.s._arbiter(e.now,e.ctx)
 local after=e.mod._block_hold_until
 local result=same_attack and after>old or not same_attack and after<=old
 return result,string.format('deadline_before=%.3f;deadline_after=%.3f;same_watch=%s',old,after,tostring(e.mod._sd_block_watch==watch))
end
run('guard_same_native_forecast_refresh',function()return guard_forecast(true)end)
run('guard_new_attack_does_not_extend_prior_owner',function()return guard_forecast(false)end)
run('guard_unsent_pulse_terminal',function()
 local e,rec=guard_fixture()
 e.s._arm_block_hold(e.now,rec,false,.10)
 local old=e.mod._block_hold_until
 e.s._arm_input_veto(e.now,1,nil,'independent')
 e.now=old+.01;e.scan=e.now
 e.mod._summary={};e.mod._threat_ranked={}
 e.s._arbiter(e.now,e.ctx)
 return not e.mod._sd_block_watch and not e.mod._auto_block_required and e.mod._input_veto_until==11,
  'watch='..tostring(e.mod._sd_block_watch~=nil)..'; required='..tostring(e.mod._auto_block_required)..'; veto='..tostring(e.mod._input_veto_until)
end)
run('heavy_new_attack_veto_is_not_pending_hold_veto',function()
 local e=env();local lock=e:start()
 e.s._manual_attack_would_break_defense=function()return true end -- boundary: predictive NEW-LMB policy vetoes
 e.now=10.02;e.plan_available=false;e.T:begin_frame()
 assert(e:request(),e.T.reason)
 local pass=e.T:commit(e.ctx,e.ws,e.now,e.T.active.status,e.plan.aim_action)
 return pass==true and not lock.input_lost138,'reason='..tostring(e.T.reason)
end)

run('finish_inactive_unknown_physical',function()
 local e=observed_sweep()
 local rec=arbiter_context(e)
 e.now=10.45;e.mod._physical_rmb_held=nil;e.mod._smart_melee_rmb_mode=false
 local ok,reason=e.mod._melee49_finish(e.ctx,e.ws,rec,e.now)
 return not ok and reason=='inactive_mode' and e.mod._sd_stats['melee49_finish_mode137_physical-unknown']==1,
  'actual finish policy reason='..tostring(reason)..'; detail=physical-unknown'
end)
run('guard_pending_independent_veto',function()
 local e,rec=guard_fixture()
 e.s._reserve_block(rec,e.now)
 e.s._arm_input_veto(e.now,.14,nil,'pending_block')
 e.s._arm_input_veto(e.now,.73,nil,'independent')
 e.now=e.now+.05;rec.action_start_t=e.now
 e.mod._sd_expire_reservation_r7(e.now,e.ctx,e.ws)
 local blocked=e.T:busy(e.now)
 e.now=10.74
 local open=not e.T:busy(e.now)
 return not e.mod._pending_block_unit and e.mod._v47_pending_veto134==0
  and e.mod._input_veto_until==10.73 and blocked and open,
  'pending ended without write or ACK; independent veto preserved then expired'
end)
run('ranged_special_runtime_value',function()
 local player,enemy={},{}
 local mod={hook_safe=function()end,command=function()end,info=function()end}
 local native_env={ws={slot='slot_secondary',template_name='shotgun_p1_m2'}}
 local handler,_,_,nreq,registry,source=native_handler_fixture(native_env)
 local action_source=source('scripts/utilities/action/action.lua')
 local power=assert(action_source:match('(Action%.power_level = function.-\nend)'))
 local power_settings=source('scripts/settings/damage/power_level_settings.lua')
 local power_floor=assert(power_settings:match('power_level_settings%.default_power_level = (%d+)'))
 Action={};assert(load('local _fire_configs_temp={}\nlocal DEFAULT_POWER_LEVEL='..power_floor..'\n'..power))()
 local function names()return setmetatable({},{__index=function(_,key)return key end})end
 local base='scripts/settings/equipment/'
 table.make_unique=function()end -- registry checks are engine-only
 table.clone=function(t)local c={};for k,v in pairs(t)do c[k]=v end;return c end
 table.add_missing=function(a,b)for k,v in pairs(b)do if a[k]==nil then a[k]=v end end;return a end
 table.merge=function(a,b)for k,v in pairs(b)do a[k]=v end;return a end
 table.is_empty=function(t)return next(t)==nil end
 registry['scripts/settings/damage/armor_settings']={types=names()}
 registry['scripts/settings/damage/damage_settings']={damage_types=names()}
 registry['scripts/settings/damage/damage_profile_templates']={shotgun_slug_special={}}
 registry['scripts/settings/effects/line_effects']={}
 registry['scripts/settings/projectile/projectile_templates']={}
 registry[base..'footstep/footstep_intervals_templates']={}
 registry[base..'haptic_trigger_templates']={ranged={}}
 registry[base..'smart_targeting_templates']={}
 registry[base..'weapon_traits/weapon_traits_bespoke_shotgun_p1']={}
 registry[base..'weapon_templates/weapon_trait_templates/weapon_trait_templates']={}
 registry[base..'weapon_templates/weapon_tweak_template_settings']={template_types=names()}
 local shells=nreq(base..'weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates').base_templates
 local shell_source=source('scripts/settings/projectile/shotshell_templates.lua')
 for _,name in ipairs({'shotgun_p1_m2_assault','shotgun_p1_m2_killshot'}) do
  local definition=assert(shell_source:match('(shotshell_templates%.'..name..' = {.-\n})'))
  assert(load(definition,'@native shotshell '..name,'t',{shotshell_templates=shells,armor_types=names(),
   DamageProfileTemplates=registry['scripts/settings/damage/damage_profile_templates']}))()
 end
 registry['scripts/settings/projectile/shotshell_templates']=shells

 local full=source(base..'weapon_templates/shotguns/shotgun_p1_m2.lua')
 local stop=assert(full:find('weapon_template.anim_state_machine_3p',1,true))
 local template=assert(load(full:sub(1,stop-1)..'\nreturn weapon_template','@native shotgun_p1_m2','t',
  setmetatable({require=nreq},{__index=_G})))()
 local actions=template.actions
 local shot,loader=actions.action_shoot_hip,actions.action_weapon_special
 local config=shot.fire_configuration
 local normal_shell,slug=config.shotshell,config.shotshell_special
 local original_type=config.damage_type
 local ctx,ws={unit=player},{slot='slot_secondary',template_name='shotgun_p1_m2',template=template,
  action_context_id146=1,action_start_t=9,slot_component={special_active=false}}
 local hp=230
 local shared=setmetatable({mod=mod,_health_alive=function()return true end,
  _breed=function()return {},'fixture_minion',{}end,_safe_setting=function(_,d)return d end,
  _now=function()return 10 end,_current_health=function()return hp end,_estimate_noncrit_damage=function(_,_,_,data,opts)
   assert(opts.damage_action~=shot and opts.damage_action.fire_configuration~=config)
   assert(opts.damage_action.fire_configuration.damage_type==slug.damage.impact.damage_type)
   assert(opts.damage_action.fire_configuration.shotshell==slug and data.damage_profile==slug.damage.impact.damage_profile)
   return 260 -- deterministic native damage-calculation boundary
  end}, {__index=_G})
 CLASS={PlayerUnitSmartTargetingExtension={},DestructibleExtension={},StateGameplay={}}
 Breed={is_minion=function()return true end}
 ScriptUnit={has_extension=function(unit,kind)if unit==player and kind=='weapon_system' then return {_action_handler=handler} end end}
 mod._fire_cycle=loadmod('SmartAiming','SmartFireCycle')
 loadmod('SmartAiming','SmartAimingRuntimeAndLifecycle')(shared)
 local hint={unit=enemy,normal_template_ref137=ws.template,normal_unit135=player,
  normal_context137=1,normal_start137=9,normal_at135=10,native_damage22=90,target_health=hp,
  normal_shot_interval137=.8,normal_fire_action137=shot,normal_fire_name137='action_shoot_hip',distance=8,hit_zone='torso'}
 mod._target=hint
 local value=mod.smartdefense_enemy_hint(ctx,ws,loader,10).special_value137
 local same=mod.smartdefense_enemy_hint(ctx,ws,loader,10).special_value137==value
 local expired=mod.smartdefense_enemy_hint(ctx,ws,loader,10.2).special_value137==nil
 hp=80;hint.target_health=hp
 local one_hit=mod.smartdefense_enemy_hint(ctx,ws,loader,10).special_value137==nil
 local untouched=actions.action_shoot_hip==shot and shot.fire_configuration==config
  and config.shotshell==normal_shell and config.shotshell_special==slug and config.damage_type==original_type
 return value and value.special==260 and value.normal==90 and value.interval==.35 and value.load_time==1.5 and same and expired and one_hit and untouched,
  'production SmartAiming hint + special_value137 + SmartFireCycle; cache='..tostring(value~=nil and same)..'; expiration='..tostring(expired)
   ..'; interval='..tostring(value and value.interval)..'; load='..tostring(value and value.load_time)..'; normal_one_hit_skipped='..tostring(one_hit)..'; source_native_fields_untouched='..tostring(untouched)
end)

local function special_comparison(utility)
 local e=env();local sms=e.sms
 local normal={kind='light',action_name='sweep',chain_key='light_attack'}
 local special={kind='special',action_name='primer',chain_key='special_action'}
 local actions=e.ws.template.actions
 actions.primer={kind='sweep',damage_window_start=.2,total_time=.6}
 local cfg=e.s.CFG
 cfg.SMART_MELEE_SOLVER_DEPTH=2;cfg.SMART_MELEE_SOLVER_HORIZON=2
 cfg.SMART_MELEE_SOLVER_MIN_STEP=.1;cfg.SMART_MELEE_SOLVER_DISCOUNT=.65
 loadmod('SmartMelee','SmartMeleeChainSearch')(e.s)
 loadmod('SmartMelee','SmartMeleeCombatPlanner')(e.s)
 e.s._sd_weapon_action_elapsed=function()return 1 end
 e.s._melee_action_direct_damage=function(action)return action and action.kind=='sweep' end
 e.mod.info=function()end
 sms.context=function(status,now)return {status=status,now=now} end
 sms.native_attack_protocol146=function()return true end
 sms.runtime_moveset_signature=function()return 'fixture',2,{}end
 sms.is_transonic_mode_template=function()return false end
 sms.is_mechanicus_power_sword_template=function()return false end
 sms.is_shock_maul_direct_special=function(action)return action==actions.primer end
 sms.runtime_special_state=function()return {ready=true}end
 sms.weapon_special_effect_score=function()return 0 end
 sms.decision_edges=function(_,action)return action=='root' and {normal,special} or {} end
 sms.special_behavior=function()return 'direct' end
 sms.direct_primer_special_marginal=function()return {useful=true,score=.5,utility_gain=0}end
 sms.action_features=function()return {direct=true}end
 sms.frontier_value=function()return 6,20 end
 sms.reachable_frontier_snapshot=function()return {value=6}end
 sms.attack_utility=function(action)if action==actions.primer then return utility end;return 6 end
 sms.edge_time=function(edge)return edge==special and .5 or .2 end
 sms.decision_plan=function(_,_,ctx)return {first=normal,sequence={normal},context=ctx,aim_action=actions.sweep,score=6}end
 local plan=sms.build_plan(e.ws,e.status(),e.now)
 return plan and plan.first,normal,special
end
run('special_weak_yields_to_normal',function()
 local winner,normal=special_comparison(2)
 return winner==normal,'actual preferred policy and planner comparison; bounded action utility; chosen='..tostring(winner and winner.action_name)
end)
run('special_high_value_selected',function()
 local winner,_,special=special_comparison(15)
 return winner==special,'actual preferred policy and planner comparison; bounded action utility; chosen='..tostring(winner and winner.action_name)
end)
run('dodge_cooldown_owner_terminal',function()
 local e=env();defense(e)
 local settle=e.mod._sd_settle_dodge_cooldown141
 if not settle then return false,'production 140 expiration trims aggregate deadline; no request provenance' end
 e.mod._dodge_request_t=10;e.mod._dodge_next_t=10.8
 e.mod._sd_dodge_cooldown141={request=10,deadline=10.8,previous=10.5}
 settle(10.2,false)
 local cancelled=e.mod._dodge_next_t==10.5
 e.mod._dodge_request_t=10.4;e.mod._dodge_next_t=11
 e.mod._sd_dodge_cooldown141={request=10.4,deadline=10.9,previous=10.5}
 settle(10.6,false)
 local independent=e.mod._dodge_next_t==11
 e.mod._sd_dodge_cooldown141={request=10.4,deadline=11,previous=10.5}
 settle(10.6,true)
 return cancelled and independent and not e.mod._sd_dodge_cooldown141 and e.mod._dodge_next_t==11,
  'production settlement; cancelled restores prior lock, later lock survives, confirmed retains post-lock'
end)
run('optional_special_does_not_replace_committed_heavy',function()
 local e=env();local lock=e:start()
 e:windup()
 local replans=0
 e.sms.update_plan=function()
  replans=replans+1
  return {first={kind='special',action_name='primer'},aim_action={kind='sweep'}}
 end
 e.now=e.now+1/60;e.T:begin_frame()
 local accepted=e:request()
 return accepted and e.T.active.plan==lock.plan and replans==0,
  'owned native windup retains its original plan; optional special proposals requested='..replans
end)
run('bench_guard_arbiter',function()
 local e,rec=guard_fixture()
 e.s._arm_block_hold(e.now,rec,false,.15)
 e.now=e.now+.05;e.scan=e.now
 rec.last_seen_t=e.now;rec.tti=.2
 e.mod._summary.immediate=nil
 local function loop(n) for _=1,n do e.s._arbiter(e.now,e.ctx) end end
 loop(1000);collectgarbage('collect');local start=os.clock();loop(20000);local sec=os.clock()-start
 collectgarbage('collect');collectgarbage('stop');local before=collectgarbage('count')
 loop(20000);local kb=collectgarbage('count')-before;collectgarbage('restart')
 return e.mod._sd_block_watch~=nil and e.mod._auto_block_required==true,
  string.format('iterations=20000;cpu_s=%.8f;allocated_kib_proxy=%.3f',sec,kb)
end)

for _,weapon in ipairs({'combataxe_p1_m3','powermaul_p1_m2','powermaul_2h_p1_m2','chainaxe_p1_m1','powersword_p1_m1','forcesword_p1_m1'}) do
 run(weapon=='combataxe_p1_m3' and 'real_planner_continuous_combo' or 'real_planner_'..weapon,
  function() return native_axe_pipeline(true,weapon,'real_continuous') end)
end

for _,case in ipairs({
 {'real_planner_multiple_native_transitions','real_transitions'},
 {'real_planner_and_executor','real_planner_executor'},
 {'real_planner_after_guard_release','real_continuous'},
 {'real_planner_negative_cache_invalidation','real_cache'},
 {'real_planner_positive_cache_invalidation','real_positive_cache'},
 {'real_planner_current_context_changed','real_context_changed'},
 {'real_planner_preferred_next_action','real_preferred'},
 {'real_planner_budget_exhaustion','real_budget'},
 {'real_fallback_search_budget_exhaustion','real_fallback_budget'},
 {'real_planner_long_fixed_timeline','real_long'},
 {'actual_no_plan_reason_propagation','real_no_plan_reason'},
 {'guard_runtime_then_release','real_continuous'},
 {'guard_fixed_and_arbiter_same_snapshot','real_same_snapshot'},
 {'guard_fixed_fresh_physical_input','real_fresh_physical'},
 {'finish_secondary_melee_record','real_finish_secondary'},
 {'finish_hard_emergency_preemption','real_finish_hard'},
 {'finish_actual_native_completion','real_finish'},
 {'special_existing_commitment_preserved','real_commitment'},
 {'special_powered_lane_lifecycle','real_powered','chainaxe_p1_m1'},
 {'special_arc_manual_off_without_target','real_arc_off','powermaul_p3_m1'},
}) do
 run(case[1],function() return native_axe_pipeline(true,case[3] or 'combataxe_p1_m3',case[2]) end)
end
run('guard_same_owner_updated_forecast',function()return guard_forecast(true)end)
run('guard_new_native_owner',function()return guard_forecast(false)end)

run('special_full_planner_comparison',function()
 local details={}
 local passed=0
 for _,weapon in ipairs({'powermaul_p1_m2','powermaul_2h_p1_m2','chainaxe_p1_m1','powersword_p1_m1','forcesword_p1_m1'}) do
  local ok,detail=native_axe_pipeline(true,weapon,'real_special_compare')
  if ok then passed=passed+1 end
  details[#details+1]=detail
 end
 return passed==5,table.concat(details,' / ')
end)
run('dodge_equal_deadline_independent_owner',function()
 local e,rec=guard_fixture()
 local base_config=setmetatable({require=function()return {}end},{__index=e.s})
 local get_feature=get_mod
 get_mod=function(name) if name=='SmartCombatCore' then return e.mod end;return get_feature(name) end
 loadmod('SmartCombatCore','SmartCombatThreatConfig_01')(base_config)
 local cfg=e.s.CFG
 for k,v in pairs(base_config.CFG) do if cfg[k]==nil then cfg[k]=v end end
 e.s.PI=math.pi
 e.s._dodge_state=function()return {dodging=false,sliding=false} end
 e.s._block_angle_allows=function()return false end
 e.s._camera_basis=function()return {x=1,y=0,z=0} end
 e.s._horizontal=function(v)return v end
 e.s._safe_normalize=function(v)return v end
 e.s._angle_between=function()return math.pi end
 e.s._move_world=function()return {x=1,y=0,z=0} end
 e.s._path_clear=function()return true end
 e.s._dbg=function()end
 e.mod._move_input={y=1}
 rec.last_seen_t=e.now;rec.tti=.08
 local provisional=e.now+math.max(cfg.DODGE_POST_LOCK,cfg.DODGE_HARD_POST_LOCK)
 e.mod._dodge_request_t=e.now
 e.mod._dodge_next_t=provisional
 e.mod._sd_dodge_cooldown141={request=e.now,deadline=provisional,previous=0}
 -- Invoke the independent production writer at the earliest possible
 -- monotone time. Its own floor (0.20s) exceeds both provisional locks.
 local wrote=e.s._request_rear_forward_slide(e.ctx,e.ws,rec)
 local independent=e.mod._dodge_next_t
 e.mod._sd_settle_dodge_cooldown141(e.now,false)
 return wrote and independent>provisional and e.mod._dodge_next_t==independent,
  'slide_requested='..tostring(wrote)..'; provisional='..provisional..
  '; earliest_independent_slide='..independent..'; surviving='..tostring(e.mod._dodge_next_t)
end)

for _,case in ipairs({
 {'bench_full_update_plan','real_bench_update'},
 {'bench_full_build_plan','real_bench_build'},
 {'bench_full_special_build_plan','real_bench_full_special','powersword_p1_m1'},
 {'bench_native_decision_plan','real_bench_decision'},
 {'bench_positive_plan_cache','real_bench_positive'},
 {'bench_no_plan_cache','real_bench_negative'},
 {'bench_optional_special_comparison','real_bench_special','powersword_p1_m1'},
 {'bench_fallback_search','real_bench_search','powersword_p1_m1'},
 {'bench_full_core_input','real_bench_core'},
 {'bench_existing_commitment','real_bench_existing'},
 {'bench_native_route','real_bench_route'},
 {'bench_guard_active','real_bench_guard_active'},
 {'bench_guard_terminal','real_bench_guard_terminal'},
}) do
 run(case[1],function() return native_axe_pipeline(true,case[3] or 'combataxe_p1_m3',case[2]) end)
end

run('bench_finish',function()
 local e,tele,action=observed_sweep()
 local rec=arbiter_context(e)
 e.now=10.45;e.mod._smart_melee_rmb_mode=false;e.T:begin_frame()
 assert(tele.owns_active_sweep_r8(e.ctx,e.ws,1,e.mod.smart_time))
 assert(e.mod._melee49_finish(e.ctx,e.ws,rec,e.now),'warmup did not accept finish')
 local confirmed=0
 return timed(function()
  if e.mod._melee49_finish(e.ctx,e.ws,rec,e.now) then confirmed=confirmed+1 end
 end,(tonumber(os.getenv('BENCH_ITERATIONS')) or 140)*5,function()
  assert(action._weapon_action_component==e.ws.action)
  return confirmed
 end)
end)

run('ranged_special_regression',function()
 local settings={auto_ranged_special135=false}
 local writes=0
 local feature={
  get=function(_,key)return settings[key] end,
  set=function(_,key,value)settings[key]=value;writes=writes+1 end,
  localize=function(_,key)return key end,
 }
 get_mod=function()return feature end
 local data=loadmod('SmartAiming','SmartAiming_data')
 local widget
 local function visit(node)
  if node.setting_id=='auto_ranged_special135' then widget=node end
  for _,child in ipairs(node.sub_widgets or {}) do visit(child) end
 end
 for _,node in ipairs(data.options.widgets) do visit(node) end
 local path=root..'/mods/SmartAiming/scripts/mods/SmartAiming/SmartAiming.lua'
 local f=assert(io.open(path,'rb'))
 local source=f:read('*a')
 f:close()
 local startup=assert(source:match('^(.-)\nmod:info%('))
 local migrate=assert(load(startup,'@SmartAiming ranged special startup'))
 migrate()
 local migrated=settings.auto_ranged_special135==true and settings.ranged_special_default_on137==true
 settings.auto_ranged_special135=false -- model a later deliberate user choice
 migrate()
 return widget and widget.default_value==true and migrated and settings.auto_ranged_special135==false and writes==2,
  'default='..tostring(widget and widget.default_value)..'; legacy_migration='..tostring(migrated)
  ..'; user_off_preserved='..tostring(settings.auto_ranged_special135==false)..'; total_startup_writes='..writes
end)
