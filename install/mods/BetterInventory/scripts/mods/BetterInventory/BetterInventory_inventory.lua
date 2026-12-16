local Items=require("scripts/utilities/items")
local MasterItems=require("scripts/backend/master_items")
local Native=require("scripts/utilities/mastery")
local Inventory={}
local host=get_mod("BetterInventory")
local function policy(name) return host:io_dofile("BetterInventory/scripts/mods/BetterInventory/policies/"..name) end
local Weapon=policy("weapon_collection")
local Curio=policy("curio_collection")
local CurioCraft=policy("curio_crafting")
local Craft=policy("weapon_crafting")
local Disposition=policy("weapon_disposition")
local Reserve=policy("resource_reserves")
local Progress=policy("progression")
local XP=policy("mastery")
local Build=policy("weapon_builds")
local function id_of(v)
    return type(v)=="string" and v or type(v)=="table" and (v.gear_id or v.gearId or v.uuid or rawget(v,"__gear_id"))
end

Inventory.id_of=id_of
Inventory.preset_fields={"loadout","loadout_item_ids","penance_advisor_manual_curios","penance_advisor_auto_curios",
    "penance_advisor_manual_weapons","penance_advisor_auto_weapons"}
local function references(rows,snapshot,owner,kind)
    for slot,v in pairs(rows or {}) do
        local id=id_of(v)
        if id then
            local r=snapshot.refs[id] or {owner=owner}
            if r.owner~=owner then r.shared=true end
            r[kind]=slot
            if kind=="preset" or kind=="vault" then
                r.saved=r.saved or {}
                r.saved[slot]=true
            end
            snapshot.refs[id]=r
        end
    end
end
local function historical(mod,s,tick)
    local dmf=get_mod("DMF")
    local function setting(id)
        if dmf and dmf._get_setting_value then return dmf._get_setting_value(mod:get_name(),id) end
        return mod:get(id)
    end
    local seen={}
    local function collect(row,depth)
        if type(row)=="string" then
            if s.gear[row] then s.pending[row]=true end
            return
        end
        if type(row)~="table" or seen[row] or depth>14 then return end
        seen[row]=true
        tick()
        for k,v in pairs(row) do
            if s.gear[k] and v~=false then s.pending[k]=true end
            collect(v,depth+1)
        end
    end
    if s.storage then
        collect(s.storage.pending,0)
        collect(s.storage.open,0)
        local entry=s.storage.root.accounts[s.account]
        -- Reconcile only exact postconditions, never a timeout or absence
        -- of a callback. Retain ambiguous writes without redispatch.
        for key,op in pairs(entry.pending_operations) do
            tick()
            if type(op)=="table" then
                local id,dest=op.gear_id,op.target
                local src,to=s.refs[id] or {},s.refs[dest] or {}
                local target=s.gear[dest]
                local source=s.gear[id]
                local verified=false
                if op.kind=="claim" then
                    verified=Progress.claim_confirmed63(s.tracks and s.tracks[op.track],op.claim)
                elseif op.kind=="mark" and op.mark and op.track and source and op.owner
                    and (source.characterId or source.character_id)==op.owner and s.profiles_by_id[op.owner] then
                    local ok,item=pcall(MasterItems.get_item_instance,table.clone(source),id)
                    if ok and item and item.name==op.mark and item.parent_pattern==op.track and item.weapon_template==dest then
                        local copy={item=item,archetype=s.profiles_by_id[op.owner].archetype.name}
                        Weapon.grade(copy,{},true)
                        verified=copy.strict
                    end
                elseif source and target and op.owner and not s.unresolved[op.owner]
                    and (source.characterId or source.character_id)==op.owner and (target.characterId or target.character_id)==op.owner
                    and to.owner==op.owner and not to.shared and not src.shared then
                    if op.kind=="equip" and op.slot then
                        verified=to.equipped==op.slot and src.equipped~=op.slot
                    elseif op.kind=="preset" and op.slot then
                        verified=to.saved and to.saved[op.slot] and not (src.saved and src.saved[op.slot])
                    elseif op.kind=="reservation" then verified=to.reserved and not src.reserved
                    elseif op.kind=="favorite_move" then verified=to.favorite and not src.favorite end
                end
                if verified then
                    s.recovered=s.recovered or {}
                    s.recovered[key]=op
                else
                    collect(op,0)
                end
            end
        end
    end
    collect(setting("_betterinventory_cleanup_receipts_next28"),0)
    local physical=setting("_hf117_h40_physical_weapon_ledger_v1")
    local function pending(t,depth,key)
        if type(t)~="table" or depth>10 then return end
        for k,v in pairs(t) do
            if type(v)=="table" then
                if k=="intent" or k=="pending" or k=="claim_intent60" or k=="mark_intent65" or k=="fodder" or k=="mastery_intent" then
                    if s.gear[key] then s.pending[key]=true end
                    collect(v,0)
                    if k=="claim_intent60" then s.hold_claim[key]=true end
                else pending(v,depth+1,k) end
            end
        end
    end
    local book=type(physical)=="table" and (physical[s.save_account] or physical[s.account])
    s.physical=type(book)=="table" and book.items or {}
    pending(book,0)
    collect(setting("_betterinventory_mk36_intents"),0)
    local current=s.storage and s.storage.root.accounts[s.account]
    s.build_records=current and current.build_records or {}
