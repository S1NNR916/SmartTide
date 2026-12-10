"""Shared Smart Family fixture runner (Lua 5.4).
No installation, no game executable, no bundled native binaries executed.
"""
import csv
import hashlib
import os
from pathlib import Path
import subprocess
import sys

HERE=Path(__file__).resolve().parent
LONG='real_planner_long_fixed_timeline'
RANGED='ranged_special_runtime_value'
STATUS={'PASS','FAIL','ERROR','NOT RUN','NOT_VERIFIED','NOT_APPLICABLE'}
SUITES=('test141.lua','test143.lua','test_production143.lua')
LAUNCHER=None
EXTERNAL_INSTALL_MANIFEST = Path('validation/manifests/INSTALLATION_FILES_SHA256.txt')


def install_manifest_path(root):
    return root.parent / EXTERNAL_INSTALL_MANIFEST


def sha(data): return hashlib.sha256(data).hexdigest()
def csv_write(path,rows,fields):
    with path.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=fields,extrasaction='ignore'); w.writeheader();w.writerows(rows)
def clean_env(**extra):
    env=os.environ.copy()
    for key in ('SF_TERMINAL_TRACE','TRACE141','PLAN_TRACE','COMBO_CSV','ALLOC142','BENCH_ITERATIONS','SF_FRAME_LEDGER','SF_NATIVE_AUDIT'):
        env.pop(key,None)
    env.update(extra); return env

def invoke(install,native,suite,*cases,timeout=60,extra=None):
    args=([str(LAUNCHER)] if LAUNCHER else [sys.executable,str(HERE/'lua54.py'),'run'])+[str(HERE/suite),str(install),str(HERE),str(native),*cases]
    try:
        r=subprocess.run(args,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=timeout,env=clean_env(**(extra or {})))
        return r.returncode,r.stdout,r.stderr
    except subprocess.TimeoutExpired as e:
        def t(x):return x.decode('utf-8','replace') if isinstance(x,bytes) else x or ''
        return 124,t(e.stdout),t(e.stderr)+'\nTIMEOUT'

def list_cases(install,native,suite,timeout):
    rc,out,err=invoke(install,native,suite,'__list__',timeout=timeout)
    if rc or err: raise RuntimeError(f'Cannot list {suite}: {rc} {err}')
    cases=[]
    for line in out.splitlines():
        if not line.startswith('CASE|'): raise ValueError(f'Unexpected list output: {line}')
        _,case,kind=line.split('|'); cases.append((case,kind))
    if len(cases)!=len({case for case,_ in cases}): raise ValueError(f'Duplicate case: {suite}')
    return cases

def extract_result(stdout,case):
    rows=[line.split('|',2) for line in stdout.splitlines() if line.startswith(case+'|')]
    if len(rows)!=1 or len(rows[0])!=3 or rows[0][1] not in STATUS: return 'ERROR','Missing/duplicate/invalid result marker'
    return rows[0][1],rows[0][2]

def ledger(stdout):
    return '\n'.join(l for l in stdout.splitlines() if l.startswith(('FRAME_LEDGER,','TRANSITION,')))+'\n'
