import csv,json,hashlib,zipfile,shutil,difflib,collections,re,statistics,math
from pathlib import Path
R=Path('/tmp/b17');B=next((R/'base').iterdir());C=next((R/'candidate').iterdir());V=R/'v';H=R/'h';O=R/'validation17';O.mkdir(exist_ok=True)
D=Path('/mnt/data');name='SmartFamily_NEXT68.1_R9_SMM_143_FIX_B17_VALIDATION';ci=json.loads((R/'candidate_identity.json').read_text());native='ea7fcdff8082f81cc37c15f997b288d35fb3d80c10ec0882581ea950662b10ef';parent='c608e4ab491d732b00314c4a010f839f92ad6b99c1f1a78bc654dfc6b8fc7f01';valparent='fc54bc0ae304dea3f3273c8563f2d6c2addeeceeccf01e5d990a9c89404d2aa7'
roles=('CURRENT_143_B16','CANDIDATE_143_B17')
def sha(data):return hashlib.sha256(data).hexdigest()
def read(p):return list(csv.DictReader(p.open())) if p.is_file() else []
def write(p,rows):
 if not rows:return
 keys=list(dict.fromkeys(k for r in rows for k in r));p.parent.mkdir(parents=True,exist_ok=True)
 with p.open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=keys);w.writeheader();w.writerows(rows)
def copytree(src,dst):shutil.copytree(src,dst,dirs_exist_ok=True,ignore=shutil.ignore_patterns('__pycache__','*.pyc','B14_reference_test_summary.csv','B14_EXPECTED_CASES_143.json'))
def fset(root):return {p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()}
for tag in ['direct_b16','direct_b17','proof17','benchmarks17','supplemental17','profile17','staff_grid17']:
 if (R/tag).exists():copytree(R/tag,O/tag)
copytree(H,O/'harness');copytree(R/'bench17',O/'benchmark_harness');shutil.copy2(R/'bench17/roles.json',O/'harness/roles.json')
for n in ('finalize_installer17.py','source_proof17.py','supplemental17_run.py','supplemental_candidate17.py','supplemental_candidate17.log','bench17_run.sh','bench_profile17.sh','package_validation17.py','candidate_identity.json','PRODUCTION_143.patch','FUNCTIONAL_DIFF_143.csv','direct_b16.log','direct_b17.log','benchmarks17.log','supplemental17.log','proof17.log','profile17.log','syntax17.log'):
 if (R/n).is_file():shutil.copy2(R/n,O/n)
ref=O/'B16_reference';ref.mkdir(exist_ok=True)
for p in V.iterdir():
 if p.is_file() and p.suffix in ('.csv','.json','.md') and p.name!='MANIFEST_SHA256.txt':shutil.copy2(p,ref/p.name)
(ref/'REFERENCE_ONLY.md').write_text('Immutable B16 reference report metadata and lineage only; not fresh B17 execution. Direct B16/B17 results are in direct_b16 and direct_b17. No earlier installer required.\n')
a=read(O/'direct_b16/TEST_SUMMARY_143.csv');b=read(O/'direct_b17/TEST_SUMMARY_143.csv');old=read(V/'TEST_SUMMARY_143.csv');ma=json.loads((O/'direct_b16/RUN_METADATA_143.json').read_text());mb=json.loads((O/'direct_b17/RUN_METADATA_143.json').read_text());assert ma['state']==mb['state']=='COMPLETED' and ma['harness_sha256']==mb['harness_sha256'];assert ma['role']==roles[0] and mb['role']==roles[1]
key=lambda x:(x['suite'],x['scenario_id']);am={key(x):x for x in a};bm={key(x):x for x in b};om={key(x):x for x in old};assert len(am)==len(bm)==len(a)==len(b)==3500 and am.keys()==bm.keys();prior={key(x) for x in old if x['status']=='PASS'};assert len(prior)==3379
preserved=sum(bm[k]['status']=='PASS' for k in prior);new=[x for x in b if key(x) not in om];assert len(new)==12
meta={k:mb[k] for k in ('role','build','source_sha256','harness_sha256','run_id')};meta.update(archive_sha256=ci['archive_sha256'],native_sha256=native)
for d,rows in [('direct_b16',a),('direct_b17',b)]:
 for x in rows:
  p=O/d/x['stdout'];raw=p.read_text();prefix=x['scenario_id']+'|' if x['group']=='core' else 'CONTROLLER|'+x['scenario_id'].replace('__','|',1)+'|';assert sha(p.read_bytes())==x['stdout_sha256'];assert x['status']=='ERROR' or (sum(l==prefix+x['status']+'|'+x['detail'] for l in raw.splitlines())==1 and x['returncode']=='0'),(d,x['scenario_id'])
# Verify fresh common harness fingerprint from packaged bytes.
hh=O/'harness';files=sorted({p for p in hh.rglob('*.lua')}|{hh/'lua_runner.c',hh/'B16_EXPECTED_CASES_143.json',hh/'run_direct_b17.py'});hfp=sha(''.join(f'{sha(p.read_bytes())}  {p.relative_to(hh)}\n' for p in files).encode());assert hfp==mb['harness_sha256']
proofrows=read(O/'proof17/NATIVE_BRANCH_SCOPE_143.csv');proof={(x['template'],x['field']):x for x in proofrows if x['status']=='PROVEN_ABSENT'};proofids={x['evidence_id'] for x in proof.values()};assert len(proof)==254
bylog={x['stdout']:x for x in b};byid=collections.defaultdict(list)
for x in b:byid[x['scenario_id']].append(x)
def actual(id):
 z=byid.get(id,[]);return next((x for x in z if x['status']=='PASS'),z[0] if z else None)
