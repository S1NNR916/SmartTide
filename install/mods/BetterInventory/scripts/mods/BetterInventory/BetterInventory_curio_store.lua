-- Curio storefront boundary and candidate-scan domain. Stateless by design:
-- snapshots/tokens/cancellation remain owned by the acquisition orchestrator.
local CurioStore = {}
local dependencies = {}
-- Bounds unreadable-offer log lines per scan (was an undefined global here).
local MAX_OFFER_ERROR_LOGS_PER_SCAN = 5

local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local Promise = require("scripts/foundation/utilities/promise")
local StoreNames = require("scripts/settings/backend/store_names")
local CurioValues = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_values")

CurioStore.configure = function(options)
	dependencies = type(options) == "table" and options or {}
end

local function callback(name, ...)
	local fn = dependencies[name]

	if type(fn) == "function" then
		return fn(...)
	end
end

local function error_text(value)
	return callback("error_text", value) or tostring(value or "unknown error")
end

local function log_info(mod, message)
	return callback("log_info", mod, message)
end

local function log_diagnostic(mod, message)
	return callback("log_diagnostic", mod, message)
end

local function log_scan_summary(mod, diagnostics)
	return callback("log_scan_summary", mod, diagnostics)
end

local function count_exclusion(diagnostics, reason)
	return callback("count_exclusion", diagnostics, reason)
end

local function new_scan_diagnostics()
	return callback("new_scan_diagnostics")
end

local function profile_label(profile)
	return callback("profile_label", profile)
end

local function archetype_name(profile)
	return callback("archetype_name", profile)
end

local function character_name(profile)
	return callback("character_name", profile)
end

local function localized_class_name(profile)
	return callback("localized_class_name", profile)
end

local function profile_is_enabled(mod, profile)
	return callback("profile_is_enabled", mod, profile)
end

local function cache_profiles(mod, profiles)
	return callback("cache_profiles", mod, profiles)
end

local function server_time()
	return callback("server_time")
end

local function sane_rotation_boundary(value, now)
	return callback("sane_rotation_boundary", value, now)
end

local function application_time()
	return callback("application_time")
end

local function rejected(reason)
	return callback("rejected", reason)
end

local function rotation_pending(reason)
	return callback("rotation_pending", reason)
end

local function context_is_current(mod, token)
	return callback("context_is_current", mod, token)
end

local function call_promise(object, method, ...)
	return callback("call_promise", object, method, ...)
end

local function track_read_promise(promise)
	return callback("track_read_promise", promise)
end

local mod=get_mod("BetterInventory")
local root="BetterInventory/scripts/mods/BetterInventory/"
local StoreRoutes=mod:io_dofile(root.."BetterInventory_store_routes")
local Collection=mod:io_dofile(root.."policies/curio_collection")
local Inventory=mod:io_dofile(root.."BetterInventory_inventory")
local Acquisition=mod:io_dofile(root.."policies/weapon_acquisition")
local Weapon=Inventory.weapon
local Reserve=Inventory.reserve
local Craft=Inventory.craft
local XP=Inventory.xp
CurioStore.inventory=Inventory
CurioStore.better_curio=Collection.keeper_priority31

local PRIMARY_TRAITS = {
	gadget_innate_health_increase = {
		color_default = {235, 85, 85},
		color_prefix = "curio_health_color",
		minimum_roll_default = 0,
		minimum_roll_setting_id = "automatic_curio_min_health",
		setting_id = "automatic_curio_buy_health",
		label_id = "automatic_curio_health",
		unit = "%",
	},
	gadget_innate_toughness_increase = {
		color_default = {105, 200, 235},
		color_prefix = "curio_toughness_color",
		minimum_roll_default = 0,
		minimum_roll_setting_id = "automatic_curio_min_toughness",
		setting_id = "automatic_curio_buy_toughness",
		label_id = "automatic_curio_toughness",
		unit = "%",
	},
	gadget_innate_max_wounds_increase = {
		color_default = {190, 105, 230},
		color_prefix = "curio_wound_color",
		setting_id = "automatic_curio_buy_wounds",
		label_id = "automatic_curio_wounds",
		unit = "",
	},
	gadget_stamina_increase = {
		color_default = {235, 205, 80},
		color_prefix = "curio_stamina_color",
		minimum_roll_default = 0,
		minimum_roll_setting_id = "automatic_curio_min_stamina",
		setting_id = "automatic_curio_buy_stamina",
		label_id = "automatic_curio_stamina",
		unit = "",
	},
}

