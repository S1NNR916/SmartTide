"""Package the current B18 offline worktree; static verification only."""
import argparse
import difflib
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import stat
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

REPO = Path(__file__).resolve().parents[1]
ROOT_NAME = 'SmartTide-smartfamily-143-b18'
BUILD = 'R9_SMM_143_FIX_B18'
NATIVE_PREFIX = 'native_source/Darktide-Source-Code-'
MIGRATION_1142 = {
    'baseline_sha256': '83becaa4b7f65920cfa37e7e9df15223bb482cf0346566924327aac267f724cf',
    'from_manifest': '059fd5a8be45b555e49feb153ad93e51482216ba23d37c56884f6a9971c101e0',
    'to_manifest': '35193f69fe4a8f4b578e8999fae3a3e3ff35c6995f9cdabb66890ecbc5575744',
    'archive_sha256': '8e4d4039ed7a28c0e4bcf8486dc32dba0f462313d9b99d43073bbff55066bbd8',
    'files': 11268, 'members': 12971, 'root': 'Darktide-Source-Code-master',
    'changed': {
        'README.md',
        'scripts/extension_systems/fx/fx_system.lua',
        'scripts/extension_systems/fx/utilities/effect_templates_handler.lua',
        'scripts/extension_systems/proximity/side_relation_gameplay_logic/proximity_buff.lua',
        'scripts/extension_systems/visual_loadout/equipment_component.lua',
        'scripts/extension_systems/weapon/actions/action_smite_targeting.lua',
        'scripts/foundation/managers/backend/backend_manager_testify.lua',
        'scripts/foundation/utilities/parameters/default_dev_parameters.lua',
        'scripts/foundation/utilities/parameters/default_game_parameters.lua',
        'scripts/managers/narrative/narrative_manager.lua',
        'scripts/managers/narrative/narrative_manager_testify.lua',
        'scripts/managers/ui/ui_manager.lua',
        'scripts/network_lookup/network_lookup.lua',
        'scripts/settings/buff/archetype_buff_templates/dauntless_buff_templates.lua',
        'scripts/ui/constant_elements/elements/onboarding_handler/onboarding_templates.lua',
        'scripts/ui/views/store_item_detail_view/store_item_detail_view.lua',
        'scripts/ui/views/store_view/store_view.lua',
    },
}

MARKER = 'mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua'
CURRENT_INPUTS = ('assemble_local18.py', 'current_acceptance18.py', 'install_identity18.py',
                  'final_acceptance18.py', 'CURRENT_SCOPE_143.json', 'CURRENT_MATRIX_CASES_143.csv',
                  'CURRENT_CASE_GROUPS.json')
ROOT_FILES = {'install', 'native_source', 'validation', 'docs', 'AGENTS.md', 'README.md', '.gitignore', '.gitattributes'}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def read_json(path):
    return json.loads(path.read_text(encoding='utf-8'))


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n', encoding='utf-8', newline='')


def file_map(root):
    return {p.relative_to(root).as_posix(): p for p in root.rglob('*') if p.is_file()}


def inventory(hashes):
    return ''.join(f'{value}  {name}\n' for name, value in sorted(hashes.items())).encode('utf-8')


def canonical(data, name):
    if name == MARKER:
        lines = data.splitlines(keepends=True)
        require(len(lines) > 2 and b'NEXT68.1_SOURCE_ID' in lines[1], 'Invalid BetterInventory marker')
        return b''.join(lines[:1] + lines[2:])
    return data


def archive_index(archive):
    names = archive.namelist()
    require(len(names) == len(set(names)), 'Duplicate archive entries')
    files = {}
    for item in archive.infolist():
        parts = PurePosixPath(item.filename).parts
        require(parts and parts[0] == ROOT_NAME and '..' not in parts and '\\' not in item.filename
                and not item.filename.startswith('/') and not stat.S_ISLNK(item.external_attr >> 16),
                f'Unsafe archive entry: {item.filename}')
        if not item.is_dir():
            name = '/'.join(parts[1:])
            require(name and name not in files, 'Invalid archive file')
            files[name] = item.filename
    require(len(files) == len({n.casefold() for n in files}), 'Case-insensitive archive collision')
    return files


