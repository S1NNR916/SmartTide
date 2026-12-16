-- One basic set per operative. Only confirmed physical items occupy slots.
local M={COLLECTION_TARGET=3,WOUNDS="gadget_innate_max_wounds_increase"}

function M.variant(item,fallback)
    if type(item)~="table" then return end
    for _,field in ipairs({"icon","icon_path","hud_icon","name","master_id","id"}) do
        local v=item[field]
        if type(v)=="string" and v~="" and v~="?" then return v end
    end
    return fallback
end

function M.catalogue(master_items,tick)
    local names={}
    for key,item in pairs(master_items or {}) do
        if tick then tick() end
        if type(item)=="table" and item.item_type=="GADGET" then names[M.variant(item,key)]=true end
    end
    return names
end

function M.should_buy(c,policy,bucket)
    if not c or not policy or not bucket then return false end
    local variant=c.curio_variant_id
    if c.curio_is_godroll==true then
        if c.store_kind=="mark" and c.primary_trait==M.WOUNDS then return false end
        return type(variant)=="string" and variant~="?" and variant~="" and bucket.godroll_variants~=nil
            and (bucket.godroll_variants[variant] or 0)<M.COLLECTION_TARGET
    end
    return c.curio_is_godroll==false and c.store_kind=="credit"
        and bucket.owned_total<math.min(3,policy.basic_target or 3)
end

local function finite(n)
    n=tonumber(n)
    return n and n==n and n<math.huge and n>-math.huge and n or -1
end
local keys={"primary_value","build_affinity31","build_utility","t4_perks","rarity","item_level"}
function M.keeper_priority31(a,b)
    for _,key in ipairs(keys) do
        local x,y=finite(a[key]),finite(b[key])
        if x~=y then return x>y end
    end
    if (not a.locked)~=(not b.locked) then return not not a.locked end
    return tostring(a.gear_id)<tostring(b.gear_id)
end

function M.can_delete(e,refs,favorites,verified_surplus)
    return verified_surplus==true and e.gear_id and e.is_godroll~=nil and e.perks_readable==true
        and e.primary_trait and type(e.item_level)=="number" and not e.slot and not e.shared
        and not e.locked and not e.is_locked and not e.favorite and not e.penance_required
        and not e.pending and not e.pending_replacement and not e.godroll_protected
        and not e.is_alternative_godroll and not e.is_projected_godroll and not e.donor
        and not e.protection_unknown and not e.identity_conflict31
        and not (refs and refs[e.gear_id]) and not (favorites and favorites[e.gear_id])
end

function M.evaluate31(inventory,target,_,refs,favorites,detailed,ordinary_t4,excluded,cursor)
    local report={rows={},collection={},by_id={},owners={}}
    if not inventory or not inventory.all then return report end
    local function owner(e)
        return e.owner or e.character_id or inventory.profile and (inventory.profile.character_id or inventory.profile.characterId)
    end
    local ids,bad={},{}
    for _,e in ipairs(inventory.all) do
        local id=e.gear_id
        if id and owner(e) then
            local prior=ids[id]
            if prior and (owner(prior)~=owner(e) or prior.primary_trait~=e.primary_trait
                or prior.variant_id~=e.variant_id or prior.is_godroll~=e.is_godroll) then
                bad[owner(e)],bad[owner(prior)]=true,true
            end
            ids[id]=e
        end
    end
    local best,after
    for id,e in pairs(ids) do
        local who=owner(e)
        local g=report.owners[who] or {ordinary={},variants={},keepers={},gods=0,total=0}
        report.owners[who]=g
        if not bad[who] and not e.pending and not e.pending_replacement and not e.identity_conflict31
            and not (excluded and excluded[id]) and e.is_godroll~=nil and e.primary_trait then
            g.total=g.total+1
            if e.is_godroll then
                g.gods=g.gods+1
                local variant=e.variant_id
                if variant and variant~="?" and variant~="" then
                    local set=g.variants[variant] or {}
                    g.variants[variant]=set
                    set[#set+1]=e
                end
            else
                g.ordinary[#g.ordinary+1]=e
            end
        end
    end
    for who,g in pairs(report.owners) do
        local ordinary_keep=math.max(0,3-g.gods)
        g.limit=ordinary_keep
        local function rank(set,limit,variant)
            table.sort(set,M.keeper_priority31)
            for i,e in ipairs(set) do
                local id=e.gear_id
                local surplus=i>limit
                local allowed=surplus and M.can_delete(e,refs,favorites,true)
                local row={gear_id=id,owner=who,type=e.primary_trait,variant_id=e.variant_id,
                    godroll_verdict=e.is_godroll and "GODROLL" or "NON_GODROLL",
                    total_godroll_count=g.gods,current_variant_godroll_count=variant and #set or 0,
                    type_non_godroll_keep_limit=ordinary_keep,keeper_rank=i,keeper=not surplus,
                    surplus_status=surplus and (allowed and "SURPLUS" or "PROTECTED_OVER_QUOTA") or "KEEPER",
                    delete_eligibility=allowed==true}
                report.by_id[id]=row
                if detailed~=false then report.rows[#report.rows+1]=row end
                if not surplus then g.keepers[#g.keepers+1]=e end
                if allowed then
                    if not best or M.keeper_priority31(best,e) then best=e end
                    if cursor and id>cursor and (not after or id<after.gear_id) then after=e end
                end
            end
        end
        rank(g.ordinary,ordinary_keep)
        for variant,set in pairs(g.variants) do rank(set,M.COLLECTION_TARGET,variant) end
        if detailed~=false then
            for variant in pairs(inventory.catalogue or g.variants) do
                local n=#(g.variants[variant] or {})
                report.collection[#report.collection+1]={owner=who,variant=variant,owned_godrolls=n,
                    target=3,missing=math.max(0,3-n),collection_complete=n>=3}
            end
        end
    end
    report.candidate=after or best
    return report
end
function M.cleanup_candidate(inventory,target,wounds,refs,favorites,ordinary_t4,excluded,cursor)
    return M.evaluate31(inventory,target,wounds,refs,favorites,false,ordinary_t4,excluded,cursor).candidate
end
return M
