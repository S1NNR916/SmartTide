"""Read the five pinned historical logs; retain only whitelisted diagnostic evidence.
The parent catalogue is a frozen documented mapping, not a candidate result.
All raw records are counted before source-specific overlap classification.
"""
import argparse,collections,hashlib,json,re,zipfile
from pathlib import Path
PINS={'B2':'027a15d5ab4a702a6da9ea98386f6aa17ccc52d10fc5c795c34a4db6c3e3b8f8','B135_2':'2d1df7344a8fedfa54e2cb3db3933febe78d476741de4a74fa91b6e336d326b7','B135_3':'f4a43b722dfb992dce2726e4ccdc82cecef3ebc4d94843adc45ac7ad7962bd43','B135_4':'10891d75b1c051f1077d1f66eb1cc1e802de4899b09ea739e8135008cee365b4','B135_5':'f383fad84155226a2739442a1dbcedf16e7ea98d1b6239aa228b1d2a32f55cee'}
# No account/session identifiers, free text, URLs, player names or arbitrary schema values.
FIELDS=set('v seq attempt t run event complete_from_start expected_template mission_id mode objective_template origin variant event_type group_id header objective_category objective_id op_order replacement requested_group_id use_hud visible complete_history members scope_complete set_id member receipt stage total reason baseline_seen route original_size party_size required_slots original_teammates_retained original_teammates_missing party_changed party_known roster_composition_changed vote_initiator vote_state vote_type source mission_age_proven state matchmaking_status private_session private_requested challenge resistance auric mission native_mode activity local_activity presence_activity local_phase label connected_members local_human_roster_count original_teammates_in_local_mission local_mission_identity_complete local_human_present local_gameplay_seen sync_seen main_end_event hotjoin_ticket_requested reconnect confirmed_join native_gameplay_clock_s native_clock_s offset local_elapsed_s duration_s loading_duration_s sync_duration_s count available shown objective kind group stage_count objective_progress increment max_increment backfill_off_definition second_progress policy hooks_requested line_limit attempt_limit diagnostic_errors suppressed progress_semantics assignment_observation board_times_not_mission_age known_fields other_fields present participants_array_count tab online remote_party_size remote_mission_members remote_free_slots capacity_for_whole_party native_join_allowed previous_companion cache_present cache_initialized capacity_semantics whole_party_transfer_guaranteed result'.split())
SCALAR=re.compile(r'^[A-Za-z0-9_.+\-]{1,180}$')
def sha(b):return hashlib.sha256(b).hexdigest()
def time_ms(s):
 h,m,sec=s.split(':');return int(h)*3600000+int(m)*60000+round(float(sec)*1000)
def raw_fields(s):return dict(x.split('=',1) for x in s.split('|') if '=' in x)
def safe_fields(fields):return {k:v for k,v in fields.items() if k in FIELDS and SCALAR.fullmatch(v)}
def metrics(s):return {k:v for k,v in re.findall(r'([A-Za-z_][A-Za-z_0-9]*)=([^\s|]+)',s) if not re.search(r'(account|steam|peer|user_id|player_id|session_id|character_id|backend_id|party_id|unique_id)',k,re.I) and not k.lower().endswith('_id') and (re.fullmatch(r'[-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?',v) or v in ('true','false','UNKNOWN','ON','OFF','unchanged') or k=='weapon' and re.fullmatch(r'[a-z0-9_]+',v))}
def lua(v):
 if v is None:return 'nil'
 if isinstance(v,bool):return 'true' if v else 'false'
 if isinstance(v,(int,float)):return str(v)
 if isinstance(v,str):return json.dumps(v,ensure_ascii=False)
 if isinstance(v,list):return '{'+','.join(lua(x) for x in v)+'}'
 return '{'+','.join('['+lua(k)+']='+lua(x) for k,x in v.items())+'}'