local function primary_trait(item)
	local traits = item and item.traits

	if type(traits) ~= "table" then
		return
	end

	for index = 1, #traits do
		local entry = traits[index]
		local trait_name, value = CurioValues.resolve(entry)
		local config = trait_name and PRIMARY_TRAITS[trait_name]

		if config then
			return trait_name, value, config
		end
	end
end

-- V4.5.9 progressive Curio policy: God Stat Checker is authoritative for the
-- displayed primary roll. Automatic processing never rewrites Curio perks.
local function god_stat_checker()
	local resolver = get_mod
	if type(resolver) ~= "function" then return nil end
	local ok, checker = pcall(resolver, "god_stat_checker")
	if not ok or type(checker) ~= "table" or type(checker.get_verdict_for_archetype) ~= "function" then
		return nil
	end
	return checker
end

local function curio_verdict(item, archetype)
	local checker = god_stat_checker()
	if not checker or type(item) ~= "table" or item.item_type ~= "GADGET" then return nil end
	local ok, value = pcall(checker.get_verdict_for_archetype, item, archetype)
	return ok and type(value) == "table" and value or nil
end

local function curio_is_godroll(verdict)
    if type(verdict) ~= 'table' or verdict.curio ~= true then return nil end
    if verdict.wounds == true then return true end
    local index = tonumber(verdict.matched_index)
    if verdict.status == 'god' and index == 1 then return true end
    if verdict.status == 'god_alt' and index and index == index and index < math.huge and index >= 3 then return false end
    return nil
end

local function curio_variant_id(item)
    return Collection.variant(item) or "?"
end

local function item_level(item)
	if not item or type(Items.expertise_level) ~= "function" then
		return
	end

	local success, level = pcall(Items.expertise_level, item, true)

	return success and tonumber(level) or nil
end

local function owned_target_count(mod)
	return math.clamp(math.floor(tonumber(mod:get("automatic_curio_owned_target_per_stat")) or 3), 0, 10)
end

local function curio_filter_snapshot(mod)
	local filters = {
		minimum_item_level = math.clamp(math.floor(tonumber(mod:get("automatic_curio_min_item_level")) or 0), 0, 500),
	}

	for trait_name, config in pairs(PRIMARY_TRAITS) do
		if mod:get(config.setting_id) ~= false then
			filters[trait_name] = config.minimum_roll_setting_id and math.clamp(tonumber(mod:get(config.minimum_roll_setting_id)) or config.minimum_roll_default, 0, 100) or true
		end
	end

	return filters
end


local function curio_info(item,arch)
    local trait,value=primary_trait(item)
    return trait,value,item_level(item),curio_is_godroll(curio_verdict(item,arch)),curio_variant_id(item)
end
function CurioStore.confirmed_curio(item)
    return curio_is_godroll(curio_verdict(item,nil))==true
end
local function owned_curio_policy(mod,s,tick)
    s.target=Collection.COLLECTION_TARGET
    s.basic_target=math.min(s.target,owned_target_count(mod))
    s.buckets={}
    for owner,g in pairs(s.gadgets) do
        tick()
        local bucket={owned_total=0,godroll_variants={}}
        s.buckets[owner]=bucket
        for _,e in ipairs(g.all) do
            if not s.pending[e.gear_id] and e.is_godroll~=nil then
                bucket.owned_total=bucket.owned_total+1
                if e.is_godroll and e.variant_id and e.variant_id~="?" then
                    local v=bucket.godroll_variants
                    v[e.variant_id]=(v[e.variant_id] or 0)+1
                end
            end
        end
    end
    return s
end

local function candidate_improves_owned(c,s)
    if not c or not s then return false end
    if c.kind=="curio" then
        return Collection.should_buy(c,s,s.buckets[c.character_id])
    end
    if c.kind=="fodder" then return s.frontier.paid and c.track and s.frontier.needs[c.track]~=nil end
    local key=c.character_id.."|"..c.pattern
    return not s.unknown[key] and Weapon.choose(c,s.groups[key])
