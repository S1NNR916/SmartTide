"""Run additional requested controlled benchmark scopes on all three pinned archives."""
import argparse,csv,json,tempfile,uuid,subprocess,re
from pathlib import Path
import run_offline as R
H=Path(__file__).resolve().parent
p=argparse.ArgumentParser();p.add_argument('--current-b13',required=True,type=Path);p.add_argument('--candidate',required=True,type=Path);p.add_argument('--native',required=True,type=Path);p.add_argument('--out',type=Path,required=True);a=p.parse_args()
roles=json.loads((H/'roles.json').read_text());paths={'CURRENT_143_B13':a.current_b13,'CANDIDATE_143_B15':a.candidate}
assert set(roles)==set(paths),'unexpected comparison role'
scopes=['local_broadphase','candidate_ranking','planning_defense_breakdown','existing_native_auto_hold','manual_conflict_arbitration','native_ranged_readiness','root_candidate_collection','rear_candidate_revalidation','native_shot_observation','runtime_special_state','moveset_signature','defense_key','state_key','geometry_rebind','full_melee_camera_callback','full_ranged_camera_callback']
assert set(scopes)=={x['scenario_id'] for x in json.loads((H/'benchmark_inventory143.json').read_text())['categories'] if x['suite']=='benchmark_scopes143.lua'}
fp=R.sha(R.manifest(H,('benchmark_scopes143.lua','test_production143.lua','test143.lua','real_planner_fixture.lua','native_bootstrap.lua','test_native_ranged143.lua','native_template_registry.lua')).encode());a.out.mkdir(parents=True,exist_ok=True)
with tempfile.TemporaryDirectory() as d:
 root=Path(d);n=R.unpack(a.native,root/'native',R.NATIVE_HASH);install={role:R.unpack(paths[role],root/role,roles[role]['archive_sha256']) for role in paths}
 for role in paths:R.verify_install(install[role],roles[role]['build'],roles[role]['source_sha256'])
 R.LAUNCHER=root/'lua_runner';subprocess.run(['cc','-O2',str(H/'lua_runner.c'),'-Wl,-l:liblua5.4.so.0','-o',str(R.LAUNCHER)],check=True)
 for pair in range(1,6):
  rows=[];rid=uuid.uuid4().hex;log=a.out/f'scope_pair_{pair:02d}_{rid}';log.mkdir()
  for scope in scopes:
   for role in (list(paths) if pair%2 else reversed(paths)):
    rc,out,err=R.invoke(install[role],n,'benchmark_scopes143.lua',scope,timeout=60)
    base=f'{role}__{scope}';(log/(base+'.stdout.txt')).write_text(out);(log/(base+'.stderr.txt')).write_text(err)
    status,detail=R.extract_result(out,scope);status='ERROR' if rc else status
    metrics=dict(re.findall(r'(\w+)=([\d.]+)',detail));rows.append(dict(role=role,**roles[role],harness_sha256=fp,native_sha256=R.NATIVE_HASH,pair=pair,run_id=rid,suite='benchmark_scopes143.lua',scenario_id=scope,status=status,iterations=metrics.get('iterations',''),verified=metrics.get('verified',''),cpu_s=metrics.get('cpu_s',''),max_call_ms=metrics.get('max_call_ms',''),over3_ms='',detail=detail,stdout=(log/(base+'.stdout.txt')).relative_to(a.out.parent).as_posix(),stderr=(log/(base+'.stderr.txt')).relative_to(a.out.parent).as_posix()))
  R.csv_write(a.out/f'scope_pair_{pair:02d}.csv',rows,list(rows[0]));print('SCOPE_PAIR',pair,len(rows),flush=True)
