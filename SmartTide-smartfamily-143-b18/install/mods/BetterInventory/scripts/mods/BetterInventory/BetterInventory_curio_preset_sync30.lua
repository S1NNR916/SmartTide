-- HOTFIX30: Saved Curio preset reconciliation, isolated to avoid Lua's
-- 200-local-variables-per-chunk limit in the main GodRoll lifecycle.
-- Every mutation is called through narrow, injected production accessors.
local function build(d)
    local Promise = assert(d.Promise)
    local ProfileUtils = assert(d.ProfileUtils)
    local CURIO_SLOTS = assert(d.CURIO_SLOTS)
    local GODROLL_MAX_RARITY = assert(d.GODROLL_MAX_RARITY)
    local preset_slot_ids = assert(d.preset_slot_ids)
    local profile_presets_snapshot = assert(d.profile_presets_snapshot)
    local preset_id_of = assert(d.preset_id_of)
    local preset_slot_matches = assert(d.preset_slot_matches)
    local curio_better_than = assert(d.curio_better_than)
    local progressive_curio_equip_safe = assert(d.progressive_curio_equip_safe)
    local curio_preparation_needed28 = assert(d.curio_preparation_needed28)
    local queue_profile_save = assert(d.queue_profile_save)
    local refresh_curio_inventory = assert(d.refresh_curio_inventory)
    local curio_trace27 = assert(d.curio_trace27)
    local context_is_current = assert(d.context_is_current)
    local ensure_curio_rarity = assert(d.ensure_curio_rarity)
    local restore_curio_t4_perks = assert(d.restore_curio_t4_perks)
    local general_has_targets = assert(d.general_has_targets)
    local all_t4_targets = assert(d.all_t4_targets)
    local curio_exact_copy37 = assert(d.curio_exact_copy37)
    local curio_clone_candidate_guard37 = assert(d.curio_clone_candidate_guard37)
    local profile_slot_gear_id = assert(d.profile_slot_gear_id)
    local equip_item = assert(d.equip_item)
    local verify_equipped = assert(d.verify_equipped)
    local refresh_after_mutation = assert(d.refresh_after_mutation)

-- HOTFIX30: Every saved preset is an independent equipment target. A Curio
-- can be reused in DIFFERENT presets, but never twice inside ONE preset.
-- Favorite/preset membership is not a veto: only ownership, quality, remaining
-- physical copies, T4 capacity and verified backend / saved-preset writes are.
local MAX_CURIO_PRESET_EDITS30 = 36

local function curio_preset_slot_taken30(preset, slot, gear_id)
    if type(preset) ~= "table" or gear_id == nil then return true end
    for _, other_slot in ipairs(CURIO_SLOTS) do
        if other_slot ~= slot then
            local one, two = preset_slot_ids(preset, other_slot)
            if tostring(one or "") == tostring(gear_id) or tostring(two or "") == tostring(gear_id) then
                return true
            end
        end
    end
    return false
end

