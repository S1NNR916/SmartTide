#!/usr/bin/env python3
"""Read-only current-candidate adapter. No historical production, no install, no release.
Uses candidate's existing Lua fixtures; paired comparison and native provenance are NOT evaluated.
"""
import argparse, collections, concurrent.futures, csv, hashlib, json, os, platform, re, shutil, stat, subprocess, sys, time, uuid, zipfile
from pathlib import Path, PurePosixPath
sys.dont_write_bytecode = True
ROLE = 'CURRENT_CANDIDATE_ONLY'
SIMPLE_ASSETS_PIN = 'c8187626c421737d30575786220b7e0874fafd7e0052bfdeb91ed6827279dae2'
CURRENT_INPUTS = (
    'assemble_local18.py', 'current_acceptance18.py', 'CURRENT_MATRIX_CASES_143.csv',
    'evidence_b18/PENDING_SCOPE_143.json', 'MELEE_ALL_WEAPON_MATRIX_143.csv',
    'RANGED_ALL_WEAPON_MATRIX_143.csv', 'NATIVE_FIRE_MODE_MATRIX_143.csv',
    'STAFF_ADAPTIVE_CHARGE_143.csv', 'SMM_STAGE_TEST_SUMMARY_143.csv', 'RELEASE_GATE_143.csv',
    'TEST_SUMMARY_143.csv', 'FG_LIFECYCLE_143.csv',
)

def sha(b): return hashlib.sha256(b).hexdigest()
def digest(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def put(p,obj):
    tmp=p.with_suffix(p.suffix+'.tmp'); tmp.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n',encoding='utf-8'); tmp.replace(p)
def read(p): return json.loads(p.read_text(encoding='utf-8'))
def rows(p):
    if not p.exists(): return []
    with p.open(encoding='utf-8',newline='') as f:return list(csv.DictReader(f))
def write_rows(p, rr, fields=None):
    if not rr and not fields:return
    with p.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=fields or list(rr[0]),extrasaction='ignore');w.writeheader();w.writerows(rr)
def append_row(p,row):
    exists=p.exists() and p.stat().st_size>0
    with p.open('a',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(row));
        if not exists:w.writeheader()
        w.writerow(row);f.flush();os.fsync(f.fileno())
def run(cmd, timeout, log):
    started=time.monotonic()
    try:
        r=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=timeout,env={**os.environ,'PYTHONDONTWRITEBYTECODE':'1'})
        rc,stdout,stderr=r.returncode,r.stdout,r.stderr
    except subprocess.TimeoutExpired as e:rc,stdout,stderr=124,e.stdout or b'',(e.stderr or b'')+b'\nTIMEOUT\n'
    except OSError as e:rc,stdout,stderr=127,b'',str(e).encode()
    log.with_suffix('.stdout.txt').write_bytes(stdout);log.with_suffix('.stderr.txt').write_bytes(stderr)
    put(log.with_suffix('.json'),dict(command=[str(x) for x in cmd],returncode=rc,elapsed_s=round(time.monotonic()-started,4),stdout_sha256=sha(stdout),stderr_sha256=sha(stderr)))
    return rc,stdout,stderr

def freeze(archive,work,out):
    archive_sha=digest(archive); seen=set(); result=[]; roots=set()
    with zipfile.ZipFile(archive) as z:
        for i in z.infolist():
            name=i.filename; pp=PurePosixPath(name); parts=pp.parts
            if not parts or pp.is_absolute() or '\\' in name or any(x in ('.','..') or ':' in x or x.endswith(('.', ' ')) for x in parts) or any(ord(c)<32 for c in name) or stat.S_ISLNK(i.external_attr>>16):
                raise ValueError(f'Unsafe archive member: {name}')
            key=pp.as_posix().casefold()
            if key in seen:raise ValueError(f'Duplicate/colliding path: {name}')
            seen.add(key); roots.add(parts[0])
            if not i.is_dir():result.append(dict(path=pp.as_posix(),size=i.file_size,sha256=sha(z.read(i))))
        if len(roots)!=1 or z.testzip() is not None:raise ValueError('Unexpected root or CRC failure')
        root=work/next(iter(roots))
        if not root.exists():
            if any(work.iterdir()):raise ValueError('Use an empty extraction workspace')
            z.extractall(work)
    expected={x['path']:x for x in result}; actual={p.relative_to(work).as_posix():p for p in root.rglob('*') if p.is_file()}
    if set(expected)!=set(actual):raise ValueError('Workspace file inventory differs from the frozen ZIP')
    for key,p in actual.items():
        if p.is_symlink() or p.stat().st_size!=expected[key]['size'] or digest(p)!=expected[key]['sha256']:raise ValueError(f'Workspace bytes differ: {key}')
    inv=out/'archive_inventory.json'
    if inv.exists() and read(inv)!=result:raise ValueError('Output belongs to a different archive inventory')
    if not inv.exists():put(inv,result)
    return root,archive_sha,result

def tree_identity(root, *, posix_order=False):
    files=[p.relative_to(root).as_posix() for p in sorted(root.rglob('*')) if p.is_file()]
    if posix_order:
        files.sort()
    data=''.join(f'{digest(root/p)}  {p}\n' for p in files)
    return sha(data.encode()),data

def harness_identity(validation, paired_identity):
    files=''.join(f'{digest(validation/name)}  {name}\n' for name in sorted(CURRENT_INPUTS))
    return sha((paired_identity+'\n'+files).encode())

def file_receipt(path):
    return dict(name=path.name, bytes=path.stat().st_size, sha256=digest(path)) if path and path.is_file() else None

def execution_checkpoint(directory, name, meta, args=None, env=None):
    path=directory/(name+'.result.json')
    if not path.is_file():return None
    result=read(path)
    if result.get('identity')!=meta or (args is not None and result.get('args')!=list(args)) or (env is not None and result.get('env')!=env):
        raise ValueError(f'Checkpoint identity differs: {path}')
    for kind in ('stdout','stderr'):
        log=directory/(name+'.'+kind+'.txt')
        if not log.is_file() or digest(log)!=result.get(kind+'_sha256'):
            raise ValueError(f'Checkpoint evidence differs: {log}')
    if type(result.get('returncode')) is not int:
        raise ValueError(f'Checkpoint exit code is missing: {path}')
    return result

def save_checkpoint(directory,name,meta,args,env,rc,stdout,stderr):
    # Keep interrupted stdout/stderr separately before retrying an incomplete variant.
    for kind,data in (('stdout',stdout),('stderr',stderr)):
        log=directory/(name+'.'+kind+'.txt')
        if log.exists():log.rename(directory/(log.name+'.incomplete-'+uuid.uuid4().hex))
        log.write_text(data,encoding='utf-8',newline='')
    receipt=directory/(name+'.result.json')
    if receipt.exists():receipt.rename(directory/(receipt.name+'.incomplete-'+uuid.uuid4().hex))
    put(receipt,dict(identity=meta,args=list(args),env=env,returncode=rc,
        stdout_sha256=digest(directory/(name+'.stdout.txt')),stderr_sha256=digest(directory/(name+'.stderr.txt'))))

def stage_files(directory):
    return {p.relative_to(directory).as_posix():digest(p) for p in directory.rglob('*')
            if p.is_file() and p!=directory/'execution_receipt.json'}

