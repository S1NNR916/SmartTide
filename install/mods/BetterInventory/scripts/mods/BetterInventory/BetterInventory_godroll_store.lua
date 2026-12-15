-- BestDump godroll acquisition policy for the shared Automatic Curio Buyer pass.
-- This module is deliberately backend/stateless: the acquisition orchestrator owns
-- scheduling, cancellation, wallet mutation serialization and final delete POSTs.
local GodrollStore = {}
local dependencies = {}

local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")
local Mastery = require("scripts/utilities/mastery")
-- Account-scoped, read-only native unlock evidence from the same store scan.
local mark_snapshot36, mark_generation36 = nil, 0
local function account36()
    local save = Managers and Managers.save
    if save and type(save.save_data_account_id) == 'function' then
        local ok, id = pcall(save.save_data_account_id, save)
        if ok and id ~= nil then return tostring(id) end
    end
end
local ReplacementPolicy = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_replacement_policy")

local WEAPON_ITEM_TYPES = {
	WEAPON_MELEE = true,
	WEAPON_RANGED = true,
}

local function callback(name, ...)
	local fn = dependencies[name]

	if type(fn) == "function" then
		return fn(...)
	end
end

GodrollStore.configure = function(options)
	dependencies = type(options) == "table" and options or {}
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

local function log_info(mod, message)
	return callback("log_info", mod, message)
end

local function offer_is_active(offer)
	if not offer or type(offer) ~= "table" then
		return false
	end

	if type(offer.state) == "string" and offer.state ~= "active" then
		return false
	end

	local now = callback("server_time")

	if type(offer.is_valid_at) == "function" and now then
		local success, valid = pcall(offer.is_valid_at, offer, now)

		if not success or not valid then
			return false
		end
	elseif type(offer.price) == "table" and now then
		local valid_from = offer.price.validFrom and tonumber(offer.price.validFrom)
		local valid_to = offer.price.validTo and tonumber(offer.price.validTo)

		if (offer.price.validFrom ~= nil and not valid_from) or (offer.price.validTo ~= nil and not valid_to) then
			return false
		end

		if valid_from and now <= valid_from or valid_to and now >= valid_to then
			return false
		end
	end

	return true
end

local function god_stat_checker()
	local resolver = get_mod

	if type(resolver) ~= "function" then
		return
	end

	local success, checker = pcall(resolver, "god_stat_checker")

	if not success or type(checker) ~= "table" or type(checker.get_verdict_for_archetype) ~= "function" then
		return
	end

	return checker
end

local function weapon_family(item_or_template)
	local template = type(item_or_template) == "table" and item_or_template.weapon_template or item_or_template

	if type(template) ~= "string" or template == "" then
		return
	end

	return (string.gsub(template, "_m%d+$", ""))
end

-- Family capacity is the number of Mk weapon templates that can be swapped within
-- the family. V4.3.9 buys for exact Mk coverage (one recognized GodRoll per
-- weapon_template), while this count remains useful as the collection target and
-- for diagnostics/reconciliation of legacy duplicate Mk copies.
local weapon_family_capacity_cache = {}

local function weapon_family_capacity(item_or_template)
	local template = type(item_or_template) == "table" and item_or_template.weapon_template or item_or_template
	local family = weapon_family(template)

	if not family then
		return 1
	end

	local cached = weapon_family_capacity_cache[family]

	if cached then
		return cached
	end

	local count = 0

	if type(WeaponTemplates) == "table" then
		for sibling in pairs(WeaponTemplates) do
			if type(sibling) == "string" and string.match(sibling, "_m%d+$") and weapon_family(sibling) == family then
				count = count + 1
			end
		end
	end

	-- Fail conservatively if the game's template table is unavailable or a
	-- non-marked weapon family is encountered: never over-buy on uncertainty.
	count = math.max(1, count)
	weapon_family_capacity_cache[family] = count

	return count
end

local function verdict_for_archetype(item, archetype,strict_inventory98)
	if not item or not WEAPON_ITEM_TYPES[item.item_type] or not item.weapon_template then
		return
	end

	local checker = god_stat_checker()

	if not checker then
		return
	end

	local success, verdict = pcall(checker.get_verdict_for_archetype, item, archetype,strict_inventory98)

	if not success then return nil,'GRADER_EXCEPTION100' end
    if type(verdict) ~= 'table' then return nil,'NATIVE_GRADE_RULE_OR_PREVIEW_UNKNOWN100' end
	-- New source-qualified preferences are not a destructive grading policy.
	-- Only the exact nominal first preference is admitted to automation;
	-- alternates, anomalies, near misses and unknown previews remain keepers.
	if verdict.source_rule36 == true and (verdict.strict_native_shape36 ~= true
		or verdict.status ~= "god" or verdict.matched_index ~= 1) then return nil,'PROVISIONAL_GRADE_NOT_DISPOSABLE100' end

	return verdict
end

-- HOTFIX107: one read-only account mastery fetch before weapon replacement
-- decisions. No purchase/discard/Curio operation is performed by this preflight.
local function prepare_replacement_masteries(candidates)
    if type(ReplacementPolicy.set_masteries_by_pattern) ~= "function" then return nil end
    ReplacementPolicy.set_masteries_by_pattern(nil) -- clear previous account/pass
    mark_generation36 = mark_generation36 + 1
    local generation, account = mark_generation36, account36()
    mark_snapshot36 = nil
    local required={}
    for _, candidate in ipairs(candidates or {}) do
        local item=candidate.kind=='godroll' and candidate.store_item
        if item and type(item.parent_pattern)=='string' then required[item.parent_pattern]=true end
    end
    if not next(required) then return nil end
    local service=Managers and Managers.data_service and Managers.data_service.mastery
    local host=get_mod('BetterInventory')
    if not service or not host or type(host.progression_mastery_tracks68)~='function' then return nil end
    local revision=host._bi_economic_revision53 or 0
    local ok,promise=pcall(host.progression_mastery_tracks68,required)
    if not ok or not promise or type(promise.next) ~= "function" then return nil end
    return promise:next(function(data)
        if generation ~= mark_generation36 or account ~= account36()
            or not Managers or not Managers.data_service or Managers.data_service.mastery ~= service
            or (host._bi_economic_revision53 or 0)~=revision
            or type(host.progression_mastery_current101)~='function' or not host.progression_mastery_current101(data) then return false end
        ReplacementPolicy.set_masteries_by_pattern(data,host.progression_mastery_current101)
        if type(data) == 'table' then
            mark_snapshot36 = {account=account, service=service, tracks=data, marks={},host=host,revision100=revision}
        end
        return true
    end):catch(function()
        if generation == mark_generation36 then
            mark_snapshot36 = nil
            ReplacementPolicy.set_masteries_by_pattern(nil)
        end
        return false
    end)
end

-- Purchase policy: only the first/gold BestDump stack is eligible.
local function bestdump_verdict(item, archetype)
	local verdict = verdict_for_archetype(item, archetype)

	if verdict and verdict.status == "god" and verdict.matched_index == 1 then
		return verdict
	end
end

-- Cleanup/ownership policy is deliberately broader than purchase policy. Anything
-- GSC recognizes as god/god-alt, plus a god-shaped cross-mark roll that GSC points
-- to a better sibling Mk, is protected and occupies one family-capacity slot. This
-- keeps a manually converted BestDump from disappearing from the family count.
-- A full gold godroll (status=god) is still what unlocks cleanup for that family.
local function cleanup_godroll_verdict(item, archetype)
	local verdict = verdict_for_archetype(item, archetype)

	if verdict and (verdict.status == "god" or verdict.status == "god_alt" or verdict.better_mark ~= nil) then
		return verdict
	end
end

local function full_godroll_verdict(item, archetype)
	local verdict = verdict_for_archetype(item, archetype)

	if verdict and verdict.status == "god" then
		return verdict
	end
end

local function item_level(item)
	if not item or type(Items.expertise_level) ~= "function" then
		return 0
	end

	local success, level = pcall(Items.expertise_level, item, true)
	level = success and tonumber(level) or nil

	return level and math.floor(level + 0.5) or 0
end

local function localized_weapon_name(item)
	local localization_id = item and (item.display_name or item.name)

	if type(localization_id) == "string" and localization_id ~= "" and type(Localize) == "function" then
		local success, value = pcall(Localize, localization_id)

		if success and type(value) == "string" and value ~= "" and not string.find(value, "<", 1, true) then
			return value
		end
	end

	return item and item.weapon_template or "?"
end

local function profile_maps(mod, profiles)
	local by_character = {}
	local enabled = {}

	for index = 1, #(profiles or {}) do
		local profile = profiles[index]
		local character_id = profile and profile.character_id

		if character_id then
			local key = tostring(character_id)
			by_character[key] = profile

			if profile_is_enabled(mod, profile) then
				enabled[key] = true
			end
		end
	end

	return by_character, enabled
end

