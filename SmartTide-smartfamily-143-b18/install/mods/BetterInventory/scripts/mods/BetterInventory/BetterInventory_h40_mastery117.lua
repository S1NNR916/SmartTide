-- HOTFIX117: account-wide, bounded Mastery lane. Only freshly purchased Brunt
-- fodder can be sacrificed. Never consume existing/Favorite/preset weapons.
-- Target blessings first, then legal prerequisites and remaining sticker book.
local Promise=require('scripts/foundation/utilities/promise')
local Mastery=require('scripts/utilities/mastery')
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
    if not result or tonumber(result.amount)==nil or result.amount<=0 or type(result.gear_ids)~='table' then return nil end
    for _, value in ipairs(result.gear_ids) do
        if tostring(value)==id then return tonumber(result.amount) end
    end
    return nil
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

function Farm.run(mod,token,deps)
    local result={writes=0,unlocks=0,fodder=0,deferred=0}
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
    local function native_point_families()
        local service=Managers and Managers.data_service and Managers.data_service.mastery
        if not service or type(service.get_all_masteries)~='function'
            or type(deps.call_method)~='function' then
            skip('native_mastery_service_unavailable')
            return Promise.resolved(nil)
        end
        return deps.call_method(service,service.get_all_masteries):next(function(all_masteries)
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
                    if points and points>0 then
                        point_tracks=point_tracks+1
                        local native=patterns[pattern]
                        local selected,selected_profile=nil,false
                        for _,mark in ipairs(type(native.marks)=='table' and native.marks or {}) do
                            local id=mark and mark.item
                            local ok_item,item=pcall(MasterItems.get_item,id)
                            if ok_item and type(item)=='table' and type(item.name)=='string' then
                                local archetypes=type(item.archetypes)=='table' and item.archetypes or {}
                                if #archetypes==0 then archetypes={''} end
                                for _,archetype in ipairs(archetypes) do
                                    local entry={gear_id='mastery:'..pattern,
                                        character_id=current_char,
                                        item={name=item.name,parent_pattern=pattern,
                                            item_type=item.item_type,weapon_template=item.weapon_template},
                                        template=item.weapon_template or id,
                                        archetype=archetype,power=0,rarity=0,
                                        equipped=false,synthetic_mastery=true}
                                    local profiled=deps.has_blessing_profile(entry)==true
                                    if not selected or (profiled and not selected_profile) then
                                        selected,selected_profile=entry,profiled
                                    end
                                end
                            end
                        end
                        if not selected then
                            -- We can still spend on verified native category using
                            -- the pattern id, without fabricating a physical item.
                            selected={gear_id='mastery:'..pattern,
                                character_id=current_char,
                                item={name=pattern,parent_pattern=pattern},
                                template=pattern,archetype='',power=0,
                                rarity=0,equipped=false,synthetic_mastery=true}
                        end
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
            log125(string.format('event=DISCOVERY source=native tracks=%d with_earned_points=%d candidates=%d',
                total_tracks,point_tracks,#families))
            -- Zero point-bearing patterns is a legitimate empty result, not
            -- a reason to scan all physical inventory or perform POSTs.
            if total_tracks==0 then
                skip('native_mastery_tracks_empty')
                return nil
            end
            return families
        end):catch(function(error)
            skip('native_mastery_read_failed')
            log125('event=DISCOVERY source=native status=failed')
            return nil
        end)
    end
    local function list_families()
        if deps.allocation_only==true then
            return native_point_families():next(function(families)
                if type(families)=='table' then return families end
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
    local function allocate_one(entry,mode,costs)
        local pattern=entry.item.parent_pattern
        local mstate=book.mastery_h40[pattern] or {}
        book.mastery_h40[pattern]=mstate
        local provisional, provisional_reason
        if type(deps.provisional_profile43)=='function' then provisional, provisional_reason=deps.provisional_profile43(entry) end
        if provisional and not mstate.allocation_intent then
            skip(provisional_reason or 'H40_DAUNTLESS_PROFILE_PROVISIONAL');return Promise.resolved(false)
        end
        -- For families without a configured H40 pair there is NOTHING to
        -- look up during the priority phase. They must still be handled in
        -- the later completion phase, even with no equipped weapon.
        if mode=='priority' and deps.has_blessing_profile(entry)~=true then
            return Promise.resolved(false)
        end
        -- A resolver failure is not proof that the desired H40 blessing is absent.
        -- It must never silently turn into a speculative completion purchase.
        if mode=='complete' and priority_unverified[pattern] then
            skip('priority_identity_unverified')
            return Promise.resolved(false)
        end
        if mstate.allocation_blocked and not mstate.allocation_intent then
            skip('old_allocation_blocked')
            return Promise.resolved(false)
        end
        -- Check earned points FIRST; most mastery families have none and
        -- should not cause three unrelated crafting API requests per pass.
        -- Pending POSTs still need reconciliation even when points==0.
        local cached=account_masteries[pattern]
        local read=type(cached)=='table' and Promise.resolved(cached) or deps.get_mastery(pattern)
        return read:next(function(mastery)
            local points
            if type(Mastery.get_all_unlocked_points)=='function' then
                local ok,value=pcall(Mastery.get_all_unlocked_points,mastery)
                if ok then points=tonumber(value) end
            end
            if points==nil or points<0 then skip('mastery_points_unavailable');return false end
            if points==0 and not mstate.allocation_intent then return false end
            local catalog_reader=deps.mastery_catalog_for or deps.catalog_for
            local cached_catalog=allocation_catalogs[pattern]
            local catalog_request=cached_catalog and Promise.resolved(cached_catalog) or catalog_reader(entry)
            return catalog_request:next(function(catalog)
                if catalog and catalog.available==true then allocation_catalogs[pattern]=catalog end
                if not catalog or catalog.available~=true or type(catalog.blessings)~='table'
                    or #catalog.blessings==0 or not catalog.trait_category then
                    skip('catalog_unavailable')
                    return false
                end
                -- HOTFIX128: completion never depends on resolving external
                -- profile names. All remaining tiers are native sticker IDs.
                -- Priority is resolved only from exact verified native keys.
                local targets,why={traits={}},nil
                if mode=='priority' then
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
                local pending=mstate.allocation_intent
                if pending then
                    local status=deps.mastery_policy.sticker_status(catalog.blessings,pending.id,pending.rarity)
                    if status=='seen' then
                        mstate.allocation_intent=nil
                        mstate.allocation_blocked=nil
                        if not deps.persist() then skip('reconcile_persist_failed');return false end
                        log125(string.format('event=RECONCILE pattern=%s tier=%s verified=seen',
                            tostring(pattern),tostring(pending.rarity)))
                    else
                        mstate.allocation_blocked=true
                        deps.persist()
                        skip('old_allocation_unconfirmed')
                        log125(string.format('event=SKIP pattern=%s phase=%s reason=old_allocation_unconfirmed',
                            tostring(pattern),mode))
                        return false
                    end
                end
                if mstate.allocation_blocked then skip('old_allocation_blocked');return false end
                if provisional then skip(provisional_reason or 'H40_DAUNTLESS_PROFILE_PROVISIONAL');return false end
                local op,reason=deps.mastery_policy.next_allocation(
                    catalog.blessings,targets.traits or {},costs,points,mode)
                if not op then
                    if reason~='priority_complete' and reason~='no_available_points' then
                        skip(reason or 'no_plan')
                        log125(string.format('event=SKIP pattern=%s phase=%s reason=%s',
                            tostring(pattern),mode,tostring(reason or 'no_plan')))
                    end
                    return false
                end
                if not current() then skip('context_changed');return false end
                -- Persist intent BEFORE posting, then verify the native sticker book.
                mstate.allocation_intent={id=op.trait_id,rarity=op.rarity,phase=mode}
                if not deps.persist() then
                    mstate.allocation_intent=nil
                    skip('intent_not_persisted')
                    return false
                end
                log125(string.format('event=PLAN pattern=%s phase=%s trait=%s tier=%d cost=%d available=%d',
                    tostring(pattern),mode,tostring(op.trait_id),op.rarity,op.cost,op.available))
                return deps.backend:purchase_mastery_trait(pattern,op.trait_id,op.rarity):next(function()
                    return deps.backend:get_trait_sticker_book(catalog.trait_category,true):next(function(refreshed)
                        if deps.mastery_policy.sticker_status(refreshed,op.trait_id,op.rarity)~='seen' then
                            mstate.allocation_blocked=true
                            deps.persist()
                            skip('post_unconfirmed')
                            log125(string.format('event=STOP pattern=%s reason=post_unconfirmed',tostring(pattern)))
                            return false
                        end
                        mstate.allocation_intent=nil
                        if not deps.persist() then
                            mstate.allocation_blocked=true
                            skip('confirmation_not_persisted')
                            return false
                        end
                        -- In-place update of the per-pass catalog: another
                        -- successful tier never re-fetches crafting metadata.
                        catalog.blessings=refreshed
                        remaining=remaining-1
                        result.writes=result.writes+1
                        result.unlocks=result.unlocks+1
                        if mode=='priority' then priority_done=priority_done+1
                        else other_done=other_done+1 end
                        log125(string.format('event=CONFIRMED pattern=%s phase=%s trait=%s tier=%d remaining_budget=%d',
                            tostring(pattern),mode,tostring(op.trait_id),op.rarity,remaining))
                        return true
                    end)
                end):catch(function(error)
                    -- Never retry a potentially committed backend operation.
                    mstate.allocation_blocked=true
                    deps.persist()
                    skip('backend_ambiguous')
                    log125(string.format('event=STOP pattern=%s reason=backend_ambiguous',tostring(pattern)))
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
        local function hold(why)
            log125('MASTERY_FODDER64 family='..pattern..' phase='..tostring(type(r)=='table' and r.status)..' blocker='..why)
            if type(r)=='table' and r.last_blocker64~=why then r.last_blocker64=why;deps.persist() end
            return why
        end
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
            if type(row)~='table' or not same_route64(row.selected_route64,r.route) then
                return Promise.resolved(hold('QUEUED_FODDER_SELECTION_UNKNOWN64'))
            end
            mstate.fodder_intent=nil;mstate.fodder_blocked=nil
            if not deps.persist() then mstate.fodder_intent=r;return Promise.resolved(hold('QUEUED_FODDER_PERSIST_UNKNOWN64')) end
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
            -- Acknowledged extraction is never replayed. First confirm exact
            -- gear absence, then actual XP; claim only the live earned state.
            return read_gear():next(function(raw)
                if not current() or raw[id]~=nil then return hold('EXACT_GEAR_ABSENCE_UNCONFIRMED64') end
                if type(r.baseline_xp)~='number' or type(r.xp)~='number' or r.xp<=0 or r.xp>=math.huge then
                    return hold('EXTRACTION_ACK_XP_UNKNOWN_NO_REPLAY64')
                end
                if not durable('gear_absence_confirmed') then return hold('GEAR_ABSENCE_RECEIPT_PERSIST_FAILED64') end
                return read_mastery():next(function(actual)
                    local xp=actual and actual.current_xp
                    if not current() or type(xp)~='number' or xp<r.baseline_xp+r.xp then return hold('ACTUAL_XP_READBACK_PENDING64') end
                    r.xp_after=xp
                    if not durable('xp_confirmed') then return hold('XP_RECEIPT_PERSIST_FAILED64') end
                    return deps.backend:claim_mastery_levels(actual,0):next(function()
                        return read_mastery():next(function(confirmed)
                            local after=confirmed and confirmed.current_xp
                            local claim,claim_why=Global.claim_pending63(confirmed)
                            local step=Global.analyze(confirmed,r.target)
                            if not current() or type(after)~='number' or after<xp or claim or claim_why
                                or not step or type(step.current_cap)~='number' then return hold('EARNED_REWARD_OR_POWER_CAP_PENDING64') end
                            r.claimed_level=confirmed.claimed_level;r.power_cap=step.current_cap;r.xp_after=after
                            if not durable('cap_confirmed') then return hold('CAP_RECEIPT_PERSIST_FAILED64') end
                            return read_gear():next(function(final)
                                if not current() or final[id]~=nil then return hold('FINAL_GEAR_ABSENCE_UNCONFIRMED64') end
                                local settled=table.clone(r);settled.status='settled'
                                mstate.fodder_last64=settled;mstate.fodder_intent=nil;mstate.fodder_blocked=nil
                                local saved=record_economic(pattern,{deferred_reason='EXACT_GEAR_XP_REWARDS_CAP_SETTLED64',
                                    current_power_cap=step.current_cap,current_mastery_level=confirmed.mastery_level,
                                    last_confirmed_xp=after,last_confirmed_xp_delta=after-r.baseline_xp,
                                    last_confirmed_sacrifice_gear_id=id,pending_transaction=false})
                                if not saved then mstate.fodder_intent=r;return hold('FINAL_RECEIPT_PERSIST_FAILED64') end
                                account_masteries[pattern]=confirmed
                                result.fodder=result.fodder+1
                                result.more_work=true;result.global_progress=1
                                deps.refresh_after_mutation()
                                log125('MASTERY_FODDER64 family='..pattern..' ACTUAL_SETTLEMENT=GEAR_ABSENCE_XP_REWARD_CAP_CONFIRMED cap='..step.current_cap)
                                return 'mastery_xp_confirmed'
                            end)
                        end)
                    end)
                end)
            end):catch(function() return hold('EXTRACTION_OR_CLAIM_READBACK_PENDING64') end)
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
                    return mod.progression_mastery_tracks68():next(function(tracks)
                        return read_mastery():next(function(actual)
                            if not current() or type(tracks)~='table' or not actual then return hold('FODDER_TRACK_READ_UNKNOWN64') end
                            tracks[pattern]=actual
                            local live=Global.plan(tracks,nil,nil,state,owner)
                            if not live then return hold('FODDER_GLOBAL_WAVE_UNKNOWN64') end
                            if #live.claims>0 then
                                local earned=live.claims[1]
                                return deps.backend:claim_mastery_levels(tracks[earned.pattern],0):next(function()
                                    result.more_work=true;result.global_progress=1
                                    return 'FODDER_EARNED_REWARD_SETTLED_REPLAN64'
                                end)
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
                        return mod.progression_mastery_tracks68():next(function(tracks)
                            local fresh_plan=Global.plan(tracks,nil,nil,fresh_state,current_char)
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
            local pattern=pending[1];local mstate=book.mastery_h40[pattern]
            return settle_fodder64(pattern,mstate):next(function(status)
                if status=='mastery_xp_confirmed' or status=='FODDER_EARNED_REWARD_SETTLED_REPLAN64' or status=='FODDER_RETAINED_NO_CURRENT_XP64' then
                    result.more_work=true;result.global_progress=1;result.reason=status;return result
                end
                return defer(status,nil,pattern,4)
            end)
        end
        local selected_pattern,prior_selection=selected64()
        if deps.selected_only64 and not prior_selection then return Promise.resolved(defer('NO_SELECTED_FODDER_ROUTE64')) end
        return snapshot():next(function(state)
            return mod.progression_mastery_tracks68():next(function(tracks)
                local plan,reason=Global.plan(tracks,nil,nil,state,current_char)
                if not plan then
                    local no_pending=not prior_selection and not deps.selected_only64
                    for _,s in pairs(book.mastery_h40) do
                        if type(s)~='table' or s.claim_intent60 or s.fodder_intent or s.fodder_blocked
                            or s.allocation_intent or s.allocation_blocked then no_pending=false;break end
                    end
                    for _,s in pairs(book.mastery_wait146) do
                        if type(s)~='table' or type(s.selected_route62)=='table' or type(s.selected_route64)=='table' then no_pending=false;break end
                    end
                    local fallback=no_pending and Global.plan(tracks,nil,nil,state,current_char,'POWER_ONLY67')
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
    return list_families():next(function(families)
        if type(families)~='table' then
            log125('event=STOP reason=account_snapshot_incomplete')
            return {writes=0,blocked=true,reason='account_snapshot_incomplete'}
        end
        scanned=#families
        log125(string.format('event=START families=%d budget=%d ordering=needed_then_all scheduling=fast126 fodder_only=%s',
            scanned,remaining,tostring(deps.fodder_only==true)))
        return deps.backend:get_mastery_trait_costs():next(function(costs)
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
            return wave('priority'):next(function()
                if current() then return wave('complete') end
            end):next(function()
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
                    log125('event=PAUSE reason=context_changed resume=backend_sticker_book')
                end
                log125(string.format('event=SUMMARY families=%d writes=%d priority=%d complete=%d remaining=%d fodder=%d deferred=%d interrupted=%s reasons=%s',
                    scanned,result.writes,priority_done,other_done,remaining,result.fodder,result.deferred,
                    tostring(result.interrupted==true),table.concat(reasons,',')))
                return result
            end)
        end)
    end):catch(function(error)
        log125('event=STOP reason=mastery_lane_failed')
        return {writes=result.writes,blocked=true,reason='mastery_lane_failed'}
    end)
end
Farm._test={choose_offer=choose_offer,raw_offer_matching=raw_offer_matching,new_fodder_id=new_fodder_id,extracted=extracted,extract_eligible=extract_eligible}
return Farm
