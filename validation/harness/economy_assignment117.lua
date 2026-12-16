-- OFF117 shared quota and legacy wallet menu integration. Synthetic only.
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
local MASTER='content/items/fixture/curio';local W1='content/items/fixture/weapon_m1';local W2='content/items/fixture/weapon_m2'
local SKIN='content/items/fixture/weapon_skin';local TRAIT='content/items/fixture/health'
local HEALTH='gadget_innate_health_increase';local TOUGH='gadget_innate_toughness_increase'
local function definition(name,typ,slots,extra)
 local d={name=name,item_type=typ,slots=slots,rarity=3,baseItemLevel=typ=='GADGET' and 56 or 260,characterLevel=1,breeds={'human'},archetypes={'veteran'}}
 for k,v in pairs(extra or {}) do d[k]=v end;return d
end
local registry={}
registry[MASTER]=definition(MASTER,'GADGET',{'slot_attachment_1','slot_attachment_2','slot_attachment_3'},
 {traits={{id=TRAIT,value=1}},fixture_grade='strict'})
registry[W1]=definition(W1,'WEAPON_RANGED',{'slot_primary'},{parent_pattern='fixture_weapon_p1',weapon_template='fixture_weapon_p1_m1',fixture_grade='strict'})
registry[W2]=definition(W2,'WEAPON_RANGED',{'slot_primary'},{parent_pattern='fixture_weapon_p1',weapon_template='fixture_weapon_p1_m2',fixture_grade='strict'})
registry[SKIN]=definition(SKIN,'WEAPON_SKIN',{'slot_weapon_skin'},{weapon_template='fixture_weapon_p1_m1'})
registry[TRAIT]={name=TRAIT,item_type='TRAIT',trait=HEALTH}
registry.fixture_perk={name='fixture_perk',item_type='PERK',perk='fixture_perk'}
local cache={get_cached=function()return registry end,get_version=function()return 7 end}
local profiles,characters,chars={},{},{}
for i=1,8 do local id='fixture_char_'..i
 profiles[i]={character_id=id,name=id,current_level=30,archetype={name='veteran',breed='human'},loadout_item_ids={},loadout={}}
 characters[i]={id=id,inventory={}};chars[id]={profile_presets={},favorite_items={},loadout_vault={}}
end
local owner=profiles[1].character_id;local other=profiles[2].character_id
local graph_case=which:find('A2_curio_overlap',1,true)~=nil
if graph_case then
 registry[MASTER].archetypes=nil;registry[MASTER].breeds=nil
 for i,p in ipairs(profiles) do
  if i%3==2 then p.archetype={name='zealot',breed='human'} elseif i%3==0 then p.archetype={name='ogryn',breed='ogryn'} end
 end
 profiles[5].current_level=1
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
backend.interfaces.gear={fetch_by_id=function(_,who,id)assert(who==account);return Promise.resolved(copy(live_gear[id]))end}
Managers={backend=backend,data_service=ds,save={save_data_account_id=function()return saved end,data=function()return copy(saves)end,character_data=function(_,id)assert(chars[id]);return chars[id]end,queue_save=function()end}}
-- External stat evaluator, with synthetic native base levels and the pinned
-- expertise conversion (native utilities/items.lua:676-706, multiplier=10).
mock_module('scripts/utilities/items',{expertise_level=function(item)
 if item.item_type=='GADGET' then return tostring(math.floor((item.baseItemLevel or 0)/92*300/6)*10),true end
 return tostring(math.max(0,math.floor(((item.baseItemLevel or 80)-80)/6)*10)),item.baseItemLevel~=nil
end,get_expertise_multiplier=function()return 10 end})
local buckets={};for i=10,50,10 do buckets[tostring(i)]={{type='credits',amount=100},{type='plasteel',amount=10}}end
local rarity_buckets={};for i=1,4 do rarity_buckets[tostring(i)]={{type='credits',amount=100},{type='plasteel',amount=10}}end
backend.interfaces.crafting={crafting_costs=function()return {weapon={addExpertise={startCost=buckets},rarityUpgrade={startCost=rarity_buckets},baseItemLevelSpan={scale=1,minInt=80,maxInt=380},costScalingSpan={scale=1,minInt=1,maxInt=1}}} end}