end
local function record_owned_candidate(c,s)
    if c.kind~="curio" then return end
    local bucket=s.buckets[c.character_id]
    bucket.owned_total=bucket.owned_total+1
    if c.curio_is_godroll then
        local v=bucket.godroll_variants
        v[c.curio_variant_id]=(v[c.curio_variant_id] or 0)+1
    end
end
local function offer_is_active(offer)
	if not offer or type(offer) ~= "table" then
		return false
	end

	if type(offer.state) == "string" and offer.state ~= "active" then
		return false
	end

	if type(offer.is_valid_at) == "function" then
		local now = server_time()

		if now then
			local success, valid = pcall(offer.is_valid_at, offer, now)

			if not success or not valid then
				return false
			end
		end
	elseif type(offer.price) == "table" then
		local now = server_time()

		if now then
			local valid_from = offer.price.validFrom and tonumber(offer.price.validFrom)
			local valid_to = offer.price.validTo and tonumber(offer.price.validTo)

			if (offer.price.validFrom ~= nil and not valid_from) or (offer.price.validTo ~= nil and not valid_to) then
				return false
			end

			if (valid_from and now <= valid_from) or (valid_to and now >= valid_to) then
				return false
			end
		end
	end

	return true
end

local function log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, result)
	log_diagnostic(mod, string.format(
		"%s Curio offer %s: item_level=%s, primary_trait=%s, primary_value=%s; %s.",
		profile_label(profile),
		tostring(offer_id or "?"),
		tostring(level or "?"),
		tostring(trait_name or "?"),
		tostring(trait_value or "?"),
		result
	))
end

local function curio_offer(mod, profile, offer, diagnostics, filters)
	local sku = offer and offer.sku
	local description = offer and offer.description
	local offer_id = offer and (offer.offerId or offer.price and offer.price.id)
	local price = offer and offer.price and offer.price.amount

	if diagnostics then
		diagnostics.offers = diagnostics.offers + 1
	end

	if not offer_is_active(offer) or not sku or sku.category ~= "item_instance" or type(description) ~= "table" or not offer_id or type(price) ~= "table" then
		return
	end

	-- v4.6: the store may advertise a virtual/random offer. Passing it to
	-- MasterItems produces repeated cache errors; no real gear is associated.
	if description.id == "random-item" then
		return
	end

	local resolved, item = pcall(MasterItems.get_store_item_instance, description)

	if not resolved or not item or item.item_type ~= "GADGET" then
		return
	end

	if diagnostics then
		diagnostics.curios = diagnostics.curios + 1
	end

	local level = item_level(item)

	filters = filters or curio_filter_snapshot(mod)
	local minimum_level = filters.minimum_item_level

	if not level then
		count_exclusion(diagnostics, "unreadable_item_level")

		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, nil, nil, "excluded: unreadable item level")
		end

		return
	elseif level < minimum_level then
		count_exclusion(diagnostics, "below_minimum_level")

		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, nil, nil, "excluded: below configured minimum " .. tostring(minimum_level))
		end

		return
	end

	local trait_name, trait_value, trait_config = primary_trait(item)

	if not trait_name or not trait_config then
		count_exclusion(diagnostics, "unsupported_primary_trait")

		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, "excluded: unsupported or unreadable primary trait")
		end

		return
	end

	local primary_filter = filters[trait_name]

	if not primary_filter then
		count_exclusion(diagnostics, "primary_type_disabled")

		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, "excluded: primary type disabled")
		end

		return
	end

	if trait_value == nil then
		count_exclusion(diagnostics, "unreadable_primary_value")
		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, "excluded: unreadable primary value")
		end
		return
	end

	-- Progressive v4.5.9 defaults are zero, so every readable roll can compete
	-- for the top-three pool. A user-specified higher minimum remains respected.
	if type(primary_filter) == "number" and trait_value < primary_filter then
		count_exclusion(diagnostics, "below_primary_minimum")
		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, "excluded: below configured primary minimum " .. tostring(primary_filter))
		end
		return
	end

	local amount = tonumber(price.amount)
	local currency = price.type

	if not amount or amount < 0 or type(currency) ~= "string" then
		count_exclusion(diagnostics, "invalid_price")

		if diagnostics then
			log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, "excluded: invalid price")
		end

		return
	end

	local verdict = curio_verdict(item, archetype_name(profile))
	local perfect = curio_is_godroll(verdict)
	local variant_id = curio_variant_id(item)

	if diagnostics then
		diagnostics.eligible = diagnostics.eligible + 1
		log_curio_evaluation(mod, profile, offer_id, level, trait_name, trait_value, string.format("eligible %s at %s %s", perfect and "GodRoll" or "progressive", tostring(amount), currency))
	end

	return {
		archetype = archetype_name(profile),
		character_id = profile.character_id,
		character_name = character_name(profile),
		class_name = localized_class_name(profile),
		currency = currency,
		gear_id = description.gear_id or description.gearId,
		item_level = math.floor(level + 0.5),
		kind = "curio",
		offer = offer,
		offer_id = offer_id,
		price = amount,
		primary_config = trait_config,
		primary_trait = trait_name,
		primary_value = trait_value,
		curio_is_godroll = perfect,
		curio_variant_id = variant_id,
        curio_master_id = item.name or item.id or description.id,
        rarity = tonumber(item.rarity),
		curio_verdict = verdict,
		profile = profile,
	}
