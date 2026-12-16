"""Extract literal declarations, leaving dynamic actions to the runtime graph."""
import csv
import re
from pathlib import Path
from tempfile import TemporaryDirectory
from native_inventory import inventory, read

root = Path(__file__).resolve().parents[2]
native = root / 'native_source/Darktide-Source-Code-1.14.3'
settings = native / 'scripts/settings'
with TemporaryDirectory() as out:
    templates, summary = inventory(native, Path(out))

def matches(pattern, source):
    return ' '.join(sorted(set(re.findall(pattern, source, re.M))))

def weapons():
    for item in templates:
        text = read(native / item['source'])
        actions = re.split(r'^\t(?=action_\w+ = \{)', text, flags=re.M)[1:]
        kinds, specials = set(), []
        for block in actions:
            block = block.partition('\n\t},')[0]
            name = block.split(' ', 1)[0]
            kind = matches(r'^\s*kind = "(\w+)"', block)
            if kind:
                kinds.add(kind)
            if 'special' in name or re.search(r'start_input = "[^"]*special', block):
                specials.append(name + '/' + (kind or '?'))
        yield [item['template'], item['group'], item['classification'], item['expected_slot'],
               matches(r'weapon_template.weapon_special_class = "(\w+)"', text),
               ' '.join(sorted(kinds)), ' '.join(specials),
               matches(r'^\s*(\w*(?:charge|cooldown|heat|peril)\w*) = ', text),
               item['source']]

def specials():
    # Keep one row per Mk. Only direct fields of the native tweak table
    # describe this special. Nested per-breed and callback data stay dynamic.
    classes = native / 'scripts/extension_systems/weapon/special_classes'
    for row in templates:
        if row['classification'] not in {'PLAYER_RANGED', 'PLAYER_MELEE'}:
            continue
        text = read(native / row['source'])
        name = matches(r'^weapon_template\.weapon_special_class = "(\w+)"', text)
        path = ''
        if name:
            source = classes / (re.sub('(?<!^)(?=[A-Z])', '_', name).lower() + '.lua')
            assert source.is_file(), source
            path = source.relative_to(native).as_posix()
        block = text.partition('weapon_template.weapon_special_tweak_data = {')[2].partition('\n}')[0]
        fields = dict(re.findall(r'^\t(\w+) = ([^,\n]+)', block, re.M))
        # A few templates derive the charge debit immediately below the
        # literal definition. Only resolve scalar copies and division.
        prefix = r'weapon_template\.weapon_special_tweak_data\.'
        for key, expr in re.findall('^' + prefix + r'(\w+) = ([^\n]+)', text, re.M):
            operation = re.fullmatch(prefix + r'(\w+)(?: / ' + prefix + r'(\w+))?', expr)
            fields[key] = 'dynamic'
            if operation:
                lhs, rhs = operation.groups()
                try:
                    value = float(fields[lhs]) / (float(fields[rhs]) if rhs else 1)
                    fields[key] = f'{value:g}'
                except (KeyError, ValueError, ZeroDivisionError):
                    pass
        def direct(key):
            value = fields.get(key, '')
            if not value or re.fullmatch(r'-?\d+(?:\.\d+)?|true|false', value):
                return value
            return 'dynamic'
        events = []
        for action in re.split(r'^\t(?=action_\w+ = \{)', text, flags=re.M)[1:]:
            action = action.partition('\n\t},')[0]
            key = action.split(' ', 1)[0]
            parser = matches(r'^\t\tstart_input = "(\w+)"', action)
            kind = matches(r'^\t\tkind = "(\w+)"', action)
            if 'special' not in key + parser + kind:
                continue
            times = re.findall(r'^\t\t(activation_time|deactivation_time|damage_window_start|damage_time|shout_at_time|total_time) = ([\d.]+),', action, re.M)
            events.append(' '.join([key, kind or '?', parser or '?'] + [f'{k}={v}' for k, v in times]))
        yield [row['template'], row['classification'], name, *[direct(k) for k in special_fields],
               ' '.join(sorted(k for k in fields if direct(k)=='dynamic')), ' | '.join(events), path, row['source']]

special_fields = ('max_charges max_num_charges initial_charges cooldown active_duration num_activations '
                  'num_charges_to_activate num_charges_to_consume_on_activation num_charges_to_consume_on_sweep '
                  'num_charges_to_consume_on_special_active_shout activation_cost_divisor '
                  'passive_charge_add_interval passive_num_charges_to_add hit_num_charges_to_add charge_remove_time '
                  'num_charges_to_remove allow_reactivation_while_active').split()

def talents():
    for file in sorted((settings / 'ability/archetype_talents/talents').glob('*.lua')):
        src = read(file)
        for match in re.finditer(r'^\t\t(\w+) = \{\n(.*?)^\t\t\},', src, re.M | re.S):
            name, body = match.groups()
            yield [file.stem, name, src.count('\n', 0, match.start()) + 1,
                   matches(r'PlayerAbilities\.(\w+)', body),
                   matches(r'special_rules\.(\w+)', body),
                   matches(r'buff_template_name = "(\w+)"', body)]

for filename, columns, rows in (
    ('weapons142', 'template family classification slot special_class literal_kinds special_actions resource_fields source', weapons()),
    ('specials142', ' '.join(['template', 'classification', 'special_class', *special_fields,
                             'dynamic_fields', 'literal_events', 'class_source', 'template_source']), specials()),
    ('talents142', 'file id line abilities rules buffs', talents()),
):
    with (root / 'docs' / (filename + '.csv')).open('w', encoding='utf-8', newline='') as stream:
        writer = csv.writer(stream, lineterminator='\n')
        writer.writerow(columns.split())
        writer.writerows(rows)
print(summary)