mock_module('scripts/utilities/profile_utils',{})
mock_module('scripts/settings/archetype/archetype_settings',{archetype_names_array={'veteran','zealot','ogryn'}})
local stat_defs,stat_rows={},{};for i=1,5 do local key='fixture_stat_'..i;stat_defs[key]={display_name=key};stat_rows[i]={name=key,value=.5} end
mock_module('scripts/settings/equipment/weapon_templates/weapon_templates',{fixture_weapon_p1_m1={base_stats=stat_defs},fixture_weapon_p1_m2={base_stats=stat_defs}})
mock_module('scripts/utilities/mastery',{}) -- mastery not exercised by these cases
mock_module('scripts/settings/item/crafting_settings',{}) -- no crafting invoked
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
settings_data.h40_auto_craft117_enabled=false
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
local menu_active=true
local view={_parent={_current_view_state='main_menu',_events_registered=true,_profiles=profiles,
 _set_profiles=function()error('unexpected profile mutation')end,_set_selected_profile=function()error('unexpected selection mutation')end},_selected_profile=profiles[1]}
Managers.ui={view_active=function(_,name)return name=='main_menu_view' and menu_active end,
 view_instance=function(_,name)if name=='main_menu_view' and menu_active then return view end end,
 is_view_closing=function()return false end,active_top_view=function()return menu_active and 'main_menu_view' end}
