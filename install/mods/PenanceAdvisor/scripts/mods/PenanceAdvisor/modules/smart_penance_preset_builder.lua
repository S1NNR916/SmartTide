-- NEXT28: existing bounded Pokuty planner, in-place saved builds and explicit
-- Managed maintenance is separate from opt-in native activation.
-- smart_auto_penance remains the independent read-only combat opportunity overlay.
local mod = get_mod("PenanceAdvisor")

local ProfileUtils = require("scripts/utilities/profile_utils")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local Dynamic = mod.smart_penance_dynamic_build28 or mod:io_dofile(
    "PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_dynamic_build28")
local Talent = mod.smart_build_optimizer
local EquipmentRules60 = mod.penance_equipment_rules60
assert(EquipmentRules60 and type(EquipmentRules60.item_allowed) == "function", "Pokuty equipment rules missing")

mod.smart_penance_preset_builder = mod.smart_penance_preset_builder or {}
local API = mod.smart_penance_preset_builder
local Perf73=mod.performance73

-- Player-visible name only: ownership is established by penance_advisor_managed.
local MANAGED_VERSION = 14 -- OFFLINE67: qualified Mastery-aware maintenance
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
-- OFFLINE68: bounded shortlist; retain up to three live pair frontiers.
local MAX_ACTIVE_PAIR_SEARCHES68 = 3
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
state.last_runtime = nil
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
    return mod.cache_builder.local_player85()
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
		local ok,result=pcall(save.queue_save, save)
		return ok and result~=false
	end
	return false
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

local function read_conflict66()
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    if bi and type(bi.penance_read_conflict66)=="function" then
        local ok,value=pcall(bi.penance_read_conflict66)
        return not ok or value==true
    end
    return better_inventory_weapon_automation_busy()
end

local function write_conflict67(lease)
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    if bi and type(bi.penance_write_conflict66)=="function" then
        local ok,value=pcall(bi.penance_write_conflict66,lease)
        return not ok or value==true
    end
    return better_inventory_weapon_automation_busy()
end
local gear73={serial=0,observed=0,token=0}
local GearService73=require("scripts/managers/data_service/services/gear_service")
for _,method in ipairs({"on_gear_created","on_gear_updated","on_gear_deleted","on_character_deleted","reset"}) do
    if type(GearService73[method])=="function" then
        mod:hook_safe(GearService73,method,function(service)
            if service==(Managers and Managers.data_service and Managers.data_service.gear) then gear73.serial=gear73.serial+1 end
        end)
    end
end
local function inventory_revision67()
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    local revision
    if bi and type(bi.penance_inventory_generation67)=="function" then
        local ok,value=pcall(bi.penance_inventory_generation67)
        if ok then revision=value end
    end
    local service=Managers and Managers.data_service and Managers.data_service.gear
    local master_ok,master=pcall(MasterItems.get_cached_version)
    if not master_ok then master=nil end
    gear73.master_valid=master~=nil
    if gear73.observed~=gear73.serial or gear73.bi~=revision or gear73.service~=service or gear73.master~=master then
        gear73.observed=gear73.serial;gear73.bi=revision;gear73.service=service;gear73.master=master
        gear73.token=gear73.token+1
    end
    return gear73.token
end
local function native_account67()
    local account,saved,backend,save,auth=mod.cache_builder.account_scope85()
    if not account then
        gear73.account=nil;gear73.saved=nil;gear73.backend=nil;gear73.save85=nil;gear73.auth85=nil;gear73.account_key=nil
        return nil
    end
    local env=rawget(_G,"BACKEND_ENV")
    if gear73.account~=account or gear73.saved~=saved or gear73.env~=env or gear73.backend~=backend
        or gear73.save85~=save or gear73.auth85~=auth then
        gear73.account=account;gear73.saved=saved;gear73.env=env;gear73.backend=backend;gear73.save85=save;gear73.auth85=auth
        -- Internal observation identity only, never persisted or sent to backend.
        gear73.account_generation85=(gear73.account_generation85 or 0)+1
        gear73.account_key=tostring(account)..":"..tostring(saved)..":"..tostring(env)..":"..tostring(gear73.account_generation85)
    end
    return gear73.account_key,backend
end

local function presets()
    if not local_player() or not native_account67() then return nil end
	if type(ProfileUtils.get_profile_presets) ~= "function" then
		return nil
	end
	local ok, value = pcall(ProfileUtils.get_profile_presets)
	return ok and type(value) == "table" and value or nil
end

local function managed_setting_key(cid)
	return cid and ("_smart_auto_penance_managed_" .. tostring(cid)) or nil
end

local function remember_managed_id(cid, id)
	if not cid then
		return
	end
    local key=managed_setting_key(cid)
    if state.managed_id_by_character[cid]==id and (not key or mod:get(key)==id) then return end
    state.managed_id_by_character[cid]=id
	if key then
		pcall(mod.set, mod, key, id, false)
	end
end

local function find_managed_preset(profile,readonly)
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
                if not readonly then
                    local new_name = managed_display_name()
                    if preset.penance_advisor_label ~= new_name then
                        preset.penance_advisor_label = new_name
                        queue_save()
                    end
                    remember_managed_id(cid,id);ensure_managed_name(id)
                end
				return id, preset
			end
		end
	end
	if cid and not readonly then
		remember_managed_id(cid, nil)
	end
	return nil, nil
end

local function ordinary_preset_by_id(profile, id)
    if id == nil then return nil end
    for _, preset in ipairs(presets() or {}) do
        if tostring(preset.id or "") == tostring(id) and
            preset.penance_advisor_managed ~= true and not preset.penance_advisor_snapshot_incomplete45 then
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
        if preset.penance_advisor_managed ~= true and not preset.penance_advisor_snapshot_incomplete45 then return preset end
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

local function current_talent_snapshot45(profile)
    if Dynamic.layout_blocker66(profile) then return nil end
    local called, selected = pcall(Dynamic.validated_nodes45, profile, profile.selected_nodes)
    if not called or not selected then return nil end
    local ok, version = pcall(TalentLayoutParser.talents_version, profile)
    if not ok or type(version) ~= "string" then return nil end
    return selected, version
end
local function clone_current_talents(profile, target_id, selected, version)
    local live = player_profile(local_player())
    if not live or character_id(live) ~= character_id(profile)
        or not Talent.selection_equal45(live, live.selected_nodes, selected) then return false end
    local version_ok, live_version = pcall(TalentLayoutParser.talents_version, live)
    if not version_ok or live_version ~= version then return false end
    local called, result = pcall(ProfileUtils.save_talent_nodes_for_profile_preset, target_id, selected, version)
    local read = ProfileUtils.get_profile_preset(target_id)
    return called and result ~= false and read and read.talents_version == version
        and Talent.selection_equal45(live, read.talents, selected)
end

local function ensure_managed_preset(profile)
	local id, preset = find_managed_preset(profile)
	if id then
        if preset.penance_advisor_snapshot_incomplete45 then return nil, nil, false end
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
    local selected, version = current_talent_snapshot45(profile)
    if not selected then return nil, nil, false end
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
    if not clone_current_talents(profile, new_id, selected, version) then
        -- Retain the newly owned slot; never delete an existing player preset.
        new_preset.penance_advisor_snapshot_incomplete45 = true
        queue_save()
        return nil, nil, false
    end
    -- Explicit automatic ownership baseline; not a user equipment pin.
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
    if not local_player() or not native_account67() then return nil,false end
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
    local selected, version = current_talent_snapshot45(profile)
    if not selected then return nil end
    local ok, id, preset = pcall(ProfileUtils.add_profile_preset)
    if not ok or not id or type(preset) ~= "table" then return nil end
    for slot, raw in pairs(loadout) do
        local gear = gear_id_of(raw) or raw
        if type(slot) == "string" and gear ~= nil then
            pcall(ProfileUtils.save_item_id_for_profile_preset, id, slot, gear)
        end
    end
    if not clone_current_talents(profile, id, selected, version) then
        -- An incomplete new ordinary snapshot must never be auto-selected.
        preset.penance_advisor_snapshot_incomplete45 = true
        queue_save()
        mod:warning("SMART POKUTY45 ordinary snapshot readback unavailable")
        return nil
    end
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
local HUB_ACHIEVEMENT_SCAN = 4.0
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

local function retire_plan73(reason)
    if transient.prepare_coroutine then
        Perf73.add("retirements");Perf73.add("retire_"..(reason or "context"))
    end
    transient.prepare_coroutine=nil;transient.resume_context73=nil;transient.prepare_key=nil
end

transient_active_apply_busy = function() return transient.active_apply_inflight end

