import csv,os,sys,subprocess,hashlib,json
from pathlib import Path
R=Path('/tmp/b17');H=R/'h';O=R/'supplemental17';O.mkdir(exist_ok=True);sys.path.insert(0,str(H));import run_offline as X
X.LAUNCHER=R/'lua';native=next((R/'native').iterdir());rows=[];det=[]
for role,d in [('CURRENT_143_B16','b16'),('CANDIDATE_143_B17','b17')]:
 root=next((R/('base' if d=='b16' else 'candidate')).iterdir()); out=O/d;out.mkdir(exist_ok=True)
 meta=json.loads((R/('direct_b16' if d=='b16' else 'direct_b17')/'RUN_METADATA_143.json').read_text());m={k:meta[k] for k in ('role','build','source_sha256','harness_sha256','run_id')}
 rc,o,e=X.invoke(root,native,'test_smm143.lua',str(H/'smm_trace143.lua'),timeout=120)
 (out/'smm.stdout.txt').write_text(o);(out/'smm.stderr.txt').write_text(e)
 for l in o.splitlines():
  if l.startswith('SMM_TEST|'):
   _,case,status,detail=l.split('|',3);rows.append({**m,'scenario_id':case,'status':status if rc==0 else 'ERROR','detail':detail,'evidence':d+'/smm.stdout.txt'})
 print(role,'SMM',len([x for x in rows if x['role']==role]),flush=True)
 cases=[c for c,k in X.list_cases(root,native,'test143.lua',120) if k=='TEST'];others=[c for c in cases if c!=X.LONG];variants=[('isolated_1',(X.LONG,),False),('isolated_2',(X.LONG,),False),('isolated_trace',(X.LONG,),True),('long_first',('__order__',X.LONG,X.RANGED),False),('after_ranged',('__order__',X.RANGED,X.LONG),False),('after_all',('__order__',*others,X.LONG),False),('reversed',('__order__',*reversed(cases)),False)];base=None
 for name,args,trace in variants:
  env={'SF_FRAME_LEDGER':'1','COMBO_CSV':'1'}
  if trace:env.update(PLAN_TRACE='1',TRACE141='1')
  rc,o,e=X.invoke(root,native,'test143.lua',*args,timeout=600,extra=env)
  (out/(name+'.stdout.txt')).write_text(o);(out/(name+'.stderr.txt')).write_text(e)
  result=o
  if args[0]=='__order__':
   marker='CASE_BEGIN|'+X.LONG+'\n';end='CASE_END|'+X.LONG;result=o.split(marker,1)[1].split(end,1)[0] if marker in o and end in o else ''
  status,detail=X.extract_result(result,X.LONG);data=X.ledger(result);digest=X.sha(data.encode());count=data.count('FRAME_LEDGER,');trans=data.count('TRANSITION,')
  if base is None:base=(detail,digest,count,trans)
  det.append({**m,'scenario_id':X.LONG,'variant':name,'status':'PASS' if rc==0 and status=='PASS' and count==750 and (detail,digest,count,trans)==base else 'FAIL','frames':count,'transitions':trans,'ledger_sha256':digest,'detail':detail,'returncode':rc,'evidence':d+'/'+name+'.stdout.txt'});print(role,name,det[-1]['status'],flush=True)
  X.csv_write(O/'DETERMINISTIC_HARNESS_143.csv',det,list(det[0]))
 X.csv_write(O/'SMM_STAGE_TEST_SUMMARY_143.csv',rows,list(rows[0]))