Managers.time={time=function()return now end}
mod._bi_performance74={}
-- Evaluate the actual production bounded background scheduler block verbatim.
assert(load(source_between(main,'mod.hub_work_ready74=function()','-- Read-only native item views, shared across qualified consumers.'),'@production_background_scheduler','t',setmetatable({mod=mod},{__index=_G})))()
-- Engine/native cache generation boundary. No planner, policy or admission stub.
mod.penance_inventory_generation67=function()return epoch_generation end
mod.penance_wallet_generation74=G.wallet_generation66
mod.background_gear_serial75=function()return epoch_generation end
mod.background_gear_mutation75=function()return 0 end
function ds.gear:fetch_gear()return Promise.resolved(copy(live_gear))end
local raw_reads=0
function ds.profiles:fetch_all_profiles()raw_reads=raw_reads+1;return Promise.resolved({gear=copy(live_gear),profiles=copy(profiles)})end
function ds.profiles:fetch_profile(id)for _,p in ipairs(profiles)do if p.character_id==id then return Promise.resolved(copy(p))end end;return Promise.rejected('unknown_fixture_profile')end
local StoreService=require('scripts/managers/data_service/services/store_service')
local Offer=require('scripts/backend/utilities/offer')
local service=setmetatable({},StoreService);ds.store=service;ds.crafting={}
local wallet={owner=account,balance={type='credits',amount=1000},lastTransactionId=4}
local function wallet_result()return {wallets={wallet},by_type=function(_,t)if t==wallet.balance.type then return wallet end end}end
function service:combined_wallets()return Promise.resolved(wallet_result())end
function service:account_wallets()return Promise.resolved({wallet})end
function service:invalidate_wallets_cache()end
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
 local front={account_id=account,character_id=profile.character_id,wallet_owner=account,data={name='credits_store_'..profile.archetype.name,catalog={id='fixture_catalog',validTo=boundary},currentRotationEnd=boundary,personal={}},_on_interaction=function(_,op)assert(op=='purchase')end}
 if profile.character_id==owner and not which:find('C2_',1,true) and not which:find('C1_',1,true) then
  new_offer=Offer.new(front,{offerId='fixture_offer_new',state='active',sku={category='item_instance'},description={id=master,gearId='fixture_preview',gear_id='fixture_preview',overrides=copy(offer_overrides)},price={id='fixture_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
  front.data.personal={new_offer}
 end
 storefronts[profile.character_id]=front
 markfronts[profile.character_id]={account_id=account,character_id=profile.character_id,wallet_owner=account,data={name='marks_store_'..profile.archetype.name,catalog={id='fixture_mark_catalog',validTo=boundary},currentRotationEnd=boundary,personal={},public_filtered={}}}
end
local storefront_reads=0
backend.interfaces.store={get_veteran_credits_store=function(_,t,id)storefront_reads=storefront_reads+1;assert(storefronts[id]);return Promise.resolved(storefronts[id])end,get_veteran_marks_store=function(_,t,id)storefront_reads=storefront_reads+1;assert(markfronts[id]);return Promise.resolved(markfronts[id])end}
for _,arch in ipairs({'zealot','ogryn'}) do
 backend.interfaces.store['get_'..arch..'_credits_store']=backend.interfaces.store.get_veteran_credits_store
 backend.interfaces.store['get_'..arch..'_marks_store']=backend.interfaces.store.get_veteran_marks_store
end
local function equal(a,b,msg)assert(a==b,(msg or 'value')..': expected '..tostring(b)..', got '..tostring(a))end
local native_entries=0;local native_ack=0;local manual_entries=0;local manual_offer;local queued={}
local delete_calls,delete_acks=0,0
function ds.gear:delete_gear_batch(ids)
 equal(#ids,1,'native delete batch');equal(ids[1],'fixture_surplus','unexpected deletion');assert(live_gear[ids[1]])
 equal(F.discard_owner(),'owned_menu56');assert(G.is_owned_call(),'delete outside guard')
 local r=disk._betterinventory_cleanup_receipts_next28;assert(type(r)=='table' and r[ids[1]] and r[ids[1]].status=='DELETE_PENDING','no durable intent before deletion')
 delete_calls=delete_calls+1;local p=Promise.new();queued[#queued+1]={due=now+.25,promise=p,delete_id=ids[1]};return p
end

function backend:title_request(url,req)
 native_entries=native_entries+1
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
 for i=#queued,1,-1 do local q=queued[i];if now>=q.due then table.remove(queued,i);if q.delete_id then delete_acks=delete_acks+1;assert(live_gear[q.delete_id]);live_gear[q.delete_id]=nil;wallet.balance.amount=wallet.balance.amount+25;q.promise:resolve({{op='delete',gearId=q.delete_id,requestId='fixture_sale',rewards={{type='credits',amount=25}}}}) else assert(wallet.balance.amount>=100);native_ack=native_ack+1;local id='fixture_acquired_'..native_ack;local raw=gear(id,master,owner,slots,copy(offer_overrides));live_gear[id]=copy(raw);local result=copy(raw);result.gearId=id;q.promise:resolve({body={transaction_id='fixture_tx_'..native_ack,amount={type='credits',amount=100},items={result}}})end end end
 Promise.update(.05,now);G.poll_manual108();mod.background_pump75();A.update(mod,.05,false);Promise.update(.05,now)
end
local cases={}
local function run_shop(mode)
 if mode=='shared_gap' or mode=='shared_competing' then
  for i=1,(mode=='shared_gap' and 1 or 2) do local id='fixture_owned_'..i;live_gear[id]=gear(id,MASTER,owner,slots,{perks={{id='fixture_perk',rarity=1}}})end
  live_gear.shared_keeper=gear('shared_keeper',MASTER,nil,slots,{perks={{id='fixture_perk',rarity=1}}})
 end
 if mode=='none' or which:find('replacement',1,true) then live_gear.existing=gear('existing',master,owner,slots) end
 if mode=='funds' then wallet.balance.amount=50 end
 assert(A.enter_operative_selection(mod),'entry did not arm')
 for i=1,800 do pump() end
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why)
 local r;for _,v in pairs(entry.offer_receipts)do if v.offer_id==new_offer.offerId then r=v end end
 print('RESULT|reads='..raw_reads..'|storefront_reads='..storefront_reads..'|entries='..native_entries..'|acks='..native_ack..'|wallet='..wallet.balance.amount..'|receipt='..tostring(r and r.status)..'|owner='..tostring(F.discard_owner()))
 if mode=='positive' or mode=='shared_gap' then equal(native_entries,1,'scheduler native call');equal(native_ack,1);equal(wallet.balance.amount,900);equal(r and r.status,'PURCHASE_SETTLED');equal(r.gear_ids[1],'fixture_acquired_1');assert(S.rotation_persisted105(mod,root))
 elseif mode=='none' then equal(native_entries,0);assert(not r,'rejected offer should not have a purchase receipt');local seen=false;for _,event in ipairs(events)do if event:find('status=REJECTED reason=NO_COLLECTION_GAP_OR_REPLACEMENT_GAIN',1,true) then seen=true end end;assert(seen,'actual policy rejection was not observed')
 elseif mode=='funds' then equal(native_entries,0);equal(wallet.balance.amount,50)
 elseif mode=='shared_competing' then equal(native_entries,0);equal(wallet.balance.amount,1000);local seen=false;for _,event in ipairs(events)do if event:find('SHARED_CURIO_COMPETING_QUOTA113',1,true) then seen=true end end;assert(seen,'actual shared competitor hold not observed') end
 if mode=='shared_gap' or mode=='shared_competing' then assert(live_gear.shared_keeper and live_gear.shared_keeper.characterId==nil,'shared item changed') end
 assert(storefront_reads>=8,'not a full roster catalogue pass');equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false)
end
cases.B1_missing_mk_scheduler=function()run_shop('positive')end
cases.B1_no_need_scheduler=function()run_shop('none')end
cases.B1_replacement_scheduler=function()run_shop('positive');assert(live_gear.existing,'prior keeper destroyed')end
cases.B2_curio_scheduler=function()run_shop('positive')end
cases.B1_insufficient_scheduler=function()run_shop('funds')end
cases.B2_curio_shared_gap_scheduler=function()run_shop('shared_gap')end
cases.B2_curio_shared_competing_scheduler=function()run_shop('shared_competing')end
local function setup_old_rows(mode,n)
 local rows={}
 for i=1,n do
  local oid='fixture_old_'..i;local fp='FP7_01234567_89abcdef';local who=other
  local r={character_id=who,offer_id=oid,store='credit',store_catalogue='personal',rotation=boundary,
   status='PURCHASE_PENDING',gear_ids={},offer_fingerprint=fp,policy_version='HOTFIX146_DURABLE_FAST_PURCHASE_06',
   purchase_kind68=mode=='curio' and 'curio' or 'godroll',source_master68=mode=='curio' and MASTER or W1,
   source_template68=mode=='curio' and nil or 'fixture_weapon_p1_m1',updated_at_ms=1797240000000,
   intent='INTENT146_'..fp..'_1797240000000',reason='POST_WILL_DISPATCH'}
  if mode=='valid' then r.save_account68=saved elseif mode=='contradictory' then r.save_account68='different_save' end
  if mode=='curio' then r.source_template68=nil end
  rows[who..'|credit|R'..boundary..'|'..oid]=r
 end
 settings_data[key]={schema_version=4,accounts={[account]={offer_receipts=copy(rows)}}};disk=copy(settings_data)
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(rows,entry.offer_receipts));assert(S.rotation_persisted105(mod,root))
 return copy(rows)
end
local function run_curio_sale(protected,history,shared)
 local original=history and setup_old_rows(history,2) or nil
 settings_data.automatic_curio_godroll_cleanup_weaker_copies=true;settings_data.automatic_non_godroll_migration32=true
 for i=1,3 do local id='fixture_curio_keeper_'..i;live_gear[id]=gear(id,MASTER,owner,slots,{perks={{id='fixture_perk',rarity=1}}})end
 live_gear.fixture_surplus=gear('fixture_surplus',MASTER,owner,slots,{fixture_grade='ordinary',perks={{id='fixture_perk',rarity=1}}})
 if shared then live_gear.fixture_unknown_shared=gear('fixture_unknown_shared','fixture_unknown_master',nil,{'slot_primary','slot_attachment_1'}) end
 if protected==true then chars[other].profile_presets={preset={loadout_item_ids={slot_attachment_1='fixture_surplus'}}} end
 disk=copy(settings_data)
 assert(A.enter_operative_selection(mod),'entry did not arm')
 for i=1,800 do pump() end
 print('SALE_RESULT|calls='..delete_calls..'|acks='..delete_acks..'|wallet='..wallet.balance.amount..'|owner='..tostring(F.discard_owner()))
 equal(native_entries,0);equal(delete_calls,protected and 0 or 1);equal(delete_acks,delete_calls)
 equal(wallet.balance.amount,protected and 1000 or 1025);equal(live_gear.fixture_surplus~=nil,not not protected)
 for i=1,3 do assert(live_gear['fixture_curio_keeper_'..i],'keeper lost')end
 local receipts=disk._betterinventory_cleanup_receipts_next28;assert(not receipts or not next(receipts),'sale receipt not settled')
 equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false)
 if original then local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(original,entry.offer_receipts),'historical rows changed');assert(S.rotation_persisted105(mod,root))end
 if shared then assert(live_gear.fixture_unknown_shared,'unknown shared gear lost')end