def oldlog(s):return bylog.get(s.removeprefix('direct_b16/'))
canonical=[]
for x in old:
 k=key(x);raw=bm.get(k);status=raw['status'] if raw else 'NOT_VERIFIED';evidence='direct_b17/'+raw['stdout'] if raw else '';reason=''
 if x['status']=='NOT_APPLICABLE':
  if x['scope_reason'].startswith('Reverified source absence ') and x['scope_reason'].split()[-1] in proofids and status in ('NOT_VERIFIED','NOT_APPLICABLE'):
   status='NOT_APPLICABLE';reason=x['scope_reason'];evidence='proof17/NATIVE_BRANCH_SCOPE_143.csv#'+reason.split()[-1]
  elif raw and status=='NOT_APPLICABLE':reason='Actual raw applicability result'
  elif raw and status=='NOT_VERIFIED' and x['scope_reason'].startswith('Wrong ordinary route'):
   y=oldlog(x['evidence'])
   if y and y['status']=='PASS' and re.search(r'route_controller=(SmartStaffController|SmartPlasmaController|NativeLifecycle146); route_owned=[1-9][0-9]*; responsive_starts=0; slot=slot_secondary;',y['detail']):status='NOT_APPLICABLE';reason='Wrong ordinary route; fresh correct controller PASS';evidence='direct_b17/'+y['stdout']
 if status=='NOT_VERIFIED' and k[1].startswith('native_matrix_melee_') and k[1].endswith('_powered_lane'):
  pp=proof.get((k[1].removeprefix('native_matrix_melee_').removesuffix('_powered_lane'),'powered_lane'))
  if pp:status='NOT_APPLICABLE';reason='Reverified source absence '+pp['evidence_id'];evidence='proof17/NATIVE_BRANCH_SCOPE_143.csv#'+pp['evidence_id']
 canonical.append({**meta,'suite':k[0],'scenario_id':k[1],'kind':x['kind'],'B16_status':x['status'],'raw_status':raw['status'] if raw else 'SOURCE_ONLY','status':status,'detail':raw['detail'] if raw else reason,'scope_reason':reason,'evidence':evidence})
for x in new:canonical.append({**meta,'suite':x['suite'],'scenario_id':x['scenario_id'],'kind':'STAFF_NATIVE_CONTROLLED','B16_status':'NOT_ATTEMPTED','raw_status':x['status'],'status':x['status'],'detail':x['detail'],'scope_reason':'Controlled native Staff lifecycle; no engine damage claim','evidence':'direct_b17/'+x['stdout']})
write(O/'TEST_SUMMARY_143.csv',canonical);cm={key(x):x for x in canonical}
write(O/'BASELINE_CANDIDATE_COMPARISON_143.csv',[dict(suite=k[0],scenario_id=k[1],B16_status=am[k]['status'],B17_status=bm[k]['status'],B16_run_id=ma['run_id'],B17_run_id=mb['run_id'],B16_log='direct_b16/'+am[k]['stdout'],B17_log='direct_b17/'+bm[k]['stdout'],B16_detail=am[k]['detail'],B17_detail=bm[k]['detail'],B16_stdout_sha256=am[k]['stdout_sha256'],B17_stdout_sha256=bm[k]['stdout_sha256']) for k in am])
prev49=[cm[key(x)] for x in read(V/'PREVIOUS_49_NOT_VERIFIED_143.csv')];write(O/'PREVIOUS_49_NOT_VERIFIED_143.csv',prev49);write(O/'PREVIOUS_54_CANONICAL_UNRESOLVED_143.csv',[x for x in canonical if x['B16_status'] in ('FAIL','NOT_VERIFIED')])
# Revalidate non-secondary scope with exact native source, no claim of ability lifecycle.
nonsec=json.loads((V/'NON_SECONDARY_SLOT_PROOF_143.json').read_text());nr=actual('missile_launcher__responsive_root');assert nr and nr['status']=='NOT_APPLICABLE'
with zipfile.ZipFile(D/'Darktide-Source-Code-1.13.4.zip') as zn:
 for p,h in nonsec['source'].items():assert sha(zn.read('Darktide-Source-Code-master/'+p))==h==sha((next((R/'native').iterdir())/p).read_bytes())
nonsec['observed_evidence']='direct_b17/'+nr['stdout'];(O/'NON_SECONDARY_SLOT_PROOF_143.json').write_text(json.dumps(nonsec,indent=2))
mat={};pending=[];all_scope=[];oldpending={(x['template'],x['matrix_field']):x for x in read(V/'REMAINING_MATRIX_SCOPE_143.csv')}
def new_field(k,old):
 t,f=k
 if t.startswith('forcestaff_p'):
  sc=None
  if f=='native_single' and t!='forcestaff_p2_m1':sc='adaptive_primary_sufficient'
  if f=='native_auto' and t=='forcestaff_p2_m1':sc='adaptive_full_charge_high_value'
  if f=='charge_release' and t=='forcestaff_p1_m1':sc='adaptive_full_charge_high_value'
  if f=='native_ray_lost':sc='adaptive_target_loss'
  if f=='trigger_disable':sc='active_trigger_disable17'
  z=actual(t+'__specialized_'+sc) if sc else None
  if z and z['status']=='PASS':
   d=z['detail']
   if f=='native_single' and not ('shots=1;' in d and 'terminal=none' in d and ',single,' in d):return None
   if f=='native_auto' and not ('stream,auto,' in d and 'terminal=true' in d and 'shots=10;' in d):return None
   if f=='charge_release' and not ('native_consumed_charge16=1;' in d and 'blast_emissions17=1;' in d and 'terminal=true' in d):return None
   if f in ('native_ray_lost','trigger_disable') and not ('owner_settled=true;' in d and 'stale_inputs=0' in d):return None
   return z
 if old and old['status']=='PASS' and old['scenario_id']=='native_matrix_melee_'+t+'_'+f:return old
 return None
for n in ('MELEE_ALL_WEAPON_MATRIX_143.csv','RANGED_ALL_WEAPON_MATRIX_143.csv'):
 rows=[]
 for x in read(V/n):
  k=(x['template'],x['matrix_field']);prev=x['B16_status'];ev=x['B16_evidence'];z=oldlog(ev);p=proof.get(k);st='NOT_VERIFIED';e='';reason=''
  if prev.startswith('PASS') and z and z['status']=='PASS':st=prev;e='direct_b17/'+z['stdout']
  elif prev=='NOT_APPLICABLE' and p:st=prev;e='proof17/NATIVE_BRANCH_SCOPE_143.csv#'+p['evidence_id']
  elif prev=='NOT_APPLICABLE' and k[0]=='missile_launcher' and ev.startswith('NON_SECONDARY_SLOT_PROOF'):st=prev;e='NON_SECONDARY_SLOT_PROOF_143.json (ordinary secondary scope only)'
  elif prev=='NOT_VERIFIED':
   op=oldpending[k];newz=new_field(k,z)
   if newz:st='PASS_CONTROLLED_NATIVE_LUA';e='direct_b17/'+newz['stdout'];reason='Executed native class / controller and qualifying terminal'
   elif p:st='NOT_APPLICABLE';e='proof17/NATIVE_BRANCH_SCOPE_143.csv#'+p['evidence_id'];reason=p['detail']
   else:e='direct_b17/'+z['stdout'] if z else '';reason=z['detail'] if z else 'Exact missing lifecycle fixture not implemented'
   rr={**meta,'scope':x['scope'],'template':k[0],'matrix_field':k[1],'B16_status':prev,'status':st,'resolved':st!='NOT_VERIFIED','execution_state':'PROVEN_NOT_APPLICABLE' if st=='NOT_APPLICABLE' else 'EXECUTED_PASS' if st.startswith('PASS') else 'NOT_VERIFIED','B17_evidence':e,'prior_attempts':op.get('prior_attempts',''),'blocker':reason if st=='NOT_VERIFIED' else '', 'resolution_detail':reason}
   all_scope.append(rr)
   if st=='NOT_VERIFIED':pending.append(rr)
  else:
   reason='Prior matrix PASS or absence not freshly preserved';e='direct_b17/'+z['stdout'] if z else ''
  rows.append({**meta,'scope':x['scope'],'template':k[0],'matrix_field':k[1],'B16_status':prev,'B17_status':st,'B16_evidence':ev,'B17_evidence':e,'detail':reason})
 write(O/n,rows);mat[rows[0]['scope']]=collections.Counter(x['B17_status'] for x in rows)