def verified_stage(directory, checkpoint):
    path=directory/'execution_receipt.json'
    if not path.is_file():return False
    result=read(path)
    if result.get('identity')!=checkpoint or result.get('files')!=stage_files(directory):
        raise ValueError(f'Stage checkpoint identity or log bytes differ: {directory}')
    return result.get('returncode')==0

def archive_incomplete(directory):
    if directory.exists():directory.rename(directory.with_name(directory.name+'.incomplete-'+uuid.uuid4().hex))

def benchmark_rows(out, filename, checkpoint):
    result=rows(out/filename)
    if result and read(out/'execution_identity.json')!=checkpoint:
        raise ValueError('Benchmark checkpoint identity differs')
    for row in result:
        log=(out/row['evidence']).resolve()
        err=log.with_name(log.name.replace('.stdout.txt','.stderr.txt'))
        if not log.is_relative_to(out.resolve()) or digest(log)!=row['stdout_sha256'] or digest(err)!=row['stderr_sha256']:
            raise ValueError('Benchmark checkpoint log differs')
        if int(row['returncode'])!=0 and row['status']!='ERROR':
            raise ValueError('Benchmark result contradicts process exit')
    return result

def verify_case_row(directory, row, case_key, metadata):
    if (row['suite'], row['scenario_id']) != case_key or any(row[key] != value for key, value in metadata.items()):
        raise ValueError(f'Case checkpoint identity differs: {case_key}')
    if int(row['returncode']) != 0 and row['status'] != 'ERROR':
        raise ValueError(f'Case result contradicts process exit: {case_key}')
    for kind in ('stdout', 'stderr'):
        log = (directory / row[kind]).resolve()
        if not log.is_relative_to(directory.resolve()) or digest(log) != row[kind + '_sha256']:
            raise ValueError(f'Case checkpoint log differs: {case_key}')

def verified_direct(directory, cases, checkpoint):
    records = rows(directory / 'TEST_SUMMARY_143.csv')
    manifest = directory / 'RUN_METADATA_143.json'
    fields = ('build', 'source_sha256', 'harness_sha256')
    expected = dict(role=ROLE, **{key: checkpoint[key] for key in fields},
                    expected_executions=len(cases), execution_identity=checkpoint)
    metadata = read(manifest) if manifest.is_file() else dict(**expected, run_id=uuid.uuid4().hex)
    if any(metadata.get(key) != value for key, value in expected.items()):
        raise ValueError('Direct result checkpoint metadata differs')
    by_case = {(row['suite'], row['scenario_id']): row for row in records}
    if (records and not manifest.is_file()) or len(by_case) != len(records) or not by_case.keys() <= {case.key for case in cases}:
        raise ValueError('Direct result checkpoint inventory differs')
    identity = {key: metadata[key] for key in (*fields, 'role', 'run_id')}
    for key, row in by_case.items():
        verify_case_row(directory, row, key, identity)
    return metadata, by_case