end
cases.C2_curio_sale_scheduler=function()run_curio_sale(false)end
cases.C2_curio_protected_scheduler=function()run_curio_sale(true)end
cases.C2_curio_shared_retained_scheduler=function()run_curio_sale(false,nil,true)end
cases.C2_curio_old_bound_scheduler=function()run_curio_sale(false,'valid',true)end
cases.C2_curio_old_missing_scope_scheduler=function()run_curio_sale(false,'missing',true)end
cases.C2_curio_old_contradictory_scheduler=function()run_curio_sale('history','contradictory',true)end
cases.C2_curio_old_same_kind_scheduler=function()run_curio_sale('history','curio',true)end
cases.M0_manual_lost_decoration_scheduler=function()
 manual_offer=Offer.new(new_offer._store_front,{offerId='fixture_manual_offer',state='active',sku={category='item_instance'},description={id=master,gearId='fixture_manual_preview',gear_id='fixture_manual_preview',overrides={}},price={id='fixture_manual_price',validFrom=server-1000,validTo=boundary,amount={type='credits',amount=100}}},true)
 lost_decoration=true
 local manual=service:purchase_item(manual_offer)
 for i=1,20 do pump() end
 equal(manual_entries,1,'manual native entry');equal(native_ack,1);equal(wallet.balance.amount,900)
 equal(manual:is_rejected(),true,'original decoration failure preserved');assert(live_gear.fixture_acquired_1,'native gear absent');equal(F.discard_owner(),nil,'manual fence not released')
 lost_decoration=false;local initial_reads=raw_reads
 assert(A.enter_operative_selection(mod),'entry did not arm')
 for i=1,800 do pump() end
 assert(raw_reads>initial_reads,'no fresh authoritative snapshot');equal(native_entries,0,'duplicate auto purchase after native manual ACK');equal(wallet.balance.amount,900);equal(F.discard_owner(),nil)
 local seen=false;for _,event in ipairs(events)do if event:find('status=REJECTED reason=NO_COLLECTION_GAP_OR_REPLACEMENT_GAIN',1,true) then seen=true end end;assert(seen,'actual policy did not observe manual keeper')
 print('HANDOFF_RESULT|manual='..manual_entries..'|native_ack='..native_ack..'|auto='..native_entries..'|fresh_reads='..(raw_reads-initial_reads)..'|wallet='..wallet.balance.amount)