assert len(all_scope)==170;write(O/'REMAINING_MATRIX_SCOPE_143.csv',all_scope)
staff=[]
for x in read(V/'STAFF_ADAPTIVE_CHARGE_143.csv'):
 z=actual(x['scenario_id']);st='NOT_ATTEMPTED' if not z else z['status'];detail='No current scenario execution' if not z else z['detail'];fields={}
 if z:
  for field in ('charge_at_legal_fire_request17','stream_start17','stream_residual17','stream_consumed17','stream_charge_final17','first_stream_charge17','blast_updates17','blast_emissions17','initial_goal16','selected_goal','maximum_observed_charge16','native_transition_charge16','native_consumed_charge16','forecast_calls16','initial_peril','peril','ack','shots','native_context','exact_terminal'):fields[field]=(re.search(r'(?:^|; )'+field+r'=([^;]+)',detail) or ['', 'NOT_OBSERVED'])[1]
  if 'full_charge_high_value' in x['scenario_id'] and st=='FAIL':detail+='; raw full-charge acceptance FAIL retained'
 staff.append({**meta,'template':x['template'],'scenario':x['scenario'],'scenario_id':x['scenario_id'],'B16_status':x['status'],'status':st,'raw_status':z['status'] if z else 'NOT_ATTEMPTED','detail':detail,**fields,'evidence':'direct_b17/'+z['stdout'] if z else ''})
# Preserve actual forecast evaluation and native emission observations independently.
for row in staff:
 if not row['evidence']:continue
 raw=(O/row['evidence']).read_text().splitlines();row['native_forecast_evidence']=' | '.join(l for l in raw if l.startswith(('NATIVE_FORECAST_SETUP16','NATIVE_FORECAST_CALLS16')))
 row['actual_engine_damage']='UNOBSERVED'
 row['charge_at_legal_fire_request']=row.get('charge_at_legal_fire_request17','NOT_SEPARATELY_CAPTURED')
 records=row['native_forecast_evidence'];selected=re.findall(r':selected=([^:; ,]+):([^:; ,]+)',records)
 row['forecast_provenance']=' | '.join(m+':'+f for m,f in selected) or 'NOT_OBSERVED'
 row['decision_provenance']='FORECAST_FULL' if ('secondary','1') in selected and row.get('selected_goal')=='1' else 'FORECAST_PRIMARY' if any(m=='primary' for m,f in selected) and row['scenario']=='primary_sufficient' else 'FORECAST_NO_VALID_PLAN; TACTICAL_FALLBACK' if selected and all(m=='nil' for m,f in selected) else 'FORECAST_PARTIAL' if selected and all(m=='secondary' and f not in ('1','nil') for m,f in selected) else 'FORECAST_AND_TACTICAL_SEQUENCE_REVIEW_RAW' if selected else 'TACTICAL_OR_NO_FORECAST_OBSERVED'
 row['resource_cost_observed']=float(row['peril'])-float(row['initial_peril']) if row.get('peril','').replace('.','',1).isdigit() and row.get('initial_peril','').replace('.','',1).isdigit() else 'NOT_OBSERVED'
 if 'full_charge_high_value' in row['scenario_id']:
  family=row['template'].split('_')[1];grid=[]
  for pth in sorted((O/'staff_grid17').glob('b17_'+family+'_*.stdout.txt')):
   for line in pth.read_text().splitlines():
    if line.startswith('CONTROLLER|') and '|adaptive_full_charge_high_value|' in line:
     parts=line.split('|',4);grid.append(pth.name+' '+parts[3]+' '+ '; '.join(x for x in parts[4].split('; ') if x.startswith(('initial_goal16=','selected_goal=','native_transition_charge16=','native_consumed_charge16=','exact_terminal='))))
  row['controlled_health_grid_observations']=' | '.join(grid)
 row['native_fully_charged_state']='OBSERVED_CONTROLLED' if row.get('native_transition_charge16')=='1' and (row.get('native_consumed_charge16')=='1' or row.get('stream_start17')=='1' and row.get('stream_consumed17')=='0.48' and row.get('stream_residual17')=='0.52' and row.get('stream_charge_final17')=='0') else 'NOT_ESTABLISHED'
write(O/'STAFF_ADAPTIVE_CHARGE_143.csv',staff)
trig=[{**meta,'template':x['scenario_id'].split('__')[0],'scenario_id':x['scenario_id'],'status':x['status'],'B16_status':am[key(x)]['status'],'detail':x['detail'],'evidence':'direct_b17/'+x['stdout']} for x in b if 'charged_physical_' in x['scenario_id']];write(O/'RANGED_MANUAL_INPUT_OWNERSHIP_143.csv',trig)
fg=[]
for x in read(V/'FG_LIFECYCLE_143.csv'):
 r=dict(x);z=actual(x.get('ability',''))
 if x.get('row_kind')=='COORDINATOR_INPUT_CONTRACT_ONLY' and z:
  r.update(result=z['status'],evidence='direct_b17/'+z['stdout'],blocker=z['detail'])
 else:r.update(result='NOT_ATTEMPTED',evidence='',blocker='Full native route not implemented in B17')
 fg.append(r)