def baseline_and_diff(path, expected, install):
    require(re.fullmatch(r'[0-9a-f]{64}', expected) is not None and digest(path) == expected, 'Baseline SHA-256 mismatch')
    with ZipFile(path) as archive:
        files = archive_index(archive)
        def get(name):
            return archive.read(files[name])
        baseline_id = json.loads(get('validation/candidate_identity.json'))
        require(baseline_id['build'] == BUILD, 'Baseline build mismatch')
        prior_install = {n[8:]: n for n in files if n.startswith('install/')}
        prior = {n: sha(get(full)) for n, full in prior_install.items()}
        prior_canonical = {n: sha(canonical(get(full), n)) for n, full in prior_install.items() if n.startswith('mods/')}
        require(sha(inventory(prior)) == baseline_id['install_manifest_sha256']
                and inventory(prior) == get('validation/manifests/INSTALLATION_FILES_SHA256.txt'), 'Baseline install manifest mismatch')
        require(sha(inventory(prior_canonical)) == baseline_id['source_sha256']
                and inventory(prior_canonical) == get('validation/manifests/SMM_143_SOURCE_FILES_SHA256.txt'), 'Baseline source manifest mismatch')
        prior_pin = json.loads(get('validation/requirements_b18/PINNED_COMPONENTS.json'))['native']
        prior_path = prior_pin['active_path']
        require(prior_path == NATIVE_PREFIX + prior_pin['active_version'], 'Baseline native path mismatch')
        native = {n[len(prior_path)+1:]: sha(get(n)) for n in files if n.startswith(prior_path+'/')}
        require(len(native) == prior_pin['files'] and sha(inventory(native)) == prior_pin['manifest_sha256'], 'Baseline native pin mismatch')
        require(sha(inventory(native)) == baseline_id['native_tree_manifest_sha256']
                and inventory(native) == get('validation/manifests/CURRENT_NATIVE_FILES_SHA256.txt'), 'Baseline native manifest mismatch')
        require(archive.testzip() is None, 'Baseline CRC failure')
        current = file_map(install)
        added, removed = sorted(current.keys()-prior.keys()), sorted(prior.keys()-current.keys())
        changed = sorted(n for n in current.keys() & prior.keys() if digest(current[n]) != prior[n])
        diffs = []
        for name in sorted(current.keys() | prior.keys()):
            if not name.startswith('mods/') or not name.endswith('.lua'):
                continue
            old = canonical(get(prior_install[name]), name) if name in prior_install else b''
            new = canonical(current[name].read_bytes(), name) if name in current else b''
            if old == new:
                continue
            hunks = plus = minus = 0
            for line in difflib.diff_bytes(difflib.unified_diff, old.splitlines(keepends=True), new.splitlines(keepends=True)):
                if line.startswith(b'@@ '):
                    hunks += 1
                elif hunks and line.startswith(b'+'):
                    plus += 1
                elif hunks and line.startswith(b'-'):
                    minus += 1
            diffs.append(dict(path=name, hunks=hunks, added=plus, removed=minus))
        # Frozen components and native reference must match this verified baseline.
        for name in prior:
            if name.startswith(('mods/SimpleAssets/', 'mods/InformationOverload/')):
                require(name in current and digest(current[name]) == prior[name], f'Frozen component changed: {name}')
        require(not any(n.startswith(('mods/SimpleAssets/', 'mods/InformationOverload/')) for n in added), 'Frozen component path added')
        return baseline_id, diffs, added, removed, changed, prior_pin, native


def verify_native_migration(path, expected, predecessor_sha, prior_pin, prior_native, pins, current_native):
    m = MIGRATION_1142
    require(predecessor_sha == m['baseline_sha256'] and prior_pin['active_version'] == '1.14.1'
            and prior_pin['manifest_sha256'] == m['from_manifest'] and pins['active_version'] == '1.14.2', 'Unauthorized migration scope')
    require(expected == m['archive_sha256'] and pins['archive_sha256'] == expected and digest(path) == expected, 'Native migration archive hash mismatch')
    with ZipFile(path) as archive:
        names = archive.namelist()
        require(len(names) == m['members'] == len(set(n.casefold() for n in names)), 'Native migration archive inventory mismatch')
        rows = {}
        for entry in archive.infolist():
            parts = PurePosixPath(entry.filename).parts
            require(parts and parts[0] == m['root'] and '..' not in parts and '\\' not in entry.filename
                    and not entry.filename.startswith('/') and not stat.S_ISLNK(entry.external_attr >> 16), 'Unsafe native migration entry')
            if not entry.is_dir():
                name = '/'.join(parts[1:]); require(name and name not in rows, 'Duplicate native file')
                rows[name] = sha(archive.read(entry))
        require(archive.testzip() is None and len(rows) == m['files'] and rows == current_native, 'Native target bytes mismatch')
    require(rows.keys() == prior_native.keys() and {n for n in rows if rows[n] != prior_native[n]} == m['changed'], 'Native delta mismatch')
    require(sha(inventory(rows)) == pins['manifest_sha256'] == m['to_manifest'], 'Native target manifest mismatch')


