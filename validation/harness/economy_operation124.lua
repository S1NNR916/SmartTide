-- Share the complete OFF123 native mock bootstrap and its real scheduler.
-- Only extend its cases in the same lexical scope. Never rewrite install code.
local f=assert(io.open(arg[2]..'/economy_effect123.lua','rb'))
local previous=f:read('*a'); f:close()
local a,b=previous:find('return lag({[track_id]=copy(track_state)},bulk==1 and 2 or .15)',1,true)
assert(a)
previous=previous:sub(1,a-1)..'return lag(fixture_bulk124 and fixture_bulk124() or {[track_id]=copy(track_state)},bulk==1 and 2 or .15)'..previous:sub(b+1)
-- For the independent reward case, include a second existing journal
-- entry in the original synthetic earned seed. No changes to the guard.
local marker='[scope]={[PATTERN]={pattern=PATTERN,min_xp=XPcurve[2]}}}};disk=copy(settings_data)'
local si,sj=previous:find(marker,1,true)
assert(si)
previous=previous:sub(1,si-1)..'[scope]={autogun_p1=prior124,[PATTERN]={pattern=PATTERN,min_xp=XPcurve[2]}}}};disk=copy(settings_data)'..previous:sub(sj+1)
local pos=assert(previous:find('local ok,why=xpcall(assert(cases[which]',1,true))
local extension=[==[
local function queue124(mode)
 EngineOptimized=EngineOptimized or {}
 require('scripts/foundation/utilities/math')
 local qkey='_automatic_curio_consecration_queue'
 local queue=mod:io_dofile(pfx..'curio_consecration')
 local rows
 if mode~='timeline' then rows=mixed_history123('mixed123') end
 local first='fixture_historical_step_2'
 local target='curio_ready'
 local ids={first,target}
 for i=3,53 do ids[i]='curio_missing_'..i end
 for i=1,2 do
  local id=ids[i]
  live_gear[id]=gear(id,MASTER,owner,{'slot_attachment_1','slot_attachment_2','slot_attachment_3'},
   {rarity=4,traits={{id=TRAIT,value=1}},perks={{id='fixture_perk',rarity=1}}})
 end
 if mode=='max' then live_gear[target].masterDataInstance.overrides.rarity=5 end
 if mode=='saved' then chars[other].profile_presets.b={loadout_item_ids={slot_attachment_1=target}} end
 if mode=='active' then characters[1].inventory.slot_attachment_1=target;profiles[1].loadout_item_ids.slot_attachment_1=target end
 if mode=='locked' then live_gear[target].locked=true end
 settings_data.automatic_curio_consecrate_transcendent=true
 disk=copy(settings_data)
 queue.enqueue(mod,account,owner,ids)
 local pre=copy(disk[qkey][account])
 local w={credits=80000,plasteel=mode=='poor' and 2505 or 6000,diamantine=5000}
 local price={{type='plasteel',amount=10},{type='diamantine',amount=4}}
 if mode=='free' then w.plasteel=2000;price[1].amount=0;price[2].amount=0 end
 if mode=='empty' then price={} end
 if mode=='credit' then price[3]={type='credits',amount=10} end
 local changed124=false
 if mode=='late' then
  local persist=dmf.save_unsaved_settings_to_file
  dmf.save_unsaved_settings_to_file=function()
   persist()
   local row=disk[qkey][account][target]
   if row and row.attempted_rarity then changed124=true;price[1].amount=100 end
  end
 end
 local charged=copy(price)
 local recipe=backend.interfaces.crafting.crafting_costs
 function backend.interfaces.crafting:crafting_costs()
  local data=recipe()
  data.gadget=copy(data.weapon);data.gadget.rarityUpgrade.startCost['4']=copy(price)
  return data
 end
 local reads,posts,acks,exact,echo=0,0,0,0,0
 function backend.interfaces.wallet:account_wallets()
  reads=reads+1
  local result={}
  for k,v in pairs(w) do result[#result+1]={owner=mode=='owner' and other or account,balance={type=k,amount=v},lastTransactionId=4+acks} end
  if mode=='quote' then price[1].amount=price[1].amount+1 end
  if mode=='epoch' then mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1 end
  return Promise.resolved(result)
 end
 service._wallet_caps_backend_updated=true
 function ds.gear:on_gear_updated(id,updated)
  equal(id,target);assert(table.equals(live_gear[id],updated));echo=echo+1
 end
 local get=backend.interfaces.gear.fetch_by_id
 function backend.interfaces.gear:fetch_by_id(who,id)
  if id==target and acks>0 then exact=exact+1 end
  return get(self,who,id)
 end
 function backend.interfaces.crafting:upgrade_gadget_rarity(id,...)
  posts=posts+1
  equal(id,target);equal(select('#',...),0)
  assert(F.discard_owner()=='curio_consecration' and G.is_owned_call())
  local row=disk[qkey][account][id]
  assert(row.attempted_rarity==4 and row.attempted_master64==MASTER)
  return delayed(function()
   assert(F.discard_owner()=='curio_consecration' and queue.mutation_inflight())
   local g=live_gear[id];equal(g.masterDataInstance.overrides.rarity,4)
   for _,cost in ipairs(charged) do w[cost.type]=w[cost.type]-cost.amount end
   g.masterDataInstance.overrides.rarity=5
   if mode=='lost' or mode=='recover' then return false,{code=0} end
   acks=acks+1
   return true,{items={{gear=copy(g)}}}
  end)
 end
 if mode=='timeline' then
  local original=mixed_history123
  mixed_history123=function(...)
   rows=original(...)
   return rows
  end
  paced120('reward',nil,'mixed123')
  assert(native_pending==0 and not queue.mutation_inflight())
  menu_active=false; A.leave_operative_selection(); hub_active=true
  print('TRANSITION124|menu_to_hub|t='..now..'|queued_target='..tostring(disk[qkey][account][target]~=nil))
 end
 assert(A.begin_morningstar_pass(mod))
 for i=1,(mode=='recover' and 6000 or 1800) do pump();if not disk[qkey][account][target] and (mode~='timeline' or i>1500) then break end end
 local after=disk[qkey][account]
 print('QUEUE124|mode='..mode..'|rows=53|history=11|wallet_reads='..reads..'|POST='..posts..'|ACK='..acks..'|echo='..echo..'|fresh_after_ACK='..exact..'|rarity='..live_gear[target].masterDataInstance.overrides.rarity..'|settled='..tostring(not after[target])..'|credits='..w.credits..'|plasteel='..w.plasteel..'|diamantine='..w.diamantine..'|peak='..native_peak..'|reward='..reward_calls..'|blessing='..blessing_acks..'|buy='..native_entries)
 print(queue.status27(mod))
 unchanged(rows)
 for id,v in pairs(pre) do if id~=target then assert(table.equals(after[id],v),id) end end
 equal(native_entries,0);equal(log_reads,0)
 if mode=='late' then assert(changed124);equal(posts,0);assert(table.equals(pre,after))
 elseif mode=='recover' then
  equal(posts,1);equal(acks,0);assert(not after[target]);equal(w.plasteel,5990)
  assert(queue.status27(mod):find('session_confirmed=1',1,true))
 elseif mode=='max' then
  equal(posts,0);equal(acks,0);assert(not after[target]);assert(queue.status27(mod):find('session_confirmed=0',1,true))
 elseif mode=='free' then
  equal(posts,1);equal(acks,1);equal(w.plasteel,2000);equal(w.diamantine,5000);assert(exact>=1 and not after[target])
 elseif mode=='positive' or mode=='lost' or mode=='timeline' then
  equal(posts,1);equal(w.plasteel,5990);equal(w.diamantine,4996);equal(w.credits,80000)
  if mode=='lost' then equal(acks,0);assert(after[target].attempted_rarity==4)
  else equal(acks,1);equal(echo,1);assert(exact>=1 and not after[target]);equal(native_peak,1) end
 else equal(posts,0);equal(acks,0);assert(table.equals(pre,after)) end
end
for _,mode in ipairs({'positive','late','recover','max','free','empty','credit','saved','active','poor','owner','quote','epoch','locked','lost'}) do
 cases['Q124_'..mode]=function()queue124(mode)end
end
local function legacy_plan124()
 local old=mixed_history123
 mixed_history123=function(mode)
  local rows=old(mode)
  for _,row in pairs(rows) do
   if row.prospective37 then
    row.dispatch105=nil;row.attempt105=nil
    row.intent='INTENT146_'..row.offer_fingerprint..'_1797240000000'
   end
  end
  settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
  unchanged(rows)
  print('LEGACY124|protected='..L.receipt_observation84(mod).count)
  return rows
 end
end
local function capacity124()
 local id='fixture_bound124'
 local name='content/items/fixture/instance_typed'
 registry[name]=definition(name,nil,{'slot_attachment_1'},{traits={{id=TRAIT,value=1}}})
 live_gear[id]=gear(id,name,nil,{'slot_attachment_1'},{item_type='GADGET'})
 local before=copy(live_gear[id])
 local d,k,why=L.domain113(live_gear[id],registry)
 print('CAPACITY124|domain='..d..'|exact='..tostring(k)..'|reason='..why)
 return function()assert(table.equals(before,live_gear[id]))end
end
local function curio124(competes,legacy)
 for _,front in pairs(storefronts) do
  for _,offer in ipairs(front.data.personal) do if offer~=new_offer and offer.description.id~=SKIN then
   offer.description.id=SKIN;offer.description.overrides={}
  end end
 end
 local rows=history(11,legacy and 'unbound' or 'typed')
 if legacy=='mark' then
  local m={}
  for k,r in pairs(rows) do r.store='mark';r.store_catalogue='mark_aliases';m[k:gsub('|credit|','|mark|')]=r end
  rows=m
 end
 for _,r in pairs(rows) do
  r.purchase_kind68='godroll';r.source_master68=W1;r.source_template68='lasgun_p1_m1';r.target_template68='lasgun_p1_m1'
 end
 settings_data[key].accounts[account].offer_receipts=copy(rows);disk=copy(settings_data)
 local opaque=gear('fixture_possible','fixture_not_registered',nil,{'slot_set'})
 live_gear[opaque.uuid]=copy(opaque)
 for i=1,(competes and 2 or 1) do local id='fixture_owned_c'..i
  live_gear[id]=gear(id,MASTER,owner,slots,{traits={{id=TRAIT,value=1}},perks={{id='fixture_perk',rarity=1}}})
 end
 for i=1,505 do local id='skin'..i;live_gear[id]=gear(id,SKIN,nil,{'slot_weapon_skin'}) end
 wait_hub();unchanged(rows)
 local rec=purchase_receipt()
 print('CURIO124|competes='..tostring(competes)..'|native='..native_entries..'|ack='..native_ack..'|balance='..wallet.balance.amount..'|state='..tostring(rec and rec.status))
 assert(table.equals(opaque,live_gear[opaque.uuid]));equal(delete_calls,0);equal(extract_calls,0)
 if legacy=='credit' then equal(native_entries,0);equal(wallet.balance.amount,1000)
 elseif competes then equal(native_entries,0);equal(wallet.balance.amount,1000);assert(table.concat(events,'\n'):find('SHARED_CURIO_COMPETING_QUOTA113',1,true))
 else
  equal(native_entries,1);equal(native_ack,1);equal(wallet.balance.amount,900)
  assert(rec and rec.status=='PURCHASE_SETTLED' and rec.gear_ids[1]=='fixture_acquired_1' and purchase_wallet_reads>0)
  assert(live_gear.fixture_acquired_1.masterDataInstance.id==MASTER)
 end
end
cases.G_curio124_marks=function()curio124(false,'mark')end
cases.G_curio124_credits=function()curio124(false,'credit')end
cases.G_curio124_gap=function()curio124(false)end
cases.G_curio124_competes=function()curio124(true)end
cases.G_buy124=function()
 local untouched=capacity124();paced120('positive','disjoint');untouched()
end
cases.A2_xp124=function()
 local untouched=capacity124();composite('unbound_different123');untouched()
end
cases.G_unphased124=function()legacy_plan124();paced120('reward',nil,'mixed123')end
cases.D1_waiter124=function()legacy_plan124();cases.D1_waiter123_mixed()end
local function fifty124()
 local patterns=require('scripts/settings/ui/ui_settings').weapon_patterns
 local names={}
 for name,row in pairs(patterns) do
  if name~=PATTERN and row.marks and row.marks[1] then names[#names+1]=name end
 end
 table.sort(names)
 local defs,states,books={},{},{}
 for i=1,49 do
  local family=assert(names[i],i)
  local cat='bespoke_'..family
  local mark=patterns[family].marks[1]
  local melee=mark.item:find('/melee/',1,true)
  registry[mark.item]=definition(mark.item,melee and 'WEAPON_MELEE' or 'WEAPON_RANGED',{melee and 'slot_primary' or 'slot_secondary'},
    {parent_pattern=family,weapon_template=mark.name,trait_category=cat})
  local id='content/items/traits/'..cat..'/fixture_trait'
  local trait=copy(registry[trait_ids[1]])
  trait.name=id;trait.trait_category=cat;trait.trait='weapon_trait_'..cat..'_fixture'
  registry[id]=trait
  books[cat]={[id]={'seen','unseen','unseen','unseen'}}
  local d=copy(definition_track);d.id='fixture_track_'..family;d.data.pattern=family
  d.tiers[2].rewards.mastery_points={stats={points=1}}
  defs[d.id]=d;states[d.id]={id=d.id,state={xpTracked=XPcurve[2],rewarded=1},claims={['1']={'mastery_points'}}}
 end
 function tracks:get_masteries_tracks()
  local all={copy(definition_track)}
  for _,d in pairs(defs) do all[#all+1]=copy(d) end
  return Promise.resolved(all)
 end
 function tracks:get_track(id)return Promise.resolved(copy(id==track_id and definition_track or assert(defs[id])))end
 local prior=tracks.get_track_state
 function tracks:get_track_state(id,acct)
  if states[id] then assert(acct==account);return Promise.resolved(copy(states[id])) end
  return prior(self,id,acct)
 end
 function backend.interfaces.crafting:trait_sticker_book(cat)
  return Promise.resolved(copy(cat==CATEGORY and sticker or assert(books[cat],cat)))
 end
 ds.crafting._trait_sticker_book_cache.cached_data_by_key=function(_,cat)return copy(cat==CATEGORY and sticker or assert(books[cat],cat))end
 fixture_bulk124=function()
  local result=copy(states);result[track_id]=copy(track_state);return result
 end
end
cases.G_timeline124=function()
 fifty124();legacy_plan124();queue124('timeline')
 local all=table.concat(events,'\n')
 assert(all:find('to_check=50',1,true))
 assert(all:find('BALANCES107 zero=50 positive=0 legal_completion=0 held_positive=0 unknown=0',1,true))
end
cases.G_manual124=function()
 local rows=mixed_history123('mixed123')
 local q=mod:io_dofile(pfx..'curio_consecration')
 local ids={};for i=1,53 do ids[i]='held_'..i end
 q.enqueue(mod,account,owner,ids)
 local p=manual_click();for i=1,30 do pump() end
 assert(p:is_fulfilled());equal(manual_entries,1);equal(native_entries,0);equal(wallet.balance.amount,900)
 equal(F.discard_owner(),nil);equal(G.has_pending(),false);unchanged(rows)
 print('MANUAL124|entries='..manual_entries..'|wallet='..wallet.balance.amount..'|history_unchanged=true')
end
cases.G_planning124=function()
 local rows=mixed_history123('mixed123')
 local env=setmetatable({mod=mod,CurioAcquisition=A,Features=F,AccountMutationGuard=G},{__index=_G})
 assert(load(source_between(main,'mod._bi_penance_epoch67={}','mod.penance_release67=function(lease)'),'@production_penance_bridge','t',env))()
 local held=mod.penance_receipt_hold84()
 print('PLANNER124|hold='..tostring(held)..'|scope='..tostring(A.sync_write_blocker64(mod)))
 assert(not held and mod.penance_write_conflict66() and not mod.penance_request_window67() and not mod.penance_acquire67())
 unchanged(rows);equal(native_entries,0);equal(F.discard_owner(),nil)
end
cases.G_independent124=function()
 local scope=account..':'..saved..':'..BACKEND_ENV
 local prior={pattern='autogun_p1',min_xp=XPcurve[2],intent={kind='reward',index=1,reward='mastery_points'}}
 local second=copy(definition_track);second.id='second_track';second.data.pattern='autogun_p1'
 second.tiers[2].rewards.mastery_points={stats={points=1}}
 function tracks:get_masteries_tracks()return Promise.resolved({copy(definition_track),copy(second)})end
 prior124=copy(prior)
 paced120('reward',nil,'mixed123')
 assert(table.equals(prior,disk._betterinventory_earned_claim63.accounts[scope].autogun_p1))
 print('INDEPENDENT124|old_intent_unchanged=true|reward='..reward_calls..'|blessing='..blessing_acks)
end
]==]
assert(load(previous:sub(1,pos-1)..extension..previous:sub(pos),'@OFF124_synthetic'))()