def current_ranged_executor(direct, root, native, out, checkpoint, direct_records):
    directory = out / 'ranged'
    metadata = dict(role=ROLE, **{key: checkpoint[key] for key in ('build', 'source_sha256', 'harness_sha256')})
    receipts = directory / 'cases'
    receipts.mkdir(parents=True, exist_ok=True)

    def execute(case):
        path = receipts / (sha('\0'.join(case.key).encode()) + '.json')
        if path.is_file():
            receipt = read(path)
            if receipt['identity'] != checkpoint:
                raise ValueError('Ranged case belongs to another execution identity')
            row = receipt['row']
            verify_case_row(directory, row, case.key, metadata)
            return row
        prior = direct_records.get(case.key)
        if prior:
            row = dict(prior)
            for kind in ('stdout', 'stderr'):
                source = out / 'direct' / prior[kind]
                destination = directory / 'logs' / source.name
                archive_incomplete(destination)
                shutil.copyfile(source, destination)
                row[kind] = destination.relative_to(directory).as_posix()
        else:
            for kind in ('stdout', 'stderr'):
                archive_incomplete(directory / 'logs' / f'{direct.log_stem(case)}.{kind}.txt')
            row = direct.execute(root, native, case, directory, metadata)
        put(path, dict(identity=checkpoint, origin='direct' if prior else 'ranged', row=row))
        return row

    return execute

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--archive',required=True,type=Path);ap.add_argument('--out',required=True,type=Path);ap.add_argument('--work',type=Path)
    ap.add_argument('--stage',choices=['all','preflight','direct','ranged','supplemental','performance','report'],default='all')
    ap.add_argument('--jobs',type=int,default=min(4,os.cpu_count() or 1));ap.add_argument('--case-limit',type=int,default=0,help='Optional checkpoint bound for direct stage only; 0 means all remaining cases')
    ap.add_argument('--luajit');ap.add_argument('--native-witnesses',type=Path)
    ap.add_argument('--authorize-external-validation',action='store_true',help='Record separate authorization from the user for external execution.')
    a=ap.parse_args();archive=a.archive.resolve(strict=True);out=a.out.resolve();work=(a.work or out.with_name(out.name+'-workspace')).resolve()
    if a.stage!='report' and not a.authorize_external_validation:
        ap.error('External execution requires separate authorization and --authorize-external-validation')
    if a.jobs<1 or a.case_limit<0 or out==work or out.is_relative_to(work) or work.is_relative_to(out):raise ValueError('Invalid jobs, limit or overlapping work/output')
    if archive.is_relative_to(work) or archive.is_relative_to(out):raise ValueError('Keep input outside work and evidence directories')
    out.mkdir(parents=True,exist_ok=True);work.mkdir(parents=True,exist_ok=True)
    p,archive_sha,inventory=freeze(archive,work,out);v=p/'validation';root=p/'install';native=p/'native_source/Darktide-Source-Code-1.14.1';h=v/'harness'
    sys.path[:0]=[str(v),str(h)]
    import direct, paired_b18 as paired, run_offline as runner, finalize_installer18 as finalizer, final_acceptance18 as acceptance, ranged_scope18 as ranged, native_inventory
    from assemble_local18 import dependency_fingerprint
    install_manifest=runner.install_manifest_path(root)
    required=['AGENTS.md','README.md','validation/WORK_STATE.md','validation/CURRENT_SCOPE_143.json','validation/RUN_OFFLINE.md','validation/LIVE_TEST_PLAN.md','validation/STATUS.md','validation/candidate_identity.json','install/MODPACK_VERSION.json',install_manifest.relative_to(p).as_posix()]
    missing=[x for x in required if not (p/x).is_file()]
    version=read(root/'MODPACK_VERSION.json');candidate_identity=read(v/'candidate_identity.json')
    source=finalizer.sha(finalizer.source_inventory(root).encode());harness=harness_identity(v,paired.identity());raw_install,raw_manifest=tree_identity(root);native_sha,native_manifest=tree_identity(native,posix_order=True)
    (out/'actual_install_manifest.txt').write_text(raw_manifest,encoding='utf-8');(out/'actual_native_manifest.txt').write_text(native_manifest,encoding='utf-8')
    (out/'canonical_source_manifest.txt').write_text(finalizer.source_inventory(root),encoding='utf-8')
    actual={path:digest for digest,path in (line.split('  ',1) for line in raw_manifest.splitlines()) if root/path!=install_manifest}
    declared_lines=install_manifest.read_text(encoding='utf-8').splitlines();declared={line.split('  ',1)[1]:line.split('  ',1)[0] for line in declared_lines}
    manifest_diff=[dict(path=k,declared=declared.get(k,''),actual=actual.get(k,''),status='EXTRA' if k not in declared else 'MISSING' if k not in actual else 'MISMATCH') for k in sorted(actual.keys()|declared.keys()) if actual.get(k)!=declared.get(k)]
    write_rows(out/'manifest_differences.csv',manifest_diff,['path','declared','actual','status'])
    active=[l.strip() for l in (root/'mods/mod_load_order.txt').read_text(encoding='utf-8-sig').splitlines() if l.strip() and not l.strip().startswith('--')]
    mods=root/'mods';sa=mods/'SimpleAssets';io=mods/'InformationOverload';sa_files=[x for x in sa.rglob('*') if x.is_file()];sa_lua=list(sa.rglob('*.lua'));dll=sa/'bin/simple-assets-runtime.dll';sa_order=active.count('SimpleAssets')==1 and 'InformationOverload' in active and active.index('SimpleAssets')<active.index('InformationOverload')
    sa_metadata=version.get('local_components',{}).get('SimpleAssets',{})
    sa_file_records={file.relative_to(sa).as_posix():digest(file) for file in sa_files}
    sa_ok=(len(sa_files)==40 and len(sa_lua)==19 and (sa/'SimpleAssets.mod').is_file()
        and dll.is_file() and dll.stat().st_size==6537976 and sa_order
        and sa_metadata.get('installed') is True and sa_metadata.get('archive_sha256')==SIMPLE_ASSETS_PIN
        and sa_metadata.get('files_sha256')==dependency_fingerprint(sa)
        and candidate_identity.get('simple_assets_files')==sa_file_records)
    active_missing=[x for x in active if not (mods/x).is_dir() or not (mods/x/(x+'.mod')).is_file()]
    case_inventory=direct.inventory(v);scope=read(v/'CURRENT_SCOPE_143.json');ledger=scope['b18_completion_inventory']['requirement_status'];marker=(root/finalizer.MARKER).read_bytes().splitlines(keepends=True)[1]
    identity=dict(scope=ROLE,archive=str(archive),archive_sha256=archive_sha,files=len(inventory),build=version['build'],source_sha256=source,harness_sha256=harness,raw_install_tree_sha256=raw_install,native_tree_manifest_sha256=native_sha,native_provenance='NOT_VERIFIED_NO_AUTHENTICATED_GIT_OR_ORIGINAL_ARCHIVE',adapter_sha256=digest(Path(__file__)),active_mods=len(active),mod_directories=sum(x.is_dir() for x in mods.iterdir()),lua_files=len(list(mods.rglob('*.lua'))),simpleassets=dict(files=len(sa_files),lua=len(sa_lua),dll_bytes=dll.stat().st_size if dll.is_file() else 0,correct_order=sa_order,metadata=version.get('local_components',{}).get('SimpleAssets'),presence_complete=sa_ok,provenance='NOT_VERIFIED'),active_missing_entry=active_missing,duplicate_active=len(active)-len(set(active)),missing_required=missing,manifest_declared=len(declared_lines),manifest_actual=len(actual),manifest_differences=len(manifest_diff),manifest_duplicates=len(declared_lines)-len(declared),declared_source_sha256=version.get('source_sha256'),supplied_candidate_identity=candidate_identity,betterinventory_excluded_line=marker.decode('utf-8',errors='replace').strip(),betterinventory_actual_sha256=digest(root/finalizer.MARKER),direct_required=len(case_inventory),implementation_counts=dict(collections.Counter(x['implementation'] for x in ledger)),toolchain=dict(platform=platform.platform(),python=sys.version,cpus=os.cpu_count(),jobs=a.jobs,disk_free=shutil.disk_usage(out).free,cc=shutil.which('cc'),luajit=shutil.which(a.luajit or 'luajit')))
    exact_identity=dict(source_sha256=source,harness_sha256=harness,raw_install_tree_sha256=raw_install,
        native_tree_manifest_sha256=native_sha,betterinventory_actual_sha256=digest(root/finalizer.MARKER),
        install_manifest_sha256=digest(install_manifest))
    exact_counts=version.get('active_mods')==len(active) and version.get('physical_mod_folders')==identity['mod_directories'] and version.get('lua_source_files')==identity['lua_files']
    identity['package_status']='COMPLETE_PRESENCE_ONLY' if (sa_ok and exact_counts and not active_missing
        and not missing and not manifest_diff and not identity['manifest_duplicates'] and not identity['duplicate_active']
        and version.get('source_sha256')==source and all(candidate_identity.get(k)==val for k,val in exact_identity.items())) else 'PACKAGE_INCOMPLETE'
    old=out/'identity.json'
    previous={}
    if old.exists():
        previous=read(old)
        for k in ('archive_sha256','source_sha256','harness_sha256','raw_install_tree_sha256','native_tree_manifest_sha256'):
            if previous[k]!=identity[k]:raise ValueError('Output identity mismatch: '+k)
    write_rows(out/'direct_inventory.csv',[dict(suite=c.suite,scenario_id=c.scenario,group=c.group) for c in case_inventory]);write_rows(out/'implementation_ledger.csv',ledger)
    native_inventory.inventory(native,out)
    meta=dict(build=version['build'],source_sha256=source,harness_sha256=harness)
    cc=shutil.which('cc')
    jit=shutil.which(a.luajit or 'luajit')
    if a.stage=='report' and previous.get('execution_toolchain'):
        toolchain=previous['execution_toolchain']
    else:
        toolchain=dict(python=sys.version,compiler=file_receipt(Path(cc).resolve() if cc else None),
                       luajit=file_receipt(Path(jit).resolve() if jit else None))
    identity['execution_toolchain']=toolchain
    checkpoint={**meta,'archive_sha256':archive_sha,'toolchain':toolchain}
    identity['execution_checkpoint']=previous.get('execution_checkpoint',checkpoint)
    put(old,identity)
    witnesses=acceptance.required_witnesses(v/'CURRENT_SCOPE_143.json',v/'MELEE_ALL_WEAPON_MATRIX_143.csv')
    put(out/'native_witness_results.json',acceptance.witness_rows(witnesses,witnesses.keys(),a.native_witnesses.resolve(strict=True) if a.native_witnesses else None,meta,out/'native_witness_raw'))
    if a.stage!='report' and identity['package_status']=='COMPLETE_PRESENCE_ONLY':
        # Never execute candidate Windows binaries. This is only the existing C fixture launcher.
        exe=out/'lua_runner'
        launcher_receipt=out/'launcher_receipt.json'
        launcher_meta=dict(compiler=toolchain['compiler'],source=digest(h/'lua_runner.c'))
        if not cc:raise RuntimeError('A C compiler is required for the controlled Lua 5.4 launcher')
        if not launcher_receipt.exists() or read(launcher_receipt)!=dict(**launcher_meta,launcher=file_receipt(exe)):
            rc,_,_=run([cc,'-O2',h/'lua_runner.c','-Wl,-l:liblua5.4.so.0','-o',exe],60,out/'launcher_build')
            if rc:raise RuntimeError('Existing C launcher could not be built')
            put(launcher_receipt,dict(**launcher_meta,launcher=file_receipt(exe)))
        checkpoint['launcher']=file_receipt(exe)
        identity['execution_checkpoint']=checkpoint
        put(old,identity)
        runner.LAUNCHER=exe
        # Keep a compile-only LuaJIT check distinct from Lua 5.4. No chunks invoked.
        jit_status='BLOCKED'
        if jit:
            rc,stdout,stderr=run([jit,'-v'],30,out/'luajit_version')
            if rc==0 and re.search(rb'LuaJIT 2\.1(?:\D|$)',stdout+stderr):
                prev=out/'luajit_stage.json'
                jit_log=out/'luajit.log'
                if prev.exists() and read(prev).get('identity')==checkpoint and read(prev).get('log')==file_receipt(jit_log):jit_status=read(prev)['status']
                else:jit_status=acceptance.compile_luajit(root,jit,out/'luajit.log')
                put(prev,dict(status=jit_status,identity=checkpoint,log=file_receipt(jit_log)))
            else: (out/'luajit.log').write_text('BLOCKED: executable is not verified LuaJIT 2.1\n')
        else:
            if not (out/'luajit.log').exists():acceptance.compile_luajit(root,None,out/'luajit.log')
        syntax_log=out/'syntax.log'
        syntax_receipt=out/'syntax_receipt.json'
        if not syntax_receipt.exists() or read(syntax_receipt).get('identity')!=checkpoint or read(syntax_receipt).get('log')!=file_receipt(syntax_log):
            rc,stdout,stderr=run([sys.executable,h/'lua54.py','compile',root],120,out/'syntax_execution');syntax_log.write_bytes(stdout+stderr)
            put(syntax_receipt,dict(identity=checkpoint,returncode=rc,log=file_receipt(syntax_log)))
        syntax_ok=read(syntax_receipt)['returncode']==0 and bool(re.search(r'^COMPILE \d+ ERRORS 0$',syntax_log.read_text(),re.M))
        print('PREFLIGHT',identity['package_status'],'LuaJIT',jit_status,'Lua54',syntax_ok,'direct',len(case_inventory),flush=True)
        if syntax_ok and a.stage in ('all','direct'):
            location=out/'direct';location.mkdir(exist_ok=True);(location/'logs').mkdir(exist_ok=True)
            csvpath=location/'TEST_SUMMARY_143.csv';mp=location/'RUN_METADATA_143.json'
            rm,done=verified_direct(location,case_inventory,checkpoint)
            # Prioritize the existing smoke, F/G, loader/lifecycle and recent focused cases.
            # No case removed. All remaining cases use direct.execute unmodified.
            priority=lambda c: (0 if c.suite in ('test_fg16.lua','staff_override18.lua','camera_generation18.lua') or any(k in c.scenario.lower() for k in ('dmf','heap','memory','loader','manual_object','gauntlet','assail')) else 1)
            pending=sorted((c for c in case_inventory if c.key not in done),key=priority)
            if a.case_limit:pending=pending[:a.case_limit]
            rm.update(state='RUNNING',actual_executions=len(done));put(mp,rm)
            execution_meta={k:rm[k] for k in ('role','build','source_sha256','harness_sha256','run_id')}
            with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
                for row in pool.map(lambda c:direct.execute(root,native,c,location,execution_meta),pending):
                    append_row(csvpath,row);done[row['suite'],row['scenario_id']]=row
                    if len(done)%100==0:print('DIRECT',len(done),'/',len(case_inventory),dict(collections.Counter(x['status'] for x in done.values())),flush=True)
            rm.update(state='COMPLETED' if len(done)==len(case_inventory) else 'CHECKPOINT',actual_executions=len(done),counts=dict(collections.Counter(x['status'] for x in done.values())));put(mp,rm)
            print('DIRECT',rm['state'],rm['actual_executions'],rm['counts'],flush=True)
        if syntax_ok and a.stage in ('all','ranged'):
            location=out/'ranged'
            if not verified_stage(location,checkpoint):
                _,done=verified_direct(out/'direct',case_inventory,checkpoint)
                execute_case=current_ranged_executor(direct,root,native,out,checkpoint,done)
                required_ranged=[(r['template'],r['matrix_field']) for r in rows(v/'REMAINING_MATRIX_SCOPE_143.csv') if r['scope']=='RANGED']
                # Explicit execution-only: the embedded native tree is not a trusted Git proof.
                ranged.run(required_ranged,root,native,location,a.jobs,repo=p,native_ref=None,
                           verify_proofs=False,harness_sha256=harness,execute_case=execute_case)
                put(location/'execution_receipt.json',dict(identity=checkpoint,returncode=0,files=stage_files(location)))
        if syntax_ok and a.stage in ('all','supplemental'):
            location=out/'supplemental'
            location.mkdir(exist_ok=True)
            supplemental_checkpointed(root,native,runner,meta,checkpoint,location)
        if a.stage in ('all','performance'):
            _,checked=verified_direct(out/'direct',case_inventory,checkpoint)
            dr=list(checked.values())
            smm=verified_smm_rows(out/'supplemental',checkpoint)
            det=determinism_raw_accounting(out,identity)
            applicable_failures=any(row['status'] in ('FAIL','ERROR') for row in dr+smm+det)
            # Timing an incomplete install is not acceptance. Don't run expensive dependent stages after real errors.
            if not (identity['package_status']=='COMPLETE_PRESENCE_ONLY' and jit_status=='PASS'
                    and syntax_ok and len(dr)==len(case_inventory) and not applicable_failures):
                put(out/'performance_status.json',dict(status='BLOCKED_PREREQUISITES',reason='Complete package, real LuaJIT PASS and complete direct execution with no observed dependent fixture failures are required'))
            else:
                put(out/'performance_status.json',dict(status='ATTEMPTED',identity=checkpoint))
                benchmark(root,native,runner,paired,meta,checkpoint,out/'benchmarks')
                profile=out/'profile'
                if not verified_stage(profile,checkpoint):
                    archive_incomplete(profile)
                    rc,_,_=run([sys.executable,h/'run_hot_path_profile143.py','--install-root',root,
                        '--native-root',native,'--launcher',exe,'--out',profile],900,out/'profile_execution')
                    profile.mkdir(exist_ok=True)
                    put(profile/'execution_receipt.json',dict(identity=checkpoint,returncode=rc,files=stage_files(profile)))
    report(out,v,case_inventory,identity,scope)
    disposition=read(out/'summary.json')['disposition']
    return 0 if disposition=='READY_FOR_USER_ACCEPTANCE_CURRENT_ONLY' else 1 if disposition=='CURRENT_ONLY_FAILED' else 2

