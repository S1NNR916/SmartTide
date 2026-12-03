local library=...=="library"
local root,native=arg[1],arg[2]
local function loadmod(module,name) return assert(loadfile(root..'/mods/'..module..'/scripts/mods/'..module..'/'..name..'.lua'))() end
local harness=assert(loadfile(native..'/native_bootstrap.lua'))(assert(arg[3],'native source root required'))
local native_registry=assert(loadfile(native..'/native_template_registry.lua'))()
local registered, ordered = {}, {}
local function execute(name,fn)
 harness.reset_audit()
 if arg[4]=='__order__' then print('CASE_BEGIN|'..name) end
 local ok,result,detail=pcall(fn)
 print(name..'|'..(ok and (result==true and 'PASS' or result=='NOT_VERIFIED' and result or 'FAIL') or 'ERROR')..'|'..tostring(ok and detail or result):gsub('[\r\n|]',' '))
 harness.emit_audit(name)
 if arg[4]=='__order__' then print('CASE_END|'..name) end
end
local function run(name,fn)
 if registered[name] then error('duplicate test: '..name) end
 registered[name]=fn
 ordered[#ordered+1]=name
 if library then return end
 if arg[4]=='__list__' then
  print('CASE|'..name..'|'..(name:match('^bench_') and 'BENCH' or 'TEST'))
  return
 end
 if arg[4]=='__order__' then return end
 if (arg[4] and arg[4]~=name) or (not arg[4] and name:match('^bench_')) then return end
 execute(name,fn)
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
 local sensor={is_enabled=feature.is_enabled,smartmelee_trigger_target23=function(_,s)return s end,
  smartmelee_manual_surface18=function()return e.manual_surface or 'clear',target,1 end}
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
local function observed_sweep(contact_hook)
 local e=env();local lock,r=e:start();e:windup();e.now=10.24;e.T:begin_frame();assert(e:request(),e.last_error or e.T.reason);local c,l=e:cache();assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,{{key='action_one_hold',value=true}},r),'release frame hold denied')
 local ops={{key='action_one_hold',value=false},{key='action_one_release',value=true}}
 assert(e.s._sms_batch_write_next6(c,l,1,e.now,e.ws,ops,r),'release batch rejected');assert(r.accepted_phases21.release,'missing release receipt')
 e.sms.note_attack_intent(e.ws,e.edge,e.now,e.plan,r);e.sms.swing_input_written146(e.ws,e.edge,e.now,'action_one_release')
 assert(e.mod._smart_melee_last_intent and e.mod._smart_melee_last_intent.event_id,'missing release event')
 CLASS={ActionSweep={}}
 if contact_hook then
  CLASS.ActionSweep._do_damage_to_unit=function()end
  function e.mod:hook(_,name,fn)e.hooks[name]=fn end
 end
 local tele=loadmod('SmartMelee','SmartMeleeSwingTelemetry');e.sms.swing_telemetry=tele
 assert(tele.install(e.mod,function()return e.unit end,function()return e.mod._smart_melee_last_intent,e.mod._smart_melee_pending_intents_next14 end,function()return true end,function()return false end))
 e.now=10.25;e:snapshot('sweep',10.25,3,'action_one_release');local action={_player_unit=e.unit,_weapon_template=e.ws.template,_weapon_action_component=e.ws.action,_action_settings=e.ws.template.actions.sweep}
 e.hooks._reset_sweep_component(action)
 return e,tele,action
end
-- B4: actual native add/RPC implementation, local transport boundary fixture.
local function report_scope_fixture(e,profile,role)
 local native_root=arg[3];local f=assert(io.open(native_root..'/scripts/managers/attack_report/attack_report_manager.lua','rb'));local code=f:read('*a');f:close()
 local native_manager={};local actual_scope=setmetatable({AttackReportManager=native_manager,RING_BUFFER_SIZE=2048,Log={debug=function()end},DamageProfileTemplates={[profile.name]=profile},NetworkLookup={attack_results={[1]='damaged'},attack_types={[1]='melee'},damage_efficiencies={[1]='full'},damage_profile_templates={[1]=profile.name}},Managers={state={unit_spawner={unit=function(_,id)return id==1 and e.target or e.unit end}}}},{__index=_G})
 for _,name in ipairs({'add_attack_result','rpc_add_attack_result'})do
  local body=assert(code:match('(AttackReportManager%.'..name..' = function.-\nend)'));assert(load(body,'@native AttackReportManager.'..name,'t',actual_scope))()
 end
 e.mod.is_enabled=function()return true end
 e.mod.smart_api={forecast_local_player=function()return {player_unit=e.unit}end}
 local add
 function e.mod:hook(_,name,fn)if name=='add_attack_result' then add=fn end end
 function e.mod:hook_safe()end
 local damage=loadmod('SmartCombatCore','SmartDamageEvidence44').new(e.mod,nil,{now=function()return e.now end,get_mod=function(name)if name=='SmartMelee' then return {is_enabled=function()return true end}end end,is_enemy=function(u)return u==e.target end})
 damage:install_hooks();assert(add)
 local manager=setmetatable({_is_server=role,_write_index=1,_read_index=1,_buffer_size=0,_ring_buffer={}}, {__index=native_manager})
 for i=1,4 do manager._ring_buffer[i]={attack_direction={store=function()end}} end
 function manager:add_attack_result(...)return add(native_manager.add_attack_result,self,...)end
 return manager,damage
end
run('melee_client_rpc_report_without_sync_contact',function()
 local e,tele,a=observed_sweep(true);local profile={name='fixture_profile'};local m,damage=report_scope_fixture(e,profile,false)
 e.hooks._do_damage_to_unit(function()return 4,'damaged' end,a,profile,e.target)
 m:rpc_add_attack_result(0,1,1,false,2,nil,nil,nil,4,1,1,1,false)
 local st=e.mod._smart_melee_report_stats_next10;local sum=damage:summary();local t=tele.summary()
 return st.native_owned==1 and st.unmatched==1 and st.matched_auto==0 and st.reasons_next11['client-report-no-exact-native-contact143']==1 and sum.tail[1].origin=='UNKNOWN' and t.owned_contact_returns143==1,
 'reason='..tostring(next(st.reasons_next11))..'; origin='..sum.tail[1].origin..'; owned_returns='..tostring(t.owned_contact_returns143)
end)
run('melee_host_report_exact_sync_contact_preserved',function()
 local e,tele,a=observed_sweep(true);local profile={name='fixture_profile'};local m,damage=report_scope_fixture(e,profile,true)
 e.hooks._do_damage_to_unit(function()m:add_attack_result(profile,e.target,e.unit,nil,nil,nil,4,'damaged','melee','full',false);return 4,'damaged' end,a,profile,e.target)
 local st=e.mod._smart_melee_report_stats_next10;local sum=damage:summary()
 return st.native_owned==1 and st.matched_auto+(st.matched_auto_collateral_next13 or 0)==1 and st.unmatched==0 and sum.tail[1].origin=='AUTO_NATIVE_SWEEP_CORRELATED','primary='..tostring(st.matched_auto)..'; collateral='..tostring(st.matched_auto_collateral_next13)..'; origin='..sum.tail[1].origin
end)
run('melee_host_unmatched_report_stays_unknown',function()
 local e,tele,a=observed_sweep(true);local profile={name='fixture_profile'};local m,damage=report_scope_fixture(e,profile,true)
 m:add_attack_result(profile,e.target,e.unit,nil,nil,nil,4,'damaged','melee','full',false)
 local st=e.mod._smart_melee_report_stats_next10;local sum=damage:summary()
 return st.native_owned==1 and st.matched_auto==0 and st.reasons_next11['native-contact-not-observed']==1 and sum.tail[1].origin=='UNKNOWN','host unmatched preserved'
end)
run('melee_local_contact_failed_or_stale_not_owned',function()
 local e,tele,a=observed_sweep(true);local profile={name='fixture_profile'}
 local ok=pcall(e.hooks._do_damage_to_unit,function()error('native failure')end,a,profile,e.target)
 e.mod._intent_epoch=2
 e.hooks._do_damage_to_unit(function()return 4,'damaged' end,a,profile,e.target)
 local t=tele.summary()
 return not ok and t.local_contact_calls143==2 and t.local_contact_returns143==1 and (t.owned_contact_returns143 or 0)==0,'calls='..tostring(t.local_contact_calls143)..'; returns='..tostring(t.local_contact_returns143)..'; owned='..tostring(t.owned_contact_returns143)
end)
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
 if _G.SF_PROFILE_BEGIN14 then _G.SF_PROFILE_BEGIN14() end
 local start=os.clock()
 local max_ms,over3=0,0
 for i=1,n do
  local call_start=os.clock()
  fn(i)
  local elapsed=(os.clock()-call_start)*1000
  max_ms=math.max(max_ms,elapsed)
  if elapsed>3 then over3=over3+1 end
 end
 if _G.SF_PROFILE_END14 then _G.SF_PROFILE_END14() end
 return true,string.format('iterations=%d; cpu_s=%.6f; max_call_ms=%.3f; over3_ms=%d; verified=%s',
  n,os.clock()-start,max_ms,over3,tostring(successes()))
end

