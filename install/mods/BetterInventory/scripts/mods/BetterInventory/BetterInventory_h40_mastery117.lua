-- HOTFIX117: account-wide, bounded Mastery lane. Only freshly purchased Brunt
-- fodder can be sacrificed. Never consume existing/Favorite/preset weapons.
-- Target blessings first, then legal prerequisites and remaining sticker book.
local Promise=require('scripts/foundation/utilities/promise')
local Mastery=require('scripts/utilities/mastery')
local RankSettings=require('scripts/settings/item/rank_settings')
local Items=require('scripts/utilities/items')
local MasterItems=require('scripts/backend/master_items')
local Global=get_mod('BetterInventory'):io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146')
local Reserve146=get_mod('BetterInventory'):io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124')
local Farm={}
local Safety37=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
local MIN_EXTRACTION_RARITY=3 -- native backend: "Weapon must be above rarity 2"
local function extract_eligible(rarity, native_minimum)
    local value=tonumber(rarity)
    local minimum=tonumber(native_minimum) or MIN_EXTRACTION_RARITY -- legacy unit test only; runtime always supplies native value
    return value~=nil and value==math.floor(value) and value>=minimum
end

local function level(data)
    return tonumber(data and data.mastery_level)
end
local function new_fodder_id(purchase)
    if not purchase or purchase.item_count~=1 or type(purchase.items)~='table' then return nil end
    local first=purchase.items[1]
    return first and first.available==true and first.gear_id and tostring(first.gear_id) or nil
end
local function extracted(result,id)
    local amount=type(result)=='table' and result.amount
    local ids=type(result)=='table' and result.gear_ids
    if type(amount)~='number' or not (amount>0 and amount<math.huge) or amount~=math.floor(amount)
        or type(ids)~='table' or #ids~=1 or ids[1]~=id then return nil end
    for k in pairs(ids) do if k~=1 then return nil end end
    return amount
end
-- Exact persistent proof from the existing schema64 writer. Older records
-- have no independent ACK API in the pinned native service. A missing tag
-- is not migrated into schema64 and an awaited phase is not an ACK.
function Farm.terminal_witness90(account,pattern,row)
    local r=type(row)=='table' and row.fodder_intent
    local function text(s) return type(s)=='string' and s~='' and #s<=240 and not s:find('[%c]') end
    local function xp(n) return type(n)=='number' and n>=0 and n<math.huge and n==math.floor(n) end
    if type(r)~='table' or (r.schema64~=nil and r.schema64~=1) or not text(account) or r.save_account~=account
        or r.family~=pattern or not text(pattern) or not text(r.owner) or not text(r.id) or not xp(r.baseline_xp) then return nil end
    local ack_phase=r.status=='extract_acknowledged' or r.status=='gear_absence_confirmed'
        or r.status=='xp_confirmed' or r.status=='cap_confirmed'
    if r.schema64==1 and ack_phase and xp(r.xp) and r.xp>0 then
        if r.xp_after~=nil and (not xp(r.xp_after) or r.xp_after<r.baseline_xp+r.xp) then return nil end
        if r.route~=nil and (type(r.route)~='table' or r.route.owner~=r.owner or r.route.family~=pattern
            or r.route.save_account~=account) then return nil end
        if r.status=='cap_confirmed' and (not xp(r.power_cap) or type(r.claimed_level)~='number'
            or not (r.claimed_level>=-1 and r.claimed_level<math.huge) or r.claimed_level~=math.floor(r.claimed_level)) then return nil end
        return {source='CURRENT_SCHEMA64_ACK',owner=r.owner,id=r.id,baseline=r.baseline_xp,amount=r.xp,
            floor_xp=r.xp_after or r.baseline_xp+r.xp,
            claimed_level=r.status=='cap_confirmed' and r.claimed_level or nil,
            power_cap=r.status=='cap_confirmed' and r.power_cap or nil}
    end
    if r.status~='extract_awaited' and not ack_phase then return nil end
    local last=row.fodder_last64
    if type(last)~='table' or last.schema64~=1 or last.status~='settled' or last.save_account~=account
        or last.owner~=r.owner or last.family~=pattern or last.id~=r.id or last.baseline_xp~=r.baseline_xp
        or not xp(last.xp) or last.xp<=0 or not xp(last.xp_after) or last.xp_after<last.baseline_xp+last.xp
        or type(last.claimed_level)~='number' or last.claimed_level< -1 or last.claimed_level>=math.huge
        or last.claimed_level~=math.floor(last.claimed_level) or not xp(last.power_cap)
        or (r.xp~=nil and r.xp~=last.xp) then return nil end
    -- If both records carry any exact original native identity, it cannot
    -- conflict. Do not copy missing data or manufacture an original ACK.
    for _,k in ipairs({'offer','store','native_transaction','quoted_price','expires_at_ms'}) do
        if r[k]~=nil and r[k]~=last[k] then return nil end
    end
    if r.route~=nil and (type(last.route)~='table' or not table.equals(r.route,last.route)) then return nil end
    return {source='MATCHED_SETTLED_SCHEMA64_RECEIPT',owner=r.owner,id=r.id,baseline=r.baseline_xp,
        amount=last.xp,floor_xp=last.xp_after,claimed_level=last.claimed_level,power_cap=last.power_cap}
end
local function choose_offer(probe, pattern)
    local best=nil
    for _, offer in ipairs(probe and probe.store and probe.store.offers or {}) do
        local cost=tonumber(offer.price_amount)
        if offer.parent_pattern==pattern and offer.price_type=='credits'
          and cost and cost>0 and cost==math.floor(cost) and offer.offer_id~=nil
          and offer.slot_type~=nil and (not best or cost<best.price_amount) then
            best=offer
        end
    end
    return best
end
local function raw_offer_matching(raw, summary, now_ms, expected_expiry_ms, is_goods_brunt)
    if type(raw)~='table' or type(raw.offers)~='table' or not summary then return nil end
    local now=tonumber(now_ms)
    local expiry=tonumber(raw.current_rotation_end)
    -- The production caller always supplies the native server clock. The
    -- optional legacy two-argument helper remains pure for historical tests.
    if now_ms~=nil or expected_expiry_ms~=nil then
        if not now then return nil end
        if is_goods_brunt==true and expected_expiry_ms==nil then
            if expiry and expiry<=now+5000 then return nil end
        elseif not expiry or expiry<=now+5000
            or expected_expiry_ms~=nil and expiry~=tonumber(expected_expiry_ms) then return nil end
    end
    local found
    for _, offer in ipairs(raw.offers) do
        local id=offer and (offer.offerId or offer.offer_id)
        local price=offer and offer.price and offer.price.amount
        local n=price and tonumber(price.discounted_price or price.amount)
        if id and tostring(id)==tostring(summary.offer_id) and n==summary.price_amount then
            if found then return nil end
            found=offer
        end
    end
    return found
end
local function last_mastery(data)
    if type(Mastery.get_mastery_max_level)~='function' then return nil end
    local ok,result=pcall(Mastery.get_mastery_max_level,data)
    return ok and tonumber(result) or nil
end

function Farm.category107(pattern)
    local ok,id=pcall(Mastery.get_pattern_id_to_category_id,pattern)
    if not ok or type(id)~='string' or id=='' then return nil end
    local checked,reverse=pcall(Mastery.get_category_id_to_pattern_id,id)
    if checked and reverse==pattern then return id end
end

-- A route is transferred from SELECTED to purchase_awaited by the very
-- persistence callback that admits the native request. Never infer that
-- transition from wallet/gear absence, or from the blocked flag alone.
function Farm.fodder_phase107(saved,pattern,row,wait)
    local r=row.fodder_intent
    if wait~=nil and (type(wait)~='table' or wait.account_id~=saved or wait.pending_transaction
        or wait.selected_route64 and type(wait.selected_route64)~='table') then return 'wait_unknown',true end
    if not r then
        if row.fodder_blocked then return 'blocked_unknown',true end
        if type(wait)=='table' and type(wait.selected_route64)=='table' then
            local q=wait.selected_route64
            if wait.account_id~=saved or q.phase~='SELECTED' or q.family~=pattern or q.save_account~=saved
                or wait.next_context60~=q.owner or wait.next_offer60~=q.offer or wait.pending_transaction then
                return 'selection_unknown',true
            end
            return 'selection_unentered',false
        end
        return 'clear',false
    end
    local proof=Farm.terminal_witness90(saved,pattern,row)
    if proof then return 'ack_needs_absence_xp_rewards_cap',true end
    if type(r)~='table' or r.save_account~=saved or r.family~=pattern or r.schema64~=1
        or type(r.owner)~='string' or r.owner=='' then return 'legacy_unverified',true end
    if r.status=='extract_awaited' then return 'extract_unknown_no_replay',true end
    if r.status=='purchase_awaited' then return 'purchase_unknown_no_replay',true end
    local route=r.route
    local id=type(route)=='table' and route.identity
    local scope,account=Safety37.journal_scope84()
    if scope~=saved or not account or type(wait)~='table' or wait.account_id~=saved
        or type(id)~='table' or id.account~=account or id.owner~=r.owner or route.owner~=r.owner
        or route.schema64~=1 or route.save_account~=saved or route.phase~='SELECTED' or route.family~=pattern
        or type(r.offer)~='string' or r.offer=='' or route.offer~=r.offer or id.offer~=r.offer
        or type(id.catalog)~='string' or id.catalog=='' or type(id.price_id)~='string' or id.price_id==''
        or route.store~=r.store or route.price~=r.quoted_price or id.price~=r.quoted_price
        or id.currency~='credits' or route.currency~=id.currency or route.target~=r.target or route.wave~=r.wave
        or r.baseline_xp~=nil or r.xp~=nil or r.xp_after~=nil or row.fodder_blocked or wait.pending_transaction then
        return 'route_or_xp_conflict',true
    end
    if r.status=='purchase_preflight' and r.id==nil and r.native_transaction==nil and r.wallet_sequence==nil
        and r.upgrade_ack83==nil and r.rarity_before==nil and wait.character_id==r.owner
        and wait.next_context60==r.owner and wait.next_offer60==r.offer and wait.acquisition_priority60==4
        and type(wait.selected_route64)=='table' and table.equals(wait.selected_route64,route) then
        return 'local_non_entry',false
    end
    -- Exact acquired UUID with no extraction entered. A prepared physical
    -- donor is retained. It has no authority over already earned points.
    if wait.selected_route64==false and type(r.id)=='string' and r.id~='' and r.wallet_sequence~=nil
        and r.native_transaction~=nil then
        if r.status=='purchased' or r.status=='purchase_confirmed' then return 'donor_acquired',false end
        if r.status=='rarity_verified' and type(r.upgrade_ack83)=='table' and r.upgrade_ack83.gear==r.id
            and r.upgrade_ack83.owner==r.owner then return 'donor_prepared',false end
        if r.status=='upgrade_awaited' then return 'preparation_uncertain',true end
    end
    return 'phase_unverified',true
end

-- Keep only pattern names, ordering, scalar observations and a detached
-- snapshot identity. Entry objects, catalogs, callbacks and leases die with
-- the turn. Old consumers may not advance a successor's cursor.
-- One historical slot per family exists in OFF108. Never reconstruct
-- overwritten predecessors. A seen entitlement does not identify its buyer.
function Farm.review109(row)
    if type(row)~='table' then return false end
    local old=row.allocation_nonentry108
    if type(old)~='table' or old.dispatch108~='NOT_DISPATCHED' or old.protocol109~=nil then return false end
    if old.reason~='owned_invoke_refused' and (not old.native_account108 or not old.environment108) then return false end
    local done=row.nonentry_review109
    return not (type(done)=='table' and done.version==109 and done.state=='SEEN_ATTRIBUTION_UNKNOWN'
        and table.equals(done.original,old))
