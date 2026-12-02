"""Fail-closed evidence checks for the existing 143 gate. No production code."""
from collections import Counter
from pathlib import Path
import hashlib,json,re,subprocess,zipfile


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


MATRIX_PASS = frozenset({"PASS_CONTROLLED_FIXTURE", "PASS_CONTROLLED_NATIVE_LUA", "PASS_FULL_CORE_INTEGRATION"})


def matrix_field_scope(required, observations, verified_absent=()):
    """Evaluate exact template/field pairs from the independent inventory."""
    required = list(required)
    allowed = set(required)
    proven = set(verified_absent)
    cases = []
    accepted_proofs = set()
    errors = []
    for row in observations:
        key = row["template"], row["matrix_field"]
        status = row["status"]
        evidence = row.get("evidence")
        if key not in allowed:
            errors.append((key, "unexpected matrix field"))
            continue
        if status in MATRIX_PASS:
            status = "PASS" if evidence else "NOT_VERIFIED"
        elif status == "PASS":
            status = "NOT_VERIFIED"  # Matrix PASS must identify its evidence class.
        if status == "NOT_APPLICABLE" and evidence and (*key, evidence) in proven:
            accepted_proofs.add(key)
        cases.append(dict(suite=key[0], scenario_id=key[1], status=status))
    result = required_scope_complete(required, cases, accepted_proofs)
    result["evidence_errors"] = errors
    return result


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


def actionshoot_cadence(action):
    if not action.get('handling_resolved'):
        return None
    rate = action.get('fire_rate')
    if not isinstance(rate, dict):
        return None
    count, interval = rate.get('max_shots'), rate.get('auto_fire_time')
    if count not in (None, 'INF') and (not isinstance(count, (int, float)) or count < 1 or int(count) != count):
        return None
    if interval is not None and not isinstance(interval, (int, float, dict)):
        return None
    if interval is None and (count == 'INF' or isinstance(count, (int, float)) and count > 1):
        return None
    if interval is not None and count in (None, 'INF'):
        return 'native_auto'
    if interval is not None and isinstance(count, (int, float)) and count > 1:
        return 'native_burst'
    return 'native_single'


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
            cadence=actionshoot_cadence(a) if a['kind'] in SHOOT_KINDS else None
            if not cadence:return None
            possible.add(cadence)
            # Simultaneous/alternating and special config may have independent
            # emission semantics; do not certify a missing cadence there.
            if a.get('multi_fire_mode') not in (None,'single') or a.get('fire_special_configuration') or a.get('fire_special_configurations'):return None
        if field not in possible:return 'All ordinary ActionShoot-family actions and their native handling fire_rate definitions resolve to '+', '.join(sorted(possible))+'; requested cadence is absent.'
    return None


