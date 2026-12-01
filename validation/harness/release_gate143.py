"""Fail-closed evidence checks for the existing 143 gate. No production code."""
from collections import Counter
from pathlib import Path
import hashlib,json,re,zipfile


def identity(row):
    return row['suite'],row['scenario_id']


def required_scope_complete(expected_ids,result_rows,verified_not_applicable=()):
    expected_list=list(expected_ids)
    expected=set(expected_list)
    proof=set(verified_not_applicable)
    observed={}
    duplicates=set(k for k,n in Counter(expected_list).items() if n>1)
    for row in result_rows:
        key=identity(row)
        if key not in expected:continue
        if key in observed:duplicates.add(key)
        observed[key]=row['status']
    missing=expected-set(observed)
    unresolved={str(k):v for k,v in observed.items() if v!='PASS' and not (v=='NOT_APPLICABLE' and k in proof)}
    counts=Counter(observed.values())
    resolved=sum(v=='PASS' or (v=='NOT_APPLICABLE' and k in proof) for k,v in observed.items())
    return {'complete':bool(expected) and not missing and not duplicates and not unresolved,
            'required':len(expected),'observed':len(observed),'resolved':resolved,
            'counts':dict(counts),'missing':sorted(missing),'duplicates':sorted(duplicates),'unresolved':unresolved}


def scope_status(data):
    if data['complete'] and not data.get('evidence_errors'):return 'PASS'
    if data.get('duplicates') or data.get('evidence_errors') or any(data.get('counts',{}).get(x,0) for x in ('FAIL','ERROR','FAIL_CONTROLLED_FIXTURE','FAIL_CONTROLLED_NATIVE_LUA')):return 'FAIL'
    if data.get('resolved',0)>0:return 'PARTIAL'
    if data.get('observed',0)>0:return 'NOT_VERIFIED'
    return 'NOT RUN'


def matrix_scope(rows,fields,expected_templates=None,case_evidence=None,verified_native_scope=None):
    rows=list(rows);fields=list(fields)
    counts=Counter();missing=[];duplicates=[];seen=set();complete_rows=0;bad_evidence=[]
    expected=set(expected_templates) if expected_templates is not None else {row["template"] for row in rows}
    for row in rows:
        template=row['template'];ok=True
        if template in seen:duplicates.append(template);ok=False
        if template not in expected:bad_evidence.append([template,'unexpected template']);ok=False
        seen.add(template)
        for field in fields:
            status=row.get(field,'NOT_VERIFIED');counts[status]+=1
            # A root PASS, value-only PASS or bare NOT_APPLICABLE cannot prove
            # an unrelated cell. Each claimed completion needs case evidence.
            if status in ('PASS_CONTROLLED_FIXTURE','PASS_CONTROLLED_NATIVE_LUA','PASS_FULL_CORE_INTEGRATION') and row.get(field+'_evidence'):
                if case_evidence is None or row[field+'_evidence'] in case_evidence:continue
            if status=='NOT_APPLICABLE' and row.get(field+'_native_scope_evidence') and row.get(field+'_scope_verified') is True:
                if verified_native_scope is None or (template,field,row[field+'_native_scope_evidence']) in verified_native_scope:continue
                bad_evidence.append([template,field,'unverified native scope'])
            if status.startswith('PASS') and status!='PASS_CONTROLLED_VALUE_ONLY':bad_evidence.append([template,field])
            missing.append([template,field,status]);ok=False
        complete_rows+=int(ok)
    for template in sorted(expected-seen):
        for field in fields:missing.append([template,field,'MISSING_TEMPLATE']);counts['MISSING_TEMPLATE']+=1
    return {'complete':bool(expected) and bool(fields) and complete_rows==len(expected) and seen==expected and not duplicates and not bad_evidence,
            'required':len(expected)*len(fields),'observed':sum(n for s,n in counts.items() if s!='NOT_VERIFIED'),
            'resolved':max(0,len(expected)*len(fields)-len(missing)),'complete_rows':complete_rows,
            'counts':dict(counts),'missing':missing,'duplicates':duplicates,'evidence_errors':bad_evidence}


