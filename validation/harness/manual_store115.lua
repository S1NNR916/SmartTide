-- Isolated manual store production regression; no network or private state.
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
function mod:io_dofile(path)
 assert(path:sub(1,#pfx-16)==pfx:sub(1,#pfx-16) and not path:find('..',1,true),'unexpected mod path '..tostring(path))
 if not memo[path] then memo[path]=assert(loadfile(install..'/mods/'..path..'.lua'))() end
 return memo[path]
end
function mod:hook(t,k,fn) local original=t[k];t[k]=function(...)return fn(original,...)end end
function mod:get_name()return 'BetterInventory' end
function mod:get(k)return copy(settings_data[k])end
function mod:set(k,v)settings_data[k]=copy(v)end
function mod:persistent_table(k,v)if not persist[k] then persist[k]=copy(v or {})end;return persist[k]end
function mod:info()end
function mod:warning(fmt,...) print('MOD_WARNING|'..string.format(fmt,...)) end
function mod:error(fmt,...) print('MOD_ERROR|'..string.format(fmt,...)) end
local dmf={save_unsaved_settings_to_file=function()disk=copy(settings_data)end,_get_setting_value=function(name,key)assert(name=='BetterInventory');return settings_data[key]end}
-- External UI grade port: the fixture supplies native-shaped grade verdicts.
-- This is NOT a God Stat Checker execution/grade test.
local checker={get_verdict_for_archetype=function(item)
 if item.fixture_grade=='strict' then return {curio=true,status='god',matched_index=1} end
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
 local d={name=name,item_type=typ,slots=slots,rarity=3,baseItemLevel=300,characterLevel=1,breeds={'human'},archetypes={'veteran'}}
 for k,v in pairs(extra or {}) do d[k]=v end;return d
end
local registry={}
registry[MASTER]=definition(MASTER,'GADGET',{'slot_attachment_1','slot_attachment_2','slot_attachment_3'},
 {traits={{id=TRAIT,value=1}},fixture_grade='strict'})
registry[W1]=definition(W1,'WEAPON_RANGED',{'slot_primary'},{parent_pattern='fixture_weapon_p1',weapon_template='fixture_weapon_p1_m1'})
registry[W2]=definition(W2,'WEAPON_RANGED',{'slot_primary'},{parent_pattern='fixture_weapon_p1',weapon_template='fixture_weapon_p1_m2'})
registry[SKIN]=definition(SKIN,'WEAPON_SKIN',{'slot_weapon_skin'},{weapon_template='fixture_weapon_p1_m1'})
registry[TRAIT]={name=TRAIT,item_type='TRAIT',trait=HEALTH}
local cache={get_cached=function()return registry end,get_version=function()return 7 end}
local profiles,characters,chars={},{},{}
for i=1,8 do local id='fixture_char_'..i
 profiles[i]={character_id=id,name=id,current_level=30,archetype={name='veteran',breed='human'},loadout_item_ids={}}
 characters[i]={id=id,inventory={}};chars[id]={presets={}}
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
Managers={backend=backend,data_service=ds,save={save_data_account_id=function()return saved end,data=function()return copy(saves)end}}
mock_module('scripts/utilities/items',{expertise_level=function(item)return item.baseItemLevel end})
mock_module('scripts/utilities/profile_utils',{})
mock_module('scripts/settings/equipment/weapon_templates/weapon_templates',{})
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
local function setup_history(n,variant)
 local rows={}
 for i=1,n do
  local oid='old_offer_'..i
  local r={character_id=other,offer_id=oid,intent='INTENT_fixture_'..i,store='credit',store_catalogue='personal',rotation=1797242400000,status='PURCHASE_PENDING',gear_ids={},purchase_kind68='godroll',source_master68=W1,source_template68='fixture_weapon_p1_m1',reason='POST_WILL_DISPATCH'}
  if variant=='conflicting' then r.save_account68='different_save' elseif variant=='valid' or variant=='missing_character' or variant=='missing_offer' or variant=='missing_intent' then r.save_account68=saved end
  if variant=='missing_character' then r.character_id=nil elseif variant=='missing_offer' then r.offer_id=nil elseif variant=='missing_intent' then r.intent=nil end
  rows[other..'|credit|R1797242400000|'..oid]=r
 end
 local root={schema_version=4,accounts={[account]={offer_receipts=rows}}}
 settings_data[key]=copy(root);disk=copy(settings_data)
 local entry,known,why,_,_,logical=S.journal_status42(mod);assert(known,why);assert(S.same105(entry.offer_receipts,rows));assert(S.rotation_persisted105(mod,logical),'fixture durable preimage unavailable')
 return root
end
local original_calls=0
local native_entries=0
local native_ack=0
local raw_transport,decorated,source_promise
local delayed_wallet,listener_failure,throw_before_original,throw_after_offer
local created,craft_created,invalidated=0,0,0
local wallet={owner=account,balance={type='credits',amount=1000},lastTransactionId=4}
local StoreService=require('scripts/managers/data_service/services/store_service')
local Offer=require('scripts/backend/utilities/offer')
local service=setmetatable({},StoreService);ds.store=service;ds.crafting={}
local function wallet_result()return {by_type=function(_,t)assert(t==wallet.balance.type);return wallet end}end
function service:combined_wallets()return delayed_wallet or Promise.resolved(wallet_result())end
function service:account_wallets()return self:combined_wallets()end
function service:invalidate_wallets_cache()invalidated=invalidated+1 end
function ds.gear:on_gear_created(id,g)created=created+1;live_gear[id]=copy(g)end
function ds.gear:invalidate_gear_cache()invalidated=invalidated+1 end
function ds.crafting:on_gear_created(id,g)craft_created=craft_created+1;assert(live_gear[id])end
local front={account_id=account,character_id=owner,wallet_owner=account,data={name='fixture_credit_store',catalog={id='fixture_catalog'}},_on_interaction=function(_,op)assert(op=='purchase')end}
local function make_offer(personal)
 return Offer.new(front,{offerId='new_offer',description={},price={id='new_price',validFrom=server-1000,validTo=server+1000,amount={type=wallet.balance.type,amount=100}}},personal~=false)
end
local offer=make_offer(true)
local function native_reject(description)return {code=400,description=description}end
function backend:title_request(url,req)
 native_entries=native_entries+1
 assert(req.method=='POST');assert(url:find('/store/'..account..'/wallets/'..wallet.owner..'/purchases',1,true))
 local b=req.body;assert(b.storeName==front.data.name and b.catalogId==front.data.catalog.id and b.characterId==owner)
 assert(b.latestTransactionId==wallet.lastTransactionId)
 assert((offer._is_personal and b.offerId==offer.offerId and b.priceId==nil) or (not offer._is_personal and b.priceId==offer.price.id and b.offerId==nil))
 raw_transport=Promise.new();return raw_transport
end
local orig_purchase=StoreService.purchase_item
local orig_wallet=StoreService.purchase_item_with_wallet
local orig_decorate=StoreService._decorate_item_purchase_promise
StoreService.purchase_item=function(self,...)original_calls=original_calls+1;decorated=orig_purchase(self,...);return decorated end
StoreService.purchase_item_with_wallet=function(self,...)
 original_calls=original_calls+1
 if throw_before_original then error('fixture_before_native_throw',0) end
 if throw_after_offer then local o,w=...;o:make_purchase(w);error('fixture_after_offer_throw',0) end
 decorated=orig_wallet(self,...);return decorated
end
StoreService._decorate_item_purchase_promise=function(self,p,...)
 source_promise=p;local result=orig_decorate(self,p,...)
 if listener_failure then result.next=function()error('fixture_observer_enrollment_error',0)end;p.next=function()error('fixture_source_observer_error',0)end end
 return result
end
assert(G.install_hooks(mod),'production hooks did not install')
local function pump()Promise.update(0,now);G.poll_manual108();Promise.update(0,now)end
local function equal(a,b,msg)assert(a==b,(msg or 'value')..': expected '..tostring(b)..', got '..tostring(a))end
local function fail_reason(p,code,why)pump();equal(p:is_rejected(),true,'expected rejection');equal(p.value.code,code);if why then equal(p.value.description,why)end end
local function success_native()
 assert(raw_transport and raw_transport:is_pending());local amount=offer.price.amount.amount
 if wallet.balance.amount<amount or not offer:is_valid_at(server) then raw_transport:reject(native_reject('native_validation'));return end
 native_ack=native_ack+1;raw_transport:resolve({body={amount={type=wallet.balance.type,amount=amount},items={{uuid='new_gear_'..native_ack,gearId='new_gear_'..native_ack,characterId=owner,masterDataInstance={id=W1}}}}})
end
local function idle()equal(F.discard_owner(),nil,'owner leak');equal(G.has_pending(),false,'pending leak');equal(G.wallet_pending66(),false,'wallet leak')end
local function invariant(pre)
 local _,known,why,_,_,current=S.journal_status42(mod);assert(known,why);assert(S.same105(current,pre),'historical journal changed');assert(S.rotation_persisted105(mod,current),'journal not durable')
end
local function positive(n,variant,with_wallet,personal)
 local pre=setup_history(n,variant);offer=make_offer(personal)
 local p=with_wallet and service:purchase_item_with_wallet(offer,wallet) or service:purchase_item(offer)
 pump()
 if p:is_rejected() then print('MANUAL_REJECT|'..tostring(p.value.code)..'|'..tostring(p.value.description)..'|original='..original_calls..'|entries='..native_entries) end
 equal(original_calls,1,'original call');equal(native_entries,1,'native entry');equal(p,decorated,'original Promise identity');equal(F.discard_owner(),'native_store_manual99');assert(G.has_pending() and G.wallet_pending66())
 local second=service:purchase_item(offer);fail_reason(second,'better_inventory_store_conflict','native_store_unsettled');equal(original_calls,1);equal(native_entries,1)
 success_native();pump();equal(p:is_fulfilled(),true);equal(wallet.balance.amount,900);equal(wallet.lastTransactionId,5);equal(native_ack,1);equal(created,1);equal(craft_created,1);assert(live_gear.new_gear_1);idle();invariant(pre)
 print('RESULT|manual|original='..original_calls..'|native='..native_entries..'|ack='..native_ack..'|wallet=1000->900|gear=1|old_rows='..n..'|owner=RELEASED')
end
local cases={}
cases.baseline_missing_scope=function()positive(2,'missing',false,true)end
cases.old11=function()positive(11,'missing',true,true)end
cases.no_history=function()positive(0,'missing',false,true)end
cases.conflicting=function()positive(2,'conflicting',true,true)end
cases.missing_character=function()positive(2,'missing_character',false,true)end
cases.missing_offer=function()positive(2,'missing_offer',false,true)end
cases.missing_intent=function()positive(2,'missing_intent',false,true)end
cases.nonpersonal=function()wallet.balance.type='aquilas';positive(2,'missing',false,false)end
cases.true_writer=function()
 local pre=setup_history(2,'missing');local native=Promise.new();G.observe_penance_write67(native)
 fail_reason(service:purchase_item(offer),'better_inventory_store_conflict','native_writer');equal(native_entries,0);equal(original_calls,0);native:resolve({});pump();idle();invariant(pre)
end
cases.true_owner=function()
 local pre=setup_history(2,'missing');local lease=assert(F.acquire_account_operation('fixture_other_writer',nil));fail_reason(service:purchase_item(offer),'better_inventory_store_conflict','unretired_owner');equal(native_entries,0);equal(F.discard_owner(),'fixture_other_writer');assert(F.release_account_operation('fixture_other_writer',lease));idle();invariant(pre)
end
cases.native_reject=function()
 local pre=setup_history(2,'missing');wallet.balance.amount=10;local p=service:purchase_item(offer);pump();equal(original_calls,1);equal(native_entries,1);success_native();fail_reason(p,400,'native_validation');equal(wallet.balance.amount,10);equal(created,0);assert(invalidated>=2);idle();invariant(pre)
end
cases.stale_offer=function()
 local pre=setup_history(2,'missing');offer.price.validTo=server-1;local p=service:purchase_item(offer);pump();equal(original_calls,1);equal(native_entries,1);success_native();fail_reason(p,400,'native_validation');equal(wallet.balance.amount,1000);equal(created,0);idle();invariant(pre)
end
cases.cancel=function()
 local pre=setup_history(2,'missing');local p=service:purchase_item_with_wallet(offer,wallet);pump();equal(native_entries,1);p:cancel();pump();assert(G.has_pending());fail_reason(service:purchase_item(offer),'better_inventory_store_conflict','native_store_unsettled');success_native();pump();equal(wallet.balance.amount,900);equal(created,1);equal(native_entries,1);idle();invariant(pre)
end
cases.throw=function()
 local pre=setup_history(2,'missing');throw_before_original=true
 local ok,err=pcall(service.purchase_item_with_wallet,service,offer,wallet);assert(not ok and tostring(err):find('fixture_before_native_throw',1,true));equal(native_entries,0);idle();invariant(pre)
end
cases.same_old_offer=function()
 local pre=setup_history(2,'missing');offer.offerId='old_offer_1';local p=service:purchase_item_with_wallet(offer,wallet);pump();equal(native_entries,1);success_native();pump();assert(p:is_fulfilled());equal(wallet.balance.amount,900);idle();invariant(pre)
end
cases.bad_account=function()
 local pre=setup_history(2,'missing');front.account_id='stale_account';fail_reason(service:purchase_item(offer),'better_inventory_store_conflict','native_store_scope');equal(native_entries,0);idle();invariant(pre)
end
cases.optional_read=function()
 local pre=setup_history(2,'missing')
 local CP=mod:io_dofile(pfx..'curio_profiles')
 Managers.state={game_mode={game_mode_name=function()return 'hub'end}}
 local raw=Promise.new();function ds.profiles:fetch_all_profiles()return raw end
 CP.request_profile_discovery(true);CP.update(mod,2,false)
 assert(CP.discovery_inflight() and A.active_read_request_count()>0,'actual optional read not admitted')
 local p=service:purchase_item(offer);pump();equal(original_calls,1);equal(native_entries,1)
 equal(CP.discovery_inflight(),false,'optional read owner not retired');equal(A.active_read_request_count(),0)
 raw:resolve({profiles=profiles,gear={}});pump();equal(mod:get('_automatic_curio_known_characters'),nil,'late optional read committed')
 success_native();pump();assert(p:is_fulfilled());idle();invariant(pre)
end
cases.stale_wallet_context=function()
 local pre=setup_history(2,'missing');delayed_wallet=Promise.new()
 local p=service:purchase_item(offer);pump();equal(original_calls,1);equal(native_entries,0);assert(G.has_pending())
 backend._initialize_promise={};delayed_wallet:resolve(wallet_result());fail_reason(p,'better_inventory_store_conflict','native_store_scope');equal(native_entries,0);idle();invariant(pre)
end
cases.changed_quote=function()
 local pre=setup_history(2,'missing');delayed_wallet=Promise.new()
 local p=service:purchase_item(offer);pump();equal(original_calls,1);equal(native_entries,0)
 offer.price.amount.amount=200;delayed_wallet:resolve(wallet_result());fail_reason(p,'better_inventory_store_conflict','native_store_scope');equal(native_entries,0);idle();invariant(pre)
end
cases.callback_enrollment_failure=function()
 local pre=setup_history(2,'missing');listener_failure=true
 local p=service:purchase_item_with_wallet(offer,wallet);pump();equal(p,decorated);equal(native_entries,1);assert(G.has_pending())
 success_native();pump();assert(p:is_fulfilled());equal(wallet.balance.amount,900);equal(created,1);idle();invariant(pre)
end
cases.post_offer_throw=function()
 local pre=setup_history(2,'missing');throw_after_offer=true
 local ok,err=pcall(service.purchase_item_with_wallet,service,offer,wallet);assert(not ok and tostring(err):find('fixture_after_offer_throw',1,true),'unexpected throw: '..tostring(err));equal(native_entries,1)
 assert(G.has_pending(),'possible native entry was released prematurely');fail_reason(service:purchase_item(offer),'better_inventory_store_conflict','native_store_unsettled')
 success_native();pump();equal(wallet.balance.amount,900);equal(created,0);idle();invariant(pre)
end
cases.reconfigure_inflight=function()
 local pre=setup_history(2,'missing');local p=service:purchase_item(offer);pump();assert(G.has_pending());equal(native_entries,1)
 G.configure({mod=mod});assert(G.has_pending());fail_reason(service:purchase_item(offer),'better_inventory_store_conflict','native_store_unsettled')
 success_native();pump();assert(p:is_fulfilled());equal(native_entries,1);equal(created,1);idle();invariant(pre)
end
cases.no_journal_port=function()
 local pre=setup_history(2,'missing');local getter=dmf._get_setting_value;dmf._get_setting_value=nil
 local p=service:purchase_item(offer);pump();equal(native_entries,1);success_native();pump();assert(p:is_fulfilled());idle()
 dmf._get_setting_value=getter;invariant(pre)
end
cases.absent_save_journal=function()
 settings_data[key]=nil;disk=copy(settings_data);Managers.save=nil
 local p=service:purchase_item(offer);pump();equal(native_entries,1);success_native();pump();assert(p:is_fulfilled());idle();equal(settings_data[key],nil)
end
cases.automation_enabled=function()
 settings_data.enable_automatic_curio_acquisition=true;positive(2,'missing',false,true)
end
cases.automation_disabled=function()
 settings_data.enable_automatic_curio_acquisition=false;positive(2,'missing',true,true)
end
cases.no_history_missing_root=function()
 settings_data[key]=nil;disk=copy(settings_data)
 local p=service:purchase_item(offer);pump();equal(native_entries,1);success_native();pump();assert(p:is_fulfilled());idle();equal(settings_data[key],nil)
end
cases.marks_wallet=function()wallet.balance.type='marks';positive(2,'missing',false,true)end
local run=assert(cases[which],which);run();print('PASS|'..which..'|original='..original_calls..'|entries='..native_entries..'|acks='..native_ack..'|gear='..created..'|wallet='..wallet.balance.amount)
