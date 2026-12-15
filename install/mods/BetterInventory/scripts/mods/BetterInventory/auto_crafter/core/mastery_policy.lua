local MasteryPolicy = {}

function MasteryPolicy.sticker_status(catalog, trait_id, tier)
	for _, blessing in ipairs(catalog or {}) do
		if blessing.id == trait_id then
			for _, entry in ipairs(blessing.tiers or {}) do
				if tonumber(entry.tier) == tonumber(tier) then
					return entry.status
				end
			end
		end
	end

	return nil
end

local function mastery_cost(costs, field, tier)
	local values = type(costs) == "table" and costs[field] or nil

	return type(values) == "table" and (tonumber(values[tostring(tier)]) or tonumber(values[tier])) or nil
end

local function next_unseen_blessing_tier(blessing, maximum_tier)
	for _, entry in ipairs(blessing and blessing.tiers or {}) do
		local tier = tonumber(entry.tier)

		if tier and tier <= (tonumber(maximum_tier) or tier) and entry.status ~= "seen" then
			return tier
		end
	end

	return nil
end

local function mastery_allocation_candidate(catalog, targets, costs)
	local tier_costs = type(costs) == "table" and costs.tier_costs or nil
	local thresholds = type(costs) == "table" and costs.tier_thresholds or nil

	if type(tier_costs) ~= "table" or next(tier_costs) == nil or type(thresholds) ~= "table" or next(thresholds) == nil then
		return nil, nil, nil, "live mastery blessing costs or tier thresholds are unavailable"
	end

	local spent = 0
	local maximum_rank = 1

	for _, blessing in ipairs(catalog or {}) do
		for _, entry in ipairs(blessing.tiers or {}) do
			local tier = tonumber(entry.tier)

			if tier then
				maximum_rank = math.max(maximum_rank, tier)

				if entry.status == "seen" then
					spent = spent + (mastery_cost(costs, "tier_costs", tier) or 0)
				end
			end
		end
	end

	local unlocked_rank = maximum_rank

	if spent == 0 then
		unlocked_rank = 1
	else
		for tier = 1, maximum_rank do
			local threshold = mastery_cost(costs, "tier_thresholds", tier)

			if threshold and spent < threshold then
				unlocked_rank = math.max(1, tier - 1)
				break
			end
		end
	end

	for _, target in ipairs(targets or {}) do
		if target and MasteryPolicy.sticker_status(catalog, target.id, target.rarity) ~= "seen" then
			for _, blessing in ipairs(catalog or {}) do
				if blessing.id == target.id then
					local tier = next_unseen_blessing_tier(blessing, target.rarity)

					if tier and tier <= unlocked_rank then
						return target.id, tier, "selected"
					end
				end
			end
		end
	end

	for _, blessing in ipairs(catalog or {}) do
		local tier = next_unseen_blessing_tier(blessing, unlocked_rank)

		if tier then
			return blessing.id, tier, "prerequisite"
		end
	end

	return nil, nil, nil, string.format("no valid mastery blessing can be allocated at unlocked Tier %s after spending %s points", tostring(unlocked_rank), tostring(spent))
end

function MasteryPolicy.allocation_progress(catalog, costs)
	local spent = 0
	local total = 0
	local unseen = 0

	for _, blessing in ipairs(catalog or {}) do
		for _, entry in ipairs(blessing.tiers or {}) do
			local tier = tonumber(entry.tier)
			local cost = tier and mastery_cost(costs, "tier_costs", tier) or nil

			if cost then
				total = total + cost

				if entry.status == "seen" then
					spent = spent + cost
				else
					unseen = unseen + 1
				end
			end
		end
	end

	return spent, total, unseen
end

function MasteryPolicy.unseen_blessing_tier_count(catalog)
	local unseen = 0

	for _, blessing in ipairs(catalog or {}) do
		for _, entry in ipairs(blessing.tiers or {}) do
			if tonumber(entry.tier) ~= nil and entry.status ~= "seen" then
				unseen = unseen + 1
			end
		end
	end

	return unseen
end

