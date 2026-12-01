"""Derive scoped evidence and a failing-closed release gate from pinned paired runs."""
import argparse,collections,csv,hashlib,json,math,re,statistics,shutil,zipfile,difflib
from pathlib import Path
from release_gate143 import matrix_scope
H=Path(__file__).resolve().parent
P=argparse.ArgumentParser();P.add_argument('--results',type=Path,default=H);P.add_argument('--release-gate',action='store_true');P.add_argument('--native',type=Path);P.add_argument('--installer',type=Path);P.add_argument('--current',type=Path);P.add_argument('--candidate-only',action='store_true',help='Validate a fresh candidate without claiming identical-harness historical runs or benchmark comparability');A=P.parse_args();H=A.results.resolve()
def read(p):
 with p.open(encoding='utf-8',newline='') as f:return list(csv.DictReader(f))
def write(name,rows,fields=None):
 rows=list(rows)
 if not rows:raise ValueError('Refusing empty report: '+name)
 if fields is None:fields=list(dict.fromkeys(k for row in rows for k in row))
 with (H/name).open('w',encoding='utf-8',newline='') as f:
  w=csv.DictWriter(f,fieldnames=fields,extrasaction='ignore');w.writeheader();w.writerows(rows)
 return rows
def metrics(s):return dict(re.findall(r'(\w+)=(-?\d+(?:\.\d+)?)',s))
def build_native_matrices(roles,meta,tests,controllers,C,M):
 # Inventory and per-template rows linked to actual executed test names/details.
 for name in ['NATIVE_WEAPON_INVENTORY_143.csv','NATIVE_ITEM_MAPPING_GAPS_143.csv','NATIVE_INVENTORY_SUMMARY_143.json']:shutil.copyfile(H/'candidate'/name,H/name)
 inv=read(H/'NATIVE_WEAPON_INVENTORY_143.csv');req_m=['neutral_root','native_light','native_heavy','hold_release','damage_window','chain','natural_completion','guard','guard_terminal','guard_exit','existing_commitment','special_activation','powered_lane','push','push_followup','target_change','side_target','rear_target','reach_rejection','manual_lmb_priority','manual_rmb','manual_takeover','weapon_switch','trigger_disable','cache','budget_stop'];req_r=['idle','ready','native_primary_start','native_auto','native_single','native_burst','charge_release','ads','mode_transition','special','resource_depletion','reload','vent','routing','existing_owner','manual_lmb_priority','hard_override','target_switch','side_rear','native_ray_lost','empty_ammo','native_generation','terminal','trigger_disable']
 melee=[];ranged=[];modes=[];mrtested=set();rrtested=set();continuous=set();natural=set()
 projection_meta={r:{**{k:meta[r][k] for k in ('role','build','source_sha256','harness_sha256','archive_sha256','native_sha256','run_id')},'validation_level':'SOURCE_ACTION_PREFIX_PROJECTION'} for r in roles}
 (H/'native_projection').mkdir(exist_ok=True)
 for r in roles:
  for ext in ('stdout','stderr'):shutil.copyfile(H/r/f'native_projection.{ext}.txt',H/'native_projection'/f'{r}.{ext}.txt')
 (H/'native_projection/RUN_METADATA.json').write_text(json.dumps(projection_meta,indent=2)+'\n')
 projection={};projection_modes=[]
 mode_fields=['template','native_action','configuration_index','configuration_identity','action_kind','start_input','raw_input_sequence','stop_input','handling_template','rate_source','family','cadence','max_shots','shot_interval','first_shot_delay','router','projection_status']
 for role in roles:
  pm=projection_meta[role];out=(H/'native_projection'/f'{role}.stdout.txt').read_text().splitlines();tt={}
  for line in out:
   if line.startswith('TEMPLATE|'):
    _,t,status,detail=line.split('|',3);tt[t]={'status':status,'detail':detail}
   elif line.startswith('MODE|'):
    values=line.split('|')[1:];assert len(values)==len(mode_fields)
    projection_modes.append({**pm,**dict(zip(mode_fields,values)),'status':'NOT_VERIFIED','source_graph_validated':'NOT_VERIFIED','controller':'NOT_VERIFIED','native_start':'NOT_VERIFIED','native_terminal':'NOT_VERIFIED','live_verified':'NOT RUN','reason':'Native Lua action-prefix projection; source rate endpoint only, native conditions/engine/C++ boundaries not executed.'})
  projection[role]=tt
 for row in inv:
  t=row['template'];k=row['classification'];base={**M,'template':t,'source':row['source'],'classification':k,'item_mapping':'UI_PATH_MATCH_ONLY' if k.startswith('PLAYER_') else 'SOURCE_ABILITY_SLOT' if row.get('expected_slot')=='slot_grenade_ability' else 'UNKNOWN','expected_slot':row.get('expected_slot',''),'slot_evidence':row.get('slot_evidence',''),'source_graph_validated':'NOT_VERIFIED','controller_validated':'NOT_VERIFIED','full_core_integration':'NOT_VERIFIED','live_verified':'NOT RUN','status':'NOT_VERIFIED'}
  if k=='PLAYER_MELEE' or k=='UNKNOWN' and 'melee' in row['keywords'].split(';'):
   x={**base,'validation_level':'PLANNER_AND_EXECUTOR_CONTROLLED_PARTIAL','actual_scenario_ids':'',**{q:'NOT_VERIFIED' for q in req_m}}
   hits=[]
   for kind in ('continuous','natural_completion'):
    sc=f'native_matrix_melee_{t}_{kind}';hit=tests['candidate'].get(('test143.lua',sc))
    if not hit:continue
    hits.append(sc);mrtested.add(t);d=metrics(hit['detail']);x[kind+'_test_status']=hit['status'];x[kind+'_test_log']='candidate/'+hit['stdout'];x[kind+'_detail']=hit['detail']
    for key in ('starts','completed_windows','linked_starts','full_native_completions','early_sweeps','stale_guard_frames'):
     x[kind+'_'+key]=d.get(key,'')
    if kind=='continuous':
     if hit['status']=='PASS':
      continuous.add(t)
      for q,field in [('neutral_root','starts'),('damage_window','completed_windows'),('chain','linked_starts'),('guard','guard_ack'),('guard_terminal','guard_terminal'),('guard_exit','native_guard_exits')]:
       if int(d.get(field,0))>0:
        x[q]='PASS_CONTROLLED_FIXTURE';x[q+'_evidence']=sc+'; '+hit['run_id']+'; '+hit['harness_sha256']+'; candidate/'+hit['stdout']
     else:x['chain']='FAIL_CONTROLLED_FIXTURE'
    elif hit['status']=='PASS' and int(d.get('full_native_completions',0))>0:
     natural.add(t);x['natural_completion']='PASS_CONTROLLED_FIXTURE';x['natural_completion_evidence']=sc+'; '+hit['run_id']+'; '+hit['harness_sha256']+'; candidate/'+hit['stdout']
    elif hit['status']!='PASS':x['natural_completion']='FAIL_CONTROLLED_FIXTURE'
   # Exact new branch cases use real per-Mk planner/executor or Core input.
   # Equipment boundary tests deliberately do NOT certify equip terminal.
   branches={'light':['native_light'],'heavy':['native_heavy'],'cache':['cache'],'budget':['budget_stop'],
       'guard':['guard','guard_terminal','guard_exit'],'manual_lmb_priority':['manual_lmb_priority'],
       'manual_rmb':['manual_rmb'],'manual_takeover':['manual_takeover'],'trigger_disable':['trigger_disable'],
       'equipment':['weapon_switch'],'special_activation':['special_activation'],
       'powered_lane':['powered_lane'],'push':['push'],'push_followup':['push_followup'], 'hold_release':['hold_release'], 'existing_commitment':['existing_commitment'], 'target_change':['target_change'], 'side_target':['side_target'], 'rear_target':['rear_target'], 'reach_rejection':['reach_rejection']}
   for branch,fields in branches.items():
    sc=f'native_matrix_melee_{t}_{branch}';hit=tests['candidate'].get(('test_production143.lua' if branch in ('target_change','side_target','rear_target','reach_rejection') else 'test143.lua',sc))
    if not hit:continue
    hits.append(sc);x[branch+'_case_status']=hit['status'];x[branch+'_case_log']='candidate/'+hit['stdout'];x[branch+'_case_detail']=hit['detail']
    for field in fields:
     x[field]='PASS_CONTROLLED_FIXTURE' if hit['status']=='PASS' else 'FAIL_CONTROLLED_FIXTURE' if hit['status'] in ('FAIL','ERROR') else 'NOT_VERIFIED'
     x[field+'_evidence']=sc+'; '+hit['run_id']+'; '+hit['harness_sha256']+'; candidate/'+hit['stdout']
   if t=='combataxe_p1_m3':
    for sc,q in [('melee_auto_admitted_manual_press_conflict','manual_lmb_priority'),('melee_auto_manual_rmb_preemption','manual_rmb'),('melee_manual_existing_native_commitment','manual_takeover'),('melee_auto_disabled_terminal_cleanup','trigger_disable'),('melee_auto_owned_heavy_manual_release','hold_release')]:
     hit=tests['candidate']['test143.lua',sc];hits.append(sc)
     if not x[q].startswith('FAIL') and x[q]=='NOT_VERIFIED':
      x[q]='PASS_CONTROLLED_FIXTURE' if hit['status']=='PASS' else 'FAIL_CONTROLLED_FIXTURE'
      x[q+'_evidence']=sc+'; '+hit['run_id']+'; '+hit['harness_sha256']+'; candidate/'+hit['stdout']
   x['actual_scenario_ids']=';'.join(hits);melee.append(x)
  elif k=='PLAYER_RANGED' or k=='UNKNOWN' and 'ranged' in row['keywords'].split(';'):
   pr=projection['candidate'].get(t,{'status':'NOT RUN','detail':'not projected'});x={**base,'validation_level':'SOURCE_ACTION_PROJECTION_ONLY','actual_scenario_ids':'','projection_status':pr['status'],'projection_detail':pr['detail'],'projection_run_id':projection_meta['candidate']['run_id'],**{q:'NOT_VERIFIED' for q in req_r}}
   if t=='shotgun_p1_m2' and tests['candidate']['test143.lua','ranged_special_runtime_value']['status']=='PASS':x.update(validation_level='SOURCE_PROJECTION_AND_PARTIAL_SPECIAL_VALUE',actual_scenario_ids='ranged_special_runtime_value',special='PASS_CONTROLLED_VALUE_ONLY');rrtested.add(t)
   hits=[y for y in controllers['candidate'] if y['template']==t];good=[y for y in hits if y['status']=='PASS'];x['actual_scenario_ids']=';'.join(filter(None,[x['actual_scenario_ids']]+[y['scenario_id'] for y in hits]));x['controller_case_statuses']=';'.join(y['native_scenario']+':'+y['status'] for y in hits);x['controller_case_evidence']=';'.join(y['native_scenario']+'='+y['run_id']+':'+y['harness_sha256']+':'+('candidate/'+y['stdout']) for y in hits)
   for y in good:
    sc=y['native_scenario'];d=y['detail'];q=[]
    if sc in ('responsive_root','responsive_initial_conflict','responsive_ads_root','responsive_ads_initial_conflict') or sc in ('charge_root','charge_ads_root','charge_initial_conflict','charge_release_conflict','specialized_root','specialized_initial_conflict','specialized_primary_hold_conflict','specialized_primary_release_conflict'):
     x['validation_level']='CONTROLLED_NATIVE_LUA_PARTIAL';x['controller_validated']='PASS_CONTROLLED_ROOT_ONLY';x['source_graph_validated']='PASS_CONTROLLED_ACTION_SUBGRAPH';rrtested.add(t);q=['idle','ready','native_primary_start','routing','terminal']
     mode=re.search(r'mode=(auto|single|burst);',d)
     if mode:q.append('native_'+mode.group(1))
     if sc.startswith('charge_'):q.append('charge_release')
     if 'ads_observed=true' in d or sc=='charge_ads_root':q.append('ads')
     if 'special_activations=1; special_deactivations=1;' in d and 'terminal=true' in d:q.append('special')
     if sc in ('responsive_initial_conflict','responsive_ads_initial_conflict') or sc in ('charge_initial_conflict','charge_release_conflict','specialized_initial_conflict'):q.append('manual_lmb_priority')
    elif sc in ('responsive_ray_lost','responsive_trigger_disable'):
     # These cases deny an idle root, not a running native transaction.
     field='native_ray_lost' if sc=='responsive_ray_lost' else 'trigger_disable'
     x[field]='PARTIAL_CONTROLLED_ROOT_DENIAL';x[field+'_evidence']=y['scenario_id']+'; '+y['run_id']+'; '+y['harness_sha256']+'; candidate/'+y['stdout']
    elif sc in ('responsive_active_ray_lost','responsive_active_trigger_disable'):
     if all(k in d for k in ('active_ack=true','terminal=true','no_new_primary=true')):
      field='native_ray_lost' if sc=='responsive_active_ray_lost' else 'trigger_disable'
      x[field+'_settlement_scope']='CONFIRMED_PENDING_OWNER' if 'pending_at_event=true' in d else 'NATIVE_ACTION_ACTIVE_CONTROLLER_ALREADY_SETTLED'
      if 'pending_at_event=true' in d:
       q=[field]
      elif not x[field].startswith('PASS_CONTROLLED_NATIVE_LUA'):
       x[field]='PARTIAL_CONTROLLED_NATIVE_ACTION_ALREADY_SETTLED'
       x[field+'_evidence']=y['scenario_id']+'; '+y['run_id']+'; '+y['harness_sha256']+'; candidate/'+y['stdout']
    elif sc in ('responsive_active_pending_ray_lost','responsive_active_pending_trigger_disable'):
     if all(marker in d for marker in ('pending_at_event=true','actual_native_start=true','terminal=true','no_new_primary=true')):
      field='native_ray_lost' if sc.endswith('ray_lost') else 'trigger_disable'
      q=[field];x[field+'_settlement_scope']='NATIVE_ACTION_OBSERVED_WHILE_CONTROLLER_PENDING'
    elif sc=='responsive_hard_override':q=['hard_override']
    elif sc=='responsive_existing_owner':q=['existing_owner']
    elif sc=='responsive_empty_ammo':q=['empty_ammo']
    elif sc=='responsive_resource_depletion':q=['resource_depletion']
    elif sc in ('responsive_reload_lifecycle','responsive_reload_fire'):q=['reload']
    elif sc=='responsive_mode_transition':q=['mode_transition']
    elif sc=='responsive_native_generation':q=['native_generation']
    elif sc in ('responsive_dual_special','responsive_special_lifecycle','responsive_special_sweep'):q=['special']
    elif sc=='specialized_charged_lifecycle':q=['charge_release']
    elif sc=='specialized_vent_lifecycle':q=['vent']
    elif sc=='charge_existing_generation' or sc=='specialized_primary_generation_changed':q=['native_generation']
    elif sc in ('charge_manual_existing','specialized_manual_existing'):q=['existing_owner']
    for field in q:
     x[field]='PASS_CONTROLLED_NATIVE_LUA';x[field+'_evidence']=y['scenario_id']+'; '+y['run_id']+'; '+y['harness_sha256']+'; candidate/'+y['stdout']
   for field in ('target_switch','side_rear'):
    sc=f'native_matrix_ranged_{t}_{field}';hit=tests['candidate'].get(('test_production143.lua',sc))
    if hit:
     x[field+'_case_status']=hit['status'];x[field+'_case_detail']=hit['detail'];x[field+'_case_log']='candidate/'+hit['stdout']
     x[field]='PASS_FULL_CORE_INTEGRATION' if hit['status']=='PASS' else 'FAIL_CONTROLLED_FIXTURE' if hit['status'] in ('FAIL','ERROR') else 'NOT_VERIFIED'
     x[field+'_evidence']=sc+'; '+hit['run_id']+'; '+hit['harness_sha256']+'; candidate/'+hit['stdout']
   ranged.append(x)
 # A native mode projection cannot be promoted to controller/native lifecycle PASS.
 modes=list(projection_modes)
 modes.append({**M,'template':'FIXTURE_AUTO_NOT_NATIVE_MK','native_action':'action_shoot','configuration_identity':'hip_auto (fixture)','cadence':'auto (controlled)','router':'PASS_CONTROLLED','controller':'PASS_CONTROLLED','native_start':'OBSERVED_FIXTURE','native_terminal':'PARTIAL','status':'PASS_CONTROLLED_ONLY','reason':'actual Ledger/FireGate/NativeInput/Router/ResponsiveTrigger; controlled action graph and C++ boundary; not a native Mk'})
 for cadence,scenario in [('single','ranged_single_manual_conflict'),('burst','ranged_burst_manual_conflict')]:
  hit=tests['candidate']['test_production143.lua',scenario]
  modes.append({**M,'template':'FIXTURE_'+cadence.upper()+'_NOT_NATIVE_MK','native_action':'action_shoot','cadence':cadence+' (controlled)','controller':hit['status']+'_CONTROLLED','native_start':'OBSERVED_FIXTURE','native_terminal':'OBSERVED_FIXTURE','status':hit['status']+'_CONTROLLED_ONLY','scenario_id':scenario,'reason':hit['detail'],'evidence':'candidate/'+hit['stdout']})
 # Keep actual executions separate from source projections; no inferred full-mode PASS.
 for r in roles:
  for y in controllers[r]:
   d=y['detail'];sc=y['native_scenario'];fields=dict(re.findall(r'(?:^|; )(mode|action|config|native_start|charge_start|terminal|trace|shots|ammo|heat|peril|inputs|ack)=([^;]+)',d));start=fields.get('native_start',fields.get('charge_start',''));action=fields.get('action','');config=fields.get('config','');is_life=sc in ('responsive_root','responsive_initial_conflict','responsive_ads_root','responsive_ads_initial_conflict') or sc in ('charge_root','charge_ads_root','charge_initial_conflict','charge_release_conflict','specialized_root','specialized_initial_conflict','specialized_primary_hold_conflict','specialized_primary_release_conflict');ok=y['status']=='PASS' and is_life
   modes.append({**{k:y[k] for k in ('role','build','archive_sha256','source_sha256','harness_sha256','native_sha256','run_id')},'template':y['template'],'scenario_id':y['scenario_id'],'native_action':action,'configuration_identity':config,'cadence':fields.get('mode','charge-ammo' if sc.startswith('charge_') else ''),'controller':y['status'],'source_graph_validated':'PASS_CONTROLLED_ACTION_SUBGRAPH' if ok else 'NOT_VERIFIED','native_start':'OBSERVED_CONTROLLED' if ok else 'NOT_VERIFIED','native_terminal':'OBSERVED_CONTROLLED' if ok else 'NOT_VERIFIED','observed_start_t':start,'full_core_integration':'NOT_VERIFIED','live_verified':'NOT RUN','status':y['status'],'validation_level':'CONTROLLED_NATIVE_LUA_SCHEDULING','reason':d,'evidence':r+'/'+y['stdout']})
 # Actual scheduler emission is separate from route proposal and root identity.
 for r in roles:
  for y in controllers[r]:
   if y['status']!='PASS':continue
   d=y['detail'];match=re.search(r'(?:^|; )native_shot_identities=([^;]+)',d)
   if not match or not ('terminal=true' in d or 'terminal=none' in d):continue
   for event in match.group(1).split('~'):
    v=event.split(',')
    if len(v)!=9:continue
    action,index,identity,family,cadence,special,start,context,base=v
    flat_chain=index=='UNKNOWN' and family=='chain-lightning' and all(re.search(r'(?:^|; )'+key+r'=[1-9][0-9]*(?:;|$)',d) for key in ('chain_root_observations','chain_jump_steps','chain_attack_dispatches','ack'))
    try:valid=(flat_chain or index.isdigit() and int(index)>0) and math.isfinite(float(start)) and int(context)>0
    except ValueError:valid=False
    if not valid or base!='true' or identity in ('nil','') or family in ('nil','') or cadence in ('nil',''):continue
    modes.append({**{k:y[k] for k in ('role','build','archive_sha256','source_sha256','harness_sha256','native_sha256','run_id')},'template':y['template'],'scenario_id':y['scenario_id'],'native_action':action,'configuration_identity':identity,'configuration_index':index,'family':family,'cadence':cadence,'observed_special_state':special,'observed_start_t':start,'observed_context':context,'actual_scheduler_index':not flat_chain,'actual_flat_scheduler':flat_chain,'actual_base_configuration':True,'native_start':'OBSERVED_CONTROLLED','native_terminal':'OBSERVED_CONTROLLED','controller':'PASS_CONTROLLED_SCENARIO','status':'PASS','input_provenance':'MANUAL_PRESERVATION_CASE' if 'manual_existing' in y['native_scenario'] or 'input=PHYSICAL_' in d else 'CONTROLLED_SCENARIO_NOT_HIT_OR_DAMAGE_PROOF','validation_level':'CONTROLLED_NATIVE_LUA_SCHEDULER_EMISSION','full_core_integration':'NOT_VERIFIED','live_verified':'NOT RUN','reason':'Observed actual emission and native terminal; not C++ hit/damage or all lifecycle branches. '+d,'evidence':r+'/'+y['stdout']})
 return inv,req_m,req_r,melee,ranged,modes,mrtested,rrtested,continuous,natural,projection_meta,projection,projection_modes

