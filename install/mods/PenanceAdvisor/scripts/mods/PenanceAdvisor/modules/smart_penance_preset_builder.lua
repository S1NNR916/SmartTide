-- NEXT28: existing bounded Pokuty planner, in-place saved builds and explicit
-- opt-in native activation/adaptation. AUTO_PREPARE preserves the legacy default.
-- smart_auto_penance remains the independent read-only combat opportunity overlay.
local mod = get_mod("PenanceAdvisor")

local ProfileUtils = require("scripts/utilities/profile_utils")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local Items = require("scripts/utilities/items")
local Dynamic = mod.smart_penance_dynamic_build28 or mod:io_dofile(
    "PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_dynamic_build28")
local EquipmentRules60 = mod.penance_equipment_rules60
assert(EquipmentRules60 and type(EquipmentRules60.item_allowed) == "function", "Pokuty equipment rules missing")

mod.smart_penance_preset_builder = mod.smart_penance_preset_builder or {}
local API = mod.smart_penance_preset_builder

-- Player-visible name only: ownership is established by penance_advisor_managed.
local MANAGED_VERSION = 13 -- HOTFIX95: stable gear after initial build; class penances only
local function managed_display_name()
    local language
    local l10n = Managers and Managers.localization
    if l10n and type(l10n.language) == "function" then
        local ok, result = pcall(l10n.language, l10n)
        if ok and type(result) == "string" and result ~= "" then language = result end
    end
    if not language and Application and type(Application.user_setting) == "function" then
        local ok, result = pcall(Application.user_setting, "language_id")
        if ok and type(result) == "string" then language = result end
    end
    return type(language) == "string" and language:lower():sub(1, 2) == "pl" and "Pokuty" or "Penances"
end
local REFRESH_INTERVAL = 4.0
local PREPARE_INTERVAL = 2.0
local ATTEMPT_VERIFY_DELAY = 12.0
local MAX_PROFILE_PRESETS = 8
local MAX_WEAPON_CHOICES_PER_SLOT = 4
-- HOTFIX31: cap whole-gear candidate pairs; every pair runs a full talent solver.
local MAX_PAIR_EVALUATIONS = 18
local LUA_SOFT_HEAP_KB = 710 * 1024
local LUA_CRITICAL_HEAP_KB = 820 * 1024
local LOW_MEMORY_PAUSE_SECONDS = 150
local UI_STABILIZATION_SECONDS = 3.0
local MIN_WRITE_INTERVAL = 15.0
local MEANINGFUL_COMBAT_GAIN = 35.0
local ACCURACY_PENANCE_ID = "veteran_2_no_missed_shots_empty_ammo"

local state = mod:persistent_table("smart_penance_preset_builder_state", {})
state.managed_id_by_character = state.managed_id_by_character or {}
-- Ordinary presets are never modified. The last PLAYED ordinary preset is
-- the planning source only; it is never restored/selected automatically.
state.last_ordinary_active_by_character = state.last_ordinary_active_by_character or {}
state.last_played_ordinary_by_character = state.last_played_ordinary_by_character or {}
state.suspended_by_mission = state.suspended_by_mission or {}
state.pending_attempts = state.pending_attempts or {}
state.refresh_elapsed = tonumber(state.refresh_elapsed) or REFRESH_INTERVAL
state.prepare_elapsed = tonumber(state.prepare_elapsed) or PREPARE_INTERVAL
state.gear_elapsed = 0
state.gear_inflight = false
state.last_runtime = state.last_runtime or nil
state.last_targets = state.last_targets or {}
state.last_plan = state.last_plan or {}
state.last_mission_key = state.last_mission_key or nil
state.force_refresh = true
-- Two fresh, successful native reads before deleting only our own preset.
-- This counter is intentionally NOT persisted across game launches.
state.completion_probe = {}
local inventory_snapshot = nil
-- Forward declaration: clone_current_loadout references the live snapshot.
local transient
local setup_completed_for_character = nil
local last_seen_mission_for_character = {}
local mission_presence_by_character = {}

local function now()
	local tm = Managers and Managers.time
	if tm and tm.time then
		local ok, value = pcall(tm.time, tm, "main")
		if ok and type(value) == "number" then
			return value
		end
	end
	return os and os.clock and os.clock() or 0
end

local function enabled()
	local ok, value = pcall(mod.get, mod, "smart_auto_penance_mode")
	return ok and value == true
end

-- Never fall back to PlayerManager:local_player(1): during startup it can
-- reach the native peer_id() API with a missing peer and crash the process.
-- pcall cannot catch a native access violation.
local function local_player()
	local pm = Managers and Managers.player
	if not pm or (type(pm._num_players) == "number" and pm._num_players <= 0) then
		return nil
	end
	if type(pm.local_player_safe) ~= "function" then
		return nil
	end
	local ok, player = pcall(pm.local_player_safe, pm, 1)
	return ok and player or nil
end

local function player_profile(player)
	if not player or type(player.profile) ~= "function" then
		return nil
	end
	local ok, profile = pcall(player.profile, player)
	return ok and profile or nil
end

local function archetype_name(profile)
	local archetype = profile and profile.archetype
	if type(archetype) == "table" then
		return archetype.name
	end
	return type(archetype) == "string" and archetype or nil
end

local function character_id(profile)
	local id = profile and (profile.character_id or profile.characterId)
	return id ~= nil and tostring(id) or nil
end

local function is_social_hub()
	local gm = Managers and Managers.state and Managers.state.game_mode
	if not gm then
		return false
	end
	if type(gm.is_social_hub) == "function" then
		local ok, result = pcall(gm.is_social_hub, gm)
		if ok and result == true then
			return true
		end
	end
	if type(gm.is_prologue_hub) == "function" then
		local ok, result = pcall(gm.is_prologue_hub, gm)
		if ok and result == true then
			return true
		end
	end
	return false
end

local function mission_key()
	if is_social_hub() then
		return "hub"
	end
	local gm = Managers and Managers.state and Managers.state.game_mode
	local gs = Managers and Managers.state and Managers.state.game_session
	if not gm and not gs then
		return "no-session"
	end
	return tostring(gm) .. ":" .. tostring(gs)
end

local function shallow_copy(source)
	local out = {}
	for key, value in pairs(type(source) == "table" and source or {}) do
		out[key] = value
	end
	return out
end

local function gear_id_of(value)
	if type(value) == "string" then
		return value
	end
	if type(value) ~= "table" then
		return nil
	end
	return value.gear_id or value.gearId or value.uuid
end

local function queue_save()
	local save = Managers and Managers.save
	if save and type(save.queue_save) == "function" then
		pcall(save.queue_save, save)
	end
end


local function loadout_names_mod()
	local names = type(get_mod) == "function" and get_mod("LoadoutNames") or nil
	return names and type(names.get_loadout_name) == "function" and names or nil
end

local function managed_name_for_id(id)
	local names = loadout_names_mod()
	if not names or id == nil then
		return nil
	end
	local ok, value = pcall(names.get_loadout_name, id, nil)
	return ok and value or nil
end

local function ensure_managed_name(id)
	local names = loadout_names_mod()
	if not names or id == nil or type(names.set_loadout_name) ~= "function" then
		return false
	end
	local current = managed_name_for_id(id)
	if current ~= managed_display_name() then
		local ok = pcall(names.set_loadout_name, id, managed_display_name())
		return ok
	end
	return true
end

local function better_inventory_weapon_automation_busy()
	local bi = type(get_mod) == "function" and get_mod("BetterInventory") or nil
	if not bi or type(bi.auto_crafter_is_busy) ~= "function" then
		return false
	end
	local ok, busy = pcall(bi.auto_crafter_is_busy)
	return ok and busy == true
end

local function presets()
	if type(ProfileUtils.get_profile_presets) ~= "function" then
		return nil
	end
	local ok, value = pcall(ProfileUtils.get_profile_presets)
	return ok and type(value) == "table" and value or nil
end

local function managed_setting_key(cid)
	return cid and ("_smart_auto_penance_managed_" .. tostring(cid)) or nil
end

local function remembered_managed_id(cid)
	if not cid then
		return nil
	end
	local in_session = state.managed_id_by_character[cid]
	if in_session ~= nil then
		return in_session
	end
	local key = managed_setting_key(cid)
	local success, stored = false, nil
	if key then
		success, stored = pcall(mod.get, mod, key)
	end
	if success and stored ~= nil and stored ~= "" then
		state.managed_id_by_character[cid] = stored
		return stored
	end
	return nil
end

local function remember_managed_id(cid, id)
	if not cid then
		return
	end
	state.managed_id_by_character[cid] = id
	local key = managed_setting_key(cid)
	if key then
		pcall(mod.set, mod, key, id, false)
	end
end

local function find_managed_preset(profile)
	local all = presets()
	if not all then
		return nil, nil
	end
	local cid = character_id(profile)
	for i = 1, #all do
		local preset = all[i]
		if type(preset) == "table" then
			local id = preset.id
            -- A remembered ID alone is not safe proof of ownership: it may
            -- become stale or refer to a user-managed preset. Never "adopt"
            -- one by ID/name, and never promote a missing ownership marker.
            if preset.penance_advisor_managed == true
                and tostring(preset.penance_advisor_character_id or "") == tostring(cid or "") then
                -- Persist the display name only when the locale actually changed.
                local new_name = managed_display_name()
                if preset.penance_advisor_label ~= new_name then
                    preset.penance_advisor_label = new_name
                    queue_save()
                end
				remember_managed_id(cid, id)
				ensure_managed_name(id)
				return id, preset
			end
		end
	end
	if cid then
		remember_managed_id(cid, nil)
	end
	return nil, nil
end

local function ordinary_preset_by_id(profile, id)
    if id == nil then return nil end
    for _, preset in ipairs(presets() or {}) do
        if tostring(preset.id or "") == tostring(id) and
            preset.penance_advisor_managed ~= true then
            return preset
        end
    end
    return nil
end

local function last_regular_preset(profile, for_equipment)
    local cid = character_id(profile)
    if not cid then return nil end
    local played = state.last_played_ordinary_by_character[cid]
    local recently_active = state.last_ordinary_active_by_character[cid]
    -- Use the last ACTUALLY PLAYED ordinary loadout as a gear candidate.
    -- For safe restoration the previous active ordinary preset comes first.
    local candidate_ids = {for_equipment and played or recently_active,
        for_equipment and recently_active or played}
    -- Explicit indices are intentional: pairs() order is unspecified, and
    -- ipairs() stops on the first nil ID. Preserve strict preference order.
    for i = 1, 2 do
        local candidate = ordinary_preset_by_id(profile, candidate_ids[i])
        if candidate then return candidate end
    end
    -- Slot 1 is the first *ordinary* entry. Never select a managed Pokuty.
    for _, preset in ipairs(presets() or {}) do
        if preset.penance_advisor_managed ~= true then return preset end
    end
    return nil
end