def verify_case_rows(root,rows,meta,inventory,native_path,expected_supplementary=None):
    root=Path(root).resolve();valid=[];proven=set();problems=[];raw={}
    all_cases=[x for x in rows if x['kind'] in ('TEST','NATIVE_CONTROLLER','NATIVE_CONTROLLER_SUPPLEMENTARY','NATIVE_BRANCH_SCOPE')]
    ids=Counter(identity(x) for x in all_cases)
    bykey={identity(x):x for x in all_cases if ids[identity(x)]==1}
    native_catalog={x['template']:x for x in inventory}
    def logfile(x):
        path=(root/x['stdout']).resolve()
        if not path.is_relative_to(root):raise ValueError('stdout outside run directory')
        return path.read_text(encoding='utf-8')
    for x in all_cases:
        k=identity(x);r=dict(x)
        try:
            for field in ('role','archive_sha256','build','source_sha256','native_sha256','run_id'):
                if x[field]!=meta[field]:raise ValueError('mismatched '+field)
            if x['kind']!='NATIVE_CONTROLLER_SUPPLEMENTARY' and x['harness_sha256']!=meta['harness_sha256']:raise ValueError('harness identity mismatch')
            if x['kind']=='NATIVE_CONTROLLER_SUPPLEMENTARY' and (not re.fullmatch('[0-9a-f]{64}',x['harness_sha256']) or expected_supplementary is not None and x['harness_sha256']!=expected_supplementary):raise ValueError('supplementary fingerprint mismatch')
            if x['status'] in ('PASS','NOT_APPLICABLE'):
                if str(x['returncode'])!='0':raise ValueError('nonzero subprocess return')
                out=logfile(x)
                marker=x['scenario_id']+'|' if x['kind']=='TEST' else 'BRANCH_SCOPE|'+x['template']+'|'+x['matrix_field']+'|' if x['kind']=='NATIVE_BRANCH_SCOPE' else 'CONTROLLER|'+x['template']+'|'+x['native_scenario']+'|'
                raw_status=x.get('raw_status') or x['status']
                lines=[line for line in out.splitlines() if line.startswith(marker)]
                if len(lines)!=1 or not lines[0].startswith(marker+raw_status+'|'):raise ValueError('missing/duplicate/mismatched stdout result')
                raw[k]=lines[0]
        except (OSError,ValueError,KeyError) as err:
            problems.append({'case':k,'reason':str(err)});r['status']='ERROR'
        valid.append(r)
    checked={identity(x):x for x in valid if ids[identity(x)]==1}
    with zipfile.ZipFile(native_path) as z, NativeBranchProofVerifier(native_path,Path(__file__).resolve().parent) as branch_verifier:
        names=z.namelist()
        def native(source):
            hits=[n for n in names if n==source or n.endswith('/'+source)]
            if len(hits)!=1:raise ValueError('missing/ambiguous native source '+source)
            return z.read(hits[0]).decode('utf-8-sig')
        for r in valid:
            if r['kind']=='NATIVE_BRANCH_SCOPE' and r['status']!='NOT_APPLICABLE':
                problems.append({'case':identity(r),'reason':'source graph is not execution evidence'});r['status']='ERROR'
            if r['status']!='NOT_APPLICABLE':continue
            k=identity(r)
            try:
                catalog=native_catalog[r['template']];template_source=native(catalog['source'])
                evidence=json.loads(r.get('scope_evidence') or '{}')
                if evidence.get('type')==BRANCH_TYPE:
                    field=r['matrix_field'];template=r['template']
                    if (template,field) not in remaining_fields(Path(__file__).resolve().parent):raise ValueError('not an independently required unresolved field')
                    if r['kind']=='TEST':
                        if r['scenario_id']!=f'native_matrix_melee_{template}_{field}' or r['suite']!='test143.lua' or r.get('raw_status')!='NOT_VERIFIED':raise ValueError('melee proof scenario mismatch')
                    elif r['kind']=='NATIVE_BRANCH_SCOPE':
                        if r['scenario_id']!=f'{template}__matrix_{field}' or r['suite']!=BRANCH_SUITE or r.get('raw_status')!='NOT_APPLICABLE':raise ValueError('branch scope identity mismatch')
                        if not raw[k].endswith('evidence_id='+evidence['evidence_id']):raise ValueError('source proof log mismatch')
                    else:raise ValueError('invalid native branch proof row type')
                    branch_verifier.verify(evidence,template,field)
                elif r['template']=='missile_launcher':
                    if not (catalog.get('expected_slot')=='slot_grenade_ability' and 'is_grenade_ability_weapon = true' in template_source and 'slot_grenade_ability' in raw.get(k,'') and 'broker_blitz_missile_launcher' in raw.get(k,'')):raise ValueError('wrong-slot source proof absent')
                    ability=native('scripts/settings/ability/player_abilities/abilities/broker_abilities.lua')
                    talent=native('scripts/settings/ability/archetype_talents/talents/broker_talents.lua')
                    if 'content/items/weapons/player/ranged/missile_launcher' not in ability or 'ability = PlayerAbilities.broker_missile_launcher' not in talent:raise ValueError('ability/talent link missing')
                else:
                    e=json.loads(r.get('scope_evidence',''))
                    actual_key=e['actual_suite'],e['actual_scenario'];actual=checked.get(actual_key)
                    if not actual or actual['status']!='PASS' or actual['template']!=r['template'] or actual['run_id']!=e['actual_run_id'] or actual['harness_sha256']!=e['actual_harness_sha256'] or actual['stdout']!=e['actual_log']:raise ValueError('unproven actual route execution')
                    if e['source']!=catalog['source'] or e['slot']!='slot_secondary' or r.get('raw_status')!='NOT_VERIFIED' or r['native_scenario'] not in ('responsive_root','responsive_initial_conflict'):raise ValueError('scope mismatch')
                    match=re.search(r'route_controller=(SmartStaffController|SmartPlasmaController|NativeLifecycle146); route_owned=(\d+); responsive_starts=0; slot=slot_secondary;',actual['detail'])
                    if not match or match[1]!=e['controller'] or int(match[2])<1:raise ValueError('actual route did not own input')
                    if match[1]=='NativeLifecycle146' and 'kind = "charge_ammo"' not in template_source:raise ValueError('missing native charge hierarchy')
                    if 'weapon_template.actions' not in template_source or 'weapon_template.action_input_hierarchy' not in template_source:raise ValueError('missing native action/input hierarchy')
                proven.add(k)
            except (OSError,ValueError,KeyError,TypeError) as err:
                problems.append({'case':k,'reason':str(err)});r['status']='ERROR'
    return valid,proven,problems