write(O/'FG_LIFECYCLE_143.csv',fg)
def modes(rows,d):
 out=[]
 for x in rows:
  if x['status']!='PASS' or x['group']=='core':continue
  q=re.search(r'(?:^|; )native_shot_identities=([^;]+)',x['detail']);s=x['detail']
  if not q or not ('terminal=true' in s or 'terminal=none' in s):continue
  for ev in q[1].split('~'):
   parts=ev.split(',');
   if len(parts)!=9:continue
   action,index,identity,family,cadence,special,start,context,base=parts;flat=index=='UNKNOWN' and family=='chain-lightning' and all(re.search(r'(?:^|; )'+k+r'=[1-9][0-9]*(?:;|$)',s) for k in ('chain_root_observations','chain_jump_steps','chain_attack_dispatches','ack'))
   try:ok=(flat or index.isdigit() and int(index)>0) and math.isfinite(float(start)) and int(context)>0
   except ValueError:ok=False
   if not ok or base!='true' or any(v in ('','nil') for v in (identity,family,cadence)):continue
   out.append({**{k:x[k] for k in ('role','build','source_sha256','harness_sha256','run_id')},'template':x['scenario_id'].split('__')[0],'scenario_id':x['scenario_id'],'action':action,'index':index,'configuration_identity':identity,'family':family,'cadence':cadence,'special':special,'start_t':start,'context':context,'terminal':'OBSERVED_CONTROLLED','evidence':d+'/'+x['stdout']})
 return out
m1=modes(a,'direct_b16');m2=modes(b,'direct_b17');modekey=lambda x:tuple(x[k] for k in ('template','action','configuration_identity','family','cadence'));s1={modekey(x) for x in m1};s2={modekey(x) for x in m2};write(O/'NATIVE_FIRE_MODE_MATRIX_143.csv',m1+m2)
# Actual helper audit, no source-only pseudo-execution.
aud=[]
for d,rows in [('direct_b16',a),('direct_b17',b)]:
 for x in rows:
  for l in (O/d/x['stdout']).read_text().splitlines():
   if l.startswith('NATIVE_AUDIT|'):
    _,case,helper,calls,errors,reasons=l.split('|',5);aud.append(dict(role=x['role'],run_id=x['run_id'],scenario_id=x['scenario_id'],case=case,helper=helper,calls=int(calls),errors=int(errors),reasons=reasons,evidence=d+'/'+x['stdout']))
write(O/'NATIVE_HELPER_AUDIT_143.csv',aud)
# Benchmarks and explicit work equivalence, unchanged 3ms deadline.
bench=[];bo=O/'benchmarks17';metrics=lambda s:dict(re.findall(r'(\w+)=([\d.]+)',s))
for p in sorted(list((bo/'benchmarks').glob('pair_??.csv'))+list((bo/'scope').glob('scope_pair_??.csv'))):
 for x in read(p):
  assert (bo/x['stdout']).is_file();assert x['archive_sha256']==(parent if x['role']=='CURRENT_143_B16' else ci['archive_sha256']);assert any(l==x['scenario_id']+'|'+x['status']+'|'+x['detail'] for l in (bo/x['stdout']).read_text().splitlines());bench.append(x)
write(O/'DIRECT_BENCHMARK_MEASUREMENTS_143.csv',bench)
perf=[];expected=json.loads((H/'benchmark_inventory143.json').read_text())['categories'];badwork=[]
for category in expected:
 k=(category['suite'],category['scenario_id']);xs=[x for x in bench if (x['suite'],x['scenario_id'])==k];p={**meta,'suite':k[0],'scenario_id':k[1],'measurements':len(xs)};g=[[x for x in xs if x['role']==r] for r in ('CURRENT_143_B16','CANDIDATE_143_B17')];g=[sorted(v,key=lambda x:int(x['pair'])) for v in g]
 good=all(len(v)==5 and {int(x['pair']) for x in v}==set(range(1,6)) and all(x['status']=='PASS' and x['iterations'] and x['cpu_s'] for x in v) for v in g)
 same=good and all(x['iterations']==y['iterations'] and x['verified']==y['verified'] and x['harness_sha256']==y['harness_sha256'] for x,y in zip(*g))
 if k[1]!='bench_full_core_input' and any(x['verified'] and int(x['verified'])<int(x['iterations']) for x in xs):same=False
 if k[1] in ('full_melee_camera_callback','full_ranged_camera_callback'):
  sig=lambda x:tuple(metrics(x['detail']).get(v,'') for v in ('rays','candidate_queries','moved','front_handoff','cache_reuse','callbacks','native_actions','native_shots','completed_windows','terminals'))
  same=same and all(sig(x)==sig(y) for x,y in zip(*g)) and all('full_core_handoff=PASS_CONTROLLED_SINGLE_TEMPLATE' in x['detail'] for x in xs)
 p['status']='PASS_MEASUREMENT' if same else 'PARTIAL_WORK_MISMATCH' if good else 'PARTIAL_INCOMPLETE_PAIRS'
 if not same:badwork.append(k[1])
 for tag,v in zip(('B16','B17'),g):
  for f in ('iterations','verified','cpu_s','run_id'):p[tag+'_'+f]=';'.join(x[f] for x in v)
  for f in ('budget_stops','native_rejections','missing_plans','cache_reuse','native_helper_work','calls','snapshot_preparation','key_construction','allocations','cache_hits'):p[tag+'_'+f]=';'.join(metrics(x['detail']).get(f,'NOT_INSTRUMENTED') for x in v)
  if good:
   p[tag+'_median_cpu_ms']=statistics.median(float(x['cpu_s'])*1000 for x in v)
   p[tag+'_cpu_per_attempt_ms']=';'.join(str(1000*float(x['cpu_s'])/int(x['iterations'])) if int(x['iterations'])>0 else 'UNOBSERVED' for x in v)
   p[tag+'_cpu_per_verified_operation_ms']=';'.join(str(1000*float(x['cpu_s'])/int(x['verified'])) if x.get('verified') and int(x['verified'])>0 else 'UNOBSERVED' for x in v)

 perf.append(p)
write(O/'PERFORMANCE_143.csv',perf);write(O/'CACHE_PERFORMANCE_143.csv',[p for p in perf if any(k in p['scenario_id'] for k in ('cache','update_plan','defense_key','state_key','planning_defense','geometry_rebind','moveset_signature','runtime_special'))])
eq=[x for p in sorted((bo/'equal_work').glob('round_??.csv')) for x in read(p)]
for x in eq:
 assert x['archive_sha256']==(parent if x['role']==roles[0] else ci['archive_sha256']);lines=(bo/x['stdout']).read_text().splitlines();assert x['scenario_id']+'|'+x['status']+'|'+x['detail'] in lines and x['clock_mode'] in lines
write(O/'CONTROLLED_EQUAL_WORK_143.csv',eq)
for n in ('HOT_PATH_PROFILE_143.csv','HOT_PATH_PROFILE_RUNS_143.csv'):
 if (O/'profile17'/n).is_file():
  px=read(O/'profile17'/n)
  for x in px:
   x['evidence']='profile17/'+Path(x['evidence']).name
   assert (O/x['evidence']).is_file()
   assert sha((O/x['evidence']).read_bytes())==x.get('stdout_sha256',x.get('sha256'))
  write(O/n,px)