local function clone_current_loadout(profile, target_id)
    local source = last_regular_preset(profile, true)
    local copied = false
    if source and type(source.loadout) == "table" then
        for slot, value in pairs(source.loadout) do
            local id = gear_id_of(value) or value
            if id ~= nil then
                local slot_is_equipment = slot == "slot_primary" or slot == "slot_secondary" or
                    (type(slot) == "string" and slot:match("^slot_attachment_[123]$"))
                local item = transient.inventory and transient.inventory[tostring(id)]
                if not slot_is_equipment or EquipmentRules60.item_allowed(profile, item, slot) then
                    pcall(ProfileUtils.save_item_id_for_profile_preset, target_id, slot, id)
                    copied = true
                end
            end
        end
    end
    if not copied then
        for slot, value in pairs(profile and profile.loadout_item_ids or {}) do
            local id = gear_id_of(value) or value
            if id ~= nil then
                local slot_is_equipment = slot == "slot_primary" or slot == "slot_secondary" or
                    (type(slot) == "string" and slot:match("^slot_attachment_[123]$"))
                local item = transient.inventory and transient.inventory[tostring(id)]
                if not slot_is_equipment or EquipmentRules60.item_allowed(profile, item, slot) then
                    pcall(ProfileUtils.save_item_id_for_profile_preset, target_id, slot, id)
                end
            end
        end
    end
end

local function clone_current_talents(profile, target_id)
	local selected = shallow_copy(profile and profile.selected_nodes)
	local version
	local ok_version, value = pcall(TalentLayoutParser.talents_version, profile)
	if ok_version then
		version = value
	end
	pcall(ProfileUtils.save_talent_nodes_for_profile_preset, target_id, selected, version)
end

local function ensure_managed_preset(profile)
	local id, preset = find_managed_preset(profile)
	if id then
		return id, preset, false
	end
	if type(ProfileUtils.add_profile_preset) ~= "function" then
		return nil, nil, false
	end
	local all = presets() or {}
	if #all >= MAX_PROFILE_PRESETS then
		mod:warning("Smart Auto Penance: cannot create Pokuty preset because all %d profile preset slots are occupied; no existing preset will be overwritten", MAX_PROFILE_PRESETS)
		return nil, nil, false
	end
	local ok, new_id, new_preset = pcall(ProfileUtils.add_profile_preset)
	if not ok or not new_id or type(new_preset) ~= "table" then
		return nil, nil, false
	end
	new_preset.penance_advisor_managed = true
	new_preset.penance_advisor_label = managed_display_name()
	new_preset.penance_advisor_version = MANAGED_VERSION
	new_preset.penance_advisor_character_id = character_id(profile)
	local cid = character_id(profile)
	remember_managed_id(cid, new_id)
	clone_current_loadout(profile, new_id)
	clone_current_talents(profile, new_id)
    -- HOTFIX95: initial creation may select a weapon once. Thereafter retain
    -- both weapon slots until the user explicitly enables weapon changes.
    -- Migrated old presets without this field are treated as ALREADY locked.
    new_preset.penance_advisor_weapon_plan_initialized = false
    new_preset.penance_advisor_auto_weapons = {}
    new_preset.penance_advisor_auto_curios = {}
    new_preset.penance_advisor_manual_weapons = {}
    new_preset.penance_advisor_manual_curios = {}
    for slot, gear in pairs(new_preset.loadout or {}) do
        if slot == "slot_primary" or slot == "slot_secondary" then
            new_preset.penance_advisor_auto_weapons[slot] = tostring(gear)
        elseif type(slot) == "string" and slot:match("^slot_attachment_[123]$") then
            new_preset.penance_advisor_auto_curios[slot] = tostring(gear)
        end
    end
	ensure_managed_name(new_id)
	queue_save()
	mod:info("SMART POKUTY PRESET 4.7.10.14 [created] class=%s preset=%s name=%s selected=false",
        tostring(archetype_name(profile)), tostring(new_id), managed_display_name())
	return new_id, new_preset, true
end

local function active_preset_id()
    if type(ProfileUtils.get_active_profile_preset_id) ~= "function" then
        return nil, false
    end
    local ok, value = pcall(ProfileUtils.get_active_profile_preset_id)
    -- The native API can successfully return nil: that means no preset is active.
    return ok and value or nil, ok
end