# The branch-absence path is intentionally independent of successful fixture
# execution. It accepts only the native ordinary-equipment graph, recomputed
# from the pinned archive in the existing source projection. Asset/physics
# placeholders do not supply graph edges or input conditions.
NATIVE_PIN='ea7fcdff8082f81cc37c15f997b288d35fb3d80c10ec0882581ea950662b10ef'
BRANCH_TYPE='native_branch_absence_v1'
BRANCH_SUITE='test_native_ranged143.lua'
BRANCH_KINDS={'vent':{'vent_overheat','vent_warp_charge'},
              'reload':{'reload_state','reload_shotgun'},
              'charge_release':{'charge','charge_ammo','overload_charge','overload_charge_position_finder','overload_charge_target_finder','overload_charge_weapon_special','charge_weapon_special'},
              'ads':{'aim','unaim','block_aiming','block_unaim'}}
SHOOT_KINDS={'shoot_hit_scan','shoot_pellets','shoot_projectile','flamer_gas_burst'}
OTHER_EMISSIONS={'spawn_projectile','chain_lightning','flamer_gas','overload_explosion','trigger_explosion','melee_explosive','damage_target','weapon_throw'}
POWER_KINDS={'activate_special','toggle_special','toggle_special_with_block','overload_charge_weapon_special','charge_weapon_special'}


def canonical(value):
    return json.dumps(value,sort_keys=True,separators=(',',':'),ensure_ascii=True)


def digest(value):
    return hashlib.sha256(canonical(value).encode()).hexdigest()


def recursive_inputs(value):
    if isinstance(value,dict):
        if isinstance(value.get('input'),str):yield value['input']
        for v in value.values():yield from recursive_inputs(v)
    elif isinstance(value,list):
        for v in value:yield from recursive_inputs(v)