end
local function candidate_key(candidate)
	return StoreRoutes.key(candidate)
end

function CurioStore.offer_processed(processed, candidate)
    local key = candidate_key(candidate)
    local row = processed[key]
    if type(row) ~= "table" then return row ~= nil end
    if row.status == "in_flight" then return true end
    local now = server_time()
    local expiry = tonumber(row.valid_to)
    local first, last = tonumber(candidate.valid_from), tonumber(candidate.valid_to)
    if expiry and now and now >= expiry and
        (first and first >= expiry or last and last > expiry) then
        processed[key] = nil
        return false
    end
    return true
end

function CurioStore.mark_offer(processed, candidate, status)
    processed[candidate_key(candidate)] = {
        status=status, valid_from=candidate.valid_from, valid_to=candidate.valid_to,
    }
end
local function store_method_for_profile(profile, route)
	local store_interface = Managers and Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.store
	local kind = StoreRoutes.kind(route)
    local by_archetype = kind and StoreNames and StoreNames.by_archetype and StoreNames.by_archetype[kind]
	local method_name = by_archetype and by_archetype[archetype_name(profile)]
	local method = method_name and store_interface and store_interface[method_name]

	return store_interface, method
end

local function fetch_storefront(profile, route)
	local store_interface, method = store_method_for_profile(profile, route)

	if not method then
		return rejected("no " .. tostring(StoreRoutes.kind(route) or "invalid") .. " storefront mapping for " .. tostring(archetype_name(profile)))
	end

    return track_read_promise(call_promise(store_interface, method, application_time(), profile.character_id))
end

local function observed_rotation_boundary(storefront)
	local now = server_time()
	local data = storefront and storefront.data
	local boundary

	local function consider(value)
		local candidate = sane_rotation_boundary(value, now)

		if candidate and (not boundary or candidate < boundary) then
			boundary = candidate
		end
	end

	consider(data and data.currentRotationEnd)
	consider(data and data.catalog and data.catalog.validTo)

	local offers = data and data.personal

	if type(offers) == "table" then
		for index = 1, #offers do
			consider(offers[index] and offers[index].price and offers[index].price.validTo)
		end
	end

	return boundary
end

local function rotation_boundary_compatible(current_boundary, observed_boundary, missing_metadata)
	if not observed_boundary then
		return current_boundary == nil, current_boundary, true
	end

	if missing_metadata or current_boundary and observed_boundary ~= current_boundary then
		return false, current_boundary, missing_metadata
	end

	return true, current_boundary or observed_boundary, false
end


