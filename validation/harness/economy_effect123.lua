-- OFF123 focused tests derived from immutable OFF122 fixture. Synthetic server state only.
-- Derived from OFF116 without editing that fixture. Native Mastery/Service/Crafting/Global execute.
-- External UI grade port and item registry payload are synthetic; server tiers/costs are fixtures, not a live contract assertion.
-- Loads original native Promise, Offer, StoreService; external transport, UI and
-- DMF settings are synthetic. Configuration block is evaluated verbatim from
-- BetterInventory.lua, not rewritten to force readiness.
local install,harness,native,which=arg[1],arg[2],arg[3],arg[4]
assert(install and harness and native and which,'explicit offline fixture paths required')
local log_reads=0
local open_file=io.open
io.open=function(filename,...)
 if filename:lower():find('console_logs',1,true) or filename:lower():match('%.log$') then log_reads=log_reads+1;error('unexpected log input') end
 return open_file(filename,...)
end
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
 if item.item_type=='GADGET' and item.traits and item.traits[1] and item.traits[1].id=='gadget_innate_max_wounds_increase' then return {curio=true,wounds=true,status='god',matched_index=1} end
 if item.fixture_grade=='strict' then return {curio=item.item_type=='GADGET',status='god',matched_index=1} end
 if item.fixture_grade=='ordinary_weapon' then return {status='not_god',below_count=3,lowest_value=.3,rating=.5,spread_ok=false,tied_count=0} end
 if item.fixture_grade=='ordinary' then return {curio=true,status='god_alt',matched_index=3} end
end}
function get_mod(name)
 if name=='BetterInventory' then return mod elseif name=='DMF' then return dmf elseif name=='god_stat_checker' then return checker end
end
local now=100;local server=1797240100000;local epoch_generation=1
Application={time_since_launch=function()return now end,user_setting=function(group,name,key)
 assert(group=='mods_settings' and name=='BetterInventory');if which=='G_unavailable' and key=='_automatic_curio_rotation_history' then error('fixture storage unavailable') end;return copy(disk[key])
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
local HEALTH='gadget_innate_health_increase';local TOUGH='gadget_innate_toughness_increase';local STAMINA='gadget_stamina_increase';local WOUNDS='gadget_innate_max_wounds_increase'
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
for _,t in ipairs({TOUGH,STAMINA,WOUNDS}) do registry[t]={name=t,item_type='TRAIT',trait=t} end
registry.fixture_perk={name='fixture_perk',item_type='PERK',perk='fixture_perk'}
local cache={get_cached=function()return registry end,get_version=function()return 7 end}
local profiles,characters,chars={},{},{}
for i=1,8 do local id='fixture_char_'..i
 profiles[i]={character_id=id,name=id,current_level=30,archetype={name='veteran',breed='human'},loadout_item_ids={},loadout={}}
 characters[i]={id=id,inventory={}};chars[id]={profile_presets={},favorite_items={},loadout_vault={entries={}}}
end
local owner=profiles[1].character_id;local other=profiles[2].character_id
local mixed=which:match('^A2_') or which:match('^G_') or which:match('^E1_graph')
if mixed then
 for i,p in ipairs(profiles) do
  if i%3==2 then p.archetype={name='zealot',breed='human'} elseif i%3==0 then p.archetype={name='ogryn',breed='ogryn'} end
 end
 registry[MASTER].archetypes=nil;registry[MASTER].breeds=nil
 registry[W2].archetypes={'veteran','zealot'}
end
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
local purchase_gear_blocked=which=='B1_hub_purchase_gear_retry';local purchase_gear_failed_reads=0
backend.interfaces.gear={fetch_by_id=function(_,who,id)
 assert(who==account)
 if purchase_gear_blocked and id=='fixture_acquired_1' then purchase_gear_failed_reads=purchase_gear_failed_reads+1;return Promise.rejected('fixture_gear_read_failed') end
 return Promise.resolved(copy(live_gear[id]))
end}
Managers={backend=backend,data_service=ds,save={save_data_account_id=function()return saved end,data=function()return copy(saves)end,character_data=function(_,id)assert(chars[id]);return chars[id]end,queue_save=function()end}}
local saved_fixture=copy(saves)
Managers.save._state='idle';Managers.save._save_file_name='fixture_synthetic'
function Managers.save:save(callback) saved_fixture=copy(saves);callback(true) end
mock_module('scripts/managers/save/utilities/save',{auto_load=function(name,cb)assert(name=='fixture_synthetic');cb({done=true,data=copy(saved_fixture)})end})
if not Promise.delay then Promise.delay=function()return Promise.new()end end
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
mock_module('scripts/settings/archetype/archetype_settings',{archetype_names_array={'veteran','zealot','ogryn'}})
local stat_defs,stat_rows={},{};for i=1,5 do local key='fixture_stat_'..i;stat_defs[key]={display_name=key};stat_rows[i]={name=key,value=.5} end
mock_module('scripts/settings/equipment/weapon_templates/weapon_templates',{lasgun_p1_m1={base_stats=stat_defs},lasgun_p1_m2={base_stats=stat_defs},lasgun_p1_m3={base_stats=stat_defs}})
Localize=function(k)return k end
GameParameters={}
math.ilerp=function(a,b,x)return (x-a)/(b-a)end
-- Native Mastery, crafting settings and UI weapon pattern tables are not mocked.
-- The synthetic buff port models the relevant native gadget template values.
mock_module('scripts/settings/buff/buff_templates',{
 [HEALTH]={lerped_stat_buffs={max_health_modifier={min=.05,max=.25}},localization_info={max_health_modifier='percentage'}},
 [TOUGH]={lerped_stat_buffs={toughness_bonus={min=.05,max=.2}},localization_info={toughness_bonus='percentage'}},
 [STAMINA]={class_name='stepped_range_buff',stat_buffs={stamina_modifier={1,2,3}}},
 [WOUNDS]={stat_buffs={extra_max_amount_of_wounds=1}},
})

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
settings_data.automatic_curio_buy_wounds=which:find('wounds',1,true)~=nil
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
if which:find('capped',1,true) or which:find('C1_',1,true) or which:find('B1_',1,true) or which:match('^G_') then track_state.state.xpTracked=XPcurve[20];track_state.state.rewarded=19;for i,t in ipairs(tiers)do local rs={};for k in pairs(t.rewards)do rs[#rs+1]=k end;if #rs>0 then track_state.claims[tostring(i-1)]=rs end end end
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
function tracks:get_masteries_tracks()
 local defs={copy(definition_track)}
 if which=='D1_disjoint' then
  local t=copy(definition_track);t.id='second_track';t.data.pattern='autogun_p1';defs[2]=t
 end
 return Promise.resolved(defs)
end
function tracks:get_track(id)if id=='second_track' then return Promise.rejected('unavailable_old_track') end;assert(id==track_id);return Promise.resolved(copy(definition_track))end
function tracks:get_track_state(id,acct)
 assert(acct==account);track_reads=track_reads+1
 if which=='D2_hub_unknown_points' then return Promise.rejected('fixture_track_unavailable') end
 if id=='second_track' then return Promise.rejected('unavailable_old_track') end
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
  if which=='D2_sticker' then sticker[trait_ids[2]][rank]='seen' elseif which~='D2_hub_no_readback' then sticker[name][rank]='seen' end
  if which=='D2_hub_ack_lost' then return false,{code='fixture_lost_blessing_ack'} end
  blessing_acks=blessing_acks+1;return true,{id=name,rarity=rank}
 end)
end}
ds.mastery=MasteryService.new(backend.interfaces)
ds.crafting=CraftingService.new(backend.interfaces)
-- Actual native cached sticker service uses an external backend cache; supply the current server mirror.
ds.crafting._trait_sticker_book_cache={cached_data_by_key=function(_,cat)assert(cat==CATEGORY);return copy(sticker)end,reset=function()end,get_data=function(_,cat,fn)return fn()end}
function ds.gear:on_gear_deleted(id)assert(not live_gear[id],'native gear still present')end
local extract_readback_blocked=which=='C3_hub_affirmative_ack_retry'
local extract_failed_reads=0
function backend.interfaces.gear:fetch()
 local rows=disk._betterinventory_cleanup_receipts_next28;local r=rows and rows.fixture_surplus
 if extract_readback_blocked and r and r.status=='EXTRACT_ACKNOWLEDGED' then extract_failed_reads=extract_failed_reads+1;return Promise.rejected('fixture_extract_gear_read_failed') end
 return Promise.resolved(copy(live_gear))
