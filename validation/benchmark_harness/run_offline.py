"""SmartFamily 143 dual-role validation (Lua 5.4).
No installation, no game executable, no bundled native binaries executed.
"""
import argparse
import collections
import concurrent.futures
import csv
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import random
import re
import subprocess
import sys
import tempfile
import uuid
import zipfile

HERE=Path(__file__).resolve().parent
NATIVE_HASH='ea7fcdff8082f81cc37c15f997b288d35fb3d80c10ec0882581ea950662b10ef'
LONG='real_planner_long_fixed_timeline'
RANGED='ranged_special_runtime_value'
STATUS={'PASS','FAIL','ERROR','NOT RUN','NOT_VERIFIED'}
SUITES=('test141.lua','test143.lua','test_production143.lua')
HARNESS_FILES=('lua54.py','native_bootstrap.lua','input_handler_settings.lua','real_planner_fixture.lua','test141.lua','test143.lua','run_offline.py','native_inventory.py','lua_runner.c','test_production143.lua','roles.json','native_template_registry.lua','test_native_ranged143.lua','test_smm143.lua','smm_trace143.lua','native_projection/specialized/test_native_ranged143.lua','reconcile_console143.py','smm_trace_evidence.json','remaining_scope143.json','pending_scope143.json','pending_scope_b14_143.json','benchmark_inventory143.json','special_execution_inventory143.json','profile_hot_paths143.lua','release_gate143.py')
LAUNCHER=None

def sha(data): return hashlib.sha256(data).hexdigest()
def manifest(root,files): return ''.join(f'{sha((root/n).read_bytes())}  {n}\n' for n in sorted(files))
def unpack(path,dest,expected):
    if sha(path.read_bytes())!=expected: raise ValueError(f'Unexpected SHA-256: {path}')
    with zipfile.ZipFile(path) as z:
        files=[x for x in z.infolist() if not x.is_dir()]; names=[PurePosixPath(x.filename) for x in files]
        if z.testzip() is not None or not names or len(set(names))!=len(names) or len({p.parts[0] for p in names})!=1 or any(p.is_absolute() or '..' in p.parts or '\\' in str(p) or len(p.parts)<2 for p in names):
            raise ValueError(f'Invalid archive: {path}')
        for x,p in zip(files,names,strict=True):
            f=dest.joinpath(*p.parts); f.parent.mkdir(parents=True,exist_ok=True); f.write_bytes(z.read(x))
        return dest/names[0].parts[0]
def verify_install(root,build,source):
    mf=root/'chatgpt-readme-first/MANIFEST_SHA256.txt'
    expected=mf.read_text(encoding='utf-8').splitlines()
    actual=manifest(root,[p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file() and p!=mf]).splitlines()
    if sorted(expected)!=sorted(actual) or len(set(expected))!=len(expected): raise ValueError('Installer manifest mismatch')
    v=json.loads((root/'MODPACK_VERSION.json').read_text(encoding='utf-8'))
    if (v['build'],v['source_sha256'])!=(build,source): raise ValueError('Installer build mismatch')
    return len(actual)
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

def audit_records(stdout):
    for line in stdout.splitlines():
        if line.startswith('NATIVE_AUDIT|'):
            _,case,helper,calls,errors,reasons=line.split('|',5)
            yield dict(case=case,helper=helper,calls=int(calls),errors=int(errors),reasons=reasons)

