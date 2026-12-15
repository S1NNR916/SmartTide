-- HOTFIX75: stop native preset activation before it can bypass the weapon
-- level gate in InventoryWeaponsView. The saved preset is the only write target.
local mod = get_mod("PenanceAdvisor")
local ProfileUtils = require("scripts/utilities/profile_utils")
local Rules = assert(mod.penance_equipment_rules60)
local Guard = {}
mod.penance_loadout_guard75 = Guard

local SLOTS = {
    "slot_primary", "slot_secondary", "slot_attachment_1",
    "slot_attachment_2", "slot_attachment_3",
}

local function ui_profile(parent)
    local player = parent and parent._preview_player
    if not player or type(player.profile) ~= "function" then return nil end
    local ok, profile = pcall(player.profile, player)
    return ok and type(profile) == "table" and profile or nil
end

local function is_owned_managed(profile, preset)
    local cid = profile and (profile.character_id or profile.characterId)
    return cid ~= nil and type(preset) == "table" and
        preset.penance_advisor_managed == true and
        tostring(preset.penance_advisor_character_id or "") == tostring(cid)
end

local function last_ordinary_loadout()
    if not mod.cache_builder.local_player85() or not mod.cache_builder.account_scope85() then return nil end
    if type(ProfileUtils.get_profile_presets) ~= "function" then return nil end
    local ok, all = pcall(ProfileUtils.get_profile_presets)
    if not ok or type(all) ~= "table" then return nil end
    local active = type(ProfileUtils.get_active_profile_preset_id) == "function" and
        ProfileUtils.get_active_profile_preset_id() or nil
    local first = nil
    for _, preset in ipairs(all) do
        if type(preset) == "table" and preset.penance_advisor_managed ~= true then
            first = first or preset.loadout
            if active ~= nil and tostring(preset.id) == tostring(active) then
                return preset.loadout
            end
        end
    end
    return first
end

local function native_inventory(parent)
    local source = parent and parent._inventory_items
    if type(source) ~= "table" or next(source) == nil then return nil end
    local inventory = {}
    -- GearService may return a UUID map or an array. Normalize to native gear
    -- IDs, never trust a saved preset's item without a matching owned record.
    for key, item in pairs(source) do
        if type(item) == "table" then
            local id = Rules.gear_id(item) or (type(key) == "string" and key or nil)
            if id then inventory[id] = item end
        end
    end
    return next(inventory) ~= nil and inventory or nil
end

local function managed_save(preset, changes, profile, inventory)
    local preset_id = preset and preset.id
    if preset_id == nil or type(ProfileUtils.save_item_id_for_profile_preset) ~= "function" then
        return false, "preset_writer_unavailable"
    end
    -- Every destination is verified before the first local preset write.
    for _, change in ipairs(changes) do
        if change.gear_id and not Rules.item_allowed(profile, inventory[change.gear_id], change.slot) then
            return false, "unverified_replacement_" .. tostring(change.slot)
        end
    end
    for _, change in ipairs(changes) do
        local target = change.clear and nil or change.gear_id
        local ok, value = pcall(ProfileUtils.save_item_id_for_profile_preset,
            preset_id, change.slot, target)
        local readback = Rules.gear_id((preset.loadout or {})[change.slot])
        if not ok or value == false or tostring(readback or "") ~= tostring(target or "") then
            return false, "preset_save_failed_" .. tostring(change.slot)
        end
        local curio = change.slot:match("^slot_attachment_") ~= nil
        local manual = curio and preset.penance_advisor_manual_curios
            or preset.penance_advisor_manual_weapons
        local automatic = curio and preset.penance_advisor_auto_curios
            or preset.penance_advisor_auto_weapons
        if type(manual) == "table" then manual[change.slot] = nil end
        if type(automatic) == "table" then automatic[change.slot] = nil end
        mod:info("SMART POKUTY LEGAL75 [activation-repair] slot=%s old=%s new=%s level=%s reason=%s",
            tostring(change.slot), tostring(change.previous), tostring(target),
            tostring(Rules.current_level(profile)), tostring(change.reason))
    end
    return true, "verified"
end

function Guard.preflight(parent, profile, preset)
    if not is_owned_managed(profile, preset) then return false, "character_or_owner_mismatch" end
    local dynamic=mod.smart_penance_dynamic_build28
    if dynamic and dynamic.saved_recovery_pending87(profile,preset.id) then return false,'managed_saved_recovery_pending87' end
    local inventory = native_inventory(parent)
    if not inventory then return false, "native_inventory_not_ready" end
    -- Master-items that are genuinely always-owned need not appear in the
    -- GearService inventory. Resolve them using the same native UI API.
    for _, raw in pairs(type(preset.loadout) == "table" and preset.loadout or {}) do
        local id = Rules.gear_id(raw)
        if id and inventory[id] == nil and type(parent._get_item) == "function" then
            local ok, item = pcall(parent._get_item, parent, raw)
            if ok and type(item) == "table" and item.always_owned == true then
                inventory[id] = item
            end
        end
    end
    local current = type(parent._preview_profile_equipped_items) == "table" and
        parent._preview_profile_equipped_items or profile.loadout_item_ids
    local changes, reason = Rules.plan_managed_repair(profile,
        preset.loadout, inventory, current, last_ordinary_loadout(), true)
    if type(changes) ~= "table" then return false, reason end
    local applied, write_reason = managed_save(preset, changes, profile, inventory)
    if not applied then return false, write_reason end
    return true, "legal", #changes