end
function backend.interfaces.crafting:extract_weapon_mastery(id,ids)
 assert(id==track_id and #ids==1 and ids[1]=='fixture_surplus','illegal donor');assert(live_gear[ids[1]]);assert(F.discard_owner()=='owned_hub64' and G.is_owned_call(),'native extraction without hub owner')
 local r=disk._betterinventory_cleanup_receipts_next28;assert(r and r[ids[1]] and r[ids[1]].status=='EXTRACT_PENDING','extraction not durable')
 if mixed then
  local proof=disk._betterinventory_migration32.fixture_surplus;assert(proof.owner==owner and proof.new=='fixture_keeper' and proof.local_save_started38)
 end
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
local wallet_read_while_ack=0;local wallet_invalidations=0;local wallet_wrong_owner=false;local wallet_unavailable=false;local wallet_after_ack_read=false;local sale_character_reads=0;local external_credit=false;local context_changed=false
local function receipt_ack()
 local r=disk._betterinventory_cleanup_receipts_next28
 return r and r.fixture_surplus and r.fixture_surplus.status=='SELL_ACKNOWLEDGED'
end
local purchase_wallet_reads, purchase_character_reads=0,0
local purchase_wallet_mode='ok'
local function purchase_receipt()
 local decoded,root=S.rotation_decode105(disk[key]);local e=decoded and root.accounts[account]
 for _,r in pairs(e and e.offer_receipts or {}) do if r.offer_id==(which=='G_seed' and 'fixture_catalogue_1' or 'fixture_offer_new') then return r end end
end
local function purchase_ack()
 local r=purchase_receipt();return r and (r.status=='PURCHASE_ACK_UNCONFIRMED' or r.status=='PURCHASE_UNCONFIRMED') and r.native_transaction_id~=nil
end
local function wallet_result()local row=copy(wallet);return {wallets={row},by_type=function(_,t)if t==row.balance.type then return row end end}end
function service:combined_wallets()return Promise.resolved(wallet_result())end
function service:account_wallets(skip)
 if purchase_ack() then
  assert(skip==true,'purchase wallet read must be fresh');purchase_wallet_reads=purchase_wallet_reads+1
  if purchase_wallet_mode=='unavailable' then return Promise.rejected('fixture_purchase_wallet_unavailable') end
  local row=copy(wallet)
  if purchase_wallet_mode=='wrong_owner' then row.owner='different_native_account' end
  if purchase_wallet_mode=='duplicate' then return Promise.resolved({row,copy(row)}) end
  return Promise.resolved({row})
 end
 if receipt_ack() then
  assert(skip==true,'expected native raw account wallet read');wallet_read_while_ack=wallet_read_while_ack+1
  if wallet_unavailable then return Promise.rejected('fixture_wallet_read_failed') end
  if which=='C1_hub_concurrent_credit' and not external_credit then external_credit=true;wallet.balance.amount=wallet.balance.amount+40;wallet.lastTransactionId=wallet.lastTransactionId+1 end
  local row=copy(wallet);if wallet_wrong_owner then row.owner='different_native_account' end
  wallet_after_ack_read=true;return Promise.resolved({row})
 end
 local row=copy(wallet);if which=='B1_hub_wrong_owner_before_entry' then row.owner='different_native_account' end;return Promise.resolved({row})
end
function service:invalidate_wallets_cache()wallet_invalidations=wallet_invalidations+1 end
function service:_decorate_wallets(rows)return {wallets=rows,by_type=function(_,t)for _,w in ipairs(rows)do if w.balance.type==t then return w end end end}end
backend.interfaces.wallet={character_wallets=function(_,id)
 if purchase_ack() then assert(id==owner);purchase_character_reads=purchase_character_reads+1;if purchase_wallet_mode=='duplicate_scope' then return Promise.resolved({{owner=id,balance={type='credits',amount=20},lastTransactionId=1}}) end end
 if receipt_ack() then
  assert(id==owner);sale_character_reads=sale_character_reads+1
  if which=='C1_hub_duplicate_currency_scope' then return Promise.resolved({{owner=id,balance={type='credits',amount=20},lastTransactionId=1}}) end
  if which=='C1_hub_sale_context_change' and not context_changed then context_changed=true;backend._initialize_promise={};wallet_unavailable=true end
 end
 return Promise.resolved({})
end}
local lost_decoration=false
function ds.gear:on_gear_created(id,g)assert(live_gear[id],'native authoritative gear missing');if lost_decoration then error('synthetic lost native gear decoration') end end
function ds.crafting:on_gear_created(id,g)assert(live_gear[id])end
local master=(which:find('curio',1,true) or which=='E2_handoff') and MASTER or W1
if which=='G_seed' then master=W3 end
local slots=master==MASTER and {'slot_attachment_1','slot_attachment_2','slot_attachment_3'} or {'slot_primary'}
local storefronts,markfronts={},{}
local offer_key119=which=='G_seed' and 'fixture_catalogue_1' or 'fixture_offer_new'
local new_offer
local offer_overrides=which:find('replacement',1,true) and {baseItemLevel=320} or {}
if which=='G_seed' then offer_overrides.baseItemLevel=260 end
if which:match('^G_') or which:match('^B1_') and which~='B1_no_stats' then offer_overrides.base_stats=copy(stat_rows) end
if which:find('wounds',1,true) then offer_overrides.traits={{id=WOUNDS,value=1}} end
for _,profile in ipairs(profiles) do
 local front={account_id=account,character_id=profile.character_id,wallet_owner=account,data={name='credits_store_'..profile.archetype.name,catalog={id='fixture_catalog',validTo=boundary},currentRotationEnd=boundary,personal={}},_on_interaction=function(_,op)assert(op=='purchase')end}
 if (which:find('B1_',1,true) or which:find('B2_',1,true) or which:match('^G_') or which=='E2_handoff') and profile.character_id==owner then
  new_offer=Offer.new(front,{offerId=offer_key119,state='active',sku={category='item_instance'},description={id=master,gearId='fixture_preview',gear_id='fixture_preview',overrides=copy(offer_overrides)},price={id='fixture_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
  front.data.personal={new_offer}
 end
 storefronts[profile.character_id]=front
 markfronts[profile.character_id]={account_id=account,character_id=profile.character_id,wallet_owner=account,data={name='marks_store_'..profile.archetype.name,catalog={id='fixture_mark_catalog',validTo=boundary},currentRotationEnd=boundary,personal={},public_filtered={}}}
end
if mixed then
 for j=1,(which:match('^G_') and 264 or 265) do
  local front=storefronts[profiles[1+(j-1)%8].character_id]
  local data=front.data.personal
  local m=SKIN;local fields={}
  if which:match('^G_') and which~='G_seed' then
   if j==9 then m=MASTER;fields={traits={{id=TRAIT,value=1}}} end
   if j==1 or j==2 then m=j==1 and W3 or W2;fields={base_stats=copy(stat_rows)} end
  end
  data[#data+1]=Offer.new(front,{offerId=(which=='G_seed' and 'seed_cosmetic_' or 'fixture_catalogue_')..j,state='active',sku={category='item_instance'},description={id=m,gearId='preview_'..j,gear_id='preview_'..j,overrides=fields},price={id='p'..j,validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
 end
end
local storefront_reads=0;local owner_reads=0
backend.interfaces.store={get_veteran_credits_store=function(_,t,id)storefront_reads=storefront_reads+1;assert(storefronts[id]);if id==owner then owner_reads=owner_reads+1;if which=='B1_hub_changed_quote' then new_offer.price.amount.amount=owner_reads%2==0 and 120 or 100 end end;return Promise.resolved(storefronts[id])end,get_veteran_marks_store=function(_,t,id)storefront_reads=storefront_reads+1;assert(markfronts[id]);return Promise.resolved(markfronts[id])end}
for _,arch in ipairs({'zealot','ogryn'}) do
 for _,shop in ipairs({'credits','marks'}) do
  backend.interfaces.store['get_'..arch..'_'..shop..'_store']=backend.interfaces.store['get_veteran_'..shop..'_store']
 end
end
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
 local dt=tonumber(arg[5]) or .05
 now=now+dt
 if fixture_transport120 then fixture_transport120(now) end
 mod.background_begin75()
 for i=#delayed_native,1,-1 do local q=delayed_native[i];if now>=q.due then table.remove(delayed_native,i);native_pending=native_pending-1;local ok,result=q.action();if ok then q.promise:resolve(result)else q.promise:reject(result)end end end
 for i=#queued,1,-1 do local q=queued[i];if now>=q.due then table.remove(queued,i);if q.delete_id then delete_acks=delete_acks+1;assert(live_gear[q.delete_id]);live_gear[q.delete_id]=nil;wallet.balance.amount=wallet.balance.amount+25;if which=='C2_hub_sale_ack_lost' then delete_acks=delete_acks-1;q.promise:reject({code='fixture_lost_sale_ack'}) else q.promise:resolve({{op='delete',gearId=q.delete_id,requestId='fixture_sale',rewards={{type='credits',amount=25}}}}) end else assert(wallet.balance.amount>=100);wallet.balance.amount=wallet.balance.amount-100;wallet.lastTransactionId=wallet.lastTransactionId+1;native_ack=native_ack+1;local id=which=='G_seed' and 'fixture_target3' or 'fixture_acquired_'..native_ack;local raw=gear(id,master,owner,slots,copy(offer_overrides));live_gear[id]=copy(raw);local result=copy(raw);result.gearId=id;if which=='B1_hub_purchase_ack_lost' then q.promise:reject({code='fixture_lost_purchase_ack'}) else q.promise:resolve({body={transaction_id='fixture_tx_'..native_ack,amount={type='credits',amount=100},items={result}}}) end end end end
 Promise.update(dt,now);G.poll_manual108();G.update_claims63(dt);A.recover_purchase68(mod,G.claim_busy63());mod.background_pump75();A.update(mod,dt,false);Promise.update(dt,now)
end
local cases={}
local lifecycle=mod:io_dofile(pfx..'godroll_lifecycle')
local store119=mod:io_dofile(pfx..'curio_store')
local after119={owned=0,grade=0}
local original_run=lifecycle.run
lifecycle.run=function(m,token,store,expected,complete)
 if which:match('^B1_') and expected and expected[1] then
  local rec=expected[1]
  assert(#expected==1 and rec.character_id==owner and rec.weapon_template=='lasgun_p1_m1' and #rec.gear_ids==1)
  assert(rec.gear_ids[1]=='fixture_acquired_1' and live_gear[rec.gear_ids[1]].characterId==owner)
  assert(purchase_receipt().gear_ids[1]==rec.gear_ids[1])
  after119.expected=true
  print('EXPECTED119|uuid='..rec.gear_ids[1]..'|template='..rec.weapon_template..'|family='..tostring(rec.weapon_family))
 end
 return original_run(m,token,store,expected,complete)
end
local original_grade=store119.godroll_inventory_grade98
store119.godroll_inventory_grade98=function(item,...)
 local v,p,why=original_grade(item,...)
 if rawget(item,'__gear_id')=='fixture_acquired_1' and purchase_receipt() and purchase_receipt().status=='PURCHASE_SETTLED' then
  after119.grade=after119.grade+1;after119.reason=why;after119.power=p
  if after119.grade==1 then print('EXACT_UUID|grade='..tostring(v and v.status)..'|power='..tostring(p)..'|reason='..tostring(why)) end
 end
 return v,p,why
end
local owned119=lifecycle.cleanup_owned55
lifecycle.cleanup_owned55=function(...)
 local post=purchase_receipt() and purchase_receipt().status=='PURCHASE_SETTLED' and after119.grade>0
 local p=owned119(...)
 if post then p:next(function(row)
  print('POST_OWNED119|'..tostring(row.reason))
  if row.reason~='OWNED104_POINTS_TURN' then after119.owned=after119.owned+1 end
 end) end
 return p
end

local function run_purchase(mode,expected,restore)
 if which:find('replacement',1,true) then
  live_gear.existing=gear('existing',master,owner,slots,{base_stats=copy(stat_rows)})
  chars[owner].profile_presets={preset={loadout_item_ids={slot_primary='existing'}}}
 end
 purchase_wallet_mode=mode
 disk=copy(settings_data)
 assert(A.begin_morningstar_pass(mod),'hub did not arm')
 for i=1,2400 do pump() end
 equal(native_entries,1,'hub scheduler entry');equal(wallet.balance.amount,900);assert(live_gear.fixture_acquired_1)
 local r=assert(purchase_receipt(),'missing durable purchase receipt')
 print('PURCHASE_RECOVERY118|status='..r.status..'|reason='..tostring(r.reason)..'|account_reads='..purchase_wallet_reads..'|character_reads='..purchase_character_reads..'|balance='..wallet.balance.amount)
 if expected=='settled' then
  equal(r.status,'PURCHASE_SETTLED');assert(purchase_wallet_reads>0,'no production fresh purchase wallet read while durable ACK exists');assert(purchase_character_reads>0,'no fresh character wallet read')
 elseif expected=='lost_ack' then
  assert(r.status~='PURCHASE_SETTLED' and not r.native_transaction_id,'ambiguous entry falsely settled')
 else
  assert(r.status~='PURCHASE_SETTLED' and r.native_transaction_id,'unqualified wallet lost durable ACK');assert(purchase_wallet_reads>0,'no purchase wallet read attempted')
 end
 if restore then
  purchase_wallet_mode='ok'
  for i=1,2400 do pump() end
  equal(native_entries,1,'purchase replayed');equal(wallet.balance.amount,900);r=assert(purchase_receipt());print('PURCHASE_RECOVERY118|retry_status='..r.status..'|reason='..tostring(r.reason)..'|account_reads='..purchase_wallet_reads..'|character_reads='..purchase_character_reads)
  equal(r.status,'PURCHASE_SETTLED','wallet recovery must settle exact ACK');assert(purchase_character_reads>0)
 end
 if which:find('replacement',1,true) then assert(live_gear.existing,'protected old keeper destroyed') end
 equal(delete_calls,0);equal(extract_calls,0);equal(native_pending,0);equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false)
end
local function wait_hub()
 disk=copy(settings_data);assert(A.begin_morningstar_pass(mod),'hub did not arm');for i=1,2400 do pump() end
 equal(native_pending,0);assert(native_peak<=1);equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false)
end
local function sale_setup(curio,protection)
 if curio then
  for i=1,3 do local id='fixture_curio_keeper_'..i;live_gear[id]=gear(id,MASTER,owner,slots,{traits={{id=TRAIT,value=1}},perks={{id='fixture_perk',rarity=1}}})end
  -- Wounds is a native constant and a protected strict grade, not a fictional ordinary Wounds.
  for i=1,4 do local id='fixture_wounds_keeper_'..i;live_gear[id]=gear(id,MASTER,owner,slots,{traits={{id=WOUNDS,value=1}},perks={{id='fixture_perk',rarity=1}}})end
  live_gear.fixture_surplus=gear('fixture_surplus',MASTER,owner,slots,{traits={{id=TRAIT,value=.5}},fixture_grade='ordinary',perks={{id='fixture_perk',rarity=1}}})
 else
  live_gear.fixture_keeper=gear('fixture_keeper',W1,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260})
  live_gear.fixture_surplus=gear('fixture_surplus',W1,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=140,fixture_grade='ordinary_weapon'})
 end
 if protection=='lock' then live_gear.fixture_surplus.locked=true end
 if protection=='favorite' then chars[owner].favorite_items.fixture_surplus=true end
 if protection=='vault' then chars[other].loadout_vault.entries.backup={slots={slot_primary='fixture_surplus'}} end
 if protection=='saved' then chars[other].profile_presets.preset={loadout_item_ids={slot_attachment_1='fixture_surplus'}} end
end
local function setup_old_rows(mode,n)
 local rows={}
 for i=1,n do
  local oid='fixture_old_'..i;local fp='FP7_01234567_89abcdef';local who=other
  local r={character_id=who,offer_id=oid,store='credit',store_catalogue='personal',rotation=boundary,
   status='PURCHASE_PENDING',gear_ids={},offer_fingerprint=fp,policy_version='HOTFIX146_DURABLE_FAST_PURCHASE_06',
   purchase_kind68=mode=='curio' and 'curio' or 'godroll',source_master68=mode=='curio' and MASTER or W1,
   source_template68=mode=='curio' and nil or 'lasgun_p1_m1',updated_at_ms=1797240000000,
   intent='INTENT146_'..fp..'_1797240000000',reason='POST_WILL_DISPATCH'}
  if mode=='valid' then r.save_account68=saved elseif mode=='contradictory' then r.save_account68='different_save' end
  if mode=='curio' then r.source_template68=nil end
  rows[who..'|credit|R'..boundary..'|'..oid]=r
 end
 settings_data[key]={schema_version=4,accounts={[account]={offer_receipts=copy(rows)}}};disk=copy(settings_data)
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(rows,entry.offer_receipts));assert(S.rotation_persisted105(mod,root))
 return copy(rows)
end
local function history(n,mode)
 local rows=setup_old_rows('curio',n)
 for k,r in pairs(rows) do
  if mode~='unbound' then
   r.save_account68=saved;r.dispatch105='ENTERED';r.attempt105='1797240000000_'..r.offer_id:match('(%d+)$');r.intent='I105_'..r.offer_fingerprint..'_'..r.attempt105
   local overlap=mode=='overlap'
   r.wallet112={version=1,owner=overlap and account or other,scope=overlap and 'account' or other,currency='credits',quote=100,sequence=4,transaction='fixture_old_transaction'}
  end
 end
 settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
 return rows
end
local function unchanged(rows)
 local e,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.rotation_persisted105(mod,root))
 for k,r in pairs(rows) do assert(S.same105(r,e.offer_receipts[k]),'changed prior row') end
