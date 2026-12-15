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
    if type(native) ~= "table" then return nil, "sacrifice_settings_not_loaded" end
    -- Darktide client uses: minimumRarity + 1; no guessing when absent.
    local backend_min = integer(native.minimumRarity, 0)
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

-- Mirrors the recipe scaling in scripts/settings/item/crafting_settings.lua.
-- When item level is not visible BEFORE Brunt purchase, quote at the more
-- expensive endpoint of the live item-level span (conservative upper bound).
function Economy.rarity_path_cost(weapon_costs, from_rarity, to_rarity, base_level)
    local from, target = integer(from_rarity, 0), integer(to_rarity, 0)
    if not from or not target or target > 6 then return nil, "invalid_rarity_range" end
    if from >= target then return Economy.zero_cost(), "no_upgrade" end
    if type(weapon_costs) ~= "table" then return nil, "weapon_costs_unavailable" end
    local upgrade = weapon_costs.rarityUpgrade
    local starts = upgrade and upgrade.startCost
    local span, costspan = weapon_costs.baseItemLevelSpan, weapon_costs.costScalingSpan
    if type(starts) ~= "table" or type(span) ~= "table" or type(costspan) ~= "table" then
        return nil, "native_cost_scaling_unavailable"
    end
    local scale = number(span.scale == nil and 1 or span.scale, 0.000001)
    if not scale then return nil, "invalid_native_scale" end
    local min_level = number(span.minInt or span.min, 0)
    local max_level = number(span.maxInt or span.max, 0)
    local min_cost = number(costspan.minInt or costspan.min, 0)
    local max_cost = number(costspan.maxInt or costspan.max, 0)
    if not min_level or not max_level or max_level <= min_level or not min_cost or not max_cost then
        return nil, "invalid_native_spans"
    end
    local approximate = base_level == nil
    local item_level = number(base_level, 0)
    if not approximate and not item_level then return nil, "invalid_base_item_level" end
    local scaled_level = approximate and (max_cost >= min_cost and max_level or min_level) or (item_level * scale)
    -- The native recipe uses math.remap without clamping.  Fail closed if an
    -- advertised item lies outside the native span (instead of inventing costs).
    if scaled_level < min_level or scaled_level > max_level then
        return nil, "base_item_level_outside_native_span"
    end
    local ratio = (scaled_level - min_level) / (max_level - min_level)
    local factor = (min_cost + (max_cost - min_cost) * ratio) / scale
    local total = Economy.zero_cost()
    for rarity = from, target - 1 do
        local lines = starts[tostring(rarity)] or starts[rarity]
        if type(lines) ~= "table" then return nil, "rarity_recipe_missing_" .. tostring(rarity) end
        local cost, reason = Economy.zero_cost(), nil
        for _, line in ipairs(lines) do
            if type(line) ~= "table" or cost[line.type] == nil then return nil, "unknown_recipe_currency" end
            local amount = number(line.amount, 0)
            if not amount then return nil, "invalid_recipe_amount" end
            cost[line.type] = cost[line.type] + math.floor(amount * factor + 0.5)
        end
        total, reason = Economy.add_cost(total, cost)
        if not total then return nil, reason or "cost_overflow" end
    end
    return total, approximate and "native_level_upper_bound" or "native_level_exact"
end

function Economy.currency_weighted_score(xp, cost, wallet, reserve)
    local gain = number(xp, 0.000001)
    if not gain or type(wallet) ~= "table" or type(reserve) ~= "table" or type(cost) ~= "table" then
        return nil, "score_inputs_missing"
    end
    local spent_fraction = 0
    for _, key in ipairs(CURRENCIES) do
        local balance = number(wallet[key], 0)
        local floor = number(reserve[key], 0)
        local price = integer(cost[key], 0)
        if not balance or not floor or not price then return nil, "wallet_or_cost_unverified_" .. key end
        local spendable = balance - floor
        if price > spendable or spendable < 0 then return nil, "reserve_protected_" .. key end
        if price > 0 then spent_fraction = spent_fraction + price / math.max(1, spendable) end
    end
    -- The three currencies have no official common exchange rate.  Minimize
    -- the fractional drawdown of spendable resources per useful Mastery XP.
    return gain / math.max(spent_fraction, 0.000000001), nil
