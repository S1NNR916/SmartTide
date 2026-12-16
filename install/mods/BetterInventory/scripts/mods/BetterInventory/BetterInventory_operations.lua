local host=get_mod("BetterInventory")
local root="BetterInventory/scripts/mods/BetterInventory/"
local Promise=require("scripts/foundation/utilities/promise")
local Mastery=require("scripts/utilities/mastery")
local MasterItems=require("scripts/backend/master_items")
local CraftingSettings=require("scripts/settings/item/crafting_settings")
local Backend=host:io_dofile(root.."auto_crafter/darktide/backend")
local Controller=host:io_dofile(root.."auto_crafter/core/controller")
local Context=host:io_dofile(root.."auto_crafter/darktide/context").new()
local MasteryPolicy=host:io_dofile(root.."auto_crafter/core/mastery_policy")
local Resolver=host:io_dofile(root.."auto_crafter/games_lantern/resolver")
local Profiles=host:io_dofile(root.."policies/build_profiles")
local BlessingKeys128=host:io_dofile(root.."policies/blessing_keys")
local function finite(n) n=tonumber(n) return n and n==n and n<math.huge and n>-math.huge and n end
local function provisional_reason45() return "provisional" end
local function canonical(name)
    local val=type(name)=='table' and name.name or name
    val=type(val)=='string' and val:lower() or ''
    if val=='adamant' then return 'arbites' end
    if val=='cryptic' then return 'skitarii' end
    if val=='broker' then return 'hive-scum' end
    return val
end
local function resolve_targets(entry,catalog)
    local archetype=canonical(entry.archetype)
    local per_class=Profiles.by_class and Profiles.by_class[archetype]
    local plan=per_class and per_class[entry.template]
    if plan and plan.read_only43 then return nil,provisional_reason45(plan) end
    if not plan or type(plan.perks)~='table' or type(plan.blessings)~='table' then
        return nil,'no_h40_profile'
    end
    if type(Resolver._test)~='table' or type(Resolver._test.resolve_traits)~='function' then
        return nil,'resolver_unavailable'
    end
    local function locale(key)
        if type(Localize)~='function' then return '' end
        local ok,v=pcall(Localize,key)
        return ok and type(v)=='string' and v or ''
    end
    local perks,pr=Resolver._test.resolve_traits({{label=plan.perks[1]},{label=plan.perks[2]}},catalog.perks,'perk',locale,entry.item.item_type=='WEAPON_MELEE' and 'melee' or 'ranged')
    if not perks then return nil,'perk_'..tostring(pr) end
    -- HOTFIX128: H40 target identity is language-independent.
    -- Only exact native localization keys in the live sticker book qualify.
    local blessings,br=BlessingKeys128.resolve(plan.blessings,catalog.blessings)
    if not blessings or #blessings~=2 then return nil,'blessing_'..tostring(br or 'not_in_native_book') end
    for _,group in ipairs({perks,blessings}) do
        if #group~=2 or group[1].id==group[2].id then return nil,'invalid_2plus2' end
        for _, t in ipairs(group) do
            if type(t.id)~='string' or not finite(t.rarity) or t.rarity~=4 then
                return nil,'invalid_live_trait_target'
            end
        end
    end
    return {perks=perks,traits=blessings},nil
end


local Operations={}
local function resolve_actions(backend,s,a,inv)
    if a.kind~="build" and a.kind~="points" then return Promise.resolved(a) end
    local e=a.entry
    return backend:discover_weapon_catalog({master_id=e.item.name,parent_pattern=e.pattern}):next(function(catalog)
        if not catalog or catalog.parent_pattern~=a.track then return false end
        local ok,targets=pcall(resolve_targets,e,catalog)
        if not ok then targets=nil end
        if a.kind=="points" then
            return backend:get_mastery_trait_costs():next(function(costs)
                local m=s.tracks[a.track]
                local unlocked=Mastery.get_all_unlocked_points(m)
                local spent=MasteryPolicy.allocation_progress(catalog.blessings,costs)
                if not unlocked or not spent or unlocked<=spent then return false end
                local id,tier=MasteryPolicy.next_allocation(catalog.blessings,targets and targets.traits or {},costs)
                local price=tier and tonumber(costs.tier_costs[tostring(tier)] or costs.tier_costs[tier])
                if not id or not price or price>unlocked-spent then return false end
                a.trait_id,a.tier,a.category=id,tier,catalog.trait_category
                a._bi_report_points_cost=price
                return a
            end)
        end
        if not targets or not e.strict or e.item.no_crafting then return false end
        a.targets=targets
        for _,group in ipairs({"perks","traits"}) do
            local plan=(not a.allowed_groups or a.allowed_groups[group]) and inv.build.plan_group(e.item[group],targets[group])
            for _,op in ipairs(plan or {}) do
                local t=op.target
                local valid=group=="perks" and (Mastery.get_max_perk_rarity_unlocked_level(s.tracks[a.track]) or 0)>=t.rarity
                    or group=="traits" and MasteryPolicy.sticker_status(catalog.blessings,t.id,t.rarity)=="seen"
                if valid then
                    local recipe=CraftingSettings.recipes[group=="perks" and "replace_perk" or "replace_trait"]
                    local cost=inv.craft.validate_costs(recipe.get_costs({item=e.item,tiers={t.rarity}}))
                    if cost then
                        a.group,a.index,a.value,a.cost=group,op.index,t,cost
                        return a
                    end
                end
            end
        end
        return false
    end)