# Preserve the actual failed interim regression and identity, without packaging the aborted installer.
abort=O/'interim_fixture_regression';abort.mkdir(exist_ok=True)
for d in ('direct_b16_interim','direct_b17_interim'):
 if (R/d).exists():
  for p in (R/d/'logs').glob('*forcesword_2h*special_activation*'):shutil.copy2(p,abort/(d+'__'+p.name))
  for p in (R/d/'logs').glob('*forcesword_2h*powered_lane*'):shutil.copy2(p,abort/(d+'__'+p.name))
(abort/'SCOPE.md').write_text('Aborted interim harness selected a resource-backed throw route for forcesword. Final harness narrows the class by actual action kind. Both builds re-executed.\n')
# Existing report scenario lineage; no old unexecuted marker promoted.
for n in ['FINAL_INPUT_ADMISSION_143.csv','RANGED_NATIVE_CADENCE_143.csv','RANGED_FULL_AUTO_LIFECYCLE_143.csv','CAMERA_OWNER_LIFECYCLE_143.csv','TARGET_HANDOFF_143.csv','MELEE_360_INTEGRATION_143.csv','RANGED_360_INTEGRATION_143.csv','SPECIAL_NATIVE_LIFECYCLE_143.csv','SPECIAL_VALUE_LEDGER_143.csv','FINISH_SWEEP_INTEGRATION_143.csv','DODGE_OWNER_143.csv','LEGACY_REGRESSION_143.csv']:
 rr=[]
 for x in read(V/n):
  z=actual(x.get('scenario_id',''));rr.append({**meta,'scenario_id':x.get('scenario_id',''),'template':x.get('template',''),'B16_execution_status':x.get('B16_execution_status',x.get('status','')),'B17_execution_status':z['status'] if z else 'NOT_ATTEMPTED','detail':z['detail'] if z else 'No matching fresh execution; prior scope marker retained in B16_reference','evidence':'direct_b17/'+z['stdout'] if z else ''})
 if n=='FINAL_INPUT_ADMISSION_143.csv':
  for z in new:
   if 'offensive_wait16' in z['scenario_id']:rr.append({**meta,'scenario_id':z['scenario_id'],'template':z['scenario_id'].removeprefix('native_matrix_melee_').removesuffix('_offensive_wait16'),'B16_execution_status':am[key(z)]['status'],'B17_execution_status':z['status'],'detail':z['detail'],'evidence':'direct_b17/'+z['stdout']})
 if n in ('RANGED_NATIVE_CADENCE_143.csv','RANGED_FULL_AUTO_LIFECYCLE_143.csv','SPECIAL_NATIVE_LIFECYCLE_143.csv','FINAL_INPUT_ADMISSION_143.csv'):
  already={r['scenario_id'] for r in rr}
  for z in b:
   sid=z['scenario_id'];add=(n=='SPECIAL_NATIVE_LIFECYCLE_143.csv' and sid.startswith('native_matrix_melee_') and sid.endswith(('_special_activation','_powered_lane')) and om.get(key(z),{}).get('status')=='NOT_VERIFIED' and z['status']=='PASS') or (n=='RANGED_NATIVE_CADENCE_143.csv' and ('adaptive_primary_sufficient' in sid or 'adaptive_full_charge_high_value' in sid)) or (n=='RANGED_FULL_AUTO_LIFECYCLE_143.csv' and sid=='forcestaff_p2_m1__specialized_adaptive_full_charge_high_value') or (n=='FINAL_INPUT_ADMISSION_143.csv' and ('charged_physical_' in sid or 'active_trigger_disable17' in sid))
   if add and sid not in already:rr.append({**meta,'scenario_id':sid,'template':sid.split('__')[0],'B16_execution_status':om.get(key(z),{}).get('status','NOT_ATTEMPTED'),'B17_execution_status':z['status'],'detail':z['detail'],'evidence':'direct_b17/'+z['stdout']})
 write(O/n,rr)
smm=[]
for d,role in [('b16',roles[0]),('b17',roles[1])]:
 p=O/'supplemental17'/d/'smm.stdout.txt'
 if p.exists():
  for l in p.read_text().splitlines():
   if l.startswith('SMM_TEST|'):
    _,case,status,detail=l.split('|',3);smm.append(dict(role=role,scenario_id=case,status=status,detail=detail,evidence='supplemental17/'+d+'/smm.stdout.txt'))
write(O/'SMM_STAGE_TEST_SUMMARY_143.csv',smm);smmp=sum(x['role']==roles[1] and x['status']=='PASS' for x in smm)
det=read(O/'supplemental17/DETERMINISTIC_HARNESS_143.csv');write(O/'DETERMINISTIC_HARNESS_143.csv',det);detp=sum(x['role']==roles[1] and x['status']=='PASS' for x in det)
# Fresh direct diff, including harness and metadata (not counted as production).
patch=[];hr=[]
oldh=V/'harness'
for rel in sorted(fset(oldh)|fset(H)):
 if '__pycache__' in rel or rel.endswith('.pyc') or rel.startswith('B14_'):continue
 x=oldh/rel;y=H/rel
 if x.is_file() and y.is_file() and sha(x.read_bytes())==sha(y.read_bytes()):continue
 if Path(rel).suffix not in ('.lua','.py','.c','.json','.md','.sh'):continue
 try:d=list(difflib.unified_diff(x.read_text().splitlines(True) if x.exists() else [],y.read_text().splitlines(True) if y.exists() else [],fromfile='B16/'+rel,tofile='B17/'+rel))
 except UnicodeDecodeError:continue
 patch+=d;hr.append(dict(path=rel,added=sum(s.startswith('+') and not s.startswith('+++') for s in d),removed=sum(s.startswith('-') and not s.startswith('---') for s in d)))
(O/'HARNESS_143.patch').write_text(''.join(patch));write(O/'HARNESS_DIFF_143.csv',hr)
changes=[]
for p in sorted(fset(B)|fset(C)):
 x=B/p;y=C/p;h1=sha(x.read_bytes()) if x.exists() else '';h2=sha(y.read_bytes()) if y.exists() else ''
 if h1!=h2:changes.append(dict(path=p,B16_sha256=h1,B17_sha256=h2,classification='PRODUCTION' if p in {q['path'] for q in ci['production']} else 'METADATA'))