end

local function warn(reason)
    mod:warning("SMART POKUTY LEGAL75 [activation-blocked] reason=%s; no backend equipment command", tostring(reason))
    if type(mod.echo) == "function" then
        mod:echo("Pokuty: zestaw nie zostal wyposazony (%s).", tostring(reason))
    end
end

if type(mod.hook) == "function" then
    mod:hook(CLASS.ViewElementProfilePresets, "on_profile_preset_index_change",
        function(original, self, index, ignore_activation, on_preset_deleted, ignore_sound)
            if ignore_activation or on_preset_deleted or type(index) ~= "number" then
                return original(self, index, ignore_activation, on_preset_deleted, ignore_sound)
            end
            local widget = type(self._profile_buttons_widgets) == "table" and
                self._profile_buttons_widgets[index] or nil
            local selected_id = widget and widget.content and widget.content.profile_preset_id
            if selected_id == nil then
                return original(self, index, ignore_activation, on_preset_deleted, ignore_sound)
            end
            if not mod.cache_builder.local_player85() or not mod.cache_builder.account_scope85() then return nil end
            local preset = type(ProfileUtils.get_profile_preset) == "function" and
                ProfileUtils.get_profile_preset(selected_id) or nil
            if not preset or preset.penance_advisor_managed ~= true then
                return original(self, index, ignore_activation, on_preset_deleted, ignore_sound)
            end
            local parent = self._parent
            local ok, reason, changed = Guard.preflight(parent, ui_profile(parent), preset)
            if not ok then warn(reason); return nil end
            mod:info("SMART POKUTY LEGAL75 [activation-allowed] level=%s repaired_slots=%d",
                tostring(Rules.current_level(ui_profile(parent))), changed or 0)
            return original(self, index, ignore_activation, on_preset_deleted, ignore_sound)
        end)

    -- The native preset can also be applied by an event rather than a button.
    -- Reject the event before it can populate the equipment preview.
    mod:hook(CLASS.InventoryBackgroundView, "event_on_profile_preset_changed",
        function(original, self, preset, on_preset_deleted)
            if on_preset_deleted or not preset or preset.penance_advisor_managed ~= true then
                return original(self, preset, on_preset_deleted)
            end
            local profile = ui_profile(self)
            local ok, reason, changed = Guard.preflight(self, profile, preset)
            if not ok then warn("event_" .. tostring(reason)); return nil end
            mod:info("SMART POKUTY LEGAL75 [event-allowed] level=%s repaired_slots=%d",
                tostring(Rules.current_level(profile)), changed or 0)
            return original(self, preset, on_preset_deleted)
        end)

    -- Defense-in-depth: native InventoryBackgroundView._equip_local_changes()
    -- can be called through paths other than a preset button. Fail closed for
    -- an owned Pokuty preset if any preview weapon violates the level gate.
    mod:hook(CLASS.InventoryBackgroundView, "_equip_local_changes", function(original, self, ...)
        if not mod.cache_builder.local_player85() or not mod.cache_builder.account_scope85() then return nil end
        local active_id = type(ProfileUtils.get_active_profile_preset_id) == "function" and
            ProfileUtils.get_active_profile_preset_id() or nil
        local preset = active_id and type(ProfileUtils.get_profile_preset) == "function" and
            ProfileUtils.get_profile_preset(active_id) or nil
        if not preset or preset.penance_advisor_managed ~= true then
            return original(self, ...)
        end
        local profile = ui_profile(self)
        if not is_owned_managed(profile, preset) then
            warn("active_managed_character_unknown")
            return nil
        end
        local dynamic=mod.smart_penance_dynamic_build28
        if dynamic and dynamic.saved_recovery_pending87(profile,preset.id) then warn('managed_saved_recovery_pending87');return nil end
        local level = Rules.current_level(profile)
        if not level then
            warn("commit_character_level_unknown")
            return nil
        end
        local preview = self._preview_profile_equipped_items
        local inventory = native_inventory(self)
        if type(preview) ~= "table" or not inventory then
            warn("commit_inventory_not_ready")
            return nil
        end
        for _, slot in ipairs(SLOTS) do
            local raw = preview[slot]
            if raw ~= nil then
                local item = type(self._get_item) == "function" and self:_get_item(raw) or nil
                local allowed, reason = Rules.item_allowed(profile, item, slot)
                if not allowed then
                    warn("commit_" .. tostring(slot) .. "_" .. tostring(reason))
                    return nil
                end
            elseif (slot == "slot_primary" or slot == "slot_secondary") then
                warn("commit_missing_weapon_" .. tostring(slot))
                return nil
            end
        end
        -- Validate explicit level requirements on every other native slot,
        -- including earned cosmetics and non-combat equipment.
        for slot, raw in pairs(preview) do
            local known_slot = false
            for _, equipped_slot in ipairs(SLOTS) do
                if slot == equipped_slot then known_slot = true; break end
            end
            if not known_slot and raw ~= nil and type(self._get_item) == "function" then
                local item = self:_get_item(raw)
                if item then
                    local required = Rules.item_required_level(item)
                    if required and required > level then
                        warn("commit_other_slot_" .. tostring(slot) .. "_level_" .. tostring(required))
                        return nil
                    end
                end
            end
        end
        return original(self, ...)
    end)
end

mod:info("SMART POKUTY LEGAL75 hooks=button+event-pre-activation+backend-commit-guard scoped=owned-Pokuty")
return Guard