end

local function saved_changes(a,inv)
    local data=Managers.save:character_data(a.owner)
    local changes={}
    local function visit(set,fields)
        local plan={}
        for _,field in ipairs(fields) do
            local map=set[field]
            if type(map)=="table" then
                for slot,v in pairs(map) do
                    local id=inv.id_of(v)
                    if id==a.target and slot~=a.slot then return end
                    if slot==a.slot and id==a.id then
                        local next_value=a.target
                        if type(v)=="table" then
                            if rawget(v,"__gear") then return end
                            next_value=table.clone_instance(v)
                            for _,key in ipairs({"gear_id","gearId","uuid"}) do
                                if v[key]==a.id then next_value[key]=a.target end
                            end
                            if inv.id_of(next_value)~=a.target then return end
                        end
                        plan[#plan+1]={map=map,key=slot,old=v,new=next_value}
                    end
                end
            end
        end
        for _,change in ipairs(plan) do changes[#changes+1]=change end
    end
    if a.kind=="favorite_move" then
        local f=data.favorite_items
        if f and f[a.id] then
            changes[1]={map=f,key=a.target,new=true,old=f[a.target]}
            changes[2]={map=f,key=a.id,old=f[a.id]}
        end
    else
        for _,p in pairs(data.profile_presets or {}) do
            if type(p)=="table" then visit(p,inv.preset_fields) end
        end
        for _,p in pairs(data.loadout_vault and data.loadout_vault.entries or {}) do
            if type(p)=="table" then visit(p,{"slots"}) end
        end
    end
    return changes
end
local function preset(a)
    if a.kind=="reservation" then
        local advisor=get_mod("PenanceAdvisor")
        local changed=advisor.smart_penance_replace_reservation32(a.owner,a.id,a.target,true)
        return Promise.resolved(changed)
    end
    local save=Managers.save
    if save._state~="idle" then return Promise.rejected("save busy") end
    local changes=a.changes
    for _,v in ipairs(changes) do
        if v.map[v.key]~=v.old then return Promise.rejected("preset changed") end
    end
    for _,v in ipairs(changes) do v.map[v.key]=v.new end
    local written=Promise.new()
    local ok=pcall(save.save,save,function() written:resolve(true) end)
    if not ok then
        for _,v in ipairs(changes) do v.map[v.key]=v.old end
        return Promise.rejected("save failed")
    end
    return written
end
local function is_replacement(a)
    return a.kind=="equip" or a.kind=="preset" or a.kind=="favorite_move" or a.kind=="reservation"
end
local function profile_slot(p,slot)
    local v=p.loadout_item_ids and p.loadout_item_ids[slot] or p.loadout and p.loadout[slot]
    return type(v)=="table" and (v.gear_id or v.gearId or v.uuid) or v
end
local function sync_profile(p,a)
    local ui=Managers.ui
    local view=ui and ui.view_instance and ui:view_instance("main_menu_view")
    local parent=view and view._parent
    if parent and parent._profiles and parent._set_profiles then
        for _,v in ipairs(parent._profiles) do
            if v.character_id==a.owner and profile_slot(v,a.slot)==a.id and v.loadout and v.loadout_item_ids
                and p.loadout and p.loadout[a.slot] then
                v.loadout_item_ids[a.slot]=a.target
                v.loadout[a.slot]=p.loadout[a.slot]
                if parent._selected_profile==v and parent._set_selected_profile then parent:_set_selected_profile(v) end
            end
        end
    end
    local player=Managers.player and Managers.player:local_player(1)
    if player and not player.__deleted and player.character_id and player:character_id()==p.character_id and player.profile then
        local active=player:profile()
        if active and active.loadout and active.loadout_item_ids then
            if active.loadout_item_ids[a.slot]==a.id and p.loadout and p.loadout[a.slot] then
                active.loadout_item_ids[a.slot]=a.target
                active.loadout[a.slot]=p.loadout[a.slot]
            end
        end
    end
end

local function readback(backend,inv,s,a,result)
    local ds=Managers.data_service
    if a.kind=="claim" then
        return backend:get_mastery_by_pattern(a.track):next(function(m)
            return m and m.mastery_id==a.track and inv.progress.claim_confirmed63(m,a.claim)
        end)
    elseif a.kind=="points" then
        return backend:get_mastery_by_pattern(a.track):next(function(m)
            if not m or m.mastery_id~=a.track then return false end
            return backend:get_trait_sticker_book(a.category,false):next(function(book)
                return MasteryPolicy.sticker_status(book,a.trait_id,a.tier)=="seen"
            end)
        end)
    elseif a.kind=="preset" or a.kind=="favorite_move" then
        if not result then return false end
        for _,change in ipairs(a.changes) do if change.map[change.key]~=change.new then return false end end
        inv.references(s)
        if a.kind=="favorite_move" then return s.refs[a.target] and s.refs[a.target].favorite==true and not (s.refs[a.id] and s.refs[a.id].favorite) end
        -- A preset with the same target in another slot was skipped.
        -- Its source remains protected and can move to a different keeper.
        return s.refs[a.target] and s.refs[a.target].saved and s.refs[a.target].saved[a.slot]==true
    elseif a.kind=="reservation" then
        inv.references(s)
        return result==true and s.refs[a.target] and s.refs[a.target].reserved==true
            and not (s.refs[a.id] and s.refs[a.id].reserved)
    elseif a.kind=="equip" then
        return ds.profiles:fetch_all_profiles():next(function(fresh)
            for _,p in ipairs(fresh.profiles or {}) do
                if p.character_id==a.owner and profile_slot(p,a.slot)==a.target then
                    pcall(sync_profile,p,a)
                    return true
                end
            end
            return false
        end)
    end
    return Managers.backend.interfaces.gear:fetch():next(function(gear)
        if type(gear)~="table" then return false end
        local row=gear[a.id]
        if a.kind=="discard" then
            for _,op in pairs(result or {}) do
                if type(op)=="table" and op.gearId==a.id and not op.error and not row then return true end
            end
            return false
        elseif a.kind=="sacrifice" then
            if row or not result or (result.amount or 0)<=0 or not MasteryPolicy.extraction_contains_gear_id(result.gear_ids,a.id) then return false end
            return backend:get_mastery_by_pattern(a.track):next(function(m)
                return m and m.mastery_id==a.track and m.current_xp and m.current_xp>s.tracks[a.track].current_xp
            end)
        end
        if not row or not a.entry.shared and (row.characterId or row.character_id)~=a.owner then return false end
        local item=MasterItems.get_item_instance(row,a.id)
        if not item then return false end
        local reporting=host._bi_operation_reporting
        if reporting then reporting.capture_after(a,item) end
        if a.kind=="mark" then
            if item.name~=a.mark or item.weapon_template~=a.target or item.parent_pattern~=a.track then return false end
            local actual={item=item,archetype=a.entry.archetype}
            inv.weapon.grade(actual,{},true)
            return actual.strict
        end
        if item.name~=a.entry.item.name then return false end
        if a.kind=="build" then
            local applied=item[a.group] and item[a.group][a.index]
            if not applied or applied.id~=a.value.id or applied.rarity~=a.value.rarity then return false end
            local expected=table.clone_instance(a.entry.item[a.group])
            expected[a.index]=a.value
            if inv.build.signature(expected)~=inv.build.signature(item[a.group]) then return false end
            a.record[a.group].last=inv.build.signature(item[a.group])
            a.record.ever_written=true
            a.record.completed_once=inv.build.multiset_matches(item.perks,a.targets.perks)
                and inv.build.multiset_matches(item.traits,a.targets.traits)
            return true
        end
        if a.kind=="empower" then return inv.craft.displayed_power(item)==a.target end
        return item.rarity==a.entry.rarity+1
    end)
end

local function same_gear(before,after)
    if not before or not after or not before.masterDataInstance or not after.masterDataInstance then return false end
    return before.characterId==after.characterId and before.character_id==after.character_id
        and before.locked==after.locked and before.is_locked==after.is_locked
        and table.equals(before.masterDataInstance,after.masterDataInstance)
end
function Operations.configure(mod,state,store,ledger,guard,acquire,release,current)
    local inv=store.inventory
    local runtime={release=release,acquire=acquire}
    function runtime.current(s)
        if not s or not current(mod,s.token) or state.account_key~=s.account or not Context:is_runtime_valid()
            or guard.has_pending() or guard.revision()~=s.revision then return false end
        local progression=Managers.progression
        if progression and progression.is_fetching_session_report and progression:is_fetching_session_report() then return false end
        local ui=Managers.ui
        if ui and ui.view_active and (ui:view_active("loading_view") or ui:view_active("end_view")) then return false end
        local backend=Managers.backend
        return backend and backend.authenticated and backend:authenticated() and backend.account_id
            and tostring(backend:account_id())==s.account
    end
    local function confirm_target(s,a)
        if not a.id then return Promise.resolved(true) end
        return Managers.backend.interfaces.gear:fetch():next(function(rows)
            if not same_gear(s.gear[a.id],rows[a.id]) then return false end
            if is_replacement(a) then
                if not same_gear(s.gear[a.target],rows[a.target]) then return false end
            end
            if a.kind=="discard" then
                for _,id in ipairs(a.entry.coverage or {}) do
                    if not same_gear(s.gear[id],rows[id]) then return false end
                end
                if a.entry.protected then
                    for _,kept in pairs(a.entry.group.occupied) do
                        if not same_gear(kept.raw,rows[kept.gear_id]) then return false end
                    end
                end
            end
            local k=a.entry.replacement
            if k and (a.kind=="sacrifice" or a.kind=="discard") and not same_gear(s.gear[k.gear_id],rows[k.gear_id]) then return false end
            return true
        end)
    end
    local function funded(s,a)
        if not a.cost or a.funded then return Promise.resolved(true) end
        return store.wallet(s,a.owner):next(function(wallet)
            return inv.reserve.can_spend_for(wallet,a.budget or a.cost,a.reserve or "RESERVE_STANDARD")
        end)
    end
    local function run(a,s,b)
        if not runtime.current(s) then return false end
        local records=state.pending_actions
        if records[a.key] then return false end
        if a.kind=="empower" and (not inv.craft.eligible(a.entry) or a.entry.migration_pending or a.entry.move) then return false end
        if a.kind=="claim" then
            local mastery=Managers.data_service.mastery
            if mastery and mastery.is_mastery_claim_in_progress and mastery:is_mastery_claim_in_progress(a.track) then return false end
        end
        if a.id and (is_replacement(a) or a.kind=="mark" or a.kind=="sacrifice" or a.kind=="discard" or a.kind=="favorite") then
            local save=Managers.save
            if not s.save_account or s.save_account=="default" or not save or tostring(save:save_data_account_id())~=s.save_account then return false end
        end
        local refs=a.id and inv.references(s) or {}
        if a.id and s.unresolved[a.owner] and (a.kind=="sacrifice" or a.kind=="discard" or a.kind=="mark"
            or a.kind=="favorite") then return false end
        if a.kind=="sacrifice" or a.kind=="discard" or a.kind=="mark" then
            if refs[a.id] or a.entry.locked or a.entry.shared then return false end
            if a.kind=="sacrifice" and (a.entry.protected or not a.entry.ordinary or not a.entry.surplus) then return false end
            if a.kind=="discard" and (a.entry.protected or a.entry.is_godroll) and not a.entry.disposable then return false end
        elseif is_replacement(a) then
            local r=refs[a.id]
            if s.unresolved[a.owner] or not r or r.shared or r.owner~=a.owner or a.kind=="equip" and r.equipped~=a.slot then return false end
            if a.kind=="reservation" then
                local advisor=get_mod("PenanceAdvisor")
                if not r.reserved or not advisor or not advisor.smart_penance_replace_reservation32
                    or not advisor.smart_penance_replace_reservation32(a.owner,a.id,a.target,false) then return false end
            elseif a.kind=="preset" or a.kind=="favorite_move" then
                local save=Managers.save
                if save._state~="idle" then return false end
                a.changes=saved_changes(a,inv)
                if #a.changes==0 then return false end
            elseif a.kind=="equip" then
                for slot,v in pairs(a.entry.profile.loadout_item_ids or {}) do if v==a.target and slot~=a.slot then return false end end
            end
        end
        local lease=acquire("inventory_policy")
        if not lease then return false end
        state.policy_lease=lease
        local reporting=mod._bi_operation_reporting
        local reported,stage,result_value=false,"selection",nil
        local function report(event,err)
            if reporting then reporting.policy(mod,event,a,result_value,err,stage) end
        end
        local function finish(success)
            if reported then
                report(success==true and "CONFIRMED" or "UNCONFIRMED")
                reported=false
            end
            if state.policy_lease==lease then
                if success==true and state.account_key==s.account then
                    if a.kind=="build" then state.build_records[a.id]=a.record end
                    records[a.key]=nil
                elseif a.kind=="claim" or a.kind=="points" then
                    -- A fresh native claim/sticker read is required before a retry.
                    -- Never let an optional receipt permanently suppress earned rewards.
                    records[a.key]=nil
                end
                release("inventory_policy",lease)
                state.policy_lease=nil
            end
            return success==true
        end
        local ok,work=pcall(function()
            if a.kind=="favorite" then
                reported=true; stage="favorite"; report("REQUESTED")
                local favorites=mod:io_dofile(root.."BetterInventory_favorite_integration")
                local n=favorites.favorite_purchase_items(mod,{{uuid=a.id}},"automatic_curio_godroll_favorite",a.owner)
                if n>0 then guard.changed() end
                return Promise.resolved(n>0)
            end
            local before=a.id and s.gear[a.id] and type(s.gear[a.id].masterDataInstance)=="table"
                and table.clone_instance(s.gear[a.id].masterDataInstance) or nil
            if reporting then reporting.capture_before(a) end
            local dispatched,promise=Controller.dispatch_selected(b,a,{preset=preset,protection=function()
                local ids=inv.references(s)
                return {equipped=ids,favorites=ids}
            end})
            if not dispatched then
                stage="pre_dispatch"; report("NOT_DISPATCHED",promise)
                return false
            end
            reported=true; stage="dispatch"; report("REQUESTED")
            records[a.key]={kind=a.kind,gear_id=a.id,owner=a.owner,track=a.track,target=a.target,
                slot=a.slot,mark=a.mark,claim=a.claim,before=before,
                xp_before=a.track and s.tracks and s.tracks[a.track] and s.tracks[a.track].current_xp}
            guard.changed()
            return promise:next(function(result)
                result_value=result; stage="readback"
                if state.account_key~=s.account then return false end
                if Managers.data_service.gear and Managers.data_service.gear.invalidate_gear_cache then
                    Managers.data_service.gear:invalidate_gear_cache()
                end
                return readback(b,inv,s,a,result)
            end)
        end)
        if not ok or not work then
            if not ok then report("FAILED",work); reported=false end
            return finish(false)
        end
        return work:next(finish):catch(function(err)
            if reporting then report("FAILED",err)
            elseif mod.warning then mod:warning("%s",tostring(err)) end
            reported=false
            return finish(false)
        end)
    end
    function runtime.dispatch(s,a)
        -- Evaluate affordability after the cap. A blocked leader yields
        -- to the next ranked item in this same decision.
        if a.kind=="empower" and a.options then
            local options=a.options
            a.options=nil
            local balances={}
            local function pick(index)
                local candidate=options[index]
                if not candidate or not runtime.current(s) then return Promise.resolved(false) end
                local owner=candidate.owner
                balances[owner]=balances[owner] or store.wallet(s,owner)
                return balances[owner]:next(function(wallet)
                    if inv.reserve.can_spend_for(wallet,candidate.cost,candidate.reserve) then
                        candidate.funded=true
                        candidate.options=nil
                        return runtime.dispatch(s,candidate)
                    end
                    return pick(index+1)
                end)
            end
            return pick(1)
        end
        local backend=Backend.new({mutation_guard=guard,selected=a})
        backend._raw_gear=s.gear
        return resolve_actions(backend,s,a,inv):next(function(selected)
            if not selected or not runtime.current(s) then return false end
            return confirm_target(s,a):next(function(same)
                if not same then return false end
                return funded(s,a):next(function(ok)
                    if not ok then return false end
                    return run(a,s,backend)
                end)
            end)
        end)
    end
    return runtime
end
return Operations