write(O/'INSTALL_DIFF_143.csv',changes)
write(O/'ROOT_CAUSE_FIXES_143.csv',[
 dict(requirement='Voidblast native marker',status='EXECUTED_PASS_CONTROLLED',root_cause='Native ballistic module updates position without position_valid',fix='Shared fresh exact-context marker observation; geometry checks remain',evidence='STAFF_ADAPTIVE_CHARGE_143.csv'),
 dict(requirement='Voidblast full charge',status='EXECUTED_PASS_CONTROLLED',root_cause='Existing 2.65s ceiling shorter than native full charge',fix='Bounded 3.8s allowance for actual full goal and measured progression; existing native safety preserved',evidence='STAFF_ADAPTIVE_CHARGE_143.csv'),
 dict(requirement='Inferno full charge',status='EXECUTED_PASS_CONTROLLED',root_cause='B16 337.5 HP conditional native forecast could not find a qualifying plan; fallback was not a forecast decision',fix='Actual 135 HP native breed context and stream consumption/residual/terminal observer',evidence='STAFF_ADAPTIVE_CHARGE_143.csv'),
 dict(requirement='Native melee specials',status='EXECUTED_AND_SOURCE_PROOF',root_cause='Transient sweep and resource-backed direct specials were missing from fixture',fix='Actual native sweep, shout and projectile scheduler; conservative separate powered lane proof',evidence='MELEE_ALL_WEAPON_MATRIX_143.csv; proof17/NATIVE_BRANCH_SCOPE_143.csv')])
openissues=[('Staff remaining adaptive','PARTIAL','Unimplemented categories and attempted failures are distinguished in STAFF_ADAPTIVE_CHARGE_143.csv; full repeated-cycle and manual/rejection coverage incomplete'),('F/G committed tracking','NOT_ATTEMPTED','No B17 F/G production correction or full native route execution; four B16 controlled cancellation contracts are regression only'),('Melee full input matrix','PARTIAL','Existing 71 offensive-wait cases; remaining revised per-template press/hold/release coverage incomplete'),('Ranged full input arbitration','PARTIAL','Staff conflict tests; no generic conditional auto ownership or immediate manual fallback implementation'),('Melee matrix','PARTIAL' if any(r['scope']=='MELEE' for r in pending) else 'RESOLVED',str(sum(r['scope']=='MELEE' for r in pending))+' unresolved exact fields; automatic high-value special separate'),('Ranged matrix','PARTIAL',str(sum(r['scope']=='RANGED' for r in pending))+' unresolved exact fields'),('Camera','PARTIAL','Six missing full native handoff cases not implemented'),('Guard special','PARTIAL','Automatic high-value special missing actual native resource/value fixture'),('Finish and dodge','PARTIAL','Remaining cross-owner scopes not executed'),('Benchmarks','PARTIAL','See current measurements and workload comparison'),('Hot path profiling','PARTIAL','Remaining requested branch coverage incomplete'),('SmartMatchmaking mappings','NOT_VERIFIED','No new verified Dark Communion or Spillway numbered-route evidence')]
write(O/'OPEN_ISSUES_143.csv',[{**meta,'requirement':a,'status':b,'blocker':c} for a,b,c in openissues])
# Gate preserves the 19-position denominator. Updated contract is not certified solely from historical acceptance.
cc=collections.Counter(x['status'] for x in canonical);rc=collections.Counter(x['status'] for x in b);sc=collections.Counter(x['status'] for x in staff);tr=collections.Counter(x['status'] for x in trig);prevfail=[x for x in canonical if x['B16_status']=='FAIL'];prevnv=[x for x in canonical if x['B16_status']=='NOT_VERIFIED'];newnv=[x for x in prevnv if key(x) not in {key(y) for y in prev49}];fgnew=[x for x in b if x['scenario_id'].startswith('fg16_')];wait=[x for x in b if 'offensive_wait16' in x['scenario_id']];benchgood=sum(x['status']=='PASS_MEASUREMENT' for x in perf);profile_runs=read(O/'HOT_PATH_PROFILE_RUNS_143.csv');profilepass=sum(x['status']=='PASS' for x in profile_runs)
def scoped(pred):
 ids=[k for k,x in om.items() if x['status']=='PASS' and pred(x['scenario_id'])]
 return ('PASS' if ids and all(bm.get(k,{}).get('status')=='PASS' for k in ids) else 'PARTIAL',f'{sum(bm.get(k,{}).get("status")=="PASS" for k in ids)}/{len(ids)} independently identified prior scope cases freshly executed')
passed={'integrity_and_lua54':('PASS','Exact final archive; 1150 manifest entries; '+(R/'syntax17.log').read_text().strip()),'actual_production_diff':('PASS',f"{len(ci['production'])} functional files; exact final diff"),'no_new_regression':('PASS' if preserved==3379 else 'FAIL',f'{preserved}/3379 prior PASS re-executed'),'determinism':('PASS' if detp==7 else 'PARTIAL',f'{detp}/7 current variants'),'melee_local_360':scoped(lambda id:id.startswith('melee_full_native_camera_') and not any(w in id for w in ('defense_owner','native_generation','weapon_switch'))),'ranged_local_360':scoped(lambda id:id.startswith('ranged_full_native_camera_') and not any(w in id for w in ('defense_owner','native_generation','weapon_switch'))),'common_target_owner':scoped(lambda id:id.startswith('common_target_owner_') or 'common_owner' in id),'continuous_melee_terminal':scoped(lambda id:id.startswith('native_matrix_melee_') and any(w in id for w in ('continuous','natural_completion'))),'cache_and_budget_full_scope':scoped(lambda id:id.startswith(('real_cache_','real_planner_','real_update_preparation_budget','real_fallback_search_budget'))),'ranged_confirmed_auto_primary_conflict':scoped(lambda id:'__responsive_initial_conflict' in id or '__specialized_initial_conflict' in id)}
def exact_scope(names,suite):
 keys=[(suite,x) for x in names];assert len(keys)==len(set(keys))
 passed=sum(bm.get(k,{}).get('status')=='PASS' for k in keys)
 return ('PASS' if passed==len(keys) and keys else 'PARTIAL',f'{passed}/{len(keys)} exact required native cases freshly executed')