Dynamic.configure({
    enabled = enabled, hub = is_social_hub, ui_open = inventory_open,
    external_busy = write_conflict67, now = now,
    player = local_player, profile = function() return player_profile(local_player()) end,
    inventory = function()
        local profile = player_profile(local_player())
        if not profile or tostring(transient.character_id) ~= tostring(character_id(profile)) then return nil end
        local revision=inventory_revision67()
        local cache_witness=transient.inventory_native_cache73
        if not gear73.master_valid or revision~=transient.inventory_revision67
            or cache_witness and not cache_witness[transient.inventory_service73._cached_gear_list] then return nil end
        return transient.inventory_ready and transient.inventory or nil
    end,
    -- Only explicit talent-only proposal preflight may consume the narrow
    -- witness. The general inventory/economic reservation port is unchanged.
    initial_inventory96=function(profile,preset,proposal)
        if proposal and proposal.initial_allocation86 and API.initial_current87(profile,preset.id,preset,proposal) then
            return API.initial_items96(profile,preset)
        end
    end,
    set_busy = function(value) transient.active_apply_inflight = value end,
    proposal = function() return transient.proposal end,
    write_metadata93=function(preset,prior,target)
        local observed=Dynamic.metadata_witness91(preset)
        if not Dynamic.exact_metadata93(observed,prior) then return false end
        if Dynamic.exact_metadata93(prior,target) then return true end
        for _,field in ipairs({'penance_advisor_version','penance_advisor_last_signature',
            'penance_advisor_manual_weapons','penance_advisor_manual_curios','penance_advisor_auto_weapons',
            'penance_advisor_auto_curios','penance_advisor_weapon_plan_initialized'}) do
            local value=target[field]
            preset[field]=type(value)=='table' and shallow_copy(value) or value
        end
        return queue_save()
    end,
    reobserve91=function(profile,preset,record)
        if character_id(profile)~=record.character_id or tostring(preset.id)~=record.managed_id
            or preset.penance_advisor_managed~=true then return false end
        retire_plan73('saved_requalification91')
        transient.proposal=nil;transient.last_observed=nil;transient.last_applied=nil
        transient.failed_key=nil;transient.pending_key=nil;transient.next_prepare_retry74=now()
        state.prepare_elapsed=PREPARE_INTERVAL
        return true
    end,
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
    local class=archetype_name(profile)
    if runtime==transient.cached_progress_runtime and class==transient.cached_progress_character
        and transient.cached_progress~=nil then return transient.cached_progress end
    local app=mod.applicability
    if not class or not runtime or not app then return "no-runtime" end
    local index=transient.progress_index73
    if not index or index.definitions~=runtime.definitions or index.class~=class then
        index={definitions=runtime.definitions,class=class,ids={},class_ids={}}
        for id,definition in pairs(runtime.definitions or {}) do
            local own=app.archetype_for_definition and app.archetype_for_definition(definition)==class
            if own then index.class_ids[#index.class_ids+1]=id end
            if own or class=="psyker" and (id=="consecutive_headshots" or id=="fast_headshot_3") then
                index.ids[#index.ids+1]=id
            end
        end
        table.sort(index.ids);table.sort(index.class_ids);transient.progress_index73=index
    end
    local old=transient.cached_progress_runtime
    if old and old.definitions==runtime.definitions and class==transient.cached_progress_character and transient.cached_progress then
        local same=true
        for _,id in ipairs(index.ids) do
            if old.completed_by_id[id]~=runtime.completed_by_id[id] or old.is_blocked_by_id[id]~=runtime.is_blocked_by_id[id]
                or old.progress_fraction_by_id[id]~=runtime.progress_fraction_by_id[id] or old.priority_score_by_id[id]~=runtime.priority_score_by_id[id]
                or old.compound_talent_routes_by_id[id]~=runtime.compound_talent_routes_by_id[id] then same=false;break end
        end
        if same then transient.cached_progress_runtime=runtime;return transient.cached_progress end
    end
    local entries={}
    for _,id in ipairs(index.ids) do
        local routes=runtime.compound_talent_routes_by_id and runtime.compound_talent_routes_by_id[id]
        entries[#entries+1]=id..":"..tostring(runtime.completed_by_id[id])..":"..tostring(runtime.is_blocked_by_id[id])
            ..":"..tostring(runtime.progress_fraction_by_id[id])..":"..tostring(runtime.priority_score_by_id[id])
        for _,route in ipairs(routes or {}) do entries[#entries+1]=route.stat..":"..table.concat(route.talents,",") end
    end
    local result=table.concat(entries,"|")
    transient.cached_progress_runtime=runtime;transient.cached_progress_character=class;transient.cached_progress=result
    return result
end

local function mastery_for_item67(item,profile,slot)
    local pattern=item and item.parent_pattern
    if profile and archetype_name(profile)=='dauntless' then
        local witness=EquipmentRules60.dauntless_weapon_identity93(profile,item,slot)
        pattern=witness and witness.pattern or nil
    end
    local row=type(pattern)=="string" and transient.mastery67 and transient.mastery67[pattern]
    return row and row.status or "MASTERY_UNKNOWN",row and row.track or nil
end
local function refresh_mastery67()
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    local snapshot,reason
    if bi and type(bi.penance_mastery_snapshot67)=="function" then
        Perf73.add("mastery_requests")
        local ok,value,why=pcall(bi.penance_mastery_snapshot67,now())
        if ok then snapshot,reason=value,why end
    end
    if snapshot==nil and reason=="MASTERY_READ_PENDING" and transient.mastery67~=nil then
        transient.mastery_pending_since68=transient.mastery_pending_since68 or now()
        if now()-transient.mastery_pending_since68<30 then return nil,"MASTERY_READ_PENDING" end
    end
    transient.mastery_pending_since68=nil
    snapshot=type(snapshot)=="table" and snapshot or nil
    local index=transient.mastery_index73
    if not index or index.inventory~=transient.inventory then
        local seen,families={},{}
        for _,item in pairs(transient.inventory or {}) do
            if (item.item_type=="WEAPON_MELEE" or item.item_type=="WEAPON_RANGED") and type(item.parent_pattern)=="string" and not seen[item.parent_pattern] then
                seen[item.parent_pattern]=true;families[#families+1]=item.parent_pattern
            end
        end
        table.sort(families);index={inventory=transient.inventory,families=families};transient.mastery_index73=index
    end
    if index.checked and index.snapshot==snapshot then Perf73.add("mastery_reuse");return transient.mastery_stamp67 end
    local previous=index.snapshot
    if index.checked then
        local same=true
        for _,pattern in ipairs(index.families) do
            local old=previous and previous[pattern]
            local new=snapshot and snapshot[pattern]
            if (old and old.status)~=(new and new.status) or (old and old.track)~=(new and new.track) then same=false;break end
        end
        if same then
            transient.mastery67=snapshot;index.snapshot=snapshot;Perf73.add("mastery_reuse");return transient.mastery_stamp67
        end
    end
    transient.mastery67=snapshot;index.snapshot=snapshot;index.checked=true
    local words={}
    for _,pattern in ipairs(index.families) do
        local row=snapshot and snapshot[pattern]
        words[#words+1]=pattern..":"..(row and row.status or "MASTERY_UNKNOWN")..":"..tostring(row and row.track or "?")
    end
    local stamp=table.concat(words,"|")
    if stamp~=transient.mastery_stamp67 then
        transient.mastery_stamp67=stamp
        transient.last_error=reason or "MASTERY_UNKNOWN"
        local unfinished,complete,unknown=0,0,0
        for _,word in ipairs(words) do
            if word:find(":MASTERY_INCOMPLETE:",1,true) then unfinished=unfinished+1
            elseif word:find(":MASTERY_COMPLETE:",1,true) then complete=complete+1 else unknown=unknown+1 end
        end
        mod:info("SMART POKUTY67 mastery incomplete_families=%d complete_families=%d unknown_families=%d",unfinished,complete,unknown)
    end
    return stamp
end

local function optimizer_key(profile, preset, runtime, initial87)
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    local function cached_selection74(field,selected)
        local archetype=profile.archetype
        if not version_ok or type(archetype)~="table" or type(selected)~="table" then
            transient[field]=nil;return Talent.selection_signature45(profile,selected)
        end
        local old=transient[field]
        local same=old and old.version==version and old.main==archetype.talent_layout_file_path
            and old.spec==archetype.specialization_talent_layout_file_path and old.layout==main_layout(profile) and old.specialization==specialization_layout(profile)
        local qualified=true
        for name,value in pairs(selected) do
            if type(name)~="string" then qualified=false;break end
            if type(value)=="table" then
                for k,v in pairs(value) do if (k~="tier" and k~="choice") or type(v)~="number" then qualified=false;break end end
                local prior=same and old.nodes[name]
                if type(prior)~="table" or prior.tier~=value.tier or prior.choice~=value.choice then same=false end
            elseif type(value)=="number" then
                if same and old.nodes[name]~=value then same=false end
            else qualified=false;break end
        end
        if same then for name in pairs(old.nodes) do if selected[name]==nil then same=false;break end end end
        if qualified and same then Perf73.add("selection_signature_reuse");return old.signature end
        local signature=Talent.selection_signature45(profile,selected)
        if qualified and signature:sub(1,8)~="INVALID:" then
            local nodes={}
            for name,value in pairs(selected) do nodes[name]=type(value)=="table" and {tier=value.tier,choice=value.choice} or value end
            transient[field]={version=version,main=archetype.talent_layout_file_path,spec=archetype.specialization_talent_layout_file_path,
                layout=main_layout(profile),specialization=specialization_layout(profile),nodes=nodes,signature=signature}
        else transient[field]=nil end
        return signature
    end
    local source = not initial87 and last_regular_preset(profile, true) or nil
    return (initial87 and "INITIAL87#" or "") .. table.concat({
        tostring(character_id(profile)), tostring(archetype_name(profile)),
        tostring(profile.current_level), tostring(profile.talent_points), tostring(profile.expertise_points),
        tostring(Dynamic.layout_blocker66(profile)),
        version_ok and tostring(version) or "unknown-version",
        loadout_fingerprint(preset, profile), relevant_progress_fingerprint(runtime, profile),
        initial87 and loadout_fingerprint(nil,profile) or 'ORDINARY_OPTIMIZATION',
        cached_selection74("active_signature74",profile.selected_nodes),
        cached_selection74("saved_signature74",preset and preset.talents),
        tostring(preset and preset.talents_version), tostring(preset and preset.id),
        tostring(active_preset_id()),
        initial87 and API.initial_weapon_key91(profile,preset) or transient.inventory_signature or "no-gear",
        initial87 and "CURRENT_GEAR_ONLY" or transient.mastery_stamp67 or "MASTERY_UNKNOWN",
        tostring(source and source.id or "no-source"),
        initial87 and "CURRENT_GEAR_ONLY" or loadout_fingerprint(source, nil), tostring(MANAGED_VERSION),
        tostring(preset and preset.penance_advisor_weapon_plan_initialized),
        tostring(mod:get("penance_allow_weapon_changes") == true), Dynamic.mode(),
    }, "#") .. (archetype_name(profile)=="dauntless" and "#DUAL_ABILITY92" or "")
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

local function current_weapon_id67(preset,slot)
    local raw=(preset.loadout or {})[slot]
    return raw and tostring(gear_id_of(raw) or raw) or nil
end
local function weapon_entry67(id,item,slot,preset,profile,desired,accuracy)
    local status,track=mastery_for_item67(item,profile,slot)
    local current_id=current_weapon_id67(preset,slot)
    local current_status=mastery_for_item67(item_for_id(current_id),profile,slot)
    local quality=quality_score(item,profile)
    local current=current_id==tostring(id)
    return {gear_id=tostring(id),item=item,quality=quality,
        score=planner.weapon_score(item,profile,desired,quality,accuracy),
        mastery_status67=status,mastery_track67=track,current67=current,
        gain67=not current and status=="MASTERY_INCOMPLETE" and (current_status=="MASTERY_COMPLETE" or not current_id) and 1 or 0,
        retained67=current and 1 or 0,
        retained_incomplete67=current and status=="MASTERY_INCOMPLETE" and 1 or 0}
end
local function select_weapons(profile, preset, runtime)
    -- A subsequent explicit opt-out preserves existing weapon slots.
    if preset.penance_advisor_weapon_plan_initialized ~= false
        and mod:get("penance_allow_weapon_changes") ~= true then
        local equipped = type(preset.loadout) == "table" and preset.loadout or {}
        local locked = {slot_primary = {}, slot_secondary = {}}
        for _, slot in ipairs(WEAPON_SLOTS) do
            local raw = gear_id_of(equipped[slot]) or equipped[slot]
            if raw ~= nil then
                local id = tostring(raw)
                local item = item_for_id(id)
                if not item or not EquipmentRules60.item_allowed(profile,item,slot) then return nil,nil,"locked_weapon_unverified" end
                local entry=weapon_entry67(id,item,slot,preset,profile,{},false)
                entry.locked=true;locked[slot]={entry}
            end
        end
        return locked, detect_manual_slots(preset, "weapon", WEAPON_SLOTS)
    end
    local desired = desired_weapon_scores(runtime, profile,Perf73.tick)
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
        Perf73.tick()
        local slot = slot_from_item(item)
        if (slot == "slot_primary" or slot == "slot_secondary") and
            EquipmentRules60.item_allowed(profile, item, slot) then
            lists[slot][#lists[slot]+1]=weapon_entry67(id,item,slot,preset,profile,desired,accuracy)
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
        if lock_id then
            if not explicit_item or slot_from_item(explicit_item)~=slot or not EquipmentRules60.item_allowed(profile,explicit_item,slot) then
                return nil,nil,"manual_weapon_pin_unverified:"..slot
            end
            local entry=weapon_entry67(lock_id,explicit_item,slot,preset,profile,desired,accuracy)
            entry.manual=true;lists[slot]={entry}
        else
            local shortlisted, seen = {}, {}
            local function add(entry)
                if not entry or seen[entry.gear_id] then return end
                seen[entry.gear_id] = true
                shortlisted[#shortlisted + 1] = entry
            end
            -- Always evaluate the equipped and last played weapon; neither
            -- outranks a larger *number of achievable penances*.
            for _, raw in ipairs({current_weapon_id67(preset,slot) or "",
                tostring(gear_id_of(source_gear[slot]) or source_gear[slot] or "")}) do
                local id = raw ~= "" and raw or nil
                local item = id and item_for_id(id)
                if item and slot_from_item(item) == slot and
                    EquipmentRules60.item_allowed(profile, item, slot) then
                    local entry=weapon_entry67(id,item,slot,preset,profile,desired,accuracy)
                    entry.source_preferred=tostring(gear_id_of(source_gear[slot]) or source_gear[slot] or "")==tostring(id)
                    add(entry)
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
                Perf73.tick()
                if added >= MAX_WEAPON_CHOICES_PER_SLOT then break end
                local id, family = identity_for(entry)
                if not seen_templates[id] and (per_family[family] or 0) < 2 then
                    add(entry)
                    seen_templates[id] = true
                    per_family[family] = (per_family[family] or 0) + 1
                    added = added + 1
                end
            end
            -- Reserve bounded shortlist space for *different* verified native
            -- unfinished tracks even when quality sorting favored completed ones.
            local mastery_seen={}
            for _,entry in ipairs(shortlisted) do
                if entry.mastery_status67=="MASTERY_INCOMPLETE" and entry.mastery_track67 then mastery_seen[entry.mastery_track67]=true end
            end
            for _,entry in ipairs(list) do
                Perf73.tick()
                if entry.mastery_status67=="MASTERY_INCOMPLETE" and entry.mastery_track67 and not mastery_seen[entry.mastery_track67] then
                    mastery_seen[entry.mastery_track67]=true;add(entry)
                end
            end
            -- Always evaluate a REAL owned Voidstrike for Psyker fast headshots.
            if slot == "slot_secondary" and archetype_name(profile) == "psyker" and runtime
                and runtime.completed_by_id and runtime.completed_by_id.fast_headshot_3 == false
                and (not runtime.is_blocked_by_id or runtime.is_blocked_by_id.fast_headshot_3 ~= true) then
                for _, entry in ipairs(list) do
                Perf73.tick()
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
                Perf73.tick()
                    local name = tostring(entry.item and (entry.item.parent_pattern or "")):lower()
                    if name:find("shotgun", 1, true) then add(entry); break end
                end
            end
            if #shortlisted == 0 and equipped[slot] then
                local id = tostring(equipped[slot])
                local item = item_for_id(id)
                if EquipmentRules60.item_allowed(profile, item, slot) then
                    add(weapon_entry67(id,item,slot,preset,profile,desired,accuracy))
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
        Perf73.tick()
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
    local locked_ids90={}
    for _,slot in ipairs(CURIO_SLOTS) do
        if not EquipmentRules60.slot_unlocked(profile,slot) then
            local gear=EquipmentRules60.gear_id(equipped[slot])
            if gear then locked_ids90[gear]=true end
            local live=EquipmentRules60.gear_id((profile.loadout_item_ids or {})[slot])
            if live then locked_ids90[live]=true end
        end
    end
    for id in pairs(locked_ids90) do legal_owned[id]=nil end
    local choices = curio_policy and curio_policy.select(legal_owned, profile, accessible, clean_manual, equipped,Perf73.tick) or {}
    for _,slot in ipairs(CURIO_SLOTS) do
        if not EquipmentRules60.slot_unlocked(profile,slot) then clean_manual[slot]=manual[slot] end
    end
    local changes = {}
    for _, slot in ipairs(CURIO_SLOTS) do
        local target = choices[slot]
        local current_id = gear_id_of(equipped[slot]) or equipped[slot]
        local known_current = current_id and owned[tostring(current_id)] or nil
        if not EquipmentRules60.slot_unlocked(profile,slot) then
            -- Native unlock is a future requalification event, not a reason to
            -- rewrite a saved ID or prepare an impossible native rollback.
        elseif current_id and EquipmentRules60.must_clear_saved(profile, known_current, slot) then
            changes[slot] = {clear = true, reason = "locked_or_illegal_curio"}
        elseif target and not locked_ids90[tostring(target)] and tostring(current_id or "") ~= tostring(target) and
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
local function same_saved73(proof,loadout)
    for slot,value in pairs(loadout) do if EquipmentRules60.gear_id(value)~=proof.slots[slot] then return false end end
    for slot,id in pairs(proof.slots) do if EquipmentRules60.gear_id(loadout[slot])~=id then return false end end
    return true
end
local function legality_proof73(profile,preset)
    local loadout=preset.loadout
    local archetype=profile.archetype
    local breed=type(archetype)=="table" and archetype.breed or nil
    local old=transient.legality73
    if old and tostring(old.preset_id)==tostring(preset.id) and old.inventory==transient.inventory and old.revision==transient.inventory_revision67
        and old.level==EquipmentRules60.current_level(profile) and old.archetype==archetype_name(profile) and old.breed==breed
        and same_saved73(old,loadout) then Perf73.add("legality_hits");return true end
    transient.legality73=nil
    Perf73.add("legality");Perf73.add("legality_misses")
    if not EquipmentRules60.saved_legal73(profile,loadout,transient.inventory,true) then return false end
    local slots={}
    for slot,value in pairs(loadout) do slots[slot]=EquipmentRules60.gear_id(value) end
    transient.legality73={preset_id=preset.id,inventory=transient.inventory,revision=transient.inventory_revision67,
        level=EquipmentRules60.current_level(profile),archetype=archetype_name(profile),breed=breed,slots=slots}
    return true
end

local function repair_illegal_managed_slots60(profile)
    if Dynamic.saved_recovery_pending87(profile) then return 0 end
    local id, preset = find_managed_preset(profile)
    if not id or type(preset) ~= "table" or type(preset.loadout) ~= "table" then return 0 end
    if not EquipmentRules60.current_level(profile) then return 0 end
    local changes
    if transient.inventory_ready and transient.inventory_complete67 and type(transient.inventory) == "table" then
        if legality_proof73(profile,preset) then return 0 end
        local ordinary = last_regular_preset(profile, true)
        transient.repair_index73=transient.repair_index73 or {}
        changes = EquipmentRules60.plan_managed_repair(profile, preset.loadout,
            transient.inventory, profile.loadout_item_ids,
            ordinary and ordinary.loadout, false, true,transient.repair_index73)
        if type(changes) ~= "table" then return 0 end
    else
        return 0 -- incomplete inventory cannot justify passive saved-gear repair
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
            mod:info("SMART POKUTY LEGAL75 [saved-repair] slot=%s cleared=%s reason=%s level=%s preset-only",
                tostring(change.slot), tostring(change.clear==true),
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
        retire_plan73()
        transient.proposal = nil
    end
    return count
end

local function saved_nodes_from_preset(preset)
    return type(preset) == "table" and type(preset.talents) == "table" and preset.talents or nil
end

local function selection_equal(left, right)
    for k, v in pairs(left or {}) do if right[k] ~= v then return false end end
    for k, v in pairs(right or {}) do if left[k] ~= v then return false end end
    return true
end

local function inventory_job_current73(job)
    local account,backend=native_account67()
    local definitions_ok,definitions=pcall(MasterItems.get_cached)
    return definitions_ok and definitions==job.definitions
        and inventory_revision67()==job.revision and gear73.master_valid
        and transient.inventory_generation==job.generation and transient.character_id==job.cid
        and account==job.account and backend==job.backend
        and job.service==(Managers and Managers.data_service and Managers.data_service.gear)
        and (not job.native_cache or job.service._cached_gear_list==job.native_cache)
end
local function materialize73(items,definitions,borrowed83)
    local result,complete={},true
    local previous=transient.inventory
    local reuse_previous=previous~=nil and transient.inventory_complete67 and transient.inventory_revision67==inventory_revision67()
        and transient.inventory_account67==transient.owner_account67 and transient.inventory_backend67==transient.owner_backend67
        and transient.inventory_service73==(Managers and Managers.data_service and Managers.data_service.gear)
    local equivalent=reuse_previous
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    local shared_resolve=bi and bi.penance_resolve_item74
    local resolve=shared_resolve or MasterItems.get_item_instance
    local raw_type=bi and bi.penance_raw_item_type81
    for key,raw in pairs(items) do
        Perf73.tick()
        if type(raw)=="table" and (raw.characterId==nil or tostring(raw.characterId)==tostring(transient.character_id)) then
            local id=raw.uuid or key
            if type(id)~="string" or id=="" or raw.uuid~=nil and tostring(key)~=raw.uuid then complete=false
            else
                local kind=raw_type and raw_type(raw,definitions)
                if type(kind)=="string" and kind~="WEAPON_MELEE" and kind~="WEAPON_RANGED" and kind~="GADGET" then
                    Perf73.add("inventory_raw_filtered81")
                else
                local prior=previous and previous[id]
                local ok,item
                -- A changed row affects snapshot equivalence, while unchanged
                -- rows in the same qualified revision can still be reused.
                if not borrowed83 and reuse_previous and prior and rawget(prior,"__gear")==raw
                    and rawget(prior,"__gear_id")==id and rawget(prior,"__temp_overrides")==nil then
                    ok,item=true,prior
                    Perf73.add("item_reuse");Perf73.add("inventory_direct_reuse81")
                else
                    Perf73.add("inventory_resolve81")
                    if shared_resolve then
                        ok,item=pcall(resolve,raw,id,borrowed83==true)
                    elseif borrowed83 then
                        local copied,row=pcall(table.clone,raw)
                        if copied then ok,item=pcall(resolve,row,id) else ok=false end
                    else ok,item=pcall(resolve,raw,id) end
                end
                if not ok or type(item)~="table" then complete=false
                elseif slot_from_item(item) then
                    if item.item_type=="GADGET" or tostring(raw.characterId)==tostring(transient.character_id) then
                        if result[id] then complete=false else
                            result[id]=item
                            if prior~=item then equivalent=false end

                        end
                    else complete=false end
                end
                end
            end
        elseif type(raw)~="table" then complete=false end
    end
    if next(result)==nil then return nil end
    if equivalent and complete then
        for id,item in pairs(previous) do
            Perf73.tick();if result[id]~=item then equivalent=false;break end
        end
        if equivalent then return {inventory=previous,complete=true,signature=transient.inventory_signature,equivalent=true} end
    end
    local words={}
    for id,item in pairs(result) do
        Perf73.tick()
        words[#words+1]=id..":"..tostring(item.parent_pattern or "")..":"..tostring(item.weapon_template or "")
                                ..":"..tostring(item.rarity or "")..":"..tostring(item.item_level or "")..":"..tostring(item.characterLevel or item.character_level or "")
                                ..":"..tostring(item.item_type)..":"..(item.item_type=="GADGET" and (curio_policy and curio_policy.inventory_fingerprint(item) or "") or "")
    end
    table.sort(words)
    local hash=17
    for _,word in ipairs(words) do
        for i=1,#word do hash=(hash*31+word:byte(i))%2147483647 end
        Perf73.tick()
    end
    return {inventory=result,complete=complete,signature=tostring(hash)..":"..tostring(#words)}
end
local function pump_inventory73()
    local job=transient.inventory_job73
    if not job then return end
    if not inventory_job_current73(job) then
        transient.inventory_job73=nil;transient.inventory_fetching=false;transient.inventory_next_retry=now()+5
        Perf73.add("inventory_stale81");return
    end
    if not Perf73.claim("inventory") then return end
    local ok,result=Perf73.resume(job.thread,"inventory")
    if ok and coroutine.status(job.thread)~="dead" then return end
    transient.inventory_job73=nil;transient.inventory_fetching=false
    if not ok or type(result)~="table" or not inventory_job_current73(job) then
        transient.inventory_next_retry=now()+15;return
    end
    local changed=not result.equivalent or result.signature~=transient.inventory_signature or transient.inventory_account67~=job.account
        or transient.inventory_revision67~=job.revision or not transient.inventory_complete67
    transient.inventory_signature=result.signature
    transient.inventory_account67=job.account;transient.inventory_backend67=job.backend
    transient.inventory_revision67=job.revision;transient.inventory_complete67=result.complete
    -- GearService owns the native account-wide raw list. The settled planner
    -- needs an identity witness, while its own filtered items stay retained.
    transient.inventory_native_cache73=job.native_cache and setmetatable({[job.native_cache]=true},{__mode="k"})
    transient.inventory_service73=job.service
    transient.inventory=result.inventory;inventory_snapshot=result.inventory
    transient.inventory_ready=true;transient.inventory_snapshot_at=now()
    if changed then
        transient.legality73=nil;transient.repair_index73=nil;transient.mastery_index73=nil
        local key=transient.proposal and transient.proposal.key or transient.prepare_key
        local keep=false
        if type(key)=='string' and key:sub(1,10)=='INITIAL87#' then
            local profile=player_profile(local_player())
            local id,preset
            if profile then id,preset=find_managed_preset(profile,true) end
            if preset and state.last_runtime and character_id(profile)==transient.character_id
                and optimizer_key(profile,preset,state.last_runtime,true)==key then
                keep=not transient.proposal or API.initial_current87(profile,id,preset,transient.proposal)
            end
        end
        transient.last_applied=nil
        state.prepare_elapsed=PREPARE_INTERVAL;transient.housekeeping_at73=nil
        if keep then
            transient.last_observed=key;Perf73.add('initial_equivalent_inventory91')
        else
            transient.last_observed=nil;transient.pending_since=now()
            retire_plan73("inventory");transient.proposal=nil
        end
    else Perf73.add("equivalent_inventory") end
    Perf73.add("inventory_materializations")
end
-- Qualified native cache witness only; consumers still classify their own
-- complete native raw list. No planner-filtered inventory is exposed.
function API.inventory_witness75(cid,service)
    local account,backend=native_account67()
    local cache_witness=transient.inventory_native_cache73
    return account~=nil and transient.inventory_ready and transient.inventory_complete67==true
        and transient.character_id==cid and transient.inventory_account67==account and transient.inventory_backend67==backend
        and transient.inventory_service73==service and service~=nil and cache_witness~=nil
        and cache_witness[service._cached_gear_list]==true and transient.inventory_revision67==inventory_revision67()
        and gear73.master_valid==true
end
-- Retire only the mod-owned optional consumer. Native cache-mode fetch_gear
-- returns a fresh Promise per consumer; cancelling that pending Promise keeps
-- GearService from cloning an obsolete list for it, without cancelling the
-- shared backend fetch. When cache mode is off we detach, not cancel.
function API.cancel_inventory81()
    local read=transient.inventory_read81
    transient.inventory_read81=nil
    if read then
        local promise=read.promise
        if read.owned and promise and type(promise.is_pending)=="function" and type(promise.cancel)=="function" then
            local ok,pending=pcall(promise.is_pending,promise)
            if ok and pending then pcall(promise.cancel,promise) end
        end
        Perf73.add("inventory_cancel81")
    elseif transient.inventory_job73 then
        Perf73.add("inventory_cancel81")
    end
end
local function start_async_inventory(profile)
    if transient.inventory_fetching or inventory_open() or read_conflict66() then return false end
    local t=now()
    if t<transient.inventory_next_retry or t-transient.inventory_last_attempt<MIN_GEAR_FETCH_GAP then return false end
    local service=Managers and Managers.data_service and Managers.data_service.gear
    local cid=character_id(profile)
    local account,backend=native_account67()
    if not cid or not account or not service or type(service.fetch_gear)~="function" then return false end
    local revision=inventory_revision67()
    if not gear73.master_valid then transient.inventory_next_retry=t+5;return false end
    -- Native GearService owns the shared cache. Only reuse a previously
    -- materialized complete result from this exact service/cache/owner/revision.
    local cache_witness=transient.inventory_native_cache73
    if transient.inventory and transient.inventory_complete67 and transient.inventory_account67==account
        and transient.inventory_backend67==backend and transient.character_id==cid and transient.inventory_service73==service
        and transient.inventory_revision67==revision and cache_witness and cache_witness[service._cached_gear_list] then
        transient.inventory_ready=true;transient.inventory_snapshot_at=t;transient.inventory_last_attempt=t;Perf73.add("inventory_reuse");return true
    end
    local cache_mode=GameParameters and GameParameters.enable_backend_gear_cache==true
    local native_cache=cache_mode and service._cached_gear_list
    -- An optional miss must not restart the native refresh already serving
    -- another consumer. Wait for its result without adding a Promise.
    if cache_mode and not native_cache and service._backend_gear_promise then return false end
    if not Perf73.claim("inventory") then return false end
    transient.inventory_last_attempt=t
    transient.inventory_generation=transient.inventory_generation+1
    local generation=transient.inventory_generation
    if type(native_cache)=="table" and getmetatable(native_cache)==nil then
        local ok,definitions=pcall(MasterItems.get_cached)
        local job={generation=generation,cid=cid,account=account,backend=backend,service=service,revision=revision,
            native_cache=native_cache,definitions=definitions}
        if ok and type(definitions)=="table" and inventory_job_current73(job) then
            -- No full account clone: classify rows under the exact cache
            -- witness, and isolate only selected rows before native resolution.
            job.thread=coroutine.create(function() return materialize73(native_cache,definitions,true) end)
            transient.inventory_job73=job;transient.inventory_fetching=true
            Perf73.add("inventory_native_cache83");return true
        end
        transient.inventory_next_retry=t+5;return false
    end
    local started74,mode74=Perf73.atomic_start74()
    local ok,promise=pcall(service.fetch_gear,service)
    Perf73.atomic_end74("inventory",started74,mode74)
    Perf73.add("inventory_requests")
    if not ok or not promise or type(promise.next)~="function" then transient.inventory_next_retry=t+60;return false end
    transient.inventory_fetching=true
    local read={promise=promise,service=service,revision=revision,
        owned=GameParameters and GameParameters.enable_backend_gear_cache==true}
    transient.inventory_read81=read
    promise:next(function(items)
        Perf73.add("inventory_response81")
        if generation~=transient.inventory_generation or transient.inventory_read81~=read then
            Perf73.add("inventory_stale81");return
        end
        local definitions_ok,definitions=pcall(MasterItems.get_cached)
        local job={generation=generation,cid=cid,account=account,backend=backend,service=service,revision=revision,
            native_cache=service._cached_gear_list,definitions=definitions}
        if not definitions_ok or type(definitions)~="table" or type(items)~="table" or not inventory_job_current73(job) then
            transient.inventory_read81=nil;transient.inventory_fetching=false;transient.inventory_next_retry=now()+5
            Perf73.add("inventory_stale81");return
        end
        job.thread=coroutine.create(function() return materialize73(items,definitions) end)
        transient.inventory_job73=job
        transient.inventory_read81=nil
    end):catch(function()
        if generation==transient.inventory_generation and transient.inventory_read81==read then
            transient.inventory_read81=nil;transient.inventory_fetching=false;transient.inventory_job73=nil
            transient.inventory_next_retry=now()+60;transient.last_error="inventory_fetch_failed"
            Perf73.add("inventory_error81")
        end
    end)
    return true
end

local function existing_plan_score(profile, preset, runtime, layout, specialization,tick73,objectives73)
    local owned_items = {}
    for _, slot in ipairs(WEAPON_SLOTS) do
        local id = current_weapon_id67(preset,slot)
        local item = id and item_for_id(id)
        if item then owned_items[slot] = item end
    end
    -- Re-evaluate the actual saved talents and items against CURRENT incomplete
    -- penances. Comparing against state.last_plan was stale after player edits
    -- or a mission and could discard a genuinely better proposal.
    local result = planner.evaluate_selection(profile, runtime, owned_items, layout,
        specialization, mod.applicability, saved_nodes_from_preset(preset), transient.inventory,tick73,objectives73)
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

local function full_allocation66(profile,nodes)
    local layout,spec=Talent.selection_layouts45(profile)
    if not layout then return false end
    local proof=Talent.verify_saved_selection(profile,nodes,layout,spec)
    if not proof then return false end
    local ability_ok,ability_status=true,nil
    if Dynamic.mode()~='MANUAL' then ability_ok,ability_status=Talent.managed_ability92(profile,nodes,layout,spec) end
    proof.managed_ability_status92=ability_status
    return ability_ok and proof.point_budget==proof.point_spent and proof.expertise_budget==proof.expertise_spent
        and (spec~=nil or tonumber(profile.expertise_points)==0),proof
end
local function settled_allocation66(profile,preset)
    local ok,version=pcall(TalentLayoutParser.talents_version,profile)
    if not ok or not TalentLayoutParser.is_same_version(preset.talents_version,version) then
        transient.managed_ability_observation92=nil;return false
    end
    local saved_ok,proof=full_allocation66(profile,preset.talents)
    local active=tostring(active_preset_id())==tostring(preset.id)
    local native_ok,equal,active_status,active_witness=false,false,'NOT_ACTIVE93',nil
    if active then
        native_ok=full_allocation66(profile,profile.selected_nodes)
        equal=Talent.selection_equal45(profile,preset.talents,profile.selected_nodes)
        if native_ok and Dynamic.mode()~='MANUAL' then native_ok,active_status,active_witness=Talent.managed_ability92(profile,profile.selected_nodes,nil,nil,true) end
    end
    if archetype_name(profile)=='dauntless' then
        local account,saved,backend,save,auth=mod.cache_builder.account_scope85()
        transient.managed_ability_observation92={character=character_id(profile),preset=tostring(preset.id),
            scope94=setmetatable({backend,save,auth},{__mode='v'}),saved_version94=preset.talents_version,
            account=account,save_account=saved,env=rawget(_G,'BACKEND_ENV'),layout=version,mode=Dynamic.mode(),
            status=proof and proof.managed_ability_status92,budget=profile.talent_points,spec=profile.expertise_points,
            saved_full=saved_ok==true,active=active,native_full=native_ok==true,active_status=active_status,
            saved_native_equal=active and equal==true or false,
            saved_nodes=API.selection_observation93(preset.talents),
            native_nodes=active and API.selection_observation93(profile.selected_nodes) or nil,
            active_slots=active_witness and active_witness.slots,
            effective_talents=active and profile.talents and API.effective_observation93(profile.talents) or nil}
    end
    return saved_ok and (not active or native_ok and equal)
end
-- Export only an exact current saved/native observation, never imply active
-- readiness from a saved-only plan or from an unsettled persistence witness.
function API.selection_observation93(nodes)
    local out={}
    for k,v in pairs(type(nodes)=='table' and nodes or {}) do out[k]=type(v)=='table' and shallow_copy(v) or v end
    return out
end
function API.effective_observation93(talents)
    local out={}
    for k,v in pairs(type(talents)=='table' and talents or {}) do
        if type(v)=='table' and v.target_slot then out[k]={tier=v.tier,target_slot=v.target_slot,node_name=v.node_name} end
    end
    return out
end
function API.effective_matches93(expected,talents)
    if type(expected)~='table' or type(talents)~='table' then return false end
    local count=0
    for k,v in pairs(talents) do
        if type(v)=='table' and v.target_slot then
            local w=expected[k]
            if not w or w.tier~=v.tier or w.target_slot~=v.target_slot or w.node_name~=v.node_name then return false end
            count=count+1
        end
    end
    for _ in pairs(expected) do count=count-1 end
    return count==0
end
function API.managed_observation93(profile)
    local o=transient.managed_ability_observation92
    if not o or not profile or archetype_name(profile)~='dauntless' then return nil end
    local account,saved,backend,save,auth=mod.cache_builder.account_scope85()
    local managed,preset=find_managed_preset(profile,true)
    local ok,version=pcall(TalentLayoutParser.talents_version,profile)
    local active=tostring(active_preset_id())==tostring(managed)
    if not account or not preset or not ok or o.account~=account or o.save_account~=saved or o.env~=rawget(_G,'BACKEND_ENV')
        or not o.scope94 or o.scope94[1]~=backend or o.scope94[2]~=save or o.scope94[3]~=auth
        or o.saved_version94~=preset.talents_version
        or o.character~=character_id(profile) or o.preset~=tostring(managed) or o.layout~=version
        or o.budget~=profile.talent_points or o.spec~=profile.expertise_points or o.mode~=Dynamic.mode()
        or o.active~=active or not Dynamic.exact_metadata93(o.saved_nodes,preset.talents or {})
        or active and (not Dynamic.exact_metadata93(o.native_nodes,profile.selected_nodes or {})
            or not API.effective_matches93(o.effective_talents,profile.talents)) then
        transient.managed_ability_observation92=nil;return nil
    end
    local pending=Dynamic.saved_recovery_pending87(profile,managed)
    local out={character=o.character,preset=o.preset,budget=o.budget,status=o.status,active=o.active,
        saved_full=o.saved_full,native_full=o.native_full,active_status=o.active_status,
        saved_native_equal=o.saved_native_equal,recovery_pending=pending,
        saved_policy_dual=o.status=='DAUNTLESS_DUAL_READY92',active_slots=o.active_slots and API.selection_observation93(o.active_slots) or nil,
        active_policy_dual=o.active and o.saved_full and o.native_full and o.saved_native_equal and o.active_status=='DAUNTLESS_DUAL_READY92'}
    out.active_dual_ready=out.active_policy_dual and not pending and o.mode~='MANUAL'
    return out
end
local function contains_objectives67(a,b)
    local set={};for _,id in ipairs(a or {}) do set[id]=true end
    for _,id in ipairs(b or {}) do if not set[id] then return false end end
    return true
end
local function equal_objectives67(a,b) return contains_objectives67(a,b) and contains_objectives67(b,a) end
local function better_pair67(a,b)
    if not b then return true end
    -- Preserve the concrete objective set ahead of progression preference.
    local pa,pb=a.practical or 100*(a.count or 0),b.practical or 100*(b.count or 0)
    if pa~=pb then return pa>pb end
    if a.count~=b.count then return a.count>b.count end
    if not equal_objectives67(a.class_objectives67,b.class_objectives67) then
        if contains_objectives67(a.class_objectives67,b.class_objectives67) then return true end
        if contains_objectives67(b.class_objectives67,a.class_objectives67) then return false end
        -- Equal counts of different objectives are not a Mastery tie.
        if a.existing_objectives67~=b.existing_objectives67 then return a.existing_objectives67>b.existing_objectives67 end
        return planner.better_score(a,b)
    end
    if a.retained_incomplete67~=b.retained_incomplete67 then return a.retained_incomplete67>b.retained_incomplete67 end
    if a.gain67~=b.gain67 then return a.gain67>b.gain67 end
    -- No forced rotation between completed, unknown or equivalent unfinished tracks.
    if a.retained67~=b.retained67 then return a.retained67>b.retained67 end
    return planner.better_score(a,b)
end
local function improvement_is_meaningful(profile,preset,runtime,proposal,existing73)
    -- Newly spendable main OR specialization points defeat score hysteresis.
    if not settled_allocation66(profile,preset) then return true end
    local existing=existing73 or existing_plan_score(profile,preset,runtime,main_layout(profile),specialization_layout(profile))
    if proposal.rating.gain67>0 and contains_objectives67(proposal.rating.class_objectives67,existing.class_objectives67)
        and (proposal.rating.practical or 0)>=(existing.practical or 0) then return true end
    return should_accept_candidate(existing,proposal.rating,next(proposal.curio_changes or {})~=nil,
        preset.penance_advisor_version,preset.penance_advisor_last_signature~=nil)
end

-- First allocate the native budget on the existing equipment. No alternative
-- catalogue ranking, Curio optimization or Mastery preference is required.
-- Read only the exact saved/live gear references from the current native
-- GearService cache. A positive row is not a completeness or economic proof.
-- At most ten physical IDs; never iterate/materialize the account here.
function API.initial_items96(profile,preset)
    if type(profile)~='table' or type(preset)~='table' or type(preset.loadout)~='table'
        or preset.penance_advisor_managed~=true or tostring(preset.penance_advisor_character_id)~=character_id(profile) then return nil end
    local account,backend=native_account67()
    local cid=character_id(profile)
    local revision=inventory_revision67()
    local service=Managers and Managers.data_service and Managers.data_service.gear
    if not account or not cid or not service or not gear73.master_valid or cid~=transient.character_id
        or account~=transient.owner_account67 or backend~=transient.owner_backend67 then return nil end
    local active,known=active_preset_id()
    if not known then return nil end
    local cache=GameParameters and GameParameters.enable_backend_gear_cache==true and service._cached_gear_list
    local complete=transient.inventory_ready and transient.inventory_complete67 and transient.inventory_revision67==revision
        and transient.inventory_account67==account and transient.inventory_backend67==backend
        and transient.inventory_service73==service and (not transient.inventory_native_cache73
            or transient.inventory_native_cache73[service._cached_gear_list])
    if type(cache)~='table' then cache=nil end
    local wanted,unlocked={},{}
    local function collect(loadout)
        if type(loadout)~='table' then return false end
        for _,slots in ipairs({WEAPON_SLOTS,CURIO_SLOTS}) do
            for _,slot in ipairs(slots) do
                local id=loadout[slot]
                if id~=nil then
                    if type(id)~='string' or id=='' then return false end
                    wanted[id]=true
                    if EquipmentRules60.slot_unlocked(profile,slot) then unlocked[id]=true end
                end
            end
        end
        return true
    end
    if not collect(preset.loadout) or tostring(active)==tostring(preset.id) and not collect(profile.loadout_item_ids) then return nil end
    local prior=transient.initial_gear96
    local result,raw_rows={},{}
    local reuse=prior and prior.account==account and prior.backend==backend and prior.revision==revision and prior.cid==cid
        and prior.service==service and (not cache and prior.cache==nil or cache and prior.cache and prior.cache[cache])
    for id in pairs(wanted) do
        local full=complete and transient.inventory[id]
        local raw=cache and rawget(cache,id) or not cache and type(full)=='table' and rawget(full,'__gear')
        if raw then
            if type(raw)~='table' or raw.uuid~=id or raw.gear_id~=nil and raw.gear_id~=id
                or raw.gearId~=nil and raw.gearId~=id or raw.characterId~=nil and raw.character_id~=nil and raw.characterId~=raw.character_id
                or tostring(raw.characterId or raw.character_id)~=cid then return nil end
            local name=type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
            if type(name)~='string' or not MasterItems.item_exists(name) then return nil end
            raw_rows[id]=raw
            local item=reuse and prior.raw_rows[id]==raw and prior.items[id]
            if not item then
                local ok,materialized=pcall(MasterItems.get_item_instance,table.clone(raw),id)
                if not ok or type(materialized)~='table' or materialized.name~=name
                    or rawget(materialized,'__gear_id')~=id or rawget(materialized,'__temp_overrides')~=nil then return nil end
                item=materialized
            end
            result[id]=item
        else
            -- The pinned native InventoryBackgroundView._get_item accepts an
            -- exact master reference only when the actual item is always_owned.
            local master=MasterItems.item_exists(id) and MasterItems.get_item(id)
            if type(master)=='table' and master.name==id and master.always_owned==true then result[id]=master
            elseif unlocked[id] then return nil end
        end
    end
    if revision~=inventory_revision67() or account~=native_account67()
        or service~=(Managers and Managers.data_service and Managers.data_service.gear)
        or cache and service._cached_gear_list~=cache then return nil end
    transient.initial_gear96={items=result,raw_rows=raw_rows,account=account,backend=backend,cid=cid,revision=revision,
        service=service,cache=cache and setmetatable({[cache]=true},{__mode='k'})}
    return result,account,backend,revision
end
function API.initial_weapon_key91(profile,preset,items)
    items=items or API.initial_items96(profile,preset)
    if not items then return 'CURRENT_WEAPON_UNKNOWN91' end
    local parts={}
    for _,slot in ipairs(WEAPON_SLOTS) do
        local id=gear_id_of(preset and preset.loadout and preset.loadout[slot])
        local item=id and items[id]
        if not item or not EquipmentRules60.item_allowed(profile,item,slot) then return 'CURRENT_WEAPON_UNKNOWN91' end
        -- Include exact identity and all direct native weapon fields used by
        -- the initial solver, plus the canonical trait classification.
        local function append(value)
            local v=type(value)..':'..tostring(value)
            parts[#parts+1]=tostring(#v)..':'..v
        end
        append(id)
        for _,field in ipairs({'item_type','parent_pattern','weapon_template','name','display_name','rarity','item_level','characterLevel','character_level'}) do append(item[field]) end
        local traits=planner.weapon_traits(item,archetype_name(profile))
        local names={};for name,value in pairs(traits or {}) do if value then names[#names+1]=name end end
        table.sort(names);append(table.concat(names,'|'))
    end
    return table.concat(parts)
end
function API.initial_equipment87(profile,managed_id,preset)
    if type(profile)~='table' or Dynamic.mode()=='MANUAL' or not preset or preset.penance_advisor_managed~=true
        or tostring(preset.penance_advisor_character_id)~=character_id(profile)
        or tostring(preset.id)~=tostring(managed_id) then return nil end
    local items,account,backend,revision=API.initial_items96(profile,preset)
    if not items then return nil end
    local active,known=active_preset_id()
    if not known then return nil end
    local saved,live
    if tostring(active)==tostring(managed_id) then
        if not Dynamic.active_edit_enabled() then return nil end
        saved,live=EquipmentRules60.talent_pair90(profile,preset.loadout,profile.loadout_item_ids,items)
    else
        saved=EquipmentRules60.talent_equipment90(profile,preset.loadout,items)
    end
    if not saved then return nil end
    local proof={gear=saved.gear,slot_states90=saved.states,live90=live and live.gear,
        live_states90=live and live.states,weapon=detect_manual_slots(preset,'weapon',WEAPON_SLOTS),
        curio=detect_manual_slots(preset,'curio',CURIO_SLOTS),active=tostring(active),
        account=account,backend=backend,revision=revision,weapon_key91=API.initial_weapon_key91(profile,preset,items)}
    if proof.weapon_key91=='CURRENT_WEAPON_UNKNOWN91' then return nil end
    for _,pins in ipairs({proof.weapon,proof.curio}) do
        for slot,id in pairs(pins) do
            if EquipmentRules60.slot_unlocked(profile,slot) and tostring(id)~=proof.gear[slot] then return nil end
        end
    end
    return proof
end
function API.initial_current87(profile,managed_id,preset,proposal)
    local a=proposal and proposal.initial_witness87
    local b=API.initial_equipment87(profile,managed_id,preset)
    if not a or not b or a.active~=b.active or a.account~=b.account or a.backend~=b.backend
        or a.weapon_key91~=b.weapon_key91 or not selection_equal(a.gear,b.gear)
        or not EquipmentRules60.slot_states_equivalent95(a.slot_states90,b.slot_states90)
        or (a.live90==nil)~=(b.live90==nil) or not selection_equal(a.live90 or {},b.live90 or {})
        or not EquipmentRules60.slot_states_equivalent95(a.live_states90 or {},b.live_states90 or {})
        or not selection_equal(a.weapon,b.weapon) or not selection_equal(a.curio,b.curio)
        or next(proposal.curio_changes or {}) then return false end
    for _,slot in ipairs(WEAPON_SLOTS) do
        local entry=proposal.choices and proposal.choices[slot]
        if not entry or entry.gear_id~=b.gear[slot] then return false end
    end
    for slot in pairs(proposal.choices or {}) do
        if slot~='slot_primary' and slot~='slot_secondary' then return false end
    end
    -- Pure selection reuse never grants a stale inventory revision authority.
    if b.revision~=inventory_revision67() then return false end
    proposal.inventory_revision67=b.revision
    a.revision=b.revision
    a.slot_states90=b.slot_states90;a.live_states90=b.live_states90
    return true
end
function API.initial_plan87(profile,managed_id,preset,runtime,key,layout,spec,version)
    local proof=API.initial_equipment87(profile,managed_id,preset)
    if not proof or settled_allocation66(profile,preset) then return nil,'initial_equipment_changed87' end
    local current=API.initial_items96(profile,preset)
    if not current then return nil,'initial_equipment_unknown87' end
    local items,choices={},{}
    for _,slot in ipairs(WEAPON_SLOTS) do
        local id=proof.gear[slot];local item=current[id]
        if not EquipmentRules60.item_allowed(profile,item,slot) then return nil,'initial_equipment_unknown87' end
        items[slot]=item;choices[slot]={gear_id=id,manual=proof.weapon[slot]~=nil,current67=true}
    end
    local seed
    if TalentLayoutParser.is_same_version(preset.talents_version,version) then
        seed=Talent.normalize_selection45(profile,preset.talents,layout,spec,Perf73.tick)
    end
    local objectives,mapping=planner.objectives(runtime,archetype_name(profile),mod.applicability,items,items,Perf73.tick)
    local selected,result=planner.plan(profile,runtime,items,layout,spec,mod.applicability,TalentLayoutParser,
        {yield_per_point=true,available_items=items,seed_selection68=seed,tick73=Perf73.tick,
        objectives73=objectives,mapping73=mapping,managed_ability_policy92=Dynamic.mode()~="MANUAL"})
    if not selected or not result or result.allocation_status66~='FULL'
        or result.points_unspent~=0 or result.expertise_unspent~=0 or not full_allocation66(profile,selected) then
        return nil,result and result.error or 'initial_allocation_search_incomplete87'
    end
    result.candidate_builds_tested=1;result.selected_rank=1;result.offense_is_measured_dps=false
    mod:info('SMART POKUTY87 initial allocation budget=%d used=%d expertise=%d used=%d',
        result.point_budget,result.point_spent,result.expertise_budget,result.expertise_spent)
    if result.managed_ability_status92 then
        local slots=result.managed_ability_witness92.slots
        mod:info('SMART POKUTY92 plan=%s F=%s G=%s',result.managed_ability_status92,
            slots.slot_combat_ability and slots.slot_combat_ability.talent or 'UNSELECTED',
            slots.slot_grenade_ability and slots.slot_grenade_ability.talent or 'UNSELECTED')
    end
    return {key=key,managed_id=managed_id,character_id=character_id(profile),selected=selected,
        choices=choices,manual=proof.weapon,curio_changes={},manual_curios=proof.curio,
        rating={combat=result.combat_score,survival=result.survival_score,extra_count=result.other_actionable_penances},
        diagnostics=result,inventory_revision67=proof.revision,initial_allocation86=true,initial_witness87=proof}
end

local function build_proposal(profile, managed_id, preset, runtime, key)
    local layout = main_layout(profile)
    if not layout then return nil, "layout_missing" end
    local spec = specialization_layout(profile)
    local blocked=Dynamic.layout_blocker66(profile)
    if blocked then return nil,blocked end
    local version_ok,current_version=pcall(TalentLayoutParser.talents_version,profile)
    if not version_ok then return nil,"native_layout_unavailable" end
    local prior,prior_reason=Dynamic.saved_witness66(profile,preset,current_version)
    if not prior then return nil,prior_reason end
    -- A saved obsolete layout is a rollback witness only, not a current plan.
    if key:sub(1,10)=="INITIAL87#" then
        return API.initial_plan87(profile,managed_id,preset,runtime,key,layout,spec,current_version)
    end

    local lists, manual, weapon_reason=select_weapons(profile,preset,runtime)
    if not lists then return nil,weapon_reason end
    local current_items,current_valid={},true
    for _,slot in ipairs(WEAPON_SLOTS) do
        local item=item_for_id(current_weapon_id67(preset,slot))
        if item and EquipmentRules60.item_allowed(profile,item,slot) then current_items[slot]=item else current_valid=false end
    end
    local objectives73,mapping73=planner.objectives(runtime,archetype_name(profile),mod.applicability,nil,nil,Perf73.tick)
    local existing=existing_plan_score(profile,preset,runtime,layout,spec,Perf73.tick,objectives73)
    local curio_changes, manual_curios = select_curios(profile, preset)
    local melee = lists.slot_primary or {}
    local ranged = lists.slot_secondary or {}
    if #melee == 0 then melee = {false} end
    if #ranged == 0 then ranged = {false} end
    local winning, winning_score, tried = nil, nil, 0
    local local_exhausted68=false
    -- Rank exact native-legal shortlist pairs once. Their individual frontiers
    -- are cooperatively scheduled by this existing managed planner coroutine.
    -- Candidate scores already prioritize achievable penances, not only Power.
    local candidate_pairs = {}
    for _, first in ipairs(melee) do
        for _, second in ipairs(ranged) do
            Perf73.tick()
            candidate_pairs[#candidate_pairs + 1] = {
                first = first, second = second,
                score = (first and first.score or 0) + (second and second.score or 0),
                gain67=(first and first.gain67 or 0)+(second and second.gain67 or 0),
                retained67=(first and first.retained67 or 0)+(second and second.retained67 or 0),
                key = tostring(first and first.gear_id or "") .. ":" .. tostring(second and second.gear_id or ""),
            }
        end
    end
    table.sort(candidate_pairs, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.key < b.key
    end)
    -- Keep baseline, independently compatible slot alternatives and pairs
    -- progressing both slots in the bounded joint evaluation. No quality-only
    -- shortlist can exclude all known incomplete families.
    local ranked,used={},{}
    local function add_pair(pair)
        if pair and not used[pair.key] then used[pair.key]=true;ranked[#ranked+1]=pair end
    end
    for _,pair in ipairs(candidate_pairs) do if pair.retained67==2 then add_pair(pair);break end end
    local by_mastery={};for i,pair in ipairs(candidate_pairs) do by_mastery[i]=pair end
    table.sort(by_mastery,function(a,b)
        if a.gain67~=b.gain67 then return a.gain67>b.gain67 end
        if a.score~=b.score then return a.score>b.score end
        if a.retained67~=b.retained67 then return a.retained67>b.retained67 end
        return a.key<b.key
    end)
    for _,pair in ipairs(by_mastery) do if pair.gain67==2 then add_pair(pair);break end end
    for _,slot in ipairs(WEAPON_SLOTS) do
        local count=0
        for _,pair in ipairs(by_mastery) do
            local candidate=pair.second;if slot=="slot_primary" then candidate=pair.first end
            if candidate and candidate.gain67==1 and pair.retained67==1 then
                add_pair(pair);count=count+1;if count>=3 then break end
            end
        end
    end
    for i=1,math.min(5,#candidate_pairs) do add_pair(candidate_pairs[i]) end
    for _,pair in ipairs(by_mastery) do if pair.gain67>0 then add_pair(pair) end end
    for _,pair in ipairs(candidate_pairs) do add_pair(pair) end
    local seed68
    local same_version=TalentLayoutParser.is_same_version(preset.talents_version,current_version)
    if same_version then seed68=Talent.normalize_selection45(profile,preset.talents,layout,spec,Perf73.tick) end
    local next_pair,active_pairs=1,{}
    local layout_cache83,searches83={},{}
    local function start_pair68(pair)
        local first,second=pair.first,pair.second
        local choices,items={},{}
        if first then choices.slot_primary=first;if first.item then items.slot_primary=first.item end end
        if second then choices.slot_secondary=second;if second.item then items.slot_secondary=second.item end end
        local available_items=transient.inventory
        local seed=seed68
        local identity=planner.search_equivalence83(profile,runtime,items,objectives73,Perf73.tick)
        local search
        for _,entry in ipairs(searches83) do
            if entry.identity==identity and entry.seed==seed then search=entry;break end
        end
        if not search then
            search={identity=identity,seed=seed,thread=coroutine.create(function()
                return planner.plan(profile,runtime,items,layout,spec,mod.applicability,TalentLayoutParser,
                    {yield_per_point=true,available_items=available_items,seed_selection68=seed,
                        tick73=Perf73.tick,objectives73=objectives73,mapping73=mapping73,layout_cache83=layout_cache83,
                        managed_ability_policy92=Dynamic.mode()~="MANUAL"})
            end)}
            if #searches83>=24 then
                for i,entry in ipairs(searches83) do if entry.done then table.remove(searches83,i);break end end
            end
            if #searches83<24 then searches83[#searches83+1]=search end
        end
        return {first=first,second=second,choices=choices,items=items,search=search}
    end
    local cursor=1
    while next_pair<=#ranked or #active_pairs>0 do
        while #active_pairs<MAX_ACTIVE_PAIR_SEARCHES68 and next_pair<=#ranked do
            active_pairs[#active_pairs+1]=start_pair68(ranked[next_pair]);next_pair=next_pair+1
            Perf73.add("planner_pair_started82")
        end
        Perf73.tick()
        local pair=active_pairs[cursor]
        local first,second,choices,items=pair.first,pair.second,pair.choices,pair.items
        Perf73.add("planner_pair_resume82")
        local search=pair.search
        local selected,result
        if not search.done then
            local ok
            ok,selected,result=coroutine.resume(search.thread)
            if not ok then error(selected) end
            if coroutine.status(search.thread)=='dead' then
                search.done=true;search.selected=selected;search.result=result;search.thread=nil
            end
        else selected,result=search.selected,search.result end
        if not search.done then
            cursor=cursor%#active_pairs+1
            coroutine.yield("SEARCH_INCOMPLETE68")
        else
            table.remove(active_pairs,cursor)
            Perf73.add("planner_pair_completed82")
            if cursor>#active_pairs then cursor=1 end
            tried=tried+1
            if selected then
                -- Equipment contributes to final damage and control scoring.
                local weapon_meta = planner.equipment_score(items, profile)
                local rating = {
                    count = result.class_actionable_penances or 0,
                    practical = result.practical_objective_score,
                    penance_support = result.penance_support,retained_ability92=result.retained_ability92,
                    time = result.completion_time_proxy or 0,
                    reward = result.penance_priority_total or 0,
                    -- A bounded quality tie-break distinguishes weapon copies.
                    combat = (result.combat_score or 0) + (weapon_meta.offense or 0) +
                        math.min(15, (tonumber(first and first.quality) or 0) / 2000) +
                        math.min(15, (tonumber(second and second.quality) or 0) / 2000),
                    survival = (result.survival_score or 0) + (weapon_meta.survival or 0),
                    extra_count = result.other_actionable_penances or 0,
                    class_objectives67=result.class_objectives67 or {},
                    gain67=(first and first.gain67 or 0)+(second and second.gain67 or 0),
                    retained67=(first and first.retained67 or 0)+(second and second.retained67 or 0),
                    retained_incomplete67=(first and first.retained_incomplete67 or 0)+(second and second.retained_incomplete67 or 0),
                    existing_objectives67=0,
                    source_bonus = (first and first.source_preferred and 1 or 0) +
                        (second and second.source_preferred and 1 or 0),
                }
                local set={};for _,id in ipairs(rating.class_objectives67) do set[id]=true end
                for _,id in ipairs(existing.class_objectives67 or {}) do if set[id] then rating.existing_objectives67=rating.existing_objectives67+1 end end
                if first and second and first.mastery_track67 and first.mastery_track67==second.mastery_track67 and rating.gain67==2 then rating.gain67=1 end
                local compatible=true
                if rating.gain67>0 and current_valid then
                    -- Same proposed talents, original weapons: do not make a
                    -- concrete achievable penance impossible for Mastery XP.
                    local original=planner.evaluate_selection(profile,runtime,current_items,layout,spec,mod.applicability,selected,transient.inventory,Perf73.tick,objectives73)
                    compatible=contains_objectives67(rating.class_objectives67,original.class_objectives67)
                        and contains_objectives67(rating.class_objectives67,existing.class_objectives67)
                end
                local unspent=result.points_unspent+result.expertise_unspent
                local previous=winning and (winning.diagnostics.points_unspent+winning.diagnostics.expertise_unspent)
                if compatible and (previous==nil or unspent<previous or (unspent==previous and better_pair67(rating,winning_score))) then
                    winning_score = rating
                    winning = {key = key, managed_id = managed_id,
                        character_id = character_id(profile), selected = selected,
                        choices = choices, manual = manual,
                        curio_changes = curio_changes, manual_curios = manual_curios,
                        rating=rating,diagnostics=result,mastery_stamp67=transient.mastery_stamp67,
                        inventory_revision67=transient.inventory_revision67}
                end
            else
                if result and result.error=="LOCAL_SEARCH_EXHAUSTED68" then local_exhausted68=true end
                if not winning then transient.last_error=result and result.error or "invalid_candidate" end
            end
            -- A fully allocated verified selection is a useful seed for the
            -- next distinct equipment pair. Objective compatibility is still
            -- scored separately and revalidated for that pair.
            if winning then seed68=winning.selected end
            coroutine.yield("PAIR_COMPLETED68")
        end
    end
    if not winning then return nil,local_exhausted68 and "LOCAL_SEARCH_EXHAUSTED68" or transient.last_error or "all_equipment_candidates_invalid" end
    local d=winning.diagnostics
    mod:info("SMART POKUTY66 NATIVE_POINT_BUDGET=%d POINTS_ALLOCATED=%d POINTS_UNSPENT=%d EXPERTISE_BUDGET=%d EXPERTISE_ALLOCATED=%d EXPERTISE_UNSPENT=%d ALLOCATION_STATUS=%s ALLOCATION_BLOCKER=%s",
        d.point_budget,d.point_spent,d.points_unspent,d.expertise_budget,d.expertise_spent,d.expertise_unspent,
        d.allocation_status66,tostring(d.allocation_blocker66 or "none"))
    if d.points_unspent~=0 or d.expertise_unspent~=0 then
        return nil,"allocation_search_bound66"
    end
    winning.diagnostics.candidate_builds_tested = tried
    winning.diagnostics.weapon_meta_version = mod.penance_weapon_meta and
        mod.penance_weapon_meta.version or "none"
    winning.diagnostics.offense_is_measured_dps = false
    winning.diagnostics.selected_rank = 1
    -- Do not thrash the slot to gain negligible DPS or cosmetics changes.
    if not winning.initial_allocation86 and not improvement_is_meaningful(profile, preset, runtime, winning,existing) then
        winning.skipped_by_hysteresis = true
    end
    return winning
end

local function apply_proposal(profile, managed_id, preset, proposal)
    if not proposal or not preset then return false,'proposal_context_changed67' end
    if not is_social_hub() or not Perf73.hub_ready74() then return false,'PENDING_BUILD_CHANGE' end
    if inventory_open() then return false,'inventory_or_loadout_view_open' end
    if write_conflict67() then return false,'other_loadout_operation' end
    if not mod.cache_builder.qualified73(local_player(),state.last_runtime) then return false,"proposal_context_changed67" end
    local cache_witness=transient.inventory_native_cache73
    local account,backend=native_account67()
    if proposal.initial_allocation86 then
        if not API.initial_current87(profile,managed_id,preset,proposal) then return false,'initial_equipment_changed87' end
        if account~=proposal.initial_witness87.account or backend~=proposal.initial_witness87.backend then return false,'proposal_account_changed67' end
    else
        if transient.inventory_fetching then return false,'inventory_not_ready' end
        if not transient.inventory_ready or not transient.inventory_complete67 or transient.inventory_revision67~=inventory_revision67() or not gear73.master_valid
            or cache_witness and not cache_witness[transient.inventory_service73._cached_gear_list] then return false,"inventory_generation_changed67" end
        if proposal.inventory_revision67~=transient.inventory_revision67 then return false,"proposal_inventory_generation_changed67" end
        if account~=transient.inventory_account67 or backend~=transient.inventory_backend67 then return false,"proposal_account_changed67" end
    end
    if (not proposal.initial_allocation86 and proposal.mastery_stamp67~=refresh_mastery67())
        or optimizer_key(profile,preset,state.last_runtime,proposal.initial_allocation86)~=proposal.key then return false,"proposal_context_changed67" end
    if Dynamic.saved_recovery_pending87(profile,managed_id) then return false,"saved_recovery_required" end
    if not proposal.reservation87 or not selection_equal(proposal.reservation87.weapon,detect_manual_slots(preset,'weapon',WEAPON_SLOTS))
        or not selection_equal(proposal.reservation87.curio,detect_manual_slots(preset,'curio',CURIO_SLOTS)) then
        return false,'proposal_manual_pin_changed87'
    end
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    if bi and type(bi.penance_write_conflict66)=="function" then
        local ok,blocked=pcall(bi.penance_write_conflict66)
        if not ok or blocked then return false,"other_loadout_operation" end
    end
    local active, active_known = active_preset_id()
    if not active_known then return false end
    local managed_active = active ~= nil and tostring(active) == tostring(managed_id)
    -- Selected ordinary builds remain protected; managed edits require an authorized maintenance mode.
    if managed_active and not Dynamic.active_edit_enabled() then return false end
    if transient.active_apply_inflight then return false end
    if not profile or character_id(profile) ~= proposal.character_id then return false end
    if tostring(preset.id) ~= tostring(managed_id) or preset.penance_advisor_managed ~= true then return false end
    if type(ProfileUtils.save_talent_nodes_for_profile_preset) ~= "function" then return false end
    -- HOTFIX39: recheck game-rule legality on the exact live profile/layout
    -- before modifying even the INACTIVE Pokuty preset.
    local legal, legal_reason = planner.verify_proposal(profile, proposal.selected,
        proposal.diagnostics, main_layout(profile), specialization_layout(profile))
    if Dynamic.layout_blocker66(profile) then return false,Dynamic.layout_blocker66(profile) end
    if Dynamic.mode()~='MANUAL' then
        local ability_ok,ability_reason=Talent.managed_ability92(profile,proposal.selected,main_layout(profile),specialization_layout(profile))
        if not ability_ok then return false,ability_reason end
    end
    if not legal or not full_allocation66(profile,proposal.selected) then
        transient.last_error = "illegal_talent_proposal:" .. tostring(legal_reason)
        -- Fail closed and throttle retries: do not log this every frame.
        return false, transient.last_error
    end
    if proposal.initial_allocation86 and not API.initial_current87(profile,managed_id,preset,proposal) then
        return false,'initial_equipment_changed87'
    end
    local current = saved_nodes_from_preset(preset)
    local talents_changed = not settled_allocation66(profile,preset) or not Talent.selection_equal45(profile,current,proposal.selected)
    local pending_weapons = {}
    local weapon_replanning_allowed =
        preset.penance_advisor_weapon_plan_initialized == false
        or mod:get("penance_allow_weapon_changes") == true
    if not weapon_replanning_allowed then
        for slot, entry in pairs(proposal.choices or {}) do
            local saved = gear_id_of((preset.loadout or {})[slot]) or (preset.loadout or {})[slot]
            if entry.gear_id and tostring(entry.gear_id) ~= tostring(saved or "") then
                transient.last_error = "weapon_changes_disabled:" .. tostring(slot)
                return false
            end
        end
    end
    local live_pins=detect_manual_slots(preset,"weapon",WEAPON_SLOTS)
    local initial_items96=proposal.initial_allocation86 and API.initial_items96(profile,preset)
    if proposal.initial_allocation86 and not initial_items96 then return false,'inventory_not_ready' end
    for slot,entry in pairs(proposal.choices) do
        if live_pins[slot] and tostring(live_pins[slot])~=tostring(entry.gear_id) then return false,"manual_weapon_pin_changed67" end
        if entry.gear_id and not entry.locked and not EquipmentRules60.item_allowed(profile,
            initial_items96 and initial_items96[entry.gear_id] or not proposal.initial_allocation86 and item_for_id(entry.gear_id), slot) then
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
            if previous_id and EquipmentRules60.slot_unlocked(profile,slot) and EquipmentRules60.must_clear_saved(profile, previous, slot) then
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
    if proposal.initial_allocation86 and #pending_weapons~=0 then return false,'initial_equipment_changed87' end
    local metadata_pins91={weapon=shallow_copy(preset.penance_advisor_manual_weapons),curio=shallow_copy(preset.penance_advisor_manual_curios)}
    local function finalize(observed_profile,observed_preset)
        if not observed_profile or not observed_preset or character_id(observed_profile)~=proposal.character_id
            or tostring(observed_preset.id)~=tostring(managed_id) or observed_preset.penance_advisor_managed~=true
            or not selection_equal(metadata_pins91.weapon,observed_preset.penance_advisor_manual_weapons or {})
            or not selection_equal(metadata_pins91.curio,observed_preset.penance_advisor_manual_curios or {}) then return false end
        local profile,preset=observed_profile,observed_preset
        local target93=Dynamic.metadata_witness91(preset)
        local stamp91
        if state.last_runtime and tostring(active_preset_id()) == tostring(managed_id)
            and (Dynamic.mode() == "AUTO_SWITCH_MANAGED" or Dynamic.mode() == "AUTO_ADAPT_ACTIVE") then
            stamp91 = activation_stamp(profile, state.last_runtime)
        end
        if not talents_changed and #pending_weapons == 0 and not proposal.initial_allocation86 then
            target93.penance_advisor_manual_weapons = shallow_copy(proposal.manual)
            target93.penance_advisor_manual_curios = shallow_copy(proposal.manual_curios)
            target93.penance_advisor_weapon_plan_initialized = true
            target93.penance_advisor_version = MANAGED_VERSION
            target93.penance_advisor_last_signature = proposal.key
            return true,function()
                if stamp91 then transient.last_activation_stamp=stamp91 end
                transient.last_applied = proposal.key
                transient.last_error = nil
                transient.failed_key = nil
                transient.skipped_unchanged = transient.skipped_unchanged + 1
            end,target93
        end
        if not proposal.initial_allocation86 then
            local auto = shallow_copy(preset.penance_advisor_auto_weapons)
            for slot, entry in pairs(proposal.choices) do
                if entry.manual then auto[slot] = nil else auto[slot] = entry.gear_id end
            end
            target93.penance_advisor_auto_weapons = auto
            target93.penance_advisor_manual_weapons = shallow_copy(proposal.manual)
            target93.penance_advisor_manual_curios = shallow_copy(proposal.manual_curios)
            local auto_curios = shallow_copy(preset.penance_advisor_auto_curios)
            for _, change in ipairs(pending_weapons) do
                if change.slot:match("^slot_attachment_[123]$") then
                    auto_curios[change.slot] = change.clear and nil or change.gear_id
                end
            end
            target93.penance_advisor_auto_curios = auto_curios
        end
        -- The save can alter preset.loadout. Mark the current effective signature as done
        -- so the next update does not rebuild purely because our own gear changed.
        local fresh_signature = proposal.key
        local live_runtime = state.last_runtime
        if live_runtime and not proposal.initial_allocation86 then
            local projected=shallow_copy(preset)
            for k,v in pairs(target93) do projected[k]=v end
            fresh_signature=optimizer_key(profile,projected,live_runtime)
        end
        if proposal.initial_allocation86 then
            -- This is a verified budget allocation, not terminal optimization.
            target93.penance_advisor_last_signature=nil
        else
            target93.penance_advisor_last_signature=fresh_signature
            target93.penance_advisor_weapon_plan_initialized=true
        end
        target93.penance_advisor_version=MANAGED_VERSION
        return true,function()
        if proposal.initial_allocation86 then
            transient.last_applied=nil;transient.last_observed=nil;transient.pending_key=nil
            state.prepare_elapsed=PREPARE_INTERVAL
        else
            transient.last_observed=fresh_signature;transient.pending_key=fresh_signature;transient.last_applied=fresh_signature
        end
        if stamp91 then transient.last_activation_stamp=stamp91 end
        transient.last_error = nil
        transient.failed_key = nil
        local summary_weapons = {}
        for slot, entry in pairs(proposal.choices) do
            summary_weapons[slot] = {gear_id=entry.gear_id,score=entry.score,manual=entry.manual==true,
                mastery_status67=entry.mastery_status67,mastery_track67=entry.mastery_track67}
        end
        state.last_plan = {
            managed_id = managed_id, character_id = character_id(profile),
            archetype = archetype_name(profile), updated_at = now(),
            point_budget = proposal.diagnostics.point_budget,
            points_spent = proposal.diagnostics.point_spent,
            points_unspent=proposal.diagnostics.points_unspent, expertise_unspent=proposal.diagnostics.expertise_unspent,
            allocation_status66=proposal.diagnostics.allocation_status66,
            managed_ability_status92=proposal.diagnostics.managed_ability_status92,
            managed_ability_witness92=proposal.diagnostics.managed_ability_witness92,
            initial_allocation86=proposal.initial_allocation86==true,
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
        transient.actual_updates = transient.actual_updates + 1
        Perf73.add("proposal_readback")
        transient.last_write_at_by_character[proposal.character_id] = now()
        mod:info("SMART POKUTY PRESET 4.7.10.82 [updated] preset=%s points=%d used=%d weapon_changes=%d unmapped=%d",
            tostring(managed_id), proposal.diagnostics.point_budget, proposal.diagnostics.point_spent,
            #pending_weapons, proposal.diagnostics.unmapped_penances)
        end,target93
    end
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    if not version_ok or not enabled() then return false end
    if Dynamic.mode() == "MANUAL" and not transient.manual_apply_once then
        transient.last_error = "BUILD_PROPOSAL_READY"
        return false
    end
    local native_mode = Dynamic.mode() == "AUTO_ADAPT_ACTIVE" or
        (Dynamic.mode() == "AUTO_MAINTAIN" and managed_active) or
        (Dynamic.mode() == "AUTO_SWITCH_MANAGED" and not managed_active)
    if proposal.initial_allocation86 then native_mode=managed_active and Dynamic.active_edit_enabled() end
    if native_mode then
        local accepted, reason = Dynamic.begin(profile, managed_id, preset, proposal,
            pending_weapons, version, finalize)
        transient.last_error = accepted and nil or reason
        return accepted, reason
    end
    -- Inactive/manual saved-only application also owns the existing account
    -- arbiter. The synchronous save and metadata readback cannot race a gear owner.
    if not bi or type(bi.penance_acquire67)~='function' then return false,'account_operation_port_unknown67' end
    local acquired,lease=pcall(bi.penance_acquire67)
    if not acquired or not lease then return false,'other_loadout_operation' end
    local called,saved,reason=pcall(function()
        if not bi.penance_lease_current67(lease) then return false,'other_loadout_operation' end
        if proposal.initial_allocation86 and (#pending_weapons~=0 or tostring(active_preset_id())~=tostring(active)
            or not API.initial_current87(player_profile(local_player()),managed_id,preset,proposal)) then
            return false,'initial_equipment_changed87'
        end
        local ok,why=Dynamic.save_verified(profile,managed_id,preset,proposal.selected,pending_weapons,version,finalize)
        if not ok then return false,why end
        transient.manual_apply_once=false
        return true,why
    end)
    bi.penance_release67(lease)
    if not called then return false,'saved_application_exception86' end
    if not saved then transient.last_error=reason;return false,reason end
    return true
end

desired_weapon_scores = function(runtime, profile,tick73)
    local scores = {}
    local app = mod.applicability
    for id, definition in pairs(runtime and runtime.definitions or {}) do
        if tick73 then tick73() end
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
	state.last_runtime=nil
	return nil
end

local transient_application45 = {
    transaction_pending = true, native_loadout_operation_pending = true,
    native_budget_or_allocation_changed66 = true, proposal_context_changed67=true,
    inventory_generation_changed67=true,proposal_inventory_generation_changed67=true,
    other_loadout_operation = true, inventory_or_loadout_view_open = true,
    inventory_not_ready = true, native_edit_window_unknown = true,
    native_edit_window_denied = true, native_talent_api_missing = true,
    native_layout_unavailable = true, application_context_unavailable = true,
    PENDING_BUILD_CHANGE = true, native_owner_changed_before_dispatch = true,
    native_profile_changed_before_dispatch = true,
}
local function reject_application45(key, reason)
    reason = type(reason) == "string" and reason or "application_context_unavailable"
    transient.proposal = nil
    retire_plan73()
    transient.failed_key = key
    transient.retry_at = transient_application45[reason] and now() + 90 or math.huge
    transient.pending_since = now()
    transient.last_error = reason
    mod:warning("SMART POKUTY45 proposal retired reason=%s retry=%s", reason,
        transient_application45[reason] and "bounded" or "context_change_or_refresh")
end
local function guarded_application45(key, fn)
    if transient.application_in_progress45 then return false end
    transient.application_in_progress45 = true
    transient.last_error = nil
    local called, accepted, reason = pcall(fn)
    transient.application_in_progress45 = false
    if called and accepted then transient.proposal=nil;return true end
    -- Only explicit pre-dispatch admission holds retain the verified proposal.
    -- Uncertain, failed or changed native contexts still use the old fence.
    if called and not Dynamic.busy() and transient.proposal and
        (reason=='other_loadout_operation' or reason=='native_loadout_operation_pending'
        or reason=='native_edit_window_unknown' or reason=='native_edit_window_denied'
        or reason=='inventory_or_loadout_view_open' or reason=='PENDING_BUILD_CHANGE'
        or reason=='inventory_not_ready' or reason=='talent_equipment_read_pending95') then
        transient.last_error=reason;transient.next_prepare_retry74=now()+.5
        return false
    end
    transient.proposal = nil
    if not called then
        local pending = Dynamic.application_error45()
        reject_application45(key, pending and "application_exception_after_possible_dispatch" or "application_exception_before_dispatch")
    else
        reject_application45(key, reason or transient.last_error)
    end
    return false
end
local function activate_saved_if_requested(profile, managed_id, preset, runtime, key)
    local mode = Dynamic.mode()
    if mode ~= "AUTO_SWITCH_MANAGED" and mode ~= "AUTO_ADAPT_ACTIVE" then return false end
    if tostring(active_preset_id()) == tostring(managed_id) then return false end
    local stamp = activation_stamp(profile, runtime)
    if transient.last_activation_stamp == stamp then return false end
    local score = existing_plan_score(profile, preset, runtime, main_layout(profile), specialization_layout(profile))
    if (score.count or 0)<=0 or not settled_allocation66(profile,preset) or Dynamic.layout_blocker66(profile) then return false end
    return guarded_application45(key, function()
        local proof, reason, normalized = planner.verify_saved_selection(profile, saved_nodes_from_preset(preset),
            main_layout(profile), specialization_layout(profile))
        if not proof then return false, reason end
        local proposal = {key = key, managed_id = managed_id, character_id = character_id(profile),
            selected = normalized, choices = {}, curio_changes = {}, manual = {},
            manual_curios = {}, diagnostics = proof, rating = score}
        local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
        if not version_ok then return false, "native_layout_unavailable" end
        return Dynamic.begin(profile, managed_id, preset, proposal, {}, version, function(_,observed)
            return true,function()
                transient.last_activation_stamp = stamp
                transient.last_error = nil
            end,Dynamic.metadata_witness91(observed)
        end)
    end)
end

local function resume_plan73(profile,managed_id,preset,runtime,key,t)
    -- Pause planning BEFORE reaching Stingray's fixed 1 GiB Lua heap.
    -- The other inventory automation continues; no account writes are made here.
    if t < (tonumber(transient.low_memory_until) or 0) then return "BLOCKED" end
    -- Both production callers enter through API.update's single planner grant.
    -- Do not obtain a second independent slice for this nested continuation.
    if Perf73.claimed~="planner" then return "PENDING_SCHEDULER" end
    local heap = lua_heap_kb()
    if heap then
        transient.last_heap_kb = heap
        transient.peak_heap_kb = math.max(transient.peak_heap_kb or 0, heap)
        if heap >= LUA_SOFT_HEAP_KB then
            if heap>=LUA_CRITICAL_HEAP_KB then
                retire_plan73();transient.proposal=nil
                local previous=transient.memory_restart69
                local attempts=previous and previous.key==key and previous.attempts+1 or 1
                transient.memory_retired69={key=key,attempts=attempts,
                    retry_at=t+math.min(600,60*2^math.min(attempts-1,4))}
                transient.last_error="SEARCH_MEMORY_RETIRED_RECOVERABLE69"
            else
                -- Soft admission is a suspension, not a completed/failed
                -- plan. The exact coroutine stack survives until heap recovers.
                transient.last_error="SEARCH_INCOMPLETE68_HEAP_PAUSE"
            end
            transient.low_memory_until = t + LOW_MEMORY_PAUSE_SECONDS
            if t - transient.last_memory_log_at >= 60 then
                transient.last_memory_log_at = t
                mod:warning("SMART POKUTY HOTFIX31 memory pause heap_kb=%.0f soft_kb=%d critical_kb=%d seconds=%d",
                    heap, LUA_SOFT_HEAP_KB, LUA_CRITICAL_HEAP_KB, LOW_MEMORY_PAUSE_SECONDS)
            end
            return
        end
    end
    if transient.prepare_coroutine and transient.prepare_key==key and transient.resume_context73 then
        -- Update the observation marker, not the captured search frontier.
        transient.resume_context73.runtime=runtime
    end
    if not transient.prepare_coroutine then
        -- One coroutine per fingerprint, NEVER per inventory opening / update tick.
        local snapshot_runtime = runtime
        transient.prepare_key = key
        transient.calculations = transient.calculations + 1
        Perf73.add("planner_starts")
        transient.resume_context73={profile=profile,managed_id=managed_id,preset=preset,runtime=runtime,key=key}
        transient.prepare_coroutine = coroutine.create(function()
            return build_proposal(profile, managed_id, preset, snapshot_runtime, key)
        end)
    end
    if transient.prepare_key ~= key then
        retire_plan73()
        return
    end
    Perf73.add("resumes")
    local ok, proposal, reason = Perf73.resume(transient.prepare_coroutine,"planner")
    transient.last_resume_ms=Perf73.last_slice_ms74
    if not ok then
        transient.last_error = tostring(proposal)
        retire_plan73()
        transient.failed_key = key
        transient.retry_at = t + 90
        transient.pending_since = t
        mod:warning("Smart Pokuty: incremental planner failed: %s", transient.last_error)
        return
    end
    if coroutine.status(transient.prepare_coroutine) ~= "dead" then
        if proposal=="SEARCH_INCOMPLETE68" then transient.last_error="SEARCH_INCOMPLETE68" end
        return "SEARCH_IN_PROGRESS"
    end
    if coroutine.status(transient.prepare_coroutine) == "dead" then
        transient.prepare_coroutine=nil;transient.resume_context73=nil
        Perf73.add("planner_completion")
        -- Requalify the complete live fingerprint after the last slice before
        -- publishing a proposal. Native application rechecks it again.
        local current_profile=player_profile(local_player())
        local current_id,current_preset
        if current_profile then current_id,current_preset=find_managed_preset(current_profile,true) end
        if not current_profile or character_id(current_profile)~=character_id(profile)
            or not current_preset or current_preset.penance_advisor_managed~=true or tostring(current_id)~=tostring(managed_id)
            or key:sub(1,10)~='INITIAL87#' and (not transient.inventory_ready or not transient.inventory_complete67 or transient.inventory_revision67~=inventory_revision67())
            or not gear73.master_valid or not mod.cache_builder.planning74(local_player(),state.last_runtime)
            or optimizer_key(current_profile,current_preset,state.last_runtime,key:sub(1,10)=="INITIAL87#")~=key then
            Perf73.add("retirements");Perf73.add("retire_final_semantic_change");state.prepare_elapsed=PREPARE_INTERVAL;return "PENDING_NATIVE_DATA"
        end
        if current_profile~=profile or current_preset~=preset then Perf73.add("equivalent_frontier_completion") end
        if proposal then
            local atomic74,mode74=Perf73.atomic_start74()
            local valid, validation_reason = planner.verify_proposal(current_profile, proposal.selected,
                proposal.diagnostics, main_layout(current_profile), specialization_layout(current_profile))
            local reserved, reserve_reason
            if valid and proposal.initial_allocation86 and not API.initial_current87(current_profile,current_id,current_preset,proposal) then
                valid=false;validation_reason="initial_equipment_changed87"
            end
            if valid then reserved, reserve_reason = Dynamic.validate_pending_proposal(current_profile, current_preset, proposal) end
            Perf73.atomic_end74("planner",atomic74,mode74)
            if valid and reserved then
                proposal.reservation87={weapon=detect_manual_slots(current_preset,'weapon',WEAPON_SLOTS),
                    curio=detect_manual_slots(current_preset,'curio',CURIO_SLOTS)}
                transient.proposal = proposal;Perf73.add("proposal_publication");return "PROPOSAL_READY"
            else
                reject_application45(key, validation_reason or reserve_reason)
            end
        else
            reject_application45(key, type(reason) == "string" and reason or "planner_declined_mutation")
        end
    end
end

local function prepare_managed_preset(player, profile, runtime, dt)
    if transient.application_in_progress45 or transient.active_apply_inflight then return "NATIVE_SETTLEMENT" end
    if Dynamic.saved_recovery_pending87(profile) then return "PENDING_SAVED_RECOVERY" end
    if not enabled() or not is_social_hub() or inventory_open() then return "BLOCKED" end
    local write_busy66=write_conflict67()
    -- Preserve the original selected-preset protection in every mode except
    -- the authorized active managed maintenance mode.
    local active_id, active_known = active_preset_id()
    if not active_known then return "PENDING_NATIVE_DATA" end
    local owned_id,owned_preset=find_managed_preset(profile,true)
    if owned_id and tostring(active_id) == tostring(owned_id) and not Dynamic.active_edit_enabled() then
        retire_plan73()
        transient.proposal = nil
        transient.last_observed = nil
        transient.last_error = "managed_selected_manual_update_deferred"
        return "BLOCKED"
    end
    if not runtime or not runtime.live_ready66 or runtime.character66~=character_id(profile)
        or not mod.cache_builder.ready_record66(player) or not mod.cache_builder.planning74(player,runtime) then return "PENDING_NATIVE_DATA" end
    local cid = character_id(profile)
    local t = now()
    if transient.active_apply_inflight then return "NATIVE_SETTLEMENT" end
    local mandatory96=owned_id and owned_preset and Dynamic.mode()~='MANUAL'
        and not settled_allocation66(profile,owned_preset)
    if mandatory96 then
        if not API.initial_equipment87(profile,owned_id,owned_preset) then return "PENDING_INVENTORY" end
    else
        if read_conflict66() then return "PENDING_READ_CONFLICT" end
        if not transient.inventory_ready or not transient.inventory_complete67 or transient.inventory_fetching then return "PENDING_INVENTORY" end
    end
    -- Never retire/delete an owned preset when penances complete or Smart Pokuty
    -- is switched OFF. User-created and previously generated slots are sacred.
    local managed_id,preset=owned_id,owned_preset
    local ready89=transient.proposal
    if ready89 and ready89.initial_allocation86 and not ready89.skipped_by_hysteresis and managed_id and preset
        and Dynamic.mode()~='MANUAL' and not preset.penance_advisor_snapshot_incomplete45
        and not Dynamic.saved_recovery_pending87(profile,managed_id)
        and tostring(ready89.managed_id)==tostring(managed_id) and ready89.character_id==cid
        and optimizer_key(profile,preset,runtime,true)==ready89.key
        and API.initial_current87(profile,managed_id,preset,ready89) then
        -- Use the existing scheduler grant and exact 2s admission. Do not
        -- mutate cosmetics or refresh an unchanged inventory merely to apply
        -- an already qualified talent-only selection. Final preflight is unchanged.
        if write_busy66 then return 'PENDING_WRITE_CONFLICT' end
        if not mod.cache_builder.qualified73(player,runtime) then return 'PENDING_RECONCILIATION' end
        if t-(transient.pending_since or t)<DEBOUNCE_AFTER_UI or t-transient.ui_closed_at<DEBOUNCE_AFTER_UI then return 'PENDING_DEBOUNCE' end
        if t-(tonumber(transient.last_write_at_by_character[cid]) or -100000)<MIN_WRITE_INTERVAL then return 'APPLY_PENDING' end
        Perf73.add('proposal_application')
        local started74,mode74=Perf73.atomic_start74()
        local applied=guarded_application45(ready89.key,function()return apply_proposal(profile,managed_id,preset,ready89)end)
        Perf73.atomic_end74('planner',started74,mode74)
        return applied and (transient.active_apply_inflight and 'NATIVE_SETTLEMENT' or Dynamic.saved_recovery_pending87(profile,managed_id) and 'PENDING_SAVED_RECOVERY' or 'COMPLETE') or 'BLOCKED'
    end
    -- Creation/housekeeping can modify saved data. A routine scan may allow
    -- read-only planning but may not authorize a fresh saved mutation.
    local initial_ready90=managed_id and preset and not preset.penance_advisor_snapshot_incomplete45
        and not settled_allocation66(profile,preset) and API.initial_equipment87(profile,managed_id,preset)~=nil
    if not initial_ready90 and not write_busy66 and mod.cache_builder.qualified73(player,runtime) then
        ensure_ordinary_baseline66(profile)
        managed_id,preset=ensure_managed_preset(profile)
        if managed_id and preset then
            ensure_managed_last66(profile)
            sync_last_ordinary_cosmetics66(profile,managed_id,preset)
            initialize_auto_gear_baseline(preset)
        end
    end
    if not managed_id or not preset then return write_busy66 and "PENDING_WRITE_CONFLICT" or
        not mod.cache_builder.qualified73(player,runtime) and "PENDING_RECONCILIATION" or "BLOCKED" end
    if preset.penance_advisor_snapshot_incomplete45 then return "BLOCKED" end
    if Dynamic.saved_recovery_pending87(profile,managed_id) then return "PENDING_SAVED_RECOVERY" end
    -- Refresh the cached gear list rarely, never while I or other inventory views are open.
    -- A newly selected unknown gear id is also a reason to request a fresh snapshot.
    local missing_manual_item = false
    for _, slot in ipairs({"slot_primary", "slot_secondary"}) do
        local id = type(preset.loadout) == "table" and preset.loadout[slot] or nil
        if id and transient.inventory_ready and not item_for_id(id) then
            missing_manual_item = true
        end
    end
    local live_revision=inventory_revision67()
    if transient.inventory_ready and (t-transient.inventory_snapshot_at>INVENTORY_RECHECK_SECONDS or missing_manual_item
        or transient.inventory_revision67~=live_revision) then
        if t - transient.inventory_last_attempt >= MIN_GEAR_FETCH_GAP then
            transient.inventory_ready = false
            transient.inventory_next_retry = 0
        end
    end
    -- An inventory TTL expiration must fetch fresh gear even if the talent
    -- fingerprint did not change. Otherwise an unchanged plan short-circuits
    -- forever and a newly acquired weapon/curio can never be considered.
    local initial87=not settled_allocation66(profile,preset) and API.initial_equipment87(profile,managed_id,preset)~=nil
    if not initial87 then
        if not transient.inventory_ready or not transient.inventory_complete67 or transient.inventory_fetching then return "PENDING_INVENTORY" end
        local mastery_stamp,mastery_reason=refresh_mastery67()
        if not mastery_stamp and mastery_reason=="MASTERY_READ_PENDING" then return "PENDING_MASTERY" end
    end
    local key=optimizer_key(profile,preset,runtime,initial87)
    if key~=transient.last_observed then
        transient.failed_key = nil
        transient.memory_retired69 = nil
        transient.memory_restart69 = nil
        transient.last_observed = key
        transient.pending_key = key
        transient.pending_since = t
        Perf73.add("planner_demand");retire_plan73("semantic_key")
        transient.proposal = nil
    end
    -- Critical retirement frees the live stack, but is not a failed layout.
    -- Require sustained headroom on this exact fingerprint before restarting.
    local retired=transient.memory_retired69
    if retired and retired.key==key then
        local heap=lua_heap_kb()
        if not heap or heap>=LUA_SOFT_HEAP_KB-32768 then
            retired.low_since=nil;return "BLOCKED"
        end
        retired.low_since=retired.low_since or t
        if t<retired.retry_at or t-retired.low_since<15 then return "BLOCKED" end
        retired.low_since=nil;retired.resumed=true
        transient.memory_retired69=nil
        transient.memory_restart69={key=key,attempts=retired.attempts}
        transient.low_memory_until=0
        transient.last_error="SEARCH_MEMORY_RECOVERED69"
    end
    if transient.failed_key == key and t < transient.retry_at then return "BLOCKED" end
    if (transient.last_applied == key or preset.penance_advisor_last_signature == key) and settled_allocation66(profile,preset) then
        if not write_busy66 and mod.cache_builder.qualified73(player,runtime) then activate_saved_if_requested(profile, managed_id, preset, runtime, key) end
        return "IDLE_VALID_BUILD"
    end
    if t - transient.pending_since < DEBOUNCE_AFTER_UI or
       t - transient.ui_closed_at < DEBOUNCE_AFTER_UI then return "PENDING_DEBOUNCE" end
    if transient.active_apply_inflight then return "NATIVE_SETTLEMENT" end
    if transient.proposal then
        if write_busy66 then
            return "PENDING_WRITE_CONFLICT"
        end
        if Dynamic.mode() == "MANUAL" and not transient.manual_apply_once then
            transient.last_error = "BUILD_PROPOSAL_READY"
            return "PROPOSAL_READY"
        end
        if transient.proposal.key == key then
            if not mod.cache_builder.qualified73(player,runtime) then return "PENDING_RECONCILIATION" end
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
                Perf73.add("proposal_hysteresis_settled");activate_saved_if_requested(profile, managed_id, preset, runtime, key)
                return "COMPLETE"
            elseif t - (tonumber(transient.last_write_at_by_character[cid]) or -100000) >= MIN_WRITE_INTERVAL then
                local proposal = transient.proposal
                -- Keep existing reservation visible during synchronous preflight;
                -- guarded_application45 retires it on every exit.
                Perf73.add("proposal_application")
                local started74,mode74=Perf73.atomic_start74()
                local applied=guarded_application45(key, function()
                    return apply_proposal(profile, managed_id, preset, proposal)
                end)
                Perf73.atomic_end74("planner",started74,mode74)
                return applied and (transient.active_apply_inflight and "NATIVE_SETTLEMENT" or Dynamic.saved_recovery_pending87(profile,managed_id) and "PENDING_SAVED_RECOVERY" or "COMPLETE") or "BLOCKED"
            end
            return "APPLY_PENDING"
        else
            transient.proposal = nil;return "PENDING_NATIVE_DATA"
        end
    end
    return resume_plan73(profile,managed_id,preset,runtime,key,t)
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
        or write_conflict67() then return nil end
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
        if transient.inventory_fetching then
            API.cancel_inventory81();transient.inventory_job73=nil;transient.inventory_fetching=false;transient.inventory_generation=transient.inventory_generation+1
        end
        retire_plan73()
        transient.proposal = nil
        transient.last_observed = nil
    end
end

API.request_refresh = function()
    transient.next_prepare_retry74=nil
    state.force_refresh = true
    state.refresh_elapsed = REFRESH_INTERVAL
    state.prepare_elapsed = PREPARE_INTERVAL
    transient.pending_since = now()
    transient.last_observed = nil
    transient.last_applied = nil
    retire_plan73()
    transient.proposal = nil
    transient.failed_key = nil
end

API.observe_objectives = function(runtime)
    local profile = player_profile(local_player())
    local app = mod.applicability
    if not profile or not app or type(app.archetype_for_definition) ~= "function"
        or type(runtime) ~= "table" or type(runtime.completed_by_id) ~= "table"
        or not runtime.live_ready66 or runtime.character66~=character_id(profile) then return end
    if not is_social_hub() or transient.observed_runtime73==runtime then return end
    if mod.cache_builder.published73(local_player())~=runtime then return end
    transient.observed_runtime73=runtime
    state.prepare_elapsed=PREPARE_INTERVAL
    relevant_progress_fingerprint(runtime,profile)
    local entries={}
    for _,id in ipairs(transient.progress_index73 and transient.progress_index73.class_ids or {}) do
        entries[#entries+1]=id..":"..tostring(runtime.completed_by_id[id])..":"..tostring(runtime.is_blocked_by_id[id])
    end
    local signature = tostring(character_id(profile)) .. "#" .. table.concat(entries, "|")
    local changed = transient.objective_signature ~= signature
    if changed then
        transient.objective_signature = signature
        transient.pending_since = now()
        transient.last_observed, transient.last_applied, transient.failed_key = nil, nil, nil
        retire_plan73();transient.proposal=nil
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
    transient.failed_key, transient.retry_at = nil, 0
    state.prepare_elapsed = PREPARE_INTERVAL
    return true
end

API.status = function()
	local profile = player_profile(local_player())
	return {
		enabled = enabled(),
		planner_pending = transient.prepare_coroutine~=nil or transient.proposal~=nil or transient.pending_key ~= transient.last_applied
            or Perf73.status and Perf73.status:find("^PENDING_")~=nil,
        planner_state74=Perf73.status,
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
		managed_preset_id = profile and select(1, find_managed_preset(profile,true)) or nil,
        selected_manually = profile and is_managed_active(profile) or false,
        manual_selection_only = Dynamic.mode() == "MANUAL" or Dynamic.mode()=="AUTO_MAINTAIN",
        updates_only_while_inactive = not Dynamic.active_edit_enabled(),
        dynamic_build = Dynamic.status(),
        managed_ability_observation92=API.managed_observation93(profile),
		targets = state.last_targets,
		plan = state.last_plan,
		suspended = state.suspended_by_mission,
		pending_attempts = state.pending_attempts,
	}
end

API.update = function(dt)
    Dynamic.update()
    local pending=transient.inventory_read81
    if pending and transient.inventory_fetching then
        local promise=pending.promise
        local ok,cancelled=false,false
        if promise and type(promise.is_canceled)=="function" then ok,cancelled=pcall(promise.is_canceled,promise) end
        if (ok and cancelled) or pending.service~=(Managers and Managers.data_service and Managers.data_service.gear)
            or pending.revision~=inventory_revision67() then
            API.cancel_inventory81()
            transient.inventory_fetching=false;transient.inventory_job73=nil
            transient.inventory_generation=transient.inventory_generation+1
            transient.inventory_next_retry=now()+5
        end
    end
    local player = local_player()
    local profile = player_profile(player)
    local cid = profile and character_id(profile)
    local account,backend=native_account67()
    if not player or not profile or not cid or not account then
        transient.initial_gear96=nil;transient.mandatory_hint96=nil
        if transient.character_id~=nil then
            API.cancel_inventory81()
            retire_plan73("owner_unavailable");transient.proposal=nil;transient.character_id=nil
            transient.inventory=nil;inventory_snapshot=nil;transient.inventory_job73=nil
            transient.inventory_fetching=false;transient.inventory_ready=false;transient.inventory_complete67=false
            transient.inventory_generation=transient.inventory_generation+1
            transient.legality73=nil;transient.repair_index73=nil;transient.mastery_index73=nil;transient.mastery67=nil
            transient.inventory_native_cache73=nil;transient.inventory_service73=nil
            state.last_runtime=nil;transient.cached_progress_runtime=nil;transient.observed_runtime73=nil
        end
        Perf73.status74("PENDING_NATIVE_DATA");return
    end
    local t = now()
    local hub=is_social_hub()
    if not hub then transient.initial_gear96=nil;transient.mandatory_hint96=nil end
    if transient.character_id~=cid or transient.owner_account67~=account or transient.owner_backend67~=backend then
        transient.initial_gear96=nil;transient.mandatory_hint96=nil
        API.cancel_inventory81()
        transient.character_id=cid;transient.owner_account67=account;transient.owner_backend67=backend
        transient.next_prepare_retry74=nil;transient.prepare_reason74=nil;state.prepare_elapsed=PREPARE_INTERVAL
        transient.receipt_wait84=nil;transient.window_retry84=nil
        transient.mastery67=nil;transient.mastery_stamp67=nil;transient.mastery_pending_since68=nil
        setup_completed_for_character = nil
        transient.inventory = nil
        transient.inventory_job73=nil;transient.inventory_native_cache73=nil;transient.inventory_service73=nil
        transient.legality73=nil;transient.repair_index73=nil;transient.mastery_index73=nil
        transient.progress_index73=nil;transient.observed_runtime73=nil;transient.objective_signature=nil
        transient.housekeeping_at73=nil;transient.ordinary_observe_at73=nil;transient.last_hub_observed73=nil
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
        retire_plan73()
        transient.restore_token = transient.restore_token + 1
        transient.restore_inflight = false
        transient.restore_retry_at = 0
        transient.retire_reason = nil
    end
    if enabled() and (transient.last_hub_observed73~=hub or t>=(transient.ordinary_observe_at73 or -100000)) then
        observe_ordinary_loadout(profile);transient.last_hub_observed73=hub;transient.ordinary_observe_at73=t+PREPARE_INTERVAL
    end
    local function budget_value89(value,minimum)
        return type(value)=='number' and value>=minimum and value<math.huge and value==math.floor(value) and value or nil
    end
    local level,main,spec=budget_value89(profile.current_level,1),budget_value89(profile.talent_points,0),budget_value89(profile.expertise_points,0)
    local previous66=transient.budget66
    -- Missing expertise is unknown, not zero. Observe main/level independently;
    -- the native solver still requires complete qualified layout budgets.
    if not previous66 or previous66.cid~=cid or previous66.level~=level or previous66.main~=main or previous66.spec~=spec then
        local budget66={cid=cid,level=level,main=main,spec=spec}
        if previous66 and previous66.cid==cid and (budget66.level~=previous66.level or budget66.main~=previous66.main or budget66.spec~=previous66.spec) then
            transient.last_observed,transient.last_applied,transient.failed_key=nil,nil,nil
            retire_plan73();transient.proposal=nil
            transient.pending_key=nil;transient.next_prepare_retry74=nil;transient.window_retry84=nil
            transient.retry_at=0;transient.prepare_reason74=nil
            local bi88=type(get_mod)=='function' and get_mod('BetterInventory') or nil
            if bi88 and bi88.penance_withdraw_window87 then bi88.penance_withdraw_window87() end
            Perf73.withdraw84('planner')
            state.force_refresh=true;state.prepare_elapsed=PREPARE_INTERVAL;transient.housekeeping_at73=nil;transient.legality73=nil
            if budget66.level and previous66.level and budget66.level>previous66.level
                or budget66.main and previous66.main and budget66.main>previous66.main
                or budget66.spec and previous66.spec and budget66.spec>previous66.spec then
                transient.last_write_at_by_character[cid]=nil
            end
        end
        transient.budget66=budget66
    end
    if not enabled() then
        if transient.inventory_fetching then
            API.cancel_inventory81();transient.inventory_job73=nil;transient.inventory_fetching=false;transient.inventory_generation=transient.inventory_generation+1
        end
        state.last_runtime=nil;transient.cached_progress_runtime=nil;transient.observed_runtime73=nil
        retire_plan73();transient.proposal=nil;transient.last_observed=nil
        return
    end
    -- Only the combat overlay scans during missions. The builder must never
    -- run inventory/achievement planning outside the social hub.
    if not hub then
        if transient.inventory_fetching then
            API.cancel_inventory81();transient.inventory_job73=nil;transient.inventory_fetching=false;transient.inventory_generation=transient.inventory_generation+1
        end
        state.last_runtime=nil;transient.cached_progress_runtime=nil;transient.observed_runtime73=nil
        if not transient.outside_hub67 then
            transient.outside_hub67=true
            retire_plan73("mission_context")
            transient.proposal=nil;transient.window_retry84=nil
            local bi88=type(get_mod)=='function' and get_mod('BetterInventory') or nil
            if bi88 and bi88.penance_withdraw_window87 then bi88.penance_withdraw_window87() end
            Perf73.withdraw84('planner')
            state.prepare_elapsed=PREPARE_INTERVAL
            if Dynamic.mode() ~= "MANUAL" then
                Dynamic.pending("mission_native_edit_window_closed")
            end
        end
        Perf73.status74("SUSPENDED_MISSION")
        return
    end
    -- Keep native settlement above this gate and keep preparation due. A
    -- hub game-mode object can exist while native level initialization runs.
    if not Perf73.hub_ready74() then
        if transient.inventory_fetching then
            API.cancel_inventory81()
            transient.inventory_job73=nil;transient.inventory_fetching=false
            transient.inventory_generation=transient.inventory_generation+1
        end
        state.prepare_elapsed=PREPARE_INTERVAL;state.force_refresh=true
        Perf73.status74("PENDING_NATIVE_DATA");return
    end
    if transient.outside_hub67 then
        transient.outside_hub67=nil
        local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
        if bi and type(bi.penance_mastery_invalidate67)=="function" then pcall(bi.penance_mastery_invalidate67) end
        transient.inventory_snapshot_at=-100000
        transient.next_prepare_retry74=nil;transient.window_retry84=nil
        transient.prepare_reason74=nil;transient.failed_key=nil
        state.prepare_elapsed=PREPARE_INTERVAL;state.force_refresh=true
    end
    if Dynamic.busy() then Perf73.status74("NATIVE_SETTLEMENT");return end
    if not level or not main or not spec then
        retire_plan73();transient.proposal=nil;transient.legality73=nil;return
    end
    local open = inventory_open()
    local delta = math.max(0, math.min(1, tonumber(dt) or 0))
    if open then
        if not transient.ui_was_open then
            retire_plan73();transient.proposal=nil
            if transient.inventory_fetching then
                API.cancel_inventory81();transient.inventory_job73=nil;transient.inventory_fetching=false;transient.inventory_generation=transient.inventory_generation+1
            end
        end
        transient.ui_was_open = true
        -- Absolutely no inventory fetch, native achievement rebuild or talent writing.
        Perf73.withdraw84('planner');Perf73.withdraw84('inventory');Perf73.withdraw84('maintenance')
        Perf73.status74('SUSPENDED_UI')
        return
    end
    if transient.ui_was_open then
        transient.ui_was_open = false
        transient.ui_closed_at = t
        transient.housekeeping_at73=nil
        transient.inventory_snapshot_at = -100000
        transient.pending_since = t
        retire_plan73()
        transient.proposal = nil
        state.prepare_elapsed = 0
        Perf73.status74('PENDING_DEBOUNCE')
        return
    end
    -- Historical receipts without exact physical attribution still fence
    -- managed writes. No amount of optional planning can qualify them. Park
    -- the blocked owner before inventory reads or scheduler requests, while
    -- Dynamic.update above continues genuine native settlement. Wake on the
    -- actual blocker/owner change; never consume an unchanged retry grant.
    local bi84=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    local hold84
    if bi84 and type(bi84.penance_receipt_hold84)=="function" then
        local ok,reason=pcall(bi84.penance_receipt_hold84)
        hold84=ok and reason or not ok and "PURCHASE_JOURNAL_UNKNOWN64" or nil
    end
    if hold84 then
        if transient.active_apply_inflight or transient.application_in_progress45 then
            Perf73.withdraw84("planner");Perf73.withdraw84("inventory");Perf73.withdraw84("maintenance")
            Perf73.status74("NATIVE_SETTLEMENT");return
        end
        if transient.receipt_wait84~=hold84 then
            API.cancel_inventory81();transient.inventory_generation=transient.inventory_generation+1
            transient.inventory_fetching=false;transient.inventory_job73=nil
            transient.inventory=nil;inventory_snapshot=nil;transient.inventory_ready=false;transient.inventory_complete67=false
            transient.inventory_native_cache73=nil;transient.inventory_service73=nil
            transient.legality73=nil;transient.repair_index73=nil;transient.mastery_index73=nil
            transient.mastery67=nil;transient.mastery_stamp67=nil;transient.mastery_pending_since68=nil
            retire_plan73("receipt_hold84");transient.proposal=nil;transient.last_observed=nil
            transient.receipt_wait84=hold84;transient.last_error=hold84
        end
        Perf73.withdraw84("planner");Perf73.withdraw84("inventory");Perf73.withdraw84("maintenance")
        Perf73.status74("PENDING_WRITE_CONFLICT");return
    elseif transient.receipt_wait84 then
        transient.receipt_wait84=nil;transient.next_prepare_retry74=nil;transient.window_retry84=nil
        transient.inventory_next_retry=0;transient.inventory_last_attempt=-100000
        transient.housekeeping_at73=nil;state.force_refresh=true;state.prepare_elapsed=PREPARE_INTERVAL
        transient.pending_since=t
    end
    -- Real native mutations fence every previous write proof immediately.
    -- A cache pointer replacement alone is not a semantic inventory mutation;
    -- keep a suspended frontier until the exact complete snapshot is verified.
    if transient.inventory_ready then
        local changed_revision=transient.inventory_revision67~=inventory_revision67() or not gear73.master_valid
        local cache_witness=transient.inventory_native_cache73
        local changed_cache=cache_witness and not cache_witness[transient.inventory_service73._cached_gear_list]
        if changed_revision or changed_cache then
            transient.inventory_ready=false;transient.legality73=nil;transient.repair_index73=nil;transient.inventory_next_retry=0
            transient.inventory_last_attempt=-100000;transient.housekeeping_at73=nil;state.prepare_elapsed=PREPARE_INTERVAL
            if changed_revision then
                transient.inventory_complete67=false
                -- A generation change revokes write authorization, not a pure
                -- initial selection. Requalify it on the next exact inventory.
                local key91=transient.proposal and transient.proposal.key or transient.prepare_key
                local retain91=gear73.master_valid and type(key91)=='string' and key91:sub(1,10)=='INITIAL87#'
                if not retain91 then retire_plan73("native_inventory_generation");transient.proposal=nil end
                transient.inventory=nil;inventory_snapshot=nil;transient.mastery_index73=nil
            end
            transient.inventory_native_cache73=nil
            Perf73.add(changed_revision and "invalidation_gear_generation" or "invalidation_gear_cache")
        end
    end
    -- Existing periodic planner admission calculates the full allocation;
    -- this scalar hint is scheduling only, never authorization. Recheck on
    -- each normal planning interval or a changed budget/selector.
    local hint96=transient.mandatory_hint96
    if not hint96 or hint96.cid~=cid or hint96.account~=account or hint96.points~=profile.talent_points
        or hint96.expertise~=profile.expertise_points or hint96.level~=profile.current_level or t>=hint96.due then
        local id,preset=find_managed_preset(profile,true)
        local needed=id and preset and Dynamic.mode()~='MANUAL' and not settled_allocation66(profile,preset)
        hint96={cid=cid,account=account,points=profile.talent_points,expertise=profile.expertise_points,
            level=profile.current_level,due=t+PREPARE_INTERVAL,needed=needed==true}
        transient.mandatory_hint96=hint96
    end
    if hint96.needed and t>=(hint96.gear_due or 0) then
        local id,preset=find_managed_preset(profile,true)
        hint96.narrow=id and preset and API.initial_equipment87(profile,id,preset)~=nil
        hint96.gear_due=t+0.5
    end
    local narrow96=hint96.needed and hint96.narrow==true
    if narrow96 then
        Perf73.withdraw84('inventory')
    else
        pump_inventory73()
        if Perf73.claimed~="inventory" and (not transient.inventory_ready or not transient.inventory_complete67) and not transient.inventory_fetching then
            start_async_inventory(profile)
        end
    end
    state.refresh_elapsed=(tonumber(state.refresh_elapsed) or 0)+delta
    state.prepare_elapsed=math.min(PREPARE_INTERVAL,(tonumber(state.prepare_elapsed) or 0)+delta)
    local runtime=state.last_runtime
    if state.force_refresh or state.refresh_elapsed>=HUB_ACHIEVEMENT_SCAN then
        state.refresh_elapsed=0;state.force_refresh=false
        runtime=refresh_runtime(player);transient.runtime_last_refresh=t
    end
    local published=mod.cache_builder.published73(player)
    if published and runtime~=published then
        runtime=published;state.last_runtime=published;state.prepare_elapsed=PREPARE_INTERVAL
    end
    if published and transient.observed_runtime73~=published then
        state.prepare_elapsed=PREPARE_INTERVAL;API.observe_objectives(published)
    end
    if Dynamic.saved_recovery_pending87(profile) then
        Perf73.withdraw84("planner");Perf73.withdraw84("maintenance");Perf73.status74("PENDING_SAVED_RECOVERY");return
    end
    -- Saved-gear legality proof is cheap on a hit; do not spend a grant.
    -- When a replacement really is needed, leave it pending on denial.
    if not narrow96 and t>=(transient.housekeeping_at73 or -100000) then
        local owned_id,owned_preset=find_managed_preset(profile,true)
        if owned_id and transient.inventory_ready and transient.inventory_complete67 and not write_conflict67()
            and type(owned_preset.loadout)=="table" then
            if not settled_allocation66(profile,owned_preset) and API.initial_equipment87(profile,owned_id,owned_preset) then
                Perf73.withdraw84('maintenance');transient.housekeeping_at73=t+PREPARE_INTERVAL
            elseif legality_proof73(profile,owned_preset) then transient.housekeeping_at73=t+PREPARE_INTERVAL
            elseif Perf73.claim("maintenance") then
                local started74,mode74=Perf73.atomic_start74()
                local repairs=repair_illegal_managed_slots60(profile)
                Perf73.atomic_end74("maintenance",started74,mode74)
                transient.housekeeping_at73=t+PREPARE_INTERVAL
                if repairs>0 then state.prepare_elapsed=PREPARE_INTERVAL;Perf73.status74("PENDING_NATIVE_DATA");return end
            end
        else transient.housekeeping_at73=t+PREPARE_INTERVAL end
    end
    -- Pending demand is independent of the poll timer. A denied attempt never
    -- consumes the timer, and an eligible frontier registers on every update.
    local actionable=transient.proposal~=nil and transient.proposal.character_id==character_id(profile)
        and (transient.proposal.initial_allocation86 or transient.proposal.inventory_revision67==transient.inventory_revision67)
        and (Dynamic.mode()~="MANUAL" or transient.manual_apply_once)
    if actionable and runtime and mod.cache_builder.qualified73(player,runtime)
        and (transient.proposal.initial_allocation86 and narrow96 or transient.inventory_ready and transient.inventory_complete67 and not transient.inventory_fetching)
        and t>=(transient.window_retry84 or 0) then
        transient.window_retry84=t+2
        local proposal=transient.proposal
        local id,preset=find_managed_preset(profile,true)
        local valid=preset and tostring(id)==tostring(proposal.managed_id) and not Dynamic.saved_recovery_pending87(profile,id)
            and (proposal.initial_allocation86 or transient.inventory_revision67==inventory_revision67() and proposal.inventory_revision67==inventory_revision67())
            and proposal.reservation87 and gear73.master_valid
            and selection_equal(proposal.reservation87.weapon,detect_manual_slots(preset,'weapon',WEAPON_SLOTS))
            and selection_equal(proposal.reservation87.curio,detect_manual_slots(preset,'curio',CURIO_SLOTS))
            and optimizer_key(profile,preset,runtime,proposal.initial_allocation86)==proposal.key
            and (not proposal.initial_allocation86 or API.initial_current87(profile,id,preset,proposal))
        if not valid then
            transient.proposal=nil;actionable=false;state.prepare_elapsed=PREPARE_INTERVAL
            transient.last_observed=nil;Perf73.withdraw84('planner')
            if bi84 and bi84.penance_withdraw_window87 then bi84.penance_withdraw_window87() end
        elseif not proposal.skipped_by_hysteresis and bi84 and type(bi84.penance_request_window67)=='function' then
            pcall(bi84.penance_request_window67)
        end
    end
    local due=state.prepare_elapsed>=PREPARE_INTERVAL or actionable
    local active=transient.prepare_coroutine~=nil
    if due or active then
        local reason
        if transient.active_apply_inflight or Dynamic.busy() then reason="NATIVE_SETTLEMENT"
        elseif not runtime or not mod.cache_builder.planning74(player,runtime) then reason="PENDING_NATIVE_DATA"
        elseif not narrow96 and (not transient.inventory_ready or not transient.inventory_complete67 or transient.inventory_fetching) then reason="PENDING_INVENTORY"
        elseif not narrow96 and read_conflict66() then reason="PENDING_READ_CONFLICT"
        elseif t<(transient.low_memory_until or 0) then reason="BLOCKED"
        elseif t<(transient.next_prepare_retry74 or 0) and not active then reason=transient.prepare_reason74 or "PENDING_DEBOUNCE"
        elseif write_conflict67() and (transient.proposal or not active and not find_managed_preset(profile,true)) then
            reason="PENDING_WRITE_CONFLICT"
        elseif not Perf73.claim("planner") then reason="PENDING_SCHEDULER"
        elseif due then
            local started74,mode74=Perf73.atomic_start74()
            local prior_slices=Perf73.work.planner and Perf73.work.planner.slices or 0
            reason=prepare_managed_preset(player,profile,runtime,delta) or "BLOCKED"
            if prior_slices==(Perf73.work.planner and Perf73.work.planner.slices or 0) then
                Perf73.atomic_end74("planner",started74,mode74)
            end
            -- Only a settled result or an actual frontier service consumes the
            -- normal observation interval. Every temporary hold remains due.
            if reason=="IDLE_VALID_BUILD" or reason=="COMPLETE" or reason=="SEARCH_IN_PROGRESS" or reason=="PROPOSAL_READY" then
                state.prepare_elapsed=0;transient.next_prepare_retry74=nil
            else transient.next_prepare_retry74=t+(reason=="BLOCKED" and 2 or 0.25) end
            transient.prepare_reason74=reason
        else
            local ctx=transient.resume_context73
            -- Equivalent profile/preset objects do not retire a frontier. The
            -- periodic semantic key and final fresh preflight remain required.
            if ctx and ctx.runtime==runtime then reason=resume_plan73(profile,ctx.managed_id,ctx.preset,runtime,ctx.key,t)
            else state.prepare_elapsed=PREPARE_INTERVAL;reason="PENDING_NATIVE_DATA" end
        end
        if reason~="PENDING_SCHEDULER" and Perf73.claimed~="planner" then Perf73.withdraw84("planner") end
        Perf73.status74(reason or "BLOCKED")
    else
        Perf73.withdraw84("planner")
        if transient.active_apply_inflight then Perf73.status74("NATIVE_SETTLEMENT") end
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