local function price_valid(offer,now)
    if not now or type(offer)~="table" or not offer_is_active(offer) then return false end
    local price=offer.price
    local front=offer._store_front
    local data=front and front.data
    local expiry=data and (data.currentRotationEnd or data.catalog and data.catalog.validTo)
    if expiry and (not tonumber(expiry) or tonumber(expiry)<=now) then return false end
    return price and price.amount and (not price.validFrom or tonumber(price.validFrom) and now>tonumber(price.validFrom))
        and (not price.validTo or tonumber(price.validTo) and now<tonumber(price.validTo))
end
CurioStore.price_valid=price_valid

local function brunt_description(d,p)
    local choices=d.lootChoices or d.loot_choices
    if not choices then return d end
    if type(choices)~="table" or #choices~=1 or type(choices[1])~="string" then return end
    local master=choices[1]
    local ok,unlocks=pcall(require,"scripts/settings/weapon_unlock/weapon_unlock_settings")
    local levels=ok and unlocks[archetype_name(p)]
    for level,items in pairs(levels or {}) do
        if tonumber(level) and tonumber(level)<=(p.current_level or 0) and table.contains(items,master) then
            -- Brunt's single lootChoice identifies the family. It does
            -- not supply the actual roll, rarity or starting Power.
            local stats=d.overrides
            if type(stats)~="table" or not stats.base_stats or not stats.rarity or not stats.baseItemLevel then return end
            return {id=master,overrides=table.clone(stats),gear_id=d.gear_id or d.gearId}
        end
    end
end

local function normalized_offer(mod,p,offer,diagnostics,route,s)
    if not price_valid(offer,server_time()) or not offer.sku then return end
    local offer_id=offer.offerId or offer.price.id
    if not offer_id or offer._is_personal and not offer.offerId then return end
    local d=offer.description
    if type(d)~="table" or offer.sku.category~="item_instance" then return end
    local owner=p.character_id
    local front=offer._store_front
    if not front or front.character_id~=owner or tostring(front.account_id)~=s.account then return end
    local kind=StoreRoutes.kind(route)
    if kind=="credit_goods" then d=brunt_description(d,p) end
    if not d or not d.id or d.id=="random-item" or kind=="mark" and (d.lootChoices or d.loot_choices) then return end
    local catalogue_name=StoreRoutes.catalogue(route)
    local amount=offer.price.amount
    local price=tonumber(amount.discounted_price or amount.amount)
    if not price or price<0 or price>=math.huge or price%1~=0 then return end
    local item=MasterItems.get_store_item_instance(d)
    if not item or not item.name or not Weapon.allowed(item,p) or (item.characterLevel or 0)>(p.current_level or 0) then return end
    local c
    if item.item_type=="GADGET" then
        c=curio_offer(mod,p,offer,diagnostics)
        if not c or c.curio_is_godroll==nil or kind=="mark" and not c.curio_is_godroll then return end
        c.purchase_approved=true
        c.native_buy_qualified36=kind=="credit"
    elseif mod:get("automatic_curio_godroll_enabled")==true and (item.item_type=="WEAPON_MELEE" or item.item_type=="WEAPON_RANGED")
        and item.parent_pattern and item.weapon_template and type(item.base_stats)=="table" and #item.base_stats==5 then
        local power=Craft.displayed_power(item)
        if not power then return end
        local g=s.groups[owner.."|"..item.parent_pattern]
        local marks=g and g.marks or Weapon.marks(s.tracks and s.tracks[item.parent_pattern],p)
        c={item=item,store_item=item,archetype=archetype_name(p),profile=p,character_id=owner,character_name=character_name(p),
            class_name=localized_class_name(p),weapon_name=Weapon.name(item),gear_id=d.gearId or d.gear_id,weapon_template=item.weapon_template,
            weapon_family=Weapon.family(item),rarity=tonumber(item.rarity),item_level=power,offer=offer,offer_id=offer_id}
        Weapon.grade(c,marks,false)
        c.kind=c.strict or next(c.targets) and true
        if c.kind then
            c.kind="godroll"
            c.source_strict37=c.strict
            c.verdict_status=c.strict and "god" or "PROJECTED_TARGET_CANDIDATE"
            c.matched_index=c.strict and 1 or nil
        elseif c.ordinary and s.frontier.paid and kind~="mark" then
            c.kind="fodder"
        else return end
    else return end
    c.price,c.currency=price,amount.type
    c.store_kind,c.store_catalogue=kind,catalogue_name
    c.valid_from,c.valid_to=tonumber(offer.price.validFrom),tonumber(offer.price.validTo)
    c.valid_to=c.valid_to or tonumber(front.data.currentRotationEnd or front.data.catalog and front.data.catalog.validTo)
    c.master_id=item.name
    local data=front.data or {}
    c.identity=table.concat({tostring(data.name),tostring(data.catalog and data.catalog.id),tostring(offer.price.id),
        tostring(c.offer_id),tostring(c.valid_from),tostring(c.valid_to),tostring(item.name),tostring(c.item_level),
        tostring(price),tostring(c.currency)},"|")
    if not StoreRoutes.apply(c,route,StoreRoutes.allowed(mod,p)) then return end
    if c.kind=="fodder" then
        local need=s.frontier.needs[c.pattern]
        if not need or need.entry.owner~=owner or need.entry.migration_pending then return end
        local keeper=need.entry.group.best[c.template]
        if not keeper or not keeper.strict or not c.rarity or s.pending[need.entry.gear_id] then return end
        local cap=Craft.validate_costs(Craft.empowerment_costs(need.entry.item,need.entry.power,need.target,need.next_cap,need.maximum))
        local prep=c.rarity<s.rules.min_rarity and Craft.validate_costs(Craft.rarity_costs(item)) or nil
        if not XP.paid_offer(c,need,s.rules,s.wallets[owner],Reserve,cap,prep) then return end
    elseif c.kind=="godroll" then
        c.quote=Acquisition.completion_cost43(item,price,amount.type)
    end
    if not candidate_improves_owned(c,s) then return end
    return c
