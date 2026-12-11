-- Curio storefront boundary and candidate-scan domain. Stateless by design:
-- snapshots/tokens/cancellation remain owned by the acquisition orchestrator.
local CurioStore = {}
local dependencies = {}

local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local Promise = require("scripts/foundation/utilities/promise")
local StoreNames = require("scripts/settings/backend/store_names")
local CurioValues = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_values")
local GodrollStore = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_store")
local StoreRoutes = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_store_routes")
local CurioCollection51 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_collection51")

if type(GodrollStore) ~= "table" then
	GodrollStore = {
		configure = function() end,
		owned_policy = function() return { family_counts = {}, family_capacities = {}, families = {}, variants = {}, family_entries = {}, replacement_families = {}, godroll_ids = {} } end,
		normalized_offer = function() return nil end,
		candidate_improves_owned = function() return true end,
		record_owned_candidate = function() end,
		favorite_owned = function() return 0 end,
		cleanup_candidates = function() return {} end,
	}
end

CurioStore.configure = function(options)
	dependencies = type(options) == "table" and options or {}

	if type(GodrollStore.configure) == "function" then
		GodrollStore.configure(dependencies)
	end
end

local function callback(name, ...)
	local fn = dependencies[name]

	if type(fn) == "function" then
		return fn(...)
	end
end

-- Snapshot only after normalization and route selection. Native descriptions
-- can be shared tables; hashing them again later cannot recover the scan value.
local function capture_native_offer(candidate,mod)
    if type(candidate) ~= "table" then return candidate end
    if candidate.store_kind==nil then candidate.store_kind="credit";candidate.store_catalogue="personal" end
    if type(MasterItems.get_cached_version) == "function" then
        local ok, version = pcall(MasterItems.get_cached_version)
        if ok and (type(version) == "string" or type(version) == "number") then
            candidate._native_master_data_version = version
        end
    end
    local diagnostic=mod and type(mod.get)=="function" and mod:get("automatic_curio_diagnostic_logging")==true
    local fingerprint,components,summary=callback("offer_fingerprint",candidate,diagnostic and true or "summary")
    candidate._native_offer_fingerprint=fingerprint or false
    candidate._native_offer_components=diagnostic and components or nil
    candidate._native_offer_summary=diagnostic and summary or components
    -- Keep the immutable native transaction comparison from the first scan;
    -- a later mutation of the shared Offer table cannot recreate this value.
    candidate._native_transaction_fingerprint=callback("offer_transaction_fingerprint",candidate) or false
    return candidate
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
-- displayed primary roll.  Perks are intentionally not part of the GodRoll
-- verdict; they can be rebuilt later before an equipped replacement is committed.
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
	if type(item) ~= "table" then return "?" end
	return tostring(item.name or item.id or item.master_id or "?")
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

local function insert_progressive_roll(entries, primary_value, level, target)
	if target <= 0 or primary_value == nil then return false end
	entries[#entries + 1] = {
		primary_value = tonumber(primary_value) or 0,
		item_level = math.floor((tonumber(level) or 0) + 0.5),
	}
	table.sort(entries, function(left, right)
		if left.primary_value ~= right.primary_value then return left.primary_value > right.primary_value end
		return left.item_level > right.item_level
	end)
	while #entries > target do table.remove(entries) end
	return true
end

local function profile_map(profiles)
	local out = {}
	for _, profile in ipairs(type(profiles) == "table" and profiles or {}) do
		if profile and profile.character_id then out[tostring(profile.character_id)] = profile end
	end
	return out
end

local function known_non_curio(raw_gear, definitions)
	if getmetatable(raw_gear) ~= nil then return false end
	local instance = rawget(raw_gear, "masterDataInstance")
	if type(instance) ~= "table" or getmetatable(instance) ~= nil then return false end
	local master_id = rawget(instance, "id")
	if type(master_id) ~= "string" then return false end
	local master = rawget(definitions, master_id)
	local item_type = type(master) == "table" and rawget(master, "item_type")
	local overrides = rawget(instance, "overrides")

	-- Native materialization uses this definition, then merges the gear overrides.
	-- Missing definitions can fall back by slot and still need native resolution.
	return type(item_type) == "string" and item_type ~= "GADGET"
		and (not overrides or type(overrides) == "table" and getmetatable(overrides) == nil
			and rawget(overrides, "item_type") == nil)
end

CurioStore.known_non_curio = known_non_curio

