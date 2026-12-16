-- 4.5.48: explicit native catalogues, never mystery purchases or inferred currencies.
local M={mark_catalogues={'public_filtered','personal'}}
function M.kind(route)
    if type(route)=='table' then route=route.store_kind end
    if route==nil or route=='credit' then return 'credit' end
    if route=='credit_goods' then return route end
    if route=='mark' then return 'mark' end
    return nil
end
function M.catalogue(route)
    local kind=M.kind(route)
    if kind=='credit' then return 'personal' end
    if kind=='credit_goods' then return 'public' end
    local name=type(route)=='table' and route.store_catalogue or nil
    if kind=='mark' and (name=='personal' or name=='public_filtered') then return name end
end
function M.enabled(mod)
    return mod ~= nil and mod:get('automatic_melk_buy_level30_enabled') ~= false
end
-- Native profile level only: prestige, displayed True Level and item level
-- must never qualify a character whose actual level is missing/below 30.
function M.level_allowed(profile)
    if type(profile) ~= 'table' then return false end
    local level = tonumber(profile.current_level)
    return level ~= nil and level == level and level < math.huge and level >= 30
end
function M.allowed(mod, profile)
    return M.enabled(mod) and M.level_allowed(profile)
end
function M.apply(candidate,route,enabled)
    if type(candidate)~='table' then return nil end
    local kind=M.kind(route)
    if kind=='credit' or kind=='credit_goods' then
        if candidate.currency=='credits' then return candidate end
        return nil
    end
    if kind~='mark' or not enabled or not M.catalogue(route) or not M.level_allowed(candidate.profile) then return nil end
    if candidate.currency~='marks' then return nil end
    if candidate.kind~='godroll' and candidate.kind~='curio' then return nil end
    if candidate.kind=='curio' and candidate.primary_trait=='gadget_innate_max_wounds_increase' then return nil end
    local offer=candidate.offer
    if not offer or not offer.sku or offer.sku.category~='item_instance' then return nil end
    local price=tonumber(candidate.price)
    if not price or price~=price or price<0 or price==math.huge then return nil end
    candidate.store_kind='mark';candidate.store_catalogue=route.store_catalogue
    candidate.store_label='Sire Melk'
    return candidate
end
-- The durable ledger deliberately folds Melk's two native catalogues into
-- one receipt namespace. Actual selected offers retain the exact dispatch
-- catalogue; only an already settled receipt uses this alias comparison.
function M.receipt_matches75(receipt,store,catalogue)
    if type(receipt)~='table' then return false end
    if store==nil or store=='credit' then
        return (catalogue==nil or catalogue=='personal') and receipt.store=='credit' and receipt.store_catalogue=='personal'
    end
    return store=='mark' and (catalogue=='personal' or catalogue=='public_filtered')
        and receipt.store=='mark' and receipt.store_catalogue=='mark_aliases'
end
function M.key(candidate)
    -- Same offer in Melk's two catalogues is one purchase; Armoury cannot collide.
    local store=candidate.store_kind=='mark' and 'mark:' or candidate.store_kind=='credit_goods' and 'goods:' or ''
    return tostring(candidate.character_id or '?')..':'..store..tostring(candidate.offer_id or '?')
end
return M