def finalize(repo, predecessor, predecessor_sha, checkpoint, checkpoint_date, baseline_id, diffs, prior_pin, prior_native, migration, migration_sha):
    install, validation = repo/'install', repo/'validation'
    manifest_dir = validation/'manifests'
    version_path = install/'MODPACK_VERSION.json'
    version = read_json(version_path)
    pins = read_json(validation/'requirements_b18/PINNED_COMPONENTS.json')
    require(version['build'] == BUILD and version['revision'] == 18, 'B18 identity mismatch')
    native_pin = pins['native']
    native_path = native_pin['active_path']
    require(native_path == NATIVE_PREFIX + native_pin['active_version'], 'Current native path mismatch')
    require({p.name for p in (repo/'native_source').iterdir()} == {Path(native_path).name}, 'Exactly one active native reference required')
    native_hashes = {n: digest(p) for n, p in file_map(repo/native_path).items()}
    native_manifest = inventory(native_hashes)
    native_sha = sha(native_manifest)
    require(len(native_hashes) == pins['native']['files'] and native_sha == pins['native']['manifest_sha256']
            and (manifest_dir/'CURRENT_NATIVE_FILES_SHA256.txt').read_bytes() == native_manifest, 'Native pin mismatch')
    if migration is not None:
        verify_native_migration(migration, migration_sha, predecessor_sha, prior_pin, prior_native, native_pin, native_hashes)
    else:
        require(migration_sha is None and native_pin == prior_pin and native_hashes == prior_native
                and native_sha == baseline_id['native_tree_manifest_sha256'], 'Unapproved native reference change')
    mods = install/'mods'
    sa = mods/'SimpleAssets'
    sa_hashes = {n:digest(p) for n,p in file_map(sa).items()}
    dependency = version['local_components']['SimpleAssets']
    sa_digest = sha(''.join(sorted(f'{v}  {n}\n' for n,v in sa_hashes.items())).encode())
    require(sa_hashes == pins['SimpleAssets']['files'] == baseline_id['simple_assets_files']
            and len(sa_hashes) == 40 and sum(n.endswith('.lua') for n in sa_hashes) == 19
            and dependency['archive_sha256'] == pins['SimpleAssets']['original_archive_sha256']
            and dependency['files_sha256'] == sa_digest and dependency['installed'] is True, 'SimpleAssets pin mismatch')
    active = [line.strip() for line in (mods/'mod_load_order.txt').read_text(encoding='utf-8-sig').splitlines()
              if line.strip() and not line.lstrip().startswith('--')]
    require(len(active) == len(set(active)) and 'SimpleAssets' in active and 'InformationOverload' in active
            and active.index('SimpleAssets')+1 == active.index('InformationOverload')
            and all((mods/n/(n+'.mod')).is_file() for n in active), 'Load order mismatch')
    source_manifest = inventory({n:sha(canonical(p.read_bytes(),n)) for n,p in file_map(install).items() if n.startswith('mods/')})
    source = sha(source_manifest)
    marker = install/MARKER
    lines = marker.read_bytes().splitlines(keepends=True)
    end = b'\r\n' if lines[1].endswith(b'\r\n') else b'\n'
    line = f'if type(mod.info)=="function" then mod:info("NEXT68.1_SOURCE_ID release=SMARTFAMILY_NEXT68.1 source_sha256={source} revision=18 build={BUILD}") end'.encode()+end
    marker.write_bytes(b''.join([lines[0],line,*lines[2:]]))
    require(source_manifest == inventory({n:sha(canonical(p.read_bytes(),n)) for n,p in file_map(install).items() if n.startswith('mods/')}), 'Canonical marker changed source identity')
    fixtures = [p.relative_to(validation).as_posix() for p in (validation/'harness').rglob('*') if p.is_file() and p.suffix in {'.lua','.py','.json','.c'}]
    harness = sha(inventory({n:digest(validation/n) for n in (*CURRENT_INPUTS,*fixtures)}))
    for key in list(version):
        if key.startswith('offline') or key in {'parent_commit','candidate_commit','candidate_commit_scope','source_lineage'}:
            version.pop(key)
    version.update(offline_checkpoint=checkpoint, checkpoint_date=checkpoint_date,
                   offline_checkpoint_archive=f'{ROOT_NAME}-{checkpoint}.zip',
                   offline_predecessor_archive=predecessor.name, offline_predecessor_sha256=predecessor_sha,
                   parent_source_sha256=baseline_id['source_sha256'], sync_status='OFFLINE_SNAPSHOT',
                   source_sha256=source, harness_sha256=harness, native_tree_manifest_sha256=native_sha,
                   canonical_source_files=len(source_manifest.splitlines()), active_mods=len(active),
                   physical_mod_folders=sum(p.is_dir() for p in mods.iterdir()), lua_source_files=sum(p.is_file() for p in mods.rglob('*.lua')),
                   functional_lua_files_changed=len(diffs), functional_hunks=sum(x['hunks'] for x in diffs),
                   functional_lines_added=sum(x['added'] for x in diffs), functional_lines_removed=sum(x['removed'] for x in diffs),
                   functional_diff_scope='Exact supplied predecessor vs current canonical Lua; generated marker line excluded.',
                   modified_modules=sorted({x['path'].split('/')[1] for x in diffs}),
                   verification_scope='Current offline development snapshot, static structural verification only; native reference '+('explicitly migrated' if migration else 'preserved')+'.',
                   target_native_version=native_pin['active_version'], active_native_reference=native_path,
                   validation_execution_owner='EXTERNAL', validation_status='NOT_ATTEMPTED', release_pass=False, live_verified=False,
                   release_gate='OFFLINE_DEVELOPMENT', comparison_scope='CURRENT_CANDIDATE_ONLY')
    write_json(version_path,version)
    (manifest_dir/'SMM_143_SOURCE_FILES_SHA256.txt').write_bytes(source_manifest)
    fingerprint = dict(build=BUILD,sync_status='OFFLINE_SNAPSHOT',source_sha256=source,files=len(source_manifest.splitlines()),
        scope=version['source_identity_scope'],betterinventory_actual_sha256=digest(marker),betterinventory_marker_sha256=sha(line),simple_assets=dependency)
    write_json(manifest_dir/'SMM_143_SOURCE_FINGERPRINT.json',fingerprint)
    raw = inventory({n:digest(p) for n,p in file_map(install).items()})
    tree_order = ''.join(f'{digest(p)}  {p.relative_to(install).as_posix()}\n' for p in sorted(install.rglob('*')) if p.is_file()).encode()
    (manifest_dir/'INSTALLATION_FILES_SHA256.txt').write_bytes(raw)
    identity = dict(build=BUILD,sync_status='OFFLINE_SNAPSHOT',checkpoint=checkpoint,predecessor_archive=predecessor.name,
                    predecessor_archive_sha256=predecessor_sha,source_sha256=source,harness_sha256=harness,
                    native_tree_manifest_sha256=native_sha,raw_install_tree_sha256=sha(tree_order),install_manifest_sha256=sha(raw),
                    betterinventory_actual_sha256=digest(marker),betterinventory_marker_sha256=sha(line),simple_assets=dependency,
                    simple_assets_files=sa_hashes,active_mods=len(active),physical_mod_folders=version['physical_mod_folders'],
                    lua_source_files=version['lua_source_files'],implementation='DEVELOPMENT_CANDIDATE',validation='NOT_ATTEMPTED',release_approved=False)
    identity.update(native_version=native_pin['active_version'], native_reference=native_path)
    if migration:
        identity.update(predecessor_native_manifest_sha256=prior_pin['manifest_sha256'], native_migration_archive_sha256=migration_sha, native_delta_files=len(MIGRATION_1142['changed']))
    write_json(validation/'candidate_identity.json',identity)
    return identity


