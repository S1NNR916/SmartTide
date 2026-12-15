-- HOTFIX146: operation-scoped reserve policy; reserves are WALLET FLOORS, never budgets.
-- The existing Reserve124 standard semantics are preserved for legacy call sites.
local Policy = {}
local FLOORS = {
    RESERVE_STANDARD = { credits = 50000, plasteel = 2500, diamantine = 2500 },
    RESERVE_MASTERY_POWER_CAP = { credits = 50000, plasteel = 5000, diamantine = 5000 },
    GODROLL_PURCHASE_EXEMPT = { credits = 0, plasteel = 0, diamantine = 0 },
    ARMOURY_BUY_NATIVE_ONLY = { credits = 0, plasteel = 0, diamantine = 0 },
}
local ORDER = { 'credits', 'plasteel', 'diamantine' }
local function amount(value)
    value = tonumber(value)
    return value and value == value and value ~= math.huge and value ~= -math.huge
        and value >= 0 and value == math.floor(value) and value or nil
end
-- StoreService.combined_wallets uses account rows before character rows.
-- Preserve that native resolution, but never guess between duplicate rows
-- within one scope or accept a sparse/malformed native wallet snapshot.
function Policy.owner_wallet_rows71(account,character,owner)
    if type(owner)~='string' or owner=='' then return nil end
    local out,combined={scope62={},sequence109={} },{}
    for scope_index,rows in ipairs({account or false,character or false}) do
        if type(rows)~='table' then return nil end
        local seen,count={},0
        for k,row in pairs(rows) do
            if type(k)~='number' or k<1 or k~=math.floor(k) or k>#rows
                or type(row)~='table' or type(row.balance)~='table'
                or type(row.balance.type)~='string' then return nil end
            local kind=row.balance.type
            if kind=='credits' or kind=='plasteel' or kind=='diamantine' or kind=='marks' then
                local v=amount(row.balance.amount)
                if seen[kind] or v==nil then return nil end
                seen[kind]=true
                if out[kind]==nil then
                    out[kind]=v;out.scope62[kind]=scope_index==1 and 'account' or owner
                    out.sequence109[kind]=tonumber(row.lastTransactionId)
                end
            end
            count=count+1
        end
        if count~=#rows then return nil end
        for _,row in ipairs(rows) do combined[#combined+1]=row end
    end
    return out,combined
end
local function verified_godroll(purchase)
    if type(purchase) ~= 'table' then return false end
    if purchase.kind == 'godroll' then
        if type(purchase.replacement_target_template)=='string' and purchase.replacement_target_template~=purchase.weapon_template and purchase.projected_target37~=true then return false end
        return (purchase.verdict_status == 'god' and tonumber(purchase.matched_index) == 1
            and (purchase.acquisition_reason == 'missing_mk' or purchase.acquisition_reason == 'smart_replacement'))
            or (purchase.source_strict37==false and purchase.verdict_status=='PROJECTED_TARGET_CANDIDATE'
                and purchase.projected_target37==true and (purchase.acquisition_reason=='missing_mk' or purchase.acquisition_reason=='smart_replacement')
                and type(purchase.replacement_target_template)=='string'
                and purchase.replacement_target_template~=purchase.weapon_template)
    end
    return purchase.kind == 'curio' and purchase.curio_is_godroll == true
        and type(purchase.curio_variant_id) == 'string'
        and purchase.curio_variant_id ~= '' and purchase.curio_variant_id ~= '?'
        and purchase.purchase_approved == true
end
function Policy.is_exempt_purchase(kind, purchase)
    -- The label 'curio' alone is NEVER an exemption.
    if type(kind) ~= 'string' or type(purchase) ~= 'table' or purchase.kind ~= kind then return false end
    return verified_godroll(purchase)
end
function Policy.policy_for_purchase(purchase)
    if type(purchase) ~= 'table' then return nil, 'purchase_unverified' end
    if Policy.is_exempt_purchase(purchase.kind, purchase) then
        return 'GODROLL_PURCHASE_EXEMPT', 'strict_godroll_qualified'
    end
    if purchase.kind=='curio' and purchase.native_buy_qualified36==true then
        return 'ARMOURY_BUY_NATIVE_ONLY','native_revalidated_curio'
    end
    return 'RESERVE_STANDARD', 'ordinary_purchase'
end
function Policy.floor(policy, purchase)
    policy = policy or 'RESERVE_STANDARD'
    if policy == 'GODROLL_PURCHASE_EXEMPT'
        and (type(purchase) ~= 'table' or not Policy.is_exempt_purchase(purchase.kind, purchase)) then
        return nil, 'godroll_exemption_not_verified'
    end
    if policy=='ARMOURY_BUY_NATIVE_ONLY' and (type(purchase)~='table' or purchase.kind~='curio'
        or purchase.native_buy_qualified36~=true) then return nil,'native_purchase_not_verified' end
    local f = FLOORS[policy]
    if not f then return nil, 'unknown_reserve_policy' end
    return { credits = f.credits, plasteel = f.plasteel, diamantine = f.diamantine }
end
function Policy.can_spend_for(wallet, cost, policy, purchase)
    local minimum, why = Policy.floor(policy, purchase)
    if not minimum then return false, why end
    if type(wallet) ~= 'table' or type(cost) ~= 'table' then
        return false, 'wallet_or_cost_unavailable'
    end
    -- A verified zero-cost operation cannot reduce an existing reserve.
    local free=true
    for _,kind in ipairs(ORDER) do
        local required=amount(cost[kind]); if required==nil then return false,kind..'_unverified' end
        if required~=0 then free=false end
    end
    if free then return true,'no_resource_spend' end
    for _, kind in ipairs(ORDER) do
        local available, required = amount(wallet[kind]), amount(cost[kind])
        if available == nil or required == nil then return false, kind .. '_unverified' end
        if available < required then return false, kind .. '_insufficient_funds' end
        if available - required < minimum[kind] then return false, kind .. '_below_reserve' end
    end
    return true, 'reserve_preserved'
end
function Policy.can_spend_single_for(currency, balance, price, policy, purchase)
    local minimum, why = Policy.floor(policy, purchase)
    if not minimum then return false, why end
    local available, required = amount(balance), amount(price)
    if available == nil or required == nil then return false, 'amount_unverified' end
    -- Marks are a distinct store currency with no Ordo/Plasteel/Diamantine
    -- floor. Never silently classify them as Ordo Dockets.
    if minimum[currency] == nil then
        if currency ~= 'marks' then return false, 'unsupported_currency' end
        return available >= required, available >= required and 'marks_affordable' or 'marks_insufficient'
    end
    if required==0 then return true,'no_resource_spend' end
    if available < required then return false, 'insufficient_funds' end
    return available - required >= minimum[currency],
        available - required >= minimum[currency] and 'reserve_preserved' or 'below_reserve'
end
function Policy.can_spend(wallet, cost)
    return Policy.can_spend_for(wallet, cost, 'RESERVE_STANDARD')
end
function Policy.can_spend_single(currency, balance, cost)
    -- Legacy single-currency call sites require an explicitly supported floor.
    if currency ~= 'credits' and currency ~= 'plasteel' and currency ~= 'diamantine' then
        return false, 'unsupported_currency'
    end
    return Policy.can_spend_single_for(currency, balance, cost, 'RESERVE_STANDARD')
end
-- Inspection does not authorize spending. It distinguishes a wallet below
-- the floor (no paid recipe can repair it) from an item-specific shortfall.
function Policy.inspect68(wallet,cost,policy)
    local floor=Policy.floor(policy)
    if not floor or type(wallet)~='table' or type(cost)~='table' then return nil end
    local detail,base_deficit={},false
    for _,kind in ipairs(ORDER) do
        local have,need=amount(wallet[kind]),amount(cost[kind])
        if have==nil or need==nil then return nil end
        detail[kind]={available=have,cost=need,floor=floor[kind],
            reserve_deficit=math.max(0,floor[kind]+need-have),insufficient=math.max(0,need-have)}
        if have<floor[kind] then base_deficit=true end
    end
    return detail,base_deficit
end
Policy.version = 'OFFLINE68_CREDIT_50000_MATERIAL_FLOORS_PRESERVED' 
Policy._test = { verified_godroll = verified_godroll, amount = amount }
return Policy
