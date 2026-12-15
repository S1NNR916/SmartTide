-- OFF117 isolated hub Mastery integration. Synthetic server state only.
-- Derived from OFF116 without editing that fixture. Native Mastery/Service/Crafting/Global execute.
-- External UI grade port and item registry payload are synthetic; server tiers/costs are fixtures, not a live contract assertion.
-- Loads original native Promise, Offer, StoreService; external transport, UI and
-- DMF settings are synthetic. Configuration block is evaluated verbatim from
-- BetterInventory.lua, not rewritten to force readiness.
local install,harness,native,which=arg[1],arg[2],arg[3],arg[4]
assert(install and harness and native and which,'explicit offline fixture paths required')
package.path=native..'/?.lua;'..native..'/?/init.lua;'..package.path
BUILD='release';BACKEND_ENV='synthetic_off114'
settings=function(_,v)return v end
unpack=table.unpack
math.clamp=function(x,lo,hi)return math.max(lo,math.min(hi,x))end
Log={error=function()end,warning=function()end,info=function()end}
Color=setmetatable({},{__index=function()return function(...)return {...}end end})
function class(name)
 local cls={};cls.__index=cls
 function cls.new(...) local obj=setmetatable({},cls);if obj.init then if select(1,...)==cls then obj:init(select(2,...)) else obj:init(...) end end;return obj end
 _G[name]=cls;return cls
