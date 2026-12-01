-- HOTFIX117: account-wide, bounded Mastery lane. Only freshly purchased Brunt
-- fodder can be sacrificed. Never consume existing/Favorite/preset weapons.
-- Target blessings first, then legal prerequisites and remaining sticker book.
local Promise=require('scripts/foundation/utilities/promise')
local Mastery=require('scripts/utilities/mastery')
local Items=require('scripts/utilities/items')
local Global=get_mod('BetterInventory'):io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146')
local Reserve146=get_mod('BetterInventory'):io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124')
local Farm={}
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
    local function purchase_one_fodder(entry,mastery,accepted_quote)
        local pattern=entry.item.parent_pattern
        if deps.fodder_only==true then
            if type(accepted_quote)~='table' or accepted_quote.economic_verified~=true
                or not accepted_quote.offer or accepted_quote.offer.parent_pattern~=pattern then
                return Promise.resolved('WAIT_FOR_BETTER_OFFER')
            end
            if type(deps.final_phase_current)~='function' or deps.final_phase_current()~=true then
                return Promise.resolved('normal_priority_or_final_barrier_revoked')
            end
        end
        local current_char=tostring(deps.current_character_id() or '')
        if entry.character_id~=current_char then return Promise.resolved('other_character') end
        local mstate=book.mastery_h40[pattern] or {}
        book.mastery_h40[pattern]=mstate
        if mstate.fodder_intent or mstate.fodder_blocked then return Promise.resolved('previous_fodder_needs_reconciliation') end
        return deps.backend:probe_snapshot():next(function(probe)
            if not probe or probe.character_id~=current_char or not probe.crafting_access
               or probe.crafting_access.unlocked~=true then return 'crafting_unavailable' end
            local rules, rules_error=deps.backend:mastery_sacrifice_rules()
            if not rules then return 'native_mastery_rules_'..tostring(rules_error) end
            local step,step_status=Global.analyze(mastery)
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
                        and candidate.source_expiry_ms==accepted_quote.source_expiry_ms
                        and candidate.expected_xp==accepted_quote.expected_xp then
                        plan=candidate;break
                    end
                end
                if not plan then return 'selected_economic_quote_changed' end
                local desired=plan.offer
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
                log125(string.format('event=SOURCE_DECISION source=%s confidence=%s cost_per_1000_xp=%0.2f/%0.2f/%0.2f expiry_ms=%s reason=PARETO_BETTER_CONFIRMED',
                    tostring(plan.source_kind),tostring(plan.source_confidence),
                    plan.cost_per_1000.credits,plan.cost_per_1000.plasteel,
                    plan.cost_per_1000.diamantine,tostring(plan.source_expiry_ms)))
                local store=Managers and Managers.data_service and Managers.data_service.store
                local store_method=plan.source_kind=='hourly' and 'get_credits_store' or 'get_credits_goods_store'
                if not store or type(store[store_method])~='function' then return 'selected_store_unavailable' end
                return deps.call_method(store,store[store_method],true):next(function(raw)
                    local offer=raw_offer_matching(raw,desired,deps.backend:server_now_ms(),plan.source_expiry_ms,
                        plan.source_kind=="brunt")
                    if not offer or not current() then return 'offer_changed' end
                    -- A higher-priority normal intent can arrive while the
                    -- fresh store GET is in flight. Stop BEFORE persisting a
                    -- new Mastery purchase intent or dispatching a POST.
                    if deps.fodder_only==true and (type(deps.final_phase_current)~='function'
                        or deps.final_phase_current()~=true) then
                        return 'normal_work_arrived_before_mastery_post'
                    end
                    mstate.fodder_intent={offer=tostring(desired.offer_id),
                        store=plan.source_kind,quoted_price=desired.price_amount,
                        expires_at_ms=plan.source_expiry_ms,status='purchase_awaited'}
                    if not deps.persist() then return 'ledger_unavailable' end
                    return deps.backend:purchase_offer(offer,{
                        operation='MASTERY_FODDER_PURCHASE',stage=step and step.stage or nil,
                        reserve_policy=finance_policy,character_id=current_char,
                        parent_pattern=pattern,source_kind=plan.source_kind,
                        purchase_reason=step and step.stage or 'MASTERY_FODDER',
                    }):next(function(purchased)
                        local id=new_fodder_id(purchased)
                        if not id then
                            mstate.fodder_blocked=true;deps.persist()
                            return 'purchase_unconfirmed'
                        end
                        mstate.fodder_intent.id=id
                        mstate.fodder_intent.status='purchased'
                        if not deps.persist() then mstate.fodder_blocked=true;return 'ledger_unavailable' end
                        -- Confirm the purchase, then upgrade ONLY this newly purchased
                        -- expendable item with native recipe costs and persistent intent.
                        -- Never touch pre-existing, favorite, equipped or preset gear.
                        local function fail_fodder(reason)
                            mstate.fodder_blocked=true
                            mstate.fodder_intent.status='blocked_'..tostring(reason)
                            deps.persist()
                            return reason
                        end
                        local function authoritative_fodder(state)
                            local fodder=state and state.by_id and state.by_id[id]
                            if not fodder or fodder.character_id~=entry.character_id
                              or not fodder.item or fodder.item.parent_pattern~=pattern
                              or fodder.equipped~=false or fodder.saved_loadout~=false
                              or fodder.presets_verified~=true or fodder.favorite_verified~=true
                              or fodder.favorite~=false or fodder.verdict_verified~=true
                              or fodder.donor~=false or fodder.pending_replacement~=false
                              or fodder.strict_godroll~=false or fodder.alternative_godroll~=false
                              or fodder.projected_godroll~=false
                              or (state.preset_gaps or 0)>0 then return nil end
                            local rarity=tonumber(fodder.rarity or fodder.item.rarity)
                            if not rarity or rarity~=math.floor(rarity) then return nil end
                            -- Native extractor requires valid Expertise as well as rarity.
                            local exp_ok,exp,verified=pcall(Items.expertise_level,fodder.item,true)
                            if not exp_ok or verified~=true or not tonumber(exp)
                               or tonumber(exp)<rules.min_expertise then return nil end
                            return rarity
                        end
                        local continue_fodder
                        continue_fodder=function(state)
                            local rarity=authoritative_fodder(state)
                            if not rarity then return fail_fodder('fodder_not_authoritative') end
                            if not current() then return fail_fodder('context_changed') end
                            if not extract_eligible(rarity,rules.min_rarity) then
                                if rarity>=rules.min_rarity or rarity<0 then
                                    return fail_fodder('rarity_invalid')
                                end
                                if remaining < (rules.min_rarity-rarity)+2 then
                                    return fail_fodder('mastery_budget_exhausted')
                                end
                                -- Refresh the backend's authoritative raw gear before
                                -- quoting the *entire remaining* rarity path.
                                return deps.backend:probe_snapshot():next(function(fresh_probe)
                                    if not fresh_probe or fresh_probe.character_id~=current_char then
                                        return fail_fodder('crafting_character_changed')
                                    end
                                    local cost,why=deps.backend:mastery_rarity_path_quote(id,rules.min_rarity)
                                    if not cost then return fail_fodder(why or 'native_upgrade_path_unavailable') end
                                    return deps.combined_wallets():next(function(wallet)
                                    if not deps.policy.reserve(wallet,cost,reserve_floor) then
                                        return fail_fodder('remaining_path_reserve_protected')
                                    end
                                    if not current() then return fail_fodder('context_changed') end
                                    mstate.fodder_intent.status='upgrade_awaited'
                                    mstate.fodder_intent.rarity_before=rarity
                                    if not deps.persist() then return fail_fodder('ledger_unavailable') end
                                    return deps.backend:upgrade_weapon_rarity(id):next(function()
                                        -- Never infer upgrade success from a resolved native Promise.
                                        return snapshot():next(function(updated)
                                            local confirmed=authoritative_fodder(updated)
                                            if not confirmed or confirmed<=rarity then
                                                return fail_fodder('rarity_upgrade_unconfirmed')
                                            end
                                            remaining=remaining-1;result.writes=result.writes+1
                                            mstate.fodder_intent.status='rarity_verified'
                                            mstate.fodder_intent.rarity_after=confirmed
                                            if not deps.persist() then return fail_fodder('ledger_unavailable') end
                                            return continue_fodder(updated)
                                        end)
                                    end):catch(function()
                                        return fail_fodder('rarity_upgrade_ambiguous')
                                    end)
                                    end):catch(function()
                                        return fail_fodder('wallet_read_unavailable')
                                    end)
                                end):catch(function()
                                    return fail_fodder('native_path_preflight_unavailable')
                                end)
                            end
                            if remaining<2 then return fail_fodder('mastery_extract_claim_budget') end
                            -- Refresh backend raw inventory immediately before its
                            -- final extraction gate; an earlier upgrade invalidated it.
                            return deps.backend:probe_snapshot():next(function(final_probe)
                            if not final_probe or final_probe.character_id~=current_char then
                                return fail_fodder('final_raw_gear_refresh_invalid')
                            end
                            local latest=final_probe.gear and final_probe.gear.items
                            local found=false
                            for _,known in ipairs(latest or {}) do
                                if known.gear_id==id and known.parent_pattern==pattern
                                   and known.available==true and tonumber(known.rarity)
                                   and known.rarity>=rules.min_rarity and tonumber(known.expertise_level)
                                   and known.expertise_level>=rules.min_expertise then found=true;break end
                            end
                            if not found then return fail_fodder('final_native_sacrifice_preflight_failed') end
                            mstate.fodder_intent.status='extract_awaited'
                            if not deps.persist() then return fail_fodder('ledger_unavailable') end
                            return deps.backend:extract_weapon_mastery(pattern,{id}):next(function(response)
                                local xp=extracted(response,id)
                                if not xp then return fail_fodder('extract_unconfirmed_or_rejected') end
                                remaining=remaining-1;result.writes=result.writes+1;result.fodder=result.fodder+1
                                mstate.fodder_intent.status='claim_awaited'
                                mstate.fodder_intent.xp=xp
                                if not deps.persist() then return fail_fodder('ledger_unavailable') end
                                return deps.backend:claim_mastery_levels(mastery,xp):next(function()
                                    -- A resolved POST is NOT an XP receipt.  A fresh
                                    -- authoritative Mastery read must confirm the gain.
                                    return deps.backend:get_mastery_by_pattern(pattern):next(function(confirmed)
                                        local before=tonumber(mastery.current_xp)
                                        local after=tonumber(confirmed and confirmed.current_xp)
                                        if not before or not after or after<=before then
                                            return fail_fodder('mastery_xp_not_authoritatively_confirmed')
                                        end
                                        -- This readback is the only source for the next stage.
                                        account_masteries[pattern]=confirmed
                                        local latest_stage=Global.analyze(confirmed)
                                        log125(string.format('event=XP_READBACK pattern=%s gained=%.1f stage_after=%s cap_after=%s native_verified=true',
                                            tostring(pattern),after-before,tostring(latest_stage and latest_stage.stage or 'UNKNOWN'),
                                            tostring(latest_stage and latest_stage.current_cap or 'UNKNOWN')))
                                        remaining=remaining-1;result.writes=result.writes+1
                                        mstate.fodder_intent=nil
                                        local saved=record_economic(pattern,{
                                            deferred_reason='XP_READBACK_CONFIRMED',
                                            current_power_cap=latest_stage and latest_stage.current_cap,
                                            next_required_power_cap=latest_stage and latest_stage.required_cap,
                                            current_mastery_level=confirmed and confirmed.mastery_level,
                                            last_confirmed_xp=after,
                                            last_confirmed_xp_delta=after-before,
                                            last_confirmed_sacrifice_gear_id=id,
                                            last_completed_normal_cycle=deps.normal_cycle_id,
                                            pending_transaction=false,
                                        })
                                        if not saved or not deps.persist() then return 'ledger_post_claim_unavailable' end
                                        log(mod,string.format('SMARTMASTERY123 event=CONFIRMED pattern=%s gained_xp=%.1f native_min=%d',
                                            tostring(pattern),after-before,rules.min_rarity))
                                        return 'mastery_xp_confirmed'
                                    end)
                                end):catch(function()
                                    return fail_fodder('claim_or_maturity_ambiguous')
                                end)
                            end):catch(function()
                                return fail_fodder('extract_ambiguous')
                            end)
                            end):catch(function()
                                return fail_fodder('final_native_gear_refresh_unavailable')
                            end)
                        end
                        remaining=remaining-1;result.writes=result.writes+1
                        return snapshot():next(function(state)
                            return continue_fodder(state)
                        end):catch(function()
                            return fail_fodder('fresh_fodder_snapshot_failed')
                        end)
                    end):catch(function()
                        mstate.fodder_blocked=true;deps.persist();return 'purchase_ambiguous'
                    end)
                end)
            end)
        end):catch(function() return 'probe_unavailable' end)
    end
    local function global_fodder_cycle(families)
        local step_count=0
        local deferred_patterns={}
        local function next_fodder()
            -- Do not interrupt an in-flight POST. This check is on the next
            -- purchase boundary, after the previous intent settled/read back.
            if type(deps.final_phase_current)~='function'
                or deps.final_phase_current()~=true then
                result.reason='normal_priority_or_final_barrier_revoked'
                result.deferred=result.deferred+1
                return Promise.resolved()
            end
            if not current() or remaining<3 then
                result.batch_exhausted=remaining<3
                return Promise.resolved()
            end
            local plan,reason=Global.plan(account_masteries,families,function(entry)
                return deps.has_blessing_profile(entry)==true or entry.equipped==true
            end)
            if not plan then
                skip(reason or 'global_plan_unavailable')
                result.deferred=result.deferred+1
                return Promise.resolved()
            end
            if step_count==0 then
                log125(string.format('event=GLOBAL_PLAN tracks=%d ready=%d deferred=%d complete=%d stage=%s',
                    plan.total,#plan.candidates,#plan.deferred,plan.complete,plan.current_stage))
                for _,row in ipairs(plan.deferred) do
                    log125(string.format('event=GLOBAL_DEFER pattern=%s stage=%s reason=%s',
                        tostring(row.pattern),tostring(row.stage),tostring(row.reason)))
                end
            end
            -- One bounded current-character store snapshot and one wallet
            -- snapshot to compare REAL native quote/XP across families. Never
            -- assume a low-level character is cheaper without a live offer.
            local current_char=tostring(deps.current_character_id() or '')
            return deps.backend:probe_snapshot():next(function(probe)
                if not probe or tostring(probe.character_id or '')~=current_char then
                    skip('economic_probe_unavailable');return
                end
                local rules=deps.backend:mastery_sacrifice_rules()
                if type(rules)~='table' then skip('native_sacrifice_rules_unavailable');return end
                return deps.combined_wallets():next(function(wallet)
                    local quotes={}
                    local any_verified=0
                    local now=deps.backend:server_now_ms()
                    for _,row in ipairs(plan.candidates) do
                        if row.entry and tostring(row.entry.character_id or '')==current_char
                            and not deferred_patterns[row.pattern] then
                            local floor=row.policy and Reserve146.floor(row.policy)
                            if floor then
                                local verified,reasons=Economy.quote_sources({
                                    {kind='hourly',store=probe.periodic_store},
                                    {kind='brunt',store=probe.store},
                                },row.pattern,rules,wallet,floor,
                                    probe.crafting_costs and probe.crafting_costs.weapon,
                                    row.missing_xp,now)
                                local old=book.mastery_wait146[row.pattern]
                                local previous=type(old)=='table' and old.stage==row.stage
                                    and old.last_offer_observation or nil
                                local chosen,why=Economy.decide_patience(verified,previous,{
                                    allow_single_stage_closing=true,required_xp=row.missing_xp,
                                })
                                if chosen then quotes[row.pattern]=chosen end
                                any_verified=any_verified+#verified
                                local observed=Economy.new_observation(verified,row.pattern,current_char,row.stage)
                                -- Remember a verified price baseline across runs,
                                -- but NEVER reuse its expired offer for a purchase.
                                if observed and (not previous
                                    or Economy.pareto_better(observed,previous)) then
                                    previous=observed
                                end
                                if not record_economic(row.pattern,{
                                    stage=row.stage,current_mastery_level=row.current_level,
                                    current_power_cap=row.current_cap,
                                    next_required_power_cap=row.required_cap,
                                    required_xp=row.missing_xp,last_confirmed_xp=row.current_xp,
                                    last_offer_observation=previous,
                                    last_valid_offer_expiry=observed and observed.source_expiry_ms,
                                    last_offer_evaluation=chosen and 'PARETO_BETTER_CONFIRMED' or why,
                                    deferred_reason=chosen and false or 'WAIT_FOR_BETTER_OFFER',
                                    last_completed_normal_cycle=deps.normal_cycle_id,
                                }) then
                                    skip('mastery_economic_ledger_unavailable');return
                                end
                                if not chosen then
                                    log125(string.format('event=WAIT_FOR_BETTER_OFFER pattern=%s stage=%s verified_offers=%d reason=%s excluded=%s',
                                        tostring(row.pattern),tostring(row.stage),#verified,tostring(why),
                                        table.concat(reasons,';')))
                                end
                            end
                        end
                    end
                    local ranked=Global.sort_economic(plan.candidates,quotes)
                    local candidate
                    for _,row in ipairs(ranked) do
                        if quotes[row.pattern] and not deferred_patterns[row.pattern] then
                            candidate=row;break
                        end
                    end
                    if not candidate then
                        skip('WAIT_FOR_BETTER_OFFER')
                        result.deferred=result.deferred+#plan.deferred+1
                        result.wait_for_better_offer=true
                        result.reason='WAIT_FOR_BETTER_OFFER'
                        log125('event=WAIT_FOR_BETTER_OFFER stage='..plan.current_stage..' verified_quotes='..tostring(any_verified)..' purchases=0')
                        return
                    end
                    local active_quote=quotes[candidate.pattern]
                    log125(string.format('event=ECONOMIC_SELECTION pattern=%s stage=%s score=%.5f useful_xp=%.1f cost=%d/%d/%d character=%s other_characters=UNVERIFIED',
                        candidate.pattern,candidate.stage,active_quote.score,
                        active_quote.effective_xp,active_quote.cost.credits,
                        active_quote.cost.plasteel,active_quote.cost.diamantine,current_char))
                    -- Re-evaluate live store and wallet inside purchase_one_fodder.
                    -- The ranking is advisory; native transaction gate is final.
                    local mastery=account_masteries[candidate.pattern]
                    return purchase_one_fodder(candidate.entry,mastery,active_quote):next(function(status)
                        if status=='mastery_xp_confirmed' then
                            step_count=step_count+1
                            result.global_progress=step_count
                            if current() then return next_fodder() end
                            result.batch_exhausted=true
                            result.more_work=true
                        else
                            deferred_patterns[candidate.pattern]=true
                            skip('global_'..tostring(status))
                            result.deferred=result.deferred+1
                            return next_fodder()
                        end
                    end)
                end)
            end):catch(function(error)
                skip('global_economic_preflight_failed')
                result.deferred=result.deferred+1
            end)
        end
        return next_fodder():next(function()
            local latest=Global.plan(account_masteries,families,function(entry)
                return deps.has_blessing_profile(entry)==true or entry.equipped==true
            end)
            result.more_work=result.more_work or (result.batch_exhausted==true and
                latest and #latest.candidates>0 and step_count>0) or false
            result.next_stage=latest and latest.current_stage or 'UNKNOWN'
            result.global_complete=latest and latest.complete or 0
            log125(string.format('event=GLOBAL_SUMMARY writes=%d sacrifices=%d confirmed_cycles=%d deferred=%d next_stage=%s batch_exhausted=%s more_work=%s',
                result.writes,result.fodder,step_count,result.deferred,tostring(result.next_stage),
                tostring(result.batch_exhausted==true),tostring(result.more_work==true)))
            return result
        end)
    end
    return list_families():next(function(families)
        if type(families)~='table' then
            log125('event=STOP reason=account_snapshot_incomplete')
            return {writes=0,blocked=true,reason='account_snapshot_incomplete'}
        end
        scanned=#families
        log125(string.format('event=START families=%d budget=%d ordering=needed_then_all scheduling=fast126 fodder_only=%s',
            scanned,remaining,tostring(deps.fodder_only==true)))
        if deps.fodder_only==true then return global_fodder_cycle(families) end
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