local function owned_curio_policy(mod, gear, profiles, filters,tick75)
	local target = owned_target_count(mod)
	local policy = {
		target = target,
		progressive = {},
		owned_totals = {},
		godroll_totals = {},
		godroll_variants = {},
		wounds_unlocked = {},
		catalogue = {},
	}
	if target == 0 then return policy end
	if type(gear) ~= "table" then return nil, "profile scan returned no authoritative gear list" end

	local profiles_by_id = profile_map(profiles)
	local seen_gear31={}
	-- Use the native backend master-data catalogue, not just already owned visuals:
	-- otherwise a single completed variant would unlock Wounds prematurely.
	policy.catalogue = CurioStore.native_curio_catalogue51() or {}
	filters = filters or curio_filter_snapshot(mod)
	local definitions_ok, definitions = pcall(MasterItems.get_cached)
	local can_classify = definitions_ok and type(definitions) == "table"
	local performance = mod._bi_performance74

	for gear_id, raw_gear in pairs(gear) do
        if tick75 then tick75() end
		local character_id = type(raw_gear) == "table" and (raw_gear.characterId or raw_gear.character_id)
		local character_key = character_id and tostring(character_id)
		local profile = character_key and profiles_by_id[character_key]
		local physical_id=type(raw_gear)=='table' and tostring(raw_gear.uuid or raw_gear.gear_id or raw_gear.gearId or gear_id)
		if profile and profile_is_enabled(mod, profile) and physical_id and not seen_gear31[physical_id] then
			seen_gear31[physical_id]=true
			local resolved, item
			if can_classify and known_non_curio(raw_gear, definitions) then
				if performance then performance.curio_non_target_rows = (performance.curio_non_target_rows or 0) + 1 end
			else
				resolved, item = pcall(mod.penance_resolve_item74 or MasterItems.get_item_instance, raw_gear, raw_gear.uuid or raw_gear.gear_id or gear_id)
			end
			if resolved and item and item.item_type == "GADGET" then
				local trait_name, trait_value = primary_trait(item)
				if trait_name and trait_value ~= nil then
					local level = item_level(item) or 0
					local verdict = curio_verdict(item, archetype_name(profile))
					local is_godroll = curio_is_godroll(verdict)
					policy.owned_totals[character_key] = policy.owned_totals[character_key] or {}
					policy.owned_totals[character_key][trait_name] = (policy.owned_totals[character_key][trait_name] or 0) + 1
					policy.progressive[character_key] = policy.progressive[character_key] or {}
					policy.godroll_totals[character_key] = policy.godroll_totals[character_key] or {}
					policy.godroll_variants[character_key] = policy.godroll_variants[character_key] or {}
					if is_godroll then
						policy.godroll_totals[character_key][trait_name] = (policy.godroll_totals[character_key][trait_name] or 0) + 1
						local by_trait = policy.godroll_variants[character_key][trait_name] or {}
						policy.godroll_variants[character_key][trait_name] = by_trait
						local variant = curio_variant_id(item)
						by_trait[variant] = (by_trait[variant] or 0) + 1
					else
						local entries = policy.progressive[character_key][trait_name] or {}
						policy.progressive[character_key][trait_name] = entries
						insert_progressive_roll(entries, trait_value, level, target)
					end
				end
			end
		end
	end
	for character_key, profile in pairs(profiles_by_id) do
		if profile_is_enabled(mod, profile) then
			policy.wounds_unlocked[character_key] = CurioCollection51.wounds_unlocked(policy, character_key)
		end
	end
	return policy
end

local function curio_policy_bucket(candidate, policy)
	local character_id = tostring(candidate and candidate.character_id or "")
	local trait_name = candidate and candidate.primary_trait
	if character_id == "" or not trait_name then return nil end
	local owned = policy and policy.owned_totals and policy.owned_totals[character_id]
	local progressive = policy and policy.progressive and policy.progressive[character_id]
	local totals = policy and policy.godroll_totals and policy.godroll_totals[character_id]
	local variants = policy and policy.godroll_variants and policy.godroll_variants[character_id]
	return {
		progressive = progressive and progressive[trait_name] or {},
		owned_total = owned and owned[trait_name] or 0,
		wounds_unlocked = policy and policy.wounds_unlocked and policy.wounds_unlocked[character_id] == true,
		godroll_total = totals and totals[trait_name] or 0,
		godroll_variants = variants and variants[trait_name] or {},
	}
end

local function curio_candidate_improves_owned(candidate, policy)
	local target = policy and policy.target or 0
	if target == 0 then return true end
	if not candidate or candidate.primary_value == nil then return false end
	local bucket = curio_policy_bucket(candidate, policy)
	if not bucket then return false end

	return CurioCollection51.should_buy(candidate, policy, bucket)
end

local function curio_record_owned_candidate(candidate, policy)
	local target = policy and policy.target or 0
	if target == 0 or not candidate or not candidate.character_id or not candidate.primary_trait then return end
	local character_id = tostring(candidate.character_id)
	policy.owned_totals[character_id] = policy.owned_totals[character_id] or {}
	policy.owned_totals[character_id][candidate.primary_trait] = (policy.owned_totals[character_id][candidate.primary_trait] or 0) + 1
	policy.progressive[character_id] = policy.progressive[character_id] or {}
	policy.godroll_totals[character_id] = policy.godroll_totals[character_id] or {}
	policy.godroll_variants[character_id] = policy.godroll_variants[character_id] or {}
	if candidate.curio_is_godroll == true then
		policy.godroll_totals[character_id][candidate.primary_trait] = (policy.godroll_totals[character_id][candidate.primary_trait] or 0) + 1
		local by_trait = policy.godroll_variants[character_id][candidate.primary_trait] or {}
		policy.godroll_variants[character_id][candidate.primary_trait] = by_trait
		local variant = tostring(candidate.curio_variant_id or "?")
		by_trait[variant] = (by_trait[variant] or 0) + 1
	else
		local entries = policy.progressive[character_id][candidate.primary_trait] or {}
		policy.progressive[character_id][candidate.primary_trait] = entries
		insert_progressive_roll(entries, candidate.primary_value, candidate.item_level, target)
	end
	-- Wounds become eligible only after a fresh authoritative scan; never
	-- unlock based on optimistic in-queue purchases during this rotation.
end

local function candidate_improves_owned(candidate, policy, progression62)
	if candidate and candidate.kind == "godroll" then
		local godroll_policy = type(policy) == "table" and policy.godroll or policy

		return GodrollStore.candidate_improves_owned(candidate, godroll_policy, progression62)
	end

	local curio_policy = type(policy) == "table" and policy.curio or policy

	return curio_candidate_improves_owned(candidate, curio_policy)
end