end
cases.E1_paid_history_unknown_scheduler=function()
 local old=setup_old_rows('missing',2)
 assert(A.enter_operative_selection(mod),'entry did not arm');for i=1,800 do pump() end
 equal(native_entries,0);equal(wallet.balance.amount,1000);local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(old,entry.offer_receipts),'historical rows changed');assert(S.rotation_persisted105(mod,root));equal(F.discard_owner(),nil)
 local seen=false;for _,event in ipairs(events)do if event:find('PURCHASE_SCOPE_UNKNOWN110',1,true) then seen=true end end;assert(seen,'expected scope protection missing')
 print('HISTORY_RESULT|entries='..native_entries..'|wallet='..wallet.balance.amount..'|rows=2 unchanged')
end
local function run_weapon_sale(protected)
 settings_data.automatic_curio_godroll_cleanup_weaker_copies=true;settings_data.automatic_non_godroll_migration32=true
 live_gear.fixture_keeper=gear('fixture_keeper',W1,owner,slots,{base_stats=copy(stat_rows),baseItemLevel=260})
 live_gear.fixture_surplus=gear('fixture_surplus',W1,owner,slots,{base_stats=copy(stat_rows),baseItemLevel=200,fixture_grade='ordinary_weapon'})
 if protected then chars[other].profile_presets={preset={loadout_item_ids={slot_primary='fixture_surplus'}}} end
 disk=copy(settings_data)
 assert(A.enter_operative_selection(mod),'entry did not arm')
 for i=1,800 do pump() end
 print('WEAPON_SALE_RESULT|calls='..delete_calls..'|acks='..delete_acks..'|wallet='..wallet.balance.amount..'|owner='..tostring(F.discard_owner()))
 equal(native_entries,0);equal(delete_calls,protected and 0 or 1);equal(delete_acks,delete_calls)
 equal(wallet.balance.amount,protected and 1000 or 1025);equal(live_gear.fixture_surplus~=nil,protected)
 assert(live_gear.fixture_keeper,'keeper lost');local receipts=disk._betterinventory_cleanup_receipts_next28;assert(not receipts or not next(receipts),'sale receipt not settled')
 equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false)