end
require('scripts/foundation/utilities/table')
local function copy(t)return type(t)=='table' and table.clone(t) or t end
local function mock_module(name,value)package.preload[name]=function()return value end end
local pfx='BetterInventory/scripts/mods/BetterInventory/BetterInventory_'
local memo,settings_data,disk,persist={}, {}, {}, {}
local mod={}
local events={}
local function record_event(s) events[#events+1]=s;print(s) end
function mod:io_dofile(path)
 assert(path:sub(1,#pfx-16)==pfx:sub(1,#pfx-16) and not path:find('..',1,true),'unexpected mod path '..tostring(path))
 if not memo[path] then memo[path]=assert(loadfile(install..'/mods/'..path..'.lua'))() end
 return memo[path]
end
function mod:hook(t,k,fn) local original=t[k];t[k]=function(...)return fn(original,...)end end
function mod:get_name()return 'BetterInventory' end
function mod:localize(k)return k end
function mod:get(k)return copy(settings_data[k])end
function mod:set(k,v)settings_data[k]=copy(v)end
function mod:persistent_table(k,v)if not persist[k] then persist[k]=copy(v or {})end;return persist[k]end
function mod:info(fmt,...) if select("#",...)>0 then record_event(string.format(fmt,...)) else record_event(fmt) end end
function mod:warning(fmt,...) print('MOD_WARNING|'..string.format(fmt,...)) end
function mod:error(fmt,...) print('MOD_ERROR|'..string.format(fmt,...)) end
local dmf={save_unsaved_settings_to_file=function()disk=copy(settings_data)end,_get_setting_value=function(name,key)assert(name=='BetterInventory');return settings_data[key]end}
-- External UI grade port: the fixture supplies native-shaped grade verdicts.
-- This is NOT a God Stat Checker execution/grade test.
local checker={get_verdict_for_archetype=function(item)
 if item.fixture_grade=='strict' then return {curio=item.item_type=='GADGET',status='god',matched_index=1} end
 if item.fixture_grade=='ordinary_weapon' then return {status='not_god',below_count=3,lowest_value=.3,rating=.5,spread_ok=false,tied_count=0} end
 if item.fixture_grade=='ordinary' then return {curio=true,status='god_alt',matched_index=3} end
end}
function get_mod(name)
 if name=='BetterInventory' then return mod elseif name=='DMF' then return dmf elseif name=='god_stat_checker' then return checker end
end
local now=100;local server=1797240100000;local epoch_generation=1
Application={time_since_launch=function()return now end,user_setting=function(group,name,key)
 assert(group=='mods_settings' and name=='BetterInventory');return copy(disk[key])
end}
local Promise=require('scripts/foundation/utilities/promise')
local function await(p)
 local done,value,err=false,nil,nil
 p:next(function(v)done=true;value=v end,function(e)done=true;err=e end)
 for i=1,20 do if done then break end;Promise.update(0,now)end
 assert(done,'promise did not settle')
 assert(not err,type(err)=='table' and table.tostring(err,2,true) or tostring(err))
 return value
end
local MASTER='content/items/fixture/curio';local W1='content/items/weapons/player/ranged/lasgun_p1_m1';local W2='content/items/weapons/player/ranged/lasgun_p1_m2';local W3='content/items/weapons/player/ranged/lasgun_p1_m3';local PATTERN='lasgun_p1';local CATEGORY='bespoke_lasgun_p1';local BLESSING='content/items/traits/bespoke_lasgun_p1/crit_weakspot_finesse'
local SKIN='content/items/fixture/weapon_skin';local TRAIT='content/items/fixture/health'
local HEALTH='gadget_innate_health_increase';local TOUGH='gadget_innate_toughness_increase'
local function definition(name,typ,slots,extra)
 local d={name=name,item_type=typ,slots=slots,rarity=3,baseItemLevel=typ=='GADGET' and 56 or 260,characterLevel=1,breeds={'human'},archetypes={'veteran'}}
 for k,v in pairs(extra or {}) do d[k]=v end;return d
end
local registry={}
registry[MASTER]=definition(MASTER,'GADGET',{'slot_attachment_1','slot_attachment_2','slot_attachment_3'},
 {traits={{id=TRAIT,value=1}},fixture_grade='strict'})
registry[W1]=definition(W1,'WEAPON_RANGED',{'slot_primary'},{parent_pattern='lasgun_p1',weapon_template='lasgun_p1_m1',trait_category=CATEGORY,fixture_grade='strict'})
registry[W2]=definition(W2,'WEAPON_RANGED',{'slot_primary'},{parent_pattern='lasgun_p1',weapon_template='lasgun_p1_m2',trait_category=CATEGORY,fixture_grade='strict'})
registry[W3]=definition(W3,'WEAPON_RANGED',{'slot_primary'},{parent_pattern=PATTERN,weapon_template='lasgun_p1_m3',trait_category=CATEGORY,fixture_grade='strict'})
-- Synthetic master-item IDs with actual pinned native trait templates and profile localization keys.
local trait_specs={
 {'crit_weakspot_finesse','crit_weakspot_finesse'},
 {'stacking_crit_chance_on_weakspot','weakspot_stacking_crit_chance'},
 {'first_shot_ammo_cost_reduction','first_shot_ammo_cost_reduction'},
 {'burninating_on_crit','burninating_on_crit'},
}
local trait_file=assert(io.open(native..'/scripts/settings/equipment/weapon_traits/weapon_traits_bespoke_lasgun_p1.lua','rb'));local native_trait_text=trait_file:read('*a');trait_file:close()
local trait_ids={}
for _,spec in ipairs(trait_specs) do
 local key='weapon_trait_bespoke_lasgun_p1_'..spec[1];assert(native_trait_text:find('templates.'..key..' =',1,true))
 local id='content/items/traits/bespoke_lasgun_p1/'..spec[1];trait_ids[#trait_ids+1]=id
 registry[id]={name=id,item_type='TRAIT',trait=key,trait_category=CATEGORY,rarity=1,display_name='loc_trait_bespoke_'..spec[2],description='loc_trait_bespoke_'..spec[2]..'_desc'}
end
registry[SKIN]=definition(SKIN,'WEAPON_SKIN',{'slot_weapon_skin'},{weapon_template='lasgun_p1_m1'})
registry[TRAIT]={name=TRAIT,item_type='TRAIT',trait=HEALTH}
registry.fixture_perk={name='fixture_perk',item_type='PERK',perk='fixture_perk'}
local cache={get_cached=function()return registry end,get_version=function()return 7 end}
local profiles,characters,chars={},{},{}
for i=1,8 do local id='fixture_char_'..i
 profiles[i]={character_id=id,name=id,current_level=30,archetype={name='veteran',breed='human'},loadout_item_ids={},loadout={}}
 characters[i]={id=id,inventory={}};chars[id]={profile_presets={},favorite_items={},loadout_vault={entries={}}}
end
local owner=profiles[1].character_id;local other=profiles[2].character_id
local function gear(id,master,char,slots,overrides)
 return {uuid=id,characterId=char,slots=slots,masterDataInstance={id=master,overrides=overrides}}
end
local live_gear={}
local account='fixture_account';local saved='fixture_save';local saves={account_data={[saved]={character_data=chars}}}
local backend={_initialized=true,_initialize_promise={},authenticated=function()return true end,account_id=function()return account end,interfaces={}}
local ds={gear={invalidate_gear_cache=function()end},profiles={},store={}}
function ds.profiles:fetch_all_profiles()return Promise.resolved({gear=copy(live_gear),profiles=copy(profiles)})end
backend.interfaces.master_data={items_cache=function()return cache end}
backend.interfaces.characters={fetch=function()return Promise.resolved(copy(characters))end}
local native_calls=0
backend.interfaces.gear={fetch_by_id=function(_,who,id)assert(who==account);return Promise.resolved(copy(live_gear[id]))end}
Managers={backend=backend,data_service=ds,save={save_data_account_id=function()return saved end,data=function()return copy(saves)end,character_data=function(_,id)assert(chars[id]);return chars[id]end,queue_save=function()end}}
-- External stat evaluator, with synthetic native base levels and the pinned
-- expertise conversion (native utilities/items.lua:676-706, multiplier=10).
mock_module('scripts/utilities/items',{expertise_level=function(item)
 if item.item_type=='GADGET' then return tostring(math.floor((item.baseItemLevel or 0)/92*300/6)*10),true end
 return tostring(math.max(0,math.floor(((item.baseItemLevel or 80)-80)/6)*10)),item.baseItemLevel~=nil
end,get_expertise_multiplier=function()return 10 end,trait_category=function(item)return item and item.trait_category end})
local buckets={};for i=10,50,10 do buckets[tostring(i)]={{type='credits',amount=100},{type='plasteel',amount=10}}end
local rarity_buckets={};for i=1,4 do rarity_buckets[tostring(i)]={{type='credits',amount=100},{type='plasteel',amount=10}}end
backend.interfaces.crafting={crafting_costs=function()return {weapon={addExpertise={startCost=buckets},rarityUpgrade={startCost=rarity_buckets},baseItemLevelSpan={scale=1,minInt=80,maxInt=380},costScalingSpan={scale=1,minInt=1,maxInt=1}}} end}

mock_module('scripts/utilities/profile_utils',{get_profile_presets=function()return copy(chars[owner].profile_presets)end}) -- external UI saved-profile accessor
mock_module('scripts/settings/archetype/archetype_settings',{archetype_names_array={'veteran'}})
local stat_defs,stat_rows={},{};for i=1,5 do local key='fixture_stat_'..i;stat_defs[key]={display_name=key};stat_rows[i]={name=key,value=.5} end
mock_module('scripts/settings/equipment/weapon_templates/weapon_templates',{lasgun_p1_m1={base_stats=stat_defs},lasgun_p1_m2={base_stats=stat_defs},lasgun_p1_m3={base_stats=stat_defs}})
Localize=function(k)return k end
GameParameters={}
math.ilerp=function(a,b,x)return (x-a)/(b-a)end
-- Native Mastery, crafting settings and UI weapon pattern tables are not mocked.
mock_module('scripts/settings/buff/buff_templates',{[HEALTH]={stat_buffs={max_health_modifier=.21},localization_info={max_health_modifier='percentage'}}})

local A=mod:io_dofile(pfx..'curio_acquisition')
local L=mod:io_dofile(pfx..'curio_ledger')
local S=mod:io_dofile(pfx..'cleanup_safety28')
local G=mod:io_dofile(pfx..'account_mutation_guard')
local Arbiter=mod:io_dofile(pfx..'operation_arbiter')
local Tx=mod:io_dofile(pfx..'discard_transaction')
local transaction=Tx.new(Arbiter,{})
local function read(path)local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close();return s end
local base=install..'/mods/BetterInventory/scripts/mods/BetterInventory/'
local function source_between(s,a,b) local i=assert(s:find(a,1,true),a); local j=assert(s:find(b,i+#a,true),b);return s:sub(i,j-1) end
-- Run the real Features lease adapter functions without creating native UI widgets.
-- The transaction and arbiter are actual modules, not mock ALLOW callbacks.
local F={}
local ft=read(base..'BetterInventory_features.lua')
local adapter=source_between(ft,'Features.discard_owner = function()', 'Features.discard_popup_is_active = function')
local env=setmetatable({Features=F,discard_transaction=transaction},{__index=_G})
assert(load(adapter,'@production_Features_lease_adapter','t',env))()
-- AutoCrafter engine/controller boundary is idle unless explicitly injected.
local auto={is_busy=function()return false end,snapshot=function()return {}end,interrupt_for_external_mutation=function()error('unexpected crafter interrupt')end}
local main=read(base..'BetterInventory.lua')
local config=source_between(main,'AccountMutationGuard.configure({','-- Read-only bridge for PenanceAdvisor')
assert(load(config,'@production_main_configuration','t',setmetatable({mod=mod,Features=F,CurioAcquisition=A,AutoCrafter=auto,AccountMutationGuard=G},{__index=_G})))()
A.set_consecration_dependencies(mod,G,F.acquire_account_operation,F.release_account_operation,F.account_operation_is_current)

local key='_automatic_curio_rotation_history'
settings_data[key]={schema_version=4,accounts={[account]={offer_receipts={}}}}
settings_data.enable_automatic_curio_acquisition=true
settings_data.automatic_curio_scan_operative_selection=true
settings_data.automatic_curio_diagnostic_logging=true
settings_data.automatic_curio_godroll_enabled=true
settings_data.automatic_curio_godroll_cleanup_weaker_copies=false
settings_data.automatic_non_godroll_migration32=false
settings_data.automatic_curio_consecrate_transcendent=false
settings_data.automatic_curio_godroll_auto_empower=false
settings_data.h40_auto_craft117_enabled=true
settings_data.automatic_curio_godroll_cleanup_weaker_copies=true
settings_data.automatic_non_godroll_migration32=true
settings_data.automatic_earned_mastery99=true
settings_data.automatic_curio_once_per_store_rotation=true
settings_data.automatic_curio_rescan_on_store_refresh=false
settings_data.automatic_curio_target_mode='classes'
settings_data.automatic_curio_buy_wounds=false
settings_data.automatic_curio_buy_toughness=false
settings_data.automatic_curio_buy_stamina=false
settings_data.automatic_curio_min_health=0
settings_data.automatic_curio_min_item_level=0
disk=copy(settings_data)
local boundary=1797242400000
backend.get_server_time=function()return server+math.floor((now-100)*1000)end
local menu_active=false;local hub_active=true
local view={_parent={_current_view_state='main_menu',_events_registered=true,_profiles=profiles,
 _set_profiles=function()error('unexpected profile mutation')end,_set_selected_profile=function()error('unexpected selection mutation')end},_selected_profile=profiles[1]}
Managers.ui={view_active=function(_,name)return name=='main_menu_view' and menu_active end,
 view_instance=function(_,name)if name=='main_menu_view' and menu_active then return view end end,
 is_view_closing=function()return false end,active_top_view=function()return menu_active and 'main_menu_view' end,get_current_sub_state_name=function()return hub_active and 'GameplayStateRun' or 'GameplayStateLoading' end}
Managers.state={game_mode={game_mode_name=function()return hub_active and 'hub' or 'mission' end}}
local player={character_id=function()return owner end,profile=function()return profiles[1]end}
Managers.player={_num_players=1,local_player_safe=function()return player end};Managers.connection={is_initialized=function()return true end};Managers.progression={is_fetching_session_report=function()return false end}
Managers.time={time=function()return now end}
mod._bi_performance74={}
-- Evaluate the actual production bounded background scheduler block verbatim.
assert(load(source_between(main,'mod.hub_work_ready74=function()','-- Read-only native item views, shared across qualified consumers.'),'@production_background_scheduler','t',setmetatable({mod=mod},{__index=_G})))()
-- Engine/native cache generation boundary. No planner, policy or admission stub.
assert(load(source_between(main,'mod.progression_mastery_tracks68=function(required)','mod.penance_mastery_snapshot67=function(now)'),'@production_progression_ports','t',setmetatable({mod=mod,AccountMutationGuard=G},{__index=_G})))()
assert(load(source_between(main,"mod.penance_window_requested67=function()","mod.penance_acquire67=function()"),"@production_penance_window","t",setmetatable({mod=mod,Features=F},{__index=_G})))()
mod.penance_inventory_generation67=G.inventory_generation67
mod.penance_wallet_generation74=G.wallet_generation66
mod.background_gear_serial75=function()return epoch_generation end
mod.background_gear_mutation75=function()return 0 end
function ds.gear:fetch_gear()return Promise.resolved(copy(live_gear))end
local raw_reads=0
function ds.profiles:fetch_all_profiles()raw_reads=raw_reads+1;return Promise.resolved({gear=copy(live_gear),profiles=copy(profiles)})end
function ds.profiles:fetch_profile(id)for _,p in ipairs(profiles)do if p.character_id==id then return Promise.resolved(copy(p))end end;return Promise.rejected('unknown_fixture_profile')end
local StoreService=require('scripts/managers/data_service/services/store_service')
local Offer=require('scripts/backend/utilities/offer')
local service=setmetatable({},StoreService);ds.store=service
local NativeMastery=require('scripts/utilities/mastery')
local MasteryService=require('scripts/managers/data_service/services/mastery_service')
local CraftingService=require('scripts/managers/data_service/services/crafting_service')
local XPcurve=require('scripts/settings/weapon_experience_settings').experience_per_level_array
local track_id='fixture_track_lasgun';local tiers={}
for i=1,20 do
 local rewards={}
 if i%5==0 then rewards.expertise_point={data={expertise_cap=10+i*2}} end
 if i==2 and (which:find('D1_',1,true) or which:find('D2_',1,true) or which:find('E2_',1,true)) and which~='D2_hub_zero' then rewards.mastery_points={stats={points=1}} end
 tiers[i]={xpLimit=XPcurve[i],rewards=rewards}
end
local definition_track={id=track_id,data={pattern=PATTERN},tiers=tiers}
local track_state={id=track_id,state={xpTracked=0,rewarded=0},claims={}}
local sticker={};for _,id in ipairs(trait_ids) do sticker[id]={'unseen','unseen','unseen','unseen'} end
if which:find('D2_',1,true) then track_state.state.xpTracked=XPcurve[2];track_state.state.rewarded=1;track_state.claims['1']=which=='D2_hub_zero' and {} or {'mastery_points'} end
if which:find('D1_',1,true) or which:find('E2_',1,true) then track_state.state.xpTracked=XPcurve[2] end
if which:find('capped',1,true) or which:find('C1_',1,true) then track_state.state.xpTracked=XPcurve[20];track_state.state.rewarded=19;for i,t in ipairs(tiers)do local rs={};for k in pairs(t.rewards)do rs[#rs+1]=k end;if #rs>0 then track_state.claims[tostring(i-1)]=rs end end end
local tier_calls,reward_calls,extract_calls,blessing_calls,track_reads=0,0,0,0,0
local delayed_native={};local native_pending=0;local native_peak=0;local blessing_acks=0;local xp_acks=0
local function delayed(action)
 assert(native_pending==0,'second mastery native writer');local p=Promise.new();native_pending=native_pending+1;native_peak=math.max(native_peak,native_pending)
 delayed_native[#delayed_native+1]={due=now+.25,promise=p,action=action};return p
end
local function claim_intent(kind,index,reward)
 local root=disk._betterinventory_earned_claim63;assert(root and root.accounts,'missing durable claim journal');local found
 for _,rows in pairs(root.accounts) do local r=rows[PATTERN];if r and r.intent then assert(not found,'duplicate intent');found=r.intent end end
 assert(found and found.kind==kind and found.index==index and found.reward==reward,'claim durable intent mismatch')
end
local function allocation_row()
 local root=disk._hf117_h40_physical_weapon_ledger_v1;local book=root and root[saved];return book and book.mastery_h40 and book.mastery_h40[PATTERN]
end
local tracks={}
function tracks:get_masteries_tracks()return Promise.resolved({copy(definition_track)})end
function tracks:get_track(id)assert(id==track_id);return Promise.resolved(copy(definition_track))end
function tracks:get_track_state(id,acct)
 assert(acct==account);track_reads=track_reads+1
 if which=='D2_hub_unknown_points' then return Promise.rejected('fixture_track_unavailable') end
 if id then assert(id==track_id);return Promise.resolved(copy(track_state))end
 return Promise.resolved({[track_id]=copy(track_state)})
end
function tracks:claim_track_tier(id,index)
 assert(id==track_id and index==track_state.state.rewarded+1 and tiers[index+1].xpLimit<=track_state.state.xpTracked,'native illegal tier claim');claim_intent('tier',index,nil);tier_calls=tier_calls+1
 return delayed(function()
  if which=='D1_hub_rejected' then return false,{code='fixture_claim_refused'} end
  track_state.state.rewarded=index
  if which=='D1_hub_ack_lost' then return false,{code='fixture_lost_claim_ack'} end
  return true,{id=id,tier=index}
 end)
end
function tracks:claim_track_tier_reward(id,index,reward)
 assert(id==track_id and index<=track_state.state.rewarded and tiers[index+1].rewards[reward]);local a=track_state.claims[tostring(index)] or {};assert(not table.find(a,reward),'duplicate claim');claim_intent('reward',index,reward);reward_calls=reward_calls+1
 return delayed(function()a[#a+1]=reward;track_state.claims[tostring(index)]=a;return true,{id=id,reward=reward}end)
end
backend.interfaces.tracks=tracks
function backend.interfaces.crafting:traits_mastery_costs()return {tierCosts={['1']=1,['2']=2,['3']=3,['4']=4},tierThresholds={['1']=0,['2']=2,['3']=4,['4']=6}}end
function backend.interfaces.crafting:sacrifice_mastery_costs()return {minimumRarity=1,minimumExpertiseLevel=0,baseReward=25,masteryXpPerExpertiseLevel=30,sacrifice_multiplier=6,sacrifice_muiltiplier=6}end
function backend.interfaces.crafting:trait_sticker_book(cat)assert(cat==CATEGORY);return Promise.resolved(copy(sticker))end
function backend.interfaces.crafting:all_trait_sticker_book()return Promise.resolved({[CATEGORY]=copy(sticker)})end
backend.interfaces.mastery={purchase_trait=function(_,cat,name,rank)
 assert(cat==CATEGORY and sticker[name] and rank==1 and sticker[name][rank]=='unseen','illegal blessing');print('NATIVE_BLESSING_ENTRY|id='..name..'|rank='..rank)
 local m=ds.mastery:_get_mastery_track_and_state(track_id,copy(track_state));assert(NativeMastery.get_available_points(m,m.traits)>=1,'insufficient native points');local row=allocation_row();assert(row and row.allocation_intent and row.allocation_intent.dispatch108=='ENTERED' and row.allocation_intent.id==name and row.allocation_intent.rarity==rank,'blessing not durable')
 blessing_calls=blessing_calls+1
 return delayed(function()
  if which=='D2_hub_rejected' then return false,{code='fixture_blessing_refused'} end
  if which~='D2_hub_no_readback' then sticker[name][rank]='seen' end
  if which=='D2_hub_ack_lost' then return false,{code='fixture_lost_blessing_ack'} end
  blessing_acks=blessing_acks+1;return true,{id=name,rarity=rank}
 end)
end}
ds.mastery=MasteryService.new(backend.interfaces)
ds.crafting=CraftingService.new(backend.interfaces)
-- Actual native cached sticker service uses an external backend cache; supply the current server mirror.
ds.crafting._trait_sticker_book_cache={cached_data_by_key=function(_,cat)assert(cat==CATEGORY);return copy(sticker)end,reset=function()end,get_data=function(_,cat,fn)return fn()end}
function ds.gear:on_gear_deleted(id)assert(not live_gear[id],'native gear still present')end
function backend.interfaces.gear:fetch()return Promise.resolved(copy(live_gear))end
function backend.interfaces.crafting:extract_weapon_mastery(id,ids)
 assert(id==track_id and #ids==1 and ids[1]=='fixture_surplus','illegal donor');assert(live_gear[ids[1]]);assert(F.discard_owner()=='owned_hub64' and G.is_owned_call(),'native extraction without hub owner')
 local r=disk._betterinventory_cleanup_receipts_next28;assert(r and r[ids[1]] and r[ids[1]].status=='EXTRACT_PENDING','extraction not durable')
 extract_calls=extract_calls+1;local raw=live_gear[ids[1]];local item=registry[raw.masterDataInstance.id];assert(item.parent_pattern==PATTERN and raw.characterId==owner)
 local override=raw.masterDataInstance.overrides or {};local expertise=math.floor(((override.baseItemLevel or item.baseItemLevel)-80)/6)*10
 local costs=backend.interfaces.crafting:sacrifice_mastery_costs();assert(item.rarity>=costs.minimumRarity+1 and expertise>=costs.minimumExpertiseLevel)
 local amount=(costs.baseReward+((expertise-costs.minimumExpertiseLevel)/10+1)*costs.masteryXpPerExpertiseLevel)*costs.sacrifice_multiplier
 assert(track_state.state.xpTracked+amount<=tiers[20].xpLimit,'unexpected overflow')
 return delayed(function()
  if which=='C3_hub_extract_rejected' then return false,{code='fixture_extract_refused'} end
  live_gear[ids[1]]=nil;track_state.state.xpTracked=track_state.state.xpTracked+amount
  if which=='C3_hub_extract_ack_lost' then return false,{code='fixture_lost_extract_ack'} end
  xp_acks=xp_acks+1;return true,{details={amounts={[id]=amount}}}
 end)
end
local wallet={owner=account,balance={type='credits',amount=1000},lastTransactionId=4}
local wallet_read_while_ack=0;local wallet_invalidations=0;local wallet_wrong_owner=false;local wallet_unavailable=false;local wallet_after_ack_read=false
local function receipt_ack()
 local r=disk._betterinventory_cleanup_receipts_next28
 return r and r.fixture_surplus and r.fixture_surplus.status=='SELL_ACKNOWLEDGED'
end
local function wallet_result()local row=copy(wallet);return {wallets={row},by_type=function(_,t)if t==row.balance.type then return row end end}end
function service:combined_wallets()return Promise.resolved(wallet_result())end
function service:account_wallets(skip)
 if receipt_ack() then
  assert(skip==true,'expected native raw account wallet read');wallet_read_while_ack=wallet_read_while_ack+1
  if wallet_unavailable then return Promise.rejected('fixture_wallet_read_failed') end
  local row=copy(wallet);if wallet_wrong_owner then row.owner='different_native_account' end
  wallet_after_ack_read=true;return Promise.resolved({row})
 end
 return Promise.resolved({copy(wallet)})
end
function service:invalidate_wallets_cache()wallet_invalidations=wallet_invalidations+1 end
function service:_decorate_wallets(rows)return {wallets=rows,by_type=function(_,t)for _,w in ipairs(rows)do if w.balance.type==t then return w end end end}end
backend.interfaces.wallet={character_wallets=function()return Promise.resolved({})end}
local lost_decoration=false
function ds.gear:on_gear_created(id,g)assert(live_gear[id],'native authoritative gear missing');if lost_decoration then error('synthetic lost native gear decoration') end end
function ds.crafting:on_gear_created(id,g)assert(live_gear[id])end
local master=which:find('curio',1,true) and MASTER or W1
local slots=master==MASTER and {'slot_attachment_1','slot_attachment_2','slot_attachment_3'} or {'slot_primary'}
local storefronts,markfronts={},{}
local new_offer
local offer_overrides=which:find('replacement',1,true) and {baseItemLevel=320} or {}
for _,profile in ipairs(profiles) do
 local front={account_id=account,character_id=profile.character_id,wallet_owner=account,data={name='credits_store_veteran',catalog={id='fixture_catalog',validTo=boundary},currentRotationEnd=boundary,personal={}},_on_interaction=function(_,op)assert(op=='purchase')end}
 if which:find('E2_',1,true) and profile.character_id==owner then
  new_offer=Offer.new(front,{offerId='fixture_offer_new',state='active',sku={category='item_instance'},description={id=master,gearId='fixture_preview',gear_id='fixture_preview',overrides=copy(offer_overrides)},price={id='fixture_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
  front.data.personal={new_offer}
 end
 storefronts[profile.character_id]=front
 markfronts[profile.character_id]={account_id=account,character_id=profile.character_id,wallet_owner=account,data={name='marks_store_veteran',catalog={id='fixture_mark_catalog',validTo=boundary},currentRotationEnd=boundary,personal={},public_filtered={}}}
end
local storefront_reads=0
backend.interfaces.store={get_veteran_credits_store=function(_,t,id)storefront_reads=storefront_reads+1;assert(storefronts[id]);return Promise.resolved(storefronts[id])end,get_veteran_marks_store=function(_,t,id)storefront_reads=storefront_reads+1;assert(markfronts[id]);return Promise.resolved(markfronts[id])end}
local function equal(a,b,msg)assert(a==b,(msg or 'value')..': expected '..tostring(b)..', got '..tostring(a))end
local native_entries=0;local native_ack=0;local manual_entries=0;local manual_offer;local queued={}
local delete_calls,delete_acks=0,0
function ds.gear:delete_gear_batch(ids)
 equal(#ids,1,'native delete batch');equal(ids[1],'fixture_surplus','unexpected deletion');assert(live_gear[ids[1]])
 equal(F.discard_owner(),'owned_hub64');assert(G.is_owned_call(),'delete outside guard')
 local r=disk._betterinventory_cleanup_receipts_next28;assert(type(r)=='table' and r[ids[1]] and r[ids[1]].status=='DELETE_PENDING','no durable intent before deletion')
 delete_calls=delete_calls+1;local p=Promise.new();queued[#queued+1]={due=now+.25,promise=p,delete_id=ids[1]};return p
end

function backend:title_request(url,req)
 assert(native_pending==0 and #queued==0,'overlapping native writers');native_entries=native_entries+1
 assert(req.method=='POST');assert(url:find('/store/'..account..'/wallets/'..wallet.owner..'/purchases',1,true))
 local b=req.body;equal(b.storeName,'credits_store_veteran');equal(b.catalogId,'fixture_catalog');equal(b.characterId,owner);equal(b.latestTransactionId,wallet.lastTransactionId)
 if F.discard_owner()=='native_store_manual99' then
  equal(b.offerId,manual_offer.offerId);native_entries=native_entries-1;manual_entries=manual_entries+1;local p=Promise.new();queued[#queued+1]={due=now+.25,promise=p,manual=true};return p
 end
 equal(b.offerId,new_offer.offerId)
 equal(F.discard_owner(),'catalogue_purchase69','actual scheduler lease');assert(G.is_owned_call(),'native entry outside guard')
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.rotation_persisted105(mod,root))
 local receipt=entry.offer_receipts[owner..'|credit|R'..boundary..'|'..new_offer.offerId]
 -- Exact journal key is checked via the actual pending record, not assumed format.
 if not receipt then for _,r in pairs(entry.offer_receipts)do if r.offer_id==new_offer.offerId then receipt=r end end end
 assert(receipt,'missing exact PREPARED/ENTERED receipt');equal(receipt.dispatch105,'ENTERED')
 local p=Promise.new();queued[#queued+1]={due=now+.25,promise=p};return p
end
assert(G.install_hooks(mod),'production native hooks did not install')
local function pump()
 now=now+.05
 mod.background_begin75()
 for i=#delayed_native,1,-1 do local q=delayed_native[i];if now>=q.due then table.remove(delayed_native,i);native_pending=native_pending-1;local ok,result=q.action();if ok then q.promise:resolve(result)else q.promise:reject(result)end end end
 for i=#queued,1,-1 do local q=queued[i];if now>=q.due then table.remove(queued,i);if q.delete_id then delete_acks=delete_acks+1;assert(live_gear[q.delete_id]);live_gear[q.delete_id]=nil;wallet.balance.amount=wallet.balance.amount+25;if which=='C2_hub_sale_ack_lost' then delete_acks=delete_acks-1;q.promise:reject({code='fixture_lost_sale_ack'}) else q.promise:resolve({{op='delete',gearId=q.delete_id,requestId='fixture_sale',rewards={{type='credits',amount=25}}}}) end else assert(wallet.balance.amount>=100);wallet.balance.amount=wallet.balance.amount-100;wallet.lastTransactionId=wallet.lastTransactionId+1;native_ack=native_ack+1;local id='fixture_acquired_'..native_ack;local raw=gear(id,master,owner,slots,copy(offer_overrides));live_gear[id]=copy(raw);local result=copy(raw);result.gearId=id;q.promise:resolve({body={transaction_id='fixture_tx_'..native_ack,amount={type='credits',amount=100},items={result}}})end end end
 Promise.update(.05,now);G.poll_manual108();G.update_claims63(.05);mod.background_pump75();A.update(mod,.05,false);Promise.update(.05,now)
end
local cases={}
local function historical_rows(mode,n)
 local rows={}
 for i=1,n do
  local oid='fixture_history_'..i;local fp='FP7_01234567_89abcdef'
  local r={character_id=other,offer_id=oid,store='credit',store_catalogue='personal',rotation=boundary,
   status='PURCHASE_PENDING',gear_ids={},offer_fingerprint=fp,policy_version='HOTFIX146_DURABLE_FAST_PURCHASE_06',
   purchase_kind68='curio',source_master68=MASTER,updated_at_ms=1797240000000,intent='INTENT146_'..fp..'_1797240000000',reason='POST_WILL_DISPATCH'}
  if mode~='missing' then r.save_account68=mode=='contradictory' and 'different_save' or saved end
  if mode=='linked' then r.purchase_kind68='godroll';r.source_master68=W1;r.source_template68='lasgun_p1_m1';r.target_template68='lasgun_p1_m2';r.prospective37=true;r.source_template37='lasgun_p1_m1';r.target_template37='lasgun_p1_m2';r.family37=PATTERN;r.save_account37=saved end
  rows[other..'|credit|R'..boundary..'|'..oid]=r
 end
 settings_data[key]={schema_version=4,accounts={[account]={offer_receipts=copy(rows)}}};disk=copy(settings_data)
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(rows,entry.offer_receipts));assert(S.rotation_persisted105(mod,root));return copy(rows)
end
local function run_hub(protected,capped)
 if which:find('C3_',1,true) or which:find('C1_',1,true) then
  live_gear.fixture_keeper=gear('fixture_keeper',W1,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260})
  live_gear.fixture_surplus=gear('fixture_surplus',W1,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=140,fixture_grade='ordinary_weapon'})
  if protected then chars[other].profile_presets={preset={loadout_item_ids={slot_primary='fixture_surplus'}}} end
 end
 if which:find('C2_',1,true) then
  for i=1,3 do local id='fixture_curio_keeper_'..i;live_gear[id]=gear(id,MASTER,owner,slots,{perks={{id='fixture_perk',rarity=1}}})end
  live_gear.fixture_surplus=gear('fixture_surplus',MASTER,owner,slots,{fixture_grade='ordinary',perks={{id='fixture_perk',rarity=1}}})
 end
 wallet_wrong_owner=which=='C1_hub_wallet_wrong_owner';wallet_unavailable=which=='C1_hub_wallet_retry' or which=='C1_hub_wallet_unavailable'
 local history
 if which:find('_history_',1,true) then
  local mode=which:match('_history_([a-z]+)');history=historical_rows(mode,which:find('11',1,true) and 11 or 2)
 end
 disk=copy(settings_data)
 local start_xp=track_state.state.xpTracked
 assert(A.begin_morningstar_pass(mod),'hub did not arm')
 for i=1,2400 do pump() end
 if which=='C1_hub_wallet_retry' then
  assert(receipt_ack(),'ACK must remain pending when wallet read fails');equal(delete_calls,1);wallet_unavailable=false
  for i=1,2400 do pump() end
 end
 if history then local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(history,entry.offer_receipts),'history changed');assert(S.rotation_persisted105(mod,root));print('HISTORY117|rows_unchanged=true') end
 print('DELAYED_NATIVE|peak='..native_peak..'|pending='..native_pending..'|xp_ack='..xp_acks..'|blessing_ack='..blessing_acks)
 equal(native_pending,0);assert(native_peak<=1,'concurrent native writers')
 print('WALLET_RESULT|ack_reads='..wallet_read_while_ack..'|invalidations='..wallet_invalidations..'|balance='..wallet.balance.amount..'|receipt_ack='..tostring(not not receipt_ack()))
 print('MASTERY_RESULT|extract='..extract_calls..'|tier='..tier_calls..'|reward='..reward_calls..'|blessing='..blessing_calls..'|delete='..delete_calls..'|xp_before='..start_xp..'|xp_after='..track_state.state.xpTracked..'|claimed='..track_state.state.rewarded..'|reads='..track_reads..'|owner='..tostring(F.discard_owner()))
 if which=='C3_hub_xp' then equal(extract_calls,1,'real hub XP entry');equal(delete_calls,0);equal(track_state.state.xpTracked,start_xp+2130);assert(not live_gear.fixture_surplus);assert(live_gear.fixture_keeper);local r=disk._betterinventory_cleanup_receipts_next28;assert(not r or not next(r),'extraction receipt not settled')
 elseif which=='C3_hub_protected' then equal(extract_calls,0);equal(delete_calls,0);assert(live_gear.fixture_surplus)
 elseif which=='C3_hub_capped_sale' or which=='C2_hub_curio_sale' or which=='C1_hub_wallet_retry' then
  equal(extract_calls,0);equal(delete_calls,1);assert(not live_gear.fixture_surplus);equal(wallet.balance.amount,1025);assert(wallet_after_ack_read,'no production native wallet read while durable ACK exists');assert(not receipt_ack(),'wallet readback did not settle')
  if which=='C2_hub_curio_sale' then for i=1,3 do assert(live_gear['fixture_curio_keeper_'..i])end else assert(live_gear.fixture_keeper) end
 elseif which=='C1_hub_wallet_wrong_owner' or which=='C1_hub_wallet_unavailable' then
  equal(extract_calls,0);equal(delete_calls,1);assert(not live_gear.fixture_surplus);assert(receipt_ack(),'unqualified wallet must retain ACK');assert(wallet_read_while_ack>0,'wallet read not attempted')
 elseif which=='C2_hub_sale_ack_lost' then equal(delete_calls,1);equal(delete_acks,0);assert(not live_gear.fixture_surplus);equal(wallet_read_while_ack,0);local r=disk._betterinventory_cleanup_receipts_next28;assert(r and r.fixture_surplus and r.fixture_surplus.status~='SELL_ACKNOWLEDGED','false native ACK or lost evidence');for i=1,3 do assert(live_gear['fixture_curio_keeper_'..i])end
 elseif which=='C3_hub_history_linked' then equal(extract_calls,0);equal(delete_calls,0);assert(live_gear.fixture_surplus and live_gear.fixture_keeper)
 elseif which=='C3_hub_extract_rejected' then equal(extract_calls,1);equal(delete_calls,0);equal(track_state.state.xpTracked,start_xp);assert(live_gear.fixture_surplus);local r=disk._betterinventory_cleanup_receipts_next28;assert(r and r.fixture_surplus,'ambiguous extraction lost durable receipt')
 elseif which=='C3_hub_extract_ack_lost' then equal(extract_calls,1);equal(delete_calls,0);equal(track_state.state.xpTracked,start_xp+2130);assert(not live_gear.fixture_surplus);assert(live_gear.fixture_keeper);local r=disk._betterinventory_cleanup_receipts_next28;assert(r and r.fixture_surplus and r.fixture_surplus.status=='EXTRACT_PENDING','unacknowledged extraction must retain original evidence');equal(xp_acks,0);print('EXTRACT_RECOVERY117|status='..r.fixture_surplus.status..'|native_ack=0|replay=0')
 elseif which=='D1_hub_earned' or which=='D1_hub_history_valid' then equal(tier_calls,1);equal(reward_calls,1);equal(track_state.state.rewarded,1);assert(table.find(track_state.claims['1'],'mastery_points'))
  local journal=disk._betterinventory_earned_claim63;assert(journal and journal.accounts);for _,rows in pairs(journal.accounts) do assert(not rows[PATTERN],'earned receipt not settled')end
 elseif which=='D1_hub_rejected' then equal(tier_calls,1);equal(reward_calls,0);equal(track_state.state.rewarded,0);equal(blessing_calls,0)
 elseif which=='D1_hub_ack_lost' then equal(tier_calls,1);equal(track_state.state.rewarded,1);equal(reward_calls,1);assert(table.find(track_state.claims['1'],'mastery_points'));local journal=disk._betterinventory_earned_claim63;assert(journal and journal.accounts);for _,rows in pairs(journal.accounts) do assert(not rows[PATTERN],'recovered earned receipt not settled')end
 elseif which=='D1_hub_history_linked' or which=='D1_hub_history_missing' or which=='D1_hub_history_contradictory' then equal(tier_calls,0);equal(reward_calls,0);equal(blessing_calls,0)
 elseif which=='D2_hub_blessing' or which=='D2_hub_history_valid' or which=='D2_hub_history_valid11' then equal(blessing_calls,1);equal(sticker[BLESSING][1],'seen');equal(tier_calls,0);equal(reward_calls,0)
  local row=allocation_row();assert(row and not row.allocation_intent and row.allocation_last104 and row.allocation_last104.id==BLESSING and row.allocation_last104.rarity==1 and row.allocation_last104.state=='ACK_STICKER_POINTS_CONFIRMED' and row.allocation_last104.cost==1 and row.allocation_last104.available==0,'allocation not settled durably')
 elseif which=='D2_hub_zero' or which=='D2_hub_unknown_points' or which=='D2_hub_history_linked' or which=='D2_hub_history_missing' or which=='D2_hub_history_contradictory' then equal(blessing_calls,0);equal(tier_calls,0);equal(reward_calls,0)
 elseif which=='D2_hub_rejected' or which=='D2_hub_no_readback' then equal(blessing_calls,1);equal(sticker[BLESSING][1],'unseen');local row=allocation_row();assert(row and row.allocation_intent and row.allocation_intent.dispatch108=='ENTERED','ambiguous entry not preserved')
 elseif which=='D2_hub_ack_lost' then equal(blessing_calls,1);equal(sticker[BLESSING][1],'seen');local row=allocation_row();assert(row and not row.allocation_intent and row.allocation_last104 and row.allocation_last104.state=='RECONCILED_NATIVE_STICKER' and row.allocation_last104.available==0 and row.allocation_last104.attribution109=='UNPROVEN','no exact native recovery') end
 equal(native_entries,0);equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false)
end
cases.C3_hub_xp=function()run_hub(false,false)end
cases.C3_hub_protected=function()run_hub(true,false)end
cases.C3_hub_capped_sale=function()run_hub(false,true)end
cases.C2_hub_curio_sale=function()run_hub(false,false)end
cases.C1_hub_wallet_wrong_owner=function()run_hub(false,true)end
cases.C1_hub_wallet_unavailable=function()run_hub(false,true)end
cases.C1_hub_wallet_retry=function()run_hub(false,true)end
cases.D1_hub_earned=function()run_hub(false,false)end
cases.D2_hub_blessing=function()run_hub(false,false)end
for _,case in ipairs({'C3_hub_extract_rejected','C3_hub_extract_ack_lost','D1_hub_rejected','D1_hub_ack_lost','D1_hub_history_valid','D1_hub_history_linked','D1_hub_history_missing','D1_hub_history_contradictory','D2_hub_zero','D2_hub_unknown_points','D2_hub_rejected','D2_hub_no_readback','D2_hub_ack_lost','D2_hub_history_valid','D2_hub_history_valid11','D2_hub_history_linked','D2_hub_history_missing','D2_hub_history_contradictory'}) do cases[case]=function()run_hub(false,false)end end
cases.C2_hub_sale_ack_lost=function()run_hub(false,false)end
cases.C3_hub_history_linked=function()run_hub(false,false)end
local function run_hub_lanes(transition)
 assert(A.begin_morningstar_pass(mod),'hub did not arm')
 if transition then
  for i=1,2400 do pump();if native_pending==1 and tier_calls==1 then break end end
  equal(tier_calls,1);equal(native_pending,1)
  manual_offer=Offer.new(new_offer._store_front,{offerId='fixture_manual_offer',state='active',sku={category='item_instance'},description={id=master,gearId='fixture_manual_preview',gear_id='fixture_manual_preview',overrides={}},price={id='fixture_manual_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
  local rejected=service:purchase_item(manual_offer);for i=1,3 do pump() end;assert(rejected:is_rejected(),'manual write allowed during native claim');equal(manual_entries,0)
  hub_active=false;A.leave_morningstar();local old=native_entries
  for i=1,40 do pump() end;equal(native_entries,old,'shop dispatch during transition');equal(native_pending,0)
  hub_active=true;assert(A.begin_morningstar_pass(mod),'hub re-entry failed')
 end
 for i=1,3000 do pump() end
 equal(native_entries,1);equal(native_ack,1);equal(tier_calls,1);equal(reward_calls,1);equal(blessing_calls,1);equal(wallet.balance.amount,900)
 equal(delete_calls,0);equal(extract_calls,0);equal(native_pending,0);equal(F.discard_owner(),nil);equal(G.has_pending(),false)
 local e,known=S.journal_status42(mod);assert(known);local found;for _,r in pairs(e.offer_receipts)do if r.offer_id==new_offer.offerId then found=r end end;assert(found and found.status=='PURCHASE_SETTLED')
 assert(track_state.state.rewarded==1 and table.find(track_state.claims['1'],'mastery_points'));assert(sticker[BLESSING][1]=='seen')
 if transition then local p=service:purchase_item(manual_offer);for i=1,30 do pump() end;assert(p:is_fulfilled(),'legitimate manual purchase did not resume after terminal');equal(manual_entries,1);equal(native_entries,1);equal(wallet.balance.amount,800);equal(F.discard_owner(),nil);equal(G.has_pending(),false) end
 print('HUB_LANES117|transition='..tostring(transition)..'|shop='..native_entries..'|tier='..tier_calls..'|reward='..reward_calls..'|blessing='..blessing_calls..'|manual='..manual_entries..'|pending='..native_pending..'|wallet='..wallet.balance.amount)
end
cases.E2_hub_curio_claim_points_shop=function()run_hub_lanes(false)end
cases.E2_hub_curio_manual_transition=function()run_hub_lanes(true)end
if which=='__list__' then for name in pairs(cases)do print(name)end;return end
local ok,why=xpcall(assert(cases[which],which),debug.traceback);if not ok then error(why,0)end
print('OFF117|'..which..'|PASS|runtime='.._VERSION)
