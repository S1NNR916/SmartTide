-- BetterInventory 4.5.7 smart GodRoll replacement policy.
-- Read-only decision helper. Crafting prices are quoted from the live game at
-- runtime; no material/currency price table is hardcoded here.
local Policy = {}

local Items = require("scripts/utilities/items")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local Mastery = require("scripts/utilities/mastery")

local MAX_POWER = 500
local MIN_POWER_GAIN = 10
local mastery_complete_by_pattern = {}
local PREFERRED_NET_MATERIAL_SAVINGS_FRACTION = 0.15
local MIN_NET_MATERIAL_SAVINGS_FRACTION = 0.13

local function round(value)
	return math.floor((tonumber(value) or 0) + 0.5)
end

-- HOTFIX107. Mastery belongs to the weapon pattern, not the displayed Mk.
-- The scan sets a fresh snapshot from the native, read-only get_all_masteries API.
-- Unknown state deliberately blocks replacement purchases but not first-Mk buys.
local function set_masteries_by_pattern(all_masteries,current)
    mastery_complete_by_pattern = {}
    for _, data in pairs(type(all_masteries) == "table" and all_masteries or {}) do
        if type(data) == "table" and type(data.mastery_id) == "string" then
            local max_ok, maximum = false, nil
            if type(Mastery.get_mastery_max_level) == "function" then
                max_ok, maximum = pcall(Mastery.get_mastery_max_level, data)
            end
            maximum = max_ok and tonumber(maximum) or 0
            local level = tonumber(data.mastery_level)
            if level and maximum and maximum > 0 then
                if level<maximum then
                    mastery_complete_by_pattern[data.mastery_id]=false
                else
                    local cap_ok,cap=pcall(Mastery.get_current_expertise_cap,data)
                    local rewards_ok,rewards=pcall(Mastery.get_unclaimed_rewards,data)
                    if data.claimed_level==maximum-1 and cap_ok and cap==MAX_POWER
                        and rewards_ok and type(rewards)=='table' and next(rewards)==nil then
                        mastery_complete_by_pattern[data.mastery_id]=true
                    end
                end
            end
        end
    end
    -- io_dofile evaluates modules independently. Share only an ephemeral,
    -- account-scoped read-only Mastery snapshot between Store and Lifecycle.
    local ok, mod = pcall(get_mod, "BetterInventory")
    if ok and type(mod) == "table" then
        local account_id
        local save = Managers and Managers.save
        if save and type(save.save_data_account_id) == "function" then
            local account_ok, value = pcall(save.save_data_account_id, save)
            account_id = account_ok and value ~= nil and tostring(value) or nil
        end
        mod._hf107_weapon_masteries = { account_id = account_id,
            revision100=mod._bi_economic_revision53 or 0, by_pattern = mastery_complete_by_pattern,
            witness101=all_masteries,current101=current }
    end
end

local function replacement_min_gain(old_power, complete)
    local power = tonumber(old_power)
    if not power or power < 0 or complete == nil then return nil end
    if complete == false then return 10 end
    if power < 200 then return 30 end
    if power < 300 then return 20 end
    return 10
end

local function mastery_complete_for_item(item)
    local pattern = type(item) == "table" and item.parent_pattern or nil
    if type(pattern) ~= "string" or pattern == "" then return nil end
    local shared = nil
    if type(get_mod) == "function" then
        local ok, mod = pcall(get_mod, "BetterInventory")
        if ok and type(mod) == "table" then
            shared = mod._hf107_weapon_masteries
            if type(shared)=='table' and (shared.revision100~=(mod._bi_economic_revision53 or 0)
                or type(shared.current101)~='function' or not shared.current101(shared.witness101)) then return nil end
        end
    end
    if type(shared) == "table" then
        local save = Managers and Managers.save
        if save and type(save.save_data_account_id) == "function" then
            local ok, account = pcall(save.save_data_account_id, save)
            if not ok or account == nil or shared.account_id == nil
                or shared.account_id ~= tostring(account) then return nil end
        end
        if type(shared.by_pattern) == "table" then
            return shared.by_pattern[pattern]
        end
        return nil
    end
    return mastery_complete_by_pattern[pattern]
end

local function item_level(item)
	if not item or type(Items.expertise_level) ~= "function" then
		return 0
	end

	local ok, value = pcall(Items.expertise_level, item, true)
	value = ok and tonumber(value) or nil

	return value and math.max(0, math.floor(value + 0.5)) or 0
end

local function weapon_cost_table()
	local managers = rawget(_G, "Managers")
	local backend = managers and managers.backend
	local interfaces = backend and backend.interfaces
	local crafting = interfaces and interfaces.crafting

	if not crafting or type(crafting.crafting_costs) ~= "function" then
		return nil
	end

	local ok, costs = pcall(crafting.crafting_costs, crafting)

	return ok and type(costs) == "table" and type(costs.weapon) == "table" and costs.weapon or nil
end

local function add_costs(total, costs, multiplier)
	if type(costs) ~= "table" then
		return
	end

	local factor = tonumber(multiplier) or 1
	local has_named_totals = costs.credits ~= nil or costs.plasteel ~= nil or costs.diamantine ~= nil

	if has_named_totals then
		for _, kind in ipairs({ "credits", "plasteel", "diamantine" }) do
			if costs[kind] ~= nil then
				total[kind] = (total[kind] or 0) + (tonumber(costs[kind]) or 0) * factor
			end
		end
		return
	end

	for _, cost in ipairs(costs) do
		local kind = cost and cost.type
		if kind then
			total[kind] = (total[kind] or 0) + (tonumber(cost.amount) or 0) * factor
		end
	end