end

local function pending_gear(character_id)
    -- DMF injects get_mod into the script environment, including after reload;
    -- rawget(_G) can be nil while the pending-build provider is installed.
    local getter = get_mod
    if type(getter) ~= "function" then return nil, "PENDING_BUILD_RESOLVER_UNAVAILABLE" end
    local ok, advisor = pcall(getter, "PenanceAdvisor")
    if not ok then return nil, "PENDING_BUILD_PROVIDER_ERROR" end
    if not advisor then return {} end
    if type(advisor) ~= "table" or type(advisor.smart_penance_pending_gear28) ~= "function" then return nil, "PENDING_BUILD_PROVIDER_NOT_READY" end
    -- The owner reservation ledger is account-scoped; it must remain readable
    -- in operative selection without weakening the independent native preflight.
    local read, result = pcall(advisor.smart_penance_pending_gear28, character_id, "OWNER_RESERVATIONS30")
    if not read or type(result) ~= "table" or result.known ~= true or type(result.gear_ids) ~= "table" then
        return nil, "PENDING_BUILD_UNKNOWN"
    end
    return result.gear_ids
end

function Inventory.references(s)
    s.refs={}
    s.unresolved={}
    for _,p in ipairs(s.profiles) do
        local owner=p.character_id
        local reserved=pending_gear(owner)
        if not reserved then s.unresolved[owner]=true end
        for id,value in pairs(reserved or {}) do
            if value then
                s.refs[id]=s.refs[id] or {owner=owner}
                s.refs[id].reserved=true
            end
        end
        references(p.loadout,s,owner,"equipped")
        references(p.loadout_item_ids,s,owner,"equipped")
        local manager=Managers.save
        local ok,save=pcall(manager and manager.character_data,manager,owner)
        s.saves[owner]=ok and save or nil
        if not ok or type(save)~="table" then s.unresolved[owner]=true end
        if ok and type(save)=="table" then
            local vault=save.loadout_vault
            if vault then
                if type(vault)=="table" and type(vault.entries)=="table" then
                    for _,backup in pairs(vault.entries) do
                        if type(backup)=="table" and type(backup.slots)=="table" then
                            references(backup.slots,s,owner,"vault")
                        else s.unresolved[owner]=true end
                    end
                else s.unresolved[owner]=true end
            end
            for _,preset in pairs(save.profile_presets or {}) do
                if type(preset)=="table" then
                    for _,key in ipairs(Inventory.preset_fields) do
                        if type(preset[key])=="table" then references(preset[key],s,owner,"preset") end
                    end
                end
            end
            for id,value in pairs(save.favorite_items or {}) do
                if value then
                    s.refs[id]=s.refs[id] or {owner=owner}
                    s.refs[id].favorite=true
                end
            end
        end
    end
    return s.refs
