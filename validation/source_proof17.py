import sys,json,csv
from pathlib import Path
R=Path('/tmp/b17');H=R/'h';sys.path.insert(0,str(H));from release_gate143 import NativeBranchProofVerifier,branch_selftest
p=json.loads((R/'v/proof16/NATIVE_BRANCH_ABSENCE_143.json').read_text());o=R/'proof17';o.mkdir(exist_ok=True);rows=[]
with NativeBranchProofVerifier(Path('/mnt/data/Darktide-Source-Code-1.13.4.zip'),H,next((R/'native').iterdir()),R/'lua') as v:
 checks=branch_selftest(v)
 for eid,e in p.items():
  try:
   v.verify(e,e['template'],e['matrix_field']);s='PROVEN_ABSENT';detail=e['proof_reason']
  except Exception as exc:s='NOT_VERIFIED';detail=str(exc)
  rows.append(dict(template=e['template'],field=e['matrix_field'],evidence_id=eid,status=s,detail=detail))
 with (R/'v/REMAINING_MATRIX_SCOPE_143.csv').open() as f:
  for x in csv.DictReader(f):
   t,field=x['template'],x['matrix_field']
   try:
    proof=v.proof(t,field)
    status='PROVEN_ABSENT' if proof else 'NOT_VERIFIED';detail=proof['proof_reason'] if proof else 'Existing conservative verifier does not prove absence'
   except Exception as exc:
    proof=None;status='NOT_VERIFIED';detail=str(exc)
   rows.append(dict(template=t,field=field,evidence_id=proof['evidence_id'] if proof else '',status=status,detail=detail))
 v.export(o)
with (o/'NATIVE_BRANCH_SCOPE_143.csv').open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
print('PROOFS',len(rows),'PASS',sum(x['status']=='PROVEN_ABSENT' for x in rows),'SELFTEST',checks)
