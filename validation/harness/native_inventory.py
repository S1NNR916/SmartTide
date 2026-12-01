"""Source-only native registry inventory, with explicit equipment metadata limits."""
import collections
import csv
import json
from pathlib import Path
import re


def write(path,rows,fields):
    with path.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(rows)

def read(path):return path.read_text(encoding='utf-8-sig')

def inventory(native,out):
    root=native/'scripts/settings/equipment/weapon_templates'
    registry=root/'weapon_templates.lua'
    source=read(registry)
    groups=source.split('local template_groups = {',1)[1].split('local template_names = ',1)[0]
    entries=[]
    for match in re.finditer(r'\{([^{}]*)\}',groups,re.S):
        parts=re.findall(r'"([^"]+)"',match.group(1))
        if parts:entries.extend((parts[0],x) for x in parts[1:])
    tail=source.split('local template_names = ',1)[1].split('local path_prefix',1)[0]
    entries.extend(('',x) for x in re.findall(r'"([^"]+)"',tail))
    if len(entries)!=len({name for group,name in entries}):raise ValueError('Duplicate native registry entry')
    pattern=native/'scripts/settings/ui/ui_weapon_pattern_settings.lua'
    marks=collections.defaultdict(set)
    for typ,name in re.findall(r'item\s*=\s*"content/items/weapons/player/(melee|ranged)/([^"\s]+)"',read(pattern)):
        marks[name].add(typ)
    unlock=collections.defaultdict(set)
    for p in sorted((native/'scripts/settings/weapon_unlock').glob('weapon_unlock_settings_*.lua')):
        for typ,name in re.findall(r'content/items/weapons/player/(melee|ranged)/([^"\s]+)',read(p)):
            unlock[name].add(typ+':'+p.stem.removeprefix('weapon_unlock_settings_'))
    excluded={'bot_weapons':'BOT_ONLY','combat_abilities':'ABILITY','devices':'DEVICE','grenades':'GRENADE','unarmed':'UNARMED','luggables':'OTHER','pocketables':'OTHER'}
    rows=[]
    for group,name in entries:
        p=root/group/(name+'.lua');text=read(p)
        keyword_block=re.search(r'weapon_template\.keywords\s*=\s*\{([^{}]*)\}',text,re.S)
        keys=re.findall(r'"([^"]+)"',keyword_block.group(1)) if keyword_block else []
        equip=marks.get(name,set()); ul=unlock.get(name,set())
        direction=set(keys)&{'melee','ranged'}
        if group in excluded:cls=excluded[group];reason='registry group explicitly nonstandard equipment'
        elif direction=={'melee','ranged'}:cls='HYBRID';reason='both native keywords; live item mapping not verified'
        elif direction and equip==direction:cls='PLAYER_'+next(iter(direction)).upper();reason='native keyword and UI weapon mark item path agree'
        elif direction:cls='UNKNOWN';reason='combat keyword without matching direct UI mark; backend item metadata unavailable'
        else:cls='OTHER';reason='no standard combat keyword in source assignment'
        slot='slot_primary' if cls=='PLAYER_MELEE' else 'slot_secondary' if cls=='PLAYER_RANGED' else ''
        ability_slot=bool(re.search(r'weapon_template\.is_grenade_ability_weapon\s*=\s*true',text))
        if ability_slot:
            slot='slot_grenade_ability';reason='native is_grenade_ability_weapon=true; ability scope, not regular secondary; retained historical ranged candidate'
        rows.append(dict(template=name,group=group,classification=cls,keywords=';'.join(keys),ui_item_type=';'.join(sorted(equip)),unlock_classes=';'.join(sorted(ul)),expected_slot=slot,slot_evidence='native grenade ability flag and PlayerCharacterConstants.ability_configuration' if ability_slot else 'inferred from source item path, not backend item.slots' if slot else '',source=p.relative_to(native).as_posix(),reason=reason,live_available='NOT_VERIFIED',source_graph='NOT_VERIFIED',status='PASS'))
    fields=list(rows[0]);write(out/'NATIVE_WEAPON_INVENTORY_143.csv',rows,fields)
    missing=[{'item_name':name,'ui_item_type':';'.join(sorted(marks[name])),'status':'NOT_VERIFIED','reason':'UI mark absent from registry by same name; backend item.weapon_template mapping required'} for name in sorted(set(marks)-{r['template'] for r in rows})]
    write(out/'NATIVE_ITEM_MAPPING_GAPS_143.csv',missing,['item_name','ui_item_type','status','reason'])
    summary={'registered_templates':len(rows),'keyword_melee':sum('melee' in r['keywords'].split(';') for r in rows),'keyword_ranged':sum('ranged' in r['keywords'].split(';') for r in rows),'classification':dict(collections.Counter(r['classification'] for r in rows)),'ui_marks':len(marks),'ui_marks_missing_registry':len(missing),'direct_unlock_items':len(unlock),'live_availability_verified':0,'native_fire_modes_verified':0,'note':'Source inventory only. UI item names are not proven backend item.weapon_template mappings. No controller execution implied.'}
    (out/'NATIVE_INVENTORY_SUMMARY_143.json').write_text(json.dumps(summary,indent=2)+'\n',encoding='utf-8')
    return rows,summary