end
cases.C1_weapon_sale_scheduler=function()run_weapon_sale(false)end
cases.C1_weapon_protected_scheduler=function()run_weapon_sale(true)end
local function run_graph(competing,change)
 local Store=mod:io_dofile(pfx..'curio_store')
 local actual=assert(Store.shared_quota117);local count,revalidated,invalidated=0,0,0
 local first,changed=false,false
 Store.shared_quota117=function(...)
  local proof=actual(...);if proof then
   count=count+1
   if not first then
    first=copy(proof);equal(proof.possible_max,2,'two available shared vertices');equal(proof.confirmed_max,2,'two legal shared vertices')
    equal(proof.target_max,1);equal(proof.target_min_at_max,0)
    equal(proof.target_need,competing and 1 or 2);assert(proof.reserved.fixture_fixed and proof.reserved.fixture_fixed.owner==other)
    assert(proof.edges.fixture_a[owner]=='confirmed' and proof.edges.fixture_a[other]=='confirmed')
    assert(not proof.edges.fixture_a[profiles[3].character_id]);assert(proof.edges.fixture_b[profiles[3].character_id]=='confirmed')
    assert(not proof.edges.fixture_b[owner] and not proof.edges.fixture_unavailable)
   end
   print('GRAPH117|slots='..proof.slots..'|positive='..proof.confirmed_max..'|possible='..proof.possible_max..'|target_max='..proof.target_max..'|need='..proof.target_need)
  end;return proof
 end
 local original=Store.revalidate_collection110
 Store.revalidate_collection110=function(...)
  revalidated=revalidated+1
  if change and not changed then
   changed=true
   for i=1,3 do local id='fixture_new_other_'..i;live_gear[id]=gear(id,MASTER,profiles[3].character_id,slots,{perks={{id='fixture_perk',rarity=1}}})end
  end
  return original(...):next(function(v)if not v then invalidated=invalidated+1 end;return v end)
 end
 for i=1,(competing and 2 or 1) do local id='fixture_owned_'..i;live_gear[id]=gear(id,MASTER,owner,slots,{perks={{id='fixture_perk',rarity=1}}})end
 live_gear.fixture_a=gear('fixture_a',MASTER,nil,slots,{archetypes={'veteran','zealot'},breeds={'human'},characterLevel=5})
 live_gear.fixture_b=gear('fixture_b',MASTER,nil,slots,{archetypes={'zealot','ogryn'},breeds={'human','ogryn'},characterLevel=5})
 live_gear.fixture_fixed=gear('fixture_fixed',MASTER,nil,slots,{archetypes={'zealot'},breeds={'human'}})
 live_gear.fixture_unavailable=gear('fixture_unavailable',MASTER,nil,slots,{characterLevel=31})
 chars[other].profile_presets={preset={loadout_item_ids={slot_attachment_1='fixture_fixed'}}}
 assert(A.enter_operative_selection(mod),'entry did not arm')
 for i=1,800 do pump() end
 assert(first and count>0,'actual scheduler did not construct quota graph')
 if change then assert(invalidated>0,'relevant matching projection change was not vetoed');equal(native_entries,0);equal(wallet.balance.amount,1000)
 elseif competing then equal(native_entries,0);equal(revalidated,0);equal(wallet.balance.amount,1000)
 else equal(native_entries,1);equal(native_ack,1);assert(revalidated>0);equal(wallet.balance.amount,900)
  local e,known=S.journal_status42(mod);assert(known);local found;for _,r in pairs(e.offer_receipts) do if r.offer_id==new_offer.offerId then found=r end end;assert(found and found.status=='PURCHASE_SETTLED')
 end
 for _,id in ipairs({'fixture_a','fixture_b','fixture_fixed','fixture_unavailable'})do assert(live_gear[id] and live_gear[id].characterId==nil,'physical shared ownership changed') end
 equal(delete_calls,0);equal(F.discard_owner(),nil);equal(G.has_pending(),false)
 print('GRAPH_RESULT|proofs='..count..'|revalidations='..revalidated..'|invalidated='..invalidated..'|entries='..native_entries..'|wallet='..wallet.balance.amount)