local function record_owned_candidate(candidate, policy)
	if candidate and candidate.kind == "godroll" then
		local godroll_policy = type(policy) == "table" and policy.godroll or policy

		return GodrollStore.record_owned_candidate(candidate, godroll_policy)
	end

	local curio_policy = type(policy) == "table" and policy.curio or policy

	return curio_record_owned_candidate(candidate, curio_policy)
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

local function normalized_offer(mod, profile, offer, diagnostics, filters)
	local sku = offer and offer.sku
	local description = offer and offer.description
	local offer_id = offer and offer.offerId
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

local function acquisition_priority(candidate)
    -- HOTFIX124: complete every Curio acquisition before any GodRoll weapon.
    -- Within Curios, perfect rolls take priority over progressive improvements.
    if candidate and candidate.kind == "curio" then
        return candidate.curio_is_godroll == true and 0 or 1
    end
    if candidate and candidate.kind == "godroll" then
        return candidate.acquisition_reason == "missing_mk" and 2 or 3
    end
    return 4
end

local function candidate_less(left, right)
	local lp, rp = acquisition_priority(left), acquisition_priority(right)
	if lp ~= rp then return lp < rp end
	if lp==0 then
		local lm,rm=tonumber(left.collection_missing31) or 0,tonumber(right.collection_missing31) or 0
		if lm~=rm then return lm>rm end
		if left.currency==right.currency and left.primary_trait==right.primary_trait then
			local lc,rc=tonumber(left.price),tonumber(right.price)
			if lc and rc and lc~=rc then return lc<rc end
		end
	end
	if left.class_name ~= right.class_name then return left.class_name < right.class_name end
	if left.kind == "curio" and right.kind == "curio" then
		local lv, rv = tonumber(left.primary_value) or 0, tonumber(right.primary_value) or 0
		if lv ~= rv then return lv > rv end
	end
	if left.item_level ~= right.item_level then return left.item_level > right.item_level end
	return tostring(left.offer_id) < tostring(right.offer_id)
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

local function defer_store_read(mod)
	if type(dependencies.admit_optional_read) == "function" and not dependencies.admit_optional_read(mod) then
		return rejected({ kind = "store_memory_paused", message = "Memory pressure paused the automatic storefront scan" })
	end
end