end
local function mixed_setup()
 local cs={'slot_attachment_1','slot_attachment_2','slot_attachment_3'}
 local function weapon(id,m,c,b)
  live_gear[id]=gear(id,m,c,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=b})
 end
 weapon('fixture_keeper',W1,owner,320)
 weapon('fixture_surplus',W1,owner,140)
 weapon('fixture_target2',W2,owner,260)
 weapon('fixture_target3',W3,owner,260)
 weapon('fixture_shared',W2,nil,260)
 characters[2].inventory={slot_primary='fixture_shared',slot_attachment_1='c_fixed'}
 profiles[2].loadout_item_ids=copy(characters[2].inventory)
 for _,v in ipairs({{'c_fixed',TRAIT},{'c_free',TRAIT},{'c_tough',TOUGH},{'c_wounds',WOUNDS},{'c_stamina',STAMINA}}) do
  live_gear[v[1]]=gear(v[1],MASTER,nil,cs,{traits={{id=v[2],value=1}},perks={{id='fixture_perk',rarity=1}}})
 end
 live_gear.c_ordinary=gear('c_ordinary',MASTER,nil,cs,{fixture_grade='ordinary',traits={{id=TOUGH,value=.5}},perks={{id='fixture_perk',rarity=1}}})
 live_gear.skin=gear('skin',SKIN,nil,{'slot_primary'})
end
local function composite(mode)
 mixed_setup()
 local family123=mode=='unbound_different123' or mode=='unbound_same123'
 local rows=history(family123 and 11 or 2,mode:match('^unbound_') and 'unbound' or mode)
 if family123 then
  local master123='content/items/weapons/player/ranged/autogun_p1_m1'
  registry[master123]=definition(master123,'WEAPON_RANGED',{'slot_primary'},
    {parent_pattern='autogun_p1',weapon_template='autogun_p1_m1',trait_category='bespoke_autogun_p1',fixture_grade='strict'})
  for _,row in pairs(rows) do
   local i=tonumber(row.offer_id:match('(%d+)$'))
   if i<=4 then
    local same=mode=='unbound_same123' and i==1
    row.purchase_kind68='godroll';row.source_master68=same and W1 or master123
    row.source_template68=same and 'lasgun_p1_m1' or 'autogun_p1_m1';row.target_template68=row.source_template68
   end
  end
  settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
  unchanged(rows)
 end
 if mode=='unbound_overlap' or mode=='unbound_unknown' then
  local row=rows[next(rows)]
  if mode=='unbound_overlap' then row.purchase_kind68='godroll';row.source_master68=W1;row.source_template68='lasgun_p1_m1'
  else row.unrecognized_future_field=true end
  settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
 end
 local impact=false
 local l=mod:io_dofile(pfx..'mastery_global146')
 local fn=l.owned_priority60
 local selected=0
 l.owned_priority60=function(plan,state,...)
  local e,t,w,q=fn(plan,state,...)
  if plan.proof119 and e and e.gear_id=='fixture_surplus' then
   selected=selected+1
   local g=plan.proof119
   if mode=='extra' then assert(next(g.unresolved)) end
   assert(g.work<=48000)
   local count=0
   for _,solution in pairs(g.components) do
    assert(solution.confirmed_max<=solution.possible_max and solution.target_min_at_max<=solution.target_max)
    for id,who in pairs(solution.confirmed_witness119) do assert(g.bound[id]==who) end
    count=count+1
   end
   assert(count>=4)
   assert(g.bound.c_ordinary and g.nodes.c_ordinary.grades[g.bound.c_ordinary].strict==false)
   assert(g==state.proof119 and g.weapons.fixture_shared==other and state.by_id.fixture_shared.shared119)
   assert(g.bound.c_fixed==other and (g.bound.c_free or mode=='extra') and g.bound.c_wounds and g.bound.c_tough and g.bound.c_stamina)
   assert(g.nodes.c_free.edges[owner] and g.nodes.c_free.edges[other] and g.bound.fixture_keeper==owner)
   assert(g.nested[other][HEALTH].strict>=1 and not g.profiles[other].wounds)
   assert(state.canonical_ids60.fixture_keeper and state.canonical_ids60.fixture_shared and not state.canonical_ids60.fixture_surplus)
   assert(t==1 and q.keeper61.gear_id=='fixture_keeper')
   print('PRIORITY119|wave='..plan.current_stage..'|tier='..t..'|selection='..selected..'|solver_steps='..g.work..'|nested_fixed='..g.nested[other][HEALTH].strict)
  end
  return e,t,w,q
 end
 local refresh=mod.refresh_disposal111
 mod.refresh_disposal111=function(...)
  if selected>0 and mode=='generation' then G.invalidate_mastery_snapshot67();impact=true end
  if selected>0 and not impact then
   if mode=='stale' then characters[2].inventory.slot_primary=nil;profiles[2].loadout_item_ids.slot_primary=nil;impact=true
   elseif mode=='cosmetic' then live_gear.skin.masterDataInstance.overrides={rarity=4};impact=true
   end
  end
  return refresh(...)
 end
 if mode=='cap' or mode=='family' then
  local get=tracks.get_track
  tracks.get_track=function(self,id)
   return get(self,id):next(function(d)
    if selected>=2 then
     if mode=='cap' then d.tiers[5].rewards.expertise_point.data.expertise_cap=12 else d.data.pattern='other_family' end
     impact=true
    end
    return d
   end)
  end
 end
 if mode=='budget' then
  for i=1,129 do local id='extra_'..i;live_gear[id]=gear(id,W1,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260}) end
 elseif mode=='extra' then
  for i=1,129 do local id='extra_'..i;live_gear[id]=gear(id,MASTER,nil,{'slot_attachment_1'},{traits={{id=TRAIT,value=1}}}) end
 elseif mode=='unknown' then live_gear.opaque=gear('opaque','unregistered',nil,{'slot_primary','slot_weapon_skin'})
 elseif mode=='competing' then characters[2].inventory.slot_primary=nil;profiles[2].loadout_item_ids.slot_primary=nil
 elseif mode=='linked' then
  local r=rows[next(rows)];r.purchase_kind68='godroll';r.source_master68=W1;r.source_template68='lasgun_p1_m1';r.old_keeper38='fixture_surplus'
  settings_data[key].accounts[account].offer_receipts=copy(rows)
 elseif mode=='protected' or mode=='unbound_protected' then chars[other].profile_presets.p={loadout_item_ids={slot_primary='fixture_surplus'}}
 elseif mode=='mk' then settings_data._betterinventory_mk36_intents={fixture_surplus={owner=owner,account=saved,source='lasgun_p1_m1',target='lasgun_p1_m2',target_master=W2,source_master=W1,pattern=PATTERN,status='INTENT',generation38=1,strict=true}}
 end
 local observation=assert(L.receipt_observation84(mod));assert(observation.count==(family123 and 11 or 2) and observation.unbound==observation.count)
 wait_hub()
 local perf=mod._bi_performance74
 print('PERF119|rows='..tostring(perf.response_rows75)..'|resumes='..tostring(perf.response_resume75)..'|peak='..tostring(perf.response_peak75)..'|max_ms='..tostring(perf.standalone_max_ms75)..'|impact='..tostring(impact))
 assert(perf.response_peak75<=12 and perf.response_rows75>0 and perf.response_rows75<=16*perf.response_resume75)
 assert(table.concat(events,'\n'):find('offers=265',1,true))
 if mode~='typed' and mode~='cosmetic' and mode~='extra' and mode~='unbound_positive' and mode~='unbound_different123' then
  if mode=='stale' or mode=='generation' or mode=='family' or mode=='cap' then assert(impact) end
  equal(extract_calls,0);equal(native_entries,0);equal(delete_calls,0);equal(track_state.state.xpTracked,0)
  assert(live_gear.fixture_keeper and live_gear.fixture_surplus and live_gear.fixture_shared and live_gear.c_fixed)
  if mode=='budget' then assert(table.concat(events,'\n'):find('COMPONENT_BUDGET119',1,true)) end
  if mode=='mk' then
   local r,known=S.mk_intent36(mod,'fixture_surplus')
   assert(known and r and r.status=='INTENT' and r.source_master==W1 and r.target_master==W2)
   assert(table.equals(r,disk._betterinventory_mk36_intents.fixture_surplus))
  end
  unchanged(rows);print('NEGATIVE119|cause='..mode..'|writes=0|unchanged=true');return
 end
 print('MIXED_RESULT|calls='..extract_calls..'|ack='..xp_acks..'|wallet='..wallet.balance.amount..'|xp='..track_state.state.xpTracked..'|stores='..storefront_reads)
 unchanged(rows);equal(delete_calls,0);equal(native_entries,0);assert(live_gear.fixture_keeper and live_gear.fixture_shared and not live_gear.fixture_shared.characterId)
 equal(wallet.balance.amount,1000);equal(extract_calls,1,'composite entries');equal(xp_acks,1);equal(track_state.state.xpTracked,2130);assert(selected>=2 and not next(disk._betterinventory_migration32 or {}))
 if mode=='cosmetic' then assert(impact) end
 assert(track_state.state.rewarded==4 and table.find(track_state.claims['4'],'expertise_point'))
 assert(table.concat(events,'\n'):find('COMPOSITE_XP_SETTLED119',1,true))
 assert(not live_gear.fixture_surplus and not next(disk._betterinventory_cleanup_receipts_next28 or {}))