local function resolve_gear_item(raw_gear, fallback_id)
	if type(raw_gear) ~= "table" then
		return
	end

	if raw_gear.characterId~=nil and raw_gear.character_id~=nil and raw_gear.characterId~=raw_gear.character_id then return end
	local gear_id = raw_gear.uuid or raw_gear.gear_id or raw_gear.gearId or fallback_id
	if type(gear_id)~='string' or gear_id=='' or raw_gear.uuid~=nil and raw_gear.uuid~=gear_id
        or raw_gear.gear_id~=nil and raw_gear.gear_id~=gear_id or raw_gear.gearId~=nil and raw_gear.gearId~=gear_id
        or type(fallback_id)=='string' and fallback_id~=gear_id then return end
    local name=type(raw_gear.masterDataInstance)=='table' and raw_gear.masterDataInstance.id
    if type(name)~='string' or name=='' then return end
    local exists,present=pcall(MasterItems.item_exists,name)
    if not exists or present~=true then return end
    local found,master=pcall(MasterItems.get_item,name)
    if not found or type(master)~='table' or type(master.item_type)~='string' then return end
	local host=get_mod("BetterInventory")
    -- Materialize detached backend rows: the native constructor removes unknown
    -- perk/trait overrides in place. Never mutate the authoritative snapshot.
    local success,item
    if host and type(host.penance_resolve_item74)=='function' then
        success,item=pcall(host.penance_resolve_item74,raw_gear,gear_id,true)
    else
        success,item=pcall(MasterItems.get_item_instance,table.clone(raw_gear),gear_id)
    end
	if not success or type(item) ~= "table" or rawget(item,'__gear_id')~=gear_id
        or rawget(item,'__temp_overrides')~=nil or item.name~=name then return end
    local overrides=raw_gear.masterDataInstance.overrides
    if overrides~=nil and type(overrides)~='table' then return end
    overrides=overrides or {}
    if item.item_type~=(overrides.item_type or master.item_type)
        or WEAPON_ITEM_TYPES[item.item_type] and (item.parent_pattern~=(overrides.parent_pattern or master.parent_pattern)
            or item.weapon_template~=(overrides.weapon_template or master.weapon_template)) then return end

	-- MasterItems inventory instances are read-only/protected. Keep the authoritative
	-- gear id out-of-band instead of trying to attach it to the returned item.
	return item, gear_id
end

local CleanupSafety28
local function owned_policy(mod, gear, profiles, tick75)
	local policy = {
		-- 4.3.9: purchase dedup is Mk-coverage based. We keep every GodRoll, but
		-- new purchases are useful only when their exact Mk is not represented yet.
		-- This guarantees one GodRoll target per Mk instead of N arbitrary copies.
		family_counts = {},
		family_capacities = {},
		families = {},
		variants = {},
		coverage_reservations36 = {},
		family_entries = {},
        all_family_entries46 = {},
		replacement_families = {},
		godroll_ids = {},
	}

	if mod:get("automatic_curio_godroll_enabled") ~= true then
		return policy
	end

	if type(gear) ~= "table" then
		return nil, "profile scan returned no authoritative gear list for BestDump ownership"
	end

	local profile_by_character, enabled_characters = profile_maps(mod, profiles)
    policy.profiles36, policy.mod36 = profile_by_character, mod
    policy.gear_by_owner37 = {}
    policy.owner_unknown103={}
    local function unknown(owner,domain,evidence)
        local by=policy.owner_unknown103[owner] or {};policy.owner_unknown103[owner]=by
        local pattern=domain=='WEAPON' and evidence and evidence.pattern
        by[type(pattern)=='string' and pattern or '*']=true
    end

	for gear_id, raw_gear in pairs(gear) do
        if tick75 then tick75() end
		local character_id = type(raw_gear) == "table" and raw_gear.characterId
		local character_key = character_id and tostring(character_id)
		local profile = character_key and profile_by_character[character_key]
        local domain,kind,reason,evidence
        if type(mod.physical_domain113)=='function' then domain,kind,reason,evidence=mod.physical_domain113(raw_gear,MasterItems.get_cached()) end
        local non_weapon=domain=='NON_ECONOMIC' or domain=='CURIO'
        if not character_key then
            if not non_weapon then
                local item=resolve_gear_item(raw_gear,gear_id)
                if not item or not item.item_type or WEAPON_ITEM_TYPES[item.item_type] then policy.unbound_gear103=true end
            end
        elseif not non_weapon and type(raw_gear)=='table' and raw_gear.characterId and raw_gear.character_id
            and raw_gear.characterId~=raw_gear.character_id then
            unknown(tostring(raw_gear.characterId),domain,evidence)
            unknown(tostring(raw_gear.character_id),domain,evidence)
        end
        if character_key and type(raw_gear)=='table' then
            local idx=policy.gear_by_owner37[character_key] or {};policy.gear_by_owner37[character_key]=idx
            idx[tostring(raw_gear.uuid or raw_gear.gear_id or raw_gear.gearId or gear_id)]=raw_gear
        end
		if character_key and profile and enabled_characters[character_key] and not non_weapon
            and (raw_gear.character_id==nil or raw_gear.character_id==character_id) then
			local item, resolved_gear_id = resolve_gear_item(raw_gear, gear_id)
			local family = item and weapon_family(item)
            if not item or not item.item_type or WEAPON_ITEM_TYPES[item.item_type] and (not family or not resolved_gear_id) then
                unknown(character_key,domain,evidence)
            end

			-- V4.4.38 exact-Mk ownership is deliberately strict: a cross-mark
			-- `better_mark` suggestion is useful for reconciliation, but it is NOT a
			-- GodRoll of the Mk it currently occupies and must not block a true BestDump buy.
			local archetype=archetype_name(profile)
            local owned_verdict = family and bestdump_verdict(item, archetype) or nil
            if family and resolved_gear_id and type(item.weapon_template)=="string" then
                local all=policy.all_family_entries46[character_key] or {};policy.all_family_entries46[character_key]=all
                local group=all[family] or {};all[family]=group
                group[#group+1]={gear_id=tostring(resolved_gear_id),item=item,weapon_template=item.weapon_template,
                    archetype=archetype, character_id=character_key, strict=owned_verdict~=nil,
                    locked=raw_gear.locked==true or raw_gear.is_locked==true or item.locked==true or item.is_locked==true}
            end
			if family and owned_verdict then
				local counts = policy.family_counts[character_key] or {}
				local capacities = policy.family_capacities[character_key] or {}
				local families = policy.families[character_key] or {}
				local variants = policy.variants[character_key] or {}
				local family_variants = variants[family] or {}
				local family_entries_by_character = policy.family_entries[character_key] or {}
				local family_entries = family_entries_by_character[family] or {}

				policy.family_counts[character_key] = counts
				policy.family_capacities[character_key] = capacities
				policy.families[character_key] = families
				policy.variants[character_key] = variants
				policy.family_entries[character_key] = family_entries_by_character
				variants[family] = family_variants
				family_entries_by_character[family] = family_entries

				counts[family] = (tonumber(counts[family]) or 0) + 1
				capacities[family] = weapon_family_capacity(item)
				families[family] = true
				if type(item.weapon_template) == "string" and item.weapon_template ~= "" then
					family_variants[item.weapon_template] = true
				end

				local resolved_id = resolved_gear_id and tostring(resolved_gear_id) or nil
				family_entries[#family_entries + 1] = {
					gear_id = resolved_id,
                    archetype=archetype, character_id=character_key,
					item = item,
					item_level = item_level(item),
					rarity = tonumber(item.rarity) or 0,
					verdict = owned_verdict,
					weapon_template = item.weapon_template,
				}

				if resolved_id then
					policy.godroll_ids[resolved_id] = true
				end
			end
		end
	end

    local purchases,known=CleanupSafety28.prospective_plans41(mod)
    policy.purchase_scope103=known==true
    for id,plan in pairs(purchases or {}) do
        if tick75 then tick75() end
        local journal,known=CleanupSafety28.mk_intent36(mod,id)
        if plan.conflict or not known then policy.purchase_scope103=false end
        if not plan.conflict and (not known or not CleanupSafety28.plan_settled38(journal,plan)) then
            local by_owner=policy.coverage_reservations36[plan.character_id] or {};policy.coverage_reservations36[plan.character_id]=by_owner
            local by_family=by_owner[plan.weapon_family] or {};by_owner[plan.weapon_family]=by_family
            by_family[plan.replacement_target_template]=plan.offer_id or id
        end
    end
    policy.linked_families72={}
    local links=CleanupSafety28 and CleanupSafety28.progression_links61(mod)
    policy.links_known103=type(links)=='table'
    for _,link in pairs(links or {}) do
        if link.linked72 then
            local by_owner=policy.linked_families72[link.owner] or {}
            policy.linked_families72[link.owner]=by_owner
            by_owner[link.pattern]=true
        end
    end
	return policy
end

local function family_ownership(candidate, policy)
	if not candidate or candidate.kind ~= "godroll" or not candidate.character_id or not candidate.weapon_family then
		return 0, 1
	end

	local character_key = tostring(candidate.character_id)
	local family = candidate.weapon_family
	local counts = policy and policy.family_counts and policy.family_counts[character_key]
	local capacities = policy and policy.family_capacities and policy.family_capacities[character_key]
	local owned = tonumber(counts and counts[family]) or 0
	local capacity = tonumber(capacities and capacities[family])
		or tonumber(candidate.weapon_family_capacity)
		or weapon_family_capacity(candidate.weapon_template)

	return owned, math.max(1, capacity or 1)
end

-- Same-name mapping follows InventoryWeaponMarksView._generate_fake_mark_item.
-- The native UI falls back to arbitrary unmatched slots for different schemas;
-- that fallback is NOT proof of a strict Godroll, so automation refuses it.
local function stat_schema36(template)
    local def=WeaponTemplates[template]
    if not def or type(def.base_stats)~='table' then return nil end
    local by_name,count={},0
    for key,stat in pairs(def.base_stats) do
        local display=type(stat)=='table' and stat.display_name
        if type(key)~='string' or type(display)~='string' or display=='' or by_name[display] then return nil end
        by_name[display]=key;count=count+1
    end
    return count==5 and by_name or nil
