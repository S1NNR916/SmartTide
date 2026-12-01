"""Run pinned baseline/candidate and interleave benchmark pairs. No game executable."""
import argparse, csv, json, os, re, subprocess, sys, tempfile, uuid, statistics, math
from pathlib import Path
import run_offline as R
H=Path(__file__).resolve().parent

def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--current-b16',required=True,type=Path);p.add_argument('--candidate',required=True,type=Path);p.add_argument('--native',required=True,type=Path);p.add_argument('--out',required=True,type=Path);p.add_argument('--jobs',type=int,default=3);p.add_argument('--bench-pairs',type=int,default=5);p.add_argument('--bench-iterations',type=int,default=140);p.add_argument('--bench-only',action='store_true');p.add_argument('--pair',type=int);p.add_argument('--equal-work-only',action='store_true');a=p.parse_args()
 a.out.mkdir(parents=True,exist_ok=True);roles=json.loads((H/'roles.json').read_text());paths={'CURRENT_143_B16':a.current_b16,'CANDIDATE_143_B17':a.candidate};dirs={'CURRENT_143_B16':'current_b16','CANDIDATE_143_B17':'candidate'}
 assert set(roles)==set(paths),'unexpected comparison role'
 if not a.bench_only and not a.equal_work_only:
  for role in paths:
   cmd=[sys.executable,str(H/'run_offline.py'),'--role',role,'--installer',str(paths[role]),'--native',str(a.native),'--out',str(a.out/dirs[role]),'--fast-launcher','--jobs',str(a.jobs),'--audit','--native-controller','--determinism','--timeout','120']
   rc=subprocess.run(cmd).returncode
   if not (a.out/dirs[role]/'RUN_METADATA_143.json').exists():raise RuntimeError('No verified run metadata: '+role+' rc='+str(rc))
 if a.bench_pairs<1 or a.bench_iterations<1:p.error('Positive benchmark pairs/iterations required')
 bench=a.out/'benchmarks';bench.mkdir(exist_ok=True)
 with tempfile.TemporaryDirectory(prefix='sf143-paired-') as tmp:
  root=Path(tmp);native=R.unpack(a.native,root/'native',R.NATIVE_HASH);install={role:R.unpack(paths[role],root/role,roles[role]['archive_sha256']) for role in paths}
  for role in paths:R.verify_install(install[role],roles[role]['build'],roles[role]['source_sha256'])
  R.LAUNCHER=root/'lua_runner';subprocess.run(['cc','-O2',str(H/'lua_runner.c'),'-Wl,-l:liblua5.4.so.0','-o',str(R.LAUNCHER)],check=True)
  if a.equal_work_only:
   eq=a.out/'equal_work';eq.mkdir(exist_ok=True)
   eqfp=R.sha(R.manifest(H,(*R.HARNESS_FILES,'benchmark_scopes143.lua')).encode())
   cases=('bench_full_build_plan','bench_full_special_build_plan','bench_full_update_plan','bench_native_decision_plan')
   for pair in range(1,6):
    rid=uuid.uuid4().hex;log=eq/f'round_{pair:02d}_{rid}';log.mkdir();rows=[]
    for case in cases:
     for role in (list(paths) if pair%2 else reversed(paths)):
      rc,stdout,stderr=R.invoke(install[role],native,'benchmark_scopes143.lua','__equal_work__',case,timeout=60,extra={'BENCH_ITERATIONS':str(a.bench_iterations)})
      base=f'{role}__{case}';(log/(base+'.stdout.txt')).write_text(stdout);(log/(base+'.stderr.txt')).write_text(stderr)
      status,detail=R.extract_result(stdout,case);marker=[x for x in stdout.splitlines() if x.startswith('CONTROLLED_EQUAL_WORK|'+case+'|')]
      if rc or len(marker)!=1:status='ERROR'
      metrics=dict(re.findall(r'(\w+)=([\d.]+)',detail));rows.append(dict(role=role,**roles[role],harness_sha256=eqfp,native_sha256=R.NATIVE_HASH,pair=pair,run_id=rid,suite='benchmark_scopes143.lua',scenario_id=case,status=status,attempted=metrics.get('iterations',''),verified=metrics.get('verified',''),cpu_s=metrics.get('cpu_s',''),budget_stops=metrics.get('budget_stops','UNOBSERVED'),detail=detail,clock_mode=marker[0] if marker else '',stdout=(log/(base+'.stdout.txt')).relative_to(a.out).as_posix(),stderr=(log/(base+'.stderr.txt')).relative_to(a.out).as_posix()))
    R.csv_write(eq/f'round_{pair:02d}.csv',rows,list(rows[0]));print('CONTROLLED_EQUAL_WORK_ROUND',pair,len(rows),flush=True)
   return 0
  cases=[(s,c) for s in R.SUITES for c,k in R.list_cases(install[next(iter(paths))],native,s,60) if k=='BENCH'];fp=R.sha(R.manifest(H,R.HARNESS_FILES).encode())
  expected={(x['suite'],x['scenario_id']) for x in json.loads((H/'benchmark_inventory143.json').read_text())['categories'] if x['suite'] in R.SUITES}
  assert set(cases)==expected and len(cases)==len(expected),'benchmark inventory mismatch'
  for pair in ([a.pair] if a.pair else range(1,a.bench_pairs+1)):
   rows=[];rid=uuid.uuid4().hex;log=bench/f'pair_{pair:02d}_{rid}';log.mkdir()
   order=list(paths) if pair%2 else list(reversed(paths))
   for s,c in cases:
    for role in order:
     rc,stdout,stderr=R.invoke(install[role],native,s,c,timeout=60,extra={'BENCH_ITERATIONS':str(a.bench_iterations)})
     base=f'{role}__{s[:-4]}__{c}';(log/(base+'.stdout.txt')).write_text(stdout);(log/(base+'.stderr.txt')).write_text(stderr)
     status,detail=R.extract_result(stdout,c);status='ERROR' if rc else status
     metrics=dict(re.findall(r'(\w+)=([\d.]+)',detail));iterations=int(metrics['iterations']) if 'iterations' in metrics else None;verified=int(metrics['verified']) if 'verified' in metrics else None
     rows.append(dict(role=role,**roles[role],harness_sha256=fp,native_sha256=R.NATIVE_HASH,pair=pair,run_id=rid,suite=s,scenario_id=c,status=status,iterations=iterations,verified=verified,cpu_s=metrics.get('cpu_s',''),max_call_ms=metrics.get('max_call_ms',''),over3_ms=metrics.get('over3_ms',''),detail=detail,stdout=(log/(base+'.stdout.txt')).relative_to(a.out).as_posix(),stderr=(log/(base+'.stderr.txt')).relative_to(a.out).as_posix()))
   R.csv_write(bench/f'pair_{pair:02d}.csv',rows,list(rows[0]));print('PAIR',pair,len(rows),flush=True)
 return 0
if __name__=='__main__':raise SystemExit(main())