end

local function normalized_costs(total)
	return {
		credits = round(total and total.credits),
		plasteel = round(total and total.plasteel),
		diamantine = round(total and total.diamantine),
	}
end

-- Kept as a compatibility/fallback helper for callers that only have the raw
-- backend table. IMPORTANT: the scale input is internal baseItemLevel, not the
-- displayed 100..500 Power value.
local function scaled_operation_costs(weapon_costs, operation, key, base_item_level)
	local operation_costs = type(weapon_costs) == "table" and weapon_costs[operation]
	local start_costs = type(operation_costs) == "table" and operation_costs.startCost
	local costs = type(start_costs) == "table" and start_costs[tostring(key)] or nil

	if type(costs) ~= "table" then
		return nil
	end

	local item_level_span = weapon_costs.baseItemLevelSpan or {}
	local scaling_span = weapon_costs.costScalingSpan or {}
	local scale = tonumber(item_level_span.scale) or 1
	local source_min = tonumber(item_level_span.minInt or item_level_span.min) or scale
	local source_max = tonumber(item_level_span.maxInt or item_level_span.max) or 380 * scale
	local target_min = tonumber(scaling_span.minInt or scaling_span.min) or scale
	local target_max = tonumber(scaling_span.maxInt or scaling_span.max) or scale
	local scaled_level = (tonumber(base_item_level) or source_max / scale) * scale
	local clamped = math.max(source_min, math.min(source_max, scaled_level))
	local ratio = source_max ~= source_min and (clamped - source_min) / (source_max - source_min) or 0
	local multiplier = (target_min + (target_max - target_min) * ratio) / scale
	local out = {}

	for _, cost in ipairs(costs) do
		out[#out + 1] = {
			type = cost.type,
			amount = round((tonumber(cost.amount) or 0) * multiplier),
		}
	end

	return out
end

local function proxy_item(item, overrides)
	local proxy = {}
	for key, value in pairs(type(overrides) == "table" and overrides or {}) do
		proxy[key] = value
	end
	return setmetatable(proxy, { __index = item })
end

local function live_recipe_cost(recipe_name, item, tier)
	local recipes = CraftingSettings and CraftingSettings.recipes
	local recipe = recipes and recipes[recipe_name]
	if not recipe or type(recipe.get_costs) ~= "function" or type(item) ~= "table" then
		return nil
	end
	local ingredients = { item = item }
	if tier ~= nil then
		ingredients.tiers = { tier }
	end
	local ok, costs = pcall(recipe.get_costs, ingredients)
	return ok and type(costs) == "table" and costs or nil
end

-- NEXT55: matches native crafting_mechanicus_settings.upgrade_expertise.get_costs.
-- Displayed Power / native multiplier = expertise level. Buckets are based on
-- the resulting native level, rounded down to ten (or one below level ten).
-- Vanilla skips absent buckets; an economic decision must instead fail closed.
local function expertise_costs(weapon_costs, from_power, to_power)
    local function finite(v) return type(v)=="number" and v==v and v>=0 and v<math.huge end
    local total={}
    if not finite(from_power) or not finite(to_power) or to_power<from_power or to_power>MAX_POWER then return nil end
    if from_power==to_power then return total end
    if type(Items.get_expertise_multiplier)~="function" then return nil end
    local ok,multiplier=pcall(Items.get_expertise_multiplier)
    if not ok or not finite(multiplier) or multiplier==0 or multiplier~=math.floor(multiplier)
        or from_power%multiplier~=0 or to_power%multiplier~=0 then return nil end
    local op=type(weapon_costs)=="table" and weapon_costs.addExpertise
    local buckets=type(op)=="table" and op.startCost
    if type(buckets)~="table" then return nil end
    for level=from_power/multiplier+1,to_power/multiplier do
        local key=tostring(math.max(1,math.floor(level/10)*10))
        local rows=buckets[key]
        if type(rows)~="table" or #rows==0 then return nil end
        local n=0
        for k,row in pairs(rows) do
            if type(k)~="number" or k<1 or k~=math.floor(k) or type(row)~="table"
                or type(row.type)~="string" or row.type=="" or not finite(row.amount) then return nil end
            n=n+1;total[row.type]=(total[row.type] or 0)+row.amount
            if not finite(total[row.type]) then return nil end
        end
        if n~=#rows then return nil end
    end
    return total
end

local function rarity_costs(weapon_costs, item, from_rarity, to_rarity)
	local total = {}
	local first = math.max(1, math.floor(tonumber(from_rarity) or 1))
	local last = math.min(5, math.max(first, math.floor(tonumber(to_rarity) or first)))

	for rarity = first, last - 1 do
		local quoted_item = proxy_item(item, { rarity = rarity })
		local step = live_recipe_cost("upgrade_item", quoted_item)
		if not step then
			-- Fallback still reads the live backend table, and scales by the game's
			-- internal baseItemLevel (the same field vanilla CraftingSettings uses).
			step = scaled_operation_costs(weapon_costs, "rarityUpgrade", rarity, item.baseItemLevel)
		end
		if not step then
			return nil
		end
		add_costs(total, step)
	end

	return total