end

function Economy.choose_offer(offers, pattern, rules, wallet, reserve, weapon_costs, missing_xp)
    local best, rejected = nil, {}
    local xp_needed = missing_xp == nil and math.huge or math.max(0, missing_xp)
    for _, offer in ipairs(offers or {}) do
        if offer and offer.parent_pattern == pattern and offer.price_type == "credits"
           and offer.offer_id ~= nil and offer.slot_type ~= nil then
            local price = integer(offer.price_amount, 1)
            if price then
                -- Brunt's live random-item offers are Profane (rarity=1).
                -- Treat missing rarity as a conservative planning assumption;
                -- the purchased item MUST be re-verified before each POST.
                local rarity = integer(offer.rarity, 1) or 1
                local materials, detail = Economy.rarity_path_cost(weapon_costs, rarity, rules.min_rarity, offer.base_item_level)
                if materials then
                    local cost = Economy.add_cost(materials, {credits=price,plasteel=0,diamantine=0})
                    local estimate = number(offer.expertise_level, 0) or rules.min_expertise
                    local xp = Economy.estimate_xp(rules, estimate, true)
                    local useful = xp and math.min(xp, xp_needed) or nil
                    local score, reason = Economy.currency_weighted_score(useful, cost, wallet, reserve)
                    if score then
                        local plan = { offer = offer, cost=cost, score=score, expected_xp=xp,
                            effective_xp=useful, estimate=detail, conservative_expertise=offer.expertise_level==nil }
                        if not best or score > best.score + 0.000001
                           or (math.abs(score - best.score) < 0.000001 and cost.credits < best.cost.credits)
                           or (math.abs(score - best.score) < 0.000001 and cost.credits == best.cost.credits
                                and tostring(offer.offer_id) < tostring(best.offer.offer_id)) then
                            best = plan
                        end
                    else
                        rejected[#rejected+1] = reason
                    end
                else
                    rejected[#rejected+1] = detail
                end
            end
        end
    end
    if not best then return nil, rejected[1] or "no_verified_affordable_offer" end
    return best
end

-- Select only the most effective already-purchased fodder; purchasing costs
-- are sunk, so only remaining upgrades count towards the score.
function Economy.rank_fodder(items, rules, wallet, reserve, weapon_costs, remaining_xp, target_pattern)
    local eligible = {}
    for _, item in ipairs(items or {}) do
        if type(item) == "table" and item.parent_pattern == target_pattern
           and item.available == true and item.favorited ~= true and item.equipped ~= true then
            local rarity = integer(item.rarity, 0)
            local expertise = number(item.expertise_level, 0)
            if rarity and expertise then
                local xp = Economy.estimate_xp(rules, expertise, true)
                local cost = Economy.rarity_path_cost(weapon_costs, rarity, rules.min_rarity, item.base_item_level)
                if xp and cost then
                    local useful = remaining_xp and math.min(xp, remaining_xp) or xp
                    local score = Economy.currency_weighted_score(useful, cost, wallet, reserve)
                    if score then
                        eligible[#eligible+1] = { item=item, xp=xp, cost=cost, score=score,
                            waste=remaining_xp and math.max(0,xp-remaining_xp) or 0 }
                    end
                end
            end
        end
    end
    table.sort(eligible, function (a,b)
        if a.score ~= b.score then return a.score > b.score end
        if a.waste ~= b.waste then return a.waste < b.waste end
        if a.xp ~= b.xp then return a.xp > b.xp end
        return tostring(a.item.gear_id) < tostring(b.item.gear_id)
    end)
    return eligible
end


-- HOTFIX146 MASTERY-LAST: compare true current offers without constructing a
-- fake common currency. The legacy choose_offer API remains unchanged for
-- old call sites/tests; the FINAL_MASTERY path uses quote_sources below.
function Economy.cost_per_1000_useful_xp(cost, useful_xp)
    local useful=number(useful_xp,0.000001)
    if not useful or type(cost)~='table' then return nil,'useful_xp_unverified' end
    local per={}
    for _,kind in ipairs(CURRENCIES) do
        local value=integer(cost[kind],0)
        if not value then return nil,'unverified_cost_'..kind end
        per[kind]=1000*value/useful
    end
    return per
end

function Economy.pareto_better(left,right)
    if type(left)~='table' or type(right)~='table' then return false end
    local l=left.cost_per_1000 or left
    local r=right.cost_per_1000 or right
    local strict=false
    for _,kind in ipairs(CURRENCIES) do
        local a,b=number(l[kind],0),number(r[kind],0)
        if not a or not b or a>b+0.0000001 then return false end
        if a<b-0.0000001 then strict=true end
    end
    return strict
end

-- source.kind: 'hourly' is the PERSONAL credits catalogue; 'brunt' is the
-- PUBLIC credits goods catalogue. They are never conflated. Native rotation
-- expiry is server milliseconds, not a local OS / render clock estimate.
function Economy.quote_sources(sources,pattern,rules,wallet,reserve,weapon_costs,missing_xp,now_ms)
    local wanted=number(missing_xp,0.000001)
    if not wanted or type(rules)~='table' then return {},{'native_mastery_target_unavailable'} end
    local verified,reasons={},{}
    for _,source in ipairs(sources or {}) do
        local kind=type(source)=='table' and source.kind or nil
        local catalogue=type(source)=='table' and source.store or nil
        if kind=='hourly' or kind=='brunt' then
            if type(catalogue)~='table' or catalogue.available~=true then
                reasons[#reasons+1]=kind..'_catalogue_unavailable'
            else
                local expiry=number(catalogue.current_rotation_end,1)
                local now=number(now_ms,1)
                -- Brunt (`get_credits_goods_store`) is a public goods catalogue,
                -- not the hourly `get_credits_store`. A missing rotation clock
                -- is valid for Brunt ONLY; the native offer must be requoted
                -- immediately before purchase. Never invent a clock.
                local valid_expiry=now and (kind=='brunt' and (not expiry or expiry>now+5000)
                    or kind=='hourly' and expiry and expiry>now+5000)
                if not valid_expiry then
                    reasons[#reasons+1]=kind..'_native_rotation_expiry_unknown_or_near'
                else
                    for _,offer in ipairs(catalogue.offers or {}) do
                        if type(offer)=='table' and offer.parent_pattern==pattern
                            and offer.price_type=='credits' and offer.offer_id~=nil
                            and type(offer.slot_type)=='string'
                            and (source.progression60~=true or offer.ordinary_verified60==true and type(offer.native_identity64)=='table'
                                and offer.native_identity64.owner==source.owner60
                                and (not offer.native_identity64.valid_from or now>offer.native_identity64.valid_from)
                                and (not offer.native_identity64.valid_to or offer.native_identity64.valid_to>now+5000)) then
                            local price=integer(offer.price_amount,1)
                            local rarity=integer(offer.rarity,1)
                            local power=number(offer.expertise_level,0)
                            -- Brunt may offer an unknown, random Power and
                            -- rarity. Such a quote is diagnostic, NOT purchase
                            -- authorization. The actual item must be read back.
                            if not price then
                                reasons[#reasons+1]=kind..'_price_unknown'
                            elseif not rarity or not power then
                                reasons[#reasons+1]=kind..'_random_power_or_rarity_unverified'
                            else
                                local prepared,detail=Economy.rarity_path_cost(
                                    weapon_costs,rarity,rules.min_rarity,offer.base_item_level)
                                if not prepared then
                                    reasons[#reasons+1]=kind..'_'..tostring(detail)
                                else
                                    local cost=Economy.add_cost(prepared,
                                        {credits=price,plasteel=0,diamantine=0})
                                    local xp=Economy.estimate_xp(rules,power,true)
                                    local useful=xp and math.min(xp,wanted) or nil
                                    local per=Economy.cost_per_1000_useful_xp(cost,useful)
                                    local score,score_reason=Economy.currency_weighted_score(useful,cost,wallet,reserve)
                                    if score and per then
                                        verified[#verified+1]={offer=offer,source_kind=kind,
                                            source_expiry_ms=expiry,source_confidence=kind=='brunt' and not expiry
                                                and 'NATIVE_GOODS_REQUOTE_REQUIRED' or 'NATIVE_PREVIEW_EXACT',
                                            expected_xp=xp,effective_xp=useful,score=score,
                                            cost=cost,cost_per_1000=per,estimate=detail,
                                            stage=source.stage,owner60=source.owner60,
                                            economic_verified=true}
                                    else
                                        reasons[#reasons+1]=kind..'_'..tostring(score_reason or 'native_mastery_data_unknown')
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(verified,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if a.cost.credits~=b.cost.credits then return a.cost.credits<b.cost.credits end
        if a.source_kind~=b.source_kind then return a.source_kind=='hourly' end
        return tostring(a.offer.offer_id)<tostring(b.offer.offer_id)
    end)
    return verified,reasons
end

-- OFFLINE59: a current verified milestone quote is sufficient. Historical
-- observations remain telemetry; no price-history authorization veto.
function Economy.decide_patience(verified,previous,policy)
    local needed=type(policy)=='table' and number(policy.required_xp,0.000001)
    if not needed or type(verified)~='table' then return nil,'NATIVE_MASTERY_TARGET_UNAVAILABLE' end
    local currencies={'credits','marks','plasteel','diamantine'}
    local limit=2048
    local function zero()return {credits=0,marks=0,plasteel=0,diamantine=0} end
    local function fresh()return {xp=0,cost=zero(),count=0,key='',spends={},floors={},conflicts={}} end
    local function copy(value)local out={};for k,v in pairs(value) do out[k]=v end;return out end
    local states={fresh()}
    local groups,keys,truncated={},{},false
    local budgets={}
    for owner,wallet in pairs(policy.owner_wallets62 or {}) do
        if type(wallet)=='table' and type(wallet.scope62)=='table' then
            for _,k in ipairs(currencies) do
                local v=integer(wallet[k],0);local scope=wallet.scope62[k]
                local floor=k=='marks' and 0 or policy.reserve and integer(policy.reserve[k],0)
                if v and floor and type(scope)=='string' then
                    local key=scope..':'..k
                    budgets[key]=budgets[key] and math.min(budgets[key],v) or v
                end
            end
        end
    end
    local function less(a,b)
        local ac,bc=a.xp>=needed,b.xp>=needed
        if ac~=bc then return ac end
        -- Partial coverage is not a complete milestone cost. Prefer the larger
        -- verified useful contribution before comparing its actual cash costs.
        if not ac and a.xp~=b.xp then return a.xp>b.xp end
        -- The lexicographic choice respects Pareto dominance; Marks are a
        -- separate currency dimension, never added or converted to Dockets.
        for _,k in ipairs(currencies) do if a.cost[k]~=b.cost[k] then return a.cost[k]<b.cost[k] end end
        local aw,bw=math.max(0,a.xp-needed),math.max(0,b.xp-needed)
        if aw~=bw then return aw<bw end
        if a.count~=b.count then return a.count<b.count end
        return a.key<b.key
    end
    for _,q in ipairs(verified) do
        local xp=number(q.expected_xp,0.000001)
        if q.economic_verified==true and xp and q.offer and q.offer.offer_id~=nil then
            local key=tostring(q.owner60 or '')..':'..tostring(q.source_kind)..':'..tostring(q.offer.offer_id)
            if not groups[key] then groups[key]={};keys[#keys+1]=key end
            groups[key][#groups[key]+1]=q
        end
    end
    table.sort(keys)
    local function extend(row,q,key)
        local xp=number(q.expected_xp,0.000001)
        if row.xp>=needed or type(q.cost)~='table' or not xp then return nil end
        local conflicts=copy(row.conflicts)
        for _,id in ipairs(q.conflicts62 or {}) do
            if conflicts[id] then return nil end
            conflicts[id]=true
        end
        local cost,spends,floors=zero(),copy(row.spends),copy(row.floors)
        local wallet=policy.wallet
        if policy.owner_wallets62 then wallet=policy.owner_wallets62[q.owner60] end
        local amounts,free={},true
        for _,k in ipairs(currencies) do
            local amount=integer(q.cost[k]==nil and k=='marks' and 0 or q.cost[k],0)
            if not amount then return nil end
            amounts[k]=amount;cost[k]=row.cost[k]+amount
            if amount~=0 then free=false end
        end
        -- An approved tier-three purchase with an exact zero preparation
        -- quote has no crafting reserve. The global scan and purchase owner
        -- have already qualified the native offer and its separate wallet.
        if policy.owner_wallets62 and not free and type(wallet)~='table' then return nil end
        local prep=type(q.quote)=='table' and q.quote.cost
        local purchase_only=q.source_kind=='godroll62' and type(prep)=='table'
            and prep.credits==0 and prep.plasteel==0 and prep.diamantine==0
            and (q.currency=='credits' or q.currency=='marks')
            and integer(q.price,0)==amounts[q.currency]
            and amounts.plasteel==0 and amounts.diamantine==0
            and amounts[q.currency=='credits' and 'marks' or 'credits']==0
        local reserve_required=not free and not purchase_only
        for _,k in ipairs(currencies) do
            local floor=k=='marks' and 0 or policy.reserve and integer(policy.reserve[k],0)
            local amount=amounts[k]
            if policy.owner_wallets62 then
                local scope=type(wallet)=='table' and type(wallet.scope62)=='table' and wallet.scope62[k]
                -- Zero-cost routes need no budget and cannot reduce any
                -- reserve already bound by another selected operation.
                if amount>0 or reserve_required and k~='marks' then
                    local budget_key=type(scope)=='string' and (scope..':'..k) or nil
                    local available=budget_key and budgets[budget_key]
                    if available==nil or floor==nil then return nil end
                    local used=(spends[budget_key] or 0)+amount
                    local required=math.max(floors[budget_key] or 0,reserve_required and floor or 0)
                    if used>available-required then return nil end
                    spends[budget_key]=used;floors[budget_key]=required
                end
            elseif policy.wallet then
                local required=math.max(floors[k] or 0,reserve_required and (floor or math.huge) or 0)
                if amount>0 or reserve_required and k~='marks' then
                    local balance=integer(policy.wallet[k],0)
                    if not balance or cost[k]>balance-required then return nil end
                    floors[k]=required
                end
            end
        end
        return {xp=row.xp+xp,cost=cost,count=row.count+1,first=row.first or q,
            key=row.key..'|'..key..':'..tostring(q.ordinary or '')..':'..(type(q.route_key78)=='string' and q.route_key78 or ''),
            spends=spends,floors=floors,conflicts=conflicts}
    end
    for _,key in ipairs(keys) do
        local n=#states
        -- All alternatives for one physical offer draw only from the prior
        -- states. No repeat purchase or duplicate old-item/Mk consumption.
        for i=1,n do
            for _,q in ipairs(groups[key]) do
                local row=extend(states[i],q,key)
                if row then states[#states+1]=row end
            end
        end
        if #states>limit then
            truncated=true;table.sort(states,less)
            for i=#states,limit,-1 do states[i]=nil end
            states[limit]=fresh()
        end
    end
    local best
    for _,row in ipairs(states) do if row.first and (not best or less(row,best)) then best=row end end
    if not best then return nil,'NO_AFFORDABLE_VERIFIED_OFFER60' end
    local chosen=copy(best.first)
    chosen.milestone_cost60={credits=best.cost.credits,marks=best.cost.marks,plasteel=best.cost.plasteel,diamantine=best.cost.diamantine,
        waste=math.max(0,best.xp-needed),count=best.count}
    chosen.plan_complete60=best.xp>=needed
    chosen.search_truncated60=truncated
    chosen.plan_xp60=best.xp
    chosen.net_cost_known62=false
    return chosen,chosen.plan_complete60 and 'BOUNDED_SEPARATE_CURRENCY_MILESTONE62' or 'CURRENT_PARTIAL_MILESTONE62'
end

function Economy.new_observation(verified,pattern,character_id,stage)
    local best=verified and verified[1]
    if type(best)~='table' or best.economic_verified~=true then return nil end
    return {native_verified=true,pattern=pattern,character_id=character_id,
        stage=stage,source_kind=best.source_kind,
        cost_per_1000=best.cost_per_1000,
        effective_xp=best.effective_xp,expected_xp=best.expected_xp,
        source_expiry_ms=best.source_expiry_ms}
end

return Economy