def determinism_raw_accounting(out,identity):
    loc=out/'supplemental'/identity['build'];result=[]
    for variant in ('isolated_1','isolated_2','isolated_trace','long_first','after_ranged','after_all','reversed'):
        log=loc/(variant+'.stdout.txt');err=loc/(variant+'.stderr.txt');obs=loc/(variant+'.result.json');raw='';detail='';frames=0;transitions=0;digest_value='';rc='UNKNOWN';status='NOT_ATTEMPTED';evidence='';stdout_sha='';stderr_sha=''
        if log.exists() and err.exists():
            from run_offline import extract_result,ledger,LONG
            text=log.read_text(encoding='utf-8');segment=text if variant.startswith('isolated') else text.partition('CASE_BEGIN|'+LONG+'\n')[2].partition('CASE_END|'+LONG)[0]
            raw,detail=extract_result(segment,LONG);lg=ledger(segment);frames=lg.count('FRAME_LEDGER,');transitions=lg.count('TRANSITION,');digest_value=sha(lg.encode());evidence=log.relative_to(out).as_posix();stdout_sha=digest(log);stderr_sha=digest(err);status='NOT_VERIFIED'
            if obs.exists():
                ob=execution_checkpoint(loc,variant,identity['execution_checkpoint'])
                args=ob['args']
                if not args or (variant.startswith('isolated') and args!=[LONG]) or (not variant.startswith('isolated') and (args[0]!='__order__' or LONG not in args[1:])):
                    raise ValueError(f'Invalid determinism case: {variant}')
                rc=ob['returncode'];status='PASS' if rc==0 and raw=='PASS' and frames==750 and transitions==48 else 'FAIL'
        result.append(dict(variant=variant,status=status,raw_status=raw,returncode=rc,frames=frames,transitions=transitions,ledger_sha256=digest_value,detail=detail,evidence=evidence,stdout_sha256=stdout_sha,stderr_sha256=stderr_sha))
    reference=result[0]
    for row in result:
        if row['status']=='PASS' and any(row[k]!=reference[k] for k in ('frames','transitions','ledger_sha256','detail')):row['status']='FAIL'
    write_rows(out/'DETERMINISM_CHECKPOINT_ACCOUNTING.csv',result)
    return result