end

local function normalized_trait(trait)
	if type(trait) ~= "table" or type(trait.id) ~= "string" or trait.id == "" then
		return nil
	end

	local rarity = tonumber(trait.rarity)
	if not rarity then
		return nil
	end

	return { id = trait.id, rarity = rarity }
end

local function t4_targets(traits)
	local out = {}

	for index = 1, 2 do
		local trait = normalized_trait(type(traits) == "table" and traits[index] or nil)
		if trait and trait.rarity == 4 then
			out[#out + 1] = trait
		end
	end

	return out
end

local function trait_equal(left, right)
	return left and right and left.id == right.id and tonumber(left.rarity) == tonumber(right.rarity)
end

local function missing_target_count(current_traits, targets)
	local current = {}
	local used = {}

	for index = 1, 2 do
		current[index] = normalized_trait(type(current_traits) == "table" and current_traits[index] or nil)
	end

	local missing = 0
	for _, target in ipairs(targets or {}) do
		local found
		for index = 1, 2 do
			if not used[index] and trait_equal(current[index], target) then
				used[index] = true
				found = true
				break
			end
		end
		if not found then
			missing = missing + 1
		end
	end

	return missing
end

local function trait_replace_cost(weapon_costs, item, kind, tier)
	local recipe_name = kind == "perk" and "replace_perk" or "replace_trait"
	local operation = kind == "perk" and "perkReplace" or "traitReplace"
	local step = live_recipe_cost(recipe_name, item, tier)
	if step then
		return step
	end
	return scaled_operation_costs(weapon_costs, operation, tier, item.baseItemLevel)
end

local function completion_cost(item, preserve_from)
	local costs = weapon_cost_table()
	if type(costs) ~= "table" or type(item) ~= "table" then
		return nil, "crafting_costs_unavailable"
	end

	local power = item_level(item)
	local source_rarity = tonumber(item.rarity) or 1
	local target_rarity = math.max(source_rarity, tonumber(preserve_from and preserve_from.rarity) or source_rarity)
	local total = {}
	local preparation = {}

	local rarity = rarity_costs(costs, item, source_rarity, target_rarity)
	if not rarity then
		return nil, "rarity_cost_unavailable"
	end
	add_costs(total, rarity)
	add_costs(preparation, rarity)

	local missing_perks = 0
	local missing_blessings = 0
	if preserve_from then
		local perk_targets = t4_targets(preserve_from.perks)
		local blessing_targets = t4_targets(preserve_from.traits)
		missing_perks = missing_target_count(item.perks, perk_targets)
		missing_blessings = missing_target_count(item.traits, blessing_targets)

		if missing_perks > 0 then
			local step = trait_replace_cost(costs, item, "perk", 4)
			if not step then
				return nil, "perk_cost_unavailable"
			end
			add_costs(total, step, missing_perks)
			add_costs(preparation, step, missing_perks)
		end
		if missing_blessings > 0 then
			local step = trait_replace_cost(costs, item, "trait", 4)
			if not step then
				return nil, "blessing_cost_unavailable"
			end
			add_costs(total, step, missing_blessings)
			add_costs(preparation, step, missing_blessings)
		end
	end

	local expertise = expertise_costs(costs, power, MAX_POWER)
	if not expertise then
		return nil, "expertise_cost_unavailable"
	end
	add_costs(total, expertise)

	local result = normalized_costs(total)
	result.preparation_cost = normalized_costs(preparation)
	result.power = power
	result.target_rarity = target_rarity
	result.missing_perks = missing_perks
	result.missing_blessings = missing_blessings
	result.quote_source = "live_game_runtime"

	return result
end

local function savings_fraction(saved, original)
	local denominator = tonumber(original) or 0
	if denominator <= 0 then
		return 1
	end
	return math.max(0, tonumber(saved) or 0) / denominator
end

local function evaluate(old_item, new_item)
	if type(old_item) ~= "table" or type(new_item) ~= "table" then
		return { ok = false, reason = "item_unavailable" }
	end

	-- Curios/GADGETs are intentionally outside this policy. The smart Power swap
	-- is weapons-only; existing Curio acquisition behavior remains independent.
	local old_type = old_item.item_type
	local new_type = new_item.item_type
	if old_type ~= nil and old_type ~= "WEAPON_MELEE" and old_type ~= "WEAPON_RANGED" then
		return { ok = false, reason = "non_weapon_item" }
	end
	if new_type ~= nil and new_type ~= "WEAPON_MELEE" and new_type ~= "WEAPON_RANGED" then
		return { ok = false, reason = "non_weapon_item" }
	end

	local old_power = item_level(old_item)
	local new_power = item_level(new_item)
	local power_gain = new_power - old_power

	if old_power <= 0 or new_power <= 0 then
		return { ok = false, reason = "power_unavailable", old_power = old_power, new_power = new_power }
	end
	if new_power >= MAX_POWER and old_power >= MAX_POWER then
		return { ok = false, reason = "already_max_power", old_power = old_power, new_power = new_power }
	end
	if power_gain < MIN_POWER_GAIN then
		return { ok = false, reason = "power_gain_too_small", old_power = old_power, new_power = new_power, power_gain = power_gain }
	end

	local old_cost, old_reason = completion_cost(old_item, nil)
	local new_cost, new_reason = completion_cost(new_item, old_item)

	if not old_cost or not new_cost then
		return {
			ok = false,
			reason = old_reason or new_reason or "cost_quote_unavailable",
			old_power = old_power,
			new_power = new_power,
			power_gain = power_gain,
		}
	end

	local savings = {
		credits = (tonumber(old_cost.credits) or 0) - (tonumber(new_cost.credits) or 0),
		plasteel = (tonumber(old_cost.plasteel) or 0) - (tonumber(new_cost.plasteel) or 0),
		diamantine = (tonumber(old_cost.diamantine) or 0) - (tonumber(new_cost.diamantine) or 0),
	}

	-- Never trade one scarce crafting material for extra spend of the other.
	if savings.plasteel < 0 or savings.diamantine < 0 then
		return {
			ok = false,
			reason = "material_tradeoff",
			old_power = old_power,
			new_power = new_power,
			power_gain = power_gain,
			old_cost = old_cost,
			new_cost = new_cost,
			savings = savings,
		}
	end

	local fractions = {
		plasteel = savings_fraction(savings.plasteel, old_cost.plasteel),
		diamantine = savings_fraction(savings.diamantine, old_cost.diamantine),
	}
	local net_fraction = math.min(fractions.plasteel, fractions.diamantine)
	local preferred = net_fraction >= PREFERRED_NET_MATERIAL_SAVINGS_FRACTION
	local meaningful = net_fraction >= MIN_NET_MATERIAL_SAVINGS_FRACTION

	return {
		ok = meaningful,
		reason = meaningful and (preferred and "smart_savings_preferred" or "smart_savings_soft") or "savings_too_small",
		preferred_savings = preferred,
		old_power = old_power,
		new_power = new_power,
		power_gain = power_gain,
		old_cost = old_cost,
		new_cost = new_cost,
		savings = savings,
		material_savings_fraction = net_fraction,
		material_savings_fractions = fractions,
		missing_perks = new_cost.missing_perks,
		missing_blessings = new_cost.missing_blessings,
		preparation_cost = new_cost.preparation_cost,
		target_rarity = new_cost.target_rarity,
		quote_source = "live_game_runtime",
		-- The delete API exposes the actual refund only when the destructive request
		-- is executed. Eligibility therefore stays conservative and does not assume
		-- any future discard refund; any real refund only improves the final result.
		discard_refund_assumed = false,
	}
end

-- NEXT43: full remaining native costs, not a Power threshold. No implicit
-- refund, currency exchange, or unknown quote treated as free.
local function finite_nonnegative43(v)
    return type(v)=="number" and v==v and v>=0 and v<math.huge
end
local function add_quote43(total, quote)
    if type(quote)~="table" then return false end
    local n=0
    for k,row in pairs(quote) do
        if type(k)~="number" or k<1 or k~=math.floor(k) or type(row)~="table"
            or type(row.type)~="string" or row.type=="" or not finite_nonnegative43(row.amount) then return false end
        n=n+1;total[row.type]=(total[row.type] or 0)+row.amount
    end
    return n==#quote and n>0
end
local function completion_cost43(item, purchase_price, currency, targets, ownership_only59)
    if type(item)~="table" then return nil,"ITEM_UNKNOWN" end
    if item.item_type~="WEAPON_MELEE" and item.item_type~="WEAPON_RANGED" then return nil,"NOT_WEAPON" end
    local power,rarity=item_level(item),tonumber(item.rarity)
    if not finite_nonnegative43(power) or power<1 or power>MAX_POWER or not finite_nonnegative43(rarity) or rarity<1 or rarity>6 or rarity~=math.floor(rarity) then return nil,"POWER_OR_RARITY_UNKNOWN" end
    local costs=weapon_cost_table()
    local total={}
    if purchase_price~=nil then
        if not finite_nonnegative43(purchase_price) or type(currency)~="string" or currency=="" then return nil,"PURCHASE_QUOTE_UNKNOWN" end
        total[currency]=purchase_price
    end
    local function quote(recipe,operation,key,proxy,tier)
        local direct=live_recipe_cost(recipe,proxy,tier)
        if direct then return add_quote43(total,direct) end
        -- Scaling fallback is only valid with all native scaling inputs present.
        if not costs or not finite_nonnegative43(item.baseItemLevel) then return false end
        local a,b=costs.baseItemLevelSpan,costs.costScalingSpan
        if type(a)~="table" or type(b)~="table" or not finite_nonnegative43(a.scale) or a.scale==0
            or not finite_nonnegative43(a.minInt or a.min) or not finite_nonnegative43(a.maxInt or a.max)
            or not finite_nonnegative43(b.minInt or b.min) or not finite_nonnegative43(b.maxInt or b.max) then return false end
        local raw=costs[operation] and costs[operation].startCost and costs[operation].startCost[tostring(key)]
        if not add_quote43({},raw) then return false end
        return add_quote43(total,scaled_operation_costs(costs,operation,key,item.baseItemLevel))
    end
    local expertise=expertise_costs(costs,power,MAX_POWER)
    if not expertise then return nil,"NATIVE_EXPERTISE_QUOTE_UNKNOWN" end
    for kind,amount in pairs(expertise) do total[kind]=(total[kind] or 0)+amount end
    for rank=rarity,4 do
        if not quote("upgrade_item","rarityUpgrade",rank,proxy_item(item,{rarity=rank})) then return nil,"NATIVE_RARITY_QUOTE_UNKNOWN" end
    end
    if ownership_only59 then return total,"NATIVE_POWER_RARITY_QUOTE_ONLY59" end
    -- Common canonical final quality: 2 perks and 2 blessings at T4. Exact
    -- preferred trait keys are handled separately by the H40 policy; no paid
    -- preparation of surplus gear is authorized by this read-only quote.
    for _,kind in ipairs({"perk","trait"}) do
        local records=item[kind=="perk" and "perks" or "traits"]
        if type(records)~="table" then return nil,"TRAIT_SCHEMA_UNKNOWN" end
        local t4=0
        for k,v in pairs(records) do
            if type(k)~="number" or k<1 or k>2 or k~=math.floor(k) or not normalized_trait(v) then return nil,"TRAIT_SCHEMA_UNKNOWN" end
            if tonumber(v.rarity)==4 then t4=t4+1 end
        end
        local desired=targets and targets[kind=="perk" and "perks" or "traits"]
        if targets~=nil then
            if type(desired)~="table" or #desired~=2 or not normalized_trait(desired[1]) or not normalized_trait(desired[2])
                or desired[1].id==desired[2].id then return nil,"EXACT_TARGET_SCHEMA_UNKNOWN" end
            local used={}
            for _,target in ipairs(desired) do
                if not finite_nonnegative43(tonumber(target.rarity)) or target.rarity~=4 then return nil,"EXACT_TARGET_TIER_UNKNOWN" end
                local found
                for i,actual in pairs(records) do
                    if not used[i] and trait_equal(actual,target) then used[i]=true;found=true;break end
                end
                if not found and not quote(kind=="perk" and "replace_perk" or "replace_trait",kind=="perk" and "perkReplace" or "traitReplace",target.rarity,item,target.rarity) then
                    return nil,"NATIVE_EXACT_TRAIT_QUOTE_UNKNOWN"
                end
            end
        else
            for _=1,2-t4 do
                if not quote(kind=="perk" and "replace_perk" or "replace_trait",kind=="perk" and "perkReplace" or "traitReplace",4,item,4) then
                    return nil,"NATIVE_T4_QUOTE_UNKNOWN"
                end
            end
        end
    end
    return total,"NATIVE_FULL_COMPLETION_QUOTE"
end
-- NEXT46: materials are compared BEFORE credits. Never exchange currencies.
-- A replacement BUY must prove Pareto savings, unlike consolidation where a
-- deterministic material priority resolves a known cross-material trade-off.
local function material_order46(left,right)
    if type(left)~="table" or type(right)~="table" then return nil end
    local keys,seen={},{}
    for _,vector in ipairs({left,right}) do
        for k,v in pairs(vector) do
            if type(k)~="string" or k=="" or not finite_nonnegative43(v) then return nil end
            if k~="credits" and not seen[k] then seen[k]=true;keys[#keys+1]=k end
        end
    end
    table.sort(keys)
    local reverse=false
    if type(get_mod)=="function" then
        local ok,m=pcall(get_mod,"BetterInventory")
        if ok and m and type(m.get)=="function" then
            local good,value=pcall(m.get,m,"bi_material_priority46")
            reverse=good and value=="plasteel_first"
        end
    end
    local first,second=reverse and "plasteel" or "diamantine",reverse and "diamantine" or "plasteel"
    local order={first,second}
    for _,k in ipairs(keys) do if k~=first and k~=second then order[#order+1]=k end end
    return order
end
local function compare_costs43(left,right,allow_tradeoff)
    local order=material_order46(left,right)
    if not order then return nil end
    local less,more,first=false,false,0
    for _,k in ipairs(order) do
        local a,b=left[k] or 0,right[k] or 0
        if a<b then less=true;if first==0 then first=-1 end
        elseif a>b then more=true;if first==0 then first=1 end end
    end
    local a,b=left.credits or 0,right.credits or 0
    if not finite_nonnegative43(a) or not finite_nonnegative43(b) then return nil end
    -- For purchases retain the conservative material Pareto fence. An
    -- increase in one currency cannot be justified by fictional exchange rates.
    if not allow_tradeoff then
        if (more and (less or a<b)) or (less and a>b) then return nil end
    end
    if a~=b then return a<b and -1 or 1 end
    if less and more then return allow_tradeoff and first or nil end
    if less then return -1 elseif more then return 1 end
    return 0
end
-- Exact target sets are only accepted from the native catalogue resolver.
-- Cache scope is the current account, archetype and exact Mk, never gear ID.
local function target_cache46(entry)
    if type(entry)~="table" then return nil,true end
    -- An injected/cached target set cannot authorize an unapproved Novitiate plan.
    local profile_class=entry.archetype
    if type(profile_class)=='table' then profile_class=profile_class.name end
    if type(profile_class)=='string' and profile_class:lower()=='dauntless' then
        return nil,true,'H40_DAUNTLESS_PROFILE_PROVISIONAL'
    end
    local exact_mark=entry.weapon_template or entry.template or entry.item and entry.item.weapon_template
    if type(profile_class)=='string' and (profile_class:lower()=='broker' or profile_class:lower()=='hive-scum')
        and exact_mark=='autogun_p3_m3' then return nil,true,'H40_HIVE_SCUM_PROFILE_PROVISIONAL' end
    if entry.targets46 then return entry.targets46,false end
    local required=entry.require_exact48==true or entry.character_id~=nil or entry.archetype~=nil
    local ok,m=pcall(get_mod,"BetterInventory")
    if not ok or not m or type(m.get)~="function" then return nil,required end
    local a=entry.archetype
    if type(a)=="table" then a=a.name end
    if type(a)=='string' then a=a:lower() end
    if a=="adamant" then a="arbites" elseif a=="cryptic" then a="skitarii" elseif a=="broker" then a="hive-scum" end
    local mk=entry.weapon_template or entry.template or entry.item and entry.item.weapon_template
    if type(a)~="string" or a=="" or type(mk)~="string" or mk=="" then return nil,required end
    local profiles=m._bi_material_profiles46
    if not profiles and type(m.io_dofile)=="function" then
        local loaded,value=pcall(m.io_dofile,m,"BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_profiles117")
        if loaded and type(value)=="table" then profiles=value.by_class;m._bi_material_profiles46=profiles end
    end
    if not (profiles and profiles[a] and profiles[a][mk]) then return nil,required,"H40_CLASS_OR_MK_PROFILE_MISSING" end
    local account=Managers and Managers.save
    local good,id=false,nil
    if account and type(account.save_data_account_id)=="function" then good,id=pcall(account.save_data_account_id,account) end
    local cache=m._bi_material_targets47
    local owner=entry.character_id and tostring(entry.character_id)
    local pattern=entry.item and entry.item.parent_pattern
    if not good or id==nil or not owner or type(pattern)~="string" or type(cache)~="table"
        or type(cache.targets)~="table" or cache.account~=tostring(id) then return nil,true,"OWNER_ACCOUNT_OR_CACHE_UNKNOWN" end
    if cache.manager53~=nil then
        local bm=Managers and Managers.backend;local services=Managers and Managers.data_service
        if bm~=cache.manager53 or (services and services.crafting)~=cache.crafting53
            or (services and services.mastery)~=cache.mastery53 or m._bi_catalog_epoch53~=cache.epoch53 then return nil,true end
        local recipe=bm and bm.interfaces and bm.interfaces.crafting
        if recipe and type(recipe.crafting_costs)=='function' then
            local okay,value=pcall(recipe.crafting_costs,recipe)
            if not okay or value~=cache.costs53 then return nil,true end
        end
        if cache.master_version53~=nil then
            local ok,mi=pcall(require,'scripts/backend/master_items')
            if not ok or type(mi.get_cached_version)~='function' then return nil,true end
            local good,version=pcall(mi.get_cached_version)
            if not good or version~=cache.master_version53 then return nil,true end
        end
    end
    local row=cache.targets[owner.."@"..a.."@"..pattern.."@"..mk]
    local profile=profiles[a][mk]
    local signature=table.concat(profile.perks or {},"\0").."|"..table.concat(profile.blessings or {},"\0")
    if not row or row.signature~=signature then return nil,true,"TARGET_CACHE_ROW_OR_SIGNATURE_MISSING" end
    -- Entries created by discovery carry a bounded freshness witness. The
    -- clock is session-local; a rewind or absent witness is not a zero quote.
    local tm=Managers and Managers.time
    local clock_ok,t=false,nil
    if tm and type(tm.time)=="function" then clock_ok,t=pcall(tm.time,tm,"main") end
    local read_at=row.read_at48
    if type(read_at)~="number" or read_at~=read_at or read_at<0 or read_at>=math.huge
        or not clock_ok or type(t)~="number" or t~=t or t>=math.huge
        or t<read_at or t-read_at>(cache.manager53~=nil and 300 or 60) then return nil,true,"TARGET_CACHE_EXPIRED_OR_CLOCK_UNKNOWN" end
    return row.targets,row.targets==nil
end
local function entry_cost46(entry,price,currency)
    if type(entry)~="table" or type(entry.item)~="table" then return nil,"ITEM_UNKNOWN" end
    -- All ownership edges use the same known Power/rarity basis. Unknown
    -- preferred trait targets are neither free nor part of this comparison.
    return completion_cost43(entry.item,price,currency,nil,true)
end
function Policy.trait_completion_quote59(entry)
    if type(entry)~="table" or type(entry.item)~="table" then return nil,"ITEM_UNKNOWN" end
    local targets,missing,detail=target_cache46(entry)
    if missing or not targets then return nil,"NATIVE_EXACT_TARGETS_UNKNOWN",detail end
    return completion_cost43(entry.item,nil,nil,targets)
end
local function canonical43(entries,used)
    if type(entries)~="table" or #entries==0 then return nil,"NO_STRICT_KEEPER" end
    local costs,winner={},nil
    for _,entry in ipairs(entries) do
        if not entry.gear_id or costs[entry.gear_id] then return nil,"GEAR_ID_CONFLICT" end
        local cost,reason=entry_cost46(entry)
        if not cost then return nil,reason end
        costs[entry.gear_id]=cost
        local cmp=winner and compare_costs43(cost,costs[winner.gear_id],true) or nil
        local a=used and used[entry.gear_id]==true or false
        local b=winner and used and used[winner.gear_id]==true or false
        if not winner or cmp==-1 or cmp==0 and ((a and not b) or a==b and tostring(entry.gear_id)<tostring(winner.gear_id)) then winner=entry end
    end
    return winner,"CANONICAL_NATIVE_COST"
end
local function better_entry46(a,b)
    if not a then return false end
    if not b then return entry_cost46(a)~=nil end
    if a.gear_id==b.gear_id then return false end
    local winner=canonical43({a,b})
    return winner==a
end
local function evaluate_acquisition(old_item,new_item,price,currency,context)
    local progression=context and context.progression62==true
    if price~=nil and item_level(new_item)<300 and not progression then return {ok=false,reason="REPLACEMENT_POWER_BELOW_300"} end
    local separate_marks=currency=='marks' and finite_nonnegative43(price) and price>0
    if price~=nil and currency~="credits" and not separate_marks then return {ok=false,reason="PURCHASE_QUOTE_UNKNOWN"} end
    if type(context)=="table" and context.template and
        (not old_item or not new_item or old_item.weapon_template~=context.template or new_item.weapon_template~=context.template) then
        return {ok=false,reason="EXACT_TARGET_MK_MISMATCH"}
    end
    local a={item=old_item,archetype=context and context.archetype,targets46=context and context.targets46,
        character_id=context and context.character_id,weapon_template=context and context.template,require_exact48=context~=nil}
    local b={item=new_item,archetype=a.archetype,targets46=a.targets46,character_id=a.character_id,weapon_template=a.weapon_template,require_exact48=a.require_exact48}
    local old,why=entry_cost46(a)
    -- Marks are an independent budget, not Dockets. Compare verified
    -- ownership completion on the common basis, retain the separate price.
    local quoted_price=price
    if separate_marks then quoted_price=nil end
    local new,why_new=entry_cost46(b,quoted_price,currency)
    if not old or not new then return {ok=false,reason=not old and why or why_new} end
    local cmp=compare_costs43(new,old,false)
    return {ok=cmp==-1,reason=cmp==-1 and "native_net_completion_savings" or cmp==nil and "native_cost_tradeoff" or "no_net_completion_gain",
        old_cost=old,new_cost=new,old_power=item_level(old_item),new_power=item_level(new_item),
        power_gain=item_level(new_item)-item_level(old_item),quote_source=separate_marks and 'native_ownership_separate_marks62' or "native_power_rarity_dockets_first59",
        marks_price62=separate_marks and price or nil,net_currency_comparable62=not separate_marks}
end
Policy.completion_cost43=completion_cost43
Policy.compare_costs43=compare_costs43
Policy.canonical43=canonical43
Policy.entry_cost46=entry_cost46
Policy.better_entry46=better_entry46
-- Total order for planning/sorting, not destructive admission. Unknown entries
-- are sorted last, but canonical43 rejects the entire affected group.
function Policy.order46(a,b)
    local ac,bc=entry_cost46(a),entry_cost46(b)
    if ac and bc then local c=compare_costs43(ac,bc,true);if c~=0 then return c==-1 end
    elseif ac or bc then return ac~=nil end
    return tostring(a.gear_id)<tostring(b.gear_id)
end

-- NEXT46: one physical donor per target. DP states represent occupied
-- target subsets; the lexicographic material comparator is additive.
-- Reject anomalous large/unknown catalogues rather than approximate a buy.
function Policy.assign46(donors,targets,project,required_targets54)
    if type(donors)~='table' or type(targets)~='table' or type(project)~='function' then return nil,'ASSIGNMENT_UNKNOWN' end
    local function dense(t)
        local n=#t;local count=0
        for k in pairs(t) do
            if type(k)~='number' or k<1 or k>n or k~=math.floor(k) then return false end
            count=count+1
        end
        return count==n
    end
    if not dense(targets) or not dense(donors) then return nil,'ASSIGNMENT_UNKNOWN' end
    local ordered,seen={},{}
    for _,name in ipairs(targets) do
        if type(name)~='string' or name=='' then return nil,'TARGET_UNKNOWN' end
        if not seen[name] then seen[name]=true;ordered[#ordered+1]=name end
    end
    table.sort(ordered)
    if #ordered>12 then return nil,'TARGET_CATALOG_BOUND' end
    local required_bits54={}
    if required_targets54~=nil then
        if type(required_targets54)~='table' then return nil,'REQUIRED_TARGETS_UNKNOWN' end
        local indexes={};for i,name in ipairs(ordered) do indexes[name]=i end
        for name,required in pairs(required_targets54) do
            if not indexes[name] or (required~=true and (type(required)~='number' or required<1 or required~=math.floor(required) or required==math.huge)) then
                return nil,'REQUIRED_TARGETS_UNKNOWN'
            end
            required_bits54[#required_bits54+1]=2^(indexes[name]-1)
        end
    end
    local sorted,ids={},{}
    for _,e in ipairs(donors) do
        local id=type(e)=='table' and e.gear_id and tostring(e.gear_id)
        if not id or id=='' or ids[id] then return nil,'DONOR_ID_CONFLICT' end
        ids[id]=true;sorted[#sorted+1]=e
    end
    table.sort(sorted,function(a,b)return tostring(a.gear_id)<tostring(b.gear_id)end)
    -- Freeze the exact projection graph before searching. Native recipes and
    -- the configured material ordering are read only on this synchronous call.
    local graph,all_keys={},{}
    for di,donor in ipairs(sorted) do
        local edges={};graph[di]=edges
        for i,target in ipairs(ordered) do
            local projected,uncertain=project(donor,target)
            if uncertain then return nil,'DONOR_PROJECTION_UNKNOWN' end
            if projected then
                local cost=entry_cost46(projected,projected.purchase_price59,projected.purchase_currency59)
                if not cost then return nil,'DONOR_TARGET_COST_UNKNOWN' end
                for k,v in pairs(cost) do
                    if type(k)~='string' or k=='' or not finite_nonnegative43(v) then return nil,'DONOR_TARGET_COST_UNKNOWN' end
                    all_keys[k]=0
                end
                edges[#edges+1]={index=i,target=target,bit=2^(i-1),cost=cost,
                    retained=donor.weapon_template==target and 1 or 0}
            end
        end
    end
    local order=material_order46(all_keys,{})
    if not order then return nil,'DONOR_TARGET_COST_UNKNOWN' end
    table.insert(order,1,'credits')
    for _,edges in ipairs(graph) do
        for _,edge in ipairs(edges) do
            local vector={};for i,k in ipairs(order) do vector[i]=edge.cost[k] or 0 end
            edge.vector=vector
        end
    end
    -- A state owns only accepted backpointers and its exact additive cost.
    -- Compare the candidate sum before allocating anything. Equal-cost ties
    -- retain the original deterministic signature semantics.
    local function map_of(st,edge,donor)
        local map={}
        while st and st.edge do map[st.edge.target]=st.donor;st=st.previous end
        if edge then map[edge.target]=donor end
        return map
    end
    local function signature(st,edge,donor)
        if not edge and st.signature then return st.signature end
        local map=map_of(st,edge,donor);local parts={}
        for _,name in ipairs(ordered) do
            if map[name] then parts[#parts+1]=name..'='..tostring(map[name].gear_id)..';' end
        end
        local key=table.concat(parts)
        if not edge then st.signature=key end
        return key
    end
    local function better_sum(st,edge,donor,prior)
        if not prior then return true end
        for i=1,#order do
            local v=st.vector[i]+edge.vector[i]
            if v~=prior.vector[i] then return v<prior.vector[i] end
        end
        local retained=st.retained+edge.retained
        if retained~=prior.retained then return retained>prior.retained end
        return signature(st,edge,donor)<signature(prior)
    end
    local zero={};for i=1,#order do zero[i]=0 end
    local states={[0]={count=0,vector=zero,retained=0}}
    for di,donor in ipairs(sorted) do
        local edges=graph[di]
        if #edges>0 then
            local next_states={}
            for mask,st in pairs(states) do next_states[mask]=st end
            for mask,st in pairs(states) do
                for _,edge in ipairs(edges) do
                    if math.floor(mask/edge.bit)%2==0 then
                        local key=mask+edge.bit
                        if better_sum(st,edge,donor,next_states[key]) then
                            local vector={}
                            for i=1,#order do
                                local v=st.vector[i]+edge.vector[i]
                                if not finite_nonnegative43(v) then return nil,'DONOR_TARGET_COST_UNKNOWN' end
                                vector[i]=v
                            end
                            next_states[key]={count=st.count+1,vector=vector,retained=st.retained+edge.retained,
                                previous=st,edge=edge,donor=donor}
                        end
                    end
                end
            end
            states=next_states
        end
    end
    local function better(a,b)
        if not b or a.count~=b.count then return not b or a.count>b.count end
        for i=1,#order do if a.vector[i]~=b.vector[i] then return a.vector[i]<b.vector[i] end end
        if a.retained~=b.retained then return a.retained>b.retained end
        return signature(a)<signature(b)
    end
    local best
    for mask,st in pairs(states) do
        local covers=true
        for _,bit in ipairs(required_bits54) do if math.floor(mask/bit)%2==0 then covers=false;break end end
        if covers and better(st,best) then best=st end
    end
    if not best then return nil,'SOURCE_COVERAGE_NOT_PRESERVED' end
    local cost={}
    -- Preserve the returned currency map (including explicitly quoted zeros).
    local st=best
    while st and st.edge do
        local edge=st.edge
        for i,k in ipairs(order) do if edge.cost[k]~=nil then cost[k]=best.vector[i] end end
        st=st.previous
    end
    return map_of(best),'OWNED_MAX_COVERAGE_MIN_DOCKETS59',cost
end

Policy.MAX_POWER = MAX_POWER
Policy.MIN_POWER_GAIN = MIN_POWER_GAIN
Policy.set_masteries_by_pattern = set_masteries_by_pattern
Policy.replacement_min_gain = replacement_min_gain
Policy.mastery_complete_for_item = mastery_complete_for_item
Policy.PREFERRED_NET_MATERIAL_SAVINGS_FRACTION = PREFERRED_NET_MATERIAL_SAVINGS_FRACTION
Policy.MIN_NET_MATERIAL_SAVINGS_FRACTION = MIN_NET_MATERIAL_SAVINGS_FRACTION
Policy.item_level = item_level
Policy.scaled_operation_costs = scaled_operation_costs
Policy.weapon_cost_table = weapon_cost_table
Policy.live_recipe_cost = live_recipe_cost
Policy.expertise_costs = expertise_costs
Policy.rarity_costs = rarity_costs
Policy.t4_targets = t4_targets
Policy.missing_target_count = missing_target_count
Policy.completion_cost = completion_cost
Policy.evaluate = evaluate
Policy.evaluate_acquisition = evaluate_acquisition

return Policy