end

local function read_optional(p)
    local promise=Promise.new()
    local state=dependencies.state
    state.optional=state.optional or {}
    state.optional[promise]=application_time()+8
    local function finish(value)
        if state.optional and state.optional[promise] then
            state.optional[promise]=nil
            promise:resolve(value or false)
        end
    end
    p:next(finish):catch(function() finish(false) end)
    return promise
end
CurioStore.read_optional=read_optional
function CurioStore.step(state)
    local now=application_time()
    for promise,deadline in pairs(state.optional or {}) do
        if now>=deadline then state.optional[promise]=nil promise:resolve(false) end
    end
    local work=state.work
    if not work then return end
    if work.token~=state.token then state.work=nil return end
    work.deadline=now+0.0025
    local ok,result=coroutine.resume(work.thread)
    if not ok or coroutine.status(work.thread)=="dead" then
        state.work=nil
        if ok then work.promise:resolve(result) else work.promise:reject(result) end
    end
end
local function sliced(state,token,fn)
    local work={token=token,promise=Promise.new()}
    local count=0
    work.thread=coroutine.create(function()
        return fn(function()
            count=count+1
            if count>=64 or application_time()>=work.deadline then count=0 coroutine.yield() end
        end)
    end)
    state.work=work
    return work.promise
end
local function optional_call(obj,method,...)
    if not obj or type(obj[method])~="function" then return Promise.resolved(false) end
    return read_optional(track_read_promise(call_promise(obj,obj[method],...)))
end
local function wallet_for(s,owner,account,personal)
    local wallet=Reserve.owner_wallet_rows71(account or {},personal or {},owner)
    if not wallet then return end
    return wallet
end
function CurioStore.wallet(s,owner)
    local w=Managers.backend.interfaces.wallet
    return Promise.all(optional_call(w,"account_wallets"),optional_call(w,"character_wallets",owner)):next(function(rows)
        if not rows[1] and not rows[2] then return false end
        return wallet_for(s,owner,rows[1],rows[2]) or false
    end)
end

local function candidate_less(a,b)
    if a.rank~=b.rank then return a.rank<b.rank end
    if a.kind~=b.kind then return a.kind<b.kind end
    if a.currency~=b.currency then
        return a.currency=="credits"
    end
    if a.kind=="fodder" or a.kind=="godroll" then
        local x,y=a.unit or a.quote,b.unit or b.quote
        if x and y and a.currency==b.currency then
            local d=Acquisition.compare_costs43(x,y,true,a.priority,a.wallet,a.floor)
            if d and d~=0 then return d<0 end
        elseif x and not y then return true elseif not x and y then return false end
    end
    if a.item_level~=b.item_level then return a.item_level>b.item_level end
    if a.currency==b.currency and a.price~=b.price then return a.price<b.price end
    return candidate_key(a)<candidate_key(b)