end
cases.A2_mixed=function()composite('typed')end
local function handoff()
 run_purchase('ok','settled')
 assert(after119.expected and purchase_receipt().native_transaction_id=='fixture_tx_1')
 if which=='B1_replacement_next' then assert(chars[owner].profile_presets.preset.loadout_item_ids.slot_primary=='existing') end
 print('HANDOFF|grades='..after119.grade..'|owned='..after119.owned)
 if which=='B1_no_stats' then
  equal(after119.reason,'NATIVE_INSTANCE_FIVE_STATS_UNKNOWN98')
  assert(table.concat(events,'\n'):find('GEAR_READBACK_PENDING',1,true))
 else
  assert(after119.power==(which=='B1_missing_next' and 300 or 400) and after119.owned>0,'missing owned continuation')
  assert(not table.concat(events,'\n'):find('GEAR_READBACK_PENDING',1,true))
 end
end
cases.B1_missing_next=handoff
cases.B1_replacement_next=handoff
cases.B1_no_stats=handoff
local function claimant(mode,legacy)
 local rows=history(2,legacy and 'unbound' or 'typed')
 track_state.state.rewarded=1;track_state.state.xpTracked=XPcurve[2]
 local data=await(G.read_claim63(ds.mastery,PATTERN))
 local logkey='_betterinventory_earned_claim63'
 local scope=account..':'..saved..':'..BACKEND_ENV
 local function row()
  local root=disk[logkey];return root and root.accounts[scope] and root.accounts[scope][PATTERN]
 end
 local called,fail,retired=0,nil,0
 local get=tracks.get_track_state
 local old=tracks.get_track
 local delayed_read
 tracks.get_track_state=function(self,id,who)
  local p=get(self,id,who)
  if mode=='retire' and id and not delayed_read then delayed_read=Promise.new();return delayed_read end
  if mode=='stale' and id then G.invalidate_mastery_snapshot67() end
  return p
 end
 local separate
 if mode=='disjoint' then
  separate={pattern='autogun_p1',min_xp=XPcurve[2],intent={kind='reward',index=1,reward='mastery_points'}}
  settings_data[logkey]={version=1,accounts={[scope]={autogun_p1=copy(separate)}}};disk=copy(settings_data)
 end
 if mode=='claimed' then track_state.claims['1']={'mastery_points'} end
 if mode=='wrong' then tracks.get_track=function(self,id)return old(self,id):next(function(d)d.data.pattern='other_family';return d end)end end
 if mode=='uncertain' then
  settings_data[logkey]={version=1,accounts={[scope]={[PATTERN]={pattern=PATTERN,min_xp=data.current_xp,intent={kind='reward',index=1,reward='different_reward'}}}}}
  disk=copy(settings_data)
 end
 if mode=='retire' then
  assert(G.offer_earned88(ds.mastery,{[PATTERN]=data}))
  for i=1,80 do pump();if delayed_read then break end end
  assert(delayed_read and row() and not row().intent,'no earned read')
  assert(G.retire_claim_read89('FAMILY_READ_COMPOSITE_RETIRED89'));retired=1
  for i=1,3 do pump() end
  assert(not F.discard_owner());G.invalidate_mastery_snapshot67()
 end
 local p=ds.mastery:claim_levels_by_new_exp(data,0)
 p:next(function(v)called=called+1;assert(v.mastery_id==PATTERN);print('NATIVE_CALLER_RESULT|xp='..v.current_xp..'|tier='..v.claimed_level)end,function(e)fail=e;print('CALLER_FAIL|'..tostring(e.description))end)
 local held=false
 for i=1,200 do
  pump()
  if i==12 and delayed_read then delayed_read:resolve(copy(track_state)) end
  if i==20 then held=p:is_pending() and not F.discard_owner();print('WAITING|held='..tostring(held)..'|owner='..tostring(F.discard_owner())) end
 end
 print('WAITER119|retired='..retired..'|called='..called..'|pending='..tostring(p:is_pending())..'|tiers='..tier_calls..'|rewards='..reward_calls..'|reads='..track_reads)
 unchanged(rows);equal(tier_calls,0)
 if mode=='stale' then
  assert(p:is_pending());for i=1,2190 do pump() end;assert(p:is_pending())
  for i=1,20 do pump() end;assert(p:is_rejected() and fail.description=='CLAIM_CALLER_SETTLEMENT_TIMEOUT')
 end
 if mode=='wrong' or mode=='stale' or mode=='uncertain' then
  equal(reward_calls,0);equal(called,0);assert(row())
 else
  equal(called,1);equal(fail,nil);equal(row(),nil)
  if separate then assert(table.equals(separate,disk[logkey].accounts[scope].autogun_p1)) end
  equal(reward_calls,mode=='claimed' and 0 or 1)
  if mode=='retire' then assert(held and table.concat(events,'\n'):find('NATIVE_READY_ADMISSION89',1,true) and table.concat(events,'\n'):find('DURABLE_OBLIGATION_OR_RETRY_HOLD owner=NONE',1,true)) end
 end
end
cases.D1_disjoint=function()claimant('disjoint')end
cases.D1_waiter=function()claimant('retire')end
cases.D1_already=function()claimant('claimed')end
cases.D1_wrong_family=function()claimant('wrong')end
cases.D1_stale=function()claimant('stale')end
cases.D1_wrong_reward=function()claimant('uncertain')end
for _,v in ipairs({'extra','cosmetic','budget','unknown','competing','linked','stale','generation','family','cap','protected','mk','unbound'}) do
 cases['A2_'..v]=function()composite(v)end
end
local function points(mode)
 local rows=history(2,'typed')
 if mode=='rank' then
  tiers[2].rewards.mastery_points.stats.points=6
  for _,a in pairs(sticker)do a[1]='seen' end
 end
 local costs=backend.interfaces.crafting.traits_mastery_costs
 local reads=0
 backend.interfaces.crafting.traits_mastery_costs=function(self)
  local v=costs(self);reads=reads+1
  if mode=='cost' then v.tierCosts['1']=2 end
  if mode=='rank' then v.tierThresholds={['1']=0,['2']=8,['3']=10,['4']=12} end
  return v
 end
 if mode=='generation' then
  local original=backend.interfaces.crafting.trait_sticker_book
  backend.interfaces.crafting.trait_sticker_book=function(self,cat)
   return original(self,cat):next(function(data)G.invalidate_mastery_snapshot67();return data end)
  end
 end
 wait_hub();unchanged(rows)
 local book=allocation_row()
 local intent=book and book.allocation_intent
 print('PROBE|mode='..mode..'|cost_reads='..reads..'|point_entries='..blessing_calls..'|ack='..blessing_acks..'|intent='..tostring(intent and intent.dispatch108)..'|sticker='..sticker[BLESSING][1])
 assert(reads>0)
 if mode=='rank' then
  local data=ds.mastery:_get_mastery_track_and_state(track_id,copy(track_state))
  equal(NativeMastery.get_available_points(data,data.traits),2)
 end
 if mode=='sticker' then
  equal(sticker[trait_ids[2]][1],'seen')
  equal(blessing_calls,1);equal(blessing_acks,1);equal(sticker[BLESSING][1],'unseen')
  assert(intent and intent.dispatch108=='ENTERED' and intent.id==BLESSING)
 elseif mode=='positive' then
  equal(blessing_calls,1);equal(blessing_acks,1);equal(sticker[BLESSING][1],'seen');assert(not intent)
  local data=ds.mastery:_get_mastery_track_and_state(track_id,copy(track_state));equal(NativeMastery.get_available_points(data,data.traits),0)
 else equal(blessing_calls,0);equal(sticker[BLESSING][1],mode=='rank' and 'seen' or 'unseen');assert(not intent) end
