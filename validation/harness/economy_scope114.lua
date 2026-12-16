-- OFF114 isolated production-component regression suite. Only synthetic state.
-- Native MasterItems, Promise, slot settings, real CurioLedger/CurioStore,
-- CurioCollection51, receipt validator/codec and account fence are loaded.
-- The game engine, native services, UI grade port and DMF storage are fixtures.
-- No game, actual account, HTTP, console logs, or user files are accessed.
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
 assert(path:sub(1,#pfx)==pfx,'unexpected mod path '..tostring(path))
 if not memo[path] then memo[path]=assert(loadfile(install..'/mods/'..path..'.lua'))() end
 return memo[path]
end
function mod:get_name()return 'BetterInventory' end
function mod:get(k)return copy(settings_data[k])end
function mod:set(k,v)settings_data[k]=copy(v)end
function mod:persistent_table(k,v)if not persist[k] then persist[k]=copy(v or {})end;return persist[k]end
function mod:info()end
function mod:warning()end
function mod:error()end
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
mock_module('scripts/settings/equipment/weapon_templates/weapon_templates',{})
mock_module('scripts/utilities/mastery',{}) -- mastery not exercised by these cases
mock_module('scripts/settings/item/crafting_settings',{}) -- no crafting invoked
mock_module('scripts/settings/buff/buff_templates',{[HEALTH]={stat_buffs={max_health_modifier=.21},localization_info={max_health_modifier='percentage'}}})
local M=require('scripts/backend/master_items')
local L=mod:io_dofile(pfx..'curio_ledger')
local S=mod:io_dofile(pfx..'cleanup_safety28')
local C=mod:io_dofile(pfx..'curio_store')
local G=mod:io_dofile(pfx..'account_mutation_guard')
G.configure({mod=mod})
mod.penance_wallet_generation74=G.wallet_generation66
mod.penance_inventory_generation67=function()return epoch_generation end
mod.background_gear_mutation75=function()return 0 end
mod.physical_domain113=L.domain113
mod.physical_primary112=C.primary_trait
mod.physical_plan109=function()local entry,known=S.journal_status42(mod);if known then for _,r in pairs(entry.offer_receipts)do if L.offer_pending(r)then return 'SCOPED'end end;return 'CLEAR'end end
mod.physical_live110=function(e)return L.live109(mod,e)end
mod.physical_roster109=function(e,x)return L.roster109(mod,e,x)end
mod.physical_roster_read111=function(e,x,t)return L.roster_read111(mod,e,x,t)end
mod.physical_seal111=function(e)return L.seal111(mod,e)end
mod.physical_coverage111=function(e,s,g,o,k,p,t,tr,op)return L.coverage111(mod,e,s,g,o,k,p,t,tr,op)end
mod.background_process75=function(_,current,fn)assert(current(),'stale background fixture');return Promise.resolved(fn(function()assert(current(),'stale tick')end))end
local function call(object,method,...)return method(object,...)end
local function current(_,token)return token==1 end
C.configure({context_is_current=current,call_promise=call,track_read_promise=function(p)return p end,
 profile_is_enabled=function(_,p)return p.current_level>=1 end,
 archetype_name=function(p)return p.archetype.name end,character_name=function(p)return p.name end,
 localized_class_name=function(p)return p.archetype.name end,server_time=function()return server end,
 offer_fingerprint=L.offer_fingerprint,offer_transaction_fingerprint=L.offer_transaction_fingerprint,
 rejected=Promise.rejected})
L.configure({server_time=function()return server end,account_key=function()return account end,enabled=function()return true end})
local key='_automatic_curio_rotation_history'
local function setroot(rows)
 settings_data[key]={schema_version=4,accounts={[account]={offer_receipts=copy(rows or {})}}}
 disk=copy(settings_data)
end
setroot({})
local function snapshot(g)
 local e=assert(L.epoch109(mod),'epoch unavailable')
 local x={gear=g,profiles=copy(profiles),characters111=copy(characters)}
 local s=assert(L.roster109(mod,e,x),'roster unavailable')
 return e,s,x
end
local function equal(a,b,msg)assert(a==b,(msg or 'value')..': expected '..tostring(b)..', got '..tostring(a))end
local function classify(r,domain,kind)
 local d,k,reason=L.domain113(r,registry)
 equal(d,domain,reason);equal(k,kind,reason)
end
local function candidate(e,s,x,shared)
 return {character_id=owner,profile=profiles[1],kind='curio',primary_trait=HEALTH,primary_value=21,
  curio_is_godroll=true,curio_variant_id=MASTER,scope111=s,frontier109=e,owner109=owner,shared113=shared,
  collection110={roster=s,gear=x.gear,profiles=x.profiles},plan_mode112=mod.physical_plan109()}
end
local cases={}
cases.A1_effective_native=function()
 local r=gear('fixture_skin',SKIN,nil,{'slot_primary','slot_weapon_skin'},{slots={'slot_weapon_skin'},traits={},perks={}})
 local nativeitem=assert(M.get_item_instance(copy(r),r.uuid));equal(nativeitem.item_type,'WEAPON_SKIN');equal(nativeitem.slots[1],'slot_weapon_skin')
 classify(r,'NON_ECONOMIC','WEAPON_SKIN')
 r=gear('fixture_weapon',W1,nil,{'slot_weapon_skin','slot_attachment_2'},{slots={'slot_secondary'}})
 nativeitem=assert(M.get_item_instance(copy(r),r.uuid));equal(nativeitem.slots[1],'slot_secondary');equal(nativeitem.item_type,'WEAPON_RANGED')
 classify(r,'WEAPON','WEAPON_RANGED');assert(L.materialize112(mod,L.epoch109(mod),r,r.uuid))
 r=gear('fixture_curio',MASTER,nil,{'slot_weapon_skin'},{slots={'slot_attachment_2'}})
 nativeitem=assert(M.get_item_instance(copy(r),r.uuid));equal(#nativeitem.slots,3);equal(nativeitem.slots[1],'slot_attachment_2')
 classify(r,'CURIO','GADGET');assert(L.materialize112(mod,L.epoch109(mod),r,r.uuid))
 classify(gear('fixture_missing','missing',nil,{'slot_weapon_skin'},{traits={},perks={}}),'NON_ECONOMIC',nil)
 classify(gear('fixture_missing','missing',nil,{'slot_weapon_skin'},{item_type='UNFAMILIAR'}),'UNKNOWN',nil)
 classify(gear('fixture_unknown',W1,nil,{'slot_primary'},{item_type='UNFAMILIAR'}),'UNKNOWN',nil)
 classify(gear('fixture_conflict',W1,nil,{'slot_primary'},{item_type='GADGET'}),'UNKNOWN',nil)
 classify(gear('fixture_sparse',W1,nil,{'slot_primary'},{slots={[2]='slot_primary'}}),'WEAPON',nil)
 classify(gear('fixture_change',W1,nil,{'slot_primary'},{weapon_template='different_mk'}),'WEAPON',nil)
 equal(L.type_domain113('FUTURE_UNKNOWN'),'UNKNOWN')
end
cases.A2_mixed_scope=function()
 local g={skin=gear('skin',SKIN,nil,{'slot_primary'}),weapon=gear('weapon',W1,nil,{'slot_weapon_skin'}),
 unknown=gear('unknown','unresolved',nil,{'slot_set'}),curio=gear('curio',MASTER,nil,{'slot_attachment_1'})}
 local e,s,x=snapshot(g)
 local hold,shared=L.coverage111(mod,e,s,g,owner,'curio',nil,nil,HEALTH,'BUY')
 equal(hold,nil);assert(shared.unknown and shared.unknown.unknown114 and shared.curio);equal(shared.skin,nil);equal(shared.weapon,nil)
 local index=L.scope_index111(mod,e,s,g);assert(index.assignment_ready113);equal(table.size(index.shared),4)
 equal(index.assignments113.curio,nil,'multi-eligible shared UUID is not cloned')
 local policy=assert(C._test.owned_curio_policy(mod,g,profiles));local c=candidate(e,s,x,shared)
 assert(C.candidate_improves_owned(c,policy),'1 possible strict + 1 confirmed shared still leaves actual gap')
 assert(not C.candidate_improves_owned(c,{target=3,owned_totals={[owner]={[HEALTH]=2}},godroll_variants={[owner]={[HEALTH]={[MASTER]=2}}}}),'upper bound blocks quota already possibly filled')
 local weaponhold=L.coverage111(mod,e,s,g,owner,'godroll','fixture_weapon_p1',nil,nil,'BUY');assert(weaponhold and weaponhold:find('SHARED_DOMAIN',1,true))
 local lower=L.coverage111(mod,e,s,g,owner,'godroll','fixture_weapon_p1',nil,nil,'SELL',true);equal(lower,nil)
 assert(L.coverage111(mod,e,s,g,owner,'godroll','fixture_weapon_p1',nil,nil,'SELL')~=nil)
 -- Same shared UUID has a native reservation for one owner, not eight copies.
 profiles[1].loadout_item_ids.slot_attachment_1='curio';characters[1].inventory.slot_attachment_1='curio'
 e,s,x=snapshot(g);local assignments=L.assign_shared113(mod,e,s,g);equal(assignments.curio.owner,owner)
 local _,other_upper=L.coverage111(mod,e,s,g,other,'curio',nil,nil,HEALTH,'BUY')
 assert(other_upper.curio,'reservation alone is not native disjointness')
end
cases.A2_final_projection=function()
 live_gear={skin=gear('skin',SKIN,nil,{'slot_primary'}),unknown=gear('unknown','unresolved',nil,{'slot_set'})}
 local e,s,x=snapshot(copy(live_gear));local hold,shared=L.coverage111(mod,e,s,x.gear,owner,'curio',nil,nil,HEALTH,'BUY');equal(hold,nil)
 local c=candidate(e,s,x,shared)
 live_gear.skin.slots={'slot_weapon_skin'}
 equal(await(C.revalidate_collection110(mod,1,c)),true,'harmless presentation association change')
 assert(c.collection_verified110)
 live_gear.unknown.masterDataInstance.id='different_unresolved'
 equal(await(C.revalidate_collection110(mod,1,c)),false,'relevant unknown changes')
 epoch_generation=epoch_generation+1
 assert(not L.live109(mod,e),'retired generation')
end
cases.A2_cross_refs=function()
 local g={x=gear('x',W1,owner,{'slot_primary'})};local e,s=snapshot(g)
 assert(L.cross_refs111(e,s,owner,{'x'}));chars[other].presets.slot_primary='x'
 assert(not L.cross_refs111(e,s,owner,{'x'}),'saved cross-owner protection')
end
local function row(id,phase,who,store)
 local fp='FP7_01234567_89abcdef';local attempt='1797240000000_'..(phase=='PREPARED' and '1' or '2')
 local r={character_id=who or other,offer_id=id,store=store or 'credit',store_catalogue='personal',rotation=1797242400000,
  status='PURCHASE_PENDING',gear_ids={},offer_fingerprint=fp,policy_version='HOTFIX146_DURABLE_FAST_PURCHASE_06',
  save_account68=saved,purchase_kind68='godroll',source_master68=W1,source_template68='fixture_weapon_p1_m1',
  updated_at_ms=1797240000000,reason=phase=='PREPARED' and 'LOCAL_PREPARED105' or 'POST_WILL_DISPATCH'}
 if phase then r.dispatch105=phase;r.attempt105=attempt;r.intent='I105_'..fp..'_'..attempt else r.intent='INTENT146_'..fp..'_1797240000000' end
 return r.character_id..'|'..r.store..'|R'..tostring(r.rotation)..'|'..id,r
end
cases.E1_prepared_recovery=function()
 local k1,r1=row('fixture_prepared','PREPARED');local k2,r2=row('fixture_entered','ENTERED')
 setroot({[k1]=r1,[k2]=r2})
 local entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why)
 assert(S.rotation_flush105(mod,root))
 local ok=L.recover_local105(mod,{account_key=account});assert(ok,'actual local recovery')
 entry,known,why,_,_,root=S.journal_status42(mod);assert(known,why)
 equal(entry.offer_receipts[k1].status,'PURCHASE_NOT_DISPATCHED');equal(entry.offer_receipts[k1].dispatch105,'NOT_DISPATCHED')
 assert(S.same105(entry.offer_receipts[k2],r2),'ambiguous ENTERED unchanged');assert(S.rotation_persisted105(mod,root))
 assert(not L.recover_local105(mod,{account_key=account}),'no second recovery');equal(native_calls,0)
end
cases.E1_receipt_scope=function()
 local rows={};for i=1,11 do local k,r=row('fixture_old_'..i,nil,other);rows[k]=r end;setroot(rows)
 local e=L.epoch109(mod);local owned=gear('fixture_owned',MASTER,owner,{'slot_attachment_1'})
 equal(L.resource109(mod,'SELL',owned,e),nil,'unrelated 11 old weapon receipts do not block Curio sale')
 local same=gear('fixture_owned_weapon',W1,other,{'slot_primary'})
 assert(L.resource109(mod,'SELL',same,e),'same-owner and family conflict remains')
 local before=copy(settings_data[key]);assert(not L.recover_local105(mod,{account_key=account}),'unphased old rows do not prove non-entry')
 assert(S.same105(before,settings_data[key]));equal(native_calls,0)
end
-- This component integration starts at the real normalized-offer and
-- collection policy, then calls the real transaction domain. The application
-- scheduler/lease acquisition is not exercised; the account fence is real.
local function purchase_case(mode)
 local P=mod:io_dofile(pfx..'curio_purchase')
 local boundary=1797242400000;local state={account_key=account,token=1}
 live_gear={skin=gear('skin',SKIN,nil,{'slot_primary','slot_weapon_skin'}),
     unknown=gear('unknown','unresolved',nil,{'slot_set'})}
 if mode=='overlap' then local k,r=row('fixture_old_debit',nil,other);setroot({[k]=r}) end
 local _,known,why,_,_,root=S.journal_status42(mod);assert(known,why);assert(S.rotation_flush105(mod,root))
 local wallet={owner=account,balance={type='credits',amount=mode=='insufficient' and 50 or 800},lastTransactionId=12}
 function ds.store:combined_wallets()return Promise.resolved({wallets={wallet}})end
 function ds.store:account_wallets()return Promise.resolved({wallet})end
 function ds.store:invalidate_wallets_cache()end
 function ds.store:_decorate_wallets(rows)return {wallets=rows}end
 backend.interfaces.wallet={character_wallets=function(_,who)equal(who,owner);return Promise.resolved({})end}
 local front={account_id=account,character_id=owner,wallet_owner=account,data={name='fixture_credit',catalog={id='fixture_catalog'}},_on_interaction=function()end}
 local offer={offerId='fixture_offer_new',_is_personal=true,state='active',sku={category='item_instance'},
    description={id=MASTER,gearId='fixture_preview',gear_id='fixture_preview',overrides={}},
    price={id='fixture_price',amount={type='credits',amount=100}},_store_front=front,make_purchase=function()error('unexpected direct native call')end}
 front.data.personal={offer}
 local e,s,x=snapshot(copy(live_gear));local hold,shared=L.coverage111(mod,e,s,x.gear,owner,'curio',nil,nil,HEALTH,'BUY');equal(hold,nil)
 local captured=assert(C.normalized_offer_for_candidate(mod,profiles[1],offer,{kind='curio',store_kind='credit',store_catalogue='personal'}),'normalization failed')
 captured.frontier109=e;captured.owner109=owner;captured.scope111=s;captured.shared113=shared;captured.plan_mode112=mod.physical_plan109()
 captured.collection110={roster=s,gear=x.gear,profiles=x.profiles};captured._purchase_ledger_boundary_ms=boundary;captured._purchase_ledger_account_key=account
 local policy=assert(C._test.owned_curio_policy(mod,x.gear,profiles));assert(C.candidate_improves_owned(captured,policy),'actual collection policy not qualified')
 assert(type(L.offer_transaction_fingerprint(captured))=='string','native fingerprint')
 function ds.store:purchase_item_with_wallet(actual,w)
   assert(G.is_owned_call(),'native entry outside actual guard');equal(actual.offerId,offer.offerId);equal(w,wallet)
   local entry,k,r,_,_,history=S.journal_status42(mod);assert(k,r);assert(S.rotation_persisted105(mod,history))
   local receipt=entry.offer_receipts[L.offer_receipt_key(captured,boundary)];equal(receipt.dispatch105,'ENTERED')
   native_calls=native_calls+1
   if mode=='ambiguous' then return Promise.rejected('fixture_unknown_after_entry')end
   live_gear.fixture_acquired=gear('fixture_acquired',MASTER,owner,{'slot_attachment_1'})
   wallet.balance.amount=wallet.balance.amount-100
   return Promise.resolved({transaction_id='fixture_native_tx',items={{uuid='fixture_acquired'}}})
 end
 local function write(c,status,reason,ids,tx,err)
   local ok,why=L.record_offer_status(mod,state,boundary,c,status,reason,nil,ids,tx,err)
   if not ok then print('FIXTURE_RECEIPT_REFUSAL|'..status..'|'..tostring(why))end
   return ok,why
 end
 P.configure({previous_purchase_receipt=function(c)return L.receipt_for(mod,state,c,boundary)end,
  offer_fingerprint=L.offer_fingerprint,offer_transaction_fingerprint=L.offer_transaction_fingerprint,
  purchase_storage_blocker105=L.spend_blocker105,revalidate_collection110=C.revalidate_collection110,
  purchase_enter105=function(m,t,c)if not current(m,t)then return false,'fixture_context'end;return L.enter_purchase105(m,state,c)end,
  purchase_native_entry105=L.mark_native105,purchase_abort105=function(m,c,r)return L.abort_purchase105(m,state,c,r)end,
  purchase_receipt_status=write,call_promise=call,candidate_key=C.candidate_key,context_is_current=current,
  fetch_storefront=function()return Promise.resolved(front)end,
  normalized_offer=function(m,p,o,_,c)return C.normalized_offer_for_candidate(m,p,o,c)end,
  profile_is_enabled=function(_,p)return p.current_level>=1 end,rejected=Promise.rejected,track_read_promise=function(p)return p end,
  native_offer_rejected34=L.native_offer_rejected34})
 local settled=0;local processed={}
 local function dispatch(c)
   if G.has_pending() then return false,'FIXTURE_EXISTING_WRITER'end
   local conflict=L.spend_blocker105(mod,c,true);if conflict then return false,conflict end
   local ok,why=write(c,'PURCHASE_PENDING','LOCAL_PREPARED105');if not ok then return false,why end
   return true,why,G.scope()
 end
 local function run()return P.revalidate_and_purchase(mod,1,captured,dispatch,function()settled=settled+1 end,processed,{})end
 if mode=='changed' then live_gear.unknown.masterDataInstance.id='changed_unknown' end
 local outcome=await(run():catch(function(err)return {status='rejected_promise',reason=type(err)=='table' and table.tostring(err,2,true) or tostring(err)}end))
 print('FIXTURE_PURCHASE_OUTCOME|'..tostring(outcome.status)..'|'..tostring(outcome.reason))
 if mode=='positive' then
   equal(outcome.status,'purchased');equal(native_calls,1);equal(settled,1)
   local entry,k,r,_,_,history=S.journal_status42(mod);assert(k,r)
   local receipt=entry.offer_receipts[L.offer_receipt_key(captured,boundary)]
   equal(receipt.status,'PURCHASE_SETTLED');equal(receipt.gear_ids[1],'fixture_acquired');equal(receipt.native_transaction_id,'fixture_native_tx')
   assert(S.rotation_persisted105(mod,history));equal(wallet.balance.amount,700)
   equal(await(run()).status,'already_settled');equal(native_calls,1)
 elseif mode=='ambiguous' then
   equal(outcome.status,'rejected_promise');equal(native_calls,1);equal(settled,1)
   local entry,k,r,_,_,history=S.journal_status42(mod);assert(k,r)
   equal(entry.offer_receipts[L.offer_receipt_key(captured,boundary)].status,'PURCHASE_UNCONFIRMED')
   assert(S.rotation_persisted105(mod,history));local repeat_outcome=await(run());print('FIXTURE_REPLAY_OUTCOME|'..tostring(repeat_outcome.status)..'|'..tostring(repeat_outcome.reason));equal(repeat_outcome.status,'deferred');equal(repeat_outcome.reason,'REPLAY_TARGET109');equal(native_calls,1)
 else
   equal(native_calls,0);equal(settled,0)
   if mode=='insufficient' then equal(outcome.status,'insufficient_funds')
   elseif mode=='changed' then equal(outcome.status,'deferred');equal(outcome.reason,'SELECTED_ROUTE_REVALIDATION_CHANGED72')
   elseif mode=='overlap' then equal(outcome.status,'deferred');assert(outcome.reason:find('PAID_PURCHASE_ACCOUNT_SCOPE_UNRESOLVED112',1,true)) end
 end
end
cases.B2_transaction_component=function()purchase_case('positive')end
cases.B2_insufficient=function()purchase_case('insufficient')end
cases.B2_changed_scope=function()purchase_case('changed')end
cases.B2_ambiguous_ack=function()purchase_case('ambiguous')end
cases.E1_unknown_paid_exposure=function()purchase_case('overlap')end

if which=='__list__' then for name in pairs(cases)do print(name)end;return end
local test=assert(cases[which],'unknown fixture')
local ok,why=xpcall(test,debug.traceback)
if not ok then error(why,0)end
print('OFF114|'..which..'|PASS|runtime='.._VERSION..'|native_mock_calls='..native_calls)