end

local function scan_candidates(mod,token,minimum_rotation_boundary_ms,processed_offer_keys)
    local ds=Managers.data_service
    local state=dependencies.state
    local revision=dependencies.guard.revision()
    local profiles_service=ds.profiles
    if not profiles_service or type(profiles_service.fetch_all_profiles)~="function" then
        return rejected("ProfilesService.fetch_all_profiles is unavailable")
    end
    local profiles=read_optional(track_read_promise(call_promise(profiles_service,profiles_service.fetch_all_profiles)))
    local mastery=optional_call(ds.mastery,"get_all_masteries")
    local requests={profiles,mastery}
    local crafting=Managers.backend.interfaces.crafting
    if crafting and mod:get("enable_automatic_curio_acquisition")==true then
        for _,name in ipairs({"crafting_costs","sacrifice_mastery_costs","traits_mastery_costs"}) do
            local ok,v=pcall(crafting[name],crafting)
            if not ok or not v or type(v)=="table" and not next(v) then requests[#requests+1]=optional_call(crafting,"refresh_"..name) end
        end
    end
    return Promise.all(unpack(requests)):next(function(rows)
        if not context_is_current(mod,token) then return rejected("context") end
        local result=rows[1]
        if not result or type(result.profiles)~="table" or type(result.gear)~="table" then
            if type(rows[2])~="table" then return rejected("inventory") end
            return sliced(state,token,function(tick)
                local s={account=state.account_key,claims_only=true,tracks=rows[2],hold_claim={},
                    eligible={},candidates={},revision=revision}
                s.actions=Inventory.actions(mod,s,tick)
                return s
            end)
        end
        cache_profiles(mod,result.profiles)
        return sliced(state,token,function(tick)
            local s=Inventory.snapshot(mod,result,rows[2] or nil,state,profile_is_enabled,curio_info,tick)
            s.diagnostics=new_scan_diagnostics()
            s.diagnostics.profiles=#result.profiles
            s.diagnostics.enabled_profiles=#s.eligible
            s.diagnostics.logging=mod:get("automatic_curio_diagnostic_logging")==true
            s.revision=revision
            s.actions=Inventory.actions(mod,s,tick)
            s.profile=s.eligible[1+(state.profile_cursor or 0)%math.max(1,#s.eligible)]

            if mod:get("enable_automatic_curio_acquisition")==true then owned_curio_policy(mod,s,tick) end
            return s
        end)
    end):next(function(s)
        if not context_is_current(mod,token) then return rejected("context") end
        local p=s.profile
        if not p or not s.target then return s end
        local now=server_time()
        state.catalogue_rest=state.catalogue_rest or {}
        local rest=state.catalogue_rest[p.character_id]
        if rest and now and now<rest and mod:get("automatic_curio_once_per_store_rotation")~=false
            and not s.frontier.paid and state.catalogue_revision==revision then return s end
        if now and state.catalogue_until and now>=state.catalogue_until and mod:get("automatic_curio_rescan_on_store_refresh")==false then return s end
        local requests={CurioStore.wallet(s,p.character_id)}
        local routes={{store_kind="credit"},{store_kind="credit_goods"}}
        if StoreRoutes.allowed(mod,p) then routes[#routes+1]={store_kind="mark"} end
        for _,r in ipairs(routes) do requests[#requests+1]=read_optional(fetch_storefront(p,r)) end
        return Promise.all(unpack(requests)):next(function(rows)
            if not context_is_current(mod,token) then return rejected("context") end
            return sliced(state,token,function(tick)
                local seen={}
                local wallet=rows[1]
                local complete=wallet and true or false
                local eligible_unprocessed=false
                s.wallets[p.character_id]=wallet
                for i,r in ipairs(routes) do
                    local front=rows[i+1]
                    if not front or not front.data then complete=false end
                    if front and front.data then
                        s.diagnostics.storefronts=s.diagnostics.storefronts+1
                        if r.store_kind=="credit" then s.rotation_boundary_ms=observed_rotation_boundary(front) end
                        local catalogues=r.store_kind=="mark" and StoreRoutes.mark_catalogues or {StoreRoutes.catalogue(r)}
                        for _,name in ipairs(catalogues) do
                            local route={store_kind=r.store_kind,store_catalogue=name}
                            for _,offer in ipairs(front.data[name] or {}) do
                                tick()
                                local ok,c=pcall(normalized_offer,mod,p,offer,s.diagnostics,route,s)
                                if not ok then s.diagnostics.offer_errors=s.diagnostics.offer_errors+1 end
                                if not ok and s.diagnostics.offer_errors_logged<MAX_OFFER_ERROR_LOGS_PER_SCAN then
                                    s.diagnostics.offer_errors_logged=s.diagnostics.offer_errors_logged+1
                                    log_info(mod,"Unreadable offer: "..error_text(c))
                                end
                                if ok and c then
                                    local k=candidate_key(c)
                                    local reserve=Reserve.policy_for_purchase(c)
                                    local blocked=CurioStore.offer_processed(processed_offer_keys,c)
                                    if not blocked then eligible_unprocessed=true end
                                    if not seen[k] and not blocked and (not wallet or wallet[c.currency]==nil
                                        or Reserve.can_spend_single_for(c.currency,wallet[c.currency],c.price,reserve,c)) then
                                        seen[k]=true
                                        c.wallet,c.priority,c.floor=wallet,s.priority,s.floor
                                        c.rank=c.kind=="fodder" and 5 or c.kind=="curio" and (c.curio_is_godroll and 2 or 3)
                                            or c.acquisition_reason=="missing_mk" and 1 or 4
                                        s.candidates[#s.candidates+1]=c
                                    end
                                end
                            end
                        end
                    end
                end
                if now and complete and not eligible_unprocessed and #s.candidates==0 and s.rotation_boundary_ms then
                    if state.catalogue_revision~=revision then state.catalogue_rest={} end
                    state.catalogue_revision=revision
                    state.catalogue_rest[p.character_id]=s.rotation_boundary_ms
                end
                state.catalogue_until=state.catalogue_until or s.rotation_boundary_ms
                -- Use the same order for every comparison in this sort.
                local pressure={plasteel=0,diamantine=0}
                if wallet and s.priority~="plasteel_first" and s.priority~="diamantine_first" then
                    for _,c in ipairs(s.candidates) do
                        local costs=c.cost or c.quote
                        if costs then
                            for k in pairs(pressure) do
                                local floor=c.kind=="fodder" and Reserve.floor("RESERVE_MASTERY_POWER_CAP")[k] or s.floor[k]
                                pressure[k]=math.max(pressure[k],(costs[k] or 0)/math.max(1,(wallet[k] or 0)-floor))
                            end
                        end
                    end
                    local first=pressure.diamantine>pressure.plasteel and "diamantine_first" or "plasteel_first"
                    for _,c in ipairs(s.candidates) do c.priority=first end
                end
                log_scan_summary(mod,s.diagnostics)
                table.sort(s.candidates,candidate_less)
                return s
            end)
        end)
    end):next(function(s)
        return {owned_policy=s,candidates=s.candidates,rotation_boundary_ms=s.rotation_boundary_ms}
    end)
end
CurioStore.scan_candidates=scan_candidates
CurioStore.fetch_storefront=fetch_storefront
CurioStore.normalized_offer=normalized_offer
CurioStore.primary_trait=primary_trait
CurioStore.item_level=item_level
CurioStore.observed_rotation_boundary=observed_rotation_boundary
CurioStore.rotation_boundary_compatible=rotation_boundary_compatible
CurioStore.candidate_key=candidate_key
CurioStore.candidate_improves_owned=candidate_improves_owned
CurioStore.record_owned_candidate=record_owned_candidate
CurioStore._test={owned_curio_policy=owned_curio_policy,normalized_offer=normalized_offer,candidate_less=candidate_less}
return CurioStore
