"""Run offline combat fixtures, using a fresh registry for the pinned 1.14.3 source."""
import csv
import io
import json
import subprocess
import sys
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory
from native_inventory import inventory

harness = Path(__file__).resolve().parent
repo = harness.parents[1]
native = repo / 'native_source/Darktide-Source-Code-1.14.3'
def run(script, *args):
    command = [sys.executable, harness / 'lua54.py', 'run', harness / script, repo / 'install', *args]
    return subprocess.check_output(command, text=True, cwd=repo)

def inventory_check(filename, output):
    path = repo / 'docs' / filename
    if '--write' in sys.argv:
        path.write_text(output, encoding='utf-8')
    elif path.read_text(encoding='utf-8') != output:
        raise SystemExit(f'{filename} changed, review before regenerating')

print(run('combat142.lua', native), end='')
print(run('shot143.lua', native), end='')
print(run('recovery17.lua', native), end='')
print(run('dauntless143.lua', native), end='')
with TemporaryDirectory() as tmp:
    files, summary = inventory(native, Path(tmp))
    registry = Path(tmp) / 'native_template_registry.lua'
    with registry.open('w') as stream:
        stream.write('return {\n')
        for row in files:
            fields = dict(source=row['source'], classification=row['classification'],
                          group=row['group'], slot=row['expected_slot'])
            body = ','.join(f'{key}={json.dumps(value)}' for key, value in fields.items())
            stream.write(f'[{json.dumps(row["template"])}]={{{body}}},\n')
        stream.write('}\n')
    print(run('contact143.lua', tmp, native), end='')
    print(run('crowbar143.lua', tmp, native), end='')
    output = run('specials143.lua', tmp, native)
    specials = {row['template']:row for row in csv.DictReader(output.splitlines())}
    with (repo/'docs/specials142.csv').open() as source:
        catalog = {row['template']: row for row in csv.DictReader(source)}
    assert specials.keys() == catalog.keys()
    for name,row in specials.items():
        assert row['special_class']==catalog[name]['special_class'], name
        ref = catalog[name]
        if ref['classification']=='PLAYER_MELEE':
            assert row['activation_threshold']==(ref['num_charges_to_activate'] or ref['num_charges_to_consume_on_activation']),name
        assert row['extra_steps'] and row['endpoints'] and 'unknown' not in row['melee_classes'], name
    assert 'action_execute_special' in specials['ogryn_gauntlet_p1_m1']['ranged_contacts']
    print('SPECIALS',len(specials),'CONTACT DESCRIPTORS',sum(bool(r['ranged_contacts']) for r in specials.values()))
    inventory_check('special_routes143.csv', output)
    output = run('sweeps142.lua', native, registry)
    sweeps = list(csv.DictReader(output.splitlines()))
    print('MELEE', len(set(r['template'] for r in sweeps)), Counter(r['status'] for r in sweeps))
    inventory_check('sweeps142.csv', output)
    if any(row['status']!='exported-path' for row in sweeps):
        raise SystemExit('Incomplete exported sweep data')
    output = run('test_native_ranged143.lua', tmp, native)
    rows = {line.split('|')[1]: line.split('|') for line in output.splitlines() if line.startswith('TEMPLATE|')}
    for row in files:
        if row['classification']=='PLAYER_RANGED':
            assert row['template'] in rows, row['template']
    print('RANGED', Counter(row[2] for row in rows.values()))
    for row in rows.values():
        if row[2]!='PASS_SOURCE_PROJECTION':
            raise SystemExit(row[1] + ' ' + row[2] + ' ' + row[3][:200])
    modes = sorted(line.split('|')[1:] for line in output.splitlines() if line.startswith('MODE|'))
    print('MODES', Counter(mode[-1] for mode in modes))
    data = io.StringIO()
    writer = csv.writer(data, lineterminator='\n')
    columns = ('template action index configuration kind start_input raw stop_input handling rate_source '
               'family cadence max_shots interval first_delay route status').split()
    writer.writerow(columns)
    for mode in modes:
        assert len(mode)==len(columns), mode
        writer.writerow(mode)
    inventory_check('ranged142.csv', data.getvalue())