SMM_ARGS = ('test_smm143.lua', 'smm_trace143.lua')


def verified_smm_rows(out, checkpoint):
    directory = out / checkpoint['build']
    smm = execution_checkpoint(directory, 'smm', checkpoint, SMM_ARGS, {})
    if not smm:
        return []
    meta = {key: checkpoint[key] for key in ('build', 'source_sha256', 'harness_sha256')}
    log=directory/'smm.stdout.txt';rr=[]
    rc=smm['returncode']
    for line in log.read_text(encoding='utf-8').splitlines():
        if line.startswith('SMM_TEST|'):
            _,case,status,detail=line.split('|',3)
            rr.append(dict(role=ROLE,**meta,scenario_id=case,status='ERROR' if rc else status,detail=detail,
                returncode=rc,evidence=log.relative_to(out).as_posix(),stdout_sha256=smm['stdout_sha256']))
    return rr


def supplemental_checkpointed(root,native,runner,meta,checkpoint,out):
    directory=out/meta['build'];directory.mkdir(exist_ok=True)
    smm=execution_checkpoint(directory,'smm',checkpoint,SMM_ARGS,{})
    if not smm or smm['returncode'] in (124,127):
        rc,stdout,stderr=runner.invoke(root,native,SMM_ARGS[0],str(runner.HERE/SMM_ARGS[1]),timeout=120)
        save_checkpoint(directory,'smm',checkpoint,SMM_ARGS,{},rc,stdout,stderr)
    rr = verified_smm_rows(out, checkpoint)
    if not rr:raise RuntimeError('No SmartMatchmaking results; see the native fixture exit receipt')
    write_rows(out/'SMM_STAGE_TEST_SUMMARY_143.csv',rr)
    cases=[c for c,k in runner.list_cases(root,native,'test143.lua',120) if k=='TEST'];others=[c for c in cases if c!=runner.LONG]
    variants=[('isolated_1',(runner.LONG,),False),('isolated_2',(runner.LONG,),False),('isolated_trace',(runner.LONG,),True),('long_first',('__order__',runner.LONG,runner.RANGED),False),('after_ranged',('__order__',runner.RANGED,runner.LONG),False),('after_all',('__order__',*others,runner.LONG),False),('reversed',('__order__',*reversed(cases)),False)]
    for name,args,trace in variants:
        env={'SF_FRAME_LEDGER':'1','COMBO_CSV':'1'}
        if trace:env.update(PLAN_TRACE='1',TRACE141='1')
        completed=execution_checkpoint(directory,name,checkpoint,args,env)
        if completed and completed['returncode'] not in (124,127):continue
        rc,stdout,stderr=runner.invoke(root,native,'test143.lua',*args,timeout=600,extra=env)
        save_checkpoint(directory,name,checkpoint,args,env,rc,stdout,stderr)
        print('DETERMINISM',name,rc,flush=True)
    rr=determinism_raw_accounting(out.parent,dict(build=meta['build'],execution_checkpoint=checkpoint))
    write_rows(out/'DETERMINISTIC_HARNESS_143.csv',rr)

def benchmark(root,native,runner,paired,meta,checkpoint,out):
    """Only orchestration differs: one role, same catalog, 5 rounds, 140 iterations, original markers."""
    out.mkdir(exist_ok=True);catalog=read(runner.HERE/'benchmark_inventory143.json')['categories'];keys=[(r['suite'],r['scenario_id']) for r in catalog]
    if len(set(keys))!=len(keys):raise ValueError('Duplicate benchmark category')
    listed={(suite,c) for suite in runner.SUITES for c,k in runner.list_cases(root,native,suite,60) if k=='BENCH'}
    if not {x for x in keys if x[0] in runner.SUITES}<=listed:raise ValueError('Unregistered benchmark category')
    eq=[('benchmark_scopes143.lua',c) for c in ('bench_full_build_plan','bench_full_special_build_plan','bench_full_update_plan','bench_native_decision_plan')]
    for mode,categories,filename in [('direct',keys,'DIRECT_BENCHMARK_MEASUREMENTS_143.csv'),('equal_work',eq,'CONTROLLED_EQUAL_WORK_143.csv')]:
        dest=out/filename;old=benchmark_rows(out,filename,checkpoint)
        done={(int(r['pair']),r['suite'],r['scenario_id']) for r in old}
        checkpoint_path=out/'execution_identity.json'
        if checkpoint_path.exists() and read(checkpoint_path)!=checkpoint:raise ValueError('Benchmark checkpoint identity differs')
        put(checkpoint_path,checkpoint)
        if len(done)!=len(old):raise ValueError('Duplicate benchmark checkpoint')
        for r in old:
            if (r['suite'],r['scenario_id']) not in categories or not 1<=int(r['pair'])<=5:
                raise ValueError('Unexpected benchmark case in checkpoint')
        for n in range(1,6):
            rid=uuid.uuid4().hex;logdir=out/mode/f'round_{n:02d}';logdir.mkdir(parents=True,exist_ok=True)
            for suite,case in categories:
                if (n,suite,case) in done:continue
                args=(case,) if mode=='direct' else ('__equal_work__',case);start=time.monotonic()
                rc,stdout,stderr=runner.invoke(root,native,suite,*args,timeout=90,extra={'BENCH_ITERATIONS':'140'})
                log=paired.save_logs(logdir,f'{ROLE}__{suite[:-4]}__{case}',stdout,stderr);err=log.with_name(log.name.replace('.stdout.txt','.stderr.txt'));status,detail=runner.extract_result(stdout,case)
                marker=[l for l in stdout.splitlines() if l.startswith(f'CONTROLLED_EQUAL_WORK|{case}|')]
                if rc or (mode=='equal_work' and len(marker)!=1):status='ERROR'
                m=dict(re.findall(r'(\w+)=([\d.]+)',detail));row=dict(role=ROLE,**meta,pair=n,run_id=rid,suite=suite,scenario_id=case,status=status,returncode=rc,attempted=m.get('iterations',''),verified=m.get('verified',''),cpu_s=m.get('cpu_s',''),budget_stops=m.get('budget_stops',''),native_helpers=m.get('native_helpers',''),cache_reuse=m.get('cache_reuse',''),clock_mode=marker[0] if marker else mode,detail=detail,evidence=log.relative_to(out).as_posix(),stdout_sha256=digest(log),stderr_sha256=digest(err),elapsed_s=round(time.monotonic()-start,5))
                append_row(dest,row)
            print('BENCHMARK',mode,n,flush=True)