-- HOTFIX66: native ProfileUtils stores the tabs as an ORDERED array. Moving
-- only our owned entry keeps its ID, stored gear, cosmetics and talent nodes.
-- Never delete/recreate an existing preset to reorder it.
local function ensure_managed_last66(profile)
    local all = presets()
    local cid = character_id(profile)
    if not all or not cid or #all < 2 then return false end
    local ix
    for i = 1, #all do
        local item = all[i]
        if type(item) == "table" and item.penance_advisor_managed == true
            and tostring(item.penance_advisor_character_id or "") == cid then
            ix = i
            break
        end
    end
    if not ix or ix == #all then return false end
    local managed = table.remove(all, ix)
    table.insert(all, managed)
    queue_save()
    mod:info("SMART POKUTY66 [last-slot] preset=%s from=%d to=%d", tostring(managed.id), ix, #all)
    return true
end

-- A baseline exists only when there are ZERO player-owned ordinary presets.
-- It is a snapshot of the already equipped loadout; it never touches backend
-- equipment or the player's existing presets and never clones Pokuty metadata.
local function ensure_ordinary_baseline66(profile)
    local all = presets()
    if not all or #all >= MAX_PROFILE_PRESETS then return nil end
    for _, item in ipairs(all) do
        if type(item) == "table" and item.penance_advisor_managed ~= true then
            return nil
        end
    end
    local cid = character_id(profile)
    local loadout = profile and profile.loadout_item_ids
    local talents = profile and profile.selected_nodes
    if not cid or type(loadout) ~= "table" or type(talents) ~= "table"
        or not (loadout.slot_primary or loadout.slot_secondary) then
        return nil
    end
    local active, known = active_preset_id()
    if not known then return nil end
    -- Do not mistake an unknown native ID for a disposable preset.
    if active ~= nil then
        local managed_id = select(1, find_managed_preset(profile))
        if tostring(active) ~= tostring(managed_id or "") then return nil end
    end
    if type(ProfileUtils.add_profile_preset) ~= "function" then return nil end
    local ok, id, preset = pcall(ProfileUtils.add_profile_preset)
    if not ok or not id or type(preset) ~= "table" then return nil end
    for slot, raw in pairs(loadout) do
        local gear = gear_id_of(raw) or raw
        if type(slot) == "string" and gear ~= nil then
            pcall(ProfileUtils.save_item_id_for_profile_preset, id, slot, gear)
        end
    end
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    pcall(ProfileUtils.save_talent_nodes_for_profile_preset, id, shallow_copy(talents),
        version_ok and version or nil)
    -- Selecting a NEW snapshot of the same live loadout is safe; never
    -- auto-deselect an actively selected Pokuty or any ordinary preset.
    if active == nil and type(ProfileUtils.save_active_profile_preset_id) == "function" then
        pcall(ProfileUtils.save_active_profile_preset_id, id)
    end
    local names = loadout_names_mod()
    if names and type(names.set_loadout_name) == "function" then
        local title = managed_display_name() == "Pokuty" and "Zestaw 1" or "Loadout 1"
        pcall(names.set_loadout_name, id, title)
    end
    state.last_ordinary_active_by_character[cid] = id
    ensure_managed_last66(profile)
    queue_save()
    mod:info("SMART POKUTY66 [ordinary-baseline] preset=%s slot=1 cosmetic_source=live active=%s",
        tostring(id), tostring(active == nil))
    return id
end

local COSMETIC_SLOTS66 = {
    "slot_gear_head", "slot_gear_upperbody", "slot_gear_lowerbody",
    "slot_gear_extra_cosmetic", "slot_portrait_frame", "slot_insignia",
    "slot_character_title", "slot_companion_gear_full",
}
local function sync_last_ordinary_cosmetics66(profile, managed_id, managed)
    -- Cosmetics track the last selected/used ordinary set, including a set
    -- changed at the hub; the combat optimizer may separately prefer last
    -- played mission gear for its weapon evaluation.
    local source = last_regular_preset(profile, false)
    if not source or source.id == managed_id or type(source.loadout) ~= "table"
        or type(managed) ~= "table" then return 0 end
    local existing = type(managed.loadout) == "table" and managed.loadout or {}
    local nchanges = 0
    for _, slot in ipairs(COSMETIC_SLOTS66) do
        local id = gear_id_of(source.loadout[slot]) or source.loadout[slot]
        local old = gear_id_of(existing[slot]) or existing[slot]
        if tostring(id or "") ~= tostring(old or "") then
            local ok, result = pcall(ProfileUtils.save_item_id_for_profile_preset, managed_id, slot, id)
            if ok and result ~= false then nchanges = nchanges + 1 end
        end
    end
    if nchanges > 0 then
        mod:info("SMART POKUTY66 [cosmetics-sync] source=%s managed=%s slots=%d",
            tostring(source.id), tostring(managed_id), nchanges)
    end
    return nchanges
end

-- Native New Loadout button appends at the end. Reorder immediately before
-- the UI builds its tab buttons, so a newly user-created tab stays BEFORE Pokuty.
if type(mod.hook) == "function" and type(ProfileUtils.add_profile_preset) == "function" then
    mod:hook(ProfileUtils, "add_profile_preset", function(original, ...)
        local id, preset = original(...)
        if id and is_social_hub() then
            local player = local_player()
            local profile = player_profile(player)
            if profile then ensure_managed_last66(profile) end
        end
        return id, preset
    end)
end

local GUARDED_EQUIPMENT_VIEWS = {
    "inventory_background_view", "talent_builder_view", "crafting_view",
    "item_grid_view", "item_inspection_view", "loadout_view", "loadout_vault_view",
}
local function inventory_open()
    local ui = Managers and Managers.ui
    if not ui or type(ui.view_active) ~= "function" then return false end
    for i = 1, #GUARDED_EQUIPMENT_VIEWS do
        local ok, active = pcall(ui.view_active, ui, GUARDED_EQUIPMENT_VIEWS[i])
        if ok and active == true then return true end
    end
    return false
end

local function is_managed_active(profile)
	local managed_id = select(1, find_managed_preset(profile))
	local active_id = active_preset_id()
	return managed_id ~= nil and active_id ~= nil and tostring(managed_id) == tostring(active_id)
end

local function definition_score(runtime, id)
	local priority = tonumber(runtime.priority_score_by_id and runtime.priority_score_by_id[id]) or 0
	local progress = tonumber(runtime.progress_fraction_by_id and runtime.progress_fraction_by_id[id]) or 0
	return 100 + priority + progress * 100
end

local function main_layout(profile)
	local archetype = profile and profile.archetype
	local path = type(archetype) == "table" and archetype.talent_layout_file_path or nil
	if not path then
		return nil
	end
	local ok, layout = pcall(require, path)
	return ok and layout or nil
end

local function specialization_layout(profile)
	local archetype = profile and profile.archetype
	local path = type(archetype) == "table" and archetype.specialization_talent_layout_file_path or nil
	if not path then
		return nil
	end
	local ok, layout = pcall(require, path)
	return ok and layout or nil
end

-- The v4.6.9 implementation rebuilt every few seconds regardless of changes.
-- v4.7.0 uses a debounced fingerprint and an incremental coroutine instead.
local planner = mod.smart_build_optimizer
local desired_weapon_scores, quality_score
local DEBOUNCE_AFTER_UI = UI_STABILIZATION_SECONDS
local MIN_GEAR_FETCH_GAP = 25.0
local HUB_ACHIEVEMENT_SCAN = 24.0
local INVENTORY_RECHECK_SECONDS = 180.0
local CLEANUP_CHECK_INTERVAL = 24.0
transient = {
    character_id = nil, last_observed = nil, pending_key = nil,
    last_applied = nil, last_applied_char = nil,
    pending_since = 0, ui_closed_at = 0, ui_was_open = false,
    inventory = nil, inventory_ready = false,
    inventory_fetching = false, inventory_generation = 0,
    inventory_last_attempt = -100000, inventory_next_retry = 0,
    inventory_snapshot_at = -100000, inventory_signature = "no-gear",
    calculations = 0,
    prepare_coroutine = nil, prepare_key = nil, proposal = nil,
    runtime_last_refresh = -100000, cleanup_last_check = -100000,
    last_error = nil, failed_key = nil, retry_at = 0,
    cached_progress_runtime = nil, cached_progress_character = nil,
    cached_progress = nil, actual_updates = 0, skipped_unchanged = 0,
    active_apply_inflight = false, active_apply_started_at = 0,
    active_apply_token = 0,
    restore_inflight = false, restore_started = 0,
    restore_token = 0, restore_retry_at = 0,
    retire_reason = nil, manual_gear_dirty = false,
    last_status_at = -100000,
    cosmetics_next_check = -100000,
    last_resume_ms = 0, last_write_at_by_character = {},
    low_memory_until = 0, last_heap_kb = nil, peak_heap_kb = 0,
    last_memory_log_at = -100000,
}

transient_active_apply_busy = function() return transient.active_apply_inflight end

Dynamic.configure({
    enabled = enabled, hub = is_social_hub, ui_open = inventory_open,
    external_busy = better_inventory_weapon_automation_busy, now = now,
    player = local_player, profile = function() return player_profile(local_player()) end,
    inventory = function()
        local profile = player_profile(local_player())
        if not profile or tostring(transient.character_id) ~= tostring(character_id(profile)) then return nil end
        return transient.inventory_ready and transient.inventory or nil
    end,
    set_busy = function(value) transient.active_apply_inflight = value end,
    proposal = function() return transient.proposal end,
})

-- pcall guards modified/disabled collectgarbage() in some Lua environments.
-- The read-only count query does not start a costly full GC.
local function lua_heap_kb()
    if type(collectgarbage) ~= "function" then return nil end
    local ok, value = pcall(collectgarbage, "count")
    if ok and type(value) == "number" and value >= 0 then return value end
    return nil
end

local function stable_pairs(t)
    local out = {}
    for k, v in pairs(t or {}) do out[#out + 1] = tostring(k) .. ":" .. tostring(v) end
    table.sort(out)
    return table.concat(out, "|")
end

local function loadout_fingerprint(preset, profile)
    local source = type(preset) == "table" and preset.loadout or nil
    if type(source) ~= "table" then source = profile and profile.loadout_item_ids or {} end
    local normalized = {}
    for slot, item in pairs(source or {}) do
        -- Only combat/equipment slots are optimizer inputs. Pure cosmetic
        -- changes must NOT re-run the expensive talent/gear solver.
        if slot == "slot_primary" or slot == "slot_secondary" or
            (type(slot) == "string" and slot:match("^slot_attachment_[123]$")) then
            normalized[slot] = tostring(gear_id_of(item) or item)
        end
    end
    return stable_pairs(normalized)
end

local function relevant_progress_fingerprint(runtime, profile)
    local class = archetype_name(profile)
    if runtime == transient.cached_progress_runtime and
        class == transient.cached_progress_character and
        transient.cached_progress ~= nil then return transient.cached_progress end
    local app = mod.applicability
    local entries = {}
    if not class or not runtime or not app then return "no-runtime" end
    for id, definition in pairs(runtime.definitions or {}) do
        local relevant = app.archetype_for_definition and app.archetype_for_definition(definition) == class
        local wp = app.weapon_pattern_for_definition and app.weapon_pattern_for_definition(definition)
        local headshot = class == "psyker" and (id == "consecutive_headshots" or id == "fast_headshot_3")
        if relevant or wp or headshot then
            local percent = math.floor(math.max(0, math.min(1,
                tonumber(runtime.progress_fraction_by_id and runtime.progress_fraction_by_id[id]) or 0)) * 100)
            entries[#entries + 1] = tostring(id) .. ":" ..
                (runtime.completed_by_id[id] == true and "done" or runtime.completed_by_id[id] == false and "open" or "unknown") .. ":" ..
                (runtime.is_blocked_by_id[id] == true and "blocked" or "available") .. ":" ..
                tostring(percent)
        end
    end
    table.sort(entries)
    local result = table.concat(entries, "|")
    transient.cached_progress_runtime = runtime
    transient.cached_progress_character = class
    transient.cached_progress = result
    return result
end

local function optimizer_key(profile, preset, runtime)
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    local source = last_regular_preset(profile, true)
    return table.concat({
        tostring(character_id(profile)), tostring(archetype_name(profile)),
        tostring(math.floor(tonumber(profile.talent_points) or 0)),
        tostring(math.floor(tonumber(profile.expertise_points) or 0)),
        version_ok and tostring(version) or "unknown-version",
        loadout_fingerprint(preset, profile), relevant_progress_fingerprint(runtime, profile),
        (preset and active_preset_id() ~= nil and
            tostring(active_preset_id()) == tostring(preset.id)) and
            stable_pairs(profile.selected_nodes) or "not-active",
        transient.inventory_signature or "no-gear",
        tostring(source and source.id or "no-source"),
        loadout_fingerprint(source, nil), tostring(MANAGED_VERSION),
        tostring(preset and preset.penance_advisor_weapon_plan_initialized),
        tostring(mod:get("penance_allow_weapon_changes") == true), Dynamic.mode(),
    }, "#")
end

local function activation_stamp(profile, runtime)
    local goals = {}
    local app = mod.applicability
    for id, definition in pairs(runtime and runtime.definitions or {}) do
        if app and app.archetype_for_definition and app.archetype_for_definition(definition) == archetype_name(profile) then
            goals[#goals + 1] = tostring(id) .. ":" .. tostring((runtime.completed_by_id or {})[id] == true)
                .. ":" .. tostring((runtime.is_blocked_by_id or {})[id] == true)
        end
    end
    table.sort(goals)
    return tostring(character_id(profile)) .. "#" .. table.concat(goals, "|")
        .. "#" .. tostring(transient.inventory_signature)
end

local function item_for_id(id)
    if id == nil or not transient.inventory then return nil end
    return transient.inventory[tostring(id)]
end

local function slot_from_item(item)
    if not item then return nil end
    if item.item_type == "WEAPON_MELEE" then return "slot_primary" end
    if item.item_type == "WEAPON_RANGED" then return "slot_secondary" end
    if item.item_type == "GADGET" then return "curio" end
    return nil
end

-- Manual override is sticky per slot. When the player swaps a MANUAL item
-- again, the new item becomes the manual override too (v4.7.1 lost this).
local function detect_manual_slots(preset, kind, slots)
    local auto_key = kind == "curio" and "penance_advisor_auto_curios" or "penance_advisor_auto_weapons"
    local manual_key = kind == "curio" and "penance_advisor_manual_curios" or "penance_advisor_manual_weapons"
    local automated = type(preset[auto_key]) == "table" and preset[auto_key] or {}
    local manual = type(preset[manual_key]) == "table" and preset[manual_key] or {}
    local result = shallow_copy(manual)
    for _, slot in ipairs(slots) do
        local gear = gear_id_of((preset.loadout or {})[slot]) or (preset.loadout or {})[slot]
        if gear ~= nil then
            local id = tostring(gear)
            if manual[slot] and tostring(manual[slot]) ~= id then
                result[slot] = id
            elseif not manual[slot] and automated[slot] and tostring(automated[slot]) ~= id then
                result[slot] = id
            end
        end
    end
    return result
end

local WEAPON_SLOTS = {"slot_primary", "slot_secondary"}
local CURIO_SLOTS = {"slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}

local function select_weapons(profile, preset, runtime)
    -- A missing flag means this preset existed BEFORE HOTFIX95 and must
    -- remain locked. The only initial-optimization exception is explicit false
    -- on a newly generated owned Pokuty preset.
    if preset.penance_advisor_weapon_plan_initialized ~= false
        and mod:get("penance_allow_weapon_changes") ~= true then
        local equipped = type(preset.loadout) == "table" and preset.loadout or {}
        local locked = {slot_primary = {}, slot_secondary = {}}
        for _, slot in ipairs(WEAPON_SLOTS) do
            local raw = gear_id_of(equipped[slot]) or equipped[slot]
            if raw ~= nil then
                local id = tostring(raw)
                local item = item_for_id(id)
                locked[slot] = {{gear_id = id, item = item, score = 0,
                    quality = item and quality_score(item, profile) or 0, locked = true}}
            end
        end
        return locked, detect_manual_slots(preset, "weapon", WEAPON_SLOTS)
    end
    local desired = desired_weapon_scores(runtime, profile)
    local manual = detect_manual_slots(preset, "weapon", WEAPON_SLOTS)
    local equipped = type(preset.loadout) == "table" and preset.loadout or {}
    local source = last_regular_preset(profile, true)
    local source_gear = source and source.loadout or {}
    local lists = {slot_primary = {}, slot_secondary = {}}
    local accuracy = archetype_name(profile) == "veteran" and
        runtime and runtime.completed_by_id and runtime.completed_by_id[ACCURACY_PENANCE_ID] == false and
        (not runtime.is_blocked_by_id or runtime.is_blocked_by_id[ACCURACY_PENANCE_ID] ~= true) and
        runtime.definitions and runtime.definitions[ACCURACY_PENANCE_ID] ~= nil
    for id, item in pairs(transient.inventory or {}) do
        local slot = slot_from_item(item)
        if (slot == "slot_primary" or slot == "slot_secondary") and
            EquipmentRules60.item_allowed(profile, item, slot) then
            local quality = quality_score(item, profile)
            lists[slot][#lists[slot] + 1] = {
                gear_id = tostring(id), item = item, quality = quality,
                score = planner.weapon_score(item, profile, desired, quality, accuracy),
            }
        end
    end
    for _, slot in ipairs(WEAPON_SLOTS) do
        local list = lists[slot]
        table.sort(list, function(a,b)
            if a.score ~= b.score then return a.score > b.score end
            return a.gear_id < b.gear_id
        end)
        local lock_id = manual[slot]
        local explicit_item = lock_id and item_for_id(lock_id)
        if explicit_item and slot_from_item(explicit_item) == slot and
            EquipmentRules60.item_allowed(profile, explicit_item, slot) then
            lists[slot] = {{gear_id = tostring(lock_id), item = explicit_item, manual = true,
                quality = quality_score(explicit_item, profile), score = 0}}
        else
            local shortlisted, seen = {}, {}
            local function add(entry)
                if not entry or seen[entry.gear_id] then return end
                seen[entry.gear_id] = true
                shortlisted[#shortlisted + 1] = entry
            end
            -- Always evaluate the equipped and last played weapon; neither
            -- outranks a larger *number of achievable penances*.
            for _, raw in ipairs({tostring(equipped[slot] or ""),
                tostring(source_gear[slot] or "")}) do
                local id = raw ~= "" and raw or nil
                local item = id and item_for_id(id)
                if item and slot_from_item(item) == slot and
                    EquipmentRules60.item_allowed(profile, item, slot) then
                    local quality = quality_score(item, profile)
                    local score = planner.weapon_score(item, profile, desired, quality, accuracy)
                    add({gear_id = tostring(id), item = item, score = score, quality = quality,
                        source_preferred = tostring(source_gear[slot] or "") == tostring(id)})
                end
            end
            -- HOTFIX41: previous code used parent_pattern without the _m suffix
            -- and could never consider a better owned mark of the same family.
            -- Keep bounded candidate count, but admit different canonical marks.
            local seen_templates, per_family = {}, {}
            local function identity_for(entry)
                local item = entry and entry.item
                local canonical = mod.penance_weapon_meta and
                    mod.penance_weapon_meta.identity(item)
                local family = tostring(item and (item.parent_pattern or item.weapon_template)
                    or entry.gear_id):gsub("_m%d+$", "")
                return canonical or tostring(entry.gear_id), family
            end
            for _, entry in ipairs(shortlisted) do
                local id, family = identity_for(entry)
                if not seen_templates[id] then
                    seen_templates[id] = true
                    per_family[family] = (per_family[family] or 0) + 1
                end
            end
            local added = 0
            for _, entry in ipairs(list) do
                if added >= MAX_WEAPON_CHOICES_PER_SLOT then break end
                local id, family = identity_for(entry)
                if not seen_templates[id] and (per_family[family] or 0) < 2 then
                    add(entry)
                    seen_templates[id] = true
                    per_family[family] = (per_family[family] or 0) + 1
                    added = added + 1
                end
            end
            -- Always evaluate a REAL owned Voidstrike for Psyker fast headshots.
            if slot == "slot_secondary" and archetype_name(profile) == "psyker" and runtime
                and runtime.completed_by_id and runtime.completed_by_id.fast_headshot_3 == false
                and (not runtime.is_blocked_by_id or runtime.is_blocked_by_id.fast_headshot_3 ~= true) then
                for _, entry in ipairs(list) do
                    local name = tostring(entry.item and
                        (entry.item.parent_pattern or entry.item.weapon_template or "")):lower()
                    if name:find("forcestaff_p4", 1, true) or name:find("voidstrike", 1, true) then
                        add(entry)
                        break
                    end
                end
            end
            -- Do not let low-ammo shotgun be excluded by raw quality sorting.
            if slot == "slot_secondary" and accuracy then
                for _, entry in ipairs(list) do
                    local name = tostring(entry.item and (entry.item.parent_pattern or "")):lower()
                    if name:find("shotgun", 1, true) then add(entry); break end
                end
            end
            if #shortlisted == 0 and equipped[slot] then
                local id = tostring(equipped[slot])
                local item = item_for_id(id)
                if EquipmentRules60.item_allowed(profile, item, slot) then
                    add({gear_id = id, item = item, score = 0})
                end
            end
            lists[slot] = shortlisted
        end
    end
    return lists, manual
end

local function initialize_auto_gear_baseline(preset)
    if type(preset) ~= "table" then return end
    if type(preset.penance_advisor_auto_weapons) ~= "table" then
        preset.penance_advisor_auto_weapons = {}
        for _, slot in ipairs(WEAPON_SLOTS) do
            if (preset.loadout or {})[slot] then
                preset.penance_advisor_auto_weapons[slot] = tostring(preset.loadout[slot])
            end
        end
    end
    if type(preset.penance_advisor_auto_curios) ~= "table" then
        preset.penance_advisor_auto_curios = {}
        for _, slot in ipairs(CURIO_SLOTS) do
            if (preset.loadout or {})[slot] then
                preset.penance_advisor_auto_curios[slot] = tostring(preset.loadout[slot])
            end
        end
    end
end

-- HOTFIX40: Curio primary KIND strictly outranks godroll/rank/perks.
-- Sort the entire OWNED pool for the 3 available slots, not each slot against
-- its previous item with an arbitrary "improvement" margin.
local curio_policy = mod.penance_curio_policy
local function select_curios(profile, preset)
    local manual = detect_manual_slots(preset, "curio", CURIO_SLOTS)
    local owned = transient.inventory or {}
    local accessible, legal_owned = {}, {}
    for _, slot in ipairs(CURIO_SLOTS) do
        if EquipmentRules60.slot_unlocked(profile, slot) then
            accessible[#accessible + 1] = slot
        end
    end
    for id, item in pairs(owned) do
        if item and item.item_type == "GADGET" then
            for _, slot in ipairs(accessible) do
                if EquipmentRules60.item_allowed(profile, item, slot) then
                    legal_owned[tostring(id)] = item
                    break
                end
            end
        end
    end
    local clean_manual, used_manual = {}, {}
    for _, slot in ipairs(accessible) do
        local id = manual[slot] and tostring(manual[slot])
        if id and not used_manual[id] and
            EquipmentRules60.item_allowed(profile, legal_owned[id], slot) then
            clean_manual[slot] = id
            used_manual[id] = true
        end
    end
    local equipped = (preset and preset.loadout) or {}
    local choices = curio_policy and curio_policy.select(legal_owned, profile, accessible, clean_manual, equipped) or {}
    local changes = {}
    for _, slot in ipairs(CURIO_SLOTS) do
        local target = choices[slot]
        local current_id = gear_id_of(equipped[slot]) or equipped[slot]
        local known_current = current_id and owned[tostring(current_id)] or nil
        if current_id and EquipmentRules60.must_clear_saved(profile, known_current, slot) then
            changes[slot] = {clear = true, reason = "locked_or_illegal_curio"}
        elseif target and tostring(current_id or "") ~= tostring(target) and
            EquipmentRules60.item_allowed(profile, legal_owned[target], slot) then
            local desc = curio_policy.describe(legal_owned[target], profile, target)
            changes[slot] = {
                gear_id = target, kind = desc and desc.kind,
                primary_value = desc and desc.primary_value,
                tier_iv_perks = desc and desc.t4_count or 0,
                ready_3_t4 = desc and desc.full_t4 or false,
            }
        end
    end
    return changes, clean_manual
end

-- HOTFIX75: repair only our own managed Pokuty preset, never ordinary presets
-- or already-equipped backend gear. A complete owned inventory is required
-- before interpreting missing IDs as invalid. Locked Curio slots can be
-- cleared even before the first inventory fetch.
local function repair_illegal_managed_slots60(profile)
    local id, preset = find_managed_preset(profile)
    if not id or type(preset) ~= "table" or type(preset.loadout) ~= "table" then return 0 end
    if not EquipmentRules60.current_level(profile) then return 0 end
    local changes
    if transient.inventory_ready and type(transient.inventory) == "table" then
        local ordinary = last_regular_preset(profile, true)
        changes = EquipmentRules60.plan_managed_repair(profile, preset.loadout,
            transient.inventory, profile.loadout_item_ids,
            ordinary and ordinary.loadout, false, true)
        if type(changes) ~= "table" then return 0 end
    else
        changes = {}
        for _, slot in ipairs(CURIO_SLOTS) do
            local old = gear_id_of(preset.loadout[slot]) or preset.loadout[slot]
            if old and not EquipmentRules60.slot_unlocked(profile, slot) then
                changes[#changes + 1] = {slot = slot, clear = true,
                    previous = tostring(old), reason = "slot_locked_without_inventory"}
            end
        end
    end
    local count = 0
    for _, change in ipairs(changes) do
        local target = not change.clear and change.gear_id or nil
        local ok, result = pcall(ProfileUtils.save_item_id_for_profile_preset,
            id, change.slot, target)
        local observed = gear_id_of(preset.loadout[change.slot]) or preset.loadout[change.slot]
        if ok and result ~= false and tostring(observed or "") == tostring(target or "") then
            local is_curio = change.slot:match("^slot_attachment_") ~= nil
            local auto = is_curio and preset.penance_advisor_auto_curios
                or preset.penance_advisor_auto_weapons
            local manual = is_curio and preset.penance_advisor_manual_curios
                or preset.penance_advisor_manual_weapons
            if type(auto) == "table" then auto[change.slot] = nil end
            if type(manual) == "table" then manual[change.slot] = nil end
            count = count + 1
            mod:info("SMART POKUTY LEGAL75 [saved-repair] slot=%s previous=%s replacement=%s reason=%s level=%s preset-only",
                tostring(change.slot), tostring(change.previous), tostring(target),
                tostring(change.reason), tostring(EquipmentRules60.current_level(profile)))
        else
            mod:warning("SMART POKUTY LEGAL75 [saved-repair-failed] slot=%s reason=%s",
                tostring(change.slot), tostring(change.reason))
        end
    end
    if count > 0 then
        queue_save()
        state.force_refresh = true
        transient.last_observed = nil
        transient.last_applied = nil
        transient.prepare_coroutine = nil
        transient.proposal = nil
    end
    return count
end

local function saved_nodes_from_preset(preset)
    return type(preset) == "table" and type(preset.talents) == "table" and preset.talents or {}
end

local function selection_equal(left, right)
    for k, v in pairs(left or {}) do if right[k] ~= v then return false end end
    for k, v in pairs(right or {}) do if left[k] ~= v then return false end end
    return true
end

local function start_async_inventory(profile)
    if transient.inventory_fetching or inventory_open() or better_inventory_weapon_automation_busy() then
        return false
    end
    local t = now()
    if t < transient.inventory_next_retry or t - transient.inventory_last_attempt < MIN_GEAR_FETCH_GAP then
        return false
    end
    local service = Managers and Managers.data_service and Managers.data_service.gear
    local cid = character_id(profile)
    if not cid or not service or type(service.fetch_inventory) ~= "function" then return false end
    transient.inventory_last_attempt = t
    transient.inventory_generation = transient.inventory_generation + 1
    local generation = transient.inventory_generation
    local ok, promise = pcall(service.fetch_inventory, service, cid)
    if not ok or not promise or type(promise.next) ~= "function" then
        transient.inventory_next_retry = t + 60
        return false
    end
    transient.inventory_fetching = true
    promise:next(function(items)
        transient.inventory_fetching = false
        if generation ~= transient.inventory_generation or transient.character_id ~= cid then return end
        if type(items) ~= "table" then
            transient.inventory_next_retry = now() + 60
            return
        end
        local result = {}
        local collection = type(items.items) == "table" and items.items or items
        for key, item in pairs(collection) do
            if type(item) == "table" and slot_from_item(item) then
                local id = gear_id_of(item) or key
                if id then result[tostring(id)] = item end
            end
        end
        if next(result) == nil then
            transient.inventory_next_retry = now() + 60
            return
        end
        local inventory_words = {}
        for id, item in pairs(result) do
            inventory_words[#inventory_words + 1] = tostring(id) .. ":" ..
                tostring(item.parent_pattern or item.weapon_template or "") .. ":" ..
                tostring(item.rarity or "") .. ":" ..
                (item.item_type == "GADGET" and
                    (curio_policy and curio_policy.inventory_fingerprint(item) or "") or "")
        end
        table.sort(inventory_words)
        local value_hash = 17
        for _, word in ipairs(inventory_words) do
            for i = 1, #word do
                value_hash = (value_hash * 31 + word:byte(i)) % 2147483647
            end
        end
        transient.inventory_signature = tostring(value_hash) .. ":" .. tostring(#inventory_words)
        transient.inventory = result
        inventory_snapshot = result
        transient.inventory_ready = true
        transient.inventory_snapshot_at = now()
        transient.last_observed = nil
        transient.last_applied = nil
        transient.pending_since = now()
        mod:debug("Smart Pokuty: inventory snapshot ready, %d weapon entries", (function()
            local n = 0; for _ in pairs(result) do n = n + 1 end; return n
        end)())
    end):catch(function(err)
        if generation == transient.inventory_generation then
            transient.inventory_fetching = false
            transient.inventory_next_retry = now() + 60
            transient.last_error = "inventory_fetch_failed"
        end
    end)
    return true
end

local function existing_plan_score(profile, preset, runtime, layout, specialization)
    local owned_items = {}
    for _, slot in ipairs(WEAPON_SLOTS) do
        local id = (preset.loadout or {})[slot]
        local item = id and item_for_id(id)
        if item then owned_items[slot] = item end
    end
    -- Re-evaluate the actual saved talents and items against CURRENT incomplete
    -- penances. Comparing against state.last_plan was stale after player edits
    -- or a mission and could discard a genuinely better proposal.
    local result = planner.evaluate_selection(profile, runtime, owned_items, layout,
        specialization, mod.applicability, saved_nodes_from_preset(preset), transient.inventory)
    local quality = 0
    for _, item in pairs(owned_items) do
        quality = quality + math.min(15, (tonumber(quality_score(item, profile)) or 0) / 2000)
    end
    result.combat = (result.combat or 0) + quality
    return result
end

-- Compare against the actual saved loadout. Small progress-driven score
-- changes alone do not justify rewriting a useful managed preset.
local function should_accept_candidate(existing, candidate, has_curio_changes, managed_version, has_signature)
    local practical_gain=(candidate.practical or 100*(candidate.count or 0))
        -(existing.practical or 100*(existing.count or 0))
    if practical_gain>=12 then return true end
    if practical_gain<0 then return false end
    if (candidate.count or 0) ~= (existing.count or 0) then
        return (candidate.count or 0) > (existing.count or 0)
    end
    if has_curio_changes then return true end
    local combat_gain = (candidate.combat or 0) - (existing.combat or 0)
    if combat_gain>=-MEANINGFUL_COMBAT_GAIN and (candidate.penance_support or 0)>(existing.penance_support or 0) then
        return true
    end
    if combat_gain < -0.01 then return false end
    if combat_gain > MEANINGFUL_COMBAT_GAIN then return true end
    local survival_gain = (candidate.survival or 0) - (existing.survival or 0)
    if math.abs(combat_gain) < 1 and survival_gain > 2 then return true end
    if (tonumber(managed_version) or 0) < MANAGED_VERSION or not has_signature then
        return combat_gain >= 1 or (math.abs(combat_gain) < 1 and survival_gain > 0)
    end
    return false
end
API.should_accept_candidate = should_accept_candidate
API.managed_display_name = managed_display_name

local function points_in_saved_talents(nodes)
    local used = 0
    for _, v in pairs(type(nodes) == "table" and nodes or {}) do
        if v == true then used = used + 1
        elseif type(v) == "number" and v > 0 then used = used + math.floor(v) end
    end
    return used
end

local function improvement_is_meaningful(profile, preset, runtime, proposal)
    if not proposal or not proposal.rating then return true end
    local saved = saved_nodes_from_preset(preset)
    local selected = proposal.selected or {}
    -- HOTFIX65: level-up can introduce a genuinely NEW talent point even if
    -- the change does not clear the DPS/survival hysteresis. Only upgrade a
    -- strictly higher verified allocation; never erase a well-built preset.
    local before = points_in_saved_talents(saved)
    local after = points_in_saved_talents(selected)
    local spent = tonumber(proposal.diagnostics and proposal.diagnostics.point_spent)
    local budget = tonumber(proposal.diagnostics and proposal.diagnostics.point_budget)
    if not selection_equal(saved, selected) and after > before
        and spent and spent > before and (not budget or spent <= budget) then
        return true
    end
    local existing = existing_plan_score(profile, preset, runtime,
        main_layout(profile), specialization_layout(profile))
    return should_accept_candidate(existing, proposal.rating,
        next(proposal.curio_changes or {}) ~= nil,
        preset.penance_advisor_version, preset.penance_advisor_last_signature ~= nil)
end

local function build_proposal(profile, managed_id, preset, runtime, key)
    local layout = main_layout(profile)
    if not layout then return nil, "layout_missing" end
    local spec = specialization_layout(profile)
    local lists, manual = select_weapons(profile, preset, runtime)
    local curio_changes, manual_curios = select_curios(profile, preset)
    local melee = lists.slot_primary or {}
    local ranged = lists.slot_secondary or {}
    if #melee == 0 then melee = {false} end
    if #ranged == 0 then ranged = {false} end
    local winning, winning_score, tried = nil, nil, 0
    -- HOTFIX31: rank candidate pairs by penance-aware weapon score.
    -- Evaluate at most 18 full talent trees; bounded Lua heap/coroutine. 
    -- Candidate scores already prioritize achievable penances, not only Power.
    local candidate_pairs = {}
    for _, first in ipairs(melee) do
        for _, second in ipairs(ranged) do
            candidate_pairs[#candidate_pairs + 1] = {
                first = first, second = second,
                score = (first and first.score or 0) + (second and second.score or 0),
                key = tostring(first and first.gear_id or "") .. ":" .. tostring(second and second.gear_id or ""),
            }
        end
    end
    table.sort(candidate_pairs, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.key < b.key
    end)
    for pair_index = 1, math.min(#candidate_pairs, MAX_PAIR_EVALUATIONS) do
            local first, second = candidate_pairs[pair_index].first, candidate_pairs[pair_index].second
            local choices, items = {}, {}
            if first then choices.slot_primary = first; if first.item then items.slot_primary = first.item end end
            if second then choices.slot_secondary = second; if second.item then items.slot_secondary = second.item end end
            local selected, result = planner.plan(profile, runtime, items, layout, spec,
                mod.applicability, TalentLayoutParser,
                {yield_per_point = true, available_items = transient.inventory})
            tried = tried + 1
            if selected then
                -- Equipment contributes to final damage and control scoring.
                local weapon_meta = planner.equipment_score(items, profile)
                local rating = {
                    count = result.class_actionable_penances or 0,
                    practical = result.practical_objective_score,
                    penance_support = result.penance_support,
                    time = result.completion_time_proxy or 0,
                    reward = result.penance_priority_total or 0,
                    -- A bounded quality tie-break distinguishes weapon copies.
                    combat = (result.combat_score or 0) + (weapon_meta.offense or 0) +
                        math.min(15, (tonumber(first and first.quality) or 0) / 2000) +
                        math.min(15, (tonumber(second and second.quality) or 0) / 2000),
                    survival = (result.survival_score or 0) + (weapon_meta.survival or 0),
                    extra_count = result.other_actionable_penances or 0,
                    source_bonus = (first and first.source_preferred and 1 or 0) +
                        (second and second.source_preferred and 1 or 0),
                }
                if planner.better_score(rating, winning_score) then
                    winning_score = rating
                    winning = {key = key, managed_id = managed_id,
                        character_id = character_id(profile), selected = selected,
                        choices = choices, manual = manual,
                        curio_changes = curio_changes, manual_curios = manual_curios,
                        rating = rating, diagnostics = result}
                end
            elseif not winning then
                transient.last_error = result and result.error or "invalid_candidate"
            end
            coroutine.yield()
    end
    if not winning then return nil, transient.last_error or "all_equipment_candidates_invalid" end
    winning.diagnostics.candidate_builds_tested = tried
    winning.diagnostics.weapon_meta_version = mod.penance_weapon_meta and
        mod.penance_weapon_meta.version or "none"
    winning.diagnostics.offense_is_measured_dps = false
    winning.diagnostics.selected_rank = 1
    -- Do not thrash the slot to gain negligible DPS or cosmetics changes.
    if not improvement_is_meaningful(profile, preset, runtime, winning) then
        winning.skipped_by_hysteresis = true
    end
    return winning
end

local function apply_proposal(profile, managed_id, preset, proposal)
    if not proposal or not preset or not is_social_hub() or inventory_open() or
        better_inventory_weapon_automation_busy() or transient.inventory_fetching then return false end
    local active, active_known = active_preset_id()
    if not active_known then return false end
    local managed_active = active ~= nil and tostring(active) == tostring(managed_id)
    -- Selected builds remain protected unless AUTO_ADAPT_ACTIVE is explicitly enabled.
    if managed_active and not Dynamic.active_edit_enabled() then return false end
    if transient.active_apply_inflight then return false end
    if not profile or character_id(profile) ~= proposal.character_id then return false end
    if tostring(preset.id) ~= tostring(managed_id) or preset.penance_advisor_managed ~= true then return false end
    if type(ProfileUtils.save_talent_nodes_for_profile_preset) ~= "function" then return false end
    -- HOTFIX39: recheck game-rule legality on the exact live profile/layout
    -- before modifying even the INACTIVE Pokuty preset.
    local legal, legal_reason = planner.verify_proposal(profile, proposal.selected,
        proposal.diagnostics, main_layout(profile), specialization_layout(profile))
    if not legal then
        transient.last_error = "illegal_talent_proposal:" .. tostring(legal_reason)
        -- Fail closed and throttle retries: do not log this every frame.
        transient.failed_key = proposal.key
        transient.retry_at = now() + 90
        transient.pending_since = now()
        transient.proposal = nil
        mod:warning("Smart Pokuty: refused invalid talent build: %s", tostring(legal_reason))
        return false
    end
    local current = saved_nodes_from_preset(preset)
    local talents_changed = not selection_equal(current, proposal.selected)
    local pending_weapons = {}
    local weapon_replanning_allowed =
        preset.penance_advisor_weapon_plan_initialized == false
        or mod:get("penance_allow_weapon_changes") == true
    if not weapon_replanning_allowed then
        for slot, entry in pairs(proposal.choices or {}) do
            local saved = gear_id_of((preset.loadout or {})[slot]) or (preset.loadout or {})[slot]
            if entry.gear_id and tostring(entry.gear_id) ~= tostring(saved or "") then
                transient.last_error = "HOTFIX95:locked_weapon_change_refused:" .. tostring(slot)
                return false
            end
        end
    end
    for slot, entry in pairs(proposal.choices) do
        if entry.gear_id and not entry.locked and not EquipmentRules60.item_allowed(profile,
            item_for_id(entry.gear_id), slot) then
            transient.last_error = "illegal_weapon_candidate:" .. tostring(slot)
            return false
        end
        local preset_id = gear_id_of((preset.loadout or {})[slot]) or (preset.loadout or {})[slot]
        if entry.gear_id and tostring(preset_id or "") ~= tostring(entry.gear_id) then
            pending_weapons[#pending_weapons + 1] = {slot = slot, gear_id = entry.gear_id}
        end
    end
    for slot, entry in pairs(proposal.curio_changes or {}) do
        if entry.clear == true then
            local previous_id = gear_id_of((preset.loadout or {})[slot]) or (preset.loadout or {})[slot]
            local previous = previous_id and item_for_id(previous_id) or nil
            if previous_id and EquipmentRules60.must_clear_saved(profile, previous, slot) then
                pending_weapons[#pending_weapons + 1] = {slot = slot, clear = true}
            end
        elseif entry.gear_id then
            if not EquipmentRules60.item_allowed(profile, item_for_id(entry.gear_id), slot) then
                transient.last_error = "illegal_curio_candidate:" .. tostring(slot)
                return false
            end
            pending_weapons[#pending_weapons + 1] = {slot = slot, gear_id = entry.gear_id}
        end
    end
    table.sort(pending_weapons, function(a,b) return a.slot < b.slot end)
    local function finalize()
        if state.last_runtime and tostring(active_preset_id()) == tostring(managed_id)
            and (Dynamic.mode() == "AUTO_SWITCH_MANAGED" or Dynamic.mode() == "AUTO_ADAPT_ACTIVE") then
            transient.last_activation_stamp = activation_stamp(profile, state.last_runtime)
        end
        if not talents_changed and #pending_weapons == 0 then
            local changed_pins = not selection_equal(preset.penance_advisor_manual_weapons or {}, proposal.manual or {}) or
                not selection_equal(preset.penance_advisor_manual_curios or {}, proposal.manual_curios or {})
            preset.penance_advisor_manual_weapons = shallow_copy(proposal.manual)
            preset.penance_advisor_manual_curios = shallow_copy(proposal.manual_curios)
            local newly_frozen = preset.penance_advisor_weapon_plan_initialized == false
            preset.penance_advisor_weapon_plan_initialized = true
            if changed_pins or newly_frozen then queue_save() end
            preset.penance_advisor_version = MANAGED_VERSION
            preset.penance_advisor_last_signature = proposal.key
            transient.last_applied = proposal.key
            transient.last_error = nil
            transient.failed_key = nil
            transient.skipped_unchanged = transient.skipped_unchanged + 1
            return true
        end
        local auto = shallow_copy(preset.penance_advisor_auto_weapons)
        for slot, entry in pairs(proposal.choices) do
            if entry.manual then auto[slot] = nil else auto[slot] = entry.gear_id end
        end
        preset.penance_advisor_auto_weapons = auto
        preset.penance_advisor_manual_weapons = shallow_copy(proposal.manual)
        preset.penance_advisor_manual_curios = shallow_copy(proposal.manual_curios)
        local auto_curios = shallow_copy(preset.penance_advisor_auto_curios)
        for _, change in ipairs(pending_weapons) do
            if change.slot:match("^slot_attachment_[123]$") then
                auto_curios[change.slot] = change.clear and nil or change.gear_id
            end
        end
        preset.penance_advisor_auto_curios = auto_curios
        -- The save can alter preset.loadout. Mark the current effective signature as done
        -- so the next update does not rebuild purely because our own gear changed.
        local fresh_signature = proposal.key
        local live_runtime = state.last_runtime
        if live_runtime then fresh_signature = optimizer_key(profile, preset, live_runtime) end
        preset.penance_advisor_last_signature = fresh_signature
        transient.last_observed = fresh_signature
        transient.pending_key = fresh_signature
        preset.penance_advisor_version = MANAGED_VERSION
        preset.penance_advisor_weapon_plan_initialized = true
        queue_save()
        transient.last_applied = fresh_signature
        transient.last_error = nil
        transient.failed_key = nil
        transient.actual_updates = transient.actual_updates + 1
        transient.last_write_at_by_character[proposal.character_id] = now()
        local summary_weapons = {}
        for slot, entry in pairs(proposal.choices) do
            summary_weapons[slot] = {gear_id = entry.gear_id, score = entry.score, manual = entry.manual == true}
        end
        state.last_plan = {
            managed_id = managed_id, character_id = character_id(profile),
            archetype = archetype_name(profile), updated_at = now(),
            point_budget = proposal.diagnostics.point_budget,
            points_spent = proposal.diagnostics.point_spent,
            mapped_penances = proposal.diagnostics.mapped_penances,
            unmapped_penances = proposal.diagnostics.unmapped_penances,
            unknown_setup_penances = proposal.diagnostics.unknown_setup_penances,
            simultaneously_actionable_penances = proposal.diagnostics.simultaneously_actionable_penances,
            class_actionable_penances = proposal.diagnostics.class_actionable_penances,
            enabled_penances = proposal.diagnostics.enabled_penances,
            tested_builds = proposal.diagnostics.candidate_builds_tested,
            expertise_budget = proposal.diagnostics.expertise_budget,
            expertise_spent = proposal.diagnostics.expertise_spent,
            progression = proposal.diagnostics.progression,
            weapons = summary_weapons,
            combat_score = proposal.rating and proposal.rating.combat or 0,
            survival_score = proposal.rating and proposal.rating.survival or 0,
            other_actionable_penances = proposal.rating and proposal.rating.extra_count or 0,
            curios = (function()
                local details = {}
                for _, slot in ipairs(CURIO_SLOTS) do
                    local id = (proposal.curio_changes[slot] and proposal.curio_changes[slot].gear_id)
                        or gear_id_of((preset.loadout or {})[slot]) or (preset.loadout or {})[slot]
                    if id and curio_policy then
                        local d = curio_policy.describe(item_for_id(id), profile, id)
                        if d then details[slot] = {id = tostring(id), kind = d.kind,
                            value = d.primary_value, tier_iv = d.t4_count,
                            full_t4 = d.full_t4, godroll = d.godroll} end
                    end
                end
                return details
            end)(),
        }
        state.last_targets = {}
        for i = 1, math.min(12, #(proposal.diagnostics.progression or {})) do
            state.last_targets[#state.last_targets + 1] = proposal.diagnostics.progression[i].talent
        end
        queue_save()
        mod:info("SMART POKUTY PRESET 4.7.10.82 [updated] preset=%s points=%d used=%d weapon_changes=%d unmapped=%d",
            tostring(managed_id), proposal.diagnostics.point_budget, proposal.diagnostics.point_spent,
            #pending_weapons, proposal.diagnostics.unmapped_penances)
        return true
    end
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    if not version_ok or not enabled() then return false end
    if Dynamic.mode() == "MANUAL" and not transient.manual_apply_once then
        transient.last_error = "BUILD_PROPOSAL_READY"
        return false
    end
    local native_mode = Dynamic.mode() == "AUTO_ADAPT_ACTIVE" or
        (Dynamic.mode() == "AUTO_SWITCH_MANAGED" and not managed_active)
    if native_mode then
        local accepted, reason = Dynamic.begin(profile, managed_id, preset, proposal,
            pending_weapons, version, finalize)
        transient.last_error = accepted and nil or reason
        return accepted
    end
    local saved, reason = Dynamic.save_verified(profile, managed_id, preset,
        proposal.selected, pending_weapons, version)
    if not saved then transient.last_error = reason; return false end
    transient.manual_apply_once = false
    return finalize()
end

local function definition_contains(definition, needle)
	local id = definition and definition.id or ""
	local stat = definition and definition.stat_name or ""
	return tostring(id):find(needle, 1, true) ~= nil or tostring(stat):find(needle, 1, true) ~= nil
end

desired_weapon_scores = function(runtime, profile)
    local scores = {}
    local app = mod.applicability
    for id, definition in pairs(runtime and runtime.definitions or {}) do
        if runtime.completed_by_id[id] ~= true and runtime.is_blocked_by_id[id] ~= true then
            local pattern = app and app.weapon_pattern_for_definition and
                app.weapon_pattern_for_definition(definition)
            -- HOTFIX41: source gear candidates must prioritize CLASS penances.
            -- Generic weapon challenges cannot crowd class goals off the bounded
            -- 18-pair shortlist; they remain a later, tertiary-plus tie-break.
            local class_goal = app and app.archetype_for_definition and
                app.archetype_for_definition(definition) == archetype_name(profile)
            if pattern and class_goal then
                local weight = definition_score(runtime, id)
                scores[pattern] = (scores[pattern] or 0) + weight
            end
        end
    end
    return scores
end

quality_score = function(item, profile)
    local score = 0
    local checker = type(get_mod) == "function" and get_mod("god_stat_checker")
    if checker and type(checker.get_verdict_for_archetype) == "function" then
        local ok, verdict = pcall(checker.get_verdict_for_archetype, item, archetype_name(profile))
        if ok and type(verdict) == "table" then
            if verdict.status == "god" then score = score + 30000
            elseif verdict.status == "god_alt" then score = score + 20000
            elseif verdict.better_mark ~= nil then score = score + 10000 end
        end
    end
    if type(Items.expertise_level) == "function" then
        local ok, level = pcall(Items.expertise_level, item, true)
        if ok then score = score + (tonumber(level) or 0) * 10 end
    end
    return score + (tonumber(item and item.rarity) or 0)
end

local function refresh_runtime(player)
	if not player or not mod.cache_builder then
		return nil
	end
	local ok, runtime = pcall(mod.cache_builder.rebuild, player)
	if ok and type(runtime) == "table" then
		state.last_runtime = runtime
		return runtime
	end
	return state.last_runtime
end

local function activate_saved_if_requested(profile, managed_id, preset, runtime, key)
    local mode = Dynamic.mode()
    if mode ~= "AUTO_SWITCH_MANAGED" and mode ~= "AUTO_ADAPT_ACTIVE" then return false end
    if tostring(active_preset_id()) == tostring(managed_id) then return false end
    local stamp = activation_stamp(profile, runtime)
    if transient.last_activation_stamp == stamp then return false end
    local score = existing_plan_score(profile, preset, runtime, main_layout(profile), specialization_layout(profile))
    if (score.count or 0) <= 0 then return false end
    local proof, reason = planner.verify_saved_selection(profile, saved_nodes_from_preset(preset),
        main_layout(profile), specialization_layout(profile))
    if not proof then transient.last_error = reason; return false end
    local proposal = {key = key, managed_id = managed_id, character_id = character_id(profile),
        selected = shallow_copy(preset.talents), choices = {}, curio_changes = {}, manual = {},
        manual_curios = {}, diagnostics = proof, rating = score}
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    if not version_ok then return false end
    local accepted, native_reason = Dynamic.begin(profile, managed_id, preset, proposal, {}, version, function()
        transient.last_activation_stamp = stamp
        transient.last_error = nil
    end)
    transient.last_error = accepted and nil or native_reason
    return accepted
end

local function prepare_managed_preset(player, profile, runtime, dt)
    if not enabled() or not is_social_hub() or inventory_open()
        or better_inventory_weapon_automation_busy() then return end
    -- Preserve the original selected-preset protection in every mode except
    -- the explicit AUTO_ADAPT_ACTIVE opt-in.
    local active_id, active_known = active_preset_id()
    if not active_known then return end
    ensure_ordinary_baseline66(profile)
    local owned_id = select(1, find_managed_preset(profile))
    if owned_id and tostring(active_id) == tostring(owned_id) and not Dynamic.active_edit_enabled() then
        transient.prepare_coroutine = nil
        transient.proposal = nil
        transient.last_observed = nil
        transient.last_error = "managed_selected_manual_update_deferred"
        return
    end
    local manager = Managers and Managers.achievements
    -- Explicit read instead of relying on achievement cache's default values.
    if not manager or not manager.player_states or type(manager._players) ~= "table" or
        not player or type(player.local_player_id) ~= "function" then return end
    local ok_id, local_id = pcall(player.local_player_id, player)
    if not ok_id then return end
    local ach = manager._players[local_id]
    if not ach or ach.state ~= manager.player_states.ready or ach.remote or
        type(ach.completed) ~= "table" or not runtime or
        type(runtime.definitions) ~= "table" or next(runtime.definitions) == nil then return end
    local cid = character_id(profile)
    local t = now()
    if transient.active_apply_inflight then return end
    if not transient.inventory_ready then
        start_async_inventory(profile)
        return
    end
    -- Never retire/delete an owned preset when penances complete or Smart Pokuty
    -- is switched OFF. User-created and previously generated slots are sacred.
    ensure_ordinary_baseline66(profile)
    local managed_id, preset = ensure_managed_preset(profile)
    if not managed_id or not preset then return end
    ensure_managed_last66(profile)
    sync_last_ordinary_cosmetics66(profile, managed_id, preset)
    initialize_auto_gear_baseline(preset)
    -- Refresh the cached gear list rarely, never while I or other inventory views are open.
    -- A newly selected unknown gear id is also a reason to request a fresh snapshot.
    local missing_manual_item = false
    for _, slot in ipairs({"slot_primary", "slot_secondary"}) do
        local id = type(preset.loadout) == "table" and preset.loadout[slot] or nil
        if id and transient.inventory_ready and not item_for_id(id) then
            missing_manual_item = true
        end
    end
    if transient.inventory_ready and (t - transient.inventory_snapshot_at > INVENTORY_RECHECK_SECONDS or missing_manual_item) then
        if t - transient.inventory_last_attempt >= MIN_GEAR_FETCH_GAP then
            transient.inventory_ready = false
            transient.inventory_next_retry = 0
        end
    end
    -- An inventory TTL expiration must fetch fresh gear even if the talent
    -- fingerprint did not change. Otherwise an unchanged plan short-circuits
    -- forever and a newly acquired weapon/curio can never be considered.
    if not transient.inventory_ready then
        start_async_inventory(profile)
        return
    end
    local key = optimizer_key(profile, preset, runtime)
    if key ~= transient.last_observed then
        transient.failed_key = nil
        transient.last_observed = key
        transient.pending_key = key
        transient.pending_since = t
        transient.prepare_coroutine = nil
        transient.proposal = nil
    end
    if transient.last_applied == key or preset.penance_advisor_last_signature == key then
        activate_saved_if_requested(profile, managed_id, preset, runtime, key)
        return
    end
    if transient.failed_key == key and t < transient.retry_at then return end
    if t - transient.pending_since < DEBOUNCE_AFTER_UI or
       t - transient.ui_closed_at < DEBOUNCE_AFTER_UI then return end
    if transient.active_apply_inflight then return end
    if transient.proposal then
        if Dynamic.mode() == "MANUAL" and not transient.manual_apply_once then
            transient.last_error = "BUILD_PROPOSAL_READY"
            return
        end
        if transient.proposal.key == key then
            if transient.proposal.skipped_by_hysteresis then
                -- Even when a proposed build is not worth changing, manual slot
                -- edits must be committed as sticky preferences. Otherwise the
                -- next refresh could override the second user-made change.
                local pins_changed = not selection_equal(preset.penance_advisor_manual_weapons or {}, transient.proposal.manual or {}) or
                    not selection_equal(preset.penance_advisor_manual_curios or {}, transient.proposal.manual_curios or {})
                preset.penance_advisor_manual_weapons = shallow_copy(transient.proposal.manual)
                preset.penance_advisor_manual_curios = shallow_copy(transient.proposal.manual_curios)
                local newly_frozen = preset.penance_advisor_weapon_plan_initialized == false
                preset.penance_advisor_weapon_plan_initialized = true
                if pins_changed or newly_frozen then queue_save() end
                preset.penance_advisor_last_signature = key
                transient.last_applied = key
                transient.proposal = nil
                transient.skipped_unchanged = transient.skipped_unchanged + 1
                activate_saved_if_requested(profile, managed_id, preset, runtime, key)
            elseif t - (tonumber(transient.last_write_at_by_character[cid]) or -100000) >= MIN_WRITE_INTERVAL then
                if apply_proposal(profile, managed_id, preset, transient.proposal) then
                    transient.proposal = nil
                end
            end
        else
            transient.proposal = nil
        end
        return
    end
    -- Pause planning BEFORE reaching Stingray's fixed 1 GiB Lua heap.
    -- The other inventory automation continues; no account writes are made here.
    if t < (tonumber(transient.low_memory_until) or 0) then return end
    local heap = lua_heap_kb()
    if heap then
        transient.last_heap_kb = heap
        transient.peak_heap_kb = math.max(transient.peak_heap_kb or 0, heap)
        if heap >= LUA_SOFT_HEAP_KB then
            transient.prepare_coroutine = nil
            transient.proposal = nil
            transient.low_memory_until = t + LOW_MEMORY_PAUSE_SECONDS
            transient.last_error = "lua_heap_pressure"
            if t - transient.last_memory_log_at >= 60 then
                transient.last_memory_log_at = t
                mod:warning("SMART POKUTY HOTFIX31 memory pause heap_kb=%.0f soft_kb=%d critical_kb=%d seconds=%d",
                    heap, LUA_SOFT_HEAP_KB, LUA_CRITICAL_HEAP_KB, LOW_MEMORY_PAUSE_SECONDS)
            end
            return
        end
    end
    if not transient.prepare_coroutine then
        -- One coroutine per fingerprint, NEVER per inventory opening / update tick.
        local snapshot_runtime = runtime
        transient.prepare_key = key
        transient.calculations = transient.calculations + 1
        transient.prepare_coroutine = coroutine.create(function()
            return build_proposal(profile, managed_id, preset, snapshot_runtime, key)
        end)
    end
    if transient.prepare_key ~= key then
        transient.prepare_coroutine = nil
        return
    end
    local started_cpu = os and os.clock and os.clock() or nil
    local ok, proposal, reason = coroutine.resume(transient.prepare_coroutine)
    if started_cpu and os and os.clock then
        transient.last_resume_ms = math.floor((os.clock() - started_cpu) * 100000 + 0.5) / 100
    end
    if not ok then
        transient.last_error = tostring(proposal)
        transient.prepare_coroutine = nil
        transient.failed_key = key
        transient.retry_at = t + 90
        transient.pending_since = t
        mod:warning("Smart Pokuty: incremental planner failed: %s", transient.last_error)
        return
    end
    if coroutine.status(transient.prepare_coroutine) == "dead" then
        transient.prepare_coroutine = nil
        if proposal then
            local valid, validation_reason = planner.verify_proposal(profile, proposal.selected,
                proposal.diagnostics, main_layout(profile), specialization_layout(profile))
            local reserved, reserve_reason
            if valid then reserved, reserve_reason = Dynamic.validate_pending_proposal(profile, preset, proposal) end
            if valid and reserved then
                transient.proposal = proposal
            else
                transient.last_error = "pending_proposal_rejected:" .. tostring(validation_reason or reserve_reason)
                transient.failed_key, transient.retry_at = key, t + 90
            end
        else
            transient.last_error = tostring(reason)
            transient.pending_since = t
            transient.failed_key = key
            transient.retry_at = t + 90
            mod:warning("Smart Pokuty: planner declined mutation: %s", tostring(reason))
        end
    end
end

local function observe_ordinary_loadout(profile)
    local cid = character_id(profile)
    if not cid then return end
    if is_social_hub() then mission_presence_by_character[cid] = false end
    local id, known = active_preset_id()
    if not known or not id or not ordinary_preset_by_id(profile, id) then return end
    local prior = state.last_ordinary_active_by_character[cid]
    if is_social_hub() then
        mission_presence_by_character[cid] = false
        if prior == nil or tostring(prior) ~= tostring(id) then
            state.last_ordinary_active_by_character[cid] = id
            queue_save()
        end
    else
        local key = mission_key()
        -- Track real hub -> mission transitions as well as mission-session IDs.
        -- A game-session object may be reused by consecutive missions.
        if key ~= "no-session" and
            (mission_presence_by_character[cid] ~= true or last_seen_mission_for_character[cid] ~= key) then
            mission_presence_by_character[cid] = true
            last_seen_mission_for_character[cid] = key
            if tostring(state.last_played_ordinary_by_character[cid] or "") ~= tostring(id) then
                state.last_played_ordinary_by_character[cid] = id
                -- The item IDs are read from the played ordinary preset when
                -- planning, not from a partially updated live mission loadout.
                queue_save()
            end
        end
    end
end

API.enabled = enabled

API.ensure_managed_preset = function(player)
    if not enabled() or not is_social_hub() or inventory_open()
        or better_inventory_weapon_automation_busy() then return nil end
    local profile = player_profile(player or local_player())
    if not profile or not character_id(profile) then return nil end
    local active_id, active_known = active_preset_id()
    if not active_known then return nil end
    ensure_ordinary_baseline66(profile)
    local owned_id, owned_preset = find_managed_preset(profile)
    if owned_id and tostring(active_id) == tostring(owned_id) then
        return owned_id, owned_preset, false
    end
    local mgr = Managers and Managers.achievements
    if not mgr or type(mgr._players) ~= "table" or not mgr.player_states
        or type((player or local_player()).local_player_id) ~= "function" then return nil end
    local ok, index = pcall((player or local_player()).local_player_id, player or local_player())
    local record = ok and mgr._players[index] or nil
    if not record or record.state ~= mgr.player_states.ready or record.remote
        or type(record.completed) ~= "table" then return nil end
    return ensure_managed_preset(profile)
end

API.managed_preset_id = function()
	local profile = player_profile(local_player())
	return profile and select(1, find_managed_preset(profile)) or nil
end

API.is_runtime_active = function()
	if not enabled() then
		return false
	end
	local profile = player_profile(local_player())
	return profile ~= nil and is_managed_active(profile)
end

API.on_option_changed = function()
    transient.last_activation_stamp = nil
    API.request_refresh()
    if not enabled() then
        transient.prepare_coroutine = nil
        transient.proposal = nil
        transient.last_observed = nil
    end
end

API.request_refresh = function()
    state.force_refresh = true
    state.refresh_elapsed = REFRESH_INTERVAL
    state.prepare_elapsed = PREPARE_INTERVAL
    transient.pending_since = now()
    transient.last_observed = nil
    transient.last_applied = nil
    transient.prepare_coroutine = nil
    transient.proposal = nil
    transient.failed_key = nil
end

API.observe_objectives = function(runtime)
    local profile = player_profile(local_player())
    local app = mod.applicability
    if not profile or not app or type(app.archetype_for_definition) ~= "function"
        or type(runtime) ~= "table" or type(runtime.completed_by_id) ~= "table" then return end
    local entries = {}
    for id, definition in pairs(runtime.definitions or {}) do
        if app.archetype_for_definition(definition) == archetype_name(profile) then
            entries[#entries + 1] = tostring(id) .. ":" .. tostring(runtime.completed_by_id[id] == true)
                .. ":" .. tostring((runtime.is_blocked_by_id or {})[id] == true)
        end
    end
    table.sort(entries)
    local signature = tostring(character_id(profile)) .. "#" .. table.concat(entries, "|")
    local changed = transient.objective_signature ~= signature
    if changed then
        transient.objective_signature = signature
        transient.cached_progress_runtime, transient.cached_progress = nil, nil
        transient.pending_since = now()
        transient.last_observed, transient.last_applied, transient.failed_key = nil, nil, nil
        transient.prepare_coroutine, transient.proposal = nil, nil
        state.prepare_elapsed = PREPARE_INTERVAL
        -- A completed objective invalidates the old build immediately; retain
        -- the short stability window, but do not impose the ordinary write gap.
        transient.last_write_at_by_character[character_id(profile)] = nil
    end
    if changed or state.force_refresh or now() - transient.runtime_last_refresh >= HUB_ACHIEVEMENT_SCAN then
        state.last_runtime = runtime
        state.force_refresh = false
        state.refresh_elapsed = 0
        transient.runtime_last_refresh = now()
    end
end

API.apply_prepared = function()
    if not enabled() or not is_social_hub() or inventory_open() or Dynamic.busy()
        or is_managed_active(player_profile(local_player())) then return false end
    transient.manual_apply_once = true
    state.prepare_elapsed = PREPARE_INTERVAL
    return true
end

API.status = function()
	local profile = player_profile(local_player())
	return {
		enabled = enabled(),
		planner_pending = transient.pending_key ~= transient.last_applied,
		planner_busy = transient.prepare_coroutine ~= nil,
		inventory_fetching = transient.inventory_fetching,
		inventory_cached = transient.inventory_ready,
		planner_updates = transient.actual_updates,
		planner_calculations = transient.calculations,
		planner_skipped = transient.skipped_unchanged,
        last_planner_slice_ms = transient.last_resume_ms,
        lua_heap_kb = transient.last_heap_kb,
        lua_heap_peak_kb = transient.peak_heap_kb,
        low_memory_paused = now() < (tonumber(transient.low_memory_until) or 0),
        restore_inflight = transient.restore_inflight,
        last_played_ordinary_preset = profile and state.last_played_ordinary_by_character[character_id(profile)],
        last_active_ordinary_preset = profile and state.last_ordinary_active_by_character[character_id(profile)],
		planner_last_error = transient.last_error,
		active_backend_apply_inflight = transient.active_apply_inflight,
        setup_complete = false,
		managed_preset_id = profile and select(1, find_managed_preset(profile)) or nil,
        selected_manually = profile and is_managed_active(profile) or false,
        manual_selection_only = Dynamic.mode() == "MANUAL" or Dynamic.mode() == "AUTO_PREPARE",
        updates_only_while_inactive = not Dynamic.active_edit_enabled(),
        dynamic_build = Dynamic.status(),
		targets = state.last_targets,
		plan = state.last_plan,
		suspended = state.suspended_by_mission,
		pending_attempts = state.pending_attempts,
	}
end

API.update = function(dt)
    Dynamic.update()
    local player = local_player()
    local profile = player_profile(player)
    if not player or not profile then return end
    local cid = character_id(profile)
    if not cid then return end
    local t = now()
    if enabled() then observe_ordinary_loadout(profile) end
    if transient.character_id ~= cid then
        transient.character_id = cid
        setup_completed_for_character = nil
        transient.inventory = nil
        inventory_snapshot = nil
        transient.inventory_ready = false
        transient.inventory_generation = transient.inventory_generation + 1
        transient.inventory_fetching = false
        transient.inventory_last_attempt = -100000
        transient.inventory_next_retry = 0
        transient.inventory_snapshot_at = -100000
        transient.inventory_signature = "no-gear"
        transient.pending_since = t
        transient.cleanup_last_check = -100000
        transient.ui_closed_at = t
        transient.cached_progress_runtime = nil
        transient.cached_progress = nil
        state.last_runtime = nil
        state.force_refresh = true
        transient.last_observed = nil
        transient.last_applied = nil
        transient.cosmetics_next_check = -100000
        transient.proposal = nil
        transient.prepare_coroutine = nil
        transient.restore_token = transient.restore_token + 1
        transient.restore_inflight = false
        transient.restore_retry_at = 0
        transient.retire_reason = nil
    end
    if not enabled() then
        transient.prepare_coroutine = nil
        transient.proposal = nil
        transient.last_observed = nil
        return
    end
    -- Only the combat overlay scans during missions. The builder must never
    -- run inventory/achievement planning outside the social hub.
    if not is_social_hub() then
        transient.prepare_coroutine = nil
        transient.proposal = nil
        if Dynamic.mode() ~= "AUTO_PREPARE" and Dynamic.mode() ~= "MANUAL" then
            Dynamic.pending("mission_native_edit_window_closed")
        end
        return
    end
    if Dynamic.busy() then return end
    local open = inventory_open()
    local delta = math.max(0, math.min(1, tonumber(dt) or 0))
    if open then
        transient.ui_was_open = true
        -- Absolutely no inventory fetch, native achievement rebuild or talent writing.
        return
    end
    if transient.ui_was_open then
        transient.ui_was_open = false
        transient.ui_closed_at = t
        transient.inventory_snapshot_at = -100000
        transient.pending_since = t
        transient.prepare_coroutine = nil
        transient.proposal = nil
        state.prepare_elapsed = 0
        return
    end
    -- HF66: baseline creation never depends on the achievement service or an
    -- inventory download. The native live loadout/talents are enough and it
    -- happens only with NO ordinary saved preset (UI is closed here).
    ensure_ordinary_baseline66(profile)
    ensure_managed_last66(profile)
    if t >= (transient.cosmetics_next_check or -100000) then
        transient.cosmetics_next_check = t + 4
        local owned_cosmetic_id, owned_cosmetic_preset = find_managed_preset(profile)
        if owned_cosmetic_id and owned_cosmetic_preset and not is_managed_active(profile) then
            sync_last_ordinary_cosmetics66(profile, owned_cosmetic_id, owned_cosmetic_preset)
        end
    end
    -- HOTFIX60: allow a bounded READ-ONLY inventory fetch also while Pokuty
    -- is manually selected. Without this, illegal higher-level/class weapons
    -- could stay hidden behind unresolved gear IDs until the user deselects it.
    -- Existing 25-second retry limit and inventory-open guard still apply.
    local owned_managed_id = select(1, find_managed_preset(profile))
    if owned_managed_id and not transient.inventory_ready and not transient.inventory_fetching then
        start_async_inventory(profile)
    end
    -- Existing repair of illegal saved slot pointers remains local-only;
    -- native activation separately validates the entire target build.
    if repair_illegal_managed_slots60(profile) > 0 then return end
    state.refresh_elapsed = (tonumber(state.refresh_elapsed) or 0) + delta
    state.prepare_elapsed = (tonumber(state.prepare_elapsed) or 0) + delta
    local runtime = state.last_runtime
    if state.force_refresh or (state.refresh_elapsed >= (is_social_hub() and HUB_ACHIEVEMENT_SCAN or REFRESH_INTERVAL)) then
        state.refresh_elapsed = 0
        state.force_refresh = false
        runtime = refresh_runtime(player)
        transient.runtime_last_refresh = t
    end
    if is_social_hub() and (state.prepare_elapsed >= PREPARE_INTERVAL or transient.prepare_coroutine ~= nil or transient.proposal ~= nil) then
        if state.prepare_elapsed >= PREPARE_INTERVAL then state.prepare_elapsed = 0 end
        if runtime then prepare_managed_preset(player, profile, runtime, delta) end
    end
    if t - transient.last_status_at >= 60 then
        transient.last_status_at = t
        local selected_id = active_preset_id()
        local owned_id = select(1, find_managed_preset(profile))
        mod:info("SMART POKUTY PRESET HOTFIX31 [status] class=%s owned=%s selected=%s inventory_ready=%s planner_busy=%s planner_updates=%d last_error=%s",
            tostring(archetype_name(profile)), tostring(owned_id ~= nil),
            tostring(owned_id ~= nil and selected_id ~= nil and tostring(selected_id) == tostring(owned_id)),
            tostring(transient.inventory_ready), tostring(transient.prepare_coroutine ~= nil),
            tonumber(transient.actual_updates) or 0, tostring(transient.last_error or "none"))
    end
end