class NativeBranchProofVerifier:
    def __init__(self,native_archive,harness,native_root=None,launcher=None,*,repo=None,native_ref=None):
        if native_archive is None and (repo is None or native_ref is None or native_root is None):
            raise ValueError('Provide the pinned Git reference and native source root')
        self.git_objects = {}
        self.zip = None
        import tempfile
        self.harness=Path(harness);self.tmp=None;self.names={}
        if native_archive is not None:
            self.archive=Path(native_archive)
            if hashlib.sha256(self.archive.read_bytes()).hexdigest()!=NATIVE_PIN:
                raise ValueError('native branch proof archive SHA-256 mismatch')
            self.zip=zipfile.ZipFile(self.archive)
            for entry in self.zip.namelist():
                if entry.endswith('/'):continue
                parts=entry.split('/',1);rel=parts[1] if len(parts)==2 else parts[0]
                if rel in self.names:raise ValueError('duplicate native source path')
                self.names[rel]=entry
            if native_root is None:
                self.tmp=tempfile.TemporaryDirectory(prefix='sf143-proof-')
                from run_offline import unpack
                native_root=unpack(self.archive,Path(self.tmp.name),NATIVE_PIN)
        else:
            native_subtree='native_source/Darktide-Source-Code-1.13.4'
            tree=subprocess.check_output(['git','-C',str(repo),'rev-parse',f'{native_ref}:native_source'],text=True).strip()
            if tree!='da59411f11d65e5758911fdf3c628eb417c69eaf':
                raise ValueError('Native Git tree differs from the verified B17 import')
            entries=subprocess.check_output(['git','-C',str(repo),'ls-tree','-rz',f'{native_ref}:{native_subtree}'])
            for entry in entries.split(b'\0')[:-1]:
                metadata,path=entry.split(b'\t',1)
                mode,kind,oid=metadata.decode().split()
                if kind!='blob' or mode not in ('100644','100755'):
                    raise ValueError('Unexpected native object mode')
                self.git_objects[path.decode()]=oid
        self.native_root=Path(native_root);self.launcher=Path(launcher) if launcher else None
        self.graphs={};self.errors={};self.proofs={};self.source_hashes={}
        self.catalog={}
        # Derive inventory from the actual source, not a row's self-declared
        # source path or an externally supplied template label.
        from native_inventory import inventory
        with tempfile.TemporaryDirectory(prefix='sf143-inventory-') as td:
            for row in inventory(self.native_root,Path(td))[0]:self.catalog[row['template']]=row
    def close(self):
        if self.zip:self.zip.close()
        if self.tmp:self.tmp.cleanup()
    def __enter__(self):return self
    def __exit__(self,*args):self.close()
    def native_bytes(self,path):
        local=(self.native_root/path).read_bytes()
        if self.zip:
            expected=self.zip.read(self.names[path])
            valid=expected==local
        else:
            blob_header=f'blob {len(local)}\0'.encode()
            valid=hashlib.sha1(blob_header+local).hexdigest()==self.git_objects.get(path)
        if not valid:raise ValueError('extracted native source mismatch '+path)
        return local
    def native_sha(self,path):
        if path not in self.source_hashes:self.source_hashes[path]=hashlib.sha256(self.native_bytes(path)).hexdigest()
        return self.source_hashes[path]
    def graph(self,template):
        import sys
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

    def hitscan_cadence_absence18(self, graph, field):
        if field not in {'native_auto', 'native_single', 'native_burst'} or graph['classification'] != 'PLAYER_RANGED':
            return None, {}
        ordinary = [action for action in graph['actions'].values() if not action['base_ability_or_wield']]
        allowed = {'shoot_hit_scan', 'ranged_wield', 'wield', 'unwield', 'inspect', 'inspect_3p',
                   'aim', 'unaim', 'reload_state', 'sweep', 'windup', 'toggle_special'}
        if not {action['kind'] for action in ordinary} <= allowed:
            return None, {}
        emissions = [action for action in ordinary if action['kind'] == 'shoot_hit_scan']
        possible = {actionshoot_cadence(action) for action in emissions}
        if not possible or None in possible or field in possible:
            return None, {}
        if any(action.get('multi_fire_mode') not in (None, 'single', 'alternating') for action in emissions):
            return None, {}

        base = 'scripts/extension_systems/weapon/'
        shoot = self.native_bytes(base + 'actions/action_shoot.lua').decode('utf-8-sig')
        hitscan = self.native_bytes(base + 'actions/action_shoot_hit_scan.lua').decode('utf-8-sig')
        if re.search(r'ActionShootHitScan\.(?:fixed_update|_next_fire_state|_fire_rate_settings)\s*=', hitscan):
            return None, {}
        if any(line not in shoot for line in (
            'local max_num_shots = fire_rate_settings.max_shots or math.huge',
            'elseif self._multi_fire_mode == MultiFireModes.simultaneous',
            'local fire_rate = weapon_handling_template.fire_rate or EMPTY_TABLE',
            'return self._inventory_slot_component.special_active and self._fire_special_configurations or self._base_fire_configurations',
        )):
            return None, {}

        special = graph.get('special_class')
        additional = {}
        if special == 'WeaponSpecialActivateToggle':
            path = base + 'special_classes/weapon_special_activate_toggle.lua'
            body = self.native_bytes(path).decode('utf-8-sig')
            if re.search(r'fire_rate|weapon_handling|multi_fire_mode', body):
                return None, {}
            additional[path] = self.native_sha(path)
        elif special or graph.get('special_tweak_data'):
            return None, {}
        return ('All ordinary hitscan actions use the pinned ActionShoot scheduler. '
                'Alternating and selected special shot configurations preserve the native handling rate. '
                'Declared cadence is ' + ', '.join(sorted(possible)) + '; requested cadence is absent.', additional)

    def specialized_cadence_absence18(self, graph, field):
        if field not in {'native_auto', 'native_burst'} or graph['classification'] != 'PLAYER_RANGED':
            return None
        if graph.get('special_class') or graph.get('special_tweak_data'):
            return None
        passive = {'aim', 'unaim', 'wield', 'ranged_wield', 'inspect', 'inspect_3p', 'reload_state',
                   'sweep', 'windup', 'push', 'overload_charge', 'overload_charge_position_finder',
                   'overload_charge_target_finder', 'vent_overheat', 'vent_warp_charge'}
        base = 'scripts/extension_systems/weapon/actions/'
        single_actions = {
            'spawn_projectile': ('ActionSpawnProjectile', 'action_spawn_projectile.lua',
                                 'local should_fire = not has_fired and spawn_projectile_time_scaled <= time_in_action',
                                 'projectiles_fired[ii] = true'),
            'trigger_explosion': ('ActionExplosion', 'action_trigger_explosion.lua',
                                  'self:_explode(charge_level)', 'Explosion.create_explosion'),
            'chain_lightning': ('ActionChainLightning', 'action_chain_lightning.lua',
                                'self:_find_new_targets(t)', 'self:_deal_damage(t, time_in_action, source_item)'),
        }
        scheduled = {
            'shoot_hit_scan': ('ActionShootHitScan', 'action_shoot_hit_scan.lua'),
            'flamer_gas': ('ActionFlamerGas', 'action_flamer_gas.lua'),
            'flamer_gas_burst': ('ActionFlamerGasBurst', 'action_flamer_gas_burst.lua'),
        }
        ordinary = {name: action for name, action in graph['actions'].items() if not action['base_ability_or_wield']}
        possible = set()
        for name, action in ordinary.items():
            kind = action['kind']
            if kind in passive:
                continue
            if kind == 'overload_explosion':
                hazard = self.native_bytes(base + 'action_overload_explosion.lua').decode('utf-8-sig')
                if (name != 'action_overheat_explode' or action.get('start_input') is not None
                    or 'state_component.reason == "overheat"' not in hazard):
                    return None
                continue
            if kind in single_actions:
                cls, path, *behavior = single_actions[kind]
                body = self.native_bytes(base + path).decode('utf-8-sig')
                if f'class("{cls}", "ActionWeaponBase")' not in body or not all(item in body for item in behavior):
                    return None
                if re.search(r'fire_rate_settings|_next_fire_state', body):
                    return None
                possible.add('native_single')
                continue
            if kind not in scheduled or action.get('multi_fire_mode') not in (None, 'single'):
                return None
            cls, path = scheduled[kind]
            body = self.native_bytes(base + path).decode('utf-8-sig')
            if f'class("{cls}", "ActionShoot")' not in body or re.search(r'_next_fire_state|_fire_rate_settings', body):
                return None
            cadence = actionshoot_cadence(action)
            if cadence is None or action.get('fire_special_configuration') or action.get('fire_special_configurations'):
                return None
            possible.add(cadence)
        if not possible or field in possible:
            return None
        return ('Pinned native plasma overload is a hazard where present. Projectile spawns, explosions and '
                'chain roots use their own action dispatch where present. Configured ActionShoot fire rates '
                'resolve to ' + ', '.join(sorted(possible)) + '; requested firing cadence is absent.')

    def pellet_cadence_absence18(self, graph, field):
        if field not in {'native_auto', 'native_burst'} or graph['classification'] != 'PLAYER_RANGED':
            return None, {}
        if graph.get('special_class') or graph.get('special_tweak_data'):
            return None, {}
        actions = [action for action in graph['actions'].values() if not action['base_ability_or_wield']]
        allowed = {'shoot_pellets', 'aim', 'unaim', 'wield', 'ranged_wield', 'unwield',
                   'inspect', 'inspect_3p', 'reload_state', 'sweep', 'windup'}
        if not {action['kind'] for action in actions} <= allowed:
            return None, {}
        emissions = [action for action in actions if action['kind'] == 'shoot_pellets']
        conditional = [graph['conditional']]
        for action in actions:
            conditional.extend([action.get('conditional_state_to_action_input', {}),
                                action.get('running_action_state_to_action_input', {})])
        if not emissions or any(route.get('input_name') != 'reload'
                                for routes in conditional for route in routes.values()):
            return None, {}
        for action in emissions:
            key = action.get('start_input')
            sequence = graph['inputs'].get(key, {}).get('input_sequence', {})
            if sequence != {'1': {'input': 'action_one_pressed', 'value': True}}:
                return None, {}
            if action.get('multi_fire_mode') not in (None, 'single') or not action.get('handling_resolved'):
                return None, {}
            rate = action.get('fire_rate')
            if rate is None and not action.get('weapon_handling_template'):
                continue
            if actionshoot_cadence(action) != 'native_single' or rate.get('auto_fire_time') is not None:
                return None, {}

        base = 'scripts/extension_systems/weapon/'
        required = {
            'scripts/utilities/action/action_handler.lua': (
                'tweak_component.weapon_handling_template_name = action_settings.weapon_handling_template or "none"',
            ),
            base + 'player_unit_weapon_extension.lua': (
                'PlayerUnitWeaponExtension.weapon_handling_template = function (self)\n'
                '\tlocal template_name = self._weapon_tweak_templates_component.weapon_handling_template_name\n\n'
                '\tif template_name == "none" then\n\t\treturn\n\tend',
            ),
            base + 'actions/action_shoot.lua': (
                'local weapon_handling_template = self._weapon_extension:weapon_handling_template() or EMPTY_TABLE',
                'local fire_rate = weapon_handling_template.fire_rate or EMPTY_TABLE',
            ),
            base + 'actions/action_shoot_pellets.lua': (
                'class("ActionShootPellets", "ActionShoot")',
                'if num_pellets_fired < num_pellets_total then\n\t\treturn "shooting"',
                'elseif auto_fire_time then\n\t\treturn "waiting_to_shoot"',
                'self._weapon_extension:set_wielded_weapon_weapon_special_active(t, false, "shot_complete")\n\n\t\treturn "shot"',
                'if special_active and shotshell_special_template then\n\t\tshotshell_template = shotshell_special_template',
            ),
        }
        for path, fragments in required.items():
            native = self.native_bytes(path).decode('utf-8-sig')
            if not all(fragment in native for fragment in fragments):
                return None, {}
        return ('Ordinary pellet roots require a new primary press. The pinned scheduler processes '
                'pellets from the selected shell, including the ammo-selected shell, and stops without '
                'an auto-fire interval. Neither the named single-shot rate nor the empty native '
                'handling fallback has one.', {path: self.native_sha(path) for path in required})

    def gauntlet_projectile_cadence18(self, graph, template, field):
        if template != 'ogryn_gauntlet_p1_m1' or field not in {'native_auto', 'native_burst'}:
            return None, {}
        if graph['classification'] != 'PLAYER_RANGED' or graph['slot'] != 'slot_secondary':
            return None, {}
        ordinary = {name: action for name, action in graph['actions'].items() if not action['base_ability_or_wield']}
        passive = {'ranged_wield', 'wield', 'unwield', 'aim', 'unaim', 'reload_state',
                   'windup', 'sweep', 'melee_explosive', 'inspect', 'inspect_3p'}
        fire = {name: action for name, action in ordinary.items() if action['kind'] not in passive}
        if set(fire) != {'action_shoot_zoomed'}:
            return None, {}
        shot = fire['action_shoot_zoomed']
        sequence = graph['inputs'].get('zoom_shoot', {}).get('input_sequence')
        if (shot['kind'] != 'shoot_projectile' or shot.get('start_input') != 'zoom_shoot'
                or shot.get('weapon_handling_template') or shot.get('fire_rate') is not None
                or not shot.get('handling_resolved') or shot.get('multi_fire_mode') not in (None, 'single')
                or 'fire_configuration' not in shot['keys']
                or {'fire_configurations', 'fire_special_configuration', 'fire_special_configurations'} & set(shot['keys'])
                or sequence != {'1': {'input': 'action_one_pressed', 'value': True}}):
            return None, {}
        base = 'scripts/extension_systems/weapon/'
        required = {
            'scripts/utilities/action/action_handler.lua': (
                'tweak_component.weapon_handling_template_name = action_settings.weapon_handling_template or "none"',
            ),
            base + 'player_unit_weapon_extension.lua': (
                'if template_name == "none" then\n\t\treturn\n\tend',
            ),
            base + 'actions/action_shoot.lua': (
                'local fire_rate = weapon_handling_template.fire_rate or EMPTY_TABLE',
                'elseif auto_fire_time then\n\t\treturn "waiting_to_shoot"\n\telse\n\t\treturn "shot"',
            ),
            base + 'actions/action_shoot_projectile.lua': (
                'class("ActionShootProjectile", "ActionShoot")',
            ),
        }
        for path, fragments in required.items():
            native = self.native_bytes(path).decode('utf-8-sig')
            if not all(fragment in native for fragment in fragments):
                return None, {}
            if path.endswith('action_shoot_projectile.lua') and re.search(
                    r'ActionShootProjectile\.(?:fixed_update|_next_fire_state|_fire_rate_settings)\s*=', native):
                return None, {}
        return ('Ordinary Gauntlet fire has one ADS projectile action with a separate physical press. '
                'The pinned projectile action inherits the ActionShoot terminal scheduler, and '
                'the native empty handling rate supplies no automatic or burst interval. '
                'The melee explosive special is a different action mechanism.',
                {path: self.native_sha(path) for path in required})

    def proof(self,template,field):
        g=self.graph(template);reason=source_branch_fact(g,field,self.native_bytes(g['source']).decode('utf-8-sig'))
        additional={}
        if not reason:reason,additional=self.direct_special_lane_absence17(g,template,field)
        if not reason:reason,additional=self.hitscan_cadence_absence18(g,field)
        if not reason:reason=self.specialized_cadence_absence18(g,field)
        if not reason:reason,additional=self.pellet_cadence_absence18(g,field)
        if not reason:reason,additional=self.gauntlet_projectile_cadence18(g,template,field)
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
    for template, absent, present in (
        ('dual_autopistols_p1_m1', 'native_single', 'native_auto'),
        ('dual_stubpistols_p1_m1', 'native_burst', 'native_single'),
        ('needlepistol_p1_m1', 'native_auto', 'native_single'),
    ):
        certificate = verifier.proof(template, absent)
        assert certificate and verifier.verify(certificate, template, absent) == certificate
        assert verifier.proof(template, present) is None
        checks += 2
    assert verifier.proof('needlepistol_p1_m3', 'native_auto') is None  # No native equipment slot identity.
    checks += 1
    for template, absent in (('forcestaff_p3_m1', 'native_burst'), ('plasmagun_p1_m1', 'native_auto'),
                             ('flamer_p1_m1', 'native_burst')):
        certificate = verifier.proof(template, absent)
        assert certificate and verifier.verify(certificate, template, absent) == certificate
        checks += 1
    assert verifier.proof('flamer_p1_m1', 'native_auto') is None
    assert verifier.proof('ogryn_gauntlet_p1_m1', 'native_burst') is None
    checks += 2
    for template in ('shotgun_p2_m1', 'shotgun_p2_m3'):
        for field in ('native_auto', 'native_burst'):
            certificate = verifier.proof(template, field)
            assert certificate and verifier.verify(certificate, template, field) == certificate
            checks += 1
        assert verifier.proof(template, 'native_single') is None
        checks += 1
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
    fields=[('weapon','root'),('weapon','release')]
    first=dict(template='weapon',matrix_field='root',status='PASS_CONTROLLED_NATIVE_LUA',evidence='raw-a')
    second=dict(template='weapon',matrix_field='release',status='NOT_APPLICABLE',evidence='proof-b')
    proof=[('weapon','release','proof-b')]
    assert matrix_field_scope(fields,[first,second],proof)['complete']
    assert not matrix_field_scope(fields,[])['complete']
    assert not matrix_field_scope([],[first])['complete']
    assert not matrix_field_scope(fields,[first,first,second],proof)['complete']
    assert not matrix_field_scope(fields,[first,second],[('weapon','root','proof-b')])['complete']
    for status in ('FAIL','ERROR','PARTIAL','NOT_ATTEMPTED','NOT_VERIFIED','PASS','PASS_CONTROLLED_VALUE_ONLY'):
        result=matrix_field_scope(fields,[first,{**second,'status':status}],proof)
        assert not result['complete'] and result['resolved']==1, status
    no_log={**first,'evidence':''}
    assert not matrix_field_scope(fields,[no_log,second],proof)['complete']
    print('GATE_SELFTEST PASS: complete, proven/unproven NA, unresolved, missing, failure/error, duplicate, empty, matrix and LIVE separation')

if __name__=='__main__':selftest()