local function scan_candidates(mod, token, minimum_rotation_boundary_ms, processed_offer_keys, progression60)
	local deferred = defer_store_read(mod)
	if deferred then return deferred end
	local profiles_service = Managers and Managers.data_service and Managers.data_service.profiles

	if not profiles_service or type(profiles_service.fetch_all_profiles) ~= "function" then
		return rejected("ProfilesService.fetch_all_profiles is unavailable")
	end

    local backend75=Managers and Managers.backend
    local gear75=Managers and Managers.data_service and Managers.data_service.gear
    local generation75=mod.penance_inventory_generation67()
    local serial75=mod.background_gear_serial75()
    local master75=MasterItems.get_cached_version()
    local definitions75=MasterItems.get_cached()
    local function current75()
        local m=Managers
        return context_is_current(mod,token) and m and m.backend==backend75
            and m.data_service and m.data_service.profiles==profiles_service and m.data_service.gear==gear75
            and mod.penance_inventory_generation67()==generation75 and mod.background_gear_serial75()==serial75
            and MasterItems.get_cached_version()==master75 and MasterItems.get_cached()==definitions75
            and mod.background_ready75(true)
    end
    local function process75(work)
        return mod.background_process75("shop",current75,work,true)
    end
	if not current75() then return rejected("STORE_SCAN_NOT_READY75") end
	local profile_promise = track_read_promise(call_promise(profiles_service, profiles_service.fetch_all_profiles))

	return profile_promise:next(function(result)
        return process75(function(tick75)
		if not current75() then
			return {}
		end
		local deferred = defer_store_read(mod)
		if deferred then return deferred end

		local profiles = result and result.profiles

		if type(profiles) ~= "table" then
			return rejected("profile scan returned no profile list")
		end

		local filters = curio_filter_snapshot(mod)
		local curio_policy, policy_error = owned_curio_policy(mod, result and result.gear, profiles, filters,tick75)

		if not curio_policy then
			return rejected(policy_error)
		end

		local godroll_policy, godroll_policy_error = GodrollStore.owned_policy(mod, result and result.gear, profiles,tick75)

		if not godroll_policy then
			return rejected(godroll_policy_error)
		end

		local owned_policy = {
			curio = curio_policy,
			godroll = godroll_policy,
		}

		cache_profiles(mod, profiles)

		if not progression60 and type(GodrollStore.favorite_owned) == "function" then
            -- The read phase may yield. Errors are caught by the continuation
            -- owner rather than yielding through pcall. Favorite writes still
            -- occur only after the complete qualified scan.
			local favorite_count = GodrollStore.favorite_owned(mod, result and result.gear, profiles,tick75)
			if favorite_count and favorite_count > 0 then
				log_diagnostic(mod, string.format("Auto-favorited %d owned BestDump godroll weapon(s).", favorite_count))
			end
		end

		-- Owned policy and favorites have consumed the authoritative loadouts.
		-- Storefront reads and re-quotes need only this character identity.
		local storefront_profiles = {}
        local seen_owners75={}
        if progression60 then
            local n=0
            for k in pairs(profiles) do
                tick75();n=n+1
                if type(k)~="number" or k<1 or k>#profiles or k~=math.floor(k) then progression60.unknown=progression60.unknown+1 end
            end
            if n~=#profiles then progression60.unknown=progression60.unknown+1 end
        end
		for _, profile in ipairs(profiles) do
            tick75()
			local archetype = profile and profile.archetype
			if profile and type(profile.character_id)=="string" and profile.character_id~="" and type(archetype) == "table" and not seen_owners75[profile.character_id] then
                seen_owners75[profile.character_id]=true
				storefront_profiles[#storefront_profiles + 1] = {
					character_id = profile.character_id,
					name = character_name(profile),
					current_level = tonumber(profile.current_level),
					archetype = { name = archetype_name(profile), archetype_name = archetype.archetype_name },
                }
            elseif progression60 then progression60.unknown=progression60.unknown+1
            end
		end

		local candidates = {}
		local chain = Promise.resolved()
		local diagnostics = new_scan_diagnostics()
        local function observe60(profile,offers,kind,expiry,tick,front,catalogue)
            if not progression60 then return end
            local owner=profile.character_id
            local key=kind..":"..catalogue
            local expected=progression60.expected[owner]
            local data=type(front)=="table" and front.data
            local catalog=type(data)=="table" and data.catalog
            local prefix=kind=="hourly" and "credits_store_" or kind=="mark" and "marks_store_" or "credits_store_bespoke_weapons_"
            local account=backend75 and backend75:authenticated() and backend75:account_id()
            if not current75() or not expected or expected[key]~=true or type(offers)~="table"
                or type(account)~="string" or account=="" or type(front)~="table"
                or front.account_id~=account or front.character_id~=owner or front.wallet_owner~=owner
                or type(data)~="table" or data.name~=prefix..tostring(archetype_name(profile)) or data[catalogue]~=offers
                or type(catalog)~="table" or type(catalog.id)~="string" or catalog.id=="" then
                progression60.unknown=progression60.unknown+1;return
            end
            local count,ids=0,{}
            local prices77=kind=="brunt" and {} or nil
            for i,offer in pairs(offers) do
                tick();count=count+1
                if type(i)~="number" or i<1 or i>#offers or i~=math.floor(i)
                    or type(offer)~="table" or offer._store_front~=front
                    or offer._is_personal~=(catalogue=="personal") or type(offer.sku)~="table"
                    or type(offer.sku.category)~="string" or type(offer.price)~="table"
                    or type(offer.is_valid_at)~="function" then
                    progression60.unknown=progression60.unknown+1;return
                end
                if offer.sku.category=="item_instance" then
                    if type(offer.offerId)~="string" or offer.offerId=="" or ids[offer.offerId] then
                        progression60.unknown=progression60.unknown+1;return
                    end
                    ids[offer.offerId]=true
                    -- Brunt public native dispatch is keyed by priceId, not
                    -- offerId. Observe both identities; do not authorize a new
                    -- public purchase route without a bound settlement owner.
                    if prices77 then
                        local price_id=offer.price.id
                        if type(price_id)~="string" or price_id=="" or prices77[price_id] then
                            progression60.unknown=progression60.unknown+1;return
                        end
                        prices77[price_id]=true
                    end
                end
            end
            if count~=#offers then progression60.unknown=progression60.unknown+1;return end
            local boundary=sane_rotation_boundary(expiry,server_time())
            if kind~="brunt" and not boundary then progression60.unknown=progression60.unknown+1 end
            if boundary then progression60.valid_until60=math.min(progression60.valid_until60 or boundary,boundary) end
            local classify=function(offer,item)
                if not offer_is_active(offer) then return false end
                local sku=offer and offer.sku
                if not sku or sku.category~="item_instance" then return false end
                if not item then progression60.unknown=progression60.unknown+1;return false end
                if item.item_type~="WEAPON_MELEE" and item.item_type~="WEAPON_RANGED" then return false end
                local v=GodrollStore.verdict_for_archetype(item,archetype_name(profile))
                if type(v)~="table" then progression60.unknown=progression60.unknown+1;return false end
                local possible=GodrollStore.normalized_offer(mod,profile,offer)
                if possible then
                    if kind=="brunt" then progression60.goods_godroll=progression60.goods_godroll+1 end
                    return false
                end
                if v.status~="not_god" or v.better_mark~=nil then progression60.unknown=progression60.unknown+1;return false end
                local count=0
                for _,value in pairs(v.percentages or {}) do if type(value)~="number" then progression60.unknown=progression60.unknown+1;return false end;count=count+1 end
                if count~=5 then progression60.unknown=progression60.unknown+1 end
                return count==5
            end
            -- This caller is a queued Lua coroutine, not a Promise callback.
            local summary=progression60.backend:summarize_store60(
                {offers=offers,current_rotation_end=expiry},kind,classify,tick)
            if type(summary)~="table" or summary.available~=true or summary.offer_count~=#summary.offers then
                progression60.unknown=progression60.unknown+1;return
            end
            progression60.sources[#progression60.sources+1]={kind=kind,store=summary,owner60=tostring(profile.character_id),progression60=true}
            local observed=progression60.observed[owner] or {};progression60.observed[owner]=observed
            observed[key]=true
            local complete=true
            for required in pairs(expected) do if not observed[required] then complete=false;break end end
            progression60.owners[owner]=complete or nil
        end
		local rotation_boundary_ms
		local rotation_boundary_missing = false

        diagnostics.profiles = #profiles
        diagnostics.mark_incomplete = false
        -- Each native catalogue owns its own read outcome. An unavailable
        -- Armoury may not suppress a fully verified Melk candidate (or vice
        -- versa). The account rotation remains INCOMPLETE until both recover.
        diagnostics.credit_incomplete = false
        diagnostics.credit_failed_storefronts = 0
        diagnostics.mark_failed_storefronts = 0

		for index = 1, #storefront_profiles do
			local profile = storefront_profiles[index]

			if profile and profile.character_id and profile_is_enabled(mod, profile) then
				diagnostics.enabled_profiles = diagnostics.enabled_profiles + 1
                if progression60 then
                    local expected={['hourly:personal']=true,['brunt:public']=true}
                    progression60.expected[profile.character_id]=expected
                    if StoreRoutes.enabled(mod) then
                        local level=profile.current_level
                        if type(level)~="number" or level~=level or level<1 or level==math.huge or level~=math.floor(level) then
                            progression60.unknown=progression60.unknown+1
                        elseif StoreRoutes.allowed(mod,profile) then
                            expected['mark:personal']=true;expected['mark:public_filtered']=true
                        end
                    end
                end
				local _, storefront_method = store_method_for_profile(profile)

				if storefront_method then
					chain = chain:next(function()
					if not current75() then
						return
					end
					local deferred = defer_store_read(mod)
					if deferred then return deferred end

					return fetch_storefront(profile):next(function(storefront)
                        return process75(function(tick)
						if not current75() then
							return
						end

						local observed_boundary = observed_rotation_boundary(storefront)

						-- The backend can briefly return the expired storefront after its
						-- advertised rotation boundary. A boundary-based pass must prove
						-- that every character storefront advanced before it evaluates or
						-- consumes the new rotation. Falling back to the next wall-clock
						-- hour here would incorrectly bless stale offers and suppress the
						-- real refreshed pass.
						if minimum_rotation_boundary_ms and (not observed_boundary or observed_boundary <= minimum_rotation_boundary_ms) then
							return rotation_pending(string.format(
								"Armoury storefront for %s has not advanced beyond rotation boundary %s",
								profile_label(profile),
								tostring(minimum_rotation_boundary_ms)
							))
						end

						-- A single account-wide pass must observe one coherent backend
						-- boundary. Mixed or missing per-character metadata means the
						-- storefronts are not synchronized enough to evaluate or purchase.
						local boundary_compatible, next_boundary, next_missing = rotation_boundary_compatible(rotation_boundary_ms, observed_boundary, rotation_boundary_missing)

						if not boundary_compatible then
							return rotation_pending(string.format(
								"Armoury storefront rotation boundary mismatch or missing metadata for %s",
								profile_label(profile)
							))
						end

						rotation_boundary_ms = next_boundary
						rotation_boundary_missing = next_missing

						local offers = storefront and storefront.data and storefront.data.personal

						if type(offers) ~= "table" then
							return rejected("Armoury storefront returned no personal offers")
						end

						diagnostics.storefronts = diagnostics.storefronts + 1
                        if progression60 and not observed_boundary then progression60.unknown=progression60.unknown+1 end
                        observe60(profile,offers,"hourly",observed_boundary,tick,storefront,"personal")

						local offers_before = diagnostics.offers
						local curios_before = diagnostics.curios
						local eligible_before = diagnostics.eligible
						local weapons_before = diagnostics.weapons or 0
						local godrolls_before = diagnostics.godrolls or 0

						for offer_index = 1, #offers do
                            tick()
							local offer = offers[offer_index]
							local success, candidate = pcall(normalized_offer, mod, profile, offer, diagnostics, filters)

							if success and not candidate then
								success, candidate = pcall(GodrollStore.normalized_offer, mod, profile, offer, diagnostics)
							end

                            if success and candidate then candidate = capture_native_offer(candidate,mod) end

							if success and candidate and not (processed_offer_keys and processed_offer_keys[candidate_key(candidate)]) then
								candidates[#candidates + 1] = candidate
							elseif not success then
								diagnostics.offer_errors = diagnostics.offer_errors + 1

								if diagnostics.offer_errors_logged < MAX_OFFER_ERROR_LOGS_PER_SCAN then
									diagnostics.offer_errors_logged = diagnostics.offer_errors_logged + 1
									log_info(mod, "Safety-excluded an unreadable offer: " .. error_text(candidate))
								end
							end
						end

						log_diagnostic(mod, string.format(
							"%s storefront summary: offers=%d, Curios=%d, eligible Curios=%d, weapons=%d, BestDump godrolls=%d.",
							profile_label(profile),
							diagnostics.offers - offers_before,
							diagnostics.curios - curios_before,
							diagnostics.eligible - eligible_before,
							(diagnostics.weapons or 0) - weapons_before,
							(diagnostics.godrolls or 0) - godrolls_before
						))
                        end)
					end):catch(function(error_value)
                        -- Preserve verified candidates from OTHER storefronts.
                        -- A stale boundary, unreadable personal catalogue or
                        -- native GET failure must never be counted COMPLETE.
                        -- Every candidate still undergoes native re-quote and
                        -- the durable account-wide POST fence before purchase.
                        if context_is_current(mod,token) then
                            diagnostics.credit_incomplete=true
                            diagnostics.credit_failed_storefronts=diagnostics.credit_failed_storefronts+1
                            log_info(mod,'ARMOURY STORE_INCOMPLETE character='..profile_label(profile)
                                ..' reason='..error_text(error_value))
                        end
                    end)
					end)
				else
                    diagnostics.credit_incomplete=true
                    diagnostics.credit_failed_storefronts=diagnostics.credit_failed_storefronts+1
					if progression60 then progression60.unknown=progression60.unknown+1 end
                    log_diagnostic(mod, profile_label(profile) .. " was skipped because Darktide exposes no Armoury storefront for its archetype.")
				end
			end
		end

        if progression60 then
            for _,p in ipairs(storefront_profiles) do
                local profile=p
                if profile_is_enabled(mod,profile) then
                    chain=chain:next(function()
                        if not current75() then progression60.unknown=progression60.unknown+1;return end
                        local mapping=StoreNames and StoreNames.by_archetype and StoreNames.by_archetype.credit_goods
                        local interface=Managers and Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.store
                        local method=mapping and interface and interface[mapping[archetype_name(profile)]]
                        if type(method)~="function" then progression60.unknown=progression60.unknown+1;return end
                        return track_read_promise(call_promise(interface,method,application_time(),profile.character_id)):next(function(storefront)
                            return process75(function(tick)
                                local data=storefront and storefront.data
                                observe60(profile,data and data.public,"brunt",data and data.currentRotationEnd,tick,storefront,"public")
                            end)
                        end):catch(function() progression60.unknown=progression60.unknown+1 end)
                    end)
                end
            end
        end
        if StoreRoutes.enabled(mod) then
            local added_mark_keys={}
            for _,profile47 in ipairs(storefront_profiles) do
                local profile=profile47 -- capture per-character identity for async callbacks
                if profile and profile.character_id and profile_is_enabled(mod,profile) and StoreRoutes.allowed(mod,profile) then
                    local _,mark_method=store_method_for_profile(profile,'mark')
                    if mark_method then
                        chain=chain:next(function()
                            if not current75() or not StoreRoutes.allowed(mod,profile) then return end
                            local deferred = defer_store_read(mod)
                            if deferred then return deferred end
                            return fetch_storefront(profile,'mark'):next(function(storefront)
                                return process75(function(tick)
                                if not current75() or not StoreRoutes.allowed(mod,profile) then return end
                                local accepted=0
                                local readable_catalogues=0
                                local data=storefront and storefront.data
                                for _,catalogue in ipairs(StoreRoutes.mark_catalogues) do
                                    local offers=data and data[catalogue]
                                    if type(offers)=='table' then
                                        readable_catalogues=readable_catalogues+1
                                        if progression60 then
                                            observe60(profile,offers,"mark",observed_rotation_boundary(storefront),tick,storefront,catalogue)
                                        end
                                        local route={store_kind='mark',store_catalogue=catalogue}
                                        for _,offer in ipairs(offers) do
                                            tick()
                                            -- Both normalizers demand a disclosed item_instance.
                                            -- Unknown/random offerings cannot pass this boundary.
                                            local ok,candidate=pcall(function()
                                                local c=normalized_offer(mod,profile,offer,diagnostics,filters)
                                                    or GodrollStore.normalized_offer(mod,profile,offer,diagnostics)
                                                return capture_native_offer(StoreRoutes.apply(c,route,StoreRoutes.enabled(mod)),mod)
                                            end)
                                            if ok and candidate then
                                                local key=candidate_key(candidate)
                                                if not added_mark_keys[key] and not (processed_offer_keys and processed_offer_keys[key]) then
                                                    added_mark_keys[key]=true
                                                    candidates[#candidates+1]=candidate;accepted=accepted+1
                                                end
                                            elseif not ok then
                                                diagnostics.offer_errors=diagnostics.offer_errors+1
                                                if diagnostics.offer_errors_logged<MAX_OFFER_ERROR_LOGS_PER_SCAN then
                                                    diagnostics.offer_errors_logged=diagnostics.offer_errors_logged+1
                                                    log_info(mod,'MELK48 unreadable offer excluded: '..error_text(candidate))
                                                end
                                            end
                                        end
                                    end
                                end
                                -- A fulfilled HTTP/Promise with no native Marks catalogues is
                                -- NOT a complete storefront. Do not advance ROTATION_COMPLETE.
                                -- Previously this silently treated absent/unknown data as zero
                                -- offers, potentially losing the entire current Melk rotation.
                                if readable_catalogues~=#StoreRoutes.mark_catalogues then
                                    diagnostics.mark_incomplete=true
                                    diagnostics.mark_failed_storefronts=diagnostics.mark_failed_storefronts+1
                                    log_info(mod,'MELK48 STORE_INCOMPLETE character='..profile_label(profile)
                                        ..' reason=INCOMPLETE_NATIVE_MARK_CATALOGUES')
                                end
                                log_info(mod,'MELK48 '..profile_label(profile)..' candidates='..tostring(accepted)..' level30=true currency=marks wounds=excluded random=excluded')
                                end)
                            end):catch(function(err)
                                -- Continue to buy already VERIFIED credit offers, but do
                                -- not pronounce the rotation complete on missing Melk data.
                                diagnostics.mark_incomplete=true
                                diagnostics.mark_failed_storefronts=diagnostics.mark_failed_storefronts+1
                                log_info(mod,'MELK48 STORE_INCOMPLETE character='..profile_label(profile)..' reason='..error_text(err))
                            end)
                        end)
                    else
                        diagnostics.mark_incomplete=true
                        diagnostics.mark_failed_storefronts=diagnostics.mark_failed_storefronts+1
                        log_info(mod,'MELK48 STORE_UNAVAILABLE archetype='..tostring(archetype_name(profile)))
                    end
                end
            end
        end

		return chain:next(function()
            return process75(function(tick)
            if not current75() then return rejected("STORE_SCAN_CONTEXT_CHANGED75") end
			if diagnostics.offer_errors > diagnostics.offer_errors_logged then
				log_info(mod, string.format(
					"Suppressed %d additional unreadable-offer error log(s) during this scan.",
					diagnostics.offer_errors - diagnostics.offer_errors_logged
				))
			end

            log_scan_summary(mod, diagnostics)
            -- One bounded, mandatory account summary even when full debug is OFF.
            log_info(mod,string.format('STORE_SCAN_SUMMARY profiles=%d enabled=%d credit_storefronts=%d offers=%d curio_candidates=%d strict_godroll_candidates=%d unreadable=%d melk_incomplete=%s',
                diagnostics.profiles,diagnostics.enabled_profiles,diagnostics.storefronts,
                diagnostics.offers,diagnostics.eligible,diagnostics.godrolls or 0,
                diagnostics.offer_errors,tostring(diagnostics.mark_incomplete)))
            local status_by_catalogue={
                credit=diagnostics.credit_incomplete and 'TRANSIENT_FAILURE' or 'EVALUATED',
                mark=not StoreRoutes.enabled(mod) and 'DISABLED'
                    or diagnostics.mark_incomplete and 'TRANSIENT_FAILURE' or 'EVALUATED',
            }
            log_info(mod,string.format('STORE_CATALOGUE_STATUS credit=%s credit_failures=%d marks=%s mark_failures=%d account_complete=%s',
                status_by_catalogue.credit,diagnostics.credit_failed_storefronts,
                status_by_catalogue.mark,diagnostics.mark_failed_storefronts,
                tostring(diagnostics.offer_errors==0 and not diagnostics.credit_incomplete
                    and not diagnostics.mark_incomplete)))
            for _,candidate in ipairs(candidates)do
                tick()
                if candidate.kind=='curio' and candidate.curio_is_godroll==true then
                    local bucket=curio_policy_bucket(candidate,curio_policy)
                    local owned=bucket and bucket.godroll_variants and bucket.godroll_variants[tostring(candidate.curio_variant_id)] or 0
                    candidate.collection_missing31=math.max(0,CurioCollection51.COLLECTION_TARGET-(tonumber(owned) or 0))
                end
            end
            mod.background_atomic75("shop",table.sort,candidates,candidate_less)

            local scan_result={catalogue_statuses=status_by_catalogue,candidates=candidates,owned_policy=owned_policy,
                rotation_boundary_ms=rotation_boundary_ms,complete=diagnostics.offer_errors==0 and diagnostics.mark_incomplete~=true
                    and diagnostics.credit_incomplete~=true,diagnostics=diagnostics}
            if progression60 then
                local has_weapon=false
                for _,candidate in ipairs(candidates) do tick();if candidate.kind=='godroll' then has_weapon=true;break end end
                if not has_weapon then
                    -- An empty verified candidate set needs no replacement Mk
                    -- graph. This is not a mastery snapshot or paid permission.
                    scan_result.no_godroll_candidates75=true
                    return scan_result
                end
            end
            if mod:get('automatic_curio_godroll_enabled')==true and type(GodrollStore.material_quote_entries47)=='function' then
                local deferred = defer_store_read(mod)
                if deferred then return deferred end
                local lane=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117')
                local current=current75
                -- The legal Mk graph depends on this scan's mastery read, not the previous scan.
                local mastery=GodrollStore.prepare_replacement_masteries(candidates)
                return (mastery or Promise.resolved(false)):next(function()
                    if not current() then return rejected("STORE_QUOTE_CONTEXT_CHANGED75") end
                    return process75(function(quote_tick)
                        return GodrollStore.material_quote_entries47(godroll_policy,candidates,true,quote_tick)
                    end):next(function(entries)
                        if not current() then return rejected("STORE_QUOTE_CONTEXT_CHANGED75") end
                        return lane.prepare_material_targets47(mod,entries,current,GodrollStore.mastery_snapshot53(),true)
                    end)
                end):next(function(prepared)
                    if not current() then return rejected("STORE_SCAN_CONTEXT_CHANGED75") end
                    scan_result.mastery_prepared53=true
                    scan_result.catalog_prepared53=prepared==true
                    scan_result.mastery_known53=GodrollStore.mastery_snapshot53()~=nil
                    scan_result.catalog_discovery53=mod._bi_material_discovery53
                    return scan_result
                end)
            end
            return scan_result
            end)
		end)
        end)
	end)
end
local function normalized_offer_for_candidate(mod, profile, offer, captured)
    if not StoreRoutes.kind(captured) or not StoreRoutes.catalogue(captured) then return nil end
    if StoreRoutes.kind(captured) == "mark" and not StoreRoutes.allowed(mod,profile) then return nil end
    local candidate
	if captured and captured.kind == "godroll" then
        candidate=GodrollStore.normalized_offer(mod,profile,offer)
        if candidate and (candidate.source_strict37==false or (type(captured.replacement_target_template)=='string' and captured.replacement_target_template~=candidate.weapon_template)) then
            local target=captured.replacement_target_template
            if (captured.acquisition_reason~='missing_mk' and captured.acquisition_reason~='smart_replacement') or not GodrollStore.prospective_target37(candidate,target) then return nil end
            candidate.projected_target37=true
            candidate.replacement_target_template=target
        end
    else
        candidate=normalized_offer(mod,profile,offer)
    end
    return capture_native_offer(StoreRoutes.apply(candidate,captured,StoreRoutes.enabled(mod)),mod)
end

CurioStore.scan_candidates = function(mod, token, minimum_rotation_boundary_ms, processed_offer_keys)
	return scan_candidates(mod, token, minimum_rotation_boundary_ms, processed_offer_keys)
end

-- Read-only use of the existing account scan. Unknown/unresolved candidates
-- are not proof that the higher acquisition tier is exhausted.
function CurioStore.ordinary_offer60(mod,profile,offer)
    if not offer_is_active(offer) or not offer.sku or offer.sku.category~='item_instance' then return false end
    local ok,item=pcall(MasterItems.get_store_item_instance,offer.description)
    if not ok or not item then return false end
    local v=GodrollStore.verdict_for_archetype(item,archetype_name(profile))
    if type(v)~='table' or v.status~='not_god' or v.better_mark~=nil or GodrollStore.normalized_offer(mod,profile,offer) then return false end
    local n=0;for _,value in pairs(v.percentages or {}) do if type(value)~='number' then return false end;n=n+1 end
    return n==5
end
function CurioStore.progression_scan60(mod,token,backend)
    if not backend or type(backend.summarize_store60)~="function" then
        return Promise.resolved({complete=false,reason="summary_unavailable60"})
    end
    local coverage={backend=backend,sources={},owners={},expected={},observed={},unknown=0,goods_godroll=0}
    return scan_candidates(mod,token,nil,nil,coverage):next(function(scan)
        if type(scan)~="table" or not scan.owned_policy
            or (scan.no_godroll_candidates75~=true and (scan.mastery_prepared53~=true or scan.mastery_known53~=true)) then
            return {complete=false,reason="catalogue_or_assignment_unknown60"}
        end
        coverage.backend=nil
        local now=server_time()
        coverage.complete=scan.complete==true and coverage.unknown==0 and type(now)=="number" and type(coverage.valid_until60)=="number"
            and coverage.valid_until60>now+5000 and scan.diagnostics.storefronts==scan.diagnostics.enabled_profiles
        local owners=0
        for owner in pairs(coverage.expected) do
            if coverage.owners[owner]~=true then coverage.complete=false end
            owners=owners+1
        end
        coverage.enabled_count=scan.diagnostics.enabled_profiles
        if owners~=coverage.enabled_count then coverage.complete=false end
        coverage.rotation_boundary63=scan.rotation_boundary_ms
        coverage.candidates=scan.candidates
        coverage.owned_policy=scan.owned_policy
        return coverage
    end):catch(function() return {complete=false,reason="account_store_scan_failed60"} end)
end

CurioStore.receipt_route_matches75 = StoreRoutes.receipt_matches75
CurioStore.fetch_storefront = fetch_storefront
CurioStore.normalized_offer = normalized_offer
CurioStore.normalized_offer_for_candidate = normalized_offer_for_candidate
CurioStore.cleanup_godroll_candidates = GodrollStore.cleanup_candidates
CurioStore.favorite_owned_godrolls = GodrollStore.favorite_owned
CurioStore.prepare_weapon_replacement_masteries = GodrollStore.prepare_replacement_masteries
CurioStore.godroll_weapon_family = GodrollStore.weapon_family
CurioStore.godroll_weapon_family_capacity = GodrollStore.weapon_family_capacity
CurioStore.godroll_verdict_for_archetype = GodrollStore.verdict_for_archetype
CurioStore.godroll_projected_item36 = GodrollStore.projected_item36
CurioStore.godroll_non_godroll_quality = GodrollStore.non_godroll_quality
CurioStore.godroll_quality_better = GodrollStore.quality_better
CurioStore.godroll_character_protection = GodrollStore.character_protection
CurioStore.godroll_resolve_gear_item = GodrollStore.resolve_gear_item
CurioStore.godroll_cleanup_verdict = GodrollStore.cleanup_godroll_verdict
CurioStore.godroll_full_verdict = GodrollStore.full_godroll_verdict
CurioStore.primary_trait = primary_trait
CurioStore.curio_verdict = curio_verdict
CurioStore.curio_is_godroll = curio_is_godroll
CurioStore.curio_variant_id = curio_variant_id
CurioStore.curio_collection51 = CurioCollection51
CurioStore.native_curio_catalogue51 = function()
    local backend=Managers and Managers.backend
    local ok,cached=pcall(MasterItems.get_cached)
    local version_ok,version=pcall(MasterItems.get_cached_version)
    if not ok or not version_ok or version==nil or type(cached)~="table" then CurioStore.catalogue74=nil;return nil end
    local old=CurioStore.catalogue74
    local host=get_mod("BetterInventory");local perf=host and host._bi_performance74
    if old and old.backend==backend and old.definitions[cached] and old.version==version then
        if perf then perf.catalogue_reuse=(perf.catalogue_reuse or 0)+1 end
        return old.catalogue
    end
    local catalogue=CurioCollection51.catalogue(cached)
    if next(catalogue) then
        -- The catalogue contains only template names. The native cache owns
        -- the definition graph and can release it when a new version arrives.
        CurioStore.catalogue74={backend=backend,definitions=setmetatable({[cached]=true},{__mode="k"}),
            version=version,catalogue=catalogue}
    else CurioStore.catalogue74=nil end
    if perf then perf.catalogue_materializations=(perf.catalogue_materializations or 0)+1 end
    return catalogue
end
CurioStore.item_level = item_level
CurioStore.offer_is_active = offer_is_active
CurioStore.observed_rotation_boundary = observed_rotation_boundary
CurioStore.linked_planning_identity = function(candidate, evidence)
    return callback("linked_planning_identity", candidate, evidence)
end
CurioStore.rotation_boundary_compatible = rotation_boundary_compatible
CurioStore.candidate_key = candidate_key
CurioStore.candidate_improves_owned = candidate_improves_owned
CurioStore.record_owned_candidate = record_owned_candidate
CurioStore.store_method_for_profile = store_method_for_profile

CurioStore._test = {
    acquisition_priority = acquisition_priority,
    candidate_less = candidate_less,
	PRIMARY_TRAITS = PRIMARY_TRAITS,
	candidate_key = candidate_key,
	candidate_improves_owned = candidate_improves_owned,
	curio_filter_snapshot = curio_filter_snapshot,
	insert_owned_level = insert_owned_level,
	normalized_offer = normalized_offer,
	observed_rotation_boundary = observed_rotation_boundary,
	owned_curio_policy = owned_curio_policy,
	primary_trait = primary_trait,
	record_owned_candidate = record_owned_candidate,
	rotation_boundary_compatible = rotation_boundary_compatible,
}

return CurioStore