owner_names=['melee_nearer_target_during_commitment','melee_bounded_candidate_pool_keeps_exact_owner','ranged_full_native_camera_60_135','common_target_owner_exact_generation','common_target_owner_precommit_retarget','common_target_owner_committed_retention','common_target_owner_native_terminal','common_target_owner_manual_yield','common_target_owner_geometry_rejection']
melee_templates=sorted({x['template'] for x in read(V/'MELEE_ALL_WEAPON_MATRIX_143.csv')})
terminal_names=[f'native_matrix_melee_{t}_{b}' for t in melee_templates for b in ('continuous','natural_completion')]+['real_planner_long_fixed_timeline','real_defense_preemption_witness_310','real_defense_preemption_witness_520','real_terminal_native_rejection','real_terminal_manual_interruption']
cache_names=['real_update_preparation_budget','real_planner_negative_cache_invalidation','real_planner_positive_cache_invalidation','real_planner_current_context_changed','real_cache_generation_clock_positive','real_cache_generation_clock_negative','real_cache_generation_simulation_positive','real_cache_generation_simulation_negative']+[f'real_cache_invalidation_{x}' for x in ('target','target_death','secondary_candidate','owner','weapon','slot','native_action','context','resource','geometry','defense','defense_witness','epoch','commitment')]
passed.update(common_target_owner=exact_scope(owner_names,'test_production143.lua'),continuous_melee_terminal=exact_scope(terminal_names,'test143.lua'),cache_and_budget_full_scope=exact_scope(cache_names,'test143.lua'),ranged_confirmed_auto_primary_conflict=exact_scope(['ranged_controller_confirmed_auto_primary_conflict'],'test_production143.lua'),melee_local_360=scoped(lambda id:id.startswith('melee_azimuth_')),ranged_local_360=scoped(lambda id:id.startswith('ranged_sensor_azimuth_')))
passed['native_melee_matrix']=('PASS' if sum(mat['MELEE'].values())==1846 and not mat['MELEE'].get('NOT_VERIFIED') and not mat['MELEE'].get('FAIL') else 'PARTIAL',str(dict(mat['MELEE'])))
passed['native_ranged_matrix']=('PASS' if sum(mat['RANGED'].values())==1560 and not mat['RANGED'].get('NOT_VERIFIED') and not mat['RANGED'].get('FAIL') else 'PARTIAL',str(dict(mat['RANGED'])))
passed['melee_competing_primary_admission']=('PARTIAL',f'{sum(x["status"]=="PASS" for x in wait)}/71 offensive-wait regression; updated full input matrix incomplete')
passed['complete_360_camera_native_handoff']=('PARTIAL','Six named missing full native camera handoff cases remain')
passed['ranged_initial_primary_and_all_other_modes']=('PARTIAL','Generic input arbitration and fallback not implemented; Staff partial scope executed')
passed['guard_and_special_full_lifecycle']=('PARTIAL','Automatic high-value special remains unresolved')
gate=[]
for x in read(V/'RELEASE_GATE_143.csv'):
 k=x['requirement'];st,ev=passed.get(k,('NOT RUN' if x['required_offline']!='True' else 'PARTIAL','No complete fresh qualifying evidence'))
 if k in ('paired_existing_benchmarks','all_requested_benchmarks'):st='PARTIAL';ev=f'{len(bench)}/340 direct measurements; {benchgood}/34 comparable; {len(eq)} controlled equal-work measurements; full branch profiling incomplete'
 if k=='all_executed_candidate_cases':st='PARTIAL';ev=f'Raw {dict(rc)}; canonical {dict(cc)}; remaining actual native route scope incomplete'
 gate.append({**meta,'requirement':k,'B16_status':x['status'],'status':st,'required_offline':x['required_offline'],'evidence':ev,'remaining_blocker':'' if st=='PASS' else ev})
