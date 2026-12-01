import argparse,csv,concurrent.futures,hashlib,json,os,subprocess,time,uuid
from pathlib import Path
H=Path(__file__).resolve().parent
P=argparse.ArgumentParser();P.add_argument('--root',required=True,type=Path);P.add_argument('--native',required=True,type=Path);P.add_argument('--launcher',required=True,type=Path);P.add_argument('--role',required=True);P.add_argument('--out',required=True,type=Path);P.add_argument('--jobs',type=int,default=3);P.add_argument('--extra-inventory',type=Path);P.add_argument('--only',choices=['core','controllers','new','all'],default='all');a=P.parse_args();a.out.mkdir(parents=True,exist_ok=False)
RID=uuid.uuid4().hex;version=json.loads((a.root/'MODPACK_VERSION.json').read_text());inv=json.loads((H/'B16_EXPECTED_CASES_143.json').read_text());cases=[]
for group in ['core','controllers']:
 if a.only in (group,'all'):cases+= [(group,i['suite'],i['scenario_id']) for i in inv[group]]
if a.only in ('new','all'):
 cases += [(i['group'],i['suite'],i['scenario_id']) for i in inv['added']]
if a.extra_inventory:
 cases.extend((i['group'],i['suite'],i['scenario_id']) for i in json.loads(a.extra_inventory.read_text()))
if not cases or len({(suite,case) for _,suite,case in cases})!=len(cases):
 P.error('Empty or duplicate suite/case identity')
files=sorted({p for p in H.rglob('*.lua')}|{H/'lua_runner.c',H/'B16_EXPECTED_CASES_143.json',Path(__file__)})
identities={p.relative_to(H).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
if a.extra_inventory:
 identities['extra_inventory.json']=hashlib.sha256(a.extra_inventory.read_bytes()).hexdigest()
fp=hashlib.sha256(''.join(f'{digest}  {path}\n' for path,digest in sorted(identities.items())).encode()).hexdigest()
meta=dict(role=a.role,build=version['build'],source_sha256=version['source_sha256'],harness_sha256=fp,run_id=RID)
(a.out/'RUN_METADATA_143.json').write_text(json.dumps({**meta,'scope':a.only,'expected_executions':len(cases),'state':'RUNNING'},indent=2))
logs=a.out/'logs';logs.mkdir()
def one(x):
 group,suite,case=x;extra=[case];prefix=case+'|'
 if group in ('controllers','new'):
  name,sc=case.split('__',1);extra=[name,sc];prefix=f'CONTROLLER|{name}|{sc}|'
 command=[str(a.launcher.resolve()),str(H/suite),str(a.root.resolve()),str(H),str(a.native.resolve()),*extra];t=time.monotonic()
 try:
  env=os.environ.copy();env['SF_NATIVE_AUDIT']='1'
  r=subprocess.run(command,capture_output=True,text=True,errors='replace',timeout=120,env=env);out,err,rc=r.stdout,r.stderr,r.returncode
 except subprocess.TimeoutExpired as e:
  out=e.stdout.decode(errors='replace') if isinstance(e.stdout,bytes) else (e.stdout or '');err='TIMEOUT';rc=124
 stem=suite.replace('/','_').replace('.lua','')+'__'+case;log=logs/(stem+'.stdout.txt');elog=logs/(stem+'.stderr.txt');log.write_text(out);elog.write_text(err)
 hit=[z[len(prefix):].split('|',1) for z in out.splitlines() if z.startswith(prefix)];status,detail=hit[0] if len(hit)==1 and len(hit[0])==2 else ('ERROR','missing/duplicate actual marker')
 if rc:status='ERROR';detail+='; rc='+str(rc)+'; '+err
 return {**meta,'group':group,'suite':suite,'scenario_id':case,'status':status,'detail':detail,'returncode':rc,'elapsed_s':round(time.monotonic()-t,5),'stdout':str(log.relative_to(a.out)),'stderr':str(elog.relative_to(a.out)), 'stdout_sha256':hashlib.sha256(log.read_bytes()).hexdigest(), 'stderr_sha256':hashlib.sha256(elog.read_bytes()).hexdigest()}
with (a.out/'TEST_SUMMARY_143.csv').open('w',newline='') as f, concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
 w=None;counts={}
 for i,row in enumerate(ex.map(one,cases),1):
  if w is None:w=csv.DictWriter(f,fieldnames=row.keys());w.writeheader()
  w.writerow(row);f.flush();counts[row['status']]=counts.get(row['status'],0)+1
  if i%100==0 or i==len(cases):print(a.role,i,len(cases),counts,flush=True)
(a.out/'RUN_METADATA_143.json').write_text(json.dumps({**meta,'scope':a.only,'expected_executions':len(cases),'actual_executions':len(cases),'counts':counts,'state':'COMPLETED'},indent=2))