end
function GodrollStore.exact_instance_stats98(item)
    if type(item)~='table' or not WEAPON_ITEM_TYPES[item.item_type]
        or rawget(item,'__temp_overrides')~=nil or rawget(item,'__is_preview_item')==true then return nil end
    local gear=rawget(item,'__gear')
    local instance=type(gear)=='table' and gear.masterDataInstance
    local overrides=type(instance)=='table' and instance.overrides
    local stats=type(overrides)=='table' and overrides.base_stats
    local actual=item.base_stats
    local schema=stat_schema36(item.weapon_template)
    if not schema or type(stats)~='table' or #stats~=5 or type(actual)~='table' or #actual~=5 then return nil end
    local keys={};for _,key in pairs(schema) do keys[key]=true end
    local values,count={},0
    for index,row in pairs(stats) do
        local name=type(row)=='table' and row.name
        local value=type(row)=='table' and row.value
        if type(index)~='number' or index%1~=0 or index<1 or index>5 or not keys[name]
            or values[name]~=nil or type(value)~='number' or not (value>=0 and value<=1) then return nil end
        values[name]=value;count=count+1
    end
    if count~=5 then return nil end
    count=0
    for index,row in pairs(actual) do
        local name=type(row)=='table' and row.name
        if type(index)~='number' or index%1~=0 or index<1 or index>5 or values[name]==nil
            or row.value~=values[name] then return nil end
        values[name]=nil;count=count+1
    end
    return count==5 and next(values)==nil
end
function GodrollStore.exact_power98(item)
    if not GodrollStore.exact_instance_stats98(item) then return nil end
    local ok,power=pcall(Items.expertise_level,item,true,false)
    power=ok and tonumber(power) or nil
    if not power or not (power>=0 and power<math.huge) or power%1~=0 then return nil end
    return power
end
local function compatible_stats36(source,target)
    local a,b=stat_schema36(source),stat_schema36(target)
    if not a or not b then return nil end
    for display in pairs(a) do if not b[display] then return false end end
    return true
end
local function projected_item36(item,target)
    if type(item)~='table' or type(target)~='string' then return nil end
    if item.weapon_template==target then return item end
    local family,target_family=weapon_family(item.weapon_template),weapon_family(target)
    if not family or not target_family then return nil end
    if family~=target_family then return nil,false end
    local compatible=compatible_stats36(item.weapon_template,target)
    if compatible==false then return nil,false end
    if not compatible or type(item.base_stats)~='table' or #item.base_stats~=5 then return nil end
    local source=WeaponTemplates[item.weapon_template].base_stats
    local dest=stat_schema36(target)
    local stats,seen={},{}
    for i,stat in ipairs(item.base_stats) do
        local key=type(stat)=='table' and stat.name
        local display=key and source[key] and source[key].display_name
        local new_key=display and dest[display]
        local value=type(stat)=='table' and tonumber(stat.value)
        if not new_key or seen[new_key] or not value or value~=value or value<0 or value>1 then return nil end
        local clone={};for k,v in pairs(stat) do clone[k]=v end
        clone.name=new_key;stats[i]=clone;seen[new_key]=true
    end
    return setmetatable({weapon_template=target,base_stats=stats},{__index=item})
end
local function projected_bestdump(item, archetype, target_template)
    local projected=projected_item36(item,target_template)
    return projected and bestdump_verdict(projected,archetype) or nil
end