end
for _,v in ipairs({'rank','cost','generation','sticker','positive'}) do cases['D2_'..v]=function()points(v)end end
local function legacy(mode)
 local sale='_betterinventory_cleanup_receipts_next28'
 local mig='_betterinventory_migration32'
 local t4='_automatic_curio_t4_finish36_pending'
 local id='fixture_surplus'
 sale_setup(false)
 if mode=='saved' then
  chars[other].profile_presets.b={loadout_item_ids={slot_primary=id}}
 elseif mode=='current' then
 elseif mode=='rarity' then
  live_gear[id]=nil
  settings_data.automatic_curio_consecrate_transcendent=true
  local q={}
  for i=1,2 do
   local gear_id='fixture_rarity_'..i
   live_gear[gear_id]=gear(gear_id,MASTER,owner,{'slot_attachment_1'},{rarity=5,traits={{id=TRAIT,value=1}}})
   q[gear_id]={character=owner,sequence=i,attempted_rarity=5-i,attempted_master64=MASTER}
  end
  settings_data._automatic_curio_consecration_queue={[account]=q}
 elseif mode=='curio' then
  live_gear[id]=nil
  live_gear.c=gear('c',MASTER,owner,{'slot_attachment_1'},{perks={{id='fixture_perk',rarity=4}}})
  settings_data[t4]={old={character=owner,gear_id='c',index=1,to_tier=4,target_id='fixture_perk'},unknown={character=owner,gear_id='c',index=2,to_tier=4,target_id='fixture_other'}}
 else
  live_gear[id]=nil
  local row={status='SELL_ACKNOWLEDGED',operation='SELL',character_id=owner,request_id='fixture_sale',master58=W1,saved108=saved,account108=account,environment108=BACKEND_ENV}
  if mode=='direct' then row.direct97=true
  elseif mode=='unmarked' then
  else
   local p={owner=owner,old=id,new='fixture_keeper',presets={},favorite=false,vault={},canonical43=true,save_account38=saved,local_save_started38=true}
   if mode=='wrong_save' then p.save_account38='wrong_save' end
   if mode=='missing' then p.new='absent_keeper' end
   if mode=='cross' then chars[other].profile_presets.b={loadout_item_ids={slot_primary=id}} end
   if mode=='pending' then row.status='DELETE_PENDING';row.request_id=nil;row.master58=nil end
   settings_data[mig]={[id]=p}
  end
  settings_data[sale]={[id]=row}
  if mode=='direct' then
   settings_data[sale].uncertain={status='SELL_ACKNOWLEDGED',operation='SELL',direct97=true,character_id=owner,request_id='no_scope',master58=W1}
  end
 end
 local pre=copy(settings_data)
 wait_hub()
 local held=disk[sale] and disk[sale][id]
 print('PROBE|legacy='..mode..'|delete='..delete_calls..'|held='..tostring(held and held.status)..'|migration='..tostring(disk[mig] and disk[mig][id]~=nil))
 equal(extract_calls,0);equal(native_entries,0);assert(live_gear.fixture_keeper)
 if mode=='current' then equal(delete_calls,1);equal(delete_acks,1);equal(wallet.balance.amount,1025);assert(wallet_read_while_ack>0 and sale_character_reads>0 and not held and not live_gear[id])
 else equal(delete_calls,0)
  if mode=='saved' then assert(live_gear[id])
  elseif mode=='rarity' then
   local post=disk._automatic_curio_consecration_queue[account]
   assert(not post.fixture_rarity_1 and table.equals(post.fixture_rarity_2,pre._automatic_curio_consecration_queue[account].fixture_rarity_2))
  elseif mode=='curio' then assert(not disk[t4].old and table.equals(disk[t4].unknown,pre[t4].unknown))
  elseif mode=='migration' or mode=='direct' then
   assert(not held and not (disk[mig] and disk[mig][id]))
   if mode=='direct' then assert(disk[sale].uncertain and table.equals(disk[sale].uncertain,pre[sale].uncertain)) end
  else assert(held and table.equals(held,pre[sale][id]));if pre[mig] then assert(table.equals(disk[mig],pre[mig])) end end
 end
end
for _,v in ipairs({'current','saved','unmarked','direct','migration','wrong_save','pending','missing','cross','curio','rarity'})do cases['C1_legacy_'..v]=function()legacy(v)end end
local function phase_pair(duplicate)
 local rows=history(2,'typed')
 local k=other..'|credit|R'..boundary..'|fixture_old_1'
 local r=rows[k];r.dispatch105='PREPARED';r.reason='LOCAL_PREPARED105'
 if duplicate then
  local q=rows[other..'|credit|R'..boundary..'|fixture_old_2'];r.attempt105=q.attempt105;r.intent=q.intent
 end
 settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why)
 assert(S.rotation_flush105(mod,root))
 print('PROBE|phase='..tostring(A.recovery_phase84())..'|prepared='..tostring(L.receipt_observation84(mod).prepared105))
 wait_hub()
 local e,known,why,_,_,root=S.journal_status42(mod);assert(known,why)
 print('PROBE|prepared='..e.offer_receipts[k].status)
 if duplicate then unchanged(rows);equal(native_entries,0);assert(e.offer_receipts[k].dispatch105=='PREPARED');return end
 equal(e.offer_receipts[k].status,'PURCHASE_NOT_DISPATCHED');equal(e.offer_receipts[k].dispatch105,'NOT_DISPATCHED')
 rows[k]=nil;unchanged(rows);equal(native_entries,0);equal(delete_calls,0);equal(extract_calls,0)