-- Extend the existing melee ActionHandler fixture with source-native action
-- objects. A scene with zero physics contacts isolates resource and action
-- transitions from collision, rendering, sound and controller hardware.
local function bind_melee_native_actions(e,h,comp,tpl,cond,objects,nreq,reg,source,equipment,charging_special)
 local path='scripts/extension_systems/weapon/actions/'
 local util='scripts/utilities/'
 local traces={starts={},finishes={},contacts=0,bound={},sweep_finishes={},sweep_terminals={}}
 local noop=function()end
 local named_methods=function(prefix,name,methods,env)
  local file=source(prefix)
  for _,method in ipairs(methods) do
   local chunk=assert(file:match('('..name..'%.'..method..' = function.-\nend)'),name..'.'..method)
   assert(load(chunk,'@'..prefix..':'..method,'t',env))()
  end
 end
 local components={block={},stamina={current_fraction=1},inventory=h._inventory_component,weapon_action=comp}
 local function component(_,name)
  if not components[name] then components[name]={} end
  return components[name]
 end
 local stamina_classes=nreq('scripts/settings/stamina/archetype_stamina_templates')
 local stamina_templates=nreq('scripts/settings/stamina/weapon_stamina_templates')
 local stamina_template=assert(stamina_templates[tpl.stamina_template or 'default'],tpl.stamina_template)
 -- Native basic endpoint of the item-stat lerps. The item roll itself is
 -- external to this fixture. The real Stamina.drain computes the write.
 local stamina={push_cost=stamina_template.push_cost.lerp_basic,stamina_modifier=stamina_template.stamina_modifier}
 local native_stamina=assert(stamina.push_cost)
 traces.push_cost=native_stamina
 local unit_data={write_component=component,read_component=component,
  is_resimulating=false,archetype=function()return {name='veteran',stamina=stamina_classes.default}end}
 cond.unit_data_extension=unit_data
 local buff=h._buff_extension
 local stat_buffs={weapon_special_max_activations=0,wield_speed=1}
 buff.stat_buffs=function()return stat_buffs end
 reg['scripts/settings/buff/buff_settings'].stat_buffs.weapon_special_max_activations='weapon_special_max_activations'
 reg['scripts/settings/buff/buff_settings'].stat_buffs.wield_speed='wield_speed'
 local visual=h._visual_loadout_extension
 local weapon={weapon_template=tpl,inventory_slot_component=cond.inventory_slot_component,fx_sources={}}
 local ext=assert(e.native_action_ext)
 ext._inventory_component=components.inventory
 ext._buff_extension=buff
 ext._weapons={[e.ws.slot]=weapon}
 named_methods('scripts/extension_systems/weapon/player_unit_weapon_extension.lua','PlayerUnitWeaponExtension',
  {'_wielded_weapon'},setmetatable({PlayerUnitWeaponExtension=ext}, {__index=_G}))
 ext.stamina_template=function()return stamina end
 ext.charge_template=function()return nil end
 local visual_api=reg['scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout']
 visual_api.is_slot_of_type=function(slot,group)return slot=='slot_primary' and group=='weapon' end
 local slot=weapon.inventory_slot_component
 slot.special_active_start_t=-math.huge
 named_methods('scripts/extension_systems/weapon/player_unit_weapon_extension.lua','PlayerUnitWeaponExtension',
  {'set_wielded_weapon_weapon_special_active'},
  setmetatable({PlayerUnitWeaponExtension=ext,PlayerUnitVisualLoadout=visual_api,proc_events={}}, {__index=_G}))
 local old_extension=ScriptUnit.extension
 ScriptUnit.extension=function(unit,kind)
  if unit==e.unit then
   if kind=='unit_data_system' then return unit_data end
   if kind=='buff_system' then return buff end
   if kind=='weapon_system' then return ext end
   if kind=='visual_loadout_system' then return visual end
  end
  if old_extension then return old_extension(unit,kind) end
 end
 local old_has_extension=ScriptUnit.has_extension
 ScriptUnit.has_extension=function(unit,kind)
  if unit==e.unit then
   if kind=='buff_system' then return buff end
   if kind=='weapon_system' then return ext end
   if kind=='visual_loadout_system' then return visual end
  end
  return old_has_extension(unit,kind)
 end
 reg[util..'breed']={}
 reg[util..'lag_compensation']={rewind_miliseconds=function()return 0 end}
 reg[util..'attack/push_attack']={push=function()traces.contacts=traces.contacts+1;return 0 end}
 reg[util..'attack/critical_strike']={}
 reg[util..'aim_assist']={increase_ramp_multiplier=noop,reset_ramp_multiplier=noop}
 reg[util..'alternate_fire']={}
 reg[util..'warp_charge']={}
 reg['scripts/backend/master_items']={}
 reg['scripts/settings/damage/attack_settings']={attack_types={melee='melee',ranged='ranged'}}
 reg['scripts/settings/item/item_slot_settings']={slot_primary={},slot_secondary={}}
 local block={}
 local block_path=util..'attack/block.lua'
 local window=assert(source(block_path):match('local PERFECT_BLOCK_WINDOW = ([^\r\n]+)'))
 named_methods(block_path,'Block',{'start_block_action','update_perfect_blocking'},
  setmetatable({Block=block,PERFECT_BLOCK_WINDOW=assert(load('return '..window))()}, {__index=_G}))
 reg[util..'attack/block']=block
 reg[util..'fixed_frame']=nil
 nreq(util..'fixed_frame')
 local classes={}
 local function class(name,base)
  local super=base and assert(classes[base],base)
  local current=setmetatable({super=super},{__index=super})
  function current:new(...)
   local instance=setmetatable({}, {__index=current})
   instance:init(...)
   return instance
  end
  classes[name]=current
  return current
 end
 local function require_action(module)
  if reg[module] then return reg[module] end
  if module:sub(1,#path)~=path and not module:find('/special_classes/',1,true) then return nreq(module) end
  local env=setmetatable({require=require_action,class=class,implements=noop},{__index=_G})
  local result=assert(load(source(module..'.lua'),'@'..module,'t',env))()
  reg[module]=result
  return result
 end
 local kinds={block='action_block',push='action_push',windup='action_windup',activate_special='action_activate_special',
  toggle_special='action_toggle_weapon_special',toggle_special_with_block='action_toggle_weapon_special_with_block'}
 local shield17=charging_special and tpl.weapon_special_class=='WeaponSpecialBlockCharges' and tpl.actions.action_special_activation and tpl.actions.action_special_activation.kind=='weapon_shout'
 local shiv17=charging_special and tpl.weapon_special_class=='WeaponSpecialKillCountCharges' and tpl.actions.action_special_throw and tpl.actions.action_special_throw.kind=='weapon_throw'
 if shield17 then kinds.block_windup='action_block_windup' end
 if equipment then kinds.unwield='action_unwield' end
 local has_target_finder=false
 for _,setting in pairs(tpl.actions)do
  if setting.kind=='target_finder' and setting.target_finder_module_class_name=='smart_target_targeting' then
   has_target_finder=true;break
  end
 end
 if has_target_finder then
  local extension=ScriptUnit.extension
  local target_reads=0
  local observation={targeting_data=function()target_reads=target_reads+1;return {}end}
  ScriptUnit.extension=function(unit,kind)
   if unit==e.unit and kind=='smart_targeting_system' then return observation end
   return extension(unit,kind)
  end
  reg[util..'smart_targeting']={}
  local modules=path..'modules/'
  local selector=require_action(modules..'smart_target_targeting_action_module')
  reg[modules..'action_modules']={smart_target_targeting=selector}
  for _,dependency in ipairs({'attack/attack','attack/impact_effect','attack/suppression'})do reg[util..dependency]={} end
  kinds.target_finder='action_target_finder'
  kinds.damage_target='action_damage_target'
  traces.target_reads=function()return target_reads end
 end
 local position=setmetatable({}, {__add=function(p)return p end})
 local direction=setmetatable({}, {__mul=function(p)return p end})
 local old_rotation=Quaternion or {}
 Quaternion=setmetatable({right=function()return direction end},{__index=old_rotation})
 Vector3.cross=function()return direction end
 Vector3.down=function()return direction end
 local fx={trigger_exclusive_gear_wwise_event=noop,spawn_unit_particles=noop,stop_player_particles=noop}
 local animation={anim_event_with_variable_floats_1p=noop,anim_event_with_variable_floats=noop}
 local context={player_unit=e.unit,weapon_action_component=comp,unit_data_extension=unit_data,
  critical_strike_component={},inventory_component=components.inventory,weapon_extension=ext,
  first_person_component={rotation={}},locomotion_component={position=position},
  visual_loadout_extension=visual,animation_extension=animation,fx_extension=fx}
 if charging_special then
  context.weapon_lock_view_component=component(nil,'weapon_lock_view')
  context.weapon_lock_view_component.state='in_active'
  context.input_extension={get_orientation=function()return 0,0,0 end}
 end
 if charging_special and tpl.weapon_special_class=='WeaponSpecialCharging' then
  context.action_module_charge_component=component(nil,'action_module_charge')
  context.action_module_charge_component.charge_level=0
  context.weapon_tweak_templates_component=component(nil,'weapon_tweak_templates')
  slot.overheat_current_percentage=0;slot.overheat_state='idle';slot.__name=e.ws.slot
  slot.overheat_last_charge_at_t=-100
  local charge_templates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates')
  local function resolve(v)
   if type(v)~='table' then return v end
   if v.lerp_basic~=nil then return v.lerp_basic end
   local result={};for k,x in pairs(v)do result[k]=resolve(x)end;return result
  end
  local charge=assert(charge_templates[tpl.special_charge_template],tpl.special_charge_template)
  ext.charge_template=function()
   if context.weapon_tweak_templates_component.charge_template_name==tpl.special_charge_template then return resolve(charge)end
  end
  stat_buffs.overheat_amount=1;stat_buffs.overheat_over_time_amount=1;stat_buffs.overheat_immediate_amount=1
  buff.has_keyword=function()return false end
  reg['scripts/settings/buff/buff_settings'].keywords={use_overheat_soft_lockout='use_overheat_soft_lockout'}
 end
 local special_modules={WeaponSpecialCharging='weapon_special_charging',WeaponSpecialCooldownCharges='weapon_special_cooldown_charges',
  WeaponSpecialDeactivateAfterNumActivations='weapon_special_deactivate_after_num_activations'}
 if shield17 then special_modules.WeaponSpecialBlockCharges='weapon_special_block_charges' end
 if shiv17 then special_modules.WeaponSpecialKillCountCharges='weapon_special_kill_count_charges' end
 local special_module=special_modules[tpl.weapon_special_class]
 if tpl.weapon_special_class=='WeaponSpecialCharging' and not charging_special then special_module=nil end
 if special_module then
  local special=require_action('scripts/extension_systems/weapon/special_classes/'..special_module)
  if slot.num_special_charges==nil then slot.num_special_charges=0 end
  if shield17 or shiv17 then slot.num_special_charges=0;slot.special_charge_remove_at_t=e.now end
  if shield17 then reg[util..'breed'].unit_breed_or_nil=function()return nil end end
  local instance=setmetatable({}, {__index=special})
  special.init(instance,context,{weapon_template=tpl,tweak_data=tpl.weapon_special_tweak_data,
   inventory_slot_component=slot})
  weapon.weapon_special_implementation=instance
  traces.special=instance
  if shiv17 then instance:on_wieldable_slot_equipped() end
 end
 local transient17=charging_special and (tpl.name=='ogryn_hammer_2h_p1_m1' or tpl.name=='powermaul_p2_m1')
 local Sweep17={super={start=noop,finish=noop}}
 if transient17 then
  named_methods(path..'action_sweep.lua','ActionSweep',{'start','finish','_reset_sweep_component'},setmetatable({ActionSweep=Sweep17,DEFAULT_POWER_LEVEL=1,melee_attack_strengths={heavy='heavy'},proc_events={}}, {__index=_G}))
 end
 local Shout17,Throw17
 if shield17 then
  local vmt={};local function vv(x,y,z)return setmetatable({x=x,y=y,z=z},vmt)end
  vmt.__add=function(a,b)return vv(a.x+b.x,a.y+b.y,a.z+b.z)end
  vmt.__mul=function(a,b)return vv(a.x*b,a.y*b,a.z*b)end
  local V={normalize=function(a)return a end,flat=function(a)return vv(a.x,a.y,0)end}
  local m={state={extension={system=function(_,k)
   if k=='side_system' then return {side_by_unit={[e.unit]={relation_side_names=function()return {'controlled_enemy'}end}}} end
   if k=='broadphase_system' then return {broadphase={query=function()traces.shout_queries=(traces.shout_queries or 0)+1;return 0 end}}end
  end}}}
  local function box(v)return {unbox=function()return v end}end
  Shout17={super={start=noop,finish=noop}}
  named_methods(path..'action_weapon_shout.lua','ActionWeaponShout',{'start','fixed_update','finish','_start_shout','_update_shout','_collect_targets','_play_fx'},setmetatable({ActionWeaponShout=Shout17,Vector3=V,Vector3Box=box,Quaternion={forward=function()return vv(0,1,0)end},Managers=m,broadphase_results={},DEFAULT_POWER_LEVEL=1,CLOSE_RANGE=9},{__index=_G}))
  local shout_templates=nreq('scripts/settings/equipment/weapon_handling_templates/weapon_shout_templates')
  local function resolve17(v)if type(v)~='table' then return v end;if v.lerp_basic~=nil then return v.lerp_basic end;local out={};for k,x in pairs(v)do out[k]=resolve17(x)end;return out end
  ext.weapon_shout_template=function()return resolve17(assert(shout_templates[tpl.actions.action_special_activation.weapon_shout_template]))end
  traces.shout_position=vv(0,0,0)
 end
 if shiv17 then
  local Spawn17={super={start=noop,finish=noop}}
  local ActionUtility=nreq(path..'utilities/action_utility')
  named_methods(path..'action_spawn_projectile.lua','ActionSpawnProjectile',{'start','fixed_update','finish','running_action_state','_pay_for_projectile'},setmetatable({ActionSpawnProjectile=Spawn17,ActionUtility=ActionUtility,keywords={},proc_events={},DEFAULT_FIRE_TIME=.1,Quaternion={identity=function()return {}end}},{__index=_G}))
  Throw17={super=Spawn17}
  named_methods(path..'action_weapon_throw.lua','ActionWeaponThrow',{'start'},setmetatable({ActionWeaponThrow=Throw17},{__index=_G}))
  setmetatable(Throw17,{__index=Spawn17})
 end
 local native_conditions=source('scripts/settings/equipment/weapon_action_handler_data.lua')
 local cooldown=assert(native_conditions:match('(local function _weapon_special_active_cooldown%(.-\nend)'))
 for _,kind in ipairs({'activate_special','overload_charge_weapon_special'})do
  local fn=assert(native_conditions:match('\n\t'..kind..' = (function.-\n\tend),'))
  h._action_kind_condition_funcs[kind]=assert(load(cooldown..'\nreturn '..fn,
   '@native special admission '..kind,'t',_G))()
 end
 local action_end=assert(native_conditions:match('action_end = (function.-\n\tend)'))
 h._conditional_state_functions.action_end=assert(load('return '..action_end))()
 for name,setting in pairs(tpl.actions) do
  local module=kinds[setting.kind]
  if setting.kind=='sweep' then
   local finish=objects[name].finish
   if transient17 and setting.activate_special_during_sweep then
    local o=objects[name];local record=o.start
    o._weapon=weapon;o._weapon_extension=ext;o._inventory_slot_component=slot;o._weapon_tweak_templates_component={};o._critical_strike_component={};o._hit_units={{}};o._block_component=components.block
    o._check_for_critical_strike=noop
    -- Explicit non-hit geometry boundary: no engine hit-mass or hit claim.
    o._hit_mass_damage_profile=function()return {melee_attack_strength='heavy'},{melee_attack_strength='heavy'}end
    o._calculate_max_hit_mass=function()return 0 end
    o._reset_sweep_component=Sweep17._reset_sweep_component;o._is_currently_sticky=function()return false end;o._any_sweep_aborted=function()return false end
    o.start=function(self,settings,t,scale,params)
     local before=slot.special_active
     Quaternion.identity=Quaternion.identity or function()return {}end
     Sweep17.start(self,settings,t,scale,params)
     traces.starts[name]={input=params.used_input,context=comp.action_context_id,t=t,active_before=before,active_after=slot.special_active,activation_t=slot.special_active_start_t}
     return record(self,settings,t,scale,params)
    end
    finish=function(self,reason,data,t,elapsed,...)
     Sweep17.finish(self,reason,data,t,elapsed)
     traces.finishes[name]={reason=reason,t=t,context=comp.action_context_id,start=comp.start_t,active_after=slot.special_active}
     return o._record_finish17(self,reason,data,t,elapsed,...)
    end
    o._record_finish17=o.finish;traces.bound[name]=true
   end
   objects[name].finish=function(self,reason,data,t,elapsed,...)
    if reason=='action_complete' then traces.sweep_finishes[name]=t end
    traces.sweep_terminals[#traces.sweep_terminals+1]={name=name,t=t,context=comp.action_context_id,start=comp.start_t,reason=reason}
    return finish(self,reason,data,t,elapsed,...)
   end
  end
  if shield17 and setting.kind=='weapon_shout' or shiv17 and setting.kind=='weapon_throw' then
   local actual=shield17 and Shout17 or Throw17
   local o=objects[name];local record_start,record_finish=o.start,o.finish
   o._action_settings=setting;o._weapon_action_component=comp;o._weapon_tweak_templates_component={};o._weapon_template=tpl;o._weapon_extension=ext;o._weapon=weapon;o._inventory_slot_component=slot;o._weapon_special_tweak_data=tpl.weapon_special_tweak_data;o._player_unit=e.unit;o._unit_data_extension=unit_data;o._buff_extension=buff;o._critical_strike_component={is_active=false};o._fx_extension=fx;o._fx_sources={};o._first_person_component={rotation={}}
   if shield17 then
    o._is_server=true;o._block_component=components.block;o._target_units={};o._locomotion_component={position=traces.shout_position};o._start_shout=function(self,t)local before=slot.num_special_charges;Shout17._start_shout(self,t);traces.resource_emission={context=comp.action_context_id,start=comp.start_t,t=t,before=before,after=slot.num_special_charges,kind='native_shout'}end
   else
    -- Native projectile scheduler, with a controlled engine spawn/launch boundary.
    o._is_server=true;o._player={remote=false};o._charge_component={charge_level=0};o._shooting_status_component={num_shots=0};o._projectiles_fire_offsets={};o._projectiles_fired={};o._projectile_units={};o._projectile_locomotion_extensions={};o._check_for_critical_strike=noop;o._proc_buffs=noop;o._weapon_spread_extension={randomized_spread=noop};o._spawn_projectile_unit=function()return {}end
    o._fire_projectile=function(self,t)traces.resource_emission={context=comp.action_context_id,start=comp.start_t,t=t,kind='native_projectile_scheduler'}end
    local extension=ScriptUnit.extension;ScriptUnit.extension=function(u,k)if k=='locomotion_system' then return {}end;return extension(u,k)end
    buff.has_keyword=function()return false end
   end
   setmetatable(o,{__index=actual})
   o.start=function(self,settings,t,scale,params)
    local before=slot.num_special_charges;local active_before=slot.special_active
    actual.start(self,settings,t,scale,params)
    traces.starts[name]={input=params.used_input,context=comp.action_context_id,t=t,charges_before=before,charges_after=slot.num_special_charges,active_before=active_before,active_after=slot.special_active}
    return record_start(self,settings,t,scale,params)
   end
   o.fixed_update=actual.fixed_update;o.running_action_state=actual.running_action_state or noop
   o.finish=function(self,reason,data,t,elapsed,...)
    actual.finish(self,reason,data,t,elapsed,setting)
    traces.finishes[name]={reason=reason,t=t,context=comp.action_context_id,start=comp.start_t,charges_after=slot.num_special_charges,active_after=slot.special_active}
    return record_finish(self,reason,data,t,elapsed)
   end
   traces.bound[name]=true
  end
  if module then
   traces.bound[name]=true
   local actual=require_action(path..module)
   local object=objects[name]
   setmetatable(object,{__index=actual})
   actual.init(object,context,{player_unit=e.unit,wielded_slot=e.ws.slot,weapon=weapon},setting)
   local record_start,record_finish=object.start,object.finish
   object.start=function(self,settings,t,scale,params)
    local active_before=slot.special_active
    local charges_before=slot.num_special_charges
    actual.start(self,settings,t,scale,params)
    traces.starts[name]={input=params.used_input,context=comp.action_context_id,t=t,
     active_before=active_before,active_after=slot.special_active,
     activation_t=slot.special_active_start_t,charges_before=charges_before,charges_after=slot.num_special_charges}
    return record_start(self,settings,t,scale,params)
   end
   object.fixed_update=actual.fixed_update
   object.finish=function(self,reason,data,t,elapsed,...)
    actual.finish(self,reason,data,t,elapsed,...)
    traces.finishes[name]={reason=reason,t=t,context=comp.action_context_id,start=comp.start_t}
    return record_finish(self,reason,data,t,elapsed)
   end
   object.running_action_state=actual.running_action_state
   object.allow_chain_actions=actual.allow_chain_actions
   object.trigger_anim_event=actual.trigger_anim_event
  end
 end
 if equipment then
  weapon.actions=objects
  local secondary_slot={special_active=false,reload_state='none'}
  local reload_states=nreq('scripts/extension_systems/weapon/utilities/reload_states')
  if equipment.template.reload_template then reload_states.reset(equipment.template.reload_template,secondary_slot) end
  local new_weapon={weapon_template=equipment.template,inventory_slot_component=secondary_slot,actions={}}
  ext._weapons.slot_secondary=new_weapon
  ext._unit=e.unit
  ext._weapon_tweak_templates_component=component(nil,'weapon_tweak_templates')
  ext._alternate_fire_write_component=component(nil,'alternate_fire')
  h._alternate_fire_component=ext._alternate_fire_write_component
  h._action_input_extension.clear_input_queue_and_sequences=function(_,id)
   assert(id=='weapon_action');equipment.parser:clear_input_queue_and_sequences()
  end
  ext._remove_buffs=noop
  ext._apply_buffs=noop
  ext._weapon_recoil_system={reset_recoil=noop}
  local function scope_for(slot_name)
   return slot_name=='slot_secondary' and equipment.condition or cond
  end
  equipment.condition={weapon_extension=ext,weapon_action_component=comp,
   inventory_slot_component=secondary_slot,movement_state_component=cond.movement_state_component,
   sprint_character_state_component=cond.sprint_character_state_component}
  ext.condition_func_params=function(_,slot_name)return scope_for(slot_name)end
  local action_util=nreq(util..'action/action')
  local extension_path='scripts/extension_systems/weapon/player_unit_weapon_extension.lua'
  local extension_env=setmetatable({PlayerUnitWeaponExtension=ext,Action=action_util,
   buff_targets={on_unwield='on_unwield',on_wield='on_wield'},Wwise={set_state=noop},
   TRANSITION_TYPES={on_slot_wielded='on_slot_wielded'},action_params_temp={}}, {__index=_G})
  named_methods(extension_path,'PlayerUnitWeaponExtension',
   {'on_slot_wielded','on_slot_unwielded','_start_action','_fill_action_params','stop_action','can_wield'},extension_env)
  ext.weapon_template=function(self)
   local equipped=self:_wielded_weapon(self._inventory_component,self._weapons)
   return equipped and equipped.weapon_template
  end
  visual.NO_WIELDED_SLOT='none'
  visual.weapon_template_from_slot=function(_,slot_name)return ext._weapons[slot_name].weapon_template end
  visual.can_wield=function(_,slot_name)return ext._weapons[slot_name]~=nil end
  -- Visual equipment is the explicit asset boundary. Only native
  -- PlayerUnitVisualLoadout can call either mutation.
  local consecutive={}
  visual.unwield_slot=function(_,slot_name)
   assert(components.inventory.wielded_slot==slot_name,'wrong visual unwield')
   consecutive[#consecutive+1]='unwield:'..slot_name
   components.inventory.wielded_slot='none'
  end
  visual.wield_slot=function(_,slot_name)
   assert(components.inventory.wielded_slot=='none','old visual slot still held')
   consecutive[#consecutive+1]='wield:'..slot_name
   components.inventory.wielded_slot=slot_name
  end
  local ui_path='scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout.lua'
  local native_visual=source(ui_path)
  local visual_env=setmetatable({PlayerUnitVisualLoadout=visual_api,slot_configuration=equipment.slot_configuration,
   scroll_wield_order={},quick_wield_configuration={},gamepad_pocketable_wield_configuration={}}, {__index=_G})
  local unwield=assert(native_visual:match('(function _unwield_slot%(.-\nend)'))
  assert(load(unwield,'@'..ui_path..':_unwield_slot','t',visual_env))()
  named_methods(ui_path,'PlayerUnitVisualLoadout',{'wield_slot','slot_name_from_wield_input'},visual_env)
  local ability={can_wield=function(_,slot_name)return ext._weapons[slot_name]~=nil end,
   ability_slot_by_ability_name=noop,ability_type_by_ability_name=noop}
  for _,c in ipairs({cond,equipment.condition})do
   c.inventory_read_component=components.inventory;c.weapon_extension=ext
   c.visual_loadout_extension=visual;c.ability_extension=ability
  end
  local handler_source=source('scripts/settings/equipment/weapon_action_handler_data.lua')
  local started_reload=assert(handler_source:match('(local function _started_reload%(.-\nend)'))
  local started_condition=assert(handler_source:match('\n\tstarted_reload = (function.-\n\tend),'))
  h._conditional_state_functions.started_reload=assert(load(started_reload..'\nreturn '..started_condition,
   '@native started_reload condition','t',setmetatable({ReloadStates=reload_states},{__index=_G})))()
  local unwield_condition=assert(handler_source:match('\n\tunwield = (function.-\n\tend),'))
  h._action_kind_condition_funcs.unwield=assert(load('return '..unwield_condition,
   '@native unwield condition','t',visual_env))()
  local extension=ScriptUnit.extension
  ScriptUnit.extension=function(unit,kind)
   if unit==e.unit then
    if kind=='animation_system' then return {inventory_slot_wielded=noop} end
    if kind=='action_input_system' then
     return {clear_input_queue_and_sequences=function(_,id)
      assert(id=='weapon_action');equipment.parser:clear_input_queue_and_sequences()
     end}
    end
   end
   return extension(unit,kind)
  end
  reg[util..'player_unit_peeking']={}
  local wield=assert(equipment.template.actions.action_wield)
  local action=require_action(path..(wield.kind=='ranged_wield' and 'action_ranged_wield' or 'action_wield'))
  local object=setmetatable({}, {__index=action})
  action.init(object,context,{player_unit=e.unit,wielded_slot='slot_secondary',weapon=new_weapon},wield)
  object.start=function(self,settings,t,scale,params)
   action.start(self,settings,t,scale,params)
   equipment.started={t=t,context=comp.action_context_id,slot=comp.slot_name,template=comp.template_name}
  end
  object.finish=function(self,reason,data,t,elapsed,...)
   action.finish(self,reason,data,t,elapsed,...)
   equipment.finished={t=t,reason=reason}
  end
  new_weapon.actions.action_wield=object
  equipment.object_map=new_weapon.actions
  equipment.transitions=consecutive
 end
 traces.stamina=components.stamina
 traces.block=components.block
 traces.components=components
 return traces
end

local function native_axe_pipeline(use_executor,weapon,mode)
 local real=mode and mode:match('^real_')~=nil
 local camera_fixture=mode=='real_camera_adapter' or mode=='real_camera_equipment' or mode=='real_camera_guard'
 local switching=mode=='real_matrix_equipment' or mode=='real_primary_equipment' or mode=='real_camera_equipment'
 local full_action=switching or mode=='real_camera_guard' or mode=='real_matrix_push' or mode=='real_matrix_push_followup'
  or mode=='real_matrix_special_activation' or mode=='real_matrix_powered_lane'
  or mode and (mode:match('^real_special_native_')~=nil or mode:match('^real_named_guard_')~=nil)
 local e=env();local h,comp,readback,nreq,reg,source=native_handler_fixture(e)
 local function clone(x) if type(x)~='table' then return x end local n={};for k,v in pairs(x)do n[k]=clone(v)end;return n end
 table.clone=clone;table.add_missing=function(a,b)for k,v in pairs(b)do if a[k]==nil then a[k]=v end end;return a end
 table.merge=function(a,b)for k,v in pairs(b)do a[k]=v end;return a end
 table.keys=function(a)local t={};for k in pairs(a)do t[#t+1]=k end;return t end
 Script={new_array=function()return {}end};NetworkConstants.fixed_frame_offset_start_t_5bit={min=-31}
 local function names()return setmetatable({}, {__index=function(_,k)return k end})end
 local native_table=source('scripts/foundation/utilities/table.lua')
 for _,key in ipairs({'ukeys','append'}) do
  local helper=assert(native_table:match('(table%.'..key..' = function.-\nend)'),key)
  assert(load(helper,'@native-table-'..key,'t',_G))()
 end
 local function regset(p,v)reg[p]=v end
 local slot_configuration={slot_primary={}}
 local wield_inputs={}
 if switching then
  local native_slots=source('scripts/settings/player_character/player_character_constants.lua')
  for _,slot_name in ipairs({'slot_primary','slot_secondary'})do
   slot_configuration[slot_name]=assert(load('return '..assert(native_slots:match('\n\t\t'..slot_name..' = (%b{}),'))))()
   for _,key in ipairs(slot_configuration[slot_name].wield_inputs.pressed)do
    wield_inputs[#wield_inputs+1]={input=key,value=true}
   end
  end
 end
 regset('scripts/settings/player_character/player_character_constants',{wield_inputs=wield_inputs,slot_configuration=slot_configuration})
 regset('scripts/settings/projectile/projectile_templates',{})
 regset('scripts/settings/ability/special_rules_settings',{special_rules=names()})
 regset('scripts/settings/equipment/haptic_trigger_templates',{ranged={},melee={}})
 regset('scripts/settings/damage/damage_profile_templates',{})
 regset('scripts/settings/damage/damage_settings',{damage_types=names()})
 regset('scripts/settings/equipment/footstep/footstep_intervals_templates',{})
 regset('scripts/settings/damage/herding_templates',{})
 regset('scripts/utilities/attack/hit_zone',{hit_zone_names=names()})
 -- Load actual ActionSweepSettings after the symbolic hit-zone engine boundary.
 local sweep_settings=nreq('scripts/settings/equipment/action_sweep_settings')
 assert(sweep_settings.multi_sweep_process_mode.separate=='separate')
 regset('scripts/settings/equipment/smart_targeting_templates',{})
 regset('scripts/settings/equipment/weapon_traits/weapon_traits_bespoke_combataxe_p1',{})
 regset('scripts/settings/equipment/weapon_templates/weapon_trait_templates/weapon_trait_templates',{})
 regset('scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings',{template_types=names()})
 regset('scripts/settings/wounds/wounds_settings',{shapes=names()})
 -- Exact native prefix: input setup, hierarchy, actions, chain definitions.
 -- Unused asset/damage/talent dependencies are bounded placeholders. No
 -- timing/graph/sequence values are substituted, no damage simulation.
 weapon=weapon or 'combataxe_p1_m3'
 local base='scripts/settings/equipment/'
 local entry=assert(native_registry[weapon],'unknown native registry template '..weapon)
 local function read_template(name,entry)
 local path=entry.source
 local template_text=source(path)
 -- Bespoke trait data is only a placeholder in the historical prefix
 -- fixture. Resolve paths from each selected source, never another Mk.
 for dep in template_text:gmatch('require%(%"([^%"]+)%"%)') do
  if dep:match('^scripts/settings/equipment/weapon_traits/weapon_traits_bespoke_') then
   regset(dep,{__data={}})
  end
 end
 regset('scripts/settings/damage/armor_settings',{types=names()})
 regset('scripts/settings/damage/explosion_templates',{})
 regset(base..'aim_assist_templates',{})
 local full=source(path);local stop=assert(full:find('weapon_template.anim_state_machine_3p',1,true))
 local source_suffix=''
 local stats=full:find('\nweapon_template.base_stats = {',1,true)
 if stats and stats<stop then
  -- A few Mk declare presentation/stat-trait metadata before the animation
  -- boundary. Do not execute a partially mocked damage-trait module. Preserve
  -- the exact post-stat native BaseTemplateSettings action merge instead.
  local omitted=full:sub(stats,stop-1)
  assert(not omitted:find('weapon_template.action_inputs',1,true)
      and not omitted:find('weapon_template.action_input_hierarchy',1,true)
      and not omitted:match('weapon_template%.actions[%[%.]'), 'native action graph inside stat metadata')
  local merge=assert(omitted:match('table%.add_missing%(weapon_template%.actions, BaseTemplateSettings%.actions%)'),'missing native action merge')
  source_suffix='\n'..merge
  stop=stats
 end
 if real then
  for _,field in ipairs({'sprint_ready_up_time','weapon_special_class','stamina_template','special_charge_template'}) do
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
 if switching and entry.slot=='slot_secondary' then
  local reload_assignment=full:match('(weapon_template%.reload_template = [^\r\n]+)')
  if reload_assignment then source_suffix=source_suffix..'\n'..reload_assignment end
 end
 local tpl=assert(load(full:sub(1,stop-1)..source_suffix..'\nreturn weapon_template','@'..path,'t',setmetatable({require=nreq},{__index=_G})))()
 tpl.name=name
 return tpl
 end
 local tpl=read_template(weapon,entry)
 local equipment
 if switching then
  local new_name='autogun_p1_m1'
  reg['scripts/settings/buff/buff_settings'].keywords=names()
  for _,dependency in ipairs({'scripts/settings/equipment/flashlight_templates',
   'scripts/settings/projectile/hit_scan_templates','scripts/settings/effects/line_effects'})do
   regset(dependency,{})
  end
  local template=read_template(new_name,assert(native_registry[new_name]))
  equipment={template=template,slot_configuration=slot_configuration}
 end
 e.ws.template=tpl;e.ws.template_name=tpl.name;h:set_active_template('weapon_action',tpl.name,e.ws.slot);readback()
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
 local templates={[tpl.name]=tpl}
 if equipment then templates[equipment.template.name]=equipment.template;equipment.parser=parser end
 parser:init(e.unit,'weapon_action',comp,{action_input_type='weapon',templates=templates},1);parser:set_active_slot(e.ws.slot)
 h._action_input_extension={set_active_slot=function(_,id,slot)parser:set_active_slot(slot)end,last_action_auto_completed=function()return parser:last_action_auto_completed()end,peek_next_input=function()return parser:peek_next_input()end,consume_next_input=function(_,id,t)parser:consume_next_input(t)end,action_transitioned_with_automatic_input=function(_,id,k,t)parser:action_transitioned_with_automatic_input(k,t)end}
 h._action_kind_condition_funcs={};h._conditional_state_functions={};h._sprint_character_state_component={last_sprint_time=-100,is_sprinting=false};h._lunge_character_state_component={is_lunging=false};h._exploding_character_state_component={is_exploding=false};h._action_module_target_finder_component={}
 CLASS={ActionSweep={}};local tele=loadmod('SmartMelee','SmartMeleeSwingTelemetry');e.sms.swing_telemetry=tele
 assert(tele.install(e.mod,function()return e.unit end,function()return e.mod._smart_melee_last_intent,e.mod._smart_melee_pending_intents_next14 end,function()return true end,function()return false end))
 local sweep_native={};local sws=source('scripts/extension_systems/weapon/actions/action_sweep.lua');for _,name in ipairs({'_reset_sweep_component','_is_within_damage_window','_exit_damage_window'})do local body=assert(sws:match('(ActionSweep%.'..name..' = function.-\nend)'));assert(load(body,'@native ActionSweep.'..name,'t',setmetatable({ActionSweep=sweep_native},{__index=_G})))()end
 local objects={};local started={};local completed=false;local damage_completed=false;local sweep_obj
 local completed_sweeps,cancelled_windups,block_ends=0,0,0
 local window_completions,early_sweeps,guard_without_owner,linked_starts=0,0,0,0
 local native_transitions={}
 for name,setting in pairs(tpl.actions)do objects[name]={_player_unit=e.unit,_weapon_template=tpl,_weapon_action_component=comp,_action_settings=setting,_weapon={},_action_sweep_component={},_first_person_component={position={},rotation={}},action_settings=function()return setting end,allow_chain_actions=function()return true end,running_action_state=function()end,trigger_anim_event=function()end,start=function(self,settings,t,scale,params)
   started[#started+1]={name=name,t=t,raw=params.used_input,auto=params.auto_completed,special_at_start=comp.special_active_at_start==true,context=comp.action_context_id};readback()
   if real then
    native_transitions[#native_transitions+1]={math.floor(t*60+.5), name,settings.kind,params.used_input or '',
      comp.previous_action_name or '',comp.action_context_id}
   end
   if settings.kind=='sweep' then damage_completed=false;sweep_obj=self;Quaternion={identity=function()return {}end};if not real then Vector3={zero=function()return {}end} end;sweep_native._reset_sweep_component(self);e.hooks._reset_sweep_component(self) end
  end,fixed_update=function(self,dt,t,elapsed,frame)
   if setting.kind=='sweep' then local inside,_,before=sweep_native._is_within_damage_window(self,elapsed,setting,comp.time_scale);if inside then self._action_sweep_component.sweep_state='during_damage_window' end;if not inside and not before and not damage_completed then damage_completed=true;self._action_sweep_component.sweep_state='after_damage_window';window_completions=window_completions+1;sweep_native._exit_damage_window(self,t,0,false);e.hooks._exit_damage_window(self,t,0,false) end end;return false end,
  finish=function(self,reason,data,t,elapsed)
   if os.getenv('SF_TERMINAL_TRACE')=='1' and setting.kind=='sweep' then
    local within,_,before=sweep_native._is_within_damage_window(self,elapsed,setting,comp.time_scale)
    local prev,_,prev_before=sweep_native._is_within_damage_window(self,elapsed-1/60,setting,comp.time_scale)
    print('TERMINAL',name,reason,t,elapsed,setting.damage_window_start,setting.damage_window_end,setting.action_time_offset,comp.time_scale,tostring(damage_completed),tostring(within),tostring(before),tostring(prev),tostring(prev_before),data and data.new_action_kind)
   end
   if setting.kind=='sweep' and not damage_completed and reason=='new_interrupting_action' then early_sweeps=early_sweeps+1 end
   if setting.kind=='sweep' and reason=='action_complete' then completed=true;completed_sweeps=completed_sweeps+1 end
   if setting.kind=='windup' and reason=='new_interrupting_action' and e.mod._auto_block_required then cancelled_windups=cancelled_windups+1 end
   if setting.kind=='block' and reason=='hold_input_released' then block_ends=block_ends+1 end
  end} end
 local params={slot_name=e.ws.slot};local cond={weapon_extension={last_sweep_action_t=-100},weapon_action_component=comp,
  sprint_character_state_component=h._sprint_character_state_component,inventory_slot_component={special_active=mode=='special_heavy' or mode=='real_powered' or mode=='real_arc_off'},movement_state_component={method='walking'}}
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
  local secondary=equipment and h._inventory_component.wielded_slot=='slot_secondary'
  local native_condition=secondary and equipment.condition or cond
  local native_template=secondary and equipment.template or tpl
  local native_objects=secondary and equipment.object_map or objects
  local native_params=secondary and {slot_name='slot_secondary',weapon=e.native_action_ext._weapons.slot_secondary} or params
  h:update_actions(frame,'weapon_action',native_condition,native_template.actions,native_objects,native_params)
  h:fixed_update(1/60,e.now,native_condition,frame);readback()
  if equipment then
   e.ws.slot=h._inventory_component.wielded_slot
   e.ws.melee=e.ws.slot=='slot_primary'
   e.ws.ranged=e.ws.slot=='slot_secondary'
   e.ws.template=e.ws.melee and tpl or equipment.template
   e.ws.template_name=comp.template_name
   if e.ws.ranged then e.ws.slot_component=equipment.condition.inventory_slot_component end
  end
  if e.bound_native_actions and e.bound_native_actions.special and not e.resource_missing then
   e.bound_native_actions.special:fixed_update(1/60,e.now)
  end
 end
 local lock,r,c,l;local sweep_frame
 if use_executor then
  loadmod('SmartMelee','SmartMeleeSpecialLifecycle')(e.s);loadmod('SmartMelee','SmartMeleeNativeChainRouting')(e.s)
  local ext=setmetatable({_action_handler=h,condition_func_params=function()return cond end,action_input_is_currently_valid=function(_,id,key,raw,t)if e.native_reject143 then return false end;return h:action_input_is_currently_valid(id,tpl.actions,cond,t,key,raw)end},{__index=cond.weapon_extension})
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
   local native_actions
   if full_action then
    e.native_action_ext=ext
    native_actions=bind_melee_native_actions(e,h,comp,tpl,cond,objects,nreq,reg,source,equipment,mode=='real_matrix_special_activation' or mode=='real_matrix_powered_lane')
    e.bound_native_actions=native_actions
    if equipment then params.weapon=ext._weapons.slot_primary end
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
    if os.getenv('GUARD_TRACE') and tti then
     local block=tpl.actions.action_block
     local raw=block and block.start_input
     local legal=raw and h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,e.now,raw,'action_two_hold')
     print('GUARD_BEFORE',frame,before_action,comp.action_context_id,comp.start_t,e.now-comp.start_t,tti,tostring(raw),tostring(legal),tostring(e.mod._pending_block_unit~=nil))
    end
    if mode~='real_same_snapshot' and mode~='real_planner_executor' then e.s._arbiter(e.now,e.ctx) end
    c,l=fixed_cache,fixed_lookup
    for _,values in ipairs(c) do values[1]=false end
    input_handler._frame,input_handler._action_lookup=frame,l
    if physical then
     for key,value in pairs(physical) do
      if value=='missing' then l[key]=nil elseif value=='nonplain' then setmetatable(c[l[key]],{});c[l[key]][1]=true else c[l[key]][1]=value end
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
    if os.getenv('GUARD_TRACE') and tti then
     print('GUARD_AFTER',frame,tostring(e.mod._auto_block_required),tostring(watch~=nil),tostring(watch and watch.sent_t),tostring(c[l.action_two_hold][1]),tostring(e.mod._pending_block_unit~=nil),tostring(e.T.reason))
    end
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
    if real and os.getenv('SF_FRAME_LEDGER')=='1' then
     local p=e.T.active and e.T.active.plan
     local first=p and p.first
     local status=p and p.context and p.context.status
     local target=status and status.unit
     local guard=e.mod._sd_block_watch
     local raw=physical or {}
     local function scalar(v) if v==nil then return '-' end return tostring(v) end
     local function bit(key) return scalar(c[l[key]] and c[l[key]][1]) end
     local row={frame,before_action,comp.current_action_name,comp.action_context_id,
       scalar(first and first.kind),scalar(first and first.action_name),
       scalar(e.mod._smart_melee_plan_generation22),window_completions,completed_sweeps,early_sweeps,
       scalar(guard and guard.confirmed),owner_released,block_ends,scalar(e.T.reason),
       scalar(e.mod._smart_melee_exact_reason146),scalar(e.mod._smart_melee_plan_reason142),
       target==e.target and 'FIXTURE_TARGET' or target and 'OTHER' or 'NONE',
       scalar(raw.action_one_pressed),scalar(raw.action_one_hold),scalar(raw.action_one_release),scalar(raw.action_two_hold),
       bit('action_one_pressed'),bit('action_one_hold'),bit('action_one_release'),bit('action_two_hold'),
       scalar(e.mod._auto_block_required),scalar(e.mod._smart_melee_charge_lock~=nil),
       scalar(e.mod._smart_melee_chain_tx146 and e.mod._smart_melee_chain_tx146.goal)}
     for i,v in ipairs(row) do row[i]=scalar(v):gsub('[,\r\n]',' ') end
     print('FRAME_LEDGER,'..table.concat(row,','))
    end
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
   if camera_fixture then
    e.s.os=setmetatable({clock=function()return 0 end},{__index=os})
    e.sms.status=fixture.production_status
    loadmod('SmartMelee','SmartMeleeCounterTiming')(e.s)
    e.mod.daemonhost_policy.target_allowed=function(u)return HEALTH_ALIVE[u]==true and u~=e.unit end
    e.mod.daemonhost_policy.attackable=e.mod.daemonhost_policy.target_allowed
    -- Keep actual native template sweep settings and run actual Reach math.
    -- Exported animation matrices are not in the native Lua archive; a
    -- controlled straight two-sample animation asset boundary is explicit.
    local matrices={}
    for _,a in pairs(tpl.actions) do
     if a.kind=='sweep' then
      for _,sweep in ipairs(a.sweeps or {}) do
       matrices[sweep.matrices_data_location]={
        [a.damage_window_start]={1,0,0,0,0,1,0,0,0,0,1,0,0,.4,0,1},
        [a.damage_window_end]={1,0,0,0,0,1,0,0,0,0,1,0,0,1.8,0,1},
       }
      end
     end
    end
    e.sms.reach20=loadmod('SmartMelee','SmartMeleeReach').new(function(path)return matrices[path]end,sweep_settings,function()return e.now end)
    e.sms.reach20:register(tpl)
    ext.weapon_template=function()return tpl end
    local ude=ScriptUnit.has_extension(e.unit,'unit_data_system')
    local native_ext=ScriptUnit.has_extension
    local inventory=h._inventory_component
    ScriptUnit.has_extension=function(u,k)
     if u==e.unit and k=='unit_data_system' then return {is_resimulating=false,read_component=function(_,n)
      if n=='weapon_action' then return comp elseif n=='inventory' then return inventory elseif n=='slot_primary' then return cond.inventory_slot_component
      elseif n=='slot_secondary' and equipment then return equipment.condition.inventory_slot_component
      else return ude:read_component(n)end
     end}end
     if u==e.unit and k=='weapon_system' then return ext end
     if u~=e.unit and (k=='unit_data_system' or k=='weapon_system') then return nil end
     return native_ext(u,k)
    end
    e.ctx.player=input_handler._player
    rec.tti=nil;rec.committed=false;rec.runtime_committed=false;rec.intersects=false
    local a={e=e,core=e.mod,shared=e.s,player=e.unit,target=e.target,template=tpl,wa=comp,ext=ext,service=e.service,ws=e.ws,handler=h,started=started,transitions=native_transitions,fixture=fixture,equipment=equipment,native_actions=native_actions}
    a.now=function()return e.now end
    a.step=function(physical,tti,new_attack)step(tti,new_attack,physical)end
    a.observed=function()return window_completions,completed_sweeps,early_sweeps,errors end
    a.final_input=function(key)return c and l[key] and c[l[key]][1] end
    a.external_native_stop=function(reason)
     h._alternate_fire_component=cond.alternate_fire_component or {is_active=false}
     h._action_input_extension.clear_input_queue_and_sequences=function(_,id)
      assert(id=='weapon_action');parser:clear_input_queue_and_sequences()
     end
     h:stop_action('weapon_action',reason,nil,e.now,tpl.actions,objects,params,cond)
     readback()
    end
    a.stop=function()e.status_available=false end
    return a
   end
   if real then
    if equipment then
     e.s.os=setmetatable({clock=function()return 0 end},{__index=os})
     loadmod('SmartMelee','SmartMeleeCounterTiming')(e.s)
     local epoch=e.mod._intent_epoch
     local receipt
     for _=1,65 do
      step()
      local action=tpl.actions[comp.current_action_name]
      if action and action.kind=='windup' then
       receipt=e.mod._smart_melee_request21
       if receipt and receipt.accepted_phases21.hold then break end
      end
     end
     assert(receipt and receipt.accepted_phases21.hold,'old native receipt absent')
     e.status_available=false
     local native_wield_allowed=function()
      local action=tpl.actions[comp.current_action_name]
      return action and action.kind=='sweep' and
       h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,e.now+1/60,'wield','wield_2')
     end
     if not wait_for(native_wield_allowed,150) then return 'NOT_VERIFIED','native wield window unavailable' end
     local old_context=comp.action_context_id
     local old_name=comp.current_action_name
     step(nil,false,{wield_2=true})
     local switch_physical=c[l.wield_2][1]==true
     local new_start=wait_for(function()return equipment.started~=nil end,180)
     local terminal=wait_for(function()return equipment.finished~=nil and comp.current_action_name=='none' end,220)
     local unwield=native_actions.starts.action_unwield
     local unwield_end=native_actions.finishes.action_unwield
     local wield=equipment.started
     local last=equipment.finished
     local no_replay=not c[l.action_one_pressed][1] and not c[l.action_one_hold][1]
      and not c[l.action_one_release][1] and not e.mod._smart_melee_charge_lock
      and (not e.T.active or e.T.active.request_id22~=receipt.request_id21)
     return new_start and terminal and switch_physical and no_replay and unwield
      and unwield.input=='wield_2' and unwield_end and unwield_end.reason=='unwield'
      and wield.context~=old_context and wield.context~=unwield.context
      and wield.slot=='slot_secondary' and wield.template==equipment.template.name
      and comp.slot_name=='slot_secondary' and comp.template_name==equipment.template.name
      and e.mod._intent_epoch>epoch and last.reason=='action_complete'
      and table.concat(equipment.transitions,',')=='unwield:slot_primary,wield:slot_secondary',
      'old_template='..tpl.name..'; old_slot=slot_primary; old_action='..old_name..'; old_context='..old_context
      ..'; old_receipt='..receipt.request_id21..'; used_input='..tostring(unwield and unwield.input)
      ..'; unwield_terminal='..tostring(unwield_end and unwield_end.reason)
      ..'; new_context='..tostring(wield and wield.context)..'; new_template='..comp.template_name
      ..'; new_slot='..comp.slot_name..'; wield_terminal='..tostring(last and last.reason)
      ..'; visual='..table.concat(equipment.transitions,',')..'; no_replay='..tostring(no_replay)
    end
    if mode:find('real_primary_',1,true)==1 then
     e.s.os=setmetatable({clock=function()return 0 end},{__index=os})
     local feature=get_mod('SmartMelee');local original_get=feature.get
     local disabled=false
     feature.get=function(self,key)
      if key=='smart_melee_trigger23' and disabled then return false end
      return original_get(self,key)
     end
     local function bits()return tostring(c[l.action_one_pressed][1])..'/'..tostring(c[l.action_one_hold][1])..'/'..tostring(l.action_one_release and c[l.action_one_release][1]) end
     local function receipt()
      local claim=e.mod._sms_input_claim_next6
      return claim and claim.frame139==e.T.frame139 and claim.cache==c and claim.primary_admission143 or nil
     end
     local function owned()
      local claim=e.mod._sms_input_claim_next6
      return claim and claim.frame139==e.T.frame139 and claim.cache==c and claim.owned.action_one_hold
     end
     local epoch=e.mod._intent_epoch or 0
     local press={action_one_pressed=true,action_one_hold=true}
     local function report(extra)
      return 'owner='..tostring(receipt()~=nil)..'; epoch='..tostring(e.mod._intent_epoch)..'; before_epoch='..epoch..'; raw_held='..tostring(e.mod._physical_lmb_held)..'; final='..bits()..'; native='..tostring(comp.current_action_name)..'; reason='..tostring(e.T.reason)..'; '..(extra or '')
     end
     if mode=='real_primary_off' then
      disabled=true;e.status_available=false;step(nil,false,press)
      return not receipt() and e.mod._intent_epoch==epoch+1 and c[l.action_one_pressed][1]==true and c[l.action_one_hold][1]==true,report('trigger off')
     elseif mode=='real_primary_no_plan' then
      e.status_available=false
      -- The projected endpoint models a live hostile reticle contact while
      -- the planner has no target result. No-target alone is a manual fallback.
      e.manual_surface='hostile'
      e.mod.smartmelee_close_sensor_envelope14624=function()return {template=tpl,reach=1} end
      local prior_started=#started
      local neutral=0
      local patterns={{action_one_pressed=true,action_one_hold=true},
       {action_one_hold=true},{action_one_release=true},
       {action_one_pressed=true,action_one_hold=true},{action_one_hold=true},
       {action_one_release=true}}
      for _,raw in ipairs(patterns) do
       step(nil,false,raw)
       local claim=e.mod._sms_input_claim_next6
       if claim and claim.offensive_wait16 and claim.frame139==e.T.frame139
        and claim.cache==c and not receipt() and not c[l.action_one_pressed][1]
        and not c[l.action_one_hold][1] and not c[l.action_one_release][1]
        and e.mod._intent_epoch==epoch then neutral=neutral+1 end
      end
      return neutral==#patterns and #started==prior_started,report('updated authorized offensive wait; neutral_frames='..neutral..'/'..#patterns..'; native_starts='..(#started-prior_started))
     elseif mode=='real_primary_initial' then
      step(nil,false,press)
      local first=receipt();local first_epoch=e.mod._intent_epoch
      local lock=e.mod._smart_melee_charge_lock
      local hold=owned();local n=#started
      local entered=wait_for(function()local a=tpl.actions[comp.current_action_name];return a and a.kind=='windup' end,40)
      return first~=nil and hold==true and first_epoch==epoch and lock and lock.request21.input_source23=='melee_trigger' and entered and #started>=n,report('initial_receipt='..tostring(first~=nil)..'; start_native='..tostring(entered))
     elseif mode=='real_primary_reject' then
      e.native_reject143=true;step(nil,false,press)
      local claim=e.mod._sms_input_claim_next6
      return not receipt() and claim and claim.offensive_wait16~=nil and e.mod._intent_epoch==epoch
       and not c[l.action_one_pressed][1] and not c[l.action_one_hold][1] and not c[l.action_one_release][1]
       and #started==0,report('updated authorized wait after native rejection; native starts='..#started)
     elseif mode=='real_primary_unknown' then
      step(nil,false,{action_one_pressed=true,action_one_hold=true,action_one_release='missing'})
      return not receipt() and e.T.reason=='physical-input-unknown' and c[l.action_one_pressed][1]==true,report('unknown native channel')
     elseif mode=='real_primary_nonplain' then
      step(nil,false,{action_one_pressed=true,action_one_hold='nonplain'})
      return not receipt() and e.mod._intent_epoch==epoch+1 and c[l.action_one_pressed][1]==true and c[l.action_one_hold][1]==true,report('preflight reject before write')
     elseif mode=='real_primary_rollback_generation_changed' then
      local writes,restore_writes=0,0
      local original_generation=e.simulation
      local function generation_fault()
       local info=debug.getinfo(2,'Sf')
       if not info or not info.source:find('SmartCombatMeleeContractsNext6.lua',1,true) then return end
       local name,prepared=debug.getupvalue(info.func,1)
       if type(prepared)~='table' or not prepared.slot then return end
       if name=='p' then
        writes=writes+1
        if writes==2 then
         assert(c[l.action_one_hold][1]==true,'first write absent')
         e.simulation=e.simulation+1
         e.ws.action_simulation_generation=e.simulation
         error('CONTROLLED_NATIVE_GENERATION_CHANGE_DURING_SECOND_WRITE')
        end
       elseif name=='item' and prepared.slot==c[l.action_one_hold] and prepared.old==false then
        if debug.getinfo(2,'l').currentline then
         local function_source=io.lines(root..'/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatMeleeContractsNext6.lua')
         for line=1,info.linedefined do
          local content=function_source()
          if line==info.linedefined and content and content:find('item.slot[index]=item.old',1,true) then restore_writes=restore_writes+1 end
         end
         for _ in function_source do end
        end
       end
      end
      debug.sethook(generation_fault,'l')
      local ok,err=pcall(step,nil,false,{action_one_pressed=true})
      debug.sethook();assert(ok,err)
      local scope=e.T.frame_scope140
      local invalid=scope and scope.rollback_unconfirmed143==e.T.frame139
      local first=not receipt() and e.mod._smart_melee_charge_lock==nil
       and not c[l.action_one_release][1] and e.mod._intent_epoch==epoch+1
      local native_start=comp.action_context_id
      local prior_started=#started
      e.status_available=false
      step()
      return writes==2 and restore_writes==0 and e.simulation==original_generation+1
       and invalid and first and not receipt() and not c[l.action_one_pressed][1]
       and not c[l.action_one_hold][1] and not c[l.action_one_release][1]
       and (#started==prior_started or (#started==prior_started+1
        and tpl.actions[started[#started].name].kind=='sweep')),
       report('prior_context='..native_start..'; input_writes='..writes..'; stale_restore_writes='..restore_writes..'; generation='..original_generation
        ..'->'..e.simulation..'; invalidated='..tostring(invalid)..'; first_frame_no_receipt='..tostring(first))
     elseif mode=='real_primary_slot_lost' then
      local entered=wait_for(function()return e.mod._smart_melee_charge_lock~=nil end,40)
      assert(entered,'no prior production owner')
      local request=e.mod._smart_melee_request21
      assert(request and request.accepted_phases21.hold,'prior native input receipt absent')
      local inventory=h._inventory_component
      local prior_weapon_state=e.s._weapon_state
      e.s._weapon_state=function(ctx)
       local ws=prior_weapon_state(ctx)
       if inventory.wielded_slot==nil then return nil end
       return ws
      end
      inventory.wielded_slot=nil
      local context=comp.action_context_id
      local prior_started=#started
      step(nil,false,{action_one_hold=true})
      local missing=e.T.reason=='equipment-slot-lost' and e.mod._intent_epoch==epoch+1
       and not e.mod._smart_melee_charge_lock and not e.mod._smart_melee_request21
       and not receipt() and c[l.action_one_hold][1]==true and not c[l.action_one_release][1]
      inventory.wielded_slot='slot_primary'
      e.status_available=false;step()
      return missing and not e.mod._smart_melee_charge_lock and not receipt()
       and not c[l.action_one_pressed][1] and (#started==prior_started or
        (#started==prior_started+1 and tpl.actions[started[#started].name].kind=='sweep')),
       report('prior_context='..context..'; old_request='..request.request_id21..'; lost_slot_cleared='..tostring(missing)
        ..'; current_context='..comp.action_context_id..'; equipment_boundary=INVENTORY_READBACK')
     elseif mode=='real_primary_rollback_unconfirmed' then
      local writes,restore_faults=0,0
      local changed=false
      local function fault()
       local info=debug.getinfo(2,'S')
       if not info or not info.source:find('SmartCombatMeleeContractsNext6.lua',1,true) then return end
       local n,v=debug.getupvalue(debug.getinfo(2,'f').func,1)
       if type(v)~='table' or not v.slot then return end
       if n=='p' and v.value~=nil then
        writes=writes+1
        if writes==2 then
         changed=c[l.action_one_hold][1]==true
         error('CONTROLLED_SECOND_WRITE_FAILURE')
        end
       elseif n=='item' and v.old==false and changed and restore_faults==0 then
        -- Only fault the actual assignment closure, not readback.
        local f=debug.getinfo(2,'f').func
        local source=debug.getinfo(f,'S')
        local text=assert(io.open(root..'/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatMeleeContractsNext6.lua'))
        local lines={};for line in text:lines()do lines[#lines+1]=line end;text:close()
        local line=lines[source.linedefined] or ''
        if line:find('item.slot[index]=item.old',1,true) then
         restore_faults=restore_faults+1
         error('CONTROLLED_ROLLBACK_FAILURE')
        end
       end
      end
      debug.sethook(fault,'l')
      local ok,err=pcall(step,nil,false,{action_one_pressed=true})
      debug.sethook();assert(ok,err)
      local scope=e.T.frame_scope140
      local poisoned=scope and scope.rollback_unconfirmed143==e.T.frame139
      local lock=e.mod._smart_melee_charge_lock
      local admitted=receipt()
      local final_hold=c[l.action_one_hold][1]
      local final_release=c[l.action_one_release][1]
      local safe=poisoned and not admitted and not lock and e.mod._intent_epoch==epoch+1
        and e.T.reason=='rollback-unconfirmed' and final_hold==true and final_release==false
      return writes==2 and restore_faults==1 and changed and safe,
       report('actual rollback fault; writes='..writes..'; restore_faults='..restore_faults..'; poisoned='..tostring(poisoned)..'; native cache uncertain; no replay/receipt')
     elseif mode=='real_primary_partial_settlement' then
      -- Fault injection at the actual second batch write, after the first
      -- changed a real cache channel. Do not synthesize a receipt or ACK.
      local write_count,changed_before_failure=0,false
      local function fault(event,line)
       local info=debug.getinfo(2,'S')
       if not info or not info.source:find('SmartCombatMeleeContractsNext6.lua',1,true) then return end
       local n,v=debug.getupvalue(debug.getinfo(2,'f').func,1)
       if n~='p' or type(v)~='table' or not v.slot or v.value==nil then return end
       write_count=write_count+1
       if write_count==2 then
        changed_before_failure=c[l.action_one_hold][1]==true
        debug.sethook();error('CONTROLLED_SECOND_CACHE_WRITE_FAILURE')
       end
      end
      debug.sethook(fault,'l')
      local ok,err=pcall(step,nil,false,{action_one_pressed=true})
      debug.sethook();assert(ok,err)
      return write_count==2 and changed_before_failure and not receipt()
       and e.mod._intent_epoch==epoch+1 and c[l.action_one_pressed][1]==true
       and c[l.action_one_hold][1]==false and c[l.action_one_release][1]==false,
       report('actual partial cache write fault; writes='..write_count..'; first_changed='..tostring(changed_before_failure))
     elseif mode=='real_primary_manual_existing' then
      disabled=true;step(nil,false,press)
      local entered=wait_for(function()local a=tpl.actions[comp.current_action_name];return a and a.kind=='windup' end,40)
      assert(entered,'manual root did not enter windup')
      disabled=false;step(nil,false,{action_one_hold=true})
      local lock=e.mod._smart_melee_charge_lock
      return not receipt() and not (lock and lock.request21 and lock.request21.input_source23=='melee_trigger') and e.T.reason~='eligible',report('manual native windup')
     else
      if mode=='real_primary_hold' or mode=='real_primary_release' or mode=='real_primary_continuation' then
       fixture.set_hp(1500);fixture.set_heavy_factor(8)
      end
      local entered=wait_for(function()local a=tpl.actions[comp.current_action_name];return a and a.kind=='windup' end,40)
      assert(entered,'native auto windup absent')
      local lock=e.mod._smart_melee_charge_lock;assert(lock and lock.request21,'missing auto request')
      local id=lock.request21.request_id21
      local action_before=comp.current_action_name
      if mode=='real_primary_hold' or mode=='real_primary_release' then
       assert(lock.kind=='heavy','fixture planner selected '..tostring(lock.kind)..', not heavy')
       step(nil,false,mode=='real_primary_hold' and press or {action_one_release=true})
       local claim=receipt();local nextlock=e.mod._smart_melee_charge_lock
       local still=e.mod._intent_epoch==epoch and nextlock==lock and not lock.input_lost138
       local final_hold=c[l.action_one_hold][1];local final_release=c[l.action_one_release][1]
       local accepted=claim~=nil and still and final_hold==true and final_release==false and comp.current_action_name==action_before
       return accepted,report('request='..tostring(id)..'; lock_preserved='..tostring(still)..'; raw_kind='..mode)
      elseif mode=='real_primary_continuation' then
       assert(lock.kind=='heavy','fixture planner selected '..tostring(lock.kind))
       local count=0
       for _=1,3 do
        step(nil,false,{action_one_hold=true})
        if receipt() and e.mod._smart_melee_charge_lock==lock and e.mod._intent_epoch==epoch
           and not lock.input_lost138 and comp.current_action_name==action_before
           and c[l.action_one_hold][1]==true and c[l.action_one_release][1]==false then count=count+1 end
       end
       local continued=wait_for(function()return tpl.actions[comp.current_action_name] and tpl.actions[comp.current_action_name].kind=='sweep' end,120)
       return count==3 and continued,report('owned consecutive frames='..count..'; native sweep='..tostring(continued))
      elseif mode=='real_primary_switch' then
       loadmod('SmartMelee','SmartMeleeCounterTiming')(e.s)
       step(nil,false,{wield_2=true})
       return not receipt() and c[l.wield_2][1]==true and e.mod._intent_epoch==epoch+1
          and e.mod._smart_melee_charge_lock==nil,report('manual wield input passes; prior automatic windup cleared by intent epoch; equipment extension boundary')
      elseif mode=='real_primary_rmb' then
       step(nil,false,{action_two_hold=true,action_one_pressed=true})
       return not receipt() and c[l.action_two_hold][1]==true and e.T.reason=='manual-guard-or-special',report('manual RMB')
      elseif mode=='real_primary_special' then
       step(nil,false,{weapon_extra_pressed=true,action_one_hold=true})
       return not receipt() and c[l.weapon_extra_pressed][1]==true and e.T.reason=='manual-guard-or-special',report('manual special')
      elseif mode=='real_primary_disable' then
       disabled=true;step(nil,false,{action_one_hold=true})
       return not receipt() and e.T.reason=='disabled' and lock.input_lost138==true,report('disabled owned transaction')
      end
      error('unhandled primary case '..mode)
     end
    end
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
    if mode:find('real_cache_generation_',1,true)==1 then
     local negative=mode:find('_negative',1,true)~=nil
     set_incoming(negative)
     local first=cached();assert((first==nil)==negative,'expected cache seed')
     local hits=e.mod._smart_melee_plan_cache_hits135 or 0
     local same=cached();assert(same==first and (e.mod._smart_melee_plan_cache_hits135 or 0)==hits+1,'expected stable cache hit')
     local before=e.mod._smart_melee_plan_cache_key
     if mode:find('_clock_',1,true) then e.clock=e.clock+1;e.ws.clock_generation=e.clock
     else e.simulation=e.simulation+1;e.ws.action_simulation_generation=e.simulation end
     local nextplan=cached()
     return e.mod._smart_melee_plan_cache_key~=before and (e.mod._smart_melee_plan_cache_hits135 or 0)==hits+1 and (nextplan==nil)==negative,
       'positive='..tostring(not negative)..'; generation='..mode..'; key_changed='..tostring(e.mod._smart_melee_plan_cache_key~=before)..'; reused='..tostring((e.mod._smart_melee_plan_cache_hits135 or 0)>hits+1)
    elseif mode=='real_cache_invalidation_secondary_candidate' then
     local secondary={}
     e.fixture_hp={[secondary]=180}
     HEALTH_ALIVE[secondary]=true
     local mt={}
     local function vec(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
     mt.__add=function(a,b)return vec(a.x+b.x,a.y+b.y,a.z+b.z)end
     mt.__sub=function(a,b)return vec(a.x-b.x,a.y-b.y,a.z-b.z)end
     mt.__div=function(a,d)return vec(a.x/d,a.y/d,a.z/d)end
     Vector3=setmetatable({length=function(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end,
      distance=function(a,b)return Vector3.length(a-b)end,
      dot=function(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end},{__call=function(_,...)return vec(...)end})
     local locations={[e.unit]=vec(0,0,0),[e.target]=vec(1.15,0,0),[secondary]=vec(1.4,.15,0)}
     e.s._camera=function()return locations[e.unit],vec(1,0,0)end
     e.s._unit_position=function(unit)return locations[unit] end
     local old_breed=e.s._breed
     e.s._breed=function(unit)if unit==secondary then return old_breed(e.target) end;return old_breed(unit)end
     local side={relation_units=function()return {e.target,secondary}end}
     Managers.state.extension={system=function(_,name)
      if name=='side_system' then return {get_default_player_side_name=function()return 'player' end,
       get_side_from_name=function()return side end} end
     end}
     local geometry_reads=0
     Managers.world={has_world=function()return true end,world=function()return {}end}
     World={physics_world=function(_,w)return {}end}
     PhysicsWorld={raycast=function()geometry_reads=geometry_reads+1;return false end}
     set_incoming(false)
     local first=cached()
     local original=first and first.context.targets and first.context.targets[2]
     if not original or original.unit~=secondary or original.visible~=true then
      return 'NOT_VERIFIED','native secondary geometry did not enter the real candidate set'
     end
     local key=e.mod._smart_melee_plan_cache_key
     local reuse=cached()==first
     local reads=geometry_reads
     e.fixture_hp[secondary]=0;HEALTH_ALIVE[secondary]=false
     local next_plan=cached()
     return reuse and key==e.mod._smart_melee_plan_cache_key and next_plan~=nil and next_plan~=first
      and next_plan.plan_generation22>first.plan_generation22
      and #next_plan.context.targets==1 and reads>0,
      'secondary_hp='..original.hp..'->0; previously_visible=true; native_plan_generation='
       ..first.plan_generation22..'->'..tostring(next_plan and next_plan.plan_generation22)
       ..'; stable_cache_reused='..tostring(reuse)..'; recomputed_targets='
       ..tostring(next_plan and #next_plan.context.targets)..'; physics=CONTROLLED_CLEAR_STATICS'
    elseif mode=='real_cache_invalidation_owner' or mode=='real_cache_invalidation_commitment' then
     set_incoming(false)
     local plan=cached()
     assert(plan and cached()==plan,'stable advisory cache absent')
     local entered=wait_for(function()return e.mod._smart_melee_charge_lock~=nil end,40)
     local lock=e.mod._smart_melee_charge_lock
     if not entered or not lock or not lock.request21 then return 'NOT_VERIFIED','native owner absent' end
     local request=lock.request21
     local key=e.mod._smart_melee_plan_cache_key
     local native_context=comp.action_context_id
     local count=completed_sweeps
     if mode=='real_cache_invalidation_owner' then
      step(nil,false,{action_two_hold=true})
      local manual=e.mod._physical_rmb_held==true and c[l.action_two_hold][1]
      local owner_retired=not e.T.active and (not e.mod._smart_melee_charge_lock or lock.input_lost138==true)
      local new=cached()
      return manual and owner_retired and (not new or new~=plan)
       and (key~=e.mod._smart_melee_plan_cache_key or not new),
       'prior_request='..request.request_id21..'; original_native_context='..native_context
        ..'; physical_guard_kept='..tostring(manual)..'; automatic_owner_retired='..tostring(owner_retired)
        ..'; old_advisory_reused='..tostring(new==plan)
     end
     fixture.set_hp(25)
     local committed=wait_for(function()
      local action=tpl.actions[comp.current_action_name]
      return action and action.kind=='sweep'
     end,110)
     local native_sweep=comp.current_action_name
     local same=committed and lock.request21==request and request.accepted_phases21.release==true
      and native_sweep==lock.plan.first.action_name
     e.status_available=false
     local terminal=wait_for(function()return completed_sweeps>count and comp.current_action_name=='none' end,150)
     e.status_available=true
     local afterwards=cached()
     return same and terminal and afterwards and afterwards~=plan and afterwards.plan_generation22>plan.plan_generation22,
      'commitment='..request.request_id21..'; original_sweep='..native_sweep..'; observed_original='..tostring(same)
      ..'; native_terminal='..tostring(terminal)..'; new_plan_generation='..tostring(afterwards and afterwards.plan_generation22)
    elseif mode=='real_cache_invalidation_defense_witness' then
     set_incoming(false)
     local initial=cached()
     local original=e.mod._smart_melee_plan_cache_key
     assert(initial and cached()==initial,'cached positive advisory plan absent')
     step(.15,true)
     step(.15-1/60)
     local w=e.mod._sms_native_block_witness146
     local watch=e.mod._sd_block_watch
     if not w or not w.provenance_verified146 or not watch or not watch.confirmed then
      return 'NOT_VERIFIED','no observed native defense witness'
     end
     local during=cached()
     local during_key=e.mod._smart_melee_plan_cache_key
     e.status_available=false
     local settled=wait_for(function()return not e.mod._sd_block_watch and comp.current_action_name=='none' end,130)
     e.status_available=true
     local after=cached()
     return settled and during~=initial and during_key~=original and after~=nil and after~=initial
      and e.mod._smart_melee_plan_cache_key~=during_key and after.plan_generation22>initial.plan_generation22,
      'actual_defense_request='..tostring(w.request_id146)..'; verified='..tostring(w.provenance_verified146)
       ..'; native_terminal='..tostring(settled)..'; defense_key_changed='..tostring(during_key~=original)
       ..'; current_plan='..tostring(after and after.plan_generation22)
    elseif mode:find('real_cache_invalidation_',1,true)==1 then
     local kind=mode:sub(#'real_cache_invalidation_'+1)
     set_incoming(false)
     local first=cached();assert(first and first.context,'positive seed absent')
     local initial_key=e.mod._smart_melee_plan_cache_key
     local hits=e.mod._smart_melee_plan_cache_hits135 or 0
     assert(cached()==first and (e.mod._smart_melee_plan_cache_hits135 or 0)==hits+1,'stable cache hit absent')
     local original_generation=first.plan_generation22
     local before=e.ws.action_name
     if kind=='target' then
      e.target={};HEALTH_ALIVE[e.target]=true
     elseif kind=='target_death' then
      fixture.set_hp(0);HEALTH_ALIVE[e.target]=false;e.status_available=false
     elseif kind=='weapon' then
      -- Replacement of the observed native template reference (same Mk).
      local replacement={};for k,v in pairs(tpl)do replacement[k]=v end;e.ws.template=replacement
     elseif kind=='slot' then
      -- Read-component boundary, not a C++ equip completion.
      e.ws.slot='slot_secondary'
     elseif kind=='native_action' then
      step();assert(e.ws.action_name~=before,'no actual native transition')
     elseif kind=='context' then
      e.ws.action_context_id146=(e.ws.action_context_id146 or 0)+1
     elseif kind=='resource' then
      local slot=e.ws.slot_component;assert(slot.num_special_charges~=nil,'no native charge resource')
      slot.num_special_charges=math.max(0,slot.num_special_charges-1)
     elseif kind=='geometry' then
      fixture.set_distance(3)
     elseif kind=='defense' then
      set_incoming(true)
     elseif kind=='epoch' then
      e.mod._intent_epoch=e.mod._intent_epoch+1
     else error('unimplemented boundary '..kind)end
     local second,why=cached()
     local changed=initial_key~=e.mod._smart_melee_plan_cache_key
     local no_reuse=second~=first
     local ok=changed and no_reuse
     if kind=='target' then ok=ok and second and second.context.status.unit==e.target end
     if kind=='target_death' or kind=='geometry' then
      -- update_plan may return a new advisory plan for an unavailable
      -- status. The actual input path must not admit it as an attack.
      local count=#started;step()
      ok=ok and #started==count and not e.mod._smart_melee_request21
       and (not second or (kind=='target_death' and second.context.status==nil) or (kind=='geometry' and second.context.status and not second.context.status.reachable))
     elseif kind=='defense' then ok=ok and second==nil end
     return ok==true,'changed_native_field='..kind..'; key_changed='..tostring(changed)..'; old_plan_reused='..tostring(not no_reuse)..'; old_generation='..tostring(original_generation)..'; new_generation='..tostring(second and second.plan_generation22)..'; old_action='..tostring(before)..'; current_action='..tostring(e.ws.action_name)..'; reason='..tostring(why)..'; boundary=CONTROLLED_OBSERVED_STATE'
        elseif mode=='real_matrix_special_activation' or mode=='real_matrix_powered_lane'
      or mode:find('real_special_native_',1,true)==1 then
     local case=mode:match('^real_special_native_(.+)$') or mode:match('^real_matrix_(.+)$')
     local slot=cond.inventory_slot_component
     assert(slot.special_active==false,'fixture must start in normal state')
     local function is_special(plan)
      local edge=plan and plan.first
      return edge and (edge.kind=='special' or edge.kind=='special_hold' or edge.kind=='special_release')
     end
     local function provenance()
      local events={}
      for _,event in ipairs(e.mod._smart_melee_native_events146 or {}) do events[event.stage]=event end
      return events
     end
     if (case=='special_activation' or case=='powered_lane') and (weapon=='ogryn_hammer_2h_p1_m1' or weapon=='powermaul_p2_m1') then
      e.status_available=false
      local windows=window_completions
      local event,chosen
      local before=comp.action_context_id
      if weapon=='ogryn_hammer_2h_p1_m1' then
       for _=1,65 do step(nil,false,{weapon_extra_hold=true}) end
       step(nil,false,{weapon_extra_release=true})
      else step(nil,false,{weapon_extra_pressed=true}) end
      local entered=wait_for(function()
       for name,start in pairs(native_actions.starts)do if tpl.actions[name].activate_special_during_sweep then chosen,event=name,start;return true end end
       return false
      end,120)
      if not entered then return 'NOT_VERIFIED','native transient sweep not entered; current='..comp.current_action_name..'; starts='..#started end
      local exact=event.context~=before and event.active_before==false and event.active_after==true and event.activation_t==event.t and slot.special_active==true
      local ended=wait_for(function()return native_actions.finishes[chosen]~=nil end,240)
      local terminal=native_actions.finishes[chosen]
      local ok=exact and ended and terminal.reason=='action_complete' and terminal.context==event.context and terminal.start==event.t and terminal.active_after==false and not slot.special_active and window_completions>windows
      return ok==true,'native ActionSweep.start/finish; action='..chosen..'; context='..event.context..'; active='..tostring(event.active_after)..'; activated_at='..tostring(event.activation_t)..'; terminal='..tostring(terminal and terminal.reason)..'; active_after_terminal='..tostring(slot.special_active)..'; windows='..(window_completions-windows)..'; transient_powered_sweep=true; hit_mass_and_geometry=CONTROLLED_NO_HIT; no_persistent_lane_claim=true'
     end
     if (case=='special_activation' or case=='powered_lane') and (tpl.weapon_special_class=='WeaponSpecialBlockCharges' and tpl.actions.action_special_activation and tpl.actions.action_special_activation.kind=='weapon_shout' or tpl.weapon_special_class=='WeaponSpecialKillCountCharges' and tpl.actions.action_special_throw and tpl.actions.action_special_throw.kind=='weapon_throw') then
      e.status_available=false
      local shield=tpl.weapon_special_class=='WeaponSpecialBlockCharges'
      local action=shield and 'action_special_activation' or 'action_special_throw'
      local cost=tpl.weapon_special_tweak_data.num_charges_to_consume_on_activation
      local initial=slot.num_special_charges;local blocked_events=0
      if shield then
       step(nil,false,{action_two_hold=true})
       if not native_actions.block.is_blocking then return 'NOT_VERIFIED','native initial block not observed' end
       while slot.num_special_charges<cost and blocked_events<cost+1 do
        -- Engine block-result boundary; actual native class receives a controlled successful block event.
        native_actions.special:blocked_attack(e.target,0,false,false);blocked_events=blocked_events+1
       end
       for _=1,35 do step() end
       step(nil,false,{weapon_extra_pressed=true,weapon_extra_hold=true})
       for _=1,36 do step(nil,false,{weapon_extra_hold=true}) end
       step(nil,false,{weapon_extra_release=true})
      else step(nil,false,{weapon_extra_pressed=true}) end
      local entered=wait_for(function()return native_actions.starts[action]~=nil end,120)
      local event=native_actions.starts[action]
      if not entered then return 'NOT_VERIFIED','resource-backed native route not entered; current='..comp.current_action_name..'; charges='..tostring(slot.num_special_charges)..'; initial='..tostring(initial)..'; blocks='..blocked_events end
      local ended=wait_for(function()return native_actions.finishes[action]~=nil end,240)
      local terminal=native_actions.finishes[action];local emission=native_actions.resource_emission
      local used=shield and emission and emission.before-emission.after or event.charges_before-event.charges_after
      local ok=ended and emission and emission.context==event.context and emission.start==event.t and terminal.context==event.context and terminal.start==event.t and terminal.reason=='action_complete' and used==cost and not slot.special_active and (not shield or blocked_events>0 and not native_actions.block.is_blocking and (native_actions.shout_queries or 0)>0)
      if case=='powered_lane' then return 'NOT_VERIFIED','direct resource-backed special executed='..tostring(ok)..'; separate persistent powered lane requires independent source proof' end
      return ok==true,'actual resource-backed native special; action='..action..'; class='..tpl.weapon_special_class..'; initial_charges='..tostring(initial)..'; block_events='..blocked_events..'; cost='..tostring(cost)..'; used='..tostring(used)..'; emission='..tostring(emission and emission.kind)..'; context='..event.context..'; terminal='..tostring(terminal and terminal.reason)..'; final_charges='..slot.num_special_charges..'; active_after_terminal='..tostring(slot.special_active)..'; engine_hit=UNOBSERVED'
     end
     if case=='rejection' then
      local before=comp.action_context_id
      e.status_available=false
      slot.num_special_charges=0
      e.resource_missing=true
      local admitted=h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,e.now+1/60,
       'start_attack_special','weapon_extra_hold')
      step(nil,false,{weapon_extra_hold=true})
      local raw_kept=c[l.weapon_extra_hold][1]
      local empty=comp.action_context_id==before and not slot.special_active and #started==0
      return not admitted and raw_kept and empty and not provenance().NATIVE_EFFECT_OBSERVED
       and not e.mod._smart_melee_request21,'gate=NATIVE_EMPTY_CHARGE_DENIAL; raw_kept='..tostring(raw_kept)
        ..'; native_context='..comp.action_context_id..'; native_special='..tostring(slot.special_active)
     end
     if case=='low_value' or case=='normal_sufficient' or case=='unknown_value' or case=='resource_missing' then
      if case=='unknown_value' then
       e.damage_available=false
      elseif case=='resource_missing' then
       if type(slot.num_special_charges)~='number' then return 'NOT_VERIFIED','no observed resource component' end
       slot.num_special_charges=0
       e.resource_missing=true
      else
       fixture.set_hp(case=='low_value' and 25 or 40)
      end
      local plan,reason=cached()
      local normal=plan and (plan.first.kind=='light' or plan.first.kind=='heavy')
      local count=#started
      for _=1,20 do step() end
      local events=provenance()
      local absent=not is_special(plan) and not events.SPECIAL_INPUT_REQUESTED and slot.special_active==false
      return absent and (normal or case=='unknown_value')==true
       and (case=='unknown_value' or #started>count),
       'normal='..tostring(normal)..'; plan='..tostring(plan and plan.first.action_name)
        ..'; reason='..tostring(reason)..'; special_requested='..tostring(events.SPECIAL_INPUT_REQUESTED~=nil)
        ..'; special_active='..tostring(slot.special_active)..'; native_starts='..(#started-count)
     end
     if case=='existing_commitment' then fixture.set_hp(25) else
      fixture.set_hp(475);fixture.set_powered_factor(4)
     end
     local value_observations={}
     if case=='high_value' then
      local actual_marginal=sms.activation_marginal
      sms.activation_marginal=function(actions,current,activation,ctx)
       local m=actual_marginal(actions,current,activation,ctx)
       local a,b=m and m.before,m and m.after
       value_observations[#value_observations+1]=tostring(current)..'>'..tostring(activation)..':normal='..tostring(a and a.value)..',powered='..tostring(b and b.value)..',normal_attack='..tostring(a and a.attack)..',powered_attack='..tostring(b and b.attack)..',gain='..tostring(m and m.score)..',useful='..tostring(m and m.useful)..',breakpoint='..tostring(m and m.breakpoint_gain)..',resources='..tostring(ctx and ctx.special_charges)
       return m
      end
     end
     local plan,why=cached()
     if case=='existing_commitment' then
      if not plan or is_special(plan) then return 'NOT_VERIFIED','normal commitment seed absent: '..tostring(why) end
      local committed=wait_for(function()return e.mod._smart_melee_charge_lock~=nil end,40)
      local lock=e.mod._smart_melee_charge_lock
      if not committed or not lock or not lock.request21 then return 'NOT_VERIFIED','owned normal windup absent' end
      fixture.set_hp(950);fixture.set_powered_factor(5)
      local started_sweep=wait_for(function()return comp.current_action_name==lock.plan.first.action_name end,120)
      return started_sweep and not provenance().SPECIAL_INPUT_REQUESTED and slot.special_active==false,
       'commitment='..tostring(lock.request21.request_id21)..'; native_sweep='..comp.current_action_name
       ..'; activation_while_committed='..tostring(provenance().SPECIAL_INPUT_REQUESTED~=nil)
     end
     local manual=not is_special(plan)
     if manual and case=='high_value' then
      return 'NOT_VERIFIED','planner selected '..tostring(plan and plan.first.action_name)..'; reason='..tostring(why)..'; actual_marginals='..table.concat(value_observations,'~')
     end
     local edge=plan and plan.first
     local special_key,special_input='special_action','weapon_extra_pressed'
     local contextual_source,contextual_physical,contextual_evidence
     if manual then
      local chosen
      for name,setting in pairs(tpl.actions)do
       local input=setting.start_input
       local first=tpl.action_inputs[input] and tpl.action_inputs[input].input_sequence[1]
       local raw=first and first.input
       local stateful=setting.kind=='activate_special' or setting.kind=='toggle_special'
        or setting.kind=='toggle_special_with_block' or setting.activate_special_during_windup==true
       if native_actions.bound[name] and stateful and (raw=='weapon_extra_pressed' or raw=='weapon_extra_hold')
        and h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,e.now+1/60,input,raw) then
        if chosen and special_key~=input then
         return 'NOT_VERIFIED','multiple stateful input lanes require contextual preparation'
        end
        chosen,special_key,special_input=name,input,raw
       end
      end
      if chosen then
       -- Ask the actual native idle resolver for the selected destination.
       -- Native action_priority and condition functions decide between actions.
       chosen=h:_valid_action_from_action_input(tpl.actions,special_key,e.now+1/60,0,cond,special_input)
       if not chosen or not native_actions.bound[chosen] then
        return 'NOT_VERIFIED','stateful route is not admitted by the actual idle resolver'
       end
      elseif case=='special_activation' then
       -- The existing stateful resolver is not a predicate for direct specials.
       -- Walk the actual ordered native input hierarchy, then execute only the
       -- native destination resolved from its legal raw physical input.
       local direct_key,direct_raw,direct_name
       local function find_direct(entries)
        for _,entry in ipairs(entries or {}) do
         local key=entry.input
         local def=tpl.action_inputs[key]
         local seq=def and def.input_sequence
         local raw=seq and #seq==1 and seq[1].input
         if (raw=='weapon_extra_pressed' or raw=='weapon_extra_hold') and
          h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,e.now+1/60,key,raw) then
          local name,setting=h:_valid_action_from_action_input(tpl.actions,key,e.now+1/60,0,cond,raw)
          -- A sweep with native persistent or transient state changes needs
          -- those native class methods too. Do not equate its mere start with
          -- a completed powered-state lifecycle.
          if name and setting and (setting.kind=='block' and native_actions.bound[name] or setting.kind=='sweep' and not setting.activate_special_during_sweep
           and not setting.toggle_special_on_during_sweep and not setting.toggle_special_off_during_sweep) then
           return key,raw,name
          end
         end
        end
       end
       direct_key,direct_raw,direct_name=find_direct(tpl.action_input_hierarchy)
       if direct_name then
        e.status_available=false
        local windows=window_completions
        local before=#started
        local initial_special=slot.special_active
        step(nil,false,{[direct_raw]=true})
        local admitted=started[#started]
        if #started~=before+1 or not admitted or admitted.name~=direct_name or admitted.raw~=direct_raw then
         return false,'direct native route mismatch; expected='..direct_name..'; actual='..tostring(admitted and admitted.name)
        end
        if tpl.actions[direct_name].kind=='block' then
         local witnessed=native_actions.block.is_blocking==true and comp.action_context_id==admitted.context
         for _=1,6 do
          if comp.current_action_name~=direct_name or comp.action_context_id~=admitted.context then break end
          step(nil,false,{[direct_raw]=true})
          witnessed=witnessed or native_actions.block.is_blocking==true and comp.action_context_id==admitted.context
         end
         if direct_raw=='weapon_extra_hold' and fixed_lookup.weapon_extra_release then step(nil,false,{weapon_extra_release=true}) end
         local ended=wait_for(function()return native_actions.finishes[direct_name]~=nil and not native_actions.block.is_blocking and comp.current_action_name=='none' end,240)
         local terminal=native_actions.finishes[direct_name]
         local exact=terminal and terminal.context==admitted.context and terminal.start==admitted.t
         if not witnessed or not ended or not exact then return 'NOT_VERIFIED','native special block boundary; actual_block='..tostring(witnessed)..'; terminal='..tostring(terminal and terminal.reason)..'; exact='..tostring(exact) end
         return true,'DIRECT_SPECIAL_BLOCK; action='..direct_name..'; context='..admitted.context..'; start='..admitted.t..'; native_block_observed=true; terminal='..terminal.reason..'; native_block_cleared=true; no_hit_or_riposte_claim=true'
        end
        local terminal
        local done=wait_for(function()
         for _,event in ipairs(native_actions.sweep_terminals) do
          if event.name==direct_name and event.context==admitted.context and event.start==admitted.t then
           terminal=event;return true
          end
         end
         return false
        end,180)
        local complete=done and terminal.reason=='action_complete' and window_completions==windows+1
         and slot.special_active==initial_special and comp.current_action_name=='none'
        return complete==true,'DIRECT_SPECIAL_NATIVE_WINDOW_AND_TERMINAL; key='..direct_key..'; raw='..direct_raw
         ..'; action='..direct_name..'; start='..admitted.t..'; context='..admitted.context
         ..'; terminal='..tostring(terminal and terminal.reason)..'; windows='..(window_completions-windows)
         ..'; persistent_state_unchanged='..tostring(slot.special_active==initial_special)
         ..'; scope=CONTROLLED_NATIVE_LUA_WINDOW_NO_HIT_OR_DAMAGE'
       end
      end
      if not chosen then return 'NOT_VERIFIED','native special requires further contextual, state, or class execution' end
      if tpl.weapon_special_class=='WeaponSpecialCharging' and (case=='special_activation' or case=='powered_lane') then
       e.status_available=false
       for _=1,60 do
        step(nil,false,{action_two_hold=true})
        local guard=comp.current_action_name;local ga=tpl.actions[guard]
        if ga and ga.kind=='block' and native_actions.block.is_blocking then
         local route,why=e.sms.native_chain_special_routes_next4(e.ws,fixed_lookup,4)
         if ga.allowed_chain_actions and ga.allowed_chain_actions[special_key] and h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,e.now+1/60,special_key,special_input) then
          local chain=ga.allowed_chain_actions[special_key]
          if chain.action_name and native_actions.bound[chain.action_name] then
           contextual_source={name=guard,context=comp.action_context_id,start=comp.start_t}
           chosen=chain.action_name;contextual_physical={action_two_hold=true,[special_input]=true}
           contextual_evidence=route and route[chosen] and 'production_route_present' or 'native_handler_admitted; production_route='..tostring(why)
           break
          end
         end
        end
       end
       if not contextual_source then return 'NOT_VERIFIED','native guard special chain not admitted' end
      end
      e.status_available=false
      edge={action_name=chosen,chain_key=special_key}
     end
     local action=tpl.actions[edge.action_name]
     if not action or not native_actions.bound[edge.action_name] or tpl.weapon_special_class=='WeaponSpecialCharging' and not native_actions.special then
      return 'NOT_VERIFIED','native action class boundary for selected special '..tostring(edge.action_name)
     end
     local before_charges=slot.num_special_charges
     local before_special=slot.special_active_start_t
     local before_heat=slot.overheat_current_percentage
     if manual then step(nil,false,contextual_physical or {[special_input]=true}) end
     local native_start=wait_for(function()return native_actions.starts[edge.action_name]~=nil end,100)
     local start=native_actions.starts[edge.action_name]
     if not native_start then
      return 'NOT_VERIFIED','selected special not admitted; action='..edge.action_name..'; reason='..tostring(e.T.reason)..'; error='..tostring(e.last_error)
     end
     local activated=wait_for(function()return slot.special_active==true end,120)
     if not activated then return false,'native start without special state transition: '..edge.action_name end
     local source_state_proven=slot.special_active_start_t>before_special and slot.special_active_start_t>=start.t
     local charges=slot.num_special_charges
     local need_followup=case=='powered_lane' or case=='powered_windup' or case=='powered_followup' or case=='return_normal'
     if manual and need_followup then e.status_available=true end
     local finishing=wait_for(function()return native_actions.finishes[edge.action_name]~=nil end,150)
     local finish=native_actions.finishes[edge.action_name]
     local events=provenance()
     local acknowledged=events.NATIVE_EFFECT_OBSERVED and events.NATIVE_EFFECT_OBSERVED.action==edge.action_name
     local windup_event,actual_sweep
     -- ActionWindup.start may activate the special within this very context.
     -- Accept the initial windup only with observed before/after state and the
     -- native activation timestamp, matching start, context and terminal.
     if action.kind=='windup' and action.activate_special_during_windup==true
      and start.active_before==false and start.active_after==true
      and start.activation_t==start.t and start.activation_t>before_special
      and type(start.charges_before)=='number' and type(start.charges_after)=='number'
      and start.charges_after<start.charges_before
      and finish and finish.context==start.context and finish.start==start.t then
      for _,event in ipairs(started) do
       if event.name==edge.action_name and event.t==start.t and event.context==start.context
        and event.special_at_start then windup_event=event;break end
      end
     end
     for _,event in ipairs(started) do
      if event.t>start.t and event.special_at_start then
       local kind=tpl.actions[event.name].kind
       if kind=='windup' then windup_event=event elseif kind=='sweep' then actual_sweep=event end
      end
     end
     if need_followup then
      wait_for(function()
       for _,event in ipairs(started) do
        if event.t>start.t and event.special_at_start and tpl.actions[event.name].kind=='sweep' then
         actual_sweep=event
         return true
        elseif event.t>start.t and event.special_at_start and tpl.actions[event.name].kind=='windup' then
         windup_event=event
        end
       end
       return false
      end,160)
     end
     local powered_terminal=false
     if actual_sweep then
      e.status_available=false
      powered_terminal=wait_for(function()
       return native_actions.sweep_finishes[actual_sweep.name]~=nil
        and native_actions.sweep_finishes[actual_sweep.name]>=actual_sweep.t
      end,160)
     end
     local normal_return=false
     if case=='return_normal' then
      e.status_available=false
      normal_return=wait_for(function()return slot.special_active==false end,480)
      e.status_available=true;fixture.set_hp(25)
      local next_plan=cached()
      normal_return=normal_return and next_plan~=nil and not is_special(next_plan)
       and next_plan.special_active~=true
     end
     local result=finishing and start.context>0 and start.input~=nil and source_state_proven
      and (manual and start.input==special_input or not manual and acknowledged)
     if contextual_source then
      local old=native_actions.finishes[contextual_source.name]
      result=result and old and old.context==contextual_source.context and old.start==contextual_source.start and old.reason=='new_interrupting_action' and start.context~=contextual_source.context and old.t==start.t
       and type(before_heat)=='number' and slot.overheat_current_percentage>before_heat
     end
     if case=='resource_transition' then result=result and type(before_charges)=='number' and charges~=before_charges end
     if case=='powered_windup' then result=result and windup_event~=nil end
     if case=='powered_followup' or case=='powered_lane' then result=result and windup_event~=nil and powered_terminal end
     if case=='return_normal' then result=result and normal_return end
     return result==true,'planned='..edge.action_name..'; gain_policy='..tostring(edge._sms_special_behavior)
      ..'; used_input='..tostring(start.input)..'; context='..start.context..'; native_active='..tostring(activated)
      ..'; charges='..tostring(before_charges)..'->'..tostring(charges)..'; ack='..tostring(acknowledged)
      ..'; terminal='..tostring(finish and finish.reason)..'; powered_windup='..tostring(windup_event and windup_event.name)
      ..'; powered_sweep='..tostring(actual_sweep and actual_sweep.name)..'; powered_terminal='..tostring(powered_terminal)
      ..'; normal_return='..tostring(normal_return)..'; native_slot_proof='..tostring(source_state_proven)
      ..'; input_provenance='..(manual and 'PHYSICAL_SPECIAL' or 'PLANNER_EXECUTOR')
      ..'; contextual_source='..tostring(contextual_source and contextual_source.name)..'; contextual_context='..tostring(contextual_source and contextual_source.context)..'; contextual_route='..tostring(contextual_evidence)..'; heat='..tostring(before_heat)..'->'..tostring(slot.overheat_current_percentage)
    elseif mode=='real_matrix_push' or mode=='real_matrix_push_followup' then
     e.status_available=false
     local follow=mode=='real_matrix_push_followup'
     local block_input={action_two_hold=true}
     local block_started
     for _=1,25 do
      step(nil,false,block_input)
      local action=tpl.actions[comp.current_action_name]
      if action and action.kind=='block' and native_actions.block.is_blocking then block_started=comp.current_action_name;break end
     end
     if not block_started then return 'NOT_VERIFIED','native block unavailable from observed root' end
     local push_link=tpl.actions[block_started].allowed_chain_actions.push
     local push_edge=push_link and (push_link.action_name and push_link or push_link[1])
     if not push_edge then return 'NOT_VERIFIED','native block has no push edge' end
     local open_after=push_edge.chain_time or 0
     for _=1,math.ceil(open_after*60) do step(nil,false,block_input) end
     local push_input={action_two_hold=true,action_one_pressed=true,action_one_hold=true}
     step(nil,false,push_input)
     local held={action_two_hold=true,action_one_hold=true}
     local push_name
     for _=1,36 do
      local action=tpl.actions[comp.current_action_name]
      if action and action.kind=='push' then push_name=comp.current_action_name;break end
      step(nil,false,held)
     end
     if not push_name then return 'NOT_VERIFIED','native ActionHandler denied push from '..block_started end
     local native_start=native_actions.starts[push_name]
     local push_links=tpl.actions[push_name].allowed_chain_actions or {}
     local follow_links={}
     for key,links in pairs(push_links) do
      if key:find('push_follow',1,true) then
       for _,link in ipairs(links.action_name and {links} or links) do
        follow_links[link.action_name]=key
       end
      end
     end
     local follow_name,follow_raw,follow_terminal
     if follow then
      if not next(follow_links) then return 'NOT_VERIFIED','observed push has no push follow-up edge: '..push_name end
      for _=1,70 do
       step(nil,false,held)
       if follow_links[comp.current_action_name] then
        follow_name,follow_raw=comp.current_action_name,comp.used_input
        break
       end
       if comp.current_action_name~=push_name then break end
      end
      if not follow_name then return 'NOT_VERIFIED','native follow-up did not start; push='..push_name..'; action='..comp.current_action_name end
      local follow_window=window_completions
      local follow_sweeps=completed_sweeps
      local initial_kind=tpl.actions[follow_name].kind
      if initial_kind=='windup' then
       local links=tpl.actions[follow_name].allowed_chain_actions or {}
       local destination
       for key,chained in pairs(links) do
        if key:find('push_follow',1,true) then
         for _,edge in ipairs(chained.action_name and {chained} or chained) do
          if tpl.actions[edge.action_name].kind=='sweep' then destination=edge.action_name end
         end
        end
       end
       if destination then
        for _=1,12 do step(nil,false,held) end
        step(nil,false,{action_one_release=true})
        follow_terminal=wait_for(function()return comp.current_action_name==destination end,60)
       end
      elseif initial_kind=='target_finder' and native_actions.bound[follow_name] then
       local target_action=tpl.actions[follow_name]
       local links=target_action.allowed_chain_actions
       local fling=links and links.fling_target and links.fling_target.action_name
       local terminal=wait_for(function()return native_actions.finishes[follow_name]~=nil end,120)
       if terminal then
        local ended=native_actions.finishes[follow_name]
        local no_target=native_actions.target_reads()>0
         and not native_actions.components.action_module_target_finder.target_unit_1
        if ended.reason=='new_interrupting_action' and fling and native_actions.starts[fling] then
         follow_terminal=no_target and wait_for(function()return native_actions.finishes[fling]~=nil end,120)
        else
         follow_terminal=no_target and (ended.reason=='action_complete' or ended.reason=='hold_input_released')
        end
       end
      else
       follow_terminal=initial_kind=='sweep'
      end
      if initial_kind~='target_finder' then
       follow_terminal=follow_terminal and wait_for(function()
        return completed_sweeps>follow_sweeps and window_completions>follow_window
       end,160)
      end
     end
     local push_finished=wait_for(function()return native_actions.finishes[push_name]~=nil end,150)
     local finish=native_actions.finishes[push_name]
     local prior_starts=#started
     e.status_available=true
     local resumed=wait_for(function()
      local action=tpl.actions[comp.current_action_name]
      return #started>prior_starts and action and action.kind=='windup' and e.mod._smart_melee_charge_lock~=nil
     end,150)
     local stamina_end=native_actions.stamina.current_fraction
     local actual_resource=native_actions.push_cost==0 and stamina_end==1
      or native_actions.push_cost>0 and stamina_end<1
     local ok=native_start and native_start.input=='action_one_pressed' and native_start.context>0
      and push_finished and actual_resource and native_actions.contacts==1 and resumed
      and (not follow or follow_terminal==true)
     return ok==true,'block='..block_started..'; push='..push_name..'; used_input='..tostring(native_start and native_start.input)
      ..'; context='..tostring(native_start and native_start.context)..'; stamina=1->'..stamina_end
      ..'; push_cost='..native_actions.push_cost..'; finish='..tostring(finish and finish.reason)
      ..'; follow_up='..tostring(follow_name)..'; follow_input='..tostring(follow_raw)
      ..'; follow_terminal='..tostring(follow_terminal)..'; planner_resumed='..tostring(resumed)
      ..'; targeting_boundary='..(native_actions.target_reads and 'CONTROLLED_NO_TARGET' or 'NONE')
      ..'; planner_reason='..tostring(e.T.reason)..'; planner_error='..tostring(e.last_error)
      ..'; collision=CONTROLLED_NO_CONTACT'
    elseif mode=='real_matrix_cache' then
     set_incoming(false)
     local first=cached();if not first then return false,'no verified plan seed' end
     local hits=e.mod._smart_melee_plan_cache_hits135 or 0
     local same=cached()
     local reused=same==first and (e.mod._smart_melee_plan_cache_hits135 or 0)==hits+1
     e.mod._intent_epoch=e.mod._intent_epoch+1
     local second=cached()
     return reused and second~=nil and second~=first,'same_input_hit='..tostring(reused)..'; epoch_invalidation='..tostring(second~=nil and second~=first)
    elseif mode:find('real_bench_',1,true)==1 then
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
      local reasons={};local stops=0
      local ok,detail=timed(function()local plan,reason=sms.build_plan(ws,status,e.now);add(plan);if not plan then local key=tostring(reason);reasons[key]=(reasons[key] or 0)+1;if key:find('budget',1,true) then stops=stops+1 end end end,iterations,successes)
      local out={};for k,v in pairs(reasons)do out[#out+1]=k..':'..v end;table.sort(out)
      return ok,detail..'; budget_stops='..stops..'; no_plan_reasons='..table.concat(out,',')
     elseif mode=='real_bench_update' then
      local reasons={};local stops=0
      local ok,detail=timed(function()
       e.mod._smart_melee_plan_cache_key=nil
       local plan,reason=cached();add(plan);if not plan then local key=tostring(reason);reasons[key]=(reasons[key] or 0)+1;if key:find('budget',1,true) then stops=stops+1 end end
      end,iterations,successes)
      local out={};for k,v in pairs(reasons)do out[#out+1]=k..':'..v end;table.sort(out)
      return ok,detail..'; budget_stops='..stops..'; no_plan_reasons='..table.concat(out,',')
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
      for setup_attempt=2,5 do
       if p and p.context then break end
       e.mod._smart_melee_plan_cache_key=nil
       p=cached()
      end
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
      for setup_attempt=2,5 do
       if p and p.context then break end
       e.mod._smart_melee_plan_cache_key=nil
       p=cached()
      end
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
    elseif mode=='real_update_preparation_budget' then
     local elapsed=0
     local original=sms.runtime_special_state
     local calls=0
     e.s.os=setmetatable({clock=function()return elapsed end},{__index=os})
     sms.runtime_special_state=function(...)
      calls=calls+1
      if calls==1 then elapsed=.004 end
      return original(...)
     end
     local plan,reason=cached()
     return not plan and reason=='planner-budget-cooperative-stop' and calls>0,
      '4ms controlled preparation; same search deadline; calls='..calls..'; plan='..tostring(plan and plan.first.kind)..'; reason='..tostring(reason)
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
    if mode:find('real_named_guard_',1,true)==1 then
     local case=mode:sub(#'real_named_guard_'+1)
     e.status_available=false
     local function obtain()
      step(.15,true)
      for j=1,5 do
       step(.15-j/60)
       local w=e.mod._sms_native_block_witness146
       if w and w.native_started and w.provenance_verified146 then return w end
      end
     end
     local first=obtain()
     if not first then return 'NOT_VERIFIED','native starting guard lacks source witness' end
     local first_guard=comp.current_action_name
     local context=comp.action_context_id
     local source_time=rec.action_start_t
     local exit=wait_for(function()
      local ended=native_actions.finishes[first_guard]
      return ended and not native_actions.block.is_blocking and not e.mod._sd_block_watch
        and not e.mod._auto_block_required and comp.current_action_name=='none'
     end,110)
     if not exit then return false,'native guard owner did not settle' end
     local terminal=native_actions.finishes[first_guard]
     local second
     if case=='new_independent_threat' then
      step();step();step()
      local prior=rec
      rec={}
      for key,value in pairs(prior)do rec[key]=value end
      rec.unit={};HEALTH_ALIVE[rec.unit]=true
      rec.action_start_t=e.now
      second=obtain()
      if not second then return 'NOT_VERIFIED','second defense did not acquire native owner' end
      local independent=second.unit~=first.unit and second.request_id146~=first.request_id146
       and second.input_pre_native_id146~=first.input_pre_native_id146 and rec.action_start_t>source_time
      return independent and first.native_started and second.provenance_verified146,
       'first_request='..first.request_id146..'; second_request='..second.request_id146
        ..'; first_guard_context='..context..'; next_guard_context='..comp.action_context_id
        ..'; first_terminal='..terminal.reason..'; independent='..tostring(independent)
     end
     local count=#started
     e.status_available=true
     local resumed=wait_for(function()
      local action=tpl.actions[comp.current_action_name]
      return #started>count and action and action.kind=='windup' and e.mod._smart_melee_charge_lock~=nil
     end,100)
     return resumed and terminal.reason=='hold_input_released' and native_block_verified==1
      and first.requested and first.selected and first.native_started and first.provenance_verified146
      and (case~='stale_owner_settlement' or not e.T:busy(e.now)),
      'source_impact=CONTROLLED_THREAT_OBSERVATION; request='..first.request_id146
       ..'; pre_context='..tostring(first.input_pre_native_id146)..'; block_context='..context
       ..'; native_terminal='..terminal.reason..'; owner_terminal='..tostring(exit)
       ..'; resumed='..tostring(resumed)..'; stale_guard_frames='..stale
    elseif mode=='real_terminal_native_rejection' then
     local late=wait_for(function()
      local action=tpl.actions[comp.current_action_name]
      return action and action.kind=='sweep' and e.now-comp.start_t<1/60
     end,100)
     if not late then return 'NOT_VERIFIED','native sweep absent' end
     local at_reject=e.now+1/60
     local before=comp.action_context_id
     local native_action=comp.current_action_name
     local valid=h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,at_reject,'start_attack','action_one_hold')
     if valid then return 'NOT_VERIFIED','native source chain immediately legal; no denial chosen' end
     e.status_available=false
     step(nil,false,{action_one_pressed=true,action_one_hold=true})
     local same=comp.action_context_id==before and comp.current_action_name==native_action
     local denied=not e.T.active and not e.mod._smart_melee_charge_lock
     local completed=wait_for(function()return completed_sweeps>0 and comp.current_action_name=='none' end,170)
     return same and denied and completed,'native_action='..native_action..'; same_context_after_denied_input='
      ..tostring(same)..'; stale_owner_absent='..tostring(denied)..'; natural_terminal='..tostring(completed)
    end
    local trace_frame=mode and tonumber(mode:match('^real_terminal_preemption_(%d+)$'))
    if mode=='real_long' or trace_frame then
     local schedule={ [100]=true,[310]=true,[520]=true }
     local threat_start,observed
     for i=1,750 do
      if schedule[i] then threat_start=i end
      local tti=threat_start and .26-(i-threat_start)/60 or 0
      local is_manual=i>=650 and i<=666
      if i==trace_frame then
       local action=tpl.actions[comp.current_action_name]
       observed={action=comp.current_action_name,before=comp.action_context_id,pre_started=comp.start_t,
        active_window=action and action.kind=='sweep' and not damage_completed,
        end_window=action and action.damage_window_end,elapsed=e.now-comp.start_t,
        early=early_sweeps,terminal_count=block_ends,manual=is_manual,tt=is_manual and nil or tti}
      end
      if is_manual then step(nil,false,{action_two_hold=true})
      else step(tti>0 and tti or nil,schedule[i]) end
      if observed and i==trace_frame then
       observed.early_delta=early_sweeps-observed.early
       observed.new_context=comp.action_context_id
       observed.source_stamp=rec.action_start_t
       observed.start_record=started[#started]
       observed.guard_started=comp.current_action_name=='action_block' and c[l.action_two_hold][1]==true
        and not c[l.action_one_release][1] and comp.action_context_id~=observed.before
       observed.watch=e.mod._sd_block_watch
       observed.request=e.mod._sms_native_block_witness146
      elseif observed then
       local request=observed.request
       if request and request.provenance_verified146 and observed.watch and observed.watch.confirmed then
        observed.ack=request.input_pre_native_id146==observed.before and request.unit==rec.unit
         and request.input_pre_action146==observed.action and request.requested==true
         and request.request_id146==observed.watch.request_id146 and request.native_started==true
       end
       if not observed.exit and block_ends>observed.terminal_count and not e.mod._sd_block_watch
          and not e.mod._auto_block_required then
        observed.exit=true;observed.exited_at=e.now
       end
       local action=tpl.actions[comp.current_action_name]
       if observed.exit and action and action.kind=='windup' and comp.start_t>=observed.exited_at
          and e.mod._smart_melee_charge_lock then observed.resumed=true end
      end
     end
     if observed then
      local r=observed.request
      local at=observed.start_record
      return observed.active_window and observed.early_delta==1 and observed.guard_started
       and at.raw=='action_two_hold' and observed.exit==true and observed.resumed==true
       and (observed.manual and not observed.watch and not observed.ack or
        observed.ack==true and observed.source_stamp==at.t and observed.tt>0),
       'timeline_step='..trace_frame..'; prior='..observed.action..'; prior_context='..observed.before
        ..'; native_guard_context='..observed.new_context..'; native_used_input='..tostring(at.raw)
        ..'; request='..tostring(r and r.request_id146)..'; defense_ack='..tostring(observed.ack)
        ..'; tti_at_source='..tostring(observed.manual and 'NO_THREAT' or observed.tt)..'; fixed_threat_time='..tostring(not observed.manual and observed.source_stamp or 'NO_THREAT')
        ..'; prior_elapsed='..observed.elapsed..'; prior_damage_window_end='..tostring(observed.end_window)
        ..'; guard_exit='..tostring(observed.exit)..'; planner_resumed='..tostring(observed.resumed)
        ..'; threat_boundary=CONTROLLED_OBSERVATION'
     end
     return window_completions>=12 and linked_starts>=8 and native_block_verified>=2
       and owner_released>=2 and block_ends>=2 and physical_takeovers==17
       and guard_without_owner==0 and errors==0,
       detail()
    end
    if mode=='real_matrix_hold_release' or mode=='real_matrix_existing_commitment' then
     fixture.set_hp(350)
     local held=wait_for(function()local a=tpl.actions[comp.current_action_name];return a and a.kind=='windup' end,160)
     if not held then return false,detail()..'; native_windup=false' end
     local lock=e.mod._smart_melee_charge_lock;local req=lock and lock.request21
     local phases=req and req.accepted_phases21
     local admitted=phases and phases.hold==true and req.input_source23=='melee_trigger'
     local prior=comp.action_context_id;local plan=lock and lock.plan
     local id=req and req.request_id21;local requested=plan and plan.first and plan.first.action_name
     if mode=='real_matrix_existing_commitment' then fixture.set_hp(25) end
     local release=false;local retained=true;local frames=0
     local entered=wait_for(function()
      local a=tpl.actions[comp.current_action_name]
      if a and a.kind=='windup' then
       frames=frames+1;retained=retained and e.mod._smart_melee_charge_lock==lock and lock.plan==plan and lock.request21==req
      end
      release=release or phases and phases.release==true
      return a and a.kind=='sweep'
     end,240)
     local actual=comp.current_action_name
     local next_context=comp.action_context_id
     e.status_available=false;local before=completed_sweeps
     local done=wait_for(function()return completed_sweeps>before and comp.current_action_name=='none' end,240)
     return held and admitted and entered and release and retained and requested==actual and prior~=next_context and done and errors==0,
      detail()..'; hold='..tostring(admitted)..'; release='..tostring(release)..'; retained='..tostring(retained)..'; request_id='..tostring(id)..'; requested='..tostring(requested)..'; actual='..actual..'; prior_context='..tostring(prior)..'; sweep_context='..tostring(next_context)..'; owned_windup_frames='..frames..'; terminal='..tostring(done)
    end
    if mode=='real_matrix_light' or mode=='real_matrix_heavy' then
     local want=mode=='real_matrix_light' and 'light' or 'heavy'
     fixture.set_hp(want=='light' and 20 or 1500)
     if want=='heavy' then fixture.set_heavy_factor(8) end
     local entered=wait_for(function()local a=tpl.actions[comp.current_action_name];return a and a.kind=='sweep' end,240)
     if not entered then return false,detail()..'; branch=no_sweep' end
     local sweep,from
     local function observed_kind(kind)
      local a=tpl.actions[comp.current_action_name]
      if not a or a.kind~='sweep' then return false end
      sweep=comp.current_action_name;from=comp.previous_action_name
      local edge=tpl.actions[from] and tpl.actions[from].allowed_chain_actions
      local function has(wanted)
       for key,entries in pairs(edge or {}) do
        if key==wanted..'_attack' or key==wanted..'_attack_special' then
         for _,entry in ipairs(entries.action_name and {entries} or entries) do
          if entry.action_name==sweep then return true end
         end
        end
       end
       return false
      end
      return has(kind) and not has(kind=='light' and 'heavy' or 'light')
     end
     local matched=observed_kind(want)
     local initial=sweep
     local initial_matched=matched
     -- A light-first combo can legally include a later heavy. Retain the
     -- first choice and require an actual later native heavy, not a score.
     if want=='heavy' and not matched then
      matched=wait_for(function()return observed_kind(want)end,480)
     end
     e.status_available=false
     local before=completed_sweeps
     local done=wait_for(function()return completed_sweeps>before and comp.current_action_name=='none' end,240)
     return matched and done and errors==0 and early_sweeps==0,detail()..'; initial_sweep='..tostring(initial)..'; initial_branch_matched='..tostring(initial_matched)..'; branch='..want..'; actual_native_edge='..tostring(from)..'->'..sweep..'; branch_verified='..tostring(matched)..'; terminal='..tostring(done)
    end
    if mode=='real_matrix_natural_completion' then
     local entered=wait_for(function()local a=tpl.actions[comp.current_action_name];return a and a.kind=='sweep' end,180)
     if not entered then return false,detail()..'; natural_completion=no_start' end
     e.status_available=false
     local before=completed_sweeps
     local done=wait_for(function()return completed_sweeps>before and comp.current_action_name=='none' end,240)
     return done and errors==0,detail()..'; natural_completion='..tostring(done)
    end
    if mode=='real_matrix_transitions' then
     local done=wait_for(function()return window_completions>=3 end,540)
     return done and linked_starts>=1 and errors==0 and early_sweeps==0,detail()..'; matrix_level=PLANNER_AND_EXECUTOR_CONTROLLED'
    end
    if mode=='real_transitions' or mode=='real_preferred' or mode=='real_planner_executor' then
     local completed=wait_for(function() return window_completions>=6 end,620)
     return completed and linked_starts>=3 and errors==0 and early_sweeps==0
      and (mode~='real_preferred' or preference_matches>0),
      detail()
    end
    if not wait_for(function() return window_completions>=2 end,300) then return false,detail() end
    local before=window_completions
    local function legal_block_at(t)
     return h:action_input_is_currently_valid('weapon_action',tpl.actions,cond,t,'block','action_two_hold')==true
    end
    local original_action=comp.current_action_name
    local original_legal=legal_block_at(e.now+1/60)
    step(.15,true)
    for j=1,13 do step(.15-j/60>0 and .15-j/60 or nil) end
    local original_ack=native_block_verified
    local original_terminal=wait_for(function()return block_ends>0 and not e.T:busy(e.now)end,100)
    local retry_action,retry_context,retry_legal
    -- Preserve the original short-warning observation. If the running
    -- native action had no legal block at that point, exercise a separate
    -- incoming attack in an actual legal chain window, with sufficient lead.
    if mode=='real_matrix_guard' and not original_terminal and not original_legal
       and original_ack==0 and not e.mod._sd_block_watch then
     local ready=wait_for(function()
      local a=tpl.actions[comp.current_action_name]
      return a and a.kind=='sweep' and damage_completed and legal_block_at(e.now+1/60)
     end,480)
     if ready then
      retry_action=comp.current_action_name;retry_context=comp.action_context_id
      retry_legal=legal_block_at(e.now+1/60)
      before=window_completions
      step(.15,true)
      for j=1,13 do step(.15-j/60>0 and .15-j/60 or nil) end
      original_terminal=wait_for(function()return block_ends>0 and not e.T:busy(e.now)end,120)
     end
    end
    local guard_evidence='; initial_guard_action='..tostring(original_action)..'; initial_guard_legal='..tostring(original_legal)..'; initial_guard_ack='..original_ack..'; retry_guard_action='..tostring(retry_action)..'; retry_guard_context='..tostring(retry_context)..'; retry_guard_legal='..tostring(retry_legal)
    if not original_terminal then return false,detail()..guard_evidence end
    local terminal=frame
    local count=#started
    if not wait_for(function() return #started>count end,120) then return false,detail() end
    resume_frames=frame-terminal
    local resumed=wait_for(function() return window_completions>=before+4 end,420)
    return resumed and errors==0 and native_block_verified==1 and owner_released==1
      and guard_without_owner==0 and early_sweeps==0,detail()..guard_evidence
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
for _,case in ipairs({
 {'melee_auto_off_manual_passthrough','off'},
 {'melee_auto_no_legal_plan_manual_passthrough','no_plan'},
 {'melee_auto_admitted_manual_press_conflict','initial'},
 {'melee_auto_admitted_manual_hold_conflict','hold'},
 {'melee_auto_owned_heavy_manual_release','release'},
 {'melee_manual_existing_native_commitment','manual_existing'},
 {'melee_auto_commit_rejected','reject'},
 {'melee_auto_manual_rmb_preemption','rmb'},
 {'melee_auto_manual_special_preemption','special'},
 {'melee_auto_disabled_terminal_cleanup','disable'},
 {'melee_auto_input_unknown','unknown'},
 {'melee_auto_partial_input_preflight','nonplain'},
 {'melee_auto_existing_commitment_continuation','continuation'},
 {'melee_auto_weapon_switch','switch'},
 {'melee_auto_partial_input_settlement','partial_settlement'},
 {'melee_auto_rollback_unconfirmed','rollback_unconfirmed'},
 {'melee_auto_rollback_generation_changed','rollback_generation_changed'},
 {'melee_auto_equipment_slot_lost','slot_lost'},
 {'melee_auto_equipment_native_terminal','equipment'},
}) do
 run(case[1],function()return native_axe_pipeline(true,'combataxe_p1_m3','real_primary_'..case[2])end)
end
local matrix_names={}
for name,entry in pairs(native_registry) do
 if entry.classification=='PLAYER_MELEE' then matrix_names[#matrix_names+1]=name end
end
table.sort(matrix_names)
for _,generation in ipairs({'clock','simulation'}) do
 for _,kind in ipairs({'positive','negative'}) do
  local sc='real_cache_generation_'..generation..'_'..kind
  run(sc,function()return native_axe_pipeline(true,'combataxe_p1_m3',sc)end)
 end
end
for _,kind in ipairs({'target','target_death','weapon','slot','native_action','context','resource','geometry','defense','epoch','secondary_candidate','owner','defense_witness','commitment'}) do
 run('real_cache_invalidation_'..kind,function()return native_axe_pipeline(true,kind=='resource' and 'powersword_p3_m1' or 'combataxe_p1_m3','real_cache_invalidation_'..kind)end)
end
for _,name in ipairs(matrix_names) do
 run('native_matrix_melee_'..name..'_offensive_wait16',function()return native_axe_pipeline(true,name,'real_primary_no_plan')end)
 for _,entry in ipairs({{'manual_lmb_priority','real_primary_initial'},{'manual_rmb','real_primary_rmb'},{'manual_takeover','real_primary_manual_existing'},{'trigger_disable','real_primary_disable'},{'weapon_switch','real_primary_switch'}}) do
  run('native_matrix_melee_'..name..'_'..entry[1],function()return native_axe_pipeline(true,name,entry[2])end)
 end
 for _,branch in ipairs({'light','heavy','cache','budget','guard','hold_release','existing_commitment','push','push_followup','special_activation','powered_lane','equipment'}) do
  run('native_matrix_melee_'..name..'_'..branch,function()
   return native_axe_pipeline(true,name,branch=='budget' and 'real_budget' or 'real_matrix_'..branch)
  end)
 end
 run('native_matrix_melee_'..name..'_continuous',function()
  return native_axe_pipeline(true,name,'real_matrix_transitions')
 end)
 run('native_matrix_melee_'..name..'_natural_completion',function()
  return native_axe_pipeline(true,name,'real_matrix_natural_completion')
 end)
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
 assert(table.is_empty==harness.native_is_empty, "native table.is_empty changed")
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
 loadmod('SmartMelee','SmartMeleeSpecialSemantics')(e.s)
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
 {'real_update_preparation_budget','real_update_preparation_budget'},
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

for _,case in ipairs({'low_value','high_value','normal_sufficient','resource_missing',
 'unknown_value','activation','powered_windup','powered_followup','resource_transition',
 'existing_commitment','rejection','return_normal'}) do
 run('special_native_'..case,function()
  local mk=case=='resource_missing' or case=='resource_transition' or case=='rejection'
  return native_axe_pipeline(true,mk and 'powersword_p3_m1' or 'powersword_p1_m1','real_special_native_'..case)
 end)
end

run('guard_native_owner_terminal',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_named_guard_owner_terminal')end)
run('guard_native_exit_resume',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_named_guard_exit_resume')end)
run('guard_stale_owner_settlement',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_named_guard_stale_owner_settlement')end)
run('guard_new_independent_threat',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_named_guard_new_independent_threat')end)
run('real_defense_preemption_witness_310',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_terminal_preemption_310')end)
run('real_defense_preemption_witness_520',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_terminal_preemption_520')end)
run('real_terminal_manual_interruption',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_terminal_preemption_650')end)
run('real_terminal_native_rejection',function()return native_axe_pipeline(true,'combataxe_p1_m3','real_terminal_native_rejection')end)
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

-- New harness contract cases; no production decision is replaced.
run('harness_native_table_helper_present',function()
 local same=table.is_empty==harness.native_is_empty
 return same and table.is_empty({}) and not table.is_empty({a=false}),
  'native source helper installed before test execution; identity_preserved='..tostring(same)
end)
run('native_damage_helper_pcall_failure',function()
 local e=env()
 local _,_,_,nreq,registry=native_handler_fixture(e)
 local function symbols() return setmetatable({},{__index=function(_,k)return k end}) end
 registry['scripts/utilities/attack/hit_zone']={hit_zone_names=symbols()}
 registry['scripts/settings/damage/armor_settings']={types=symbols()}
 local A=nreq('scripts/utilities/action/action')
 local power=nreq('scripts/settings/damage/power_level_settings').default_power_level
 local original=table.is_empty
 local good,value=pcall(A.power_level,{},1)
 table.is_empty=nil
 local bad,reason=pcall(A.power_level,{},1)
 table.is_empty=original
 local recovered,result=pcall(A.power_level,{},1)
 return good and value==power and not bad and tostring(reason):find('is_empty',1,true)~=nil
  and recovered and result==power and original==harness.native_is_empty,
  'native_power='..tostring(value)..'; missing_helper_pcall_ok='..tostring(bad)..'; missing_helper_error='..tostring(reason)..'; recovered='..tostring(result)
end)

run('harness_native_multi_sweep_enum_present',function()
 local e=env()
 local _,_,_,nreq,registry=native_handler_fixture(e)
 local function symbols() return setmetatable({},{__index=function(_,k)return k end}) end
 registry['scripts/utilities/attack/hit_zone']={hit_zone_names=symbols()}
 registry['scripts/settings/damage/armor_settings']={types=symbols()}
 local A=nreq('scripts/utilities/action/action')
 local settings=nreq('scripts/settings/equipment/action_sweep_settings')
 local action={sweeps={{},{}},sweep_process_mode='separate'}
 local good,count=pcall(A.num_damage_templates,action)
 local enum=settings.multi_sweep_process_mode
 settings.multi_sweep_process_mode=nil
 local bad,reason=pcall(A.num_damage_templates,action)
 settings.multi_sweep_process_mode=enum
 local recovered,result=pcall(A.num_damage_templates,action)
 return good and count==2 and not bad and tostring(reason):find('multi_sweep_process_mode',1,true)~=nil
  and recovered and result==2,
  'native_count='..tostring(count)..'; missing_enum_pcall_ok='..tostring(bad)..'; missing_enum_error='..tostring(reason)..'; recovered='..tostring(result)
end)

if library then return {fixture=function(name,mode)
 return native_axe_pipeline(true,name or 'combataxe_p1_m3',mode or 'real_camera_adapter')
end} end
if arg[4]=='__order__' then
 for i=5,#arg do
  local name=arg[i]
  execute(name,assert(registered[name],'unknown test: '..name))
 end
elseif arg[4] and arg[4]~='__list__' and not registered[arg[4]] then
 error('unknown test: '..arg[4])
end
