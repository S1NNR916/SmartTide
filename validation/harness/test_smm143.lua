-- Controlled native state / local UI boundary; real SmartMatchmaking callbacks.
-- No network, player identities, native client, or rendered pixels.
local root,native,trace=assert(arg[1]),assert(arg[3]),arg[4]
local hooks,commands,logs={}, {}, {}
local mod={settings={capture_enabled=true,social_enabled=false,sample_interval=15}}
function mod:get(k)return self.settings[k]end
function mod:hook(c,m,f)assert(not hooks[c..'.'..m],'duplicate hook');hooks[c..'.'..m]={kind='hook',f=f}end
function mod:hook_safe(c,m,f)assert(not hooks[c..'.'..m],'duplicate hook');hooks[c..'.'..m]={kind='safe',f=f}end
function mod:command(k,_,f)commands[k]=f end
function mod:info(fmt,...)logs[#logs+1]=string.format(fmt,...)end
function mod:echo()end
get_mod=function(n)assert(n=='SmartMatchmaking');return mod end
Log={info=function(_,fmt,...)logs[#logs+1]=string.format(fmt,...)end}
Managers={state={},ui={}}
-- Native table.enum helper; settings registration is a read-only boundary.
local tf=assert(io.open(native..'/scripts/foundation/utilities/table.lua','rb'));local ts=tf:read('*a');tf:close()
assert(load(assert(ts:match('(local _enum_index_metatable = .-table%.enum_from_array = function.-\nend)'))))()
settings=function(name,t)return t end
local native_require=require
require=function(name)
 if name=='scripts/foundation/managers/chat/chat_manager_constants' or name=='scripts/settings/hordes_mode_settings' then
  return assert(loadfile(native..'/'..name..'.lua'))()
 end
 return native_require(name)
end
assert(loadfile(root..'/mods/SmartMatchmaking/scripts/mods/SmartMatchmaking/SmartMatchmaking.lua'))()
local function up(f,n,seen)
 if type(f)~='function' then return end
 seen=seen or {};if seen[f] then return end;seen[f]=true
 for i=1,200 do local k,v=debug.getupvalue(f,i);if not k then break end;if k==n then return v end;if k~='_ENV' then local x=up(v,n,seen);if x~=nil then return x end end end
end
local cat=assert(up(mod.update,'stage_catalog'),'missing production catalogue')
local function run(name,fn)
 local ok,err=xpcall(fn,debug.traceback)
 print('SMM_TEST|'..name..'|'..(ok and 'PASS' or 'FAIL')..'|'..(ok and 'actual production callback' or tostring(err):gsub('[\r\n|]',' ')))
end
local function eq(a,b)assert(a==b,'expected '..tostring(b)..', got '..tostring(a))end
local function keys(t)local a={} for k in pairs(t or {})do a[#a+1]=k end;table.sort(a);return a end
local function invoke(k,...)
 local h=assert(hooks[k],k);if h.kind=='safe' then return h.f(...) end
 error('wrapper needs native function: '..k)
end
local definitions={}
local function defs(name)
 if not definitions[name] then
  local f=assert(loadfile(native..'/scripts/settings/mission_objective/templates/'..name..'_objective_template.lua'))
  local t=f();definitions[name]=assert(t[name]).objectives
 end
 return definitions[name]
end
local F
local function begin(m,opts)
 opts=opts or {};if not opts.keep_capture then mod.on_disabled();mod.on_enabled() end
 local c=assert(cat[m]);local template={objectives=opts.template or c.template,game_mode_name=opts.mode or c.mode,level=opts.level or (c.numbered and c.numbered.level) or (c.reviewed and c.reviewed.level) or (m=='km_heresy' and 'content/levels/entertainment/missions/mission_km_heresy' or 'content/levels/depths/missions/mission_spillway')}
 local f={mission=m,template=template,mode=c.mode,ready=opts.ready~=false,active={},by_name={},messages={},chat_ready=opts.chat_ready~=false,instance={_shared_state={mission_name=m}},scans=0,location=1,wave=1,island=0,defs=opts.defs or (c.mode=='coop_complete_objective' and defs(c.template) or {})}
 local chat={_last_message_index=0,_messages={},_message_widgets={}}
 function chat:_add_message(text,author,channel)
  if f.no_insert then return end
  local i=self._last_message_index+1;self._last_message_index=i
  self._messages[i]={message_text=text,author_name=author,channel_tag=channel.tag}
  if not f.no_widget then self._message_widgets[i]={};f.messages[#f.messages+1]=text end
 end
 f.chat=chat
 local sys={_support_objective_groups=false}
 -- MissionObjectiveSystem._get_objective_group returns the global storage
 -- group for every requested group when objective groups are disabled.
 function sys:active_objective(n,g)return f.by_name[n] end
 function sys:active_objectives()f.scans=f.scans+1;return f.active end
 function sys:objective_definition(n)local d=f.defs[n];if not d then return end;local x={};for k,v in pairs(d)do x[k]=v end;x.objective_category=d.objective_category or 'default';return x end
 f.sys=sys
 local gm={current_location_index=function()return f.location end,get_current_wave=function()return f.wave end,get_islands_completed=function()return f.island end}
 gm._game_mode_logic={current_section=function()return {levels_data={{level='current',spawned=true}}}end}
 f.state={game_mode={game_mode_name=function()return f.mode end,game_mode=function()return gm end},mission={mission_name=function()return f.mission end,mission=function()return f.template end},unit_spawner={fully_hot_join_synced=function()return f.ready end,index_by_level=function(_,l)return l=='current' and 7 or 8 end},extension={system=function(_,name)if name=='mission_objective_system' then return sys end end}}
 Managers.state=f.state;Managers.ui={ui_constant_elements=function()return {element=function(_,n)if n=='ConstantElementChat' and f.chat_ready then return chat end end}end}
 F=f;return f
end
local function obj(f,n,opts)
 opts=opts or {};local d=f.defs[n] or opts.definition or {header='unknown'}
 if opts.definition then f.defs[n]=opts.definition end
 local vis=opts.visible;if vis==nil then vis=d.hidden~=true end
 local side=opts.side==true;local category=opts.category or d.objective_category or (side and 'side_mission' or 'default')
 local hud=opts.hud;if hud==nil then hud=vis end;local hidden=opts.hidden;if hidden==nil then hidden=not vis end
 return {name=function()return n end,group_id=function()return opts.group or 1 end,use_hud=function()return hud end,hide_widget=function()return hidden end,locally_added=function()return opts.local_only==true end,is_side_mission=function()return side end,objective_category=function()return category end,event_type=function()return d.event_type or 'None' end,music_wwise_state=function()return d.music_wwise_state end,objective_type=function()return d.mission_objective_type end,incremented_progression=function()return opts.increment end,max_incremented_progression=function()return opts.max_increment end}
end
local function put(f,items)
 f.active={};f.by_name={};for _,o in ipairs(items or {})do f.active[o]=true;f.by_name[o:name()]=o end
end
local function dirty(f)
 local h=hooks['MissionObjectiveSystem.set_objective_show_ui'];local marker={};local n=0
 local r=table.pack(h.f(function(sys,name,g)eq(sys,f.sys);eq(name,'test');eq(g,0);n=n+1;return marker,nil,19,nil end,f.sys,'test',0));eq(n,1);eq(r.n,4);eq(r[1],marker);eq(r[3],19)
 mod.update(.02)
end
local function enter(f)invoke('GameplayStateRun.on_enter',f.instance);mod.update(.02)end
local function last(f)return f.messages[#f.messages]end
local function number_stage(f,n,total)assert(last(f) and last(f):match('^Etap misji: '..n..'/'..total..'[%s%-]'),'wrong numbered publication: '..tostring(last(f)))end
local function phase(f,name)eq(last(f),'Etap misji: '..name)end
local function reviewed_phase(f,name)phase(f,'?/? - '..name)end
local count_numbered=0
for _,m in ipairs(keys(cat))do local c=cat[m]
 if c.numbered then
  count_numbered=count_numbered+1
  run('catalog_'..m,function()
   local f=begin(m);local seen={};local visible=0
   local n=c.numbered
   local ids=keys(n.by_objective)
   table.sort(ids,function(a,b)
    if n.by_objective[a]==n.by_objective[b] then return a<b end
    return n.by_objective[a]<n.by_objective[b]
   end)
   for _,id in ipairs(ids)do
    local d=assert(f.defs[id],'missing native objective '..id)
    eq(n.headers[id],d.header)
    if not d.hidden then
     put(f,{obj(f,id)});if visible==0 then enter(f)else dirty(f)end
     number_stage(f,n.by_objective[id],n.total_stages);visible=visible+1;seen[n.by_objective[id]]=true
     local before=#f.messages;dirty(f);eq(#f.messages,before)
    end
   end
   assert(visible>0)
   print('SMM_COVERAGE|'..m..'|'..n.total_stages..'|'..visible..'|'..#keys(seen)..'|DOCUMENTED_ROUTE')
  end)
 end
end
run('numbered_count_preserved',function()eq(count_numbered,22)end)
run('orthus_variant_identity',function()
 local a=cat.km_enforcer;local b=cat.km_enforcer_twins;eq(a.template,b.template);eq(a.numbered.total_stages,4);eq(b.numbered.total_stages,3);assert(a.numbered.level~=b.numbered.level)
 local f=begin('km_enforcer_twins',{level=a.numbered.level});local id=keys(b.numbered.by_objective)[1];put(f,{obj(f,id)});enter(f);assert(not (last(f) or ''):match('%d/3'))
end)
run('dark_communion_visible_phases',function()
 local f=begin('km_heresy');local prefix='objective_km_heresy_'
 local steps={{'survive_mid','Przetrwanie wydarzenia'},{'kill_monster','Pokonanie potwora'},{'kill_summoners','Przyzywacze'},{'disrupt_ritual','Przerwanie rytuału'}}
 for i,v in ipairs(steps)do put(f,{obj(f,prefix..v[1])});if i==1 then enter(f)else dirty(f)end;reviewed_phase(f,v[2]);local before=#f.messages
  put(f,{});dirty(f);eq(#f.messages,before)
  if v[1]=='kill_summoners' then put(f,{obj(f,prefix..'kill_summoners_part2'),obj(f,prefix..'kill_summoners_part3'),obj(f,prefix..'bridge_music_start')});dirty(f);eq(#f.messages,before) end
 end
 assert(not cat.km_heresy.numbered,'unsupported complete ordinal')
end)
run('spillway_visible_phases',function()
 local f=begin('spillway');local p='objective_spillway_'
 local groups={{'Dotarcie do posterunku','traversal_depths_chasm','traversal_dam'},{'Zdobycie symbolu','midevent_locate_symbol','midevent_eliminate_target','midevent_memorize_symbol','midevent_activate_bridge'},{'Labirynt kanałów','sewer_labyrinth','decoder_trap_a','decoder_trap_b','second_decoder_trap_a','second_decoder_trap_a_02','second_decoder_trap_a_03','demolition_trap_01','demolition_trap_02','demolition_trap_03'},{'Dotarcie do kryjówki','locate_lair'},{'Finał','endevent_eliminate_psyker_boss'}}
 local i=0
 for _,g in ipairs(groups)do for j=2,#g do i=i+1;put(f,{obj(f,p..g[j])});if i==1 then enter(f)else dirty(f)end;reviewed_phase(f,g[1])end end
 eq(#f.messages,#groups);put(f,{obj(f,p..'endevent_boss_music')});dirty(f);eq(#f.messages,#groups)
 assert(not cat.spillway.numbered,'unsupported complete ordinal')
end)
run('sync_hotjoin_exact_identity',function()
 local f=begin('km_heresy',{ready=false});put(f,{obj(f,'objective_km_heresy_disrupt_ritual')});enter(f);eq(#f.messages,0)
 f.ready=true;invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);reviewed_phase(f,'Przerwanie rytuału');eq(#f.messages,1)
 invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);eq(#f.messages,1)
end)
run('wrong_level_template_mode',function()
 for _,o in ipairs({{level='wrong'},{template='wrong'},{mode='expedition'}})do local f=begin('spillway',o);put(f,{obj(f,'objective_spillway_endevent_eliminate_psyker_boss')});enter(f);assert(not (last(f) or ''):find('Finał',1,true)) end
end)
run('header_unknown_side_and_conflict',function()
 local f=begin('spillway');local p='objective_spillway_';put(f,{obj(f,p..'traversal_dam')});enter(f);reviewed_phase(f,'Dotarcie do posterunku');local before=#f.messages
 put(f,{obj(f,p..'traversal_dam'),obj(f,'side_mission_grimoire',{side=true,visible=true,group=0})});dirty(f);eq(#f.messages,before)
 put(f,{obj(f,p..'traversal_dam'),obj(f,p..'midevent_locate_symbol')});dirty(f);eq(#f.messages,before)
 put(f,{obj(f,p..'midevent_locate_symbol')});dirty(f);reviewed_phase(f,'Zdobycie symbolu')
 local old=f.defs[p..'midevent_locate_symbol'];local clone={};for k,v in pairs(old)do clone[k]=v end;clone.header='wrong';put(f,{obj(f,p..'midevent_locate_symbol',{definition=clone})});dirty(f);phase(f,'?/?');f.defs[p..'midevent_locate_symbol']=old
end)
run('no_chat_retry_and_native_reset',function()
 local f=begin('spillway',{chat_ready=false});local p='objective_spillway_';put(f,{obj(f,p..'traversal_dam')});enter(f);eq(#f.messages,0)
 f.chat_ready=true;f.no_insert=true;invoke('UIConstantElements._add_element',{}, {class_name='ConstantElementChat'});mod.update(.02);eq(#f.messages,0)
 f.no_insert=false;put(f,{obj(f,p..'endevent_eliminate_psyker_boss')});dirty(f);reviewed_phase(f,'Finał');eq(#f.messages,1)
 put(f,{obj(f,p..'traversal_dam')});dirty(f);reviewed_phase(f,'Dotarcie do posterunku');eq(#f.messages,2)
end)
run('exit_hub_disable_reattach',function()
 local f=begin('spillway');put(f,{obj(f,'objective_spillway_traversal_dam')});enter(f);local before=#f.messages
 mod.on_disabled();dirty(f);eq(#f.messages,before);mod.on_enabled();invoke('GameplayStateRun.update',f.instance);mod.update(.02);eq(#f.messages,before+1)
 local h=hooks['GameplayStateRun.on_exit'];local n=0;h.f(function()n=n+1 end,f.instance);eq(n,1);local count=#f.messages;dirty(f);eq(#f.messages,count)
 for _,m in ipairs({'hub','training_grounds','shooting_range','prologue','future_unknown'})do local g=begin('spillway');g.mode=m;put(g,{obj(g,'objective_spillway_traversal_dam')});enter(g);eq(#g.messages,0)end
end)
run('expedition_counter_extraction',function()
 local f=begin('exp_wastes');f.location=2;put(f,{obj(f,'expedition_location',{group=0,category='overarching',increment=2,max_increment=4})});enter(f);phase(f,'2/4')
 put(f,{obj(f,'expedition_location',{group=0,category='overarching',increment=2,max_increment=4}),obj(f,'objective_expedition_enter_valkyrie',{group=8})});invoke('ExpeditionLogicBase._load_location_by_index');mod.update(.02);phase(f,'2/4')
 put(f,{obj(f,'expedition_location',{group=0,category='overarching',increment=2,max_increment=4}),obj(f,'objective_expedition_enter_valkyrie',{group=7})});invoke('ExpeditionLogicBase._load_location_by_index');mod.update(.02);phase(f,'2/4 - Ewakuacja');local n=#f.messages;invoke('ExpeditionLogicBase._load_location_by_index');mod.update(.02);eq(#f.messages,n)
end)
local surv
for k,v in pairs(cat)do if v.mode=='survival' then surv=k end end
run('mortis_native_island_wave',function()
 local f=begin(assert(surv));local n=require('scripts/settings/hordes_mode_settings').waves_per_island;enter(f);phase(f,'Fala 1/'..n);local before=#f.messages
 f.island=1;invoke('GameModeSurvival.on_island_completed');mod.update(.02);eq(#f.messages,before+1);phase(f,'Fala 1/'..n)
 f.wave=n+1;invoke('GameModeSurvival.on_wave_started');mod.update(.02);eq(#f.messages,before+1)
end)
run('hook_manifest_native_return_identity',function()
 eq(#keys(hooks),38)
 local f=begin('spillway')
 for _,k in ipairs(keys(hooks))do local h=hooks[k];print('SMM_HOOK|'..k..'|'..h.kind)
  if h.kind=='hook' then
   for _,enabled in ipairs({true,false})do if enabled then mod.on_enabled()else mod.on_disabled()end
    local n=0;local a,b,c={},{},{};local result=table.pack(h.f(function(...)n=n+1;eq(select('#',...),3);local x,y,z=...;eq(x,a);eq(y,b);eq(z,c);return a,nil,c,nil end,a,b,c));eq(n,1);eq(result.n,4);eq(result[1],a);eq(result[3],c)
    local ok,err=pcall(h.f,function()error('native-error-sentinel')end,a,b,c);assert(not ok and tostring(err):find('native-error-sentinel',1,true))
   end
  end
 end
end)
run('bounded_idle_scan',function()
 local f=begin('km_heresy');put(f,{obj(f,'objective_km_heresy_survive_mid')});enter(f);local before=f.scans;for i=1,120 do mod.update(.001)end;eq(f.scans,before)
end)
-- Frozen historical receipt/route expectations are generated before executing
-- this candidate. MAIN_MEMBER is an observation of the filtered visible set,
-- not an invented raw active objective. Hidden and side observations retain
-- their observed visibility and are included only as ignored boundary items.
local retained_overlap={B2_run1=4,B135_5_run3=2,B135_5_run9=3}
local reviewed_ordinal={B2_run2=true,B2_run3=true,B135_5_run10=true,B135_5_run11=true,
 B135_5_run12=true,B135_5_run13=true}
local reviewed_display={
 ['Etap misji: Przetrwanie wydarzenia']='Etap misji: ?/? - Przetrwanie wydarzenia',
 ['Etap misji: Pokonanie potwora']='Etap misji: ?/? - Pokonanie potwora',
 ['Etap misji: Przyzywacze']='Etap misji: ?/? - Przyzywacze',
 ['Etap misji: Przerwanie rytuału']='Etap misji: ?/? - Przerwanie rytuału',
}
local function historical_stage_replay(r)
 local f=begin(r.mission,{ready=false});local sets={};for _,x in ipairs(r.snapshots)do sets[x.set_id]=x end
 local overlap=retained_overlap[r.id]
 if overlap then eq(r.expected_publications[overlap],'Etap misji: ?/4') end
 local function current_text(text)
  return reviewed_ordinal[r.id] and reviewed_display[text] or text
 end
 local started=false;local publications=0;local nsets=0
 for _,step in ipairs(r.steps)do
  if step.type=='set' then
   local ss=assert(sets[step.id]);local items={};local member={}
   for _,o in ipairs(ss.members)do
    local native=f.defs[o.name];assert(native,'missing native main definition '..o.name)
    assert(native.hidden~=true,'main member unexpectedly hidden in native source '..o.name)
    if o.active_metadata then
     local m=o.active_metadata
     assert(m.visible~='false' and m.use_hud~='false','contradictory visible main evidence '..o.name)
     if m.header and m.header~='UNKNOWN' then eq(native.header,m.header)end
    end
    items[#items+1]=obj(f,o.name,{group=o.group});member[o.name]=true
   end
   for _,o in ipairs(ss.ignored or {})do if not member[o.name] then items[#items+1]=obj(f,o.name,{group=o.group,visible=false,side=o.side,category=o.category}) end end
   put(f,items)
   if not started then
    enter(f);eq(#f.messages,0);f.ready=true;invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);started=true
   else dirty(f) end
   nsets=nsets+1
  elseif step.empty_fallback then mod.update(5.1) end
  -- The recorded tower/demolition overlap retained the last known ordinal
  -- in B18. Keep exact counts and order before and after that one transition.
  local retained=overlap and step.expected_count==overlap
  local count=step.expected_count-(overlap and step.expected_count>=overlap and 1 or 0)
  eq(#f.messages,count)
  eq(last(f) or '',current_text(retained and r.expected_publications[overlap-1] or step.expected_last))
  if step.expected_new and not retained then publications=publications+1;eq(last(f),current_text(step.expected_new)) end
 end
 eq(#f.messages,#r.expected_publications-(overlap and 1 or 0))
 for i,v in ipairs(r.expected_publications)do
  if i~=overlap then eq(f.messages[i-(overlap and i>overlap and 1 or 0)],current_text(v)) end
 end
 if r.historical_ordinal_agrees~=nil then eq(r.historical_ordinal_agrees,true)end
 assert(r.complete_from_start==false)
 print('SMM_REPLAY|'..r.id..'|'..nsets..'|'..publications..'|'..#r.historical_publications..'|'..r.source_event_count)
end

-- Synthetic identities are local test values only. Reconstruct the observed
-- cohort counts, not identities of real players; native code computes all
-- retention, roster and lifecycle fields. No manager exposes a network API.
local function parse_diag(s)
 if not s:find('SMM_DIAG|',1,true)then return end
 local f={}for k,v in s:gmatch('([%w_]+)=([^|]+)')do f[k]=v end;return f
end
local function emissions(event,after,label)
 local result={}
 for i=(after or 0)+1,#logs do local f=parse_diag(logs[i]);if f and f.event==event and (not label or f.label==label) then result[#result+1]=f end end
 return result
end
local cohort_keys={'original_size','party_size','party_known','original_teammates_retained','original_teammates_missing','party_changed'}
local roster_keys={'connected_members','local_human_roster_count','original_teammates_in_local_mission','local_human_present','local_mission_identity_complete','local_gameplay_seen','sync_seen','mission','native_mode','label'}
local function fields(actual,expected,keys)
 assert(actual,'missing actual emission '..tostring(expected.event))
 for _,k in ipairs(keys)do if expected[k]~=nil then assert(actual[k]==expected[k],k..': expected '..tostring(expected[k])..', got '..tostring(actual[k])) end end
end
local function recent(event,mark,label)
 local es=emissions(event,mark,label);return es[#es]
end
local function wrapper(k,...)
 local h=assert(hooks[k],k);eq(h.kind,'hook');local a=table.pack(...);local called=0;local marker={}
 local result=table.pack(h.f(function(...)called=called+1;local b=table.pack(...);eq(b.n,a.n);for i=1,a.n do eq(a[i],b[i])end;return marker,nil,9,nil end,...))
 eq(called,1);eq(result.n,4);eq(result[1],marker);eq(result[3],9)
end
local function party_env(size)
 local p={size=size,origin={},members={},humans={},party_id='fixture-party-a',gs={},vote={},connected=0}
 for i=1,size-1 do p.origin[i]='fixture-origin-'..i end
 function p:set_cohort(e)
  local n=tonumber(e.party_size) or self.size;local keep=tonumber(e.original_teammates_retained) or self.size-1
  self.members={{account_id='fixture-local'}}
  for i=1,keep do self.members[#self.members+1]={account_id=assert(self.origin[i])}end
  for i=keep+2,n do self.members[#self.members+1]={account_id='fixture-new-'..i}end
  self.party_id=e.party_changed=='true' and 'fixture-party-b' or 'fixture-party-a'
  self.party={members=self.members,party_id=self.party_id}
 end
 function p:set_roster(e)
  self:set_cohort(e);self.humans={};self.connected=tonumber(e.connected_members)
  local n=tonumber(e.local_human_roster_count);if not n then self.humans=nil;return end
  local function add(id) self.humans[#self.humans+1]={account_id=function()return id end}end
  if e.local_human_present~='false' then add('fixture-local')end
  for i=1,tonumber(e.original_teammates_in_local_mission) or 0 do add(assert(self.origin[i]))end
  while #self.humans<n do add('fixture-mission-extra-'..#self.humans)end
  if e.local_mission_identity_complete=='false' and e.local_human_present~='false' and n>1 then self.humans[n]={account_id=function()return nil end}end
 end
 local pm={_party_connection={party=function()return p.party end},get_myself=function()return {unique_id=function()return 'fixture-local' end}end,party_game_state=function()return p.gs end,party_vote_state=function()return p.vote end}
 p.pm=pm;Managers.party_immaterium=pm;Managers.player={human_players=function()return p.humans end};Managers.connection={num_members=function()return p.connected end}
 p:set_cohort({party_size=tostring(size),original_teammates_retained=tostring(size-1)})
 return p
end
local function vote(p,e)
 local by=e.vote_initiator=='LOCAL_PLAYER' and 'fixture-local' or e.vote_initiator=='PARTY_MEMBER' and p.origin[1] or nil
 p.vote={type=e.vote_type,state=e.vote_state,started_by_account_id=by};invoke('PartyImmateriumManager._handle_party_vote_update_event',p.pm,p.vote)
end
local function quick_id(e)return 'qp:challenge='..(e.challenge or '0')..'|resistance='..(e.resistance or '0')end
local function party_reset(size)
 mod.on_disabled();Managers.state={};Managers.ui={};local p=party_env(size);mod.on_enabled();return p,#logs
end
local function actual_mission(e,p,ready)
 local f=begin(e.mission,{keep_capture=true,ready=ready});f.instance._shared_state.challenge=tonumber(e.challenge);f.instance._shared_state.resistance=tonumber(e.resistance)
 return f
end
local function find_next(events,i,kind,label)
 for j=i+1,#events do local e=events[j];if e.event==kind and (not label or e.label==label) then return e end end
end
local function party_replay(r)
 local p,mark=party_reset(tonumber(r.begin.original_size));local events=r.events;local f;local seen={};local checks=0;local snapshot_checks=0
 local pending_assignment=false;local exited=false
 local function actual(event,label)return recent(event,mark,label)end
 local function check(event,expected,ks,label)fields(actual(event,label),expected,ks);checks=checks+1 end
 for i,e in ipairs(events)do
  local kind=e.event
  if kind=='ATTEMPT_BEGIN' then
   if e.route=='QUICKPLAY' then wrapper('PartyImmateriumManager.wanted_mission_selected',p.pm,quick_id(e),e.private_requested=='true')
   else local v=assert(find_next(events,i,'PARTY_VOTE'));vote(p,v) end
   check(kind,e,{'route','required_slots','original_size','party_size','original_teammates_retained','original_teammates_missing','party_changed'})
  elseif kind=='PARTY_VOTE' then vote(p,e);check(kind,e,{'vote_initiator','vote_type','vote_state'})
  elseif kind=='PARTY_GAME_STATE' then
   p:set_cohort(e);p.gs={status=e.state=='EMPTY' and '' or e.state,params={private_session=e.private_session=='true' and true or e.private_session=='false' and false or nil},matchmaking={matchmaking_status=e.matchmaking_status=='EMPTY' and '' or e.matchmaking_status},game_session=e.state=='GAME_SESSION_IN_PROGRESS' and {game_session_id='fixture-session'} or nil}
   invoke('PartyImmateriumManager._handle_party_game_state_update_event',p.pm);check(kind,e,cohort_keys);check(kind,e,{'state','matchmaking_status'})
   if pending_assignment then assert(actual('SESSION_ASSIGNED'));eq(#emissions('SESSION_ASSIGNED',mark),1);pending_assignment=false end
  elseif kind=='NATIVE_MISSION_TICKET_REQUEST' then
   invoke('Matchmaker.fetch_queue_ticket_mission',{},quick_id(e),nil,e.private_requested=='true');assert(actual(kind));checks=checks+1
  elseif kind=='SESSION_ASSIGNED' then pending_assignment=true
  elseif kind=='MISSION_SESSION_JOIN_REQUEST' then
   p:set_cohort(e);wrapper('MultiplayerSessionManager.party_immaterium_join_server',{},'fixture-session');check(kind,e,cohort_keys);assert(actual('SESSION_ASSIGNED'));eq(#emissions('SESSION_ASSIGNED',mark),1)
  elseif kind=='LOADING' then invoke('StateLoading.on_enter',{});check(kind,e,cohort_keys)
  elseif kind=='GAMEPLAY_ENTER' then
   local snap=assert(find_next(events,i,'SNAPSHOT','ENTER'));p:set_roster(snap)
   f=actual_mission(e,p,false);enter(f);exited=false;check(kind,e,{'mission','native_mode','challenge','resistance'});seen.enter=(seen.enter or 0)+1
  elseif kind=='CLOCK_SYNC' then invoke('GameplayStateRun.rpc_sync_clock',f and f.instance or {},nil,tonumber(e.native_clock_s),tonumber(e.offset));assert(actual(kind));checks=checks+1
  elseif kind=='NATIVE_SYNC_COMPLETE' then
   local snap=find_next(events,i,'SNAPSHOT','SYNC');if snap then p:set_roster(snap)end
   assert(f);f.ready=true;invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);eq(#emissions(kind,mark),1);checks=checks+1;seen.sync=true
  elseif kind=='SNAPSHOT' then
   p:set_roster(e)
   if e.label=='PERIODIC' then
    -- Execute the actual existing snapshot body at the recorded sampling
    -- boundary. Do not invent all intermediate objective/callback frames.
    assert(up(mod.update,'snapshot'))('PERIODIC',false)
   elseif e.label=='EXIT' and not exited then wrapper('GameplayStateRun.on_exit',assert(f).instance);exited=true end
   check(kind,e,cohort_keys,e.label);check(kind,e,roster_keys,e.label);snapshot_checks=snapshot_checks+1
  elseif kind=='PARTY_ROSTER' then
   p:set_cohort(e);invoke('PartyImmateriumManager._handle_party_update_event',p.pm,p.party);check(kind,e,cohort_keys);check(kind,e,{'roster_composition_changed'})
  elseif kind=='PARTY_JOINED' then p:set_cohort(e);invoke('PartyImmateriumManager._on_join_party',p.pm,e.reconnect=='true');check(kind,e,cohort_keys)
  elseif kind=='GAMEPLAY_EXIT' then
   if not exited then wrapper('GameplayStateRun.on_exit',assert(f).instance);exited=true end
   check(kind,e,cohort_keys)
  elseif kind=='ROUND_SCORE' then invoke('StateGameScore.on_enter',{_played_mission=e.mission});check(kind,e,{'mission'})
  elseif kind=='ATTEMPT_END' then
   p:set_cohort(e);Managers.state={game_mode={game_mode_name=function()return 'hub' end}}
   invoke('GameplayStateRun.on_enter',{_shared_state={mission_name='hub'}});check(kind,e,cohort_keys);check(kind,e,{'route','reason','sync_seen','local_gameplay_seen'})
   eq(#emissions(kind,mark),1);eq(#emissions('GAMEPLAY_ENTER',mark),#r.entries);eq(#emissions('NATIVE_SYNC_COMPLETE',mark),r.sync_count)
   eq(#emissions('ATTEMPT_BEGIN',mark),1);eq(#emissions('SESSION_ASSIGNED',mark),1)
   local before=#logs;mod.update(.02);eq(#emissions('ATTEMPT_BEGIN',before),0);assert(not up(mod.update,'active'))
  end
 end
 print('SMM_PARTY_REPLAY|'..r.id..'|'..r.begin.original_size..'|'..#r.entries..'|'..r.sync_count..'|'..checks..'|'..snapshot_checks..'|'..r["end"].party_size..'|'..r.source_event_count)
end

-- The real production snapshot functions, with separate party and human-player
-- managers, also exercise counterexamples not fully identifiable in old logs.
run('party_snapshot_exact_and_order_invariant',function()
 local p,mark=party_reset(4);local fn=assert(up(mod.update,'party_snapshot'));local changed=assert(up(hooks['PartyImmateriumManager._handle_party_update_event'].f,'roster_changed'))
 for n=1,4 do local q=party_env(n);local snap=fn(q.pm);eq(snap.size,n);eq(snap.known,true)end
 p=party_env(4);local original=fn(p.pm);p.members[1],p.members[4]=p.members[4],p.members[1];eq(changed(original,fn(p.pm)),false)
 p.members[1]={account_id='fixture-new-identity'};eq(changed(original,fn(p.pm)),true)
 p.members[1]=p.members[2];eq(fn(p.pm).known,false)
 p.members={};p.party.members=p.members;eq(fn(p.pm).known,false)
 p.party.members={{account_id='fixture-other'}};eq(fn(p.pm).known,false)
 Managers.party_immaterium=nil;eq(fn().known,false)
end)
run('party_identity_same_size_and_next_origin',function()
 local p,mark=party_reset(2);wrapper('PartyImmateriumManager.wanted_mission_selected',p.pm,'qp:challenge=3|resistance=3',false)
 p:set_cohort({party_size='2',original_teammates_retained='1',party_changed='true'});invoke('PartyImmateriumManager._handle_party_update_event',p.pm,p.party)
 fields(recent('PARTY_ROSTER',mark),{original_size='2',party_size='2',original_teammates_retained='1',original_teammates_missing='0',party_changed='true',roster_composition_changed='false'},cohort_keys);eq(recent('PARTY_ROSTER',mark).roster_composition_changed,'false')
 p:set_cohort({party_size='2',original_teammates_retained='0',party_changed='true'});invoke('PartyImmateriumManager._handle_party_update_event',p.pm,p.party);eq(recent('PARTY_ROSTER',mark).roster_composition_changed,'true');eq(recent('PARTY_ROSTER',mark).original_teammates_missing,'1')
 wrapper('PartyImmateriumManager.wanted_mission_selected',p.pm,'qp:challenge=2|resistance=2',false);eq(recent('ATTEMPT_END',mark).reason,'NEW_NATIVE_REQUEST');eq(recent('ATTEMPT_BEGIN',mark).original_teammates_retained,'1')
end)
run('party_assignment_without_entry_vote_dedup_terminal',function()
 local p,mark=party_reset(2);local v={vote_type='start_matchmaking',vote_state='ONGOING',vote_initiator='PARTY_MEMBER'};vote(p,v);vote(p,v);eq(#emissions('PARTY_VOTE',mark),1)
 p.gs={status='GAME_SESSION_IN_PROGRESS',game_session={game_session_id='fixture-session'}};invoke('PartyImmateriumManager._handle_party_game_state_update_event',p.pm);invoke('PartyImmateriumManager._handle_party_game_state_update_event',p.pm);eq(#emissions('SESSION_ASSIGNED',mark),1)
 invoke('PartyImmateriumManager._mission_matchmaking_aborted',p.pm,'CANCELLED');local ending=assert(recent('ATTEMPT_END',mark));eq(ending.local_gameplay_seen,'false');eq(ending.sync_seen,'false');eq(ending.reason,'MATCHMAKING_ABORT');eq(#emissions('GAMEPLAY_ENTER',mark),0)
 mod.update(.02);eq(#emissions('ATTEMPT_END',mark),1)
end)
run('party_gameplay_without_sync_and_roster_unknown',function()
 local p,mark=party_reset(2);wrapper('PartyImmateriumManager.wanted_mission_selected',p.pm,'qp:challenge=3|resistance=3',false)
 p:set_roster({party_size='2',original_teammates_retained='1',connected_members='4',local_human_roster_count='4',local_human_present='false',local_mission_identity_complete='false'})
 local f=actual_mission({mission='cm_habs',challenge='3',resistance='3'},p,false);local id=keys(cat.cm_habs.numbered.by_objective)[1];put(f,{obj(f,id)});enter(f);eq(#f.messages,0);local e=recent('SNAPSHOT',mark,'ENTER');eq(e.local_human_present,'false');eq(e.local_mission_identity_complete,'false');eq(e.original_teammates_in_local_mission,'UNKNOWN');eq(e.sync_seen,'false')
 p:set_roster({party_size='2',original_teammates_retained='1',connected_members='4',local_human_roster_count='4',original_teammates_in_local_mission='1',local_human_present='true',local_mission_identity_complete='true'});f.ready=true;invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);eq(#f.messages,1);e=recent('SNAPSHOT',mark,'SYNC');eq(e.original_teammates_in_local_mission,'1');eq(e.party_size,'2');eq(e.local_human_roster_count,'4');eq(e.sync_seen,'true')
 local count=#f.messages;p:set_cohort({party_size='1',original_teammates_retained='0'});invoke('PartyImmateriumManager._handle_party_update_event',p.pm,p.party);mod.update(.02);eq(#f.messages,count)
end)
run('party_hotjoin_reconnect_origin_and_new_stage_sync',function()
 local p,mark=party_reset(2);wrapper('PartyImmateriumManager.wanted_mission_selected',p.pm,'qp:challenge=3|resistance=3',false);invoke('PartyImmateriumManager._hot_join_ticket',p.pm)
 p:set_roster({party_size='2',original_teammates_retained='1',connected_members='4',local_human_roster_count='4',original_teammates_in_local_mission='1'});local e={mission='dm_propaganda',challenge='3',resistance='3'}
 local f=actual_mission(e,p,false);put(f,{obj(f,'objective_dm_propaganda_enter_tower')});enter(f);f.ready=true;invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);number_stage(f,2,4)
 wrapper('GameplayStateRun.on_exit',f.instance);invoke('PartyImmateriumManager._on_join_party',p.pm,true);eq(recent('PARTY_JOINED',mark).reconnect,'true');eq(recent('PARTY_JOINED',mark).original_teammates_retained,'1')
 local g=actual_mission(e,p,false);put(g,{obj(g,'objective_dm_propaganda_demolition_a')});enter(g);eq(#g.messages,0);g.ready=true;invoke('UnitSpawnerManager.rpc_is_fully_hot_join_synced');mod.update(.02);number_stage(g,3,4);eq(#emissions('ATTEMPT_BEGIN',mark),1);eq(#emissions('GAMEPLAY_ENTER',mark),2);eq(#emissions('NATIVE_SYNC_COMPLETE',mark),1)
end)
run('dm_propaganda_conflict_and_native_reset',function()
 local f=begin('dm_propaganda');put(f,{obj(f,'objective_dm_propaganda_enter_tower')});enter(f);number_stage(f,2,4)
 local n=#f.messages
 put(f,{obj(f,'objective_dm_propaganda_enter_tower'),obj(f,'objective_dm_propaganda_demolition_first')});dirty(f);eq(#f.messages,n)
 put(f,{});dirty(f);eq(#f.messages,n);put(f,{obj(f,'objective_dm_propaganda_demolition_a')});dirty(f);number_stage(f,3,4)
 n=#f.messages;put(f,{obj(f,'objective_dm_propaganda_enter_tower')});dirty(f);eq(#f.messages,n)
 put(f,{obj(f,'objective_dm_propaganda_demolition_a')})
 hooks['MissionObjectiveSystem.reset_mission_objective'].f(function(sys,name,group)
  eq(sys:active_objective(name,group),f.by_name[name]);assert(f.by_name[name]);put(f,{})
 end,
  f.sys,'objective_dm_propaganda_demolition_a',1)
 put(f,{obj(f,'objective_dm_propaganda_enter_tower')});dirty(f);number_stage(f,2,4)
end)
if trace then
 local evidence=assert(loadfile(trace))()
 for _,r in ipairs(evidence.runs)do run('trace_'..r.id,function()historical_stage_replay(r)end)end
 for _,r in ipairs(evidence.attempts)do run('party_trace_'..r.id,function()party_replay(r)end)end
end