function MasteryPolicy.allocation_operations(catalog, targets, costs)
	local working = {}

	for blessing_index, blessing in ipairs(catalog or {}) do
		local copy = {
			id = blessing.id,
			tiers = {},
		}

		for tier_index, entry in ipairs(blessing.tiers or {}) do
			copy.tiers[tier_index] = {
				status = entry.status,
				tier = entry.tier,
			}
		end

		working[blessing_index] = copy
	end

	local operations = {}
	local _, _, unseen = MasteryPolicy.allocation_progress(working, costs)
	local maximum_operations = math.max(1, unseen)

	while unseen > 0 and #operations < maximum_operations do
		local trait_id, tier, allocation_kind, allocation_error = mastery_allocation_candidate(working, targets, costs)

		if not trait_id or not tier then
			return nil, allocation_error or "mastery blessing allocation prerequisites could not be resolved"
		end

		operations[#operations + 1] = {
			allocation_kind = allocation_kind,
			rarity = tier,
			trait_id = trait_id,
		}

		for _, blessing in ipairs(working) do
			if blessing.id == trait_id then
				for _, entry in ipairs(blessing.tiers) do
					if tonumber(entry.tier) == tonumber(tier) then
						entry.status = "seen"
					end
				end
			end
		end

		_, _, unseen = MasteryPolicy.allocation_progress(working, costs)
	end

	if unseen > 0 then
		return nil, "mastery blessing allocation plan exceeded its bounded operation count"
	end

	return operations
end