def package(repo, output):
    require({p.name for p in repo.iterdir()} == ROOT_FILES, 'Unexpected worktree root entries')
    require({p.name for p in (repo/'docs').iterdir()} == {'START_HERE.md'}, 'Unexpected documentation entries')
    paths = sorted(repo.rglob('*'), key=lambda p:p.relative_to(repo).as_posix())
    require(all(not p.is_symlink() and (p.is_dir() or p.is_file()) and p.suffix.lower() not in {'.zip','.pyc'} and '__pycache__' not in p.parts for p in paths), 'Unexpected link, nested archive or generated cache')
    files = {p.relative_to(repo).as_posix():digest(p) for p in paths if p.is_file()}
    require(len(files)==len({n.casefold() for n in files}), 'Worktree path collision')
    with tempfile.TemporaryDirectory(prefix='b18-offline-',dir=output.parent) as temp:
        artifact = Path(temp)/output.name
        with ZipFile(artifact,'x',compression=ZIP_DEFLATED,compresslevel=6) as archive:
            archive.writestr(ZipInfo(ROOT_NAME+'/',(2000,1,1,0,0,0)),b'')
            for path in paths:
                name=ROOT_NAME+'/'+path.relative_to(repo).as_posix()
                entry=ZipInfo(name+('/' if path.is_dir() else ''),(2000,1,1,0,0,0))
                entry.external_attr=(0o40755<<16)|0x10 if path.is_dir() else 0o100644<<16
                entry.compress_type=ZIP_DEFLATED
                archive.writestr(entry,b'' if path.is_dir() else path.read_bytes(),compress_type=ZIP_DEFLATED,compresslevel=6)
        with ZipFile(artifact) as archive:
            index=archive_index(archive)
            require(index.keys()==files.keys() and archive.testzip() is None,'Output inventory or CRC mismatch')
            require(all(sha(archive.read(index[n]))==v for n,v in files.items()),'Output byte mismatch')
            members=len(archive.infolist())
        require(files=={n:digest(p) for n,p in file_map(repo).items()},'Worktree changed during packaging')
        require(not output.exists(), 'Refusing to overwrite an existing output archive')
        artifact.replace(output)
    return len(files),members


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline',type=Path,required=True)
    parser.add_argument('--baseline-sha256',required=True)
    parser.add_argument('--checkpoint',required=True)
    parser.add_argument('--checkpoint-date',required=True)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--native-migration-archive',type=Path)
    parser.add_argument('--native-migration-sha256')
    args=parser.parse_args()
    require((args.native_migration_archive is None)==(args.native_migration_sha256 is None),'Both explicit native migration arguments are required')
    if args.native_migration_archive:
        require(REPO not in args.native_migration_archive.resolve().parents,'Keep native input outside the worktree')
    baseline,output=args.baseline.resolve(),args.out.resolve()
    require(re.fullmatch(r'OFFLINE-[0-9]+',args.checkpoint) is not None,'Invalid checkpoint name')
    require(re.fullmatch(r'\d{4}-\d{2}-\d{2}',args.checkpoint_date) is not None,'Invalid checkpoint date')
    require(REPO not in baseline.parents and REPO not in output.parents and baseline != output and not output.exists(),'Keep input and new output outside the worktree')
    require(output.name==f'{ROOT_NAME}-{args.checkpoint}.zip' and output.parent.is_dir(),'Invalid output filename or directory')
    identity0,diffs,added,removed,changed,prior_pin,prior_native=baseline_and_diff(baseline,args.baseline_sha256,REPO/'install')
    identity=finalize(REPO,baseline,args.baseline_sha256,args.checkpoint,args.checkpoint_date,identity0,diffs,prior_pin,prior_native,args.native_migration_archive,args.native_migration_sha256)
    count,members=package(REPO,output)
    print(json.dumps(dict(output=str(output),archive_sha256=digest(output),files=count,members=members,
        identity={k:v for k,v in identity.items() if k!='simple_assets_files'},functional_diffs=diffs,
        installed_added=added,installed_removed=removed,installed_changed_before_generated_metadata=changed),indent=2))


if __name__=='__main__':
    main()