end
cases.E1_phase_pair=function()phase_pair(false)end
cases.E1_phase_conflict=function()phase_pair(true)end
local function manual_click()
 manual_offer=Offer.new(storefronts[owner],{offerId='fixture_manual_offer',state='active',sku={category='item_instance'},description={id=master,gearId='fixture_manual_preview',gear_id='fixture_manual_preview',overrides={}},price={id='fixture_manual_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
 return service:purchase_item(manual_offer)
end
local function with_ordinary()
 for i=1,2 do local id='c_owned_'..i;live_gear[id]=gear(id,MASTER,owner,{'slot_attachment_1','slot_attachment_2','slot_attachment_3'},{traits={{id=TRAIT,value=1}},perks={{id='fixture_perk',rarity=1}}}) end
end
cases.G_seed=function()
 mixed_setup();live_gear.fixture_keeper=nil;live_gear.fixture_surplus=nil;live_gear.fixture_target3=nil;with_ordinary()
 wallet.balance.amount=1100;wallet.lastTransactionId=3;offer_overrides.baseItemLevel=260
 wait_hub()
 equal(native_entries,1);equal(native_ack,1)
 equal(wallet.balance.amount,1000);equal(wallet.lastTransactionId,4)
 assert(purchase_receipt().status=='PURCHASE_SETTLED' and purchase_receipt().gear_ids[1]=='fixture_target3')
 assert(table.equals(live_gear.fixture_target3,gear('fixture_target3',W3,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260})))
 equal(log_reads,0);equal(delete_calls,0);equal(extract_calls,0)
 print('SEED119|uuid=fixture_target3|Mk=3|wallet=1000|sequence=4')
end
local function installation(mode,n)
 mixed_setup();live_gear.fixture_keeper=nil;live_gear.fixture_surplus=nil
 with_ordinary()
 assert(table.equals(live_gear.fixture_target3,gear('fixture_target3',W3,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260})))
 equal(wallet.balance.amount,1000);equal(wallet.lastTransactionId,4)
 local previous=copy(live_gear.fixture_target3)
 local rows
 local fail=mode=='corrupt' or mode=='unavailable'
 if fail then
  settings_data[key]=mode=='corrupt' and 'invalid_record' or nil
 else
  rows=history(n,mode)
 end
 local counts=0
 local component=store119.component119
 store119.component119=function(graph,c,...)
  local out=component(graph,c,...);counts=counts+1
  assert(graph.bound.fixture_shared==other and graph.bound.c_fixed==other and graph.bound.fixture_target3==owner)
  return out
 end
 wait_hub()
 local perf=mod._bi_performance74
 local output=table.concat(events,'\n')
 print('INSTALL119|mode='..mode..'|rows='..n..'|auto='..native_entries..'|components='..counts..'|stores='..storefront_reads..'|work='..tostring(perf.response_rows75)..'|slices='..tostring(perf.response_resume75)..'|peak='..tostring(perf.response_peak75)..'|max_ms='..tostring(perf.standalone_max_ms75))
 assert(table.equals(previous,live_gear.fixture_target3));equal(delete_calls,0);equal(extract_calls,0)
 if rows then unchanged(rows) end
 if mode=='overlap' then
  equal(native_entries,0);assert(output:find('PAID_WALLET_EXPOSURE_UNBOUNDED112',1,true))
 elseif fail then
  equal(native_entries,0)
  local p=manual_click();for i=1,30 do pump() end;assert(p:is_fulfilled());equal(manual_entries,1);equal(native_entries,0);assert(disk[key]==(mode=='corrupt' and 'invalid_record' or nil))
  equal(wallet.balance.amount,900);equal(F.discard_owner(),nil);equal(disk[key],settings_data[key])
 else
  equal(native_entries,1);equal(native_ack,1);equal(wallet.balance.amount,900)
  assert(purchase_receipt().status=='PURCHASE_SETTLED' and purchase_wallet_reads>0 and purchase_character_reads>0)
  assert(live_gear.fixture_acquired_1.masterDataInstance.id==W1)
  assert(output:find('offers=265',1,true) and counts>=4)
  assert(output:find('SHARED_CURIO_COMPETING_QUOTA113',1,true) and output:find('SHARED_STRICT_KEEPER119',1,true))
  assert(output:find('offer=fixture_catalogue_1 status=REJECTED reason=NO_COLLECTION_GAP_OR_REPLACEMENT_GAIN',1,true))
  assert(perf.response_peak75<=12 and perf.response_rows75>0 and perf.response_rows75<=16*perf.response_resume75)
 end
 equal(log_reads,0)
 print('NO_LOG119|reads='..log_reads..'|manual='..manual_entries..'|W3_retained=true')
end
for mode,n in pairs({clean=0,deleted=2,irrelevant=11,overlap=2,corrupt=0,unavailable=0})do cases['G_'..mode]=function()installation(mode,n)end end
cases.P1_package=function()
 mock_module('scripts/utilities/weapon_template_resource_dependencies',{})
 local P=require('scripts/foundation/managers/package/utilities/item_package')
 local M=require('scripts/backend/master_items')
 local id='00000000-0000-4000-8000-000000000119'
 registry[SKIN].resource_dependencies={fixture_pkg=true}
 local instance=assert(M.get_item_instance(gear(id,SKIN,nil,{'slot_weapon_skin'},{}),id))
 local seen={}
 Log.error=function(channel,fmt,key)
  equal(channel,'ItemPackage');equal(fmt,'Unable to find item %s');equal(key,id)
  local n=debug.getinfo(2,'l').currentline;seen[#seen+1]=n;print('EMITTER119|line='..n)
 end
 assert(instance.name==SKIN and instance.__gear_id==id)
 assert(P.compile_item_dependencies(SKIN,registry).fixture_pkg)
 assert(P.compile_item_dependencies(instance,registry).fixture_pkg)
 assert(P.compile_item_dependencies({resource_dependencies={},attachments={child={item={name=SKIN}}}},registry).fixture_pkg)
 local compat=mod:io_dofile(pfx..'profile_spawner_compatibility')
 local source={name=W1,slot_weapon_skin=id,resource_dependencies={}}
 local unresolved,ok=compat.package_view108(source,registry);assert(not ok and unresolved==source)
 ds.gear._cached_gear_list={[id]=gear(id,SKIN,nil,{'slot_weapon_skin'}, {})}
 local shown,known=compat.package_view108(source,registry)
 assert(known and shown~=source and shown.slot_weapon_skin==SKIN and source.slot_weapon_skin==id)
 assert(P.compile_item_dependencies(shown,registry).fixture_pkg)
 ds.gear._backend_gear_promise=Promise.new()
 local pending,valid=compat.package_view108(source,registry);assert(not valid and pending==source)
 equal(#seen,0)
 assert(not P.compile_item_dependencies(id,registry))
 P.compile_item_dependencies({resource_dependencies={},material_override_items={id}},registry)
 P.compile_item_dependencies({resource_dependencies={},attachments={child={item=id}}},registry)
 equal(table.concat(seen,','),'326,498,519');assert(not registry[id]);equal(native_entries,0)
end
cases.E2_handoff=function()
 local Runtime=mod:io_dofile(pfx..'runtime_lifecycle')
 Runtime.configure({Features=F});local grid={_present_grid_layout=function()error('retired')end}
 assert(Runtime.mark_managed_grid(grid))
 local old=account;local old_service=ds.mastery
 local logkey='_betterinventory_earned_claim63'
 local scope=account..':'..saved..':'..BACKEND_ENV
 local function row() local root=disk[logkey];return root and root.accounts[scope] and root.accounts[scope][PATTERN] end
 assert(A.begin_morningstar_pass(mod))
 for i=1,1200 do pump();if native_pending==1 and tier_calls==1 then break end end
 equal(native_pending,1);equal(tier_calls,1)
 local pending=copy(row());assert(pending.intent.kind=='tier')
 local lease=assert(F.discard_owner())
 delayed_native[1].due=now+1.5
 local p=manual_click();for i=1,3 do pump() end;assert(p:is_rejected());equal(manual_entries,0)
 hub_active=false;A.leave_morningstar();Runtime.release_all('mission')
 assert(grid._present_grid_layout==nil)
 for i=1,5 do pump() end
 equal(F.discard_owner(),lease);equal(native_pending,1)
 account='fixture_second_account';backend._initialize_promise={}
 ds.mastery=MasteryService.new(backend.interfaces);ds.store=setmetatable({},StoreService)
 menu_active=true;assert(A.enter_operative_selection(mod))
 for i=1,4 do pump() end
 equal(F.discard_owner(),lease);equal(native_pending,1)
 menu_active=false;A.leave_operative_selection();Runtime.release_all('exit')
 for i=1,40 do pump() end
 print('PROBE|late='..tostring(F.discard_owner())..'|tier='..tier_calls..'|reward='..reward_calls..'|preserved='..tostring(row()~=nil))
 equal(native_pending,0);equal(tier_calls,1);equal(reward_calls,0);equal(native_entries,0);equal(blessing_calls,0)
 assert(row() and table.equals(row(),pending) and not disk[logkey].accounts[account..':'..saved..':'..BACKEND_ENV])
 equal(F.discard_owner(),nil)
 account=old;ds.mastery=old_service;ds.store=service;backend._initialize_promise={};hub_active=true
 assert(A.begin_morningstar_pass(mod));for i=1,2400 do pump() end
 print('PROBE|rebound='..tostring(F.discard_owner())..'|tier='..tier_calls..'|reward='..reward_calls..'|blessing='..blessing_calls..'|shop='..native_entries)
 equal(tier_calls,1);equal(reward_calls,1);equal(row(),nil);equal(blessing_calls,1);equal(native_entries,1);equal(extract_calls,0);equal(delete_calls,0)
 assert(sticker[BLESSING][1]=='seen' and purchase_receipt().status=='PURCHASE_SETTLED')
 local click=manual_click();for i=1,30 do pump() end;assert(click:is_fulfilled())
 equal(manual_entries,1);equal(native_entries,1);equal(F.discard_owner(),nil);equal(wallet.balance.amount,800);equal(G.has_pending(),false)
end


-- Focused OFF120 experiments: external synthetic transport only, production scheduler unchanged.
local function mixed_history123(mode)
 local rows=history(11,'unbound')
 for _,row in pairs(rows) do
  local i=tonumber(row.offer_id:match('(%d+)$'))
  if i%3~=0 then
   row.save_account68=saved
   row.dispatch105='ENTERED'
   row.attempt105='1797240000000_'..i
   row.intent='I105_'..row.offer_fingerprint..'_'..row.attempt105
   row.reason='POST_WILL_DISPATCH'
   if i%2==0 then row.status='PURCHASE_UNCONFIRMED';row.reason='fixture_transport_ambiguous' end
   row.purchase_kind68='godroll';row.source_master68=W1;row.source_template68='lasgun_p1_m1'
   row.target_template68='lasgun_p1_m2'
   row.prospective37=true;row.source_template37=row.source_template68;row.target_template37=row.target_template68
   row.family37='lasgun_p1';row.save_account37=saved;row.acquisition_reason38='missing_mk';row.source_strict38=true
   if i%3==2 then
    row.progression_old61='fixture_historical_gear_'..i;row.progression_pattern61=PATTERN
    row.progression_template61='lasgun_p1_m2';row.progression_wave61='MASTERY_LEVEL_20';row.progression_save61=saved
    if i==2 then
     row.progression_template61='lasgun_p1_m3'
     row.progression_link72={family='lasgun_p1',acquire_template='lasgun_p1_m2',acquire_master=W2,
       acquire_power=300,acquire_rarity=3,old_master=W3,old_power=140,old_rarity=2,
       keeper='fixture_historical_step_2',route77=true,source_template77='lasgun_p1_m1',
       source_master77=W1,source_strict77=true,coverage={'lasgun_p1_m1','lasgun_p1_m2','lasgun_p1_m3'},
       steps={{id='fixture_historical_step_2',source='lasgun_p1_m2',target='lasgun_p1_m3',source_master=W2,target_master=W3,power=300,rarity=3}}}
     assert(S.linked_plan_valid72(row.progression_link72,row.progression_old61,row.progression_template61))
     row.progression_quote72={expected_xp=2000,minimum=3,price=100,currency='credits',policy='RESERVE_STANDARD'}
     row.progression_preparation61={credits=0,plasteel=0,diamantine=0}
     row.progression_wallet_scope72={credits='account',plasteel='account',diamantine='account'}
    end
   end
  end
  if i==1 then
   if mode=='unknown123' then row.unrecognized_future_field=true
   elseif mode=='overlap123' then row.dispatch105=nil;row.attempt105=nil;row.intent='INTENT146_'..row.offer_fingerprint..'_1797240000000';row.status='PURCHASE_ACK_UNCONFIRMED';row.gear_ids={'fixture_historical_acquired'};row.native_transaction_id='fixture_historical_ack'
   elseif mode=='scope123' then row.save_account37='wrong_save'
   elseif mode=='badfamily123' then row.family37='autogun_p1'
   end
  end
 end
 settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.rotation_persisted105(mod,root));unchanged(rows)
 local obs=assert(L.receipt_observation84(mod));print('HISTORY123|count='..obs.count..'|unbound='..obs.unbound);equal(obs.count,11)
 if mode~='overlap123' then equal(obs.unbound,11) end
 return rows
end
local function paced120(mode,scope_case,history_case)
 mixed_setup(); live_gear.fixture_keeper=nil;live_gear.fixture_surplus=nil
 with_ordinary()
 -- Retain the same shared reservations and same positive fixture offer.
 -- 501+ raw rows, a mix of native-shaped cosmetic and character-owned weapons.
 for j=1,(mode=='positive' or mode=='none') and 480 or 380 do local id='fixture_skin_'..j;live_gear[id]=gear(id,SKIN,nil,{'slot_primary'}) end
 for j=1,(mode=='positive' or mode=='none') and 0 or 100 do local id='fixture_owned_'..j;local who=profiles[({1,2,4,5,7,8})[1+(j-1)%6]].character_id
  live_gear[id]=gear(id,j%2==0 and W2 or W3,who,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260})
 end
 for j=1,20 do local id='fixture_curio_'..j;live_gear[id]=gear(id,MASTER,owner,{'slot_attachment_1','slot_attachment_2','slot_attachment_3'},{traits={{id=TOUGH,value=1}},perks={{id='fixture_perk',rarity=1}}}) end
 if mode=='heavy' then
  local remaining_curio,remaining_weapon=21,7
  local front=storefronts[owner]
  for _,p in ipairs(profiles) do
   local offers=storefronts[p.character_id].data.personal
   for j=#offers,1,-1 do
    if offers[j].description.id==SKIN and (remaining_curio>0 or remaining_weapon>0) then
     table.remove(offers,j)
     local is_curio=remaining_curio>0;local n=is_curio and remaining_curio or remaining_weapon
     local m=is_curio and MASTER or W3;local fields=is_curio and {traits={{id=TRAIT,value=1}}} or {base_stats=copy(stat_rows)}
     local id='fixture_heavy_'..(is_curio and 'c' or 'w')..n
     local target=front.data.personal
     target[#target+1]=Offer.new(front,{offerId=id,state='active',sku={category='item_instance'},description={id=m,gearId=id..'_preview',overrides=fields},price={id=id..'_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=2000}}},true)
     if is_curio then remaining_curio=remaining_curio-1 else remaining_weapon=remaining_weapon-1 end
    end
   end
  end
  equal(remaining_curio,0);equal(remaining_weapon,0)
 end
 -- OFF121: keep an unresolved account-owned physical row in the same
 -- positive native-sized fixture.  It is never a mutable instance.
 local uncertain_before
 if scope_case and scope_case~='stale_full' then
  local id='fixture_scope_uncertain121'
  if scope_case=='universal' then
   live_gear[id]=gear(id,'content/items/fixture/unresolved121',nil,{'slot_set'})
  else
   local master121=W1
   if scope_case=='disjoint' or scope_case=='mixed' or scope_case=='stale_scoped' then
    master121='content/items/weapons/player/ranged/autogun_p1_m1'
    registry[master121]=definition(master121,'WEAPON_RANGED',{'slot_primary'},
     {parent_pattern='autogun_p1',weapon_template='autogun_p1_m1',trait_category='bespoke_autogun_p1',fixture_grade='strict'})
   end
   live_gear[id]=gear(id,master121,nil,{'slot_primary'},{item_type='WEAPON_SKIN'})
   local actual=assert(require('scripts/backend/master_items').get_item_instance(copy(live_gear[id]),id))
   equal(actual.item_type,'WEAPON_SKIN');equal(actual.parent_pattern,registry[master121].parent_pattern)
   local domain,kind,why=L.domain113(live_gear[id],registry)
   equal(domain,'WEAPON');equal(kind,nil);equal(why,'EFFECTIVE_TYPE_CHANGE')
   assert(not L.materialize112(mod,assert(L.epoch109(mod)),live_gear[id],id),'uncertain row must never become exact mutation identity')
  end
  uncertain_before=copy(live_gear[id])
 end
 local new123=history_case and history_case:match('123$')
 local rows=new123 and mixed_history123(history_case) or history(2,(history_case or mode=='unknown' or mode=='hold') and 'unbound' or 'typed')
 if history_case and not new123 then
  local n=0
  for _,row in pairs(rows) do
   n=n+1
   -- Two real accepted direct legacy shapes: ordinary Curio pending and
   -- ordinary weapon unconfirmed, neither with a phase or save marker.
   if n==2 then row.status='PURCHASE_UNCONFIRMED';row.purchase_kind68='godroll';row.source_master68=W1;row.source_template68='lasgun_p1_m1';row.target_template68='lasgun_p1_m1' end
   if history_case=='contradictory' then row.save_account68='different_save'
   elseif history_case=='unknown_effect' then row.unrecognized_future_field=true
   elseif history_case=='linked' then
    row.save_account68=saved;row.purchase_kind68='godroll';row.source_master68=W1;row.source_template68='lasgun_p1_m1';row.target_template68='lasgun_p1_m1';row.old_keeper38='fixture_keeper'
   end
  end
  settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
  local e,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.rotation_persisted105(mod,root));unchanged(rows)
 end
 if mode=='none' then live_gear.fixture_keeper=gear('fixture_keeper',W1,owner,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260}) end
 if mode=='unknown' or mode=='reward' or mode=='hold' or scope_case=='mixed' then
  tiers[2].rewards.mastery_points={stats={points=1}}
  definition_track.tiers=tiers
  track_state.state.xpTracked=XPcurve[2];track_state.state.rewarded=1;track_state.claims={}
 end
 local final_calls121,final_witness121,final_scoped121,final_graph121=0,0,0,0
 local final_active121=false
 local stale121=scope_case=='stale_full' or scope_case=='stale_scoped'
 if stale121 then
  live_gear.fixture_stale_other121=gear('fixture_stale_other121',W2,other,{'slot_primary'},{base_stats=copy(stat_rows),baseItemLevel=260})
 end
 if scope_case then
  local original_final=store119.revalidate_collection110
  store119.revalidate_collection110=function(m,t,c)
   final_calls121=final_calls121+1
   if c.component119 then final_witness121=final_witness121+1 end
   if c.component_scope121 then final_scoped121=final_scoped121+1 end
   print('FINAL121|call='..final_calls121..'|component='..tostring(c.component119~=nil)..'|scope='..tostring(c.component_scope121))
   if stale121 then
    -- An external native transport change after selection, before the real
    -- final collection read. Not the target owner's row or shared raw row.
    live_gear.fixture_stale_other121.masterDataInstance.overrides.baseItemLevel=260+final_calls121
   end
   final_active121=true
   return original_final(m,t,c):next(function(v)final_active121=false;return v end,function(e)final_active121=false;return Promise.rejected(e)end)
  end
 end
 local start=now; local dt=assert(tonumber(arg[5])); local frames=0
 local pending={};local page1,page2,bulk=0,0,0
 local function lag(v,delay)
  local p=Promise.new();pending[#pending+1]={due=now+delay,p=p,value=v};return p
 end
 fixture_transport120=function(t)
  for i=#pending,1,-1 do local q=pending[i];if t>=q.due then table.remove(pending,i);if q.p:is_pending() then q.p:resolve(q.value) end end end
 end
 -- Real Gear.fetch + native wrap_paged_response, all transport synthetic.
 implements=implements or function()end
 require('scripts/foundation/utilities/string')
 local NativeGear=require('scripts/backend/gear');local GearService=require('scripts/managers/data_service/services/gear_service')
 local nativegear=setmetatable({},NativeGear)
 local oldfetch=backend.interfaces.gear.fetch
 backend.interfaces.gear.fetch=function()return nativegear:fetch()end
 backend.authenticate=function()return lag({sub=account},.03)end
 local old_request=backend.title_request
 backend.title_request=function(self,url,req)
  if url:find('/account/gear',1,true) and not req or url=='/fixture-page-2' then
   local keys={};for id in pairs(live_gear)do keys[#keys+1]=id end;table.sort(keys)
   local second=url=='/fixture-page-2';local items={};local from,to=second and 501 or 1,second and #keys or math.min(500,#keys)
   for i=from,to do items[#items+1]=copy(live_gear[keys[i]]) end
   local links={self={href=url}}
   if second then page2=page2+1 else page1=page1+1;if #keys>500 then links.next={href='/fixture-page-2'}end end
   return lag({body={_embedded={items=items},page={size=500},_links=links}},.15)
  end
  return old_request(self,url,req)
 end
 ds.gear._backend_interface=backend.interfaces
 ds.gear.fetch_gear=function(self)return GearService.fetch_gear(self)end
 ds.profiles.fetch_all_profiles=function()
  raw_reads=raw_reads+1
  return ds.gear:fetch_gear():next(function(g)
   local n=0;for _ in pairs(g)do n=n+1 end;assert(n>=501,'partial raw page accepted')
   return {gear=g,profiles=copy(profiles)}
  end)
 end
 local original_bulk=tracks.get_track_state
 tracks.get_track_state=function(self,id,who)
  if id then return original_bulk(self,id,who) end
  bulk=bulk+1;track_reads=track_reads+1
  return lag({[track_id]=copy(track_state)},bulk==1 and 2 or .15)
 end
 for _,arch in ipairs({'veteran','zealot','ogryn'}) do for _,shop in ipairs({'credits','marks'}) do
  local k='get_'..arch..'_'..shop..'_store';local original=backend.interfaces.store[k]
  backend.interfaces.store[k]=function(...)local p=original(...);return p:next(function(v)return lag(v,.10)end)end
 end end
 local phase={};local old_info=mod.info
 function mod:info(fmt,...)
  local text=select('#',...)>0 and string.format(fmt,...) or fmt
  for _,tag in ipairs({'STORE_CATALOGUE_STATUS','PURCHASE_SCAN_READY','PURCHASE_STAGE111','MENU56 owner=','OWNED88 optional read retired','SMARTMASTERY128 event=DISCOVERY','SMARTMASTERY128 event=STOP','NATIVE_RECEIPT_CONTEXT_HOLD84','MASTERY63 family='})do
   if text:find(tag,1,true) then
    phase[#phase+1]={tag=tag,t=now-start,text=text};print(string.format('PHASE120|t=%.3f|%s',now-start,text))
   end
  end
  return old_info(self,fmt,...)
 end
 local projections,projection_ticks,graph_calls,graph_ticks,grade_calls=0,0,0,0,0
 local component=store119.component119
 store119.component119=function(g,c,tick,...)
  projections=projections+1
  return component(g,c,tick and function()projection_ticks=projection_ticks+1;tick()end or nil,...)
 end
 local graph=store119.graph119
 store119.graph119=function(m,e,r,g,tick,...)
  graph_calls=graph_calls+1
  if final_active121 then final_graph121=final_graph121+1 end
  local result,why=graph(m,e,r,g,function()graph_ticks=graph_ticks+1;tick()end,...)
  print('GRAPH120|call='..graph_calls..'|work='..tostring(result and result.work)..'|reason='..tostring(why))
  return result,why
 end
 local quota_calls,quota_ticks=0,0
 local quota=store119.shared_quota117
 store119.shared_quota117=function(m,e,r,g,c,p,tick,...)
  quota_calls=quota_calls+1
  return quota(m,e,r,g,c,p,tick and function()quota_ticks=quota_ticks+1;tick()end or nil,...)
 end
 local epoch_reasons={};local old_epoch_reason=L.epoch_reason111
 L.epoch_reason111=function(m,e)
  local why=old_epoch_reason(m,e)
  if why then epoch_reasons[why]=(epoch_reasons[why] or 0)+1 end
  return why
 end
 local orig_grade=store119.godroll_inventory_grade98
 store119.godroll_inventory_grade98=function(...)grade_calls=grade_calls+1;return orig_grade(...)end
 local isolated,reason=L.independent108(mod,'reward',PATTERN)
 print('SCOPE120|independent='..tostring(isolated)..'|reason='..tostring(reason))
 if not history_case then
  equal(isolated,mode~='unknown' and mode~='hold')
  if mode=='unknown' or mode=='hold' then equal(reason,'PURCHASE_SCOPE_UNKNOWN110') end
 end
 if history_case then
  local points,point_reason=L.independent108(mod,'points',PATTERN)
  print('DEPENDENCY122|case='..history_case..'|reward='..tostring(isolated)..'|points='..tostring(points)..'|reason='..tostring(reason)..'|point_reason='..tostring(point_reason))
  equal(isolated,points)
 end
 -- Actual operative-selection scheduler, no manual input, no dwell dependency.
 hub_active=false;menu_active=true;assert(A.enter_operative_selection(mod));A.observe_menu56(view)
 if mode=='hold' or history_case then
  local scope=account..':'..saved..':'..BACKEND_ENV
  settings_data._betterinventory_earned_claim63={version=1,accounts={[scope]={[PATTERN]={pattern=PATTERN,min_xp=XPcurve[2]}}}};disk=copy(settings_data)
 end
 for i=1,math.floor(120/dt) do
  pump();frames=frames+1
 end
 local perf=mod._bi_performance74
 print(string.format('PACE120|mode=%s|seconds=%.3f|frames=%d|bulk=%d|page1=%d|page2=%d|profiles=%d|store_reads=%d|work=%s|resumes=%s|peak=%s|max_ms=%s|graph_calls=%d|graph_ticks=%d|projections=%d|projection_ticks=%d|grade_calls=%d|native=%d|ack=%d|reward=%d|bless=%d|extract=%d|delete=%d|wallet=%d|log_reads=%d',mode,now-start,frames,bulk,page1,page2,raw_reads,storefront_reads,tostring(perf.response_rows75),tostring(perf.response_resume75),tostring(perf.response_peak75),tostring(perf.standalone_max_ms75),graph_calls,graph_ticks,projections,projection_ticks,grade_calls,native_entries,native_ack,reward_calls,blessing_calls,extract_calls,delete_calls,wallet.balance.amount,log_reads))
 print('QUOTA120|calls='..quota_calls..'|ticks='..quota_ticks);for why,n in pairs(epoch_reasons)do print('EPOCH120|'..why..'|'..n)end
 unchanged(rows);equal(log_reads,0);assert(page1>0 and page2>0);assert(perf.response_peak75<=12);assert(native_peak<=1)
 -- No terminal assertion if the bounded window itself is the evidence.
 -- Every observed native entry is still validated by the inherited fixture.
 if mode=='unknown' or mode=='hold' then equal(reward_calls,0);equal(blessing_calls,0);equal(native_entries,0) end
 if mode=='none' or mode=='heavy' then equal(native_entries,0) end
 if scope_case then
  if uncertain_before then assert(table.equals(uncertain_before,live_gear.fixture_scope_uncertain121),'protected unknown row changed') end
  equal(delete_calls,0);equal(extract_calls,0)
  local rec=purchase_receipt()
  print('SCOPE121|case='..scope_case..'|native='..native_entries..'|ack='..native_ack..'|settled='..tostring(rec and rec.status=='PURCHASE_SETTLED')..'|wallet='..wallet.balance.amount)
  print('FINAL_RESULT121|calls='..final_calls121..'|witness='..final_witness121..'|scoped='..final_scoped121..'|graphs='..final_graph121)
  if scope_case=='disjoint' or scope_case=='mixed' then
   equal(native_entries,1,'independent missing Mk');equal(native_ack,1);equal(wallet.balance.amount,900)
   assert(rec and rec.status=='PURCHASE_SETTLED' and rec.gear_ids[1]=='fixture_acquired_1')
   equal(live_gear.fixture_acquired_1.masterDataInstance.id,W1)
   assert(purchase_wallet_reads>0 and purchase_character_reads>0)
   assert(final_calls121>0 and final_calls121==final_witness121 and final_calls121==final_scoped121 and final_graph121>=final_calls121,'actual scoped final graph not recomputed')
   if scope_case=='mixed' then
    equal(reward_calls,1);equal(blessing_calls,1);equal(blessing_acks,1)
    assert(table.find(track_state.claims['1'],'mastery_points'))
    equal(sticker[BLESSING][1],'seen')
    local data=ds.mastery:_get_mastery_track_and_state(track_id,copy(track_state))
    equal(NativeMastery.get_available_points(data,data.traits),0)
    local book=allocation_row();assert(not book or not book.allocation_intent)
   end
  else
   equal(native_entries,0);equal(native_ack,0);equal(wallet.balance.amount,1000)
   if stale121 then
    assert(final_calls121>0 and final_graph121>=final_calls121 and final_witness121==final_calls121,'stale final graph was not checked')
    assert(table.concat(events,'\n'):find('SELECTED_ROUTE_REVALIDATION_CHANGED72',1,true))
   end
  end
 elseif mode=='positive' then equal(native_entries,1);equal(native_ack,1);equal(wallet.balance.amount,900) end
 if history_case then
  local expected=history_case=='direct' or history_case=='mixed123'
  print('RESULT122|case='..history_case..'|reward='..reward_calls..'|blessing='..blessing_calls..'|blessing_ack='..blessing_acks..'|buy='..native_entries..'|wallet='..wallet.balance.amount)
  equal(native_entries,0);equal(wallet.balance.amount,1000);equal(reward_calls,expected and 1 or 0);equal(blessing_calls,expected and 1 or 0);equal(blessing_acks,expected and 1 or 0)
  if expected then
   assert(table.find(track_state.claims['1'],'mastery_points'));equal(sticker[BLESSING][1],'seen')
   local data=ds.mastery:_get_mastery_track_and_state(track_id,copy(track_state));equal(NativeMastery.get_available_points(data,data.traits),0)
   local book=allocation_row();assert(not book or not book.allocation_intent)
   local root=disk._betterinventory_earned_claim63;local scope=account..':'..saved..':'..BACKEND_ENV
   assert(not root or not root.accounts[scope] or not root.accounts[scope][PATTERN],'earned journal not settled')
  end
 elseif mode=='reward' then equal(reward_calls,1);equal(blessing_calls,1);equal(wallet.balance.amount,1000) end
 local catalogue,policy,retired,retry=nil,nil,nil,nil
 for _,p in ipairs(phase)do
  if p.tag=='STORE_CATALOGUE_STATUS' then catalogue=catalogue or p.t end
  if p.tag=='PURCHASE_STAGE111' then policy=policy or p.t end
  if p.tag=='OWNED88 optional read retired' then retired=retired or p.t end
  if retired and p.tag=='SMARTMASTERY128 event=DISCOVERY' and p.text:find('tracks=',1,true) then retry=retry or p.t end
 end
 assert(catalogue and policy and policy>=catalogue);assert(retired and retry and retry>=retired)
 print('ORDER120|catalogue='..catalogue..'|policy='..policy..'|retired='..retired..'|retry='..retry)
 assert(native_entries<=1 and reward_calls<=1 and blessing_calls<=1)
end
cases.G_live_heavy120=function()paced120('heavy')end
cases.G_live_positive120=function()paced120('positive')end
cases.G_live_none120=function()paced120('none')end
cases.G_live_unknown120=function()paced120('unknown')end
cases.G_live_reward120=function()paced120('reward')end
cases.G_live_hold120=function()paced120('hold')end

cases.G_live_disjoint121=function()paced120('positive','disjoint')end
cases.G_live_overlap121=function()paced120('positive','overlap')end
cases.G_live_universal121=function()paced120('positive','universal')end
cases.G_live_mixed121=function()paced120('positive','mixed')end
cases.G_live_stale_full121=function()paced120('positive','stale_full')end
cases.G_live_stale_scoped121=function()paced120('positive','stale_scoped')end
-- OFF121 R3: a truly unknown account-owned row is retained while an exact
-- character-owned, capped-family sale is tested through the actual hub lane.
cases.G_hub_independent_sale121=function()
 mixed_setup();sale_setup(false)
 -- No economic offers in this independent-sale scenario: the inherited
 -- mock purchase port recognizes only one specific purchase offer.
 for _,front in pairs(storefronts) do
  for j=#front.data.personal,1,-1 do
   if front.data.personal[j].description.id~=SKIN then table.remove(front.data.personal,j) end
  end
 end
 local rows=history(2,'typed')
 local id='fixture_scope_uncertain121'
 live_gear[id]=gear(id,'content/items/fixture/unresolved121',nil,{'slot_set'})
 local unknown=copy(live_gear[id]);local keeper=copy(live_gear.fixture_keeper)
 wait_hub();unchanged(rows)
 assert(table.equals(unknown,live_gear[id]) and table.equals(keeper,live_gear.fixture_keeper))
 local r=disk._betterinventory_cleanup_receipts_next28
 print('HUB121|delete='..delete_calls..'|ack='..delete_acks..'|wallet='..wallet.balance.amount..'|native_buy='..native_entries..'|extract='..extract_calls..'|pending='..tostring(r and r.fixture_surplus~=nil))
 equal(delete_calls,1);equal(delete_acks,1);equal(wallet.balance.amount,1025)
 equal(native_entries,0);equal(extract_calls,0);equal(log_reads,0)
 assert(not live_gear.fixture_surplus and not (r and r.fixture_surplus) and wallet_read_while_ack>0 and sale_character_reads>0)
end
for _,mode in ipairs({'direct','contradictory','unknown_effect','linked'}) do cases['G_track122_'..mode]=function()paced120('reward',nil,mode)end end
for _,mode in ipairs({'unbound_positive','unbound_overlap','unbound_unknown','unbound_protected'}) do cases['A2_xp122_'..mode]=function()composite(mode)end end
cases.D1_waiter122_unbound=function()claimant('retire',true)end
cases.G_manual122_unbound=function()
 local rows=history(2,'unbound')
 local p=manual_click();for i=1,30 do pump() end
 assert(p:is_fulfilled());equal(manual_entries,1);equal(native_entries,0);equal(wallet.balance.amount,900)
 equal(F.discard_owner(),nil);equal(G.has_pending(),false);unchanged(rows)
 print('MANUAL122|entries='..manual_entries..'|wallet='..wallet.balance.amount..'|history_unchanged=true')
end
local function unbound_sale122(curio)
 -- No unsupported economic offers in this independent physical lane.
 for _,front in pairs(storefronts) do for j=#front.data.personal,1,-1 do if front.data.personal[j].description.id~=SKIN then table.remove(front.data.personal,j) end end end
 if not curio then mixed_setup() end
 sale_setup(curio)
 local rows=setup_old_rows(curio and 'weapon' or 'curio',2)
 local id='fixture_scope_uncertain122'
 live_gear[id]=gear(id,'content/items/fixture/unresolved122',nil,{'slot_set'})
 local unknown=copy(live_gear[id]);local keeper=copy(live_gear.fixture_keeper)
 wait_hub();unchanged(rows)
 assert(table.equals(unknown,live_gear[id]))
 if curio then for i=1,3 do assert(live_gear['fixture_curio_keeper_'..i]) end else assert(table.equals(keeper,live_gear.fixture_keeper)) end
 local r=disk._betterinventory_cleanup_receipts_next28
 print('SALE122|curio='..tostring(curio)..'|delete='..delete_calls..'|ack='..delete_acks..'|wallet='..wallet.balance.amount..'|unknown_unchanged=true')
 equal(delete_calls,1);equal(delete_acks,1);equal(wallet.balance.amount,1025);equal(native_entries,0);equal(extract_calls,0)
 assert(not live_gear.fixture_surplus and not (r and r.fixture_surplus) and wallet_read_while_ack>0 and sale_character_reads>0)
end
cases.G_sale122_weapon=function()unbound_sale122(false)end
cases.G_sale122_curio=function()unbound_sale122(true)end
for _,mode in ipairs({'mixed123','unknown123','overlap123','scope123','badfamily123'}) do
 cases['G_track_'..mode]=function()paced120('reward',nil,mode)end
end
cases.D1_waiter123_mixed=function()
 local rows=mixed_history123('mixed123')
 tiers[2].rewards.mastery_points={stats={points=1}};definition_track.tiers=tiers
 track_state.state.rewarded=1;track_state.state.xpTracked=XPcurve[2];track_state.claims={}
 local data=await(G.read_claim63(ds.mastery,PATTERN))
 local p=ds.mastery:claim_levels_by_new_exp(data,0)
 for i=1,300 do pump();if not p:is_pending() then break end end
 print('WAITER123|fulfilled='..tostring(p:is_fulfilled())..'|reward='..reward_calls..'|tier='..tier_calls)
 unchanged(rows);assert(p:is_fulfilled());equal(reward_calls,1);equal(native_entries,0);equal(F.discard_owner(),nil)
end
cases.D1_waiter123_uncertain=function()
 local rows=mixed_history123('mixed123')
 tiers[2].rewards.mastery_points={stats={points=1}};definition_track.tiers=tiers
 track_state.state.rewarded=1;track_state.state.xpTracked=XPcurve[2];track_state.claims={}
 local data=await(G.read_claim63(ds.mastery,PATTERN))
 local scope=account..':'..saved..':'..BACKEND_ENV
 local protected={pattern=PATTERN,min_xp=data.current_xp,intent={kind='reward',index=1,reward='mastery_points'}}
 settings_data._betterinventory_earned_claim63={version=1,accounts={[scope]={[PATTERN]=copy(protected)}}};disk=copy(settings_data)
 local p=ds.mastery:claim_levels_by_new_exp(data,0)
 for i=1,300 do pump() end
 print('UNCERTAIN123|native='..reward_calls..'|tier='..tier_calls..'|fulfilled='..tostring(p:is_fulfilled()))
 unchanged(rows);equal(reward_calls,0);equal(tier_calls,0);equal(blessing_calls,0);assert(not p:is_fulfilled())
 assert(table.equals(protected,disk._betterinventory_earned_claim63.accounts[scope][PATTERN]))
end
cases.A2_xp123_different=function()composite('unbound_different123')end
cases.A2_xp123_same=function()composite('unbound_same123')end
cases.G_preflight123_blocked=function()
 local rows=mixed_history123('badfamily123')
 tiers[2].rewards.mastery_points={stats={points=1}};definition_track.tiers=tiers
 track_state.state.rewarded=1;track_state.state.xpTracked=XPcurve[2];track_state.claims={}
 local data=await(G.read_claim63(ds.mastery,PATTERN))
 local handed=G.offer_earned88(ds.mastery,{[PATTERN]=data})
 print('PREFLIGHT123|handoff='..tostring(handed))
 unchanged(rows);equal(handed,false);equal(reward_calls,0);equal(blessing_calls,0)
end
local ok,why=xpcall(assert(cases[which],which),debug.traceback);if not ok then error(why,0)end
print('OFF119|'..which..'|PASS|runtime='.._VERSION)
