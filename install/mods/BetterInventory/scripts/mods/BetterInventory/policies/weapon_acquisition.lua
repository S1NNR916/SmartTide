-- BetterInventory 4.5.7 smart GodRoll replacement policy.
-- Read-only decision helper. Crafting prices are quoted from the live game at
-- runtime; no material/currency price table is hardcoded here.
local Policy = {}

local Items = require("scripts/utilities/items")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local Mastery = require("scripts/utilities/mastery")

local MAX_POWER = 500
local function round(value)
	return math.floor((tonumber(value) or 0) + 0.5)
end

local function item_level(item)
	if not item or type(Items.expertise_level) ~= "function" then
		return 0
	end

	local ok, value, verified = pcall(Items.expertise_level, item, true)
	value = ok and verified==true and tonumber(value) or nil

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
    if not finite_nonnegative43(power) or power<0 or power>MAX_POWER or not finite_nonnegative43(rarity) or rarity<1 or rarity>6 or rarity~=math.floor(rarity) then return nil,"POWER_OR_RARITY_UNKNOWN" end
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
local function material_order46(left,right,priority,wallet,floor)
    if type(left)~="table" or type(right)~="table" then return nil end
    local keys,seen={},{}
    for _,vector in ipairs({left,right}) do
        for k,v in pairs(vector) do
            if type(k)~="string" or k=="" or not finite_nonnegative43(v) then return nil end
            if k~="credits" and not seen[k] then seen[k]=true;keys[#keys+1]=k end
        end
    end
    table.sort(keys)
    local first,second="plasteel","diamantine"
    if priority=="diamantine_first" then first,second=second,first
    elseif priority~="plasteel_first" and wallet then
        local function pressure(k)
            return math.max(left[k] or 0,right[k] or 0)/math.max(1,(wallet[k] or 0)-(floor and floor[k] or 0))
        end
        if pressure(second)>pressure(first) then first,second=second,first end
    end
    local order={first,second}
    for _,k in ipairs(keys) do if k~=first and k~=second then order[#order+1]=k end end
    return order
end
local function compare_costs43(left,right,allow_tradeoff,priority,wallet,floor)
    local order=material_order46(left,right,priority,wallet,floor)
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
    if allow_tradeoff and first~=0 then return first end
    if a~=b then return a<b and -1 or 1 end
    if less and more then return allow_tradeoff and first or nil end
    if less then return -1 elseif more then return 1 end
    return 0
end
-- Exact target sets are only accepted from the native catalogue resolver.
-- Cache scope is the current account, archetype and exact Mk, never gear ID.
local function entry_cost46(entry,price,currency)
    if type(entry)~="table" or type(entry.item)~="table" then return nil,"ITEM_UNKNOWN" end
    -- Rank both items on the same Power, rarity and trait basis.
    return completion_cost43(entry.item,price,currency,entry.targets46,false)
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
    if price~=nil and item_level(new_item)<300 then return {ok=false,reason="REPLACEMENT_POWER_BELOW_300"} end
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
    -- Marks cannot be priced in crafting currencies. A cheaper final
    -- recipe alone does not justify spending Marks for a marginal upgrade.
    local cmp=compare_costs43(new,old,false)
    if separate_marks and item_level(old_item)>=300 and item_level(new_item)<MAX_POWER
        and (new_item.rarity or 0)<=(old_item.rarity or 0) then
        return {ok=false,reason="no_collection_or_completion_milestone"}
    end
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

Policy.evaluate_acquisition=evaluate_acquisition
return Policy
