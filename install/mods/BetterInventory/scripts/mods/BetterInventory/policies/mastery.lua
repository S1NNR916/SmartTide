-- HOTFIX123: pure, read-only Mastery economy.  No backend POST or item mutation.
-- Decisions use the live /data/crafting/settings/mastery policy and native
-- crafting-cost tables, not a hard-coded rarity or a fixed currency exchange rate.
local Economy = {}
local CURRENCIES = { "credits", "plasteel", "diamantine" }

local function integer(v, minimum)
    local n = tonumber(v)
    if not n or n ~= n or n == math.huge or n == -math.huge or n ~= math.floor(n) or n < (minimum or 0) then
        return nil
    end
    return n
end

local function number(v, minimum)
    local n = tonumber(v)
    if not n or n ~= n or n == math.huge or n == -math.huge or n < (minimum or 0) then return nil end
    return n
end

function Economy.rules(native, multiplier)
    if type(native) ~= "table" or not next(native) then return nil, "sacrifice_settings_not_loaded" end
    -- The barter view defaults to the first tier when a loaded configuration omits minimumRarity.
    local backend_min = integer(native.minimumRarity==nil and 0 or native.minimumRarity, 0)
    local exp_multiplier = number(multiplier, 0.000001)
    if not backend_min or backend_min > 5 then return nil, "minimumRarity_unverified" end
    if not exp_multiplier then return nil, "expertise_multiplier_unverified" end
    local min_exp = number(native.minimumExpertiseLevel == nil and 0 or native.minimumExpertiseLevel, 0)
    local base = number(native.baseReward == nil and 25 or native.baseReward, 0)
    local each = number(native.masteryXpPerExpertiseLevel == nil and 30 or native.masteryXpPerExpertiseLevel, 0)
    local same = number(native.sacrifice_muiltiplier or native.sacrifice_multiplier or 6, 0.000001)
    if not min_exp or not base or not each or not same then return nil, "mastery_xp_parameters_invalid" end
    return { min_rarity = backend_min + 1, min_expertise = min_exp,
        base_reward = base, xp_per_expertise_level = each,
        same_family_multiplier = same, expertise_multiplier = exp_multiplier }
end

function Economy.estimate_xp(rules, expertise_level, same_family)
    if type(rules) ~= "table" then return nil, "rules_unavailable" end
    local expertise = number(expertise_level, 0)
    if not expertise then return nil, "expertise_unavailable" end
    if expertise < rules.min_expertise then return nil, "expertise_below_native_minimum" end
    local multiplier = same_family and rules.same_family_multiplier or 1
    local xp = (rules.base_reward + ((expertise - rules.min_expertise) / rules.expertise_multiplier + 1) * rules.xp_per_expertise_level) * multiplier
    return number(xp, 0.000001), nil
end

function Economy.remaining_xp(mastery, target_level)
    if type(mastery) ~= "table" or type(mastery.milestones) ~= "table" then return nil end
    local current = number(mastery.current_xp, 0)
    if not current then return nil end
    for index, milestone in ipairs(mastery.milestones) do
        if (number(milestone.level, 0) or index) == target_level then
            local cap = number(milestone.xpLimit or milestone.xp_limit, 0)
            if cap then return math.max(0, cap - current) end
        end
    end
    return nil
end

function Economy.zero_cost()
    return { credits = 0, plasteel = 0, diamantine = 0 }
end

function Economy.add_cost(total, cost)
    if type(total) ~= "table" or type(cost) ~= "table" then return nil end
    local result = Economy.zero_cost()
    for _, key in ipairs(CURRENCIES) do
        local left, right = integer(total[key], 0), integer(cost[key], 0)
        if not left or not right then return nil end
        result[key] = left + right
    end
    return result
end

function Economy.normalize_cost_lines(lines)
    if type(lines) ~= "table" then return nil, "cost_lines_unavailable" end
    local total = Economy.zero_cost()
    for _, line in ipairs(lines) do
        if type(line) ~= "table" or total[line.type] == nil then return nil, "unexpected_currency" end
        local amount = integer(line.amount, 0)
        if not amount then return nil, "invalid_amount" end
        total[line.type] = total[line.type] + amount
    end
    return total
end

function Economy.track_for(e,tracks,rules,needs)
    local best,complete=nil,true
    for pattern,m in pairs(tracks or {}) do
        local maximum=tonumber(m.mastery_max_level) or (m.milestones and #m.milestones)
        local remaining=maximum and Economy.remaining_xp(m,maximum)
        if m.mastery_id==pattern and remaining and tonumber(m.mastery_level) and m.mastery_level<maximum and remaining>0 then
            complete=false
            local same=pattern==e.pattern
            local xp=rules and Economy.estimate_xp(rules,e.power,same)
            if xp and xp>0 then
                local need=needs[pattern]
                local useful=math.min(remaining,xp,need and need.missing_xp or remaining)
                local priority=need and 2 or 1
                local row={track=pattern,xp=xp,useful=useful,remaining=remaining,priority=priority,same=same}
                if not best or priority>best.priority or priority==best.priority and (useful>best.useful
                    or useful==best.useful and same and not best.same) then best=row end
            end
        elseif not remaining or m.mastery_id~=pattern then complete=false end
    end
    return best,complete and tracks and next(tracks)~=nil
end

function Economy.paid_offer(c,need,rules,wallet,reserve,cap_cost,preparation,compare,priority)
    if not need or not cap_cost or not rules or not c.ordinary or c.currency~="credits"
        or not c.price or c.price<=0 or c.pattern~=need.pattern or c.store_kind=="mark"
        or not (c.rarity==2 or c.rarity==1 and rules.min_rarity==2 and c.store_kind=="credit_goods")
        or rules.min_rarity>2 or c.item.no_crafting then return end
    local xp=Economy.estimate_xp(rules,c.item_level,true)
    if not xp or not need.missing_xp or need.missing_xp<=0 then return end
    if c.rarity<rules.min_rarity and not preparation then return end
    local cost=Economy.add_cost(preparation or Economy.zero_cost(),{credits=c.price,plasteel=0,diamantine=0})
    if not cost then return end
    local useful=math.min(xp,need.missing_xp)
    local unit={}
    for k,v in pairs(cost) do unit[k]=v/useful end
    local total=Economy.add_cost(cost,cap_cost)
    if not total or not reserve.can_spend_for(wallet,total,"RESERVE_MASTERY_POWER_CAP") then return end
    c.useful=useful
    c.unit=unit
    c.cost=total
    c.track=need.pattern
    c.xp_before=need.current_xp
    c.next_cap=need.next_cap
    c.empower_owner=need.entry.owner
    c.target_id=need.entry.gear_id
    c.kind="fodder"
    return c
end
return Economy