def source_branch_fact(graph,field,source_text):
    """Return absence only for a complete graph and a narrowly defined field.

    We deliberately use a superset of every ordinary action, including actions
    that might be unreachable in a particular fixture. Unknown modes or dynamic
    state are not negative evidence. Native base abilities remain in the graph;
    their wield-only entries are outside the ordinary-weapon cadence scope.
    """
    actions=graph['actions']; ordinary={k:v for k,v in actions.items() if not v['base_ability_or_wield']}
    kinds={a['kind'] for a in ordinary.values()}; keys=set().union(*(set(a['keys']) for a in ordinary.values()))
    raw=set(recursive_inputs(graph['inputs']))
    if field in BRANCH_KINDS:
        relevant=BRANCH_KINDS[field]
        if kinds & relevant:return None
        if field=='reload' and (graph['reload_template'] or any('reload' in k for k in kinds)):return None
        if field=='charge_release' and (any('charge' in k for k in kinds) or keys & {'charge_template','required_charge_level','charge_level'}):return None
        if field=='ads' and (graph['alternate_fire'] or any('aim' in k for k in kinds)):return None
        return 'Complete declared ordinary action graph contains no '+', '.join(sorted(relevant))+' mechanism.'
    if field=='empty_ammo':
        if graph.get('ammo_template')=='no_ammo' and not graph['reload_template'] and not kinds & BRANCH_KINDS['reload']:
            return 'Native ammo_template is no_ammo and no ordinary reload/ammunition transfer branch exists; conventional empty-ammo test is inapplicable (resource limit remains applicable).'
        return None
    if field=='powered_lane':
        if graph['classification']!='PLAYER_MELEE' or graph.get('special_class') or graph.get('special_tweak_data') or kinds & POWER_KINDS:return None
        permitted={'wield','unwield','windup','sweep','block','block_windup','push','inspect','inspect_3p','weapon_shout','weapon_throw','target_finder','damage_target'}
        flags={k for k in keys if 'special_active' in k or 'activate_special' in k or 'toggle_special' in k or 'activate_weapon_special' in k or k=='weapon_special'}
        pattern=r'\b(?:\w*special_active\w*|activate_special\w*|deactivate_special\w*|toggle_special\w*|activate_weapon_special|deactivate_weapon_special)\b'
        if not flags and not re.search(pattern,source_text) and kinds<=permitted:
            return 'No native persistent special class, activation/toggle kind, activation flag, special-active follow-up field or source state condition; direct special attacks are a separate applicable field.'
        # Only exact cosmetic metadata, read-only inspection and the plain
        # unused ActionSweep flag may be removed from this source analysis.
        clean=re.sub(r'^\s*(?:_special_active|_sticky|_wielded_idling)\s*=\s*"fx_special_active",\s*$', '', source_text,flags=re.M)
        clean=re.sub(r'^\s*local special_active = inventory_slot_component\.special_active\s*$', '',clean,flags=re.M)
        clean=re.sub(r'^\s*return correct_scenario and not special_active and \(not current_action_name or current_action_name == "none"\)\s*$', '',clean,flags=re.M)
        if all('activate_special' not in a['keys'] or a['kind']=='sweep' for a in ordinary.values()):
            clean=re.sub(r'^\s*activate_special = true,\s*$', '',clean,flags=re.M)
            if flags=={'activate_special'}:flags=set()
        if kinds<=permitted and not flags and clean!=source_text and not re.search(pattern,clean):
            return 'Native graph has no persistent special class or state-writing action; remaining references are exact read-only inspection, cosmetic metadata, or the plain activate_special flag on ActionSweep (not its activate_special_during_sweep field).'
        return None
    if field in ('native_auto','native_single','native_burst'):
        # Only the native ActionShoot scheduling family can be proven absent
        # using these rate facts. Other emission classes are intentionally left
        # unresolved rather than misclassified as single or automatic.
        if kinds & OTHER_EMISSIONS:return None
        emissions=[a for a in ordinary.values() if a['kind'] in SHOOT_KINDS or any(k in a['keys'] for k in ('fire_configuration','fire_configurations','fire_special_configuration'))]
        if not emissions:return None
        possible=set()
        for a in emissions:
            if a['kind'] not in SHOOT_KINDS or not a.get('handling_resolved'):return None
            rate=a.get('fire_rate')
            if not isinstance(rate,dict):return None
            count=rate.get('max_shots');interval=rate.get('auto_fire_time')
            # Native stat lerps may affect timing, never a proven missing
            # max-shots mode. Treat unknown shot-count shape as unresolved.
            if isinstance(count,dict):return None
            if count not in (None,'INF') and (not isinstance(count,(int,float)) or count<1 or int(count)!=count):return None
            if interval is not None and not isinstance(interval,(int,float,dict)):return None
            if interval is None and (count=='INF' or isinstance(count,(int,float)) and count>1):return None
            if interval is not None and count in (None,'INF'):possible.add('native_auto')
            elif interval is not None and isinstance(count,(int,float)) and count>1:possible.add('native_burst')
            else:possible.add('native_single')
            # Simultaneous/alternating and special config may have independent
            # emission semantics; do not certify a missing cadence there.
            if a.get('multi_fire_mode') not in (None,'single') or a.get('fire_special_configuration') or a.get('fire_special_configurations'):return None
        if field not in possible:return 'All ordinary ActionShoot-family actions and their native handling fire_rate definitions resolve to '+', '.join(sorted(possible))+'; requested cadence is absent.'
    return None


