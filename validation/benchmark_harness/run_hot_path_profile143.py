import subprocess,csv,os,sys,hashlib,pathlib,re
import argparse
a=argparse.ArgumentParser();a.add_argument('--install-root',required=True,type=pathlib.Path);a.add_argument('--native-root',required=True,type=pathlib.Path);a.add_argument('--launcher',required=True,type=pathlib.Path);a.add_argument('--out',required=True,type=pathlib.Path);args=a.parse_args();h=pathlib.Path(__file__).resolve().parent;install=args.install_root;native=args.native_root;out=args.out.resolve();out.mkdir(parents=True,exist_ok=True)
# Use a fresh output directory to avoid overwriting the packaged evidence.
assert not any(out.iterdir()), 'Use empty output directory'
cases=['bench_full_update_plan','bench_full_build_plan','bench_full_special_build_plan','bench_native_decision_plan','bench_positive_plan_cache','bench_no_plan_cache','bench_optional_special_comparison','bench_existing_commitment','bench_guard_active','bench_guard_terminal']
rows=[];runs=[];env=dict(os.environ,BENCH_ITERATIONS='20');hash_=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
for case in cases:
 p=subprocess.run([str(args.launcher),str(h/'profile_hot_paths143.lua'),str(install),str(h),str(native),case],capture_output=True,text=True,timeout=60,env=env)
 path=out/(case+'.stdout.txt');path.write_text(p.stdout);(out/(case+'.stderr.txt')).write_text(p.stderr)
 result=next((x for x in p.stdout.splitlines() if x.startswith(case+'|')),'');total=next((x for x in p.stdout.splitlines() if x.startswith('PROFILE_TOTAL|')),'');metrics=dict(re.findall(r'(\w+)=([\d.]+)',result));runs.append(dict(case=case,status=result.split('|')[1] if result else 'ERROR',returncode=p.returncode,attempted=metrics.get('iterations',''),verified=metrics.get('verified',''),budget_stops=metrics.get('budget_stops','NOT_OBSERVED'),cpu_s_instrumented=total.split('|')[-1],evidence=path.relative_to(h).as_posix() if path.is_relative_to(h) else path.as_posix(),sha256=hash_(path),detail=result))
 for l in p.stdout.splitlines():
  if l.startswith('PROFILE|'):
   _,c,f,n,r,cpu=l.split('|');rows.append(dict(case=c,function=f,calls=n,matched_returns=r,inclusive_cpu_s_instrumented=cpu,evidence=path.relative_to(h).as_posix() if path.is_relative_to(h) else path.as_posix(),stdout_sha256=hash_(path)))
 print(case,p.returncode,len(rows),flush=True)
for name,data in [('HOT_PATH_PROFILE_143.csv',rows),('HOT_PATH_PROFILE_RUNS_143.csv',runs)]:
 if data:
  with (out/name).open('w',newline='') as f:wr=csv.DictWriter(f,fieldnames=list(data[0]));wr.writeheader();wr.writerows(data)