local function curio30_best_candidate(inventory, preset, slot, old, excluded)
    if not old then return nil, "missing-old-item" end
    local candidates = {}
    local rejected_t4, rejected_slot = 0, 0
    for _, candidate in ipairs(inventory.by_primary[old.primary_trait] or {}) do
        local key = tostring(candidate.gear_id)
        if key ~= tostring(old.gear_id) and not candidate.slot and
            candidate.is_godroll == true and
            tonumber(candidate.rarity) == GODROLL_MAX_RARITY and
            curio_better_than(candidate, old) and
            progressive_curio_equip_safe(candidate, old) and not (excluded and excluded[key]) then
            if curio_preset_slot_taken30(preset, slot, key) then
                rejected_slot = rejected_slot + 1
            else
                local _, _, _, t4_error = curio_preparation_needed28(candidate, old)
                if t4_error then rejected_t4 = rejected_t4 + 1
                else candidates[#candidates+1] = candidate end
            end
        end
    end
    table.sort(candidates, function(a,b)
        if a.primary_value ~= b.primary_value then return a.primary_value > b.primary_value end
        if a.is_godroll ~= b.is_godroll then return a.is_godroll == true end
        if a.t4_perks ~= b.t4_perks then return a.t4_perks > b.t4_perks end
        if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        if a.item_level ~= b.item_level then return a.item_level > b.item_level end
        return tostring(a.gear_id) < tostring(b.gear_id)
    end)
    return candidates[1], #candidates > 0 and "better-owned" or
        (rejected_t4 > 0 and "t4-capacity" or rejected_slot > 0 and "same-curio-two-slots" or "no-better-owned")
end

local function sorted_presets30()
    local presets = profile_presets_snapshot()
    if not presets then return nil, "preset_snapshot_unavailable" end
    local list, unique = {}, {}
    for key, preset in pairs(presets) do
        if type(preset) == "table" then
            local id = preset_id_of(preset, key)
            local normalized = id ~= nil and tostring(id) or nil
            if normalized and not unique[normalized] and type(preset.loadout) == "table" then
                unique[normalized] = true
                list[#list+1] = { id=id, preset=preset }
            end
        end
    end
    table.sort(list, function(a,b) return tostring(a.id) < tostring(b.id) end)
    return list
end

-- The game's ProfileUtils.save_item_id_for_profile_preset writes preset.loadout.
-- PenanceAdvisor also caches its auto/manual pins; move the matching pin in the
-- same verified transaction so its next scan will not restore an obsolete ID.
local function curio30_update_saved_slot(preset_id, slot, old_id, new_id)
    if type(ProfileUtils) ~= "table" or type(ProfileUtils.save_item_id_for_profile_preset) ~= "function" then
        return false, "preset_write_unavailable"
    end
    local presets = sorted_presets30()
    if not presets then return false, "preset_snapshot_unavailable" end
    local preset
    for _, row in ipairs(presets) do
        if tostring(row.id) == tostring(preset_id) then preset = row.preset break end
    end
    if not preset or not preset_slot_matches(preset, slot, old_id) then return false, "preset_changed" end
    if curio_preset_slot_taken30(preset, slot, new_id) then return false, "same_curio_two_slots" end

    local optional = type(preset.loadout_item_ids) == "table" and preset.loadout_item_ids or nil
    local old_optional = optional and optional[slot] or nil
    local meta_fields = { "penance_advisor_auto_curios", "penance_advisor_manual_curios" }
    local previous = {}
    for _, field in ipairs(meta_fields) do
        previous[field] = type(preset[field]) == "table" and preset[field][slot] or nil
    end
    local function set_meta(id, use_old)
        for _, field in ipairs(meta_fields) do
            local values = preset[field]
            if type(values) == "table" and previous[field] ~= nil and
                tostring(previous[field]) == tostring(old_id) then
                values[slot] = use_old and previous[field] or tostring(id)
            end
        end
    end
    local ok, outcome = pcall(ProfileUtils.save_item_id_for_profile_preset, preset_id, slot, new_id)
    if ok and outcome ~= false then
        if optional then optional[slot] = tostring(new_id) end
        set_meta(new_id, false)
        queue_profile_save()
        local fresh = profile_presets_snapshot()
        if fresh then
            for key, item in pairs(fresh) do
                if type(item) == "table" and tostring(preset_id_of(item, key)) == tostring(preset_id)
                    and preset_slot_matches(item, slot, new_id) and not curio_preset_slot_taken30(item, slot, new_id) then
                    return true, "saved_verified"
                end
            end
        end
    end
    -- Old item is retained until all references are read back. Never retire
    -- anything after an uncertain/partial preset write.
    pcall(ProfileUtils.save_item_id_for_profile_preset, preset_id, slot, old_id)
    if optional then optional[slot] = old_optional end
    set_meta(old_id, true)
    queue_profile_save()
    local rollback = profile_presets_snapshot()
    for key, item in pairs(type(rollback) == "table" and rollback or {}) do
        if type(item) == "table" and tostring(preset_id_of(item, key)) == tostring(preset_id) then
            return false, preset_slot_matches(item, slot, old_id) and "write_unverified_rolled_back" or "rollback_unverified"
        end
    end
    return false, "rollback_unverified"
end

local function curio30_find_saved_upgrade(inventory, blocked, mod)
    local presets, reason = sorted_presets30()
    if not presets then return nil, reason end
    local active_id
    if type(ProfileUtils.get_active_profile_preset_id) == "function" then
        local ok, value = pcall(ProfileUtils.get_active_profile_preset_id)
        if ok and value ~= nil then active_id = tostring(value) end
    end
    for _, row in ipairs(presets) do
        for _, slot in ipairs(CURIO_SLOTS) do
            local old_id = select(1, preset_slot_ids(row.preset, slot)) or select(2, preset_slot_ids(row.preset, slot))
            old_id = old_id and tostring(old_id) or nil
            local old = old_id and inventory.by_id[old_id] or nil
            -- HOTFIX65: saved inactive presets are NEVER standalone crafting
            -- jobs. They follow a verified real equipment replacement only.
            if old and active_id and tostring(row.id) == active_id
                and old.slot == slot and
                (not mod or type(d.curio_preset_write_allowed31)~='function'
                    or d.curio_preset_write_allowed31(mod,row.preset,slot)==true) and
                tostring(profile_slot_gear_id(inventory.profile,slot) or '') == old_id then
                local excluded = blocked[tostring(row.id)..":"..slot] or {}
                local candidate = curio30_best_candidate(inventory, row.preset, slot, old, excluded)
                if candidate then
                    -- On the active preset, native equip must not put a Curio in a
                    -- second current attachment slot even if preset data lagged.
                    local collision = false
                    if active_id and tostring(row.id) == active_id then
                        for _, other_slot in ipairs(CURIO_SLOTS) do
                            if other_slot ~= slot and tostring(profile_slot_gear_id(inventory.profile, other_slot) or "") == candidate.gear_id then
                                collision = true
                            end
                        end
                    end
                    if not collision then
                        return {preset_id=row.id,slot=slot,old_id=old_id,new_id=candidate.gear_id,old=old,new=candidate,active=active_id ~= nil and tostring(row.id)==active_id}
                    end
                end
            end
        end
    end
    return nil, "no-safe-upgrades"
end

local function sync_all_curio_presets30(mod, token, curio_store, replacement_guard)
    local edits, attempts, blocked = 0, 0, {}
    local function mark_block(target, reason)
        local key = tostring(target.preset_id)..":"..target.slot
        blocked[key] = blocked[key] or {}
        blocked[key][tostring(target.new_id)] = true
        curio_trace27(mod, "PRESET30-deferred", string.format("preset=%s slot=%s old=%s new=%s reason=%s",
            tostring(target.preset_id):sub(-8),target.slot,target.old_id:sub(-8),target.new_id:sub(-8),tostring(reason)))
    end
    local function step()
        if attempts >= MAX_CURIO_PRESET_EDITS30 or replacement_guard.abort_cleanup or not context_is_current(mod, token) then
            curio_trace27(mod,"PRESET30-summary",string.format("updated=%d attempted=%d limit=%d",edits,attempts,MAX_CURIO_PRESET_EDITS30))
            return Promise.resolved(edits)
        end
        return refresh_curio_inventory(curio_store):next(function(inventory)
            if not inventory.profile then replacement_guard.abort_cleanup = true;return edits end
            local target, why = curio30_find_saved_upgrade(inventory, blocked, mod)
            if not target then
                curio_trace27(mod,"PRESET30-summary",string.format("updated=%d attempted=%d outcome=%s",edits,attempts,tostring(why)))
                if why == "preset_snapshot_unavailable" then replacement_guard.abort_cleanup = true end
                return edits
            end
            attempts = attempts + 1
            -- Abort before rarity/crafting if active source drifted, is not
            -- full Tier IV, or the new target is already equipped elsewhere.
            local _,_,_,source_conflict=curio_preparation_needed28(target.new,target.old)
            if not target.active or not target.old or target.old.slot~=target.slot
                or not target.new or target.new.slot ~= nil
                or tonumber(target.new.rarity)~=GODROLL_MAX_RARITY
                or source_conflict then
                mark_block(target,'active-equipped-fullT4-only:'..tostring(source_conflict or 'drift'))
                return step()
            end
            -- Check all copy constraints BEFORE spending on consecration.
            -- A referenced Curio may not be rerolled behind another preset.
            if mod:get("automatic_curio_complete_final_t4") == false then
                mark_block(target,"exact_clone_disabled")
                return step()
            end
            if not curio_exact_copy37(target.old, target.new) then
                local eligible, why_guard = curio_clone_candidate_guard37(target.new)
                if not eligible then
                    mark_block(target,"saved_preset_candidate_protected_"..tostring(why_guard))
                    return step()
                end
            end
            -- Upgrade the physical candidate to Transcendent BEFORE a pointer
            -- change. If rarity/crafting/T4 readback fails, leave original saved.
            return ensure_curio_rarity(mod,token,curio_store,target.new_id,GODROLL_MAX_RARITY):next(function(upgraded, reason)
                if not upgraded then mark_block(target,"rarity_"..tostring(reason));return step() end
                return refresh_curio_inventory(curio_store):next(function(after_rarity)
                    local candidate = after_rarity.by_id[target.new_id]
                    local old = after_rarity.by_id[target.old_id]
                    if not candidate or not old or not curio_better_than(candidate,old) then
                        mark_block(target,"quality_changed");return step()
                    end
                    return restore_curio_t4_perks(mod,token,curio_store,target.new_id,old):next(function(prepared, why_prepared)
                        if not prepared then
                            replacement_guard.abort_cleanup = true
                            mark_block(target,"exact_copy_"..tostring(why_prepared));return edits
                        end
                        return refresh_curio_inventory(curio_store):next(function(fresh)
                            local updated, original = fresh.by_id[target.new_id], fresh.by_id[target.old_id]
                            local presets = sorted_presets30()
                            local still_old, collision = false, true
                            if presets then
                                for _, row in ipairs(presets) do
                                    if tostring(row.id)==tostring(target.preset_id) then
                                        still_old=preset_slot_matches(row.preset,target.slot,target.old_id)
                                        if type(d.curio_preset_write_allowed31)=='function'
                                            and d.curio_preset_write_allowed31(mod,row.preset,target.slot)~=true then still_old=false end
                                        collision=curio_preset_slot_taken30(row.preset,target.slot,target.new_id)
                                        break
                                    end
                                end
                            end
                            if not context_is_current(mod,token) or not updated or not original or not still_old or collision
                                or not curio_better_than(updated,original)
                                or not curio_exact_copy37(original,updated) then
                                replacement_guard.abort_cleanup = true
                                mark_block(target,"exact_copy_revalidation");return edits
                            end
                            local function save_and_verify()
                                if type(d.curio_preset_write_allowed31)=='function' then
                                    local authorized=false
                                    for _,row in ipairs(sorted_presets30() or {})do
                                        if tostring(row.id)==tostring(target.preset_id) then
                                            authorized=d.curio_preset_write_allowed31(mod,row.preset,target.slot)==true
                                            break
                                        end
                                    end
                                    if not authorized then mark_block(target,'MANUAL_PRESET_PROTECTED');return false end
                                end
                                local ok, why_write=curio30_update_saved_slot(target.preset_id,target.slot,target.old_id,target.new_id)
                                if not ok then
                                    if why_write == "rollback_unverified" then replacement_guard.abort_cleanup = true end
                                    mark_block(target,why_write)
                                    return false
                                end
                                edits=edits+1
                                curio_trace27(mod,"PRESET30-updated",string.format("preset=%s slot=%s old=%s new=%s primary=%s %.2f->%.2f active=%s verified=true",
                                    tostring(target.preset_id):sub(-8),target.slot,target.old_id:sub(-8),target.new_id:sub(-8),
                                    tostring(original.primary_trait),original.primary_value,updated.primary_value,tostring(target.active)))
                                return true
                            end
                            if not target.active then
                                save_and_verify()
                                return step()
                            end
                            if tostring(profile_slot_gear_id(fresh.profile,target.slot) or "")~=target.old_id then
                                mark_block(target,"active_drift");return step()
                            end
                            replacement_guard.attempted = true
                            replacement_guard.old_gear_id = target.old_id
                            replacement_guard.new_gear_id = target.new_id
                            replacement_guard.slot = target.slot
                            return equip_item(target.slot,updated):next(function()
                                return verify_equipped(target.slot,target.new_id):next(function(equipped)
                                    if not equipped then
                                        replacement_guard.abort_cleanup = true
                                        curio_trace27(mod,"PRESET30-uncertain","equip_unverified old_retained=true")
                                        return edits
                                    end
                                    if save_and_verify() then
                                        replacement_guard.attempted = false
                                        replacement_guard.confirmed = true
                                        refresh_after_mutation()
                                        return step()
                                    end
                                    -- Save failed: revert the active slot before continuing.
                                    return equip_item(target.slot,original):next(function()
                                        return verify_equipped(target.slot,target.old_id):next(function(back)
                                            if not back then replacement_guard.abort_cleanup = true end
                                            replacement_guard.attempted = false
                                            return back and step() or edits
                                        end)
                                    end)
                                end)
                            end):catch(function(err)
                                replacement_guard.abort_cleanup = true
                                curio_trace27(mod,"PRESET30-uncertain","equip_exception="..tostring(err):sub(1,130))
                                return edits
                            end)
                        end)
                    end)
                end)
            end):catch(function(err)
                replacement_guard.abort_cleanup = true
                curio_trace27(mod,"PRESET30-uncertain","preparation_exception="..tostring(err):sub(1,130))
                return edits
            end)
        end)
    end
    return step()
end


    return {
        preset_slot_taken = curio_preset_slot_taken30,
        best_candidate = curio30_best_candidate,
        sorted_presets = sorted_presets30,
        update_saved_slot = curio30_update_saved_slot,
        find_saved_upgrade = curio30_find_saved_upgrade,
        sync = sync_all_curio_presets30,
    }
end
return build