class NativeBranchProofVerifier:
    def __init__(self,native_archive,harness,native_root=None,launcher=None):
        import tempfile,subprocess,sys
        self.archive=Path(native_archive);self.harness=Path(harness);self.tmp=None
        if hashlib.sha256(self.archive.read_bytes()).hexdigest()!=NATIVE_PIN:raise ValueError('native branch proof archive SHA-256 mismatch')
        self.zip=zipfile.ZipFile(self.archive);self.names={}
        for entry in self.zip.namelist():
            if entry.endswith('/'):continue
            parts=entry.split('/',1);rel=parts[1] if len(parts)==2 else parts[0]
            if rel in self.names:raise ValueError('duplicate native source path')
            self.names[rel]=entry
        if native_root is None:
            self.tmp=tempfile.TemporaryDirectory(prefix='sf143-proof-')
            from run_offline import unpack
            native_root=unpack(self.archive,Path(self.tmp.name),NATIVE_PIN)
        self.native_root=Path(native_root);self.launcher=Path(launcher) if launcher else None
        self.graphs={};self.errors={};self.proofs={};self.source_hashes={}
        self.catalog={}
        # Derive inventory from the actual source, not a row's self-declared
        # source path or an externally supplied template label.
        from native_inventory import inventory
        with tempfile.TemporaryDirectory(prefix='sf143-inventory-') as td:
            for row in inventory(self.native_root,Path(td))[0]:self.catalog[row['template']]=row
    def close(self):
        self.zip.close()
        if self.tmp:self.tmp.cleanup()
    def __enter__(self):return self
    def __exit__(self,*args):self.close()
    def native_bytes(self,path):
        if path not in self.names:raise ValueError('missing native source '+path)
        b=self.zip.read(self.names[path])
        if not (self.native_root/path).is_file() or (self.native_root/path).read_bytes()!=b:raise ValueError('extracted native source mismatch '+path)
        return b
    def native_sha(self,path):
        if path not in self.source_hashes:self.source_hashes[path]=hashlib.sha256(self.native_bytes(path)).hexdigest()
        return self.source_hashes[path]
    def graph(self,template):
        import subprocess,sys
        if template in self.graphs:return self.graphs[template]
        if template in self.errors:raise ValueError(self.errors[template])
        try:
            row=self.catalog[template]
            if row['expected_slot'] not in ('slot_primary','slot_secondary') and template!='needlepistol_p1_m3':raise ValueError('not ordinary weapon scope')
            cmd=([str(self.launcher)] if self.launcher else [sys.executable,str(self.harness/'lua54.py'),'run'])+[str(self.harness/BRANCH_SUITE),str(self.harness),str(self.harness),str(self.native_root),template,'__branch_graph__']
            p=subprocess.run(cmd,capture_output=True,text=True,encoding='utf-8',timeout=30)
            marker='BRANCH_GRAPH|'+template+'|';lines=[x for x in p.stdout.splitlines() if x.startswith(marker)]
            if p.returncode or p.stderr.strip() or len(lines)!=1:raise ValueError('native graph projection failed: '+p.stderr.strip()[:500])
            g=json.loads(lines[0][len(marker):]);
            if g['template']!=template or g['source']!=row['source']:raise ValueError('native template identity mismatch')
            if not all(isinstance(g[k],dict) and g[k] for k in ('actions','inputs','hierarchy','dependencies')):raise ValueError('incomplete graph')
            base='scripts/settings/equipment/weapon_templates/base_template_settings.lua'
            hierarchy='scripts/utilities/action/action_input_hierarchy.lua'
            if not all(g['dependencies'].get(x) is True for x in (row['source'],base,hierarchy)):raise ValueError('incomplete inherited native graph')
            for source in g['dependencies']:
                self.native_sha(source)
                if not g['dependencies'][source] and ('action_input_setup' in source or 'base_template_settings' in source or 'action_input_hierarchy' in source or 'weapon_handling_templates' in source or 'reload_templates/' in source):raise ValueError('structural graph dependency omitted: '+source)
            for a in g['actions'].values():
                if not a.get('kind') or not isinstance(a.get('keys'),dict):raise ValueError('incomplete native action')
            # All inherited action destinations and parser inputs must resolve.
            # Wield helpers may have native conditional entries; inspect them
            # too, but do not evaluate conditions against invented resources.
            def edges(v):
                if isinstance(v,dict):
                    if 'action_name' in v and isinstance(v['action_name'],str):yield v['action_name']
                    for x in v.values():yield from edges(x)
            for a in g['actions'].values():
                for dest in edges(a.get('allowed_chain_actions',{})):
                    if dest not in g['actions']:raise ValueError('unresolved native action destination '+dest)
            graph_native='scripts/settings/equipment/weapon_templates/weapon_templates.lua'
            handler='scripts/settings/equipment/weapon_action_handler_data.lua'
            action_handler='scripts/utilities/action/action_handler.lua'
            source_hashes={source:self.native_sha(source) for source in sorted(set(g['dependencies'])|{graph_native,handler,action_handler,'scripts/foundation/utilities/table.lua'})}
            # Native action kind -> class path, including inherited classes.
            text=self.native_bytes(handler).decode('utf-8-sig');mapping=dict(re.findall(r'\b(\w+)\s*=\s*_require_weapon_action\("([^\"]+)"\)',text))
            for kind in sorted({a['kind'] for a in g['actions'].values()}):
                if kind not in mapping:raise ValueError('unmapped native action kind '+kind)
                source='scripts/extension_systems/weapon/actions/'+mapping[kind]+'.lua';source_hashes[source]=self.native_sha(source)
            # ActionShoot shared rate semantics and special activation class
            # source are pinned alongside the graph; no production mode
            # heuristic is used to establish source absence.
            for source in ('scripts/extension_systems/weapon/actions/action_shoot.lua','scripts/extension_systems/weapon/actions/action_sweep.lua','scripts/extension_systems/weapon/actions/action_windup.lua','scripts/extension_systems/weapon/actions/action_vent_overheat.lua','scripts/extension_systems/weapon/actions/action_vent_warp_charge.lua'):
                source_hashes[source]=self.native_sha(source)
            g['source_hashes']=source_hashes;g['native_archive_sha256']=NATIVE_PIN;self.graphs[template]=g;return g
        except (OSError,ValueError,KeyError,TypeError,subprocess.TimeoutExpired) as err:
            self.errors[template]=str(err);raise ValueError(str(err)) from err
    def direct_special_lane_absence17(self,g,template,field):
        # Narrow extension of the existing verifier: ordinary weapon graph,
        # not a statement about external engine buffs or unrelated abilities.
        if field!='powered_lane' or g['classification']!='PLAYER_MELEE':return None,{}
        ordinary={n:a for n,a in g['actions'].items() if not a['base_ability_or_wield']}
        allowed={'wield','unwield','windup','sweep','block','block_windup','push','inspect','inspect_3p','weapon_shout','weapon_throw'}
        if not ordinary or not {a['kind'] for a in ordinary.values()}<=allowed:return None,{}
        special_keys={k for a in ordinary.values() for k in a['keys'] if 'special' in k}
        base='scripts/extension_systems/weapon/'
        extra={}
        def text(rel):
            b=self.native_bytes(rel);extra[rel]=self.native_sha(rel);return b.decode('utf-8-sig')
        # Every reachable state writer must be an explicitly understood
        # native conditional. Unknown action classes fail closed.
        expected={'action_sweep.lua':['activate_special_during_sweep','toggle_special_on_during_sweep'],
                  'action_windup.lua':['activate_special_during_windup'],
                  'action_block.lua':['weapon_special'],
                  'action_push.lua':['activate_special']}
        for path in sorted(g['source_hashes']):
            if not path.startswith(base+'actions/'):continue
            name=path.rsplit('/',1)[1]
            # Graph verifier pins common ranged classes even for melee. They
            # are not reachable from an ordinary melee action.
            if name in ('action_shoot.lua','action_vent_overheat.lua','action_vent_warp_charge.lua'):continue
            body=text(path)
            writers=re.findall(r'if action_settings\.(\w+) then\s+self\._weapon_extension:set_wielded_weapon_weapon_special_active\(t, true(?:, [^)]*)?\)',body)
            count=len(re.findall(r'set_wielded_weapon_weapon_special_active\(t, true(?:, [^)]*)?\)',body))
            if count!=len(writers) or sorted(writers)!=sorted(expected.get(name,[])) or re.search(r'\bspecial_active\s*=\s*true',body):return None,{}
        text(base+'actions/action_weapon_base.lua')
        ext=text(base+'player_unit_weapon_extension.lua')
        handler=text('scripts/utilities/action/action_handler.lua')
        util=text('scripts/utilities/weapon_special.lua')
        if 'if want_active and can_set_active then' not in ext or 'inventory_slot_component.special_active = false' not in ext or re.search(r'set_wielded_weapon_weapon_special_active\(t, true',util):return None,{}
        cls=g.get('special_class')
        if template.startswith(('powermaul_shield_p1_m','dual_shivs_p1_m')):
            route='action_special_activation' if template.startswith('powermaul_shield') else 'action_special_throw'
            kind='weapon_shout' if route=='action_special_activation' else 'weapon_throw'
            required_cls='WeaponSpecialBlockCharges' if kind=='weapon_shout' else 'WeaponSpecialKillCountCharges'
            if special_keys or cls!=required_cls or ordinary.get(route,{}).get('kind')!=kind:return None,{}
            cls_path=base+'special_classes/weapon_special_'+('block_charges' if kind=='weapon_shout' else 'kill_count_charges')+'.lua'
            body=text(cls_path);direct=text(base+'actions/action_'+kind+'.lua')
            if 'num_special_charges' not in body or 'num_charges_to_consume_on_activation' not in direct or re.search(r'set_wielded_weapon_weapon_special_active|\bspecial_active\s*=',body):return None,{}
            return 'Native ordinary resource-backed '+kind+' consumes charges; all reachable activation writers are guarded by fields absent from this graph. The resource class does not activate persistent special state. A separate powered melee lane is absent; the direct special is independently applicable.',extra
        if template.startswith('ogryn_powermaul_slabshield_p1_m'):
            if cls or g.get('special_tweak_data') or special_keys!={'weapon_special'}:return None,{}
            if [n for n,a in ordinary.items() if 'weapon_special' in a['keys']]!=['action_weapon_special'] or ordinary['action_weapon_special']['kind']!='block':return None,{}
            block=text(base+'actions/action_block.lua')
            if 'if action_settings.weapon_special then\n\t\tself._weapon_extension:set_wielded_weapon_weapon_special_active(t, false, "manual_toggle")' not in block:return None,{}
            if 'self:_finish_action(handler_data, "new_interrupting_action", interrupting_action_data, t, action_start_params, condition_func_params)' not in handler:return None,{}
            return 'The sole ordinary special-state writer is the direct special block; native ActionBlock.finish clears it before the next ActionHandler.start_action. No persistent special class or ordinary powered sweep activation writer exists.',extra
        if template=='transonic_sword_p1_m1':
            if cls or g.get('special_tweak_data') or special_keys!={'damage_type_special_active'}:return None,{}
            sweep=text(base+'actions/action_sweep.lua')
            if 'damage_type_special_active = action_settings.damage_type_special_active or damage_type' not in sweep:return None,{}
            return 'Ordinary transonic direct parry/special sweep graph has no applicable special activation writer or persistent special class; damage_type_special_active is a read-only conditional damage-type field, not a state activation route.',extra
        return None,{}

    def proof(self,template,field):
        g=self.graph(template);reason=source_branch_fact(g,field,self.native_bytes(g['source']).decode('utf-8-sig'))
        additional={}
        if not reason:reason,additional=self.direct_special_lane_absence17(g,template,field)
        if not reason:return None
        if reason.startswith('Native graph has no persistent special class or state-writing action;') and re.search(r'\bactivate_special\b',self.native_bytes('scripts/extension_systems/weapon/actions/action_sweep.lua').decode('utf-8-sig')):return None
        scope='ordinary_native_melee' if g['slot']=='slot_primary' else 'ordinary_native_secondary'
        p={'type':BRANCH_TYPE,'template':template,'matrix_field':field,'required_native_mechanism':field,'native_source_path':g['source'],'native_source_sha256':g['source_hashes'][g['source']],'native_archive_sha256':NATIVE_PIN,'resolved_native_graph_sha256':digest(g),'resolved_action_input_hierarchy_sha256':digest(g['hierarchy']),'resolved_inherited_definitions':{k:v for k,v in g['source_hashes'].items() if 'action_input_setup' in k or 'base_template_settings' in k or 'action_input_hierarchy' in k},'available_native_action_kinds':sorted({a['kind'] for a in g['actions'].values()}),'available_resource_mechanisms':{'ammo_template':g.get('ammo_template'),'reload_template':g['reload_template'],'special_class':g.get('special_class'),'charge_actions':sorted(k for k,a in g['actions'].items() if 'charge' in a['kind']),'vent_actions':sorted(k for k,a in g['actions'].items() if a['kind'] in BRANCH_KINDS['vent'])},'actual_controller_scope':scope,'proof_reason':reason}
        if additional:p['additional_native_source_hashes']=additional
        p['evidence_id']=digest(p);self.proofs[p['evidence_id']]=p;return p
    def verify(self,evidence,template,field):
        if evidence.get('type')!=BRANCH_TYPE or evidence.get('template')!=template or evidence.get('matrix_field')!=field:raise ValueError('branch proof identity mismatch')
        expected=self.proof(template,field)
        if not expected or evidence!=expected:raise ValueError('unproven native branch absence or mismatched graph evidence')
        return expected
    def export(self,path):
        path=Path(path);(path/'NATIVE_BRANCH_GRAPH_143.json').write_text(json.dumps({'native_archive_sha256':NATIVE_PIN,'graphs':self.graphs,'unresolved_graphs':self.errors},sort_keys=True,indent=2)+'\n')
        (path/'NATIVE_BRANCH_ABSENCE_143.json').write_text(json.dumps(self.proofs,sort_keys=True,indent=2)+'\n')