def ledger(stdout):
    return '\n'.join(l for l in stdout.splitlines() if l.startswith(('FRAME_LEDGER,','TRANSITION,')))+'\n'

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--installer',required=True,type=Path)
    p.add_argument('--role',choices=('CURRENT_143_B16','CANDIDATE_143_B17'),required=True)
    p.add_argument('--bench-iterations',type=int,default=140)
    p.add_argument('--native',required=True,type=Path)
    p.add_argument('--out',type=Path,default=Path('results143'))
    p.add_argument('--suite',choices=SUITES,action='append')
    p.add_argument('--case',action='append',help='Exact case name. Repeat to select multiple.')
    p.add_argument('--list',action='store_true')
    p.add_argument('--repeat',type=int,default=1)
    p.add_argument('--order',choices=('normal','reverse','shuffle'),default='normal')
    p.add_argument('--seed',type=int,default=143)
    p.add_argument('--timeout',type=float,default=60)
    p.add_argument('--jobs',type=int,default=1)
    p.add_argument('--bench',action='store_true',help='Also run benchmark cases in independent processes (not 5-pair comparison).')
    p.add_argument('--audit',action='store_true')
    p.add_argument('--fast-launcher',action='store_true',help='Compile bundled readable C launcher against the system Lua 5.4 library; never execute archive binaries.')
    p.add_argument('--native-controller',action='store_true')
    p.add_argument('--determinism',action='store_true')
    p.add_argument('--shared',action='store_true',help='Additional same-process historical order stress, not canonical.')
    global LAUNCHER
    a=p.parse_args()
    if a.repeat<1 or a.jobs<1 or a.timeout<=0: p.error('Positive repeat, jobs and timeout required')
    if (a.out/'RUN_METADATA_143.json').exists(): p.error('Choose a new output directory; historical run is immutable')
    a.out.mkdir(parents=True,exist_ok=True); run_id=uuid.uuid4().hex; logdir=a.out/'logs'/run_id;logdir.mkdir(parents=True)
    roles=json.loads((HERE/'roles.json').read_text())
    if set(roles)!={'CURRENT_143_B16','CANDIDATE_143_B17'} or roles['CURRENT_143_B16']['archive_sha256']!='c608e4ab491d732b00314c4a010f839f92ad6b99c1f1a78bc654dfc6b8fc7f01': raise ValueError('Direct-parent role pin changed')
    role=roles[a.role]
    fp=sha(manifest(HERE,HARNESS_FILES).encode())
    meta=dict(role=a.role,archive_sha256=role['archive_sha256'],build=role['build'],source_sha256=role['source_sha256'],harness_sha256=fp,native_sha256=NATIVE_HASH,run_id=run_id)
    rows=[];audits=[];det=[]
    with tempfile.TemporaryDirectory(prefix='sf143-validation-') as tmp:
        root=Path(tmp); install=unpack(a.installer,root/'install',role['archive_sha256']);native=unpack(a.native,root/'native',NATIVE_HASH)
        if a.fast_launcher:
            LAUNCHER=root/'lua_runner'
            subprocess.run(['cc','-O2',str(HERE/'lua_runner.c'),'-Wl,-l:liblua5.4.so.0','-o',str(LAUNCHER)],check=True,timeout=a.timeout)
        verified=verify_install(install,role['build'],role['source_sha256'])
        version=json.loads((install/'MODPACK_VERSION.json').read_text())
        source_files='chatgpt-readme-first/SMM_143_SOURCE_FILES_SHA256.txt'
        data=(install/source_files).read_bytes()
        if sha(data)!=role['source_sha256']: raise ValueError('Source fingerprint mismatch')
        marker='mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua'
        source_entries={}
        for line in data.decode().splitlines():
            digest,rel=line.split('  ',1); content=(install/rel).read_bytes()
            if rel==marker:
                lines=content.splitlines(keepends=True);content=b''.join(lines[:1]+lines[2:])
            if sha(content)!=digest: raise ValueError('Source entry mismatch: '+rel)
            source_entries[rel]=digest
        actual_mods={x.relative_to(install).as_posix() for x in (install/'mods').rglob('*') if x.is_file()}
        if set(source_entries)!=actual_mods: raise ValueError('Incomplete source manifest')
        production_changed=sha(data)!=roles['CURRENT_143_B16']['source_sha256']
        from native_inventory import inventory
        inventory(native,a.out)
        comp=subprocess.run([sys.executable,str(HERE/'lua54.py'),'compile',str(install)],capture_output=True,text=True,timeout=a.timeout,env=clean_env())
        (a.out/'compile.txt').write_text(comp.stdout+comp.stderr,encoding='utf-8')
        if comp.returncode: raise RuntimeError('Compilation failed: '+comp.stdout+comp.stderr)
        suites={s:list_cases(install,native,s,a.timeout) for s in (a.suite or SUITES)}
        all_cases=[(s,c,k) for s,cases in suites.items() for c,k in cases]
        if a.case:
            missing=set(a.case)-{c for _,c,_ in all_cases}
            if missing: p.error('Unknown cases: '+', '.join(sorted(missing)))
        if a.list:
            for s,c,k in all_cases: print(f'{s}|{c}|{k}')
            return 0
        chosen=[]
        for rep in range(1,a.repeat+1):
            candidates=[(s,c,k,rep) for s,c,k in all_cases if (not a.case or c in a.case) and (k=='TEST' or a.bench or a.case)]
            if a.order=='reverse':candidates.reverse()
            if a.order=='shuffle':random.Random(a.seed+rep).shuffle(candidates)
            chosen.extend(candidates)
        def perform(entry):
            suite,case,kind,rep=entry
            key=f'{suite[:-4]}__{case}__{rep}'
            env={'SF_NATIVE_AUDIT':'1'} if a.audit and kind!='BENCH' else {}
            if kind=='BENCH':env['BENCH_ITERATIONS']=str(a.bench_iterations)
            if case==LONG:env.update(SF_FRAME_LEDGER='1',COMBO_CSV='1')
            if case.startswith('native_matrix_melee_'):env['SF_TERMINAL_TRACE']='1'
            rc,out,err=invoke(install,native,suite,case,timeout=a.timeout,extra=env)
            (logdir/(key+'.stdout.txt')).write_text(out,encoding='utf-8');(logdir/(key+'.stderr.txt')).write_text(err,encoding='utf-8')
            status,detail=extract_result(out,case)
            if rc:status='ERROR';detail=f'process_exit={rc}; {detail}; {err.strip()}'
            row={**meta,'suite':suite,'scenario_id':case,'repeat':rep,'isolation_mode':'FRESH_PROCESS','clock_mode':'CPU' if kind=='BENCH' else 'FIXTURE_OR_NATIVE_CPU','kind':kind,'status':status,'detail':detail,'returncode':rc,'stdout':str((logdir/(key+'.stdout.txt')).relative_to(a.out)),'stderr':str((logdir/(key+'.stderr.txt')).relative_to(a.out)),'ledger_sha256':sha(ledger(out).encode()) if case==LONG else ''}
            return row,[{**meta,'suite':suite,'repeat':rep,**r} for r in audit_records(out)]
        with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
            for row,ar in ex.map(perform,chosen):
                rows.append(row);audits.extend(ar)
                print(f"{row['suite']}|{row['scenario_id']}|{row['status']}",flush=True)
        selected={(r['suite'],r['scenario_id']) for r in rows}
        for suite,case,kind in all_cases:
            if (suite,case) not in selected: rows.append({**meta,'suite':suite,'scenario_id':case,'kind':kind,'status':'NOT RUN','detail':'not selected'})
        if a.native_controller:
            suite='test_native_ranged143.lua'
            with (a.out/'NATIVE_WEAPON_INVENTORY_143.csv').open() as f:
                catalog=list(csv.DictReader(f))
            native_cases=[]
            for entry in catalog:
                name=entry['template']
                if entry['classification']!='PLAYER_RANGED' and name not in ('missile_launcher','needlepistol_p1_m3'):continue
                for sc in ('responsive_root','responsive_initial_conflict'):
                    native_cases.append((name,sc))
                # Native aim graphs are exercised through actual manual ADS,
                # and ordinary controller branches are checked separately.
                text=(native/entry['source']).read_text(encoding='utf-8-sig')
                is_charge='kind = "charge_ammo"' in text
                is_specialized=name.startswith(('forcestaff_','plasmagun_'))
                if entry.get('expected_slot')!='slot_grenade_ability' and not is_charge and not is_specialized:
                    native_cases.extend((name,sc) for sc in ('responsive_ray_lost','responsive_trigger_disable','responsive_active_ray_lost','responsive_active_trigger_disable'))
                    if 'kind = "aim"' in text and 'weapon_template.alternate_fire_settings = {' in text and name!='ogryn_gauntlet_p1_m1':
                        native_cases.extend((name,sc) for sc in ('responsive_ads_root','responsive_ads_initial_conflict'))
                # Explicit actual charge-ammo graph, not a name-based cadence assumption.
                if is_charge:
                    for sc in ('charge_initial_conflict','charge_release_conflict','charge_manual_existing','charge_existing_generation'):
                        native_cases.append((name,sc))
                    if entry.get('expected_slot')!='slot_grenade_ability': native_cases.extend((name,sc) for sc in ('charge_root','charge_ads_root'))
                if entry.get('expected_slot')=='slot_secondary' and not is_charge and not is_specialized and name!='ogryn_gauntlet_p1_m1':
                    native_cases.extend((name,sc) for sc in (
                        'responsive_empty_ammo','responsive_resource_depletion',
                        'responsive_active_pending_ray_lost','responsive_active_pending_trigger_disable',
                        'responsive_hard_override','responsive_existing_owner'))
                    if 'kind = "reload_state"' in text or 'kind = "reload_shotgun"' in text:
                        native_cases.append((name,'responsive_reload_lifecycle'))
                    if 'action_shoot_hip_from_reload = {' in text:
                        native_cases.append((name,'responsive_reload_fire'))
                    if 'action_shoot_blocking = {' in text:
                        native_cases.append((name,'responsive_blocking_fire'))
            for name in ('ogryn_gauntlet_p1_m1','needlepistol_p1_m3'):
                if (name,'responsive_existing_owner') not in native_cases:native_cases.append((name,'responsive_existing_owner'))
            native_cases.extend((name,'specialized_vent_lifecycle') for name in ('forcestaff_p1_m1','forcestaff_p2_m1','forcestaff_p3_m1','forcestaff_p4_m1','plasmagun_p1_m1','plasmagun_p1_m2'))
            native_cases.extend((name,'specialized_charged_manual_owner') for name in ('forcestaff_p2_m1','forcestaff_p3_m1','forcestaff_p4_m1'))
            native_cases.append(('dual_stubpistols_p1_m1','responsive_dual_special'))
            native_cases.extend((name,'specialized_charged_lifecycle') for name in (
                'forcestaff_p2_m1','forcestaff_p3_m1','forcestaff_p4_m1','plasmagun_p1_m1','plasmagun_p1_m2'))
            native_cases.extend((name,sc) for name in ('dual_autopistols_p1_m1','dual_stubpistols_p1_m1') for sc in ('responsive_alternating_hip','responsive_alternating_ads'))
            from release_gate143 import NativeBranchProofVerifier,pending_fields
            pending=pending_fields(HERE)
            with NativeBranchProofVerifier(a.native,HERE,native,LAUNCHER) as selection:
                for name,field in sorted(pending):
                    if field not in ('mode_transition','native_generation','native_ray_lost','trigger_disable'):continue
                    try:g=selection.graph(name)
                    except ValueError:continue
                    if g['classification']!='PLAYER_RANGED' and name!='needlepistol_p1_m3':continue
                    sc=None
                    if field=='mode_transition' and g['alternate_fire'] and not name.startswith('lasgun_p2'):sc='responsive_mode_transition'
                    elif field=='native_generation' and not name.startswith(('forcestaff','plasmagun')):sc='responsive_native_generation'
                    elif name in ('ogryn_gauntlet_p1_m1','needlepistol_p1_m3') and field in ('native_ray_lost','trigger_disable'):sc='responsive_active_pending_'+('ray_lost' if field=='native_ray_lost' else 'trigger_disable')
                    if sc and (name,sc) not in native_cases:native_cases.append((name,sc))
            from release_gate143 import pending_b14_fields
            b14_special=json.loads((HERE/'special_execution_inventory143.json').read_text())
            assert b14_special['parent_archive_sha256']==roles['CURRENT_143_B16']['archive_sha256']
            b14_pending=pending_b14_fields(HERE)
            selected=[(x['template'],x['scenario']) for x in b14_special['cases']]
            assert len(selected)==len(set(selected))==45 and all((n,'special') in b14_pending and sc in ('responsive_special_lifecycle','responsive_special_sweep') for n,sc in selected)
            native_cases.extend(selected)
            native_cases.extend((name,sc) for name in ('forcestaff_p1_m1','forcestaff_p2_m1','forcestaff_p3_m1','forcestaff_p4_m1') for sc in ('specialized_adaptive_partial_low','specialized_adaptive_high_peril','specialized_adaptive_target_loss'))
            def run_controller(entry):
                name,sc=entry;key='native_controller__'+name+'__'+sc
                specialized=sc.startswith('specialized_')
                actual_suite='native_projection/specialized/test_native_ranged143.lua' if specialized else suite
                rc,out,err=invoke(install,native,actual_suite,name,sc,timeout=a.timeout)
                (logdir/(key+'.stdout.txt')).write_text(out);(logdir/(key+'.stderr.txt')).write_text(err)
                hit=[line.split('|',4) for line in out.splitlines() if line.startswith('CONTROLLER|'+name+'|'+sc+'|')]
                status,detail=(hit[0][3],hit[0][4]) if len(hit)==1 and len(hit[0])==5 else ('ERROR','Missing/duplicate controller result')
                if rc:status='ERROR';detail+='; process_exit='+str(rc)+'; '+err
                return {**meta,'harness_sha256':sha(manifest(HERE,(*HARNESS_FILES,)).encode()+b'\nspecialized_scope') if specialized else fp,'suite':actual_suite,'scenario_id':name+'__'+sc,'template':name,'native_scenario':sc,'repeat':1,'isolation_mode':'FRESH_PROCESS','clock_mode':'CONTROLLED_NATIVE_FIXED','kind':'NATIVE_CONTROLLER_SUPPLEMENTARY' if specialized else 'NATIVE_CONTROLLER','status':status,'detail':detail,'returncode':rc,'stdout':str((logdir/(key+'.stdout.txt')).relative_to(a.out)),'stderr':str((logdir/(key+'.stderr.txt')).relative_to(a.out))}
            native_cases.extend((name,sc) for name in ('forcestaff_p1_m1','forcestaff_p2_m1','forcestaff_p3_m1','forcestaff_p4_m1','plasmagun_p1_m1','plasmagun_p1_m2') for sc in ('specialized_root','specialized_initial_conflict','specialized_primary_hold_conflict','specialized_primary_release_conflict','specialized_manual_existing'))
            native_cases.extend((name,sc) for name in ('plasmagun_p1_m1','plasmagun_p1_m2') for sc in ('specialized_primary_hold_late','specialized_primary_generation_changed'))
            with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
                for row in ex.map(run_controller,native_cases):
                    rows.append(row);print(row['scenario_id']+'|'+row['status'],flush=True)
            # Historical responsive scenarios are not silently discarded. A
            # wrong-controller root is resolved only when the corresponding
            # actual route on the same template was executed successfully.
            bycase={(x.get('template'),x.get('native_scenario')):x for x in rows if x.get('native_scenario')}
            sources={x['template']:x['source'] for x in catalog}
            for row in rows:
                sc=row.get('native_scenario');name=row.get('template')
                if sc not in ('responsive_root','responsive_initial_conflict') or row['status']!='NOT_VERIFIED':continue
                candidates=['specialized_root','charge_root'] if sc=='responsive_root' else ['specialized_initial_conflict','charge_initial_conflict']
                for case in candidates:
                    actual=bycase.get((name,case))
                    if not actual or actual['status']!='PASS':continue
                    detail=actual['detail'];match=re.search(r'route_controller=(SmartStaffController|SmartPlasmaController|NativeLifecycle146); route_owned=(\d+); responsive_starts=0; slot=slot_secondary;',detail)
                    if not match or int(match.group(2))<1:continue
                    row['raw_status']='NOT_VERIFIED';row['status']='NOT_APPLICABLE'
                    row['scope_evidence']=json.dumps({'source':sources[name],'slot':'slot_secondary','controller':match.group(1),'actual_scenario':actual['scenario_id'],'actual_suite':actual['suite'],'actual_run_id':actual['run_id'],'actual_harness_sha256':actual['harness_sha256'],'actual_log':actual['stdout'],'raw_log':row['stdout'],'actual_status':'PASS'},sort_keys=True)
                    row['detail']+='; wrong responsive neutral-root scope proven by actual '+match.group(1)+'; corresponding scenario='+actual['scenario_id']+'; alternate modes not excluded'
                    break
            # Resolve the independent B11 remaining-field inventory from the
            # exact source. No source-absence result is a native execution PASS.
            from release_gate143 import NativeBranchProofVerifier,remaining_fields,branch_selftest,source_branch_fact
            proof_rows=[];scope_rows=[]
            core_by_id={x['scenario_id']:x for x in rows if x['kind']=='TEST'}
            with NativeBranchProofVerifier(a.native,HERE,native,LAUNCHER) as verifier:
                proof_checks=branch_selftest(verifier)
                for name,field in sorted(remaining_fields(HERE)):
                    try:
                        evidence=verifier.proof(name,field)
                        graph=verifier.graph(name)
                        scope_rows.append(dict(template=name,matrix_field=field,status='PROVEN_ABSENT' if evidence else 'APPLICABLE_OR_UNRESOLVED',native_source=graph['source'],evidence_id=evidence['evidence_id'] if evidence else ''))
                    except ValueError as exc:
                        scope_rows.append(dict(template=name,matrix_field=field,status='GRAPH_UNVERIFIED',reason=str(exc)));continue
                    if not evidence:continue
                    if graph['classification']=='PLAYER_MELEE' or graph['slot']=='slot_primary':
                        row=core_by_id.get(f'native_matrix_melee_{name}_{field}')
                        if row and row['status']=='NOT_VERIFIED':
                            row.update(template=name,matrix_field=field,raw_status='NOT_VERIFIED',status='NOT_APPLICABLE',scope_evidence=json.dumps(evidence,sort_keys=True))
                            row['detail']+='; independently proven native absence='+evidence['evidence_id']
                        continue
                    scenario=name+'__matrix_'+field
                    log=logdir/(scenario+'.stdout.txt');err=logdir/(scenario+'.stderr.txt')
                    log.write_text(f'BRANCH_SCOPE|{name}|{field}|NOT_APPLICABLE|evidence_id={evidence["evidence_id"]}\n');err.write_text('')
                    row={**meta,'suite':'test_native_ranged143.lua','scenario_id':scenario,'template':name,'matrix_field':field,'native_scenario':'matrix_'+field,'repeat':1,'isolation_mode':'SOURCE_GRAPH_FRESH_PROCESS','clock_mode':'SOURCE_ONLY_NO_EXECUTION','kind':'NATIVE_BRANCH_SCOPE','status':'NOT_APPLICABLE','raw_status':'NOT_APPLICABLE','scope_evidence':json.dumps(evidence,sort_keys=True),'detail':evidence['proof_reason'],'returncode':0,'stdout':str(log.relative_to(a.out)),'stderr':str(err.relative_to(a.out))}
                    rows.append(row);proof_rows.append(row)
                verifier.export(a.out)
            csv_write(a.out/'NATIVE_BRANCH_SCOPE_143.csv',scope_rows,['template','matrix_field','status','native_source','evidence_id','reason'])
            (a.out/'BRANCH_PROOF_SELFTEST_143.txt').write_text('PASS; checks='+str(proof_checks)+'\n')
            (a.out/'EXPECTED_CASES_143.json').write_text(json.dumps({'branch_scope':[{'suite':x['suite'],'scenario_id':x['scenario_id']} for x in proof_rows],'core':[{'suite':s,'scenario_id':c} for s,c,k in all_cases if k=='TEST'],'controllers':[{'suite':'native_projection/specialized/test_native_ranged143.lua' if sc.startswith('specialized_') else suite,'scenario_id':name+'__'+sc} for name,sc in native_cases]},indent=2)+'\n')
            rc,out,err=invoke(install,native,suite,timeout=a.timeout)
            (a.out/'native_projection.stdout.txt').write_text(out);(a.out/'native_projection.stderr.txt').write_text(err)
            if rc:print('Source projection error',rc,flush=True)
        if a.native_controller:
            rc,out,err=invoke(install,native,'test_smm143.lua',str(HERE/'smm_trace143.lua'),timeout=a.timeout)
            (a.out/'smm.stdout.txt').write_text(out);(a.out/'smm.stderr.txt').write_text(err)
            print('SMM scope exit',rc,flush=True)
        csv_write(a.out/'PARTIAL_TEST_SUMMARY_143.csv',rows,list(meta)+['suite','scenario_id','repeat','isolation_mode','clock_mode','kind','status','detail','returncode','stdout','stderr','ledger_sha256','template','native_scenario','raw_status','scope_evidence','matrix_field'])
        if a.determinism:
            cases=[c for c,k in list_cases(install,native,'test143.lua',a.timeout) if k=='TEST']
            others=[c for c in cases if c!=LONG]
            variants=[('isolated_1',(LONG,),False),('isolated_2',(LONG,),False),('isolated_trace',(LONG,),True),('long_first',('__order__',LONG,RANGED),False),('after_ranged',('__order__',RANGED,LONG),False),('after_all',('__order__',*others,LONG),False),('reversed',('__order__',*reversed(cases)),False)]
            baseline=None
            for name,args,trace in variants:
                env={'SF_FRAME_LEDGER':'1','COMBO_CSV':'1'}
                if trace:env.update(PLAN_TRACE='1',TRACE141='1')
                rc,out,err=invoke(install,native,'test143.lua',*args,timeout=max(a.timeout,600 if name in ('after_all','reversed') else 120),extra=env)
                (logdir/(name+'.stdout.txt')).write_text(out,encoding='utf-8'); (logdir/(name+'.stderr.txt')).write_text(err,encoding='utf-8')
                if args[0]=='__order__':
                    marker='CASE_BEGIN|'+LONG+'\n'; end='CASE_END|'+LONG
                    if marker in out and end in out: result=out.split(marker,1)[1].split(end,1)[0]
                    else: result=''
                else: result=out
                status,detail=extract_result(result,LONG); data=ledger(result); digest=sha(data.encode()); count=data.count('FRAME_LEDGER,'); trans=data.count('TRANSITION,')
                if baseline is None:baseline=(detail,digest,count,trans)
                det.append({**meta,'scenario_id':LONG,'variant':name,'isolation_mode':'SHARED_ORDER_STRESS' if args[0]=='__order__' else 'FRESH_PROCESS','clock_mode':'FIXED_SIMULATION_CONSTANT_CPU_BOUNDARY','trace':trace,'test_status':status,'status':'PASS' if rc==0 and status=='PASS' and count==750 and (detail,digest,count,trans)==baseline else 'FAIL','frames':count,'transitions':trans,'ledger_sha256':digest,'detail':detail,'returncode':rc})
                print('DETERMINISM',name,det[-1]['status'],count,trans,flush=True)
        if a.shared:
            for suite in suites:
                rc,out,err=invoke(install,native,suite,timeout=max(a.timeout,120))
                (logdir/(suite+'.shared.stdout.txt')).write_text(out,encoding='utf-8');(logdir/(suite+'.shared.stderr.txt')).write_text(err,encoding='utf-8')
                for case,kind in suites[suite]:
                    if kind=='BENCH':continue
                    status,detail=extract_result(out,case)
                    orig=next((x for x in rows if x['suite']==suite and x['scenario_id']==case and x.get('repeat')==1),None)
                    det.append({**meta,'scenario_id':case,'variant':suite+':shared','isolation_mode':'SHARED_ORIGINAL_ORDER','clock_mode':'FIXTURE_OR_NATIVE_CPU','test_status':status,'status':'PASS' if rc==0 and orig and (orig['status'],orig['detail'])==(status,detail) else 'NOT RUN' if not orig else 'FAIL','detail':detail,'returncode':rc})
    fields=list(meta)+['suite','scenario_id','repeat','isolation_mode','clock_mode','kind','status','detail','returncode','stdout','stderr','ledger_sha256','template','native_scenario','raw_status','scope_evidence','matrix_field']
    csv_write(a.out/'TEST_SUMMARY_143.csv',rows,fields)
    if audits:csv_write(a.out/'NATIVE_HELPER_AUDIT_143.csv',audits,list(meta)+['suite','repeat','case','helper','calls','errors','reasons'])
    if det:csv_write(a.out/'DETERMINISTIC_HARNESS_143.csv',det,list(meta)+['scenario_id','variant','isolation_mode','clock_mode','trace','test_status','status','frames','transitions','ledger_sha256','detail','returncode'])
    summary={**meta,'installer_sha256':role['archive_sha256'],'manifest_entries':verified,'compile':comp.stdout.strip(),'suites':{s:dict(collections.Counter(r['status'] for r in rows if r['suite']==s and r['kind']=='TEST')) for s in suites},'determinism':dict(collections.Counter(r['status'] for r in det)),'native_audit_calls':sum(r['calls'] for r in audits),'native_audit_errors':sum(r['errors'] for r in audits),'launcher':'SOURCE_BUILT_C_LIBLUA54' if a.fast_launcher else 'PYTHON_CTYPES_LIBLUA54','production_changed':production_changed,'live':'NOT RUN','luajit':'NOT RUN','log_directory':str(logdir.relative_to(a.out))}
    (a.out/'RUN_METADATA_143.json').write_text(json.dumps(summary,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
    print(json.dumps(summary,indent=2,ensure_ascii=False),flush=True)
    return int(any(r['status'] in {'FAIL','ERROR'} for r in rows+det))
if __name__=='__main__':raise SystemExit(main())