def resolve_native_matrices(valid_rows,proven_na,inv,req_m,req_r,melee,ranged,modes,projection_modes,C):
 case_evidence={x['scenario_id']+'; '+x['run_id']+'; '+x['harness_sha256']+'; candidate/'+x['stdout'] for x in valid_rows if x['status']=='PASS'}
 verified_scope=set()
 # Explicit wrong-slot classification only for the already proven missile scope.
 for row in ranged:
  if row.get('expected_slot')=='slot_grenade_ability':
   matched=[x for x in valid_rows if x.get('template')==row['template'] and (x['suite'],x['scenario_id']) in proven_na]
   if {x['native_scenario'] for x in matched}>={'responsive_root','responsive_initial_conflict','charge_initial_conflict','charge_release_conflict','charge_manual_existing','charge_existing_generation'}:
    row['status']='NOT_APPLICABLE';row['validation_level']='PROVEN_NON_SECONDARY_SLOT';row['ability_lifecycle']='OUTSIDE_ORDINARY_SECONDARY_SCOPE_NOT_VERIFIED'
    for field in req_r:
     row[field]='NOT_APPLICABLE';row[field+'_scope_verified']=True;row[field+'_native_scope_evidence']=row['source']+'; slot_grenade_ability; '+row['slot_evidence']+'; '+matched[0]['stdout']
 for row in ranged:
  for field in req_r:
   if row.get(field)=='NOT_APPLICABLE' and row.get(field+'_scope_verified') is True:verified_scope.add((row['template'],field,row[field+'_native_scope_evidence']))
 bytemplate={x['template']:x for x in melee+ranged}
 for hit in valid_rows:
  if (hit['suite'],hit['scenario_id']) not in proven_na:continue
  e=json.loads(hit.get('scope_evidence') or '{}')
  if e.get('type')!='native_branch_absence_v1':continue
  t,field=e['template'],e['matrix_field'];row=bytemplate[t]
  if field not in (req_m if row in melee else req_r):raise ValueError('Wrong matrix field')
  if row[field]!='NOT_VERIFIED':raise ValueError('Native absence conflicts with existing execution: '+t+' '+field+' '+row[field])
  evidence=e['evidence_id']+'; candidate/NATIVE_BRANCH_ABSENCE_143.json; candidate/'+hit['stdout']
  row[field]='NOT_APPLICABLE';row[field+'_native_scope_evidence']=evidence;row[field+'_scope_verified']=True;verified_scope.add((t,field,evidence))
 write('RANGED_ALL_WEAPON_MATRIX_143.csv',ranged)
 expected_melee={r['template'] for r in inv if r['classification']=='PLAYER_MELEE' or r['classification']=='UNKNOWN' and 'melee' in r['keywords'].split(';')}
 expected_ranged={r['template'] for r in inv if r['classification']=='PLAYER_RANGED' or r['classification']=='UNKNOWN' and 'ranged' in r['keywords'].split(';')}
 mm=matrix_scope(melee,req_m,expected_melee,case_evidence,verified_scope);rm=matrix_scope(ranged,req_r,expected_ranged,case_evidence,verified_scope)
 # Existing source projections are not mode execution. Require each applicable
 # source identity to have corresponding observed native scheduler/terminal.
 def execution_key(x):
  if (x.get('actual_scheduler_index') is True or x.get('actual_flat_scheduler') is True) and x.get('actual_base_configuration') is True:
   return x['template'],x['native_action'],x['configuration_identity'],x['family'],x['cadence']
  parts=x.get('configuration_identity','').split(':')
  if len(parts)!=6 or parts[0]!=x.get('native_action') or parts[1]!='false' or parts[3]!=x.get('cadence'):return None
  return x['template'],parts[0],parts[5],parts[2],parts[3]
 actual_mode_ids={};actual_index_ids=set();actual_flat_ids=set()
 for x in modes:
  if x.get('role')==C['role'] and x.get('status')=='PASS' and x.get('native_start')=='OBSERVED_CONTROLLED' and x.get('native_terminal')=='OBSERVED_CONTROLLED':
   k=execution_key(x)
   if k:
    actual_mode_ids.setdefault(k,[]).append(x['scenario_id'])
    if x.get('actual_scheduler_index') is True:actual_index_ids.add((k,x['configuration_index']))
    if x.get('actual_flat_scheduler') is True:actual_flat_ids.add(k)
 non_secondary={r['template'] for r in ranged if r.get('validation_level')=='PROVEN_NON_SECONDARY_SLOT'}
 source_mode_ids=set();source_rows_matched=0;indexed_source_missing=[];indexed_source_matched=0;flat_source_observed=[]
 # A native ActionSpawnProjectile with no fire-configuration array does not
 # have an alternating index sequence. Keep flat source actions separate from
 # numeric index observations, and require both pinned source and actual emission.
 with zipfile.ZipFile(A.native) as native_z:
  native_names=native_z.namelist()
  def native_source_exact(path):
   names=[n for n in native_names if n==path or n.endswith('/'+path)]
   if len(names)!=1:return None
   return native_z.read(names[0]).decode('utf-8-sig')
  flat_class_path='scripts/extension_systems/weapon/actions/action_spawn_projectile.lua'
  flat_class_source=native_source_exact(flat_class_path)
  flat_sources={}
  chain_class_path='scripts/extension_systems/weapon/actions/action_chain_lightning.lua'
  chain_class_source=native_source_exact(chain_class_path)
  chain_sources={}
  for entry in inv:
   if entry['template']=='forcestaff_p3_m1':
    data=native_source_exact(entry['source'])
    if data and not re.search(r'\bfire_configurations?\b',data) and chain_class_source and not re.search(r'\bfire_configurations?\b',chain_class_source) and 'ActionChainLightning.fixed_update' in chain_class_source and 'ActionChainLightning._deal_damage' in chain_class_source:
     chain_sources[entry['template']]=entry['source']
  for entry in inv:
   if entry['template'] in {x['template'] for x in projection_modes if x.get('role')==C['role'] and x.get('configuration_index')=='UNKNOWN' and x.get('action_kind')=='spawn_projectile'}:
    data=native_source_exact(entry['source'])
    if data and not re.search(r'\bfire_configurations?\b',data) and flat_class_source and not re.search(r'\bfire_configurations?\b',flat_class_source) and 'ActionSpawnProjectile.fixed_update' in flat_class_source:
     flat_sources[entry['template']]=entry['source']
 for x in projection_modes:
  if x.get('role')!=C['role']:continue
  if x['template'] in non_secondary:
   x['scope_status']='NOT_APPLICABLE_PROVEN_SLOT';continue
  k=(x['template'],x.get('native_action'),x.get('configuration_identity'),x.get('family'),x.get('cadence'));source_mode_ids.add(k)
  if k in actual_mode_ids:
   x['matched_execution_scenarios']=';'.join(sorted(set(actual_mode_ids[k])));x['scope_status']='OBSERVED_RUNTIME_IDENTITY_EQUIVALENCE';source_rows_matched+=1
   if (k,x['configuration_index']) in actual_index_ids or (x['configuration_identity']==x['configuration_index'] and x['configuration_index'].isdigit()):
    x['indexed_branch_status']='OBSERVED_SCHEDULER_INDEX' if (k,x['configuration_index']) in actual_index_ids else 'OBSERVED_ROOT_INDEX_IDENTITY';indexed_source_matched+=1
   elif x['configuration_index']=='UNKNOWN' and x['action_kind']=='spawn_projectile' and x['configuration_identity']=='1' and (k,'1') in actual_index_ids and x['template'] in flat_sources:
    x['indexed_branch_status']='FLAT_ACTION_NO_INDEX_ARRAY_OBSERVED';x['indexed_scope_evidence']=flat_sources[x['template']]+'; '+flat_class_path+'; pinned source contains no fire_configuration(s); exact scheduler emission '+x['matched_execution_scenarios'];flat_source_observed.append([x['template'],x['native_action'],x['indexed_scope_evidence']])
   elif x['configuration_index']=='UNKNOWN' and x['action_kind']=='chain_lightning' and k in actual_flat_ids and x['template'] in chain_sources:
    x['indexed_branch_status']='FLAT_ACTION_NO_INDEX_ARRAY_OBSERVED';x['indexed_scope_evidence']=chain_sources[x['template']]+'; '+chain_class_path+'; pinned source contains no fire_configuration(s); exact native chain scheduler dispatch '+x['matched_execution_scenarios'];flat_source_observed.append([x['template'],x['native_action'],x['indexed_scope_evidence']])
   else:
    x['indexed_branch_status']='NOT_VERIFIED_EXACT_INDEX_SEQUENCE';indexed_source_missing.append([x['template'],x['native_action'],x['configuration_index'],x['configuration_identity']])
  else:
   x['scope_status']='NOT_VERIFIED_RUNTIME_IDENTITY';indexed_source_missing.append([x['template'],x['native_action'],x['configuration_index'],x['configuration_identity']])
 rm['flat_source_actions_observed_without_index_array']=flat_source_observed
 rm['proven_non_secondary_templates']=sorted(non_secondary);rm['source_modes_required']=len(source_mode_ids);rm['source_mode_identity_matched']=len(set(actual_mode_ids)&source_mode_ids);rm['source_projection_rows_matched']=source_rows_matched;rm['indexed_source_matched']=indexed_source_matched;rm['indexed_source_missing']=indexed_source_missing
 # A matching equivalence group is necessary, not proof of each indexed branch.
 rm['complete']=rm['complete'] and bool(source_mode_ids) and source_mode_ids<=set(actual_mode_ids) and not indexed_source_missing
 rm['missing_mode_identities']=[list(x) for x in sorted(source_mode_ids-set(actual_mode_ids),key=str)]
 write('NATIVE_FIRE_MODE_MATRIX_143.csv',modes);write('ROUTER_COVERAGE_143.csv',modes)
 return mm,rm,non_secondary