end
cases.A2_curio_overlap_gap_scheduler=function()run_graph(false,false)end
cases.A2_curio_overlap_competing_scheduler=function()run_graph(true,false)end
cases.A2_curio_overlap_changed_scheduler=function()run_graph(false,true)end
local function typed_history(overlap,n)
 local rows=setup_old_rows('curio',n)
 for i,r in pairs(rows) do
  r.save_account68=saved;r.dispatch105='ENTERED';r.attempt105='1797240000000_1';r.intent='I105_'..r.offer_fingerprint..'_'..r.attempt105
  r.wallet112={version=1,owner=overlap and account or other,scope=overlap and 'account' or other,currency='credits',quote=100,sequence=4,transaction='fixture_old_transaction'}
 end
 settings_data[key]={schema_version=4,accounts={[account]={offer_receipts=copy(rows)}}};disk=copy(settings_data)
 local e,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.same105(rows,e.offer_receipts));assert(S.rotation_persisted105(mod,root))
 assert(A.enter_operative_selection(mod),'entry did not arm');for i=1,800 do pump() end
 e,known,why,_,_,root=S.journal_status42(mod);assert(known,why)
 for k,r in pairs(rows) do assert(S.same105(r,e.offer_receipts[k]),'typed legacy row changed') end
 equal(native_entries,overlap and 0 or 1);equal(wallet.balance.amount,overlap and 1000 or 900);equal(F.discard_owner(),nil);equal(G.has_pending(),false)
 if not overlap then local found;for _,r in pairs(e.offer_receipts)do if r.offer_id==new_offer.offerId then found=r end end;assert(found and found.status=='PURCHASE_SETTLED')end
 print('TYPED_WALLET_RESULT|overlap='..tostring(overlap)..'|rows='..n..'|unchanged=true|entries='..native_entries..'|wallet='..wallet.balance.amount)
end
cases.E1_disjoint_wallet_scheduler=function()typed_history(false,2)end
cases.E1_overlap_wallet_scheduler=function()typed_history(true,2)end
cases.E1_disjoint_wallet11_scheduler=function()typed_history(false,11)end
-- Execute only the new cases in this file. The pinned OFF116 fixture is run separately.
for name in pairs(cases)do if not name:find('A2_curio_overlap',1,true) and not name:find('E1_disjoint_wallet',1,true) and name~='E1_overlap_wallet_scheduler' then cases[name]=nil end end
if which=='__list__' then for name in pairs(cases)do print(name)end;return end
local ok,why=xpcall(assert(cases[which],which),debug.traceback);if not ok then error(why,0)end
print('OFF117|'..which..'|PASS|runtime='.._VERSION..'|native_mock_calls='..native_entries)
