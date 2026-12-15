-- HOTFIX51: conservative Curio collection rules; pure decisions, no backend writes.
-- An operator's main collection is complete only when the native master catalogue
-- is available and every purchasable gadget visual template has three perfect
-- Health, Toughness and Stamina Curios. Unknown catalogue = locked Wounds.
local M = {}
M.COLLECTION_TARGET = 3
M.WOUNDS = "gadget_innate_max_wounds_increase"
M.CORE = {
    "gadget_innate_health_increase",
    "gadget_innate_toughness_increase",
    "gadget_stamina_increase",
}

function M.catalogue(master_items)
    local names = {}
    for key, item in pairs(type(master_items) == "table" and master_items or {}) do
        if type(item) == "table" and item.item_type == "GADGET" then
            local name = item.name or key
            if type(name) == "string" and name ~= "" then names[name] = true end
        end
    end
    return names
end

function M.wounds_unlocked(policy, character_key)
    if type(policy) ~= "table" or type(policy.catalogue) ~= "table" then return false end
    local n = 0
    for _ in pairs(policy.catalogue) do n = n + 1 end
    if n == 0 then return false end
    local by_trait = policy.godroll_variants and policy.godroll_variants[tostring(character_key)]
    if type(by_trait) ~= "table" then return false end
    if (tonumber(policy.target) or 0)<1 then return false end
    local target = M.COLLECTION_TARGET
    for _, trait in ipairs(M.CORE) do
        local variants = by_trait[trait] or {}
        for variant in pairs(policy.catalogue) do
            if (tonumber(variants[variant]) or 0) < target then return false end
        end
    end
    return true
end

function M.should_buy(candidate, policy, bucket)
    local target = type(policy) == "table" and tonumber(policy.target) or 0
    if not target or target <= 0 or type(bucket) ~= "table" or type(candidate) ~= "table" then return false end
    local variant = tostring(candidate.curio_variant_id or "?")
    local primary = candidate.primary_trait
    if primary == M.WOUNDS then
        -- Existing Wounds, including quantities >6, are retained before the
        -- main collection is finished. No new Wounds purchased before then.
        if not bucket.wounds_unlocked then return false end
        -- NEXT31: collection completeness has the same native-template goal
        -- for Wounds. The pre-completion acquisition gate is preserved.
        return candidate.curio_is_godroll == true and variant ~= "?"
            and type(bucket.godroll_variants) == "table"
            and (tonumber(bucket.godroll_variants[variant]) or 0) < M.COLLECTION_TARGET
    end
    if candidate.curio_is_godroll == true then
        -- GodRoll collection is deliberately a separate per-visual set.
        return variant ~= "?" and type(bucket.godroll_variants)=='table'
            and (tonumber(bucket.godroll_variants[variant]) or 0) < M.COLLECTION_TARGET
    end
    -- Fill gaps up to three TOTAL Curios of the stat, regardless of roll.
    -- Never buy +15 to replace an already owned +14 when the total is three.
    return (tonumber(bucket.owned_total) or 0) < target
end

function M.can_delete(entry, loadout_only, favorites, ordinary_t4_allowed32)
    if type(entry) ~= "table" or entry.slot or not entry.gear_id then return false end
    -- HOTFIX146: a fourth copy or a lower Power must never delete a verified
    -- GodRoll, alternative/projected keeper, or an item with unknown verdict.
    if entry.is_godroll ~= false or entry.is_alternative_godroll == true
        or entry.is_projected_godroll == true or entry.godroll_protected == true
        or entry.pending_replacement == true or entry.donor == true
        or entry.pending == true or entry.locked == true or entry.is_locked == true
        or entry.penance_required == true or entry.protection_unknown == true
        or entry.identity_conflict31 == true then return false end
    if type(entry.item_level) ~= "number" then return false end
    if type(entry.primary_trait)~="string" or entry.primary_trait=="" then return false end
    if loadout_only and loadout_only[entry.gear_id] then return false end
    if favorites and favorites[entry.gear_id] then return false end
    -- Never infer that incomplete/unreadable perks are NOT 3x Tier IV.
    if entry.perks_readable ~= true then return false end
    if tonumber(entry.t4_perks) == 3 and ordinary_t4_allowed32~=true then return false end
    return true