def remaining_fields(harness):
    p=Path(harness)/'remaining_scope143.json'
    data=json.loads(p.read_text())
    if data['parent_archive_sha256']!='2558b403068e634c3167ab457e6740ade3fc19270e548d1ed685511d6ffe01d8':raise ValueError('wrong parent scope pin')
    fields={(x['template'],x['field']) for x in data['fields']}
    if len(fields)!=len(data['fields']) or len(fields)!=723:raise ValueError('remaining matrix scope identity mismatch')
    return fields


def pending_fields(harness):
    p=Path(harness)/'pending_scope143.json'
    data=json.loads(p.read_text())
    if data['parent_archive_sha256']!='ed6783ea1fc22e470c936bac09f38cbc375c3eeac65140f54e9975f9609abbe5':raise ValueError('wrong B12 scope pin')
    fields={(x['template'],x['field']) for x in data['fields']}
    if len(fields)!=449 or len(data['fields'])!=449 or not fields<=remaining_fields(harness):raise ValueError('B12 pending identity mismatch')
    return fields

def pending_b14_fields(harness):
    p=Path(harness)/'pending_scope_b14_143.json'
    data=json.loads(p.read_text())
    if data['parent_archive_sha256']!='a8d7b0574e851fbc55e841ae93f7c2d1b46f774d793d5d5a3f0e64ad25328f8b':raise ValueError('wrong B13 scope pin')
    fields={(x['template'],x['field']) for x in data['fields']}
    if len(fields)!=216 or len(data['fields'])!=216 or not fields<=pending_fields(harness):raise ValueError('B13 pending identity mismatch')
    return fields


