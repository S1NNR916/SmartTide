import csv,os,sys,hashlib,json,concurrent.futures
from pathlib import Path
R=Path('/tmp/b17');H=R/'h';O=R/'supplemental17_candidate';O.mkdir(exist_ok=True);sys.path.insert(0,str(H));import run_offline as X
X.LAUNCHER=R/'lua';native=next((R/'native').iterdir());root=next((R/'candidate').iterdir());out=O/'b17';out.mkdir(exist_ok=True)
meta=json.loads((R/'direct_b17/RUN_METADATA_143.json').read_text());m={k:meta[k] for k in ('role','build','source_sha256','harness_sha256','run_id')}
rc,o,e=X.invoke(root,native,'test_smm143.lua',str(H/'smm_trace143.lua'),timeout=120)
(out/'smm.stdout.txt').write_text(o);(out/'smm.stderr.txt').write_text(e);print('SMM',rc,sum(l.startswith('SMM_TEST|') for l in o.splitlines()),flush=True)
cases=[c for c,k in X.list_cases(root,native,'test143.lua',120) if k=='TEST'];others=[c for c in cases if c!=X.LONG];variants=[('isolated_1',(X.LONG,),False),('isolated_2',(X.LONG,),False),('isolated_trace',(X.LONG,),True),('long_first',('__order__',X.LONG,X.RANGED),False),('after_ranged',('__order__',X.RANGED,X.LONG),False),('after_all',('__order__',*others,X.LONG),False),('reversed',('__order__',*reversed(cases)),False)]
def execute(v):
 name,args,trace=v;env={'SF_FRAME_LEDGER':'1','COMBO_CSV':'1'}
 if trace:env.update(PLAN_TRACE='1',TRACE141='1')
 rc,o,e=X.invoke(root,native,'test143.lua',*args,timeout=600,extra=env)
 (out/(name+'.stdout.txt')).write_text(o);(out/(name+'.stderr.txt')).write_text(e)
 result=o
 if args[0]=='__order__':
  marker='CASE_BEGIN|'+X.LONG+'\n';end='CASE_END|'+X.LONG;result=o.split(marker,1)[1].split(end,1)[0] if marker in o and end in o else ''
 status,detail=X.extract_result(result,X.LONG);data=X.ledger(result);digest=X.sha(data.encode());count=data.count('FRAME_LEDGER,');trans=data.count('TRANSITION,')
 print(name,status,count,flush=True)
 return dict(**m,scenario_id=X.LONG,variant=name,status=status,frames=count,transitions=trans,ledger_sha256=digest,detail=detail,returncode=rc,evidence='b17/'+name+'.stdout.txt')
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:det=list(ex.map(execute,variants))
base=tuple(det[0][k] for k in ('detail','ledger_sha256','frames','transitions'))
for row in det:row['status']='PASS' if row['returncode']==0 and row['status']=='PASS' and row['frames']==750 and tuple(row[k] for k in ('detail','ledger_sha256','frames','transitions'))==base else 'FAIL'
X.csv_write(O/'DETERMINISTIC_HARNESS_143.csv',det,list(det[0]));print('DETERMINISM',sum(x['status']=='PASS' for x in det),flush=True)