end

local function finite31(n)
    n=tonumber(n);return n and n==n and n~=math.huge and n~=-math.huge and n or nil
end
local RANK_KEYS31={'primary_value','build_affinity31','build_utility','t4_perks','rarity','item_level'}
local function keeper_priority31(a,b)
    -- Primary bonus is the operational purpose of a Curio. Build utility may
    -- be supplied only by an authoritative build owner; absent it, readable
    -- perk quality wins before displayed Power. Presets remain protected.
    for _,key in ipairs(RANK_KEYS31)do
        local left,right=finite31(a[key]) or -1,finite31(b[key]) or -1
        if left~=right then return left>right end
    end
    return tostring(a.gear_id)<tostring(b.gear_id)
end
M.keeper_priority31=keeper_priority31

function M.evaluate31(inventory,target,wounds_unlocked,loadout_only,favorites,include_report,ordinary_t4_allowed32,excluded111,cursor111)
    local report={rows={},collection={},candidate=nil}
    local detailed=include_report~=false
    if type(inventory)~='table' or type(inventory.all)~='table' or type(target)~='number' or target<1 then return report end
    local groups,ids,conflicts,uncertain={},{},{},{}
    local function owner(entry)
        return tostring(entry.owner or entry.character_id or inventory.profile and
            (inventory.profile.character_id or inventory.profile.characterId) or '')
    end
    for _,entry in ipairs(inventory.all)do
        local id=entry.gear_id and tostring(entry.gear_id)
        if id then
            local old=ids[id]
            if old and (owner(old)~=owner(entry) or old.primary_trait~=entry.primary_trait
                or old.variant_id~=entry.variant_id or old.is_godroll~=entry.is_godroll)then conflicts[id]=true;uncertain[owner(old)]=true;uncertain[owner(entry)]=true
            elseif not old then ids[id]=entry end
        end
    end
    for id,entry in pairs(ids)do
        if entry.primary_trait and owner(entry)~="" and not conflicts[id] then
            local key=owner(entry)..'\0'..entry.primary_trait
            local group=groups[key] or {all={},ordinary={},godrolls=0,variants={},owner=owner(entry),primary=entry.primary_trait}
            groups[key]=group;group.all[#group.all+1]=entry
            if entry.is_godroll==true and entry.pending~=true and entry.pending_replacement~=true then
                group.godrolls=group.godrolls+1
                if type(entry.variant_id)=='string' and entry.variant_id~='?' then
                    group.variants[entry.variant_id or "?"]=(group.variants[entry.variant_id or "?"] or 0)+1
                end
            elseif entry.is_godroll==false then group.ordinary[#group.ordinary+1]=entry end
        elseif detailed then
            report.rows[#report.rows+1]={gear_id=id,owner=owner(entry),type=entry.primary_trait,
                variant_id=entry.variant_id,godroll_verdict='UNKNOWN',protection_reason=conflicts[id] and 'IDENTITY_CONFLICT' or 'TYPE_UNKNOWN',
                surplus_status='PROTECTED',delete_eligibility=false}
        end
    end
    -- An empty owned type still has a complete catalogue of missing targets.
    -- Backend templates are discovered at runtime; no synthetic image IDs are
    -- embedded in production and a missing catalogue never means completion.
    if detailed and type(inventory.catalogue)=='table' then
        local owners={}
        for _,group in pairs(groups)do owners[group.owner]=true end
        local profile_owner=inventory.profile and (inventory.profile.character_id or inventory.profile.characterId)
        if profile_owner then owners[tostring(profile_owner)]=true end
        for owner_id in pairs(owners)do
            for _,primary in ipairs({M.CORE[1],M.CORE[2],M.CORE[3],M.WOUNDS})do
                local key=owner_id..'\0'..primary
                groups[key]=groups[key] or {all={},ordinary={},godrolls=0,variants={},owner=owner_id,primary=primary}
            end
        end
    end
    local best,after111
    for _,group in pairs(groups)do
        -- Operational replacement is by TYPE; collection is by TYPE+TEMPLATE.
        local limit=math.max(0,3-group.godrolls)
        local ranks={}
        if detailed then
            table.sort(group.ordinary,keeper_priority31)
            for i,entry in ipairs(group.ordinary)do ranks[tostring(entry.gear_id)]=i end
        elseif limit>0 then
            -- Native cleanup needs only the best <=3 ordinary keepers. Avoid
            -- sorting/materializing a complete per-gear audit at each POST.
            local keepers={}
            for _,entry in ipairs(group.ordinary)do
                local position=#keepers+1
                for i,current in ipairs(keepers)do
                    if keeper_priority31(entry,current)then position=i;break end
                end
                if position<=limit then
                    table.insert(keepers,position,entry)
                    if #keepers>limit then table.remove(keepers)end
                end
            end
            for i,entry in ipairs(keepers)do ranks[tostring(entry.gear_id)]=i end
        end
        for _,entry in ipairs(group.all)do
            local id=tostring(entry.gear_id)
            local rank=ranks[id]
            local surplus=entry.is_godroll==false and (not rank or rank>limit) or false
            local safe=M.can_delete(entry,loadout_only,favorites,surplus and not uncertain[group.owner] or ordinary_t4_allowed32)
            local allowed=surplus and safe and not uncertain[group.owner] -- Wounds gate applies to acquisition, not surplus cleanup.
            if detailed then
            local reason=entry.is_godroll==true and 'GODROLL_COLLECTION'
                or entry.is_godroll==nil and 'GODROLL_UNKNOWN'
                or entry.slot and 'EQUIPPED'
                or loadout_only and loadout_only[id] and 'SAVED_PRESET'
                or favorites and favorites[id] and 'FAVORITE'
                or (entry.pending or entry.pending_replacement) and 'PENDING'
                or (entry.locked or entry.is_locked) and 'LOCKED'
                or entry.penance_required and 'SMARTPOKUTY'
                or not safe and 'QUALITY_OR_PROTECTION_UNVERIFIED' or ''
            report.rows[#report.rows+1]={gear_id=id,owner=group.owner,type=group.primary,
                variant_id=entry.variant_id,image_id=entry.image_id or '',godroll_verdict=entry.is_godroll==true and 'GODROLL'
                    or entry.is_godroll==false and 'NON_GODROLL' or 'UNKNOWN',quality=entry.primary_value,
                current_type_godroll_count=group.godrolls,current_variant_godroll_count=group.variants[entry.variant_id or "?"] or 0,
                type_non_godroll_keep_limit=limit,keeper_rank=rank,protection_reason=reason,
                build_affinity=entry.build_affinity31,build_utility=entry.build_utility,build_utility_source=entry.build_utility_source31,
                surplus_status=surplus and (safe and 'SURPLUS' or 'PROTECTED_OVER_QUOTA') or 'KEEPER',
                delete_eligibility=allowed,native_result='NOT_DISPATCHED',readback='NOT_APPLICABLE'}
            end
            if allowed and not (excluded111 and excluded111[id]) then
                if not best or keeper_priority31(best,entry) then best=entry end
                if cursor111 and id>cursor111 and (not after111 or id<tostring(after111.gear_id)) then after111=entry end
            end
        end
        local catalogue=detailed and (type(inventory.catalogue)=='table' and inventory.catalogue or group.variants) or {}
        for variant in pairs(catalogue)do
            local count=group.variants[variant] or 0
            report.collection[#report.collection+1]={owner=group.owner,type=group.primary,variant=variant,
                owned_godrolls=count,target=M.COLLECTION_TARGET,missing=math.max(0,M.COLLECTION_TARGET-count),
                collection_complete=count>=M.COLLECTION_TARGET}
        end
    end
    table.sort(report.rows,function(a,b)return a.gear_id<b.gear_id end)
    table.sort(report.collection,function(a,b)return a.owner..a.type..a.variant<b.owner..b.type..b.variant end)
    report.candidate=after111 or best
    return report
end

function M.cleanup_candidate(inventory, target, wounds_unlocked, loadout_only, favorites, ordinary_t4_allowed32,excluded111,cursor111)
    return M.evaluate31(inventory,target,wounds_unlocked,loadout_only,favorites,false,ordinary_t4_allowed32,excluded111,cursor111).candidate
end
return M
