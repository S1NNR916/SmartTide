"""Extract literal declarations, leaving dynamic actions to the runtime graph."""
import csv
import re
from pathlib import Path
from tempfile import TemporaryDirectory
from native_inventory import inventory, read

root = Path(__file__).resolve().parents[2]
native = root / 'native_source/Darktide-Source-Code-1.14.2'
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
    ('talents142', 'file id line abilities rules buffs', talents()),
):
    with (root / 'docs' / (filename + '.csv')).open('w', encoding='utf-8', newline='') as stream:
        writer = csv.writer(stream, lineterminator='\n')
        writer.writerow(columns.split())
        writer.writerows(rows)
print(summary)