def generate_current():
 from release_gate143 import required_scope_complete, matrix_scope, scope_status, verify_case_rows, selftest
 import run_offline as runner
 selftest()
 role_paths={'candidate':('CANDIDATE_143_B14',A.installer)}
 if not A.candidate_only:
  if not A.current:raise ValueError('Supply --current exact B13 archive, or explicitly --candidate-only')
  role_paths['current_b13']=('CURRENT_143_B13',A.current)
 roles=tuple(role_paths);meta={r:json.loads((H/r/'RUN_METADATA_143.json').read_text()) for r in roles};C=meta['candidate'];M={k:C[k] for k in ('build','source_sha256','harness_sha256','native_sha256','run_id')}
 canonical=runner.manifest(H,runner.HARNESS_FILES).encode();fp=runner.sha(canonical);supp=runner.sha(canonical+b'\nspecialized_scope');pins=json.loads((H/'roles.json').read_text())
 if not A.native or not A.installer:raise ValueError('Pinned installer and native archive required')
 assert runner.sha(A.native.read_bytes())==C['native_sha256']==runner.NATIVE_HASH
 validated={};proofs={};errs={};inventories={};expecteds={}
 for role,(identity,archive) in role_paths.items():
  m=meta[role];assert m['role']==identity and m['harness_sha256']==fp and m['native_sha256']==C['native_sha256'];assert all(m[k]==v for k,v in pins[identity].items());assert runner.sha(archive.read_bytes())==m['archive_sha256']
  rows=read(H/role/'TEST_SUMMARY_143.csv');inv=read(H/role/'NATIVE_WEAPON_INVENTORY_143.csv');inventories[role]=inv
  validated[role],proofs[role],errs[role]=verify_case_rows(H/role,rows,m,inv,A.native,supp)
  expected=json.loads((H/role/'EXPECTED_CASES_143.json').read_text());expecteds[role]=[(x['suite'],x['scenario_id']) for section in ('core','controllers','branch_scope') for x in expected[section]]
  # Verify unresolved/failed statuses against actual result lines as well.
  for x in validated[role]:
   if x['status'] in ('FAIL','NOT_VERIFIED'):
    marker=x['scenario_id']+'|' if x['kind']=='TEST' else 'CONTROLLER|'+x['template']+'|'+x['native_scenario']+'|'
    log=(H/role/x['stdout']).read_text();lines=[line for line in log.splitlines() if line.startswith(marker)]
    if len(lines)!=1 or not lines[0].startswith(marker+(x.get('raw_status') or x['status'])+'|'):errs[role].append({'case':(x['suite'],x['scenario_id']),'reason':'nonpass stdout mismatch'});x['status']='ERROR'
 valid_rows=validated['candidate'];proven_na=proofs['candidate'];problems=errs['candidate'];expected_ids=expecteds['candidate'];inv=inventories['candidate']
 case_scope=required_scope_complete(expected_ids,valid_rows,proven_na);case_scope['evidence_errors']=problems
 for role in roles:
  assert set(expecteds[role])==set(expected_ids),('Different final inventory',role)
  assert {(x['suite'],x['scenario_id']) for x in validated[role]}==set(expected_ids),('Incomplete executed inventory',role)
 tests={r:{(x['suite'],x['scenario_id']):x for x in validated[r] if x['kind']=='TEST'} for r in roles};controllers={r:[x for x in validated[r] if x['kind'].startswith('NATIVE_CONTROLLER')] for r in roles}
 direct_verified='current_b13' in roles and not any(errs.values())
 # Use the same matrix construction and evidence verification as the full paired generator.
 inv,req_m,req_r,melee,ranged,modes,mrtested,rrtested,continuous,natural,projection_meta,projection,projection_modes=build_native_matrices(roles,meta,tests,controllers,C,M)
 mm,rm,non_secondary=resolve_native_matrices(valid_rows,proven_na,inv,req_m,req_r,melee,ranged,modes,projection_modes,C)
 write('MELEE_ALL_WEAPON_MATRIX_143.csv',melee)
 original_proofs=json.loads((H/'historical_B13/NATIVE_BRANCH_ABSENCE_143.json').read_text())
 accepted_proofs={json.loads(x['scope_evidence'])['evidence_id']:json.loads(x['scope_evidence']) for x in valid_rows if (x['suite'],x['scenario_id']) in proven_na and json.loads(x.get('scope_evidence') or '{}').get('type')=='native_branch_absence_v1'}
 lost_proofs=[key for key,proof in original_proofs.items() if accepted_proofs.get(key)!=proof]
 historical=[x for x in read(H/'historical_B13/TEST_SUMMARY_143.csv') if x['role']=='CANDIDATE_143_B13' and x['kind'] in ('TEST','NATIVE_CONTROLLER','NATIVE_CONTROLLER_SUPPLEMENTARY')]
 actual={(x['suite'],x['scenario_id']):x for x in valid_rows};prev={(x['suite'],x['scenario_id']):x for x in historical};assert len(prev)==3340 and set(prev)<=set(expected_ids)
 previous_pass_lost=[k for k,x in prev.items() if x['status']=='PASS' and actual.get(k,{}).get('status')!='PASS']
 def compare(prevmap,scope,role,root):
  out=[]
  for k,x in prevmap.items():
   y=actual.get(k,{});out.append({**M,'suite':k[0],'scenario_id':k[1],'baseline_status':x['status'],'candidate_status':y.get('status','MISSING'),'baseline_detail':x['detail'],'candidate_detail':y.get('detail',''),'baseline_run_id':x['run_id'],'baseline_harness_sha256':x['harness_sha256'],'candidate_harness_sha256':y.get('harness_sha256',''),'candidate_log':'candidate/'+y.get('stdout',''),'comparison_role':role,'comparison_scope':scope,'baseline_log':root+'/'+x.get('stdout',''),'candidate_native_absence_evidence':y.get('scope_evidence',''),'status':'NEW_REGRESSION' if x['status']=='PASS' and y.get('status')!='PASS' else 'UNCHANGED_PASS' if x['status']==y.get('status')=='PASS' else 'RESOLVED' if x['status']!='PASS' and (y.get('status')=='PASS' or k in proven_na) else 'UNRESOLVED'})
  return out
 comparison=compare(prev,'HISTORICAL_DIFFERENT_HARNESS','CANDIDATE_143_B13','original B13 validation archive')
 direct=[]
 for role in roles:
  if role!='candidate':direct.extend(compare({(x['suite'],x['scenario_id']):x for x in validated[role]},'SAME_FINAL_HARNESS',meta[role]['role'],role))
 direct_lost=[x['scenario_id'] for x in direct if x['comparison_role']=='CURRENT_143_B13' and x['status']=='NEW_REGRESSION']
 write('BASELINE_CANDIDATE_COMPARISON_143.csv',comparison+direct)
 write('TEST_SUMMARY_143.csv',[{**x,'stdout':'candidate/'+x['stdout'],'stderr':'candidate/'+x['stderr']} for x in valid_rows]);write('PREVIOUS_47_NOT_VERIFIED_143.csv',[x for x in comparison if x['baseline_status']=='NOT_VERIFIED'])
 old88=read(H/'historical_B13/PREVIOUS_88_NOT_VERIFIED_143.csv');assert len(old88)==88
 write('PREVIOUS_88_NOT_VERIFIED_143.csv',[{**x,'B13_status':x['candidate_status'],'B14_status':actual[(x['suite'],x['scenario_id'])]['status'],'B14_detail':actual[(x['suite'],x['scenario_id'])]['detail'],'B14_evidence':'candidate/'+actual[(x['suite'],x['scenario_id'])]['stdout'],'B14_run_id':C['run_id']} for x in old88])
 for name in ('DETERMINISTIC_HARNESS_143.csv','NATIVE_HELPER_AUDIT_143.csv'):
  if (H/'candidate'/name).exists():shutil.copyfile(H/'candidate'/name,H/name)
 def named_scope(names,suite='test143.lua'):
  return required_scope_complete([(suite,x) for x in names],valid_rows,proven_na)
 def selected_scope(predicate):
  return required_scope_complete([k for k in expected_ids if predicate(k)],valid_rows,proven_na)
 def gate_scope(data,detail):
  return scope_status(data),detail+'; '+json.dumps(data,sort_keys=True,default=str)
 def matrix_gate(rows,fields,label):
  result=matrix_scope(rows,fields)
  return gate_scope(result,label)
 angles=(0,30,-30,54,-54,55,-55,56,-56,60,-60,90,-90,135,-135,179,-179,180)
 fps=(20,30,60,120,144,240)
 cam_names=[f'{kind}_full_native_camera_{f}_{d}' for kind in ('melee','ranged') for f in fps for d in angles]
 cam_names.extend(f'{kind}_full_native_camera_{suffix}' for kind in ('melee','ranged') for suffix in ('occlusion','closer_side','closer_rear','reach_rejection','candidate_permutation','ray_loss','target_death','native_generation','manual_mouse','ui_focus','defense_owner','existing_commitment','weapon_switch'))
 owner_names=['melee_nearer_target_during_commitment','melee_bounded_candidate_pool_keeps_exact_owner','ranged_full_native_camera_60_135','common_target_owner_exact_generation','common_target_owner_precommit_retarget','common_target_owner_committed_retention','common_target_owner_native_terminal','common_target_owner_manual_yield','common_target_owner_geometry_rejection']
 melee_primary_names=[k[1] for k in expected_ids if k[0]=='test143.lua' and (k[1].startswith('melee_auto_') or k[1]=='melee_manual_existing_native_commitment')]
 melee_primary_names=list(dict.fromkeys(melee_primary_names+['melee_auto_equipment_native_terminal','melee_auto_rollback_generation_changed','melee_auto_equipment_slot_lost']))
 terminal_names=[f'native_matrix_melee_{x["template"]}_{branch}' for x in melee for branch in ('continuous','natural_completion')]+['real_planner_long_fixed_timeline','real_defense_preemption_witness_310','real_defense_preemption_witness_520','real_terminal_native_rejection','real_terminal_manual_interruption']
 guard_special_names=[f'native_matrix_melee_{x["template"]}_guard' for x in melee]+['guard_native_owner_terminal','guard_native_exit_resume','guard_stale_owner_settlement','guard_new_independent_threat','special_native_low_value','special_native_high_value','special_native_normal_sufficient','special_native_resource_missing','special_native_unknown_value','special_native_activation','special_native_powered_windup','special_native_powered_followup','special_native_resource_transition','special_native_existing_commitment','special_native_rejection','special_native_return_normal']
 cache_names=['real_update_preparation_budget','real_planner_negative_cache_invalidation','real_planner_positive_cache_invalidation','real_planner_current_context_changed','real_cache_generation_clock_positive','real_cache_generation_clock_negative','real_cache_generation_simulation_positive','real_cache_generation_simulation_negative']+[f'real_cache_invalidation_{x}' for x in ('target','target_death','secondary_candidate','owner','weapon','slot','native_action','context','resource','geometry','defense','defense_witness','epoch','commitment')]
 def source_bytes(archive):
  with zipfile.ZipFile(archive) as z:
   files={n.split('/',1)[1]:z.read(n) for n in z.namelist() if '/mods/' in n and not n.endswith('/')}
  marker='mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua'
  if marker in files:
   lines=files[marker].splitlines(keepends=True);files[marker]=b''.join(lines[:1]+lines[2:])
  return files
 def actual_diff(before,after):
  a,b=source_bytes(before),source_bytes(after);rs=[]
  for name in sorted(set(a)|set(b)):
   x,y=a.get(name,b''),b.get(name,b'')
   if x==y:continue
   d=list(difflib.unified_diff(x.decode('utf-8-sig',errors='replace').splitlines(),y.decode('utf-8-sig',errors='replace').splitlines(),fromfile='a/'+name,tofile='b/'+name,lineterm=''))
   rs.append({'file':name,'module':name.split('/')[1],'added':sum(v.startswith('+') and not v.startswith('+++ ') for v in d),'removed':sum(v.startswith('-') and not v.startswith('--- ') for v in d),'before':hashlib.sha256(x).hexdigest(),'after':hashlib.sha256(y).hexdigest()})
  return rs
 direct_diff=actual_diff(A.current,A.installer) if A.current else None
 if direct_diff is not None:write('FUNCTIONAL_DIFF_143.csv',direct_diff or [{'file':'NONE','module':'NONE','added':0,'removed':0,'before':meta['current_b13']['source_sha256'],'after':C['source_sha256']}])
 adaptive_cases=('primary_sufficient','partial_low','stronger_partial_charge','full_charge_high_value','high_peril','target_value_increase','target_value_decrease','target_loss','manual_override','native_rejection','repeated_cycles')
 adaptive_rows=[]
 for t in ('forcestaff_p1_m1','forcestaff_p2_m1','forcestaff_p3_m1','forcestaff_p4_m1'):
  for case in adaptive_cases:
   sid=t+'__specialized_adaptive_'+case
   row=next((x for x in valid_rows if x['scenario_id']==sid),None)
   adaptive_rows.append({**M,'template':t,'scenario':case,'scenario_id':sid,'status':row['status'] if row else 'NOT_ATTEMPTED','detail':row['detail'] if row else 'No qualifying current native execution','evidence':'candidate/'+row['stdout'] if row else ''})
 write('STAFF_ADAPTIVE_CHARGE_143.csv',adaptive_rows)
 adaptive_complete=all(x['status']=='PASS' for x in adaptive_rows)
 check={
  'integrity_and_lua54' :('PASS' if C['compile']=='COMPILE 942 ERRORS 0' and C['manifest_entries']==1150 else 'FAIL','Exact archive, source and manifest verified; syntax compilation.'),
  'actual_production_diff':('PASS' if direct_diff is not None and (bool(direct_diff)==(C['source_sha256']!=meta['current_b13']['source_sha256'])) else 'PARTIAL','Measured direct source diff; marker excluded; exact pinned identities. Files='+str(len(direct_diff))),
  'all_executed_candidate_cases':gate_scope(case_scope,'Nonempty exact required cases; actual stdout/identity and proven wrong-controller/slot scope; missing and duplicate cases fail closed.'),
  'no_new_regression':('FAIL' if previous_pass_lost or direct_lost or lost_proofs or any(errs.values()) else 'PASS' if direct_verified else 'PARTIAL','Actual same-final-harness B13/B14 inventory comparison and all previous B13 PASS. Lost previous='+json.dumps(previous_pass_lost)+'; direct lost='+json.dumps(direct_lost)+'.'),
  'determinism':('PASS' if C['determinism']=={'PASS':7} else 'PARTIAL','Seven variants, exact expanded order stress.'),
  'melee_local_360':gate_scope(selected_scope(lambda k:k[1].startswith('melee_azimuth_')),'Local production camera constraints.'),
  'ranged_local_360':gate_scope(selected_scope(lambda k:k[1].startswith('ranged_sensor_azimuth_')),'Local actual candidate producer.'),
  'complete_360_camera_native_handoff':gate_scope(named_scope(cam_names,'test_production143.lua'),'Complete both 108-angle/FPS grids and adverse/ownership boundaries; exact actual test names, no helper promotion.'),
  'common_target_owner':gate_scope(named_scope(owner_names,'test_production143.lua'),'Target/plan/action/context/generation continuity, not same unit alone.'),
  'melee_competing_primary_admission':gate_scope(named_scope(melee_primary_names),'All existing controlled primary cases and remaining rollback/equipment boundaries.'),
  'ranged_confirmed_auto_primary_conflict':gate_scope(named_scope(['ranged_controller_confirmed_auto_primary_conflict'],'test_production143.lua'),'Confirmed actual controlled continuation.'),
  'ranged_initial_primary_and_all_other_modes':gate_scope(rm,'Per-template controller branch and exact source configuration coverage required.') if adaptive_complete else ('PARTIAL','Existing ranged mode coverage plus adaptive staff acceptance incomplete: '+str(collections.Counter(x['status'] for x in adaptive_rows))),
  'native_melee_matrix':gate_scope(mm,f'{len(melee)} Mk; all 26 fields require evidence for each.'),
  'native_ranged_matrix':gate_scope(rm,f'{len(ranged)} templates; all 24 branches and matching source configurations required.'),
  'continuous_melee_terminal':gate_scope(named_scope(terminal_names),'Natural terminal and continuous plus both automatic defense witnesses and actual rejection/interrupt cases.'),
  'guard_and_special_full_lifecycle':gate_scope(named_scope(guard_special_names),'Per-Mk guard lifecycle plus terminal/special resource and activation cases.'),
  'cache_and_budget_full_scope':gate_scope(named_scope(cache_names),'Shared budget, generation keys and all required invalidation branches.'),
  'legacy_exact_R4':('NOT RUN','Exact archived suite unavailable.'),'luajit_2_1':('NOT RUN','Verified runtime unavailable.'),'LIVE':('NOT RUN','No game client; not required for offline candidate.')}

 # Reuse actual scenario selection; no claim beyond the fresh run.
 selectors={'TARGET_HANDOFF_143.csv':('melee_full_native_camera_','ranged_full_native_camera_','common_target_owner_','native_matrix_ranged_'),'CAMERA_OWNER_LIFECYCLE_143.csv':('melee_full_native_camera_','ranged_full_native_camera_','common_target_owner_','native_matrix_ranged_'),'MELEE_360_INTEGRATION_143.csv':('melee_full_native_camera_','melee_azimuth_','native_matrix_melee_'),'RANGED_360_INTEGRATION_143.csv':('ranged_full_native_camera_','ranged_sensor_azimuth_','native_matrix_ranged_'),'SPECIAL_NATIVE_LIFECYCLE_143.csv':('special_native_',),'SPECIAL_VALUE_LEDGER_143.csv':('special_',),'FINISH_SWEEP_INTEGRATION_143.csv':('finish_',),'DODGE_OWNER_143.csv':('dodge_',),'PLAN_CACHE_LIFECYCLE_143.csv':('real_cache_','real_planner_'),'PLANNER_BUDGET_143.csv':('real_planner_budget','real_update_preparation_budget','real_fallback_search_budget'),'NO_PLAN_REASONS_143.csv':('actual_no_plan','real_planner_negative_cache','real_planner_budget'),'LEGACY_REGRESSION_143.csv':()}
 for name,prefix in selectors.items():
  rs=[x for x in valid_rows if x['scenario_id'].startswith(prefix)] if prefix else [x for x in valid_rows if x['suite']=='test141.lua']
  if name.startswith(('FINISH','DODGE')):
   for scope in ('different_top_threat_identity','counter_ownership','burster_priority_boundary','manual_takeover','protected_state','active_native_guard','target_switch','camera_ownership_change','actual_terminal_after_owner_change'):
    rs.append({**M,'scenario_id':'UNEXECUTED_SCOPE_'+scope,'status':'NOT_VERIFIED','detail':'Required remaining cross-owner combination; not executed in B14. This is a scope record, not a test result.'})
  if rs:write(name,rs)
 for name in ('FINAL_INPUT_ADMISSION_143.csv','RANGED_MANUAL_INPUT_OWNERSHIP_143.csv','RANGED_NATIVE_CADENCE_143.csv','RANGED_FULL_AUTO_LIFECYCLE_143.csv','RANGED_SHOT_PROVENANCE_143.csv'):
  write(name,controllers['candidate'] if name!='RANGED_SHOT_PROVENANCE_143.csv' else [x for x in modes if x.get('actual_scheduler_index') is True])
 write('native_projection/specialized/results.csv',[x for x in controllers['candidate'] if x['kind']=='NATIVE_CONTROLLER_SUPPLEMENTARY'])
 # Direct B13/B14 measurements, with the historical comparison removed by the user.
 bench_rows=[x for f in sorted((H/'benchmarks').glob('*pair_??.csv')) for x in read(f)]
 perf=[]
 for old in read(H/'historical_B13/PERFORMANCE_143.csv'):
  key=(old['suite'],old['scenario_id']);r={**M,'suite':key[0],'scenario_id':key[1],'status':'NOT RUN','historical_B13_status':old['status'],'direct_B13_B14_comparison':'NOT RUN','work_note':'Direct paired CPU only; historical comparison withdrawn; not LIVE FPS.'}
  g={role:[x for x in bench_rows if (x['suite'],x['scenario_id'])==key and x['role']==role] for role in ('CURRENT_143_B13','CANDIDATE_143_B14')}
  good=True
  for role,rs in g.items():
   tag='B13' if role=='CURRENT_143_B13' else 'B14';rs=sorted(rs,key=lambda x:int(x['pair']));r[tag+'_pairs']=len(rs);r[tag+'_verified']=';'.join(x['verified'] for x in rs);r[tag+'_iterations']=';'.join(x['iterations'] for x in rs);r[tag+'_budget_stops']=';'.join(metrics(x['detail']).get('budget_stops','UNKNOWN') for x in rs)
   for counter in ('native_rejections','missing_plans','cache_reuse','native_helper_work','calls','snapshot_preparation','key_construction','allocations','cache_hits'):
    r[tag+'_'+counter]=';'.join(metrics(x['detail']).get(counter,'NOT_INSTRUMENTED') for x in rs)
   if len(rs)!=5 or {int(x['pair']) for x in rs}!=set(range(1,6)) or any(x['status']!='PASS' or not x['cpu_s'] or not x['iterations'] for x in rs):good=False;continue
   if any(x['archive_sha256']!=json.loads((H/'roles.json').read_text())[role]['archive_sha256'] for x in rs):raise ValueError('Benchmark pin mismatch')
   cpus=[float(x['cpu_s'])*1000 for x in rs];means=[float(x['cpu_s'])*1000/int(x['iterations']) for x in rs];ver=[float(x['cpu_s'])*1000/int(x['verified']) for x in rs if x['verified'] and int(x['verified'])>0]
   r[tag+'_median_total_ms']=statistics.median(cpus);r[tag+'_median_per_attempt_ms']=statistics.median(means);r[tag+'_p95_run_mean_ms']=sorted(means)[math.ceil(.95*len(means))-1];r[tag+'_median_per_verified_ms']=statistics.median(ver) if ver else '';r[tag+'_run_ids']=';'.join(x['run_id'] for x in rs)
  if good:
   a,b=(sorted(g[k],key=lambda x:int(x['pair'])) for k in g)
   same=all(x['iterations']==y['iterations'] and x['verified']==y['verified'] and x['harness_sha256']==y['harness_sha256'] for x,y in zip(a,b))
   if key[1]!='bench_full_core_input' and any(x['verified'] and int(x['verified'])<int(x['iterations']) for x in a+b):same=False
   if key[1] in ('full_melee_camera_callback','full_ranged_camera_callback'):
    def sig(x):
     z=metrics(x['detail']);return tuple(z.get(k,'') for k in ('rays','candidate_queries','moved','front_handoff','cache_reuse','callbacks','native_actions','native_shots','completed_windows','terminals'))
    same=same and all(sig(x)==sig(y) for x,y in zip(a,b)) and all('full_core_handoff=PASS_CONTROLLED_SINGLE_TEMPLATE' in x['detail'] for x in a+b)
   r['direct_B13_B14_comparison']='PASS_MEASUREMENT' if same else 'PARTIAL_WORK_MISMATCH';r['status']='PARTIAL';r['direct_delta_pct']=100*(r['B14_median_total_ms']/r['B13_median_total_ms']-1) if r['B13_median_total_ms'] else ''
  elif any(g.values()):r['status']='PARTIAL';r['direct_B13_B14_comparison']='PARTIAL_INCOMPLETE_PAIRS'
  if r['direct_B13_B14_comparison']=='PASS_MEASUREMENT':r['status']='PASS_MEASUREMENT'
  perf.append(r)
 # Separate virtual-clock equal-work experiment. Never promote deadline
 # workload comparability from these measurements.
 equal_rows=[x for f in sorted((H/'equal_work').glob('round_??.csv')) for x in read(f)]
 equal_fp=runner.sha(runner.manifest(H,(*runner.HARNESS_FILES,'benchmark_scopes143.lua')).encode())
 equal_results={}
 for x in equal_rows:
  assert all(x[k]==v for k,v in pins[x['role']].items()) and x['native_sha256']==C['native_sha256'] and x['harness_sha256']==equal_fp
  raw=(H/x['stdout']).read_text();rs,rd=runner.extract_result(raw,x['scenario_id'])
  assert rs==x['status'] and rd==x['detail'] and x['clock_mode'] in raw.splitlines() and 'production_deadline_measurement=false' in x['clock_mode']
 for r in perf:
  if r['scenario_id'] not in ('bench_full_build_plan','bench_full_special_build_plan','bench_full_update_plan','bench_native_decision_plan'):continue
  rows=[x for x in equal_rows if x['scenario_id']==r['scenario_id']]
  expected={(role,i) for role in pins for i in range(1,6)}
  identities=[(x['role'],int(x['pair'])) for x in rows]
  counts={role:[(x['attempted'],x['verified']) for x in sorted(rows,key=lambda y:int(y['pair'])) if x['role']==role] for role in pins}
  good=len(identities)==len(set(identities))==10 and set(identities)==expected and all(x['status']=='PASS' and x['attempted']==x['verified'] and int(x['verified'])>0 for x in rows) and counts['CURRENT_143_B13']==counts['CANDIDATE_143_B14']
  r['controlled_equal_work_status']='PASS_MEASUREMENT' if good else 'PARTIAL' if rows else 'NOT RUN'
  r['controlled_equal_work_runs']=len(rows);r['controlled_equal_work_clock']='VIRTUAL_1US_PER_BUDGET_READ_REAL_CPU_MEASURED_SEPARATELY'
  if good:
   for role,tag in (('CURRENT_143_B13','B13'),('CANDIDATE_143_B14','B14')):
    rr=[x for x in rows if x['role']==role];r[tag+'_controlled_equal_work_median_per_verified_ms']=statistics.median(float(x['cpu_s'])*1000/int(x['verified']) for x in rr)
  equal_results[r['scenario_id']]=r['controlled_equal_work_status']
 write('PERFORMANCE_143.csv' ,perf);write('CACHE_PERFORMANCE_143.csv',[x for x in perf if any(k in x['scenario_id'] for k in ('cache','update_plan','defense_key','state_key','planning_defense','geometry_rebind','moveset_signature','runtime_special'))])
 # Verify raw benchmark result identities and retain every measured round.
 scope_fp=runner.sha(runner.manifest(H,('benchmark_scopes143.lua','test_production143.lua','test143.lua','real_planner_fixture.lua','native_bootstrap.lua','test_native_ranged143.lua','native_template_registry.lua')).encode())
 for row in bench_rows:
  assert all(row[k]==value for k,value in pins[row['role']].items())
  assert row['native_sha256']==C['native_sha256'] and row['harness_sha256']==(scope_fp if row['suite']=='benchmark_scopes143.lua' else fp)
  raw_status,raw_detail=runner.extract_result((H/row['stdout']).read_text(),row['scenario_id'])
  assert raw_status==row['status'] and raw_detail==row['detail'],('Benchmark stdout mismatch',row['scenario_id'],row['run_id'])
 expected_inventory=json.loads((H/'benchmark_inventory143.json').read_text())
 assert expected_inventory['parent_archive_sha256']==pins['CURRENT_143_B13']['archive_sha256']
 required_bench={(x['suite'],x['scenario_id']) for x in expected_inventory['categories']}
 assert len(required_bench)==len(expected_inventory['categories'])==34
 assert required_bench=={(x['suite'],x['scenario_id']) for x in perf},'benchmark inventory mismatch'
 observed_bench=collections.Counter((x['suite'],x['scenario_id'],x['role'],int(x['pair'])) for x in bench_rows)
 expected_bench={(suite,case,role,pair) for suite,case in required_bench for role in ('CURRENT_143_B13','CANDIDATE_143_B14') for pair in range(1,6)}
 full_measurements=set(observed_bench)==expected_bench and all(v==1 for v in observed_bench.values()) and all(x['status']=='PASS' for x in bench_rows)
 complete_work=full_measurements and all(x['direct_B13_B14_comparison']=='PASS_MEASUREMENT' for x in perf)
 existing=[x for x in perf if x['suite']!='benchmark_scopes143.lua']
 expected_existing={k for k in expected_bench if k[0]!='benchmark_scopes143.lua'}
 existing_complete=bool(existing) and set(k for k in observed_bench if k[0]!='benchmark_scopes143.lua')==expected_existing and all(observed_bench[k]==1 for k in expected_existing) and all(x['direct_B13_B14_comparison']=='PASS_MEASUREMENT' for x in existing)
 check['paired_existing_benchmarks']=('PASS' if existing_complete else 'PARTIAL','Actual verified direct benchmark rows='+str(len(bench_rows))+'; verified existing workload equivalence='+str(existing_complete))
 profile_rows=read(H/'HOT_PATH_PROFILE_143.csv') if (H/'HOT_PATH_PROFILE_143.csv').exists() else []
 profile_runs=read(H/'HOT_PATH_PROFILE_RUNS_143.csv') if (H/'HOT_PATH_PROFILE_RUNS_143.csv').exists() else []
 for x in profile_rows:
  raw=(H/x['evidence']).read_bytes();assert hashlib.sha256(raw).hexdigest()==x['stdout_sha256'];assert ('PROFILE|'+x['case']+'|'+x['function']+'|'+x['calls']+'|'+x['matched_returns']+'|'+x['inclusive_cpu_s_instrumented']) in raw.decode().splitlines()
 # A named callsite/lifecycle region is not necessarily a standalone function.
 # Verify the exact existing measured scope, including its raw result and
 # completed-operation count, without relabelling a different function.
 profile_mapping={
  'runtime_special_state':'runtime_special_state',
  'runtime_moveset_signature':'moveset_signature',
  'planning_defense142':'planning_defense_breakdown',
  'defense_key':'defense_key','state_key':'state_key','geometry_rebind':'geometry_rebind',
  'positive_cache':'bench_positive_plan_cache','negative_cache':'bench_no_plan_cache',
  'existing_commitment':'bench_existing_commitment','guard_active':'bench_guard_active',
  'reservation':'bench_reservation','optional_special_comparison':'bench_optional_special_comparison',
  'full_update_plan':'bench_full_update_plan','full_build_plan':'bench_full_build_plan',
 }
 profiled_functions={x['function'].split('.')[1].split(':')[0] for x in profile_rows if int(x['matched_returns'])>0}
 profile_scopes={}
 for scope,case in profile_mapping.items():
  rr=[x for x in bench_rows if x['role']=='CANDIDATE_143_B14' and x['scenario_id']==case]
  good=len(rr)==5 and all(x['status']=='PASS' and x['verified'] and int(x['verified'])>0 and x['cpu_s'] for x in rr)
  profile_scopes[scope]={'case':case,'observed_scope_timing':bool(good),'attempted':sum(int(x['iterations']) for x in rr if x['iterations']),'verified':sum(int(x['verified']) for x in rr if x['verified']),'evidence':[x['stdout'] for x in rr]}
  # Full timing of a scope is not a claim that every requested internal
  # counter (allocation, snapshot/key, cache reuse, helper work) is measured.
  if good:
   for key in ('calls','snapshot_preparation','key_construction','allocations','cache_hits','native_helper_work','budget_stops'):
    vals=[metrics(x['detail']).get(key) for x in rr]
    if all(v is not None for v in vals):profile_scopes[scope][key]=vals
 profile_complete=all(x['observed_scope_timing'] for x in profile_scopes.values()) and bool(profile_runs) and all(x['status']=='PASS' for x in profile_runs) and {'runtime_special_state','runtime_moveset_signature','planning_defense142','update_plan','build_plan'}<=profiled_functions and all('calls' in x or 'cache_hits' in x or 'native_helper_work' in x for x in profile_scopes.values())
 check['all_requested_benchmarks']=('PASS' if complete_work and profile_complete else 'PARTIAL','Measurements complete='+str(full_measurements)+'; workload equivalent='+str(complete_work)+'; full hot-path profiling='+str(profile_complete))
 oldgate=read(H/'historical_B13/RELEASE_GATE_143.csv');assert set(check)=={x['requirement'] for x in oldgate}
 gate=write('RELEASE_GATE_143.csv',[{**M,'requirement':x['requirement'],'status':check[x['requirement']][0],'evidence':check[x['requirement']][1],'required_offline':x['required_offline'],'B13_status':x['status']} for x in oldgate]);assert sum(x['required_offline']=='True' for x in gate)==19
 accepted={'PASS','PASS_CONTROLLED','PASS_EXECUTED'};blocked=[x for x in gate if x['required_offline']=='True' and x['status'] not in accepted];write('OPEN_ISSUES_143.csv',[x for x in gate if x['status'] not in accepted])
 # Replay evidence is not regenerated: only actual callback outputs of this run.
 replay=[]
 for line in (H/'candidate/smm.stdout.txt').read_text().splitlines():
  if line.startswith(('SMM_REPLAY|','SMM_PARTY_REPLAY|')):replay.append({**M,'scenario_id':line.split('|')[1],'event_type':line.split('|')[0],'detail':line,'source':'candidate/smm.stdout.txt'})
 if replay:write('SMM_STAGE_COVERAGE_143.csv',replay)
 smm=[]
 for line in (H/'candidate/smm.stdout.txt').read_text().splitlines():
  if line.startswith('SMM_TEST|'):
   _,case,status,detail=line.split('|',3);smm.append({**M,'scenario_id':case,'status':status,'detail':detail})
 if smm:write('SMM_STAGE_TEST_SUMMARY_143.csv',smm)
 summary={**C,'candidate_combat_counts':dict(collections.Counter(x['status'] for x in valid_rows if x['kind']!='NATIVE_BRANCH_SCOPE')),'previous_pass_preserved':sum(x['baseline_status']=='PASS' and x['candidate_status']=='PASS' for x in comparison),'previous_fail_resolution':dict(collections.Counter(x['candidate_status'] for x in comparison if x['baseline_status']=='FAIL')),'previous_not_verified_resolution':dict(collections.Counter(x['candidate_status'] for x in comparison if x['baseline_status']=='NOT_VERIFIED')),'matrix_melee':mm,'matrix_ranged':rm,'required_case_scope':case_scope,'required_gate':f'{19-len(blocked)}/19','release_pass':not blocked,'release_gate':'NOT APPROVED' if blocked else 'PASS','smm':dict(collections.Counter(x['status'] for x in smm)),'comparison_scope':'DIRECT_PARENT_ONLY_USER_AUTHORIZED','direct_same_harness_verified':direct_verified,'parent_source_unchanged':bool('current_b13' in roles and C['source_sha256']==meta['current_b13']['source_sha256']),'canonical_harness_sha256':fp,'supplementary_harness_sha256':supp,'same_harness_case_counts':{r:len(validated[r]) for r in roles},'roles_executed':[meta[r]['role'] for r in roles],'direct_new_regressions':direct_lost,'previous_pass_lost':previous_pass_lost,'branch_scope_counts':dict(collections.Counter(x['status'] for x in valid_rows if x['kind']=='NATIVE_BRANCH_SCOPE')),'remaining_profiling':'COMPLETE' if profile_complete else 'PARTIAL_INSTRUMENTED_FUNCTIONS_AND_EXISTING_BENCHMARKS','profile_runs':dict(collections.Counter(x['status'] for x in profile_runs)),'profile_functions':sorted(profiled_functions),'direct_benchmark_runs':len(bench_rows),'direct_benchmark_categories':dict(collections.Counter(x['direct_B13_B14_comparison'] for x in perf)),'smm_replays':dict(collections.Counter(x['event_type'] for x in replay))}
 # Account for the pinned matrix inventory, independently of successful tests.
 from release_gate143 import remaining_fields,pending_b14_fields
 prior_fields=pending_b14_fields(H);before_m={r['template']:r for r in read(H/'historical_B13/MELEE_ALL_WEAPON_MATRIX_143.csv')};before_r={r['template']:r for r in read(H/'historical_B13/RANGED_ALL_WEAPON_MATRIX_143.csv')}
 current_m={r['template']:r for r in melee};current_r={r['template']:r for r in ranged};completed_states={'PASS_CONTROLLED_FIXTURE','PASS_CONTROLLED_NATIVE_LUA','PASS_FULL_CORE_INTEGRATION','NOT_APPLICABLE'}
 lost_matrix=[];inventory_rows=[]
 for before,now,fields in ((before_m,current_m,req_m),(before_r,current_r,req_r)):
  for template,row in before.items():
   for field in fields:
    old=row[field];new=now[template][field]
    if old in completed_states and new!=old and (new not in completed_states or old=='NOT_APPLICABLE' and new!='NOT_APPLICABLE'):lost_matrix.append([template,field,old,new])
    if (template,field) in prior_fields:
     inventory_rows.append({**M,'scope':'MELEE' if before is before_m else 'RANGED','template':template,'matrix_field':field,'B13_status':old,'status':new,'resolved':new in completed_states,'execution_state':'PROVEN_NOT_APPLICABLE' if new=='NOT_APPLICABLE' else 'EXECUTED_PASS' if new in completed_states else 'EXECUTED_FAIL' if new.startswith('FAIL') else 'EXECUTED_NOT_VERIFIED' if now[template].get(field+'_case_status') or now[template].get(field+'_evidence') else 'NOT_ATTEMPTED','evidence':now[template].get(field+'_evidence','') if new!='NOT_APPLICABLE' else now[template].get(field+'_native_scope_evidence','')})
 assert len(inventory_rows)==216
 # Link every attempted matrix field to its own exact executed scenario, even when it did not pass.
 candidate_by_id={x['scenario_id']:x for x in valid_rows}
 for x in inventory_rows:
  field=x['matrix_field'];t=x['template'];scope=x['scope']
  names=[f'native_matrix_melee_{t}_{field}'] if scope=='MELEE' else [f'native_matrix_ranged_{t}_{field}',f'{t}__responsive_{field}']
  if scope=='RANGED' and field=='native_ray_lost':names.extend([f'{t}__responsive_active_pending_ray_lost',f'{t}__responsive_active_ray_lost'])
  if scope=='RANGED' and field=='trigger_disable':names.extend([f'{t}__responsive_active_pending_trigger_disable',f'{t}__responsive_active_trigger_disable'])
  if scope=='RANGED' and field=='special':names.extend([f'{t}__responsive_special_lifecycle',f'{t}__responsive_special_sweep'])
  if scope=='RANGED' and field=='charge_release':names.append(f'{t}__specialized_charged_lifecycle')
  found=[candidate_by_id[n] for n in names if n in candidate_by_id]
  if found:
   x['attempted_scenarios']=';'.join(y['scenario_id'] for y in found);x['actual_execution_status']=';'.join(y['status'] for y in found);x['actual_logs']=';'.join('candidate/'+y['stdout'] for y in found)
   if not x['resolved'] and x['execution_state']=='NOT_ATTEMPTED':x['execution_state']='EXECUTED_NOT_VERIFIED'
 write('REMAINING_MATRIX_SCOPE_143.csv',inventory_rows)
 summary['remaining_matrix_resolution']={scope:dict(collections.Counter(x['status'] for x in inventory_rows if x['scope']==scope)) for scope in ('MELEE','RANGED')}
 summary['previous_matrix_pass_lost']=lost_matrix
 if lost_matrix:
  for x in gate:
   if x['requirement']=='no_new_regression':x['status']='FAIL';x['evidence']+='; previous matrix losses='+json.dumps(lost_matrix)
  blocked=[x for x in gate if x['required_offline']=='True' and x['status'] not in accepted]
  write('RELEASE_GATE_143.csv',gate);write('OPEN_ISSUES_143.csv',[x for x in gate if x['status'] not in accepted]);summary['required_gate']=f'{19-len(blocked)}/19';summary['release_pass']=not blocked;summary['release_gate']='NOT APPROVED' if blocked else 'PASS' 
 summary['preserved_B13_proofs']=len(original_proofs)-len(lost_proofs)
 summary['lost_B13_proofs']=lost_proofs
 summary['new_proofs']=len(set(accepted_proofs)-set(original_proofs))
 summary['proven_branch_absences']={'MELEE':sum(1 for x in accepted_proofs.values() if x['actual_controller_scope']=='ordinary_native_melee'),'RANGED':sum(1 for x in accepted_proofs.values() if x['actual_controller_scope']=='ordinary_native_secondary')}
 summary['controlled_equal_work']={'measurements':len(equal_rows),'comparability':equal_results,'production_deadline_gate_unchanged':True}
 summary['profile_scope_evidence']=profile_scopes
 summary['adaptive_staff']=dict(collections.Counter(x['status'] for x in adaptive_rows))
 summary['direct_production_diff']=direct_diff
 summary['full_ordinary_ranged_mk']=sum(all(x[q] in completed_states for q in req_r) for x in ranged if x['template'] not in non_secondary)
 summary['previous_47_resolved']=sum(x['baseline_status']=='NOT_VERIFIED' and x['candidate_status'] in ('PASS','NOT_APPLICABLE') for x in comparison)
 summary['main_gate_tasks']={s:sum(x['B13_status'] not in accepted and x['required_offline']=='True' and (x['status'] in accepted if s=='COMPLETE' else x['status']=='PARTIAL' if s=='PARTIAL' else x['status'] not in accepted|{'PARTIAL'}) for x in gate) for s in ('COMPLETE','PARTIAL','OPEN')}
 summary['source_branch_proof_selftest']=(H/'candidate/BRANCH_PROOF_SELFTEST_143.txt').read_text().strip()
 summary['candidate_execution_evidence_errors']=problems
 summary['parent_execution_evidence_errors']=errs.get('current_b13',[])
 # Prior B13 fixes remain in the historical folder. This is the actual B14
 # remaining-inventory reconciliation, not a list of claimed production fixes.
 root_causes=[]
 for x in comparison:
  if x['baseline_status']!='NOT_VERIFIED':continue
  y=actual[(x['suite'],x['scenario_id'])];detail=y['detail'];status=y['status'];scope='UNRESOLVED'
  if status=='NOT_APPLICABLE':scope='NATIVE_BRANCH_ABSENCE_VERIFIED'
  elif status=='PASS' and 'DIRECT_SPECIAL_NATIVE_WINDOW_AND_TERMINAL' in detail:scope='DIRECT_SPECIAL_FIXTURE_EXTENDED'
  elif status=='PASS' and 'contextual_route=production_route_present' in detail:scope='CONTEXTUAL_SPECIAL_NATIVE_CLASS_AND_ROUTE'
  elif status=='PASS' and y['scenario_id'].endswith('__specialized_charged_lifecycle'):scope='TARGET_FINDER_NATIVE_CLASS_AND_CONTROLLER_DECISION'
  elif status=='PASS':scope='NATIVE_FIXTURE_EXECUTION_EXTENDED'
  root_causes.append({**M,'scenario_id':x['scenario_id'],'suite':x['suite'],'defect_scope':scope,'B13_status':x['baseline_status'],'B14_status':status,'B14_detail':detail,'evidence':'candidate/'+y['stdout'],'scope_evidence':y.get('scope_evidence',''),'production_change':'NONE'})
 for y in valid_rows:
  if (y['suite'],y['scenario_id']) not in prev and y['kind']!='NATIVE_BRANCH_SCOPE':
   root_causes.append({**M,'scenario_id':y['scenario_id'],'suite':y['suite'],'defect_scope':'NEW_NATIVE_LIFECYCLE_CASE','B13_status':'NOT EXECUTED','B14_status':y['status'],'B14_detail':y['detail'],'evidence':'candidate/'+y['stdout'],'production_change':'NONE'})
 write('ROOT_CAUSE_FIXES_143.csv',root_causes)
 write('REPORT_COVERAGE_COUNTS_143.csv',[{**M,'report':name,'scope':'ACTUAL_B14_EXECUTION_OR_EXPLICIT_SCOPE','rows':len(read(H/name))} for name in ('TEST_SUMMARY_143.csv','PREVIOUS_88_NOT_VERIFIED_143.csv','BASELINE_CANDIDATE_COMPARISON_143.csv','MELEE_ALL_WEAPON_MATRIX_143.csv','RANGED_ALL_WEAPON_MATRIX_143.csv','NATIVE_FIRE_MODE_MATRIX_143.csv','RELEASE_GATE_143.csv','REMAINING_MATRIX_SCOPE_143.csv','PERFORMANCE_143.csv','ROOT_CAUSE_FIXES_143.csv','SMM_STAGE_TEST_SUMMARY_143.csv','SMM_STAGE_COVERAGE_143.csv')])
 (H/'RUN_METADATA_143.json').write_text(json.dumps(summary,indent=2)+'\n')
 (H/'STATUS.md').write_text('# B14 partial offline candidate\n\nNOT RELEASE APPROVED. See RUN_METADATA_143.json and RELEASE_GATE_143.csv. Source branch proofs are not execution PASS. No LIVE claim.\n')
 print(json.dumps({k:summary[k] for k in ('candidate_combat_counts','previous_pass_preserved','previous_not_verified_resolution','proven_branch_absences','required_gate','smm','main_gate_tasks','direct_same_harness_verified','direct_benchmark_runs','direct_benchmark_categories')},indent=2));return int(bool(blocked))

raise SystemExit(generate_current())