end
function Farm.resume107(families,deps,costs,current,visit,result,log)
    local turn=deps.point_turn107
    if not current() or not turn then return Promise.resolved() end
    local version=MasterItems.get_cached_version()
    local state=turn.scan107 or {phase='priority',queue={},seen={},earned={}}
    turn.scan107=state
    -- One detached record per current family. These are inspection duties,
    -- never a saved tier, offer, Promise, catalog or write permission.
    state.actions108=state.actions108 or {}
    local actions=state.actions108
    state.last112=state.last112 or {};state.sequence112=state.sequence112 or 0
    local now=Application.time_since_launch()
    local snapshot=deps.cookie107(deps.bulk107)
    if not snapshot then result.more_work=true;return Promise.resolved() end
    local function needs_local(id)
        local row=deps.book.mastery_h40[id]
        local r=type(row)=='table' and row.fodder_intent
        return Farm.review109(row) or type(r)=='table' and r.status=='purchase_preflight'
    end
    local map,front,tail,seen,earned={},{},{},{},{}
    local function enqueue(dst,id)
        if map[id] and not actions[id] and not seen[id] then dst[#dst+1]=id;seen[id]=true end
    end
    local function pending(id)
        local row=deps.book.mastery_h40[id]
        return type(row)=='table' and row.allocation_intent
    end
    if state.version~=version or not state.costs or not table.equals(costs,state.costs) then
        state.seen={};state.version=version;state.costs=table.clone_instance(costs)
    end
    for _,entry in ipairs(families) do
        local id=entry.item.parent_pattern
        map[id]=entry;earned[id]=entry.earned107
        local task=actions[id]
        if task and pending(id) then actions[id]=nil
        elseif task and (task.category~=entry.category107 or task.earned~=entry.earned107
            or task.version~=version or task.generation~=turn.mastery_generation106) then
            task.due=now;task.failures=0
        end
        local memo=state.seen[id]
        if memo and (memo.category~=entry.category107 or memo.earned~=entry.earned107
            or memo.cookie~=deps.cookie107(deps.bulk107)) then state.seen[id]=nil end
        if state.earned[id] and entry.earned107>state.earned[id] then
            enqueue(front,id)
        end
    end
    local due={}
    for id,task in pairs(actions) do
        if not map[id] then actions[id]=nil
        elseif now>=task.due then due[#due+1]=id end
    end
    table.sort(due,function(a,b)
        if actions[a].due==actions[b].due then return a<b end
        return actions[a].due<actions[b].due
    end)
    for id in pairs(state.seen) do if not map[id] then state.seen[id]=nil end end
    for id in pairs(state.last112) do if not map[id] then state.last112[id]=nil end end
    if state.open then
        -- A retired read has no authority. Keep its exact obligation but
        -- let another family run first if this consumer repeatedly vanished.
        if state.inflight107 and state.queue[1]==state.inflight107 and #state.queue>1
            and not pending(state.inflight107) then
            local lost=table.remove(state.queue,1)
            state.queue[#state.queue+1]=lost
        end
        state.inflight107=nil
        for _,id in ipairs(state.queue) do enqueue(front,id) end
    end
    for _,entry in ipairs(families) do
        local id=entry.item.parent_pattern
        local known=state.seen[id]
        if pending(id) or needs_local(id) then enqueue(front,id)
        elseif not known or known.cookie~=snapshot or not known.zero then
            -- Preserve the remaining cursor ahead of invalidated visits; a
            -- new discovery cookie cannot erase logical inspection duties.
            enqueue(tail,id)
        end
    end
    -- Revisit oldest logical observations first, regardless of bulk-cookie
    -- turnover. A last observation is scheduling evidence, never authority.
    table.sort(tail,function(a,b)
        local aa,bb=state.last112[a],state.last112[b]
        local x,y=aa and aa.sequence or 0,bb and bb.sequence or 0
        if x==y then return a<b end
        return x<y
    end)
    for _,id in ipairs(tail) do front[#front+1]=id end
    state.queue=front;state.open=true;state.earned=earned
    local visits,index=0,1
    local function next_action()
        if index>2 or not due[index] then return nil end
        if visits==0 and state.discovery_turn108 and #state.queue>0 then return nil end
        return due[index]
    end
    local function remember(id,entry,reason)
        local old=actions[id]
        local n=(reason=='positive_after_ack' or reason=='legal_completion') and 0 or math.min(5,(old and old.failures or 0)+1)
        local delay=n==0 and 0 or math.min(45,2^n)
        actions[id]={reason=reason,due=Application.time_since_launch()+delay,failures=n,
            earned=entry.earned107,category=entry.category107,version=version,generation=turn.mastery_generation106}
    end
    local function advance()
        if result.blocked or not current() or visits>=12 or state.version~=MasterItems.get_cached_version() then
            result.more_work=true;return Promise.resolved()
        end
        local action=next_action()
        local id=action or state.queue[1]
        if not id then
            state.phase='priority';state.open=false;state.next=nil
            result.more_work=state.retry==true or next(actions)~=nil
            if next(actions) and not due[index] and not state.retry then
                for _,task in pairs(actions) do
                    result.action_due108=math.min(result.action_due108 or task.due,task.due)
                end
            end
            if state.prepared_due108 then
                result.more_work=true
                result.action_due108=math.min(result.action_due108 or state.prepared_due108,state.prepared_due108)
                state.prepared_due108=nil
            end
            state.retry=nil
            return Promise.resolved()
        end
        local entry=map[id]
        state.next=id;visits=visits+1
        local memo=state.seen[id]
        local cookie=deps.cookie107(deps.bulk107)
        if not cookie then result.more_work=true;return Promise.resolved() end
        if not action and memo and memo.cookie==cookie and memo.zero and not pending(id) and not needs_local(id) then
            table.remove(state.queue,1);state.next=state.queue[1]
            return advance()
        end
        entry.status107='unknown_balance';entry.available107=nil;entry.reason108=nil
        local phase=action and 'complete' or state.phase
        if action then
            index=index+1
            state.discovery_turn108=true
            -- A lost consumer must not lose the actionable family or
            -- repeatedly monopolize the front of a fresh grant.
            actions[id].due=Application.time_since_launch()+2
        else
            state.discovery_turn108=false
            state.inflight107=id
        end
        return visit(entry,phase,costs,action~=nil):next(function(done)
            if not deps.context_is_current() or turn.scan107~=state then
                result.more_work=true;return
            end
            state.inflight107=nil
            -- End of budget may coincide with the last acknowledged tier.
            if not action then table.remove(state.queue,1) end
            local after=deps.cookie107(deps.bulk107)
            state.seen[id]={category=entry.category107,earned=entry.earned107,
                cookie=after and after==cookie and after or nil,zero=entry.available107==0 and not pending(id) and not needs_local(id),
                status=entry.status107,available=entry.available107}
            state.sequence112=state.sequence112+1
            state.last112[id]={sequence=state.sequence112,status=entry.status107,available=entry.available107,
                category=entry.category107,earned=entry.earned107,at=Application.time_since_launch()}
            if pending(id) or entry.status107=='allocation_recovery' or result.blocked then
                actions[id]=nil
                if type(pending(id))=='table' and pending(id).dispatch108=='PREPARED' then
                    -- A proven PREPARED record is eligible for a later local
                    -- check only. No immediate re-entry on a conflicting read.
                    state.prepared_due108=Application.time_since_launch()+30
                end
            elseif entry.status107=='legal_completion' or entry.status107=='positive_after_ack' or entry.status107=='retry'
                or action and entry.status107=='unknown_balance' then
                remember(id,entry,entry.reason108 or entry.status107)
            else
                actions[id]=nil
                if entry.status107=='unknown_balance' then state.retry=true end
            end
            state.next=state.queue[1]
            if entry.status107~='zero' then
                log('event=BALANCE pattern='..id..' phase='..phase..' status='..tostring(entry.status107)
                    ..' available='..tostring(entry.available107 or 'unknown')..' reason='..tostring(entry.reason108 or entry.status107))
            end
            -- Invalidate the entire discovery view at its actual boundary.
            -- After mutation, the next grant obtains a fresh bulk witness.
            if not after or after~=cookie then result.more_work=true;return end
            return advance()
        end)
    end
    log('event=RESUME phase='..(next_action() and 'action' or state.phase)..' next='..tostring(next_action() or state.queue[1] or 'none')
        ..' left='..#state.queue..' due_actions='..#due)
    return advance():next(function()
        if not deps.context_is_current() or turn.scan107~=state then return end
        local zero,positive,legal,held=0,0,0,0
        local active=deps.cookie107(deps.bulk107)
        for _,memo in pairs(state.seen) do
            if active and memo.cookie==active then
                if memo.available==0 then zero=zero+1
                elseif memo.available and memo.available>0 then
                    positive=positive+1
                    if memo.status=='legal_completion' then legal=legal+1
                    elseif memo.status~='positive_after_ack' then held=held+1 end
                end
            end
        end
        local unknown=#families-zero-positive
        -- One final existing grant may finish this snapshot before expiry.
        -- Scheduling hint only. The original cookie and per-visit guard
        -- remain mandatory and no balance is carried across snapshots.
        result.tail124=active~=nil and unknown>0 and unknown<=12 and #state.queue>0
            and #state.queue<=12 and visits>0 and not result.blocked and not next(actions)
        if unknown>0 and #state.queue==0 then result.more_work=true end
        local rolling=0
        for id,entry in pairs(map) do
            local last=state.last112[id]
            if last and last.category==entry.category107 and last.earned==entry.earned107 and last.available~=nil then rolling=rolling+1 end
        end
        log(string.format('event=BALANCES107 zero=%d positive=%d legal_completion=%d held_positive=%d unknown=%d pending_visits=%d rolling_observed112=%d',
            zero,positive,legal,held,unknown,#state.queue,rolling))
    end)
end

function Farm.run(mod,token,deps)
    local result={writes=0,unlocks=0,fodder=0,deferred=0,dispatches109=0,reconciled109=0,observed109=0}
    local Economy=deps.economy
    if type(Economy)~='table' or type(Economy.choose_offer)~='function' then
        return Promise.resolved({writes=0,blocked=true,reason='economy_unavailable'})
    end
    local book=deps.book
    book.mastery_h40=type(book.mastery_h40)=='table' and book.mastery_h40 or {}
    book.mastery_wait146=type(book.mastery_wait146)=='table' and book.mastery_wait146 or {}
    local session_id=type(os)=='table' and type(os.time)=='function'
        and tostring(os.time()) or 'SESSION_TIME_UNKNOWN'
    -- The persistent account-scoped ledger is reused. No second planner,
    -- no independent purchase scheduler, no wall-clock background process.
    local function record_economic(pattern,fields)
        local old=book.mastery_wait146[pattern]
        local next_row=type(old)=='table' and old or {}
        for key,value in pairs(type(fields)=='table' and fields or {}) do next_row[key]=value end
        next_row.session_id=session_id
        next_row.account_id=deps.owner
        next_row.character_id=tostring(deps.current_character_id() or '')
        book.mastery_wait146[pattern]=next_row
        return deps.persist()
    end
    local remaining=deps.max_operations or 64
    local scanned,priority_done,other_done,skips=0,0,0,{}
    local account_masteries={} -- HOTFIX126: single native account read, no per-family track GET
    local allocation_catalogs={} -- per-run verified sticker books; updated after every POST
    local priority_diagnostics={} -- one mapping warning per family, never flood every wave
    local priority_unverified={} -- guard against unknown/ambiguous identity
    local function skip(why) skips[why]=(skips[why] or 0)+1 end
    local function log125(message)
        if type(mod.info)=="function" then pcall(mod.info,mod,"%s","SMARTMASTERY128 "..message) end
    end
    local function current() return deps.context_is_current() and remaining>0 end
    local function snapshot() return deps.fresh_snapshot() end
    -- HOTFIX127: already earned Mastery points are ACCOUNT data, not a weapon
    -- inventory operation. The old snapshot gate rejected every run with
    -- preset_gaps>0, or when a hub transition invalidated the gear snapshot.
    -- For the points-only lane, enumerate native MasteryService tracks first.
    -- We never inspect, equip, buy, sacrifice or change physical gear here.
    local discovery_hold120
    local function native_point_families()
        local service=Managers and Managers.data_service and Managers.data_service.mastery
        if not service or type(service.get_all_masteries)~='function'
            or type(deps.call_method)~='function' then
            skip('native_mastery_service_unavailable')
            return Promise.resolved(nil)
        end
        local read=deps.independent_points104 and deps.point_tracks104 and deps.point_tracks104()
            or (not deps.independent_points104 and deps.call_method(service,service.get_all_masteries))
        if not read then return Promise.resolved(nil) end
        return read:next(function(all_masteries)
            if type(all_masteries)~='table' then
                skip('native_mastery_snapshot_invalid')
                return nil
            end
            local ok_ui,UISettings=pcall(require,'scripts/settings/ui/ui_settings')
            local ok_items,MasterItems=pcall(require,'scripts/backend/master_items')
            local patterns=ok_ui and UISettings and UISettings.weapon_patterns
            if type(patterns)~='table' or not ok_items or not MasterItems
                or type(MasterItems.get_item)~='function' then
                skip('native_weapon_mark_catalog_missing')
                return nil
            end
            local families={}
            local total_tracks,point_tracks=0,0
            if deps.independent_points104 then
                if not current() or not deps.cookie107(all_masteries) then return nil end
                deps.bulk107=all_masteries
                deps.version107=MasterItems.get_cached_version()
                if deps.version107==nil then return nil end
            end
            local current_char=tostring(deps.current_character_id() or '')
            for key,mastery in pairs(all_masteries) do
                -- Native get_all_masteries is indexed by mastery_id=weapon pattern.
                local pattern=type(mastery)=='table' and mastery.mastery_id or key
                if type(pattern)=='string' and type(mastery)=='table'
                    and patterns[pattern]~=nil then
                    total_tracks=total_tracks+1
                    account_masteries[pattern]=mastery
                    local ok_points,unlocked=pcall(Mastery.get_all_unlocked_points,mastery)
                    local points=ok_points and tonumber(unlocked) or nil
                    local prior=book.mastery_h40[pattern]
                    if points and (points>0 or type(prior)=='table' and (prior.allocation_intent or Farm.review109(prior)
                        or deps.independent_points104 and type(prior.fodder_intent)=='table'
                            and prior.fodder_intent.status=='purchase_preflight')) then
                        if points>0 then point_tracks=point_tracks+1 end
                        local native=patterns[pattern]
                        local selected,selected_profile=nil,false
                        local unverified_priority=false
                        local priorities,hold107={},nil
                        for _,mark in ipairs(type(native.marks)=='table' and native.marks or {}) do
                            local id=mark and mark.item
                            local ok_item,item=pcall(MasterItems.get_item,id)
                            if ok_item and type(item)=='table' and type(item.name)=='string'
                                and (not deps.independent_points104 or item.name==id and item.parent_pattern==pattern
                                    and type(item.weapon_template)=='string' and item.weapon_template~='') then
                                local archetypes=type(item.archetypes)=='table' and item.archetypes or {}
                                if #archetypes==0 then
                                    if deps.independent_points104 and deps.needs_priority107(item.weapon_template) then
                                        hold107='required_archetype_unknown';unverified_priority=true
                                    end
                                    archetypes={''}
                                end
                                for _,archetype in ipairs(archetypes) do
                                    local entry={gear_id='mastery:'..pattern,
                                        character_id=current_char,
                                        item={name=item.name,parent_pattern=pattern,
                                            item_type=item.item_type,weapon_template=item.weapon_template},
                                        template=item.weapon_template or id,
                                        archetype=archetype,power=0,rarity=0,
                                        equipped=false,synthetic_mastery=true}
                                    local profiled=deps.has_blessing_profile(entry)==true
                                    if profiled then
                                        priorities[#priorities+1]={template=entry.template,archetype=archetype}
                                    elseif deps.priority_unverified106 and deps.priority_unverified106(entry) then
                                        unverified_priority=true;hold107='explicit_unverified_pair'
                                    end
                                    if not selected or (profiled and not selected_profile) then
                                        selected,selected_profile=entry,profiled
                                    end
                                end
                            else
                                -- An unavailable sibling without any bound preference
                                -- cannot reserve this account's independent point pool.
                                if not deps.independent_points104 or deps.needs_priority107(id) then
                                    unverified_priority=true;hold107='required_mark_unavailable'
                                end
                            end
                        end
                        if not selected then
                            -- Native category may still be read; unknown priority holds writes.
                            unverified_priority=true
                            -- Keep a family-only descriptor for discovery; never a physical item.
                            selected={gear_id='mastery:'..pattern,
                                character_id=current_char,
                                item={name=pattern,parent_pattern=pattern},
                                template=pattern,archetype='',power=0,
                                rarity=0,equipped=false,synthetic_mastery=true}
                        end
                        selected.priority_unverified106=unverified_priority
                        selected.priorities107=priorities;selected.hold107=hold107
                        selected.earned107=points
                        selected.category107=Farm.category107(pattern)
                        families[#families+1]=selected
                    end
                end
            end
            table.sort(families,function(a,b)
                local a_priority=deps.has_blessing_profile(a)==true
                local b_priority=deps.has_blessing_profile(b)==true
                if a_priority~=b_priority then return a_priority end
                return tostring(a.item.parent_pattern)<tostring(b.item.parent_pattern)
            end)
            log125(string.format('event=DISCOVERY source=native tracks=%d with_earned_points=%d to_check=%d',
                total_tracks,point_tracks,#families))
            -- Zero point-bearing patterns is a legitimate empty result, not
            -- a reason to scan all physical inventory or perform POSTs.
            if total_tracks==0 then
                skip('native_mastery_tracks_empty')
                return nil
            end
            return families
        end):catch(function(error)
            -- The exact retired optional owner is already requeued by the
            -- scheduler. Its late response cannot authorize a new operation.
            if deps.independent_points104 and not current() and type(deps.reason107)=='function'
                and deps.reason107()=='SCHEDULED_SHOP_TURN102' then
                discovery_hold120='optional_read_retired'
                skip(discovery_hold120)
                log125('event=DISCOVERY source=native status=retired reason=SCHEDULED_SHOP_TURN102')
                return nil
            end
            skip('native_mastery_read_failed')
            log125('event=DISCOVERY source=native status=failed')
            return nil
        end)
    end
    local function list_families()
        if deps.allocation_only==true then
            return native_point_families():next(function(families)
                if type(families)=='table' then return families end
                if deps.independent_points104 then return nil end
                -- Fallback is explicitly read-only and does NOT require a
                -- complete preset topology: that matters for sacrifices,
                -- not for spending already earned, family-scoped points.
                return snapshot():next(function(state)
                    if not state or type(state.all)~='table' then return nil end
                    local chosen,seen={},{}
                    for _,entry in ipairs(state.all) do
                        local item=entry and entry.item
                        local pattern=item and item.parent_pattern
                        if type(pattern)=='string' and not seen[pattern]
                            and type(item.name)=='string' and entry.template then
                            seen[pattern]=true
                            chosen[#chosen+1]=entry
                        end
                    end
                    table.sort(chosen,function(a,b)
                        local ap=deps.has_blessing_profile(a)==true
                        local bp=deps.has_blessing_profile(b)==true
                        if ap~=bp then return ap end
                        return tostring(a.item.parent_pattern)<tostring(b.item.parent_pattern)
                    end)
                    log125(string.format('event=DISCOVERY source=inventory_fallback families=%d preset_gaps=%d',
                        #chosen,tonumber(state.preset_gaps) or -1))
                    return chosen
                end)
            end)
        end
        return snapshot():next(function(state)
            if not state or type(state.all)~="table" or (state.preset_gaps or 0)>0 then return nil end
            local sorted={}
            for _,e in ipairs(state.all) do sorted[#sorted+1]=e end
            table.sort(sorted,deps.policy.priority)
            local families,seen={},{}
            local current_char=tostring(deps.current_character_id() or '')
            for _,e in ipairs(sorted) do
                local pattern=e.item and e.item.parent_pattern
                if type(pattern)=="string" and type(e.item.name)=="string"
                    and e.gear_id and e.character_id and e.template then
                    local prior=seen[pattern]
                    if not prior then
                        seen[pattern]=e
                        families[#families+1]=e
                    elseif (deps.has_blessing_profile(e) and not deps.has_blessing_profile(prior))
                       or (deps.has_blessing_profile(e)==deps.has_blessing_profile(prior)
                       and prior.character_id~=current_char and e.character_id==current_char) then
                        seen[pattern]=e
                        for i=1,#families do
                            if families[i]==prior then families[i]=e;break end
                        end
                    end
                end
            end
            -- Give the currently selected character first chance at its
            -- already-earned points. The separate priority wave still ensures
            -- required H40 blessings are handled before filler purchases.
            local function order_families()
                table.sort(families,function(a,b)
                    local a_cur=tostring(a.character_id or '')==current_char
                    local b_cur=tostring(b.character_id or '')==current_char
                    if a_cur~=b_cur then return a_cur end
                    local a_profile=deps.has_blessing_profile(a)==true
                    local b_profile=deps.has_blessing_profile(b)==true
                    if a_profile~=b_profile then return a_profile end
                    if (a.equipped==true)~=(b.equipped==true) then return a.equipped==true end
                    return tostring(a.item.parent_pattern)<tostring(b.item.parent_pattern)
                end)
                return families
            end
            -- Mastery points belong to an account-wide weapon PATTERN, not a
            -- physical gear UUID. A user may have earned points even after
            -- sacrificing their last copy of that weapon. Discover those
            -- families read-only from vanilla MasteryService, if available.
            local service=Managers and Managers.data_service and Managers.data_service.mastery
            if not service or type(service.get_all_masteries)~='function'
                or type(deps.call_method)~='function' then return order_families() end
            return deps.call_method(service,service.get_all_masteries):next(function(all_masteries)
                -- Cache all returned account tracks even if the optional
                -- catalog of UNOWNED weapon marks is not available. Otherwise
                -- the whole optimization silently falls back to 43 HTTP GETs.
                for pattern,mastery in pairs(type(all_masteries)=='table' and all_masteries or {}) do
                    local canonical_pattern=type(mastery)=='table' and mastery.mastery_id or pattern
                    if type(canonical_pattern)=='string' and type(mastery)=='table' then
                        account_masteries[canonical_pattern]=mastery
                    end
                end
                local ok_ui,UISettings=pcall(require,'scripts/settings/ui/ui_settings')
                local ok_items,MasterItems=pcall(require,'scripts/backend/master_items')
                local patterns=ok_ui and UISettings and UISettings.weapon_patterns
                if not ok_items or not MasterItems or not patterns then
                    skip('unowned_mastery_catalog_unavailable')
                    return order_families()
                end
                for pattern,mastery in pairs(type(all_masteries)=='table' and all_masteries or {}) do
                    if type(pattern)=='string' and not seen[pattern] then
                        local ok,unlocked=pcall(Mastery.get_all_unlocked_points,mastery)
                        local native=patterns[pattern]
                        local mark=native and type(native.marks)=='table' and native.marks[1]
                        local master_id=mark and mark.item
                        local ok_item,item=pcall(MasterItems.get_item,master_id)
                        if ok and type(mastery)=='table'
                           and ok_item and type(item)=='table' and type(item.name)=='string' then
                            local item_copy={name=item.name,parent_pattern=pattern,
                                             item_type=item.item_type,weapon_template=item.weapon_template}
                            local virtual={gear_id='mastery:'..pattern,
                                           character_id=current_char,
                                           item=item_copy,template=item.weapon_template or master_id,
                                           archetype='',power=0,rarity=0,equipped=false,
                                           synthetic_mastery=true, native_pattern_verified=true}
                            seen[pattern]=virtual
                            families[#families+1]=virtual
                        end
                    end
                end
                return order_families()
            end):catch(function()
                skip('all_masteries_read_failed')
                return order_families()
            end)
        end)
    end
    -- One verified purchase per family per round. Every round first tries the
    -- explicitly required H40 blessings, then (and only then) all remaining tiers.
    -- Do NOT use the complete-book plan here: unknown future points would make it
    -- return nil and old HOTFIX117 incorrectly interpreted nil as all_unlocked.
    local function allocate_one(entry,mode,costs,exact107)
        local pattern=entry.item.parent_pattern
        local independent=deps.independent_points104
        local function scope107()
            return deps.context_is_current() and (not independent or deps.version107==MasterItems.get_cached_version()
                and entry.category107~=nil and Farm.category107(pattern)==entry.category107)
        end
        if not current() or not scope107() then
            entry.reason108='category_or_context_changed107'
            skip(entry.reason108);return Promise.resolved(false)
        end
        local initial=book.mastery_h40[pattern]
        if initial~=nil and type(initial)~='table' then return Promise.resolved(false) end
        local expected=initial and table.clone_instance(initial) or nil
        local mstate=initial and table.clone_instance(initial) or {}
        local function save_row104()
            if deps.persist_allocation104 then
                if not deps.persist_allocation104(pattern,expected,mstate) then
                    if independent then entry.status107='durability_unknown';result.blocked=true end
                    return false
                end
                expected=table.clone_instance(mstate)
                return true
            end
            book.mastery_h40[pattern]=mstate
            return deps.persist()
        end
        local function not_sent109(proof,why)
            local exact=mstate.allocation_intent
            if type(proof)~='table' or proof.intent~=exact or type(exact)~='table'
                or exact.protocol109~=109 or exact.dispatch108~='PREPARED'
                or (proof.phase~='ZERO_CALLS' and proof.phase~='VERIFIED_PREPARED')
                or not expected or not table.equals(expected.allocation_intent,exact)
                or not scope107() or entry.status107=='durability_unknown' then return false end
            mstate.allocation_nonentry109=table.clone_instance(exact)
            mstate.allocation_nonentry109.dispatch108='NOT_DISPATCHED'
            mstate.allocation_nonentry109.reason=why
            mstate.allocation_intent=nil
            if not save_row104() then return false end
            entry.status107='retry';entry.reason108=why
            return true
        end
        local reviewing=Farm.review109(mstate)
        if reviewing and not independent then skip('prior_attribution109');return Promise.resolved(false) end
        -- No paid physical crafting is authorized here. A missing or
        -- provisional 2+2 profile alone cannot forbid legal native tiers.
        -- An explicit unresolved priority and a pending same-family XP
        -- transaction still reserve the relevant family.
        local unverified_priority=entry.priority_unverified106==true
            or deps.priority_unverified106 and deps.priority_unverified106(entry)==true
        if unverified_priority then priority_unverified[pattern]=true end
        if not independent and type(mstate.allocation_intent)=='table' and mstate.allocation_intent.dispatch108 then
            skip('independent_recovery_required108');return Promise.resolved(false)
        end
        if not independent and (mstate.fodder_intent or mstate.fodder_blocked) then
            skip('same_family_fodder_unresolved106');return Promise.resolved(false)
        end
        -- For families without a configured H40 pair there is NOTHING to
        -- look up during the priority phase. They must still be handled in
        -- the later completion phase, even with no equipped weapon.
        if not independent and mode=='priority' and deps.has_blessing_profile(entry)~=true and not mstate.allocation_intent then
            return Promise.resolved(false)
        end
        -- A resolver failure is not proof that the desired H40 blessing is absent.
        -- It must never silently turn into a speculative completion purchase.
        if not independent and mode=='complete' and priority_unverified[pattern] and not mstate.allocation_intent then
            skip('priority_identity_unverified')
            return Promise.resolved(false)
        end
        if not independent and mstate.allocation_blocked and not mstate.allocation_intent then
            skip('old_allocation_blocked')
            return Promise.resolved(false)
        end
        -- Check earned points FIRST; most mastery families have none and
        -- should not cause three unrelated crafting API requests per pass.
        -- Pending POSTs still need reconciliation even when points==0.
        local cached=account_masteries[pattern]
        local cookie=independent and deps.cookie107(deps.bulk107)
        local bulk=independent and mode=='priority' and cookie and not exact107 and not reviewing and not mstate.allocation_intent
            and cached==deps.bulk107[pattern] and type(cached)=='table'
        local read=(bulk or not independent and type(cached)=='table') and Promise.resolved(cached) or deps.get_mastery(pattern)
        return read:next(function(mastery)
            if type(mastery)~='table' or mastery.mastery_id~=pattern then skip('mastery_family_unverified106');return false end
            local points
            if type(Mastery.get_all_unlocked_points)=='function' then
                local ok,value=pcall(Mastery.get_all_unlocked_points,mastery)
                if ok then points=tonumber(value) end
            end
            if points==nil or points<0 then skip('mastery_points_unavailable');return false end
            if not scope107() then return false end
            if points==0 and not reviewing and not mstate.allocation_intent and not (independent
                and type(mstate.fodder_intent)=='table' and mstate.fodder_intent.status=='purchase_preflight') then
                entry.status107='zero';entry.available107=0;return false
            end
            local catalog_reader=deps.mastery_catalog_for or deps.catalog_for
            local cached_catalog=allocation_catalogs[pattern]
            local catalog_request=not deps.independent_points104 and cached_catalog and Promise.resolved(cached_catalog) or catalog_reader(entry)
            return catalog_request:next(function(catalog)
                if not scope107() then return false end
                if not independent and catalog and catalog.available==true then allocation_catalogs[pattern]=catalog end
                if not catalog or catalog.available~=true or type(catalog.blessings)~='table'
                    or #catalog.blessings==0 or not catalog.trait_category then
                    skip('catalog_unavailable')
                    return false
                end
                -- HOTFIX128: completion never depends on resolving external
                -- profile names. All remaining tiers are native sticker IDs.
                -- Priority is resolved only from exact verified native keys.
                if independent then
                    if catalog.trait_category~=entry.category107 or bulk and deps.cookie107(deps.bulk107)~=cookie
                        or not bulk and not deps.allocation_current104(mastery,pattern) then
                        entry.reason108=catalog.trait_category~=entry.category107 and 'category_mismatch'
                            or bulk and 'bulk_generation' or 'family_currentness'
                        skip(entry.reason108);return false
                    end
                    local available=deps.mastery_policy.point_balance104(catalog.blessings,costs,points,RankSettings.max_trait_rank)
                    entry.available107=available
                    if available==nil then skip('balance_unverified107');return false end
                    local wait=book.mastery_wait146 and book.mastery_wait146[pattern]
                    local phase,held=Farm.fodder_phase107(deps.owner,pattern,mstate,wait)
                    if held then
                        entry.status107='fodder_'..phase;skip(entry.status107);return false
                    end
                    if phase~='clear' then
                        if not deps.terminal_current91(pattern,expected,wait) then
                            entry.status107='fodder_durable_mismatch';return false
                        end
                        if phase=='local_non_entry' then
                            -- No native call. Keep selected route and all unrelated
                            -- evidence; only the exact unentered intent can retire.
                            if not deps.begin_allocation104(pattern) or not scope107()
                                or not deps.terminal_current91(pattern,expected,wait) then
                                entry.status107='local_preimage_held';return false
                            end
                            mstate.fodder_nonentry107=table.clone_instance(mstate.fodder_intent)
                            mstate.fodder_nonentry107.status='purchase_not_dispatched'
                            mstate.fodder_intent=nil
                            if not save_row104() or not deps.terminal_current91(pattern,mstate,wait) then
                                entry.status107='local_readback_held';return false
                            end
                            log125('event=FODDER_NON_ENTRY pattern='..pattern..' selection=retained')
                        end
                    end
                    if reviewing and not mstate.allocation_intent then
                        local old=mstate.allocation_nonentry108
                        local turn=deps.point_turn107
                        local price=tonumber(costs.tier_costs[tostring(old.rarity)] or costs.tier_costs[old.rarity])
                        entry.status107='prior_attribution_held109'
                        if not turn or old.account~=deps.owner or old.native_account108~=turn.account
                            or old.environment108~=tostring(turn.env) or old.family~=pattern
                            or old.category~=entry.category107 or type(old.id)~='string' or old.id==''
                            or type(old.rarity)~='number' or old.rarity<1 or old.rarity>RankSettings.max_trait_rank
                            or not price or price<=0 or price~=old.cost or type(old.available)~='number'
                            or old.available<price or type(old.earned)~='number' or old.earned<old.available
                            or (old.phase~='priority' and old.phase~='complete')
                            or deps.mastery_policy.sticker_status(catalog.blessings,old.id,old.rarity)~='seen'
                            or not scope107() or not deps.allocation_current104(mastery,pattern)
                            or not deps.begin_allocation104(pattern) then return false end
                        mstate.nonentry_review109={version=109,state='SEEN_ATTRIBUTION_UNKNOWN',
                            original=table.clone_instance(old),earned=points,available=available,
                            exact_delta=points==old.earned and available==old.available-price}
                        if not save_row104() then return false end
                        result.observed109=result.observed109+1
                        entry.status107=available==0 and 'zero' or 'positive_after_ack'
                        return false
                    end
                    if mstate.allocation_intent then entry.status107='allocation_recovery'
                    elseif mstate.allocation_blocked then entry.status107='allocation_blocked';return false
                    elseif available==0 then entry.status107='zero';return false end
                end
                local pending=mstate.allocation_intent
                if pending then
                    if type(pending)~='table' or (pending.account and pending.account~=deps.owner)
                        or (pending.family and pending.family~=pattern)
                        or (pending.category and pending.category~=catalog.trait_category) then
                        skip('old_allocation_identity_unknown104');return false
                    end
                    local status=deps.mastery_policy.sticker_status(catalog.blessings,pending.id,pending.rarity)
                    local available=deps.mastery_policy.point_balance104(catalog.blessings,costs,points,RankSettings.max_trait_rank)
                    if pending.dispatch108~=nil then
                        local turn=deps.point_turn107
                        local price=type(costs.tier_costs)=='table' and
                            tonumber(costs.tier_costs[tostring(pending.rarity)] or costs.tier_costs[pending.rarity])
                        if not independent or not turn or pending.account~=deps.owner or pending.native_account108~=turn.account
                            or pending.environment108~=tostring(turn.env) or pending.family~=pattern
                            or pending.category~=entry.category107 or type(pending.id)~='string' or not price or price~=pending.cost
                            or type(pending.available)~='number' or pending.available<price or pending.earned~=points
                            or (pending.phase~='complete' and pending.phase~='priority') then
                            skip('typed_allocation_scope108');return false
                        end
                        if pending.dispatch108=='PREPARED' then
                            if pending.protocol109==109 then
                                if status=='unseen' and available==pending.available and scope107()
                                    and deps.allocation_current104(mastery,pattern) and deps.begin_allocation104(pattern) then
                                    not_sent109({intent=pending,phase='VERIFIED_PREPARED'},'prepared_not_entered109')
                                end
                                return false
                            end
                            -- OFF108 PREPARED could have crossed the faulty adapter.
                            if pending.protocol109~=nil or status~='seen' then skip('prior_entry_unknown109');return false end
                        elseif pending.dispatch108~='ENTERED' then skip('allocation_phase_unknown');return false end
                    end
                    if status=='seen' and available~=nil then
                        if pending.available~=nil and (type(pending.cost)~='number'
                            or pending.earned~=points or available~=pending.available-pending.cost) then
                            skip('old_allocation_balance_unconfirmed104');return false
                        end
                        if not current() or deps.allocation_current104 and not deps.allocation_current104(mastery,pattern)
                            or deps.begin_allocation104 and not deps.begin_allocation104(pattern) then return false end
                        mstate.allocation_last104={id=pending.id,rarity=pending.rarity,category=catalog.trait_category,
                            state='RECONCILED_NATIVE_STICKER',available=available,
                            original109=table.clone_instance(pending),attribution109='UNPROVEN'}
                        mstate.allocation_intent=nil;mstate.allocation_blocked=nil
                        if not save_row104() then skip('reconcile_persist_failed');return false end
                        result.reconciled109=result.reconciled109+1
                        log125(string.format('event=RECONCILE pattern=%s tier=%s verified=seen',pattern,tostring(pending.rarity)))
                        if independent then
                            entry.status107=available==0 and 'zero' or 'positive_after_ack'
                            entry.available107=available
                            return false
                        end
                    else
                        skip('old_allocation_unconfirmed');return false
                    end
                end
                if mstate.allocation_blocked then return false end
                local targets,why={traits={}},nil
                if independent then
                    if entry.available107==0 then entry.status107='zero';return false end
                    targets,why=deps.priority107(entry,catalog)
                    if not targets or why then
                        entry.status107='priority_'..tostring(why or 'unknown')
                        skip('priority_unverified107');return false
                    end
                elseif unverified_priority then skip('priority_identity_unverified106');return false
                elseif mode=='priority' and deps.has_blessing_profile(entry)~=true then return false
                elseif mode=='complete' and priority_unverified[pattern] then return false
                elseif mode=='priority' then
                    local ok,resolved,reason=pcall(deps.resolve_blessing_targets,entry,catalog)
                    targets,why=resolved,reason
                    local unsafe = not ok or type(targets)~='table' or (type(why)=='string' and
                        (why:find('unknown_profile_label',1,true) or
                         why:find('ambiguous_native_id',1,true) or
                         why:find('duplicate_native_id',1,true) or
                         why:find('missing_native_tiers',1,true)))
                    if unsafe then
                        priority_unverified[pattern]=true
                        skip('priority_identity_unverified')
                        if not priority_diagnostics[pattern] then
                            priority_diagnostics[pattern]=true
                            log125(string.format('event=PROFILE_IDENTITY pattern=%s status=UNVERIFIED reason=%s',
                                tostring(pattern),tostring(why or (ok and 'invalid_result' or resolved))))
                        end
                        return false
                    end
                    if why and why~='no_candidate_profile' and not priority_diagnostics[pattern] then
                        priority_diagnostics[pattern]=true
                        log125(string.format('event=PROFILE_IDENTITY pattern=%s status=partial_or_unavailable reason=%s verified=%d',
                            tostring(pattern),tostring(why),#(targets.traits or {})))
                    end
                end
                local requested=mode
                if independent then requested='priority' end
                local op,reason=deps.mastery_policy.next_allocation(
                    catalog.blessings,targets.traits or {},costs,points,requested,RankSettings.max_trait_rank)
                if independent and not op and reason=='priority_complete' then
                    op,reason=deps.mastery_policy.next_allocation(catalog.blessings,{},costs,points,'complete',RankSettings.max_trait_rank)
                    if op and mode=='priority' then
                        entry.status107='legal_completion';return false
                    end
                elseif independent and op then
                    -- A changed priority always precedes filler, also on resume.
                    mode='priority'
                end
                if not op then
                    entry.status107='no_legal_'..tostring(reason or 'plan')
                    if reason~='priority_complete' and reason~='no_available_points' then skip(reason or 'no_plan') end
                    return false
                end
                if independent then
                    entry.status107='retry'
                    -- Re-enter the actual planner with exact track and strict
                    -- sticker reads; never dispatch from a cached discovery.
                    if bulk then return allocate_one(entry,mode,costs,true) end
                end
                local protected
                local function gate108()
                    if not scope107() then return false,'category_or_context' end
                    if not independent then return true end
                    local valid,why=deps.allocation_current104(mastery,pattern)
                    if not valid then return false,why end
                    local allowed,reason,epoch=deps.begin_allocation104(pattern,protected)
                    if not allowed then return false,reason end
                    protected=protected or epoch
                    if not protected then return false,'missing_owner_epoch' end
                    return true
                end
                local ready,reason108=gate108()
                if not ready then
                    entry.reason108=reason108 or 'pre_intent';skip(entry.reason108);return false
                end
                local intent={id=op.trait_id,rarity=op.rarity,phase=mode,account=deps.owner,
                    family=pattern,category=catalog.trait_category,cost=op.cost,available=op.available,earned=points}
                mstate.allocation_intent=intent
                intent.protocol109=109
                intent.dispatch108='PREPARED'
                if independent then
                    intent.native_account108=deps.point_turn107.account
                    intent.environment108=tostring(deps.point_turn107.env)
                else
                    local saved,account=Safety37.journal_scope84()
                    if saved~=deps.owner or not account then return false end
                    intent.native_account108=account
                    intent.environment108=tostring(rawget(_G,'BACKEND_ENV'))
                end
                if not save_row104() then skip('intent_not_persisted');return false end
                entry.status107='allocation_recovery'
                local port={schema=109,phase='READY',intent=intent}
                function port.enter(service,family,operations)
                    if port.phase~='READY' or port.intent~=mstate.allocation_intent or remaining<=0
                        or not Managers.data_service or service~=Managers.data_service.mastery
                        or independent and service~=deps.point_turn107.mastery or family~=pattern or #operations~=1
                        or operations[1].trait_name~=intent.id or operations[1].rarity~=intent.rarity then
                        entry.reason108='native_batch_identity';return false
                    end
                    local valid,why=gate108()
                    if not valid then entry.reason108=why;return false end
                    intent.dispatch108='ENTERED'
                    if not save_row104() then return false end
                    if not scope107() or independent and not deps.allocation_current104(mastery,pattern) then
                        entry.reason108='native_boundary_changed';return false
                    end
                    return true
                end
                function port.charge()
                    remaining=remaining-1
                    result.dispatches109=result.dispatches109+1
                    pcall(log125,string.format('event=DISPATCH109 pattern=%s tier=%d possible=true',pattern,op.rarity))
                end
                log125(string.format('event=PLAN pattern=%s phase=%s trait=%s tier=%d cost=%d available=%d',
                    pattern,mode,op.trait_id,op.rarity,op.cost,op.available))
                local purchase=deps.backend:purchase_mastery_trait(pattern,op.trait_id,op.rarity,port)
                if port.phase=='ZERO_CALLS' then
                    local why=entry.reason108 or 'port_zero_calls109'
                    not_sent109(port,why);skip(why)
                end
                return purchase:next(function(ack)
                    if port.phase~='SOURCE_OBSERVED' or not port.source or not scope107() then return false end
                    if type(ack)~='table' or ack.submitted~=true or ack.trait_id~=op.trait_id or ack.rarity~=op.rarity then
                        skip('native_ack_unknown104');return false
                    end
                    -- Capture the generation AFTER the native source observer.
                    local stamp=independent and deps.post_stamp109(protected)
                    if independent and not stamp then skip('post_generation109');return false end
                    return deps.backend:get_trait_sticker_book(catalog.trait_category,true,true):next(function(refreshed)
                        if deps.mastery_policy.sticker_status(refreshed,op.trait_id,op.rarity)~='seen' then
                            skip('post_unconfirmed');return false
                        end
                        return deps.get_mastery(pattern):next(function(fresh)
                            local ok,total=pcall(Mastery.get_all_unlocked_points,fresh)
                            local available=ok and deps.mastery_policy.point_balance104(refreshed,costs,tonumber(total),RankSettings.max_trait_rank)
                            if not scope107() or independent and not deps.post_stamp109(protected,stamp)
                                or deps.allocation_current104 and not deps.allocation_current104(fresh,pattern)
                                or tonumber(total)~=points or available~=op.available-op.cost then
                                skip('point_readback_unconfirmed104');return false
                            end
                            mstate.allocation_last104={id=op.trait_id,rarity=op.rarity,category=catalog.trait_category,
                                cost=op.cost,available=available,state='ACK_STICKER_POINTS_CONFIRMED'}
                            mstate.allocation_intent=nil;mstate.allocation_blocked=nil
                            if not save_row104() then skip('confirmation_not_persisted');return false end
                            catalog.blessings=refreshed;account_masteries[pattern]=fresh
                            entry.available107=available
                            entry.status107=available==0 and 'zero' or 'positive_after_ack'
                            result.writes=result.writes+1;result.unlocks=result.unlocks+1
                            if mode=='priority' then priority_done=priority_done+1 else other_done=other_done+1 end
                            log125(string.format('event=CONFIRMED pattern=%s phase=%s trait=%s tier=%d remaining_points=%d',
                                pattern,mode,op.trait_id,op.rarity,available))
                            return true
                        end)
                    end)
                end):catch(function()
                    -- Exact persisted intent survives any uncertain native result.
                    if port.phase=='POSSIBLE_ENTRY' or port.phase=='SOURCE_OBSERVED' then
                        skip('backend_ambiguous');result.blocked=true
                    elseif port.phase~='ZERO_CALLS' then skip('no_dispatch_proof109') end
                    return false
                end)
            end)
        end):catch(function(error)
            skip('family_read_failed')
            log125(string.format('event=SKIP pattern=%s phase=%s reason=family_read_failed',
                tostring(pattern),mode))
            return false
        end)
    end
    local function route64(q,row,plan)
        local o=q and q.offer
        local identity=o and o.native_identity64
        if type(identity)~='table' or identity.owner~=q.owner60 or identity.currency~='credits'
            or identity.offer~=o.offer_id or identity.price~=o.price_amount then return nil end
        return {schema64=1,phase='SELECTED',save_account=deps.owner,owner=q.owner60,family=row.pattern,
            wave=plan.current_stage,target=plan.target,required_xp=row.missing_xp,store=q.source_kind,
            offer=o.offer_id,currency=o.price_type,price=o.price_amount,identity=table.clone(identity),
            expiry=q.source_expiry_ms or false,global_expiry=q.global_valid_until60,master=o.master_id,
            mark=o.weapon_template,rarity=o.rarity,expertise=o.expertise_level,base_level=o.base_item_level,
            preparation={credits=q.cost.credits-o.price_amount,plasteel=q.cost.plasteel,diamantine=q.cost.diamantine},
            expected_xp=q.expected_xp,policy=row.policy}
    end
    local function same_route64(a,b)
        if type(a)~='table' or type(b)~='table' then return false end
        local x,y=table.clone(a),table.clone(b)
        -- The bounded global evidence horizon is refreshed, not a native offer identity.
        x.global_expiry=nil;y.global_expiry=nil
        return table.equals(x,y)
    end
    local function clear_selection64(pattern,why)
        return record_economic(pattern,{selected_route64=false,next_context60=false,next_offer60=false,
            next_gear60=false,deferred_reason=why})
    end
    local function selected64()
        local keys={}
        for pattern,row in pairs(book.mastery_wait146) do
            if type(row)=='table' and row.account_id==deps.owner and type(row.selected_route64)=='table' then
                keys[#keys+1]=pattern
            end
        end
        table.sort(keys)
        local pattern=keys[1]
        return pattern,pattern and book.mastery_wait146[pattern].selected_route64
    end
    local function settle_fodder64(pattern,mstate)
        local r=mstate.fodder_intent
        local owner=tostring(deps.current_character_id() or '')
        local scope90={Safety37.journal_scope84()}
        local env90=rawget(_G,'BACKEND_ENV')
        local function exact_scope90()
            local d,a,b,s,g=Safety37.journal_scope84()
            return d==deps.owner and a~=nil and d==scope90[1] and a==scope90[2]
                and b==scope90[3] and s==scope90[4] and g==scope90[5] and rawget(_G,'BACKEND_ENV')==env90
        end
        local function hold(why)
            log125('MASTERY_FODDER64 family='..pattern..' phase='..tostring(type(r)=='table' and r.status)..' blocker='..why)
            -- Read failures are not economic transitions. Keep the receipt and
            -- its durable protection unchanged, including on an obsolete callback.
            return why
        end
        local function terminal_read90(proof)
            if not proof or proof.owner~=owner or not current() or not exact_scope90() or not deps.backend:active_fodder_context64(owner)
                or type(deps.fodder_receipt_current90)~='function' or type(mod.penance_inventory_generation67)~='function'
                or type(mod.background_gear_mutation75)~='function' then return Promise.resolved(hold('FODDER_TERMINAL_CONTEXT_UNKNOWN90')) end
            local generation=mod.penance_inventory_generation67()
            local mutation=mod.background_gear_mutation75()
            local services=Managers and Managers.data_service
            local mastery=services and services.mastery
            if not mastery or generation==nil or mutation==nil then return Promise.resolved(hold('FODDER_TERMINAL_GENERATION_UNKNOWN90')) end
            if type(deps.terminal_current91)~='function' or type(deps.terminal_persist91)~='function'
                or type(deps.terminal_read91)~='function' then return Promise.resolved(hold('FODDER_TERMINAL_PORT_UNKNOWN91')) end
            local expected=table.clone(mstate)
            local economic=book.mastery_wait146[pattern]
            local expected_economic=type(economic)=='table' and table.clone(economic) or economic
            local function scope_valid92()
                return current() and exact_scope90() and mstate.fodder_intent==r and Managers and Managers.data_service==services and services.mastery==mastery
                    and deps.backend:active_fodder_context64(owner) and mod.penance_inventory_generation67()==generation
                    and mod.background_gear_mutation75()==mutation
            end
            local function valid()
                return scope_valid92() and deps.terminal_current91(pattern,expected,expected_economic)
            end
            if not valid() then return Promise.resolved(hold('FODDER_TERMINAL_RECEIPT_CHANGED90')) end
            return deps.terminal_read91(valid,function()return deps.backend:read_fodder_gear64(owner)end,scope_valid92):next(function(raw)
                if not valid() or type(raw)~='table' or raw[proof.id]~=nil then return hold('FODDER_TERMINAL_ABSENCE_UNKNOWN90') end
                return deps.terminal_read91(valid,function()return deps.backend:read_mastery_claim63(pattern)end,scope_valid92):next(function(actual)
                    if not valid() or type(actual)~='table' or actual.mastery_id~=pattern or type(actual.current_xp)~='number'
                        or not (actual.current_xp>=math.max(proof.baseline+proof.amount,proof.floor_xp) and actual.current_xp<math.huge)
                        or type(actual.claimed_level)~='number' or not (actual.claimed_level>=-1 and actual.claimed_level<math.huge)
                        or actual.claimed_level~=math.floor(actual.claimed_level)
                        or proof.claimed_level and actual.claimed_level<proof.claimed_level then return hold('FODDER_TERMINAL_XP_UNKNOWN90') end
                    local need,why=Global.claim_pending63(actual)
                    if why then return hold('FODDER_TERMINAL_REWARD_UNKNOWN90') end
                    if need then
                        -- Existing independent native earned owner only. Do
                        -- not wait for a successor while retaining this owner.
                        if type(deps.offer_earned90)=='function' and deps.offer_earned90(mastery,{[pattern]=actual})==true then
                            return hold('FODDER_EARNED_REWARD_HANDOFF90')
                        end
                        return hold('FODDER_EARNED_REWARD_PENDING90')
                    end
                    local step=Global.analyze(actual)
                    if not step or type(step.current_cap)~='number' or not (step.current_cap>=0 and step.current_cap<math.huge)
                        or proof.power_cap and step.current_cap<proof.power_cap then return hold('FODDER_TERMINAL_CAP_UNKNOWN90') end
                    if not valid() then return hold('FODDER_TERMINAL_RECEIPT_CHANGED90') end
                    return deps.terminal_read91(valid,function()return deps.backend:read_fodder_gear64(owner)end,scope_valid92):next(function(final)
                        if not valid() or type(final)~='table' or final[proof.id]~=nil then
                            return hold('FODDER_FINAL_ABSENCE_UNKNOWN90')
                        end
                        -- Persist the terminal receipt and pending-row retirement
                        -- together, including the exact original acknowledgement fields.
                        local settled=table.clone(proof.source=='MATCHED_SETTLED_SCHEMA64_RECEIPT' and mstate.fodder_last64 or r)
                        settled.status='settled';settled.xp_after=actual.current_xp;settled.claimed_level=actual.claimed_level
                        settled.power_cap=step.current_cap;settled.recovery_source90=proof.source
                        local next_economic=type(expected_economic)=='table' and table.clone(expected_economic) or {}
                        local fields={deferred_reason='EXACT_FODDER_TERMINAL_RECOVERY91',current_power_cap=step.current_cap,
                            current_mastery_level=actual.mastery_level,last_confirmed_xp=actual.current_xp,last_confirmed_xp_delta=proof.amount,
                            last_confirmed_sacrifice_gear_id=proof.id,pending_transaction=false,session_id=session_id,
                            account_id=deps.owner,character_id=owner}
                        for k,v in pairs(fields) do next_economic[k]=v end
                        if deps.independent_points104 and (not valid() or not deps.begin_terminal107
                            or not deps.begin_terminal107(pattern,r)) then return hold('FODDER_TERMINAL_CONFLICT107') end
                        if not valid() or not deps.terminal_persist91(pattern,expected,expected_economic,settled,next_economic) then
                            return 'FODDER_TERMINAL_PERSIST_FAILED91'
                        end
                        mstate.fodder_last64=settled;mstate.fodder_intent=nil;mstate.fodder_blocked=nil
                        book.mastery_wait146[pattern]=next_economic
                        account_masteries[pattern]=actual;result.fodder=result.fodder+1
                        result.more_work=true;result.global_progress=1
                        log125('MASTERY_FODDER90 family='..pattern..' ACTUAL_SETTLEMENT=GEAR_ABSENCE_XP_REWARD_CAP_CONFIRMED source='..proof.source)
                        return 'mastery_xp_confirmed'
                    end)
                end)
            end):catch(function()return hold('FODDER_TERMINAL_READBACK_UNKNOWN90')end)
        end
        local terminal=Farm.terminal_witness90(deps.owner,pattern,mstate)
        if terminal then return terminal_read90(terminal) end
        if deps.terminal_only91 then return Promise.resolved(hold('FODDER_TERMINAL_PROOF_UNKNOWN91')) end
        if type(r)~='table' or r.schema64~=1 or r.save_account~=deps.owner or r.family~=pattern
            or type(r.owner)~='string' or type(r.route)~='table' or r.route.owner~=r.owner
            or r.route.family~=pattern or type(r.route.identity)~='table' then
            return Promise.resolved(hold('LEGACY_OR_UNKNOWN_FODDER_RECEIPT_NO_REPLAY64'))
        end
        if r.owner~=owner or not current() or not deps.backend:active_fodder_context64(owner) then
            return Promise.resolved(hold('EXACT_FODDER_OWNER_CONTEXT_REQUIRED64'))
        end
        local function durable(status)
            r.status=status;r.last_blocker64=nil
            return deps.persist()
        end
        if r.status=='purchase_preflight' then
            -- No dispatch was authorized by the backend admission callback.
            -- Keep the exact selection, return to its qualified global scan.
            local row=book.mastery_wait146[pattern]
            if Farm.fodder_phase107(deps.owner,pattern,mstate,row)~='local_non_entry'
                or not deps.terminal_current91(pattern,mstate,row) then
                return Promise.resolved(hold('QUEUED_FODDER_SELECTION_UNKNOWN64'))
            end
            local replacement=table.clone_instance(mstate)
            replacement.fodder_nonentry107=replacement.fodder_intent
            replacement.fodder_nonentry107.status='purchase_not_dispatched'
            replacement.fodder_intent=nil
            if not deps.persist_allocation104(pattern,mstate,replacement)
                or not deps.terminal_current91(pattern,replacement,row) then
                return Promise.resolved(hold('QUEUED_FODDER_PERSIST_UNKNOWN64'))
            end
            return Promise.resolved('QUEUED_FODDER_REPLAN64')
        end
        local id=r.id
        if type(id)~='string' or id=='' then return Promise.resolved(hold('PURCHASE_ACK_ID_UNKNOWN_NO_REPLAY64')) end
        local rules,why=deps.backend:mastery_sacrifice_rules()
        if not rules then return Promise.resolved(hold('NATIVE_RULES_UNKNOWN64:'..tostring(why))) end
        local function read_gear()
            return deps.backend:read_fodder_gear64(owner)
        end
        local function read_mastery()
            return deps.backend:read_mastery_claim63(pattern)
        end
        local function actual_item(raw)
            if type(raw)~='table' or tostring(raw.characterId or raw.character_id or '')~=owner then return nil end
            local ok,item=pcall(MasterItems.get_item_instance,raw,id)
            if not ok or not item or item.parent_pattern~=pattern or item.name~=r.route.master
                or (item.weapon_template or item.weapon_progression_template)~=r.route.mark
                or Safety37.protected_item37(item) then return nil end
            local rarity=tonumber(item.rarity)
            local exp_ok,exp,verified=pcall(Items.expertise_level,item,true)
            if not rarity or rarity~=math.floor(rarity) or rarity<1 or rarity>5 or not exp_ok or verified~=true
                or type(exp)~='number' or exp<rules.min_expertise then return nil end
            return item,rarity,exp
        end
        local function safe_snapshot(state,item,rarity)
            local f=state and state.by_id and state.by_id[id]
            return f and f.character_id==owner and f.item and f.item.parent_pattern==pattern
                and f.item.name==item.name and tonumber(f.rarity or f.item.rarity)==rarity
                and f.equipped==false and f.saved_loadout==false and f.presets_verified==true
                and f.favorite_verified==true and f.favorite==false and f.verdict_verified==true
                and f.donor==false and f.pending_replacement==false and f.strict_godroll==false
                and f.alternative_godroll==false and f.projected_godroll==false and f.locked~=true
                and f.ordinary60==true and (state.preset_gaps or 0)==0
                and type(state.canonical_ids60)=='table' and not state.canonical_ids60[id]
        end
        local function finish_claim64()
            local proof=Farm.terminal_witness90(deps.owner,pattern,mstate)
            if not proof then return Promise.resolved(hold('EXTRACTION_ACK_XP_UNKNOWN_NO_REPLAY64')) end
            return terminal_read90(proof)
        end
        if r.status=='extract_awaited' then
            return read_gear():next(function(raw)
                -- No native ACK means absence alone cannot attribute an XP gain.
                return hold(raw[id] and 'EXTRACTION_DISPATCH_UNCERTAIN_NO_REPLAY64' or 'EXTRACTION_ABSENT_ACK_UNKNOWN_NO_REPLAY64')
            end):catch(function()return hold('EXTRACTION_READBACK_UNKNOWN64')end)
        end
        if r.status=='extract_acknowledged' or r.status=='gear_absence_confirmed' or r.status=='xp_confirmed' or r.status=='cap_confirmed' then
            return finish_claim64()
        end
        if r.status~='purchased' and r.status~='purchase_confirmed' and r.status~='upgrade_awaited' and r.status~='rarity_verified' then
            return Promise.resolved(hold('FODDER_PHASE_UNKNOWN_NO_REPLAY64'))
        end
        local function continue64()
            if r.status=='upgrade_awaited' then
                local ack=r.upgrade_ack83
                if type(ack)~='table' or ack.owner~=owner or ack.gear~=id or ack.before~=r.rarity_before then
                    return Promise.resolved(hold('FODDER_PREPARATION_ACK_PENDING83'))
                end
            end
            return snapshot():next(function(state)
                return read_gear():next(function(raw)
                    local item,rarity,exp=actual_item(raw[id])
                    if not current() or not item or not safe_snapshot(state,item,rarity)
                        or Safety37.protected_reason(mod,owner,id,raw[id],false,nil,nil) then return hold('FODDER_OWNERSHIP_OR_REFERENCE_UNVERIFIED64') end
                    if r.status=='purchased' then
                        r.purchase_rarity=rarity;r.purchase_expertise=exp
                        if not durable('purchase_confirmed') then return hold('PURCHASE_READBACK_PERSIST_FAILED64') end
                    elseif r.status=='upgrade_awaited' then
                        if type(r.rarity_before)~='number' or rarity~=r.rarity_before+1 or exp~=r.purchase_expertise then
                            return hold('FODDER_PREPARATION_READBACK_PENDING83')
                        end
                        r.rarity_after=rarity
                        if not durable('rarity_verified') then
                            r.status='upgrade_awaited';r.rarity_after=nil
                            return hold('RARITY_READBACK_PERSIST_FAILED64')
                        end
                    elseif exp~=r.purchase_expertise or (r.rarity_after or r.purchase_rarity)~=rarity then
                        return hold('FODDER_IDENTITY_CHANGED64')
                    end
                    -- Recovery of the spent item is independent of store reads,
                    -- but additional preparation/extraction must still serve the frontier.
                    local service=Managers and Managers.data_service and Managers.data_service.mastery
                    return mod.progression_mastery_tracks68(Global.required_families96(state)):next(function(tracks)
                        return read_mastery():next(function(actual)
                            if not current() or type(tracks)~='table' or not actual then return hold('FODDER_TRACK_READ_UNKNOWN64') end
                            tracks[pattern]=actual
                            local live=Global.plan(tracks,nil,nil,state,owner,nil,(type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil))
                            if not live then return hold('FODDER_GLOBAL_WAVE_UNKNOWN64') end
                            if #live.claims>0 then
                                local earned=live.claims[1]
                                if type(deps.offer_earned90)=='function' and deps.offer_earned90(service,{[earned.pattern]=tracks[earned.pattern]})==true then
                                    return hold('FODDER_PREPARATION_EARNED_HANDOFF90')
                                end
                                return hold('FODDER_PREPARATION_EARNED_PENDING90')
                            end
                            local row
                            for _,candidate in ipairs(live.candidates) do if candidate.pattern==pattern then row=candidate;break end end
                            if not row then
                                if live.coverage~='OWNED_CANONICAL_VERIFIED' then return hold('FODDER_GLOBAL_COVERAGE_UNKNOWN64') end
                                -- Exact item remains owned; no uncertain write and no useful XP obligation.
                                -- Do not classify it as sacrificed or purchase it again on this selection.
                                local retained=table.clone(r);retained.status='retained_no_current_xp'
                                mstate.fodder_last64=retained;mstate.fodder_intent=nil;mstate.fodder_blocked=nil
                                if not deps.persist() then mstate.fodder_intent=r;return hold('FODDER_RETENTION_PERSIST_FAILED64') end
                                return 'FODDER_RETAINED_NO_CURRENT_XP64'
                            end
                            r.target=live.target;r.wave=live.current_stage;r.required_xp=row.missing_xp
                            local floor=Reserve146.floor(row.policy)
                            if not floor or not deps.progression_current60() then return hold('FODDER_MUTATION_CONTEXT_DEFERRED64') end
                            if rarity<rules.min_rarity then
                                if remaining<2 then return hold('FODDER_PREPARATION_BUDGET64') end
                                local generation=type(mod.background_gear_mutation75)=='function' and mod.background_gear_mutation75()
                                if type(generation)~='number' then return hold('FODDER_PREPARATION_GENERATION_UNKNOWN83') end
                                return deps.owner_wallets62(state):next(function(wallets)
                                    local wallet=wallets and wallets[owner]
                                    if not current() or not deps.progression_current60() or generation~=mod.background_gear_mutation75() then
                                        return hold('FODDER_PREPARATION_CONTEXT_CHANGED64')
                                    end
                                    if type(wallet)~='table' or type(wallet.scope62)~='table' then
                                        return hold('FODDER_PREPARATION_WALLET_SCOPE_UNKNOWN83')
                                    end
                                    local cost=deps.backend:mastery_rarity_path_quote(id,rules.min_rarity)
                                    local first=deps.backend:mastery_rarity_path_quote(id,rarity+1)
                                    local recipe=deps.backend:rarity_upgrade_quote(id)
                                    local step_cost=Economy.normalize_cost_lines(recipe)
                                    if not cost or not first or not step_cost or not table.equals(first,step_cost) then
                                        return hold('FODDER_NATIVE_PREPARATION_QUOTE_UNKNOWN64')
                                    end
                                    if not deps.policy.reserve(wallet,cost,floor) then return hold('FODDER_PREPARATION_RESERVE64') end
                                    r.rarity_before=rarity;r.rarity_after=nil
                                    r.upgrade_ack83=nil
                                    r.rarity_quote83={next_cost=step_cost,remaining_cost=cost,policy=row.policy,
                                        wallet_scope=table.clone(wallet.scope62),wave=live.current_stage}
                                    if not durable('upgrade_awaited') then return hold('FODDER_PREPARATION_INTENT_PERSIST_FAILED64') end
                                    return deps.backend:upgrade_weapon_rarity(id,recipe):next(function(response)
                                        if not current() or mstate.fodder_intent~=r or r.status~='upgrade_awaited'
                                            or not Safety37.crafting_item_ack_owner83(response,id,owner) then
                                            return hold('FODDER_PREPARATION_ACK_PENDING83')
                                        end
                                        r.upgrade_ack83={owner=owner,gear=id,before=rarity}
                                        if not deps.persist() then
                                            r.upgrade_ack83=nil
                                            return hold('FODDER_PREPARATION_ACK_NOT_DURABLE83')
                                        end
                                        remaining=remaining-1;result.writes=result.writes+1
                                        deps.refresh_after_mutation()
                                        return continue64()
                                    end):catch(function()return hold('FODDER_PREPARATION_AMBIGUOUS64')end)
                                end)
                            end
                            local expected=Economy.estimate_xp(rules,exp,true)
                            if not expected or expected<=0 or row.missing_xp<=0 then return hold('FODDER_XP_ELIGIBILITY_UNKNOWN64') end
                            if not current() or not deps.progression_current60() then return hold('FODDER_EXTRACTION_CONTEXT_CHANGED64') end
                            r.baseline_xp=actual.current_xp;r.expected_xp=expected
                            if not durable('extract_awaited') then return hold('FODDER_EXTRACTION_INTENT_PERSIST_FAILED64') end
                            return deps.backend:extract_weapon_mastery(pattern,{id}):next(function(response)
                                if not current() or not exact_scope90() or mstate.fodder_intent~=r or r.status~='extract_awaited' then
                                    return 'FODDER_EXTRACTION_ACK_CONTEXT_UNKNOWN90'
                                end
                                local xp=extracted(response,id)
                                if not xp then return hold('FODDER_EXTRACTION_ACK_UNCONFIRMED64') end
                                r.xp=xp
                                if not durable('extract_acknowledged') then return hold('FODDER_EXTRACTION_ACK_PERSIST_FAILED64') end
                                remaining=remaining-1;result.writes=result.writes+1
                                deps.refresh_after_mutation()
                                return finish_claim64()
                            end):catch(function()return hold('FODDER_EXTRACTION_AMBIGUOUS64')end)
                        end)
                    end)
                end)
            end):catch(function()return hold('FODDER_PREPARATION_OR_READBACK_FAILED64')end)
        end
        return continue64()
    end
    local function purchase_one_fodder(entry,mastery,accepted_quote,selected)
        -- Paid XP is authorized only by the global wave/priority owner.
        if deps.fodder_only~=true then return Promise.resolved('global_progression_authority_required60') end
        -- Mastery XP is independent of unapproved perk/blessing targets.
        local pattern=entry.item.parent_pattern
        if deps.fodder_only==true then
            if type(accepted_quote)~='table' or accepted_quote.economic_verified~=true
                or not accepted_quote.offer or accepted_quote.offer.parent_pattern~=pattern
                or accepted_quote.offer.ordinary_verified60~=true or accepted_quote.owner60~=entry.character_id then
                return Promise.resolved('NO_AFFORDABLE_VERIFIED_OFFER59')
            end
            if type(deps.progression_current60)~='function' or deps.progression_current60()~=true then
                return Promise.resolved('normal_priority_or_final_barrier_revoked')
            end
        end
        local current_char=tostring(deps.current_character_id() or '')
        if entry.character_id~=current_char or not deps.backend:active_fodder_context64(current_char) then return Promise.resolved('exact_native_owner_context_required64') end
        local mstate=book.mastery_h40[pattern] or {}
        book.mastery_h40[pattern]=mstate
        if mstate.fodder_intent or mstate.fodder_blocked then return Promise.resolved('previous_fodder_needs_reconciliation') end
        return deps.backend:probe_snapshot():next(function(probe)
            if not probe or probe.character_id~=current_char or not probe.crafting_access
               or probe.crafting_access.unlocked~=true then return 'crafting_unavailable' end
            local rules, rules_error=deps.backend:mastery_sacrifice_rules()
            if not rules then return 'native_mastery_rules_'..tostring(rules_error) end
            local step,step_status=Global.analyze(mastery,accepted_quote and accepted_quote.wave_target60)
            local finance_policy = deps.fodder_only==true and step and Global.reserve_policy(step) or 'RESERVE_STANDARD'
            local reserve_floor = finance_policy and Reserve146.floor(finance_policy)
            if not reserve_floor then return 'mastery_reserve_policy_unverified' end
            local missing_xp
            if deps.fodder_only==true then
                if not step or step.status~='NEEDS_XP' then
                    return 'mastery_stage_not_ready_'..tostring(step and step.reason or step_status)
                end
                missing_xp=step.missing_xp
            else
                missing_xp=Economy.remaining_xp(mastery,last_mastery(mastery))
            end
            if missing_xp==nil then return 'mastery_xp_curve_unverified' end
            if missing_xp<=0 then return 'mastery_xp_at_threshold_claim_required' end
            return deps.combined_wallets():next(function(wallet)
                -- Requote BOTH native catalogues. The final spend uses the
                -- same verified source+offer+price+expiry selected by the
                -- account-wide economic planner, not a stale Brunt fallback.
                local now=deps.backend:server_now_ms()
                local plans=Economy.quote_sources({
                    {kind='hourly',store=probe.periodic_store},
                    {kind='brunt',store=probe.store},
                },pattern,rules,wallet,reserve_floor,
                    probe.crafting_costs and probe.crafting_costs.weapon,missing_xp,now)
                local plan=nil
                for _,candidate in ipairs(plans) do
                    if accepted_quote and candidate.source_kind==accepted_quote.source_kind
                        and tostring(candidate.offer.offer_id)==tostring(accepted_quote.offer.offer_id)
                        and candidate.offer.price_amount==accepted_quote.offer.price_amount
                        and type(candidate.offer.native_identity64)=='table'
                        and table.equals(candidate.offer.native_identity64,selected.identity)
                        and candidate.source_expiry_ms==accepted_quote.source_expiry_ms
                        and candidate.expected_xp==accepted_quote.expected_xp
                        and candidate.cost.credits==accepted_quote.cost.credits
                        and candidate.cost.plasteel==accepted_quote.cost.plasteel
                        and candidate.cost.diamantine==accepted_quote.cost.diamantine then
                        plan=candidate;break
                    end
                end
                if not plan then return 'selected_economic_quote_changed' end
                local desired=plan.offer
                if Safety37.protected_mark37(desired.weapon_template) then return 'new_or_unknown_mark_fodder_hold37' end
                local predicted_rarity=tonumber(desired.rarity) or 1
                local predicted_upgrades=math.max(0,rules.min_rarity-predicted_rarity)
                if remaining < predicted_upgrades+3 then return 'mastery_budget_for_verified_upgrades' end
                log125(string.format('event=POWER_CAP_PLAN pattern=%s stage=%s native_cap=%s xp_need=%.1f policy=%s floor=%d/%d/%d offer=%s',
                    tostring(pattern),tostring(step and step.stage or 'LEGACY'),
                    tostring(step and step.current_cap or 'UNKNOWN'),missing_xp,
                    finance_policy,reserve_floor.credits,reserve_floor.plasteel,reserve_floor.diamantine,
                    tostring(desired.offer_id)))
                log(mod,string.format('SMARTMASTERY123 event=PLAN pattern=%s min_rarity=%d offer=%s price=%d estimated_xp=%.1f useful_xp=%.1f cost_credits=%d cost_plasteel=%d cost_diamantine=%d basis=%s',
                    tostring(pattern),rules.min_rarity,tostring(desired.offer_id),desired.price_amount,
                    plan.expected_xp,plan.effective_xp,plan.cost.credits,plan.cost.plasteel,
                    plan.cost.diamantine,tostring(plan.estimate)))
                log125(string.format('event=SOURCE_DECISION source=%s confidence=%s cost_per_1000_xp=%0.2f/%0.2f/%0.2f expiry_ms=%s reason=CURRENT_VERIFIED_MILESTONE_QUOTE59',
                    tostring(plan.source_kind),tostring(plan.source_confidence),
                    plan.cost_per_1000.credits,plan.cost_per_1000.plasteel,
                    plan.cost_per_1000.diamantine,tostring(plan.source_expiry_ms)))
                local store=Managers and Managers.data_service and Managers.data_service.store
                local store_method=plan.source_kind=='hourly' and 'get_credits_store' or 'get_credits_goods_store'
                if not store or type(store[store_method])~='function' then return 'selected_store_unavailable' end
                return deps.call_method(store,store[store_method],true):next(function(raw)
                    local offer=raw_offer_matching(raw,desired,deps.backend:server_now_ms(),plan.source_expiry_ms,
                        plan.source_kind=="brunt")
                    if not offer or not current() or not table.equals(deps.backend:offer_identity64(offer) or {},selected.identity)
                        or type(offer.is_valid_at)~='function' or not offer:is_valid_at(deps.backend:server_now_ms()) then return 'offer_changed' end
                    if deps.fodder_only==true and (type(deps.ordinary_offer60)~='function'
                        or deps.ordinary_offer60(entry,offer)~=true) then return 'ordinary_offer_identity_changed60' end
                    local description=offer.description
                    local choices=type(description)=='table' and (description.lootChoices or description.loot_choices)
                    if choices~=nil and (type(choices)~='table' or #choices~=1) then return 'fodder_identity_unknown37' end
                    local choice=choices and choices[1]
                    local master_id=type(choice)=='table' and (choice.masterId or choice.master_id or choice.id or choice.name) or choice
                    master_id=master_id or (type(description)=='table' and (description.masterId or description.master_id))
                    if type(master_id)~='string' or master_id~=desired.master_id then return 'fodder_identity_unknown37' end
                    local resolved,item=pcall(MasterItems.get_item,master_id)
                    local mark=resolved and item and (item.weapon_progression_template or item.weapon_template)
                    if mark~=desired.weapon_template or not resolved or not item or Safety37.protected_item37(item) then
                        return 'new_or_unknown_mark_fodder_hold37'
                    end
                    -- A higher-priority normal intent can arrive while the
                    -- fresh store GET is in flight. Stop BEFORE persisting a
                    -- new Mastery purchase intent or dispatching a POST.
                    if deps.fodder_only==true and (type(deps.progression_current60)~='function'
                        or deps.progression_current60()~=true or not accepted_quote
                        or type(accepted_quote.global_valid_until60)~='number'
                        or type(deps.backend:server_now_ms())~='number'
                        or accepted_quote.global_valid_until60<=deps.backend:server_now_ms()+5000) then
                        return 'normal_work_or_global_scan_expired_before_mastery_post60'
                    end
                    local function dispatch61(exact_offer,scan)
                        if not current() or not deps.progression_current60() then return 'PROGRESSION_CONTEXT_CHANGED61' end
                        local current_row=book.mastery_wait146[pattern]
                        if type(current_row)~='table' or not same_route64(current_row.selected_route64,selected) then return 'SELECTED_FODDER_ROUTE_CHANGED64' end
                        local intent={schema64=1,save_account=deps.owner,owner=current_char,family=pattern,
                            route=table.clone(selected),wave=selected.wave,target=selected.target,required_xp=missing_xp,
                            status='purchase_preflight',offer=tostring(desired.offer_id),store=plan.source_kind,
                            quoted_price=desired.price_amount,expires_at_ms=plan.source_expiry_ms or false}
                        mstate.fodder_intent=intent
                        if not deps.persist() then return 'FODDER_PURCHASE_PREINTENT_PERSIST_FAILED64' end
                        return deps.backend:purchase_offer(exact_offer,{
                            operation='MASTERY_FODDER_PURCHASE',stage=step.stage,reserve_policy=finance_policy,
                            character_id=current_char,parent_pattern=pattern,source_kind=plan.source_kind,
                            purchase_reason=step.stage,identity64=selected.identity,
                            admit64=function(identity,wallet_sequence)
                                local now=deps.backend:server_now_ms()
                                if not current() or not deps.progression_current60() or type(now)~='number'
                                    or scan.valid_until60<=now+5000 or (selected.expiry and selected.expiry<=now+5000)
                                    or (identity.valid_to and identity.valid_to<=now+5000)
                                    or not table.equals(identity,selected.identity) then return false end
                                intent.status='purchase_awaited';intent.wallet_sequence=wallet_sequence or false
                                -- Atomic ledger transfer: no second autonomous purchaser.
                                current_row.selected_route64=false;current_row.next_context60=false
                                current_row.next_offer60=false;current_row.next_gear60=false
                                return deps.persist()
                            end,
                        }):next(function(purchased)
                            local id=new_fodder_id(purchased)
                            if not id then mstate.fodder_blocked=true;deps.persist();return 'PURCHASE_ACK_ID_UNKNOWN_NO_REPLAY64' end
                            intent.id=id;intent.native_transaction=purchased.transaction_id or false;intent.status='purchased'
                            if not deps.persist() then return 'FODDER_PURCHASE_ACK_PERSIST_FAILED64' end
                            remaining=remaining-1;result.writes=result.writes+1
                            deps.refresh_after_mutation()
                            return settle_fodder64(pattern,mstate)
                        end):catch(function()
                            -- Preserve the exact phase. Never collapse a queued
                            -- preflight or an uncertain POST into a retryable purchase.
                            mstate.fodder_blocked=intent.status~='purchase_preflight' or nil
                            deps.persist();return 'FODDER_PURCHASE_OR_SETTLEMENT_PENDING64'
                        end)
                    end
                    local service=Managers and Managers.data_service and Managers.data_service.mastery
                    return snapshot():next(function(fresh_state)
                        return mod.progression_mastery_tracks68(Global.required_families96(fresh_state)):next(function(tracks)
                            local fresh_plan=Global.plan(tracks,nil,nil,fresh_state,current_char,nil,(type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil))
                            if not fresh_plan or fresh_plan.target~=accepted_quote.wave_target60 or #fresh_plan.claims>0 then return 'GLOBAL_WAVE_CHANGED61' end
                            local row
                            for _,r in ipairs(fresh_plan.candidates) do if r.pattern==pattern then row=r;break end end
                            if not row or row.missing_xp~=missing_xp then return 'GLOBAL_MASTERY_XP_CHANGED61' end
                            local marks,mark_reason
                            if type(deps.qualified_marks61)=='function' then marks,mark_reason=deps.qualified_marks61(fresh_plan,fresh_state,tracks) end
                            local function owned_quote(e,k,r,n,x)
                                if type(deps.owned_quote61)~='function' then return nil,'OWNED_QUOTE_UNKNOWN61' end
                                return deps.owned_quote61(e,k,r,n,x,probe.crafting_costs and probe.crafting_costs.weapon)
                            end
                            if type(deps.owner_wallets62)~='function' then return 'OWNER_WALLETS_UNVERIFIED62' end
                            return deps.owner_wallets62(fresh_state):next(function(owner_wallets)
                            local owned,tier,why=Global.owned_priority60(fresh_plan,fresh_state,rules,Economy.estimate_xp,owned_quote,Economy,nil,reserve_floor,marks,owner_wallets)
                            if owned or why or not marks then return why or mark_reason or 'HIGHER_OWNED_PRIORITY_ARRIVED61' end
                            return deps.global_scan60(fresh_plan,fresh_state,deps.backend,owner_wallets):next(function(scan)
                                if not scan or scan.complete~=true or scan.replacement_available60 or not current()
                                    or not deps.progression_current60() or scan.valid_until60<=deps.backend:server_now_ms()+5000 then return 'HIGHER_TIER_OR_SCAN_CHANGED61' end
                                -- The exact offer was freshly read before this final account scan; never use it beyond its native expiry.
                                local now=deps.backend:server_now_ms()
                                if not now or plan.source_expiry_ms and plan.source_expiry_ms<=now+5000 then return 'OFFER_EXPIRED61' end
                                -- Re-read the exact native offer after the global priority scan.
                                return deps.call_method(store,store[store_method],true):next(function(latest)
                                    local live=raw_offer_matching(latest,desired,deps.backend:server_now_ms(),plan.source_expiry_ms,plan.source_kind=='brunt')
                                    if not live or not current() or not table.equals(deps.backend:offer_identity64(live) or {},selected.identity)
                                        or type(live.is_valid_at)~='function' or not live:is_valid_at(deps.backend:server_now_ms())
                                        or deps.ordinary_offer60(entry,live)~=true then return 'SELECTED_NATIVE_OFFER_CHANGED64' end
                                    return dispatch61(live,scan)
                                end)
                            end)
                            end)
                        end)
                    end)
                end)
            end)
        end):catch(function() return 'probe_unavailable' end)
    end
    local function global_fodder_cycle()
        local function defer(reason,plan,pattern,priority,replacement,coverage)
            result.deferred=result.deferred+1;result.reason=reason
            result.next_stage=plan and plan.current_stage or 'UNKNOWN'
            log125(string.format('ACTIVE_WAVE=%s MASTERY_FAMILY=%s GLOBAL_SCAN_COVERAGE=%s REMAINING_USEFUL_XP=UNKNOWN ACQUISITION_PRIORITY=%s GODROLL_REPLACEMENT_AVAILABLE=%s SELECTED_ECONOMIC_ROUTE=DEFERRED ESTIMATED_TOTAL_COST=UNKNOWN ACTUAL_SETTLEMENT=NONE REMAINING_BLOCKER=%s',
                result.next_stage,tostring(pattern or '-'),tostring(coverage or 'INCOMPLETE'),tostring(priority or '-'),tostring(replacement or 'UNKNOWN'),tostring(reason)))
            return result
        end
        local service=Managers and Managers.data_service and Managers.data_service.mastery
        if not current() or type(deps.progression_current60)~='function' or not deps.progression_current60()
            or not service or type(service.get_all_masteries)~='function' then
            return Promise.resolved(defer('progression_context_unavailable60'))
        end
        local current_char=tostring(deps.current_character_id() or '')
        local pending={}
        for pattern,mstate in pairs(book.mastery_h40) do
            if type(mstate)=='table' and (mstate.fodder_intent or mstate.fodder_blocked) then pending[#pending+1]=pattern end
        end
        table.sort(pending)
        if #pending>0 then
            local cursor=mod._bi_fodder_cursor91
            if not cursor or cursor.account~=deps.owner or cursor.owner~=current_char then
                cursor={account=deps.owner,owner=current_char};mod._bi_fodder_cursor91=cursor
            end
            local first,after
            for _,pattern in ipairs(pending) do
                local proof=Farm.terminal_witness90(deps.owner,pattern,book.mastery_h40[pattern])
                if proof and proof.owner==current_char then
                    first=first or pattern
                    if not cursor.pattern or pattern>cursor.pattern then after=after or pattern end
                end
            end
            local eligible=after or first
            if deps.terminal_only91 and not eligible then return Promise.resolved(defer('FODDER_INDEPENDENT_PROOF_UNKNOWN91')) end
            local pattern=eligible or pending[1]
            if eligible then cursor.pattern=eligible end
            local mstate=book.mastery_h40[pattern]
            return settle_fodder64(pattern,mstate):next(function(status)
                if status=='mastery_xp_confirmed' or status=='FODDER_EARNED_REWARD_SETTLED_REPLAN64' or status=='FODDER_RETAINED_NO_CURRENT_XP64' then
                    result.more_work=true;result.global_progress=1;result.reason=status;return result
                end
                return defer(status,nil,pattern,4)
            end)
        end
        if deps.terminal_only91 then return Promise.resolved(defer('NO_TERMINAL_RECEIPT91')) end
        local selected_pattern,prior_selection=selected64()
        if deps.selected_only64 and not prior_selection then return Promise.resolved(defer('NO_SELECTED_FODDER_ROUTE64')) end
        return snapshot():next(function(state)
            return mod.progression_mastery_tracks68(Global.required_families96(state)):next(function(tracks)
                local plan,reason=Global.plan(tracks,nil,nil,state,current_char,nil,(type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil))
                if not plan then
                    local no_pending=not prior_selection and not deps.selected_only64
                    for _,s in pairs(book.mastery_h40) do
                        if type(s)~='table' or s.claim_intent60 or s.fodder_intent or s.fodder_blocked
                            or s.allocation_intent or s.allocation_blocked then no_pending=false;break end
                    end
                    for _,s in pairs(book.mastery_wait146) do
                        if type(s)~='table' or type(s.selected_route62)=='table' or type(s.selected_route64)=='table' then no_pending=false;break end
                    end
                    local fallback=no_pending and Global.plan(tracks,nil,nil,state,current_char,'POWER_ONLY67',(type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil))
                    result.partial_power_admission67=fallback~=nil and fallback~=false and current() and deps.progression_current60()
                    return defer(reason)
                end
                account_masteries=tracks
                result.next_stage=plan.current_stage
                if prior_selection and prior_selection.wave~=plan.current_stage then
                    if not clear_selection64(selected_pattern,'SELECTED_FODDER_WAVE_CHANGED64') then return defer('SELECTED_FODDER_PERSIST_FAILED64',plan) end
                    return defer('SELECTED_FODDER_WAVE_CHANGED_REPLAN64',plan,selected_pattern,4)
                end
                -- A pending reward intent is reconciled from live claimed_level only.
                for pattern,mstate in pairs(book.mastery_h40) do
                    if type(mstate)~='table' then return defer('mastery_ledger_unknown60',plan,pattern) end
                    if mstate.claim_intent60 then
                        if type(mstate.claim_intent60)~='table' or type(mstate.claim_intent60.index)~='number' then return defer('claim_intent_unknown60',plan,pattern) end
                        return deps.backend:read_mastery_claim63(pattern):next(function(actual)
                            local post=actual and Global.analyze(actual,plan.target)
                            if not current() or not Global.claim_confirmed63(actual,mstate.claim_intent60) or not post or post.status=='AWAIT_NATIVE_CLAIM' then
                                return defer('claim_intent_unresolved60',plan,pattern)
                            end
                            mstate.claim_intent60=nil
                            if not deps.persist() then return defer('claim_ledger_unavailable60',plan,pattern) end
                            result.more_work=true
                            return defer('claim_intent_reconciled_replan63',plan,pattern)
                        end):catch(function() return defer('claim_intent_read_unavailable63',plan,pattern) end)
                    end
                    if mstate.fodder_intent or mstate.fodder_blocked or mstate.allocation_intent or mstate.allocation_blocked then
                        return defer('account_mastery_intent_unresolved60',plan,pattern)
                    end
                end
                if #plan.claims>0 then
                    local row=plan.claims[1];local mastery=tracks[row.pattern]
                    local claim=row.claim63
                    if type(claim)~='table' or type(claim.index)~='number' then
                        return defer('native_earned_claim_unverified60',plan,row.pattern)
                    end
                    local mstate=book.mastery_h40[row.pattern] or {};book.mastery_h40[row.pattern]=mstate
                    if mstate.fodder_intent or mstate.fodder_blocked or not deps.progression_current60() then return defer('pending_native_intent60',plan,row.pattern) end
                    mstate.claim_intent60={index=claim.index,kind=claim.kind,reward=claim.reward,stage=plan.current_stage,owner=current_char}
                    if not deps.persist() then return defer('claim_ledger_unavailable60',plan,row.pattern) end
                    return deps.backend:claim_mastery_reward60(mastery,claim.index):next(function()
                        return deps.backend:read_mastery_claim63(row.pattern):next(function(actual)
                            local post=actual and Global.analyze(actual,plan.target)
                            if not Global.claim_confirmed63(actual,claim) or not post or post.status=='AWAIT_NATIVE_CLAIM' then
                                return defer('claim_readback_unconfirmed60',plan,row.pattern)
                            end
                            mstate.claim_intent60=nil
                            if not deps.persist() then return defer('claim_ledger_unavailable60',plan,row.pattern) end
                            result.writes=result.writes+1;result.more_work=true
                            log125('ACTIVE_WAVE='..plan.current_stage..' MASTERY_FAMILY='..row.pattern..' CURRENT_CAP='..tostring(post.current_cap)..' REMAINING_USEFUL_XP='..tostring(post.missing_xp)..' ACQUISITION_PRIORITY=CLAIM_EARNED ACTUAL_SETTLEMENT=CLAIMED_READBACK REMAINING_BLOCKER=NONE')
                            return result
                        end)
                    end):catch(function() return defer('claim_ambiguous60',plan,row.pattern) end)
                end
                if #plan.candidates==0 then
                    if prior_selection and plan.current_stage=='COMPLETE' and not clear_selection64(selected_pattern,'MILESTONE_ALREADY_SETTLED64') then
                        return defer('SELECTED_FODDER_PERSIST_FAILED64',plan)
                    end
                    return defer(plan.current_stage=='COMPLETE' and 'all_owned_wave_obligations_complete60' or 'power_or_native_wave_obligations_deferred60',plan,nil,nil,nil,plan.coverage)
                end
                if type(deps.global_scan60)~='function' then return defer('global_store_scan_unavailable60',plan) end
                return deps.backend:probe_snapshot():next(function(probe)
                    if not probe or tostring(probe.character_id)~=current_char then return defer('economic_probe_unavailable60',plan) end
                    local rules=deps.backend:mastery_sacrifice_rules()
                    if type(rules)~='table' then return defer('native_sacrifice_rules_unavailable60',plan) end
                    local wallet_scan=type(deps.owner_wallets62)=='function' and deps.owner_wallets62(state) or Promise.resolved(nil)
                    return wallet_scan:next(function(owner_wallets62)
                    if type(owner_wallets62)~='table' then return defer('OWNER_WALLETS_UNVERIFIED62',plan) end
                    local function quote(e,keeper,row,native,xp)
                        if type(deps.owned_quote61)~='function' then return nil,'OWNED_QUOTE_UNAVAILABLE61' end
                        return deps.owned_quote61(e,keeper,row,native,xp,probe.crafting_costs and probe.crafting_costs.weapon)
                    end
                    local marks,mark_reason
                    if type(deps.qualified_marks61)=='function' then marks,mark_reason=deps.qualified_marks61(plan,state,tracks) end
                    local reserve=Reserve146.floor(plan.target=='MASTERY_LEVEL_20' and 'RESERVE_STANDARD' or 'RESERVE_MASTERY_POWER_CAP')
                    local owned,tier,why=Global.owned_priority60(plan,state,rules,Economy.estimate_xp,quote,Economy,nil,reserve,marks,owner_wallets62)
                    if not owned and not marks then why=mark_reason or 'MARK_ASSIGNMENT_COVERAGE_UNKNOWN61' end
                    if owned then
                        if prior_selection and not clear_selection64(selected_pattern,'HIGHER_OWNED_PRIORITY_REPLAN64') then return defer('SELECTED_FODDER_PERSIST_FAILED64',plan) end
                        local pattern=owned.item.parent_pattern
                        if not record_economic(pattern,{stage=plan.current_stage,next_context60=owned.character_id,
                            next_gear60=owned.gear_id,acquisition_priority60=tier,deferred_reason=why}) then return defer('progression_ledger_unavailable60',plan) end
                        if type(deps.execute_owned61)~='function' then return defer('OWNED_EXECUTION_UNAVAILABLE61',plan,pattern,tier) end
                        return deps.execute_owned61(owned,tier):next(function(execution)
                            if execution and execution.progress then
                                if not record_economic(pattern,{next_context60=false,next_gear60=false,deferred_reason=execution.reason}) then return defer('progression_ledger_unavailable60',plan) end
                                result.writes=result.writes+1;result.more_work=true;result.global_progress=1
                                return result
                            end
                            return defer(execution and execution.reason or why,plan,pattern,tier,'UNKNOWN',plan.coverage)
                        end)
                    elseif why then return defer(why,plan,nil,1,'UNKNOWN',plan.coverage) end
                    return deps.global_scan60(plan,state,deps.backend,owner_wallets62):next(function(scan)
                        if type(scan)~='table' then return defer('global_store_coverage_incomplete60',plan) end
                        if scan.replacement_available60==true then
                            if prior_selection and not clear_selection64(selected_pattern,'HIGHER_GODROLL_REPLACEMENT_REPLAN64') then return defer('SELECTED_FODDER_PERSIST_FAILED64',plan) end
                            local r=scan.replacement60
                            if not r or not r.pattern or type(deps.execute_replacement61)~='function' then return defer('GODROLL_EXECUTION_UNAVAILABLE61',plan,nil,3,'YES','VERIFIED') end
                            if not record_economic(r.pattern,{stage=plan.current_stage,next_context60=r.character_id,
                                next_offer60=r.offer_id,next_gear60=r.ordinary,acquisition_priority60=3,
                                selected_route62={owner=r.character_id,offer=r.offer_id,store=r.candidate.store_kind,catalogue=r.candidate.store_catalogue,
                                    obsolete=r.ordinary,scope=r.scope,wave=plan.current_stage,preparation=r.quote.cost,phase='SELECTED',expiry=r.boundary,
                                    price=r.price,currency=r.currency,transaction=r.candidate._native_transaction_fingerprint,rotation=r.rotation_boundary63},
                                deferred_reason='godroll_replacement_priority60'}) then return defer('progression_ledger_unavailable60',plan) end
                            return deps.execute_replacement61(r):next(function(execution)
                                if execution and execution.progress then
                                    if not record_economic(r.pattern,{next_context60=false,next_offer60=false,next_gear60=false,selected_route62=false,deferred_reason=execution.reason}) then return defer('progression_ledger_unavailable60',plan) end
                                    result.writes=result.writes+1;result.more_work=true;result.global_progress=1
                                    return result
                                end
                                return defer(execution and execution.reason or 'GODROLL_EXECUTION_UNVERIFIED61',plan,r.pattern,3,'YES','VERIFIED')
                            end)
                        end
                        if scan.complete~=true then return defer(scan.reason or 'global_store_coverage_incomplete60',plan) end
                        local quotes={}
                        for _,row in ipairs(plan.candidates) do
                            local floor=row.policy and Reserve146.floor(row.policy)
                            if floor then
                                local verified,reasons={},{}
                                for _,source in ipairs(scan.sources or {}) do
                                    local wallet=owner_wallets62[source.owner60]
                                    if type(wallet)=='table' then
                                        local offers,why=Economy.quote_sources({source},row.pattern,rules,wallet,floor,
                                            probe.crafting_costs and probe.crafting_costs.weapon,row.missing_xp,deps.backend:server_now_ms())
                                        for _,q in ipairs(offers) do verified[#verified+1]=q end
                                        for _,reason in ipairs(why) do reasons[#reasons+1]=reason end
                                    else reasons[#reasons+1]='owner_wallet_unverified64' end
                                end
                                local q,why=Economy.decide_patience(verified,nil,{required_xp=row.missing_xp,owner_wallets62=owner_wallets62,reserve=floor})
                                if q then q.wave_target60=plan.target;q.global_valid_until60=scan.valid_until60;quotes[row.pattern]=q end
                                local previous=book.mastery_wait146[row.pattern]
                                if previous and type(previous.selected_route62)=='table' then
                                    return defer('SELECTED_TIER3_REPLAN_REQUIRED64',plan,row.pattern,3,'UNKNOWN','VERIFIED')
                                end
                                if not record_economic(row.pattern,{stage=row.stage,required_xp=row.missing_xp,last_confirmed_xp=row.current_xp,
                                    acquisition_priority60=4,deferred_reason=q and false or table.concat(reasons,';'),last_offer_evaluation=why}) then
                                    return defer('progression_ledger_unavailable60',plan,row.pattern)
                                end
                            end
                        end
                        local chosen
                        for _,row in ipairs(Global.sort_economic(plan.candidates,quotes)) do if quotes[row.pattern] then chosen=row;break end end
                        if not chosen then
                            -- Unknown quotes are not proof that the old offer vanished.
                            return defer('NO_AFFORDABLE_VERIFIED_OFFER60',plan,nil,4,'NO','VERIFIED')
                        end
                        local q=quotes[chosen.pattern];local cost=q.milestone_cost60
                        local route=route64(q,chosen,plan)
                        if not route then return defer('NATIVE_SELECTED_FODDER_IDENTITY_UNKNOWN64',plan,chosen.pattern,4) end
                        if prior_selection and (selected_pattern~=chosen.pattern or not same_route64(prior_selection,route)) then
                            if not clear_selection64(selected_pattern,'SELECTED_FODDER_WINNER_CHANGED64') then return defer('SELECTED_FODDER_PERSIST_FAILED64',plan) end
                            return defer('SELECTED_FODDER_WINNER_CHANGED_REPLAN64',plan,selected_pattern,4)
                        end
                        if not record_economic(chosen.pattern,{stage=plan.current_stage,next_context60=route.owner,next_offer60=route.offer,
                            next_gear60=false,acquisition_priority60=4,selected_route64=route,deferred_reason='exact_selected_fodder64'}) then
                            return defer('progression_ledger_unavailable60',plan,chosen.pattern)
                        end
                        log125(string.format('ACTIVE_WAVE=%s MASTERY_FAMILY=%s GLOBAL_SCAN_COVERAGE=VERIFIED REMAINING_USEFUL_XP=%.1f ACQUISITION_PRIORITY=4 GODROLL_REPLACEMENT_AVAILABLE=NO SELECTED_ECONOMIC_ROUTE=%s ESTIMATED_TOTAL_COST=%d/%d/%d ACTUAL_SETTLEMENT=AWAITED REMAINING_BLOCKER=NONE higher_tiers=NO_QUALIFIED_CANDIDATE_IN_OBSERVED_SCAN bounded=%s complete_combination=%s',
                            plan.current_stage,chosen.pattern,chosen.missing_xp,q.source_kind,cost.credits,cost.plasteel,cost.diamantine,tostring(q.search_truncated60),tostring(q.plan_complete60)))
                        if q.owner60~=current_char then return defer('QUALIFIED_EXACT_FODDER_OWNER_CONTEXT_REQUIRED64',plan,chosen.pattern,4,'NO','VERIFIED') end
                        local entry={character_id=current_char,item={parent_pattern=chosen.pattern},archetype=state.owner_archetypes60 and state.owner_archetypes60[current_char]}
                        return purchase_one_fodder(entry,tracks[chosen.pattern],q,route):next(function(status)
                            log125('ACTIVE_WAVE='..plan.current_stage..' MASTERY_FAMILY='..chosen.pattern..' ACTUAL_SETTLEMENT='..tostring(status))
                            if status=='mastery_xp_confirmed' then result.more_work=true;result.global_progress=1;return result end
                            return defer(status,plan,chosen.pattern,4,'NO','VERIFIED')
                        end)
                    end)
                    end)
                end)
            end)
        end):catch(function() return defer('global_progression_preflight_failed60') end)
    end
    if deps.fodder_only==true then return global_fodder_cycle() end
    -- One hub-only, ACK-only opportunity per interval. No acquisition,
    -- preparation, extraction or retry can be entered from this branch.
    if deps.independent_points104 and deps.begin_terminal107 and current() then
        local turn=deps.point_turn107
        local now=Application.time_since_launch()
        if now>=(turn.terminal_due107 or 0) then
            local first,following
            for pattern,row in pairs(book.mastery_h40) do
                local proof=Farm.terminal_witness90(deps.owner,pattern,row)
                local wait=book.mastery_wait146[pattern]
                if proof and proof.owner==deps.current_character_id() and not row.allocation_intent and not row.allocation_blocked
                    and type(wait)=='table' and wait.account_id==deps.owner and not wait.selected_route64
                    and (not wait.character_id or wait.character_id==proof.owner)
                    and not wait.pending_transaction then
                    if not first or pattern<first then first=pattern end
                    if turn.terminal_last107 and pattern>turn.terminal_last107
                        and (not following or pattern<following) then following=pattern end
                end
            end
            local pattern=following or first
            if pattern then
                local row=book.mastery_h40[pattern]
                turn.terminal_due107=now+30;turn.terminal_last107=pattern
                if deps.terminal_current91(pattern,row,book.mastery_wait146[pattern])
                    and deps.begin_terminal107(pattern,row.fodder_intent) then
                    deps.terminal_only91=true
                    return settle_fodder64(pattern,row):next(function(status)
                        result.more_work=true;result.reason=status;return result
                    end)
                end
            end
        end
    end
    return list_families():next(function(families)
        if type(families)~='table' then
            local why=discovery_hold120 or 'account_snapshot_incomplete'
            log125('event=STOP reason='..why)
            return {writes=0,blocked=true,reason=why}
        end
        scanned=#families
        log125(string.format('event=START families=%d budget=%d ordering=needed_then_all scheduling=fast126 fodder_only=%s',
            scanned,remaining,tostring(deps.fodder_only==true)))
        if not current() then result.interrupted=true;return result end
        local costs_read=deps.backend:get_mastery_trait_costs()
        if deps.point_read107 then costs_read=deps.point_read107(costs_read,'point_costs107') end
        return costs_read:next(function(costs)
            if not costs or type(costs.tier_costs)~='table' or next(costs.tier_costs)==nil
                or type(costs.tier_thresholds)~='table' or next(costs.tier_thresholds)==nil then
                log125('event=STOP reason=live_costs_missing')
                return {writes=0,blocked=true,reason='live_costs_missing'}
            end
            local function drain_family(entry,mode,costs)
                if not current() then return Promise.resolved() end
                return allocate_one(entry,mode,costs):next(function(done)
                    -- HOTFIX125 re-scanned ALL 43 families after EVERY successful
                    -- purchase. Drain each family using the cached live catalog;
                    -- one read of the family plus verified per-tier writebacks.
                    if done and current() then return drain_family(entry,mode,costs) end
                end)
            end
            local function wave(mode)
                if not current() then return Promise.resolved() end
                log125(string.format('event=PHASE phase=%s families=%d remaining_budget=%d',
                    mode,scanned,remaining))
                local chain=Promise.resolved()
                for _,entry in ipairs(families) do
                    if mode~='priority' or deps.has_blessing_profile(entry)==true then
                        chain=chain:next(function()
                            if not current() then return end
                            return drain_family(entry,mode,costs)
                        end)
                    end
                end
                return chain
            end
            local task
            if deps.independent_points104 then
                task=Farm.resume107(families,deps,costs,current,allocate_one,result,log125)
            else
                task=wave('priority'):next(function()
                    if current() then return wave('complete') end
                end)
            end
            return task:next(function()
                -- EARLY FREE-POINT LANE must NEVER buy Brunt weapons or
                -- consecrate/sacrifice gear. Fodder is a separate later stage.
                if deps.allocation_only==true then return end
                -- Fodder starts only AFTER both point-allocation phases, and only
                -- for families without ambiguous account-level allocation state.
                local chain=Promise.resolved()
                for _,entry in ipairs(families) do
                    chain=chain:next(function()
                        if not current() or remaining<3 or entry.synthetic_mastery then return end
                        local state=book.mastery_h40[entry.item.parent_pattern]
                        if state and (state.allocation_intent or state.allocation_blocked
                            or state.fodder_intent or state.fodder_blocked) then
                            result.deferred=result.deferred+1
                            return
                        end
                        local pattern=entry.item.parent_pattern
                        local cached=account_masteries[pattern]
                        local mastery_request=type(cached)=='table' and Promise.resolved(cached)
                            or deps.get_mastery(pattern)
                        return mastery_request:next(function(mastery)
                            local now,max=level(mastery),last_mastery(mastery)
                            if not now or not max or now>=max then return end
                            -- Never purchase fodder while any already-earned
                            -- Mastery points remain unallocated for this family.
                            return deps.catalog_for(entry):next(function(catalog)
                                local unlocked
                                if type(Mastery.get_all_unlocked_points)=='function' then
                                    local ok,value=pcall(Mastery.get_all_unlocked_points,mastery)
                                    if ok then unlocked=tonumber(value) end
                                end
                                if not catalog or not catalog.available or unlocked==nil then
                                    skip('fodder_preflight_unavailable')
                                    result.deferred=result.deferred+1
                                    return
                                end
                                return deps.backend:get_mastery_trait_costs():next(function(costs)
                                    local spent=deps.mastery_policy.allocation_progress(catalog.blessings,costs)
                                    if not spent or spent<0 or unlocked<spent then
                                        skip('fodder_points_unknown')
                                        result.deferred=result.deferred+1
                                        return
                                    end
                                    if unlocked>spent then
                                        skip('fodder_wait_allocations')
                                        result.deferred=result.deferred+1
                                        return
                                    end
                                    return purchase_one_fodder(entry,mastery)
                                end)
                            end)
                        end):catch(function()
                            result.deferred=result.deferred+1
                        end)
                    end)
                end
                return chain
            end):next(function()
                local reasons={}
                for why,count in pairs(skips) do reasons[#reasons+1]=why..':'..tostring(count) end
                table.sort(reasons)
                if not deps.context_is_current() then
                    result.interrupted=true
                    log125('event=PAUSE reason='..tostring(deps.reason107 and deps.reason107() or 'context_changed')..' resume=family_cursor')
                end
                log125(string.format('event=SUMMARY families=%d writes=%d priority=%d complete=%d remaining=%d fodder=%d deferred=%d dispatches=%d reconciled=%d observed=%d interrupted=%s reasons=%s',
                    scanned,result.writes,priority_done,other_done,remaining,result.fodder,result.deferred,
                    result.dispatches109,result.reconciled109,result.observed109,
                    tostring(result.interrupted==true),table.concat(reasons,',')))
                return result
            end)
        end)
    end):catch(function(error)
        log125('event=STOP reason=mastery_lane_failed')
        result.blocked=true;result.reason='mastery_lane_failed';return result
    end)
end
Farm._test={choose_offer=choose_offer,raw_offer_matching=raw_offer_matching,new_fodder_id=new_fodder_id,extracted=extracted,extract_eligible=extract_eligible}
return Farm