-- HOTFIX125: one LIVE, affordable, vanilla-legal Mastery purchase at a time.
-- The old complete-book planner is deliberately not used for account-wide
-- allocation: it can fail to plan a future tier and misreport an entire family
-- as complete. This function never assumes that future points are available.
function MasteryPolicy.point_balance104(catalog,costs,unlocked_points,max_rank)
    if type(catalog)~='table' or #catalog==0 or type(costs)~='table'
        or type(max_rank)~='number' or max_rank<1 or max_rank~=math.floor(max_rank)
        or type(unlocked_points)~='number' or unlocked_points<0
        or unlocked_points~=math.floor(unlocked_points) then return nil end
    local per_trait,spent=0,0
    for rank=1,max_rank do
        local cost=mastery_cost(costs,'tier_costs',rank)
        local threshold=mastery_cost(costs,'tier_thresholds',rank)
        if not cost or cost<=0 or cost~=math.floor(cost) or not threshold or threshold<0 then return nil end
        per_trait=per_trait+cost
    end
    local ids={}
    for _,blessing in ipairs(catalog) do
        if type(blessing.id)~='string' or ids[blessing.id] or type(blessing.tiers)~='table' then return nil end
        ids[blessing.id]=true
        local ranks={}
        for _,entry in ipairs(blessing.tiers) do
            local rank=tonumber(entry.tier)
            if not rank or rank<1 or rank>max_rank or rank~=math.floor(rank) or ranks[rank]
                or (entry.status~='seen' and entry.status~='unseen') then return nil end
            ranks[rank]=true
            if entry.status=='seen' then spent=spent+mastery_cost(costs,'tier_costs',rank) end
        end
    end
    local cap=math.min(unlocked_points,#catalog*per_trait)
    if spent>cap then return nil end
    return cap-spent,spent,cap
end

function MasteryPolicy.next_allocation(catalog, targets, costs, unlocked_points, mode, native_max_rank)
    if type(catalog) ~= "table" or type(costs) ~= "table"
        or type(costs.tier_costs) ~= "table" or next(costs.tier_costs) == nil
        or type(costs.tier_thresholds) ~= "table" or next(costs.tier_thresholds) == nil then
        return nil, "live_costs_unavailable"
    end
    local total = tonumber(unlocked_points)
    if not total or total < 0 or total ~= math.floor(total) then
        return nil, "unlocked_points_unavailable"
    end
    local entries, by_id, spent, max_rank, max_threshold = {}, {}, 0, 1, 1
    for key in pairs(costs.tier_thresholds) do
        local n = tonumber(key)
        if n and n >= 1 and n == math.floor(n) then max_threshold = math.max(max_threshold, n) end
    end
    for _, blessing in ipairs(catalog) do
        if type(blessing.id) ~= "string" or type(blessing.tiers) ~= "table" or by_id[blessing.id] then
            return nil, "invalid_sticker_book"
        end
        local normalized = {id=blessing.id, tiers={}}
        for _, tier_data in ipairs(blessing.tiers) do
            local tier = tonumber(tier_data.tier)
            local status = tier_data.status
            local price = tier and mastery_cost(costs,"tier_costs",tier)
            if not tier or tier < 1 or tier ~= math.floor(tier) or not price or price <= 0
                or price ~= math.floor(price) or (status ~= "seen" and status ~= "unseen") then
                return nil, "invalid_sticker_tier_or_cost"
            end
            normalized.tiers[#normalized.tiers+1] = {tier=tier,status=status,price=price}
            max_rank = math.max(max_rank,tier)
            if status == "seen" then spent = spent + price end
        end
        table.sort(normalized.tiers, function(a,b) return a.tier<b.tier end)
        for i=2,#normalized.tiers do
            if normalized.tiers[i-1].tier == normalized.tiers[i].tier then return nil,"duplicate_blessing_tier" end
        end
        by_id[normalized.id] = normalized
        entries[#entries+1] = normalized
    end
    if #entries == 0 then return nil,"catalog_empty" end
    local budget = total-spent
    if native_max_rank then
        local available=MasteryPolicy.point_balance104(catalog,costs,total,native_max_rank)
        if available==nil then return nil,'native_point_balance_unverified' end
        budget=available
        max_threshold=math.min(max_threshold,native_max_rank)
    end
    if budget < 0 then return nil,"points_spent_exceed_claimed" end
    if budget == 0 then return nil,"no_available_points" end

    -- Same threshold calculation as vanilla Mastery.get_max_blessing_rarity_unlocked_level_by_points_spent.
    -- Rank 1 is always available at zero spent.
    local unlocked_rank = math.min(max_rank,max_threshold)
    if spent == 0 then
        unlocked_rank = 1
    else
        for rank=1,max_threshold do
            local threshold = mastery_cost(costs,"tier_thresholds",rank)
            if threshold == nil or threshold < 0 then return nil,"invalid_tier_threshold" end
            if spent < threshold then
                unlocked_rank = math.max(1,rank-1)
                break
            end
        end
    end

    local function next_step(blessing)
        for _, tier in ipairs(blessing.tiers) do
            if tier.status ~= "seen" then return tier end
        end
        return nil
    end
    local function legal(tier)
        return tier and tier.tier<=unlocked_rank and tier.price<=budget
    end
    local wanted = {}
    for _, target in ipairs(targets or {}) do
        if target and target.id ~= nil and target.rarity ~= nil then
            local blessing = by_id[target.id]
            local goal = tonumber(target.rarity)
            if not blessing or not goal or goal < 1 then return nil,"priority_target_unverified" end
            local goal_present = false
            for _, tier in ipairs(blessing.tiers) do if tier.tier == goal then goal_present=true end end
            if not goal_present then return nil,"priority_tier_unavailable" end
            local goal_seen = false
            for _, tier in ipairs(blessing.tiers) do
                if tier.tier==goal and tier.status=="seen" then goal_seen=true end
            end
            if not goal_seen then
                wanted[#wanted+1]={blessing=blessing,goal=goal}
            end
        end
    end
    if mode == "priority" and #wanted == 0 then return nil,"priority_complete" end
    if mode ~= "priority" and mode ~= "complete" then return nil,"invalid_allocation_phase" end

    if mode == "priority" then
        -- Purchase a needed blessing's next step before any unrelated trait.
        for _, target in ipairs(wanted) do
            local step = next_step(target.blessing)
            if step and step.tier<=target.goal and legal(step) then
                return {trait_id=target.blessing.id,rarity=step.tier,
                        allocation_kind="needed",cost=step.price,available=budget}
            end
        end
    end

    -- If a needed rank is locked by a threshold, invest the cheapest legal
    -- points in valid lower tiers. This is a prerequisite, not a CC/trait preference.
    -- During the complete phase, cheapest first avoids wasting scarce points.
    local chosen,chosen_blessing,chosen_is_needed
    for _, blessing in ipairs(entries) do
        local step = next_step(blessing)
        if legal(step) then
            local is_needed = false
            if mode == "priority" then
                for _, target in ipairs(wanted) do
                    if target.blessing == blessing and step.tier<=target.goal then
                        is_needed = true
                        break
                    end
                end
            end
            if not chosen or (is_needed and not chosen_is_needed)
                or (is_needed==chosen_is_needed and (step.price<chosen.price
                or (step.price==chosen.price and (step.tier<chosen.tier
                or (step.tier==chosen.tier and blessing.id<chosen_blessing.id))))) then
                chosen,chosen_blessing,chosen_is_needed=step,blessing,is_needed
            end
        end
    end
    if chosen then
        return {trait_id=chosen_blessing.id,rarity=chosen.tier,
                allocation_kind=mode=="priority" and "needed_prerequisite" or "remaining",
                cost=chosen.price,available=budget}
    end
    return nil,"no_affordable_legal_tier"
end

function MasteryPolicy.parse_perk_target(value)
	local id
	local tier

	if type(value) == "string" then
		id, tier = string.match(value, "^perk:(.+):(%d+)$")
	end

	return id and {
		id = id,
		rarity = tonumber(tier),
	} or nil
end

function MasteryPolicy.summary(data)
	if type(data) ~= "table" then
		return nil
	end

	local milestones = data.milestones
	local max_level = tonumber(data.mastery_max_level) or type(milestones) == "table" and #milestones or nil

	return {
		claimed_level = tonumber(data.claimed_level),
		current_xp = tonumber(data.current_xp),
		mastery_id = data.mastery_id,
		mastery_level = tonumber(data.mastery_level),
		mastery_max_level = max_level,
	}
end

function MasteryPolicy.target_reached(summary)
	return summary and tonumber(summary.mastery_level) ~= nil and tonumber(summary.mastery_level) >= 20
end

function MasteryPolicy.claims_converged(summary)
	local level = summary and tonumber(summary.mastery_level)
	local claimed = summary and tonumber(summary.claimed_level)

	return level ~= nil and claimed ~= nil and claimed >= math.max(0, level - 1)
end

function MasteryPolicy.extraction_contains_gear_id(gear_ids, gear_id)
	for _, extracted_id in ipairs(gear_ids or {}) do
		if extracted_id == gear_id then
			return true
		end
	end

	return false
end

function MasteryPolicy.extraction_contains_all(gear_ids, expected_ids)
	local extracted = {}

	for _, gear_id in ipairs(gear_ids or {}) do
		extracted[gear_id] = true
	end

	for _, gear_id in ipairs(expected_ids or {}) do
		if extracted[gear_id] ~= true then
			return false
		end
	end

	return true
end

function MasteryPolicy.remove_snapshot_gear(snapshot, gear_ids)
	local gear = snapshot and snapshot.gear
	local items = gear and gear.items

	if type(items) ~= "table" then
		return
	end

	local removed = {}

	for _, gear_id in ipairs(gear_ids or {}) do
		removed[gear_id] = true
	end

	local retained = {}

	for _, item in ipairs(items) do
		if not removed[item and item.gear_id] then
			retained[#retained + 1] = item
		end
	end

	gear.items = retained
	gear.item_count = #retained
end

function MasteryPolicy.planner_config_signature(config)
	local fields = {
		tostring(config.dump_stat),
		tostring(config.dump_target),
		tostring(config.custom_stats_enabled),
		tostring(config.cap_by_dockets),
		tostring(config.docket_cap),
		tostring(config.cap_by_max_purchases),
		tostring(config.max_purchases),
		tostring(config.best_candidate_fallback),
		tostring(config.defer_bad_weapon_processing),
		tostring(config.consecrate_transcendent),
		tostring(config.level_mastery_20),
		tostring(config.request_mode),
		tostring(config.upgrade_expertise_500),
		tostring(config.reuse_inventory_base),
		tostring(config.include_favorite_inventory_bases),
		tostring(config.craft_duplicate_completed_queued_weapons),
	}

	for index = 1, 5 do
		local target = config.custom_stat_targets and config.custom_stat_targets[index]
		fields[#fields + 1] = type(target) == "table" and table.concat({ tostring(target.name), tostring(target.display_name_key), tostring(target.value) }, ":") or tostring(target)
	end

	return table.concat(fields, "|")
end

function MasteryPolicy.wallet_values(snapshot)
	local currencies = snapshot and snapshot.wallets and snapshot.wallets.currencies or {}

	return {
		credits = tonumber(currencies.credits and currencies.credits.amount) or 0,
		diamantine = tonumber(currencies.diamantine and currencies.diamantine.amount) or 0,
		plasteel = tonumber(currencies.plasteel and currencies.plasteel.amount) or 0,
	}
end

function MasteryPolicy.wallet_consumption(start_wallet, current_wallet)
	start_wallet = start_wallet or {}
	current_wallet = current_wallet or {}

	return {
		credits = math.max(0, (tonumber(start_wallet.credits) or 0) - (tonumber(current_wallet.credits) or 0)),
		diamantine = math.max(0, (tonumber(start_wallet.diamantine) or 0) - (tonumber(current_wallet.diamantine) or 0)),
		plasteel = math.max(0, (tonumber(start_wallet.plasteel) or 0) - (tonumber(current_wallet.plasteel) or 0)),
	}
end

return MasteryPolicy
