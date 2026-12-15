-- BetterInventory v4.5.15 GodRoll/Curio lifecycle: progressive Curio swaps are zero-crafting; T4 copy only for final GodRoll.
-- Safety order: favorite -> replacement/equip -> Mk reconciliation -> exact-duplicate
-- retirement only after T4/rarity preservation -> equipped GodRoll rarity -> surplus Mastery -> discard. Destructive
-- work always uses a fresh authoritative snapshot. Auto-Favorited redundant GodRolls
-- may be temporarily unfavorited only after topology revalidation; saved presets,
-- loadouts and currently equipped items remain fail-closed.
local Promise = require("scripts/foundation/utilities/promise")
local Items = require("scripts/utilities/items")
local ProfileUtils = require("scripts/utilities/profile_utils")
local MasterItems = require("scripts/backend/master_items")
local Mastery = require("scripts/utilities/mastery")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")
local ReplacementPolicy = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_replacement_policy")
local CurioPresetSync30 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_preset_sync30")
local CurioT436 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_t4_finish36")

local Lifecycle = {}
Lifecycle.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
Lifecycle.RaritySettings43 = require("scripts/settings/item/rarity_settings")
Lifecycle.cleanup_safety28 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
Lifecycle.h40_117 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117")
Lifecycle.weapon107 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_weapon_empower107")
Lifecycle.weapon_t4_110 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_weapon_t4_presets110")
Lifecycle.curio_policy60 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_crafting_policy60")
local dependencies = {}



-- HOTFIX146: one source-independent economic decision policy for VERIFIED
-- surplus only. This module cannot initiate any mutation on its own.
Lifecycle.weapon_policy146 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_weapon_policy146")
local MAX_MARK_SWITCHES_PER_PASS = 12
local MAX_CLEANUP_OPERATIONS_PER_PASS = 64
local GODROLL_MAX_RARITY = 5
-- HOTFIX123: never retain a frozen Mastery-rarity threshold; the server may
-- change minimumRarity (native UI always reads minimumRarity + 1).
function Lifecycle.mastery_native_minimum()
    local crafting=Managers and Managers.data_service and Managers.data_service.crafting
    local getter=crafting and crafting.get_sacrifice_mastery_costs
    if type(getter)~='function' then return nil,'NATIVE_COST_GETTER_UNAVAILABLE' end
    local ok,costs=pcall(getter,crafting)
    if not ok then return nil,'NATIVE_COST_GETTER_FAILED' end
    if type(costs)~='table' then return nil,'NATIVE_COST_TABLE_UNAVAILABLE' end
    local native=tonumber(costs.minimumRarity)
    if not native or native~=math.floor(native) or native<0 or native>4 then
        return nil,'NATIVE_MINIMUM_RARITY_INVALID_OR_MISSING'
    end
    return native+1,'NATIVE_CRAFTING_COST_CACHE'
end
local RESERVE_BASE_POWER = 100
local REPLACEMENT_PRIORITY_SETTING = "_automatic_curio_godroll_replacement_upgrade_priority_v1"
local Reserve124 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124")
local SMART_REPLACEMENT_CREDIT_RESERVE = Reserve124.floor().credits
local WEAPON107_PLASTEEL_RESERVE = Reserve124.floor().plasteel
local WEAPON107_DIAMANTINE_RESERVE = Reserve124.floor().diamantine
local AUTO_EMPOWER_EQUIPPED_MIN_POWER = 400
local AUTO_EMPOWER_INVENTORY_MIN_POWER = 440
local AUTO_EMPOWER_MAX_STEPS_PER_PASS = 64
local MAX_INVENTORY_PENDING_REPLACEMENTS_PER_PASS = 8
local MAX_CURIO_REPLACEMENTS_PER_PASS = 3
local MAX_CURIO_CLEANUP_OPERATIONS_PER_PASS = 24
local CURIO_SLOTS = { "slot_attachment_1", "slot_attachment_2", "slot_attachment_3" }
local pending_weapon_targets = {}
local curio_status27 = "not-entered"
local curio_log_key27
local function curio_trace27(mod, reason, detail)
	curio_status27 = "CURIO27 LIFECYCLE " .. reason .. (detail and (" " .. detail) or "")
	if curio_status27 ~= curio_log_key27 and type(mod.info) == "function" then
		curio_log_key27 = curio_status27
		pcall(mod.info, mod, "%s", curio_status27)
	end
end
function Lifecycle.curio_status27()
	return curio_status27 .. " credit_reserve=50000/2500/2500 scope=active-equipped-replacement-only (saved-loadouts-follow-verified-migration) HOTFIX65"
end

local function callback(name, ...)
	local fn = dependencies[name]
	if type(fn) == "function" then
		return fn(...)
	end
end

function Lifecycle.configure(options)
	dependencies = type(options) == "table" and options or {}
end

function Lifecycle.runtime_settings31(mod)
    local rows={}
    for _,key in ipairs({'enable_experimental_quick_discard','quick_discard_mode','quick_discard_safety_mode_next28',
        'automatic_curio_godroll_enabled','automatic_curio_godroll_cleanup_weaker_copies',
        'automatic_curio_godroll_auto_empower','h40_auto_craft117_enabled','automatic_curio_owned_target_per_stat',
        'automatic_curio_allow_manual_preset_migration31','automatic_non_godroll_migration32'})do
        local ok,value=pcall(mod.get,mod,key)
        rows[#rows+1]=key..'='..(ok and tostring(value) or 'READ_FAILED')
    end
    return table.concat(rows,' ')
end

local function log_info(mod, message)
	callback("log_info", mod, "[GodRoll Lifecycle] " .. tostring(message))
end

local function log_diagnostic(mod, message)
	callback("log_diagnostic", mod, "[GodRoll Lifecycle] " .. tostring(message))
end

local function context_is_current(mod, token)
    if Lifecycle.menu56 then return Lifecycle.menu56.valid() and callback("context_is_current", mod, token)==true end
	return callback("context_is_current", mod, token) == true
end

local function current_character_id()
    if Lifecycle.menu56 then return Lifecycle.menu56.valid() and Lifecycle.menu56.owner or nil end
	local value = callback("current_character_id")
	return value ~= nil and tostring(value) or nil
end

-- HOTFIX31: keep the backend-rejection helpers as fields of the existing
-- Lifecycle table. Lua 5.1 limits local variables per top-level chunk to 200.
Lifecycle.hf31_trait_retry = {blocked_until = {}, seconds = 1800}
function Lifecycle.hf31_trait_retry.clock()
    local tm = Managers and Managers.time
    if tm and type(tm.time) == "function" then
        local ok, seconds = pcall(tm.time, tm, "main")
        if ok and type(seconds) == "number" then return seconds end
    end
    return os and os.clock and os.clock() or 0
end
function Lifecycle.hf31_trait_retry.key(target_id)
    return tostring(current_character_id() or "unknown") .. ":" .. tostring(target_id)
end
function Lifecycle.hf31_trait_retry.rejected(err)
    return tostring(err):lower():find("not unlocked yet", 1, true) ~= nil
end


local function refresh_after_mutation()
	callback("refresh_after_purchase")
end

local function compatible_promise(value)
	local value_type = type(value)
	if value_type ~= "table" and value_type ~= "userdata" then return false end
	return type(value.next) == "function" and type(value.catch) == "function"
end

local function rejected(description)
	return Promise.rejected({ code = "godroll_lifecycle", description = tostring(description) })
end

local function call_method(object, method, ...)
	if (type(object) ~= "table" and type(object) ~= "userdata") or type(method) ~= "function" then
		return rejected("required method unavailable")
	end
	local ok, result = pcall(method, object, ...)
	if not ok then return rejected(result) end
	return compatible_promise(result) and result or Promise.resolved(result)
end

-- NEXT35: bounded, generation-owned READ recovery. Never retries a write.
Lifecycle.cost_refresh34={}
function Lifecycle.refresh_mastery_native_minimum34(mod,token,owner)
    if not context_is_current(mod,token) or owner~=current_character_id() then return Promise.resolved(nil) end
    local minimum,why=Lifecycle.mastery_native_minimum()
    if minimum then return Promise.resolved(minimum) end
    local manager=Managers and Managers.backend
    local backend=manager and manager.interfaces and manager.interfaces.crafting
    if not backend or type(backend.refresh_sacrifice_mastery_costs)~='function' then
        log_info(mod,'ROUTE34 cost_refresh=UNAVAILABLE cause='..tostring(why))
        return Promise.resolved(nil)
    end
    local state=Lifecycle.cost_refresh34
    if state.backend~=backend then state={backend=backend,outstanding=0,generation=0};Lifecycle.cost_refresh34=state end
    local now=Lifecycle.hf31_trait_retry.clock()
    if state.pending or (state.last and now>=state.last and now-state.last<15) then return Promise.resolved(nil) end
    if state.outstanding>=2 then
        log_info(mod,'ROUTE35 cost_refresh=READ_CIRCUIT_OPEN outstanding='..state.outstanding)
        return Promise.resolved(nil)
    end
    state.last=now;state.pending=true;state.generation=state.generation+1;state.outstanding=state.outstanding+1
    local generation=state.generation
    local p=Promise.new()
    local staging=setmetatable({}, {__index=backend})
    local function current()
        return context_is_current(mod,token) and owner==current_character_id()
            and Lifecycle.cost_refresh34==state and state.generation==generation
            and Managers and Managers.backend==manager and manager.interfaces.crafting==backend
    end
    local function finish(status,quote)
        state.outstanding=math.max(0,state.outstanding-1)
        if not p:is_pending() or not current() then
            if state.generation==generation then state.pending=false end
            if p:is_pending() then p:resolve(nil) end
            log_info(mod,'ROUTE35 cost_refresh=STALE_READ_IGNORED generation='..generation)
            return
        end
        state.pending=false
        local native=type(quote)=='table' and tonumber(quote.minimumRarity) or nil
        if native and native>=0 and native<=4 and native==math.floor(native) then
            backend._sacrifice_mastery_costs=quote
        end
        local value,cause=Lifecycle.mastery_native_minimum()
        log_info(mod,string.format('ROUTE34 cost_refresh=%s minimum=%s cause=%s',status,tostring(value),tostring(cause)))
        p:resolve(value)
    end
    local request
    if type(manager.title_request)=='function' and type(manager._inflight_title_requests)=='table' then
        local ok,utilities=pcall(require,'scripts/foundation/managers/backend/utilities/backend_utilities')
        if ok and utilities and type(utilities.url_builder)=='function' then
            local built,url=pcall(function() return utilities.url_builder('/data/crafting/settings/mastery'):to_string() end)
            if built and type(url)=='string' and url~='' then
                request=call_method(manager,manager.title_request,url,{method='GET',headers={['Cache-Control']='no-cache'}})
                    :next(function(data) return type(data)=='table' and type(data.body)=='table' and data.body.extractMastery or nil end)
            end
        end
    end
    if not request then request=call_method(staging,backend.refresh_sacrifice_mastery_costs) end
    request:next(function(quote)finish('READ_COMPLETE',quote or rawget(staging,'_sacrifice_mastery_costs'))end)
        :catch(function()finish('READ_FAILED')end)
    Promise.delay(5):next(function()
        if p:is_pending() then
            if state.generation==generation then state.pending=false end
            log_info(mod,'ROUTE35 cost_refresh=READ_TIMEOUT generation='..generation..' outstanding='..state.outstanding)
            p:resolve(nil)
        end
    end)
    return p
end

local function call_function(fn, ...)
	if type(fn) ~= "function" then return rejected("required function unavailable") end
	local ok, result = pcall(fn, ...)
	if not ok then return rejected(result) end
	return compatible_promise(result) and result or Promise.resolved(result)
end


local function gear_id_of(value, fallback)
	if type(value) == "string" then return value end
	if type(value) ~= "table" then return fallback end
	return value.gear_id or value.gearId or value.uuid or fallback
end

local function profile_character_id(profile)
	local value = profile and (profile.character_id or profile.characterId)
	return value ~= nil and tostring(value) or nil
end

local function find_profile(profiles, character_id)
	for _, profile in ipairs(profiles or {}) do
		if profile_character_id(profile) == tostring(character_id) then return profile end
	end
end

local function archetype_name(profile)
	local archetype = profile and profile.archetype
	return type(archetype) == "table" and archetype.name or type(archetype) == "string" and archetype or nil
end

local function resolve_item(curio_store, raw_gear, fallback_id)
	local id = gear_id_of(raw_gear, fallback_id)
	if type(id) ~= "string" or id == "" then return nil, id end
	if type(curio_store.godroll_resolve_gear_item) == "function" then
		local ok, item, resolved_id = pcall(curio_store.godroll_resolve_gear_item, raw_gear, fallback_id)
		if ok and type(item) == "table" then
            -- A conflicting UUID is evidence of a bad snapshot, not permission
            -- to relabel another physical item with the requested identity.
            if resolved_id ~= nil and tostring(resolved_id) ~= id then return nil, id end
			return item, id
		end
        -- An exact adapter rejection must not fall through to native slot fallback.
        return nil,id
	end
    return nil,id
end

local function fetch_all_profiles()
    if Lifecycle.menu56 then return Lifecycle.menu56.snapshot() end
	local service = Managers and Managers.data_service and Managers.data_service.profiles
	if not service or type(service.fetch_all_profiles) ~= "function" then
		return rejected("profile backend unavailable")
	end
	return call_method(service, service.fetch_all_profiles)
end

local function fetch_gear()
	local service = Managers and Managers.data_service and Managers.data_service.gear
	if not service or type(service.fetch_gear) ~= "function" then
		return rejected("gear backend unavailable")
	end
	local scope=Lifecycle.menu56
	local read=call_method(service, service.fetch_gear)
	return scope and scope.read88(read,'gear_read') or read
end

local function profile_slot_gear_id(profile, slot)
	local loadout = profile and profile.loadout
	local item = type(loadout) == "table" and loadout[slot] or nil
	return gear_id_of(item)
end

local function current_equipped_gear_ids(profile)
	local ids = {}
	for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
		local id = profile_slot_gear_id(profile, slot)
		if id ~= nil then ids[tostring(id)] = true end
	end
	return ids
end

local function add_loadout_gear_ids(target, loadout)
	for _, value in pairs(type(loadout) == "table" and loadout or {}) do
		local id = gear_id_of(value)
		if id ~= nil then target[tostring(id)] = true end
	end
end

-- Saved presets remain protected from blind/destructive cleanup.  When BetterInventory
-- has already prepared and verified a strictly better replacement, however, it can
-- migrate every saved preset reference from the old gear_id to the new gear_id first.
-- Only after that migration (and active-equip verification when applicable) may the
-- superseded item be retired.  This keeps all loadouts intact without freezing weaker
-- copies forever merely because they are referenced by one or more presets.
local function profile_presets_snapshot()
    -- Native get_profile_presets initializes absent state and queues a save.
    -- A read-only topology query must not create a preset as a side effect.
    local cid=current_character_id()
    local save=Managers and Managers.save
    if cid and save and type(save.character_data)=="function" then
        local ok,data=pcall(save.character_data,save,cid)
        if ok and type(data)=="table" and data.profile_presets==nil then return {} end
        if Lifecycle.menu56 then return ok and type(data)=="table" and type(data.profile_presets)=="table" and data.profile_presets or nil end
    end
    if Lifecycle.menu56 or not Lifecycle.native85.local_player85() then return nil end
	if type(ProfileUtils) ~= "table" or type(ProfileUtils.get_profile_presets) ~= "function" then return nil end
	local ok, presets = pcall(ProfileUtils.get_profile_presets)
	return ok and type(presets) == "table" and presets or nil
end

local function saved_preset_gear_ids()
	local presets = profile_presets_snapshot()
	if not presets then return nil end
	local ids = {}
	for _, preset in pairs(presets) do
		if type(preset) == "table" then
			add_loadout_gear_ids(ids, preset.loadout)
			add_loadout_gear_ids(ids, preset.loadout_item_ids)
            add_loadout_gear_ids(ids, preset.penance_advisor_manual_weapons)
            add_loadout_gear_ids(ids, preset.penance_advisor_auto_weapons)
            add_loadout_gear_ids(ids, preset.penance_advisor_manual_curios)
            add_loadout_gear_ids(ids, preset.penance_advisor_auto_curios)
		end
	end
	return ids
end

local function preset_id_of(preset, fallback)
	if type(preset) ~= "table" then return fallback end
	return preset.id or preset.preset_id or preset.profile_preset_id or fallback
end

local function preset_slot_ids(preset, slot)
	if type(preset) ~= "table" then return nil, nil end
	local loadout = type(preset.loadout) == "table" and preset.loadout or nil
	local loadout_item_ids = type(preset.loadout_item_ids) == "table" and preset.loadout_item_ids or nil
	return gear_id_of(loadout and loadout[slot]), gear_id_of(loadout_item_ids and loadout_item_ids[slot]) or (loadout_item_ids and loadout_item_ids[slot])
end

local function saved_preset_references(gear_id)
	local target = gear_id ~= nil and tostring(gear_id) or nil
	if not target then return nil, "invalid_gear_id" end
	local presets = profile_presets_snapshot()
	if not presets then return nil, "preset_snapshot_unavailable" end
	local refs, seen = {}, {}
	for key, preset in pairs(presets) do
		if type(preset) == "table" then
			local preset_id = preset_id_of(preset, key)
			for slot, value in pairs(type(preset.loadout) == "table" and preset.loadout or {}) do
				if tostring(gear_id_of(value) or "") == target then
					local ref_key = tostring(preset_id) .. "\0" .. tostring(slot)
					if not seen[ref_key] then refs[#refs + 1] = { preset_id = preset_id, slot = slot }; seen[ref_key] = true end
				end
			end
			for slot, value in pairs(type(preset.loadout_item_ids) == "table" and preset.loadout_item_ids or {}) do
				if tostring(gear_id_of(value) or value or "") == target then
					local ref_key = tostring(preset_id) .. "\0" .. tostring(slot)
					if not seen[ref_key] then refs[#refs + 1] = { preset_id = preset_id, slot = slot }; seen[ref_key] = true end
				end
			end
		end
	end
	return refs
end

-- HOTFIX110: copy T4 only when the OLD weapon belongs to this character,
-- is referenced by at least one of its SAVED weapon presets, and the native
-- current-character preset view agrees. Unknown state is NOT permission to
-- spend materials, migrate a preset or retire an item.
function Lifecycle.weapon_t4_state110(inventory, old_gear_id, verified_ordinary_plan)
    local id = old_gear_id ~= nil and tostring(old_gear_id) or nil
    local cid = current_character_id()
    local entry = id and inventory and inventory.by_id and inventory.by_id[id]
    if not entry or not entry.item or
        (entry.item.item_type ~= "WEAPON_MELEE" and entry.item.item_type ~= "WEAPON_RANGED") then
        return nil, "weapon_source_not_in_current_character_inventory"
    end
    local policy = Lifecycle.weapon_t4_110
    if type(policy) ~= "table" or type(policy.source_is_used) ~= "function" then
        return nil, "preset_gate_unavailable"
    end
    local used, reason = policy.source_is_used(cid, id, inventory.profile)
    if used == nil then return nil, reason end
    -- Without any saved preset there is no T4-copy authority. Avoid calling
    -- ProfileUtils.get_profile_presets() in that case: the native getter can
    -- initialize previously absent presets and queue an unrelated save.
    if not used then return false, reason end
    local refs, why = saved_preset_references(id)
    if refs == nil then return nil, why end
    if (#refs > 0) ~= used then return nil, "preset_views_disagree" end
    if used and (type(ProfileUtils) ~= "table"
        or type(ProfileUtils.save_item_id_for_profile_preset) ~= "function") then
        return nil, "preset_migration_unavailable"
    end
    if used and not verified_ordinary_plan then
        -- Native ProfileUtils.save_item_id_for_profile_preset writes ONLY
        -- preset.loadout. When the outgoing ID is also stored in
        -- loadout_item_ids, that extra slot cannot be migrated through this
        -- API; copying T4 beforehand would burn resources for a swap whose
        -- verified preset migration will necessarily fail.
        local presets = profile_presets_snapshot()
        if not presets then return nil, "preset_snapshot_unavailable" end
        for _, preset in pairs(presets) do
            if type(preset) == "table" then
                for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
                    local _, alternate_id = preset_slot_ids(preset, slot)
                    if alternate_id ~= nil and tostring(alternate_id) == id then
                        return nil, "preset_item_ids_migration_unsupported"
                    end
                end
            end
        end
    end
    return used, reason
end

local function queue_profile_save()
	local save_manager = Managers and Managers.save
	if save_manager and type(save_manager.queue_save) == "function" then
		pcall(save_manager.queue_save, save_manager)
	end
end

local function preset_slot_matches(preset, slot, expected_id)
	local expected = expected_id ~= nil and tostring(expected_id) or nil
	if not expected then return false end
	local loadout_id, item_id = preset_slot_ids(preset, slot)
	local has_value = loadout_id ~= nil or item_id ~= nil
	if not has_value then return false end
	-- Different game revisions expose one or both fields. Every representation
	-- that is actually present must agree with the expected ID; a stale old ID in
	-- either field keeps the migration fail-closed and prevents retirement.
	if loadout_id ~= nil and tostring(loadout_id) ~= expected then return false end
	if item_id ~= nil and tostring(item_id) ~= expected then return false end
	return true
end

local function verify_preset_reference_transaction(tx, expected_id)
	if type(tx) ~= "table" or type(tx.refs) ~= "table" then return false end
	if #tx.refs == 0 then return true end
	local presets = profile_presets_snapshot()
	if not presets then return false end
	local by_id = {}
	for key, preset in pairs(presets) do
		if type(preset) == "table" then by_id[tostring(preset_id_of(preset, key))] = preset end
	end
	for _, ref in ipairs(tx.refs) do
		local preset = by_id[tostring(ref.preset_id)]
		if not preset or not preset_slot_matches(preset, ref.slot, expected_id) then return false end
	end
	return true
end

local function write_preset_reference_transaction(refs, gear_id)
	if type(ProfileUtils) ~= "table" or type(ProfileUtils.save_item_id_for_profile_preset) ~= "function" then
		return false, "preset_write_unavailable"
	end
	for _, ref in ipairs(refs or {}) do
		local ok = pcall(ProfileUtils.save_item_id_for_profile_preset, ref.preset_id, ref.slot, gear_id)
		if not ok then return false, "preset_write_failed" end
	end
	queue_profile_save()
	return true
end

local function migrate_saved_preset_references(old_gear_id, new_gear_id)
	local old_id = old_gear_id ~= nil and tostring(old_gear_id) or nil
	local new_id = new_gear_id ~= nil and tostring(new_gear_id) or nil
	if not old_id or not new_id or old_id == new_id then return nil, "invalid_replacement_ids" end
	local refs, reason = saved_preset_references(old_id)
	if not refs then return nil, reason end
	local tx = { old_gear_id = old_id, new_gear_id = new_id, refs = refs }
	if #refs == 0 then return tx end
	local ok, write_reason = write_preset_reference_transaction(refs, new_id)
	if not ok or not verify_preset_reference_transaction(tx, new_id) then
		-- Best-effort rollback.  The old item still exists at this point, so restoring
		-- every touched slot is safe.  A failed rollback causes the caller to abort
		-- all destructive work and keep both items.
		write_preset_reference_transaction(refs, old_id)
		return nil, write_reason or "preset_migration_verify_failed"
	end
	return tx
end

local function rollback_saved_preset_references(tx)
	if type(tx) ~= "table" or type(tx.refs) ~= "table" or #tx.refs == 0 then return true end
	local ok = write_preset_reference_transaction(tx.refs, tx.old_gear_id)
	return ok and verify_preset_reference_transaction(tx, tx.old_gear_id) or false
end

local function current_equipped_can_rotate(profile, loadout_only, gear_id)
	local id = gear_id ~= nil and tostring(gear_id) or nil
	if not id then return false end
	if not loadout_only or loadout_only[id] ~= true then return true end
	if current_equipped_gear_ids(profile)[id] ~= true then return false end
	local saved = saved_preset_gear_ids()
	return saved ~= nil and saved[id] ~= true
end

local function item_slot(item)
	if not item then return nil end
	if item.item_type == "WEAPON_MELEE" then return "slot_primary" end
	if item.item_type == "WEAPON_RANGED" then return "slot_secondary" end
	local slots = item.slots
	return type(slots) == "table" and slots[1] or nil
end

local function proxy_item(item, gear_id, override_template)
	local proxy = { gear_id = gear_id }
	if override_template then proxy.weapon_template = override_template end
	return setmetatable(proxy, { __index = item })
end

local function is_godroll_verdict(verdict)
	return type(verdict) == "table" and (verdict.status == "god" or verdict.status == "god_alt" or verdict.better_mark ~= nil)
end

local function verdict(curio_store, item, profile, override_template)
	if type(curio_store.godroll_verdict_for_archetype) ~= "function" then return nil end
	local target=item
    if override_template and override_template~=item.weapon_template then
        if type(curio_store.godroll_projected_item36)~='function' then return nil end
        target=curio_store.godroll_projected_item36(item,override_template)
        if not target then return nil end
    end
	local ok, value = pcall(curio_store.godroll_verdict_for_archetype, target, archetype_name(profile))
	return ok and value or nil
end

local function item_level(item)
	if not item or type(Items.expertise_level) ~= "function" then return 0 end
	local ok, value = pcall(Items.expertise_level, item, true)
	return ok and tonumber(value) or 0
end

local function godroll_rank(v)
	if not v then return 0 end
	if v.status == "god" then return 3 end
	if v.status == "god_alt" then return 2 end
	if v.better_mark ~= nil then return 1 end
	return 0
end

local function better_godroll(left, right)
	if not left then return false end
	if not right then return true end
	if left.god_rank ~= right.god_rank then return left.god_rank > right.god_rank end
	if left.item_level ~= right.item_level then return left.item_level > right.item_level end
	return tostring(left.gear_id) < tostring(right.gear_id)
end

-- Compare two entries that are both known/proven strict gold #1 for the same Mk.
-- Power is the primary value for replacement economics; rarity is a deterministic
-- tie-breaker so an already-consecrated copy is not discarded in favour of a
-- lower-rarity copy with identical Power.
local function better_strict_entry(left,right)
    return ReplacementPolicy.better_entry46(left,right)
end

local function build_inventory(curio_store, result, character_id, exact_ids, owner_rows96, proof119)
	local profile = find_profile(result and result.profiles, character_id)
	local gear = result and result.gear
	local inventory = { all = {}, by_id = {}, by_family = {}, profile = profile, gear = gear, complete80 = false, physical_complete100 = false }
	if not profile or type(gear) ~= "table" then return inventory end
	local archetype = archetype_name(profile)
	local known, definitions = pcall(MasterItems.get_cached)
	local classify = known and type(definitions) == "table" and curio_store.known_non_weapon80
	local owner_id=tostring(character_id)
	local profiles_found=0
	for _,p in ipairs(result.profiles) do if profile_character_id(p)==owner_id then profiles_found=profiles_found+1 end end
	inventory.complete80 = not exact_ids and type(archetype) == "string" and profiles_found==1
    inventory.physical_complete100=inventory.complete80
    inventory.owner_physical111=inventory.complete80
	for key, raw in pairs(owner_rows96 or gear) do
		local native_owner = type(raw) == "table" and raw.characterId
        local alias_owner = type(raw) == "table" and raw.character_id
        local owner=native_owner or proof119 and not alias_owner and proof119.weapons[key]
        local conflict95=alias_owner~=nil and native_owner~=alias_owner
		local relevant = owner and tostring(owner)==owner_id and (not exact_ids or exact_ids[gear_id_of(raw,key)])
		local excluded = (relevant or not owner and not exact_ids) and classify and classify(raw, definitions)
        -- A conflicting secondary owner must not masquerade as an independently
        -- complete inventory. Do not assign the disputed physical object to
        -- either owner; positively known non-weapons remain irrelevant.
        if conflict95 and (tostring(native_owner)==owner_id or tostring(alias_owner)==owner_id)
            and (not exact_ids or exact_ids[gear_id_of(raw,key)])
            and not (classify and classify(raw,definitions)) then
            inventory.complete80=false;inventory.physical_complete100=false;inventory.owner_physical111=false
            relevant=false
        end
		if not owner and not excluded and not exact_ids then
            local item,id=resolve_item(curio_store,raw,key)
            local kind=item and item.item_type
            if type(id)~="string" or id=="" or type(kind)~="string" or kind=="WEAPON_MELEE" or kind=="WEAPON_RANGED" then
                inventory.complete80=false;inventory.physical_complete100=false
            end
        end
		if relevant and not excluded then
			local item, id = resolve_item(curio_store, raw, key)
			local kind = item and item.item_type
			if not item or type(id) ~= "string" or type(kind) ~= "string" then inventory.complete80 = false;inventory.physical_complete100=false;inventory.owner_physical111=false end
			if item and id and (kind == "WEAPON_MELEE" or kind == "WEAPON_RANGED") then
				id = tostring(id)
				local family = type(curio_store.godroll_weapon_family) == "function" and curio_store.godroll_weapon_family(item) or nil
                local v,power,grade_reason98
                if type(curio_store.godroll_inventory_grade98)=='function' then
                    v,power,grade_reason98=curio_store.godroll_inventory_grade98(item,archetype)
                else
                    -- Legacy injected readers retain their original explicit proof.
                    local ok,value,verified=pcall(Items.expertise_level,item,true)
                    power=ok and verified==true and tonumber(value) or nil
                    v=verdict(curio_store,item,profile)
                end
				local entry = {
					family = family,
                    archetype=archetype, character_id=tostring(character_id),
                    locked = raw.locked==true or raw.is_locked==true or item.locked==true or item.is_locked==true,
					gear_id = id,
					god_rank = godroll_rank(v),
					is_godroll = is_godroll_verdict(v),
					item = item,
					item_level = power or 0,
                    power_verified98=power~=nil, raw98=raw, grade_reason98=grade_reason98,
					parent_pattern = item.parent_pattern,
					quality = type(curio_store.godroll_non_godroll_quality) == "function" and curio_store.godroll_non_godroll_quality(item, archetype,v or false) or nil,
					rarity = tonumber(item.rarity) or 0,
					slot = item_slot(item),
					verdict = v,
					weapon_template = item.weapon_template,
				}
				if inventory.by_id[id] or rawget(item, "__gear_id") ~= id or rawget(item, "__temp_overrides") ~= nil
                    or type(family) ~= "string" or type(entry.parent_pattern) ~= "string" or type(entry.weapon_template) ~= "string"
                    or power==nil or entry.item_level~=entry.item_level or entry.item_level==math.huge or entry.item_level==-math.huge
                    or (raw.characterId and raw.character_id and raw.characterId ~= raw.character_id)
                    or (raw.uuid and raw.uuid ~= id) or (raw.gear_id and raw.gear_id ~= id) or (raw.gearId and raw.gearId ~= id)
                    or type(key)=='string' and key~=id then
                    inventory.complete80 = false;inventory.physical_complete100=false;inventory.owner_physical111=false
                end
                if type(v)~="table" then inventory.complete80=false end
				inventory.all[#inventory.all + 1] = entry
				inventory.by_id[id] = entry
				if family then
					local list = inventory.by_family[family] or {}
					inventory.by_family[family] = list
					list[#list + 1] = entry
				end
			end
		end
	end
	return inventory
end


local function expected_purchases_visible(curio_store, result, character_id, expected_purchases)
	if type(expected_purchases) ~= "table" or expected_purchases[1] == nil then
		return true, 0, {}
	end

	local ids_by_expectation, exact_scope = {}, {}
	for index = 1, #expected_purchases do
		local expected = expected_purchases[index]
		local expected_ids = {}
		for _, gear_id in ipairs(expected and type(expected.gear_ids) == "table" and expected.gear_ids or {}) do
			if gear_id ~= nil and tostring(gear_id) ~= "" then
				local id = tostring(gear_id)
				expected_ids[id] = true
				if exact_scope then exact_scope[id] = true end
			end
		end
		if next(expected_ids) then ids_by_expectation[index] = expected_ids
		end
	end
	-- Existing same-Mk copies cannot satisfy an unbound purchase receipt.
	local inventory = build_inventory(curio_store, result, character_id, exact_scope)
	local missing = {}
	local visible = 0

	for index = 1, #expected_purchases do
		local expected = expected_purchases[index]
		local expected_character = expected and expected.character_id and tostring(expected.character_id) or nil
		local expected_template = expected and expected.weapon_template
		local expected_family = expected and expected.weapon_family
		local expected_ids = ids_by_expectation[index]
		local require_exact_id = expected_ids ~= nil
		local matched = false

		if require_exact_id and expected_character == tostring(character_id) and type(expected_template) == "string" and expected_template ~= "" then
			for _, entry in ipairs(inventory.all) do
				local v = entry.verdict
				local full_gold_godroll = type(v) == "table" and v.status == "god" and tonumber(v.matched_index) == 1
				local family_matches = expected_family == nil or entry.family == expected_family
				local id_matches = expected_ids[tostring(entry.gear_id)] == true

                local planned_target=(expected.acquisition_reason=='missing_mk' or expected.acquisition_reason=='smart_replacement') and expected.replacement_target_template
                local template_matches=entry.weapon_template==expected_template
                    or (planned_target and entry.weapon_template==planned_target)
				local prospective=expected.source_strict37==false and id_matches
                    and planned_target and entry.weapon_template==expected_template
                local projected=prospective and verdict(curio_store,entry.item,inventory.profile,planned_target)
                prospective=type(projected)=='table' and projected.status=='god' and tonumber(projected.matched_index)==1
                if (full_gold_godroll or prospective) and family_matches and id_matches and template_matches then
					expected_ids[tostring(entry.gear_id)]=nil
					if next(expected_ids)==nil then
						matched = true
						break
					end
				end
			end
		end

		if matched then
			visible = visible + 1
		else
			missing[#missing + 1] = string.format(
				"%s@%s",
				tostring(expected_template or "?"),
				tostring(expected_character or "?")
			)
		end
	end

	return #missing == 0, visible, missing
end

local function protection_sets(curio_store, inventory, character_id)
	local known = {}
	for id in pairs(inventory.by_id) do known[id] = true end
	local protected, character_data, save_manager, loadout_protected
    if type(curio_store.godroll_character_protection)=="function" then
        protected,character_data,save_manager,loadout_protected=curio_store.godroll_character_protection(inventory.profile,character_id,known)
    end
	if not protected then return nil, nil end
	local favorites = {}
	for id in pairs(type(character_data) == "table" and character_data.favorite_items or {}) do favorites[tostring(id)] = true end
	local loadout_only = {}
	if type(loadout_protected) == "table" then
		for id in pairs(loadout_protected) do loadout_only[tostring(id)] = true end
	else
		-- Compatibility fallback for an older helper: conservative protection is
		-- preferable to ever changing Mk on a possibly equipped Favorite GodRoll.
		for id in pairs(protected) do loadout_only[tostring(id)] = true end
	end
	return protected, loadout_only, favorites
end

local function replacement_priority_ids(mod)
	local value = mod and mod:get(REPLACEMENT_PRIORITY_SETTING)
	local out = {}
	for gear_id, enabled in pairs(type(value) == "table" and value or {}) do
		if enabled == true then out[tostring(gear_id)] = true end
	end
	return out
end

local function set_replacement_priority(mod, gear_id, enabled)
	if not mod or not gear_id then return end
	local ids = replacement_priority_ids(mod)
	if enabled then ids[tostring(gear_id)] = true else ids[tostring(gear_id)] = nil end
	mod:set(REPLACEMENT_PRIORITY_SETTING, next(ids) and ids or nil, false)
end

local function prune_replacement_priority(mod, inventory)
	local ids = replacement_priority_ids(mod)
	local changed = false
	for gear_id in pairs(ids) do
		local entry = inventory and inventory.by_id and inventory.by_id[tostring(gear_id)]
		-- Missing means "possibly another operative"; keep it. A visible item is
		-- pruned only when it stopped being a GodRoll or already reached max rarity.
		if entry and (not entry.is_godroll or entry.rarity >= GODROLL_MAX_RARITY) then
			ids[gear_id] = nil
			changed = true
		end
	end
	if changed and mod then mod:set(REPLACEMENT_PRIORITY_SETTING, next(ids) and ids or nil, false) end
	return ids
end

local function get_mastery(pattern_id)
	local service = Managers and Managers.data_service and Managers.data_service.mastery
	if not service then return rejected("mastery backend unavailable") end
	local scope=Lifecycle.menu56
	local read=Lifecycle.strict_mastery_read64(service,pattern_id)
	return scope and scope.read88(read,"mastery_pattern") or read
end

local function mark_template(mark_item)
	return mark_item and (mark_item.weapon_progression_template or mark_item.weapon_template)
end

local function unlocked_marks(mastery_data)
	local result = {}
	if type(Mastery.get_all_mastery_marks) ~= "function" then return result end
	local ok, marks = pcall(Mastery.get_all_mastery_marks, mastery_data)
	if not ok or type(marks) ~= "table" then return result end
	for _, mark in ipairs(marks) do
		local item = mark and mark.item
		local template = mark_template(item)
		local master_id = item and (item.name or item.id)
		if mark and mark.unlocked == true and type(template) == "string" and type(master_id) == "string" then
			result[template] = master_id
		end
	end
	return result
end

function Lifecycle.qualified_native_marks(mastery_data, pattern)
    if type(mastery_data)~='table' or mastery_data.mastery_id~=pattern
        or type(mastery_data.claimed_level)~='number' or mastery_data.claimed_level < -1
        or mastery_data.claimed_level>=math.huge or mastery_data.claimed_level~=math.floor(mastery_data.claimed_level)
        or type(mastery_data.milestones)~='table' or #mastery_data.milestones==0 then return nil end
    local expected,rewards=0,{}
    local milestones=mastery_data.milestones
    for index in pairs(milestones) do
        if type(index)~='number' or index<1 or index>#milestones or index~=math.floor(index) then return nil end
    end
    for index=1,#milestones do
        local milestone=milestones[index]
        if type(milestone)~='table' or milestone.level~=index
            or milestone.rewards~=nil and type(milestone.rewards)~='table' then return nil end
        for name,reward in pairs(milestone.rewards or {}) do
            if type(name)~='string' then return nil end
            if name:find('mark_unlock',1,true) then
                if type(reward)~='table' or type(reward.id)~='string' or reward.id=='' then return nil end
                local ok,item=pcall(Mastery.get_mark_item,reward)
                if not ok or type(item)~='string' or item=='' or rewards[item] then return nil end
                rewards[item]=index
                expected=expected+1
            end
        end
    end
    -- Native enumeration omits rewards whose master item cannot be resolved.
    -- An empty or shortened enumeration alone cannot prove exhaustion.
    local ok,marks=pcall(Mastery.get_all_mastery_marks,mastery_data)
    if not ok or type(marks)~='table' or #marks~=expected then return nil end
    local seen,result={},{}
    for index=1,expected do
        local mark=marks[index]
        local item=type(mark)=='table' and mark.item
        local target=type(item)=='table' and mark_template(item)
        local id=type(item)=='table' and (item.name or item.id)
        local level=id and rewards[id]
        if type(target)~='string' or target=='' or not level or seen[target]
            or item.parent_pattern~=nil and item.parent_pattern~=pattern or mark.level~=level
            or mark.unlocked~=(level<=mastery_data.claimed_level+1) then return nil end
        seen[target]=true
        rewards[id]=nil
        if mark.unlocked then result[target]=id end
    end
    return result
end

local function invalidate_gear_cache()
	local service = Managers and Managers.data_service and Managers.data_service.gear
	if service and type(service.invalidate_gear_cache) == "function" then
		pcall(service.invalidate_gear_cache, service)
	end
end

local function switch_mark(gear_id, mark_id,record,owned_scope)
    -- Only a qualified, durable MK36 intent may authorize an H40 rebind.
    -- Manual changes remain protected by the existing independent guard.
    local mod=get_mod("BetterInventory")
    local native_ok,target_item=pcall(MasterItems.get_item,mark_id)
    local requested=native_ok and target_item and mark_template(target_item)
    local durable,known=Lifecycle.cleanup_safety28.mk_intent36(mod,gear_id)
    if not known or type(record)~='table' or not durable or not table.equals(durable,record)
        or record.status~='INTENT' or record.target_master~=mark_id or requested~=record.target
        or not Lifecycle.h40_117.mark_authorized65(mod,record,gear_id,requested) then
        return rejected("MK36/H40 exact authorization unavailable65")
    end
	local service = Managers and Managers.data_service and Managers.data_service.mastery
	if not service or type(service.switch_mark) ~= "function" then return rejected("switch_mark unavailable") end
	local function native() return call_method(service,service.switch_mark,gear_id,mark_id) end
    local request
    if Lifecycle.menu56 then
        -- Do not normalize a thrown writer or unusable return into a resolved
        -- value: the exact native entry observer must retain uncertainty.
        request=Lifecycle.menu56.dispatch(function()return service:switch_mark(gear_id,mark_id) end)
    elseif owned_scope then request=mod.dispatch_disposal109(native)
    else request=native() end
	return request:next(function(result)
		invalidate_gear_cache()
		return result
	end)
end

local function equip_item(slot, entry)
    if Lifecycle.menu56 then return Lifecycle.menu56.equip(slot,entry) end
	if type(Items.equip_slot_items) ~= "function" then return rejected("Items.equip_slot_items unavailable") end
	local payload = { [slot] = proxy_item(entry.item, entry.gear_id) }
	return call_function(Items.equip_slot_items, payload)
end

local function verify_equipped(slot, gear_id)
	return fetch_all_profiles():next(function(result)
		local character_id = current_character_id()
		local profile = character_id and find_profile(result and result.profiles, character_id)
		return profile and tostring(profile_slot_gear_id(profile, slot) or "") == tostring(gear_id), result
	end)
end

-- Reconcile a previous Mk intent only from an authoritative owner/UUID read.
-- A late or unchanged snapshot is not a license to repeat or roll back a POST.
function Lifecycle.mark_account36()
    local save=Managers and Managers.save
    if save and type(save.save_data_account_id)=='function' then
        local ok,id=pcall(save.save_data_account_id,save)
        if ok and id~=nil then return tostring(id) end
    end
end
-- No generic timeout/false/transport exception is a terminal rejection.
-- Require a typed native 4xx and explicit request identity in the error.
-- Backend error strings without those witnesses remain ambiguous.
function Lifecycle.mk_terminal_rejection37(response,id,target_master)
    if type(response)~='table' or (response.code~=400 and response.code~=403 and response.code~=404 and response.code~=422) then return false end
    if type(response.body)=='table' and response.body.gear~=nil then return false end
    local description=response.description
    if type(description)~='string' or description=='' then return false end
    local gear=response.gear_id or response.gearId
    local target=response.mark_id or response.markId or response.mdi
    if gear~=nil or target~=nil then return tostring(gear)==id and target==target_master end
    return description:find(id,1,true)~=nil and description:find(target_master,1,true)~=nil
end
function Lifecycle.mk_readback36(mod,inventory,owner,id)
    local menu89=Lifecycle.menu56
    if menu89 and not menu89.valid() then return nil end
    local record,known=Lifecycle.cleanup_safety28.mk_intent36(mod,id)
    if not known or not record or record.owner~=owner or record.account~=Lifecycle.mark_account36() then return nil end
    local receipt_plans,receipt_known=Lifecycle.cleanup_safety28.prospective_plans41(mod)
    if receipt_known~=true then return nil end
    local plan=receipt_plans[tostring(id)]
    if plan and not Lifecycle.cleanup_safety28.record_matches_plan42(record,plan)
        and not Lifecycle.cleanup_safety28.plan_settled38(record,plan) then return nil end
    if record.linked_acquisition77==true then
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        local role,link=Lifecycle.cleanup_safety28.progression_role71(links,owner,tostring(id))
        local p=link and link.linked72
        if role~='KEEPER' or not p or link.acquired~=tostring(id) or not p.source_template77 or not plan
            or plan.intent~=link.intent or plan.native_transaction_id~=link.native_transaction_id
            or record.pattern~=link.pattern or record.source~=p.source_template77 or record.target~=p.acquire_template
            or record.source_master~=p.source_master77 or record.target_master~=p.acquire_master
            or not Lifecycle.cleanup_safety28.record_matches_plan42(record,plan) then return nil end
    end
    if record.linked_intent72 then
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        local role,link=Lifecycle.cleanup_safety28.progression_role71(links,owner,tostring(id))
        local step=link and link.linked72 and link.linked72.steps[record.linked_step72]
        if (role~='KEEPER' and role~='PARTICIPANT') or not step or step.id~=tostring(id)
            or link.intent~=record.linked_intent72 or link.native_transaction_id~=record.linked_transaction72
            or step.source~=record.source or step.target~=record.target or step.source_master~=record.source_master
            or step.target_master~=record.target_master or link.pattern~=record.pattern then return nil end
    end
    local entry=inventory.by_id[tostring(id)]
    local v=entry and entry.verdict
    if record.status=='REJECTED_NATIVE' or record.status=='SUPERSEDED_BY_VERIFIED_KEEPER' then return nil end
    if record.status=='TARGET_CONFIRMED' then return nil end
    if record.status=='REJECTED_AWAIT_READBACK' then
        if entry and entry.weapon_template==record.source and entry.parent_pattern==record.pattern
            and entry.item and record.source_master and (entry.item.name or entry.item.id)==record.source_master then
            local terminal={};for k,v in pairs(record) do terminal[k]=v end;terminal.status='REJECTED_NATIVE'
            if Lifecycle.cleanup_safety28.set_mk_intent36(mod,id,terminal,menu89) then
                log_info(mod,'MK37 state=REJECTED_NATIVE gear='..tostring(id)..' target='..record.target)
            end
            return nil
        end
        -- A contrary target readback is still authoritative if it satisfies
        -- the original strict target proof. Never replay either write.
    end
    if not entry or entry.weapon_template~=record.target or entry.parent_pattern~=record.pattern
        or not entry.item or (entry.item.name or entry.item.id)~=record.target_master
        or (record.strict and not (type(v)=='table' and v.status=='god' and tonumber(v.matched_index)==1)) then return nil end
    if not Lifecycle.h40_117.commit_mark65(mod,record,tostring(id),entry.item,menu89 and menu89.begin_mutation88) then
        log_info(mod,'MK_REBIND65 state=TARGET_LEDGER_READBACK_PENDING gear='..tostring(id))
        return nil
    end
    local terminal=nil
    if plan or record.linked_intent72 then
        terminal={};for k,v in pairs(record) do terminal[k]=v end;terminal.status='TARGET_CONFIRMED'
    end
    if not Lifecycle.cleanup_safety28.set_mk_intent36(mod,id,terminal,menu89) then return nil end
    log_info(mod,'MK36 state=TARGET_READBACK_CONFIRMED gear='..tostring(id)..' target='..record.target)
    return entry
end

local function current_mark_switch(mod, token, curio_store, candidate, profile, target_template, loadout_only, favorites, allow_favorite_mark_change, allow_current_equipped_mark_change, revalidate_plan52, linked72, owned_begin)
    local owner=current_character_id();local account=Lifecycle.mark_account36()
    local menu89=Lifecycle.menu56
    local service=Managers and Managers.data_service and Managers.data_service.mastery
    local gear_service=Managers and Managers.data_service and Managers.data_service.gear
    local backend=Managers and Managers.backend
    local function current()
        return account~=nil and account==Lifecycle.mark_account36() and owner~=nil and owner==current_character_id() and context_is_current(mod,token)
            and Managers and Managers.data_service and Managers.data_service.mastery==service
            and Managers.data_service.gear==gear_service and Managers.backend==backend
    end
    if not current() then return Promise.resolved(nil) end
    if not candidate or not target_template then return Promise.resolved(candidate) end
    local id=tostring(candidate.gear_id or '')
    if id=='' or (profile_character_id(profile) and profile_character_id(profile)~=owner) then return Promise.resolved(nil) end
    local prior,known=Lifecycle.cleanup_safety28.mk_intent36(mod,id)
    if not known then return Promise.resolved(nil) end
    local function fresh_inventory()
        invalidate_gear_cache()
        return fetch_all_profiles():next(function(result)
            if not current() then return nil end
            return build_inventory(curio_store,result,owner)
        end)
    end
    local terminal_prior
    if prior then
        if prior.owner~=owner or prior.account~=account then return Promise.resolved(nil) end
        local terminal=prior.status=='REJECTED_NATIVE' or prior.status=='TARGET_CONFIRMED' or prior.status=='SUPERSEDED_BY_VERIFIED_KEEPER'
        if terminal then
            if prior.target==target_template then return Promise.resolved(nil) end
            -- A genuinely different plan is not a retry. Keep the terminal
            -- record intact until fresh source/coverage/target admission succeeds.
            terminal_prior=prior
        else
            if prior.target~=target_template then return Promise.resolved(nil) end
            return fresh_inventory():next(function(inventory)
                return inventory and Lifecycle.mk_readback36(mod,inventory,owner,id) or nil
            end):catch(function()return nil end)
        end
    end
    if candidate.weapon_template==target_template then return Promise.resolved(candidate) end
    local function unprotected(entry,live_profile,refs,favs)
        if not entry or type(refs)~='table' then return false end
        if refs[id] and (allow_current_equipped_mark_change~=true or not current_equipped_can_rotate(live_profile,refs,id)) then return false end
        -- Same physical item keeps its favorite metadata through native Mk change.
        return true
    end
    if not unprotected(candidate,profile,loadout_only or {},favorites) then return Promise.resolved(nil) end
    return get_mastery(candidate.parent_pattern):next(function(mastery_data)
        if not current() then return nil end
        local marks
        if revalidate_plan52 or allow_favorite_mark_change==true then
            marks=Lifecycle.qualified_native_marks(mastery_data,candidate.parent_pattern)
        else marks=unlocked_marks(mastery_data) end
        local target_master=marks and marks[target_template]
        if not target_master then return nil end
        return fresh_inventory():next(function(inventory)
            if not inventory or not current() then return nil end
            local live=inventory.by_id[id]
            if not live or live.weapon_template~=candidate.weapon_template or live.parent_pattern~=candidate.parent_pattern
                or live.family~=candidate.family or type(live.parent_pattern)~='string' then return nil end
            local protected,refs,favs=protection_sets(curio_store,inventory,owner)
            if not protected or not unprotected(live,inventory.profile,refs,favs) then return nil end
            local reservations=Lifecycle.cleanup_safety28.pending_gear(owner)
            if not reservations or reservations[id] then return nil end
            if Lifecycle.cleanup_safety28.h40_pending_reason34(mod,owner,id) then return nil end
            local ok,native=pcall(MasterItems.get_item,target_master)
            if not ok or not native or mark_template(native)~=target_template
                or (native.parent_pattern and native.parent_pattern~=live.parent_pattern) then return nil end
            local projected=verdict(curio_store,live.item,inventory.profile,target_template)
            local target_strict=type(projected)=='table' and projected.status=='god' and tonumber(projected.matched_index)==1
            local plans,plans_known=Lifecycle.cleanup_safety28.prospective_plans41(mod)
            if plans_known~=true then return nil end
            local plan=plans[id]
            if plan and Lifecycle.cleanup_safety28.plan_settled38(terminal_prior,plan) then plan=nil end
            if plan and (plan.conflict or plan.character_id~=owner or plan.replacement_target_template~=target_template
                or plan.weapon_template~=live.weapon_template or plan.weapon_family~=live.family) then return nil end
            local links=Lifecycle.cleanup_safety28.progression_links61(mod)
            local role,link=Lifecycle.cleanup_safety28.progression_role71(links,owner,id)
            if linked72 then
                local step=link and link.linked72 and link.linked72.steps[linked72.index]
                if (role~='KEEPER' and role~='PARTICIPANT') or not step or link.old~=linked72.old
                    or link.intent~=linked72.intent or link.native_transaction_id~=linked72.transaction
                    or step.id~=id or step.source~=live.weapon_template or step.target~=target_template
                    or step.source_master~=(live.item.name or live.item.id) or step.target_master~=target_master
                    or not revalidate_plan52 or plan then return nil end
            elseif role~='UNBOUND' then
                local p=link and link.linked72
                local direct=link and not p and link.template==target_template
                local acquisition=p and p.source_template77 and link.acquired==id and revalidate_plan52
                    and p.source_template77==live.weapon_template and p.source_master77==(live.item.name or live.item.id)
                    and p.acquire_template==target_template and p.acquire_master==target_master
                if role~='KEEPER' or not plan or not (direct or acquisition)
                    or link.pattern~=live.parent_pattern or link.intent~=plan.intent or link.offer_id~=plan.offer_id
                    or link.native_transaction_id~=plan.native_transaction_id then return nil end
            end
            local strict=live.is_godroll==true or target_strict or plan~=nil
            if strict and not target_strict then return nil end
            if revalidate_plan52 and revalidate_plan52(inventory,refs,favs,marks)~=true then return nil end
            -- Moving a strict keeper must not reduce coverage of its source Mk.
            local v=live.verdict
            if type(v)=='table' and v.status=='god' and tonumber(v.matched_index)==1 then
                local remaining=false
                for _,entry in ipairs(inventory.by_family[live.family] or {}) do
                    local ev=entry.verdict
                    if entry.gear_id~=id and entry.weapon_template==live.weapon_template
                        and type(ev)=='table' and ev.status=='god' and tonumber(ev.matched_index)==1 then remaining=true;break end
                end
                if not remaining then return nil end
            end
            local pending,reliable=Lifecycle.cleanup_safety28.mk_intent36(mod,id)
            if not reliable or not current() then return nil end
            if pending then
                if not terminal_prior or pending.status~=terminal_prior.status or pending.target~=terminal_prior.target
                    or pending.owner~=terminal_prior.owner or pending.account~=terminal_prior.account then return nil end
            elseif terminal_prior then return nil end
            local record={owner=owner,account=account,source=live.weapon_template,target=target_template,target_master=target_master,
                pattern=live.parent_pattern,strict=strict,status='INTENT',source_master=live.item and (live.item.name or live.item.id)}
            if linked72 then
                record.linked_intent72=linked72.intent;record.linked_transaction72=linked72.transaction;record.linked_step72=linked72.index
            elseif role=='KEEPER' and link and link.linked72 and link.linked72.source_template77 then
                record.linked_acquisition77=true
            end
            if terminal_prior then
                -- Bounded terminal archive, no uncertain writes discarded.
                record.generation38=(tonumber(terminal_prior.generation38) or 1)+1
                record.previous_terminal38=Lifecycle.cleanup_safety28.archive_terminal42(terminal_prior)
                local old_plans,old_known=Lifecycle.cleanup_safety28.prospective_plans41(mod)
                if old_known~=true then return nil end
                local old_plan=old_plans[id]
                if old_plan and Lifecycle.cleanup_safety28.plan_settled38(terminal_prior,old_plan) then
                    record.receipt_terminal38=terminal_prior.receipt_terminal38 or record.previous_terminal38
                end
            else record.generation38=1 end
            if owned_begin then
                local conflict=mod.disposal_block109('MARK',owner,{id},inventory.gear,nil,true)
                if conflict or not owned_begin('OWNED_MK_REASSIGNMENT') then return nil end
            end
            local rebind_ok,witness=Lifecycle.h40_117.prepare_mark65(mod,owner,id,live.item,record.source,record.target,record.pattern,record.generation38,menu89 and menu89.begin_mutation88)
            if not rebind_ok then return nil end
            record.h40_rebind65=witness
            Lifecycle.cleanup_safety28.bind_plan42(record,plan)
            local latest,latest_known=Lifecycle.cleanup_safety28.prospective_plans41(mod)
            if latest_known~=true then return nil end
            local latest_plan=latest[id]
            if latest_plan and Lifecycle.cleanup_safety28.plan_settled38(terminal_prior,latest_plan) then latest_plan=nil end
            if (plan~=nil)~=(latest_plan~=nil) or (latest_plan and not Lifecycle.cleanup_safety28.record_matches_plan42(record,latest_plan)) then return nil end
            if not Lifecycle.cleanup_safety28.set_mk_intent36(mod,id,record,menu89) then return nil end
            log_info(mod,'MK36 state=NATIVE_DISPATCH gear='..id..' source='..record.source..' target='..record.target)
            return switch_mark(id,target_master,record,owned_begin~=nil):next(function(response)
                local live=current()
                if not live and not (menu89 and menu89.account_current88()) then return nil end
                -- MasteryService catches native errors and resolves them as data.
                -- A fulfilled Promise alone is NOT an ACK.
                local raw=type(response)=='table' and type(response.body)=='table' and response.body.gear
                local mdi=type(raw)=='table' and raw.masterDataInstance
                if type(raw)=='table' and tostring(raw.uuid or raw.gear_id or raw.gearId or '')==id
                    and type(mdi)=='table' and mdi.id==target_master then record.status='ACK'
                elseif Lifecycle.mk_terminal_rejection37(response,id,target_master) then
                    record.status='REJECTED_AWAIT_READBACK'
                end
                if not live then
                    -- Do not require a destroyed menu for a qualified ACK.
                    -- The exact durable MK record remains a recovery owner;
                    -- no new native mutation or terminal gear claim is made.
                    if record.status=='ACK' or record.status=='REJECTED_AWAIT_READBACK' then
                        Lifecycle.cleanup_safety28.set_mk_intent36(mod,id,record,menu89,true)
                    end
                    return nil
                end
                if not Lifecycle.cleanup_safety28.set_mk_intent36(mod,id,record,menu89) then return nil end
                return fresh_inventory():next(function(after)
                    if not after or not current() then return nil end
                    return Lifecycle.mk_readback36(mod,after,owner,id)
                end)
            end):catch(function(err)
                log_info(mod,'MK36 state=UNCERTAIN_NO_RESEND gear='..id..' reason='..tostring(err))
                return nil
            end)
        end)
    end):catch(function()return nil end)
end

local function choose_godroll(family_items, template)
	local best_exact, best_any
	for _, entry in ipairs(family_items or {}) do
		if entry.is_godroll then
			if better_godroll(entry, best_any) then best_any = entry end
			if entry.weapon_template == template and better_godroll(entry, best_exact) then best_exact = entry end
		end
	end
	return best_exact, best_any
end

local function choose_better_non_godroll(curio_store, family_items, current, template)
	local best
	for _, entry in ipairs(family_items or {}) do
		if not entry.is_godroll and entry.gear_id ~= current.gear_id and entry.weapon_template == template and entry.quality then
			if type(curio_store.godroll_quality_better) == "function" and curio_store.godroll_quality_better(entry.quality, current.quality) then
				if not best or curio_store.godroll_quality_better(entry.quality, best.quality) then best = entry end
			end
		end
	end
	return best
end


local function strict_godroll_for_template(curio_store, item, profile, target_template)
	local projected = verdict(curio_store, item, profile, target_template)
	return type(projected) == "table" and projected.status == "god" and tonumber(projected.matched_index) == 1
end

-- Complete owned-family allocation for the currently loaded native profile.
-- Keep existing journal, owner and reference guards in the ONLY mutation port.
-- A blocked conversion is not an excuse to buy or sacrifice a needed source.
function Lifecycle.plan_owned_family52(curio_store, inventory, family, marks, refs, favorites, mod, owner, linked_target72, excluded77, missing78, forced78, fallback80)
    if type(refs)~='table' or type(favorites)~='table' or type(marks)~='table' or not owner then return nil,'CONTEXT_UNKNOWN' end
    local entries=inventory.by_family[family] or {}
    local targets,available,strict_counts,physical_counts={},{},{},{}
    local pattern
    for _,e in ipairs(entries) do
        if tostring(e.character_id)~=tostring(owner) or type(e.parent_pattern)~='string' or type(e.gear_id)~='string' or type(e.item)~='table' or not e.verdict then return nil,'OWNER_OR_GEAR_UNKNOWN' end
        pattern=pattern or e.parent_pattern
        if pattern~=e.parent_pattern then return nil,'PATTERN_CONFLICT' end
        local intent,known=Lifecycle.cleanup_safety28.mk_intent36(mod,e.gear_id)
        if known~=true or (intent and (intent.owner~=owner or intent.account~=Lifecycle.mark_account36()
            or (intent.status~='REJECTED_NATIVE' and intent.status~='TARGET_CONFIRMED' and intent.status~='SUPERSEDED_BY_VERIFIED_KEEPER'))) then
            return nil,'FAMILY_NATIVE_MK_WRITE_UNRESOLVED'
        end
        if type(e.weapon_template)~='string' or e.weapon_template=='' then return nil,'FAMILY_MARK_UNKNOWN78' end
        physical_counts[e.weapon_template]=(physical_counts[e.weapon_template] or 0)+1
        if e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1 then
            strict_counts[e.weapon_template]=(strict_counts[e.weapon_template] or 0)+1
        end
    end
    if missing78 and (not linked_target72 or strict_counts[linked_target72] or not physical_counts[linked_target72]
        or (physical_counts[linked_target72]~=1 and (not fallback80 or inventory.complete80~=true))) then
        return nil,'LINKED_MISSING_FALLBACK_UNQUALIFIED78'
    end
    for mk in pairs(marks) do available[mk]=true end
    -- Retain existing strict coverage even if unlock data does not list it.
    for mk in pairs(strict_counts) do available[mk]=true end
    local required=strict_counts
    if linked_target72 then
        -- The offer is not an owned item. Reserve its future exact Mk in the
        -- assignment graph without inventing a physical gear identifier.
        if #entries>24 then return nil,'LINKED_ASSIGNMENT_BOUND72' end
        available[linked_target72]=nil
        required={};for mk,n in pairs(strict_counts) do if mk~=linked_target72 then required[mk]=n end end
    end
    if forced78 then
        if not missing78 or not available[forced78] or not marks[forced78] then return nil,'LINKED_BRIDGE_TARGET_UNKNOWN78' end
        required[forced78]=true
    end
    for mk in pairs(available) do targets[#targets+1]=mk end
    if linked_target72 and #targets>4 then return nil,'LINKED_ASSIGNMENT_BOUND72' end
    local reserved=Lifecycle.cleanup_safety28.pending_gear(owner)
    if not reserved then return nil,'RESERVATIONS_UNKNOWN' end
    local eligible={}
    local links=Lifecycle.cleanup_safety28.progression_links61(mod)
    if not links then return nil,'PROGRESSION_RECEIPTS_UNKNOWN71' end
    for _,link in pairs(links) do
        if link.linked72 and link.owner==owner and link.pattern==pattern then return nil,'LINKED_FAMILY_RESERVED72' end
    end
    for _,e in ipairs(entries) do
        eligible[e.gear_id]=Lifecycle.cleanup_safety28.progression_role71(links,owner,e.gear_id)=='UNBOUND' and not e.locked and not e.item.locked and not e.item.is_locked
            and not refs[e.gear_id] and not reserved[e.gear_id]
            and not Lifecycle.cleanup_safety28.mark_pending_reason36(mod,owner,e.gear_id)
            and not Lifecycle.cleanup_safety28.h40_pending_reason34(mod,owner,e.gear_id)
    end
    local function strict(e)
        return e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1
    end
    local function bridge(e)
        -- The store's existing gap planner protects uncovered Mk coverage.
        -- Only a receipt-bound acquired strict target enables this selected
        -- non-strict physical bridge in a paid continuation.
        return missing78 and e.weapon_template==linked_target72 and e.verdict.status=='not_god'
            and not strict_counts[e.weapon_template] and (fallback80 and e.gear_id==fallback80 or not fallback80 and physical_counts[e.weapon_template]==1)
    end
    local function assign(allow_dependent, blocked_edges)
        return ReplacementPolicy.assign46(entries,targets,function(e,mk)
            local excluded=excluded77 and excluded77[e.gear_id]
            if excluded==mk or type(excluded)=='table' and excluded[mk] then return nil end
            if forced78 and (mk==forced78)~=(bridge(e)==true) then return nil end
            if mk==e.weapon_template then return strict(e) and e or nil end
            if blocked_edges and blocked_edges[e.gear_id]==mk then return nil end
            -- Ordinary free reassignment cannot consume the last physical
            -- fallback of an uncovered Mk. The linked acquisition is a distinct
            -- proof that this exact physical source will remain covered.
            if not strict(e) and not strict_counts[e.weapon_template] and physical_counts[e.weapon_template]==1 and not bridge(e) then return nil end
            if linked_target72 and not strict(e) and not bridge(e) then return nil end
            if not marks[mk] or not eligible[e.gear_id] or (not allow_dependent and strict(e) and strict_counts[e.weapon_template]<=1) then return nil end
            if type(curio_store.godroll_projected_item36)~='function' or type(curio_store.godroll_verdict_for_archetype)~='function' then return nil,true end
            local item,compatible=curio_store.godroll_projected_item36(e.item,mk)
            if not item then return nil,compatible~=false end
            local ok,v=pcall(curio_store.godroll_verdict_for_archetype,item,e.archetype)
            if not ok or type(v)~='table' then return nil,true end
            if v.status~='god' or tonumber(v.matched_index)~=1 then return nil end
            return {gear_id=e.gear_id,item=item,weapon_template=mk,archetype=e.archetype,character_id=e.character_id,require_exact48=true}
        end,required)
    end
    -- assign46 remains the sole economic assignment planner. Verify a legal
    -- order for its selected edges: an ordinary donor or actual spare first,
    -- then a formerly sole keeper only after its source has another keeper.
    -- A cyclic plan with no safe first edge is NOT native permission to move.
    local function ordered(plan)
        if not plan then return nil end
        for mk in pairs(required) do if not plan[mk] then return nil end end
        local counts,physical={},{}
        for mk,n in pairs(strict_counts) do counts[mk]=n end
        for mk,n in pairs(physical_counts) do physical[mk]=n end
        if linked_target72 then
            counts[linked_target72]=(counts[linked_target72] or 0)+1
            physical[linked_target72]=(physical[linked_target72] or 0)+1
        end
        local pending,steps={},{}
        for mk,e in pairs(plan) do
            if mk~=e.weapon_template then pending[#pending+1]={mk=mk,entry=e} end
        end
        table.sort(pending,function(a,b) return a.mk==b.mk and a.entry.gear_id<b.entry.gear_id or a.mk<b.mk end)
        while #pending>0 do
            local index
            if missing78 and #steps==0 then
                for i,job in ipairs(pending) do if bridge(job.entry) then index=i;break end end
                if not index then return nil,pending end
            else
                for i,job in ipairs(pending) do
                    local source=job.entry.weapon_template
                    if strict(job.entry) and (counts[source] or 0)>1
                        or not strict(job.entry) and ((counts[source] or 0)>0 or (physical[source] or 0)>1) then
                        index=i;break
                    end
                end
            end
            if not index then return nil,pending end
            local job=table.remove(pending,index)
            local source=job.entry.weapon_template
            if strict(job.entry) then counts[source]=counts[source]-1 end
            counts[job.mk]=(counts[job.mk] or 0)+1
            physical[source]=physical[source]-1
            physical[job.mk]=(physical[job.mk] or 0)+1
            steps[#steps+1]=job
        end
        return steps
    end
    local plan,why,cost=assign(true)
    local steps,blocked=ordered(plan)
    if steps and (not missing78 or steps[1] and bridge(steps[1].entry)) then return plan,why,cost,steps end
    local gap=why or 'DEPENDENT_ASSIGNMENT_UNVERIFIED69'
    -- The linked route must be an actual ordered continuation of this graph;
    -- do not silently substitute the generic independent fallback.
    if plan then gap='ASSIGNMENT_REQUIRES_UNPROVEN_CYCLE_BREAK69' end
    if blocked then
        -- Reuse the same bounded optimizer once without the blocked edges.
        -- Other dependent chains remain eligible if they have a legal order.
        local excluded={}
        for _,job in ipairs(blocked) do excluded[job.entry.gear_id]=job.mk end
        plan,why,cost=assign(true,excluded)
        steps=ordered(plan)
        if steps and steps[1] and (not missing78 or bridge(steps[1].entry)) then return plan,why,cost,steps,gap end
        -- Removing every blocked edge can also remove a useful dependent
        -- edge. For a small family, try one deterministic exclusion instead.
        -- The same coverage/order checks and fresh native revalidation apply.
        if #blocked>1 and #targets<=4 and #entries<=24 then
            for i=1,linked_target72 and math.min(#blocked,4) or 1 do
                local first=blocked[i]
                plan,why,cost=assign(true,{[first.entry.gear_id]=first.mk})
                steps=ordered(plan)
                if steps and steps[1] and (not missing78 or bridge(steps[1].entry)) then return plan,why,cost,steps,gap end
            end
        end
    end
    -- Retain the proven conservative independent solution. Unproved broader
    -- alternatives remain unknown for lower-priority paid-fodder admission.
    if linked_target72 then return nil,gap end
    plan,why,cost=assign(false);steps=ordered(plan)
    if not steps then return nil,why or gap end
    return plan,why,cost,steps,gap
end

-- Read back the entire receipt-bound chain. Only a prefix of exact native
-- terminal marks is legal; a manual lookalike or unresolved write is not a
-- completed step. Coverage is checked against physical strict items each time.
function Lifecycle.fallback_witness80(inventory,family,target,owner,pattern,acquired)
    if inventory.complete80~=true then return end
    local rows,seen={},{}
    for _,e in ipairs(inventory.by_family[family] or {}) do
        if e.weapon_template==target and e.gear_id~=acquired then
            local id,master=e.gear_id,e.item and (e.item.name or e.item.id)
            if e.character_id~=owner or e.parent_pattern~=pattern or type(id)~='string' or id=='' or seen[id]
                or type(master)~='string' or master=='' or not e.verdict or e.verdict.status~='not_god'
                or type(e.item_level)~='number' or e.item_level<1 or e.item_level~=math.floor(e.item_level)
                or type(e.rarity)~='number' or e.rarity<1 or e.rarity>5 or e.rarity~=math.floor(e.rarity) then return end
            seen[id]=true;rows[#rows+1]={id=id,master=master,power=e.item_level,rarity=e.rarity}
        end
    end
    table.sort(rows,function(a,b)return a.id<b.id end)
    return rows
end

function Lifecycle.linked_state72(mod,inventory,link,allow_absent72)
    local p=link and link.linked72
    if not p or not inventory or not inventory.profile or profile_character_id(inventory.profile)~=link.owner
        or p.fallbacks80 and inventory.complete80~=true then return nil,'LINKED_OWNER_UNKNOWN72' end
    local function exact(e,mk,master,power,rarity,strict)
        if not e or e.character_id~=link.owner or e.family~=p.family or e.parent_pattern~=link.pattern
            or e.weapon_template~=mk or (e.item.name or e.item.id)~=master or e.item_level~=power
            or e.rarity~=rarity then return false end
        return not strict or type(e.verdict)=='table' and e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1
    end
    local acquired=inventory.by_id[link.acquired]
    if not exact(acquired,p.acquire_template,p.acquire_master,p.acquire_power,p.acquire_rarity,true) then return nil,'LINKED_ACQUIRED_IDENTITY_CHANGED72' end
    if p.source_template77 then
        local plans,known=Lifecycle.cleanup_safety28.prospective_plans41(mod)
        local plan=known==true and plans[link.acquired]
        local record,reliable=Lifecycle.cleanup_safety28.mk_intent36(mod,link.acquired)
        local disk_ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_mk36_intents')
        if not plan or not reliable or not record or record.linked_acquisition77~=true or record.status~='TARGET_CONFIRMED'
            or record.source_master~=p.source_master77 or record.target_master~=p.acquire_master
            or not Lifecycle.cleanup_safety28.record_matches_plan42(record,plan)
            or record.owner~=link.owner or record.pattern~=link.pattern or record.account~=Lifecycle.mark_account36()
            or plan.intent~=link.intent or plan.native_transaction_id~=link.native_transaction_id
            or not disk_ok or type(disk)~='table' or type(disk[link.acquired])~='table' or not table.equals(record,disk[link.acquired])
            or Lifecycle.cleanup_safety28.h40_pending_reason34(mod,link.owner,link.acquired) then
            return nil,'LINKED_ACQUISITION_MARK_READBACK_PENDING77'
        end
    end
    local old=inventory.by_id[link.old]
    if old then
        if not exact(old,link.template,p.old_master,p.old_power,old.rarity,false) or old.rarity<p.old_rarity or old.rarity>5
            or old.locked or old.item.locked or old.item.is_locked then return nil,'LINKED_DONOR_IDENTITY_CHANGED72' end
    elseif not allow_absent72 then return nil,'LINKED_DONOR_NOT_OBSERVED72' end
    local counts={}
    for _,e in ipairs(inventory.by_family[p.family] or {}) do
        if e.parent_pattern~=link.pattern or type(e.verdict)~='table' then return nil,'LINKED_FAMILY_EVIDENCE_UNKNOWN72' end
        if e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1 then counts[e.weapon_template]=(counts[e.weapon_template] or 0)+1 end
    end
    for _,mk in ipairs(p.coverage) do if not counts[mk] then return nil,'LINKED_KEEPER_COVERAGE_LOST72' end end
    local first
    local disk_ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_mk36_intents')
    for i,step in ipairs(p.steps) do
        local e=inventory.by_id[step.id]
        local rec,known=Lifecycle.cleanup_safety28.mk_intent36(mod,step.id)
        if not known then return nil,'LINKED_MARK_JOURNAL_UNKNOWN72' end
        local matching=rec and rec.linked_intent72==link.intent and rec.linked_transaction72==link.native_transaction_id
            and rec.linked_step72==i and rec.owner==link.owner and rec.account==Lifecycle.mark_account36()
            and rec.pattern==link.pattern and rec.source==step.source and rec.target==step.target
            and rec.source_master==step.source_master and rec.target_master==step.target_master
        if exact(e,step.target,step.target_master,step.power,step.rarity,true) then
            if first or not matching or rec.status~='TARGET_CONFIRMED' or not disk_ok or type(disk)~='table'
                or type(disk[step.id])~='table' or not table.equals(rec,disk[step.id])
                or Lifecycle.cleanup_safety28.h40_pending_reason34(mod,link.owner,step.id) then return nil,'LINKED_TARGET_READBACK_PENDING72' end
        elseif exact(e,step.source,step.source_master,step.power,step.rarity,not step.source_non_strict78)
            and (not step.source_non_strict78 or e.verdict and e.verdict.status=='not_god') then
            if not first then first=i end
            if matching or Lifecycle.cleanup_safety28.mark_pending_reason36(mod,link.owner,step.id)
                or rec and rec.target==step.target then return nil,'LINKED_MARK_UNRESOLVED_NO_RESEND72' end
        else return nil,'LINKED_INTERMEDIATE_IDENTITY_CHANGED72' end
    end
    if p.missing78 and first==1 then
        local physical=0
        for _,e in ipairs(inventory.by_family[p.family] or {}) do
            if e.weapon_template==p.acquire_template then physical=physical+1 end
        end
        if counts[p.acquire_template]~=1 then return nil,'LINKED_MISSING_FALLBACK_CHANGED78' end
        if p.fallbacks80 then
            local witness=Lifecycle.fallback_witness80(inventory,p.family,p.acquire_template,link.owner,link.pattern,link.acquired)
            if not witness or not table.equals(witness,p.fallbacks80) then return nil,'LINKED_FALLBACK_WITNESS_CHANGED80' end
        elseif physical~=2 then return nil,'LINKED_MISSING_FALLBACK_CHANGED78' end
    end
    if p.fallbacks80 and first~=1 then
        -- The first bridge has moved; the other original physical witnesses
        -- must remain exact through resumed prefix and terminal verification.
        -- Never substitute a later copy for a receipt-bound witness.
        local bridge=p.steps[1].id
        for _,w in ipairs(p.fallbacks80) do
            if w.id~=bridge then
                local e=inventory.by_id[w.id]
                if not exact(e,p.acquire_template,w.master,w.power,w.rarity,false)
                    or type(e.verdict)~='table' or e.verdict.status~='not_god' then
                    return nil,'LINKED_FALLBACK_PREFIX_WITNESS_CHANGED81'
                end
            end
        end
    end
    if not first and not counts[link.template] then return nil,'LINKED_RETIREMENT_COVERAGE_UNKNOWN72' end
    return first or (#p.steps+1)
end

function Lifecycle.linked_ready72(mod,inventory,link,allow_absent72)
    if not link or not link.linked72 then return true end
    local _,known,_,_,_,history=Lifecycle.cleanup_safety28.journal_status42(mod)
    if known~=true or type(history)~='table' then return false end
    if not Lifecycle.cleanup_safety28.rotation_persisted105(mod,history) then return false end
    local next_step=Lifecycle.linked_state72(mod,inventory,link,allow_absent72)
    return next_step==#link.linked72.steps+1
end

-- The BUY receipt can reserve a strict projected destination without claiming
-- that the acquired physical item is already there. Only MK36 may convert it.
function Lifecycle.linked_acquisition_ready77(mod,inventory,link,curio_store,refs,marks)
    local p=link.linked72
    if not p.source_template77 or not inventory.profile or profile_character_id(inventory.profile)~=link.owner
        or marks[p.acquire_template]~=p.acquire_master then return false end
    local acquired=inventory.by_id[link.acquired]
    local old=inventory.by_id[link.old]
    if not acquired or not old or acquired.character_id~=link.owner or acquired.family~=p.family
        or acquired.parent_pattern~=link.pattern or acquired.weapon_template~=p.source_template77
        or (acquired.item.name or acquired.item.id)~=p.source_master77 or acquired.item_level~=p.acquire_power
        or acquired.rarity~=p.acquire_rarity or acquired.locked or acquired.item.locked or acquired.item.is_locked
        or refs[link.acquired] or old.character_id~=link.owner or old.family~=p.family or old.parent_pattern~=link.pattern
        or old.weapon_template~=link.template or (old.item.name or old.item.id)~=p.old_master
        or old.item_level~=p.old_power or old.rarity~=p.old_rarity or old.locked or old.item.locked or old.item.is_locked then return false end
    local v=acquired.verdict
    if type(v)~='table' or (v.status=='god' and tonumber(v.matched_index)==1)~=p.source_strict77 then return false end
    local plans,known=Lifecycle.cleanup_safety28.prospective_plans41(mod)
    local plan=known==true and plans[link.acquired]
    if not plan or plan.conflict or plan.intent~=link.intent or plan.native_transaction_id~=link.native_transaction_id
        or plan.replacement_target_template~=p.acquire_template or plan.weapon_template~=p.source_template77 then return false end
    if not strict_godroll_for_template(curio_store,acquired.item,inventory.profile,p.acquire_template) then return false end
    local reserved=Lifecycle.cleanup_safety28.pending_gear(link.owner)
    if not reserved or reserved[link.acquired] or Lifecycle.cleanup_safety28.h40_pending_reason34(mod,link.owner,link.acquired) then return false end
    local counts,physical={},0
    for _,e in ipairs(inventory.by_family[p.family] or {}) do
        if e.parent_pattern~=link.pattern or type(e.verdict)~='table' then return false end
        if e.gear_id~=link.acquired and e.weapon_template==p.acquire_template then physical=physical+1 end
        if e.gear_id~=link.acquired and e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1 then
            counts[e.weapon_template]=(counts[e.weapon_template] or 0)+1
        end
    end
    -- Preserve every pre-acquisition strict mark, including the source if
    -- the bought item itself is strict. The new destination is added once.
    for _,mk in ipairs(p.coverage) do
        if not (p.missing78 and mk==p.acquire_template) and not counts[mk] then return false end
    end
    if p.missing78 then
        if counts[p.acquire_template] then return false end
        if p.fallbacks80 then
            local witness=Lifecycle.fallback_witness80(inventory,p.family,p.acquire_template,link.owner,link.pattern,link.acquired)
            if not witness or not table.equals(witness,p.fallbacks80) then return false end
        elseif physical~=1 then return false end
    elseif not counts[p.acquire_template] then return false end
    if p.source_strict77 and not counts[p.source_template77] then return false end
    counts[p.acquire_template]=(counts[p.acquire_template] or 0)+1
    for _,step in ipairs(p.steps) do
        local e=inventory.by_id[step.id]
        if not e or e.character_id~=link.owner or e.parent_pattern~=link.pattern or e.family~=p.family
            or e.weapon_template~=step.source or (e.item.name or e.item.id)~=step.source_master
            or e.item_level~=step.power or e.rarity~=step.rarity or not e.verdict
            or (step.source_non_strict78 and e.verdict.status~='not_god'
                or not step.source_non_strict78 and (e.verdict.status~='god' or tonumber(e.verdict.matched_index)~=1))
            or e.locked or e.item.locked or e.item.is_locked
            or refs[step.id] or reserved[step.id] or marks[step.target]~=step.target_master
            or Lifecycle.cleanup_safety28.mark_pending_reason36(mod,link.owner,step.id)
            or Lifecycle.cleanup_safety28.h40_pending_reason34(mod,link.owner,step.id)
            or (counts[step.source] or 0)<(step.source_non_strict78 and 1 or 2)
            or not strict_godroll_for_template(curio_store,e.item,inventory.profile,step.target) then return false end
        if not step.source_non_strict78 then counts[step.source]=counts[step.source]-1 end
        counts[step.target]=(counts[step.target] or 0)+1
    end
    return Lifecycle.customization64(mod,link.owner,link.old,link.new)==true
end

-- Reuse MK36 and H40's existing native transaction owner, one exact step per
-- pass. The purchase receipt is the durable ordered plan; no new action owner.
function Lifecycle.reconcile_linked72(mod,token,curio_store)
    local owner=current_character_id()
    if not owner or not context_is_current(mod,token) then return Promise.resolved({active=true,reason='LINKED_CONTEXT_UNKNOWN72'}) end
    local links=Lifecycle.cleanup_safety28.progression_links61(mod)
    if not links then return Promise.resolved({active=true,reason='LINKED_RECEIPTS_UNKNOWN72'}) end
    local link
    for _,candidate in pairs(links) do
        if candidate.owner==owner and candidate.terminal94 then
            -- The exact terminal receipt now belongs to the existing
            -- terminal reconciliation lane, not another mark writer.
            return Promise.resolved({active=true,reason='LINKED_TERMINAL_READBACK_PENDING94',progress=false})
        end
        if candidate.owner==owner and candidate.linked72 and (not link or candidate.old<link.old) then link=candidate end
    end
    if not link then return Promise.resolved({active=false}) end
    local function result(why,progress) return {active=true,reason=why,progress=progress==true} end
    local function same()
        local live=Lifecycle.cleanup_safety28.progression_links61(mod)
        return context_is_current(mod,token) and current_character_id()==owner and live and live[link.old] and table.equals(live[link.old],link)
    end
    local _,known,_,_,_,history=Lifecycle.cleanup_safety28.journal_status42(mod)
    if known~=true or not Lifecycle.cleanup_safety28.flush_setting72(mod,'_automatic_curio_rotation_history',history,Lifecycle.menu56) or not same() then
        return Promise.resolved(result('LINKED_RECEIPT_DURABILITY_UNKNOWN72'))
    end
    invalidate_gear_cache()
    return fetch_all_profiles():next(function(snapshot)
        if not same() then return result('LINKED_CONTEXT_CHANGED72') end
        local inv=build_inventory(curio_store,snapshot,owner)
        if not inv or not inv.profile or type(inv.by_id)~='table' then return result('LINKED_INVENTORY_UNKNOWN72') end
        for _,step in ipairs(link.linked72.steps) do
            local rec,ok=Lifecycle.cleanup_safety28.mk_intent36(mod,step.id)
            if ok and rec and rec.linked_intent72==link.intent and rec.linked_transaction72==link.native_transaction_id then
                Lifecycle.mk_readback36(mod,inv,owner,step.id)
            end
        end
        local mark_root=mod:get('_betterinventory_mk36_intents')
        if mark_root~=nil and not Lifecycle.cleanup_safety28.flush_setting72(mod,'_betterinventory_mk36_intents',mark_root,Lifecycle.menu56) then return result('LINKED_MARK_DURABILITY_UNKNOWN72') end
        local p=link.linked72
        if p.source_template77 then
            Lifecycle.mk_readback36(mod,inv,owner,link.acquired)
            local acquired=inv.by_id[link.acquired]
            if acquired and acquired.weapon_template==p.source_template77 then
                local protected,refs,favs=protection_sets(curio_store,inv,owner)
                if not protected then return result('LINKED_ACQUISITION_REFERENCES_UNKNOWN77') end
                local function revalidate(fresh,live_refs,_,marks)
                    return same() and Lifecycle.linked_acquisition_ready77(mod,fresh,link,curio_store,live_refs,marks)
                end
                return current_mark_switch(mod,token,curio_store,acquired,inv.profile,p.acquire_template,refs,favs,true,false,revalidate):next(function(switched)
                    if switched then callback('migration_reschedule32',mod,owner,'remaining') end
                    return result(switched and 'LINKED_ACQUISITION_MARK_CONFIRMED77' or 'LINKED_ACQUISITION_MARK_PENDING77',switched~=nil)
                end)
            end
        end
        local index,why=Lifecycle.linked_state72(mod,inv,link)
        if not index then return result(why) end
        local step=link.linked72.steps[index]
        if not step then return result('LINKED_ASSIGNMENT_SETTLED72') end
        local protected,refs,favs=protection_sets(curio_store,inv,owner)
        if not protected then return result('LINKED_REFERENCE_EVIDENCE_UNKNOWN72') end
        local function revalidate(fresh,live_refs,live_favs,marks)
            if not same() or Lifecycle.linked_state72(mod,fresh,link)~=index then return false end
            -- Qualify all remaining participants before any new native step.
            local reserved=Lifecycle.cleanup_safety28.pending_gear(owner)
            if not reserved then return false end
            local counts={}
            for _,e in ipairs(fresh.by_family[link.linked72.family] or {}) do
                if e.parent_pattern~=link.pattern or type(e.verdict)~='table' then return false end
                if e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1 then counts[e.weapon_template]=(counts[e.weapon_template] or 0)+1 end
            end
            for i=index,#link.linked72.steps do
                local next_job=link.linked72.steps[i]
                local entry=fresh.by_id[next_job.id]
                if not entry or entry.locked or entry.item.locked or entry.item.is_locked or live_refs[next_job.id] or reserved[next_job.id]
                    or marks[next_job.target]~=next_job.target_master
                    or Lifecycle.cleanup_safety28.h40_pending_reason34(mod,owner,next_job.id)
                    or Lifecycle.cleanup_safety28.mark_pending_reason36(mod,owner,next_job.id) then return false end
                local projected=curio_store.godroll_projected_item36(entry.item,next_job.target)
                if not projected or not strict_godroll_for_template(curio_store,projected,fresh.profile,next_job.target)
                    or (counts[next_job.source] or 0)<(next_job.source_non_strict78 and 1 or 2) then return false end
                if not next_job.source_non_strict78 then counts[next_job.source]=counts[next_job.source]-1 end
                counts[next_job.target]=(counts[next_job.target] or 0)+1
            end
            return Lifecycle.customization64(mod,owner,link.old,link.new)==true
        end
        local witness={old=link.old,intent=link.intent,transaction=link.native_transaction_id,index=index}
        return current_mark_switch(mod,token,curio_store,inv.by_id[step.id],inv.profile,step.target,refs,favs,true,false,revalidate,witness):next(function(switched)
            if not switched then return result('LINKED_MARK_READBACK_PENDING72') end
            callback('migration_reschedule32',mod,owner,'remaining')
            return result('LINKED_MARK_CONFIRMED72',true)
        end)
    end):catch(function()return result('LINKED_READ_OR_WRITE_UNRESOLVED72') end)
end

local function reconcile_one_mark(mod, token, curio_store, planning57)
    if not context_is_current(mod, token) then return Promise.resolved(false) end
    local owner=current_character_id()
    if not owner then return Promise.resolved(false) end
    local first=planning57 and planning57.snapshot
    if not first then invalidate_gear_cache() end
    local read=first and Promise.resolved(first) or fetch_all_profiles()
    return read:next(function(result)
        if owner~=current_character_id() or not context_is_current(mod,token) then return false end
        local inventory=first and planning57.inventory or build_inventory(curio_store,result,owner)
        for _,entry in ipairs(inventory.all) do Lifecycle.mk_readback36(mod,inventory,owner,entry.gear_id) end
        local protected,refs,favs=protection_sets(curio_store,inventory,owner)
        if not protected then return false end
        local families={}
        for family,entries in pairs(inventory.by_family) do
            local pattern=entries[1] and entries[1].parent_pattern
            local selected=planning57 and planning57.progression_mark61
            local allowed=planning57 and (planning57.offer_families102 or planning57.quote_families102)
            if pattern and (not selected or family==selected.family) and (not allowed or allowed[family]) then
                families[#families+1]={family=family,pattern=pattern,entries=entries}
            end
        end
        table.sort(families,function(a,b)return a.family<b.family end)
        local function inspect(i)
            local row=families[i]
            if not row or not context_is_current(mod,token) or owner~=current_character_id() then return Promise.resolved(false) end
            -- Bulk state is used only to choose candidate switches. The existing
            -- current_mark_switch always re-reads the specific native family.
            local known=planning57 and planning57.mark_catalog
            if known and not known[row.pattern] then return inspect(i+1) end
            local read=known and Promise.resolved(known[row.pattern]) or get_mastery(row.pattern)
            return read:next(function(mastery)
                if not context_is_current(mod,token) or owner~=current_character_id() then return false end
                local marks=known and mastery.unlocked or unlocked_marks(mastery)
                local quote_entries={}
                if not (planning57 and planning57.quotes_prepared) then
                for _,e in ipairs(row.entries) do
                    quote_entries[#quote_entries+1]=e
                    if type(curio_store.godroll_projected_item36)=='function' then
                        for mk,master in pairs(marks) do
                            if mk~=e.weapon_template then
                                local item=curio_store.godroll_projected_item36(e.item,mk)
                                if item then quote_entries[#quote_entries+1]={item=setmetatable({name=master},{__index=item}),weapon_template=mk,archetype=e.archetype,character_id=e.character_id} end
                            end
                        end
                    end
                end
                end
                local quotes=planning57 and planning57.quotes_prepared and Promise.resolved(true)
                    or Lifecycle.h40_117.prepare_material_targets47(mod,quote_entries,function()
                        return context_is_current(mod,token) and owner==current_character_id()
                    end)
                local scope=Lifecycle.menu56
                if scope then quotes=scope.read88(quotes,"mark_quotes") end
                return quotes:next(function()
                    if not context_is_current(mod,token) or owner~=current_character_id() then return false end
                    local plan,_,_,steps=Lifecycle.plan_owned_family52(curio_store,inventory,row.family,marks,refs,favs,mod,owner)
                    local jobs={}
                    local next_step=steps and steps[1]
                    local selected=planning57 and planning57.progression_mark61
                    if plan and next_step and (not selected or selected.gear_id==next_step.entry.gear_id and selected.template==next_step.mk) then
                        local actual=inventory.by_id[next_step.entry.gear_id]
                        if actual then jobs[1]={mk=next_step.mk,entry=actual} end
                    end
                    local function attempt(j)
                        local job=jobs[j]
                        if not job then return inspect(i+1) end
                        local function revalidate(fresh,live_refs,live_favs,live_marks)
                            local chosen,_,_,steps=Lifecycle.plan_owned_family52(curio_store,fresh,row.family,live_marks,live_refs,live_favs,mod,owner)
                            local first=steps and steps[1]
                            return chosen~=nil and first~=nil and first.mk==job.mk and first.entry.gear_id==job.entry.gear_id
                        end
                        if planning57 then planning57.switch_attempted=true end
                        return current_mark_switch(mod,token,curio_store,job.entry,inventory.profile,job.mk,refs,favs,true,false,revalidate,nil,planning57 and planning57.owned_begin134):next(function(switched)
                            if switched then return true end
                            -- An unresolved native write is not permission to dispatch another job.
                            if Lifecycle.cleanup_safety28.mark_pending_reason36(mod,owner,job.entry.gear_id) then return false end
                            return attempt(j+1)
                        end)
                    end
                    return attempt(1)
                end)
            end):catch(function()return false end)
        end
        return inspect(1)
    end)
end

-- Prefer the exact receipt's planned Mk. Generic duplicate recovery remains
-- available for other owners and after restart, without repeating an uncertain POST.
function Lifecycle.reconcile_receipt_marks36(mod,token,curio_store,expected)
    local owner=current_character_id();local jobs,seen={},{}
    local account=Lifecycle.mark_account36()
    local services=Managers and Managers.data_service
    local profiles=services and services.profiles
    local gear_service=services and services.gear
    local save=Managers and Managers.save
    local backend=Managers and Managers.backend
    local function same_context38()
        return owner~=nil and owner==current_character_id() and context_is_current(mod,token)
            and account~=nil and account==Lifecycle.mark_account36()
            and Managers and Managers.data_service==services and services.profiles==profiles and services.gear==gear_service
            and Managers.save==save and Managers.backend==backend
    end
    local rows={}
    for _,row in ipairs(type(expected)=='table' and expected or {}) do rows[#rows+1]=row end
    local durable,known_plans=Lifecycle.cleanup_safety28.prospective_plans41(mod)
    if known_plans~=true then return Promise.resolved(false) end
    for id,row in pairs(durable) do
        local prior,known=Lifecycle.cleanup_safety28.mk_intent36(mod,id)
        if known and not row.conflict and not Lifecycle.cleanup_safety28.plan_settled38(prior,row) then
            rows[#rows+1]=row
        end
    end
    for _,row in ipairs(rows) do
        if (row.acquisition_reason=='missing_mk' or row.acquisition_reason=='smart_replacement') and tostring(row.character_id)==owner
            and type(row.replacement_target_template)=='string' and row.replacement_target_template~=row.weapon_template
            and type(row.gear_ids)=='table' and #row.gear_ids==1 then
            local id=tostring(row.gear_ids[1]);local stored=durable[id]
            if stored and (stored.conflict or stored.character_id~=row.character_id
                or stored.weapon_template~=row.weapon_template or stored.replacement_target_template~=row.replacement_target_template
                or stored.weapon_family~=row.weapon_family
                or stored.acquisition_reason~=row.acquisition_reason
                or stored.replacement_target_gear_id~=row.replacement_target_gear_id
                or (row.offer_id~=nil and stored.offer_id~=row.offer_id)) then
                seen[id]=false
            elseif seen[id]==nil then
                local job={id=id,row=stored or row};seen[id]=job;jobs[#jobs+1]=job
            elseif seen[id] and (seen[id].row.weapon_template~=row.weapon_template or seen[id].row.replacement_target_template~=row.replacement_target_template) then
                seen[id]=false
            end
        end
    end
    local function step(n,snapshot,shared_inventory)
        if not jobs[n] or not same_context38() then return Promise.resolved(false) end
        local job=jobs[n]
        if seen[job.id]~=job then return step(n+1,snapshot,shared_inventory) end
        if not snapshot then invalidate_gear_cache() end
        local read=snapshot and Promise.resolved(snapshot) or fetch_all_profiles()
        return read:next(function(result)
            if not same_context38() then return false end
            local inventory=shared_inventory or build_inventory(curio_store,result,owner);local donor=inventory.by_id[job.id]
            if donor and donor.weapon_template==job.row.replacement_target_template then
                local settled=Lifecycle.mk_readback36(mod,inventory,owner,job.id)
                local prior,known=Lifecycle.cleanup_safety28.mk_intent36(mod,job.id)
                local legacy_terminal=prior and (prior.status=='TARGET_CONFIRMED' or prior.status=='REJECTED_NATIVE' or prior.status=='SUPERSEDED_BY_VERIFIED_KEEPER')
                    and prior.owner==owner and prior.account==Lifecycle.mark_account36() and prior.source==job.row.weapon_template
                    and prior.target==job.row.replacement_target_template and prior.offer_id==nil
                if not settled and known and (not prior or legacy_terminal) and donor.family==job.row.weapon_family and donor.is_godroll==true
                    and strict_godroll_for_template(curio_store,donor.item,inventory.profile,donor.weapon_template) then
                    local account=Lifecycle.mark_account36()
                    local master=donor.item and (donor.item.name or donor.item.id)
                    if account and type(master)=='string' then
                        Lifecycle.cleanup_safety28.set_mk_intent36(mod,job.id,Lifecycle.cleanup_safety28.bind_plan42({owner=owner,account=account,
                            source=job.row.weapon_template,target=donor.weapon_template,target_master=master,
                            pattern=donor.parent_pattern,strict=true,status='TARGET_CONFIRMED',proof38='MANUAL_TARGET_READBACK'},job.row),Lifecycle.menu56)
                    end
                end
                return step(n+1,result,inventory)
            end
            local best
            for _,entry in ipairs(inventory.by_family[job.row.weapon_family] or {}) do
                if entry.weapon_template==job.row.replacement_target_template
                    and strict_godroll_for_template(curio_store,entry.item,inventory.profile,entry.weapon_template) then
                    if not best or entry.item_level>best.item_level then best=entry end
                end
            end
            if job.row.acquisition_reason=='missing_mk' and best then
                local prior,known=Lifecycle.cleanup_safety28.mk_intent36(mod,job.id)
                local account=Lifecycle.mark_account36()
                if known and not prior and account and best.item and type(best.item.name or best.item.id)=='string'
                    and type(best.parent_pattern)=='string' and (donor and donor.family==job.row.weapon_family
                        and donor.parent_pattern==best.parent_pattern or not donor and durable[job.id]==job.row and job.row.save_account38==account) then
                    Lifecycle.cleanup_safety28.set_mk_intent36(mod,job.id,Lifecycle.cleanup_safety28.bind_plan42({owner=owner,account=account,source=job.row.weapon_template,
                        target=job.row.replacement_target_template,target_master=best.item.name or best.item.id,
                        pattern=best.parent_pattern,strict=true,status='SUPERSEDED_BY_VERIFIED_KEEPER',proof38=donor and 'OTHER_STRICT_TARGET_READBACK' or 'TARGET_COVERED_DONOR_NOT_OBSERVED40'},job.row),Lifecycle.menu56)
                end
                return step(n+1,result,inventory)
            end
            if not donor or donor.weapon_template~=job.row.weapon_template or donor.family~=job.row.weapon_family then return step(n+1,result,inventory) end
            if job.row.acquisition_reason=='smart_replacement' then
                if not best or tostring(best.gear_id)~=tostring(job.row.replacement_target_gear_id)
                    or not (type(ReplacementPolicy)=="table" and type(ReplacementPolicy.evaluate_acquisition)=="function" and (ReplacementPolicy.evaluate_acquisition(best.item,
                        curio_store.godroll_projected_item36(donor.item,job.row.replacement_target_template),nil,nil,
                        {archetype=archetype_name(inventory.profile),character_id=owner,template=job.row.replacement_target_template}) or {}).ok==true) then return step(n+1,result,inventory) end
            end
            if not strict_godroll_for_template(curio_store,donor.item,inventory.profile,job.row.replacement_target_template) then return step(n+1,result,inventory) end
            local protected,refs,favs=protection_sets(curio_store,inventory,owner)
            if not protected or refs[job.id] then return step(n+1,result,inventory) end
            return current_mark_switch(mod,token,curio_store,donor,inventory.profile,job.row.replacement_target_template,refs,favs,true,false):next(function()return step(n+1)end)
        end):catch(function()return false end)
    end
    return Lifecycle.reconcile_linked72(mod,token,curio_store):next(function(linked)
        if linked.active then return linked.progress end
        return step(1)
    end)
end
local function reconcile_marks(mod, token, curio_store, planning57)
	local count = 0
	local function step()
		if count >= (planning57 and 1 or MAX_MARK_SWITCHES_PER_PASS) or not context_is_current(mod, token) then return Promise.resolved(count) end
		return reconcile_one_mark(mod, token, curio_store,planning57):next(function(changed)
			if not changed then return count end
			count = count + 1
			return step()
		end)
	end
    if planning57 and planning57.offer_families102 then return step() end
    return Lifecycle.reconcile_linked72(mod,token,curio_store):next(function(linked)
        if linked.progress then return 1 end
        return step()
    end)
end

local function round(value) return math.floor((tonumber(value) or 0) + 0.5) end
local function add_costs(total, costs, multiplier)
	for _, cost in ipairs(type(costs) == "table" and costs or {}) do
		local kind = cost.type
		if kind then total[kind] = (total[kind] or 0) + (tonumber(cost.amount) or 0) * (multiplier or 1) end
	end
end

local function weapon_cost_table()
	local backend = Managers and Managers.backend
	local interfaces = backend and backend.interfaces
	local crafting = interfaces and interfaces.crafting
	if not crafting or type(crafting.crafting_costs) ~= "function" then return nil end
	local ok, costs = pcall(crafting.crafting_costs, crafting)
	return ok and type(costs) == "table" and costs.weapon or nil
end

local function scaled_operation_costs(weapon_costs, operation, key, item_level)
	local operation_costs = type(weapon_costs) == "table" and weapon_costs[operation]
	local start_costs = type(operation_costs) == "table" and operation_costs.startCost
	local costs = type(start_costs) == "table" and start_costs[tostring(key)] or nil
	if type(costs) ~= "table" then return nil end
	local item_level_span = weapon_costs.baseItemLevelSpan or {}
	local scaling_span = weapon_costs.costScalingSpan or {}
	local scale = tonumber(item_level_span.scale) or 1
	local source_min = tonumber(item_level_span.minInt or item_level_span.min) or scale
	local source_max = tonumber(item_level_span.maxInt or item_level_span.max) or 380 * scale
	local target_min = tonumber(scaling_span.minInt or scaling_span.min) or scale
	local target_max = tonumber(scaling_span.maxInt or scaling_span.max) or scale
	local scaled_level = (tonumber(item_level) or RESERVE_BASE_POWER) * scale
	local clamped = math.max(source_min, math.min(source_max, scaled_level))
	local ratio = source_max ~= source_min and (clamped-source_min)/(source_max-source_min) or 0
	local multiplier = (target_min + (target_max-target_min)*ratio)/scale
	local out = {}
	for _, cost in ipairs(costs) do
		out[#out+1] = { type=cost.type, amount=round((tonumber(cost.amount) or 0)*multiplier) }
	end
	return out
end

local function reserve_costs()
	local costs = weapon_cost_table()
	if type(costs) ~= "table" then return nil end
	local total = {}
	-- Cheapest legitimate full-build reserve from a Power-100 Profane GodRoll:
	-- consecrate at Power 100, set two T4 perks + two T4 blessings while costs
	-- are still scaled to Power 100, then empower 100 -> 500. The lifecycle
	-- itself never performs perk/blessing changes or Empower; this is only a
	-- safety reserve for the player's later manual completion.
	for rarity=1,4 do
		local step = scaled_operation_costs(costs, "rarityUpgrade", rarity, RESERVE_BASE_POWER)
		if not step then return nil end
		add_costs(total, step)
	end
	-- addExpertise.startCost uses native expertise buckets, not displayed Power. Reuse the same live-runtime interpreter as smart swap.
	local expertise = type(ReplacementPolicy.expertise_costs) == "function"
		and ReplacementPolicy.expertise_costs(costs, RESERVE_BASE_POWER, 500) or nil
	if type(expertise) ~= "table" then return nil end
	for kind, amount in pairs(expertise) do
		total[kind] = (total[kind] or 0) + (tonumber(amount) or 0)
	end
	for _, op in ipairs({"perkReplace","traitReplace"}) do
		local step = scaled_operation_costs(costs, op, 4, RESERVE_BASE_POWER)
		if not step then return nil end
		add_costs(total, step, 2)
	end
	return { credits=round(total.credits), plasteel=round(total.plasteel), diamantine=round(total.diamantine) }
end

local function wallet_amounts(wallets)
	local out = { credits=0, plasteel=0, diamantine=0 }
	local by_type = wallets and wallets.by_type
	if type(by_type) == "function" then
		for kind in pairs(out) do
			local ok, wallet = pcall(by_type, wallets, kind)
			local balance = ok and wallet and wallet.balance
			if balance then out[kind] = tonumber(balance.amount) or 0 end
		end
		return out
	end
	local list = wallets and (wallets.wallets or wallets) or {}
	for _, wallet in pairs(type(list)=="table" and list or {}) do
		local balance = wallet and wallet.balance
		local kind = balance and balance.type
		if out[kind] ~= nil then out[kind] = math.max(out[kind], tonumber(balance.amount) or 0) end
	end
	return out
end

local function combined_wallets()
	local service = Managers and Managers.data_service and Managers.data_service.store
	if not service or type(service.combined_wallets) ~= "function" then return rejected("combined wallets unavailable") end
	local scope=Lifecycle.menu56
	local read=call_method(service, service.combined_wallets)
	if scope then read=scope.read88(read,"combined_wallets") end
	return read:next(wallet_amounts)
end

local function normalized_costs(costs)
	local out = { credits=0, plasteel=0, diamantine=0 }
	for _, cost in ipairs(type(costs)=="table" and costs or {}) do
		if out[cost.type] ~= nil then out[cost.type] = out[cost.type] + (tonumber(cost.amount) or 0) end
	end
	return out
end

local function can_spend(wallet, cost, reserve, allow_reserve)
    -- HOTFIX124: no old "priority" bypass for weapon consecration or Mastery.
    return Reserve124.can_spend(wallet, cost)
end

local function rarity_step_cost(item)
	local recipes = CraftingSettings and CraftingSettings.recipes
	local recipe = recipes and recipes.upgrade_item
	if not recipe or type(recipe.is_valid_item) ~= "function" or type(recipe.get_costs) ~= "function" then return nil end
	local ok_valid, valid = pcall(recipe.is_valid_item, item)
	if not ok_valid or valid ~= true then return nil end
	local ok, costs = pcall(recipe.get_costs, { item=item })
	return ok and type(costs)=="table" and costs or nil
end

local function upgrade_rarity_once(mod, token, curio_store, gear_id, allow_reserve)
	if not context_is_current(mod, token) then return Promise.resolved(false, "cancelled") end
	return fetch_all_profiles():next(function(result)
		local inventory = build_inventory(curio_store, result, current_character_id())
		local entry = inventory.by_id[tostring(gear_id)]
		if not entry or entry.rarity >= GODROLL_MAX_RARITY then return false, "done" end
		local costs = rarity_step_cost(entry.item)
		if not costs then return false, "recipe_unavailable" end
		return combined_wallets():next(function(wallet)
			if not context_is_current(mod, token) then return false, "cancelled" end
			if not can_spend(wallet, normalized_costs(costs), nil, allow_reserve) then return false, "funds" end
			local crafting = Managers and Managers.data_service and Managers.data_service.crafting
			if not crafting or type(crafting.upgrade_weapon_rarity) ~= "function" then return false, "api" end
			local before = entry.rarity
			return call_method(crafting, crafting.upgrade_weapon_rarity, entry.gear_id, costs):next(function()
				refresh_after_mutation()
				return fetch_all_profiles():next(function(fresh)
					local updated = build_inventory(curio_store, fresh, current_character_id()).by_id[tostring(gear_id)]
					return updated and updated.rarity > before or false, updated and "upgraded" or "missing"
				end)
			end)
		end)
	end):catch(function(error_value)
		log_info(mod, "Rarity upgrade paused safely: " .. tostring(error_value))
		return false, "error"
	end)
end

local function upgrade_equipped_godrolls(mod, token, curio_store, replacement_exceptions)
	local sequence = Promise.resolved(0)
	for _, slot in ipairs({"slot_primary","slot_secondary"}) do
		sequence = sequence:next(function(total)
			local function step(count)
				if count >= 4 or not context_is_current(mod, token) then return Promise.resolved(total) end
				return fetch_all_profiles():next(function(result)
					local inventory = build_inventory(curio_store, result, current_character_id())
					local persistent_priority = prune_replacement_priority(mod, inventory)
					local id = profile_slot_gear_id(inventory.profile, slot)
					local entry = id and inventory.by_id[tostring(id)] or nil
					if not entry or not entry.is_godroll then return total end
					if entry.rarity >= GODROLL_MAX_RARITY then
						set_replacement_priority(mod, entry.gear_id, false)
						return total
					end
					local allow_reserve = replacement_exceptions[entry.gear_id] == true or persistent_priority[entry.gear_id] == true
					return upgrade_rarity_once(mod, token, curio_store, entry.gear_id, allow_reserve):next(function(changed, reason)
						if not changed then
							if reason == "funds" then log_diagnostic(mod, string.format("Equipped GodRoll %s is waiting quietly for materials.", entry.gear_id)) end
							return total
						end
						return step(count+1):next(function(value) return value + 1 end)
					end)
				end)
			end
			return step(0)
		end)
	end
	return sequence
end

local function mastery_summary(data)
	return type(data)=="table" and { level=tonumber(data.mastery_level), claimed=tonumber(data.claimed_level), current_xp=tonumber(data.current_xp), raw=data } or nil
end

local function mastery_maxed(data)
	local summary = mastery_summary(data)
	if not summary or not summary.level then return false end
	local max_level = 20
	if type(Mastery.get_mastery_max_level) == "function" then
		local ok, value = pcall(Mastery.get_mastery_max_level, data)
		if ok and tonumber(value) then max_level = tonumber(value) end
	end
	return summary.level >= max_level
end


local function claim_mastery_if_needed(service,mastery_data)
    if type(mastery_data)~="table" or not service or type(service.claim_levels_by_new_exp)~="function" then return rejected("MASTERY_CLAIM_CONTEXT_UNKNOWN63") end
    local result=callback("claim_earned63",service,mastery_data)
    if not compatible_promise(result) then return rejected("MASTERY_CLAIM_OWNER_UNAVAILABLE63") end
    return result
end

function Lifecycle.strict_mastery_read64(service,pattern)
    local guard=callback('mutation_guard63')
    if not guard or type(guard.read_claim63)~='function' then return rejected('STRICT_MASTERY_READ_UNAVAILABLE64') end
    return guard.read_claim63(service,pattern)
end

-- Shared account wave read; menu ownership scopes writes, not account evidence.
function Lifecycle.progression_state61(mod,token,curio_store,proof119,pair)
    local scope=Lifecycle.menu56
    local services=Managers and Managers.data_service or {}
    local owner=current_character_id()
    if not owner or not context_is_current(mod,token) or not services.profiles or not services.mastery then return Promise.resolved(nil) end
    local profiles_service,mastery_service,gear_service=services.profiles,services.mastery,services.gear
    local backend=Managers and Managers.backend
    local account=Lifecycle.mark_account36()
    if not backend or not gear_service or not account or account=='default' or account=='' then return Promise.resolved(nil) end
    invalidate_gear_cache()
    local serial=mod.background_gear_serial75()
    local generation=mod.penance_inventory_generation67()
    local progression_tracks101
    local version_ok,master_version=pcall(MasterItems.get_cached_version)
    if not version_ok or master_version==nil or serial==nil or generation==nil then return Promise.resolved(nil) end
    local function current()
        return Managers and Managers.backend==backend and Managers.data_service==services
            and profiles_service==services.profiles and mastery_service==services.mastery
            and gear_service==services.gear and Lifecycle.mark_account36()==account
            and context_is_current(mod,token) and owner==current_character_id()
            and mod.background_gear_serial75()==serial and mod.penance_inventory_generation67()==generation
            and MasterItems.get_cached_version()==master_version
            and (not progression_tracks101 or mod.progression_mastery_current101(progression_tracks101))
    end
    if not current() then return Promise.resolved(nil) end
    local read=call_method(profiles_service,profiles_service.fetch_all_profiles)
    if scope then read=scope.read88(read,"progression_roster") end
    return read:next(function(profiles)
        if not current() or scope and not scope.valid() then return nil end
        if proof119 and not mod.projection_current119(proof119,profiles.gear,profiles.profiles) then
            return {reason='COMPOSITE_SNAPSHOT_CHANGED119'}
        end
        local state=Lifecycle.weapon107.mastery_snapshot(curio_store,profiles,build_inventory,pending_weapon_targets,mod,proof119)
        local Global=Lifecycle.global_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146');Lifecycle.global_rules74=Global
        local mastery_read=mod.progression_mastery_tracks68(pair and {[pair.pattern]=true} or Global.required_families96(state))
        if scope then mastery_read=scope.read88(mastery_read,"progression_tracks") end
        return mastery_read:next(function(tracks)
            progression_tracks101=tracks
            if not current() then return nil end
            local plan,why=Global.plan(tracks,nil,nil,state,owner,pair,type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil)
            if not plan then return {reason=why,state=state} end
            return {state=state,tracks=tracks,plan=plan,global=Global,current=current}
        end)
    end):catch(function()return nil end)
end
function Lifecycle.owner_wallet61(owner)
    local scope=Lifecycle.menu56
    local ds=Managers and Managers.data_service
    local store=ds and ds.store
    local backend=Managers and Managers.backend
    local wallet=backend and backend.interfaces and backend.interfaces.wallet
    local account_id=Lifecycle.mark_account36()
    local function current()
        return account_id~=nil and (not scope or scope.valid()) and Lifecycle.mark_account36()==account_id and Managers.backend==backend
            and Managers.data_service==ds and ds.store==store and backend.interfaces.wallet==wallet
    end
    if not store or not wallet or type(wallet.character_wallets)~='function' or type(store.account_wallets)~='function'
        or type(owner)~='string' or owner=='' or not current() then return Promise.resolved(nil) end
    if type(store.invalidate_wallets_cache)=='function' then store:invalidate_wallets_cache() end
    local read=call_method(store,store.account_wallets,true)
    if scope then read=scope.read88(read,"account_wallet") end
    return read:next(function(account)
        if not current() then return nil end
        local character_read=call_method(wallet,wallet.character_wallets,owner)
        if scope then character_read=scope.read88(character_read,"owner_wallet") end
        return character_read:next(function(character)
            if not current() then return nil end
            local out=Reserve124.owner_wallet_rows71(account,character,owner)
            if not out or out.credits==nil or out.plasteel==nil or out.diamantine==nil then return nil end
            return out
        end)
    end):catch(function()return nil end)
end
-- Read owner balances through the existing explicit native wallet port.
-- An unavailable owner does not erase the qualified wallets of other owners.
function Lifecycle.owner_wallets62(state)
    local scope=Lifecycle.menu56
    local wallets,owners={},{}
    for id in pairs(state and state.enabled_owners60 or {}) do owners[#owners+1]=id end
    table.sort(owners)
    local chain=Promise.resolved(true)
    for _,id in ipairs(owners) do
        chain=chain:next(function()
            if scope and not scope.valid() then return rejected("MENU56_WALLET_CONTEXT_CHANGED88") end
            return Lifecycle.owner_wallet61(id):next(function(wallet)
                wallets[id]=wallet or false
                return true
            end)
        end)
    end
    return chain:next(function()return wallets end)
end
-- Only the existing BetterInventory per-gear customization store is owned
-- here. Preserve exact supported records; do not overwrite a different
-- customization already attached to the preferred keeper.
function Lifecycle.customization64(mod,owner,old,new)
    local records=mod:get('custom_item_name_and_colors')
    if records==nil then return true,nil end
    if type(records)~='table' then return false,'CUSTOMIZATION_SCHEMA_UNKNOWN' end
    local record=records[old]
    if record==nil then return true,nil end
    if type(record)~='table' or record.character_id and record.character_id~=owner then return false,'CUSTOMIZATION_OWNER_UNKNOWN64' end
    local store=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_item_customization_store')
    local copy=table.clone(record)
    local normalized,changed=store.sanitize_record(copy)
    if not normalized or changed or not table.equals(record,normalized) then return false,'CUSTOMIZATION_SCHEMA_UNKNOWN64' end
    local allowed={name=true,name_target=true,name_color=true,background_color=true,background_preserve_shading=true,character_id=true}
    for key in pairs(record) do if not allowed[key] then return false,'CUSTOMIZATION_FIELD_UNKNOWN64' end end
    for _,field in ipairs({'name_color','background_color'}) do
        local color=record[field]
        if color and (type(color)~='table' or #color~=4) then return false,'CUSTOMIZATION_COLOR_UNKNOWN64' end
        if color then for k,v in pairs(color) do
            if type(k)~='number' or k<1 or k>4 or k~=math.floor(k) or type(v)~='number' or v~=math.floor(v) or v<0 or v>255 then
                return false,'CUSTOMIZATION_COLOR_UNKNOWN64'
            end
        end end
    end
    if new and records[new]~=nil and not table.equals(records[new],record) then return false,'CUSTOMIZATION_TARGET_CONFLICT64' end
    return true,table.clone(record)
end
function Lifecycle.minimum_quote61(mod,e,row,rules,xp,weapon_costs,keeper)
    local entry=e and e.native_item61
    if not entry or not e.presets_verified or not e.favorite_verified or not e.verdict_verified
        or not e.item or not e.template then return nil,'OWNED_EVIDENCE_UNKNOWN62' end
    if e.locked or Lifecycle.cleanup_safety28.protected_item37(e.item) then return nil,'INELIGIBLE' end
    if e.pending_replacement then return nil,'PENDING_REPLACEMENT62' end
    local custom_ok,custom=Lifecycle.customization64(mod,e.character_id,e.gear_id,keeper and keeper.gear_id)
    if not custom_ok then return nil,custom end
    local pending=Lifecycle.cleanup_safety28.h40_pending_reason34(mod,e.character_id,e.gear_id)
        or Lifecycle.cleanup_safety28.mark_pending_reason36(mod,e.character_id,e.gear_id)
    if pending then return nil,pending end
    local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123');Lifecycle.economy_rules74=Economy
    local minimum=rules and rules.min_rarity
    if not minimum or minimum<1 or minimum>5 or e.rarity<1 or e.rarity>5 then return nil,'NATIVE_MINIMUM_UNKNOWN' end
    local actual=Lifecycle.estimated_mastery_sacrifice_xp(entry)
    if not actual or actual<=0 or (xp and math.abs(actual-xp)>0.001) then return nil,'NATIVE_XP_UNVERIFIED' end
    if e.rarity<minimum and not tonumber(e.item.baseItemLevel) then return nil,'NATIVE_BASE_LEVEL_UNKNOWN' end
    local cost,why=Economy.rarity_path_cost(weapon_costs,e.rarity,minimum,tonumber(e.item.baseItemLevel))
    if not cost then return nil,why end
    -- Native pre-sale proceeds are not quoted. This is cash/preparation cost,
    -- not a fabricated net cost. A zero preparation cost is genuinely zero.
    return {cost=cost,expected_xp=actual,net_cost_known61=false,minimum61=minimum,policy61=row.policy}
end
function Lifecycle.qualified_marks61(mod,curio_store,plan,state,tracks)
    local targets,owners,jobs,mark_catalog={}, {}, {}, {}
    for _,row in ipairs(plan.candidates) do targets[row.pattern]=true end
    for _,e in ipairs(state.all or {}) do
        local entry=e.native_item61
        local pattern=entry and entry.parent_pattern or e.item and e.item.parent_pattern
        if targets[pattern] and (not entry or not entry.family or not e.presets_verified or not e.favorite_verified) then
            jobs._coverage_unknown69=true
        elseif targets[pattern] then
            local owner=owners[e.character_id] or {by_family={},refs={},favorites={}}
            owners[e.character_id]=owner;owner.profile=e.profile
            local family=owner.by_family[entry.family] or {};owner.by_family[entry.family]=family;family[#family+1]=entry
            if e.saved_loadout then owner.refs[e.gear_id]=true end
            if e.favorite then owner.favorites[e.gear_id]=true end
        end
    end
    for owner,inventory in pairs(owners) do
        for family,entries in pairs(inventory.by_family) do
            local pattern=entries[1].parent_pattern
            local marks=mark_catalog[pattern]
            if marks==nil then
                marks=Lifecycle.qualified_native_marks(tracks[pattern],pattern) or false
                mark_catalog[pattern]=marks
            end
            if marks==false then
                jobs._coverage_unknown69=true
            elseif next(marks) then
                local assignment,_,cost,steps,gap=Lifecycle.plan_owned_family52(curio_store,inventory,family,marks,inventory.refs,inventory.favorites,mod,owner)
                if not assignment or gap then jobs._coverage_unknown69=true end
                if assignment and steps and steps[1] then
                    local first=steps[1]
                    local retained,coverage={},0
                    for _,entry in pairs(assignment) do retained[entry.gear_id]=true;coverage=coverage+1 end
                    local released={}
                    -- Only release actually excluded target copies. Other
                    -- assigned gear and the next dependency stay protected.
                    for _,candidate in ipairs(entries) do
                        if candidate.weapon_template==first.mk and not retained[candidate.gear_id] then
                            released[#released+1]=candidate.gear_id
                        end
                    end
                    jobs[first.entry.gear_id]={template=first.mk,family=family,completion65=cost,
                        coverage65=coverage,released65=released,dependent_steps69=#steps}
                end
            end
        end
    end
    state.mark_catalog72=mark_catalog
    return jobs
end

function Lifecycle.linked_frontier_identity81(mod,state,c,curio_store,family_rows,marks,row,rules,weapon_costs,save_id,rotation,tick)
    if type(rotation)~="number" or rotation<=0 or type(weapon_costs)~="table"
        or type(curio_store.linked_planning_identity)~="function" then return end
    local managers=Managers
    local backend=managers and managers.backend
    local services=managers and managers.data_service
    local save=managers and managers.save
    local checker=get_mod("god_stat_checker")
    if not backend or not services or not services.gear or not services.profiles or not services.mastery
        or not services.crafting or not save or not checker or type(checker.settings)~="table"
        or type(checker.get_verdict_for_archetype)~="function" then return end
    local _,account=Lifecycle.native85.account_scope85()
    local operative=current_character_id()
    local definitions,master_version=MasterItems.get_cached(),MasterItems.get_cached_version()
    local generation,mutation=mod.penance_inventory_generation67(),mod.background_gear_mutation75()
    if type(account)~="string" or account=="" or account=="default" or not operative
        or type(definitions)~="table" or master_version==nil or generation==nil or mutation==nil
        or Lifecycle.mark_account36()~=tostring(save_id) then return end
    local pricing=backend.interfaces and backend.interfaces.crafting
    local native_costs=pricing and type(pricing.crafting_costs)=="function" and pricing:crafting_costs()
    local live_costs=type(native_costs)=="table" and native_costs.weapon
    local rarity_recipe=CraftingSettings.recipes and CraftingSettings.recipes.upgrade_item
    if type(live_costs)~="table" or not rarity_recipe or type(rarity_recipe.get_costs)~="function" then return end
    local function cost_inputs(costs)
        return {addExpertise=costs.addExpertise,rarityUpgrade=costs.rarityUpgrade,
            baseItemLevelSpan=costs.baseItemLevelSpan,costScalingSpan=costs.costScalingSpan}
    end
    local crafting_evidence=cost_inputs(weapon_costs)
    if live_costs~=weapon_costs and not table.equals(crafting_evidence,cost_inputs(live_costs)) then return end
    local safety=Lifecycle.cleanup_safety28
    local owner=tostring(c.character_id)
    local reservations=safety.pending_gear(owner)
    local links=safety.progression_links61(mod)
    local customization=mod:get("custom_item_name_and_colors")
    if not reservations or not links or type(state.progression_links61)~="table"
        or customization~=nil and type(customization)~="table" then return end
    for _,link in pairs(links) do
        if link.linked72 and link.owner==owner and link.pattern==row.pattern then return end
    end
    local rows={}
    for _,e in ipairs(family_rows) do
        tick()
        local item,entry,id=e.item,e.native_item61,e.gear_id
        local raw=rawget(item,"__gear")
        if type(id)~="string" or rows[id] or type(raw)~="table" or rawget(item,"__gear_id")~=id
            or rawget(item,"__temp_overrides")~=nil then return end
        local intent,known=safety.mk_intent36(mod,id)
        if not known then return end
        rows[id]={gear=raw,archetype=entry.archetype,power=e.power,rarity=e.rarity,template=e.template,
            strict=e.strict_godroll,alternate=e.alternative_godroll,ordinary=e.ordinary60,
            donor=e.donor,projected=e.projected_godroll,replacing=e.pending_replacement,
            verdict=entry.verdict.status,rank=entry.verdict.matched_index,
            saved=e.saved_loadout,favorite=e.favorite,locked=e.locked,
            reserved=reservations[id],intent=intent,mark_hold=safety.mark_pending_reason36(mod,owner,id),
            crafting_hold=safety.h40_pending_reason34(mod,owner,id),
            role=safety.progression_role71(links,owner,id),snapshot_role=safety.progression_role71(state.progression_links61,owner,id),
            customization=customization and customization[id]}
    end
    local key=curio_store.linked_planning_identity(c,{
        account=account,operative=operative,menu=Lifecycle.menu56~=nil,save=save_id,
        mutation=mutation,generation=generation,master=master_version,rotation=rotation,
        candidate_target=c.replacement_target_template,candidate_keeper=c.replacement_target_gear_id,
        reason=c.acquisition_reason,source_strict=c.source_strict37,marks=marks,items=rows,
        wave=row.stage,pattern=row.pattern,xp=row.missing_xp,policy=row.policy,reserve=Reserve124.version,
        rules=rules,crafting=crafting_evidence,
        material_priority=mod:get("bi_material_priority46"),grader_settings=checker.settings,
    })
    if not key then return end
    return key,{backend,services.gear,services.profiles,services.mastery,services.crafting,save,definitions,
        checker,checker.get_verdict_for_archetype,pricing,rarity_recipe.get_costs,generation=generation,mutation=mutation}
end

function Lifecycle.linked_frontier81(key, scope, rotation, candidate, performance)
    local cache=Lifecycle.linked_frontiers81 or {}
    Lifecycle.linked_frontiers81=cache
    for i=#cache,1,-1 do
        local record=cache[i]
        if record.rotation~=rotation or record.scope[1]~=scope[1] or record.scope[7]~=scope[7]
            or record.scope.generation~=scope.generation or record.scope.mutation~=scope.mutation then
            table.remove(cache,i)
            if performance then performance.linked_frontier_invalidate81=(performance.linked_frontier_invalidate81 or 0)+1 end
        elseif record.owner==candidate.character_id and record.offer==candidate.offer_id and record.store==candidate.store_kind
            and record.catalogue==candidate.store_catalogue and record.target==candidate.replacement_target_template then
            table.remove(cache,i)
            local same=record.key==key
            for index,identity in ipairs(scope) do if record.scope[index]~=identity then same=false;break end end
            if same then
                cache[#cache+1]=record
                return record
            end
            if performance then performance.linked_frontier_invalidate81=(performance.linked_frontier_invalidate81 or 0)+1 end
            break
        end
    end
    if #cache>=4 then
        -- Completed alternatives can be recomputed. Keep an interrupted
        -- search through a long storefront prefix on the next job.
        local completed
        for i,record in ipairs(cache) do
            if record.index>#record.frontier then completed=i;break end
        end
        if not completed then return end
        table.remove(cache,completed)
    end
    local record={key=key,scope=setmetatable(scope,{__mode="v"}),frontier={},seen={},explored={},index=1,
        rotation=rotation,owner=candidate.character_id,offer=candidate.offer_id,store=candidate.store_kind,
        catalogue=candidate.store_catalogue,target=candidate.replacement_target_template}
    cache[#cache+1]=record
    if performance then performance.linked_frontier_build81=(performance.linked_frontier_build81 or 0)+1 end
    return record
end
-- Existing GodRoll family planner has already proved a missing or improved
-- target. This phase binds that target to a specific useful retired weapon;
-- it cannot authorize a redundant duplicate or bypass native mark eligibility.
-- Plan only a linked continuation of an already authorized acquisition. The
-- existing family optimizer allocates real owned gear with the offer's target
-- reserved. A linear keeper-safe continuation is supported; unrelated free
-- work, cycles, and missing evidence never become retirement permission.
function Lifecycle.linked_options72(mod,state,c,curio_store,marks,row,rules,weapon_costs,exact_keeper,save_id,tick78,expected78,rotation81)
    local out={}
    local target=c.replacement_target_template or c.weapon_template
    local owner=tostring(c.character_id or '')
    local pattern=c.store_item.parent_pattern
    local missing=c.acquisition_reason=='missing_mk'
    if (missing and exact_keeper) or (not missing and (c.acquisition_reason~='smart_replacement' or not exact_keeper)) then return out,'LINKED_NOT_REQUIRED72' end
    if not curio_store or type(marks)~='table' or type(c.source_strict37)~='boolean' then return out,'LINKED_NATIVE_MARKS_UNKNOWN72' end
    local selected,required_edges
    if expected78 then
        selected=expected78.progression_link72
        if not Lifecycle.cleanup_safety28.linked_plan_valid72(selected,expected78.progression_old61,expected78.progression_template61)
            or selected.acquire_template~=target or selected.family~=c.weapon_family or (selected.missing78==true)~=missing then
            return out,'LINKED_ROUTE_IDENTITY_UNKNOWN72'
        end
        required_edges={}
        for _,step in ipairs(selected.steps) do required_edges[step.id]=step.target end
    end
    local prospective=c.weapon_template~=target
    local acquired_master=c.offer and c.offer.description and c.offer.description.id
    if type(acquired_master)~='string' or (c.store_item.name or c.store_item.id)~=acquired_master then return out,'LINKED_OFFER_MASTER_UNKNOWN72' end
    local target_master=prospective and marks[target] or acquired_master
    if type(target_master)~='string' then return out,'LINKED_ACQUISITION_PROJECTION_UNKNOWN77' end
    local inv={all={},by_id={},by_family={},profile=exact_keeper and exact_keeper.profile,complete80=state.scan_complete60==true}
    local fallback_rows,fallback_ids={},{}
    local refs,favs={},{}
    local entries,counts,family_rows={},{},{}
    for _,e in ipairs(state.all or {}) do
        if e.character_id==owner and e.item.parent_pattern==pattern then
            local owned=e.native_item61
            if not owned or not e.presets_verified or not e.favorite_verified or not e.verdict_verified
                or owned.family~=c.weapon_family or e.pending_replacement then return out,'LINKED_OWNER_EVIDENCE_UNKNOWN72' end
            if profile_character_id(e.profile)~=owner or (inv.profile and inv.profile~=e.profile and not table.equals(inv.profile,e.profile)) then return out,'LINKED_OWNER_PROFILE_CHANGED78' end
            inv.profile=inv.profile or e.profile
            if inv.by_id[e.gear_id] or owned.gear_id~=e.gear_id or owned.weapon_template~=e.template then return out,'LINKED_OWNER_EVIDENCE_UNKNOWN72' end
            entries[#entries+1]=owned;inv.all[#inv.all+1]=owned;inv.by_id[e.gear_id]=owned
            family_rows[#family_rows+1]=e
            if e.template==target then fallback_rows[#fallback_rows+1]=owned;fallback_ids[owned.gear_id]=true end
            if e.saved_loadout then refs[e.gear_id]=true end
            if e.favorite then favs[e.gear_id]=true end
            if e.strict_godroll then counts[e.template]=(counts[e.template] or 0)+1 end
        end
    end
    inv.by_family[c.weapon_family]=entries
    if #entries>24 then return out,'LINKED_ASSIGNMENT_BOUND72' end
    if missing then
        if counts[target] then return out,'LINKED_MISSING_ALREADY_COVERED78' end
        if #fallback_rows==0 then
            -- A verified absent Mk can be bought for collection coverage.
            -- It creates no pre-existing physical source for a linked XP route.
            return out,state.scan_complete60==true and 'LINKED_NOT_REQUIRED72' or 'LINKED_OWNER_EVIDENCE_UNKNOWN72'
        end
        for _,fallback in ipairs(fallback_rows) do
            if not fallback.verdict or fallback.verdict.status~='not_god' then return out,'LINKED_MISSING_VARIANT_UNPROVEN78' end
        end
        if #fallback_rows>1 and not inv.complete80 then return out,'LINKED_OWNER_EVIDENCE_UNKNOWN72' end
        -- Keep the native free assignment owner authoritative. A qualified
        -- owned-only step, or unknown owned coverage, cannot be bypassed by BUY.
        local owned,reason,_,free,gap=Lifecycle.plan_owned_family52(curio_store,inv,c.weapon_family,marks,refs,favs,mod,owner)
        if not owned or gap or not free then return out,gap or reason or 'LINKED_FREE_ASSIGNMENT_UNKNOWN78' end
        if free[1] then return out,'LINKED_FREE_ASSIGNMENT_FIRST78' end
    elseif not counts[target] then return out,'LINKED_SOURCE_COVERAGE_UNKNOWN77' end
    local witness80
    if missing and #fallback_rows>1 then
        witness80=Lifecycle.fallback_witness80(inv,c.weapon_family,target,owner,pattern)
        if not witness80 or #witness80~=#fallback_rows then return out,'LINKED_FALLBACK_WITNESS_UNKNOWN80' end
        -- All listed witnesses stay reserved until this receipt settles. An
        -- already reserved witness cannot be taken from another owner.
        local safety=Lifecycle.cleanup_safety28
        local reserved,links=safety.pending_gear(owner),safety.progression_links61(mod)
        if not reserved or not links then return out,'LINKED_FALLBACK_RESERVATIONS_UNKNOWN80' end
        for _,w in ipairs(witness80) do
            if reserved[w.id] or safety.progression_role71(links,owner,w.id)~='UNBOUND'
                or safety.mark_pending_reason36(mod,owner,w.id) or safety.h40_pending_reason34(mod,owner,w.id) then
                return out,'LINKED_FALLBACK_WITNESS_RESERVED80'
            end
        end
    end
    if selected and not table.equals(selected.fallbacks80 or {},witness80 or {}) then return out,'LINKED_FALLBACK_WITNESS_CHANGED80' end
    if not inv.profile or not strict_godroll_for_template(curio_store,c.store_item,inv.profile,target)
        or prospective and c.source_strict37 and not counts[c.weapon_template] then return out,'LINKED_ACQUISITION_PROJECTION_UNKNOWN77' end
    local coverage={};for mk in pairs(counts) do coverage[#coverage+1]=mk end
    if missing then coverage[#coverage+1]=target end
    table.sort(coverage)
    local unknown
    local function collect(plan,jobs)
        if not plan or not jobs or #jobs==0 or #jobs>4 then return end
        local retained,moved,steps,live_counts={},{},{},{}
        for mk,n in pairs(counts) do live_counts[mk]=n end
        live_counts[target]=(live_counts[target] or 0)+1
        for _,entry in pairs(plan) do retained[entry.gear_id]=true end
        local dependent=false
        -- Each physical source is independent; every intermediate must retain
        -- its original strict coverage. At least one edge needs the acquired
        -- target's spare coverage, rather than selling an unrelated free route.
        for i,job in ipairs(jobs) do
            local e=job.entry
            local source=e.weapon_template
            local bridge=missing and i==1 and fallback_ids[e.gear_id] and source==target and e.verdict.status=='not_god'
            if moved[e.gear_id] or (live_counts[source] or 0)<(bridge and 1 or 2)
                or (not bridge and (e.verdict.status~='god' or tonumber(e.verdict.matched_index)~=1)) then return end
            if missing and (i==1 and not bridge or i>1 and counts[source]~=1) then return end
            if bridge or source==target and live_counts[source]==2 and counts[source]==1 then dependent=true end
            local prior,known=Lifecycle.cleanup_safety28.mk_intent36(mod,e.gear_id)
            if not known or prior and prior.target==job.mk then unknown='LINKED_MARK_HISTORY_HOLD72';return end
            local master=e.item.name or e.item.id
            if type(master)~='string' or type(marks[job.mk])~='string' then unknown='LINKED_MASTER_IDENTITY_UNKNOWN72';return end
            steps[i]={id=e.gear_id,source=source,target=job.mk,source_master=master,target_master=marks[job.mk],power=e.item_level,rarity=e.rarity}
            if bridge then steps[i].source_non_strict78=true end
            moved[e.gear_id]=true
            if not bridge then live_counts[source]=live_counts[source]-1 end
            live_counts[job.mk]=(live_counts[job.mk] or 0)+1
        end
        if not dependent then return end
        for _,step in ipairs(steps) do
            local source=step.target
            local final=inv.by_id[step.id]
            local projected=curio_store.godroll_projected_item36(final.item,source)
            if not projected or not strict_godroll_for_template(curio_store,projected,inv.profile,source) then unknown='LINKED_FINAL_PROJECTION_UNKNOWN72';return end
            local group={{gear_id=final.gear_id,item=projected,weapon_template=source,character_id=owner,archetype=final.archetype}}
            for _,e in ipairs(entries) do
                if not moved[e.gear_id] and e.weapon_template==source and e.verdict.status=='god' and tonumber(e.verdict.matched_index)==1 then group[#group+1]=e end
            end
            local canonical=ReplacementPolicy.canonical43(group,refs)
            if canonical and canonical.gear_id==final.gear_id then
                for _,e in ipairs(family_rows) do
                    if e.template==source and not retained[e.gear_id]
                        and not moved[e.gear_id] and not e.donor and not e.projected_godroll and (e.ordinary60 or e.strict_godroll or e.alternative_godroll)
                        and e.power<final.item_level and (not expected78 or e.gear_id==expected78.progression_old61)
                        and Lifecycle.cleanup_safety28.progression_role71(state.progression_links61,owner,e.gear_id)=='UNBOUND' then
                        local q,hold=Lifecycle.minimum_quote61(mod,e,row,rules,nil,weapon_costs,final)
                        if q and not ((e.strict_godroll or e.alternative_godroll) and e.power>=500 and q.expected_xp>row.missing_xp) then
                            local route={route77=true,family=c.weapon_family,acquire_template=target,acquire_master=target_master,
                                acquire_power=c.item_level,acquire_rarity=c.rarity,old_master=e.item.name or e.item.id,old_power=e.power,old_rarity=e.rarity,
                                keeper=final.gear_id,steps=steps,coverage=coverage}
                            if missing then route.missing78=true;route.fallbacks80=witness80 end
                            if prospective then
                                route.source_template77=c.weapon_template;route.source_master77=acquired_master;route.source_strict77=c.source_strict37
                            end
                            if Lifecycle.cleanup_safety28.linked_plan_valid72(route,e.gear_id,source) then
                                local duplicate=false
                                for _,existing in ipairs(out) do
                                    if existing.scope.progression_old61==e.gear_id and table.equals(existing.scope.progression_link72,route) then duplicate=true;break end
                                end
                                if not duplicate and (not expected78 or table.equals(route,expected78.progression_link72)) then
                                    out[#out+1]={scope={progression_old61=e.gear_id,progression_pattern61=pattern,
                                        progression_template61=source,progression_save61=tostring(save_id),progression_link72=route},quote=q,row=row}
                                    if expected78 then return true end
                                end
                            else unknown='LINKED_ROUTE_IDENTITY_UNKNOWN72' end
                        elseif hold and hold~='INELIGIBLE' then unknown=hold end
                    end
                end
            end
        end
    end
    -- Each forced bridge destination is a genuine existing assign46 graph
    -- restriction, not a synthetic item or a second assignment engine.
    -- Keep a bounded exclusion frontier in this optional processing job.
    local function planning_identity()
        return Lifecycle.linked_frontier_identity81(mod,state,c,curio_store,family_rows,marks,row,rules,weapon_costs,save_id,rotation81,tick78)
    end
    local key,scope
    if not expected78 and tick78 and rotation81 then key,scope=planning_identity() end
    local performance=mod._bi_performance74
    local memo=key and Lifecycle.linked_frontier81(key,scope,rotation81,c,performance)
    local search=memo or {frontier={},seen={},explored={},index=1}
    local frontier,seen=search.frontier,search.seen
    local function enqueue(forced,fallback,excluded,keys)
        local node_key=tostring(forced or '')..'|'..tostring(fallback or '')..'|'..table.concat(keys,'|')
        if seen[node_key] then return end
        if #frontier>=24 then search.bound='LINKED_ALTERNATE_FRONTIER_BOUND79';return end
        seen[node_key]=true
        frontier[#frontier+1]={forced=forced,fallback=fallback,excluded=excluded,keys=keys}
    end
    if #frontier==0 then
        if not missing then enqueue(nil,nil,{}, {})
        elseif selected then
            local first=selected.steps[1]
            if not marks[first.target] or not fallback_ids[first.id] then return out,'LINKED_BRIDGE_TARGET_UNKNOWN78' end
            enqueue(first.target,first.id,{}, {})
        else
            local destinations={}
            for mk in pairs(marks) do if mk~=target then destinations[#destinations+1]=mk end end
            if #destinations>4 then return out,'LINKED_ASSIGNMENT_BOUND72' end
            table.sort(destinations)
            table.sort(fallback_rows,function(a,b)return a.gear_id<b.gear_id end)
            local reserved=Lifecycle.cleanup_safety28.pending_gear(owner)
            if not reserved then return out,'LINKED_FALLBACK_RESERVATIONS_UNKNOWN80' end
            for _,fallback in ipairs(fallback_rows) do
                if not fallback.locked and not fallback.item.locked and not fallback.item.is_locked and not refs[fallback.gear_id]
                    and not reserved[fallback.gear_id] then
                    for _,mk in ipairs(destinations) do
                        -- Do not allocate unadmitted nodes or rebuild seeds on
                        -- a qualified resumed search. Preserve the explicit bound.
                        if #frontier>=24 then search.bound='LINKED_ALTERNATE_FRONTIER_BOUND79';break end
                        enqueue(mk,fallback.gear_id,{}, {})
                    end
                end
            end
        end
    end
    local replay=1
    -- Keep only physical IDs and marks between jobs. Re-read each replayed
    -- assignment through the current inventory and price/protection checks.
    while replay<=#search.explored or search.index<=#frontier do
        if tick78 then tick78() end
        local assignment,why,_,ordered,gap,node
        local saved=search.explored[replay]
        if saved then
            if performance then performance.linked_frontier_reused_nodes=(performance.linked_frontier_reused_nodes or 0)+1 end
            why,gap=saved.why,saved.gap
            if saved.assigned then
                assignment,ordered={},{}
                for mk,id in pairs(saved.assigned) do assignment[mk]=inv.by_id[id] end
                for i,move in ipairs(saved.moves) do ordered[i]={mk=move.mk,entry=inv.by_id[move.id]} end
            end
        else
            node=frontier[search.index]
            assignment,why,_,ordered,gap=Lifecycle.plan_owned_family52(curio_store,inv,c.weapon_family,marks,refs,favs,mod,owner,target,node.excluded,missing,node.forced,node.fallback)
        end
        if assignment and ordered then
            if collect(assignment,ordered) and expected78 then return out,'LINKED_OPTIONS_QUALIFIED78' end
            if gap then unknown=unknown or gap end
        elseif why~='SOURCE_COVERAGE_NOT_PRESERVED' then
            -- A failed ordered continuation is not evidence that no other
            -- branch of the bounded assignment graph can work.
            unknown=unknown or why or 'LINKED_ALTERNATIVE_UNPROVEN77'
        end
        if node then
            if assignment and ordered then
                local edges={}
                for mk,e in pairs(assignment) do
                    if not required_edges or required_edges[e.gear_id]~=mk then edges[#edges+1]={mk=mk,id=e.gear_id} end
                end
                table.sort(edges,function(a,b)return a.mk<b.mk end)
                for _,edge in ipairs(edges) do
                    if not (missing and edge.mk==node.forced) and #node.keys<4 then
                        local excluded={}
                        for id,targets in pairs(node.excluded) do excluded[id]=table.clone(targets) end
                        local by_id=excluded[edge.id] or {};excluded[edge.id]=by_id
                        if not by_id[edge.mk] then
                            by_id[edge.mk]=true
                            local keys={};for i,k in ipairs(node.keys) do keys[i]=k end
                            keys[#keys+1]=edge.id..'='..edge.mk;table.sort(keys)
                            enqueue(node.forced,node.fallback,excluded,keys)
                        end
                    elseif not (missing and edge.mk==node.forced) then
                        search.bound=search.bound or 'LINKED_ALTERNATE_EXCLUSION_BOUND79'
                    end
                end
            end
            if memo then
                local result={why=why,gap=gap}
                if assignment and ordered then
                    result.assigned={};for mk,e in pairs(assignment) do result.assigned[mk]=e.gear_id end
                    result.moves={};for i,job in ipairs(ordered) do result.moves[i]={id=job.entry.gear_id,mk=job.mk} end
                end
                search.explored[#search.explored+1]=result
            end
            frontier[search.index]=false
            search.index=search.index+1
        end
        replay=replay+1
    end
    if memo then
        local current_key,current_scope=planning_identity()
        local same=current_key==key and current_scope~=nil
        if same then for index,identity in ipairs(current_scope) do if memo.scope[index]~=identity then same=false;break end end end
        if not same then
            for i,record in ipairs(Lifecycle.linked_frontiers81) do
                if record==memo then table.remove(Lifecycle.linked_frontiers81,i);break end
            end
            if performance then performance.linked_frontier_retired=(performance.linked_frontier_retired or 0)+1 end
            return {},'LINKED_PLANNING_EVIDENCE_CHANGED81'
        end
    end
    -- An exhausted admitted queue is not proof beyond the finite graph bounds.
    return out,search.bound or unknown or (#out==0 and 'LINKED_ALTERNATIVE_UNPROVEN78' or 'LINKED_OPTIONS_QUALIFIED78')
end
function Lifecycle.progression_options62(mod,plan,state,c,weapon_costs,curio_store,tracks,allow_linked72,tick78,expected78,rotation81)
    local out={}
    if not plan or #plan.claims>0 or not c or c.kind~='godroll' then return out,'NO_CURRENT_XP_ROUTE62' end
    local reason=c.acquisition_reason
    if reason~='missing_mk' and reason~='smart_replacement' then return out,'NO_BENEFICIAL_TARGET62' end
    local target=c.replacement_target_template or c.weapon_template
    local projected=c.weapon_template~=target
    if not c.store_item or type(c.store_item.parent_pattern)~='string' or type(target)~='string' or type(c.source_strict37)~='boolean'
        or (not projected and (c.source_strict37~=true or c.verdict_status~='god' or tonumber(c.matched_index)~=1)) then return out,'GODROLL_TARGET_UNKNOWN62' end
    if projected then
        local marks=tracks and Lifecycle.qualified_native_marks(tracks[c.store_item.parent_pattern],c.store_item.parent_pattern)
            or state.mark_catalog72 and state.mark_catalog72[c.store_item.parent_pattern]
        local item=curio_store and type(curio_store.godroll_projected_item36)=='function' and curio_store.godroll_projected_item36(c.store_item,target)
        local v=item and type(curio_store.godroll_verdict_for_archetype)=='function' and curio_store.godroll_verdict_for_archetype(item,c.archetype)
        if type(marks)~='table' or type(marks[target])~='string' or not v or v.status~='god' or tonumber(v.matched_index)~=1 then
            return out,'PROSPECTIVE_TARGET_NATIVE_EVIDENCE_UNKNOWN77'
        end
    end
    if reason=='smart_replacement' and (not c.replacement_evaluation or c.replacement_evaluation.ok~=true
        or not c.replacement_target_gear_id) then return out,'GODROLL_ECONOMICS_UNKNOWN62' end
    local pattern=c.store_item.parent_pattern
    local row
    for _,step in ipairs(plan.candidates) do if step.pattern==pattern then row=step;break end end
    if not row then return out,'NO_CURRENT_XP_ROUTE62' end
    local owner=tostring(c.character_id or '')
    local power=tonumber(c.item_level)
    if not power or power<1 or not state.enabled_owners60[owner] then return out,'OWNER_OR_POWER_UNKNOWN62' end
    local crafting=Managers and Managers.data_service and Managers.data_service.crafting
    local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123');Lifecycle.economy_rules74=Economy
    local rules=crafting and type(crafting.get_sacrifice_mastery_costs)=='function' and Economy.rules(crafting:get_sacrifice_mastery_costs(),Items.get_expertise_multiplier())
    if not rules then return out,'NATIVE_SACRIFICE_RULES_UNKNOWN62' end
    local save=Managers and Managers.save
    local save_id=save and type(save.save_data_account_id)=='function' and save:save_data_account_id()
    if save_id==nil then return out,'SAVE_ACCOUNT_UNKNOWN62' end
    local exact_keeper
    for _,e in ipairs(state.all or {}) do
        if e.character_id==owner and e.template==target and e.item.parent_pattern==pattern and state.canonical_ids60[e.gear_id] then exact_keeper=e end
    end
    if projected and c.source_strict37 then
        local source_covered=false
        for _,e in ipairs(state.all or {}) do
            if e.character_id==owner and e.item.parent_pattern==pattern and e.template==c.weapon_template
                and e.strict_godroll and e.verdict_verified and not e.pending_replacement then source_covered=true;break end
        end
        if not source_covered then return out,'PROSPECTIVE_STRICT_SOURCE_COVERAGE_HOLD77' end
    end
    if reason=='missing_mk' and exact_keeper then return out,'TARGET_ALREADY_COVERED62' end
    if reason=='smart_replacement' and (not exact_keeper or exact_keeper.gear_id~=tostring(c.replacement_target_gear_id)) then return out,'CANONICAL_TARGET_CHANGED62' end
    -- Refresh the exact keeper economics before the scoped purchase. The
    -- whole-family assignment remains the existing store planner's authority.
    if reason=='smart_replacement' then
        local target_item=projected and curio_store.godroll_projected_item36(c.store_item,target) or c.store_item
        local evaluation=target_item and ReplacementPolicy.evaluate_acquisition(exact_keeper.item,target_item,c.price,c.currency,{archetype=c.archetype,character_id=owner,template=target,progression62=true})
        if not evaluation or evaluation.ok~=true then return out,'FRESH_REPLACEMENT_ECONOMICS_CHANGED62' end
    end
    local unknown
    for _,e in ipairs(state.all or {}) do
        if e.character_id==owner and e.template==target and e.item.parent_pattern==pattern then
            local releases=reason=='missing_mk' and e.ordinary60 and e.power<power
                or reason=='smart_replacement' and e==exact_keeper and not e.donor and not e.projected_godroll
            if releases and Lifecycle.cleanup_safety28.progression_role71(state.progression_links61,owner,e.gear_id)=='UNBOUND' then
                local q,why=Lifecycle.minimum_quote61(mod,e,row,rules,nil,weapon_costs)
                if q and not ((e.strict_godroll or e.alternative_godroll) and e.power>=500 and q.expected_xp>row.missing_xp) then
                    out[#out+1]={scope={progression_old61=e.gear_id,progression_pattern61=pattern,progression_template61=target,
                        progression_wave61=plan.current_stage,progression_save61=tostring(save_id)},quote=q,row=row}
                elseif why and why~='INELIGIBLE' then unknown=why end
            end
        end
    end
    if allow_linked72 and (reason=='missing_mk' and not exact_keeper or reason=='smart_replacement' and exact_keeper) then
        local marks=tracks and Lifecycle.qualified_native_marks(tracks[pattern],pattern) or state.mark_catalog72 and state.mark_catalog72[pattern]
        local linked,why=Lifecycle.linked_options72(mod,state,c,curio_store,marks,row,rules,weapon_costs,exact_keeper,save_id,tick78,expected78,rotation81)
        for _,option in ipairs(linked) do option.scope.progression_wave61=plan.current_stage;out[#out+1]=option end
        if why~='LINKED_OPTIONS_QUALIFIED78' and why~='LINKED_NO_USEFUL_RETIREMENT72' and why~='LINKED_NO_CONTINUATION72' and why~='LINKED_NOT_REQUIRED72' then unknown=unknown or why end
    end
    return out,unknown or 'NO_USEFUL_RETIREMENT62'
end
function Lifecycle.route_key78(scope)
    local p=scope and scope.progression_link72
    if not p then return '' end
    local parts={p.acquire_template,p.keeper}
    for _,step in ipairs(p.steps) do parts[#parts+1]=step.id..'='..step.target end
    return table.concat(parts,'|')
end
function Lifecycle.progression_candidate61(mod,plan,state,c,weapon_costs,selected_old62,curio_store,tracks,expected_scope72,tick79)
    local rows,why=Lifecycle.progression_options62(mod,plan,state,c,weapon_costs,curio_store,tracks,expected_scope72 and expected_scope72.progression_link72~=nil,tick79,expected_scope72)
    table.sort(rows,function(a,b)
        local ax,bx=math.min(a.quote.expected_xp,a.row.missing_xp),math.min(b.quote.expected_xp,b.row.missing_xp)
        if (ax>=a.row.missing_xp)~=(bx>=b.row.missing_xp) then return ax>=a.row.missing_xp end
        for _,k in ipairs({'credits','plasteel','diamantine'}) do
            if a.quote.cost[k]~=b.quote.cost[k] then return a.quote.cost[k]<b.quote.cost[k] end
        end
        if ax~=bx then return ax>bx end
        if a.scope.progression_old61~=b.scope.progression_old61 then return a.scope.progression_old61<b.scope.progression_old61 end
        return Lifecycle.route_key78(a.scope)<Lifecycle.route_key78(b.scope)
    end)
    for _,r in ipairs(rows) do
        if (not selected_old62 or selected_old62==r.scope.progression_old61)
            and (not expected_scope72 or (r.scope.progression_link72~=nil)==(expected_scope72.progression_link72~=nil)
                and (not r.scope.progression_link72 or table.equals(r.scope.progression_link72,expected_scope72.progression_link72))) then
            return r.scope,r.quote,r.row
        end
    end
    return nil,nil,nil,why
end
function Lifecycle.quote_scope72(scope,quote,c,wallet)
    if type(wallet)~='table' or type(wallet.scope62)~='table' or not wallet.scope62[c.currency]
        or not wallet.scope62.credits or not wallet.scope62.plasteel or not wallet.scope62.diamantine then return false end
    scope.progression_preparation61=table.clone(quote.cost)
    scope.progression_wallet_scope72=table.clone(wallet.scope62)
    scope.progression_quote72={expected_xp=quote.expected_xp,minimum=quote.minimum61,policy=quote.policy61,price=c.price,currency=c.currency}
    return true
end
function Lifecycle.qualify_purchase61(mod,token,curio_store,c,expected_scope62)
    for _,field in ipairs({'progression_old61','progression_pattern61','progression_template61','progression_wave61','progression_save61','progression_preparation61','progression_selected69','progression_link72','progression_quote72','progression_wallet_scope72'}) do c[field]=nil end
    if c.kind~='godroll' or (c.acquisition_reason~='missing_mk' and (c.acquisition_reason~='smart_replacement' or not expected_scope62)) or mod:get('h40_auto_craft117_enabled')~=true then return Promise.resolved(c) end
    return Lifecycle.progression_state61(mod,token,curio_store):next(function(bundle)
        if not bundle or not bundle.plan or not bundle.current() then return c end
        if bundle.state.scan_complete60~=true or bundle.plan.partial67 then return c end
        local backend=Managers and Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.crafting
        local costs=backend and type(backend.crafting_costs)=='function' and backend:crafting_costs()
        local function candidate79(tick)
            local scope,quote=Lifecycle.progression_candidate61(mod,bundle.plan,bundle.state,c,costs and costs.weapon,
                expected_scope62 and expected_scope62.progression_old61,curio_store,bundle.tracks,expected_scope62,tick)
            return {scope=scope,quote=quote}
        end
        local read
        if expected_scope62 and expected_scope62.progression_link72 then
            if type(mod.background_process75)~='function' then return c end
            read=mod.background_process75('owned',bundle.current,candidate79,Lifecycle.menu56~=nil)
        else read=Promise.resolved(candidate79()) end
        return read:next(function(result79)
        local scope,quote=result79.scope,result79.quote
        if not scope or not quote or not bundle.current() then return c end
        local function bind()
            for k,v in pairs(scope) do c[k]=v end
            c.progression_preparation61=quote.cost
            c.progression_selected69=expected_scope62~=nil
            return c
        end
        if expected_scope62 then
            local service=Managers and Managers.data_service and Managers.data_service.crafting
            local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123');Lifecycle.economy_rules74=Economy
            local rules=service and type(service.get_sacrifice_mastery_costs)=='function' and Economy.rules(service:get_sacrifice_mastery_costs(),Items.get_expertise_multiplier())
            if not rules or not costs or not costs.weapon then return c end
            local marks=Lifecycle.qualified_marks61(mod,curio_store,bundle.plan,bundle.state,bundle.tracks)
            return Lifecycle.owner_wallets62(bundle.state):next(function(wallets)
                local wallet=wallets[tostring(c.character_id)]
                if not bundle.current() or not Lifecycle.quote_scope72(scope,quote,c,wallet)
                    or not table.equals(scope,expected_scope62) then return c end
                local function owned_quote(e,keeper,row,rr,xp)
                    return Lifecycle.minimum_quote61(mod,e,row,rr,xp,costs.weapon,keeper)
                end
                local owned,_,why=bundle.global.owned_priority60(bundle.plan,bundle.state,rules,Economy.estimate_xp,owned_quote,Economy,nil,
                    Reserve124.floor(quote.policy61),marks,wallets)
                if owned or why or not marks then return c end
                return bind()
            end)
        end
        return bind()
        end)
    end):catch(function()return c end)
end
local function sacrifice(mod, candidate, mastery_data, owner_revalidate, migration32, token, curio_store)
    local native_minimum=Lifecycle.mastery_native_minimum()
    if not native_minimum or not candidate or (tonumber(candidate.rarity) or 0)<native_minimum then
        return rejected("MASTERY_NATIVE_RARITY_UNVERIFIED")
    end
    if not candidate.item or candidate.item.parent_pattern~=candidate.parent_pattern
        or not Lifecycle.positive_mastery_sacrifice_xp35(candidate) then
        return rejected("MASTERY_NATIVE_EXPERTISE_OR_FAMILY_UNVERIFIED")
    end
    local services=Managers and Managers.data_service or {}
    local owner=current_character_id()
    local function defer60(why)
        log_diagnostic(mod,'OWNED_MASTERY_DEFERRED60 family='..tostring(candidate.parent_pattern)..' reason='..why)
        return {completed=false,deferred60=true,reason=why}
    end
    if not token or not curio_store or not services.mastery or type(services.mastery.get_all_masteries)~='function' then
        return Promise.resolved(defer60('global_wave_unavailable'))
    end
    local proof=candidate.proof119
    if not proof and not migration32 and type(candidate.keeper_gear_id101)=='string'
        and candidate.keeper_gear_id101~=candidate.gear_id and type(owner_revalidate)=='function' then
        local Global=Lifecycle.global_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146')
        Lifecycle.global_rules74=Global
        local free=Global.analyze(mastery_data,'MASTERY_LEVEL_20')
        -- This is a verified ordinary surplus, not a planned paid donor.
        -- Free native XP persists across power milestones. Paid wave order
        -- and the exact retained keeper still apply to their own operations.
        if free and free.status=='NEEDS_XP' and context_is_current(mod,token) and owner then
            return Lifecycle.cleanup_safety28.extract_verified(mod,services.gear,services.crafting,
                services.mastery,owner,candidate,mastery_data,owner_revalidate,nil,Lifecycle.menu56,claim_mastery_if_needed,Lifecycle.strict_mastery_read64)
        end
    end
    return Lifecycle.progression_state61(mod,token,curio_store,proof,not proof and migration32 and {owner=owner,old=migration32.old,new=migration32.new,pattern=candidate.parent_pattern} or nil):next(function(bundle)
            if not context_is_current(mod,token) or current_character_id()~=owner then return defer60('owner_changed') end
            if not bundle or not bundle.plan then return defer60(bundle and tostring(bundle.reason) or 'global_snapshot_unavailable61') end
            if not bundle.current() then return defer60('global_snapshot_changed61') end
            local state,tracks,plan=bundle.state,bundle.tracks,bundle.plan
            local entry=state.by_id[tostring(candidate.gear_id)]
            if not entry or entry.character_id~=tostring(owner) or state.canonical_ids60[entry.gear_id]
                or entry.item.parent_pattern~=candidate.parent_pattern then return defer60('ownership_or_keeper_changed') end
            local step
            for _,row in ipairs(plan.candidates) do if row.pattern==candidate.parent_pattern then step=row;break end end
            if not step or #plan.claims>0 then return defer60('not_current_wave_xp_obligation') end
            if proof then
                local chosen,why=Lifecycle.select_free119(mod,curio_store,state,tracks,plan,bundle.global,owner)
                if not chosen or not table.equals(proof.selection,chosen) or not bundle.current() then
                    return defer60(why or 'SELECTION_CHANGED119')
                end
                proof.tracks=tracks
            end
            local expected=Lifecycle.estimated_mastery_sacrifice_xp(candidate)
            if (entry.strict_godroll or entry.alternative_godroll) and entry.power>=500
                and (not expected or expected>step.missing_xp) then return defer60('valuable_godroll_wave_overkill') end
            return Lifecycle.cleanup_safety28.extract_verified(mod,services.gear,services.crafting,
                services.mastery,owner,candidate,tracks[candidate.parent_pattern],owner_revalidate,migration32,Lifecycle.menu56,claim_mastery_if_needed,Lifecycle.strict_mastery_read64)
    end):catch(function(reason)
        -- The native mutation owner may already have dispatched; do not turn
        -- arbitrary failure into an economic defer or retry permission.
        return rejected(reason)
    end)
end

local function discard(candidate, retirement_revalidate30, migration32, strict_sale103)
	local service = Managers and Managers.data_service and Managers.data_service.gear
	if not service or type(service.delete_gear_batch) ~= "function" then return rejected("discard API unavailable") end
	return Lifecycle.cleanup_safety28.delete_verified(get_mod("BetterInventory"), service, current_character_id(), {tostring(candidate.gear_id)}, function(ids,raw_gear)
        local player_manager=Managers and Managers.player
        local player=Lifecycle.native85.local_player85(player_manager)
        local profile
        if Lifecycle.menu56 then profile=Lifecycle.menu56.profile()
        else profile=player and type(player.profile)=="function" and player:profile() end
        if Lifecycle.menu56 and profile_character_id(profile)~=Lifecycle.menu56.owner then return false,"MENU56_OWNER_UNKNOWN" end
        local protected=saved_preset_gear_ids()
        if type(profile)~="table" or type(protected)~="table" then return false,"DELETE_LOADOUT_CONTEXT_UNKNOWN" end
        add_loadout_gear_ids(protected,profile.loadout)
        add_loadout_gear_ids(protected,profile.loadout_item_ids)
        for _,id in ipairs(ids) do
            if protected[id] then return false,"DELETE_EQUIPPED_OR_SAVED_PRESET_CHANGED" end
        end
        if type(retirement_revalidate30)=="function" then return retirement_revalidate30(ids,raw_gear) end
        return true
    end,migration32,Lifecycle.menu56,strict_sale103==true or candidate.item and (candidate.item.item_type=='WEAPON_MELEE'
        or candidate.item.item_type=='WEAPON_RANGED'),strict_sale103==true and migration32==nil
        and type(retirement_revalidate30)=='function'):next(function(result)
		refresh_after_mutation()
		return result
	end)
end

local function bestdump_for_template(curio_store, item, profile, target_template)
	if type(curio_store.godroll_verdict_for_archetype) ~= "function" or type(item) ~= "table" or type(target_template) ~= "string" then
		return nil
	end
	local target = item.weapon_template == target_template and item or proxy_item(item, nil, target_template)
	local ok, value = pcall(curio_store.godroll_verdict_for_archetype, target, archetype_name(profile))
	if ok and type(value) == "table" and value.status == "god" and tonumber(value.matched_index) == 1 then
		return value
	end
	return nil
end

-- A plain trash weapon has a readable non-GodRoll verdict and is not a
-- gold/alternate/better-Mk donor. A true strict keeper must already exist
-- physically for its exact current Mk. This never redefines GodRoll quality.
local function verified_plain_trash_with_strict_keeper52(curio_store, inventory, old, keeper)
	return type(old) == 'table' and type(keeper) == 'table'
		and old.weapon_template ~= nil and old.weapon_template == keeper.weapon_template
		and type(old.verdict) == 'table' and old.quality ~= nil
		and not is_godroll_verdict(old.verdict)
		and (tonumber(keeper.item_level) or 0)>=300
        and bestdump_for_template(curio_store, keeper.item, inventory.profile, keeper.weapon_template) ~= nil
end

local function trait_at(traits, index)
	local trait = type(traits) == "table" and traits[index] or nil
	if type(trait) ~= "table" or type(trait.id) ~= "string" or trait.id == "" then return nil end
	local rarity = tonumber(trait.rarity)
	return rarity and { id=trait.id, rarity=rarity } or nil
end

local function same_trait(left, right)
	return left and right and left.id == right.id and tonumber(left.rarity) == tonumber(right.rarity)
end

local function t4_targets(traits)
	if type(ReplacementPolicy) == "table" and type(ReplacementPolicy.t4_targets) == "function" then
		return ReplacementPolicy.t4_targets(traits)
	end
	local out = {}
	for index=1,2 do
		local value = trait_at(traits,index)
		if value and value.rarity == 4 then out[#out+1]=value end
	end
	return out
end

local function has_trait_targets(traits, targets)
	local used = {}
	for _, target in ipairs(targets or {}) do
		local found = false
		for index=1,2 do
			if not used[index] and same_trait(trait_at(traits,index), target) then
				used[index] = true
				found = true
				break
			end
		end
		if not found then return false end
	end
	return true
end

local function trait_replacement_plan(traits, targets)
	local current = { trait_at(traits,1), trait_at(traits,2) }
	local target_used, slot_used, operations = {}, {}, {}

	-- Preserve already-correct T4s regardless of slot order.
	for index=1,2 do
		for target_index,target in ipairs(targets or {}) do
			if not target_used[target_index] and same_trait(current[index], target) then
				target_used[target_index] = true
				slot_used[index] = true
				break
			end
		end
	end

	for target_index,target in ipairs(targets or {}) do
		if not target_used[target_index] then
			local chosen
			-- Cheapest/least disruptive: upgrade the same trait id in place first.
			for index=1,2 do
				if not slot_used[index] and current[index] and current[index].id == target.id then chosen=index break end
			end
			if not chosen then
				for index=1,2 do if not slot_used[index] then chosen=index break end end
			end
			if not chosen then return nil end
			slot_used[chosen] = true
			target_used[target_index] = true
			operations[#operations+1] = { index=chosen, target=target }
		end
	end
	return operations
end

local function smart_spend_allowed(wallet, cost, weapon_only)
    -- HOTFIX124: Curio crafting is NOT an exempt Curio PURCHASE.
    return Reserve124.can_spend(wallet, cost)
end


local function refresh_inventory(curio_store)
	return fetch_all_profiles():next(function(result)
		local character_id = current_character_id()
		return build_inventory(curio_store, result, character_id), result
	end)
end

local function set_item_favorite(gear_id, enabled)
	if type(Items.set_item_id_as_favorite) ~= "function" then return Promise.resolved(false) end
	local ok, result = pcall(Items.set_item_id_as_favorite, gear_id, enabled == true)
	if not ok then return rejected(result) end
	if compatible_promise(result) then
		return result:next(function() return true end)
	end
	return Promise.resolved(true)
end

local function upgrade_replacement_rarity_once(mod, token, curio_store, gear_id, source_gear_id)
	if not context_is_current(mod, token) then return Promise.resolved(false,"cancelled") end
	return refresh_inventory(curio_store):next(function(inventory)
		local source_used, source_reason = Lifecycle.weapon_t4_state110(inventory, source_gear_id)
		if source_used ~= true then return false, "t4_source_" .. tostring(source_reason) end
		local entry = inventory.by_id[tostring(gear_id)]
		if not entry or entry.rarity >= GODROLL_MAX_RARITY then return false,"done" end
		local raw_costs = rarity_step_cost(entry.item)
		if not raw_costs then return false,"recipe_unavailable" end
		local cost = normalized_costs(raw_costs)
		return combined_wallets():next(function(wallet)
			if not smart_spend_allowed(wallet,cost,true) then return false,"funds" end
			local source_used, source_reason = Lifecycle.weapon_t4_state110(inventory, source_gear_id)
			if source_used ~= true then return false, "t4_source_" .. tostring(source_reason) end
			local crafting = Managers and Managers.data_service and Managers.data_service.crafting
			if not crafting or type(crafting.upgrade_weapon_rarity) ~= "function" then return false,"api" end
			local before = entry.rarity
			return call_method(crafting,crafting.upgrade_weapon_rarity,entry.gear_id,raw_costs):next(function()
				refresh_after_mutation()
				return refresh_inventory(curio_store):next(function(fresh)
					local updated = fresh.by_id[tostring(gear_id)]
					return updated and updated.rarity > before or false, updated and "upgraded" or "missing"
				end)
			end)
		end)
	end)
end

local function ensure_replacement_rarity(mod, token, curio_store, gear_id, target_rarity, source_gear_id)
	local function step()
		return refresh_inventory(curio_store):next(function(inventory)
			local source_used, source_reason = Lifecycle.weapon_t4_state110(inventory, source_gear_id)
			if source_used ~= true then return false, "t4_source_" .. tostring(source_reason) end
			local entry = inventory.by_id[tostring(gear_id)]
			if not entry then return false,"missing" end
			if entry.rarity >= target_rarity then return true,"ready" end
			return upgrade_replacement_rarity_once(mod,token,curio_store,gear_id,source_gear_id):next(function(changed,reason)
				if not changed then return false,reason end
				return step()
			end)
		end)
	end
	return step()
end

local function replace_replacement_trait(mod, token, curio_store, gear_id, kind, index, target, source_gear_id)
	if not context_is_current(mod, token) then return Promise.resolved(false,"cancelled") end
	local retry_key = Lifecycle.hf31_trait_retry.key(target and target.id)
	if (Lifecycle.hf31_trait_retry.blocked_until[retry_key] or 0) > Lifecycle.hf31_trait_retry.clock() then
		return Promise.resolved(false, "trait_not_unlocked_backend31")
	end
	return refresh_inventory(curio_store):next(function(inventory)
		local source_used, source_reason = Lifecycle.weapon_t4_state110(inventory, source_gear_id)
		if source_used ~= true then return false, "t4_source_" .. tostring(source_reason) end
		local entry = inventory.by_id[tostring(gear_id)]
		if not entry then return false,"missing" end
		local current_group = kind == "perk" and entry.item.perks or entry.item.traits
		if same_trait(trait_at(current_group,index),target) then return true,"already" end
		-- HOTFIX29: a real native cost ARRAY must be supplied to CraftingService.
		-- HOTFIX28 incorrectly passed false to replace_perk_in_weapon, and omitted
		-- the costs argument entirely for replace_trait_in_weapon.
		local operation = kind == "perk" and "perkReplace" or "traitReplace"
		local recipe_name = kind == "perk" and "replace_perk" or "replace_trait"
		local raw = ReplacementPolicy and ReplacementPolicy.live_recipe_cost
			and ReplacementPolicy.live_recipe_cost(recipe_name, entry.item, target.rarity) or nil
		if type(raw) ~= "table" or #raw == 0 then
			local source = ReplacementPolicy and ReplacementPolicy.weapon_cost_table
				and ReplacementPolicy.weapon_cost_table() or nil
			if source and ReplacementPolicy and ReplacementPolicy.scaled_operation_costs then
				raw = ReplacementPolicy.scaled_operation_costs(source, operation, target.rarity, entry.item.baseItemLevel)
			end
		end
		if type(raw)~="table" or #raw==0 then return false,"native_quote_unavailable" end
		for _,row in ipairs(raw) do
			if type(row)~="table" or type(row.amount)~="number" or row.amount < 0
				or row.amount ~= row.amount or row.amount==math.huge
				or (row.type~="credits" and row.type~="plasteel" and row.type~="diamantine") then
				return false,"invalid_native_quote"
			end
		end
		local cost=normalized_costs(raw)
		return combined_wallets():next(function(wallet)
			if not context_is_current(mod, token) then return false,"cancelled" end
			if not smart_spend_allowed(wallet,cost,"trait") then return false,"funds" end
			local source_used, source_reason = Lifecycle.weapon_t4_state110(inventory, source_gear_id)
			if source_used ~= true then return false, "t4_source_" .. tostring(source_reason) end
			local crafting = Managers and Managers.data_service and Managers.data_service.crafting
			local method = kind == "perk" and crafting and crafting.replace_perk_in_weapon or crafting and crafting.replace_trait_in_weapon
			if type(method) ~= "function" then return false,"api" end
			local call
			if kind == "perk" then
				call = call_method(crafting,method,entry.gear_id,index,target.id,raw,target.rarity)
			else
				call = call_method(crafting,method,entry.gear_id,index,target.id,target.rarity,raw)
			end
			return call:next(function()
				refresh_after_mutation()
				return refresh_inventory(curio_store):next(function(fresh)
					local updated = fresh.by_id[tostring(gear_id)]
					local group = updated and (kind == "perk" and updated.item.perks or updated.item.traits) or nil
					return same_trait(trait_at(group,index),target) == true, "native_readback"
				end)
			end, function(err)
				if Lifecycle.hf31_trait_retry.rejected(err) then
					Lifecycle.hf31_trait_retry.blocked_until[retry_key] = Lifecycle.hf31_trait_retry.clock() + Lifecycle.hf31_trait_retry.seconds
					log_info(mod, "HOTFIX31 deferred trait replacement: backend rejected locked trait " .. tostring(target.id))
					return false, "trait_not_unlocked_backend31"
				end
				return Promise.rejected(err)
			end)
		end)
	end)
end

-- Merged T4 multiset. If both items have the same perk it only needs one
-- retained occurrence; two identical T4s on one weapon still need two.
local function t4_union29(first, second, max_slots, extractor)
	local left = extractor(first)
	local right = extractor(second)
	local result, counts = {}, {}
	local function key(t) return tostring(t.id) .. ":" .. tostring(t.rarity) end
	for _,target in ipairs(left) do
		result[#result+1]=target
		local k=key(target); counts[k]=(counts[k] or 0)+1
	end
	local needed={}
	for _,target in ipairs(right) do
		local k=key(target);needed[k]=(needed[k] or 0)+1
		if needed[k]>(counts[k] or 0) then
			result[#result+1]=target
			counts[k]=(counts[k] or 0)+1
		end
	end
	if #result>max_slots then return nil,"t4_union_exceeds_slots" end
	return result
end

local function restore_t4_traits(mod, token, curio_store, new_gear_id, old_item, source_gear_id)
	-- Preflight BOTH perk and blessing groups before spending anything.
	return refresh_inventory(curio_store):next(function(initial)
		local source_used, source_reason = Lifecycle.weapon_t4_state110(initial, source_gear_id)
		if source_used ~= true then return false,"t4_source_"..tostring(source_reason) end
		local keeper=initial.by_id[tostring(new_gear_id)]
		if not keeper then return false,"missing" end
		local perk_targets,reason=t4_union29(keeper.item.perks,old_item and old_item.perks,2,t4_targets)
		if not perk_targets then return false,"perk_"..tostring(reason) end
		local blessing_targets,breason=t4_union29(keeper.item.traits,old_item and old_item.traits,2,t4_targets)
		if not blessing_targets then return false,"blessing_"..tostring(breason) end
		local function preserve_group(kind,targets)
			return refresh_inventory(curio_store):next(function(snapshot)
				local entry=snapshot.by_id[tostring(new_gear_id)]
				if not entry then return false,"missing" end
				local current=kind=="perk" and entry.item.perks or entry.item.traits
				if has_trait_targets(current,targets) then return true,"ready" end
				if #(type(current)=="table" and current or {})<#targets then return false,"slots_unavailable" end
				local operations=trait_replacement_plan(current,targets)
				if not operations then return false,"plan" end
				local chain=Promise.resolved(true)
				for _,operation in ipairs(operations) do
					chain=chain:next(function(ok)
						if not ok then return false end
						return replace_replacement_trait(mod,token,curio_store,new_gear_id,kind,operation.index,operation.target,source_gear_id):next(function(changed)
							return changed==true
						end)
					end)
				end
				return chain:next(function(ok)
					if not ok then return false,"replace_failed" end
					return refresh_inventory(curio_store):next(function(fresh)
						local updated=fresh.by_id[tostring(new_gear_id)]
						local group=updated and (kind=="perk" and updated.item.perks or updated.item.traits) or nil
						return has_trait_targets(group,targets),"verified"
					end)
				end)
			end)
		end
		-- Rank five creates the two native perk and blessing slots. Do not
		-- try crafting an out-of-bounds slot on an Anointed item.
		local need_full = #perk_targets>#(type(keeper.item.perks)=="table" and keeper.item.perks or {})
			or #blessing_targets>#(type(keeper.item.traits)=="table" and keeper.item.traits or {})
		local preparation = need_full and ensure_replacement_rarity(mod,token,curio_store,new_gear_id,GODROLL_MAX_RARITY,source_gear_id)
			or Promise.resolved(true,"slots_present")
		return preparation:next(function(ready,why)
			if not ready then return false,"rarity_"..tostring(why) end
			return refresh_inventory(curio_store):next(function(updated_inventory)
				local updated=updated_inventory.by_id[tostring(new_gear_id)]
				if not updated then return false,"missing_after_rarity" end
				-- Rarity increases can create another native T4. Include it in the
				-- preserved multiset instead of overwriting it with the old item's T4.
				local new_perks,why_perks=t4_union29(updated.item.perks,perk_targets,2,t4_targets)
				local new_blessings,why_blessings=t4_union29(updated.item.traits,blessing_targets,2,t4_targets)
				if not new_perks then return false,"after_rarity_perk_"..tostring(why_perks) end
				if not new_blessings then return false,"after_rarity_blessing_"..tostring(why_blessings) end
				return preserve_group("perk",new_perks):next(function(ok,why_perk)
					if not ok then return false,"perk_"..tostring(why_perk) end
					return preserve_group("blessing",new_blessings):next(function(ok2,why_blessing)
						return ok2,ok2 and "t4_union_verified" or "blessing_"..tostring(why_blessing)
					end)
				end)
			end)
		end)
	end)
end


-- V4.5.9 Curio progressive replacement -------------------------------------------------
-- Curios have no Empower path: the displayed innate primary roll is final.  We therefore
-- rank them by the primary bonus itself, keep progressive fallbacks until perfect rolls
-- exist, and only mutate perks on a replacement that is about to become equipped.
local function curio_verdict(curio_store, item, profile)
    if type(curio_store.curio_verdict) == "function" then
		local ok, value = pcall(curio_store.curio_verdict, item, archetype_name(profile))
		if ok and type(value) == "table" then return value end
    end
    -- Retry only the authoritative read, never a mutation. No synthetic roll
    -- is substituted when both the adapter and quality provider are absent.
    local okay, checker = pcall(get_mod, "god_stat_checker")
    if okay and type(checker) == "table" and type(checker.get_verdict_for_archetype) == "function" then
        local read, value = pcall(checker.get_verdict_for_archetype, item, archetype_name(profile))
        if read and type(value) == "table" then return value end
    end
    return nil
end

local function curio_is_godroll(curio_store, verdict)
    -- Decode the supplied GodStatChecker evaluate_curio schema directly. This
    -- preserves a three-way verdict even if an optional boolean adapter fails.
    if type(verdict) ~= "table" or verdict.curio ~= true then return nil end
    if verdict.wounds == true then return true end
    local index = tonumber(verdict.matched_index)
    if verdict.status == "god" and index == 1 then return true end
    if verdict.status == "god_alt" and index and index == index and index < math.huge and index >= 3 then return false end
    return nil
end

local function curio_variant_id(curio_store, item)
	if type(curio_store.curio_variant_id) == "function" then
		local ok, value = pcall(curio_store.curio_variant_id, item)
		if ok and value ~= nil then return tostring(value) end
	end
	return tostring(item and (item.name or item.id or item.master_id) or "?")
end

local function curio_primary(curio_store, item)
	if type(curio_store.primary_trait) ~= "function" then return nil end
	local ok, name, value = pcall(curio_store.primary_trait, item)
	if not ok then return nil end
	return name, tonumber(value)
end

local function equipped_curio_slot(profile, gear_id)
	for _, slot in ipairs(CURIO_SLOTS) do
		local id = profile_slot_gear_id(profile, slot)
		if id ~= nil and tostring(id) == tostring(gear_id) then return slot end
	end
	return nil
end

local function all_t4_targets(traits)
	local out = {}
	for index, raw in ipairs(type(traits) == "table" and traits or {}) do
		local target = trait_at(traits, index)
		if target and tonumber(target.rarity) == 4 then out[#out + 1] = target end
	end
	return out
end

local function count_t4(traits)
	return #all_t4_targets(traits)
end

local function curio_build_utility31(inventory)
    local wanted, observed = {}, false
    for _, entry in ipairs(inventory.all) do
        local perks = entry.perk_snapshot31
        if entry.slot and type(perks) == 'table' then
            for index = 1, #perks do
                local perk = trait_at(perks, index)
                if perk then wanted[perk.id] = math.max(wanted[perk.id] or 0, perk.rarity); observed = true end
            end
        end
    end
    local okay, advisor = pcall(get_mod, 'PenanceAdvisor')
    local policy = okay and type(advisor) == 'table' and advisor.penance_curio_policy
    for _, entry in ipairs(inventory.all) do
        local affinity = 0
        local perks = type(entry.perk_snapshot31) == 'table' and entry.perk_snapshot31 or {}
        for index = 1, #perks do
            local perk = trait_at(perks, index)
            if perk and wanted[perk.id] then affinity = affinity + math.min(wanted[perk.id], perk.rarity) end
        end
        local utility, provenance
        if type(policy) == 'table' and type(policy.describe) == 'function' then
            -- Native MasterItems properties materialize table values. Reuse
            -- only this synchronous snapshot; no inventory data survives GET.
            local view = setmetatable({item_type='GADGET',perks=perks,traits=entry.trait_snapshot31,
                primary_trait=entry.primary_trait,primary_value=entry.primary_value,
                rarity=entry.rarity,expertise_level=entry.item_level},{__index=entry.item})
            local read, descriptor = pcall(policy.describe, view, inventory.profile, entry.gear_id)
            local value = read and type(descriptor) == 'table' and tonumber(descriptor.perk_utility)
            if value and value == value and value ~= math.huge and value ~= -math.huge
                and descriptor.gear_id == entry.gear_id and descriptor.trait == entry.primary_trait then
                utility, provenance = value, 'PENANCE_CURIO_NATIVE_PERK_DESCRIPTOR'
            end
        end
        -- Authored equipped perk affinity precedes the optional general combat
        -- score; both are observable preferences, not invented damage/TTK.
        entry.build_affinity31 = observed and affinity or nil
        entry.build_utility = utility or (observed and affinity or nil)
        entry.build_utility_source31 = provenance or (observed and 'CURRENT_OWNER_EQUIPPED_PERKS' or 'NO_BUILD_PREFERENCE_OBSERVED')
    end
end

local function build_curio_inventory(curio_store, result, character_id)
	local profile = find_profile(result and result.profiles, character_id)
	local inventory = { all = {}, by_id = {}, by_primary = {}, profile = profile, gear = result and result.gear, complete111=false }
	if not profile or type(inventory.gear) ~= "table" then return inventory end
    inventory.complete111=true
	local known, definitions = pcall(MasterItems.get_cached)
	local classify = known and type(definitions) == "table" and curio_store.known_non_curio
	for key, raw in pairs(inventory.gear) do
		local owner = type(raw) == "table" and raw.characterId
        if type(raw)=='table' and raw.character_id==character_id and raw.characterId~=character_id
            and not (classify and classify(raw,definitions)) then inventory.complete111=false end
		if owner and tostring(owner) == tostring(character_id) and (raw.character_id==nil or raw.character_id==owner) and not (classify and classify(raw, definitions)) then
			local item, id = resolve_item(curio_store, raw, key)
			if not item or not id or not item.item_type then inventory.complete111=false end
			if item and id and item.item_type == "GADGET" then
				local primary_trait, primary_value = curio_primary(curio_store, item)
				if not primary_trait or primary_value==nil then inventory.complete111=false end
				if primary_trait and primary_value ~= nil then
					id = tostring(id)
					local verdict_value = curio_verdict(curio_store, item, profile)
                        local perks = item.perks
					local entry = {
						gear_id = id,
						owner = tostring(character_id),
						locked = raw.locked==true or raw.is_locked==true or item.locked==true or item.is_locked==true,
						image_id = item.hud_icon or item.icon or item.inventory_icon,
						item = item,
						item_level = item_level(item),
						primary_trait = primary_trait,
						primary_value = primary_value,
						is_godroll = curio_is_godroll(curio_store, verdict_value),
						verdict = verdict_value,
						variant_id = curio_variant_id(curio_store, item),
						rarity = tonumber(item.rarity) or 0,
						slot = equipped_curio_slot(profile, id),
							t4_perks = count_t4(perks),
                        perk_snapshot31 = perks, trait_snapshot31 = item.traits,
                        perks_readable = (function()
                            local rank=Lifecycle.RaritySettings43[tonumber(item.rarity) or -1]
                            local count=rank and rank.gadget and rank.gadget.num_perks
                            if type(count)~="number" or type(perks)~="table" or #perks~=count then return false end
                            local seen=0
                            for k in pairs(perks) do
                                if type(k)~="number" or k<1 or k>count or k~=math.floor(k) or not trait_at(perks,k) then return false end
                                seen=seen+1
                            end
                            return seen==count
                        end)(),
					}
					-- A missing quality provider is not a negative Godroll verdict.
					-- Only native Curio verdicts may authorize ordinary cleanup.
					if type(verdict_value)~='table' or verdict_value.curio~=true then entry.is_godroll=nil;inventory.complete111=false end
					inventory.all[#inventory.all + 1] = entry
					inventory.by_id[id] = entry
					local list = inventory.by_primary[primary_trait] or {}
					inventory.by_primary[primary_trait] = list
					list[#list + 1] = entry
				end
			end
		end
	end
	curio_build_utility31(inventory)
	return inventory
end

local function refresh_curio_inventory(curio_store)
	return fetch_all_profiles():next(function(result)
		return build_curio_inventory(curio_store, result, current_character_id()), result
	end)
end

local function curio_protection_sets(curio_store, inventory)
	local known = {}
	for _, entry in ipairs(inventory and inventory.all or {}) do known[entry.gear_id] = true end
	if type(curio_store.godroll_character_protection) ~= "function" then return nil, nil, nil end
	local protected, character_data, _, loadout_only = curio_store.godroll_character_protection(inventory.profile, current_character_id(), known)
	if not protected then return nil, nil, nil end
	local favorites = {}
	for id in pairs(type(character_data) == "table" and character_data.favorite_items or {}) do favorites[tostring(id)] = true end
	return protected, loadout_only or {}, favorites
end

local function general_has_targets(traits, targets)
	local used = {}
	for _, target in ipairs(targets or {}) do
		local found = false
		for index = 1, #(type(traits) == "table" and traits or {}) do
			if not used[index] and same_trait(trait_at(traits, index), target) then
				used[index] = true
				found = true
				break
			end
		end
		if not found then return false end
	end
	return true
end


local function curio_upgrade_rarity_once(mod, token, curio_store, gear_id)
    -- HOTFIX60: fail closed even if an old user profile still has auto-rare ON.
    if Lifecycle.curio_policy60.rarity_queue_owner59 then
        return Promise.resolved(false, "CURIO_RARITY_DURABLE_QUEUE_ONLY59")
    end
	if not context_is_current(mod, token) then return Promise.resolved(false, "cancelled") end
	return refresh_curio_inventory(curio_store):next(function(inventory)
		local entry = inventory.by_id[tostring(gear_id)]
		if not entry or entry.rarity >= GODROLL_MAX_RARITY then return false, entry and "done" or "missing" end
		local raw_costs = rarity_step_cost(entry.item)
		if not raw_costs then return false, "recipe_unavailable" end
		local cost = normalized_costs(raw_costs)
		return combined_wallets():next(function(wallet)
			if not context_is_current(mod, token) then return false, "cancelled" end
			if not smart_spend_allowed(wallet, cost) then
				curio_trace27(mod, "spend-veto", string.format("credits=%s credit_cost=%s reserve=50000/2500/2500 plasteel=%s need_plasteel=%s diamantine=%s need_diamantine=%s",
					tostring(wallet and wallet.credits),tostring(cost.credits),tostring(wallet and wallet.plasteel),tostring(cost.plasteel),
					tostring(wallet and wallet.diamantine),tostring(cost.diamantine)))
				return false, "funds"
			end
			local crafting = Managers and Managers.data_service and Managers.data_service.crafting
			-- Darktide 1.13.3: Curio is a GADGET, never a weapon.  Preserve
			-- the original wallet/recipe guards and verify the backend mutation.
			if not crafting or type(crafting.upgrade_gadget_rarity) ~= "function" then
				log_diagnostic(mod, "GodRoll Curio rarity: native gadget API unavailable; no mutation")
				return false, "gadget_api_unavailable"
			end
			local before = entry.rarity
			curio_trace27(mod, "dispatch-rarity", "before=" .. tostring(before))
			log_diagnostic(mod, string.format("GodRoll Curio upgrade requested: rarity=%s gear=%s API=upgrade_gadget_rarity", tostring(before), tostring(entry.gear_id)))
			return call_method(crafting, crafting.upgrade_gadget_rarity, entry.gear_id, raw_costs):next(function()
				refresh_after_mutation()
				return refresh_curio_inventory(curio_store):next(function(fresh)
					local updated = fresh.by_id[tostring(gear_id)]
					local advanced = updated and updated.rarity > before or false
					curio_trace27(mod, "rarity-readback", "before=" .. tostring(before) .. " after=" .. tostring(updated and updated.rarity) .. " verified=" .. tostring(advanced))
					log_diagnostic(mod, string.format("GodRoll Curio rarity result: gear=%s before=%s after=%s verified=%s", tostring(gear_id), tostring(before), tostring(updated and updated.rarity), tostring(advanced)))
					return advanced, advanced and "upgraded" or (updated and "not_advanced" or "missing")
				end)
			end)
		end)
	end)
end

local function ensure_curio_rarity(mod, token, curio_store, gear_id, target_rarity)
	local function step()
		return refresh_curio_inventory(curio_store):next(function(inventory)
			local entry = inventory.by_id[tostring(gear_id)]
			if not entry then return false, "missing" end
			if entry.rarity >= target_rarity then return true, "ready" end
			return curio_upgrade_rarity_once(mod, token, curio_store, gear_id):next(function(changed, reason)
				if not changed then return false, reason end
				return step()
			end)
		end)
	end
	return step()
end

local function replace_curio_perk(mod, token, curio_store, gear_id, index, target, on_dispatch36)
    if not Lifecycle.curio_policy60.allow_automatic_traits59() then
        return Promise.resolved(false,"CURIO_TRAIT_MUTATION_DISABLED59")
    end
	if not context_is_current(mod, token) then return Promise.resolved(false, "cancelled") end
	local retry_key = Lifecycle.hf31_trait_retry.key(target and target.id)
	if (Lifecycle.hf31_trait_retry.blocked_until[retry_key] or 0) > Lifecycle.hf31_trait_retry.clock() then
		return Promise.resolved(false, "trait_not_unlocked_backend31")
	end
	return refresh_curio_inventory(curio_store):next(function(inventory)
		local entry = inventory.by_id[tostring(gear_id)]
		if not entry then return false, "missing" end
		if same_trait(trait_at(entry.item.perks, index), target) then return true, "already" end
		-- GADGET quote only; never fall back to a weapon cost table.
		local recipe = CraftingSettings and CraftingSettings.recipes and CraftingSettings.recipes.replace_perk
		local quoted, raw_costs = pcall(function()
			return recipe.get_costs({item=entry.item, tiers={target.rarity}})
		end)
		if not quoted or type(raw_costs) ~= "table" or #raw_costs == 0 then
			curio_trace27(mod,"perk-quote-unavailable"); return false, "cost_unavailable"
		end
		for _, currency in ipairs(raw_costs) do
			if type(currency.amount) ~= "number" or currency.amount ~= currency.amount or currency.amount < 0 or currency.amount == math.huge
				or (currency.type ~= "credits" and currency.type ~= "plasteel" and currency.type ~= "diamantine") then
				return false, "invalid_cost"
			end
		end
		local cost = normalized_costs(raw_costs)
		return combined_wallets():next(function(wallet)
			if not context_is_current(mod, token) then return false, "cancelled" end
			if not smart_spend_allowed(wallet, cost) then curio_trace27(mod,"perk-spend-veto","credit_reserve=50000/2500/2500"); return false, "funds" end
			local crafting = Managers and Managers.data_service and Managers.data_service.crafting
			local method = crafting and crafting.replace_perk_in_weapon
			if type(method) ~= "function" then return false, "api" end
            if type(on_dispatch36) == "function" then
                -- The native gadget quote and 150k Dockets / 2500 material reserves have passed.
                -- Persist the intent only directly before the native write.
                local before = trait_at(entry.item and entry.item.perks, index)
                -- HOTFIX37: source perk TYPE may differ from the target. The
                -- durable clone callback validates the exact observed old ID
                -- and tier, before allowing any native type-changing POST.
                if not before or type(before.id) ~= "string" or not tonumber(before.rarity)
                    or same_trait(before, target) then
                    return false, "changed-before-dispatch"
                end
                local ok, prepared = pcall(on_dispatch36, before)
                if not ok or prepared ~= true then return false, "intent-not-durable" end
            end
			return call_method(crafting, method, entry.gear_id, index, target.id, raw_costs, target.rarity):next(function()
				refresh_after_mutation()
				return refresh_curio_inventory(curio_store):next(function(fresh)
					local updated = fresh.by_id[tostring(gear_id)]
					return updated and same_trait(trait_at(updated.item.perks, index), target) or false, "replaced"
				end)
			end, function(err)
				if Lifecycle.hf31_trait_retry.rejected(err) then
					Lifecycle.hf31_trait_retry.blocked_until[retry_key] = Lifecycle.hf31_trait_retry.clock() + Lifecycle.hf31_trait_retry.seconds
					log_info(mod, "HOTFIX31 deferred Curio perk replacement: backend rejected locked trait " .. tostring(target.id))
					return false, "trait_not_unlocked_backend31"
				end
				return Promise.rejected(err)
			end)
		end)
	end)
end

-- HOTFIX37: preflight ALL costs for the exact 3-perk template before any
-- replacement POST. Every actual POST also re-quotes/rechecks its own wallet.
-- There is no native atomic three-perk endpoint: an unlock refusal can leave
-- a partly prepared SPARE, never a newly equipped or deleted old Curio.
function Lifecycle.preflight_curio_copy37(mod, token, candidate, operations)
    if not context_is_current(mod, token) then return Promise.resolved(false, "context") end
    if not candidate or not candidate.item or candidate.item.item_type ~= "GADGET"
        or tonumber(candidate.rarity) ~= GODROLL_MAX_RARITY then
        return Promise.resolved(false, "not-max-rarity-gadget")
    end
    if type(operations) ~= "table" or #operations > 3 then
        return Promise.resolved(false, "invalid-batch")
    end
    local recipe = CraftingSettings and CraftingSettings.recipes and CraftingSettings.recipes.replace_perk
    if not recipe or type(recipe.get_costs) ~= "function" then
        return Promise.resolved(false, "native-quote-unavailable")
    end
    local sum = { credits = 0, plasteel = 0, diamantine = 0 }
    for _, operation in ipairs(operations) do
        if not operation.target or tonumber(operation.target.rarity) ~= 4
            or type(operation.target.id) ~= "string" then
            return Promise.resolved(false, "invalid-T4-target")
        end
        local quoted, costs = pcall(recipe.get_costs, {item=candidate.item, tiers={4}})
        if not quoted or type(costs) ~= "table" or #costs == 0 then
            return Promise.resolved(false, "native-quote-unavailable")
        end
        for _, currency in ipairs(costs) do
            if type(currency) ~= "table" or type(currency.amount) ~= "number"
                or currency.amount ~= currency.amount or currency.amount < 0
                or currency.amount == math.huge
                or (currency.type ~= "credits" and currency.type ~= "plasteel"
                    and currency.type ~= "diamantine") then
                return Promise.resolved(false, "invalid-native-cost")
            end
        end
        local normalized = normalized_costs(costs)
        for kind in pairs(sum) do sum[kind] = sum[kind] + (tonumber(normalized[kind]) or 0) end
    end
    return combined_wallets():next(function(wallet)
        if not context_is_current(mod, token) then return false, "context" end
        if not smart_spend_allowed(wallet, sum) then
            curio_trace27(mod, "CLONE37-spend-veto", string.format(
                "operations=%d credits=%s budget=%s plasteel=%s need=%s diamantine=%s need=%s reserve=50000/2500/2500",
                #operations, tostring(wallet and wallet.credits), tostring(sum.credits),
                tostring(wallet and wallet.plasteel), tostring(sum.plasteel),
                tostring(wallet and wallet.diamantine), tostring(sum.diamantine)))
            return false, "batch-materials-or-credit-reserve"
        end
        return true, "three-perk-budget-available"
    end):catch(function(err)
        return false, "wallet-unavailable:" .. tostring(err):sub(1,90)
    end)
end

-- A Curio already equipped or referenced by another saved preset is NOT an
-- unallocated physical blank. Its perks belong to that loadout and must not
-- be overwritten to satisfy a different slot's template. Exact reuse is fine.
function Lifecycle.curio_clone_candidate_guard37(entry)
    if not entry or not entry.gear_id then return false, "missing" end
    if entry.slot then return false, "already-equipped" end
    local refs, why = saved_preset_references(entry.gear_id)
    if not refs then return false, "preset-visibility:" .. tostring(why) end
    if #refs > 0 then return false, "already-used-in-saved-preset" end
    return true
end

-- HOTFIX37: repair an already-equipped HOTFIX36 Curio only when another
-- saved preset still explicitly identifies the former Curio in the SAME slot.
-- All viable saved sources must share one complete 3xT4 template. Different
-- loadout builds are ambiguous; in that case there is NO automatic write.
function Lifecycle.resolve_equipped_curio_template37(inventory, equipped)
    if not inventory or not equipped or not equipped.slot or not equipped.is_godroll
        or tonumber(equipped.rarity) ~= GODROLL_MAX_RARITY
        or (tonumber(equipped.t4_perks) or 0) >= 3 then return nil, "not-incomplete-equipped-final" end
    local current_perks = equipped.item and equipped.item.perks
    if type(current_perks) ~= "table" or #current_perks ~= 3 then return nil, "missing-current-perks" end
    for index = 1, 3 do if not trait_at(current_perks, index) then return nil, "unknown-current-perk" end end
    local presets = profile_presets_snapshot()
    if not presets then return nil, "saved-preset-snapshot-unavailable" end
    local selected, first_template, found = nil, nil, 0
    for _, preset in pairs(presets) do
        if type(preset) == "table" then
            local a, b = preset_slot_ids(preset, equipped.slot)
            -- Never infer a historical source when two saved slot
            -- representations disagree: this is stale/ambiguous metadata.
            if a ~= nil and b ~= nil and tostring(a) ~= tostring(b) then
                return nil, "conflicting-saved-preset-slot-ids"
            end
            local id = a or b
            local old = id and inventory.by_id and inventory.by_id[tostring(id)]
            if old and tostring(old.gear_id) ~= tostring(equipped.gear_id)
                and old.primary_trait == equipped.primary_trait
                and (tonumber(old.primary_value) or 0) < (tonumber(equipped.primary_value) or 0)
                and tonumber(old.t4_perks) == 3 then
                local pattern = CurioT436.source_template(old, trait_at)
                if pattern then
                    if first_template then
                        for i = 1, 3 do
                            if pattern[i].id ~= first_template[i].id then
                                return nil, "multiple-conflicting-saved-templates"
                            end
                        end
                    else
                        first_template = pattern
                    end
                    found = found + 1
                    if not selected or (tonumber(old.primary_value) or 0) > (tonumber(selected.primary_value) or 0) then
                        selected = old
                    end
                end
            end
        end
    end
    if not selected then return nil, "no-saved-old-curio-for-same-slot" end
    return selected, "verified-saved-slot-sources=" .. tostring(found)
end

-- Revalidation for the *already equipped* historical HOTFIX36 case. Allow
-- in-place repair only in its exact current slot and only while the named
-- source remains assigned in a saved preset. Other preset references to the
-- destination prevent changing a different build's shared physical Curio.
function Lifecycle.equipped_curio_clone_guard37(candidate, slot, old_id)
    if not candidate or candidate.slot ~= slot or not candidate.is_godroll
        or tonumber(candidate.rarity) ~= GODROLL_MAX_RARITY then
        return false, "current-equipped-slot-changed"
    end
    local old_refs, old_why = saved_preset_references(old_id)
    if not old_refs then return false, "old-reference-visibility:" .. tostring(old_why) end
    local found_old = false
    for _,ref in ipairs(old_refs) do
        if ref.slot == slot then found_old = true break end
    end
    if not found_old then return false, "source-no-longer-referenced-in-slot" end
    local target_refs, target_why = saved_preset_references(candidate.gear_id)
    if not target_refs then return false, "target-reference-visibility:" .. tostring(target_why) end
    local active
    if type(ProfileUtils.get_active_profile_preset_id) == "function" then
        local ok, value = pcall(ProfileUtils.get_active_profile_preset_id)
        if ok and value ~= nil then active = tostring(value) end
    end
    local active_target_present = false
    for _,ref in ipairs(target_refs) do
        if not active or tostring(ref.preset_id) ~= active or ref.slot ~= slot then
            return false, "candidate-shared-with-other-saved-loadout"
        end
        active_target_present = true
    end
    -- Being equipped does not establish which loadout requested this Curio.
    -- For historical repair, require a matching reference from the active
    -- saved loadout as well as the old source in another saved loadout.
    if not active_target_present then
        return false, "candidate-not-in-active-saved-loadout"
    end
    return true, "historical-equipment-source-verified"
end

local function restore_curio_t4_perks(mod, token, curio_store, new_gear_id, old_entry)
    if not old_entry or not old_entry.gear_id then return Promise.resolved(false, "no-explicit-old-Curio") end
    return CurioT436.clone(mod, token, curio_store, old_entry.gear_id, new_gear_id, {
        Promise=Promise, current_character_id=current_character_id,
        context_is_current=context_is_current, refresh_curio_inventory=refresh_curio_inventory,
        trait_at=trait_at, replace_curio_perk=replace_curio_perk,
        preflight_curio_batch=Lifecycle.preflight_curio_copy37,
        safe_candidate_for_clone=Lifecycle.curio_clone_candidate_guard37,
    })
end

local function curio_better_than(candidate, current)
    -- HOTFIX51: never replace a temporary Curio with another temporary roll.
    -- Only the final GodRoll is permitted to trigger a paid T4 perk clone.
    if not candidate or candidate.is_godroll ~= true then return false end
	if not candidate or not current or candidate.primary_trait ~= current.primary_trait then return false end
	local cv, ov = tonumber(candidate.primary_value) or 0, tonumber(current.primary_value) or 0
	if cv ~= ov then return cv > ov end
	if candidate.is_godroll ~= current.is_godroll then return candidate.is_godroll == true end
	if candidate.t4_perks > current.t4_perks and
		general_has_targets(candidate.item and candidate.item.perks,
			all_t4_targets(current.item and current.item.perks)) then return true end
	return false
end

local function progressive_curio_equip_safe(candidate, current)
	if not candidate or not current then return false end
	-- HOTFIX28: a genuinely stronger *owned* roll is eligible for preparation
	-- even when its current rarity/perks are worse. Preserve the old T4s on
	-- the new item BEFORE equipping. Nothing is spent on a weaker candidate.
	if current.is_godroll and not candidate.is_godroll and candidate.primary_value<=current.primary_value then return false end
	return true
end

local function curio_preparation_needed28(candidate, current)
    local targets, reason = CurioT436.source_template(current, trait_at)
    if not targets then return false, tonumber(candidate and candidate.rarity) or 1, 0, reason end
    if not candidate or candidate.primary_trait ~= current.primary_trait then
        return false, tonumber(candidate and candidate.rarity) or 1, 0, "primary-trait-mismatch"
    end
    -- All three old TYPES, in their original slots, at Tier IV. Even if
    -- the candidate already rolled its own unrelated Tier IV, overwrite it.
    local must_copy = not CurioT436.full_copy(current, candidate, trait_at)
    local rarity = tonumber(candidate.rarity) or 1
    local target_rarity = (must_copy or rarity < (tonumber(current.rarity) or 1))
        and GODROLL_MAX_RARITY or rarity
    return must_copy, target_rarity, 3, nil
end

local function prepare_owned_curio28(mod, token, curio_store, candidate, current)
    if not Lifecycle.curio_policy60.allow_automatic_traits59() then
        return Promise.resolved(false, 'CURIO_LEGACY_PREPARATION_DISABLED68')
    end
	if not context_is_current(mod, token) then return Promise.resolved(false, 'cancelled') end
    -- HOTFIX65: no backend mutation may start from a loose, historical or
    -- partially levelled Curio. This is the EARLIEST paid-path boundary.
    if not current or type(current.slot)~='string'
        or not current.slot:match('^slot_attachment_[123]$')
        or not candidate or candidate.slot ~= nil then
        return Promise.resolved(false,'source-not-actively-equipped')
    end
    local exact,source_reason=CurioT436.source_template(current,trait_at)
    if not exact then
        curio_trace27(mod,'HOTFIX65-source-rejected',tostring(source_reason))
        return Promise.resolved(false,'source-not-full-T4:'..tostring(source_reason))
    end
    if candidate.primary_trait~=current.primary_trait or
        tonumber(candidate.primary_value)==nil or tonumber(current.primary_value)==nil or
        tonumber(candidate.primary_value)<=tonumber(current.primary_value) then
        return Promise.resolved(false,'not-a-strict-primary-upgrade')
    end
    if mod:get('automatic_curio_complete_final_t4') == false then
        return Promise.resolved(false, 'clone-disabled')
    end
    if candidate.is_godroll ~= true or tonumber(candidate.rarity) ~= GODROLL_MAX_RARITY then
        return Promise.resolved(false, "verified_manual_transcendent_godroll_required")
    end
	local must_copy, target_rarity, target_count, conflict = curio_preparation_needed28(candidate, current)
	if conflict then return Promise.resolved(false, 'unmergeable_'..tostring(conflict)) end
    if must_copy then
        local eligible, why = Lifecycle.curio_clone_candidate_guard37(candidate)
        if not eligible then return Promise.resolved(false, 'protected_candidate_'..tostring(why)) end
    end
	curio_trace27(mod, 'CLONE37-PREP', string.format('candidate=%s primary=%s value=%.2f rarity=%s->%s source_perks=%d copy=%s',
		tostring(candidate.gear_id):sub(-8),tostring(candidate.primary_trait),tonumber(candidate.primary_value) or 0,
		tostring(candidate.rarity),tostring(target_rarity),target_count,tostring(must_copy)))
	local prepare=Promise.resolved(true, 'no-rarity-change')
	if candidate.rarity<target_rarity then
		prepare=ensure_curio_rarity(mod, token, curio_store, candidate.gear_id, target_rarity)
	end
	return prepare:next(function(ready, reason)
		if not ready then
			curio_trace27(mod,'PREP28-blocked',string.format('candidate=%s step=%s',tostring(candidate.gear_id):sub(-8),tostring(reason)))
			return false, 'rarity_'..tostring(reason)
		end
		if not must_copy then return true, 'already-preserved' end
		return restore_curio_t4_perks(mod, token, curio_store, candidate.gear_id, current)
	end)
end

local function choose_curio_replacement(curio_store, inventory, current, loadout_only)
	local candidates = {}
	for _, entry in ipairs(inventory.by_primary[current.primary_trait] or {}) do
		if entry.gear_id ~= current.gear_id
            and Lifecycle.curio_policy60.can_clone_verified(entry)
			and not entry.slot
			-- A Curio referenced by another saved loadout can be safely upgraded
			-- and equipped without removing its existing preset references. We
			-- independently preserve its T4 multiset (HOTFIX29).
			and curio_better_than(entry, current)
			and progressive_curio_equip_safe(entry, current) then
			candidates[#candidates + 1] = entry
		end
	end
	table.sort(candidates, function(left, right)
		if left.primary_value ~= right.primary_value then return left.primary_value > right.primary_value end
		if left.is_godroll ~= right.is_godroll then return left.is_godroll == true end
		if left.t4_perks ~= right.t4_perks then return left.t4_perks > right.t4_perks end
		if left.rarity ~= right.rarity then return left.rarity > right.rarity end
		return left.item_level > right.item_level
	end)
	return candidates[1]
end

-- HOTFIX30: migrate every non-conflicting saved reference independently.
-- One preset already using the new physical Curio in another slot must not
-- prevent other presets (especially the currently active one) from updating.
function Lifecycle.curio_preset_write_allowed31(mod,preset,slot)
    if mod and type(mod.get)=='function' and mod:get('automatic_curio_allow_manual_preset_migration31')==true then
        return true,'EXPLICIT_MANUAL_PRESET_OPT_IN'
    end
    if type(preset)~='table' then return false,'PRESET_AUTHORITY_UNKNOWN' end
    local manual=type(preset.penance_advisor_manual_curios)=='table' and preset.penance_advisor_manual_curios[slot] or nil
    if manual~=nil then return false,'MANUAL_PRESET_PROTECTED' end
    local automatic=type(preset.penance_advisor_auto_curios)=='table' and preset.penance_advisor_auto_curios[slot] or nil
    local current=select(1,preset_slot_ids(preset,slot)) or select(2,preset_slot_ids(preset,slot))
    return automatic~=nil and tostring(automatic)==tostring(current),'AUTOMATION_PROVENANCE_REQUIRED'
end

local function migrate_curio_presets29(mod,old_id,new_id)
	local refs,why=saved_preset_references(old_id)
	if not refs then return 0,"references_"..tostring(why) end
	if #refs==0 then return 0,"no_saved_references" end
	local presets=profile_presets_snapshot()
	if not presets then return 0,"preset_snapshot_unavailable" end
	local indexed={}
	for key,preset in pairs(presets) do
		if type(preset)=="table" then indexed[tostring(preset_id_of(preset,key))]=preset end
	end
	local active_id=nil
	if type(ProfileUtils.get_active_profile_preset_id)=="function" then
		local ok,value=pcall(ProfileUtils.get_active_profile_preset_id)
		if ok and value~=nil then active_id=tostring(value) end
	end
	table.sort(refs,function(a,b)
		local aa=tostring(a.preset_id)==active_id
		local bb=tostring(b.preset_id)==active_id
		if aa~=bb then return aa end
		if tostring(a.preset_id)~=tostring(b.preset_id) then return tostring(a.preset_id)<tostring(b.preset_id) end
		return tostring(a.slot)<tostring(b.slot)
	end)
	local safe,used,collisions={}, {},0
	for _,ref in ipairs(refs) do
		local preset=indexed[tostring(ref.preset_id)]
		local slot=ref.slot
		local valid=preset and (slot=="slot_attachment_1" or slot=="slot_attachment_2" or slot=="slot_attachment_3")
            and Lifecycle.curio_preset_write_allowed31(mod,preset,slot)
		if valid and not used[tostring(ref.preset_id)] then
			for _,other_slot in ipairs(CURIO_SLOTS) do
				if other_slot~=slot then
					local first,second=preset_slot_ids(preset,other_slot)
					if tostring(first or "")==tostring(new_id) or tostring(second or "")==tostring(new_id) then valid=false end
				end
			end
		end
		if valid then
			safe[#safe+1]=ref
			used[tostring(ref.preset_id)]=true
		else
			collisions=collisions+1
		end
	end
	if #safe==0 then return 0,collisions>0 and "same_curio_two_slots" or "no_safe_references" end
	local tx={old_gear_id=tostring(old_id),new_gear_id=tostring(new_id),refs=safe}
	local ok,write_reason=write_preset_reference_transaction(safe,new_id)
	if not ok or not verify_preset_reference_transaction(tx,new_id) then
		local rolled=write_preset_reference_transaction(safe,old_id)
		if not rolled or not verify_preset_reference_transaction(tx,old_id) then return 0,"rollback_unverified" end
		return 0,"migration_failed_rolled_back:"..tostring(write_reason)
	end
	-- PenanceAdvisor's cached auto/manual pins must follow native preset writes.
	for _,ref in ipairs(safe) do
		local preset=indexed[tostring(ref.preset_id)]
		if preset then
			for _,field in ipairs({"penance_advisor_auto_curios","penance_advisor_manual_curios"}) do
				local pins=type(preset[field])=="table" and preset[field] or nil
				if pins and tostring(pins[ref.slot] or "")==tostring(old_id) then pins[ref.slot]=tostring(new_id) end
			end
		end
	end
	queue_profile_save()
	return #safe,collisions>0 and ("migrated_verified_pins_synced skipped_collisions="..tostring(collisions)) or "migrated_verified_pins_synced"
end

local function replace_one_equipped_curio(mod, token, curio_store, replacement_guard)
	if not context_is_current(mod, token) then return Promise.resolved(false) end
	return refresh_curio_inventory(curio_store):next(function(inventory)
		local _, loadout_only, favorites = curio_protection_sets(curio_store, inventory)
		if not loadout_only then
			curio_trace27(mod,'PREP28-blocked','protection-unavailable')
			return false
		end
		local equipped = {}
		for _, entry in ipairs(inventory.all) do if entry.slot then equipped[#equipped + 1] = entry end end
		table.sort(equipped, function(left, right)
			if left.is_godroll ~= right.is_godroll then return left.is_godroll ~= true end
			if left.primary_value ~= right.primary_value then return left.primary_value < right.primary_value end
			return left.item_level < right.item_level
		end)
		for _, current in ipairs(equipped) do
			local candidate = choose_curio_replacement(curio_store, inventory, current, loadout_only)
			if candidate and (mod:get("automatic_non_godroll_migration32")~=true or current.is_godroll==true) then
				local candidate_id,old_id,slot=candidate.gear_id,current.gear_id,current.slot
				-- No equipment mutation before the candidate is actually prepared.
				return prepare_owned_curio28(mod, token, curio_store, candidate, current):next(function(prepared, reason)
					if not prepared then
                        replacement_guard.abort_cleanup = true -- old stays equipped, partial spare is never discarded
						curio_trace27(mod,'CLONE37-deferred',string.format('slot=%s candidate=%s reason=%s old_kept=true',tostring(slot),tostring(candidate_id):sub(-8),tostring(reason)))
						return false
					end
					-- Fresh topology/ownership validation after asynchronous crafting.
					return refresh_curio_inventory(curio_store):next(function(fresh)
						local new_candidate=fresh.by_id[tostring(candidate_id)]
						local old=fresh.by_id[tostring(old_id)]
						local _, protected_loadout, fresh_favorites=curio_protection_sets(curio_store, fresh)
						local targets=old and CurioT436.source_template(old, trait_at) or {}
						if not context_is_current(mod, token) or not new_candidate or not old or old.slot~=slot or new_candidate.slot
							or not protected_loadout
							or not curio_better_than(new_candidate, old)
							or not CurioT436.full_copy(old, new_candidate, trait_at) then
							replacement_guard.abort_cleanup = true
                            curio_trace27(mod,'CLONE37-blocked','exact-readback-failed slot='..tostring(slot))
							return false
						end
						-- A Favorite stays Favorite even when the Curio is upgraded
						-- and promoted to the active slot.
						local curio_favorite=Promise.resolved(true)
						if fresh_favorites and fresh_favorites[old_id] then
							curio_favorite=set_item_favorite(candidate_id,true):next(function(ok)
								if not ok then return false end
								return refresh_curio_inventory(curio_store):next(function(probe)
									local _,_,probe_favorites=curio_protection_sets(curio_store,probe)
									return probe_favorites and probe_favorites[candidate_id]==true or false
								end)
							end):catch(function() return false end)
						end
						return curio_favorite:next(function(pref_ok)
							-- Marking Favorite is best-effort. A missing/failed favorite transfer
							-- must NEVER veto an otherwise safe, verified equipment upgrade.
							-- The old favorite remains owned until every preset is reconciled.
							if not pref_ok then
								curio_trace27(mod,'PREP30-favorite','transfer-unverified; equipment-upgrade-continues')
							end
							replacement_guard.attempted=true
							replacement_guard.old_gear_id=old_id
						replacement_guard.new_gear_id=candidate_id
						replacement_guard.slot=slot
						return equip_item(slot,new_candidate):next(function()
							return verify_equipped(slot,candidate_id):next(function(confirmed)
								if not confirmed then
									replacement_guard.abort_cleanup=true
									curio_trace27(mod,'PREP28-uncertain','equip-unverified cleanup-blocked')
									return false
								end
								replacement_guard.confirmed=true
								replacement_guard.attempted=false
								refresh_after_mutation()
								curio_trace27(mod,'PREP29-equipped',string.format('slot=%s primary=%s before=%.2f after=%.2f rarity=%s t4_preserved=%d shared=%s',
									tostring(slot),tostring(old.primary_trait),tonumber(old.primary_value) or 0,
									tonumber(new_candidate.primary_value) or 0,tostring(new_candidate.rarity),#targets,
									tostring(protected_loadout[candidate_id]==true)))
								local migrate_ok,migrated,why_migrated=pcall(migrate_curio_presets29,mod,old_id,candidate_id)
								if not migrate_ok then why_migrated='exception';migrated=0 end
								if why_migrated=='rollback_unverified' or why_migrated=='exception' then
									replacement_guard.abort_cleanup=true
								end
								curio_trace27(mod,'PREP29-presets',string.format('old=%s new=%s migrated=%d outcome=%s old_retained=true',
									old_id:sub(-8),candidate_id:sub(-8),tonumber(migrated) or 0,tostring(why_migrated)))
								return true
							end)
						end):catch(function(error_value)
							replacement_guard.abort_cleanup=true
							curio_trace27(mod,'PREP28-uncertain','equip-error cleanup-blocked '..tostring(error_value):sub(1,120))
							return false
						end)
					end) -- curio favorite transfer
					end)
				end):catch(function(error_value)
					replacement_guard.abort_cleanup = true
                    curio_trace27(mod,'CLONE37-uncertain','preparation-error '..tostring(error_value):sub(1,120))
					return false
				end)
			end
		end
		return false
	end)
end

local function auto_replace_curios(mod, token, curio_store, replacement_guard)
	local count = 0
	local function step()
		if count >= MAX_CURIO_REPLACEMENTS_PER_PASS or replacement_guard.abort_cleanup or not context_is_current(mod, token) then return Promise.resolved(count) end
		local previous_status27=curio_status27
		return replace_one_equipped_curio(mod, token, curio_store, replacement_guard):next(function(changed)
			if not changed then
				if curio_status27==previous_status27 then curio_trace27(mod,"no-curio-change","scope=owned-better-candidates PREP29") end
				return count
			end
			count = count + 1
			return step()
		end)
	end
	return step()
end

-- HOTFIX28: Existing (not only newly bought) equipped final-roll Curios receive
-- missing rarity steps, one verified backend step at a time. This also supports
-- the highest owned progressive Curio if no better natural primary remains. Resource reserve,
-- native gadget recipe and inventory readback are enforced in the existing
-- curio_upgrade_rarity_once; do not upgrade every lower-roll spare.
local function upgrade_equipped_curios28(mod, token, curio_store)
    -- Rarity is owned exclusively by the persisted Consecration queue. It
    -- discovers all verified account items; never dispatch a second upgrade here.
    return Promise.resolved(0)
end

local function curio_target_count(mod)
	return math.max(0, math.min(10, math.floor(tonumber(mod:get("automatic_curio_owned_target_per_stat")) or 3)))
end

local function curio_cleanup_candidate(mod, curio_store, inventory,include_report31,excluded111,cursor111)
    Lifecycle.last_curio_report31=nil
    local target = curio_target_count(mod)
    if target <= 0 or inventory.complete111==false then return nil end
    local _, loadout_only, favorites = curio_protection_sets(curio_store, inventory)
    if not loadout_only or not favorites then return nil end
    -- Query master catalogue rather than treating the owned variants as ALL
    -- variants. Missing master cache always locks pre-completion Wounds.
    local policy51 = curio_store and curio_store.curio_collection51
    if not policy51 then return nil end
    local catalogue = nil
    if type(curio_store.native_curio_catalogue51) == "function" then
        local success, result = pcall(curio_store.native_curio_catalogue51)
        if success then catalogue = result end
    end
    local gate = { target=target, catalogue=catalogue, godroll_variants={} }
    local variants = {}
    for _, entry in ipairs(inventory.all) do
        if entry.is_godroll and entry.primary_trait and entry.variant_id then
            local by_trait = variants[entry.primary_trait] or {}
            variants[entry.primary_trait] = by_trait
            by_trait[entry.variant_id] = (by_trait[entry.variant_id] or 0) + 1
        end
    end
    gate.godroll_variants[tostring(current_character_id())] = variants
    local unlocked = policy51.wounds_unlocked(gate, tostring(current_character_id()))
    inventory.catalogue=catalogue
    local candidate
    if include_report31==true then
        local report=policy51.evaluate31(inventory,target,unlocked,loadout_only,favorites,true,mod:get("automatic_non_godroll_migration32")==true)
        Lifecycle.last_curio_report31=report
        candidate=report.candidate
    else candidate=policy51.cleanup_candidate(inventory,target,unlocked,loadout_only,favorites,mod:get("automatic_non_godroll_migration32")==true,excluded111,cursor111) end
    return candidate, candidate and "type-level-three-slot-surplus-native-template-collection-protected" or nil
end

local function cleanup_curio_progression(mod, token, curio_store, snapshot, before_write)
	local operations = 0
    local attempted=false
    local scope=Lifecycle.menu56
    local owner=current_character_id()
    local function current()
        return owner~=nil and owner==current_character_id() and context_is_current(mod,token)
            and mod:get('automatic_curio_godroll_cleanup_weaker_copies')==true
            and not CurioT436.outstanding(mod,owner)
    end
	local function step()
		if operations >= (before_write and 1 or MAX_CURIO_CLEANUP_OPERATIONS_PER_PASS) or not current() then return Promise.resolved(operations) end
        local raw109=snapshot and snapshot.gear
        local read=snapshot and Promise.resolved(build_curio_inventory(curio_store,snapshot,owner)) or refresh_curio_inventory(curio_store)
        snapshot=nil
		return read:next(function(inventory)
            if not current() then return operations end
            local excluded111={}
            local saved,account=Lifecycle.native85.account_scope85()
            local cursor=Lifecycle.curio_cursor111
            local cursor111=cursor and cursor.owner==owner and cursor.account==account and cursor.saved==saved
                and cursor.token==token and cursor.id or nil
            local candidate,reason
            for i=1,8 do
                candidate,reason=curio_cleanup_candidate(mod,curio_store,inventory,false,excluded111,cursor111)
                if not candidate then return operations end
                if not before_write or not raw109 or not mod.disposal_block109('SELL',owner,{candidate.gear_id},raw109,nil,true) then break end
                cursor111=tostring(candidate.gear_id)
                Lifecycle.curio_cursor111={owner=owner,account=account,saved=saved,token=token,id=cursor111}
                excluded111[candidate.gear_id]=true;candidate=nil
            end
            if not candidate then return operations end
			return refresh_curio_inventory(curio_store):next(function(fresh)
                    if not current() then return operations end
					local confirmed = fresh.by_id[tostring(candidate.gear_id)]
					local _, loadout_only = curio_protection_sets(curio_store, fresh)
					if not confirmed or confirmed.slot or not loadout_only or loadout_only[confirmed.gear_id] then return operations end
					local still, still_reason = curio_cleanup_candidate(mod, curio_store, fresh,false,excluded111,cursor111)
					if not still or tostring(still.gear_id) ~= tostring(confirmed.gear_id) then return operations end
					local function preflight_curio31(ids,raw_gear)
                        if not current() then
                            return false,'CURIO_CONTEXT_OR_SETTING_CHANGED'
                        end
                        local pm=Managers and Managers.player
                        local player=Lifecycle.native85.local_player85(pm)
                        local profile=scope and scope.profile() or not scope and player and type(player.profile)=='function' and player:profile()
                        if type(profile)~='table' or tostring(profile.character_id or profile.characterId or '')~=owner then
                            return false,'CURIO_OWNER_UNVERIFIED'
                        end
                        -- This is the fresh GearService GET inside delete_verified,
                        -- after its yield and immediately before native DELETE.
                        local latest=build_curio_inventory(curio_store,{gear=raw_gear,profiles={profile}},owner)
                        local item=latest.by_id[tostring(confirmed.gear_id)]
                        if not item or item.is_godroll~=false or item.primary_trait~=confirmed.primary_trait
                            or item.variant_id~=confirmed.variant_id then return false,'CURIO_IDENTITY_OR_GODROLL_CHANGED' end
                        local candidate=curio_cleanup_candidate(mod,curio_store,latest,false,excluded111,cursor111)
                        if not candidate or tostring(candidate.gear_id)~=tostring(confirmed.gear_id) then
                            return false,'CURIO_TYPE_QUOTA_OR_PROTECTION_CHANGED'
                        end
                        return true
                    end
                    if before_write and not before_write('DIRECT_CURIO_SALE103') then return operations end
                    attempted=true
					return discard(confirmed,preflight_curio31,nil,true):next(function()
						operations = operations + 1
						log_diagnostic(mod,'CURIO31 SETTLED gear_id='..tostring(confirmed.gear_id)..' native_ack=true absence_readback=true')
						log_diagnostic(mod, string.format("Curio cleanup discarded %s (%s).", tostring(confirmed.gear_id), tostring(still_reason or reason)))
						return step()
					end):catch(function() return operations end)
			end)
		end)
	end
    if before_write then
        return step():next(function(sold) return {sold=sold,attempted=attempted} end)
    end
	return step()
end

-- Active-best weapon policy ------------------------------------------------------------
-- The currently equipped weapon in a family should be the highest-Power strict gold #1
-- GodRoll that can be made build-compatible.  Mk is allowed to rotate in the hub; the
-- collection invariant is handled separately by mark reconciliation/pending replacement.

local function auto_equip_active_best_weapon(mod, token, curio_store, slot, replacement_guard)
	if not context_is_current(mod, token) then return Promise.resolved(false) end
	return refresh_inventory(curio_store):next(function(inventory)
		local current_id = profile_slot_gear_id(inventory.profile, slot)
		local current = current_id and inventory.by_id[tostring(current_id)] or nil
		if not current or not current.family then return false end
        if mod:get("automatic_non_godroll_migration32")==true and not current.is_godroll then return false end
		local candidate = Lifecycle.canonical_weapon43(curio_store,inventory,current.weapon_template,current.family)
		-- HOTFIX52: a lower-Power strict GodRoll of the CURRENT Mk takes precedence
		-- over a higher-Power ordinary trash copy; no cross-Mk change is needed.
		local same_mk_strict
		for _, entry in ipairs(inventory.by_family[current.family] or {}) do
			if entry.weapon_template == current.weapon_template
				and entry.gear_id ~= current.gear_id
				and verified_plain_trash_with_strict_keeper52(curio_store, inventory, current, entry)
				and better_strict_entry(entry, same_mk_strict) then
				same_mk_strict = entry
			end
		end
		if same_mk_strict and candidate and same_mk_strict.gear_id~=candidate.gear_id then same_mk_strict=nil end
		if not candidate or candidate.gear_id == current.gear_id then return false end
		local replacing_plain_trash_same_mk = same_mk_strict ~= nil and candidate == same_mk_strict
		local current_strict = bestdump_for_template(curio_store, current.item, inventory.profile, current.weapon_template) ~= nil
		if current_strict then return false end -- all strict reference changes use durable migration

		-- HOTFIX110: active-best only changes the active equipped slot. It does
		-- not migrate saved preset references, so it must not copy T4 or
		-- Consecrate a candidate just for an ordinary equipment rotation.
		local _, loadout_only = protection_sets(curio_store, inventory, current_character_id())
		if not loadout_only then return false end
		-- An ordinary active-slot rotation is NOT a saved-preset replacement.
		-- Never spend on copying. If the source is saved in any preset, do
		-- not silently degrade its active T4 build either: defer the rotation
		-- until a true preset-migrating replacement handles preservation.
		local source_saved, source_reason = Lifecycle.weapon_t4_state110(inventory,current.gear_id)
		if source_saved == nil then
			log_diagnostic(mod,"WEAPON110 active-best deferred: source topology "..tostring(source_reason))
			return false
		end
		if source_saved then
			local perks = t4_targets(current.item and current.item.perks)
			local blessings = t4_targets(current.item and current.item.traits)
			if not has_trait_targets(candidate.item.perks,perks)
				or not has_trait_targets(candidate.item.traits,blessings) then
				pending_weapon_targets[tostring(current.gear_id)] = true
				return false
			end
		end
		local preparation = Promise.resolved(true, "equip_only_no_t4_copy")
		return preparation:next(function(ready, reason)
			if not ready then
				pending_weapon_targets[tostring(current.gear_id)] = true
				log_diagnostic(mod, string.format("Active-best weapon pending in %s: %s Power %d -> %s Power %d (%s).", tostring(slot), tostring(current.weapon_template), tonumber(current.item_level) or 0, tostring(candidate.weapon_template), tonumber(candidate.item_level) or 0, tostring(reason)))
				return false
			end
			replacement_guard.attempted = true
			replacement_guard.old_gear_id = current.gear_id
			replacement_guard.new_gear_id = candidate.gear_id
			replacement_guard.slot = slot
			return equip_item(slot, candidate):next(function()
				return verify_equipped(slot, candidate.gear_id):next(function(confirmed)
					if not confirmed then replacement_guard.abort_cleanup = true return false end
					replacement_guard.confirmed = true
					replacement_guard.attempted = false
					pending_weapon_targets[tostring(current.gear_id)] = nil
					refresh_after_mutation()
					log_diagnostic(mod, string.format("Active-best weapon equipped in %s: %s Power %d -> %s Power %d.", tostring(slot), tostring(current.weapon_template), tonumber(current.item_level) or 0, tostring(candidate.weapon_template), tonumber(candidate.item_level) or 0))
					return true
				end)
			end):catch(function(error_value)
				replacement_guard.abort_cleanup = true
				log_info(mod, "Active-best equip failed safely; old weapon kept: " .. tostring(error_value))
				return false
			end)
		end)
	end)
end

local function trait_group_all_t4(traits)
	for index = 1, 2 do
		local trait = trait_at(traits, index)
		if not trait or tonumber(trait.rarity) ~= 4 then
			return false
		end
	end
	return true
end

local function weapon_has_full_t4(item)
	return type(item) == "table"
		and trait_group_all_t4(item.perks)
		and trait_group_all_t4(item.traits)
end

local function entry_is_strict_gold_godroll(curio_store, inventory, entry)
	return entry ~= nil
		and entry.item ~= nil
		and entry.weapon_template ~= nil
		and bestdump_for_template(curio_store, entry.item, inventory and inventory.profile, entry.weapon_template) ~= nil
end

local function next_expertise_target(power)
	local current = math.max(0, math.floor((tonumber(power) or 0) + 0.0001))
	if current >= 500 then
		return nil
	end
	return math.min(500, math.floor(current / 10) * 10 + 10)
end

local function expertise_step_cost(from_power, to_power)
	local costs = type(ReplacementPolicy) == "table"
		and type(ReplacementPolicy.weapon_cost_table) == "function"
		and ReplacementPolicy.weapon_cost_table() or nil
	if type(costs) ~= "table" or type(ReplacementPolicy.expertise_costs) ~= "function" then
		return nil
	end
	local quoted = ReplacementPolicy.expertise_costs(costs, from_power, to_power)
	if type(quoted) ~= "table" then
		return nil
	end
	return {
		credits = round(quoted.credits),
		plasteel = round(quoted.plasteel),
		diamantine = round(quoted.diamantine),
	}
end

local function add_weapon_expertise_to(gear_id, displayed_target)
	local crafting = Managers and Managers.data_service and Managers.data_service.crafting
	if not crafting or type(crafting.add_weapon_expertise) ~= "function" then
		return rejected("weapon expertise API unavailable")
	end
	if type(Items.get_expertise_multiplier) ~= "function" then
		return rejected("expertise multiplier unavailable")
	end
	local ok, multiplier = pcall(Items.get_expertise_multiplier)
	multiplier = ok and tonumber(multiplier) or nil
	if not multiplier or multiplier <= 0 then
		return rejected("expertise multiplier invalid")
	end
	return call_method(crafting, crafting.add_weapon_expertise, tostring(gear_id), tonumber(displayed_target) / multiplier)
end

local function entry_is_equipped(inventory, entry)
	if not inventory or not inventory.profile or not entry then return false end
	for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
		local id = profile_slot_gear_id(inventory.profile, slot)
		if id ~= nil and tostring(id) == tostring(entry.gear_id) then
			return true
		end
	end
	return false
end

local function auto_empower_entry_once(mod, token, curio_store, gear_id, minimum_power, mode, required_slot)
	if not context_is_current(mod, token) then return Promise.resolved(false, "cancelled") end
	if pending_weapon_targets[tostring(gear_id)] then return Promise.resolved(false, "pending_replacement") end
	return refresh_inventory(curio_store):next(function(inventory)
		local entry = inventory.by_id[tostring(gear_id)]
		if not entry then return false, "missing" end
		if not entry_is_strict_gold_godroll(curio_store, inventory, entry) then return false, "not_strict_godroll" end
        local trait_only=Lifecycle.h40_117.trait_only_hold59({archetype=entry.archetype or archetype_name(inventory.profile),
            template=entry.weapon_template,item=entry.item})
            and Lifecycle.cleanup_safety28.h40_pending_reason34(mod,entry.character_id or current_character_id(),entry.gear_id)==nil
        if not trait_only and not weapon_has_full_t4(entry.item) then return false,"not_full_t4" end
		if entry.item.item_type ~= "WEAPON_RANGED" and entry.item.item_type ~= "WEAPON_MELEE" then return false, "not_weapon" end

		if mode == "equipped" then
			local equipped_id = required_slot and profile_slot_gear_id(inventory.profile, required_slot) or nil
			if equipped_id == nil or tostring(equipped_id) ~= tostring(entry.gear_id) then return false, "no_longer_equipped" end
		elseif mode == "inventory" and entry_is_equipped(inventory, entry) then
			return false, "became_equipped"
		end

		local power = math.floor((tonumber(entry.item_level) or item_level(entry.item) or 0) + 0.5)
		if power >= 500 then return false, "done" end
		if power < (tonumber(minimum_power) or 0) then return false, "below_min_power" end
		local target = next_expertise_target(power)
		if not target or target <= power then return false, "done" end
		local cost = expertise_step_cost(power, target)
		if not cost then return false, "cost_unavailable" end

		return combined_wallets():next(function(wallet)
			if not smart_spend_allowed(wallet, cost, true) then return false, "funds" end
			local before = power
			return add_weapon_expertise_to(entry.gear_id, target):next(function()
				refresh_after_mutation()
				return refresh_inventory(curio_store):next(function(fresh)
					local updated = fresh.by_id[tostring(entry.gear_id)]
					local after = updated and math.floor((tonumber(updated.item_level) or item_level(updated.item) or 0) + 0.5) or 0
					if not updated or after <= before or after < target then
						return false, "not_confirmed"
					end
					log_diagnostic(mod, string.format(
						"Auto-Empower %s %s: Power %d -> %d, spent %d Plasteel / %d Diamantine / %d credits; 150k Dockets / 2500 material reserves preserved.",
						tostring(mode), tostring(updated.gear_id), before, after,
						tonumber(cost.plasteel) or 0, tonumber(cost.diamantine) or 0, tonumber(cost.credits) or 0
					))
					return true, "upgraded"
				end)
			end)
		end)
	end):catch(function(error_value)
		log_info(mod, "Auto-Empower step stopped safely: " .. tostring(error_value))
		return false, "error"
	end)
end

local function auto_empower_until_blocked(mod, token, curio_store, gear_id, minimum_power, mode, required_slot, budget)
	local function step(count)
		if not context_is_current(mod, token) then return Promise.resolved(count, "cancelled") end
		if (tonumber(budget.steps) or 0) >= AUTO_EMPOWER_MAX_STEPS_PER_PASS then return Promise.resolved(count, "pass_limit") end
		return auto_empower_entry_once(mod, token, curio_store, gear_id, minimum_power, mode, required_slot):next(function(changed, reason)
			if not changed then return count, reason end
			budget.steps = (tonumber(budget.steps) or 0) + 1
			return step(count + 1)
		end)
	end
	return step(0)
end

local function both_equipped_weapons_at_500(inventory)
	if not inventory or not inventory.profile then return false end
	for _, slot in ipairs({ "slot_secondary", "slot_primary" }) do
		local id = profile_slot_gear_id(inventory.profile, slot)
		local entry = id and inventory.by_id[tostring(id)] or nil
		if not entry or (tonumber(entry.item_level) or item_level(entry.item) or 0) < 500 then
			return false
		end
	end
	return true
end

function Lifecycle.auto_empower_weapons107(mod, token, curio_store, purchase_phase_complete, continue_authorized, owned_wave65, partial_power67,begin_owned)
    if purchase_phase_complete ~= true and owned_wave65 ~= true then
        return Promise.resolved({ steps = 0, purchase_phase_pending = true })
    end
    local scope=Lifecycle.menu56
    local function snapshot()
        if not scope then return fetch_all_profiles() end
        return scope.refresh_profile():next(function() return scope.global_snapshot66() end)
    end
    return Lifecycle.weapon107.run(mod, token, curio_store, {
        purchase_phase_complete = purchase_phase_complete,
        owned_wave65 = owned_wave65==true,
        partial_power67 = partial_power67==true,
        begin_owned=begin_owned,
        continue_authorized=continue_authorized,
        context_is_current=context_is_current,
        current_character_id=current_character_id,
        fetch_all_profiles=snapshot,
        menu_scope=scope,
        build_inventory=build_inventory,
        get_mastery=get_mastery,
        combined_wallets=combined_wallets,
        owner_wallet79=Lifecycle.owner_wallet61,
        call_method=call_method,
        refresh_after_mutation=refresh_after_mutation,
        log_diagnostic=log_diagnostic,
        pending_weapon_targets=function() return pending_weapon_targets end,
    })
end

local function auto_empower_godrolls(mod, token, curio_store)
	if mod:get("automatic_curio_godroll_auto_empower") ~= true then return Promise.resolved({ steps = 0, disabled = true }) end
	local budget = { steps = 0 }
	local summary = { steps = 0, equipped_ranged = 0, equipped_melee = 0, inventory_ranged = 0, inventory_melee = 0, inventory_deferred = false }

	-- Store purchase/replacement work has already completed before this function is
	-- called. This preserves the rule that a materially better buy/resell base wins
	-- before we sink crafting materials into the currently owned copy.
	local sequence = Promise.resolved()
	for _, spec in ipairs({
		{ slot = "slot_secondary", kind = "ranged" },
		{ slot = "slot_primary", kind = "melee" },
	}) do
		sequence = sequence:next(function()
			return refresh_inventory(curio_store):next(function(inventory)
				local id = profile_slot_gear_id(inventory.profile, spec.slot)
				local entry = id and inventory.by_id[tostring(id)] or nil
				if not entry then return end
				return auto_empower_until_blocked(mod, token, curio_store, entry.gear_id, AUTO_EMPOWER_EQUIPPED_MIN_POWER, "equipped", spec.slot, budget):next(function(count, reason)
					summary["equipped_" .. spec.kind] = (tonumber(summary["equipped_" .. spec.kind]) or 0) + (tonumber(count) or 0)
					if reason == "funds" then
						log_diagnostic(mod, string.format("Auto-Empower equipped %s paused for resources after %d step(s).", spec.kind, tonumber(count) or 0))
					end
				end)
			end)
		end)
	end

	return sequence:next(function()
		return refresh_inventory(curio_store):next(function(inventory)
			if not both_equipped_weapons_at_500(inventory) then
				summary.inventory_deferred = true
				summary.steps = budget.steps
				log_diagnostic(mod, "Auto-Empower inventory deferred: both currently equipped melee/ranged weapons must reach Power 500 first.")
				return summary
			end

			local equipped_ids = {}
			for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
				local id = profile_slot_gear_id(inventory.profile, slot)
				if id ~= nil then equipped_ids[tostring(id)] = true end
			end
			local candidates = {}
			for _, entry in ipairs(inventory.all or {}) do
				local power = tonumber(entry.item_level) or item_level(entry.item) or 0
				if not equipped_ids[tostring(entry.gear_id)]
					and power >= AUTO_EMPOWER_INVENTORY_MIN_POWER and power < 500
					and weapon_has_full_t4(entry.item)
					and entry_is_strict_gold_godroll(curio_store, inventory, entry) then
					candidates[#candidates + 1] = entry
				end
			end
			table.sort(candidates, function(left, right)
				local lp = left.item and left.item.item_type == "WEAPON_RANGED" and 0 or 1
				local rp = right.item and right.item.item_type == "WEAPON_RANGED" and 0 or 1
				if lp ~= rp then return lp < rp end
				if left.item_level ~= right.item_level then return left.item_level > right.item_level end
				return tostring(left.gear_id) < tostring(right.gear_id)
			end)

			local inventory_chain = Promise.resolved()
			for _, candidate in ipairs(candidates) do
				inventory_chain = inventory_chain:next(function()
					if budget.steps >= AUTO_EMPOWER_MAX_STEPS_PER_PASS then return end
					return refresh_inventory(curio_store):next(function(fresh)
						if not both_equipped_weapons_at_500(fresh) then
							summary.inventory_deferred = true
							return
						end
						local current = fresh.by_id[tostring(candidate.gear_id)]
						if not current then return end
						local kind = current.item and current.item.item_type == "WEAPON_RANGED" and "ranged" or "melee"
						return auto_empower_until_blocked(mod, token, curio_store, current.gear_id, AUTO_EMPOWER_INVENTORY_MIN_POWER, "inventory", nil, budget):next(function(count, reason)
							summary["inventory_" .. kind] = (tonumber(summary["inventory_" .. kind]) or 0) + (tonumber(count) or 0)
							if reason == "funds" then
								log_diagnostic(mod, string.format("Auto-Empower inventory %s paused for resources after %d step(s).", kind, tonumber(count) or 0))
							end
						end)
					end)
				end)
			end
			return inventory_chain:next(function()
				summary.steps = budget.steps
				log_diagnostic(mod, string.format(
					"Auto-Empower summary: steps=%d equipped[ranged=%d melee=%d] inventory[ranged=%d melee=%d] deferred=%s.",
					tonumber(summary.steps) or 0, tonumber(summary.equipped_ranged) or 0, tonumber(summary.equipped_melee) or 0,
					tonumber(summary.inventory_ranged) or 0, tonumber(summary.inventory_melee) or 0, tostring(summary.inventory_deferred == true)
				))
				return summary
			end)
		end)
	end)
end

local function replacement_expected_entries(expected_purchases)
	local out = {}
	for _,expected in ipairs(type(expected_purchases)=="table" and expected_purchases or {}) do
		if expected and expected.acquisition_reason == "smart_replacement" and expected.replacement_target_gear_id then
			out[#out+1] = expected
		end
	end
	return out
end

local function purchased_entry_for_expectation(inventory, expected)
	for _,gear_id in ipairs(type(expected and expected.gear_ids)=="table" and expected.gear_ids or {}) do
		local entry = inventory and inventory.by_id and inventory.by_id[tostring(gear_id)]
		if entry and entry.is_godroll then return entry end
	end
	return nil
end

local function replacement_still_smart(old_entry, new_entry)
	-- Ownership acquisition/reallocation is Power-only. Materials are checked
	-- separately and only when a later rarity/T4 crafting request is dispatched.
	if type(ReplacementPolicy) ~= "table" or type(ReplacementPolicy.evaluate_acquisition) ~= "function" then return nil end
	return ReplacementPolicy.evaluate_acquisition(old_entry and old_entry.item,new_entry and new_entry.item,nil,nil,
        old_entry and {archetype=old_entry.archetype,character_id=old_entry.character_id,template=old_entry.weapon_template})
end

local function weakest_strict_godroll(curio_store, inventory, family)
	local entries = inventory and inventory.by_family and inventory.by_family[family] or nil
	local ordered = {}
	for _, entry in ipairs(type(entries) == "table" and entries or {}) do
		if entry and bestdump_for_template(curio_store, entry.item, inventory.profile, entry.weapon_template) then
			ordered[#ordered + 1] = entry
		end
	end
	table.sort(ordered, function(left, right)
        return ReplacementPolicy.order46(right,left)
	end)
	return ordered[1]
end

local function weakest_replaceable_strict_godroll(curio_store, inventory, family, donor)
	local saved = saved_preset_gear_ids()
	if saved == nil then return nil end
	local migration_available = type(ProfileUtils) == "table" and type(ProfileUtils.save_item_id_for_profile_preset) == "function"
	local entries = inventory and inventory.by_family and inventory.by_family[family] or nil
	local best_per_mk = {}
	local strict_source_count = 0
	for _, entry in ipairs(type(entries) == "table" and entries or {}) do
		if entry and bestdump_for_template(curio_store, entry.item, inventory.profile, entry.weapon_template) then
			if donor and entry.weapon_template == donor.weapon_template then
				strict_source_count = strict_source_count + 1
			end
			-- A newly acquired donor must NOT become its own replacement target.
			-- Compare each Mk against the best PREEXISTING strict copy excluding it.
			if not donor or tostring(entry.gear_id) ~= tostring(donor.gear_id) then
				local best = best_per_mk[entry.weapon_template]
				if better_strict_entry(entry, best) then best_per_mk[entry.weapon_template] = entry end
			end
		end
	end
	local ordered = {}
	for _, entry in pairs(best_per_mk) do
		local target_is_saved = saved[tostring(entry.gear_id)] == true
		-- A saved target is replaceable only when we can atomically migrate every
		-- preset reference to the prepared better copy before retiring the old one.
		if (not target_is_saved or migration_available) and (not donor or tostring(entry.gear_id) ~= tostring(donor.gear_id)) then
			ordered[#ordered + 1] = entry
		end
	end
	table.sort(ordered, function(left, right)
        return ReplacementPolicy.order46(right,left)
	end)
	if not donor then return ordered[1] end
	local equipped = current_equipped_gear_ids(inventory.profile)
	local donor_is_equipped = equipped[tostring(donor.gear_id)] == true
	for _, entry in ipairs(ordered) do
		-- A cross-Mk rotation is permitted only if another strict source Mk survives.
		-- Never rotate a donor referenced by a saved preset.
		local cross_mk = donor.weapon_template ~= entry.weapon_template
		local source_covered = not cross_mk or strict_source_count >= 2
		local can_move_donor = not cross_mk or saved[tostring(donor.gear_id)] ~= true
		local target_is_equipped = equipped[tostring(entry.gear_id)] == true
		if source_covered and can_move_donor and (not donor_is_equipped or target_is_equipped)
			and bestdump_for_template(curio_store, donor.item, inventory.profile, entry.weapon_template) then
			local evaluation = replacement_still_smart(entry, donor)
			if evaluation and evaluation.ok then return entry, evaluation end
		end
	end
	return nil
end


local function mastery_target_xp(mastery_data, target_level)
	for index, milestone in ipairs(type(mastery_data and mastery_data.milestones) == "table" and mastery_data.milestones or {}) do
		local level = tonumber(milestone and milestone.level) or index
		if level == target_level then return tonumber(milestone.xpLimit or milestone.xp_limit) end
	end
	return nil
end

function Lifecycle.estimated_mastery_sacrifice_xp(entry)
    local crafting=Managers and Managers.data_service and Managers.data_service.crafting
    local getter=crafting and crafting.get_sacrifice_mastery_costs
    if type(getter)~='function' or not entry or not entry.item then return nil end
    local ok,costs=pcall(getter,crafting)
    if not ok or type(costs)~='table' then return nil end
    if type(Items.expertise_level)~='function' or type(Items.get_expertise_multiplier)~='function' then return nil end
    local exp_ok,expertise,verified=pcall(Items.expertise_level,entry.item,true,false)
    local mult_ok,exp_multiplier=pcall(Items.get_expertise_multiplier)
    expertise=exp_ok and tonumber(expertise) or nil
    if entry.power_verified98~=nil then
        if entry.power_verified98~=true or expertise~=entry.item_level then expertise=nil end
    elseif verified~=true then expertise=nil end
    exp_multiplier=mult_ok and tonumber(exp_multiplier) or nil
    if not expertise or not exp_multiplier or exp_multiplier<=0 then return nil end
    local min_expertise=tonumber(costs.minimumExpertiseLevel or 0)
    local base_reward=tonumber(costs.baseReward or 25)
    local xp_each=tonumber(costs.masteryXpPerExpertiseLevel or 30)
    local same=tonumber(costs.sacrifice_muiltiplier or costs.sacrifice_multiplier or 6)
    local function valid(n) return n and n==n and n>=0 and n<math.huge end
    if not valid(expertise) or not valid(exp_multiplier) or not valid(min_expertise)
        or not valid(base_reward) or not valid(xp_each) or not valid(same)
        or expertise<min_expertise then return nil end
    local xp=(base_reward+((expertise-min_expertise)/exp_multiplier+1)*xp_each)*same
    if not valid(xp) then return nil end
    if xp==0 then
        -- Defaults from legacy snapshots are not authoritative zero evidence.
        local explicit=costs.minimumExpertiseLevel~=nil and costs.baseReward~=nil
            and costs.masteryXpPerExpertiseLevel~=nil
            and (costs.sacrifice_muiltiplier~=nil or costs.sacrifice_multiplier~=nil)
            and Lifecycle.mastery_native_minimum()~=nil
        if not explicit then return nil end
        return 0,true
    end
    return xp,false
end

function Lifecycle.positive_mastery_sacrifice_xp35(entry)
    local xp=Lifecycle.estimated_mastery_sacrifice_xp(entry)
    return type(xp)=="number" and xp>0
end

local function retirement_prefers_discard(entry, mastery_data, ordinary_route31)
    -- The caller has already revalidated the current exact-Mk surplus through
    -- GodrollStore. Unknown mastery / XP must not silently become discard.
    local min=Lifecycle.mastery_native_minimum()
    if ordinary_route31 and ordinary_route31.mastery_enabled==false then
        return true,"mastery_runtime_disabled"
    end
    local level=tonumber(mastery_data and mastery_data.mastery_level)
    if not level then return nil,"mastery_unknown" end
    local maxed=mastery_maxed(mastery_data)
    -- Reaching level 20 is not the same as settling the earned rewards.
    -- Ordinary sale on complete Mastery requires the exact native claim/cap proof.
    do
        local Global=Lifecycle.global_rules74
        if not Global then
            Global=get_mod('BetterInventory'):io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146')
            Lifecycle.global_rules74=Global
        end
        local step=Global.analyze(mastery_data,'MASTERY_LEVEL_20')
        if not step then return nil,'MASTERY_NATIVE_CURVE_UNVERIFIED97' end
        if step.status=='AWAIT_NATIVE_CLAIM' then return nil,'MASTERY_EARNED_REWARD_PENDING97' end
        if maxed and (step.status~='COMPLETE' or step.current_cap~=500) then return nil,'MASTERY_TERMINAL_REWARD_OR_CAP_PENDING97' end
    end
    local target=mastery_target_xp(mastery_data,20)
    local current=tonumber(mastery_data and mastery_data.current_xp)
    local remaining=target and current and math.max(0,target-current) or nil
    local xp,zero_verified=Lifecycle.estimated_mastery_sacrifice_xp(entry)
    local action,reason,missing=Lifecycle.weapon_policy146.decide({
        verified_surplus=true,protection_known=true,mastery_known=true,
        mastery_enabled=ordinary_route31 and ordinary_route31.mastery_enabled,
        allow_paid_upgrade=ordinary_route31 and ordinary_route31.allow_paid_upgrade,
        mastery_maxed=maxed,native_min_rarity=min,rarity=entry and entry.rarity,
        expected_xp=xp,expected_xp_verified=zero_verified,remaining_xp=remaining,
        -- Below native minimum the existing upgrade_rarity_once performs a
        -- FRESH native quote + wallet-reserve check before POST.
        native_quote_valid=true,reserve_ok=true,upgrade_target_rarity=min,
    })
    if action=="SELL_FOR_CREDITS" then return true,reason end
    if action=="SACRIFICE_FOR_MASTERY" then
        -- Avoid irrecoverably wasting an almost-complete Power-500 weapon.
        if entry and entry.is_godroll==true and (tonumber(entry.item_level) or 0)>=500 and xp and remaining and xp>remaining then
            return true,"power500_mastery_overkill"
        end
        return false,reason
    end
    if action=="UPGRADE_TO_MINIMUM_FOR_MASTERY" then return false,reason end
    -- Deferred/unknown is not permission to sell or sacrifice the item.
    return nil,reason,missing
end

local function retire_replaced_godroll(mod, token, curio_store, old_entry, validator, owned_mastery_current)
	if not old_entry or not context_is_current(mod, token) then return Promise.resolved(false,"cancelled") end
	local function mastery_authorized30()
		return type(owned_mastery_current)=="function" and owned_mastery_current()==true
			and context_is_current(mod,token) and callback("account_mutation_pending")==false
			and mod:get("h40_auto_craft117_enabled")==true
			and mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true
			and Lifecycle.cleanup_safety28.auto_favorite(mod,current_character_id(),old_entry.gear_id)==true
	end
	if type(owned_mastery_current)=="function" and not mastery_authorized30() then
		return Promise.resolved(false,"RETIRED_AUTOMATION_PROVENANCE_UNVERIFIED")
	end
	return refresh_inventory(curio_store):next(function(inventory)
		local fresh_old = inventory.by_id[tostring(old_entry.gear_id)]
		if not fresh_old then return true,"already_gone" end
        local protection_reason=Lifecycle.cleanup_safety28.protected_reason(mod,current_character_id(),fresh_old.gear_id,fresh_old.item,true)
        if protection_reason then return false,protection_reason end
		if type(validator) == "function" then
			local ok, allowed = pcall(validator, inventory, fresh_old)
			if not ok or allowed ~= true then return false,"no_longer_retirable" end
		end
		local _,loadout_only = protection_sets(curio_store,inventory,current_character_id())
		if not loadout_only then return false,"protection_unavailable" end
		if loadout_only[fresh_old.gear_id] then
			local saved = saved_preset_gear_ids()
			local current = current_equipped_gear_ids(inventory.profile)
			if saved == nil or saved[fresh_old.gear_id] == true or current[fresh_old.gear_id] == true then
				return false,"saved_loadout_reference"
			end
			-- The generic loadout scanner can briefly retain the former active gear_id
			-- after an authoritatively verified equip. ProfileUtils reports no saved
			-- preset and the current profile no longer equips it, so retirement is safe.
		end
		return set_item_favorite(fresh_old.gear_id,false):next(function()
			return refresh_inventory(curio_store):next(function(after_favorite)
				local confirmed = after_favorite.by_id[tostring(fresh_old.gear_id)]
				if not confirmed then return true,"already_gone" end
				if type(validator) == "function" then
					local ok, allowed = pcall(validator, after_favorite, confirmed)
					if not ok or allowed ~= true then
						pcall(Items.set_item_id_as_favorite, confirmed.gear_id, true)
						return false,"no_longer_retirable"
					end
				end
				local _,still_loadout = protection_sets(curio_store,after_favorite,current_character_id())
				if not still_loadout then
					pcall(Items.set_item_id_as_favorite, confirmed.gear_id, true)
					return false,"became_protected"
				end
				if still_loadout[confirmed.gear_id] then
					local saved = saved_preset_gear_ids()
					local current = current_equipped_gear_ids(after_favorite.profile)
					if saved == nil or saved[confirmed.gear_id] == true or current[confirmed.gear_id] == true then
						pcall(Items.set_item_id_as_favorite, confirmed.gear_id, true)
						return false,"became_protected"
					end
				end
				return get_mastery(confirmed.parent_pattern):next(function(mastery_data)
					local prefer_discard, retire_reason = retirement_prefers_discard(confirmed, mastery_data)
                    -- An unknown result is NOT a choice to sacrifice. This
                    -- replacement path is separate from the broad cleanup
                    -- loop and must also fail closed before every native POST.
                    if prefer_discard == nil then
                        pcall(Items.set_item_id_as_favorite, confirmed.gear_id, true)
                        return false, "economic_decision_unverified:" .. tostring(retire_reason)
                    end
                    if not prefer_discard then
                        -- NEXT30: the same final owned-surplus owner can retire
                        -- an already replaced exact-Mk Godroll for XP. Normal
                        -- replacement still never sacrifices or pays for rarity.
                        local minimum=Lifecycle.mastery_native_minimum()
                        if not mastery_authorized30() or not minimum or confirmed.rarity<minimum then
                            pcall(Items.set_item_id_as_favorite,confirmed.gear_id,true)
                            return false,"DEFERRED_TO_FINAL_MASTERY_KEEP"
                        end
                        local id=tostring(confirmed.gear_id)
                        local character_id=tostring(current_character_id() or "")
                        local function revalidate_retired30(ids,raw_gear)
                            if not mastery_authorized30() or character_id==""
                                or tostring(current_character_id() or "")~=character_id then
                                return false,"RETIRED_MASTERY_AUTHORITY_CHANGED"
                            end
                            local pm=Managers and Managers.player
                            local player=Lifecycle.native85.local_player85(pm)
                            local profile=player and type(player.profile)=="function" and player:profile()
                            if type(profile)~="table" or tostring(profile.character_id or "")~=character_id then
                                return false,"RETIRED_MASTERY_PROFILE_CHANGED"
                            end
                            local fresh=build_inventory(curio_store,{gear=raw_gear,profiles={profile}},character_id)
                            local item=fresh.by_id[id]
                            if not item or item.weapon_template~=confirmed.weapon_template
                                or item.parent_pattern~=confirmed.parent_pattern or item.rarity<minimum
                                or not Lifecycle.positive_mastery_sacrifice_xp35(item) then
                                return false,"RETIRED_MASTERY_ITEM_CHANGED"
                            end
                            local verified,allowed=pcall(validator,fresh,item)
                            if not verified or allowed~=true then return false,"RETIRED_MASTERY_KEEPER_CHANGED" end
                            local protected,loadouts=protection_sets(curio_store,fresh,character_id)
                            if type(protected)~="table" or type(loadouts)~="table"
                                or protected[id] or loadouts[id] or pending_weapon_targets[id] then
                                return false,"RETIRED_MASTERY_PROTECTION_CHANGED"
                            end
                            return true
                        end
                        return sacrifice(mod,confirmed,mastery_data,revalidate_retired30,nil,token,curio_store):next(function(result)
                            if result and result.completed==true then return result end
                            pcall(Items.set_item_id_as_favorite,id,true)
                            if result and result.deferred60 then return result end
                            return {completed=false,pending_native=true,reason="RETIRED_MASTERY_RESULT_UNCONFIRMED"}
                        end):catch(function(error_value)
                            pcall(Items.set_item_id_as_favorite,id,true)
                            return {completed=false,pending_native=true,reason=type(error_value)=="table"
                                and error_value.description or tostring(error_value)}
                        end)
                    end
                    -- The final GearService GET can differ from selection. The
                    -- original exact-Mk replacement proof must still hold now.
                    local function revalidate_retirement_delete30(ids,raw_gear)
                        if not context_is_current(mod,token) or type(owned_mastery_current)=="function"
                            and not mastery_authorized30() then return false,"RETIREMENT_CONTEXT_CHANGED" end
                        local pm=Managers and Managers.player
                        local player=Lifecycle.native85.local_player85(pm)
                        local profile=player and type(player.profile)=="function" and player:profile()
                        local character_id=tostring(current_character_id() or "")
                        if type(profile)~="table" or character_id=="" or tostring(profile.character_id or "")~=character_id then
                            return false,"RETIREMENT_PROFILE_CHANGED"
                        end
                        local fresh=build_inventory(curio_store,{gear=raw_gear,profiles={profile}},character_id)
                        local id=tostring(confirmed.gear_id);local item=fresh.by_id[id]
                        if not item or item.weapon_template~=confirmed.weapon_template
                            or item.parent_pattern~=confirmed.parent_pattern then return false,"RETIREMENT_ITEM_CHANGED" end
                        local checked,allowed=pcall(validator,fresh,item)
                        if not checked or allowed~=true then return false,"RETIREMENT_KEEPER_CHANGED" end
                        local protected,loadouts=protection_sets(curio_store,fresh,character_id)
                        if type(protected)~="table" or type(loadouts)~="table"
                            or protected[id] or loadouts[id] or pending_weapon_targets[id] then
                            return false,"RETIREMENT_PROTECTION_CHANGED"
                        end
                        return true
                    end
                    local operation = discard(confirmed,revalidate_retirement_delete30)
					return operation:next(function()
						return true, "discarded:" .. tostring(retire_reason)
					end):catch(function(error_value)
						pcall(Items.set_item_id_as_favorite, confirmed.gear_id, true)
						return false,"retire_failed:"..tostring(error_value)
					end)
				end):catch(function()
					pcall(Items.set_item_id_as_favorite, confirmed.gear_id, true)
					return false,"mastery_unavailable"
				end)
			end)
		end)
	end)
end


-- V4.5.13: build a destructive queue only for GodRoll-shaped items that are
-- provably redundant in the current authoritative topology. This is intentionally
-- separate from ordinary non-GodRoll cleanup because every recognized GodRoll is
-- auto-Favorited by invariant; a generic `protected` check would therefore keep
-- duplicate strict GodRolls forever.
local function strict_template_groups(curio_store, inventory, only_family55)
	local groups = {}
	for _, entry in ipairs(inventory and inventory.all or {}) do
		if entry and entry.family and entry.weapon_template and (not only_family55 or only_family55==entry.family)
			and strict_godroll_for_template(curio_store, entry.item, inventory.profile, entry.weapon_template) then
			local family = groups[entry.family] or {}
			groups[entry.family] = family
			local template = family[entry.weapon_template] or { count = 0, entries = {}, best = nil }
			family[entry.weapon_template] = template
			template.count = template.count + 1
			template.entries[#template.entries + 1] = entry
            -- Rank the complete exact-Mk group below, not an incremental winner.
		end
	end
    local used=current_equipped_gear_ids(inventory.profile)
    local saved=saved_preset_gear_ids()
    if saved then for id in pairs(saved) do used[id]=true end end
	for _, family in pairs(groups) do
		for _, template in pairs(family) do
            template.best=saved and (#template.entries==1 and template.entries[1] or ReplacementPolicy.canonical43(template.entries,used)) or nil
            table.sort(template.entries,ReplacementPolicy.order46)
            if template.best then
                for i,e in ipairs(template.entries) do if e==template.best then table.remove(template.entries,i);table.insert(template.entries,1,e);break end end
            end
		end
	end
	return groups
end

local function better_mark_target(entry)
	local target = entry and entry.verdict and entry.verdict.better_mark and entry.verdict.better_mark.template or nil
	return type(target) == "string" and target ~= "" and target ~= entry.weapon_template and target or nil
end

local function cross_mark_has_future_value(curio_store, inventory, entry, strict_groups)
	local target_template = better_mark_target(entry)
	if not target_template then return false end

	-- A GSC better_mark that cannot be independently projected as strict #1 is
	-- treated as uncertain and kept. Destructive cleanup never guesses here.
	if not strict_godroll_for_template(curio_store, entry.item, inventory.profile, target_template) then
		return true
	end

	local family = strict_groups[entry.family] or {}
	local current_is_strict = strict_godroll_for_template(curio_store, entry.item, inventory.profile, entry.weapon_template)
	local source = family[entry.weapon_template]
	if current_is_strict and (not source or source.count <= 1) then
		-- Switching would create a hole in the currently covered source Mk.
		return false
	end

	local target = family[target_template]
	local best_target = target and target.best or nil
    if target and not best_target then return true end
    if not best_target then return true end
    if type(curio_store.godroll_projected_item36)~='function' then return true end
    local projected=curio_store.godroll_projected_item36(entry.item,target_template)
    if not projected then return true end
    local evaluation=ReplacementPolicy.evaluate_acquisition(best_target.item,projected,nil,nil,{archetype=entry.archetype,character_id=entry.character_id,template=target_template})
    -- A known non-improvement is not a permanent reservation. Unknown target
    -- costs still require a read-only replan before retiring this donor.
    return evaluation.ok or (evaluation.reason~='no_net_completion_gain' and evaluation.reason~='native_cost_tradeoff')
end

local function stronger_copy_is_prepared_to_retire(keeper, old)
	if not keeper or not old or type(keeper.item) ~= "table" or type(old.item) ~= "table" then return false end
	if (tonumber(keeper.rarity) or 0) < (tonumber(old.rarity) or 0) then return false end
	if not has_trait_targets(keeper.item.perks, t4_targets(old.item.perks)) then return false end
	if not has_trait_targets(keeper.item.traits, t4_targets(old.item.traits)) then return false end
	return true
end

-- A second strict #1 copy may be a *pending Mk donor*, not surplus stock.
-- Its current Mk must retain an independent strict #1 copy after the donor
-- eventually switches. Missing target Mks can still be locked by Mastery,
-- so never couple this preservation check to whether the switch is unlocked
-- right now. Without this guard, surplus cleanup can destroy the source copy
-- while the target is locked and make a later Mk switch impossible.
local mk_siblings_cache = {}
local function family_mk_siblings(family_name)
	local cached = mk_siblings_cache[family_name]
	if cached then return cached end
	local result = {}
	if type(WeaponTemplates) == "table" then
		for template in pairs(WeaponTemplates) do
			if type(template) == "string" and string.match(template, "_m%d+$")
				and string.gsub(template, "_m%d+$", "") == family_name then
				result[#result + 1] = template
			end
		end
	end
	table.sort(result)
	mk_siblings_cache[family_name] = result
	return result
end

local function strict_spare_has_future_mk_target(curio_store, inventory, strict_groups, family_name, source_template, source_group)
	if not source_group or (tonumber(source_group.count) or 0) < 2 then return false end
	local family_groups = strict_groups[family_name] or {}
	for _, donor in ipairs(source_group.entries or {}) do
		-- An already covered weaker Mk can become the donor's destination later.
		-- Compare against the BEST existing copy of each Mk, just like the store.
		for target_template, target_group in pairs(family_groups) do
			if target_template ~= source_template and target_group.best
				and strict_godroll_for_template(curio_store, donor.item, inventory.profile, target_template) then
				local projected=type(curio_store.godroll_projected_item36)=='function' and curio_store.godroll_projected_item36(donor.item,target_template)
                if not projected then return true end
                local evaluation = ReplacementPolicy.evaluate_acquisition(target_group.best.item, projected,nil,nil,
                    {archetype=donor.archetype,character_id=donor.character_id,template=target_template})
                if evaluation and (evaluation.ok or (evaluation.reason~='no_net_completion_gain' and evaluation.reason~='native_cost_tradeoff')) then return true end
			end
		end
		-- A still-missing sibling Mk may be locked today. Reconciliation will
		-- switch a spare onto it once Mastery unlocks it; keep both copies until
		-- the authoritative inventory confirms that the switch happened.
		for _, target_template in ipairs(family_mk_siblings(family_name)) do
			if target_template ~= source_template and not family_groups[target_template]
				and strict_godroll_for_template(curio_store, donor.item, inventory.profile, target_template) then
				return true
			end
		end
	end
	return false
end

-- HOTFIX28: minimum future donor set. A missing/upgradeable sibling Mk needs
-- at most ONE spare at a time. HOTFIX27's family-wide boolean accidentally
-- locked ALL duplicates even if only one future mark could use one of them.
-- We never rotate the best strict keeper away from its current Mk.
local function mk28_reserved_donors(curio_store, inventory, strict_groups)
	local reserved = {}
	local saved = saved_preset_gear_ids()
	if saved == nil then return reserved, false end
	local present={}
	for _,entry in ipairs(inventory.all or {}) do
		if type(entry.weapon_template)=='string' then present[entry.weapon_template]=true end
	end
	for family_name, groups in pairs(strict_groups or {}) do
        local targets, target_seen = {}, {}
        local siblings=family_mk_siblings(family_name)
        if #siblings==0 then return reserved,false end
        -- Unlocking a target is necessary for conversion, not for reservation.
        for _,name in ipairs(siblings) do
            if not groups[name] and not target_seen[name] then
                target_seen[name]=true;targets[#targets+1]={name=name}
            end
        end
        table.sort(targets,function(a,b)return a.name<b.name end)
        local spares,seen={},{}
        for _,group in pairs(groups) do
            if not group.best then return reserved,false end
        end
        for _,donor in ipairs(inventory.all or {}) do
            if donor.family==family_name then
                local group=groups[donor.weapon_template]
                local id=tostring(donor.gear_id or '')
                if group and group.best and donor.gear_id~=group.best.gear_id then
                    if id=='' or seen[id] or type(donor.verdict)~='table' then return reserved,false end
                    -- References can be migrated later; reservation never grants
                    -- permission to convert or retire a protected item now.
                    seen[id]=true;spares[#spares+1]=donor
                end
            end
        end
        local names={}
        for _,goal in ipairs(targets) do names[#names+1]=goal.name end
        local match=ReplacementPolicy.assign46(spares,names,function(donor,target)
            if donor.weapon_template==target then return nil end
            if type(curio_store.godroll_projected_item36)~='function' then return nil,true end
            local projected,compatible=curio_store.godroll_projected_item36(donor.item,target)
            -- A proved incompatible five-stat schema is not an unknown
            -- reservation. Keep missing projection evidence fenced.
            if not projected then return nil,compatible~=false end
            local v=verdict(curio_store,projected,inventory.profile,target)
            if type(v)~='table' then return nil,true end
            if v.status~='god' or tonumber(v.matched_index)~=1 then
                -- A verified ordinary copy may cover a physically missing Mk.
                -- Do not claim it is strict or overwrite a covered target.
                if present[target] then return nil end
                if v.status~='bad' and v.status~='god_alt' and v.better_mark==nil then return nil,true end
            end
            return {gear_id=donor.gear_id,item=projected,weapon_template=target,archetype=donor.archetype,character_id=donor.character_id,require_exact48=true}
        end)
        if not match then return reserved,false end
        for target,donor in pairs(match) do reserved[tostring(donor.gear_id)]=target end
	end
	return reserved,true
end

local function surplus_godroll_retirement_candidates(curio_store, inventory)
    -- NEXT43: strict and alternative Godroll retirement is owned exclusively
    -- by migrate_ordinary32 (durable all-reference readback and canonical Mk).
    -- In particular no cross-Mk-only coverage authorizes retirement.
    return {}
end

local function is_surplus_godroll_retirement_candidate(curio_store, inventory, gear_id)
	for _, candidate in ipairs(surplus_godroll_retirement_candidates(curio_store, inventory)) do
		if tostring(candidate.entry and candidate.entry.gear_id) == tostring(gear_id) then
			return true
		end
	end
	return false
end

local function retire_surplus_owned_godrolls(mod, token, curio_store, owned_mastery_current, remaining_budget30)
	if mod:get("automatic_curio_godroll_cleanup_weaker_copies") ~= true then
		return Promise.resolved({ retired = 0, strict_duplicates = 0, redundant_better_mark = 0, redundant_non_strict = 0 })
	end

	local blocked = {}
	local operations = 0
	local totals = { retired = 0, strict_duplicates = 0, redundant_better_mark = 0, redundant_non_strict = 0,
		mastery = 0, sold = 0, waiting = 0 }
	local owned30=type(owned_mastery_current)=="function"
	local limit30=owned30 and math.min(tonumber(remaining_budget30) or 0,Lifecycle.cleanup_safety28.max_batch)
		or MAX_CLEANUP_OPERATIONS_PER_PASS

	local function step()
		if operations >= limit30 or not context_is_current(mod, token)
			or owned30 and owned_mastery_current()~=true then
			if owned30 then totals.batch_exhausted=operations>=limit30;totals.interrupted=not context_is_current(mod,token)
				or owned_mastery_current()~=true end
			return Promise.resolved(totals)
		end
		return refresh_inventory(curio_store):next(function(inventory)
			local selected
			for _, candidate in ipairs(surplus_godroll_retirement_candidates(curio_store, inventory)) do
				local id = candidate.entry and tostring(candidate.entry.gear_id) or nil
				if id and not blocked[id] then
					selected = candidate
					break
				end
			end
			if not selected then return totals end

			local gear_id = tostring(selected.entry.gear_id)
			blocked[gear_id] = true
			local function still_surplus(fresh_inventory)
				return is_surplus_godroll_retirement_candidate(curio_store, fresh_inventory, gear_id)
			end

			return retire_replaced_godroll(mod, token, curio_store, selected.entry, still_surplus, owned_mastery_current):next(function(retired, reason)
				if retired==true or type(retired)=="table" and retired.completed==true then
					operations = operations + 1
					totals.retired = totals.retired + 1
					if type(retired)=="table" and retired.operation=="MASTERY_SACRIFICE" then
						totals.mastery=totals.mastery+1
						log_diagnostic(mod,"MASTERY_RETIRED_COMPLETED native_ack=true xp_readback=true gear_removal_readback=true")
					else totals.sold=totals.sold+1 end
					if selected.kind == "surplus_strict_duplicate" then
						totals.strict_duplicates = totals.strict_duplicates + 1
					elseif selected.kind == "redundant_better_mark" then
						totals.redundant_better_mark = totals.redundant_better_mark + 1
					else
						totals.redundant_non_strict = totals.redundant_non_strict + 1
					end
					log_info(mod, string.format(
						"Retired redundant GodRoll %s (%s, Mk=%s, Power=%d) via %s.",
						gear_id, tostring(selected.kind), tostring(selected.template or "?"),
						tonumber(selected.entry.item_level) or 0, tostring(reason or "completed")
					))
				elseif type(retired)=="table" and retired.pending_native then
					totals.waiting=totals.waiting+1;totals.interrupted=true
					log_diagnostic(mod,"MASTERY_RETIRED_UNCONFIRMED reason="..tostring(retired.reason))
					return totals
				else
					log_diagnostic(mod, string.format(
						"Kept redundant-candidate %s safely because retirement was blocked: %s.",
						gear_id, tostring(reason or "unknown")
					))
				end
				return step()
			end):catch(function(error_value)
				log_diagnostic(mod, string.format("Surplus GodRoll retirement failed safely for %s: %s", gear_id, tostring(error_value)))
				return step()
			end)
		end)
	end

	return step():next(function(result)
		if (tonumber(result and result.retired) or 0) > 0 then
			refresh_after_mutation()
		end
		return result
	end)
end

local function execute_smart_replacement(mod, token, curio_store, expected, replacement_exceptions, replacement_guard)
	if not context_is_current(mod,token) then return Promise.resolved(false) end
	return refresh_inventory(curio_store):next(function(inventory)
		local new_entry = purchased_entry_for_expectation(inventory,expected)
		if not new_entry or not bestdump_for_template(curio_store,new_entry.item,inventory.profile,new_entry.weapon_template) then
			log_diagnostic(mod,"Smart GodRoll replacement kept both copies safely: the confirmed strict #1 donor is unavailable.")
			return false
		end
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        if Lifecycle.cleanup_safety28.progression_role71(links,current_character_id(),new_entry.gear_id)~='UNBOUND' then
            return false
        end
        -- Recompute the weakest compatible, unprotected Mk from the latest gear
		-- snapshot. Never trust a purchase-time gear ID after Mk reconciliation.
		local old_entry, evaluation = weakest_replaceable_strict_godroll(curio_store, inventory, new_entry.family, new_entry)
		if not old_entry or not evaluation or not evaluation.ok then
			log_diagnostic(mod,string.format("Smart GodRoll donor %s (Power %s) retained: no safe weaker Mk to replace now; future inventory passes may retry.",tostring(new_entry.gear_id),tostring(new_entry.item_level)))
			return false
		end
        if Lifecycle.cleanup_safety28.progression_role71(links,current_character_id(),old_entry.gear_id)~='UNBOUND' then return false end
        pending_weapon_targets[tostring(old_entry.gear_id)] = true
        if tostring(old_entry.gear_id) ~= tostring(expected.replacement_target_gear_id) then
			log_diagnostic(mod,string.format("Smart GodRoll dynamic Mk target: planned=%s, now weakest compatible=%s (%s Power %s).",tostring(expected.replacement_target_gear_id),tostring(old_entry.gear_id),tostring(old_entry.weapon_template),tostring(old_entry.item_level)))
		end
		local old_was_equipped = old_entry.slot and tostring(profile_slot_gear_id(inventory.profile,old_entry.slot) or "") == tostring(old_entry.gear_id)
		local new_is_equipped = new_entry.slot and tostring(profile_slot_gear_id(inventory.profile,new_entry.slot) or "") == tostring(new_entry.gear_id)
		-- A stronger equipped weapon may rotate Mk only when it is replacing the
		-- equipped target. For a non-equipped target, the stronger donor stays in
		-- inventory, preserving the active build exactly as requested.
		if not old_was_equipped and new_is_equipped then return false end
		local _, loadout_only, favorites = protection_sets(curio_store, inventory, current_character_id())
		if not loadout_only then return false end
		local source_saved, source_reason = Lifecycle.weapon_t4_state110(inventory, old_entry.gear_id)
		if source_saved == nil then
			log_diagnostic(mod, "Smart GodRoll replacement deferred: old source preset topology " .. tostring(source_reason))
			return false
		end
		local target_rarity = math.max(tonumber(new_entry.rarity) or 0,tonumber(old_entry.rarity) or 0)
		local chain = Promise.resolved(new_entry)
		if new_entry.weapon_template ~= old_entry.weapon_template then
			chain = current_mark_switch(mod,token,curio_store,new_entry,inventory.profile,old_entry.weapon_template,loadout_only,favorites,true,old_was_equipped)
		end
		return chain:next(function(switched)
			if not switched then return false end
			local preparation = Promise.resolved(true, "no_saved_preset_t4_copy")
			if source_saved then
				preparation = ensure_replacement_rarity(mod,token,curio_store,switched.gear_id,target_rarity,old_entry.gear_id):next(function(rarity_ok,rarity_reason)
					if not rarity_ok then return false,"rarity_"..tostring(rarity_reason) end
                    if Lifecycle.h40_117.trait_only_hold59({archetype=switched.archetype or archetype_name(inventory.profile),
                        template=switched.weapon_template,item=switched.item}) then
                        if Lifecycle.cleanup_safety28.h40_pending_reason34(mod,current_character_id(),switched.gear_id) then
                            return false,"provisional_trait_intent_pending59"
                        end
                        return true,"provisional_traits_not_configured59"
                    end
					return restore_t4_traits(mod,token,curio_store,switched.gear_id,old_entry.item,old_entry.gear_id)
				end)
			end
			return preparation:next(function(traits_ok,traits_reason)
				if not traits_ok then
					log_diagnostic(mod,"Smart GodRoll replacement kept the old weapon because preset T4 preparation failed: "..tostring(traits_reason))
					return false
				end
					return refresh_inventory(curio_store):next(function(prepared_inventory)
						local prepared = prepared_inventory.by_id[tostring(switched.gear_id)]
						if not prepared or not bestdump_for_template(curio_store,prepared.item,prepared_inventory.profile,old_entry.weapon_template) then return false end
						local still_saved, preset_reason = Lifecycle.weapon_t4_state110(prepared_inventory,old_entry.gear_id)
						if still_saved == nil or still_saved ~= source_saved then
							log_diagnostic(mod, "Smart replacement source preset state changed: "..tostring(preset_reason))
							return false
						end

						-- V4.5.58: a saved build is no longer a permanent veto on a proven
						-- better copy. Rewrite every preset slot that references the old gear_id
						-- before any destructive retirement. If preset migration cannot be fully
						-- verified, keep both weapons and leave the build topology untouched.
						local preset_tx, preset_reason = migrate_saved_preset_references(old_entry.gear_id, prepared.gear_id)
						if not preset_tx then
							log_diagnostic(mod, "Smart GodRoll replacement kept both copies because saved-build migration failed: " .. tostring(preset_reason))
							return false
						end

						local function rollback_presets(reason)
							local restored = rollback_saved_preset_references(preset_tx)
							if not restored then
								replacement_guard.abort_cleanup = true
								log_info(mod, "Saved-build rollback could not be verified; destructive cleanup blocked. Reason: " .. tostring(reason))
							end
							return false
						end

						local function rollback_active_and_presets(reason)
							if not old_was_equipped then return Promise.resolved(rollback_presets(reason)) end
							return equip_item(old_entry.slot, old_entry):next(function()
								return verify_equipped(old_entry.slot, old_entry.gear_id):next(function(rolled_back)
									if not rolled_back then replacement_guard.abort_cleanup = true end
									rollback_presets(reason)
									return false
								end)
							end):catch(function()
								replacement_guard.abort_cleanup = true
								rollback_presets(reason)
								return false
							end)
						end

						local ready = Promise.resolved(true)
						if old_was_equipped then
							replacement_guard.attempted = true
							replacement_guard.old_gear_id = old_entry.gear_id
							replacement_guard.new_gear_id = prepared.gear_id
							replacement_guard.slot = old_entry.slot
							ready = equip_item(old_entry.slot,prepared):next(function()
								return verify_equipped(old_entry.slot,prepared.gear_id):next(function(confirmed)
									if not confirmed then
										replacement_guard.abort_cleanup = true
										return rollback_active_and_presets("equip_not_confirmed")
									end
									replacement_guard.confirmed=true
									replacement_guard.attempted=false
									-- Smart replacement itself spends only what is required to preserve
									-- the old build. Do not grant the generic rarity upgrader permission
									-- to consume the protected build reserve merely because we equipped it.
									refresh_after_mutation()
									return true
								end)
							end):catch(function(error_value)
								replacement_guard.abort_cleanup=true
								log_info(mod,"Smart GodRoll equip failed safely; rolling back saved builds: "..tostring(error_value))
								return rollback_active_and_presets("equip_failed")
							end)
						end
						return ready:next(function(equip_ok)
							if not equip_ok then return false end
							if not verify_preset_reference_transaction(preset_tx, prepared.gear_id) then
								return rollback_active_and_presets("preset_migration_lost_before_retirement")
							end
							local function still_replaced30(latest,current_old)
								local current_keeper=latest.by_id[tostring(prepared.gear_id)]
								if not current_old or not current_keeper or current_old.weapon_template~=old_entry.weapon_template
									or current_keeper.weapon_template~=old_entry.weapon_template
									or not bestdump_for_template(curio_store,current_keeper.item,latest.profile,old_entry.weapon_template)
									or not stronger_copy_is_prepared_to_retire(current_keeper,current_old)
									or not verify_preset_reference_transaction(preset_tx,current_keeper.gear_id) then return false end
									local value=replacement_still_smart(current_old,current_keeper)
									return type(value)=="table" and value.ok==true
							end
							-- Native equip and all migrated references are verified above.
							-- Retire this owner's completed replacement reservation; the
							-- final native snapshot still proves the keeper independently.
							pending_weapon_targets[tostring(old_entry.gear_id)]=nil
							return retire_replaced_godroll(mod,token,curio_store,old_entry,still_replaced30):next(function(retired,retire_reason)
								if retired then
									log_diagnostic(mod,string.format("Smart GodRoll replacement complete: Mk %s Power %d -> Mk %s Power %d (+%d), migrated %d saved build slot(s); old=%s new=%s.",tostring(old_entry.weapon_template),tonumber(evaluation.old_power) or 0,tostring(prepared.weapon_template),tonumber(evaluation.new_power) or 0,tonumber(evaluation.power_gain) or 0,#preset_tx.refs,tostring(old_entry.gear_id),tostring(prepared.gear_id)))
								else
									log_diagnostic(mod,"Smart GodRoll new weapon is ready and saved builds already use it, but old copy was kept safely: "..tostring(retire_reason))
								end
								return retired
							end)
						end)
					end)
				end)
		end)
	end):catch(function(error_value)
		log_info(mod,"Smart GodRoll replacement stopped safely; both weapons kept: "..tostring(error_value))
		return false
	end)
end

local function process_smart_replacements(mod, token, curio_store, expected_purchases, replacement_exceptions, replacement_guard)
	local replacements = replacement_expected_entries(expected_purchases)
	local sequence = Promise.resolved(0)
	for _,expected in ipairs(replacements) do
		sequence = sequence:next(function(total)
			if replacement_guard.abort_cleanup then return total end
            if expected and expected.progression_old61 then return total end
			if expected and expected.replacement_target_gear_id then pending_weapon_targets[tostring(expected.replacement_target_gear_id)] = true end
			return execute_smart_replacement(mod,token,curio_store,expected,replacement_exceptions,replacement_guard):next(function(changed)
				if changed and expected and expected.replacement_target_gear_id then pending_weapon_targets[tostring(expected.replacement_target_gear_id)] = nil end
				return total + (changed and 1 or 0)
			end)
		end)
	end
	return sequence
end



-- v4.5.41: A higher-Power strict #1 spare can be recovered after restart,
-- reallocated to the weakest compatible Mk without needing a crafting quote,
-- and kept safely until later rarity/T4 preparation is affordable.
local function find_inventory_pending_expectation(mod, token, curio_store)
	if not context_is_current(mod, token) then return Promise.resolved(nil) end
	return refresh_inventory(curio_store):next(function(inventory)
		local _, loadout_only = protection_sets(curio_store, inventory, current_character_id())
		if not loadout_only then return nil end
		local saved_presets = saved_preset_gear_ids()
		if saved_presets == nil then return nil end
		local equipped_ids = current_equipped_gear_ids(inventory.profile)
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        if not links then return nil end
		local families = {}
		for family in pairs(inventory.by_family or {}) do families[#families + 1] = family end
		table.sort(families)

		local function inspect(index)
			local family = families[index]
			if not family then return Promise.resolved(nil) end
			local strict, counts = {}, {}
			for _, entry in ipairs(inventory.by_family[family] or {}) do
				if bestdump_for_template(curio_store, entry.item, inventory.profile, entry.weapon_template) then
					strict[#strict + 1] = entry
					counts[entry.weapon_template] = (counts[entry.weapon_template] or 0) + 1
				end
			end
			-- A pending spare is recognized by a DUPLICATE strict Mk, not by having
			-- every mastery Mk unlocked/covered. A missing Mk is no longer a veto on
			-- later recovery of a stronger same-Mk base after a restart.
			local has_spare = false
			for _, count in pairs(counts) do if count > 1 then has_spare = true break end end
			if #strict < 2 or not has_spare then return inspect(index + 1) end
			local donors = {}
			for _, entry in ipairs(strict) do
				local donor_id = tostring(entry.gear_id)
				local donor_safe = saved_presets[donor_id] ~= true
					and (loadout_only[donor_id] ~= true or equipped_ids[donor_id] == true)
				if donor_safe and Lifecycle.cleanup_safety28.progression_role71(links,current_character_id(),donor_id)=='UNBOUND'
                    and (counts[entry.weapon_template] or 0) > 1 then
					donors[#donors + 1] = entry
				end
			end
			table.sort(donors, function(left, right)
				if left.item_level ~= right.item_level then return left.item_level > right.item_level end
				if left.rarity ~= right.rarity then return left.rarity > right.rarity end
				return tostring(left.gear_id) < tostring(right.gear_id)
			end)
			for _, donor in ipairs(donors) do
				local target, evaluation = weakest_replaceable_strict_godroll(curio_store, inventory, family, donor)
				if target and evaluation and evaluation.ok
                    and Lifecycle.cleanup_safety28.progression_role71(links,current_character_id(),target.gear_id)=='UNBOUND' then
					return Promise.resolved({
						acquisition_reason = "smart_replacement",
						replacement_target_gear_id = target.gear_id,
						replacement_target_template = target.weapon_template,
						replacement_evaluation = evaluation,
						gear_ids = { donor.gear_id },
						character_id = current_character_id(),
						weapon_family = family,
						weapon_template = donor.weapon_template,
					})
				end
			end
			return inspect(index + 1)
		end
		return inspect(1)
	end)
end

local function process_inventory_pending_replacements(mod, token, curio_store, replacement_exceptions, replacement_guard)
	local completed = 0
	local function step()
		if completed >= MAX_INVENTORY_PENDING_REPLACEMENTS_PER_PASS or replacement_guard.abort_cleanup or not context_is_current(mod, token) then return Promise.resolved(completed) end
		return find_inventory_pending_expectation(mod, token, curio_store):next(function(expected)
			if not expected then return completed end
			pending_weapon_targets[tostring(expected.replacement_target_gear_id)] = true
			log_diagnostic(mod, string.format("Recovered pending GodRoll replacement from inventory: old=%s targetMk=%s donor=%s.", tostring(expected.replacement_target_gear_id), tostring(expected.replacement_target_template), tostring(expected.gear_ids and expected.gear_ids[1] or "?")))
			return execute_smart_replacement(mod, token, curio_store, expected, replacement_exceptions, replacement_guard):next(function(changed)
				if not changed then return completed end
				pending_weapon_targets[tostring(expected.replacement_target_gear_id)] = nil
				completed = completed + 1
				return step()
			end)
		end)
	end
	return step()
end

local function revalidate_surplus_candidate(mod, token, curio_store, gear_id)
	if not context_is_current(mod, token) then return Promise.resolved(nil) end
    local scope=Lifecycle.menu56
    local read=scope and scope.refresh_profile():next(function()return scope.global_snapshot66()end) or fetch_all_profiles()
	return read:next(function(result)
		if not context_is_current(mod, token) then return nil end
		local ok, candidates = pcall(curio_store.cleanup_godroll_candidates, mod, result and result.gear, result and result.profiles, nil)
		if not ok or type(candidates) ~= "table" then return nil end
		local character_id = current_character_id()
		for _, candidate in ipairs(candidates) do
			if tostring(candidate.character_id) == tostring(character_id) and tostring(candidate.gear_id) == tostring(gear_id) then
				return candidate
			end
		end
		return nil
	end):catch(function() return nil end)
end

local function cleanup_surplus(mod, token, curio_store, owned_mastery_current, sale_current98, sale_snapshot100, sale_stage100)
    local blocked = {}
    local sale_checks98=0
	local operations = 0
	local character_id = current_character_id()
	if not character_id then return Promise.resolved({mastery=0, sold=0, waiting=0}) end
	local totals = {mastery=0, sold=0, waiting=0}
    local candidates100
    local sale_mastery102={}

	local function next_candidate()
        local limit=sale_current98 and 1 or type(owned_mastery_current)=="function" and Lifecycle.cleanup_safety28.max_batch or MAX_CLEANUP_OPERATIONS_PER_PASS
        if sale_current98 and (sale_current98()~=true or sale_checks98>=8) then return Promise.resolved(totals) end
        if operations >= limit then
            totals.batch_exhausted=true
            return Promise.resolved(totals)
        end
        if not context_is_current(mod,token) then
            totals.interrupted=true
            return Promise.resolved(totals)
        end
        local read=sale_snapshot100 and Promise.resolved(sale_snapshot100) or fetch_all_profiles()
        return read:next(function(result)
            if not context_is_current(mod,token) then return totals end
            local ok,candidates=true,candidates100
            if not candidates then
                ok,candidates=pcall(curio_store.cleanup_godroll_candidates,mod,result and result.gear,result and result.profiles,nil)
                if sale_current98 and ok and type(candidates)=='table' then candidates100=candidates end
            end
            if not ok or type(candidates)~='table' then return totals end
            local candidate
            if sale_current98 then
                local cursor=Lifecycle.sale_cursor98
                local after,first
                for _,value in ipairs(candidates) do
                    if tostring(value.character_id)==tostring(character_id) and not blocked[value.gear_id] then
                        if not first or value.gear_id<first.gear_id then first=value end
                        if cursor and cursor.owner==character_id and value.gear_id>cursor.id
                            and (not after or value.gear_id<after.gear_id) then after=value end
                    end
                end
                candidate=after or first
                if candidate then Lifecycle.sale_cursor98={owner=character_id,id=candidate.gear_id} end
            else
                for _, value in ipairs(candidates) do
                    if tostring(value.character_id) == tostring(character_id) and not blocked[value.gear_id] then candidate=value break end
                end
            end
            if not candidate then return totals end
            sale_checks98=sale_checks98+1
            if sale_current98 and sale_current98()~=true then return totals end
			if not candidate.parent_pattern then blocked[candidate.gear_id]=true; return next_candidate() end

			-- Revalidate the exact item against a fresh protection/collection snapshot
			-- immediately before any mutation. Favorite/equip/loadout changes that
			-- happened after candidate selection therefore turn into KEEP.
			return revalidate_surplus_candidate(mod, token, curio_store, candidate.gear_id):next(function(fresh_candidate)
				if not fresh_candidate or not fresh_candidate.parent_pattern then
					blocked[candidate.gear_id]=true
					return next_candidate()
				end

                local needs_mastery=mod:get("h40_auto_craft117_enabled")==true
                local pattern=fresh_candidate.parent_pattern
                local cached=sale_current98 and sale_mastery102[pattern]
                if needs_mastery and sale_current98 and sale_mastery102[pattern]==false then
                    blocked[fresh_candidate.gear_id]=true
                    return next_candidate()
                end
                local guard=cached and callback('mutation_guard63')
                local mastery_read=Promise.resolved()
                if needs_mastery then
                    if cached and guard and guard.family_current101(cached) then
                        mastery_read=Promise.resolved(cached)
                    else
                        mastery_read=get_mastery(pattern):next(function(data)
                            if sale_current98 then sale_mastery102[pattern]=data end
                            return data
                        end,function(reason)
                            if sale_current98 then sale_mastery102[pattern]=false end
                            return Promise.rejected(reason)
                        end)
                    end
                end
				return mastery_read:next(function(mastery_data)
					local prefer_discard,disposition_reason = retirement_prefers_discard(fresh_candidate, mastery_data,{
                        mastery_enabled=mod:get('h40_auto_craft117_enabled')==true,allow_paid_upgrade=false})
                    log_diagnostic(mod,string.format('ROUTE31 gear_id=%s power=%s rarity=%s mk=%s owner=GENERIC_NON_GODROLL_SURPLUS action=%s reason=%s',
                        tostring(fresh_candidate.gear_id),tostring(fresh_candidate.item_level),tostring(fresh_candidate.rarity),
                        tostring(fresh_candidate.weapon_template),prefer_discard==true and 'SELL' or prefer_discard==false and 'MASTERY' or 'KEEP',tostring(disposition_reason)))
                    if sale_current98 and (sale_current98()~=true
                        or not (prefer_discard==false and type(owned_mastery_current)=='function'
                            or prefer_discard==true and (disposition_reason=='mastery_complete'
                                or disposition_reason=='mastery_runtime_disabled' or disposition_reason=='native_zero_useful_xp_verified'))) then
                        blocked[fresh_candidate.gear_id]=true
                        return next_candidate()
                    end
                    if prefer_discard==nil then
                        blocked[fresh_candidate.gear_id]=true
                        if disposition_reason=="owned_minimum_rarity_preparation_required60" then totals.deferred_to_final=(totals.deferred_to_final or 0)+1
                        else totals.waiting=totals.waiting+1 end
                        log_diagnostic(mod,"HOTFIX146 safe defer owned weapon: "..tostring(disposition_reason))
                        return next_candidate()
                    end
                    if sale_current98 and sale_snapshot100 then
                        local operation=prefer_discard and 'SELL' or 'XP'
                        local hold=not Lifecycle.direct_sale_scope101(mod,character_id,sale_snapshot100.gear,
                            fresh_candidate.keeper_gear_id101,fresh_candidate.gear_id,fresh_candidate.parent_pattern)
                            or mod.disposal_block109(operation,character_id,{fresh_candidate.gear_id},sale_snapshot100.gear,nil,true)
                        if hold then blocked[fresh_candidate.gear_id]=true;return next_candidate() end
                    end
                    if not prefer_discard then
                        -- Normal cleanup still never extracts. The separately
                        -- authorized owned-surplus phase uses no shop purchase
                        -- or rarity upgrade and keeps this SAME mutation owner.
                        if type(owned_mastery_current)=="function" and owned_mastery_current()==true
                            and mod:get("h40_auto_craft117_enabled")==true
                            and mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true then
                            local minimum=Lifecycle.mastery_native_minimum()
                            if not minimum or (tonumber(fresh_candidate.rarity) or -1)<minimum then
                                blocked[fresh_candidate.gear_id]=true
                                totals.deferred_to_final=(totals.deferred_to_final or 0)+1
                                log_diagnostic(mod,"MASTERY_OWNED_DEFERRED reason=native_rarity_upgrade_required")
                                return next_candidate()
                            end
                            local id=tostring(fresh_candidate.gear_id)
                            local function revalidate(ids,raw_gear)
                                if not context_is_current(mod,token) or owned_mastery_current()~=true
                                    or callback("account_mutation_pending")~=false
                                    or mod:get("h40_auto_craft117_enabled")~=true then
                                    return false,"MASTERY_OWNED_AUTHORITY_CHANGED"
                                end
                                local pm=Managers and Managers.player
                                local player=Lifecycle.native85.local_player85(pm)
                                local profile=Lifecycle.menu56 and Lifecycle.menu56.profile()
                                    or not Lifecycle.menu56 and player and type(player.profile)=="function" and player:profile()
                                if type(profile)~="table" or tostring(profile.character_id or "")~=tostring(character_id)
                                    or tostring(current_character_id())~=tostring(character_id) then
                                    return false,"MASTERY_PROFILE_CHANGED"
                                end
                                local saved=saved_preset_gear_ids()
                                if type(saved)~="table" then return false,"MASTERY_SAVED_PRESETS_UNVERIFIED" end
                                add_loadout_gear_ids(saved,profile.loadout)
                                add_loadout_gear_ids(saved,profile.loadout_item_ids)
                                if saved[id] or pending_weapon_targets[id] then return false,"MASTERY_EQUIPPED_PRESET_OR_REPLACEMENT" end
                                local ok,rows=pcall(curio_store.cleanup_godroll_candidates,mod,raw_gear,{profile},nil)
                                if not ok or type(rows)~="table" then return false,"MASTERY_SURPLUS_UNVERIFIED" end
                                for _,row in ipairs(rows) do
                                    if tostring(row.gear_id)==id and tostring(row.character_id)==tostring(character_id)
                                        and row.parent_pattern==fresh_candidate.parent_pattern
                                        and row.weapon_template==fresh_candidate.weapon_template
                                        and row.keeper_gear_id101==fresh_candidate.keeper_gear_id101
                                        and row.rarity==fresh_candidate.rarity and row.rarity>=minimum
                                        and row.power_verified98==true and row.item_level==fresh_candidate.item_level
                                        and Lifecycle.positive_mastery_sacrifice_xp35(row)
                                        and Lifecycle.estimated_mastery_sacrifice_xp(row)==Lifecycle.estimated_mastery_sacrifice_xp(fresh_candidate) then
                                        if sale_current98 and not Lifecycle.direct_sale_scope101(mod,character_id,raw_gear,
                                            row.keeper_gear_id101,row.gear_id,row.parent_pattern) then
                                            return false,'MASTERY_PARTICIPANT_SCOPE_CHANGED110'
                                        end
                                        return true
                                    end
                                end
                                return false,"MASTERY_NO_LONGER_VERIFIED_SURPLUS"
                            end
                            if sale_current98 then
                                if not sale_stage100 or not sale_stage100('OWNED_USEFUL_XP109') then return totals end
                                totals.xp109=true;totals.attempted100=true
                            end
                            operations=operations+1
                            return sacrifice(mod,fresh_candidate,mastery_data,revalidate,nil,token,curio_store):next(function(result)
                                if result and result.completed==true then
                                    totals.mastery=totals.mastery+1
                                    log_diagnostic(mod,"MASTERY_OWNED_COMPLETED native_ack=true xp_readback=true gear_removal_readback=true")
                                elseif result and result.deferred60 then blocked[id]=true;totals.deferred_to_final=(totals.deferred_to_final or 0)+1
                                else blocked[id]=true;totals.waiting=totals.waiting+1 end
                                return next_candidate()
                            end):catch(function(reason)
                                blocked[id]=true;totals.waiting=totals.waiting+1
                                log_diagnostic(mod,"MASTERY_OWNED_UNCONFIRMED reason="..tostring(type(reason)=="table" and reason.description or reason))
                                return next_candidate()
                            end)
                        end
                        blocked[fresh_candidate.gear_id]=true
                        totals.deferred_to_final=(totals.deferred_to_final or 0)+1
                        log_diagnostic(mod,"MASTERY_FINAL_PHASE_DEFERRED gear="..tostring(fresh_candidate.gear_id).." reason=normal_cleanup")
                        return next_candidate()
                    end
                    if prefer_discard then
                        return revalidate_surplus_candidate(mod, token, curio_store, fresh_candidate.gear_id):next(function(confirmed)
							if not confirmed or sale_current98 and (confirmed.parent_pattern~=fresh_candidate.parent_pattern
                                or confirmed.weapon_template~=fresh_candidate.weapon_template or confirmed.item_level~=fresh_candidate.item_level
                                or confirmed.rarity~=fresh_candidate.rarity) then blocked[fresh_candidate.gear_id]=true;return next_candidate() end
                            if not context_is_current(mod, token) or sale_current98 and sale_current98()~=true then return next_candidate() end
                            operations=operations+1
							local function revalidate_generic_delete30(ids,raw_gear)
                                if not context_is_current(mod,token) or tostring(current_character_id())~=tostring(character_id)
                                    or sale_current98 and sale_current98()~=true
									or pending_weapon_targets[tostring(confirmed.gear_id)] then
									return false,"GENERIC_DELETE_CONTEXT_CHANGED"
								end
								local pm=Managers and Managers.player
								local player=Lifecycle.native85.local_player85(pm)
                                local profile=Lifecycle.menu56 and Lifecycle.menu56.profile()
                                    or not Lifecycle.menu56 and player and type(player.profile)=="function" and player:profile()
								if type(profile)~="table" or tostring(profile.character_id or "")~=tostring(character_id) then
									return false,"GENERIC_DELETE_PROFILE_CHANGED"
								end
								local read,rows=pcall(curio_store.cleanup_godroll_candidates,mod,raw_gear,{profile},nil)
								if not read or type(rows)~="table" then return false,"GENERIC_DELETE_TOPOLOGY_UNREADABLE" end
								for _,row in ipairs(rows) do
									if tostring(row.gear_id)==tostring(confirmed.gear_id)
										and tostring(row.character_id)==tostring(character_id)
										and row.weapon_template==confirmed.weapon_template
										and row.parent_pattern==confirmed.parent_pattern
                                        and row.keeper_gear_id101==fresh_candidate.keeper_gear_id101
                                        and row.power_verified98==true and row.item_level==fresh_candidate.item_level
                                        and row.rarity==fresh_candidate.rarity then
                                        if sale_current98 and not Lifecycle.direct_sale_scope101(mod,character_id,raw_gear,row.keeper_gear_id101,row.gear_id,row.parent_pattern) then
                                            return false,'GENERIC_DELETE_PARTICIPANT_SCOPE_CHANGED101'
                                        end
                                        local mastery_enabled=mod:get('h40_auto_craft117_enabled')==true
                                        local guard=callback('mutation_guard63')
                                        if mastery_enabled~=needs_mastery or mastery_enabled and (not guard
                                            or type(guard.family_current101)~='function' or not guard.family_current101(mastery_data)) then
                                            return false,'GENERIC_DELETE_MASTERY_EVIDENCE_CHANGED101'
                                        end
                                        local sell,reason=retirement_prefers_discard(row,mastery_data,{
                                            mastery_enabled=mastery_enabled,allow_paid_upgrade=false})
                                        return sell==true and reason==disposition_reason,reason
                                    end
								end
								return false,"GENERIC_DELETE_NO_LONGER_SURPLUS"
							end
							if sale_stage100 and sale_stage100('DIRECT_SALE_INTENT100')~=true then return totals end
                            if sale_current98 then totals.attempted100=true end
                            return discard(confirmed,revalidate_generic_delete30,nil,true):next(function()
                                totals.sold=totals.sold+1;return next_candidate()
                            end):catch(function()
                                blocked[fresh_candidate.gear_id]=true
                                if sale_current98 then totals.waiting=totals.waiting+1;return totals end
                                return next_candidate()
                            end)
						end)
					end

                    -- The alternate branch (retire for XP, including any
                    -- rarity upgrade) is not legal in NORMAL_OPERATIONS.
                    blocked[fresh_candidate.gear_id]=true
                    totals.deferred_to_final=(totals.deferred_to_final or 0)+1
                    return next_candidate()
				end):catch(function()
					-- Mastery state unavailable means KEEP, never fall through to sell.
					blocked[fresh_candidate.gear_id]=true
					return next_candidate()
				end)
			end)
		end)
	end
	if type(owned_mastery_current)=="function" and owned_mastery_current()==true then
        local services=Managers and Managers.data_service or {}
        return Lifecycle.cleanup_safety28.reconcile_mastery(mod,services.gear,services.crafting,
            services.mastery,character_id,nil,claim_mastery_if_needed,Lifecycle.strict_mastery_read64):next(function(recovered)
                totals.mastery=tonumber(recovered and recovered.settled) or 0
                totals.waiting=tonumber(recovered and recovered.pending) or 0
                if totals.waiting>0 then return totals end
                return next_candidate():next(function(ordinary)
                    if not ordinary or ordinary.interrupted or ordinary.batch_exhausted
                        or (tonumber(ordinary.waiting) or 0)>0 or owned_mastery_current()~=true
                        or mod:get("h40_auto_craft117_enabled")~=true
                        or mod:get("automatic_curio_godroll_cleanup_weaker_copies")~=true then return ordinary end
                    local remaining=Lifecycle.cleanup_safety28.max_batch-operations
                    if remaining<=0 then ordinary.batch_exhausted=true;return ordinary end
                    return retire_surplus_owned_godrolls(mod,token,curio_store,owned_mastery_current,remaining):next(function(retired)
                        if type(retired)~="table" then ordinary.waiting=ordinary.waiting+1;return ordinary end
                        ordinary.mastery=ordinary.mastery+(tonumber(retired.mastery) or 0)
                        ordinary.sold=ordinary.sold+(tonumber(retired.sold) or 0)
                        ordinary.waiting=ordinary.waiting+(tonumber(retired.waiting) or 0)
                        ordinary.retired_godrolls=tonumber(retired.retired) or 0
                        if retired.interrupted then ordinary.interrupted=true end
                        if retired.batch_exhausted then ordinary.batch_exhausted=true end
                        return ordinary
                    end)
                end)
            end)
    end
	return next_candidate()
end

-- V4.4.38: inventory hygiene must not be coupled to the Armoury purchase gate.
-- This narrow entry point performs ONLY surplus Mastery/discard work (including the
-- minimum rarity upgrade required for Mastery). It does not Favorite, equip, switch Mk,
-- upgrade equipped GodRolls, scan the store, or buy anything.
-- HOTFIX28: promote a strictly better already-owned exact-Mk weapon in the
-- Morningstar, including when the currently equipped copy IS a strict GodRoll.
-- Only stable native gear and preset readback counts as success. All T4 traits
-- on the old weapon are copied to the new one BEFORE active/saved switching.
local function promote_same_mk_one28(mod, token, curio_store, slot, replacement_guard)
	if not context_is_current(mod,token) then return Promise.resolved(false) end
	return refresh_inventory(curio_store):next(function(inventory)
		local profile=inventory.profile
		local current_id=profile_slot_gear_id(profile,slot)
		local old=current_id and inventory.by_id[tostring(current_id)]
		if not old or not old.family or not old.weapon_template then return false end
		local saved=saved_preset_gear_ids()
		local _,loadout_only,favorites=protection_sets(curio_store,inventory,current_character_id())
		if not saved or not loadout_only then
			log_diagnostic(mod,'WEAPON29 promote-blocked: loadout topology unavailable')
			return false
		end
		local selected
		for _,candidate in ipairs(inventory.by_family[old.family] or {}) do
			if candidate.gear_id~=old.gear_id and candidate.weapon_template==old.weapon_template
				and not loadout_only[candidate.gear_id]
				and bestdump_for_template(curio_store,candidate.item,inventory.profile,candidate.weapon_template)
				and (tonumber(candidate.item_level) or 0)>=(tonumber(old.item_level) or 0)
				and (not bestdump_for_template(curio_store,old.item,inventory.profile,old.weapon_template)
					or (tonumber(candidate.item_level) or 0)>(tonumber(old.item_level) or 0))
				and better_strict_entry(candidate,selected) then
				selected=candidate
			end
		end
		if not selected then return false end
		if mod:get("automatic_non_godroll_migration32")==true and not old.is_godroll then return false end
        local selected_id,old_id=tostring(selected.gear_id),tostring(old.gear_id)
		local source_saved, source_reason = Lifecycle.weapon_t4_state110(inventory,old_id)
		if source_saved == nil then
			log_diagnostic(mod,"WEAPON110 promote-deferred: source topology "..tostring(source_reason))
			return false
		end
		local needed_rarity=math.max(tonumber(old.rarity) or 0,tonumber(selected.rarity) or 0)
		local preparation=Promise.resolved(true,'no_saved_preset_t4_copy')
		if source_saved and selected.rarity<needed_rarity then
			preparation=ensure_replacement_rarity(mod,token,curio_store,selected_id,needed_rarity,old_id)
		end
		return preparation:next(function(ready,reason)
			if not ready then
				log_diagnostic(mod,'WEAPON29 promote-deferred '..tostring(selected_id)..' rarity='..tostring(reason))
				return false
			end
			local t4_preparation = source_saved
				and restore_t4_traits(mod,token,curio_store,selected_id,old.item,old_id)
				or Promise.resolved(true,'no_saved_preset_t4_copy')
			return t4_preparation:next(function(traits_ready,why)
				if not traits_ready then
					log_diagnostic(mod,'WEAPON29 promote-deferred '..tostring(selected_id)..' t4='..tostring(why))
					return false
				end
				return refresh_inventory(curio_store):next(function(fresh)
					local keeper=fresh.by_id[selected_id]
					local previous=fresh.by_id[old_id]
					local _,protected_marks=protection_sets(curio_store,fresh,current_character_id())
					local still_saved, preset_reason = Lifecycle.weapon_t4_state110(fresh,old_id)
					if not context_is_current(mod,token) or not keeper or not previous or not protected_marks
						or protected_marks[selected_id] or tostring(profile_slot_gear_id(fresh.profile,slot))~=old_id
						or keeper.weapon_template~=previous.weapon_template
						or (tonumber(keeper.item_level) or 0)<(tonumber(previous.item_level) or 0)
						or still_saved == nil or still_saved ~= source_saved
						or (source_saved and not stronger_copy_is_prepared_to_retire(keeper,previous)) then
						log_diagnostic(mod,'WEAPON29 promote-deferred: authoritative recheck failed')
						return false
					end
					local weapon_favorite=Promise.resolved(true)
					if favorites and favorites[old_id] then
						weapon_favorite=set_item_favorite(selected_id,true):next(function(ok)
							if not ok then return false end
							return refresh_inventory(curio_store):next(function(probe)
								local _,_,probe_favorites=protection_sets(curio_store,probe,current_character_id())
								return probe_favorites and probe_favorites[selected_id]==true or false
							end)
						end):catch(function() return false end)
					end
					return weapon_favorite:next(function(pref_ok)
						if not pref_ok then
							log_diagnostic(mod,'WEAPON29 promotion postponed: Favorite transfer not confirmed')
							return false
						end
					replacement_guard.attempted=true
					replacement_guard.old_gear_id=old_id
					replacement_guard.new_gear_id=selected_id
					replacement_guard.slot=slot
					return equip_item(slot,keeper):next(function()
						return verify_equipped(slot,selected_id):next(function(confirmed)
							if not confirmed then
								replacement_guard.abort_cleanup=true
								return false
							end
							local preset_tx,fail_reason=migrate_saved_preset_references(old_id,selected_id)
							if not preset_tx then
								replacement_guard.abort_cleanup=true
								log_diagnostic(mod,'WEAPON29 preset migration blocked: '..tostring(fail_reason))
								return equip_item(slot,previous):next(function()
									return verify_equipped(slot,old_id):next(function(rolled_back)
										if not rolled_back then replacement_guard.abort_cleanup=true end
										return false
									end)
								end):catch(function() return false end)
							end
							replacement_guard.confirmed=true
							replacement_guard.attempted=false
							refresh_after_mutation()
							log_info(mod,string.format('WEAPON29 promoted %s Mk=%s Power %d -> %d saved_builds=%d old=%s new=%s',
								slot,keeper.weapon_template,tonumber(previous.item_level) or 0,
								tonumber(keeper.item_level) or 0,#preset_tx.refs,old_id,selected_id))
							return true
						end)
					end):catch(function(err)
						replacement_guard.abort_cleanup=true
						log_diagnostic(mod,'WEAPON29 equip uncertain: '..tostring(err))
						return false
					end)
						-- removed redundant closure
					end) -- weapon favorite transfer
				end)
			end)
		end)
	end)
end

local function promote_owned_weapons28(mod,token,curio_store,replacement_guard)
	return promote_same_mk_one28(mod,token,curio_store,'slot_secondary',replacement_guard):next(function()
		if replacement_guard.abort_cleanup then return false end
		return promote_same_mk_one28(mod,token,curio_store,'slot_primary',replacement_guard)
	end)
end

-- Compare exact Mk before surplus retirement. Two genuine GodRolls still
-- need Power, rarity and T4 preservation. A plain non-GodRoll already covered
-- by a verified strict GodRoll of the SAME Mk is expendable independently of
-- those stats (HOTFIX52). Distinct Mk and unknown/donor-quality stay protected.
local function keeper_for_exact_mk28(curio_store,inventory,template,excluded_id)
	local best
	for _,entry in ipairs(inventory.all or {}) do
		if entry.weapon_template==template and entry.gear_id~=excluded_id then
			local strict=bestdump_for_template(curio_store,entry.item,inventory.profile,template)~=nil
			local quality=entry.quality
			if strict or quality then
				if not best or (strict and not best.strict)
					or (strict==best.strict and (tonumber(entry.item_level) or 0)>(tonumber(best.entry.item_level) or 0))
					or (strict==best.strict and entry.item_level==best.entry.item_level and entry.rarity>best.entry.rarity) then
					best={entry=entry,strict=strict}
				end
			end
		end
	end
	return best and best.entry
end

-- All strict copies of one exact Mk compete in a single owner-scoped group.
function Lifecycle.canonical_weapon43(curio_store,inventory,template,family)
    local group={}
    for _,entry in ipairs(inventory.all or {}) do
        if entry.weapon_template==template and entry.family==family then
            if type(entry.verdict)~="table" then return nil,"STRICT_VERDICT_UNKNOWN" end
            if bestdump_for_template(curio_store,entry.item,inventory.profile,template) then group[#group+1]=entry end
        end
    end
    if #group==1 then return group[1],"ONLY_STRICT_KEEPER" end
    local used=current_equipped_gear_ids(inventory.profile)
    local saved=saved_preset_gear_ids()
    if not saved then return nil,"PRESET_SNAPSHOT_UNKNOWN" end
    for id in pairs(saved) do used[id]=true end
    return ReplacementPolicy.canonical43(group,used)
end

local function eligible_exact_mk_retirement28(curio_store,inventory,old_id,keeper_id)
	local old=inventory.by_id[tostring(old_id)]
	local keeper=inventory.by_id[tostring(keeper_id)]
	if not old or not keeper or old.gear_id==keeper.gear_id then return false,'missing' end
	if not old.weapon_template or old.weapon_template~=keeper.weapon_template
		or not old.family or old.family~=keeper.family or old.item.item_type~=keeper.item.item_type then return false,'not-same-mk' end
    local canonical,why=Lifecycle.canonical_weapon43(curio_store,inventory,old.weapon_template,old.family)
    if not canonical or canonical.gear_id~=keeper_id then return false,why or "NOT_CANONICAL_KEEPER" end
    if not old.verdict or not keeper.verdict then return false,"VERDICT_UNKNOWN" end
    -- Legacy unreferenced lane cannot bypass the durable migration lane for
    -- Godrolls. All true/alternate Godroll copies go through its readback.
    if old.is_godroll then return false,"CANONICAL_MIGRATION43_REQUIRED" end
    if not verified_plain_trash_with_strict_keeper52(curio_store,inventory,old,keeper) then return false,"UNVERIFIED_ORDINARY" end
	local strict_groups=strict_template_groups(curio_store,inventory,old.family)
	local reserved,reliable=mk28_reserved_donors(curio_store,inventory,strict_groups)
	if not reliable then return false,'saved-presets-unavailable' end
	if reserved[old.gear_id] then return false,'future-mk-donor:'..tostring(reserved[old.gear_id]) end
	-- A higher-Power sibling that ALREADY has a physical Mk in inventory
	-- cannot reserve every otherwise redundant exact-Mk copy indefinitely.
	-- Missing Mk reservations above are still honored.
	if reserved[old.gear_id] then return false,'unfilled-mk-donor' end
	local current=current_equipped_gear_ids(inventory.profile)
	if current[old.gear_id] then return false,'active-equipped' end
	return true,'keeper-prepared'
end

local function consolidate_owned_duplicates28(mod,token,curio_store,replacement_guard)
	if mod:get('automatic_curio_godroll_cleanup_weaker_copies')~=true then return Promise.resolved(0) end
	local blocked,ops,spent_preparations={},0,0
	local function step()
		if ops>=12 or spent_preparations>=2 or replacement_guard.abort_cleanup or not context_is_current(mod,token) then return Promise.resolved(ops) end
		return refresh_inventory(curio_store):next(function(inventory)
			local _,loadout_only,favorites=protection_sets(curio_store,inventory,current_character_id())
			if not loadout_only or not saved_preset_gear_ids() then
				log_diagnostic(mod,'WEAPON29 dedup skipped: preset/protection snapshot unavailable')
				return ops
			end
			local chosen,keeper,reason
			for _,old in ipairs(inventory.all or {}) do
                local safety_reason=Lifecycle.cleanup_safety28.protected_reason(mod,current_character_id(),old.gear_id,old.item,true)
				if not safety_reason and not blocked[old.gear_id] and old.family and old.weapon_template then
					local top=keeper_for_exact_mk28(curio_store,inventory,old.weapon_template,nil)
					if top and top.gear_id~=old.gear_id
						and (verified_plain_trash_with_strict_keeper52(curio_store, inventory, old, top)
							or (tonumber(top.item_level) or 0)>=(tonumber(old.item_level) or 0)) then
						local allowed,why=eligible_exact_mk_retirement28(curio_store,inventory,old.gear_id,top.gear_id)
						if allowed then
							chosen,keeper,reason=old,top,why
							break
						else
							blocked[old.gear_id]=true
							end
					end
				end
			end
			if not chosen then return ops end
			local old_id,keeper_id=chosen.gear_id,keeper.gear_id
			blocked[old_id]=true
			local function finish()
				return refresh_inventory(curio_store):next(function(fresh)
					local safe,why=eligible_exact_mk_retirement28(curio_store,fresh,old_id,keeper_id)
					if not safe then
						log_diagnostic(mod,'WEAPON29 KEEP old='..old_id:sub(-8)..' reason='..tostring(why))
						return step()
					end
					local refs,why_refs=saved_preset_references(old_id)
					if not refs then
						log_diagnostic(mod,'WEAPON29 KEEP old='..old_id:sub(-8)..' reason='..tostring(why_refs))
						return step()
					end
					local tx,reason_migration=migrate_saved_preset_references(old_id,keeper_id)
					if not tx then
						log_diagnostic(mod,'WEAPON29 KEEP old='..old_id:sub(-8)..' migration='..tostring(reason_migration))
							replacement_guard.abort_cleanup=true
							return ops
					end
					-- Do not throw away a Favorited weapon until the keeper is
					-- independently confirmed as Favorite by the inventory readback.
					local transfer=Promise.resolved(true)
					if favorites and favorites[old_id] then
						transfer=set_item_favorite(keeper_id,true):next(function(ok)
							if not ok then return false end
							return refresh_inventory(curio_store):next(function(probe)
								local _,_,probe_favorites=protection_sets(curio_store,probe,current_character_id())
								return probe_favorites and probe_favorites[keeper_id]==true or false
							end)
						end):catch(function()return false end)
					end
					return transfer:next(function(confirmed_favorite)
						if not confirmed_favorite then
							log_diagnostic(mod,'WEAPON29 KEEP old='..old_id:sub(-8)..' favorite-transfer-unverified')
							return step()
						end
						return retire_replaced_godroll(mod,token,curio_store,chosen,function(latest)
							return eligible_exact_mk_retirement28(curio_store,latest,old_id,keeper_id)==true
						end):next(function(success,why_retire)
							if success then
								ops=ops+1
								log_info(mod,string.format('WEAPON29 dedup retired old=%s keeper=%s Mk=%s route=%s migrated=%d',
									old_id,keeper_id,chosen.weapon_template,tostring(why_retire),#tx.refs))
							else
								log_diagnostic(mod,'WEAPON29 dedup deferred old='..old_id:sub(-8)..' reason='..tostring(why_retire))
							end
							return step()
						end)
					end)
				end)
			end
			if reason=='rarity-or-t4-not-preserved' then
				local source_saved, source_reason = Lifecycle.weapon_t4_state110(inventory,old_id)
				if source_saved ~= true then
					log_diagnostic(mod,'WEAPON110 dedup skipped T4 preparation: '..tostring(source_reason))
					return step()
				end
				if not bestdump_for_template(curio_store,keeper.item,inventory.profile,keeper.weapon_template) then
					return step()
				end
				local needed=math.max(tonumber(chosen.rarity) or 0,tonumber(keeper.rarity) or 0)
				local preparation=Promise.resolved(true)
				if keeper.rarity<needed then preparation=ensure_replacement_rarity(mod,token,curio_store,keeper_id,needed,old_id) end
				spent_preparations=spent_preparations+1
				return preparation:next(function(ready,why)
					if not ready then
						log_diagnostic(mod,'WEAPON29 KEEP old='..old_id:sub(-8)..' resources-or-rarity='..tostring(why))
						return step()
					end
					return restore_t4_traits(mod,token,curio_store,keeper_id,chosen.item,old_id):next(function(ok,why_t4)
						if not ok then
							log_diagnostic(mod,'WEAPON29 KEEP old='..old_id:sub(-8)..' preserve-t4='..tostring(why_t4))
							return step()
						end
						return finish()
					end)
				end)
			end
			return finish()
		end)
	end
	return step()
end


-- HOTFIX146 MASTERY-LAST. Pure fail-closed entry verdict; no second scheduler.
-- Call only AFTER the final cleanup Promise has settled, never from run_batch.
function Lifecycle.mastery_final_barrier146(state)
    if type(state)~='table' then return false,'normal_phase_unknown' end
    if state.context_current~=true then return false,'context_changed' end
    if state.progression_safe60~=true then return false,'progression_transaction_state_unsettled60' end
    if state.normal_cleanup_settled~=true then return false,'normal_cleanup_unsettled' end
    if state.replacement_unconfirmed==true then return false,'replacement_unconfirmed' end
    if state.curio_pending==true then return false,'pending_curio_transaction' end
    if state.account_guard_pending~=false then return false,'account_mutation_guard_unknown_or_pending' end
    if state.wallet_fresh~=true then return false,'post_normal_wallet_unverified' end
    if state.owner_current~=true then return false,'owner_unknown_or_changed' end
    return true,'ALL_NORMAL_OPERATIONS_SETTLED'
end

-- The existing Lifecycle owns this lane and its native cleanup routes.
-- The persisted intent protects both physical items across reloads.
function Lifecycle.migrate_ordinary32(mod, token, curio_store, audit_only, planning57)
    local proof=planning57 and planning57.proof119
    local setting = "_betterinventory_migration32"
    local owner = current_character_id()
    local curio_fields = {"loadout", "loadout_item_ids", "penance_advisor_manual_curios", "penance_advisor_auto_curios",
        "penance_advisor_manual_weapons", "penance_advisor_auto_weapons"}
    local function enabled32()
        return mod:get("automatic_curio_godroll_enabled")==true and
            mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true and
            mod:get("automatic_non_godroll_migration32")==true
    end
    local save=Managers and Managers.save
    local function save_account38()
        if not save or type(save.save_data_account_id)~='function' then return nil end
        local ok,id=pcall(save.save_data_account_id,save)
        return ok and id~=nil and tostring(id) or nil
    end
    local account38=save_account38()
    local function current()
        return owner and account38~=nil and Managers and Managers.save==save and save_account38()==account38 and context_is_current(mod,token) and current_character_id()==owner and
            enabled32() and callback("account_mutation_pending")==false and select(2,Lifecycle.cleanup_safety28.journal_status42(mod))==true
    end
    if not owner or (not audit_only and not current()) then
        return Promise.resolved({reason=not enabled32() and "SETTINGS_DISABLED" or "NATIVE_NOT_READY"})
    end
    local pm=Managers and Managers.player
    local function local_profile()
        if Lifecycle.menu56 then return Lifecycle.menu56.profile() end
        if not pm then return nil end
        local player=Lifecycle.native85.local_player85(pm)
        local profile=player and type(player.profile)=="function" and player:profile()
        return profile_character_id(profile)==owner and profile or nil
    end
    local function character_data()
        local data=save and type(save.character_data)=="function" and save:character_data(owner)
        return type(data)=="table" and data or nil
    end
    local function read_intents()
        local value=mod:get(setting)
        if value==nil then
            if next(Lifecycle.cleanup_safety28.migration_attempts94(mod)) then return nil end
            return {}
        end
        if type(value)~="table" or not Lifecycle.cleanup_safety28.reconcile_migration_removals94(mod,value) then return nil end
        return value
    end
    local function write_intent(id, plan, exact93)
        if not current() then return false end
        if Lifecycle.menu56 and not Lifecycle.menu56.begin_mutation88('MIGRATION_LOCAL_INTENT89') then return false end
        local updated={}
        local current_intents=read_intents()
        if not current_intents then return false end
        local raw=mod:get(setting)
        local ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),setting)
        if not ok or (raw==nil)~=(disk==nil) or raw~=nil and (type(raw)~='table' or type(disk)~='table'
            or not table.equals(raw,disk) or not table.equals(raw,current_intents))
            or raw==nil and next(current_intents)~=nil then return false end
        if exact93 and (type(current_intents[id])~='table' or not table.equals(current_intents[id],exact93)) then return false end
        local attempts=Lifecycle.cleanup_safety28.migration_attempts94(mod)
        if plan==nil then
            local saved,account=Lifecycle.native85.account_scope85()
            local old=current_intents[id]
            if not account or saved~=account38 or type(old)~='table' or old.owner~=owner or old.old~=id
                or old.save_account38~=account38 or attempts[id] then return false end
            local count=0;for _ in pairs(attempts) do count=count+1 end
            if count>=64 then return false end
            attempts[id]={account=account,saved=saved,env=rawget(_G,'BACKEND_ENV') or false,plan=table.clone(old),entered=true}
        end
        for key,value in pairs(current_intents) do updated[key]=value end
        updated[id]=plan
        local wrote,result=pcall(mod.set,mod,setting,updated,false)
        if not wrote or result==false then return false end
        local checked=mod:get(setting)
        if type(checked)~='table' then return false end
        local observed=checked[id]
        local function same(a,b,depth)
            if type(a)~=type(b) then return false end
            if type(a)~="table" then return a==b end
            if depth>12 then return false end
            for k,v in pairs(a) do if not same(v,b[k],depth+1) then return false end end
            for k in pairs(b) do if a[k]==nil then return false end end
            return true
        end
        if not same(plan,observed,0) or not same(updated,checked,0) then return false end
        local ok,saved=pcall(function()
            local dmf=get_mod('DMF')
            if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false end
            dmf.save_unsaved_settings_to_file()
            local disk=Application.user_setting('mods_settings',mod:get_name(),setting)
            return type(disk)=='table' and same(updated,disk,0) and same(updated,mod:get(setting),0)
        end)
        local verified=ok and saved==true
        -- Never restore the old root after an unverified removal. The exact
        -- attempted row stays held until both current reads agree. Linked
        -- progression also retains its durable purchase-receipt terminal plan.
        if verified and plan==nil then attempts[id]=nil end
        return verified
    end
    local function value_id(value)
        return tostring(gear_id_of(value) or "")
    end
    local function has_other_slot(build, id, slot)
        for _,field in ipairs(curio_fields) do
            for key,value in pairs(type(build[field])=="table" and build[field] or {}) do
                if key~=slot and value_id(value)==id then return true end
            end
        end
        return false
    end
    local function get_entries(result)
        local weapon=build_inventory(curio_store,result,owner)
        local curio=build_curio_inventory(curio_store,result,owner)
        local entries={}
        for _, inventory in ipairs({weapon,curio}) do
            for _, entry in ipairs(inventory.all) do
                if entries[entry.gear_id] then return nil, "DUPLICATE_GEAR_ID" end
                entries[entry.gear_id]=entry
            end
        end
        return entries,weapon,curio
    end
    local function curio_allowed(entry, inventory)
        local policy=curio_store.curio_collection51
        if not policy then return false,"NATIVE_NOT_READY" end
        local count,ordinary,seen=0,{},{}
        for _,candidate in ipairs(inventory.all) do
            if candidate.primary_trait==entry.primary_trait then
                local id=tostring(candidate.gear_id or "")
                if id=="" or seen[id] or candidate.is_godroll==nil then return false,"CURIO_VERDICT_UNKNOWN" end
                seen[id]=true
                if candidate.is_godroll==true and not candidate.pending and not candidate.pending_replacement then count=count+1
                elseif candidate.is_godroll==false then ordinary[#ordinary+1]=candidate end
            end
        end
        if curio_target_count(mod)<1 then return false,"SETTINGS_DISABLED" end
        local keep=math.max(0,3-count)
        table.sort(ordinary,policy.keeper_priority31)
        for i=1,math.min(keep,#ordinary) do
            if ordinary[i].gear_id==entry.gear_id then return false,"ORDINARY_KEEPER" end
        end
        return true,"CURIO_TYPE_SURPLUS"
    end
    -- Only the synchronous initial planning loop shares this memo. It is
    -- explicitly released before execution and never used for revalidation.
    local memo57
    local function pair_ok(old,new,weapon,curio,plan)
        if not old or not new or old.gear_id==new.gear_id or old.item.item_type~=new.item.item_type then
            return false,"NO_REPLACEMENT"
        end
        if old.locked or old.item.locked or old.item.is_locked then return false,"ITEM_LOCKED" end
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        local role,link=Lifecycle.cleanup_safety28.progression_role71(links,owner,old.gear_id)
        local target_role=Lifecycle.cleanup_safety28.progression_role71(links,owner,new.gear_id)
        if not role or not target_role then return false,'PROGRESSION_RECEIPTS_UNKNOWN71' end
        if role=='OBSOLETE' then
            if weapon.complete80~=true then return false,'PROGRESSION_OWNER_INVENTORY_UNKNOWN80' end
            if link.new~=new.gear_id or target_role~='KEEPER' or link.pattern~=old.parent_pattern
                or link.template~=old.weapon_template then return false,'PROGRESSION_EXACT_PAIR_REQUIRED71' end
            if link.linked72 and not Lifecycle.linked_ready72(mod,weapon,link) then return false,'LINKED_ASSIGNMENT_NOT_SETTLED72' end
            if plan and (not plan.progression61 or plan.progression61.intent~=link.intent
                or plan.progression61.pattern~=link.pattern or plan.progression61.template~=link.template
                or plan.progression61.wave~=link.wave or plan.progression61.transaction79 and plan.progression61.transaction79~=link.native_transaction_id
                or link.linked72 and (plan.progression61.acquired72~=link.acquired
                    or type(plan.progression61.linked72)~='table' or not table.equals(plan.progression61.linked72,link.linked72))) then return false,'PROGRESSION_JOURNAL_PAIR_CHANGED71' end
        elseif role~='UNBOUND' or target_role~='UNBOUND' then return false,'PROGRESSION_PARTICIPANT_RESERVED71' end
        local pending=Lifecycle.cleanup_safety28.h40_pending_reason34
        local blocked=pending and (pending(mod,owner,old.gear_id) or pending(mod,owner,new.gear_id))
        blocked=blocked or Lifecycle.cleanup_safety28.mark_pending_reason36(mod,owner,old.gear_id) or Lifecycle.cleanup_safety28.mark_pending_reason36(mod,owner,new.gear_id)
        if blocked then return false,blocked end
        if old.primary_trait then
            if old.is_godroll~=false or new.is_godroll~=true or old.primary_trait~=new.primary_trait then return false,"NO_REPLACEMENT" end
            if old.perks_readable~=true then return false,"CURIO_PERKS_UNKNOWN" end
            local allowed,why=curio_allowed(old,curio)
            if allowed then return true,why end
            if why=='ORDINARY_KEEPER' then
                if plan and plan.replaced_curio47==true and (plan.active or #plan.presets>0 or #plan.vault>0) then return true,'CURIO_REPLACED_SLOT' end
                if not plan then return true,'CURIO_MIGRATION_REQUIRES_SLOT' end
            end
            return false,why
        end
        if old.weapon_template~=new.weapon_template or old.family~=new.family or not old.family
            or type(old.verdict)~="table" or not bestdump_for_template(curio_store,new.item,weapon.profile,new.weapon_template) then return false,"NO_REPLACEMENT" end
        local family=memo57 and memo57[old.family]
        if memo57 and not family then family={canonical={}};memo57[old.family]=family end
        local saved=family and family.canonical[old.weapon_template]
        local canonical,why
        if saved then canonical,why=saved.entry,saved.reason
        else
            canonical,why=Lifecycle.canonical_weapon43(curio_store,weapon,old.weapon_template,old.family)
            if family then family.canonical[old.weapon_template]={entry=canonical,reason=why} end
        end
        if not canonical or canonical.gear_id~=new.gear_id then return false,why or "NOT_CANONICAL_KEEPER" end
        local groups,reserved,reliable
        if family and family.groups then groups,reserved,reliable=family.groups,family.reserved,family.reliable
        else
            groups=strict_template_groups(curio_store,weapon,old.family)
            reserved,reliable=mk28_reserved_donors(curio_store,weapon,groups)
            if family then family.groups,family.reserved,family.reliable=groups,reserved,reliable end
        end
        if not reliable or reserved[old.gear_id] then return false,"MK_DONOR_OR_TOPOLOGY_PENDING" end
        if cross_mark_has_future_value(curio_store,weapon,old,groups) then return false,"MK_DONOR_PENDING" end
        if old.is_godroll or verified_plain_trash_with_strict_keeper52(curio_store,weapon,old,new) then return true,"CANONICAL_EXACT_MK" end
        if link and link.owner==owner and link.new==new.gear_id and link.pattern==old.parent_pattern
            and link.template==old.weapon_template and old.verdict.status=='not_god' and old.verdict.better_mark==nil
            and old.quality~=nil and tonumber(new.item_level) and tonumber(old.item_level)
            and tonumber(new.item_level)>tonumber(old.item_level) then return true,'SCOPED_PROGRESSION61' end
        return false,"NO_REPLACEMENT"
    end
    local function preserves(from,to)
        if from==nil then return true end
        if type(from)~="table" then return false end
        local available={}
        for index in ipairs(type(to)=="table" and to or {}) do
            local trait=trait_at(to,index)
            if trait then available[#available+1]=trait end
        end
        for index in ipairs(from) do
            local wanted=trait_at(from,index)
            local found
            if not wanted then return false end
            for i,actual in ipairs(available) do
                if actual.id==wanted.id and actual.rarity>=wanted.rarity then found=i;break end
            end
            if not found then return false end
            table.remove(available,found)
        end
        return true
    end
    local function compatible(old,new,profile,slot)
        local breed=type(profile.archetype)=="table" and profile.archetype.breed
        if type(new.item.breeds)=="table" and next(new.item.breeds) and
            (not breed or not table.contains(new.item.breeds,breed)) then return false end
        if type(new.item.slots)=="table" and next(new.item.slots) and not table.contains(new.item.slots,slot) then return false end
        if old.primary_trait then return slot:match("^slot_attachment_[123]$")~=nil end
        return old.slot==slot and new.slot==slot
    end
    local function describe(old,new,profile,data,reservations)
        local plan={owner=owner,old=old.gear_id,new=new.gear_id,presets={},favorite=data.favorite_items[old.gear_id]==true}
        if reservations[plan.old] then plan.reservation=true end
        for _,field in ipairs({"loadout","loadout_item_ids"}) do
            for slot,value in pairs(type(profile[field])=="table" and profile[field] or {}) do
                if value_id(value)==plan.old then
                    if (plan.active and plan.active~=slot) or has_other_slot(profile,plan.new,slot) or
                        not compatible(old,new,profile,slot) then return nil,"EQUIPMENT_SLOT_CONFLICT" end
                    plan.active=slot
                end
            end
        end
        for key,preset in pairs(data.profile_presets or {}) do
            if type(preset)=="table" then
                local id=preset_id_of(preset,key)
                local slots={}
                for _,field in ipairs(curio_fields) do
                    for slot,value in pairs(type(preset[field])=="table" and preset[field] or {}) do
                        if value_id(value)==plan.old then
                            if not compatible(old,new,profile,slot) or has_other_slot(preset,plan.new,slot) or
                                (next(slots) and not slots[slot]) then return nil,"PRESET_SLOT_CONFLICT" end
                            local ref=slots[slot] or {id=id,slot=slot}
                            ref[field]=true
                            slots[slot]=ref
                        end
                    end
                end
                for _,ref in pairs(slots) do
                    if ref.loadout_item_ids then
                        local canonical=value_id(preset.loadout and preset.loadout[ref.slot])
                        if canonical~="" and canonical~=plan.old and canonical~=plan.new then
                            return nil,"PRESET_CANONICAL_SLOT_CONFLICT"
                        end
                        ref.loadout=true
                    end
                    plan.presets[#plan.presets+1]=ref
                end
            end
        end
        -- loadout_vault uses stable per-character backup IDs and slot maps.
        plan.vault={}
        local vault=data.loadout_vault
        if vault~=nil then
            if type(vault)~="table" or type(vault.entries)~="table" then return nil,"VAULT_SCHEMA_UNKNOWN" end
            local seen={}
            for _,backup in pairs(vault.entries) do
                if type(backup)~="table" or backup.id==nil or seen[tostring(backup.id)] or type(backup.slots)~="table" then return nil,"VAULT_SCHEMA_UNKNOWN" end
                seen[tostring(backup.id)]=true
                for slot,value in pairs(backup.slots) do
                    if value_id(value)==plan.old then
                        if not compatible(old,new,profile,slot) or has_other_slot({loadout=backup.slots},plan.new,slot) then return nil,"VAULT_SLOT_CONFLICT" end
                        plan.vault[#plan.vault+1]={id=tostring(backup.id),slot=slot}
                    end
                end
            end
        end
        local custom_ok,custom=Lifecycle.customization64(mod,owner,plan.old,plan.new)
        if not custom_ok then return nil,custom end
        if custom then plan.customization64=custom end
        if not (plan.active or plan.favorite or #plan.presets>0 or #plan.vault>0 or plan.reservation) and old.primary_trait then return nil,"NO_REFERENCES" end
        if (#plan.presets>0 or #plan.vault>0) and mod:get("automatic_curio_allow_manual_preset_migration31")~=true then return nil,"SETTINGS_DISABLED_PRESETS" end
        -- The canonical item's own traits are shared by all referring presets.
        -- Never pay to clone each discarded copy's old configuration.
        if old.primary_trait then
            -- Only a concrete slot migration can authorize retiring below quota.
            plan.replaced_curio47=(plan.active~=nil or #plan.presets>0 or #plan.vault>0)
        end
        plan.canonical43=true
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        local link=links and links[old.gear_id]
        if link and link.new==new.gear_id and link.owner==owner then
            plan.progression61={pattern=link.pattern,template=link.template,intent=link.intent,wave=link.wave,
                transaction79=link.native_transaction_id,acquired72=link.linked72 and link.acquired or nil,
                linked72=link.linked72 and table.clone(link.linked72) or nil}
        end
        return plan
    end
    local function saved_refs(plan,data,written)
        if type(data)~="table" then return false,nil,"OWNER_DATA_MISSING" end
        if type(data.favorite_items)~="table" then return false,nil,"FAVORITE_SCHEMA_MISSING" end
        if data.profile_presets~=nil and type(data.profile_presets)~="table" then return false,nil,"PRESET_SCHEMA_INVALID" end
        local planned_presets={}
        for _,ref in ipairs(plan.presets) do planned_presets[tostring(ref.id)]=ref end
        local by_id={}
        for key,preset in pairs(data.profile_presets or {}) do
            if type(preset)=="table" then
                local id=tostring(preset_id_of(preset,key))
                if by_id[id] then return false,nil,"DUPLICATE_PRESET_ID" end
                by_id[id]=preset
                local ref=planned_presets[id]
                for _,field in ipairs(curio_fields) do
                    for slot,value in pairs(type(preset[field])=="table" and preset[field] or {}) do
                        if value_id(value)==plan.old then
                            if written then return false,nil,"OLD_PRESET_REFERENCE" end
                            if not ref or ref.slot~=slot or not (ref[field] or field=="loadout" and ref.loadout_item_ids) then
                                return false,nil,"UNPLANNED_PRESET_REFERENCE"
                            end
                        end
                    end
                end
            end
        end
        for _,ref in ipairs(plan.presets) do
            local preset=by_id[tostring(ref.id)]
            if not preset then return false,nil,"PLANNED_PRESET_MISSING" end
            if has_other_slot(preset,plan.new,ref.slot) then return false,nil,"REPLACEMENT_SLOT_CONFLICT" end
            if (ref.loadout or ref.loadout_item_ids) and preset.loadout~=nil and type(preset.loadout)~="table" then
                return false,nil,"PRESET_CANONICAL_SCHEMA_INVALID"
            end
            for _,field in ipairs(curio_fields) do
                if ref[field] or (field=="loadout" and ref.loadout_item_ids) then
                    local id=value_id(preset[field] and preset[field][ref.slot])
                    local missing_canonical=field=="loadout" and ref.loadout_item_ids and id==""
                    if id~=plan.new and (written or (id~=plan.old and not missing_canonical)) then return false,nil,"PLANNED_REFERENCE_MISMATCH:"..field end
                end
            end
        end
        local vault=data.loadout_vault
        if vault~=nil and (type(vault)~="table" or type(vault.entries)~="table") then return false,nil,"VAULT_SCHEMA_UNKNOWN" end
        local planned_vault={}
        for _,ref in ipairs(plan.vault or {}) do
            if planned_vault[ref.id] then return false,nil,"VAULT_SLOT_CONFLICT" end
            planned_vault[ref.id]=ref.slot
        end
        local vault_by_id={}
        for _,backup in pairs(vault and vault.entries or {}) do
            if type(backup)~="table" or backup.id==nil or type(backup.slots)~="table" or vault_by_id[tostring(backup.id)] then return false,nil,"VAULT_SCHEMA_UNKNOWN" end
            local id=tostring(backup.id)
            vault_by_id[id]=backup
            for slot,value in pairs(backup.slots) do
                if value_id(value)==plan.old then
                    if written then return false,nil,"OLD_VAULT_REFERENCE" end
                    if planned_vault[id]~=slot then return false,nil,"UNPLANNED_VAULT_REFERENCE" end
                end
            end
        end
        for _,ref in ipairs(plan.vault or {}) do
            local backup=vault_by_id[ref.id]
            if not backup or has_other_slot({loadout=backup.slots},plan.new,ref.slot) then return false,nil,"VAULT_SLOT_CONFLICT" end
            local id=value_id(backup.slots[ref.slot])
            if id~=plan.new and (written or id~=plan.old) then return false,nil,"VAULT_REFERENCE_MISMATCH" end
        end
        if written and (data.favorite_items[plan.old]==true or plan.favorite and data.favorite_items[plan.new]~=true) then return false,nil,"FAVORITE_REFERENCE_MISMATCH" end
        return true,by_id
    end
    local function persisted_data()
        local read,util=pcall(require,"scripts/managers/save/utilities/save")
        if not current() or not account38 then return Promise.resolved({reason="SAVE_CONTEXT_CHANGED"}) end
        if not read or type(util)~="table" or type(util.auto_load)~="function" or type(save._save_file_name)~="string" then
            return Promise.resolved({reason="READBACK_API_UNAVAILABLE"})
        end
        local p=Promise.new()
        local ok=pcall(util.auto_load,save._save_file_name,function(info)
            if not p:is_pending() then return end
            if not current() then p:resolve({reason="SAVE_CONTEXT_CHANGED"});return end
            if type(info)~="table" or info.done==false or info.error then p:resolve({reason="READBACK_NATIVE_ERROR"});return end
            local raw=info.data
            if type(raw)~="table" then p:resolve({reason="READBACK_PAYLOAD_MISSING"});return end
            local data=raw.data or raw
            local row=type(data)=="table" and type(data.account_data)=="table" and data.account_data[account38]
            local character=type(row)=="table" and type(row.character_data)=="table" and row.character_data[owner]
            if type(character)~="table" then p:resolve({reason="READBACK_ACCOUNT_OR_OWNER_MISSING"});return end
            p:resolve({data=character,reason="READBACK_OBSERVED"})
        end,save._use_cloud)
        if not ok and p:is_pending() then p:resolve({reason="READBACK_EXCEPTION"}) end
        Promise.delay(12):next(function()if p:is_pending() then p:resolve({reason="READBACK_TIMEOUT"})end end)
        return p
    end
    local function flush_and_read(plan,changed)
        if not save or type(save.save)~="function" then return Promise.resolved({reason="SAVE_API_UNAVAILABLE"}) end
        local function wait_idle(attempt,ready)
            if not current() then return Promise.resolved({reason="SAVE_CONTEXT_CHANGED"}) end
            if save._state=="idle" and not save._queued_save then return ready() end
            if attempt>=48 then return Promise.resolved({reason="SAVE_QUEUE_TIMEOUT"}) end
            return Promise.delay(.25):next(function()return wait_idle(attempt+1,ready)end)
        end
        local function read_after_idle()
            -- Native cb_save_done invokes callbacks before draining queued saves.
            -- Wait for the queue to become idle on a later tick, not inside it.
            if save._state=="idle" and not save._queued_save then return persisted_data() end
            return Promise.delay(.05):next(function()return wait_idle(1,persisted_data)end)
        end
        local function save_once()
            if not account38 or not current() or not saved_refs(plan,character_data(),true) then return Promise.resolved({reason="SAVE_LOCAL_REFERENCE_CHANGED"}) end
            local p=Promise.new()
            local ok=pcall(save.save,save,function(result)
                if not p:is_pending() then return end
                if result==false then p:resolve({reason="SAVE_FAILED"});return end
                read_after_idle():next(function(observation)if p:is_pending() then p:resolve(observation)end end)
                    :catch(function()if p:is_pending() then p:resolve({reason="READBACK_EXCEPTION"})end end)
            end)
            if not ok and p:is_pending() then p:resolve({reason="SAVE_EXCEPTION"}) end
            Promise.delay(12):next(function()if p:is_pending() then p:resolve({reason="SAVE_TIMEOUT"})end end)
            return p
        end
        return wait_idle(1,function()
            if changed then return save_once() end
            -- A resumed plan may already have been persisted by a late native
            -- callback. First prove that state without another write.
            return persisted_data():next(function(observation)
                if not current() then return {reason="SAVE_CONTEXT_CHANGED"} end
                local data=observation and observation.data
                if not data then return observation end
                if saved_refs(plan,data,true) then return {data=data,reason="RECOVERED_EXISTING_SAVE"} end
                -- Only a known original/partial version may be flushed; do not
                -- overwrite a newer conflicting disk preset or unknown schema.
                if not saved_refs(plan,data,false) then return {reason="READBACK_CONFLICT"} end
                return save_once()
            end)
        end)
    end
    local function fresh()
        invalidate_gear_cache()
        return fetch_all_profiles()
    end
    local function reference_readback79(plan,profile,data)
        if not current() or not profile or profile_character_id(profile)~=owner or not saved_refs(plan,data,true) then return false end
        if plan.active then
            local actual=value_id(profile.loadout and profile.loadout[plan.active])
            local alternate=value_id(profile.loadout_item_ids and profile.loadout_item_ids[plan.active])
            if (actual~=plan.new and alternate~=plan.new) or (actual~="" and actual~=plan.new)
                or (alternate~="" and alternate~=plan.new) or has_other_slot(profile,plan.new,plan.active) then
                return false
            end
        end
        local used={}
        add_loadout_gear_ids(used,profile.loadout);add_loadout_gear_ids(used,profile.loadout_item_ids)
        local reservations=Lifecycle.cleanup_safety28.pending_gear(owner)
        if used[plan.old] or not reservations or reservations[plan.old] or (plan.reservation and not reservations[plan.new]) then return false end
        local visited={}
        local function contains_old(value,depth)
            if value==plan.old then return true end
            if type(value)~="table" or visited[value] then return false end
            if depth>24 then return true end
            visited[value]=true
            for k,v in pairs(value) do if k==plan.old or contains_old(v,depth+1) then return true end end
            return false
        end
        if contains_old(data,0) then return false end
        local custom=mod:get("custom_item_name_and_colors")
        if custom~=nil and (type(custom)~="table" or custom[plan.old]~=nil) then return false end
        if plan.customization64 and (type(custom)~='table' or type(custom[plan.new])~='table' or not table.equals(custom[plan.new],plan.customization64)) then return false end
        return true
    end
    local function protection(plan,entries,weapon,curio,profile,data)
        local old,new=entries[plan.old],entries[plan.new]
        if not pair_ok(old,new,weapon,curio,plan) or not reference_readback79(plan,profile,data) then return false end
        if not plan.canonical43 and (plan.active or #plan.presets>0 or plan.reservation) and
            (not preserves(old.item.perks,new.item.perks) or not preserves(old.item.traits,new.item.traits)) then return false end
        return true
    end
    -- One terminal handoff for live extraction and restart recovery. The
    -- extraction owner already proved ACK/absence/XP/rewards/cap. Recheck
    -- actual reference owners before releasing the exact progression receipt.
    local function terminal_progression79(plan,snapshot,recovery94)
        local intents=read_intents()
        local p=intents and intents[plan.old]
        if recovery94 then
            if not intents or p~=nil or type(recovery94.receipt)~='table'
                or not recovery94.receipt.progression_terminal94
                or not table.equals(recovery94.receipt.progression_terminal94.plan,plan)
                or not callback('progression_terminal_readback93',mod,recovery94,plan.old,true) then
                return Promise.resolved('PROGRESSION_TERMINAL_REMOVAL_UNKNOWN94') end
            p=plan
        end
        local proof=type(p)=='table' and p.extraction61
        local function finite(v) return type(v)=='number' and v==v and v>=0 and v<math.huge end
        if not current() or type(p)~='table' or p.owner~=owner or p.old~=plan.old or p.new~=plan.new
            or p.save_account38~=account38 or type(p.progression61)~='table'
            or not table.equals(p.progression61,plan.progression61) or type(proof)~='table'
            or proof.owner~=owner or proof.gear~=p.old or proof.pattern~=p.progression61.pattern
            or not finite(proof.before) or not finite(proof.amount) or proof.amount<=0
            or not finite(proof.after) or proof.after<proof.before+proof.amount
            or not finite(proof.claimed_level) or proof.claimed_level~=math.floor(proof.claimed_level)
            or not finite(proof.power_cap63) then return Promise.resolved('PROGRESSION_TERMINAL_PROOF_UNKNOWN79') end
        -- Both the account guard generation and native gear mutation serial
        -- qualify the terminal inventory witness. Refresh-only notifications
        -- are not physical mutation; a new service or mutation is.
        local serial=type(mod.penance_inventory_generation67)=='function' and mod.penance_inventory_generation67()
        local mutation=type(mod.background_gear_mutation75)=='function' and mod.background_gear_mutation75()
        local gear_service=Managers and Managers.data_service and Managers.data_service.gear
        local service=Managers and Managers.data_service and Managers.data_service.mastery
        local saved87,account87,backend87,save87,auth87=Lifecycle.native85.account_scope85()
        local env87=rawget(_G,'BACKEND_ENV')
        if serial==nil or mutation==nil or not gear_service or not service or not account87 or saved87~=account38 then
            return Promise.resolved('PROGRESSION_TERMINAL_TRACK_UNKNOWN79')
        end
        local function terminal_context81()
            local ds=Managers and Managers.data_service
            local saved,account,backend,save,auth=Lifecycle.native85.account_scope85()
            return current() and ds and gear_service==ds.gear and service==ds.mastery
                and account==account87 and saved==saved87 and backend==backend87 and save==save87 and auth==auth87
                and rawget(_G,'BACKEND_ENV')==env87
                and serial==mod.penance_inventory_generation67() and mutation==mod.background_gear_mutation75()
        end
        local entries,weapon=get_entries(snapshot)
        if not terminal_context81() then return Promise.resolved('PROGRESSION_TERMINAL_CONTEXT_CHANGED81') end
        local native_profile=find_profile(snapshot and snapshot.profiles,owner)
        local keeper=entries and entries[p.new]
        if not weapon or weapon.complete80~=true or not keeper or entries[p.old] or keeper.parent_pattern~=proof.pattern
            or keeper.weapon_template~=p.progression61.template
            or not strict_godroll_for_template(curio_store,keeper.item,weapon.profile,keeper.weapon_template)
            or type(snapshot.gear)~='table' then return Promise.resolved('PROGRESSION_TERMINAL_GEAR_UNKNOWN79') end
        local seen={}
        for k,raw in pairs(snapshot.gear) do
            local id=type(raw)=='table' and gear_id_of(raw,k)
            if type(id)~='string' or id=='' or seen[id] or id==p.old
                or type(k)=='string' and k~=id
                or raw.gear_id~=nil and raw.gear_id~=id or raw.gearId~=nil and raw.gearId~=id
                or raw.uuid~=nil and raw.uuid~=id then return Promise.resolved('PROGRESSION_TERMINAL_ABSENCE_UNKNOWN79') end
            seen[id]=true
        end
        if not seen[p.new] then return Promise.resolved('PROGRESSION_TERMINAL_KEEPER_UNKNOWN79') end
        local links=Lifecycle.cleanup_safety28.progression_links61(mod,p.old)
        local link=links and links[p.old]
        if not links or not link or (link.owner~=owner or link.new~=p.new or link.intent~=p.progression61.intent
            or link.pattern~=proof.pattern or link.template~=p.progression61.template or link.wave~=p.progression61.wave
            or p.progression61.transaction79 and p.progression61.transaction79~=link.native_transaction_id
            or (link.linked72~=nil)~=(p.progression61.linked72~=nil)
            or link.linked72 and (p.progression61.acquired72~=link.acquired or not table.equals(link.linked72,p.progression61.linked72)
                or not Lifecycle.linked_ready72(mod,weapon,link,true))) then
            return Promise.resolved('PROGRESSION_TERMINAL_ROUTE_UNKNOWN79')
        end
        if not reference_readback79(p,native_profile,character_data()) or not reference_readback79(p,local_profile(),character_data()) then
            return Promise.resolved('PROGRESSION_TERMINAL_REFERENCES_PENDING79')
        end
        p=table.clone(p);proof=p.extraction61
        if not terminal_context81() then return Promise.resolved('PROGRESSION_TERMINAL_CONTEXT_CHANGED81') end
        return Lifecycle.strict_mastery_read64(service,proof.pattern):next(function(actual)
            if not terminal_context81() then return 'PROGRESSION_TERMINAL_CONTEXT_CHANGED81' end
            if type(actual)~='table' or actual.mastery_id~=proof.pattern
                or not finite(actual.current_xp) or actual.current_xp<proof.after
                or not finite(actual.claimed_level) or actual.claimed_level<proof.claimed_level then
                return 'PROGRESSION_TERMINAL_XP_OR_REWARD_PENDING79'
            end
            local ok,cap=pcall(Mastery.get_current_expertise_cap,actual)
            if not ok or not finite(cap) or cap<proof.power_cap63 then return 'PROGRESSION_TERMINAL_CAP_PENDING79' end
            local guard=callback('mutation_guard63')
            if not guard or type(guard.rewards_settled89)~='function' or not guard.rewards_settled89(actual,proof.pattern) then
                return 'PROGRESSION_TERMINAL_EARNED_REWARDS_PENDING89'
            end
            return persisted_data():next(function(observation)
            local live=read_intents()
            if not terminal_context81() then return 'PROGRESSION_TERMINAL_CONTEXT_CHANGED81' end
            if not live or (recovery94 and live[p.old]~=nil or not recovery94 and (type(live[p.old])~='table' or not table.equals(live[p.old],p)))
                or not observation or not observation.data
                or not reference_readback79(p,local_profile(),character_data())
                or not reference_readback79(p,local_profile(),observation.data) then return 'PROGRESSION_TERMINAL_SAVE_PENDING79' end
            -- Customization is a separate DMF save owner. A successful character
            -- save is not proof of its durable absence or replacement record.
            local custom_ok,custom=pcall(Application.user_setting,'mods_settings',mod:get_name(),'custom_item_name_and_colors')
            if not custom_ok or (custom~=nil and type(custom)~='table')
                or (type(custom)=='table' and custom[p.old]~=nil)
                or (p.customization64 and (type(custom)~='table' or type(custom[p.new])~='table' or not table.equals(custom[p.new],p.customization64))) then
                return 'PROGRESSION_TERMINAL_CUSTOMIZATION_PENDING80'
            end
            if not terminal_context81() then return 'PROGRESSION_TERMINAL_CONTEXT_CHANGED81' end
            local latest_links=Lifecycle.cleanup_safety28.progression_links61(mod,p.old)
            if not latest_links or not latest_links[p.old] or not table.equals(latest_links[p.old],link) then
                return 'PROGRESSION_TERMINAL_ROUTE_CHANGED87'
            end
            local settled93,witness93=true,recovery94
            if not recovery94 then settled93,witness93=callback('progression_settled61',mod,owner,p.old,p.new) end
            if settled93~=true or not callback('progression_terminal_readback93',mod,witness93,p.old,recovery94~=nil) then
                return 'PROGRESSION_RECEIPT_SETTLEMENT_PENDING61'
            end
            local remaining=read_intents()
            if not terminal_context81() or not remaining then return 'PROGRESSION_TERMINAL_JOURNAL_CHANGED87' end
            if not recovery94 then
                if type(remaining[p.old])~='table' or not table.equals(remaining[p.old],p) then return 'PROGRESSION_TERMINAL_JOURNAL_CHANGED87' end
                if not write_intent(p.old,nil,p) then return 'MIGRATION_JOURNAL_UNVERIFIED' end
            elseif remaining[p.old]~=nil then return 'PROGRESSION_TERMINAL_JOURNAL_CHANGED87' end
            if not terminal_context81() or not callback('progression_terminal_readback93',mod,witness93,p.old,true)
                or not callback('progression_finish94',mod,witness93,p.old) then
                return 'PROGRESSION_DUAL_JOURNAL_READBACK_UNKNOWN94'
            end
            callback('migration_reschedule32',mod,owner,'remaining')
            log_info(mod,'ROUTE79 state=FULL_ROUTE_SETTLED native_xp_rewards_cap=VERIFIED references=VERIFIED dual_journal=VERIFIED93')
            return 'MASTERY'
            end)
        end):catch(function()return 'PROGRESSION_TERMINAL_TRACK_UNKNOWN79' end)
    end
    local function execute(plan,old,new,raw)
        if proof and (not Lifecycle.plain_pair119(plan,owner,proof.selection.id,proof.selection.keeper)
            or not mod.physical_live110(proof.epoch) or mod:get('h40_auto_craft117_enabled')~=true) then
            return Promise.resolved('COMPOSITE_PLAN_CHANGED119')
        end
        local dependency=mod.migration_scope112(plan,raw,"SELL")
        if dependency then return Promise.resolved(dependency) end
        local profile,data=local_profile(),character_data()
        if not current() or not profile or not saved_refs(plan,data,false) or (plan.save_account38~=nil and plan.save_account38~=account38) then return Promise.resolved("MIGRATION_CONTEXT_CHANGED") end
        plan.save_account38=account38
        local function migrate_reservation(commit)
            if not plan.reservation then return true end
            local advisor=get_mod("PenanceAdvisor")
            local replace=advisor and advisor.smart_penance_replace_reservation32
            if type(replace)~="function" then return false,"PENDING_SMARTPOKUTY_BUILD_MIGRATION_REQUIRED" end
            return replace(owner,plan.old,plan.new,commit==true)
        end
        local reservation_ready,reservation_reason=migrate_reservation(false)
        if not reservation_ready then return Promise.resolved(reservation_reason) end
        if not write_intent(plan.old,plan) then return Promise.resolved("MIGRATION_JOURNAL_UNVERIFIED") end
        local function equipped_after(result)
            if not plan.active then return true end
            local p=find_profile(result and result.profiles,owner)
            if not p then return false end
            local a=value_id(p.loadout and p.loadout[plan.active])
            local b=value_id(p.loadout_item_ids and p.loadout_item_ids[plan.active])
            return (a==plan.new or b==plan.new) and (a=="" or a==plan.new) and (b=="" or b==plan.new)
        end
        local work=Promise.resolved(true)
        local preparation_blocker68
        local function blocked68(reason)
            preparation_blocker68=reason;return false
        end
        local function prepare()
            if not current() then return Promise.resolved(blocked68('REPLACEMENT_CONTEXT_CHANGED68')) end
            if plan.canonical43 or not plan.prepare or preserves(old.item.perks,new.item.perks) and preserves(old.item.traits,new.item.traits) then
                return Promise.resolved(true)
            end
            local prefs,loadout=protection_sets(curio_store,{profile=profile,by_id={[plan.old]=old,[plan.new]=new}},owner)
            if not prefs or not loadout then return Promise.resolved(blocked68('REPLACEMENT_PROTECTION_READ_UNVERIFIED68')) end
            if loadout[plan.new] then return Promise.resolved(blocked68('REPLACEMENT_NEW_GEAR_REFERENCED68')) end
            if plan.prepare=="CURIO" then return prepare_owned_curio28(mod,token,curio_store,new,old):next(function(ready)
                return ready or blocked68('REPLACEMENT_CURIO_PREPARATION_UNVERIFIED68')
            end) end
            if Lifecycle.weapon_t4_state110({profile=profile,by_id={[plan.old]=old}},plan.old,true)~=true then
                return Promise.resolved(blocked68('REPLACEMENT_LEGACY_TRAIT_PRESERVATION_UNVERIFIED68'))
            end
            local rank=math.max(old.rarity,new.rarity)
            if new.rarity<rank then work=ensure_replacement_rarity(mod,token,curio_store,plan.new,rank,plan.old) end
            return work:next(function(ready)
                if not current() then return blocked68('REPLACEMENT_CONTEXT_CHANGED68') end
                if not ready then return blocked68('REPLACEMENT_NATIVE_RARITY_PREPARATION_UNVERIFIED68') end
                return restore_t4_traits(mod,token,curio_store,plan.new,old.item,plan.old):next(function(done)
                    return done or blocked68('REPLACEMENT_LEGACY_TRAIT_READBACK_UNVERIFIED68')
                end)
            end)
        end
        if plan.active then
            local a=value_id(profile.loadout and profile.loadout[plan.active])
            local b=value_id(profile.loadout_item_ids and profile.loadout_item_ids[plan.active])
            if has_other_slot(profile,plan.new,plan.active) or
                (a~="" and a~=plan.old and a~=plan.new) or (b~="" and b~=plan.old and b~=plan.new)
                or (a=="" and b=="") then return Promise.resolved("EQUIPMENT_CHANGED_MANUALLY") end
        end
        return prepare():next(function(ready)
            if not ready then return nil end
            return fresh():next(function(result)
                local entries,weapon,curio=get_entries(result)
                local p=local_profile()
                local keeper=entries and entries[plan.new]
                local before=entries and entries[plan.old]
                if not current() or not p then blocked68('REPLACEMENT_OWNER_CONTEXT_CHANGED68');return nil end
                if not entries or not pair_ok(before,keeper,weapon,curio,plan) then blocked68('REPLACEMENT_FRESH_PAIR_UNVERIFIED68');return nil end
                if not saved_refs(plan,character_data(),false) then blocked68('REPLACEMENT_SAVED_REFERENCES_CHANGED');return nil end
                if not plan.canonical43 and (plan.active or #plan.presets>0 or plan.reservation) and
                    (not preserves(before.item.perks,keeper.item.perks) or not preserves(before.item.traits,keeper.item.traits)) then blocked68('REPLACEMENT_REQUIRED_TRAIT_READBACK_CHANGED68');return nil end
                if not plan.active then return result end
                local a=value_id(p.loadout and p.loadout[plan.active])
                local b=value_id(p.loadout_item_ids and p.loadout_item_ids[plan.active])
                if (a~="" and a~=plan.old and a~=plan.new) or (b~="" and b~=plan.old and b~=plan.new)
                    or has_other_slot(p,plan.new,plan.active) then blocked68('REPLACEMENT_ACTIVE_REFERENCE_CHANGED68');return nil end
                if a==plan.old or b==plan.old then
                    if plan.menu_equip_pending56 then blocked68('REPLACEMENT_PRIOR_EQUIP_UNCERTAIN68');return nil end
                    if Lifecycle.menu56 then
                        plan.menu_equip_pending56=true
                        if not write_intent(plan.old,plan) then return nil end
                    end
                    return equip_item(plan.active,keeper):next(fresh)
                end
                return result
            end)
        end):next(function(result)
            if not result then return preparation_blocker68 or "REPLACEMENT_PREPARATION_READBACK_UNAVAILABLE68" end
            local entries,weapon,curio=get_entries(result)
            if not current() or not entries or not pair_ok(entries[plan.old],entries[plan.new],weapon,curio,plan)
                or not equipped_after(result) then return "EQUIPMENT_OR_REPLACEMENT_READBACK_REQUIRED" end
            if Lifecycle.menu56 and plan.active and not Lifecycle.menu56.sync_profile(find_profile(result.profiles,owner)) then
                return "MENU56_EQUIPMENT_PRESENTATION_UNVERIFIED"
            end
            if plan.menu_equip_pending56 then
                plan.menu_equip_pending56=nil
                if not write_intent(plan.old,plan) then return "MIGRATION_JOURNAL_UNVERIFIED" end
            end
            data=character_data()
            local okay,presets=saved_refs(plan,data,false)
            if not okay then return "PRESET_CHANGED_MANUALLY" end
            local changed=false
            for _,ref in ipairs(plan.presets) do
                local preset=presets[tostring(ref.id)]
                local canonical=value_id(preset.loadout and preset.loadout[ref.slot])
                if (ref.loadout or ref.loadout_item_ids) and canonical~=plan.new then
                    if Lifecycle.menu56 then
                        -- Native ProfileUtils is implicit-local-player only. The exact owner
                        -- row was validated by saved_refs; persist via the same SaveManager
                        -- and independent disk/cloud readback below.
                        if not current() then return "PRESET_WRITE_UNAVAILABLE" end
                        -- The native setter initializes a missing canonical loadout. In menu
                        -- mode it cannot address the selected owner, so initialize that exact
                        -- preset only after proving its existing alternate-slot reference.
                        if preset.loadout==nil and ref.loadout_item_ids then preset.loadout={} end
                        if type(preset.loadout)~="table" then return "PRESET_WRITE_UNAVAILABLE" end
                        preset.loadout[ref.slot]=plan.new
                    else
                        if type(ProfileUtils.save_item_id_for_profile_preset)~="function" then return "PRESET_WRITE_UNAVAILABLE" end
                        ProfileUtils.save_item_id_for_profile_preset(ref.id,ref.slot,plan.new)
                    end
                    changed=true
                    if value_id(preset.loadout and preset.loadout[ref.slot])~=plan.new then
                        return "PRESET_WRITE_UNCONFIRMED"
                    end
                end
                for _,field in ipairs(curio_fields) do
                    if field~="loadout" and ref[field] and value_id(preset[field][ref.slot])==plan.old then
                        preset[field][ref.slot]=plan.new;changed=true
                    end
                end
            end
            for _,ref in ipairs(plan.vault or {}) do
                for _,backup in pairs(data.loadout_vault.entries) do
                    if tostring(backup.id)==ref.id and value_id(backup.slots[ref.slot])==plan.old then
                        backup.slots[ref.slot]=plan.new;changed=true
                    end
                end
            end
            if plan.favorite and (data.favorite_items[plan.new]~=true or data.favorite_items[plan.old]~=nil) then
                data.favorite_items[plan.new]=true;data.favorite_items[plan.old]=nil;changed=true
            end
            if not plan.local_save_started38 then
                plan.local_save_started38=true
                if not write_intent(plan.old,plan) then return "MIGRATION_JOURNAL_UNVERIFIED" end
                changed=true
            end
            return flush_and_read(plan,changed):next(function(observation)
                local persisted=observation and observation.data
                local save_reason=observation and observation.reason
                local verified,_,ref_reason=saved_refs(plan,persisted,true)
                if not current() or not verified then
                    local reason=not current() and "SAVE_CONTEXT_CHANGED" or not persisted and save_reason or ref_reason
                    log_info(mod,"SAVE38 result="..tostring(reason or "READBACK_UNVERIFIED").." state="..tostring(save and save._state).." queued="..tostring(save and save._queued_save==true))
                    return "LOCAL_SAVE_READBACK_REQUIRED"
                end
                log_diagnostic(mod,"SAVE38 result="..tostring(save_reason or "CONFIRMED").." refs=VERIFIED")
                local moved,reason=migrate_reservation(true)
                if not moved then return reason end
                if plan.customization64 then
                    local records=mod:get('custom_item_name_and_colors')
                    local wanted=plan.customization64
                    if type(records)~='table' or records[plan.old]~=nil and not table.equals(records[plan.old],wanted)
                        or records[plan.new]~=nil and not table.equals(records[plan.new],wanted)
                        or records[plan.old]==nil and records[plan.new]==nil then return 'CUSTOMIZATION_CHANGED_MANUALLY64' end
                    if not current() then return 'CUSTOMIZATION_OWNER_CHANGED64' end
                    local updated=table.clone(records)
                    updated[plan.new]=table.clone(wanted);updated[plan.old]=nil
                    local store=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_item_customization_store')
                    local ok,verified=pcall(function()
                        store.save_records(mod,updated);store.flush_persistence(true)
                        local actual=Application.user_setting('mods_settings',mod:get_name(),'custom_item_name_and_colors')
                        return type(actual)=='table' and table.equals(updated,actual)
                    end)
                    if not ok or not verified or not current() then return 'CUSTOMIZATION_READBACK_REQUIRED64' end
                end
                local disposition34
                local function native_preflight(ids,raw)
                    local p=local_profile()
                    if not p or ids[1]~=plan.old then return false,"MIGRATION_OWNER_CHANGED" end
                    local latest,w,c=get_entries({gear=raw,profiles={p}})
                    local ready,route
                    if latest then ready,route=pair_ok(latest[plan.old],latest[plan.new],w,c,plan) end
                    if not ready or route=="REPLACED_KEEP_NEEDED" or not protection(plan,latest,w,c,p,character_data()) then
                        return false,"MIGRATION_REFERENCES_OR_KEEPER_CHANGED"
                    end
                    local fresh_old=latest[plan.old]
                    if disposition34=='native_rarity_ineligible_no_paid_opt_in' and not
                        Lifecycle.weapon_policy146.native_rarity_ineligible(fresh_old.rarity,Lifecycle.mastery_native_minimum()) then
                        return false,'NATIVE_RARITY_PROOF_CHANGED'
                    end
                    if disposition34=='native_zero_useful_xp_verified' then
                        local xp,verified=Lifecycle.estimated_mastery_sacrifice_xp(fresh_old)
                        if xp~=0 or verified~=true or fresh_old.parent_pattern~=entries[plan.old].parent_pattern then
                            return false,'NATIVE_ZERO_XP_PROOF_CHANGED'
                        end
                    end
                    if disposition34=='mastery_runtime_disabled' and mod:get('h40_auto_craft117_enabled')==true then
                        return false,'MASTERY_SETTING_CHANGED'
                    end
                    if disposition34=='MASTERY' then
                        local min=Lifecycle.mastery_native_minimum()
                        local rarity=Lifecycle.weapon_policy146.native_rarity34(fresh_old.rarity)
                        if mod:get('h40_auto_craft117_enabled')~=true or not min or not rarity or rarity<min
                            or fresh_old.parent_pattern~=entries[plan.old].parent_pattern
                            or not Lifecycle.positive_mastery_sacrifice_xp35(fresh_old) then
                            return false,'NATIVE_MASTERY_PROOF_CHANGED'
                        end
                    end
                    return true
                end
                local function settle(action,promise)
                    log_info(mod,"ROUTE32 gear="..plan.old.." replacement="..plan.new.." route="..action.." state=NATIVE_PREFLIGHT")
                    return promise:next(function(value)
                        if action=="MASTERY" and value and value.deferred60 then return value.reason end
                        if action=="MASTERY" and not (value and value.completed==true) then return "PENDING_TRANSACTION" end
                        if action=='MASTERY' and plan.progression61 then
                            return fresh():next(function(observed)return terminal_progression79(plan,observed)end)
                        end
                        if not write_intent(plan.old,nil) then return "MIGRATION_JOURNAL_UNVERIFIED" end
                        log_info(mod,"ROUTE32 gear="..plan.old.." route="..action.." state=NATIVE_RESPONSE_AND_READBACK")
                        local old58,new58=entries[plan.old],entries[plan.new]
                        log_info(mod,string.format('TRANSACTION58 action=%s state=MIGRATION_SETTLED owner=%s class=%s gear=%s replacement=%s mk=%s power=%s rarity=%s replacement_power=%s replacement_rarity=%s reason=%s',
                            action,tostring(owner),tostring(old58.archetype or 'UNKNOWN'),plan.old,plan.new,
                            tostring(old58.weapon_template or old58.primary_trait or 'UNKNOWN'),tostring(old58.item_level or 'UNKNOWN'),
                            tostring(old58.rarity or 'UNKNOWN'),tostring(new58 and new58.item_level or 'UNKNOWN'),
                            tostring(new58 and new58.rarity or 'UNKNOWN'),tostring(disposition34)))
                        if action=="MASTERY" then
                            log_info(mod,string.format("ROUTE33 route=MASTERY gear=%s family=%s xp_before=%s xp_after=%s native_xp=%s",
                                plan.old,tostring(entries[plan.old].parent_pattern),tostring(value.xp_before),
                                tostring(value.xp_after),tostring(value.native_xp)))
                        end
                        return action
                    end):catch(function(reason)
                        log_diagnostic(mod,"ROUTE32 gear="..plan.old.." state=PENDING_TRANSACTION reason="..
                            tostring(type(reason)=="table" and reason.description or reason))
                        return "PENDING_TRANSACTION"
                    end)
                end
                local entry=entries[plan.old]
                local _,route=pair_ok(entry,entries[plan.new],weapon,curio,plan)
                if route=="REPLACED_KEEP_NEEDED" then
                    if plan.preparation61 then return 'PREPARATION_SETTLEMENT_PENDING82' end
                    local p=local_profile()
                    if not protection(plan,entries,weapon,curio,p,character_data()) then return "MIGRATION_REFERENCES_CHANGED" end
                    if not write_intent(plan.old,nil) then return "MIGRATION_JOURNAL_UNVERIFIED" end
                    return route
                end
                local function trace34(reason,mastery,missing)
                    local minimum,source=Lifecycle.mastery_native_minimum()
                    local xp=Lifecycle.estimated_mastery_sacrifice_xp(entry)
                    local target=mastery_target_xp(mastery,20)
                    local have=tonumber(mastery and mastery.current_xp)
                    log_info(mod,string.format('ROUTE34 gear=%s replacement=%s owner=CHARACTER mk=%s rarity=%s minimum=%s minimum_source=%s family=%s expected_xp=%s remaining_xp=%s mastery_enabled=%s paid_upgrade=false keeper=VERIFIED refs=READBACK journal=INTENT reason=%s missing=%s',
                        plan.old,plan.new,tostring(entry.weapon_template),tostring(entry.rarity),tostring(minimum),tostring(source),
                        tostring(entry.parent_pattern),tostring(xp),tostring(target and have and math.max(0,target-have)),
                        tostring(mod:get('h40_auto_craft117_enabled')==true),tostring(reason),tostring(missing)))
                end
                local function sell(reason,mastery)
                    if proof then return 'COMPOSITE_NOT_SALE119' end
                    disposition34=reason;trace34(reason,mastery)
                    return settle("SELL",discard(entry,native_preflight,plan))
                end
                if entry.primary_trait then return sell('curio_verified_surplus') end
                if mod:get("h40_auto_craft117_enabled")~=true then
                    if plan.progression61 or plan.preparation61 then return 'PROGRESSION_MASTERY_DISABLED61' end
                    return sell('mastery_runtime_disabled')
                end
                local function prepare61()
                    return Lifecycle.progression_state61(mod,token,curio_store,proof,not proof and {owner=owner,old=plan.old,new=plan.new,pattern=entry.parent_pattern} or nil):next(function(bundle)
                        if not current() or not bundle or not bundle.plan or not bundle.current() then return 'GLOBAL_WAVE_UNVERIFIED61' end
                        local step
                        for _,candidate in ipairs(bundle.plan.candidates) do if candidate.pattern==entry.parent_pattern then step=candidate;break end end
                        if not step or #bundle.plan.claims>0 then return 'NOT_CURRENT_WAVE_XP_OBLIGATION61' end
                        local snapshot=bundle.state.by_id[plan.old]
                        if not snapshot or snapshot.character_id~=owner or bundle.state.canonical_ids60[plan.old] then return 'OWNERSHIP_OR_KEEPER_CHANGED61' end
                        return fresh():next(function(result)
                            local latest,w,c=get_entries(result)
                            local old61=latest and latest[plan.old]
                            if not old61 or not protection(plan,latest,w,c,local_profile(),character_data()) then return 'MIGRATION_REFERENCES_CHANGED61' end
                            local xp=Lifecycle.estimated_mastery_sacrifice_xp(old61)
                            if not xp or xp<=0 or old61.is_godroll and old61.item_level>=500 and xp>step.missing_xp then return 'NATIVE_USEFUL_XP_UNVERIFIED61' end
                            local minimum=Lifecycle.mastery_native_minimum()
                            local rarity=Lifecycle.weapon_policy146.native_rarity34(old61.rarity)
                            if not minimum or not rarity then return 'NATIVE_MINIMUM_UNKNOWN61' end
                            if plan.preparation61 then
                                local p=plan.preparation61
                                if p.pattern~=old61.parent_pattern or p.owner~=owner or p.gear~=plan.old or p.target~=p.before+1
                                    or p.power~=old61.item_level or rarity~=p.target then return 'PREPARATION_READBACK_PENDING_NO_RESEND61' end
                                if p.acknowledged82~=true then return 'PREPARATION_NATIVE_ACK_PENDING82' end
                                if p.master~=(old61.item.name or old61.item.id) or p.template~=old61.weapon_template then
                                    return 'PREPARATION_READBACK_IDENTITY_CHANGED82'
                                end
                                local disk_ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),setting)
                                local persisted=disk_ok and type(disk)=='table' and disk[plan.old]
                                if type(persisted)~='table' or type(persisted.preparation61)~='table'
                                    or not table.equals(persisted.preparation61,p) then return 'PREPARATION_ACK_NOT_DURABLE82' end
                                plan.preparation61=nil
                                if not write_intent(plan.old,plan) then return 'PREPARATION_SETTLEMENT_PERSIST_FAILED61' end
                            end
                            if rarity>=minimum then
                                disposition34='MASTERY'
                                old61.proof119=proof
                                return settle('MASTERY',sacrifice(mod,old61,bundle.tracks[old61.parent_pattern],native_preflight,plan,token,curio_store))
                            end
                            if proof then return 'COMPOSITE_NOT_PAID119' end
                            if plan.progression61 and plan.progression61.wave~=bundle.plan.current_stage then
                                return 'PREPARATION_PROGRESSION_WAVE_CHANGED82'
                            end
                            -- Use only the exact native next rarity quote. No empty/unknown quote is free.
                            local costs=rarity_step_cost(old61.item)
                            local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123');Lifecycle.economy_rules74=Economy
                            local cost=type(costs)=='table' and #costs>0 and Economy.normalize_cost_lines(costs)
                            if not cost then return 'PREPARATION_NATIVE_QUOTE_UNAVAILABLE61' end
                            local crafting=Managers and Managers.data_service and Managers.data_service.crafting
                            if not crafting or type(crafting.upgrade_weapon_rarity)~='function' then return 'PREPARATION_NATIVE_API_UNAVAILABLE61' end
                            local guard=callback('mutation_guard63')
                            local inventory_generation=mod.penance_inventory_generation67()
                            local gear_mutation=mod.background_gear_mutation75()
                            local wallet_generation=guard and type(guard.wallet_generation66)=='function' and guard.wallet_generation66() or nil
                            if inventory_generation==nil or gear_mutation==nil or wallet_generation==nil then return 'PREPARATION_NATIVE_GENERATION_UNKNOWN82' end
                            return Lifecycle.owner_wallet61(owner):next(function(wallet)
                                if not wallet or type(wallet.scope62)~='table' or not wallet.scope62.credits
                                    or not wallet.scope62.plasteel or not wallet.scope62.diamantine or not current() then
                                    return 'PREPARATION_OWNER_WALLET_UNKNOWN61'
                                end
                                local links=bundle.state.progression_links61
                                local link=links and links[plan.old]
                                if link and link.wallet_scope72 and not table.equals(link.wallet_scope72,wallet.scope62) then
                                    return 'PREPARATION_WALLET_SCOPE_CHANGED82'
                                end
                                return fresh():next(function(observed)
                                local now,nw,nc=get_entries(observed)
                                local check_old=now and now[plan.old]
                                if not check_old or check_old.rarity~=rarity or check_old.item_level~=old61.item_level
                                    or not protection(plan,now,nw,nc,local_profile(),character_data()) then return 'PREPARATION_CONTEXT_CHANGED61' end
                                local master=check_old.item.name or check_old.item.id
                                if type(master)~='string' or type(check_old.weapon_template)~='string' then return 'PREPARATION_ITEM_IDENTITY_UNKNOWN82' end
                                local live=rarity_step_cost(check_old.item)
                                local check=type(live)=='table' and #live>0 and Economy.normalize_cost_lines(live)
                                if not check or check.credits~=cost.credits or check.plasteel~=cost.plasteel or check.diamantine~=cost.diamantine
                                    or Lifecycle.mastery_native_minimum()~=minimum then return 'PREPARATION_QUOTE_CHANGED61' end
                                if Managers.data_service.crafting~=crafting or inventory_generation~=mod.penance_inventory_generation67()
                                    or gear_mutation~=mod.background_gear_mutation75() or wallet_generation~=guard.wallet_generation66()
                                    or guard.has_pending() then return 'PREPARATION_NATIVE_GENERATION_CHANGED82' end
                                local native_crafting=Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.crafting
                                local all_costs=native_crafting and type(native_crafting.crafting_costs)=='function' and native_crafting:crafting_costs()
                                local weapon_costs=type(all_costs)=='table' and all_costs.weapon
                                local base=tonumber(check_old.item.baseItemLevel)
                                local combined=base and Economy.rarity_path_cost(weapon_costs,rarity,minimum,base)
                                local first=base and Economy.rarity_path_cost(weapon_costs,rarity,rarity+1,base)
                                if not combined or not first or not table.equals(first,check) then return 'PREPARATION_COMBINED_NATIVE_QUOTE_UNKNOWN82' end
                                local allowed,why=Reserve124.can_spend_for(wallet,combined,step.policy)
                                if not allowed then return 'PREPARATION_RESERVE61:'..tostring(why) end
                                return mod.refresh_disposal111(owner,observed.gear,Lifecycle.menu56,plan):next(function(scope_ok)
                                if not scope_ok or not current() or inventory_generation~=mod.penance_inventory_generation67()
                                    or gear_mutation~=mod.background_gear_mutation75() or wallet_generation~=guard.wallet_generation66() then
                                    return 'PREPARATION_CONTEXT_CHANGED61' end
                                local dependency=mod.migration_scope112(plan,observed.gear,'XP',combined,wallet)
                                if dependency then return dependency end
                                local preparation={owner=owner,gear=plan.old,pattern=old61.parent_pattern,before=rarity,target=rarity+1,
                                    power=old61.item_level,master=master,template=check_old.weapon_template,
                                    cost=check,remaining_cost=combined,policy=step.policy,wallet_scope=table.clone(wallet.scope62)}
                                plan.preparation61=preparation
                                if not write_intent(plan.old,plan) then return 'PREPARATION_INTENT_PERSIST_FAILED61' end
                                log_info(mod,'ACTIVE_WAVE='..bundle.plan.current_stage..' MASTERY_FAMILY='..step.pattern..' ACQUISITION_PRIORITY=1 SELECTED_ECONOMIC_ROUTE=OWNED_MINIMUM_PREPARATION61 rarity='..rarity..' target='..(rarity+1))
                                local function dispatch()return crafting:upgrade_weapon_rarity(plan.old,live)end
                                -- Preparation belongs to the existing owned mutation, not
                                -- the external/manual-crafting interception path. Use the
                                -- same native dispatch port as the subsequent extraction.
                                local called,dispatched=pcall(function()
                                    if Lifecycle.menu56 then return Lifecycle.menu56.dispatch(dispatch) end
                                    return mod.dispatch_disposal109(dispatch)
                                end)
                                if not called or not compatible_promise(dispatched) then return 'PREPARATION_AMBIGUOUS_NO_RESEND61' end
                                return dispatched:next(function(result)
                                    if not Lifecycle.cleanup_safety28.crafting_item_ack_owner83(result,plan.old,owner) then
                                        return 'PREPARATION_NATIVE_ACK_PENDING82'
                                    end
                                    local intents=read_intents()
                                    local record=intents and intents[plan.old]
                                    if not current() or type(record)~='table' or not table.equals(record,plan)
                                        or type(record.preparation61)~='table' or not table.equals(record.preparation61,preparation) then
                                        return 'PREPARATION_ACK_CONTEXT_CHANGED82'
                                    end
                                    plan=table.clone(plan)
                                    plan.preparation61.acknowledged82=true
                                    if not write_intent(plan.old,plan) then return 'PREPARATION_ACK_NOT_DURABLE82' end
                                    local store=Managers and Managers.data_service and Managers.data_service.store
                                    if store and type(store.invalidate_wallets_cache)=='function' then store:invalidate_wallets_cache() end
                                    refresh_after_mutation()
                                    return prepare61()
                                end):catch(function()return 'PREPARATION_AMBIGUOUS_NO_RESEND61' end)
                                end)
                                end)
                            end)
                        end)
                    end)
                end
                return Lifecycle.refresh_mastery_native_minimum34(mod,token,owner):next(function()
                    if not current() then return 'MIGRATION_CONTEXT_CHANGED' end
                    local min=Lifecycle.mastery_native_minimum()
                    if not entry.parent_pattern then trace34('NATIVE_MASTERY_FAMILY_UNKNOWN');return 'NATIVE_MASTERY_FAMILY_UNKNOWN' end
                    local service=Managers and Managers.data_service and Managers.data_service.mastery
                    return Lifecycle.strict_mastery_read64(service,entry.parent_pattern):catch(function()return nil end):next(function(mastery)
                        if not current() then return 'MIGRATION_CONTEXT_CHANGED' end
                        local is_sell,why,missing=retirement_prefers_discard(entry,mastery,{mastery_enabled=true,allow_paid_upgrade=true})
                        if plan.progression61 or plan.preparation61 or is_sell==false then return prepare61() end
                        if is_sell==true then return sell(why,mastery) end
                        trace34(why,mastery,missing)
                        return why
                    end)
                end)
            end)
        end)
    end
    local initial=planning57 and planning57.snapshot
    local services=Managers and Managers.data_service or {}
    local recovery=not audit_only and Lifecycle.cleanup_safety28.reconcile_mastery(mod,services.gear,services.crafting,services.mastery,owner,Lifecycle.menu56,claim_mastery_if_needed,Lifecycle.strict_mastery_read64)
        or Promise.resolved({pending=0})
    return recovery:next(function(recovered)
        if recovered and (recovered.pending or 0)>0 then return rejected('MASTERY_RECEIPT_RECOVERY_PENDING61') end
        if recovered and (recovered.settled or 0)>0 then initial=nil end
        return initial and Promise.resolved(initial) or fresh()
    end):next(function(result)
        if audit_only and Lifecycle.h40_117 and type(Lifecycle.h40_117.prepare_material_targets47)=='function' then
            local _,weapon=get_entries(result)
            return Lifecycle.prepare_owned_quotes55(mod,token,curio_store,weapon):catch(function() return false end):next(function() return result end)
        end
        return result
    end):next(function(result)
        local entries,weapon,curio=get_entries(result)
        local data=character_data()
        local profile=weapon and weapon.profile
        local reservations=Lifecycle.cleanup_safety28.pending_gear(owner)
        if not entries or not profile or not data or type(data.favorite_items)~="table" or not reservations then
            return {reason="NATIVE_NOT_READY"}
        end
        local intents=read_intents()
        if not intents then return {reason="MIGRATION_JOURNAL_INVALID"} end
        if not proof and not audit_only and current() then
            local terminal94=callback('progression_pending_terminal94',mod,owner)
            if type(terminal94)~='table' then return {reason='PROGRESSION_TERMINAL_TRANSITION_UNKNOWN94',interrupted=true} end
            if #terminal94>0 then
                local witness=terminal94[1]
                local plan=witness.receipt.progression_terminal94.plan
                return terminal_progression79(plan,result,witness):next(function(status)
                    return {reason=status,recovered61=status=='MASTERY',interrupted=status~='MASTERY'}
                end)
            end
            for id,p in pairs(intents) do
                local proof=type(p)=='table' and p.extraction61
                if type(p)=='table' and p.progression61 and p.owner==owner and p.save_account38==account38 and p.old==id and not entries[id] then
                    -- An absent donor is not a sale/retry authorization. If
                    -- the extraction proof is still incomplete, retain the link.
                    if not proof then return {reason='PROGRESSION_TERMINAL_PROOF_PENDING79',interrupted=true} end
                    return terminal_progression79(p,result):next(function(status)
                        return {reason=status,recovered61=status=='MASTERY',interrupted=status~='MASTERY'}
                    end)
                end
                if proof and p.owner==owner and p.save_account38==account38 and p.old==id and not entries[id]
                    and entries[p.new] and proof.gear==id and proof.owner==owner and proof.pattern==entries[p.new].parent_pattern
                    and type(proof.before)=='number' and type(proof.amount)=='number' and proof.amount>0
                    and type(proof.after)=='number' and proof.after>=proof.before+proof.amount then
                    local prior=table.clone(p)
                    local service=Managers and Managers.data_service and Managers.data_service.mastery
                    local serial=mod.penance_inventory_generation67()
                    local mutation=mod.background_gear_mutation75()
                    if not service or serial==nil or mutation==nil or type(proof.claimed_level)~='number'
                        or proof.claimed_level< -1 or proof.claimed_level~=math.floor(proof.claimed_level) or proof.claimed_level>=math.huge
                        or type(proof.power_cap63)~='number' or not (proof.power_cap63>=0 and proof.power_cap63<math.huge) then return {reason='LEGACY_EXTRACTION_PROOF_UNKNOWN89',interrupted=true} end
                    return Lifecycle.strict_mastery_read64(service,proof.pattern):next(function(actual)
                        local live=read_intents()
                        local guard=callback('mutation_guard63')
                        local ok,cap=pcall(Mastery.get_current_expertise_cap,actual)
                        if not current() or Managers.data_service.mastery~=service or mod.penance_inventory_generation67()~=serial
                            or mod.background_gear_mutation75()~=mutation or not live or not table.equals(live[id],prior)
                            or type(actual)~='table' or actual.mastery_id~=proof.pattern or type(actual.current_xp)~='number'
                            or actual.current_xp<proof.after or type(actual.claimed_level)~='number' or actual.claimed_level<proof.claimed_level
                            or not ok or type(cap)~='number' or not (cap>=proof.power_cap63 and cap<math.huge)
                            or not guard or type(guard.rewards_settled89)~='function' or not guard.rewards_settled89(actual,proof.pattern) then
                            return {reason='LEGACY_EXTRACTION_TERMINAL_READBACK_PENDING89',interrupted=true}
                        end
                        if not write_intent(id,nil) then return {reason='MIGRATION_JOURNAL_UNVERIFIED',interrupted=true} end
                        return {reason='MASTERY',recovered61=true}
                    end):catch(function()return {reason='LEGACY_EXTRACTION_TERMINAL_READBACK_UNKNOWN89',interrupted=true}end)
                end
            end
        end
        if not proof and not audit_only and current() then
            for id,plan in pairs(intents) do
                if type(plan)=="table" and plan.owner==owner and not entries[id] then
                    -- An old sale ACK is not evidence that the linked keeper
                    -- still exists or that the migration belongs to this save.
                    local safety=Lifecycle.cleanup_safety28
                    local root=safety.cleanup_sale_root97(mod)
                    local row=root and root[id]
                    local keeper=entries[plan.new]
                    local saved,account=Lifecycle.native85.account_scope85()
                    local qualified=type(row)=='table' and row.operation=='SELL' and row.status=='SELL_ACKNOWLEDGED'
                        and not row.direct97 and row.wallet_required117==nil and type(row.request_id)=='string' and row.request_id~=''
                        and row.character_id==owner and row.saved108==saved and saved==account38 and account and row.account108==account
                        and row.environment108==tostring(rawget(_G,'BACKEND_ENV')) and plan.save_account38==saved
                        and plan.old==id and plan.new~=id and plan.local_save_started38==true and not plan.progression61
                        and not plan.preparation61 and not plan.extraction61 and type(plan.presets)=='table' and type(plan.vault)=='table'
                        and keeper and keeper.is_godroll and keeper.item and keeper.gear_id==plan.new and keeper.weapon_template
                        and type(row.master58)=='string' and row.master58==(keeper.item.name or keeper.item.id)
                        and result.gear[plan.new] and result.gear[plan.new].characterId==owner
                        and planning57 and mod.legacy_refs119(planning57.epoch109,planning57.roster119,owner,id)
                        and safety.setting_persisted89(mod,setting,intents) and not safety.migration_attempts94(mod)[id]
                        and reference_readback79(plan,profile,data) and reference_readback79(plan,local_profile(),data)
                    if qualified then
                        for key,other in pairs(root) do
                            if key~=id and (type(other)~='table' or other.request_id==row.request_id or key==plan.new) then qualified=false end
                        end
                        for key,other in pairs(intents) do
                            if key~=id and (type(other)~='table' or other.new==id or other.new==plan.new or key==plan.new) then qualified=false end
                        end
                    end
                    local settled,request_id
                    if qualified then settled,request_id=safety.reconcile_migration_sell(mod,owner,id,result.gear,row) end
                    if settled then
                        if not write_intent(id,nil,plan) then return {reason="MIGRATION_JOURNAL_UNVERIFIED",interrupted=true} end
                        log_info(mod,"ROUTE33 gear="..id.." replacement="..plan.new..
                            " route=SELL state=NATIVE_ACK_AND_FRESH_ABSENCE_RECOVERED request_id="..
                            tostring(request_id or "NOT_EXPOSED"))
                        callback("migration_reschedule32",mod,owner,"remaining")
                        return {reason="SELL"}
                    end
                end
            end
        end
        local ids={}
        for id in pairs(entries) do ids[#ids+1]=id end
        table.sort(ids)
        local report,chosen,by_kind={},nil,{}
        memo57={}
        local function bucket_key(entry)
            return entry.primary_trait or entry.weapon_template
        end
        for _,id in ipairs(ids) do
            local entry=entries[id]
            local key=bucket_key(entry)
            if entry.is_godroll and key then
                local bucket=by_kind[key] or {}
                bucket[#bucket+1]=id
                by_kind[key]=bucket
            end
        end
        for key,bucket in pairs(by_kind) do
            table.sort(bucket,function(a,b)
                local x,y=entries[a],entries[b]
                if x.primary_trait and y.primary_trait and curio_store.curio_collection51 then
                    return curio_store.curio_collection51.keeper_priority31(x,y)
                end
                return a<b
            end)
        end
        local selected=planning57 and planning57.progression61 and planning57.progression61.gear_id
        local links=Lifecycle.cleanup_safety28.progression_links61(mod)
        -- Rotate only new, not-yet-entered ordinary plans. Existing durable
        -- participants and explicit global selections always retain priority.
        local cursor97=Lifecycle.migration_cursor97
        local after97=not audit_only and cursor97 and cursor97.account==account38 and cursor97.owner==owner and cursor97.id
        table.sort(ids,function(a,b)
            local function rank(id)
                local p=intents[id]
                if p and p.owner==owner then return 0 end
                if links and links[id] and links[id].owner==owner then return 1 end
                return 2
            end
            local x,y=rank(a),rank(b);if x~=y then return x<y end
            if x==2 and after97 then
                local aa,bb=a>after97,b>after97
                if aa~=bb then return aa end
            end
            return a<b
        end)
        for _,id in ipairs(ids) do
            local old=entries[id]
            local row={id=id,owner=owner,mk=old.weapon_template,primary=old.primary_trait,power=old.item_level,
                rarity=old.rarity,kind=old.item.item_type,
                action="KEEP",reason="NO_REPLACEMENT"}
            if old.verdict then row.godroll=old.is_godroll end
            if audit_only then report[#report+1]=row end
            local intent=intents[id]
            if proof and id~=proof.selection.id then
                row.reason='NOT_SELECTED_GLOBAL_CANDIDATE61'
            elseif planning57 and planning57.weapon_only64 and old.primary_trait then
                row.reason='CURIO_HISTORICAL_INTENT_SCOPED_HOLD64'
            elseif selected and id~=selected and not (type(intent)=='table' and intent.owner==owner) then
                row.reason='NOT_SELECTED_GLOBAL_CANDIDATE61'
            elseif type(intent)=="table" and intent.owner==owner then
                row.plan=intent;row.reason="PENDING_TRANSACTION"
                if not chosen and pair_ok(old,entries[intent.new],weapon,curio,intent) and (audit_only or not mod.migration_scope112(intent,result.gear,"SELL")) then chosen=intent end
            elseif old.primary_trait and old.is_godroll then row.reason="GODROLL_CURIO_PROTECTED"
            elseif pending_weapon_targets[id] then row.reason="PENDING_TRANSACTION"
            elseif not old.verdict then row.reason="NATIVE_NOT_READY"
            elseif Lifecycle.cleanup_safety28.protected_reason(mod,owner,id,old.item,true,nil,Lifecycle.menu56)=="ITEM_LOCKED" then
                row.reason="ITEM_LOCKED"
            else
                for _,target in ipairs(by_kind[bucket_key(old)] or {}) do
                    local keeper=entries[target]
                    local okay,why=pair_ok(old,keeper,weapon,curio)
                    if okay then
                        local plan,reason=describe(old,keeper,profile,data,reservations)
                        row.reason=reason or row.reason
                        if plan and pair_ok(old,keeper,weapon,curio,plan) and (not row.plan or not plan.prepare) then row.plan=plan end
                        if row.plan and not row.plan.prepare then break end
                    elseif why~="NO_REPLACEMENT" then row.reason=why end
                end
                if row.plan then
                    row.reason="MIGRATION_REQUIRED"
                    local keeper=entries[row.plan.new]
                    local _,disposition=pair_ok(old,keeper,weapon,curio,row.plan)
                    row.action=disposition=="REPLACED_KEEP_NEEDED" and "MIGRATE_THEN_KEEP" or
                        (old.primary_trait or mod:get("h40_auto_craft117_enabled")~=true) and "MIGRATE_THEN_SELL"
                        or "MIGRATE_THEN_NATIVE_MASTERY_OR_SELL"
                    local dependency=not audit_only and mod.migration_scope112(row.plan,result.gear,"SELL")
                    if not dependency then chosen=chosen or row.plan else row.reason=dependency end
                end
            end
            if not audit_only and row.plan and row.reason~='MIGRATION_REQUIRED' then
                log_diagnostic(mod,'MIGRATION32 held gear='..id..' replacement='..row.plan.new..' reason='..tostring(row.reason))
            end
        end
        memo57=nil
        if audit_only then return {rows=report,reason=enabled32() and "READ_ONLY" or "SETTINGS_DISABLED"} end
        if not chosen or not current() then return {reason="NO_ACTIONABLE_WORK"} end
        -- Prequalify the selected pair before moving references or persisting
        -- a new intent. The actual family's native frontier is sufficient.
        local function admit97()
            local old=entries[chosen.old]
            local valid,disposition=pair_ok(old,entries[chosen.new],weapon,curio,chosen)
            if proof and (not Lifecycle.plain_pair119(chosen,owner,proof.selection.id,proof.selection.keeper)
                or not mod.physical_live110(proof.epoch)) then return Promise.resolved(false) end
            if not valid or mod.migration_scope112(chosen,result.gear,"SELL") then return Promise.resolved(false) end
            if intents[chosen.old] or chosen.progression61 or chosen.preparation61 or old.primary_trait
                or disposition=='REPLACED_KEEP_NEEDED' or mod:get('h40_auto_craft117_enabled')~=true then return Promise.resolved(true) end
            Lifecycle.migration_cursor97={account=account38,owner=owner,id=chosen.old}
            local service=Managers and Managers.data_service and Managers.data_service.mastery
            if not old.parent_pattern or not service then return Promise.resolved(false) end
            return Lifecycle.refresh_mastery_native_minimum34(mod,token,owner):next(function()
                if not current() then return nil end
                return Lifecycle.strict_mastery_read64(service,old.parent_pattern)
            end):next(function(mastery)
                if not current() then return false end
                local sell,why=retirement_prefers_discard(old,mastery,{mastery_enabled=true,allow_paid_upgrade=true})
                if sell==true then return not proof end
                if sell~=false then return false end
                return Lifecycle.progression_state61(mod,token,curio_store,proof,not proof and {owner=owner,old=chosen.old,new=chosen.new,pattern=old.parent_pattern} or nil):next(function(bundle)
                    if not current() or not bundle or not bundle.plan or not bundle.current()
                        or #bundle.plan.claims>0 or bundle.state.canonical_ids60[chosen.old] then
                        log_diagnostic(mod,'MIGRATION32 pair preflight gear='..chosen.old..' reason='..tostring(bundle and (bundle.reason or bundle.plan and bundle.plan.current_stage) or 'PAIR_CONTEXT_UNKNOWN'))
                        return false
                    end
                    local row=bundle.state.by_id[chosen.old]
                    if not row or row.character_id~=owner or row.template~=old.weapon_template then return false end
                    for _,candidate in ipairs(bundle.plan.candidates) do
                        if candidate.pattern==old.parent_pattern then return true end
                    end
                    return false
                end)
            end):catch(function()return false end)
        end
        return admit97():next(function(ready)
            if ready~=true or not current() then return 'ORDINARY_ROUTE_PREFLIGHT_PENDING97' end
            if intents[chosen.old] or chosen.progression61 or chosen.preparation61 or entries[chosen.old].primary_trait then
                return execute(chosen,entries[chosen.old],entries[chosen.new],result.gear)
            end
            -- The asynchronous family/coverage read may have changed native
            -- gear. Requalify the physical pair and exact saved references.
            return fresh():next(function(observed)
                local latest,w,c=get_entries(observed)
                local current_intents=read_intents()
                if not current() or not latest or not current_intents or current_intents[chosen.old]~=nil
                    or not pair_ok(latest[chosen.old],latest[chosen.new],w,c,chosen)
                    or not saved_refs(chosen,character_data(),false) then return 'ORDINARY_ROUTE_PAIR_CHANGED97' end
                return mod.refresh_disposal111(owner,observed.gear,Lifecycle.menu56,chosen):next(function(ok)
                    if not ok then return "ORDINARY_ROUTE_PAIR_CHANGED97" end
                    return execute(chosen,latest[chosen.old],latest[chosen.new],observed.gear)
                end)
            end)
        end):next(function(reason)
            log_info(mod,"MIGRATION32 owner=CHARACTER gear="..chosen.old.." replacement="..chosen.new.." result="..tostring(reason))
            local working=reason=="SELL" or reason=="MASTERY" or reason=="REPLACED_KEEP_NEEDED"
            local remaining=read_intents()
            local pending=remaining==nil or remaining[chosen.old]~=nil
            if working then callback("migration_reschedule32",mod,owner,"remaining")
            elseif pending then callback("migration_reschedule32",mod,owner,"pending") end
            return {reason=reason,interrupted=pending}
        end)
    end):catch(function(error)
        log_diagnostic(mod,"MIGRATION32 reason=NATIVE_NOT_READY detail="..tostring(type(error)=="table" and (error.description or error.message or error.code) or error))
        return {reason="NATIVE_NOT_READY",interrupted=true}
    end)
end

-- NEXT55: independent read-only catalogue preparation for the current owner.
-- All current Mk plus native sibling masters that can accept an owned projection.
function Lifecycle.prepare_owned_quotes55(mod,token,curio_store,inventory,planning57)
    local owner=current_character_id()
    local function current() return owner~=nil and owner==current_character_id() and context_is_current(mod,token) end
    if not current() or not inventory or not inventory.profile then return Promise.resolved(false) end
    local lane=Lifecycle.h40_117
    if not lane or type(lane.prepare_material_targets47)~='function' then return Promise.resolved(false) end
    local entries,seen57={},{}
    local families=planning57 and planning57.quote_families102
    local function add57(e)
        local item=e.item
        if not item or (item.item_type~='WEAPON_MELEE' and item.item_type~='WEAPON_RANGED') then return end
        local key=table.concat({tostring(e.archetype),tostring(item.parent_pattern),tostring(e.weapon_template),tostring(item.name)},'\0')
        if not seen57[key] then seen57[key]=true;entries[#entries+1]=e end
    end
    for _,e in ipairs(inventory.all or {}) do if not families or families[e.family] then add57(e) end end
    if #entries==0 then
        if planning57 then planning57.mark_catalog={} end
        return Promise.resolved(false)
    end
    local service=Managers and Managers.data_service and Managers.data_service.mastery
    local existing=planning57 and planning57.mark_catalog
    local observed=planning57 and planning57.tracks102
    local read=existing and Promise.resolved(nil)
        or observed and mod.progression_mastery_current101(observed) and Promise.resolved(observed)
        or service and type(service.get_all_masteries)=='function' and call_method(service,service.get_all_masteries) or Promise.resolved(nil)
    return read:catch(function()return nil end):next(function(masteries)
        if not current() then return false end
        local marks=existing or {}
        if not existing then
            local needed={}
            for _,e in ipairs(inventory.all or {}) do if type(e.parent_pattern)=='string' then needed[e.parent_pattern]=true end end
            for _,data in pairs(type(masteries)=='table' and masteries or {}) do
                local pattern=type(data)=='table' and data.mastery_id
                if type(pattern)=='string' and needed[pattern] and type(Mastery.get_all_mastery_marks)=='function' then
                    local ok,rows=pcall(Mastery.get_all_mastery_marks,data)
                    if ok and type(rows)=='table' then
                        local one={all={},unlocked={}}
                        for _,row in ipairs(rows) do
                            local item=row.item
                            local mk=mark_template(item)
                            local id=item and (item.name or item.id)
                            if type(mk)=='string' and type(id)=='string' and item.parent_pattern==pattern then
                                one.all[mk]=id
                                if row.unlocked==true then one.unlocked[mk]=id end
                            end
                        end
                        marks[pattern]=one
                    end
                end
            end
        end
        if planning57 then planning57.mark_catalog=marks;planning57.quotes_prepared=true end
        for _,e in ipairs(inventory.all or {}) do
            local pattern=e.parent_pattern
            if pattern and (not families or families[e.family]) and type(curio_store.godroll_projected_item36)=='function' then
                for mk,master in pairs(marks[pattern] and marks[pattern].all or {}) do
                    local key=table.concat({tostring(e.archetype),tostring(pattern),tostring(mk),tostring(master)},'\0')
                    if mk~=e.weapon_template and not seen57[key] then
                        local item=curio_store.godroll_projected_item36(e.item,mk)
                        if item then add57({item=setmetatable({name=master},{__index=item}),
                            weapon_template=mk,archetype=e.archetype,character_id=e.character_id}) end
                    end
                end
            end
        end
        return lane.prepare_material_targets47(mod,entries,current,masteries,false)
    end)
end

-- The menu lease is bound only to this serialized owned lifecycle. Legacy
-- hub/manual paths never inherit a selected or synthetic owner.
function Lifecycle.retire_owned_quotes89(mod)
    local lane=Lifecycle.h40_117
    if lane and type(lane.retire_material_read89)=='function' then lane.retire_material_read89(mod) end
    if lane and type(lane.retire_fodder_read91)=='function' then lane.retire_fodder_read91(mod,true) end
end
function Lifecycle.retire_menu88(scope,reason)
    if Lifecycle.menu56==scope then Lifecycle.menu56=nil end
    if scope and type(scope.retire88)=='function' then scope.retire88(reason) end
end
function Lifecycle.cleanup_menu56(mod,token,curio_store,scope,stage86,terminal88)
    if Lifecycle.menu56 or type(scope)~='table' or not scope.valid() then return Promise.resolved({reason='MENU56_CONTEXT_UNKNOWN'}) end
    Lifecycle.menu56=scope
    local function clear(result)
        -- The exact operation owner performs terminal retirement after the
        -- original native observers have settled; do not destroy it here.
        if terminal88 then terminal88(result) end
        return result
    end
    local ok,chain=pcall(Lifecycle.cleanup_owned55,mod,token,curio_store,stage86)
    if not ok or not compatible_promise(chain) then return Promise.resolved(clear({reason='MENU56_START_FAILED'})) end
    return chain:next(clear):catch(function()return clear({reason='MENU56_FAILED'})end)
end

-- No offer reads, purchases or paid preparation in this independent lane.
-- The existing migration journal, current owner, all-reference readback and
-- native final retirement ports remain the only mutation authorities.
function Lifecycle.next_owner61(mod,menu_scope64)
    local save=Managers and Managers.save
    local account=save and type(save.save_data_account_id)=='function' and save:save_data_account_id()
    if account==nil then return nil end
    local intents=mod:get('_betterinventory_migration32')
    local rows={}
    for id,p in pairs(type(intents)=='table' and intents or {}) do
        if type(p)=='table' and p.save_account38==tostring(account) and type(p.owner)=='string' and (p.preparation61 or p.progression61 or p.extraction61) then
            rows[#rows+1]={owner=p.owner,gear_id=id,rank=1}
        end
    end
    local links=Lifecycle.cleanup_safety28.progression_links61(mod)
    for id,p in pairs(links or {}) do rows[#rows+1]={owner=p.owner,gear_id=id,rank=2} end
    local hint=Lifecycle.h40_117.next_owner61 and Lifecycle.h40_117.next_owner61(mod,menu_scope64)
    if hint then rows[#rows+1]=hint end
    table.sort(rows,function(a,b)
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.tier~=b.tier then return (a.tier or 0)<(b.tier or 0) end
        return tostring(a.owner)..':'..tostring(a.gear_id)<tostring(b.owner)..':'..tostring(b.gear_id)
    end)
    return rows[1]
end
-- A known migration on another operative is independent only when both
-- participants still resolve to that exact owner and save account.
function Lifecycle.direct_sale_scope101(mod,owner,gear,keeper,id,pattern,migration119)
    local safety=Lifecycle.cleanup_safety28
    if id and CurioT436.rarity_conflict64(mod,owner,id)
        or keeper and CurioT436.rarity_conflict64(mod,owner,keeper) then return false end
    local intents=mod:get('_betterinventory_migration32')
    if intents~=nil and type(intents)~='table' then return false end
    if intents and next(intents) then
        local account=Lifecycle.mark_account36()
        local ok,durable=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_migration32')
        if not account or not ok or type(durable)~='table' or not table.equals(durable,intents) then return false end
        for old_id,plan in pairs(intents) do
            if type(old_id)~='string' or type(plan)~='table' or plan.old~=old_id or type(plan.new)~='string' or plan.new==old_id
                or plan.save_account38~=account or type(plan.owner)~='string' then return false end
            if id and (old_id==id or plan.new==id or old_id==keeper or plan.new==keeper)
                and not (migration119 and old_id==id and table.equals(plan,migration119)) then return false end
        end
    end
    -- Known independent pending plans have no authority over this exact donor.
    -- Still protect real Mastery effects, including an unknown overlapping intent.
    if id and not safety.disposal_mastery_scope110(mod,id,keeper,pattern) then return false end
    if not keeper then return true end
    local links=safety.progression_links61(mod)
    local raw=gear[keeper]
    local ok,item=pcall(MasterItems.get_item_instance,raw and table.clone(raw),keeper)
    if not ok or type(item)~='table' or item.__gear_id~=keeper or item.__temp_overrides~=nil then return false end
    return safety.progression_role71(links,owner,keeper)=='UNBOUND'
        and not pending_weapon_targets[keeper] and not safety.mark_pending_reason36(mod,owner,keeper,item)
        and not safety.h40_pending_reason34(mod,owner,keeper)
end
function Lifecycle.global_scan60(mod,token,curio_store,plan,state,backend,wallets62)
    local serial=mod.background_gear_serial75 and mod.background_gear_serial75()
    local generation=mod.penance_inventory_generation67()
    local mutation=mod.background_gear_mutation75()
    return curio_store.progression_scan60(mod,token,backend):next(function(scan)
        if type(scan)~='table' or type(scan.candidates)~='table' or not scan.owned_policy then
            return {complete=false,reason='GLOBAL_SCAN_COVERAGE_INCOMPLETE'}
        end
        local complete=scan.complete==true and scan.enabled_count==state.enabled_count60
        for owner in pairs(state.enabled_owners60 or {}) do
            if not scan.owners[owner] then complete=false end
        end
        for owner in pairs(scan.owners) do
            if not state.enabled_owners60 or not state.enabled_owners60[owner] then complete=false end
        end
        local targets={};for _,row in ipairs(plan.candidates) do targets[row.pattern]=row end
        local choices,blockers,unavailable63={},{},{}
        local function unavailable(why) unavailable63[why]=(unavailable63[why] or 0)+1 end
        local function blocked(why)
            why=tostring(why or 'CANDIDATE_EVIDENCE_UNKNOWN62')
            blockers[why]=(blockers[why] or 0)+1
        end
        local native=Managers and Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.crafting
        local costs=native and type(native.crafting_costs)=='function' and native:crafting_costs()
        local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123');Lifecycle.economy_rules74=Economy
        local Global=Lifecycle.global_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146');Lifecycle.global_rules74=Global
        local wallets=wallets62 and Promise.resolved(wallets62) or Lifecycle.owner_wallets62(state)
        local master_version=MasterItems.get_cached_version()
        local definitions=MasterItems.get_cached()
        local backend_owner=Managers and Managers.backend
        return wallets:next(function(owner_wallets)
            local owner=current_character_id()
            local function valid76()
                return owner~=nil and owner==current_character_id() and context_is_current(mod,token)
                    and Managers and Managers.backend==backend_owner and master_version~=nil
                    and MasterItems.get_cached_version()==master_version and MasterItems.get_cached()==definitions
                    and mod.penance_inventory_generation67()==generation and mod.background_gear_mutation75()==mutation
                    and serial~=nil and mod.background_gear_serial75()==serial
            end
            local function evaluate76(tick)
            for _,c in ipairs(scan.candidates) do
                tick()
                local pattern=c.store_item and c.store_item.parent_pattern
                if c.kind=='godroll' and targets[pattern] then
                    local admit=curio_store.candidate_improves_owned(c,scan.owned_policy,true)
                    if admit then
                        local options,why=Lifecycle.progression_options62(mod,plan,state,c,costs and costs.weapon,curio_store,nil,true,tick,nil,scan.rotation_boundary63)
                        -- A qualified positive route may still be considered at its
                        -- own tier. Unknown alternatives must fence paid lower tiers
                        -- even when the discovered routes are all unaffordable.
                        if why~='NO_USEFUL_RETIREMENT62' and why~='NO_CURRENT_XP_ROUTE62' then blocked(why) end
                        for _,r in ipairs(options) do
                            tick()
                            local price=tonumber(c.price)
                            local owner=tostring(c.character_id)
                            local wallet=owner_wallets[owner]
                            local q,row=r.quote,r.row
                            if not price or price<0 or price~=math.floor(price) or price==math.huge or (c.currency~='credits' and c.currency~='marks') then blocked('GODROLL_COST_UNVERIFIED62')
                            elseif type(wallet)~='table' or type(wallet[c.currency])~='number' then blocked('GODROLL_OWNER_WALLET_UNKNOWN62')
                            else
                                local remaining={};for k,v in pairs(wallet) do remaining[k]=v end
                                remaining[c.currency]=wallet[c.currency]-price
                                local affordable,why
                                if remaining[c.currency]<0 then affordable,why=false,'purchase_insufficient_funds'
                                else affordable,why=Reserve124.can_spend_for(remaining,q.cost,row.policy) end
                                if affordable and Lifecycle.quote_scope72(r.scope,q,c,wallet) then
                                    local cost={credits=q.cost.credits,plasteel=q.cost.plasteel,diamantine=q.cost.diamantine,marks=0}
                                    cost[c.currency]=cost[c.currency]+price
                                    local entry={pattern=pattern,character_id=owner,owner60=owner,offer_id=c.offer_id,
                                        price=price,currency=c.currency,ordinary=r.scope.progression_old61,candidate=c,scope=r.scope,
                                        quote=q,missing=row.missing_xp,boundary=scan.valid_until60,rotation_boundary63=scan.rotation_boundary63,
                                        expected_xp=q.expected_xp,economic_verified=true,cost=cost,source_kind='godroll62',
                                        offer={offer_id=tostring(c.store_kind)..':'..tostring(c.store_catalogue)..':'..tostring(c.offer_id)},
                                        conflicts62={owner..':old:'..r.scope.progression_old61,owner..':mk:'..r.scope.progression_template61},net_cost_known62=false}
                                    if r.scope.progression_link72 then
                                        local used={};for _,key in ipairs(entry.conflicts62) do used[key]=true end
                                        local function reserve(key)
                                            if not used[key] then used[key]=true;entry.conflicts62[#entry.conflicts62+1]=key end
                                        end
                                        for _,step in ipairs(r.scope.progression_link72.steps) do
                                            reserve(owner..':old:'..step.id)
                                            reserve(owner..':mk:'..step.source)
                                            reserve(owner..':mk:'..step.target)
                                        end
                                        for _,w in ipairs(r.scope.progression_link72.fallbacks80 or {}) do reserve(owner..':old:'..w.id) end
                                        reserve(owner..':mk:'..r.scope.progression_link72.acquire_template)
                                        entry.route_key78=Lifecycle.route_key78(r.scope)
                                    end
                                    local group=choices[pattern] or {};choices[pattern]=group;group[#group+1]=entry
                                elseif type(why)=='string' and (why:find('_insufficient_funds',1,true) or why:find('_below_reserve',1,true)) then
                                    unavailable(why)
                                else blocked('GODROLL_AFFORDABILITY_UNKNOWN63:'..tostring(why)) end
                            end
                        end
                    elseif c.acquisition_block_reason then blocked(c.acquisition_block_reason) end
                end
            end
            if (scan.goods_godroll or 0)>0 then blocked('BRUNT_DISCLOSED_PUBLIC_PRICE_ID_ROUTE_NOT_INTEGRATED77') end
            local quotes={}
            for pattern,rows in pairs(choices) do
                tick()
                table.sort(rows,function(a,b)
                    local left=a.character_id..':'..tostring(a.offer_id)..':'..a.ordinary
                    local right=b.character_id..':'..tostring(b.offer_id)..':'..b.ordinary
                    if left~=right then return left<right end
                    return Lifecycle.route_key78(a.scope)<Lifecycle.route_key78(b.scope)
                end)
                local row=targets[pattern]
                quotes[pattern]=Economy.decide_patience(rows,nil,{required_xp=row.missing_xp,owner_wallets62=owner_wallets,reserve=Reserve124.floor(row.policy)})
                if not quotes[pattern] then blocked('GODROLL_COMBINATION_COVERAGE_UNKNOWN69') end
            end
            for _,row in ipairs(Global.sort_economic(plan.candidates,quotes)) do
                if quotes[row.pattern] then scan.replacement60=quotes[row.pattern];break end
            end
            scan.replacement_available60=scan.replacement60~=nil
            scan.complete=complete and next(blockers)==nil
            scan.blockers62=blockers
            scan.unavailable63=unavailable63
            local unavailable_count=0;for _,count in pairs(unavailable63) do unavailable_count=unavailable_count+count end
            log_info(mod,'GLOBAL63 covered='..tostring(complete)..' actionable_replacement='..tostring(scan.replacement_available60)..' unavailable_affordability='..unavailable_count..' unknown_dependencies='..tostring(next(blockers)~=nil))
            if not scan.complete then
                local reasons={};for why,count in pairs(blockers) do reasons[#reasons+1]=why..':'..count end
                table.sort(reasons);scan.reason='GLOBAL_CANDIDATE_DEPENDENCIES62:'..table.concat(reasons,',')
            end
            return scan
            end
            if not valid76() or type(mod.background_process75)~="function" then
                return Promise.rejected("GLOBAL_QUOTE_CONTEXT_UNKNOWN76")
            end
            return mod.background_process75("owned",valid76,evaluate76,Lifecycle.menu56~=nil)
        end)
    end)
end

-- OFFLINE63: resume a persisted tier-three selection in the existing owned
-- menu/hub lease. Higher tiers and the account-wide economic winner are
-- rechecked; do not silently substitute a different offer or physical item.
function Lifecycle.resume_selected_replacement63(mod,token,curio_store,bundle,hint)
    local owner=current_character_id()
    local route=hint and hint.route
    if not owner or not context_is_current(mod,token) or type(route)~='table' or hint.owner~=owner then return Promise.resolved(nil) end
    local plan,state,tracks,Global=bundle.plan,bundle.state,bundle.tracks,bundle.global
    local function clear(why,settled)
        if not context_is_current(mod,token) or current_character_id()~=owner or not Lifecycle.h40_117.clear_selected_route63(mod,hint,why) then
            return {reason='SELECTED_ROUTE_LEDGER_UNRESOLVED63'}
        end
        return {reason=why,progress=settled==true,global_progress=settled==true and 1 or 0,replanned=settled~=true}
    end
    local links=Lifecycle.cleanup_safety28.progression_links61(mod)
    local link=links and links[route.obsolete]
    if not links then return Promise.resolved({reason='SELECTED_ROUTE_RECEIPTS_UNKNOWN63'}) end
    if link then
        if link.owner==owner and link.pattern==hint.pattern and link.template==route.scope.progression_template61 and link.wave==route.wave
            and link.offer_id==route.offer and curio_store.receipt_route_matches75(link,route.store,route.catalogue)
            and link.rotation==route.rotation and type(link.native_transaction_id)=='string' and link.native_transaction_id~=''
            and (link.linked72~=nil)==(route.scope.progression_link72~=nil)
            and (not link.linked72 or table.equals(link.linked72,route.scope.progression_link72))
            and (not link.quote72 or type(route.scope.progression_quote72)=='table' and table.equals(link.quote72,route.scope.progression_quote72))
            and (not link.preparation72 or type(route.scope.progression_preparation61)=='table' and table.equals(link.preparation72,route.scope.progression_preparation61))
            and (not link.wallet_scope72 or type(route.scope.progression_wallet_scope72)=='table' and table.equals(link.wallet_scope72,route.scope.progression_wallet_scope72)) then
            return Promise.resolved(clear('SELECTED_ROUTE_PURCHASE_RECEIPT_CONFIRMED63',true))
        end
        return Promise.resolved({reason='SELECTED_ROUTE_RECEIPT_CONFLICT63'})
    end
    if plan.current_stage~=route.wave then return Promise.resolved(clear('SELECTED_ROUTE_WAVE_CHANGED_REPLAN63')) end
    local crafting=Managers and Managers.data_service and Managers.data_service.crafting
    local native=Managers and Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.crafting
    local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123');Lifecycle.economy_rules74=Economy
    local Backend=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/backend')
    local rules=crafting and type(crafting.get_sacrifice_mastery_costs)=='function' and Economy.rules(crafting:get_sacrifice_mastery_costs(),Items.get_expertise_multiplier())
    local costs=native and type(native.crafting_costs)=='function' and native:crafting_costs()
    if not rules or not costs or not costs.weapon or not Backend then return Promise.resolved({reason='SELECTED_ROUTE_NATIVE_QUOTE_UNKNOWN63'}) end
    return Lifecycle.owner_wallets62(state):next(function(wallets)
        if not context_is_current(mod,token) or current_character_id()~=owner then return {reason='SELECTED_ROUTE_CONTEXT_CHANGED63'} end
        local marks,mark_reason=Lifecycle.qualified_marks61(mod,curio_store,plan,state,tracks)
        local reserve=Reserve124.floor(plan.target=='MASTERY_LEVEL_20' and 'RESERVE_STANDARD' or 'RESERVE_MASTERY_POWER_CAP')
        local function quote(e,keeper,row,rules_value,xp)
            return Lifecycle.minimum_quote61(mod,e,row,rules_value,xp,costs.weapon,keeper)
        end
        local owned,tier,why=Global.owned_priority60(plan,state,rules,Economy.estimate_xp,quote,Economy,nil,reserve,marks,wallets)
        if owned then return clear('SELECTED_ROUTE_HIGHER_TIER_REPLAN63:'..tostring(tier)) end
        if why or not marks then return {reason=why or mark_reason or 'SELECTED_ROUTE_OWNED_COVERAGE_UNKNOWN63'} end
        local backend=Backend.new({mastery_economy=Economy})
        local scan_read=Lifecycle.global_scan60(mod,token,curio_store,plan,state,backend,wallets)
        local scope=Lifecycle.menu56
        if scope then scan_read=scope.read88(scan_read,"selected_route_scan") end
        return scan_read:next(function(scan)
            if not context_is_current(mod,token) or current_character_id()~=owner or callback('account_mutation_pending')~=false then return {reason='SELECTED_ROUTE_CONTEXT_CHANGED63'} end
            local r=scan and scan.replacement60
            if not r then
                if scan and scan.complete==true then return clear('SELECTED_ROUTE_NO_LONGER_ACTIONABLE_REPLAN63') end
                return {reason=scan and scan.reason or 'SELECTED_ROUTE_SCAN_UNKNOWN63'}
            end
            local candidate=r.candidate
            if r.pattern~=hint.pattern or r.character_id~=owner or r.ordinary~=route.obsolete or r.offer_id~=route.offer
                or candidate.store_kind~=route.store or candidate.store_catalogue~=route.catalogue
                or not table.equals(r.scope,route.scope) then
                return clear('SELECTED_ROUTE_FRESH_WINNER_CHANGED_REPLAN63')
            end
            local clock=Managers and Managers.backend and Managers.backend:get_server_time()
            if type(clock)~='number' or type(route.expiry)~='number' or route.expiry<=clock+5000
                or type(route.transaction)~='string' or route.transaction~=candidate._native_transaction_fingerprint
                or route.price~=r.price or route.currency~=r.currency or not table.equals(route.preparation,r.quote.cost) then
                return clear('SELECTED_ROUTE_QUOTE_OR_IDENTITY_CHANGED_REPLAN63')
            end
            local result=callback('progression_purchase61',mod,token,candidate,r.scope,r.boundary,r.rotation_boundary63)
            if not compatible_promise(result) then return {reason='SELECTED_ROUTE_PURCHASE_OWNER_UNKNOWN63'} end
            return result:next(function(actual)
                if actual and actual.progress then return clear('SELECTED_ROUTE_PURCHASE_RECEIPT_CONFIRMED63',true) end
                return actual or {reason='SELECTED_ROUTE_PURCHASE_UNRESOLVED63'}
            end)
        end)
    end):catch(function()return {reason='SELECTED_ROUTE_READ_OR_PURCHASE_UNRESOLVED63'}end)
end

-- Both the existing final batch and independent hub owner invoke this exact
-- H40 transaction owner. Selected-only mode never starts an unrelated purchase.
function Lifecycle.run_mastery_route64(mod,token,curio_store,owner,allowed,selected_only64,terminal_only91)
    local scope=Lifecycle.menu56
    if not owner or current_character_id()~=owner or not allowed() or scope and not scope.valid() then
        return Promise.resolved({reason='MASTERY_NATIVE_OWNER_CONTEXT_REQUIRED64'})
    end
    local guard=callback('mutation_guard63')
    local port=guard
    if scope then
        port={with_owned_call=scope.dispatch,
            read_claim63=guard and guard.read_claim63 and function(service,pattern)
                return scope.read88(guard.read_claim63(service,pattern),'mastery_route64')
            end or nil}
    end
    return Lifecycle.h40_117.run(mod,token,{
                        mutation_guard63=port,
                        offer_earned90=function(service,tracks)return callback('offer_earned88',service,tracks)==true end,
                        fresh_snapshot=function()
                            if not context_is_current(mod,token) then return Promise.resolved(nil) end
                            invalidate_gear_cache()
                            local read=scope and scope.global_snapshot66() or fetch_all_profiles()
                            return read:next(function(fresh_profiles)
                                if not context_is_current(mod,token) then return nil end
                                return Lifecycle.weapon107.mastery_snapshot(
                                    curio_store,fresh_profiles,build_inventory,pending_weapon_targets,mod)
                            end)
                        end,
                        get_mastery=get_mastery,current_character_id=current_character_id,
                        context_is_current=context_is_current,combined_wallets=combined_wallets,
                        call_method=call_method,refresh_after_mutation=refresh_after_mutation,
                        ordinary_offer60=function(entry,offer)
                            local player=not scope and Lifecycle.native85.local_player85()
                            local profile=scope and scope.profile() or player and player:profile()
                            if not profile or tostring(current_character_id() or '')~=entry.character_id then return false end
                            return curio_store.ordinary_offer60(mod,profile,offer)
                        end,
                        owned_quote61=function(e,keeper,row,rules,xp,weapon_costs)
                            return Lifecycle.minimum_quote61(mod,e,row,rules,xp,weapon_costs,keeper)
                        end,
                        qualified_marks61=function(plan,state,tracks)
                            return Lifecycle.qualified_marks61(mod,curio_store,plan,state,tracks)
                        end,
                        execute_owned61=function(e,tier)
                            if tostring(current_character_id() or '')~=e.character_id then return Promise.resolved({reason='QUALIFIED_OWNER_CONTEXT_REQUIRED61'}) end
                            if tier==2 then
                                local job=e.mark_job61
                                if not job then return Promise.resolved({reason='MARK_ASSIGNMENT_UNVERIFIED61'}) end
                                return Lifecycle.reconcile_owned_marks(mod,token,curio_store,{progression_mark61={gear_id=e.gear_id,template=job.template,family=job.family}}):next(function(count)
                                    return {reason=count>0 and 'MARK_SETTLED61' or 'MARK_ASSIGNMENT_NOT_EXECUTED61',progress=count>0}
                                end)
                            end
                            return Lifecycle.migrate_ordinary32(mod,token,curio_store,false,{progression61={gear_id=e.gear_id},weapon_only64=true}):next(function(r)
                                return {reason=r and r.reason or 'OWNED_ROUTE_UNVERIFIED61',progress=r and r.reason=='MASTERY'}
                            end)
                        end,
                        execute_replacement61=function(r)
                            local result=callback('progression_purchase61',mod,token,r.candidate,r.scope,r.boundary,r.rotation_boundary63)
                            return result or Promise.resolved({reason='GODROLL_PURCHASE_OWNER_UNAVAILABLE61'})
                        end,
                        owner_wallets62=Lifecycle.owner_wallets62,
                        global_scan60=function(plan,state,backend,wallets62)
                            return Lifecycle.global_scan60(mod,token,curio_store,plan,state,backend,wallets62)
                        end,
    },{fodder_only=true,progression_authorized60=true,
        normal_cycle_id=tostring(token),selected_only64=selected_only64==true,terminal_only91=terminal_only91==true,
        progression_current60=function()
            return Lifecycle.menu56==scope and (not scope or scope.valid()) and current_character_id()==owner and allowed()
        end})
end

-- Independent free-point turn, but still the existing owned menu/hub lease.
-- The account-scoped cooldown is not a purchase/rotation or a paid-craft gate.
function Lifecycle.point_turn104(mod)
    local saved,account,backend,save,auth=Lifecycle.native85.account_scope85()
    if not saved or not account then Lifecycle.points104=nil;return nil end
    local service=Managers and Managers.data_service
    local env=rawget(_G,'BACKEND_ENV')
    local turn=Lifecycle.points104
    if not service or not service.mastery or not service.crafting then Lifecycle.points104=nil;return nil end
    if not turn or turn.mastery~=service.mastery or turn.crafting~=service.crafting or turn.env~=env or turn.saved~=saved or turn.account~=account or turn.backend~=backend
        or turn.save~=save or turn.auth~=auth then
        turn={saved=saved,account=account,backend=backend,save=save,auth=auth,due=0,cleanup={},
            mastery=service.mastery,crafting=service.crafting,env=env,epoch107=0}
        Lifecycle.points104=turn
    end
    return turn
end
function Lifecycle.points_due104(mod)
    if mod:get('automatic_curio_godroll_enabled')~=true or mod:get('h40_auto_craft117_enabled')~=true then return false end
    local turn=Lifecycle.point_turn104(mod)
    if not turn then return false end
    local guard=callback('mutation_guard63')
    local now=Application.time_since_launch()
    local generation=guard and guard.mastery_generation106 and guard.mastery_generation106()
    if generation~=nil and turn.mastery_generation106~=generation then
        if turn.mastery_generation106~=nil then turn.due=math.min(turn.due or 0,now+15) end
        turn.mastery_generation106=generation
    end
    return now>=(turn.due or 0)
end
function Lifecycle.owned_enabled104(mod)
    return mod:get('automatic_curio_godroll_enabled')==true and
        (mod:get('automatic_curio_godroll_cleanup_weaker_copies')==true
        and mod:get('automatic_non_godroll_migration32')==true or Lifecycle.points_due104(mod))
end
-- Only logical work belongs to the account turn. Detach the retired
-- consumer even when a native cancellation drops its entire callback chain.
function Lifecycle.retire_points107(token,reason)
    local turn=Lifecycle.points104
    if turn and turn.token107==token then
        turn.epoch107=turn.epoch107+1;turn.token107=nil
        turn.due=Application.time_since_launch()+2
        turn.loss107=reason
    end
end
function Lifecycle.free_points104(mod,token,owner,menu,begin_local,turn)
    local guard=callback('mutation_guard63')
    if not guard or type(guard.family_current101)~='function' or guard.has_pending()~=false then
        turn.due=Application.time_since_launch()+15
        return Promise.resolved({reason='OWNED104_POINTS_TURN'})
    end
    turn.epoch107=turn.epoch107+1;turn.token107=token
    local epoch=turn.epoch107
    -- Give the existing bounded native read turn the same shop-yield
    -- grace as physical discovery; actual native/manual priority is unchanged.
    callback('physical_probe113',token)
    local function owns()
        return Lifecycle.point_turn104(mod)==turn and turn.epoch107==epoch and turn.token107==token
    end
    local function current()
        return owns() and callback('point_owner107',token)==true and context_is_current(mod,token)
            and current_character_id()==owner and (not menu or Lifecycle.menu56==menu and menu.valid() and not menu.point_loss107())
            and mod:get('h40_auto_craft117_enabled')==true and mod:get('automatic_curio_godroll_enabled')==true
    end
    local function point_tracks()
        if not current() then return Promise.rejected('POINTS_CONTEXT_CHANGED104') end
        local read=mod.progression_mastery_tracks68()
        if menu then read=menu.read88(read,'mastery_points104') end
        return read:next(function(tracks)
            if not current() or not mod.progression_mastery_current101(tracks) then return nil end
            -- Positive earned milestones go to the existing claim owner.
            local service=Managers and Managers.data_service and Managers.data_service.mastery
            callback('offer_earned88',service,tracks)
            return tracks
        end)
    end
    local port=menu and {with_owned_call=menu.dispatch} or guard
    -- Keep optional discovery revocable until the exact local intent is written.
    turn.due=Application.time_since_launch()+120
    return Lifecycle.h40_117.run(mod,token,{
        mutation_guard63=port,context_is_current=current,
        current_character_id=current_character_id,get_mastery=get_mastery,
        fresh_snapshot=function() return Promise.resolved(nil) end,
        call_method=call_method,refresh_after_mutation=refresh_after_mutation,
        point_tracks104=point_tracks,point_turn107=turn,
        offer_earned90=function(service,tracks)return callback('offer_earned88',service,tracks)==true end,
        begin_terminal107=not menu and function(pattern,r)
            return current() and r.owner==owner and callback('terminal107',mod,pattern,r)==true
                and begin_local('FODDER_ACK_LOCAL_SETTLEMENT107',true)
        end or nil,
        cookie107=guard.discovery_cookie107,
        point_read107=function(p,kind)
            if not current() then return Promise.rejected('POINTS_RETIRED107') end
            return menu and menu.read88(p,kind) or p
        end,
        reason107=function()
            if turn.epoch107~=epoch then return turn.loss107 or 'superseded' end
            if Lifecycle.point_turn104(mod)~=turn then return 'account_or_service_changed' end
            local why=menu and menu.point_loss107()
            if why then return why end
            if current_character_id()~=owner then return 'character_changed' end
            if not context_is_current(mod,token) then return 'operation_retired' end
            if guard.has_pending() then return 'mutation_pending' end
            return 'settings_or_context_changed'
        end,
        post_stamp109=function(protected,stamp)
            if protected~=epoch or not current() or guard.has_pending() then return nil end
            local rev=mod._bi_economic_revision53 or 0
            local gen=guard.mastery_generation106()
            if stamp then return stamp.rev==rev and stamp.gen==gen end
            return {rev=rev,gen=gen}
        end,
        allocation_current104=function(data,pattern)
            if not current() then return false,'turn_context' end
            if type(data)~='table' or data.mastery_id~=pattern then return false,'family_identity' end
            if not guard.family_current101(data) then return false,'family_witness' end
            if guard.has_pending()~=false then return false,'writer_pending' end
            if type(turn.mastery.purchase_traits)~='function' then return false,'native_writer_missing' end
            return true
        end,
        begin_allocation104=function(pattern,protected)
            if not current() then return false,'owner_or_settings' end
            local admitted,why=callback('blessing_write106',mod,pattern)
            if admitted~=true then return false,why or 'point_resources' end
            -- A post-intent check uses the very same protected token. It
            -- cannot promote a different read or reacquire a second owner.
            if protected then return protected==epoch and owns(),'owner_epoch' end
            if not begin_local('MASTERY_BLESSING_INTENT104',true) then return false,'local_lease' end
            return true,nil,epoch
        end,
    },{points_only=true,independent_points104=true}):next(function(result)
        local writes=tonumber(result and result.writes) or 0
        if owns() then
            local resume=not current() or result and (result.interrupted or result.more_work or result.blocked)
            turn.token107=nil
            if not resume or writes>0 then turn.finishing124=nil end
            if resume or writes>0 then
                -- The existing owned scheduler wakes after five seconds.
                -- Leave one regular opportunity for eligible sale/progression.
                local finishing=result and result.tail124 and writes==0 and not turn.finishing124
                turn.finishing124=finishing or nil
                local gap=not finishing and callback('physical_turn107',mod)==true and 8 or 3
                turn.due=Application.time_since_launch()+(result and result.blocked and 15 or gap)
                if result and result.action_due108 and not result.blocked and writes==0 then
                    turn.due=math.max(turn.due,result.action_due108)
                end
            end
        end
        return {reason='OWNED104_POINTS_TURN',progress=writes>0,writes=writes,points_result104=result}
    end,function()
        if owns() then turn.token107=nil;turn.due=Application.time_since_launch()+15 end
        return {reason='OWNED104_POINTS_TURN',progress=false}
    end)
end

function Lifecycle.pair_intent119(mod,owner,id,k)
    local intents=mod:get('_betterinventory_migration32')
    if intents==nil then return nil end
    if type(intents)~='table' or not Lifecycle.cleanup_safety28.setting_persisted89(mod,'_betterinventory_migration32',intents) then return false end
    local intent
    for old,p in pairs(intents) do
        if type(p)~='table' then return false end
        if old==id then
            if not Lifecycle.plain_pair119(p,owner,id,k) or p.save_account38~=Lifecycle.mark_account36() then return false end
            intent=p
        elseif old==k or p.new==id or p.new==k or p.owner==owner then return false end
    end
    return intent
end
function Lifecycle.plain_pair119(p,owner,id,k)
    return p and p.old==id and p.new==k and p.owner==owner and p.canonical43==true and not p.active
        and not p.prepare and not p.favorite and not p.customization64 and not p.reservation and not p.progression61
        and not p.preparation61 and not p.extraction61 and not p.menu_equip_pending56
        and type(p.presets)=='table' and not next(p.presets) and type(p.vault)=='table' and not next(p.vault)
end
-- Only a free, currently useful, non-canonical surplus selected by the
-- account-wide first wave can use this route. Only the exact empty-reference
-- migration journal is eligible. No store, paid preparation or Mk change.
function Lifecycle.select_free119(mod,store,state,tracks,plan,Global,owner)
    local proof=state.proof119
    if not proof or proof~=plan.proof119 or #plan.claims>0 or #plan.candidates==0
        or #plan.deferred>0 or not state.scan_complete60 then return nil,'WAVE_NOT_READY119' end
    local crafting=Managers.data_service.crafting
    local backend=Managers.backend.interfaces.crafting
    local Economy=Lifecycle.economy_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/mastery_economy123')
    local rules=crafting and Economy.rules(crafting:get_sacrifice_mastery_costs(),Items.get_expertise_multiplier())
    local costs=backend and backend:crafting_costs()
    if not rules or not costs or not costs.weapon then return nil,'QUOTE_UNKNOWN119' end
    local marks=Lifecycle.qualified_marks61(mod,store,plan,state,tracks)
    if not marks or marks._coverage_unknown69 then return nil,'MARK_COVERAGE_UNKNOWN119' end
    local function quote(e,k,row,r,xp)
        return Lifecycle.minimum_quote61(mod,e,row,r,xp,costs.weapon,k)
    end
    local reserve=Reserve124.floor(plan.target=='MASTERY_LEVEL_20' and 'RESERVE_STANDARD' or 'RESERVE_MASTERY_POWER_CAP')
    local e,tier,why,q=Global.owned_priority60(plan,state,rules,Economy.estimate_xp,quote,Economy,nil,reserve,marks)
    local keeper=q and q.keeper61
    if not e or tier~=1 or not keeper then return nil,why or 'NO_FREE_SURPLUS119' end
    for _,amount in pairs(q.cost) do if amount~=0 then return nil,'PREPARATION_REQUIRED119' end end
    local id,k,pattern=e.gear_id,keeper.gear_id,e.item.parent_pattern
    local migration=Lifecycle.pair_intent119(mod,owner,id,k)
    if migration==false then return nil,'MIGRATION_SCOPE119' end
    if e.character_id~=owner or keeper.character_id~=owner or e.shared119 or keeper.shared119 or e.template~=keeper.template
        or not state.canonical_ids60[k] or state.canonical_ids60[id] or keeper.power<300 or keeper.power<e.power
        or keeper.rarity<e.rarity or not keeper.strict_godroll or e.equipped or e.favorite or e.locked
        or e.donor or e.projected_godroll or e.pending_replacement or keeper.pending_replacement
        or e.linked_reserved72 or keeper.linked_reserved72 or e.rarity<rules.min_rarity
        or not Lifecycle.direct_sale_scope101(mod,owner,proof.rows,k,id,pattern,migration)
        or Lifecycle.cleanup_safety28.protected_reason(mod,owner,id,proof.rows[id],false,migration)
        or Lifecycle.cleanup_safety28.progression_role71(state.progression_links61,owner,id)~='UNBOUND'
        then return nil,'PROTECTED_PAIR119' end
    -- Do not retire a valuable donor if it could still fill an unlocked
    -- missing target. Native unlock enumeration must be complete.
    for mk in pairs(state.mark_catalog72[pattern]) do
        local found=false
        for _,v in ipairs(state.all) do
            if v.character_id==owner and v.template==mk and v.item.parent_pattern==pattern and state.canonical_ids60[v.gear_id] then
                found=true;break
            end
        end
        if not found then return nil,'UNFILLED_MARK119' end
    end
    for _,r in ipairs(plan.candidates) do
        if r.pattern==pattern and r.missing_xp>0 then
            return {id=id,keeper=k,pattern=pattern,template=e.template,wave=plan.current_stage,
                xp=r.current_xp,cap=r.current_cap,missing=r.missing_xp,expected=q.expected_xp,level=r.claimed_level,
                power=e.power,rarity=e.rarity,keeper_power=keeper.power,canonical=table.clone(state.canonical_ids60)}
        end
    end
    return nil,'USEFUL_XP_UNKNOWN119'
end

function Lifecycle.composite119(mod,token,store,work,tracks,owner,current,begin)
    local epoch,roster,result=work.epoch109,work.roster119,work.snapshot
    local function valid() return current() and mod.physical_live110(epoch) end
    local function hold(why) return {reason=why or 'COMPOSITE_UNAVAILABLE119'} end
    local Global=Lifecycle.global_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146')
    return mod.background_process75('owned',valid,function(tick)
        local proof,why=store.weapon_wave124(mod,epoch,roster,result.gear,tick)
        local graphs={}
        local function append(g)
            if not g or g.hold then return end
            g.owner=owner
            local state=Lifecycle.weapon107.mastery_snapshot(store,result,build_inventory,pending_weapon_targets,mod,g)
            if state then graphs[#graphs+1]={state=state,proof=g} end
        end
        append(proof)
        -- The complete frontier can be held by a different weapon family.
        -- Enumerate only actual local duplicate families with native XP need.
        -- Each graph keeps its own unresolved/confirmed vertices and references;
        -- a partial graph is never used for paid power or migration of refs.
        local families={}
        for _,entries in pairs(work.inventory.by_family or {}) do
            local counts={}
            for _,e in ipairs(entries) do
                tick()
                if e.parent_pattern and e.weapon_template then
                    local k=e.weapon_template
                    counts[k]=(counts[k] or 0)+1
                    if counts[k]>1 then families[e.parent_pattern]=true end
                end
            end
        end
        local order={};for pattern in pairs(families) do order[#order+1]=pattern end;table.sort(order)
        local visited=0
        for _,pattern in ipairs(order) do
            local row=Global.analyze(tracks and tracks[pattern],'MASTERY_LEVEL_20')
            if row and row.status=='NEEDS_XP' then
                visited=visited+1
                append(store.graph119(mod,epoch,roster,result.gear,tick,pattern))
                if visited>=12 then break end
            end
        end
        return {graphs=graphs,hold=why or proof and proof.hold}
    end,Lifecycle.menu56~=nil):next(function(result_graphs)
        if not valid() or not result_graphs or #result_graphs.graphs==0 then return hold(result_graphs and result_graphs.hold) end
        local required={}
        for _,graph in ipairs(result_graphs.graphs) do
            for pattern in pairs(Global.required_families96(graph.state)) do required[pattern]=true end
        end
        return mod.progression_requalify_tracks96(tracks,required):next(function(fresh)
            if not valid() or not mod.progression_mastery_current101(fresh) then return hold('STALE_TRACKS119') end
            local last
            for _,graph in ipairs(result_graphs.graphs) do
                local state,proof=graph.state,graph.proof
                local plan,reason=Global.plan(fresh,nil,nil,state,owner)
                local choice,why
                if plan then choice,why=Lifecycle.select_free119(mod,store,state,fresh,plan,Global,owner) end
                last=why or reason or last
                if choice then
                    proof.selection=choice
                    local ok,reason119=mod.reserve_xp119(proof,epoch,roster)
                    if not valid() then return hold(reason119) end
                    if ok then
                    if not begin('GLOBAL_OWNED_XP119') then return hold('OWNER_RETIRED119') end
                    return Lifecycle.migrate_ordinary32(mod,token,store,false,{snapshot=result,proof119=proof,
                        progression61={gear_id=choice.id}}):next(function(r)
                        if r and r.reason=='MASTERY' and not r.interrupted then
                            return {reason='COMPOSITE_XP_SETTLED119',progress=true,mastery=1}
                        end
                        return hold(r and r.reason)
                    end)
                    end
                    last=reason119 or last
                end
            end
            return hold(last)
        end)
    end):catch(function(err)
        log_diagnostic(mod,'COMPOSITE119 hold='..tostring(type(err)=='table' and err.description or err))
        return hold('COMPOSITE_XP_HELD119')
    end)
end

function Lifecycle.cleanup_owned55(mod,token,curio_store,stage86,points_only124)
    local planning57={mode109=callback('plan109',mod)}
    planning57.scoped109=planning57.mode109=='SCOPED'
    planning57.qualified_scope112=planning57.mode109=='SCOPED' or planning57.mode109=='CLEAR'
    local menu88=Lifecycle.menu56
    local owner=menu88 and menu88.owner or current_character_id()
    local function optional_read88(p,kind)
        return menu88 and menu88.read88(p,kind) or p
    end
    local function blocker63(read_only,points_only)
        if owner==nil then return 'OWNED55_OWNER_UNKNOWN63' end
        if read_only and menu88 then
            if not menu88.read_current102() or callback('context_is_current',mod,token)~=true then
                return 'OWNED55_OWNER_CONTEXT_CHANGED63'
            end
        elseif owner~=current_character_id() or not context_is_current(mod,token) then return 'OWNED55_OWNER_CONTEXT_CHANGED63' end
        if mod:get('automatic_curio_godroll_enabled')~=true
            or (points_only and mod:get('h40_auto_craft117_enabled')~=true)
            or (not points_only and (mod:get('automatic_curio_godroll_cleanup_weaker_copies')~=true
                or mod:get('automatic_non_godroll_migration32')~=true)) then return 'OWNED55_SETTING_DISABLED63' end
        local pending=callback('account_mutation_pending')
        if pending~=false then return pending==true and 'OWNED55_ACCOUNT_MUTATION_PENDING63' or 'OWNED55_ACCOUNT_GUARD_UNKNOWN63' end
        local journal,known=Lifecycle.cleanup_safety28.journal_status42(mod)
        if not known or type(journal)~='table' then return 'OWNED55_PURCHASE_JOURNAL_UNKNOWN63' end
        -- A points-only lane is read admission, not physical mutation
        -- permission. Every actual allocation uses blessing_write106.
        if points_only then
            if callback('points_read106',mod)~=true then return 'OWNED55_POINTS_READ_HELD106' end
            return nil
        end
        if not planning57.mode109 or callback('plan109',mod)~=planning57.mode109 then
            return 'OWNED_RESOURCE_AUTHORITY_CHANGED109'
        end
    end
    local scoped_gear64
    local function current()
        return blocker63()==nil and (not CurioT436.outstanding(mod,owner) or scoped_gear64~=nil and CurioT436.weapon_scope64(mod,owner,scoped_gear64)==true)
    end
    local points_due=Lifecycle.points_due104(mod)
    local fair_turn113=Lifecycle.point_turn104(mod)
    points_only124=points_only124 or menu88 and menu88.points_only124
    if points_only124 and not points_due then return Promise.resolved({reason='POINTS_NOT_DUE124'}) end
    local physical_due113=not points_only124 and fair_turn113 and fair_turn113.physical_due113==true and blocker63(nil,false)==nil
        and (not points_due or not fair_turn113.probe_attempt124 and not fair_turn113.finishing124)
    if physical_due113 then points_due=false end
    local initial=blocker63(nil,points_due)
    if initial then
        if points_due and fair_turn113 then fair_turn113.due=Application.time_since_launch()+15 end
        return Promise.resolved({reason=initial})
    end
    local function begin_local100(kind,points_only)
        if blocker63(nil,points_only) then return false end
        if menu88 and not menu88.begin_mutation88(kind) then return false end
        if not menu88 and stage86 then stage86(false) end
        planning57.local_write100=true
        return true
    end
    local function exact_mastery64(selected_only,terminal_only91)
        return Lifecycle.run_mastery_route64(mod,token,curio_store,owner,current,selected_only,terminal_only91):next(function(r)
            if type(r)~='table' then return {reason='MASTERY_ROUTE_RESULT_UNKNOWN64'} end
            if not selected_only and (r.reason=='power_or_native_wave_obligations_deferred60' or r.partial_power_admission67==true) and current() then
                return Lifecycle.auto_empower_weapons107(mod,token,curio_store,false,function()return current()end,true,true,begin_local100):next(function(power)
                    return {reason=power and (power.stop_reason or power.stop_code) or 'OWNED_WAVE_RESULT_UNKNOWN65',
                        progress=(tonumber(power and power.steps) or 0)>0,mastery_route64=r,weapon=power}
                end)
            end
            return {reason=r.reason or 'MASTERY_ROUTE_RETURNED64',global_progress=r.global_progress or 0,
                progress=(tonumber(r.global_progress) or 0)>0,mastery_route64=r}
        end)
    end
    if not points_due and not menu88 and stage86 and not blocker63() and Lifecycle.h40_117.terminal_pending91(mod,owner) then
        -- Terminal ACK readback has its own bounded consumers. Shop handoff
        -- must not retire an already acknowledged extraction settlement.
        stage86(false)
        return exact_mastery64(true,true)
    end
    if points_due then
        local turn=Lifecycle.point_turn104(mod)
        if not turn then return Promise.resolved({reason='OWNED104_POINTS_TURN'}) end
        turn.physical_due113=true;turn.probe_attempt124=nil
        if stage86 then stage86(true) end
        return Lifecycle.free_points104(mod,token,owner,menu88,begin_local100,turn)
    end
    if physical_due113 then
        fair_turn113.finishing124=nil
        fair_turn113.probe_attempt124=true
        callback('physical_probe113',token)
    end
    local function paid_keeper_turn()
        if not current() or mod:get('automatic_curio_godroll_auto_empower')~=true then return Promise.resolved(nil) end
        return Lifecycle.auto_empower_weapons107(mod,token,curio_store,false,current,true,true,begin_local100):next(function(power)
            local steps=tonumber(power and power.steps) or 0
            return {reason=power and (power.stop_reason or power.stop_code) or 'OWNED_KEEPER_POWER_UNAVAILABLE',
                progress=steps>0,weapon=power}
        end)
    end
    local function owned_mark_turn(tracks)
        local inventory=planning57.inventory
        if not current() or not planning57.qualified_scope112 or not inventory or not planning57.snapshot then return Promise.resolved(nil) end
        local protected,refs,favs=protection_sets(curio_store,inventory,owner)
        if not protected then return Promise.resolved(nil) end
        local families,marks={},{}
        for family,entries in pairs(inventory.by_family or {}) do
            if #entries>1 then
                local pattern=entries[1].parent_pattern
                local native=pattern and Lifecycle.qualified_native_marks(tracks and tracks[pattern],pattern)
                if native and next(native) then
                    local plan,_,_,steps=Lifecycle.plan_owned_family52(curio_store,inventory,family,native,refs,favs,mod,owner)
                    if plan and steps and steps[1] then
                        families[family]=true;marks[pattern]={unlocked=native,all=native}
                    end
                end
            end
        end
        if not next(families) then return Promise.resolved(nil) end
        return Lifecycle.reconcile_owned_marks(mod,token,curio_store,{snapshot=planning57.snapshot,inventory=inventory,
            offer_families102=families,mark_catalog=marks,owned_begin134=begin_local100}):next(function(changed)
            if (tonumber(changed) or 0)>0 then return {reason='OWNED_MK_REASSIGNED',progress=true} end
            if planning57.local_write100 or not current() then return {reason='OWNED_MK_WRITE_UNSETTLED'} end
        end)
    end
    local function settle_earned63(snapshot,probe_sale102,probe_done113)
        if physical_due113 and not probe_done113 then
            return probe_sale102():next(function(result)
                -- Acquiring a lease is not a completed probe. Keep the debt
                -- through optional preemption. A failed prerequisite allows
                -- another points turn without discarding the physical turn.
                if Lifecycle.point_turn104(mod)==fair_turn113 and (planning57.local_write100
                    or planning57.sale_probed100 and current()) then
                    fair_turn113.physical_due113=false
                end
                if result and (result.progress or planning57.local_write100) then return result end
                if blocker63(true) then return result or {reason=blocker63(true)} end
                return settle_earned63(snapshot,function() return Promise.resolved(result) end,true)
            end)
        end
        local services=Managers and Managers.data_service or {}
        if not services.mastery or type(services.mastery.get_all_masteries)~='function' then return probe_sale102() end
        local paid=mod:get('h40_auto_craft117_enabled')==true
        local power_enabled=mod:get('automatic_curio_godroll_auto_empower')==true
        if not paid and not power_enabled and mod:get('automatic_earned_mastery99')==false then return probe_sale102() end
        local recovery=Lifecycle.next_owner61(mod,Lifecycle.menu56~=nil)
        if paid and recovery and recovery.tier==4 and recovery.recovery64 and not Lifecycle.menu56
            and recovery.owner==owner then
            if stage86 then stage86(false) end
            return exact_mastery64(true)
        end
        return optional_read88(mod.progression_mastery_tracks68(),'earned_discovery'):next(function(tracks)
            local hold=blocker63(true)
            if hold then return {reason=hold} end
            planning57.tracks102=tracks
            -- Both contexts hand off to the existing independently scoped claim owner.
            if callback('offer_earned88',services.mastery,tracks)==true then
                return {reason=menu88 and 'MENU56_EARNED_HANDOFF88' or 'OWNED100_EARNED_HANDOFF'}
            end
            return probe_sale102():next(function(sale_result)
            if sale_result then return sale_result end
            return owned_mark_turn(tracks):next(function(mark_result)
            if mark_result then return mark_result end
            if not paid then return paid_keeper_turn() end
            -- The independent reward/ordinary surplus work above has no
            -- global qualification requirement. Only enter the legacy paid
            -- joint planning path when its own broader scope is available.
            if not current() then return {reason=blocker63() or 'OWNED55_CONTEXT_CHANGED'} end
            if planning57.qualified_scope112 and (planning57.scoped109 or planning57.shared_scope112) then
                -- Free XP and paid keeper work share the existing owner.
                -- A held component is not a terminal result for the other.
                local free=planning57.roster119 and Lifecycle.composite119(mod,token,curio_store,planning57,tracks,owner,current,begin_local100)
                    or Promise.resolved(nil)
                return free:next(function(r)
                    if r and r.progress or planning57.local_write100 or not current() then return r end
                    return paid_keeper_turn():next(function(power)
                        if power and power.progress or planning57.local_write100 or not current() then return power or r end
                        planning57.wave_hold102=power and power.reason or r and r.reason or "NO_CURRENT_KEEPER_STEP"
                        return nil
                    end)
                end)
            end
            local global_read=Lifecycle.menu56 and Lifecycle.menu56.global_snapshot66() or Promise.resolved(snapshot)
            return global_read:catch(function()return nil end):next(function(account_snapshot)
            if not current() then return {reason=blocker63()} end
            local state=Lifecycle.weapon107.mastery_snapshot(curio_store,account_snapshot,build_inventory,pending_weapon_targets,mod)
            local Global=Lifecycle.global_rules74 or mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146');Lifecycle.global_rules74=Global
            local required_read96=#Global.earned_claims66(tracks)>0 and Promise.resolved(tracks)
                or optional_read88(mod.progression_requalify_tracks96(tracks,Global.required_families96(state)),'required_tracks96')
            return required_read96:next(function(tracks)
            if not current() then return {reason=blocker63()} end
            planning57.tracks102=tracks
            if callback('offer_earned88',services.mastery,tracks)==true then
                return {reason=menu88 and 'MENU56_EARNED_HANDOFF88' or 'OWNED100_EARNED_HANDOFF'}
            end
            local plan,why=Global.plan(tracks,nil,nil,state,owner,nil,type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil)
            if not plan then
                log_info(mod,'PROGRESSION66 ACTIVE_WAVE=UNKNOWN REMAINING_BLOCKER='..tostring(why)..' COVERAGE='..Global.coverage_summary66(state))
                -- An unqualified global frontier does not grant another writer.
                -- The independent claim port has already received all strict observations.
                planning57.wave_hold102=why or 'GLOBAL_SCAN_COVERAGE_INCOMPLETE'
                return paid_keeper_turn():next(function(power)
                    if power and (power.progress or planning57.local_write100) then return power end
                end)
            end
            local row=plan.claims[1] or plan.candidates[1] or plan.deferred[1]
            log_info(mod,'PROGRESSION63 ACTIVE_WAVE='..tostring(plan.current_stage)..' MASTERY_FAMILY='..tostring(row and row.pattern or 'NONE')
                ..' CURRENT_CAP='..tostring(row and row.current_cap or 'UNKNOWN')..' REMAINING_USEFUL_XP='..tostring(row and row.missing_xp or 'UNKNOWN')
                ..' ACQUISITION_PRIORITY='..(#plan.claims>0 and 'CLAIM_EARNED' or 'OWNED_RECONCILIATION')..' GLOBAL_SCAN_COVERAGE='..tostring(plan.coverage)
                ..' REMAINING_BLOCKER='..tostring(row and row.reason or 'NO_CURRENT_XP_ACTION'))
            if #plan.claims==0 then
                local hint=Lifecycle.next_owner61(mod,Lifecycle.menu56~=nil)
                if hint and hint.tier==4 and not Lifecycle.menu56 then
                    if hint.owner~=owner then return {reason='EXACT_FODDER_OWNER_CONTEXT_REQUIRED64'} end
                    if stage86 then stage86(false) end
                    return exact_mastery64(true)
                end
                if hint and hint.rank==3 and hint.tier==3 and hint.owner==owner then
                    if stage86 then stage86(false) end
                    return Lifecycle.resume_selected_replacement63(mod,token,curio_store,{plan=plan,state=state,tracks=tracks,global=Global},hint)
                end
                return paid_keeper_turn():next(function(power)
                    if power and (power.progress or planning57.local_write100) then return power end
                end)
            end
            -- A known pending earned reward remains a prerequisite of paid work.
            -- Respect opt-out/cooldown and never dispatch a competing claim here.
            return {reason=menu88 and 'MENU56_EARNED_DEFERRED88' or 'OWNED100_EARNED_DEFERRED'}
            end)
            end)
            end)
            end)
        end,function()
            return probe_sale102()
        end)
    end
    -- One fresh snapshot for all read-only planning; do not retain it beyond
    -- this cycle, or let it substitute for the final native readbacks.
    if planning57.qualified_scope112 then
        local gear=Managers and Managers.data_service and Managers.data_service.gear
        if not gear or gear._backend_gear_promise or not pcall(gear.invalidate_gear_cache,gear) then
            return Promise.resolved({reason='FRESH_GEAR_REQUIRED109'})
        end
        planning57.epoch109=mod.physical_epoch109()
        if not planning57.epoch109 then return Promise.resolved({reason='EPOCH_CONTEXT_UNAVAILABLE111'}) end
    elseif not Lifecycle.menu56 then invalidate_gear_cache() end
    if stage86 then stage86(true) end
    local snapshot109
    if planning57.qualified_scope112 and menu88 then
        snapshot109=menu88.refresh_profile():next(function() return menu88.global_snapshot66() end)
    else snapshot109=fetch_all_profiles() end
    if planning57.qualified_scope112 then
        snapshot109=snapshot109:next(function(result)
            return mod.physical_roster_read111(planning57.epoch109,result,function(p)return optional_read88(p,'native_character_roster111')end)
        end)
    end
    return snapshot109:next(function(result)
        local blocked=blocker63(true)
        if not blocked and planning57.qualified_scope112 then
            local roster,why=mod.physical_roster109(planning57.epoch109,result)
            if not roster then blocked=why or 'OWNED_ROSTER_UNKNOWN111'
            else
                local sealed=mod.physical_seal111(planning57.epoch109)
                local bound,reason=mod.bind_disposal109(sealed,owner,roster)
                if not bound then blocked=reason or 'OWNED_LEASE_UNKNOWN111'
                else
                    planning57.epoch109=sealed
                    local index=mod.physical_index112(sealed,roster,result.gear)
                    if not index or index.invalid then blocked=index and index.invalid or 'OWNED_PHYSICAL_INDEX_UNKNOWN112'
                    else
                        planning57.roster119=roster
                        planning57.shared_scope112=index.shared_economic112==true or index.unqualified112==true
                    end
                end
            end
        end
        if blocked then
            -- Native earned-track claims do not require a physical roster.
            -- Retain the actual owner/guard and never fall into a physical route.
            if planning57.qualified_scope112 and not blocker63(true) then
                return settle_earned63(result,function() return Promise.resolved({reason=blocked}) end)
                    :next(function(terminal) planning57.claim_result63=terminal;return false end)
            end
            planning57.claim_result63={reason=blocked};return false
        end
        -- Snapshot construction and receipt observations are revocable in both
        -- contexts. The actual persistence callback changes the stage, not the read.
        local inventory=build_inventory(curio_store,result,owner)
        if not inventory.profile or type(result.gear)~='table' then return rejected('OWNED57_SNAPSHOT_UNVERIFIED') end
        planning57.snapshot,planning57.inventory=result,inventory
        local profiles={}
        for _,p in ipairs(result.profiles or {}) do if p.character_id then profiles[tostring(p.character_id)]=p end end
        if menu88 and not menu88.valid() then
            return settle_earned63(result,function() return Promise.resolved({reason='OWNED55_OWNER_CONTEXT_CHANGED63'}) end)
                :next(function(terminal) planning57.claim_result63=terminal;return false end)
        end
        local ok,recovered=CurioT436.reconcile_snapshot62(mod,profiles,result.gear,begin_local100)
        if not ok then
            planning57.scoped109=true -- physical scope is held; allow only independent earned work
            return settle_earned63(result,function() return Promise.resolved({reason='OWNED55_HISTORICAL_CURIO_JOURNAL_UNKNOWN64'}) end)
                :next(function(terminal) planning57.claim_result63=terminal;return false end)
        end
        if (tonumber(recovered) or 0)>0 then
            planning57.claim_result63={reason='CURIO_LOCAL_RECEIPT_SETTLED100',progress=true};return false
        end
        -- A known, unresolved same-owner Curio intent fences Curio mutations.
        -- It does not prevent independent weapon-only routes with exact scope.
        local scoped=CurioT436.weapon_scope64(mod,owner,result.gear)
        if scoped~=true then
            planning57.scoped109=true -- physical scope is held; allow only independent earned work
            return settle_earned63(result,function() return Promise.resolved({reason='OWNED55_HISTORICAL_CURIO_SCOPE_UNKNOWN64'}) end)
                :next(function(terminal) planning57.claim_result63=terminal;return false end)
        end
        planning57.weapon_only64=CurioT436.outstanding(mod,owner)==true
        scoped_gear64=result.gear
        -- Reconcile only an already acknowledged direct sale against this
        -- fresh exact native snapshot. No deletion request is replayed.
        return Lifecycle.cleanup_safety28.reconcile_direct_sale97(mod,owner,result.gear,menu88,begin_local100,current):next(function(sale)
        if sale==true then
            planning57.claim_result63={reason='DIRECT_SALE_TERMINAL_RECOVERED97',progress=true}
            return false
        elseif planning57.local_write100 then
            planning57.claim_result63={reason='DIRECT_SALE_TERMINAL_UNSETTLED100'};return false
        end
        local function weapon_sale103()
            if not current() or not (inventory.physical_complete100==true or planning57.qualified_scope112) then
                return Promise.resolved(nil)
            end
            -- The selected donor/keeper is checked by cleanup_surplus and
            -- again at native entry. A generic sale decision cannot decide XP.
            planning57.sale_probed100=true
            local useful109=planning57.qualified_scope112 and current or nil
            return cleanup_surplus(mod,token,curio_store,useful109,current,result,begin_local100):next(function(sale)
                if sale and sale.xp109 then
                    return {reason=sale.mastery>0 and 'OWNED_XP_CONFIRMED109' or 'OWNED_XP_DEFERRED109',
                        progress=sale.mastery>0,mastery=sale.mastery}
                end
                if sale and sale.attempted100 then
                    return {reason=sale.sold>0 and 'OWNED100_COMPLETE_MASTERY_SALE' or 'OWNED100_SALE_UNSETTLED',
                        progress=sale.sold>0,sold=sale.sold}
                end
            end)
        end
        local function probe_sale102()
            if not current() or planning57.weapon_only64 then return weapon_sale103() end
            local turn=Lifecycle.point_turn104(mod)
            local next_turn=turn and turn.cleanup[owner]
            local function weapon_turn()
                return weapon_sale103():next(function(sale)
                    if sale and sale.progress and turn then
                        turn.cleanup[owner]=(planning57.scoped109 or planning57.shared_scope112) and 'curio' or 'progression'
                    end
                    return sale
                end)
            end
            if next_turn=='progression' and (planning57.scoped109 or planning57.shared_scope112) then
                -- Revisit the other independent component before attempting
                -- another coupled progression plan. Do not skip Curio work.
                turn.cleanup[owner]=nil
                next_turn=nil
            end
            if next_turn=='progression' then
                turn.cleanup[owner]=nil
                -- This is a new snapshot, not continuation after a deletion.
                -- Give qualified global/owned progression an independent turn.
                return Promise.resolved(nil)
            end
            local function curio_turn()
                return cleanup_curio_progression(mod,token,curio_store,result,begin_local100):next(function(sale)
                    if sale and sale.attempted then
                        if sale.sold>0 and turn then turn.cleanup[owner]='weapon' end
                        return {reason=sale.sold>0 and 'OWNED103_CURIO_SALE' or 'OWNED103_CURIO_SALE_UNSETTLED',
                            progress=sale.sold>0,sold=sale.sold}
                    end
                end)
            end
            if next_turn=='weapon' then
                turn.cleanup[owner]='progression'
                return weapon_turn():next(function(sale)
                    -- No candidate on the first component is not a mutation.
                    -- Give the other independent component this same owner.
                    if sale or planning57.local_write100 or not current() then return sale end
                    return curio_turn()
                end)
            end
            return curio_turn():next(function(sale)
                if sale or planning57.local_write100 or not current() then return sale end
                return weapon_turn()
            end)
        end
        return settle_earned63(result,probe_sale102):next(function(claim_result)
            if claim_result then planning57.claim_result63=claim_result;return false end
            if not current() then return false end
            if planning57.wave_hold102 and not Lifecycle.next_owner61(mod,menu88~=nil) then
                -- With no paid frontier, prepare only families that could
                -- supply an independent Mk donor or same-Mk replacement.
                local families={}
                for family,entries in pairs(inventory.by_family) do
                    local known=0
                    for _,entry in ipairs(entries) do
                        if entry.verdict and entry.power_verified98 then known=known+1 end
                    end
                    if known>1 then families[family]=true end
                end
                planning57.quote_families102=families
                if not next(families) then
                    local recover=false
                    for _,key in ipairs({'_betterinventory_migration32','_betterinventory_mk36_intents','_betterinventory_cleanup_receipts_next28'}) do
                        local rows=mod:get(key)
                        if rows~=nil and (type(rows)~='table' or next(rows)~=nil) then recover=true;break end
                    end
                    if not recover then
                        local safety=Lifecycle.cleanup_safety28
                        local prospects,known=safety.prospective_plans41(mod)
                        local terminal=callback('progression_pending_terminal94',mod,owner)
                        recover=known~=true or next(prospects)~=nil or type(terminal)~='table' or #terminal>0
                            or next(safety.migration_attempts94(mod))~=nil
                    end
                    local curio_work=false
                    if not recover and not planning57.weapon_only64 then
                        local curio=build_curio_inventory(curio_store,result,owner)
                        for _,entries in pairs(curio.by_primary) do
                            local keeper,ordinary=false,false
                            for _,entry in ipairs(entries) do
                                keeper=keeper or entry.is_godroll==true
                                ordinary=ordinary or entry.is_godroll==false and entry.perks_readable==true and not entry.locked
                            end
                            if keeper and ordinary then curio_work=true;break end
                        end
                    end
                    if not recover and not curio_work then
                        planning57.claim_result63={reason=planning57.wave_hold102}
                        return false
                    end
                end
            end
            return optional_read88(Lifecycle.prepare_owned_quotes55(mod,token,curio_store,inventory,planning57),'material_quotes')
        end)
        end)
    end):next(function(prepared)
        if planning57.claim_result63 then return planning57.claim_result63 end
        if not current() then return {reason=blocker63() or 'OWNED55_CONTEXT_CHANGED'} end
        if stage86 then stage86(menu88 and 'qualification89' or false) end
        -- Partial discovery is not authorization to guess. The existing
        -- per-family canonical and donor guards admit only proved candidates.
        log_info(mod,'OWNED55 catalogue_complete='..tostring(prepared==true)..' store_gate=INDEPENDENT')
        local service=Managers and Managers.data_service and Managers.data_service.mastery
        local next61=Lifecycle.next_owner61(mod,Lifecycle.menu56~=nil)
        if next61 and next61.tier~=4 and next61.owner==owner and next61.gear_id and next61.rank<=2 then planning57.progression61={gear_id=next61.gear_id} end
        local conversion
        if planning57.progression61 then
            -- Reconcile the existing exact purchase receipt's projected Mk
            -- before admitting the old gear's migration. Refresh after this read/write lane.
            conversion=Lifecycle.reconcile_receipt_marks36(mod,token,curio_store,{}):next(function(changed)
                planning57.switch_attempted=true
                return changed==true and 1 or 0
            end)
        else
            conversion=service and type(service.get_all_masteries)=='function'
                and Lifecycle.reconcile_owned_marks(mod,token,curio_store,planning57) or Promise.resolved(0)
        end
        local changed_count56=0
        return conversion:next(function(changed)
            changed_count56=tonumber(changed) or 0
            if not current() then return {reason='OWNED55_CONTEXT_CHANGED'} end
            if (tonumber(changed) or 0)>0 or planning57.switch_attempted then
                -- An attempted Mk switch (including an uncertain response) changes the physical snapshot. It does
                -- not change target identities or the account's mastery XP.
                planning57.snapshot,planning57.inventory=nil,nil
                if not Lifecycle.menu56 then invalidate_gear_cache() end
                return fetch_all_profiles():next(function(result)
                    if not current() then return false end
                    local inventory=build_inventory(curio_store,result,owner)
                    if not inventory.profile or type(result.gear)~='table' then return rejected('OWNED57_SNAPSHOT_UNVERIFIED') end
                    planning57.snapshot,planning57.inventory=result,inventory
                    return optional_read88(Lifecycle.prepare_owned_quotes55(mod,token,curio_store,inventory,planning57),"mark_refresh_quotes")
                end):next(function(value) prepared=value;return {reason='OWNED55_MARKS_REFRESHED'} end)
            end
            return {reason='OWNED55_NO_SWITCH'}
        end):next(function()
            if not current() then return {reason='OWNED55_CONTEXT_CHANGED'} end
            -- Migration includes legacy crafting, local preset changes and
            -- extraction. It is not a disposable composite GET.
            if stage86 then stage86(false) end
            planning57.sale_scope98=planning57.inventory and planning57.inventory.complete80==true
                and changed_count56==0 and not planning57.switch_attempted and not planning57.progression61
            local migration=Lifecycle.migrate_ordinary32(mod,token,curio_store,false,planning57)
            planning57.snapshot,planning57.inventory,planning57.mark_catalog=nil,nil,nil
            return migration
        end):next(function(result)
            if result and not result.interrupted and result.reason=='NO_ACTIONABLE_WORK' and planning57.sale_scope98
                and not planning57.sale_probed100 and current() then
                -- All existing owner qualification and migration work is settled.
                -- Consider only independently qualified completed-Mastery ordinary
                -- surplus via the existing normal cleanup. No XP or paid route here.
                return cleanup_surplus(mod,token,curio_store,nil,current):next(function(sale)
                    if sale and sale.sold and sale.sold>0 then
                        return {reason='OWNED98_COMPLETE_MASTERY_SALE',progress=true,sold=sale.sold}
                    end
                    if sale and sale.attempted100 then return {reason='OWNED100_SALE_UNSETTLED'} end
                    if not current() then return {reason='OWNED55_CONTEXT_CHANGED'} end
                    if not planning57.wave_hold102
                        and mod:get('h40_auto_craft117_enabled')==true then return exact_mastery64(false) end
                    return result
                end)
            end
            if result and not result.interrupted and (result.reason=='NO_ACTIONABLE_WORK' or result.reason=='GLOBAL_WAVE_UNVERIFIED61'
                or result.reason=='ORDINARY_ROUTE_PREFLIGHT_PENDING97' or result.reason=='ORDINARY_ROUTE_PAIR_CHANGED97') and changed_count56==0
                and not planning57.wave_hold102 and not planning57.switch_attempted and current()
                and mod:get('h40_auto_craft117_enabled')==true then
                return exact_mastery64(false)
            end
            if result and result.reason=='NO_ACTIONABLE_WORK' and planning57.wave_hold102 then
                result.reason=planning57.wave_hold102
            elseif result and result.reason=='NO_ACTIONABLE_WORK' and prepared~=true then
                local stats=mod._bi_material_discovery53
                result.reason=type(stats)=='table' and (stats.remaining or 0)>0 and (stats.requested or 0)>0
                    and stats.unknown==0 and stats.failed==0 and 'OWNED57_CATALOG_BATCH_PENDING' or 'OWNED55_QUOTES_INCOMPLETE'
            end
            if type(result)=='table' then result.marks_changed56=changed_count56 end
            return result
        end)
    end):catch(function(err)
        local reason=type(err)=='table' and (err.description or err.message) or err
        log_info(mod,'OWNED55 stopped safely: '..tostring(reason))
        local lost=blocker63()=='OWNED55_OWNER_CONTEXT_CHANGED63'
            or reason=='MENU56_CONTEXT_CHANGED' or reason=='MENU56_READ_CONTEXT_CHANGED88'
        return {reason=lost and 'OWNED55_OWNER_CONTEXT_CHANGED63' or 'OWNED55_READ_FAILED'}
    end)
end

local function run_inventory_maintenance(mod, token, curio_store, expected_purchases, purchase_phase_complete, continue_authorized, allow_final_mastery, discovery_result48)
    local runtime31=Lifecycle.runtime_settings31(mod)
    if Lifecycle.runtime_settings_signature31~=runtime31 then
        log_info(mod,'SETTINGS31 '..runtime31)
        Lifecycle.runtime_settings_signature31=runtime31
    end
    -- Check the durable T4 intent BEFORE any other inventory mutation.
    -- A previous backend POST might still settle asynchronously: do not
    -- equip, replace, sacrifice or delete gear until authority is restored.
    if CurioT436.outstanding(mod, current_character_id()) then
        log_info(mod, "HOTFIX37 unresolved native Curio perk intent: reconcile before inventory mutations")
        return CurioT436.run(mod, token, curio_store, {
            Promise=Promise, current_character_id=current_character_id,
            context_is_current=context_is_current,
            refresh_curio_inventory=refresh_curio_inventory,
            trait_at=trait_at, replace_curio_perk=replace_curio_perk,
        }):next(function(result)
            return { destructive_cleanup_skipped=true,
                curio_t4_reconciliation_only=true,
                perk_write_unverified=result and result.uncertain == true }
        end)
    end
	pending_weapon_targets = {}
	for _, expected in ipairs(replacement_expected_entries(expected_purchases)) do
		if expected and not expected.progression_old61 and expected.replacement_target_gear_id then pending_weapon_targets[tostring(expected.replacement_target_gear_id)] = true end
	end
	local replacement_exceptions = {}
	local replacement_guard = { attempted = false, confirmed = false, abort_cleanup = false }
    local normal_146 = { weapon = nil, cleanup = nil }

	-- Global economic priority after all store purchases have completed:
	-- Curio preparation/replacement first, then weapon replacement/rotation, then
	-- weapon rarity/Empower, and only at the end destructive surplus cleanup.
	local discovery48=discovery_result48 and Promise.resolved(build_inventory(curio_store,discovery_result48,current_character_id()))
        or refresh_inventory(curio_store)
    return discovery48:next(function(inventory)
        if not context_is_current(mod,token) then return false end
        return Lifecycle.prepare_owned_quotes55(mod,token,curio_store,inventory)
    end):next(function()
        if not context_is_current(mod,token) then return {interrupted=true} end
        return Lifecycle.migrate_ordinary32(mod,token,curio_store)
    end):next(function(migration)
        if migration and migration.interrupted then replacement_guard.abort_cleanup=true;return false end
        if not context_is_current(mod,token) then replacement_guard.abort_cleanup=true; return false end
        -- Canonical migration32 above owns safe reference migration; legacy
        -- copy-based Curio replacement is no longer an automatic trait route.
        return false
    end):next(function()
		if replacement_guard.abort_cleanup then return false end
		return upgrade_equipped_curios28(mod, token, curio_store)
	end):next(function()
		if replacement_guard.abort_cleanup or not Lifecycle.curio_policy60.allow_automatic_traits59() then return false end
		return CurioPresetSync30({
            Promise=Promise, ProfileUtils=ProfileUtils, CURIO_SLOTS=CURIO_SLOTS, GODROLL_MAX_RARITY=GODROLL_MAX_RARITY,
            preset_slot_ids=preset_slot_ids, profile_presets_snapshot=profile_presets_snapshot,
            preset_id_of=preset_id_of, preset_slot_matches=preset_slot_matches,
            curio_better_than=curio_better_than, progressive_curio_equip_safe=progressive_curio_equip_safe,
            curio_preparation_needed28=curio_preparation_needed28, queue_profile_save=queue_profile_save,
            refresh_curio_inventory=refresh_curio_inventory, curio_trace27=curio_trace27,
            context_is_current=context_is_current, ensure_curio_rarity=ensure_curio_rarity,
            restore_curio_t4_perks=restore_curio_t4_perks, general_has_targets=general_has_targets,
            all_t4_targets=all_t4_targets, curio_exact_copy37=CurioT436.full_copy,
            curio_clone_candidate_guard37=Lifecycle.curio_clone_candidate_guard37,
            profile_slot_gear_id=profile_slot_gear_id,
            curio_preset_write_allowed31=Lifecycle.curio_preset_write_allowed31,
            equip_item=equip_item, verify_equipped=verify_equipped, refresh_after_mutation=refresh_after_mutation,
        }).sync(mod, token, curio_store, replacement_guard)
    end):next(function()
        if replacement_guard.abort_cleanup then return false end
        return CurioT436.finish_equipped(mod, token, curio_store, {
            Promise=Promise, current_character_id=current_character_id,
            context_is_current=context_is_current,
            refresh_curio_inventory=refresh_curio_inventory,
            trait_at=trait_at, replace_curio_perk=replace_curio_perk,
            preflight_curio_batch=Lifecycle.preflight_curio_copy37,
            resolve_equipped_template=Lifecycle.resolve_equipped_curio_template37,
            safe_equipped_clone_candidate=Lifecycle.equipped_curio_clone_guard37,
        }):next(function(result)
            if result and (result.uncertain or result.blocked) then
                replacement_guard.abort_cleanup=true
                log_info(mod, "HOTFIX37 Curio perk write unconfirmed: destructive cleanup suppressed")
            end
            return result
        end)
    end):next(function()
        if replacement_guard.abort_cleanup then return false end
        return cleanup_curio_progression(mod, token, curio_store)
    end):next(function()
        -- HOTFIX126: Curio maintenance has finished. Spend already-earned
        -- Mastery points before long weapon work, independently of the
        -- Auto-Empower toggle. Never mutate during a cleanup-only pass.
        if replacement_guard.abort_cleanup then
            log_diagnostic(mod,'SMARTMASTERY127 event=EARLY_STAGE_SKIP reason=curio_unconfirmed')
            return false
        end
        if not context_is_current(mod,token) then
            log_diagnostic(mod,'SMARTMASTERY127 event=EARLY_STAGE_SKIP reason=context_changed')
            return false
        end
        if mod:get('h40_auto_craft117_enabled')~=true then
            log_diagnostic(mod,'SMARTMASTERY127 event=EARLY_STAGE_SKIP reason=h40_setting_disabled')
            return false
        end
        -- HOTFIX127: the optional weapon-purchase checkpoint must NEVER gate
        -- free account-level Mastery points. Curio maintenance already ran;
        -- this lane cannot buy weapons, consecrate items or sacrifice gear.
        log_diagnostic(mod,'SMARTMASTERY127 event=EARLY_STAGE_START source=post_curio purchase_checkpoint='..tostring(purchase_phase_complete))
        return Lifecycle.h40_117.run(mod,token,{
                        mutation_guard63=callback('mutation_guard63'),
            fresh_snapshot=function()
                if not context_is_current(mod,token) then return Promise.resolved(nil) end
                return fetch_all_profiles():next(function(fresh)
                    if not context_is_current(mod,token) then return nil end
                    return Lifecycle.weapon107.mastery_snapshot(
                        curio_store,fresh,build_inventory,pending_weapon_targets,mod)
                end)
            end,
            get_mastery=get_mastery,current_character_id=current_character_id,
            context_is_current=context_is_current,combined_wallets=combined_wallets,
            call_method=call_method,refresh_after_mutation=refresh_after_mutation,
        },{points_only=true}):next(function(result)
            local status=result and result.interrupted and 'context_changed'
                or result and result.blocked and tostring(result.reason or 'blocked') or 'done'
            log_diagnostic(mod,string.format('SMARTMASTERY126 event=EARLY_STAGE writes=%d status=%s',
                tonumber(result and result.writes) or 0,status))
            return result
        end)
    end):next(function()
        if replacement_guard.abort_cleanup then return false end
        return Lifecycle.reconcile_receipt_marks36(mod,token,curio_store,expected_purchases):next(function()
            return reconcile_marks(mod, token, curio_store)
        end)
	end):next(function()
		if replacement_guard.abort_cleanup then return false end
		return process_smart_replacements(mod, token, curio_store, expected_purchases, replacement_exceptions, replacement_guard)
	end):next(function()
		if replacement_guard.abort_cleanup then return false end
		return process_inventory_pending_replacements(mod, token, curio_store, replacement_exceptions, replacement_guard)
	end):next(function()
		if replacement_guard.abort_cleanup then return false end
		return promote_owned_weapons28(mod,token,curio_store,replacement_guard)
	end):next(function()
		if replacement_guard.abort_cleanup then return false end
		return auto_equip_active_best_weapon(mod, token, curio_store, "slot_secondary", replacement_guard) -- ranged first
	end):next(function()
		if replacement_guard.abort_cleanup then return false end
		return auto_equip_active_best_weapon(mod, token, curio_store, "slot_primary", replacement_guard) -- then melee
	end):next(function()
		if replacement_guard.abort_cleanup then
			return { replacement_unconfirmed = true, destructive_cleanup_skipped = true }
		end
		return reconcile_marks(mod, token, curio_store):next(function()
			-- Retire exact duplicate strict GodRolls and redundant better_mark copies
			-- before spending any crafting resources on the remaining collection.
			return Lifecycle.migrate_ordinary32(mod,token,curio_store):next(function(result)
                if result and result.interrupted then replacement_guard.abort_cleanup=true end
                return result
            end)
		end):next(function()
			-- Avoid empowering redundant copies before consolidating the exact Mk.
			return consolidate_owned_duplicates28(mod,token,curio_store,replacement_guard)
		end):next(function()
			if replacement_guard.abort_cleanup then return false end
			-- Preserve HOTFIX106 behavior when Auto-Empower is disabled:
			-- equipped strict GodRoll Consecrate still runs, without Empower.
			-- With Auto-Empower enabled, weapon107 replaces both old weapon
			-- passes, processing every character/preset without touching Curios.
            if mod:get("automatic_curio_godroll_auto_empower") ~= true then
                return upgrade_equipped_godrolls(mod,token,curio_store,replacement_exceptions):next(function()
                    -- The legacy non-Empower lane is a complete single normal
                    -- pass. It cannot ever initiate paid Mastery inside itself.
                    normal_146.weapon={normal_batches_drained=true,stop_reason='legacy_normal_pass_settled'}
                    return normal_146.weapon
                end)
            end
            return Lifecycle.auto_empower_weapons107(mod,token,curio_store,purchase_phase_complete,continue_authorized):next(function(result)
                normal_146.weapon=result
                return result
            end)
        end):next(function()
            if replacement_guard.abort_cleanup then
                return {waiting=1,skipped=true,reason='replacement_unconfirmed'}
            end
            -- Cleanup also has a per-batch limit. Drain it serially before
            -- admitting paid Mastery; no premature 'finished' after 64 actions.
            local cleanup_batches=0
            local totals={mastery=0,sold=0,waiting=0}
            local function next_cleanup()
                cleanup_batches=cleanup_batches+1
                return cleanup_surplus(mod,token,curio_store):next(function(part)
                    if type(part)~='table' then return {skipped=true,reason='cleanup_result_unknown'} end
                    totals.mastery=totals.mastery+(tonumber(part.mastery) or 0)
                    totals.sold=totals.sold+(tonumber(part.sold) or 0)
                    totals.waiting=totals.waiting+(tonumber(part.waiting) or 0)
                    totals.cleanup_batches=cleanup_batches
                    if part.interrupted then totals.interrupted=true end
                    if part.batch_exhausted and not part.interrupted and (tonumber(part.mastery) or 0)+(tonumber(part.sold) or 0)>0
                        and (tonumber(part.waiting) or 0)==0 and context_is_current(mod,token) then
                        return next_cleanup()
                    end
                    totals.batch_exhausted=part.batch_exhausted
                    return totals
                end)
            end
            return next_cleanup()
        end):next(function(cleanup_result)
            local function owned_current()
                return (allow_final_mastery==true or mod:get("automatic_non_godroll_migration32")==true)
                    and context_is_current(mod,token)
                    and mod:get("h40_auto_craft117_enabled")==true
                    and mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true
                    and replacement_guard.abort_cleanup~=true
                    and callback("account_mutation_pending")==false
                    and not CurioT436.outstanding(mod,current_character_id())
                    and type(cleanup_result)=="table" and cleanup_result.skipped~=true
                    and cleanup_result.interrupted~=true and cleanup_result.batch_exhausted~=true
                    and (tonumber(cleanup_result.waiting) or 0)==0
            end
            if not owned_current() then return cleanup_result end
            return cleanup_surplus(mod,token,curio_store,owned_current):next(function(owned)
                normal_146.owned_mastery=owned
                if type(owned)=="table" then
                    cleanup_result.mastery=(tonumber(cleanup_result.mastery) or 0)+(tonumber(owned.mastery) or 0)
                    cleanup_result.waiting=(tonumber(cleanup_result.waiting) or 0)+(tonumber(owned.waiting) or 0)
                    if owned.batch_exhausted or owned.interrupted then cleanup_result.interrupted=true end
                else cleanup_result.waiting=(tonumber(cleanup_result.waiting) or 0)+1 end
                return cleanup_result
            end)
        end):next(function(cleanup_result)
            normal_146.cleanup=cleanup_result
            -- Mastery is a final EXPENDITURE phase, not a weapon batch epilogue.
            -- Free point allocation remains earlier in the normal phase.
            local char=tostring(current_character_id() or '')
            local function deferred(why)
                log_diagnostic(mod,'MASTERY_FINAL_PHASE_DEFERRED reason='..tostring(why))
                return {final_mastery_deferred=true,reason=why,normal=normal_146}
            end
            if allow_final_mastery~=true then return deferred('not_authorized_full_normal_cycle') end
            if mod:get('h40_auto_craft117_enabled')~=true then return deferred('mastery_setting_disabled') end
            if replacement_guard.abort_cleanup then return deferred('replacement_unconfirmed') end
            local account_guard_pending=callback('account_mutation_pending')
            if account_guard_pending~=false then return deferred('account_guard_pending_or_unavailable') end
            if CurioT436.outstanding(mod,char) then return deferred('curio_perk_intent_pending') end
            local weapon_state=normal_146.weapon
            local normal_drain=type(weapon_state)=='table' and weapon_state.failed~=true and weapon_state.interrupted~=true
                and (weapon_state.stop_code=='STOP_NO_ACTIONABLE_WORK' or weapon_state.stop_reason=='mastery_cap_or_mastery_data_unavailable'
                    or weapon_state.stop_code=='STOP_CURRENCY_RESERVE')
            local cleanup_ok=type(cleanup_result)=='table' and cleanup_result.skipped~=true
                and cleanup_result.batch_exhausted~=true
                and cleanup_result.interrupted~=true
                and (tonumber(cleanup_result.waiting) or 0)==0
            if char=='' then return deferred('character_unavailable') end
            if not normal_drain or not cleanup_ok then
                return deferred('normal_batches_or_cleanup_not_settled')
            end
            -- Wallet read is deliberately after every normal crafting/cleanup
            -- mutation; never reuse the earlier purchase/Empower wallet quote.
            return combined_wallets():next(function(wallet)
                local fresh=type(wallet)=='table' and tonumber(wallet.credits)~=nil
                    and tonumber(wallet.plasteel)~=nil and tonumber(wallet.diamantine)~=nil
                local allowed,reason=Lifecycle.mastery_final_barrier146({
                    context_current=context_is_current(mod,token),
                    purchase_complete=purchase_phase_complete==true,
                    progression_safe60=normal_drain,
                    normal_cleanup_settled=cleanup_ok,
                    replacement_unconfirmed=replacement_guard.abort_cleanup,
                    curio_pending=CurioT436.outstanding(mod,char),
                    account_guard_pending=callback('account_mutation_pending'),
                    wallet_fresh=fresh,
                    owner_current=tostring(current_character_id() or '')==char,
                })
                if not allowed then return deferred(reason) end
                log_diagnostic(mod,'MASTERY_FINAL_PHASE_START phase=FINAL_MASTERY policy=post_normal_wallet')
                local batches=0
                local function final_batch()
                    if not context_is_current(mod,token)
                       or tostring(current_character_id() or '')~=char
                       or callback('account_mutation_pending')~=false
                       or CurioT436.outstanding(mod,char) then
                        return Promise.resolved(deferred('normal_priority_or_native_intent_arrived'))
                    end
                    batches=batches+1
                    return Lifecycle.run_mastery_route64(mod,token,curio_store,char,function()
                        return context_is_current(mod,token)
                            and callback('account_mutation_pending')==false
                            and not CurioT436.outstanding(mod,char)
                    end,false):next(function(r)
                        log_diagnostic(mod,string.format('MASTERY_FINAL_BATCH index=%d writes=%d fodder=%d next_stage=%s reason=%s',
                            batches,tonumber(r and r.writes) or 0,tonumber(r and r.fodder) or 0,
                            tostring(r and r.next_stage),tostring(r and r.reason)))
                        if r and r.blocked~=true and r.more_work==true and (tonumber(r.writes) or 0)>0 and batches<16 then
                            return Lifecycle.auto_empower_weapons107(mod,token,curio_store,purchase_phase_complete,continue_authorized):next(function(next_power)
                                if not next_power or next_power.failed or next_power.interrupted or next_power.stop_code=='STOP_UNCERTAIN_TRANSACTION' then
                                    return {final_mastery=r,normal=normal_146,batches=batches,reason='power_reconciliation_pending60'}
                                end
                                normal_146.weapon=next_power
                                return final_batch()
                            end)
                        end
                        return {final_mastery=r,normal=normal_146,batches=batches}
                    end)
                end
                return final_batch()
            end):catch(function() return deferred('post_normal_wallet_or_mastery_error') end)
        end)
    end)
end

-- V4.5.10: zero-cost ownership topology audit used before Armoury offer evaluation.
-- It may switch Mk on an already-owned duplicate (including the current equipped
-- weapon when it is not referenced by a saved preset), but it never buys, crafts,
-- equips another gear_id, spends materials, sacrifices Mastery or discards anything.
-- This lets a Power-370 duplicate cover a missing Mk before a Power-290 store offer
-- is considered necessary.
function Lifecycle.reconcile_owned_marks(mod, token, curio_store, planning57)
	if type(curio_store) ~= "table" or not context_is_current(mod, token) then return Promise.resolved(0) end
	return reconcile_marks(mod, token, curio_store,planning57):next(function(count)
		if (tonumber(count) or 0) > 0 then refresh_after_mutation() end
		return tonumber(count) or 0
	end):catch(function(error_value)
		log_info(mod, "Pre-store owned-Mk reconciliation stopped safely: " .. tostring(error_value))
		return 0
	end)
end

-- Gear created outside the Armoury (mission reward, penance, manual purchase, etc.)
-- gets inventory-only maintenance without reopening the shop.
-- HOTFIX130: a DISTINCT, explicitly authorized consumed-rotation HUB entry
-- may also craft already-owned strict GodRoll weapons after Curio and Mastery.
-- External cleanup, propagation retries and unpaid purchase queues remain
-- read-only as regards Weapon107.
function Lifecycle.cleanup_only(mod, token, curio_store, options)
	if type(curio_store) ~= "table" or not context_is_current(mod, token) then return Promise.resolved({}) end
	local owned_pass = type(options) == "table" and options.allow_owned_weapon_pass == true
		and mod and mod:get("automatic_curio_godroll_enabled") == true
		and mod:get("automatic_curio_godroll_auto_empower") == true
	if owned_pass then
		log_info(mod, "WEAPON130 source=consumed_rotation owned-only optimization authorized; no Armoury purchase")
	end
	return fetch_all_profiles():next(function(result)
		if not context_is_current(mod, token) then return {cancelled=true} end
		if type(curio_store.favorite_owned_godrolls) == "function" then
			pcall(curio_store.favorite_owned_godrolls, mod, result and result.gear, result and result.profiles)
		end
		-- Without explicit consumed-rotation authorization, preserve legacy
		-- cleanup-only behavior and do NOT perform weapon crafting.
		return run_inventory_maintenance(mod, token, curio_store, nil, owned_pass,
                owned_pass and options.continue_authorized or nil, false, result)
	end):catch(function(error_value)
		log_info(mod, "Lifecycle-only inventory maintenance stopped safely: " .. tostring(error_value))
		return {failed=true}
	end)
end

function Lifecycle.run(mod, token, curio_store, expected_purchases, purchase_phase_complete)
	if type(curio_store) ~= "table" or not context_is_current(mod, token) then return Promise.resolved({}) end
	local awaiting = type(expected_purchases) == "table" and expected_purchases[1] ~= nil
	local verified = false
	return fetch_all_profiles():next(function(result)
		if not context_is_current(mod, token) then return {cancelled=true} end
		local character_id = current_character_id()

		-- Ownership barrier for freshly purchased weapon GodRolls.  Curio purchases
		-- are handled from the authoritative inventory snapshot below and never allow
		-- destructive fallback when the new item is not visible yet.
		if awaiting then
			local ready, visible, missing
			local reason = "OWNER_UNAVAILABLE"
			if character_id and type(result) == "table" and type(result.gear) == "table"
				and type(result.profiles) == "table" and find_profile(result.profiles, character_id) then
				ready, visible, missing = expected_purchases_visible(curio_store, result, character_id, expected_purchases)
				reason = "GEAR_READBACK_PENDING"
			elseif character_id then
				reason = "PROFILE_WITNESS_MISSING"
			end
			if not ready then
				log_diagnostic(mod, string.format("Authoritative GodRoll ownership is still pending (%d/%d visible).", visible or 0, #expected_purchases))
				return {
					destructive_cleanup_skipped = true,
					expected_total = #expected_purchases,
					expected_visible = visible or 0,
					missing_expected = missing,
					propagation_pending = true,
					propagation_reason = reason,
				}
			end
			verified = true
		end

		if type(curio_store.favorite_owned_godrolls) == "function" then
			pcall(curio_store.favorite_owned_godrolls, mod, result and result.gear, result and result.profiles)
		end
		if not character_id then return {} end
		local maintenance = run_inventory_maintenance(mod, token, curio_store, expected_purchases, purchase_phase_complete == true, nil, true, result)
		if not awaiting then return maintenance end
		return maintenance:next(function(outcome)
			outcome = type(outcome) == "table" and outcome or {}
			outcome.propagation_verified = true
			return outcome
		end)
	end):catch(function()
		log_info(mod, "Lifecycle stopped safely without destructive fallback; ownership_verified=" .. tostring(verified))
		return {failed=true, propagation_verified=verified, propagation_reason=awaiting and not verified and "NATIVE_READ_FAILURE" or nil}
	end)
end

-- HOTFIX28 READ ONLY diagnostic: one fresh authoritative inventory GET and
-- one optional combined_wallets GET. No mod:set, crafting, equip or purchases.
function Lifecycle.audit_curios28(mod, curio_store)
	if type(curio_store)~='table' then return Promise.resolved('CURIO29 AUDIT unavailable: curio-store') end
	if not current_character_id() then return Promise.resolved('CURIO29 AUDIT unavailable: no active character') end
	return refresh_curio_inventory(curio_store):next(function(inventory)
		local lines={}
		local _,loadout_only,favorites=curio_protection_sets(curio_store,inventory)
		local equipped={}
		for _,e in ipairs(inventory.all) do if e.slot then equipped[e.slot]=e end end
		table.sort(inventory.all,function(a,b)
			if a.primary_trait~=b.primary_trait then return tostring(a.primary_trait)<tostring(b.primary_trait) end
			if a.primary_value~=b.primary_value then return a.primary_value>b.primary_value end
			return a.gear_id<b.gear_id
		end)
		lines[#lines+1]=string.format('CURIO29 AUDIT character=%s inventory_curios=%d topology=%s',
			tostring(current_character_id()):sub(-8),#inventory.all,loadout_only and 'verified' or 'protection-unavailable')
        lines[#lines+1]=CurioT436.status(mod)
		local better_count, blocked_count=0,0
		for _,slot in ipairs(CURIO_SLOTS)do
			local current=equipped[slot]
			if not current then
				lines[#lines+1]='CURIO29 SLOT '..slot..' empty-or-not-visible'
			else
				lines[#lines+1]=string.format('CURIO29 EQUIPPED slot=%s id=%s primary=%s value=%.2f rarity=%d t4=%d final=%s',
					slot,current.gear_id:sub(-8),tostring(current.primary_trait),current.primary_value,current.rarity,current.t4_perks,tostring(current.is_godroll))
                local perk_details={}
                for idx,perk in ipairs(type(current.item.perks)=="table" and current.item.perks or {}) do
                    perk_details[#perk_details+1]=string.format("%d:%s:T%s",idx,tostring(perk and perk.id or "unknown"),tostring(perk and perk.rarity or "?"))
                end
                lines[#lines+1]=string.format("CURIO37 PERKS slot=%s item=%s count=%d/3 t4=%d/3 details=%s mode=READ_ONLY",
                    slot,current.gear_id:sub(-8),#(type(current.item.perks)=="table" and current.item.perks or {}),
                    current.t4_perks,table.concat(perk_details,";"))
				for _,candidate in ipairs(inventory.by_primary[current.primary_trait] or {}) do
					if candidate.gear_id~=current.gear_id and not candidate.slot and curio_better_than(candidate,current) then
						better_count=better_count+1
						local reason
						if not loadout_only then reason='protection-unavailable'
						elseif not progressive_curio_equip_safe(candidate,current) then reason='final-roll-downgrade'
						else reason=loadout_only[candidate.gear_id] and 'eligible-shared-loadout-preparation' or 'eligible-to-prepare' end
						local copy_needed,target_rarity,t4_targets,merge_error=curio_preparation_needed28(candidate,current)
						if merge_error then reason='KEEP-unmergeable-t4:'..tostring(merge_error) end
						if reason~='eligible-to-prepare' and reason~='eligible-shared-loadout-preparation' then blocked_count=blocked_count+1 end
						lines[#lines+1]=string.format('CURIO29 CANDIDATE slot=%s id=%s value=%.2f rarity=%d->%d t4=%d preserve_t4=%d copy=%s final=%s favorite=%s reason=%s',
							slot,candidate.gear_id:sub(-8),candidate.primary_value,candidate.rarity,target_rarity,
							candidate.t4_perks,t4_targets,tostring(copy_needed),tostring(candidate.is_godroll),
							tostring(favorites and favorites[candidate.gear_id]==true),reason)
					end
				end
			end
		end
		lines[#lines+1]=string.format('CURIO37 SUMMARY better-owned=%d blocked=%d eligible=%d note=source-template-all-3-T4-and-native-readback',
			better_count,blocked_count,better_count-blocked_count)
		-- HOTFIX30 read-only per-preset diagnostic. Any Favorite or use in
		-- another preset is eligible; only T4 capacity and same-slot duplicate
		-- ownership can prevent a local physical Curio choice.
		local all_presets=profile_presets_snapshot()
		local preset_count,preset_improvements,preset_blocked=0,0,0
		if not all_presets then
			lines[#lines+1]='CURIO30 PRESETS unavailable: no_saved_preset_snapshot'
		else
			for key,preset in pairs(all_presets)do
				if type(preset)=='table' and type(preset.loadout)=='table' then
					preset_count=preset_count+1
					local pid=tostring(preset_id_of(preset,key))
					for _,slot in ipairs(CURIO_SLOTS)do
						local id=select(1,preset_slot_ids(preset,slot)) or select(2,preset_slot_ids(preset,slot))
						local old=id and inventory.by_id[tostring(id)] or nil
						if old then
							local candidate,reason=nil,'already-best-or-no-other-physical'
							for _,entry in ipairs(inventory.by_primary[old.primary_trait] or {})do
								if entry.gear_id~=old.gear_id and curio_better_than(entry,old) then
									local in_same_preset=false
									for _,other_slot in ipairs(CURIO_SLOTS)do
										if slot~=other_slot then
											local first,second=preset_slot_ids(preset,other_slot)
											if tostring(first or '')==entry.gear_id or tostring(second or '')==entry.gear_id then in_same_preset=true end
										end
									end
									local _,_,_,merge_error=curio_preparation_needed28(entry,old)
									if in_same_preset then reason='physical-copy-already-in-this-preset';preset_blocked=preset_blocked+1
									elseif merge_error then reason='T4-capacity-'..tostring(merge_error);preset_blocked=preset_blocked+1
									elseif not candidate or entry.primary_value>candidate.primary_value then candidate=entry;reason='eligible-for-all-presets' end
								end
							end
							if candidate then preset_improvements=preset_improvements+1 end
							lines[#lines+1]=string.format('CURIO30 PRESET id=%s slot=%s old=%s value=%.2f target=%s target_value=%s reason=%s',
								pid:sub(-8),slot,tostring(old.gear_id):sub(-8),old.primary_value,
								candidate and tostring(candidate.gear_id):sub(-8) or '-',candidate and tostring(candidate.primary_value) or '-',reason)
						end
					end
				end
			end
		end
		lines[#lines+1]=string.format('CURIO30 PRESET_SUMMARY preset_count=%d eligible_slots=%d blocked_candidates=%d mode=read-only',
			preset_count,preset_improvements,preset_blocked)
        curio_cleanup_candidate(mod,curio_store,inventory,true)
        local report31=Lifecycle.last_curio_report31
        lines[#lines+1]='SETTINGS31 '..Lifecycle.runtime_settings31(mod)
        for _,row in ipairs(report31 and report31.rows or {})do
            lines[#lines+1]=string.format('CURIO31 GEAR gear_id=%s owner=%s type=%s variant=%s image=%s godroll=%s quality=%s type_godrolls=%s variant_godrolls=%s ordinary_limit=%s rank=%s protection=%s surplus=%s delete_eligible=%s native_result=NOT_DISPATCHED readback=READ_ONLY',
                tostring(row.gear_id),tostring(row.owner),tostring(row.type),tostring(row.variant_id),tostring(row.image_id or ''),
                tostring(row.godroll_verdict),tostring(row.quality),tostring(row.current_type_godroll_count),
                tostring(row.current_variant_godroll_count),tostring(row.type_non_godroll_keep_limit),tostring(row.keeper_rank),
                tostring(row.protection_reason),tostring(row.surplus_status),tostring(row.delete_eligibility))
        end
        for _,row in ipairs(report31 and report31.collection or {})do
            lines[#lines+1]=string.format('CURIO31 COLLECTION owner=%s type=%s variant=%s owned=%d target=%d missing=%d complete=%s',
                tostring(row.owner),tostring(row.type),tostring(row.variant),row.owned_godrolls,row.target,row.missing,tostring(row.collection_complete))
        end
        if not report31 or #(report31.collection or {})==0 then
            lines[#lines+1]='CURIO31 COLLECTION status=UNVERIFIED reason=native_catalogue_or_owner_protection_unavailable'
        end
		return combined_wallets():next(function(wallet)
			lines[#lines+1]=string.format('CURIO29 WALLET credits=%s plasteel=%s diamantine=%s required_credits_reserve=%d',
				tostring(wallet.credits),tostring(wallet.plasteel),tostring(wallet.diamantine),SMART_REPLACEMENT_CREDIT_RESERVE)
			return table.concat(lines,'\n')
		end):catch(function(e)
			lines[#lines+1]='CURIO29 WALLET unavailable: '..tostring(e):sub(1,160)
			return table.concat(lines,'\n')
		end)
	end):catch(function(e)
		return 'CURIO29 AUDIT failed read-only: '..tostring(e):sub(1,250)
	end)
end

-- HOTFIX28: authoritative READ ONLY ownership audit. No switch, equip,
-- Favorite mutation, crafting, Mastery sacrifice, discard or setting change.
function Lifecycle.audit_weapons28(mod,curio_store)
	if type(curio_store)~='table' then return Promise.resolved('WEAPON29 AUDIT unavailable: store') end
	if not current_character_id() then return Promise.resolved('WEAPON29 AUDIT unavailable: no active character') end
	return refresh_inventory(curio_store):next(function(inventory)
        local masteries,patterns={},{}
        for _,entry in ipairs(inventory.all or {}) do
            if type(entry.parent_pattern)=="string" then patterns[entry.parent_pattern]=true end
        end
        local read=Promise.resolved();local requests=0
        for pattern in pairs(patterns) do
            if requests<64 then
                local requested_pattern=pattern;requests=requests+1
                read=read:next(function()
                    return get_mastery(requested_pattern):next(function(value)masteries[requested_pattern]=value end):catch(function()end)
                end)
            end
        end
        return read:next(function()
		local lines,groups={},{}
		local _,loadouts,favorites=protection_sets(curio_store,inventory,current_character_id())
		local saved=saved_preset_gear_ids()
		local equipped=current_equipped_gear_ids(inventory.profile)
		local strict_groups=strict_template_groups(curio_store,inventory)
		local reserved,topology_ok=mk28_reserved_donors(curio_store,inventory,strict_groups)
		for _,entry in ipairs(inventory.all or {})do
			if entry.family and entry.weapon_template then
				local exact=entry.weapon_template
				local group=groups[exact] or {family=entry.family,items={}}
				groups[exact]=group
				group.items[#group.items+1]=entry
			end
		end
		local names={}
		for name in pairs(groups)do names[#names+1]=name end
		table.sort(names)
		local total,multiple,eligible,blocked=0,0,0,0
        local enabled=mod:get("enable_experimental_quick_discard")==true
        local generic_mode=mod:get("quick_discard_mode")
        local lifecycle=mod:get("automatic_curio_godroll_enabled")==true and mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true
        local dupe=type(get_mod)=="function" and get_mod("dupe_checker") or nil
        local strict_match=dupe and dupe.settings and dupe.settings.strict_match
        lines[#lines+1]=string.format("NEXT28 INVENTORY_CONFIG generic_enabled=%s generic_mode=%s safety_mode=%s lifecycle_enabled=%s mastery_reads=%d dupe_strict_match=%s mode=READ_ONLY",
            tostring(enabled),tostring(generic_mode),tostring(mod:get("quick_discard_safety_mode_next28")),tostring(lifecycle),requests,tostring(strict_match))
		lines[#lines+1]=string.format('WEAPON29 AUDIT character=%s topology=%s source=authoritative-inventory mode=READ-ONLY',
			tostring(current_character_id()):sub(-8),saved and loadouts and topology_ok and 'verified' or 'unknown')
		for _,mk in ipairs(names)do
			local group=groups[mk]
			local keeper,keeper_reason=Lifecycle.canonical_weapon43(curio_store,inventory,mk,group.family)
			if #group.items>1 then multiple=multiple+1 end
			lines[#lines+1]=string.format('WEAPON29 MK=%s class=%s copies=%d keeper=%s',mk,
				tostring(group.items[1].item.item_type),#group.items,keeper and keeper.gear_id:sub(-8) or 'UNKNOWN')
			table.sort(group.items,function(a,b)
                if keeper and (a.gear_id==keeper.gear_id)~=(b.gear_id==keeper.gear_id) then return a.gear_id==keeper.gear_id end
				if a.item_level~=b.item_level then return a.item_level>b.item_level end
				return a.gear_id<b.gear_id
			end)
			for keeper_rank,entry in ipairs(group.items)do
				total=total+1
				local reason
				if not saved or not loadouts or not topology_ok then reason='snapshot-unavailable'
				elseif not keeper then reason='quality-unverified:'..tostring(keeper_reason)
				elseif entry.gear_id==keeper.gear_id then reason='KEEP-best'
				else
					local ok,why=eligible_exact_mk_retirement28(curio_store,inventory,entry.gear_id,keeper.gear_id)
					reason=ok and 'ELIGIBLE-recheck-before-write' or ('KEEP-'..tostring(why))
					if ok then eligible=eligible+1 else blocked=blocked+1 end
				end
                local extra=Lifecycle.cleanup_safety28.protected_reason(mod,current_character_id(),entry.gear_id,entry.item,true)
                local disposition,owner,next_action="UNKNOWN","NONE","READ_NATIVE_TOPOLOGY"
                local can_retire=reason=="ELIGIBLE-recheck-before-write"
                local prefer_discard,economy=retirement_prefers_discard(entry,masteries[entry.parent_pattern],
                    not is_godroll_verdict(entry.verdict) and {mastery_enabled=mod:get('h40_auto_craft117_enabled')==true,allow_paid_upgrade=false} or nil)
                if extra then reason=tostring(reason).."|"..extra;disposition="PROTECTED_REQUIRED";next_action="PRESERVE_AND_REVIEW_REASON"
                elseif equipped[entry.gear_id] then reason="ACTIVE_EQUIPMENT";disposition="PROTECTED_REQUIRED";next_action="KEEP"
                elseif saved and saved[entry.gear_id] then reason="SAVED_PRESET_REFERENCE";disposition="MIGRATION_REQUIRED";next_action="VALIDATE_NATIVE_PRESET_MIGRATION"
                elseif reserved[entry.gear_id] then reason="FUTURE_EXACT_MK_DONOR:"..tostring(reserved[entry.gear_id]);disposition="PROTECTED_REQUIRED";next_action="KEEP_DONOR"
                elseif not lifecycle and (not enabled or generic_mode~="automatic") then reason="AUTO_DISCARD_DISABLED_BY_SETTING";disposition="DISABLED";next_action="REVIEW_SETTINGS_NO_AUTOMATIC_ENABLE"
                elseif can_retire and prefer_discard==true then disposition="SAFE_SURPLUS_RECHECK_REQUIRED";next_action="EXISTING_OWNER_FINAL_NATIVE_REVALIDATION"
                elseif can_retire and prefer_discard==false then disposition="MASTERY_PROTECTION";reason=tostring(economy);next_action="EXISTING_FINAL_MASTERY_POLICY"
                elseif can_retire then reason="NATIVE_MASTERY_UNKNOWN:"..tostring(economy);next_action="REFRESH_NATIVE_MASTERY"
                else disposition="PROTECTED_REQUIRED";next_action="KEEP_UNTIL_POLICY_CHANGES" end
                if lifecycle then owner=entry.is_godroll and "GODROLL_LIFECYCLE" or "GENERIC_SURPLUS_VIA_GODROLL_MASTERY"
                elseif enabled and generic_mode=="automatic" then owner="GENERIC_SURPLUS_CLEANUP" end
                local stats={}
                for _,stat in ipairs(type(entry.item.base_stats)=="table" and entry.item.base_stats or {}) do
                    stats[#stats+1]=tostring(stat.name)..":"..tostring(stat.value)
                end
                lines[#lines+1]=string.format("NEXT28 GEAR gear_id=%s character=%s exact_mk=%s power=%s quality=%s godroll=%s keeper_rank=%d protected_reason=%s cleanup_owner=%s disposition=%s eligible_for_retire=%s safe_next_action=%s stats=%s",
                    tostring(entry.gear_id),tostring(current_character_id()),mk,tostring(entry.item_level),tostring(entry.rarity),
                    tostring(entry.verdict and entry.verdict.status or "UNKNOWN"),keeper_rank,tostring(reason),owner,disposition,
                    tostring(disposition=="SAFE_SURPLUS_RECHECK_REQUIRED"),next_action,table.concat(stats,","))
				lines[#lines+1]=string.format('WEAPON29 ITEM=%s Mk=%s Power=%d rarity=%d rank=%d t4_perks=%d t4_blessings=%d active=%s saved=%s favorite=%s donor=%s decision=%s',
					entry.gear_id:sub(-8),mk,entry.item_level,entry.rarity,entry.god_rank,
					#t4_targets(entry.item.perks),#t4_targets(entry.item.traits),
					tostring(equipped[entry.gear_id]==true),tostring(saved and saved[entry.gear_id]==true),
					tostring(favorites and favorites[entry.gear_id]==true),tostring(reserved[entry.gear_id] or '-'),reason)
			end
		end
		lines[#lines+1]=string.format('WEAPON29 SUMMARY Mks=%d duplicate-Mks=%d items=%d immediate-eligible=%d deferred=%d max-retirement-per-pass=12',
				#names,multiple,total,eligible,blocked)
		return table.concat(lines,'\n')
        end)
	end):catch(function(err)
		return 'WEAPON29 AUDIT read-only failed: '..tostring(err):sub(1,240)
	end)
end

Lifecycle._test = {
	reserve_costs = reserve_costs,
	is_godroll_verdict = is_godroll_verdict,
	expected_purchases_visible = expected_purchases_visible,
	trait_replacement_plan = trait_replacement_plan,
	smart_spend_allowed = smart_spend_allowed,
	weapon_has_full_t4 = weapon_has_full_t4,
	next_expertise_target = next_expertise_target,
	expertise_step_cost = expertise_step_cost,
	both_equipped_weapons_at_500 = both_equipped_weapons_at_500,
	auto_empower_godrolls = auto_empower_godrolls,
	weakest_strict_godroll = weakest_strict_godroll,
	weakest_replaceable_strict_godroll = weakest_replaceable_strict_godroll,
	current_equipped_can_rotate = current_equipped_can_rotate,
	saved_preset_references = saved_preset_references,
	weapon_t4_state110 = Lifecycle.weapon_t4_state110,
	restore_t4_traits = restore_t4_traits,
	upgrade_replacement_rarity_once = upgrade_replacement_rarity_once,
	migrate_saved_preset_references = migrate_saved_preset_references,
	rollback_saved_preset_references = rollback_saved_preset_references,
	verify_preset_reference_transaction = verify_preset_reference_transaction,
	current_mark_switch = current_mark_switch,
	curio_better_than = curio_better_than,
	curio_preparation_needed28 = curio_preparation_needed28,
	progressive_curio_equip_safe = progressive_curio_equip_safe,
	prepare_owned_curio28 = prepare_owned_curio28,
	upgrade_equipped_curios28 = upgrade_equipped_curios28,
	choose_curio_replacement = choose_curio_replacement,
	curio_preset_factory30 = CurioPresetSync30,
	curio_target_count = curio_target_count,
	retirement_prefers_discard = retirement_prefers_discard,
	better_strict_entry = better_strict_entry,
	strict_template_groups = strict_template_groups,
	mk28_reserved_donors = mk28_reserved_donors,
	eligible_exact_mk_retirement28 = eligible_exact_mk_retirement28,
	verified_plain_trash_with_strict_keeper52 = verified_plain_trash_with_strict_keeper52,
	keeper_for_exact_mk28 = keeper_for_exact_mk28,
	consolidate_owned_duplicates28 = consolidate_owned_duplicates28,
	promote_owned_weapons28 = promote_owned_weapons28,
	strict_spare_has_future_mk_target = strict_spare_has_future_mk_target,
	family_mk_siblings = family_mk_siblings,
	surplus_godroll_retirement_candidates = surplus_godroll_retirement_candidates,
	is_surplus_godroll_retirement_candidate = is_surplus_godroll_retirement_candidate,
	retire_surplus_owned_godrolls = retire_surplus_owned_godrolls,
	find_inventory_pending_expectation = find_inventory_pending_expectation,
}

return Lifecycle
