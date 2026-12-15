-- OFF118 shared quota and legacy wallet menu integration. Synthetic only.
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
local graph_case=true
if graph_case then
 registry[MASTER].archetypes=nil;registry[MASTER].breeds=nil;registry[W1].archetypes={'veteran','zealot'};registry[W1].breeds={'human'}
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
local function run_reservation(competing,change)
 -- Same account, eight profiles and three actual archetype names. An active
 -- native reference is a fixed reservation, not native character ownership.
 local cslots={'slot_attachment_1','slot_attachment_2','slot_attachment_3'}
 live_gear.fixture_fixed_curio=gear('fixture_fixed_curio',MASTER,nil,cslots,{archetypes={'veteran','zealot'},breeds={'human'},characterLevel=5})
 live_gear.fixture_fixed_weapon=gear('fixture_fixed_weapon',W1,nil,{'slot_primary'},{})
 if not competing then
  characters[2].inventory={slot_attachment_1='fixture_fixed_curio',slot_primary='fixture_fixed_weapon'}
  profiles[2].loadout_item_ids=copy(characters[2].inventory)
 end
 if master==MASTER then
  for i=1,2 do local id='fixture_owned_'..i;live_gear[id]=gear(id,MASTER,owner,cslots,{perks={{id='fixture_perk',rarity=1}}})end
 end
 local Store=mod:io_dofile(pfx..'curio_store');local original=Store.revalidate_collection110;local checked,denied=0,0
 Store.revalidate_collection110=function(...)
  checked=checked+1
  if change and checked==1 then
   characters[2].inventory={};profiles[2].loadout_item_ids={}
  end
  return original(...):next(function(v)if not v then denied=denied+1 end;return v end)
 end
 assert(A.enter_operative_selection(mod),'entry did not arm')
 for i=1,800 do pump() end
 print('RESERVATION118|domain='..master..'|competing='..tostring(competing)..'|changed='..tostring(change)..'|checked='..checked..'|denied='..denied..'|entries='..native_entries..'|wallet='..wallet.balance.amount)
 if change then assert(checked>0 and denied>0,'released fixed reference was not revalidated');equal(native_entries,0)
 elseif competing then equal(native_entries,0)
 else equal(native_entries,1,'fixed shared UUID cannot fill both native profiles');equal(native_ack,1);equal(wallet.balance.amount,900)
  local e,known=S.journal_status42(mod);assert(known);local found;for _,r in pairs(e.offer_receipts)do if r.offer_id==new_offer.offerId then found=r end end;assert(found and found.status=='PURCHASE_SETTLED')
 end
 for _,id in ipairs({'fixture_fixed_curio','fixture_fixed_weapon'}) do assert(live_gear[id] and live_gear[id].characterId==nil,'native ownership changed')end
 equal(delete_calls,0);equal(F.discard_owner(),nil);equal(G.has_pending(),false)
end
local cases={}
cases.A2_curio_fixed_native_reservation=function()run_reservation(false,false)end
cases.A2_weapon_fixed_native_reservation=function()run_reservation(false,false)end
cases.A2_curio_reservation_released=function()run_reservation(false,true)end
cases.A2_weapon_reservation_released=function()run_reservation(false,true)end
cases.A2_curio_unreserved_competing=function()run_reservation(true,false)end
cases.A2_weapon_unreserved_competing=function()run_reservation(true,false)end
if which=='__list__' then for name in pairs(cases)do print(name)end;return end
local ok,why=xpcall(assert(cases[which],which),debug.traceback);if not ok then error(why,0)end
print('OFF118|'..which..'|PASS|runtime='.._VERSION)