end
local function known_slots(item)
    for _,k in ipairs(item.slots or {}) do
        if k=="slot_primary" or k=="slot_secondary" or k:match("^slot_attachment_[123]$") then return true end
    end
    return false
end

function Inventory.snapshot(mod,result,tracks,state,enabled,curio_info,tick)
    local s={account=state.account_key,storage=state.storage,profiles=result.profiles,gear=result.gear,tracks=tracks,
        profiles_by_id={},saves={},pending={},hold_claim={},entries={},by_id={},groups={},gadgets={},marks={},enabled={},wallets={},
        priority=mod:get("bi_material_priority46"),floor=Reserve.floor(),candidates={},unknown={},eligible={}}
    local save=Managers.save
    if save and save.save_data_account_id then
        local ok,id=pcall(save.save_data_account_id,save)
        if ok and id~=nil then s.save_account=tostring(id) end
    end
    for _,p in ipairs(s.profiles) do
        local owner=p.character_id
        if owner and enabled(mod,p) then
            s.enabled[owner]=true
            s.profiles_by_id[owner]=p
            s.eligible[#s.eligible+1]=p
            s.gadgets[owner]={profile=p,all={}}
        end
    end
    table.sort(s.eligible,function(a,b) return a.character_id<b.character_id end)
    Inventory.references(s)
    historical(mod,s,tick)
    local defs=MasterItems.get_cached()
    local function assign(id,raw,item,p,shared)
        local owner=p.character_id
        local ref=s.refs[id] or {}
        local save=s.saves[owner]
        local lock=not save or save.favorite_items~=nil and type(save.favorite_items)~="table" or s.pending[id] or raw.locked or item.locked or item.is_locked
            or ref.shared or ref.owner and ref.owner~=owner or raw.is_locked or item.no_discard
        local e={item=item,raw=raw,gear_id=id,owner=owner,character_id=owner,profile=p,archetype=p.archetype.name,
            pending=s.pending[id],shared=shared,ref=ref,equipped=ref.equipped~=nil,slot=ref.equipped,favorite=ref.favorite,
            locked=lock or s.unresolved[owner] or ref.reserved or ref.vault or ref.equipped or ref.preset or ref.favorite,unavailable=lock,rarity=tonumber(item.rarity) or 0,
            priority=s.priority,floor=s.floor,active=known_slots(item)}
        if item.item_type=="GADGET" then
            e.primary_trait,e.primary_value,e.item_level,e.is_godroll,e.variant_id=curio_info(item,e.archetype)
            e.perks_readable=type(item.perks)=="table"
            e.t4_perks=0
            for _,perk in ipairs(item.perks or {}) do
                if not perk.rarity then e.perks_readable=false elseif perk.rarity==4 then e.t4_perks=e.t4_perks+1 end
            end
            local list=s.gadgets[owner].all
            list[#list+1]=e
        else
            e.power=Craft.displayed_power(item)
            local pattern=item.parent_pattern
            if not pattern or not item.weapon_template then s.uncertain=true return end
            local key=owner.."|"..pattern
            local g=s.groups[key]
            if not g then
                local marks,known=Weapon.marks(tracks and tracks[pattern],p)
                g={items={},marks=marks,marks_known=known,owner=owner,pattern=pattern}
                s.groups[key]=g
            end
            e.purchase=s.storage and s.storage.targets and s.storage.targets[id]
            if e.purchase and e.purchase.character_id~=owner then e.purchase=nil end
            Weapon.grade(e,g.marks,true)
            if not e.verdict then s.unknown[key]=true g.unknown=true end
            if not e.verdict and not item.no_crafting and (not e.power or e.power>=300 and e.power<500) then s.uncertain=true end
            g.items[#g.items+1]=e
            s.entries[#s.entries+1]=e
            e.group=g
        end
        s.by_id[id]=e
    end
    local shared={}
    for key,raw in pairs(s.gear) do
        tick()
        local md=raw.masterDataInstance
        local def=md and defs[md.id]
        local kind=md and md.overrides and md.overrides.item_type or def and def.item_type
        if kind=="GADGET" or kind=="WEAPON_MELEE" or kind=="WEAPON_RANGED" then
            local id=raw.uuid or raw.gear_id or raw.gearId or key
            local owner=raw.characterId or raw.character_id
            local p=s.profiles_by_id[owner]
            if type(id)=="string" and (not owner or p) and not s.by_id[id] and (not raw.character_id or raw.character_id==owner) then
                local ok,item=pcall(MasterItems.get_item_instance,table.clone(raw),id)
                if ok and item and item.name==md.id and item.item_type==kind and not rawget(item,"__temp_overrides")
                    and not rawget(item,"__is_preview_item") and (not rawget(item,"__gear_id") or rawget(item,"__gear_id")==id) then
                    if not owner then shared[#shared+1]={id=id,raw=raw,item=item}
                    elseif Weapon.allowed(item,p) then assign(id,raw,item,p,false) end
                elseif kind~="GADGET" then s.uncertain=true end
            end
        end
    end
    -- Give one shared instance to a compatible open slot. A referenced item
    -- stays with its actual operative. Never use shared items as donors.
    table.sort(shared,function(a,b) return a.id<b.id end)
    for _,v in ipairs(shared) do
        tick()
        local ref=s.refs[v.id]
        local choice,minimum
        for _,p in ipairs(s.eligible) do
            local item=v.item
            if (not ref or p.character_id==ref.owner) and Weapon.allowed(item,p) and known_slots(item)
                and (item.characterLevel or 0)<=(p.current_level or 0) then
                local count=0
                if item.item_type=="GADGET" then
                    local variant=Curio.variant(item)
                    for _,e in ipairs(s.gadgets[p.character_id].all) do
                        if e.variant_id==variant and e.is_godroll then count=count+1 end
                    end
                elseif item.parent_pattern then
                    local g=s.groups[p.character_id.."|"..item.parent_pattern]
                    for _,e in ipairs(g and g.items or {}) do if e.template==item.weapon_template and e.strict then count=count+1 end end
                end
                if not choice or count<minimum then choice,minimum=p,count end
            end
        end
        if choice and not s.by_id[v.id] then assign(v.id,v.raw,v.item,choice,true) end
    end
    for _,g in pairs(s.groups) do
        tick()
        table.sort(g.items,function(a,b) return a.gear_id<b.gear_id end)
        Weapon.assign(g)
    end
    s.frontier=Progress.frontier(s.entries,tracks,Craft)
    if s.storage then
        local current=s.storage.root.accounts[s.account]
        for _,act in pairs(current.pending_operations) do
            if type(act)=="table" and act.track and s.frontier.needs[act.track]
                and (act.kind=="sacrifice" or act.kind=="claim" or act.kind=="empower" or act.kind=="prepare") then
                s.frontier.needs[act.track]=nil
            end
        end
        for _,row in pairs(s.storage.open) do
            if row.purchase_kind68=="fodder" and row.track then s.frontier.needs[row.track]=nil end
        end
    end
    if s.uncertain or not next(s.frontier.needs) then s.frontier.paid=false end
    local crafting=Managers.data_service.crafting
    if crafting then
        local ok,config=pcall(crafting.get_sacrifice_mastery_costs,crafting)
        if ok then s.rules=XP.rules(config,Items.get_expertise_multiplier()) end
    end
    return s
end

local function salvage(e)
    local lines=e.raw.discardValue or e.item.discard_value or e.raw.sellPrice
    local cost={}
    if type(lines)=="table" then
        if lines.type then lines={lines} end
        for _,row in ipairs(lines) do
            if row.type and tonumber(row.amount) then cost[row.type]=(cost[row.type] or 0)+row.amount end
        end
    end
    return cost
end

function Inventory.actions(mod,s,tick)
    local actions={}
    s.curio_keepers={}
    local function add(kind,e,fields)
        local a=fields or {}
        a.kind=kind
        a.entry=e
        a.owner=e and e.owner
        a.id=e and e.gear_id
        a.track=a.track or e and e.pattern
        a.key=kind.."|"..tostring(a.id or a.track)
        actions[#actions+1]=a
        return a
    end
    local function replacement(e,k)
        if not k or e==k or e.owner~=k.owner or e.shared or k.shared or e.unavailable or k.unavailable or k.move or e.move
            or s.pending[k.gear_id] or (k.item.characterLevel or 0)>(e.profile.current_level or 0) then return end
        if e.ordinary and mod:get("automatic_non_godroll_migration32")==false then return end
        local r=e.ref
        if not (r.equipped or r.saved or r.reserved or r.favorite) then return end
        local function schedule(kind,slot)
            if slot and k.item.slots and next(k.item.slots) and not table.contains(k.item.slots,slot) then return end
            local a=add(kind,e,{target=k.gear_id,slot=slot,replacement=k})
            a.key=a.key.."|"..tostring(slot or kind).."|"..k.gear_id
        end
        if r.equipped and not k.equipped and (e.primary_trait or mod:get("automatic_curio_godroll_auto_equip_better_non_godroll")~=false) then schedule("equip",r.equipped) end
        if mod:get("automatic_curio_allow_manual_preset_migration31")~=false then
            for slot in pairs(r.saved or {}) do schedule("preset",slot) end
        end
        if not r.equipped and not r.saved then
            if r.reserved then schedule("reservation")
            elseif r.favorite then schedule("favorite_move") end
        end
    end
    local claims={}
    if mod:get("automatic_earned_mastery99")~=false then
        for pattern,m in pairs(s.tracks or {}) do
            tick()
            local ok,claim=pcall(Progress.claim_pending63,m)
            if ok and claim and not s.hold_claim[pattern] then
                add("claim",nil,{track=pattern,claim=claim,mastery=m})
                claims[pattern]=true
            end
        end
    end
    if s.claims_only or mod:get("enable_automatic_curio_acquisition")~=true then return actions end
    local weapons=mod:get("automatic_curio_godroll_enabled")==true
    local cleanup=weapons and mod:get("automatic_curio_godroll_cleanup_weaker_copies")~=false
    local automatic=weapons and mod:get("automatic_curio_godroll_auto_empower")~=false
    local mastery=weapons and (cleanup or mod:get("auto_crafter_level_mastery_20")~=false)
    s.frontier.paid=s.frontier.paid and automatic and mastery and mod:get("auto_crafter_level_mastery_20")~=false and s.rules~=nil
    local has_donor=false
    for _,row in ipairs(s.frontier.unlocked) do
        local e=row.entry
        if automatic and not s.pending[e.gear_id] and not e.move and not e.migration_pending then
            local cost=Craft.validate_costs(Craft.empowerment_costs(e.item,e.power,row.target,row.cap,row.maximum))
            if cost then add("empower",e,{cost=cost,target=row.target,cap=row.cap,reserve="RESERVE_MASTERY_POWER_CAP"}) end
        end
    end
    local seen={}
    local prepare={}
    for _,e in ipairs(s.entries) do
        if e.strict and e.keeper and not e.migration_pending and not e.favorite and not e.shared and not e.move and not s.pending[e.gear_id]
            and mod:get("automatic_curio_godroll_favorite")==true and weapons and not s.unresolved[e.owner] then
            add("favorite",e)
        end
        if weapons and not seen[e.pattern] and s.tracks and s.tracks[e.pattern]
            and mod:get("auto_crafter_allocate_mastery_points")~=false then
            local ok,n=pcall(Native.get_all_unlocked_points,s.tracks[e.pattern])
            if ok and tonumber(n) and n>0 then
                add("points",e)
                seen[e.pattern]=true
            end
        end
        tick()
        local item=e.item
        if weapons and not s.pending[e.gear_id] then
            local k=e.replacement
            if k and not k.migration_pending and Weapon.preserves(e.item,k.item) and (e.ordinary or e.strict or e.alternative) and (k.strict or k.ordinary and e.ordinary)
                and k.power and e.power and k.power>=e.power and k.rarity>=e.rarity
                and (k.strict and not e.strict or k.power>e.power or k.rarity>e.rarity
                    or k.ordinary and Weapon.quality_better(k.quality,e.quality))
                then
                replacement(e,k)
            end
            if e.move then
                add("mark",e,{target=e.move,mark=e.mark_id})
            elseif e.disposable and cleanup then
                add("discard",e)
            elseif e.strict and e.keeper and e.power and not e.migration_pending then
                if automatic and e.power>=400 and e.rarity>0 and e.rarity<5 and not item.no_crafting then
                    local cost=Craft.validate_costs(Craft.rarity_costs(item))
                    if cost then add("rarity",e,{cost=cost}) end
                end
                if mod:get("h40_auto_craft117_enabled")~=false and s.tracks and s.tracks[e.pattern] then
                    if e.rarity==5 and e.power>=400 and not e.shared then
                        local prior=s.build_records[e.gear_id] or s.physical[e.gear_id] or {}
                        if not prior.completed_once and not prior.blocked and (not prior.mark or prior.mark==e.template) then
                            local record=table.clone_instance(prior)
                            record.mark=e.template
                            if Build.ensure_group(record,"perks",item.perks) and Build.ensure_group(record,"traits",item.traits) then
                                add("build",e,{record=record})
                            end
                        end
                    end
                end
            elseif e.ordinary and e.replacement and not e.unavailable and not e.shared and e.active then
                if e.surplus and not e.locked and e.power and e.rarity>0 and s.rules and s.tracks and not s.pending[e.replacement.gear_id] then
                    local donor,done=XP.track_for(e,s.tracks,s.rules,s.frontier.needs)
                    local ready=s.storage and s.storage.prepared[e.gear_id]
                    local can_native=not item.no_crafting and e.power>=s.rules.min_expertise and e.rarity>=s.rules.min_rarity
                    local decision=Disposition.decide({verified_surplus=e.surplus,protection_known=true,strict_godroll=e.strict,
                        alt_godroll=e.alternative,projected_godroll=e.projected,mastery_known=next(s.tracks)~=nil,mastery_maxed=done==true,
                        mastery_enabled=mastery,native_eligible=can_native,rarity=e.rarity,native_min_rarity=s.rules.min_rarity,
                        expected_xp=donor and donor.xp,remaining_xp=donor and donor.remaining})
                    if decision=="SACRIFICE_FOR_MASTERY" and donor then
                        has_donor=true
                        if not claims[donor.track] then
                            donor.recovery=salvage(e)
                            add("sacrifice",e,donor)
                        end
                    elseif ready and not item.no_crafting and e.rarity==1 and s.rules.min_rarity==2 and donor and s.frontier.needs[ready.track] then
                        local need=s.frontier.needs[ready.track]
                        local price=Craft.validate_costs(Craft.rarity_costs(item))
                        local cap=Craft.validate_costs(Craft.empowerment_costs(need.entry.item,need.entry.power,need.target,need.next_cap,need.maximum))
                        if price and cap and s.frontier.paid and need.entry.owner==e.owner then
                            prepare[#prepare+1]={entry=e,cost=price,budget=XP.add_cost(price,cap),reserve="RESERVE_MASTERY_POWER_CAP",track=ready.track}
                        end
                    elseif cleanup and decision=="SELL_FOR_CREDITS" and (not ready or done) then
                        add("discard",e)
                    end
                end
            end
        end
    end
    if not has_donor then
        for _,a in ipairs(prepare) do add("prepare",a.entry,a) end
    end
    -- Do not order another grey while one already bought for this cap
    -- is still waiting for a green upgrade or a native eligibility read.
    if s.storage then
        for id,receipt in pairs(s.storage.prepared) do
            local owned=s.by_id[id]
            if owned and owned.owner==receipt.character_id and receipt.track then
                s.frontier.needs[receipt.track]=nil
            end
        end
    end
    if has_donor or #prepare>0 or not next(s.frontier.needs) then s.frontier.paid=false end
    local dispose=mod:get("automatic_curio_godroll_cleanup_weaker_copies")~=false
    for owner,inventory in pairs(s.gadgets) do
        tick()
        local plan=Curio.evaluate31(inventory,3,nil,s.refs,nil,false,nil,s.pending)
        local group=plan.owners[owner]
        for _,e in ipairs(inventory.all) do
            tick()
            local row=plan.by_id[e.gear_id]
            e.keeper=row and row.keeper
            e.retained=e.equipped or e.ref.saved or e.ref.reserved or e.favorite
            if row and CurioCraft.allow_automatic_rarity(e) and mod:get("automatic_curio_consecrate_transcendent")~=false then
                s.curio_keepers[e.gear_id]=e
                add("curio",e)
            end
            if row and not e.keeper and e.retained and not e.unavailable and not e.shared and not s.unresolved[owner] then
                for _,k in ipairs(group.keepers) do
                    local same=e.primary_trait==k.primary_trait
                    if k~=e and not k.shared and not k.pending and k.rarity>=e.rarity and k.t4_perks>=e.t4_perks
                        and (not e.is_godroll and k.is_godroll or same and k.is_godroll==e.is_godroll
                            and (not e.is_godroll or k.variant_id==e.variant_id) and Curio.keeper_priority31(k,e)) then
                        replacement(e,k)
                    end
                end
            elseif dispose and row and row.delete_eligibility and not s.unresolved[owner] then
                e.disposable=true
                e.coverage={}
                for _,k in ipairs(group.keepers) do
                    if not e.is_godroll or k.is_godroll and k.variant_id==e.variant_id then
                        e.coverage[#e.coverage+1]=k.gear_id
                    end
                    if #e.coverage==3 then break end
                end
                if #e.coverage==3 then add("discard",e) end
            end
        end
    end
    return actions
end
-- The vendor has already polled for this ID. Apply the same current
-- profile, mark, keeper, protection and XP rules to just this pair.
function Inventory.confirmed_spare(mod,state,p,raw,id,kind)
    local owner=p.character_id
    local held=state.coverage[owner]
    if not held or not state.last_tracks then return false end
    local item=MasterItems.get_item_instance(table.clone(raw[id]),id)
    local keeper=item and held[item.weapon_template]
    if not keeper or id==keeper or not raw[keeper] or not state.last_tracks[item.parent_pattern] then return false end
    local result={profiles={p},gear={[id]=raw[id],[keeper]=raw[keeper]}}
    local function noop() end
    local s=Inventory.snapshot(mod,result,state.last_tracks,state,function() return true end,noop,noop)
    local e,k=s.by_id[id],s.by_id[keeper]
    if not e or not k or not e.ordinary or e.protected or e.locked or not k.strict or not k.keeper
        or k.pending or k.shared or not e.group.marks_known or e.replacement~=k then return false end
    for _,a in ipairs(Inventory.actions(mod,s,noop)) do
        if a.id==id and a.kind==kind then return true end
    end
    return false
end

Inventory.weapon=Weapon
Inventory.craft=Craft
Inventory.xp=XP
Inventory.reserve=Reserve
Inventory.progress=Progress
Inventory.build=Build
return Inventory