def main():
 p=argparse.ArgumentParser();p.add_argument('--main',type=Path,required=True);p.add_argument('--historical',type=Path,required=True);p.add_argument('--parent',type=Path,required=True);p.add_argument('--out',type=Path,required=True);a=p.parse_args()
 assert sha(a.parent.read_bytes())=='e726d2d5c7c15890ad77b9365904b6d6d00b3f61900ff1f4a7dc7936b6d9f930'
 with zipfile.ZipFile(a.parent) as z:
  path=next(n for n in z.namelist() if n.endswith('/SmartMatchmaking/SmartMatchmaking.lua'));data=z.read(path);cat=data.decode('utf-8-sig')
 mappings={}
 for mission,line in re.findall(r'^stage_catalog\["([^"\n]+)"\]\.numbered=(.+)$',cat,re.M):
  part=line.split('["by_objective"]={',1)[1].split('}',1)[0];optional=line.split('["optional"]={',1)[1].split('}',1)[0]
  mappings[mission]={'total':int(re.search(r'\["total_stages"\]=(\d+)',line)[1]),'by_objective':{k:int(v) for k,v in re.findall(r'\["([^"]+)"\]=(\d+)',part)},'optional':re.findall(r'\["([^"]+)"\]=true',optional),'stages':re.findall(r'\["name"\]="([^"]+)"',line),'source_sha256':sha(line.encode())}
 assert len(mappings)==22
 reviewed={}
 for m in ('km_heresy','spillway'):
  block=re.search(r'stage_catalog\.'+m+r'\.reviewed\s*=\s*\{(.*?)\n\}',cat,re.S)[1]
  reviewed[m]={k:{'key':g,'label':l,'header':h} for k,g,l,h in re.findall(r'(objective_\w+)=\{"([^"]+)","([^"]+)","([^"]+)"\}',block)}
 with zipfile.ZipFile(a.historical) as z:entries=[('B135_'+str(i+2),z.read(n)) for i,n in enumerate(sorted(n for n in z.namelist() if n.endswith('.log')))];assert len(entries)==4
 sources=[];runs=[];attempts=[];telemetry=[];errors=[];stalls=[];all_events={};expected_counts=collections.Counter();overlaps=[]
 for source,b in [('B2',a.main.read_bytes())]+entries:
  assert sha(b)==PINS[source],source;lines=b.decode('utf-8-sig',errors='replace').splitlines();events={'STAGE':[],'DIAG':[]};all_events[source]=events
  coverage=collections.Counter();markers=collections.Counter();counts=collections.Counter();activity='UNKNOWN';current_mission='UNKNOWN';stage_id=None
  build='UNKNOWN';source_fp='UNKNOWN';marker_line=None
  for i,line in enumerate(lines,1):
   t=re.match(r'(\d\d:\d\d:\d\d\.\d+)',line);t=t[1] if t else ''
   if 'NEXT68.1_SOURCE_ID' in line and marker_line is None:
    build=re.search(r'build=(R9_SMM_\w+)',line)[1];source_fp=re.search(r'source_sha256=([a-f0-9]{64})',line)[1];marker_line=i
   m=re.search(r'SMM_(STAGE|DIAG)\|(.*)',line)
   if m:
    raw=raw_fields(m[2]);safe=safe_fields(raw);safe.update(line=i,time=t);events[m[1]].append(safe);coverage[m[1]]+=1;counts[m[1]+':'+safe['event']]+=1
    if m[1]=='STAGE':
     if safe['event']=='RUN_BEGIN':stage_id=safe['run'];current_mission=safe['mission_id'];activity='mission'
     if safe['event']=='RUN_END':stage_id=None
    else:
     ev=safe['event'];act=safe.get('local_activity')
     if ev=='GAMEPLAY_ENTER':activity='mission';current_mission=safe.get('mission','UNKNOWN')
     elif ev=='GAMEPLAY_EXIT':activity='transition'
     elif ev=='LOADING':activity='loading'
     elif ev=='ROUND_SCORE':activity='score'
     elif ev=='ATTEMPT_END' and safe.get('reason')=='HUB_ENTER':activity='hub';current_mission='UNKNOWN'
     elif ev=='LOCAL_STATE' and act:activity=act
     elif ev=='SNAPSHOT' and act:activity=act
    continue
   if '[Lua] ERROR' in line:
    coverage['LUA_ERROR']+=1;mod=re.search(r'\[Lua\] ERROR\s*\[([^]]+)\]',line);mod=mod[1] if mod and re.fullmatch(r'[A-Za-z0-9_]+',mod[1]) else 'UNKNOWN'
    classification='UNRELATED' if mod in ('ItemPackage','CharacterSheet','LocalizationManager','HavocService','DialogueExtension','MovablePlatform','PayloadExtension','WorldLevelDespawnManager','UIViewHandler') else 'UNKNOWN'
    errors.append({'source':source,'line':i,'time':t,'module':mod,'scope':classification,'activity':activity,'current_build_status':'NOT_VERIFIED_ON_B7'})
    continue
   st=re.search(r'\[Profiler\] \[(main|renderer)\] Stall (\d+) ms on frame (\d+)',line)
   if st:
    coverage['STALL_HEADER']+=1;stack=[]
    for sub in lines[i:i+100]:
     if not sub.startswith((' ','\t')):break
     stack.append(sub)
    text='\n'.join(stack).lower();kind='full_gc' if 'full gc' in text else 'fence' if 'wait_for_fence' in text else 'resource' if any(k in text for k in ('resource loading','resource unloading','resourcemanager','resource manager','resource_package','resourcepackage')) else 'lua_update' if 'lua->update' in text else 'renderer_present' if 'present_frame' in text or 'present_windows' in text else 'other'
    stalls.append({'source':source,'line':i,'time':t,'thread':st[1],'ms':int(st[2]),'frame':int(st[3]),'category':kind,'activity':activity,'mission':current_mission,'owner':'UNKNOWN'})
    continue
   me=re.search(r'\bSMARTMELEE ([A-Z0-9_]+)',line);ra=re.search(r'\b(SMART(?:TRIGGER\d+|AUTO\d+|STAFF\d+|PLASMA\d+|SHOTGUN\d+|WEAPON\d+|SPREAD\d+|GRAPHICS\w*))\b',line)
   if me or ra:
    kind=('SMARTMELEE '+me[1]) if me else ra[1];coverage['MELEE' if me else 'RANGED_OR_GRAPHICS']+=1;markers[kind]+=1
    telemetry.append({'source':source,'line':i,'time':t,'kind':kind,'phase':'exit' if '[exit]' in line else 'periodic' if '[60s]' in line else 'other','activity':activity,'mission':current_mission,'metrics':metrics(line)})
    continue
   coverage['OTHER_OR_STACK']+=1
  assert sum(coverage.values())==len(lines)
  for kind in events:assert len(events[kind])==coverage[kind]
  sources.append({'source':source,'sha256':sha(b),'lines':len(lines),'build':build,'source_fingerprint':source_fp,'marker_line':marker_line,'coverage':dict(coverage),'event_counts':dict(counts),'telemetry_markers':dict(markers),'duplicate_events_removed':0,'other_or_stack_note':'Read and counted; no unsupported causal inference.'})
  expected_counts.update(coverage)
  stage_runs=collections.defaultdict(list)
  for e in events['STAGE']:stage_runs[e['run']].append(e)
  for rid,es in stage_runs.items():
   assert es[0]['event']=='RUN_BEGIN' and es[-1]['event']=='RUN_END';mission=es[0]['mission_id'];active=[];sets={};hist=[];steps=[];observed={};last_key=None;current=None;published=[]
   for e in es:
    ev=e['event']
    if ev in ('ACTIVE','COMPLETED','RESET','VISIBILITY'):
     active.append(e)
     if ev in ('ACTIVE','VISIBILITY'):observed[e['objective_id']]=e
     else:observed.pop(e['objective_id'],None)
    if ev=='MAIN_SET':
     current={'set_id':e['set_id'],'line':e['line'],'time':e['time'],'members':[],'scope_complete':e.get('scope_complete')=='true','count':int(e['members'])};sets[e['set_id']]=current
     # Capture the ignored objective observations available at this instant.
     current['ignored']=[{'name':x['objective_id'],'group':int(x['group_id']),'visible':False,'side':x.get('objective_category')=='side_mission','category':x.get('objective_category','default')} for x in observed.values() if x.get('visible')=='false' and x.get('group_id','').isdigit()]
     steps.append({'type':'set','id':e['set_id'],'time':e['time'],'line':e['line']})
    elif ev=='MAIN_MEMBER':
     member=sets[e['set_id']];oid=e['objective_id'];seen=observed.get(oid);item={'name':oid,'group':int(e['group_id']),'visibility_evidence':'HISTORICAL_FILTERED_MAIN_MEMBER'}
     if seen:item['active_metadata']={k:seen[k] for k in ('use_hud','visible','header','objective_category') if k in seen}
     member['members'].append(item)
    elif ev=='LOCAL_STAGE_PUBLISHED':
     hist.append(e);steps.append({'type':'publication','time':e['time'],'line':e['line'],'stage':e['stage'],'total':e['total']})
   for st in sets.values():assert st['count']==len(st['members']),(source,rid,st)
   # Independent expected publication from the frozen parent reviewed route,
   # checked against historical local receipts for numbered maps. Empty initial
   # publication is triggered only if the historical receipt proves the delay.
   expected=[];current=None;last=None;lastset=None
   for step in steps:
    if step['type']=='set':
     current=sets[step['id']];ids=[x['name'] for x in current['members']];value=None
     if ids and mission in mappings:
      m=mappings[mission];indices={m['by_objective'][x] for x in ids if x in m['by_objective']};unknown=any(x not in m['by_objective'] and x not in m['optional'] for x in ids)
      if len(indices)==1 and not unknown and current['scope_complete']:
       index=next(iter(indices));value=f"Etap misji: {index}/{m['total']} - {m['stages'][index-1]}"
      elif unknown or len(indices)>1 or (not indices and last is None):value=f"Etap misji: ?/{m['total']}"
     elif ids and mission in reviewed:
      m=reviewed[mission];groups={m[x]['key']:m[x]['label'] for x in ids if x in m};unknown=any(x not in m for x in ids)
      value='Etap misji: '+(next(iter(groups.values())) if len(groups)==1 and not unknown and current['scope_complete'] else 'nieznany')
     if value and value!=last:expected.append(value);step['expected_new']=value;last=value
     step['expected_last']=last or '';step['expected_count']=len(expected)
    else:
     if last is None and current is not None and not current['members'] and step['stage']=='UNKNOWN':
      value=f"Etap misji: ?/{mappings[mission]['total']}" if mission in mappings else 'Etap misji: nieznany';expected.append(value);step['expected_new']=value;step['empty_fallback']=True;last=value
     step['expected_last']=last or '';step['expected_count']=len(expected)
   ordinal_expected=[]
   if mission in mappings:
    ordinal_expected=[('UNKNOWN' if '/'+str(mappings[mission]['total']) in x and x.startswith('Etap misji: ?') else re.match(r'Etap misji: (\d+)/',x)[1]) for x in expected]
   runs.append({'id':source+'_run'+rid,'source':source,'mission':mission,'complete_from_start':es[0]['complete_from_start']=='true','begin_line':es[0]['line'],'end_line':es[-1]['line'],'begin_time':es[0]['time'],'end_time':es[-1]['time'],'active':active,'sets':[st['members'] for st in sets.values()],'snapshots':list(sets.values()),'steps':steps,'expected_publications':expected,'historical_publications':hist,'historical_ordinal_agrees':ordinal_expected==[x['stage'] for x in hist] if mission in mappings else None,'source_event_count':len(es)})
  diag_attempts=collections.defaultdict(list)
  for e in events['DIAG']:
   if e.get('attempt')!='0':diag_attempts[e['attempt']].append(e)
  for aid,es in diag_attempts.items():
   begin=[e for e in es if e['event']=='ATTEMPT_BEGIN'];end=[e for e in es if e['event']=='ATTEMPT_END'];assert len(begin)==len(end)==1
   en=[e for e in es if e['event']=='GAMEPLAY_ENTER'];syn=[e for e in es if e['event']=='NATIVE_SYNC_COMPLETE'];assert (end[0]['local_gameplay_seen']=='true')==bool(en) and (end[0]['sync_seen']=='true')==bool(syn)
   # Preserve all attempt events; never synthesize missing entry or sync.
   attempts.append({'id':source+'_attempt'+aid,'source':source,'begin':begin[0],'end':end[0],'events':es,'entries':en,'sync_count':len(syn),'source_event_count':len(es)})
 # Match exact mission + chronological active transition evidence across sources.
 for i,x in enumerate(runs):
  for y in runs[i+1:]:
   if x['source']==y['source'] or x['mission']!=y['mission']:continue
   matched=[]
   for a1 in x['active']:
    if a1['event'] not in ('ACTIVE','COMPLETED'):continue
    for a2 in y['active']:
     if a1['event']==a2['event'] and a1.get('objective_id')==a2.get('objective_id') and a1.get('group_id')==a2.get('group_id') and abs(time_ms(a1['time'])-time_ms(a2['time']))<=1500:
      matched.append({'a_line':a1['line'],'b_line':a2['line'],'event':a1['event'],'objective':a1['objective_id'],'delta_ms':time_ms(a2['time'])-time_ms(a1['time'])});break
   coincident_entry=abs(time_ms(x['begin_time'])-time_ms(y['begin_time']))<=1500
   contained=time_ms(x['begin_time'])-1500<=time_ms(y['begin_time'])<=time_ms(x['end_time'])+1500 or time_ms(y['begin_time'])-1500<=time_ms(x['begin_time'])<=time_ms(y['end_time'])+1500
   if matched or contained:
    overlaps.append({'a':x['id'],'b':y['id'],'mission':x['mission'],'matches':matched,'entry_within_1500ms':coincident_entry,'overlap_class':'PROBABLE_SHARED_MISSION_OBSERVATION' if len(matched)>=2 or coincident_entry and matched else 'POSSIBLE_REATTACH_OR_SHARED_PERSPECTIVE' if contained else 'UNKNOWN','independent_full_route_proof':False})
 attempt_overlap=[]
 for i,x in enumerate(attempts):
  for y in attempts[i+1:]:
   if x['source']==y['source']:continue
   pairs=[(u,v) for u in x['entries'] for v in y['entries'] if u.get('mission')==v.get('mission') and abs(time_ms(u['time'])-time_ms(v['time']))<=1500]
   if pairs:attempt_overlap.append({'a':x['id'],'b':y['id'],'entry_matches':[{'a_line':u['line'],'b_line':v['line'],'mission':u['mission'],'delta_ms':time_ms(v['time'])-time_ms(u['time'])} for u,v in pairs],'classification':'PROBABLE_SHARED_MATCHMAKING_OBSERVATION','independent_success':False})
 assert sum(s['lines'] for s in sources)==112615 and expected_counts['STAGE']==1076 and expected_counts['DIAG']==3090 and len(runs)==22 and len(attempts)==18 and len(errors)==153
 out={'sources':sources,'runs':runs,'attempts':attempts,'all_sanitized_events':all_events,'overlaps':overlaps,'attempt_overlaps':attempt_overlap,'mapping_parent_sha256':sha(data),'mapping_basis':'Frozen B6 documented route; historical ordinal receipts; named phases remain non-ordinal. MAIN_MEMBER implies filtered native visible main membership, not complete raw active set.','telemetry':telemetry,'stalls':stalls,'lua_errors':errors,'coverage':dict(expected_counts),'runtime_limits':'Historical data; no B7 live claim. Activity classification inferred from local diagnostic markers; early hub and shutdown boundaries may be unknown. All lines counted; unrelated text/stack and private values not retained.'}
 a.out.mkdir(exist_ok=True,parents=True);(a.out/'smm_trace_evidence.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')
 # Existing replay file remains the single data source for the existing harness.
 replay={'runs':runs,'attempts':attempts};(a.out/'smm_trace143.lua').write_text('-- Sanitized historical evidence, not actual account identities.\nreturn '+lua(replay)+'\n')
 print('SOURCES',len(sources),'LINES',sum(s['lines'] for s in sources),'EVENTS',expected_counts,'RUNS',len(runs),'ATTEMPTS',len(attempts),'ERRORS',len(errors),'OVERLAPS',[(x['a'],x['b'],len(x['matches']),x['overlap_class']) for x in overlaps])
 print('ORDINAL_DISAGREEMENTS',[(r['id'],r['expected_publications'],[(x['stage'],x['total']) for x in r['historical_publications']]) for r in runs if r['historical_ordinal_agrees'] is False])
if __name__=='__main__':main()
