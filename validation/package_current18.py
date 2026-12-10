"""Create the private, unvalidated B18 acceptance input from a clean Git checkpoint."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

sys.dont_write_bytecode = True

from assemble_local18 import dependency_fingerprint
from current_acceptance18 import SIMPLE_ASSETS_PIN, digest, harness_identity, tree_identity
from finalize_installer18 import BUILD, MANIFEST, MARKER, META, sha, source_inventory, write_json, write_manifest


REPO = Path(__file__).resolve().parents[1]
ROOT_NAME = 'SmartTide-smartfamily-143-b18-CURRENT_ACCEPTANCE'
NATIVE = 'native_source/Darktide-Source-Code-1.14.1'


def git(*args):
    return subprocess.check_output(['git', '-C', str(REPO), *args])


def stage_checkpoint(staging, commit):
    names = git('ls-tree', '-r', '-z', '--name-only', commit, '--', 'install', 'validation',
                'native_source', 'AGENTS.md', 'README.md').decode().split('\0')
    for name in filter(None, names):
        if name.endswith('.zip'):
            raise ValueError(f'Unexpected nested archive: {name}')
        target = staging / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(REPO / name, target)


def finalize(staging, commit, *, tracked=False):
    install = staging / 'install'
    validation = staging / 'validation'
    version_path = install / 'MODPACK_VERSION.json'
    version = json.loads(version_path.read_text(encoding='utf-8'))
    if version['build'] != BUILD:
        raise ValueError(f'Expected {BUILD}')
    dependency = version['local_components']['SimpleAssets']
    mods = install / 'mods'
    simple = mods / 'SimpleAssets'
    dll = simple / 'bin/simple-assets-runtime.dll'
    simple_files = {file.relative_to(simple).as_posix():digest(file) for file in sorted(simple.rglob('*')) if file.is_file()}
    if (dependency.get('installed') is not True or dependency.get('archive_sha256') != SIMPLE_ASSETS_PIN
            or len(simple_files) != 40 or sum(name.endswith('.lua') for name in simple_files) != 19
            or 'SimpleAssets.mod' not in simple_files or not dll.is_file() or dll.stat().st_size != 6537976
            or dependency.get('files_sha256') != dependency_fingerprint(simple)):
        raise ValueError('The checked-in Simple Assets input differs from its pinned inventory')
    load_order = (mods / 'mod_load_order.txt').read_text(encoding='utf-8-sig').splitlines()
    active = [line.strip() for line in load_order if line.strip() and not line.lstrip().startswith('--')]
    if (active.count('SimpleAssets') != 1 or active.count('InformationOverload') != 1
            or active.index('SimpleAssets') + 1 != active.index('InformationOverload')):
        raise ValueError('Simple Assets must load immediately before Information Overload')
    version.update(active_mods=len(active), physical_mod_folders=sum(path.is_dir() for path in mods.iterdir()),
                   lua_source_files=sum(path.is_file() for path in mods.rglob('*.lua')))
    inventory = source_inventory(install)
    source = sha(inventory.encode())
    # Keep the canonical inventory independent of the line that prints its hash.
    marker = install / MARKER
    lines = marker.read_bytes().splitlines(keepends=True)
    end = b'\r\n' if lines[1].endswith(b'\r\n') else b'\n'
    line = f'if type(mod.info)=="function" then mod:info("NEXT68.1_SOURCE_ID release=SMARTFAMILY_NEXT68.1 source_sha256={source} revision=18 build={BUILD}") end'
    marker.write_bytes(b''.join([lines[0], line.encode() + end, *lines[2:]]))
    if source_inventory(install) != inventory:
        raise ValueError('The marker changed the canonical source inventory')

    sys.path.insert(0, str(validation / 'harness'))
    from paired_b18 import identity as paired_identity

    harness = harness_identity(validation, paired_identity())
    native, native_manifest = tree_identity(staging / NATIVE)
    (validation / 'CURRENT_NATIVE_FILES_SHA256.txt').write_text(native_manifest, encoding='utf-8', newline='')
    source_path = install / META / 'SMM_143_SOURCE_FILES_SHA256.txt'
    source_path.write_text(inventory, encoding='utf-8', newline='')
    commit_scope = 'SOURCE_BEFORE_IDENTITY_COMMIT' if tracked else 'ARCHIVED_CHECKOUT'
    version.update(
        release='Smart Family 1.4.3 B18 - private acceptance input', candidate_commit=commit,
        candidate_commit_scope=commit_scope,
        validation_execution_owner='EXTERNAL', validation_status='NOT_ATTEMPTED',
        source_sha256=source, harness_sha256=harness, native_tree_manifest_sha256=native,
        source_identity_scope='Canonical install/mods bytes with BetterInventory marker line 2 excluded.',
        verification_scope='Private B18 acceptance input with complete tracked install and pinned Simple Assets.',
        release_gate='EXTERNAL_ACCEPTANCE_PENDING', release_pass=False, live_verified=False,
        comparison_scope='CURRENT_CANDIDATE_ONLY',
    )
    write_json(version_path, version)
    write_json(install / META / 'SMM_143_SOURCE_FINGERPRINT.json', {
        'build':BUILD,'candidate_commit':commit,'candidate_commit_scope':commit_scope,
        'source_sha256':source,'files':len(inventory.splitlines()),
        'scope':version['source_identity_scope'],'betterinventory_marker_sha256':sha(line.encode()+end),
        'betterinventory_actual_sha256':digest(marker),'simple_assets':dependency,
    })
    write_manifest(install)
    raw_install, _ = tree_identity(install)
    identity = dict(
        build=BUILD, commit=commit, commit_scope=commit_scope, source_sha256=source, harness_sha256=harness,
        native_tree_manifest_sha256=native, raw_install_tree_sha256=raw_install,
        install_manifest_sha256=digest(install / MANIFEST), betterinventory_actual_sha256=digest(marker),
        betterinventory_marker_sha256=sha(line.encode()+end), simple_assets=dependency,
        simple_assets_files=simple_files, active_mods=version['active_mods'],
        physical_mod_folders=version['physical_mod_folders'], lua_source_files=version['lua_source_files'],
        implementation='DEVELOPMENT_CANDIDATE', validation='NOT_ATTEMPTED', release_approved=False,
    )
    write_json(validation / 'candidate_identity.json', identity)
    return identity


def archive_tree(staging, output):
    files = sorted(file.relative_to(staging).as_posix() for file in staging.rglob('*') if file.is_file())
    if len(files) != len({name.casefold() for name in files}):
        raise ValueError('Case-insensitive path collision in the private candidate')
    with ZipFile(output, 'x', compression=ZIP_DEFLATED, compresslevel=6) as archive:
        for name in files:
            entry = ZipInfo(f'{ROOT_NAME}/{name}', (2000,1,1,0,0,0))
            entry.compress_type = ZIP_DEFLATED
            entry.external_attr = 0o100644 << 16
            with (staging / name).open('rb') as source, archive.open(entry,'w') as destination:
                shutil.copyfileobj(source,destination)
    with ZipFile(output) as archive:
        if archive.namelist() != [f'{ROOT_NAME}/{name}' for name in files] or archive.testzip() is not None:
            raise ValueError('Private ZIP inventory or CRC differs from the assembled tree')
        for name in files:
            if sha(archive.read(f'{ROOT_NAME}/{name}')) != digest(staging / name):
                raise ValueError(f'Private ZIP differs at {name}')
    return len(files)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--out',type=Path)
    mode.add_argument('--refresh-tracked-identity',action='store_true',
                      help='Write manifest and identity files for the GitHub source archive without creating an archive.')
    args = parser.parse_args()
    commit = git('rev-parse','HEAD').decode().strip()
    if git('status','--porcelain','--untracked-files=all'):
        parser.error('Use a clean source checkout for the private acceptance input')
    if args.refresh_tracked_identity:
        with tempfile.TemporaryDirectory(prefix='b18-tracked-identity-') as temp:
            staging = Path(temp)
            stage_checkpoint(staging,commit)
            identity = finalize(staging,commit,tracked=True)
            if git('rev-parse','HEAD').decode().strip()!=commit or git('status','--porcelain','--untracked-files=all'):
                raise ValueError('Source checkout changed during manifest preparation')
            for name in (MARKER, MANIFEST, 'MODPACK_VERSION.json',
                         f'{META}/SMM_143_SOURCE_FILES_SHA256.txt',f'{META}/SMM_143_SOURCE_FINGERPRINT.json'):
                shutil.copyfile(staging / 'install' / name, REPO / 'install' / name)
            for name in ('candidate_identity.json','CURRENT_NATIVE_FILES_SHA256.txt'):
                shutil.copyfile(staging / 'validation' / name, REPO / 'validation' / name)
        print(json.dumps({**identity,'simple_assets_files':len(identity['simple_assets_files'])},indent=2))
        return
    output = args.out.resolve()
    output.mkdir(parents=True,exist_ok=True)
    destination = output / (ROOT_NAME+'.zip')
    if destination.exists():
        parser.error(f'Archive already exists: {destination}')
    with tempfile.TemporaryDirectory(prefix='b18-acceptance-',dir=output) as temp:
        staging = Path(temp) / ROOT_NAME
        staging.mkdir()
        stage_checkpoint(staging,commit)
        identity = finalize(staging,commit)
        artifact = Path(temp) / destination.name
        count = archive_tree(staging,artifact)
        if git('rev-parse','HEAD').decode().strip()!=commit or git('status','--porcelain','--untracked-files=all'):
            raise ValueError('Source checkout changed during packaging')
        artifact.rename(destination)
    print(json.dumps({**identity,'simple_assets_files':len(identity['simple_assets_files']),
        'archive':destination.name,'files':count,'bytes':destination.stat().st_size,'sha256':digest(destination)},indent=2))


if __name__ == '__main__':
    main()