def report(out,v,cases,identity,scope):
    checkpoint=identity['execution_checkpoint']
    _,by=verified_direct(out/'direct',cases,checkpoint)
    direct_rows=list(by.values())
    ranged_rows=rows(out/'ranged/RANGED_SCOPE_143.csv') if verified_stage(out/'ranged',checkpoint) else []
    rmap={(r['template'],r['field']):r for r in ranged_rows}
    current_fields=rows(v/'CURRENT_MATRIX_CASES_143.csv')
    matrices={}
    for name in ('MELEE','RANGED'):
        rr=[]
        for x in current_fields:
            if x['matrix']!=name:continue
            key=x['template'],x['field'];case=(x['suite'],x['scenario_id']) if x['suite'] else None
            cur=by.get(case);r=rmap.get(key) if name=='RANGED' else None
            status='NOT_VERIFIED';raw='';evidence='';reason='No authenticated current proof or mapped execution';suite='';scenario=''
            if cur:
                suite,scenario=case;raw=cur['status'];status=raw if raw!='NOT_APPLICABLE' else 'NOT_VERIFIED';evidence='direct/'+cur['stdout'];reason='Existing field-to-fixture mapping; fresh controlled result, not live proof'
            elif case:status='NOT_ATTEMPTED';suite,scenario=case;reason='Mapped direct case not yet executed'
            if not cur and r and (not case or (r['suite'], r['scenario_id']) == case):
                suite,scenario=r['suite'],r['scenario_id'];raw=r['raw_status'];status=r['status'];evidence='ranged/'+r['evidence'] if r['evidence'] else '';reason=r['detail']
                if status=='NOT_APPLICABLE':status='NOT_VERIFIED'
            if x['requires_native_absence_proof']=='yes' and status not in ('FAIL','ERROR'):
                status='NOT_VERIFIED';reason='Native absence requires authenticated proof'
            rr.append(dict(template=key[0],matrix_field=key[1],suite=suite,scenario_id=scenario,status=status,raw_status=raw,evidence=evidence,reason=reason))
        write_rows(out/f'CURRENT_{name}_MATRIX.csv',rr);matrices[name]=dict(collections.Counter(r['status'] for r in rr))
    # Extract actual exact native-shot markers. Historical 2286 rows remain a reference, never fresh evidence.
    observations=[]; raw_by_scenario=collections.defaultdict(list); invalid_fire=[]
    for r in direct_rows:
        if r['suite'] not in ('test_native_ranged143.lua','native_projection/specialized/test_native_ranged143.lua','staff_override18.lua'):continue
        raw=(out/'direct'/r['stdout']).read_text(encoding='utf-8'); marker=re.search(r'(?:^|; )native_shot_identities=([^;\n]+)',raw)
        if not marker:continue
        template=r['scenario_id'].split('__',1)[0]
        for occurrence,token in enumerate(marker.group(1).split('~'),1):
            parts=token.split(',')
            if len(parts)!=9:
                invalid_fire.append(dict(scenario_id=r['scenario_id'],token=token,evidence='direct/'+r['stdout']));continue
            action,index,config,family,cadence,special,start,context,terminal=parts
            row=dict(source_sha256=identity['source_sha256'],harness_sha256=identity['harness_sha256'],suite=r['suite'],template=template,scenario_id=r['scenario_id'],occurrence=occurrence,action=action,index=index,configuration_identity=config,family=family,cadence=cadence,special=special,start_t=start,context=context,terminal=terminal,fixture_status=r['status'],evidence='direct/'+r['stdout'],stdout_sha256=r['stdout_sha256'])
            observations.append(row);raw_by_scenario[r['scenario_id']].append(row)
    write_rows(out/'CURRENT_NATIVE_FIRE_OBSERVATIONS.csv',observations,fields=list(observations[0]) if observations else ['scenario_id','evidence']);write_rows(out/'FIRE_MARKER_PARSE_ISSUES.csv',invalid_fire,['scenario_id','token','evidence'])
    fire=[]
    for x in rows(v/'NATIVE_FIRE_MODE_MATRIX_143.csv'):
        keys=('template','scenario_id','action','index','configuration_identity','family','cadence','special')
        matching=[r for r in raw_by_scenario[x['scenario_id']] if all(r[k]==x[k] for k in keys)]
        fire.append(dict(historical_role=x['role'],template=x['template'],scenario_id=x['scenario_id'],action=x['action'],index=x['index'],configuration_identity=x['configuration_identity'],family=x['family'],cadence=x['cadence'],special=x['special'],status='HISTORICAL_REFERENCE_ONLY',fresh_matching_controlled_markers=len(matching),fresh_fixture_status=';'.join(sorted({r['fixture_status'] for r in matching})),evidence=';'.join(sorted({r['evidence'] for r in matching}))))
    write_rows(out/'CURRENT_FIRE_MODE_INVENTORY.csv',fire)
    fg=[]; pending=read(v/'evidence_b18/PENDING_SCOPE_143.json'); fg_required=[]
    for x in pending['fg']:
        key=('test_fg16.lua',f"fg18_full_{x['class']}_{x['slot']}_{x['ability']}");fg_required.append(key);r=by.get(key,{})
        fg.append(dict(ability=x['ability'],class_name=x['class'],slot=x['slot'],row_kind='HISTORICAL_ROUTE_INVENTORY',suite=key[0],scenario_id=key[1],status=r.get('status','NOT_ATTEMPTED'),evidence='direct/'+r['stdout'] if r else '',reason=r.get('detail','No matching executed full route fixture')))
    write_rows(out/'CURRENT_FG_INVENTORY.csv',fg)
    # Preserve the original separate four input-contract rows without counting them as 56 full routes.
    write_rows(out/'HISTORICAL_FG_CONTRACT_INVENTORY.csv',[dict(ability=x['ability'],class_name=x['class_name'],slot=x['slot'],row_kind=x['row_kind'],status='HISTORICAL_REFERENCE_ONLY') for x in rows(v/'FG_LIFECYCLE_143.csv') if x['row_kind']!='ROUTE_INVENTORY'])
    dr=collections.Counter(r['status'] for r in direct_rows);dr['NOT_ATTEMPTED']=len(cases)-len(direct_rows)
    unresolved=[dict(suite=c.suite,scenario_id=c.scenario,group=c.group,status=by.get(c.key,{}).get('status','NOT_ATTEMPTED')) for c in cases]
    write_rows(out/'CURRENT_CASE_ACCOUNTING.csv',unresolved)
    smm=verified_smm_rows(out/'supplemental',checkpoint)
    det=determinism_raw_accounting(out,identity)
    bench=benchmark_rows(out/'benchmarks','DIRECT_BENCHMARK_MEASUREMENTS_143.csv',checkpoint)
    eq=benchmark_rows(out/'benchmarks','CONTROLLED_EQUAL_WORK_143.csv',checkpoint)
    prof=rows(out/'profile/HOT_PATH_PROFILE_RUNS_143.csv') if verified_stage(out/'profile',checkpoint) else []
    bench_required=len(read(v/'harness/benchmark_inventory143.json')['categories'])*5
    witness=read(out/'native_witness_results.json');jit='NOT_ATTEMPTED'
    jit_stage=out/'luajit_stage.json'
    if jit_stage.exists() and read(jit_stage).get('identity')==checkpoint and read(jit_stage).get('log')==file_receipt(out/'luajit.log'):
        jit=read(jit_stage)['status']
    elif (out/'luajit.log').exists():jit='BLOCKED'
    syntax=(out/'syntax.log').read_text().strip() if (out/'syntax.log').exists() else 'NOT_ATTEMPTED'
    def cnt(rr):return dict(collections.Counter(r['status'] for r in rr))
    historic=[]; raw_historical=rows(v/'RELEASE_GATE_143.csv'); historical_cases=rows(v/'TEST_SUMMARY_143.csv')
    oldkeys=lambda predicate:[(r['suite'],r['scenario_id']) for r in historical_cases if predicate(r)]
    def observed(keys):
        keys=list(dict.fromkeys(keys)); counts=collections.Counter(by.get(k,{}).get('status','NOT_ATTEMPTED') for k in keys)
        status='PASS_CONTROLLED' if keys and counts['PASS']==len(keys) else 'FAIL' if counts['FAIL'] or counts['ERROR'] else 'NOT_VERIFIED'
        return status, f"{counts['PASS']}/{len(keys)} controlled PASS; {dict(counts)}"
    camera={k[1] for k in oldkeys(lambda x:'full_native_camera_' in x['scenario_id'])}|set(pending['camera']);camera_keys=[('camera_generation18.lua' if n.endswith('_native_generation') else 'test_production143.lua',n) for n in sorted(camera)]
    owner_names={'melee_nearer_target_during_commitment','melee_bounded_candidate_pool_keeps_exact_owner','ranged_full_native_camera_60_135'}
    melee_templates=sorted({x['template'] for x in rows(v/'MELEE_ALL_WEAPON_MATRIX_143.csv')});ranged_templates=sorted({x['template'] for x in rows(v/'RANGED_ALL_WEAPON_MATRIX_143.csv')})
    melee_input=[('test143.lua',f'native_matrix_melee_{t}_offensive_wait16') for t in melee_templates]+[('test143.lua',f'native_matrix_melee_{t}_input_{b}') for t in melee_templates for b in ('owned_windup','manual_fallback','generation','equipment')]
    ranged_input=[('test_production143.lua',f'native_matrix_ranged_{t}_input_{b}') for t in ranged_templates for b in ('competing_primary','generation','equipment')]
    fallback={'autogun_p1_m1','autogun_p3_m1','lasgun_p1_m1'}
    ranged_input += [('test_native_ranged143.lua',f'{t}__responsive_physical_fallback_after_settle') if t in fallback else ('test_production143.lua',f'native_matrix_ranged_{t}_input_manual_fallback') for t in ranged_templates]
    staff=[]
    for x in rows(v/'STAFF_ADAPTIVE_CHARGE_143.csv'):
        k=('staff_override18.lua' if x['scenario']=='manual_override' else 'native_projection/specialized/test_native_ranged143.lua',x['scenario_id']);r=by.get(k,{})
        status=r.get('status','NOT_ATTEMPTED')
        if status=='PASS' and x['scenario']=='manual_override' and not all(t in r['detail'] for t in ('equipment_switch=OBSERVED','independent_native_ack=true')):status='NOT_VERIFIED'
        staff.append(dict(template=x['template'],scenario=x['scenario'],suite=k[0],scenario_id=k[1],status=status,evidence='direct/'+r['stdout'] if r else '',detail=r.get('detail','No matching current result')));ranged_input.append(k)
    write_rows(out/'CURRENT_STAFF_ACCOUNTING.csv',staff)
    special=oldkeys(lambda r:r['scenario_id'].startswith(('guard_native_','special_native_')))
    for owner in ('finish','dodge'):
        for c in pending[owner]:
            boundary=c.removeprefix('UNEXECUTED_SCOPE_');special.append(('test143.lua','finish_secondary_melee_record' if (owner,boundary)==('finish','different_top_threat_identity') else f'{owner}_cross_owner_{boundary}'))
    original={
      'integrity_and_lua54':('FAIL' if identity['package_status']!='COMPLETE_PRESENCE_ONLY' else 'NOT_VERIFIED',f"manifest differences={identity['manifest_differences']}; {syntax}"),
      'actual_production_diff':('NOT_EVALUATED_NO_BASELINE','Current raw and canonical fingerprints recorded; paired direct diff intentionally excluded'),
      'no_new_regression':('NOT_EVALUATED_NO_BASELINE','No old production role executed; no no-regression claim'),
      'determinism':('NOT_VERIFIED',f"current variants {cnt(det)}; paired condition NOT_EVALUATED_NO_BASELINE"),
      'melee_local_360':observed(oldkeys(lambda r:r['scenario_id'].startswith('melee_azimuth_'))),
      'ranged_local_360':observed(oldkeys(lambda r:r['scenario_id'].startswith('ranged_sensor_azimuth_'))),
      'common_target_owner':observed(oldkeys(lambda r:r['scenario_id'].startswith('common_target_owner_') or r['scenario_id'] in owner_names)),
      'ranged_confirmed_auto_primary_conflict':observed([('test_production143.lua','ranged_controller_confirmed_auto_primary_conflict')]),
      'native_melee_matrix':('NOT_VERIFIED',str(matrices['MELEE'])),
      'native_ranged_matrix':('NOT_VERIFIED',str(matrices['RANGED'])),
      'continuous_melee_terminal':observed([c.key for c in cases if (c.scenario.startswith('native_matrix_melee_') and c.scenario.endswith(('_continuous','_natural_completion'))) or c.scenario in {'real_planner_long_fixed_timeline','real_defense_preemption_witness_310','real_defense_preemption_witness_520','real_terminal_native_rejection','real_terminal_manual_interruption'}]),
      'cache_and_budget_full_scope':observed(oldkeys(lambda r:r['scenario_id'].startswith(('real_cache_invalidation_','real_cache_generation_')) or r['scenario_id'] in {'real_update_preparation_budget','real_planner_negative_cache_invalidation','real_planner_positive_cache_invalidation','real_planner_current_context_changed'})),
      'all_executed_candidate_cases':observed([(x['suite'],x['scenario_id']) for x in pending['canonical']]+fg_required),
      'complete_360_camera_native_handoff':observed(camera_keys),
      'melee_competing_primary_admission':observed(melee_input),
      'ranged_initial_primary_and_all_other_modes':observed(ranged_input),
      'guard_and_special_full_lifecycle':observed(special),
      'paired_existing_benchmarks':('NOT_EVALUATED_NO_BASELINE',f'Current candidate {len(bench)}/{bench_required} measurements; no paired comparison'),
      'all_requested_benchmarks':('NOT_VERIFIED',f'Current {len(bench)}/{bench_required} direct; {len(eq)}/20 equal work; {len(prof)}/12 profile runs; paired portion NOT_EVALUATED_NO_BASELINE'),
      'legacy_exact_R4':('NOT_EVALUATED_NO_BASELINE','Legacy paired evidence excluded'), 'luajit_2_1':(jit,'Actual LuaJIT prerequisite'), 'LIVE':('NOT_ATTEMPTED','No live game execution')}
    for x in raw_historical:
        k=x['requirement'];status,note=original.get(k,('NOT_VERIFIED','Unmapped historical condition'))
        historic.append(dict(requirement=k,required_offline=x['required_offline'],historical_status=x['status'],current_status=status,note=note))
    write_rows(out/'HISTORICAL_GATE_ACCOUNTING.csv',historic)
    fg_counts=cnt(fg);smm_required={r['scenario_id'] for r in rows(v/'SMM_STAGE_TEST_SUMMARY_143.csv') if r['role']=='CANDIDATE_143_B17'};smm_ok=len(smm_required)==81 and {r['scenario_id'] for r in smm}==smm_required and all(r['status']=='PASS' for r in smm)
    def controlled(statuses, expected):
        if any(value in ('FAIL','ERROR') for value in statuses):return 'FAIL'
        if len(statuses)==expected and all(value=='PASS' for value in statuses):return 'PASS_CONTROLLED'
        return 'NOT_VERIFIED'
    syntax_status='NOT_ATTEMPTED'
    syntax_receipt=out/'syntax_receipt.json'
    if syntax_receipt.exists() and read(syntax_receipt).get('identity')==checkpoint and read(syntax_receipt).get('log')==file_receipt(out/'syntax.log'):
        syntax_status='PASS' if read(syntax_receipt)['returncode']==0 and re.search(r'^COMPILE \d+ ERRORS 0$',syntax,re.M) else 'FAIL'
    fire_matched=sum(row['fresh_matching_controlled_markers']>0 and 'PASS' in row['fresh_fixture_status'].split(';') for row in fire)
    performance_status=read(out/'performance_status.json')['status'] if (out/'performance_status.json').exists() else 'NOT_ATTEMPTED'
    applicable_historical=[status for key,(status,_) in original.items() if key in {
        'all_executed_candidate_cases','melee_local_360','ranged_local_360','complete_360_camera_native_handoff',
        'common_target_owner','melee_competing_primary_admission','ranged_confirmed_auto_primary_conflict',
        'ranged_initial_primary_and_all_other_modes','continuous_melee_terminal','guard_and_special_full_lifecycle',
        'cache_and_budget_full_scope',
    }]
    coverage_status='FAIL' if 'FAIL' in applicable_historical else (
        'PASS_CONTROLLED' if all(status=='PASS_CONTROLLED' for status in applicable_historical) else 'NOT_VERIFIED')
    gate=[
        ('archive_integrity','PASS',f"{identity['files']} file hashes"),
        ('complete_install_and_current_manifest','PASS' if identity['package_status']=='COMPLETE_PRESENCE_ONLY' else 'FAIL',
         f"manifest differences={identity['manifest_differences']}; exact Simple Assets packaging={identity['simpleassets']['presence_complete']}"),
        ('current_native_provenance','NOT_VERIFIED','Native tree hashes bind bytes to this handoff. Independent authentication and absence remain separate.'),
        ('luajit_2_1',jit,'Compile-only, maximum upvalues recorded per production file'),
        ('lua54_syntax',syntax_status,syntax),
        ('direct_functional',controlled([row['status'] for row in direct_rows],len(cases)),str(dict(dr))),
        ('controlled_requirement_coverage',coverage_status,'Current applicable non-paired requirement rows'),
        ('melee_matrix',controlled(list(collections.Counter(matrices['MELEE']).elements()),1846),str(matrices['MELEE'])),
        ('ranged_matrix',controlled(list(collections.Counter(matrices['RANGED']).elements()),1560),str(matrices['RANGED'])),
        ('native_fire_modes','PASS_CONTROLLED' if len(fire)==2286 and fire_matched==len(fire) else 'NOT_VERIFIED',
         f'{fire_matched}/{len(fire)} reference fields matched to current controlled PASS markers'),
        ('fg_full_routes',controlled([row['status'] for row in fg],56),str(fg_counts)),
        ('benchmarks',performance_status if not bench else controlled([r['status'] for r in bench+eq],bench_required+20),
         f'{len(bench)}/{bench_required} direct; {len(eq)}/20 equal work'),
        ('profiling',performance_status if not prof else controlled([r['status'] for r in prof],12),f'{len(prof)}/12 runs'),
        ('determinism',controlled([row['status'] for row in det],7),str(cnt(det))),
        ('smm','PASS_CONTROLLED' if smm_ok else 'FAIL' if any(r['status'] in ('FAIL','ERROR') for r in smm) else 'NOT_VERIFIED',str(cnt(smm))),
        ('implementation_completion','HOLD' if identity['implementation_counts'].get('PARTIAL') else 'RECORDED',str(identity['implementation_counts'])),
        ('io_simpleassets','FAIL_PACKAGE' if not identity['simpleassets']['presence_complete'] else 'NOT_ATTEMPTED','Live engine and local gallery'),
        ('native_live_memory','NOT_ATTEMPTED' if not witness or all(r['status']=='NOT_ATTEMPTED' for r in witness.values()) else 'NOT_VERIFIED',str(cnt(list(witness.values())))),
    ]
    write_rows(out/'CURRENT_CANDIDATE_GATE.csv',[dict(criterion=k,status=status,evidence=e) for k,status,e in gate])
    offline={k:status for k,status,_ in gate if k not in ('io_simpleassets','native_live_memory','current_native_provenance')}
    if identity['package_status']!='COMPLETE_PRESENCE_ONLY':disposition='HOLD_FOR_COMPLETE_PACKAGE'
    elif any(status in ('FAIL','ERROR') for status in offline.values()):disposition='CURRENT_ONLY_FAILED'
    elif jit=='BLOCKED' or performance_status=='BLOCKED_PREREQUISITES':disposition='CURRENT_ONLY_BLOCKED_PREREQUISITES'
    elif all(status in ('PASS','PASS_CONTROLLED','RECORDED') for status in offline.values()):disposition='READY_FOR_USER_ACCEPTANCE_CURRENT_ONLY'
    else:disposition='CURRENT_ONLY_VALIDATION_PARTIAL'
    summary=dict(scope=ROLE,archive_sha256=identity['archive_sha256'],source_sha256=identity['source_sha256'],
        harness_sha256=identity['harness_sha256'],package_status=identity['package_status'],
        implementation_counts=identity['implementation_counts'],luajit=jit,lua54=syntax_status,
        direct_required=len(cases),direct_executed=len(direct_rows),direct_status=dict(dr),
        ranged_execution_only=cnt(ranged_rows),matrix_status=matrices,fire_mode_inventory=len(fire),
        fresh_native_fire_observations=len(observations),fire_mode_current_matches=fire_matched,
        fresh_native_fire_observation_cases=len(raw_by_scenario),fire_marker_parse_issues=len(invalid_fire),
        fg_inventory=len(fg),fg_full_route_status=fg_counts,bench_required=bench_required,bench_executed=len(bench),
        bench_status=cnt(bench),equal_required=20,equal_executed=len(eq),equal_status=cnt(eq),profiling_runs=len(prof),
        determinism=cnt(det),smm=cnt(smm),smm_replays=sum(r['scenario_id'].startswith(('trace_','party_trace_')) for r in smm),
        native_witness_status=cnt(list(witness.values())),historical_comparison='NOT_EVALUATED_NO_BASELINE',
        disposition=disposition,release_approved=False)
    put(out/'summary.json',summary);print(json.dumps(summary,ensure_ascii=False,indent=2),flush=True)

if __name__=='__main__':
    try:raise SystemExit(main())
    except Exception as e:
        print(f'VALIDATION_ERROR: {type(e).__name__}: {e}',file=sys.stderr);raise