def branch_selftest(verifier):
    from copy import deepcopy
    p=verifier.proof('autogun_p1_m1','vent')
    assert p and verifier.verify(p,p['template'],p['matrix_field'])==p
    checks=1
    def reject(e,t,f):
        nonlocal checks
        try:verifier.verify(e,t,f)
        except (ValueError,KeyError):checks+=1;return
        raise AssertionError('unproven absence accepted')
    for key,value in [('native_source_sha256','0'*64),('native_source_path','missing.lua'),('resolved_inherited_definitions',{}),('resolved_native_graph_sha256','0'*64),('actual_controller_scope','wrong_controller'),('proof_reason','fixture cannot execute'),('native_archive_sha256','0'*64)]:
        bad=deepcopy(p);bad[key]=value;reject(bad,p['template'],p['matrix_field'])
    reject(p,'forcestaff_p2_m1','vent');reject(p,p['template'],'reload')
    false=deepcopy(p);false['template']='forcestaff_p2_m1';reject(false,'forcestaff_p2_m1','vent')
    print('BRANCH_PROOF_SELFTEST PASS; checks='+str(checks))
    return checks


def selftest():
    a=('suite','a');b=('suite','b')
    def row(k,s):return {'suite':k[0],'scenario_id':k[1],'status':s}
    def check(expected,rows,proof=()):return required_scope_complete(expected,rows,proof)
    assert check([a,b],[row(a,'PASS'),row(b,'PASS')])['complete']
    assert check([a,b],[row(a,'PASS'),row(b,'NOT_APPLICABLE')],[b])['complete']
    assert not check([a,b],[row(a,'PASS'),row(b,'NOT_APPLICABLE')])['complete']
    for s in ('NOT_VERIFIED','FAIL','ERROR','NOT RUN','LIVE_VERIFIED'):
        assert not check([a,b],[row(a,'PASS'),row(b,s)])['complete']
    assert check([a,b],[row(a,'PASS')])['missing']==[b]
    assert check([a],[row(a,'PASS'),row(a,'PASS')])['duplicates']==[a]
    assert not check([],[])['complete']
    assert not matrix_scope([{'template':'x','root':'PASS_CONTROLLED_FIXTURE','root_evidence':'case'}],['root','terminal'])['complete']
    assert not matrix_scope([{'template':'x','root':'PASS_CONTROLLED_FIXTURE'}],['root'])['complete']
    assert matrix_scope([{'template':'x','root':'PASS_CONTROLLED_FIXTURE','root_evidence':'case'}],['root'])['complete']
    assert not matrix_scope([{'template':'x','root':'NOT_APPLICABLE'}],['root'])['complete']
    assert not matrix_scope([{'template':'x','root':'PASS_CONTROLLED_FIXTURE','root_evidence':'case'}],['root'],{'x','y'})['complete']
    assert not matrix_scope([{'template':'x','root':'PASS_CONTROLLED_FIXTURE','root_evidence':'case'}],['root'],{'x'},{'different case'})['complete']
    # The offline evidence verifier has no path that sets a LIVE result.
    assert scope_status(check([a],[row(a,'PASS')]))=='PASS'
    assert scope_status(check([a],[row(a,'LIVE_VERIFIED')]))=='NOT_VERIFIED'
    print('GATE_SELFTEST PASS: complete, proven/unproven NA, unresolved, missing, failure/error, duplicate, empty, matrix and LIVE separation')

if __name__=='__main__':selftest()
