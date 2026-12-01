"""Recover actual completed B11 isolated cases and completed determinism variants.
The canonical runner writes its isolated-case checkpoint only after all controller
cases are finished. A missing shared-process result is NOT RUN, never PASS.
"""
import collections,csv,json,shutil,sys,hashlib,zipfile
from pathlib import Path
import run_offline as R
H=Path(__file__).resolve().parent
D=H/'candidate';L=next((D/'logs').iterdir()); progress=D/'runner_progress.log'
rows=list(csv.DictReader((D/'PARTIAL_TEST_SUMMARY_143.csv').open()));assert rows
meta={k:rows[0][k] for k in ('role','archive_sha256','build','source_sha256','harness_sha256','native_sha256','run_id')};assert meta['role']=='CANDIDATE_143_B11'; assert meta['run_id']==L.name
assert R.sha(R.manifest(H,R.HARNESS_FILES).encode())==meta['harness_sha256']
role=json.loads((H/'roles.json').read_text())[meta['role']];assert all(meta[k]==v for k,v in role.items());audits=[];det=[]
expected=json.loads((D/'EXPECTED_CASES_143.json').read_text());required={(x['suite'],x['scenario_id']) for x in expected['core']+expected['controllers']};seen={(x['suite'],x['scenario_id']) for x in rows if x['kind'] in ('TEST','NATIVE_CONTROLLER','NATIVE_CONTROLLER_SUPPLEMENTARY')};assert required==seen
for x in rows:
 if x['kind']!='TEST':continue
 out=(D/x['stdout']).read_text();status,detail=R.extract_result(out,x['scenario_id']);assert status==x['status'] and detail==x['detail'];audits.extend({**meta,'suite':x['suite'],'repeat':x['repeat'],**a} for a in R.audit_records(out))
completed={line.split()[1]:line.split()[2] for line in progress.read_text().splitlines() if line.startswith('DETERMINISM ')};baseline=None
for name in ('isolated_1','isolated_2','isolated_trace','long_first','after_ranged','after_all','reversed'):
 f=L/(name+'.stdout.txt');d={**meta,'scenario_id':R.LONG,'variant':name,'isolation_mode':'FRESH_PROCESS' if name.startswith('isolated') else 'SHARED_ORDER_STRESS','clock_mode':'FIXED_SIMULATION_CONSTANT_CPU_BOUNDARY','trace':name=='isolated_trace'}
 independent=D/'independent_reversed'
 if name=='reversed' and name not in completed and (independent/'exit_code.txt').exists():
  rc=int((independent/'exit_code.txt').read_text());f=independent/'reversed.stdout.txt';shutil.copyfile(f,L/'reversed.stdout.txt');shutil.copyfile(independent/'reversed.stderr.txt',L/'reversed.stderr.txt');d['evidence_origin']='INDEPENDENT_EXACT_INSTALLER_AND_HARNESS'
 elif name in completed and f.exists():rc=0 if completed[name]=='PASS' else None;d['evidence_origin']='CANONICAL_RUNNER_COMPLETED_PROGRESS'
 else:det.append({**d,'status':'NOT RUN','test_status':'NOT RUN','detail':'No completed shared-process output at validation snapshot'});continue
 out=f.read_text();result=out if name.startswith('isolated') else out.split('CASE_BEGIN|'+R.LONG+'\n',1)[1].split('CASE_END|'+R.LONG,1)[0]
 status,detail=R.extract_result(result,R.LONG);data=R.ledger(result);digest=R.sha(data.encode());count=data.count('FRAME_LEDGER,');trans=data.count('TRANSITION,')
 if baseline is None:baseline=(detail,digest,count,trans)
 det.append({**d,'test_status':status,'status':'PASS' if rc==0 and status=='PASS' and count==750 and (detail,digest,count,trans)==baseline else 'FAIL','frames':count,'transitions':trans,'ledger_sha256':digest,'detail':detail,'returncode':rc})
R.csv_write(D/'TEST_SUMMARY_143.csv',rows,list(rows[0]));R.csv_write(D/'NATIVE_HELPER_AUDIT_143.csv',audits,list(audits[0]));R.csv_write(D/'DETERMINISTIC_HARNESS_143.csv',det,list(meta)+['scenario_id','variant','isolation_mode','clock_mode','trace','test_status','status','frames','transitions','ledger_sha256','detail','returncode','evidence_origin'])
installer=Path(sys.argv[1]);assert R.sha(installer.read_bytes())==meta['archive_sha256']
with zipfile.ZipFile(installer) as z:
 assert z.testzip() is None;names=[n for n in z.namelist() if not n.endswith('/')];root=names[0].split('/')[0]+'/';mf=root+'chatgpt-readme-first/MANIFEST_SHA256.txt';entries=dict((n,h) for h,n in (line.split('  ',1) for line in z.read(mf).decode().splitlines()));assert len(entries)==len(names)-1;assert set(entries)=={n[len(root):] for n in names if n!=mf};assert all(R.sha(z.read(root+n))==h for n,h in entries.items());source=z.read(root+'chatgpt-readme-first/SMM_143_SOURCE_FILES_SHA256.txt');assert R.sha(source)==meta['source_sha256'];production_changed=source!=z.read(root+'chatgpt-readme-first/SMM_142_SOURCE_FILES_SHA256.txt')
summary={**meta,'installer_sha256':role['archive_sha256'],'manifest_entries':len(entries),'compile':(D/'compile.txt').read_text().strip(),'suites':{s:dict(collections.Counter(r['status'] for r in rows if r['suite']==s and r['kind']=='TEST')) for s in R.SUITES},'determinism':dict(collections.Counter(r['status'] for r in det)),'native_audit_calls':sum(r['calls'] for r in audits),'native_audit_errors':sum(r['errors'] for r in audits),'launcher':'SOURCE_BUILT_C_LIBLUA54','production_changed':production_changed,'live':'NOT RUN','luajit':'NOT RUN','log_directory':str(L.relative_to(D)),'run_completion':'ISOLATED_COMPLETE_CHECKPOINT_AND_COMPLETED_SHARED_VARIANTS'}
(D/'RUN_METADATA_143.json').write_text(json.dumps(summary,indent=2)+'\n');print(json.dumps(summary,indent=2))