CleanupSafety28 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
local function unlocked_targets36(candidate)
    local snapshot=mark_snapshot36
    local item=candidate and candidate.store_item
    local pattern=item and item.parent_pattern
    if not snapshot or snapshot.account==nil or snapshot.account~=account36() or not Managers or not Managers.data_service
        or snapshot.service~=Managers.data_service.mastery or (snapshot.host._bi_economic_revision53 or 0)~=snapshot.revision100
        or not snapshot.host.progression_mastery_current101(snapshot.tracks)
        or type(pattern)~='string'
        or type(Mastery.get_all_mastery_marks)~='function' then return {} end
    if snapshot.marks[pattern] == nil then
        local data=snapshot.tracks[pattern]
        if type(data)~='table' or data.mastery_id~=pattern then
            for _,track in pairs(snapshot.tracks) do
                if type(track)=='table' and track.mastery_id==pattern then data=track;break end
            end
        end
        local out={}
        if type(data)=='table' and data.mastery_id==pattern then
            local ok,marks=pcall(Mastery.get_all_mastery_marks,data)
            if ok and type(marks)=='table' then
                for _,mark in ipairs(marks) do
                    local native=type(mark)=='table' and mark.item
                    local target=native and (native.weapon_progression_template or native.weapon_template)
                    local id=native and (native.name or native.id)
                    if mark.unlocked==true and type(target)=='string' and type(id)=='string' and id~=''
                        and (native.parent_pattern==nil or native.parent_pattern==pattern) then out[target]={id=id,archetypes=native.archetypes} end
                end
            end
        end
        snapshot.marks[pattern]=out
    end
    local targets={}
    for target,mark in pairs(snapshot.marks[pattern]) do
        local allowed=type(mark.archetypes)~='table'
        if not allowed then for k,v in pairs(mark.archetypes) do
            if v==candidate.archetype or (k==candidate.archetype and v==true) then allowed=true;break end
        end end
        if allowed and target~=candidate.weapon_template and weapon_family(target)==candidate.weapon_family
            and compatible_stats36(candidate.weapon_template,target) then targets[#targets+1]=target end
    end
    table.sort(targets)
    return targets
end

local function reserved_target36(policy, owner, family, target)
    local reservations=policy and policy.coverage_reservations36
    return reservations and reservations[owner] and reservations[owner][family] and reservations[owner][family][target]
end

-- An exact first copy of a brand-new family has no owned donor or
-- replacement cost to compare. Require a fully witnessed physical owner.
local function owner_unknown103(candidate,policy,owner)
    local unknown=policy.owner_unknown103 and policy.owner_unknown103[owner]
    if type(unknown)~='table' then return unknown==true end
    local pattern=candidate.store_item and candidate.store_item.parent_pattern
    return unknown['*']==true or type(pattern)~='string' or unknown[pattern]==true
end
function GodrollStore.direct_missing_mk103(candidate,policy)
    if not policy or not policy.purchase_scope103 or not policy.links_known103
        or policy.unbound_gear103 and not (candidate and candidate.scope111==true) or type(policy.owner_unknown103)~='table'
        or not candidate or candidate.kind~='godroll' or candidate.source_strict37~=true then return false end
    local owner,family,template=candidate.character_id,candidate.weapon_family,candidate.weapon_template
    if type(owner)~='string' or not policy.profiles36[owner] or owner_unknown103(candidate,policy,owner)
        or type(family)~='string' or type(template)~='string' or template==''
        or type(candidate.price)~='number' or not (candidate.price>=0 and candidate.price<math.huge)
        or type(candidate.item_level)~='number' or not (candidate.item_level>=0 and candidate.item_level<math.huge) then return false end
    local by_family=policy.all_family_entries46[owner]
    local links=policy.linked_families72[owner]
    if links and candidate.store_item and links[candidate.store_item.parent_pattern]
        or reserved_target36(policy,owner,family,template) then return false end
    local rows=by_family and by_family[family]
    if not rows then return true end
    local reserved=policy.coverage_reservations36[owner]
    if reserved and reserved[family] and next(reserved[family]) then return false end
    local seen={}
    for _,entry in ipairs(rows) do
        -- Each known existing strict Mk is its sole keeper. Any spare, unknown
        -- quality or exact candidate Mk must go through full gap_target36.
        local mark=entry.weapon_template
        if type(mark)~='string' or mark==template or seen[mark] or entry.strict~=true
            or type(entry.gear_id)~='string' then return false end
        seen[mark]=true
    end
    return #rows>0
end

-- Existing free duplicates can cover at most one missing target per physical
-- gear ID. Do not buy again merely because reconciliation has not run for a
-- different operative. Unknown protection is not evidence of a free donor.
local function gap_target36(candidate, policy, covered)
    local owner=tostring(candidate.character_id or '')
    local family=candidate.weapon_family
    local targets=unlocked_targets36(candidate)
    if candidate.source_strict37~=false and type(candidate.weapon_template)=="string" then
        targets[#targets+1]=candidate.weapon_template
    end
    table.sort(targets)
    local missing,unique={},{}
    for _,target in ipairs(targets) do
        if not unique[target] and not (covered and covered[target]) and not reserved_target36(policy,owner,family,target) then
            unique[target]=true;missing[#missing+1]=target
        end
    end
    if #missing==0 then return nil end
    local entries=policy.family_entries and policy.family_entries[owner] and policy.family_entries[owner][family] or {}
    local all=policy.all_family_entries46 and policy.all_family_entries46[owner] and policy.all_family_entries46[owner][family] or entries
    local keepers,spares,groups,present={},{},{},{}
    for _,e in ipairs(all) do present[e.weapon_template]=(present[e.weapon_template] or 0)+1 end
    for _,e in ipairs(entries) do
        if e.gear_id and e.weapon_template and e.item then
            local g=groups[e.weapon_template] or {};groups[e.weapon_template]=g;g[#g+1]=e
        end
    end
    for mk,g in pairs(groups) do
        keepers[mk]=#g==1 and g[1] or ReplacementPolicy.canonical43(g)
        -- Unknown ranking or protection must not trigger speculative purchases.
        if not keepers[mk] then return nil,"OWNED_CANONICAL_UNKNOWN" end
    end
    local loadout_only, raw_by_id
    if policy.profiles36 and type(GodrollStore.character_protection)=='function' then
        raw_by_id=policy.gear_by_owner37 and policy.gear_by_owner37[owner]
        if not raw_by_id and policy.gear36 then
            raw_by_id={}
            for key,raw in pairs(policy.gear36) do
                if type(raw)=='table' and tostring(raw.characterId or raw.character_id or '')==owner then
                    local id=tostring(raw.uuid or raw.gear_id or raw.gearId or key)
                    raw_by_id[id]=raw
                end
            end
        end
        if raw_by_id then
            -- Reference collection only needs ID membership. Read live saved
            -- references for this candidate using the existing owner index.
            local ok,_,_,_,refs=pcall(GodrollStore.character_protection,policy.profiles36[owner],owner,raw_by_id)
            if ok and type(refs)=='table' then loadout_only=refs end
        end
    end
    if #all>0 and not loadout_only then return nil,"OWNED_REFERENCES_UNKNOWN" end
    local seen={}
    local fallback={}
    for _,e in ipairs(all) do
        if not keepers[e.weapon_template] then
            local prior=fallback[e.weapon_template]
            local used=loadout_only and loadout_only[tostring(e.gear_id)]
            local prior_used=prior and loadout_only and loadout_only[tostring(prior.gear_id)]
            if not prior or (used and not prior_used) or (not used==not prior_used and tostring(e.gear_id)<tostring(prior.gear_id)) then fallback[e.weapon_template]=e end
        end
    end
    if loadout_only then
        for _,e in ipairs(all) do
            local id=tostring(e.gear_id or '')
            if id~='' and ((keepers[e.weapon_template] and keepers[e.weapon_template].gear_id~=e.gear_id)
                or (not keepers[e.weapon_template] and (present[e.weapon_template] or 0)>1 and e.strict==false and fallback[e.weapon_template]~=e))
                and not e.locked and not seen[id] and not loadout_only[id] and raw_by_id[id]
                and not CleanupSafety28.h40_pending_reason34(policy.mod36,owner,id)
                and not CleanupSafety28.mark_pending_reason36(policy.mod36,owner,id,e.item) then
                seen[id]=true;spares[#spares+1]=e
            end
        end
    end
    local match,why=ReplacementPolicy.assign46(spares,missing,function(entry,target)
        if entry.weapon_template==target or not projected_bestdump(entry.item,candidate.archetype,target) then return nil end
        local item=projected_item36(entry.item,target)
        if not item then return nil,true end
        return {gear_id=entry.gear_id,item=item,weapon_template=target,archetype=candidate.archetype,character_id=owner,require_exact48=true}
    end)
    if not match then return nil,why end
    -- A legal owned donor takes precedence over BUY. Defer if an existing
    -- compatible donor is reserved by references or pending work; the owning
    -- lifecycle must settle it before buying a redundant copy.
    local deferred,best_target,best_quote,unknown_quote=false,nil,nil,false
    for _,target in ipairs(missing) do
        if match[target] then deferred=true else
            local uncertain=false
            for _,e in ipairs(all) do
                if e.weapon_template~=target and ((keepers[e.weapon_template] and keepers[e.weapon_template].gear_id~=e.gear_id)
                    or (not keepers[e.weapon_template] and (present[e.weapon_template] or 0)>1 and e.strict==false and fallback[e.weapon_template]~=e))
                    and projected_bestdump(e.item,candidate.archetype,target) and not seen[tostring(e.gear_id)] then uncertain=true;break end
            end
            if uncertain then deferred=true elseif projected_bestdump(candidate.store_item,candidate.archetype,target) then
                local projected=projected_item36(candidate.store_item,target)
                local quote=projected and candidate.price~=nil and ReplacementPolicy.entry_cost46({item=projected,
                    weapon_template=target,archetype=candidate.archetype,character_id=owner,require_exact48=true},candidate.price,candidate.currency)
                if not quote then unknown_quote=true
                elseif not best_quote or ReplacementPolicy.compare_costs43(quote,best_quote,true)==-1 then
                    best_target,best_quote=target,quote
                end
            end
        end
    end
    if unknown_quote then return nil,"MISSING_MK_EXACT_QUOTE_UNKNOWN" end
    if best_target then return best_target,nil,best_quote end
    return nil,deferred and "OWNED_DONOR_PENDING" or "NO_UNASSIGNED_GAP"
end

function GodrollStore.mastery_snapshot53()
    local s=mark_snapshot36
    if s and s.account==account36() and Managers and Managers.data_service
        and s.service==Managers.data_service.mastery and (s.host._bi_economic_revision53 or 0)==s.revision100
        and s.host.progression_mastery_current101(s.tracks) then return s.tracks end
end

function GodrollStore.material_quote_entries47(policy,candidates,offer_families_only,tick75)
    local entries, relevant, seen={},{},{}
    for _,c in ipairs(candidates or {}) do
            if tick75 then tick75() end
        if c.kind=='godroll' and c.character_id and c.weapon_family then
            local k=tostring(c.character_id);local families=relevant[k] or {};relevant[k]=families
            families[c.weapon_family]=true
        end
    end
    local function append(entry)
        local item=entry.item
        if not item or not entry.character_id or not entry.archetype then return end
        local a=entry.archetype; if type(a)=='table' then a=a.name end
        local mk=entry.weapon_template or entry.template
        if type(a)~='string' or type(mk)~='string' or type(item.parent_pattern)~='string' or type(item.name)~='string' then return end
        local key=table.concat({tostring(entry.character_id),a,item.parent_pattern,mk,item.name},'\0')
        if not seen[key] then seen[key]=true;entries[#entries+1]=entry end
    end
    local function quote_item(item,target)
        local projected=projected_item36(item,target)
        if not projected or target==item.weapon_template then return projected end
        local marks=GodrollStore.mastery_snapshot53() and mark_snapshot36.marks[item.parent_pattern]
        local destination=marks and marks[target]
        if not destination or type(destination.id)~='string' then return nil end
        return setmetatable({name=destination.id},{__index=projected})
    end
    for owner,families in pairs(policy.all_family_entries46 or {}) do
        for family,group in pairs(families) do
          if not offer_families_only or relevant[tostring(owner)] and relevant[tostring(owner)][family] then
            for _,entry in ipairs(group) do
            if tick75 then tick75() end
                append(entry)
                if entry.item and entry.archetype and entry.character_id and entry.weapon_template then
                    local targets=unlocked_targets36({store_item=entry.item,archetype=entry.archetype,
                        character_id=entry.character_id,weapon_template=entry.weapon_template,
                        weapon_family=weapon_family(entry.weapon_template)})
                    for _,target in ipairs(targets) do
            if tick75 then tick75() end
                        local item=quote_item(entry.item,target)
                        if item then append({item=item,weapon_template=target,
                            archetype=entry.archetype,character_id=entry.character_id}) end
                    end
                end
            end
          end
        end
    end
    for _,candidate in ipairs(candidates or {}) do
            if tick75 then tick75() end
        if candidate.kind=='godroll' and candidate.store_item then
            local targets=unlocked_targets36(candidate)
            targets[#targets+1]=candidate.weapon_template
            for _,target in ipairs(targets) do
            if tick75 then tick75() end
                local item=quote_item(candidate.store_item,target)
                if item then append({item=item,weapon_template=target,archetype=candidate.archetype,character_id=candidate.character_id}) end
            end
        end
    end
    return entries
end

local function smart_replacement_target(candidate, policy, progression62)
	if type(ReplacementPolicy) ~= "table" or type(ReplacementPolicy.evaluate_acquisition) ~= "function" then
		return nil
	end

	-- Buying a stronger spare is allowed for ANY enabled operative. Only the
	-- currently selected operative can switch Mk/equip/retire during lifecycle.
	local character_key = candidate and candidate.character_id and tostring(candidate.character_id) or nil
	local family = candidate and candidate.weapon_family
	local entries_by_character = policy and policy.family_entries and character_key and policy.family_entries[character_key]
	local entries = entries_by_character and family and entries_by_character[family]
	local store_item = candidate and candidate.store_item
	if type(entries) ~= "table" or type(store_item) ~= "table" then return nil end

	-- Compare the BEST strict #1 copy of each distinct Mk. A throwaway weak
	-- duplicate is not the weakest *coverage* link; this prevents buying a
	-- Power-350 duplicate solely to improve Power-100 when that Mk already
	-- has Power-400 and another Mk still only has Power-300.
    local best_per_mk,groups = {},{}
    for _,entry in ipairs(entries) do
        if entry and entry.gear_id and entry.item and entry.weapon_template then
            local group=groups[entry.weapon_template] or {};groups[entry.weapon_template]=group;group[#group+1]=entry
        end
    end
    for mk,group in pairs(groups) do
        local chosen,why=ReplacementPolicy.canonical43(group)
        if not chosen then return nil,nil,why end
        best_per_mk[mk]=chosen
    end
	local ordered = {}
	for _, entry in pairs(best_per_mk) do ordered[#ordered + 1] = entry end
    table.sort(ordered, function(left, right)
        return tostring(left.weapon_template)<tostring(right.weapon_template)
    end)

	-- Prefer the weakest compatible Mk, but test the next Mk when the offer's
	-- strict BestDump distribution cannot be projected onto the absolute weakest.
	-- The Mk switch itself is free and revalidated from the authoritative inventory.
    -- Compare the optimal coverage cost before and after the offer, not just
    -- a disposable duplicate. Restrict moving edges to currently executable
    -- free Mk routes; pending references remain owned by the lifecycle.
    local all=policy.all_family_entries46 and policy.all_family_entries46[character_key]
    all=all and all[family] or entries
    local targets,required={},{}
    for mk in pairs(best_per_mk) do targets[#targets+1]=mk;required[mk]=true end
    local raw_by_id=policy.gear_by_owner37 and policy.gear_by_owner37[character_key]
    if not raw_by_id or not policy.profiles36 then return nil,nil,'OWNED_REFERENCES_UNKNOWN' end
    local protected,_,_,refs=GodrollStore.character_protection(policy.profiles36[character_key],character_key,raw_by_id)
    if not protected or type(refs)~='table' then return nil,nil,'OWNED_REFERENCES_UNKNOWN' end
    local reserved=CleanupSafety28.pending_gear(character_key)
    if not reserved then return nil,nil,'OWNED_RESERVATIONS_UNKNOWN' end
    local function project_owned(entry,mk)
        local id=tostring(entry.gear_id)
        if mk==entry.weapon_template then
            if entry.strict==true or bestdump_verdict(entry.item,candidate.archetype) then return entry end
            return nil
        end
        if entry.locked or refs[id] or reserved[id]
            or CleanupSafety28.h40_pending_reason34(policy.mod36,character_key,id)
            or CleanupSafety28.mark_pending_reason36(policy.mod36,character_key,id,entry.item) then return nil end
        if entry.strict and #(groups[entry.weapon_template] or {})<2 then return nil end
        local legal=false
        for _,target in ipairs(unlocked_targets36({store_item=entry.item,weapon_template=entry.weapon_template,
            weapon_family=family,archetype=candidate.archetype})) do if target==mk then legal=true;break end end
        if not legal or not projected_bestdump(entry.item,candidate.archetype,mk) then return nil end
        local projected=projected_item36(entry.item,mk)
        return projected and {gear_id=id,item=projected,weapon_template=mk,archetype=candidate.archetype,character_id=character_key} or nil
    end
    local baseline,base_reason,base_cost=ReplacementPolicy.assign46(all,targets,project_owned,required)
    if not baseline then return nil,nil,base_reason end
    -- A cheaper owned allocation must settle before a purchase. The existing
    -- receipt protocol handles one direct target, not a speculative cascade.
    for mk,keeper in pairs(baseline) do
        if keeper.gear_id~=best_per_mk[mk].gear_id or keeper.weapon_template~=mk then
            return nil,nil,'OWNED_FAMILY_REASSIGNMENT_REQUIRED59'
        end
    end
    local offer_id='OFFLINE59_OFFER:'..tostring(candidate.offer_id)
    local offer_entry={gear_id=offer_id,item=store_item,weapon_template=candidate.weapon_template}
    local with_offer={}
    for _,entry in ipairs(all) do with_offer[#with_offer+1]=entry end
    with_offer[#with_offer+1]=offer_entry
    local best_entry,best_eval
    local function sum(a,b)
        local v={};for k,n in pairs(a) do v[k]=n end
        for k,n in pairs(b) do v[k]=(v[k] or 0)+n end
        return v
    end
    for _, entry in ipairs(ordered) do
        local replacements=policy.replacement_families and policy.replacement_families[character_key]
        local reserved=replacements and replacements[family]
        local legal=entry.weapon_template==candidate.weapon_template
        if not legal then for _,target in ipairs(unlocked_targets36(candidate)) do if target==entry.weapon_template then legal=true;break end end end
		if legal and not (type(reserved)=='table' and reserved[entry.weapon_template])
            and not reserved_target36(policy,character_key,family,entry.weapon_template)
            and projected_bestdump(store_item, candidate.archetype, entry.weapon_template) then
			local projected=projected_item36(store_item,entry.weapon_template)
            local evaluation = projected and candidate.price~=nil and ReplacementPolicy.evaluate_acquisition(entry.item,projected,candidate.price,candidate.currency,{archetype=candidate.archetype,character_id=character_key,template=entry.weapon_template,progression62=progression62==true})
            if evaluation and evaluation.ok then
                local assigned,reason,after_cost=ReplacementPolicy.assign46(with_offer,targets,function(donor,mk)
                    if donor==offer_entry then
                        if mk~=entry.weapon_template then return nil end
                        local price=candidate.price
                        if evaluation.marks_price62 then price=nil end
                        return {gear_id=offer_id,item=projected,weapon_template=mk,archetype=candidate.archetype,
                            character_id=character_key,purchase_price59=price,purchase_currency59=candidate.currency}
                    end
                    -- The scoped progression owner will qualify its ordered linked suffix
                    -- separately. Do not lose a proven direct improvement just because
                    -- a cheaper unconstrained graph would move other keepers first.
                    if progression62==true and (mk==entry.weapon_template or donor~=baseline[mk]) then return nil end
                    return project_owned(donor,mk)
                end,required)
                if not assigned then return nil,nil,reason end
                local direct=assigned[entry.weapon_template]==offer_entry
                for mk,keeper in pairs(baseline) do
                    if mk~=entry.weapon_template and assigned[mk]~=keeper then direct=false end
                end
                if not direct or ReplacementPolicy.compare_costs43(after_cost,base_cost,false)~=-1 then
                    evaluation.ok=false
                else
                    evaluation.family_before_cost59=base_cost
                    evaluation.family_after_cost59=after_cost
                end
            end
            if evaluation and evaluation.ok then
                -- Compare net collection cost: oldB+newA vs oldA+newB.
                if not best_eval or ReplacementPolicy.compare_costs43(
                    sum(evaluation.new_cost,best_eval.old_cost),sum(best_eval.new_cost,evaluation.old_cost),true)==-1 then
                    best_entry,best_eval=entry,evaluation
                end
            end
            if not evaluation or not evaluation.old_cost or not evaluation.new_cost then return nil,nil,evaluation and evaluation.reason or "NATIVE_QUOTE_UNKNOWN" end
		end
	end
	return best_entry,best_eval
end

local function candidate_improves_owned(candidate, policy, progression62)
	if not candidate or candidate.kind ~= "godroll" then
		return true
	end

	candidate.acquisition_reason = nil
	candidate.replacement_target_gear_id = nil
	candidate.replacement_target_template = nil
	candidate.replacement_evaluation = nil
	candidate.acquisition_block_reason = nil
    candidate.projected_target37 = nil
    candidate.direct_missing_mk103 = nil

	local character_key = candidate.character_id and tostring(candidate.character_id)
    if candidate.scope111 and (not policy or not policy.purchase_scope103 or not policy.links_known103
        or not policy.profiles36[character_key] or owner_unknown103(candidate,policy,character_key)) then
        candidate.acquisition_block_reason='WEAPON_OWNER_COLLECTION_UNKNOWN111';return false
    end
    local family = candidate.weapon_family
    local template = candidate.weapon_template
    local variants = policy and policy.variants and character_key and policy.variants[character_key]
	local family_variants = variants and family and variants[family]
    local linked=policy and policy.linked_families72 and policy.linked_families72[character_key]
    if linked and candidate.store_item and linked[candidate.store_item.parent_pattern] then
        candidate.acquisition_block_reason='LINKED_FAMILY_RESERVED72';return false
    end
    if progression62~=true and GodrollStore.direct_missing_mk103(candidate,policy) then
        candidate.acquisition_reason='missing_mk'
        candidate.replacement_target_template=template
        candidate.direct_missing_mk103=true
        return true
    end

    -- Exact source Mk is included in the shared owner-scoped assignment.
    local gap,why,quote = nil,nil,nil
    if policy then gap,why,quote=gap_target36(candidate,policy,family_variants) end
    if why and why~="NO_UNASSIGNED_GAP" then
        candidate.acquisition_block_reason=why;return false
    end
    if gap then
        if not quote then candidate.acquisition_block_reason='MISSING_MK_EXACT_QUOTE_UNKNOWN';return false end
        candidate.acquisition_reason = 'missing_mk'
        candidate.replacement_target_template = gap
        candidate.projected_target37 = gap~=template or candidate.source_strict37==false
        if candidate.scope111 and gap==template and candidate.source_strict37==true then candidate.direct_missing_mk103=true end
        return true
    end

    if type(candidate.item_level)~='number' or (candidate.item_level<300 and progression62~=true) then
        candidate.acquisition_block_reason='REPLACEMENT_POWER_BELOW_300';return false
    end
    -- Missing coverage above was exempt; additional acquisition is not.
    -- A projected strict destination can also be a useful upgrade of covered Mk.

	-- Exact Mk already exists. Buy a stronger strict #1 spare for a compatible
	-- Mk using verified Power/rarity economics and the 300 Power floor.
	local target, evaluation, quote_reason = smart_replacement_target(candidate, policy, progression62)
    if quote_reason then candidate.acquisition_block_reason=quote_reason;return false end
	if target and evaluation then
		candidate.acquisition_reason = "smart_replacement"
		candidate.replacement_target_gear_id = tostring(target.gear_id)
		candidate.replacement_target_template = target.weapon_template
		candidate.replacement_evaluation = evaluation
        if candidate.source_strict37==false or candidate.weapon_template~=target.weapon_template then candidate.projected_target37=true end
		return true
	end

	return false
end

-- Shared collection is a capacity question for this exact target, not a
-- requirement that every other Mk be strict and unique.  Keep unqualified
-- participants possible, and never turn a shared row into an owned donor.
function GodrollStore.shared_target113(candidate,policy,tick)
    local owner,family,target=candidate.character_id,candidate.weapon_family,candidate.replacement_target_template
    local context=candidate.collection110
    local mod=policy and policy.mod36
    local roster=context and context.roster
    local epoch=candidate.frontier109
    if type(target)~='string' or not mod or not roster or not roster.owners[owner] or roster.holds[owner] or not epoch then return false end
    local index=mod.physical_index112(epoch,roster,context.gear,tick)
    if not index or index.invalid then return false end
    local assignments=mod.physical_assignment113(epoch,roster,context.gear,tick) or {}
    local function step() if tick then tick() end end
    local pattern=candidate.store_item.parent_pattern
    local replacing=candidate.acquisition_reason=='smart_replacement'
    local demand,targets,edges={},{},{}
    local function key(who,mk) return who..'\0'..mk end
    local selected=key(owner,target)
    demand[selected]=replacing and 0 or 1
    targets[selected]={owner=owner,mk=target}
    local function need(who,mk)
        local profile=roster.owners[who]
        if not profile or not profile_is_enabled(mod,profile) or roster.holds[who] or owner_unknown103(candidate,policy,who) then return end
        local v=policy.variants[who];v=v and v[family]
        if v and v[mk] or reserved_target36(policy,who,family,mk) then return end
        local k=key(who,mk);demand[k]=1;targets[k]={owner=who,mk=mk}
    end
    -- A demand is a real eligible native target, not one target for every
    -- roster entry merely because a shared item might fit its archetype.
    for _,offer in ipairs(context.weapon_offers and context.weapon_offers[family] or {}) do
        step()
        local p=roster.owners[offer.character_id]
        if p and archetype_name(p)==offer.archetype and offer.store_item and offer.store_item.parent_pattern==pattern then
            if offer.source_strict37==true then need(offer.character_id,offer.weapon_template) end
            for _,mk in ipairs(unlocked_targets36(offer)) do
                if projected_bestdump(offer.store_item,offer.archetype,mk) then need(offer.character_id,mk) end
            end
        end
    end
    -- A known exact keeper is not a second candidate for its own slot. Local
    -- spare projection uses the same canonical and protection rules as the
    -- ordinary Mk assignment. Never move a saved/favourite/locked item here.
    for who,families in pairs(policy.all_family_entries46 or {}) do
        local rows=families[family]
        if rows and roster.owners[who] then
            local groups={}
            for _,e in ipairs(rows) do
                step();local group=groups[e.weapon_template] or {};groups[e.weapon_template]=group;group[#group+1]=e
            end
            local raw=policy.gear_by_owner37[who]
            local protected,_,_,refs=GodrollStore.character_protection(roster.owners[who],who,raw)
            local reserved=CleanupSafety28.pending_gear(who)
            if protected and refs and reserved then
            for mk,group in pairs(groups) do
                local strict={};for _,e in ipairs(group) do if e.strict then strict[#strict+1]=e end end
                local keeper
                if #strict>0 then keeper=ReplacementPolicy.canonical43(strict)
                else table.sort(group,function(a,b)return a.gear_id<b.gear_id end);keeper=group[1] end
                for _,e in ipairs(group) do
                    step();local id=e.gear_id
                    if keeper and e~=keeper and not e.locked and not protected[id] and not refs[id] and not reserved[id]
                        and not CleanupSafety28.h40_pending_reason34(mod,who,id)
                        and not CleanupSafety28.mark_pending_reason36(mod,who,id,e.item) then
                        local allowed={}
                        for _,dest in ipairs(unlocked_targets36({store_item=e.item,weapon_template=mk,weapon_family=family,archetype=e.archetype})) do allowed[dest]=true end
                        for k,t in pairs(targets) do
                            step()
                            if demand[k]>0 and who==t.owner and allowed[t.mk] and projected_bestdump(e.item,e.archetype,t.mk) then
                                edges[id]=edges[id] or {};edges[id][k]='confirmed'
                            end
                        end
                    end
                end
            end
            end
        end
    end
    local function reference_allows(id,who)
        local refs=roster.ref_owners113[id] or {}
        local saved=index.saved_refs119 and index.saved_refs119[id] or {}
        local has_refs=next(refs)~=nil or next(saved)~=nil
        return not has_refs or refs[who] or saved[who],has_refs
    end
    local function projection(entry,who,mk)
        local allowed,referenced=reference_allows(entry.id,who)
        if not allowed then return nil end
        local fixed=assignments[entry.id]
        if fixed and fixed.fixed118 and fixed.owner~=who then return nil end
        local available=mod.physical_available117(epoch,roster,entry,who)
        if available==false then return nil end
        local item=entry.item or entry.capacity_item113
        if not item then return 'possible' end
        if item.parent_pattern and item.parent_pattern~=pattern then return nil end
        local arch=archetype_name(roster.owners[who])
        if item.weapon_template==mk then
            local v=verdict_for_archetype(item,arch,true)
            if v and (v.status~='god' or v.matched_index~=1) then return nil end
            return v and entry.known and entry.item and available==true and index.assignment_ready113 and 'confirmed' or 'possible'
        end
        if referenced or entry.row.locked==true or entry.row.is_locked==true then return nil end
        local projected,compatible=projected_item36(item,mk)
        if compatible==false then return nil end
        if not projected then return 'possible' end
        local v=verdict_for_archetype(projected,arch,true)
        if v and (v.status~='god' or v.matched_index~=1) then return nil end
        local legal=false
        for _,dest in ipairs(unlocked_targets36({store_item=item,weapon_template=item.weapon_template,weapon_family=family,archetype=arch})) do
            if dest==mk then legal=true;break end
        end
        local snap=mark_snapshot36
        if not legal and snap and snap.account==account36() and snap.host.progression_mastery_current101(snap.tracks)
            and snap.revision100==(snap.host._bi_economic_revision53 or 0) and snap.tracks[pattern] then return nil end
        -- Shared projection is planning capacity only. It never grants a
        -- mark switch or destructive ownership of that physical item.
        return 'possible'
    end
    for id,entry in pairs(index.shared) do
        step()
        if entry.domain113=='UNKNOWN' or entry.weapon and (not entry.pattern or entry.pattern==pattern) then
            for k,t in pairs(targets) do
                step()
                if demand[k]>0 then
                    local q=projection(entry,t.owner,t.mk)
                    if q then edges[id]=edges[id] or {};edges[id][k]=q end
                end
            end
        end
    end
    local match=mod.physical_match_quota117(demand,edges,selected,tick)
    if not match then return false end
    if not replacing then
        -- A target left empty by a maximum possible matching is a real
        -- shortage: one additional exact item increases coverage. A fresh
        -- collection is required after each native purchase.
        return match.target_min_at_max<match.target_need and match.possible_max<match.slots
    end
    -- Existing local replacement economics are authoritative. Only a shared
    -- alternative that is not already needed by another target competes.
    local arch=candidate.archetype or archetype_name(candidate.profile)
    for id,shared in pairs(candidate.shared113 or {}) do
        step()
        local entry=shared.entry
        if entry and shared.reserved_elsewhere118~=true then
            local assigned=match.confirmed_allocation[id]
            local needed=assigned and edges[id] and edges[id][assigned]=='confirmed'
            if not needed then
                local q=projection(entry,owner,target)
                if q then
                    local item=entry.item or entry.capacity_item113
                    if not item then return false end
                    local projected=projected_item36(item,target)
                    local offer=projected_item36(candidate.store_item,target)
                    local evaluation=projected and offer and ReplacementPolicy.evaluate_acquisition(projected,offer,candidate.price,candidate.currency,
                        {archetype=arch,character_id=owner,template=target})
                    if not evaluation or not evaluation.ok then return false end
                end
            end
        end
    end
    return true
end

local function record_owned_candidate(candidate, policy)
	if not candidate or candidate.kind ~= "godroll" or not candidate.character_id or not candidate.weapon_family or type(policy) ~= "table" then
		return
	end

	policy.family_counts = type(policy.family_counts) == "table" and policy.family_counts or {}
	policy.family_capacities = type(policy.family_capacities) == "table" and policy.family_capacities or {}
	policy.families = type(policy.families) == "table" and policy.families or {}
	policy.variants = type(policy.variants) == "table" and policy.variants or {}
	policy.family_entries = type(policy.family_entries) == "table" and policy.family_entries or {}
	policy.replacement_families = type(policy.replacement_families) == "table" and policy.replacement_families or {}
	local character_key = tostring(candidate.character_id)
	local family = candidate.weapon_family
	local counts = policy.family_counts[character_key] or {}
	local capacities = policy.family_capacities[character_key] or {}
	local families = policy.families[character_key] or {}
	local variants = policy.variants[character_key] or {}
	local family_variants = variants[family] or {}
	local family_entries_by_character = policy.family_entries[character_key] or {}
	local family_entries = family_entries_by_character[family] or {}

	policy.family_counts[character_key] = counts
	policy.family_capacities[character_key] = capacities
	policy.families[character_key] = families
	policy.variants[character_key] = variants
	policy.family_entries[character_key] = family_entries_by_character
	variants[family] = family_variants
	family_entries_by_character[family] = family_entries

	capacities[family] = tonumber(candidate.weapon_family_capacity) or weapon_family_capacity(candidate.weapon_template)
	families[family] = true

	if candidate.acquisition_reason == "smart_replacement" then
		local replacements = policy.replacement_families[character_key] or {}
		policy.replacement_families[character_key] = replacements
        local targets=type(replacements[family])=='table' and replacements[family] or {}
        replacements[family]=targets
        if candidate.replacement_target_template then targets[candidate.replacement_target_template]=true end
		return
	end

    local target=candidate.replacement_target_template
    if candidate.acquisition_reason=='missing_mk' and target and target~=candidate.weapon_template then
        policy.coverage_reservations36=policy.coverage_reservations36 or {}
        local by_owner=policy.coverage_reservations36[character_key] or {}
        policy.coverage_reservations36[character_key]=by_owner
        local by_family=by_owner[family] or {};by_owner[family]=by_family
        by_family[target]=tostring(candidate.offer_id or '?')
        -- This reservation is not actual ownership of the target Mk.
    end
	if candidate.source_strict37==false or (target and target~=candidate.weapon_template) then return end
    counts[family] = (tonumber(counts[family]) or 0) + 1
	if type(candidate.weapon_template) == "string" and candidate.weapon_template ~= "" then
		family_variants[candidate.weapon_template] = true
	end
end

local function normalized_offer(mod, profile, offer, diagnostics)
	if mod:get("automatic_curio_godroll_enabled") ~= true then
		return
	end

	local sku = offer and offer.sku
	local description = offer and offer.description
	local offer_id = offer and offer.offerId
	local price = offer and offer.price and offer.price.amount

	if not offer_is_active(offer) or not sku or sku.category ~= "item_instance" or type(description) ~= "table" or not offer_id or type(price) ~= "table" then
		return
	end

	-- v4.6: the store may advertise a virtual/random offer. Passing it to
	-- MasterItems produces repeated cache errors; no real gear is associated.
	if description.id == "random-item" then
		return
	end

	local resolved, item = pcall(MasterItems.get_store_item_instance, description)

	if not resolved or not item or not WEAPON_ITEM_TYPES[item.item_type] or not item.weapon_template then
		return
	end

	if diagnostics then
		diagnostics.weapons = (diagnostics.weapons or 0) + 1
	end

	local verdict = bestdump_verdict(item, archetype_name(profile))
	-- An unqualified source may be considered only if a real sibling schema projects strict.
    -- Unlock is checked after the account mastery GET, then again during requote.
    if not verdict then
        local source = item.weapon_template
        local family = weapon_family(item)
        local compatible=false
        if family then
            for target in pairs(WeaponTemplates) do
                if target~=source and weapon_family(target)==family and projected_bestdump(item,archetype_name(profile),target) then compatible=true;break end
            end
        end
        if not compatible then return end
    end
	if diagnostics and verdict then
		diagnostics.godrolls = (diagnostics.godrolls or 0) + 1
	end

	local amount = tonumber(price.amount)
	local currency = price.type

	if not amount or amount < 0 or type(currency) ~= "string" then
		return
	end

	local family = weapon_family(item)

	if not family then
		return
	end

	return {
		archetype = archetype_name(profile),
		character_id = profile.character_id,
		character_name = character_name(profile),
		class_name = localized_class_name(profile),
		currency = currency,
		gear_id = description.gear_id or description.gearId,
		item_level = item_level(item),
		rarity = tonumber(item.rarity) or 0,
		store_item = item,
		kind = "godroll",
		matched_index = verdict and verdict.matched_index or nil,
        source_strict37 = verdict~=nil,
		offer = offer,
		offer_id = offer_id,
		price = amount,
		profile = profile,
		verdict_status = verdict and verdict.status or "PROJECTED_TARGET_CANDIDATE",
		weapon_family = family,
		weapon_family_capacity = weapon_family_capacity(item),
		weapon_name = localized_weapon_name(item),
		weapon_template = item.weapon_template,
	}
end

local function add_loadout_gear_ids(target, loadout)
	for _, entry in pairs(loadout or {}) do
		local gear_id = type(entry) == "table" and (entry.gear_id or entry.gearId or entry.uuid) or type(entry) == "string" and entry or nil

		if gear_id then
			target[tostring(gear_id)] = true
		end
	end
end

local function referenced_loadout_gear_ids(source, known_ids)
	local referenced = {}
	local scanned = {}
	local collected = {}

	local function collect(value, depth)
		if depth > 12 then
			return
		end

		local value_type = type(value)

		if value_type == "string" then
			if known_ids[value] then
				referenced[value] = true
			end
			return
		elseif value_type ~= "table" or collected[value] then
			return
		end

		collected[value] = true

		for key, nested in pairs(value) do
			if type(key) == "string" and known_ids[key] then
				referenced[key] = true
			end

			collect(nested, depth + 1)
		end
	end

	local function scan(value, depth)
		if depth > 12 or type(value) ~= "table" or scanned[value] then
			return
		end

		scanned[value] = true

		for key, nested in pairs(value) do
			local key_name = type(key) == "string" and string.lower(key) or ""

			-- Only IDs reachable from an explicitly loadout/preset-shaped branch are
			-- protected here. Walking the whole character save used to encounter the
			-- ordinary inventory cache as well, effectively protecting every weapon
			-- and leaving cleanup with nothing it could ever delete.
			if string.find(key_name, "loadout", 1, true) or string.find(key_name, "preset", 1, true) then
				collect(nested, depth + 1)
			elseif type(nested) == "table" then
				scan(nested, depth + 1)
			end
		end
	end

	scan(source, 0)

	return referenced
end

local function merge_gear_id_set(target, source)
	for gear_id in pairs(source or {}) do
		target[tostring(gear_id)] = true
	end
end

local function character_protection(profile, character_id, known_ids)
	local managers = rawget(_G, "Managers")
	local save_manager = managers and managers.save

	if type(save_manager) ~= "table" or type(save_manager.character_data) ~= "function" then
		return nil, "character save data is unavailable"
	end

	local success, character_data = pcall(save_manager.character_data, save_manager, character_id)

	if not success or type(character_data) ~= "table" then
		return nil, "character save data is unavailable"
	end

	-- Keep loadout/preset protection as a separate set. Every GodRoll is Favorite
	-- in V4.3.9, so deriving loadout protection as `protected - favorites` would
	-- incorrectly make equipped/saved-loadout GodRolls look like free Mk donors.
	local loadout_protected = referenced_loadout_gear_ids(character_data, known_ids)
	merge_gear_id_set(loadout_protected, referenced_loadout_gear_ids(profile, known_ids))
	add_loadout_gear_ids(loadout_protected, profile and profile.loadout)
	add_loadout_gear_ids(loadout_protected, profile and profile.loadout_item_ids)

    local pending,pending_reason=CleanupSafety28.pending_gear(tostring(character_id))
    if not pending then return nil,pending_reason end
    merge_gear_id_set(loadout_protected,pending)
	local protected = {}
	merge_gear_id_set(protected, loadout_protected)

	for gear_id in pairs(character_data.favorite_items or {}) do
		protected[tostring(gear_id)] = true
	end

	return protected, character_data, save_manager, loadout_protected
end

local function favorite_owned(mod, gear, profiles,tick75)
	if mod:get("automatic_curio_godroll_enabled") ~= true or type(gear) ~= "table" then
		return 0
	end

	local profile_by_character, enabled_characters = profile_maps(mod, profiles)
	local by_character = {}

	for gear_id, raw_gear in pairs(gear) do
        if tick75 then tick75() end
		local character_id = type(raw_gear) == "table" and (raw_gear.characterId or raw_gear.character_id)
		local character_key = character_id and tostring(character_id)
		local profile = character_key and profile_by_character[character_key]

		if character_key and profile then
			local item, resolved_gear_id = resolve_gear_item(raw_gear, gear_id)

			if resolved_gear_id and cleanup_godroll_verdict(item, archetype_name(profile)) then
				local ids = by_character[character_key]

				if not ids then
					ids = {}
					by_character[character_key] = ids
				end

				ids[tostring(resolved_gear_id)] = true
			end
		end
	end

	local managers = rawget(_G, "Managers")
	local save_manager = managers and managers.save

	if type(save_manager) ~= "table" or type(save_manager.character_data) ~= "function" then
		return 0
	end

	local changed = 0

	for character_id, ids in pairs(by_character) do
		local success, character_data = pcall(save_manager.character_data, save_manager, character_id)

		if success and type(character_data) == "table" then
			character_data.favorite_items = type(character_data.favorite_items) == "table" and character_data.favorite_items or {}

            local newly_automatic={}
			for gear_id in pairs(ids) do
				if character_data.favorite_items[gear_id] ~= true then
                    newly_automatic[gear_id]=true
					character_data.favorite_items[gear_id] = true
					changed = changed + 1
				end
			end
            -- Existing Favorites never become automatically-owned by inference.
            if next(newly_automatic) then CleanupSafety28.record_auto_favorites(mod,character_id,newly_automatic) end
		end
	end

	if changed > 0 and type(save_manager.queue_save) == "function" then
		pcall(save_manager.queue_save, save_manager)
	end

	return changed
end

local function non_godroll_quality(item, archetype,qualified98)
    local verdict
    if qualified98~=nil then verdict=type(qualified98)=='table' and qualified98 or nil
    else verdict=verdict_for_archetype(item,archetype) end
    if not verdict or verdict.status=='god' or verdict.status=='god_alt' or verdict.better_mark~=nil then
		return nil
	end

	return {
		below_count = tonumber(verdict.below_count) or 99,
		item_level = item_level(item),
		lowest_value = tonumber(verdict.lowest_value) or 0,
		rating = tonumber(verdict.rating) or 0,
		spread_ok = verdict.spread_ok == true and 1 or 0,
		tied_count = tonumber(verdict.tied_count) or 99,
	}
end

local function quality_better(left, right)
	if not left then return false end
	if not right then return true end
	if left.spread_ok ~= right.spread_ok then return left.spread_ok > right.spread_ok end
	if left.below_count ~= right.below_count then return left.below_count < right.below_count end
	if left.tied_count ~= right.tied_count then return left.tied_count < right.tied_count end
	if left.rating ~= right.rating then return left.rating > right.rating end
	if left.lowest_value ~= right.lowest_value then return left.lowest_value > right.lowest_value end
	return left.item_level > right.item_level
end

-- HOTFIX28: a fallback store-cleanup path may retire a weaker non-GodRoll
-- ONLY if a same-Mk stronger/equal Power keeper already preserves all existing
-- Tier-IV perk and blessing instances. Lifecycle may first prepare a stronger
-- keeper; the fallback must never assume such preparation has occurred.
local function cleanup_preserves_t4_28(keeper, old)
	if type(keeper)~='table' or type(old)~='table' then return false end
	for _,kind in ipairs({'perks','traits'}) do
		local used={}
		for _,trait in ipairs(type(old[kind])=='table' and old[kind] or {})do
			if type(trait)~='table' then return false end
			if tonumber(trait.rarity)==4 then
				if type(trait.id)~='string' or trait.id=='' then return false end
				local found=false
				for index,other in ipairs(type(keeper[kind])=='table' and keeper[kind] or {}) do
					if not used[index] and type(other)=='table'
						and other.id==trait.id and tonumber(other.rarity)==4 then
						used[index]=true;found=true;break
					end
				end
				if not found then return false end
			end
		end
	end
	return true
end

-- Separate a valid native stat/Power observation from the user's grading
-- opt-out. A display/grade setting must not masquerade as missing Power, nor
-- may a read-only observation authorize disposal of an explicitly excluded item.
function GodrollStore.inventory_grade98(item,archetype)
    local power=GodrollStore.exact_power98(item)
    if power==nil then return nil,nil,'NATIVE_INSTANCE_FIVE_STATS_UNKNOWN98' end
    local checker=god_stat_checker()
    if not checker then return nil,power,'GRADER_UNAVAILABLE98' end
    local v,reason=verdict_for_archetype(item,archetype,true)
    if v then return v,power end
    local minimum=checker.settings and tonumber(checker.settings.min_rarity)
    if minimum and type(item.rarity)=='number' and item.rarity<minimum then
        return nil,power,'EXPLICIT_GRADE_RARITY_FILTER98'
    end
    return nil,power,reason or 'NATIVE_GRADE_POLICY_UNVERIFIED98'
end
local function cleanup_candidates(mod, gear, profiles, extra_owned_families)
	if mod:get("automatic_curio_godroll_enabled") ~= true or mod:get("automatic_curio_godroll_cleanup_weaker_copies") ~= true then
		return {}
	end

	if type(gear) ~= "table" or type(profiles) ~= "table" then
		return nil, "authoritative profile gear is unavailable"
	end

	local profile_by_character, enabled_characters = profile_maps(mod, profiles)
	local resolved_by_character = {}
	local known_ids_by_character = {}

	for gear_id, raw_gear in pairs(gear) do
		local character_id = type(raw_gear) == "table" and raw_gear.characterId
		local character_key = character_id and tostring(character_id)
		local profile = character_key and profile_by_character[character_key]

		if character_key and profile and enabled_characters[character_key]
            and (raw_gear.character_id==nil or raw_gear.character_id==character_id) then
			local item, resolved_gear_id = resolve_gear_item(raw_gear, gear_id)

			if item and resolved_gear_id and WEAPON_ITEM_TYPES[item.item_type] and item.weapon_template then
				local entries = resolved_by_character[character_key] or {}
				local known_ids = known_ids_by_character[character_key] or {}
				resolved_by_character[character_key] = entries
				known_ids_by_character[character_key] = known_ids

				local id = tostring(resolved_gear_id)
				known_ids[id] = true
				local family = weapon_family(item)
				local archetype = archetype_name(profile)
                local verdict,power=GodrollStore.inventory_grade98(item,archetype)
                if not family or power==nil then verdict=nil end
				local exact_godroll = verdict and (verdict.status == "god" or verdict.status == "god_alt") or false
				local strict_godroll = verdict and verdict.status == "god" and tonumber(verdict.matched_index) == 1 or false
				local better_mark_template = verdict and verdict.better_mark and verdict.better_mark.template or nil
				local is_godroll = exact_godroll or better_mark_template ~= nil
				entries[#entries + 1] = {
					family = family,
					gear_id = id,
                    archetype=archetype, character_id=tostring(character_id),
					has_verdict = verdict ~= nil,
					is_godroll = is_godroll,
					is_exact_godroll = exact_godroll,
					is_strict_godroll = strict_godroll,
					better_mark_template = better_mark_template,
					item_level = power,
                    power_verified98 = power~=nil,
					item = item,
					parent_pattern = item.parent_pattern,
					quality = not is_godroll and non_godroll_quality(item, archetype,verdict or false) or nil,
					rarity = tonumber(item.rarity),
					weapon_template = item.weapon_template,
				}
			end
		end
	end

	-- Cross-mark donors are retained until lifecycle resolves native projected economics.

	local candidates = {}

	for character_id, entries in pairs(resolved_by_character) do
		local profile = profile_by_character[character_id]
		local known_ids = known_ids_by_character[character_id]
		local protected, protection_error = character_protection(profile, character_id, known_ids)

		if not protected then
			log_info(mod, "BestDump lifecycle skipped " .. tostring(character_id) .. " safely: " .. tostring(protection_error) .. ".")
		else
			-- HOTFIX28: exact weapon Mk is the keeper unit. Family-level
			-- cleanup could discard the only usable Mk when another Mk was gold.
			-- Extra-owned family flags cannot prove exact-Mk ownership.
			local families = {}
			for _,entry in ipairs(entries) do
				if entry.family and entry.weapon_template then
					local exact_key=entry.family .. '|' .. entry.weapon_template
					local group=families[exact_key] or {has_godroll=false,best_non_godroll=nil,best_strict=nil}
					families[exact_key]=group
					if entry.is_strict_godroll then
						group.has_godroll=true
                        group.strict_entries=group.strict_entries or {}
                        group.strict_entries[#group.strict_entries+1]=entry
					elseif entry.has_verdict and entry.quality and
						(not group.best_non_godroll or quality_better(entry.quality,group.best_non_godroll.quality)) then
						group.best_non_godroll=entry
					end
				end
			end
            for _,group in pairs(families) do
                if group.strict_entries then group.best_strict=ReplacementPolicy.canonical43(group.strict_entries) end
            end
			for _,entry in ipairs(entries) do
				local exact_key=entry.family and entry.weapon_template and (entry.family .. '|' .. entry.weapon_template)
				local family=exact_key and families[exact_key]
				local keep_as_only_best=family and not family.has_godroll and family.best_non_godroll==entry
				local keeper=family and (family.best_strict or (not family.has_godroll and family.best_non_godroll))
				-- HOTFIX52: a verified strict gold #1 of this EXACT Mk makes a
				-- readable ordinary non-GodRoll surplus regardless of its Power,
				-- rarity, T4 perks or T4 blessings.  Those attributes are relevant
				-- when replacing one keeper with another, not for Mastery fodder.
				-- The protection snapshot and authoritative revalidation remain.
				local strict_keeper_covers_trash = family and family.best_strict
					and family.best_strict.gear_id ~= entry.gear_id
					and family.best_strict.weapon_template == entry.weapon_template
                    and type(family.best_strict.item_level)=='number' and family.best_strict.item_level>=300
				local safe_same_mk = strict_keeper_covers_trash -- OFFLINE59: no ordinary fallback retirement

				-- Fail closed. Only an explicitly readable non-GodRoll may enter the
				-- lifecycle queue. Favorites/equipped/saved-loadout items remain hard
				-- protected. Without any GodRoll in a family, the single best readable
				-- non-GodRoll is also protected so the player always keeps a usable copy.
				if family and entry.has_verdict and not entry.is_godroll
					and (entry.quality ~= nil or entry.redundant_better_mark == true)
					and safe_same_mk and not keep_as_only_best and protected[entry.gear_id] ~= true then
					candidates[#candidates + 1] = {
						character_id = character_id,
						gear_id = entry.gear_id,
						item = entry.item, -- native Expertise/family for the existing Mastery economy
						item_level = entry.item_level,
                        power_verified98 = entry.power_verified98,
                        keeper_gear_id101 = family.best_strict.gear_id,
						parent_pattern = entry.parent_pattern,
						rarity = entry.rarity,
						weapon_family = entry.family,
						weapon_name = localized_weapon_name(entry.item),
						weapon_template = entry.weapon_template,
					}
				end
			end
		end
	end

	table.sort(candidates, function(left, right)
		if left.character_id ~= right.character_id then
			return left.character_id < right.character_id
		elseif left.weapon_family ~= right.weapon_family then
			return left.weapon_family < right.weapon_family
		elseif left.item_level ~= right.item_level then
			return left.item_level < right.item_level
		end
		return left.gear_id < right.gear_id
	end)

	return candidates
end

GodrollStore.projected_item36 = projected_item36
GodrollStore.prepare_replacement_masteries = prepare_replacement_masteries
GodrollStore.weapon_family = weapon_family
GodrollStore.weapon_family_capacity = weapon_family_capacity
GodrollStore.verdict_for_archetype = verdict_for_archetype
GodrollStore.non_godroll_quality = non_godroll_quality
GodrollStore.quality_better = quality_better
GodrollStore.character_protection = character_protection
GodrollStore.resolve_gear_item = resolve_gear_item
GodrollStore.bestdump_verdict = bestdump_verdict
GodrollStore.cleanup_godroll_verdict = cleanup_godroll_verdict
GodrollStore.full_godroll_verdict = full_godroll_verdict
-- Requote independently proves the same target against the live source data
-- and the generation-owned account mastery snapshot. No inherited boolean
-- may authorize a projected purchase.
function GodrollStore.prospective_target37(candidate,target)
    if type(candidate)~='table' or type(target)~='string' or target==candidate.weapon_template then return false end
    for _,unlocked in ipairs(unlocked_targets36(candidate)) do
        if unlocked==target then return projected_bestdump(candidate.store_item,candidate.archetype,target)~=nil end
    end
    return false
end
GodrollStore.normalized_offer = normalized_offer
GodrollStore.owned_policy = owned_policy
GodrollStore.family_ownership = family_ownership
GodrollStore.strict_shared113=function(item,archetype) return bestdump_verdict(item,archetype)~=nil end
GodrollStore.candidate_improves_owned = candidate_improves_owned
GodrollStore.record_owned_candidate = record_owned_candidate
GodrollStore.favorite_owned = favorite_owned
GodrollStore.cleanup_candidates = cleanup_candidates
GodrollStore.localized_weapon_name = localized_weapon_name

GodrollStore._test = {
	weapon_family = weapon_family,
	weapon_family_capacity = weapon_family_capacity,
	family_ownership = family_ownership,
	candidate_improves_owned = candidate_improves_owned,
	record_owned_candidate = record_owned_candidate,
	projected_bestdump = projected_bestdump,
	smart_replacement_target = smart_replacement_target,
}

return GodrollStore