write(O/'RELEASE_GATE_143.csv',gate);den=sum(x['required_offline']=='True' for x in gate);gp=sum(x['required_offline']=='True' and x['status']=='PASS' for x in gate);assert den==19
# Report exact counts, preserving controlled versus full-lifecycle boundaries.
replays=sum(x['role']==roles[1] and x['status']=='PASS' and x['scenario_id'].startswith(('trace_','party_trace_')) for x in smm)
summary=dict(build=ci['build'],B16_archive_sha256=parent,B16_validation_sha256=valparent,B17_archive_sha256=ci['archive_sha256'],source_sha256=ci['source_sha256'],common_harness_sha256=hfp,B16_run_id=ma['run_id'],B17_run_id=mb['run_id'],raw_executions_per_role=len(a),B16_raw_counts=dict(collections.Counter(x['status'] for x in a)),B17_raw_counts=dict(rc),canonical_counts=dict(cc),source_only_rows=sum(x['raw_status']=='SOURCE_ONLY' for x in canonical),previous_PASS_preserved=preserved,previous_PASS_required=3379,previous_49_resolved=sum(x['status']=='PASS' for x in prev49),B16_1_FAIL_resolved=sum(x['status']=='PASS' for x in prevfail),B16_other_NV_PASS_resolved=sum(x['status']=='PASS' for x in newnv),new_cases=dict(collections.Counter(x['status'] for x in new)),previous_canonical_execution_PASS_resolved=sum(x['B16_status'] in ('FAIL','NOT_VERIFIED') and x['status']=='PASS' for x in canonical),previous_canonical_source_absence_resolved=sum(x['B16_status']=='NOT_VERIFIED' and x['status']=='NOT_APPLICABLE' for x in canonical),production_files_changed=len(ci['production']),production_lines_added=sum(x['added'] for x in ci['production']),production_lines_removed=sum(x['removed'] for x in ci['production']),staff_adaptive=dict(sc),staff_full_charge_pass=sum(x['status']=='PASS' and 'full_charge_high_value' in x['scenario_id'] for x in staff),staff_lmb_conflict=dict(tr),fg_inventory_rows=56,fg_full_route_executions=0,fg_contract_pass=sum(x['status']=='PASS' for x in fgnew),melee_offensive_wait_pass=sum(x['status']=='PASS' for x in wait),matrix_counts={k:dict(v) for k,v in mat.items()},previous_170_fields_resolved=170-len(pending),previous_15_melee_fields_resolved=15-sum(r['scope']=='MELEE' for r in pending),previous_155_ranged_fields_resolved=155-sum(r['scope']=='RANGED' for r in pending),previous_54_canonical_resolved=sum(x['B16_status'] in ('FAIL','NOT_VERIFIED') and x['status'] in ('PASS','NOT_APPLICABLE') for x in canonical),native_mode_identities=len(s2),previous_native_mode_identities_preserved=len({modekey(x) for x in read(V/'NATIVE_FIRE_MODE_MATRIX_143.csv') if x['role']=='CANDIDATE_143_B16'} & s2),source_absence_proofs=len(proof),direct_benchmarks=len(bench),direct_comparable=benchgood,direct_mismatches=badwork,controlled_equal_work=len(eq),profile_runs_pass=profilepass,profile_runs_total=len(profile_runs),full_hot_path_profiling='INCOMPLETE',smartmatchmaking_pass=smmp,historical_replay_pass=replays,determinism_pass=detp,native_helper_calls=sum(x['calls'] for x in aud if x['role']==roles[1]),native_helper_exceptions=sum(x['errors'] for x in aud if x['role']==roles[1]),required_gate=f'{gp}/{den}',release_gate='NOT APPROVED',release_gate_exit=1)
summary.update(camera_gate=f'{sum(x['status']=='PASS' and 'full_native_camera' in x['scenario_id'] for x in b)}/242',guard_special_gate='86/87 (prior scope re-executed; special_native_high_value NOT_VERIFIED)',full_melee_lifecycle_mk=str(71-len({r['template'] for r in pending if r['scope']=='MELEE'}))+'/71',full_ordinary_ranged_lifecycle_mk='NOT_VERIFIED_COMPLETE',common_target_owner=passed['common_target_owner'][1],continuous_terminal=passed['continuous_melee_terminal'][1],cache_budget=passed['cache_and_budget_full_scope'][1],melee_primary_updated_contract='PARTIAL: 71/71 offensive wait, remaining per-template input matrix incomplete',finish_lifecycle='PARTIAL',dodge_lifecycle='PARTIAL',melee_trigger_priority='PARTIAL',ranged_trigger_priority='PARTIAL: Staff conflict cases executed; generic arbitration not implemented',ranged_manual_fallback='NOT_VERIFIED_UPDATED_CONTRACT',previous_9_open_gate_items_completed=sum(x['B16_status']!='PASS' and x['status']=='PASS' and x['required_offline']=='True' for x in gate),previous_9_open_gate_items_partial=sum(x['B16_status']!='PASS' and x['status']=='PARTIAL' and x['required_offline']=='True' for x in gate),previous_9_open_gate_items_not_attempted=sum(x['B16_status']!='PASS' and x['status']=='NOT RUN' and x['required_offline']=='True' for x in gate),previous_adaptive_cases_resolved=sum(x['B16_status']!='PASS' and x['status']=='PASS' for x in staff),new_regressions=3379-preserved,measurement_note='Benchmarks executed after direct regression and before supplemental determinism/profiling. Equal-work clock is not production deadline behavior.')
(O/'RUN_METADATA_143.json').write_text(json.dumps(summary,indent=2));(O/'STATUS.md').write_text('# B17 - PARTIAL / NOT RELEASE APPROVED\n\nActual final-byte B16/B17 direct comparison. Full release not achieved.\n\n```json\n'+json.dumps(summary,indent=2)+'\n```\n\nNo actual engine damage/hit is asserted. F/G controlled contract cases do not establish native release. Voidblast native marker/timeout corrected. Inferno conditional full-charge forecast and stream accounting tested. No B17 F/G or generic ranged arbitration change. All unresolved offline scopes remain explicitly open.\n')
(O/'RUN_OFFLINE.md').write_text('# Offline reproduction\n\nUse the pinned B16 and B17 installer archives and native 1.13.4 ZIP. Extract each separately. Compile harness/lua_runner.c with cc -O2 and liblua5.4.so.0. Use harness/run_direct_b17.py --root <extracted installer> --native <native source root> --launcher <compiled launcher> --role CURRENT_143_B16 or CANDIDATE_143_B17 --out <new output directory> --jobs 2. Run the same harness for both roles. See bench17_run.sh and supplemental17_run.py for actual additional execution commands; adapt absolute working directory paths before running.\n\nThis package is not a full release. Raw statuses are independent of verified source absence and full native route acceptance.\n')
(O/'LIVE_TEST_PLAN.md').write_text('# LIVE remains unexecuted\n\nOffline evidence does not establish server projectile spawn, actual hits/damage, real game FPS, or full F/G route timing. Complete unresolved offline fixtures first. Do not treat this partial candidate as approved.\n')
write(O/'REPORT_COVERAGE_COUNTS_143.csv',[dict(report=p.name,rows=len(read(p))) for p in sorted(O.glob('*.csv')) if p.name!='REPORT_COVERAGE_COUNTS_143.csv'])
# Verify tested installer byte identity before packaging.
installer=Path(ci['path']);assert sha(installer.read_bytes())==ci['archive_sha256'];assert sha((D/'MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT68.1_R9_SMM_143_FIX_B16_FULL_INSTALL.zip').read_bytes())==parent;assert sha((D/'SmartFamily_NEXT68.1_R9_SMM_143_FIX_B16_VALIDATION.zip').read_bytes())==valparent
with zipfile.ZipFile(installer) as z:
 names=z.namelist();assert len(names)==len(set(names)) and z.testzip() is None
 for n in names:
  if not n.endswith('/'):
   rel=n.split('/',1)[1];assert (C/rel).is_file() and sha(z.read(n))==sha((C/rel).read_bytes()),n
# Recompute install manifest and normalized source fingerprint from final tested files.
manifest_path='chatgpt-readme-first/MANIFEST_SHA256.txt'
actual_files=fset(C)-{manifest_path};entries=[line.split('  ',1) for line in (C/manifest_path).read_text().splitlines()];assert len(entries)==ci['files']==1150 and {rel for h,rel in entries}==actual_files and all(sha((C/rel).read_bytes())==h for h,rel in entries)
source_lines=[]
for rel in sorted(actual_files):
 if not rel.startswith('mods/'):continue
 data=(C/rel).read_bytes()
 if rel.endswith('/BetterInventory.lua'):
  lines=data.splitlines(keepends=True);assert b'NEXT68.1_SOURCE_ID' in lines[1];data=b''.join(lines[:1]+lines[2:])
 source_lines.append(f'{sha(data)}  {rel}\n')
assert sha(''.join(source_lines).encode())==ci['source_sha256']
# Manifest all actual bytes; verify ZIP membership and SHA after write.
files=sorted(p for p in O.rglob('*') if p.is_file() and p.name!='MANIFEST_SHA256.txt');manifest=''.join(f'{sha(p.read_bytes())}  {p.relative_to(O).as_posix()}\n' for p in files);(O/'MANIFEST_SHA256.txt').write_text(manifest);archive=D/(name+'.zip')
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
 for p in files+[O/'MANIFEST_SHA256.txt']:z.write(p,p.relative_to(O).as_posix())
with zipfile.ZipFile(archive) as z:
 assert z.testzip() is None and len(z.namelist())==len(set(z.namelist()))==len(files)+1
 for line in manifest.splitlines():h,n=line.split('  ',1);assert sha(z.read(n))==h,n
print(json.dumps(summary,indent=2));print('VALIDATION_SHA256',sha(archive.read_bytes()),'MANIFEST',len(files),'BYTES',archive.stat().st_size)
