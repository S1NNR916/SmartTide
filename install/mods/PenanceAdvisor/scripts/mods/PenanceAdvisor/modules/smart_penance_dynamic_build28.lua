-- NEXT28: transaction support for the existing Pokuty builder. No input hooks,
-- preset deletion, direct backend requests, or independent build planner.
local mod = get_mod("PenanceAdvisor")
local ProfileUtils = require("scripts/utilities/profile_utils")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local Items = require("scripts/utilities/items")
local API = {}
local context
local transaction
local reservation_generation30, reservation_ready30 = 0, false
-- Reservations are facts for existing inventory owners, never a second mutation arbiter.
local detached = mod:persistent_table("smart_penance_gear_reservations28", {})
local next_detached_read = 0
local serial = 0
local last = {state = "IDLE", native_verified = false, saved_verified = false}
local SLOTS = {"slot_primary", "slot_secondary", "slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}
local MODES = {MANUAL = true, AUTO_PREPARE = true, AUTO_SWITCH_MANAGED = true, AUTO_ADAPT_ACTIVE = true}
local ACK_TIMEOUT, READBACK_INTERVAL, JOURNAL_LIMIT = 15, 0.2, 32
local journal = {}
local function copy(value)
    if type(value) ~= "table" then return value end
    local out = {}; for key, item in pairs(value) do out[key] = copy(item) end; return out
end
local function same(left, right)
    if type(left) ~= type(right) then return false end
    if type(left) ~= "table" then return left == right end
    for key, value in pairs(left) do if not same(value, right[key]) then return false end end
    for key in pairs(right) do if left[key] == nil then return false end end
    return true
end
local function id(value)
    if type(value) == "table" then value = value.gear_id or value.gearId or value.uuid end
    return value ~= nil and tostring(value) or nil
end
local function include_gear(out, gear)
    for _, slot in ipairs(SLOTS) do
        local value = id(type(gear) == "table" and gear[slot] or nil)
        if value then out[value] = true end
    end
end
-- Called only after the existing planner validates the complete talent graph.
-- This proof reserves native-owned items; it cannot authorize equip or discard.
function API.validate_pending_proposal(profile, preset, proposal)
    if type(profile) ~= "table" or type(preset) ~= "table" or type(proposal) ~= "table"
        or tostring(profile.character_id) ~= tostring(proposal.character_id)
        or preset.penance_advisor_managed ~= true
        or tostring(preset.penance_advisor_character_id) ~= tostring(profile.character_id)
        or tostring(proposal.managed_id) ~= tostring(preset.id)
        or not proposal.diagnostics or proposal.diagnostics.legality_verified ~= true then
        return false, "pending_proposal_not_validated"
    end
    local inventory = context and context.inventory()
    local rules = mod.penance_equipment_rules60
    if type(inventory) ~= "table" or not rules then return false, "inventory_not_ready" end
    local gear = {}
    include_gear(gear, preset.loadout)
    include_gear(gear, profile.loadout_item_ids)
    for _, entries in ipairs({proposal.choices or {}, proposal.curio_changes or {}}) do
        for slot, choice in pairs(entries) do
            local gear_id = id(choice.gear_id)
            if gear_id then
                if not rules.item_allowed(profile, inventory[gear_id], slot) then return false, "pending_equipment_invalid" end
                gear[gear_id] = true
            end
        end
    end
    proposal.pending_gear_proof28 = {key = proposal.key, character_id = tostring(profile.character_id),
        managed_id = tostring(preset.id), gear_ids = gear}
    return true
end
function API.pending_gear(character_id, proposal)
    local profile = context and context.profile()
    if not profile or character_id == nil or tostring(profile.character_id) ~= tostring(character_id) then
        return {known = false, gear_ids = {}, reason = "character_context_unknown"}
    end
    if type(context.inventory()) ~= "table" then
        return {known = false, gear_ids = {}, reason = "inventory_not_ready"}
    end
    local reservation = transaction and transaction.character_id == tostring(character_id)
        and transaction.protected_gear or detached[tostring(character_id)]
        and detached[tostring(character_id)].gear_ids
    if reservation then
        return {known = true, gear_ids = copy(reservation), reason = "PENDING_NATIVE_BUILD_READBACK"}
    end
    if proposal then
        local proof = proposal.pending_gear_proof28
        if not proof or proof.key ~= proposal.key or proof.character_id ~= tostring(character_id)
            or tostring(proposal.managed_id) ~= proof.managed_id then
            return {known = false, gear_ids = {}, reason = "pending_proposal_not_validated"}
        end
        return {known = true, gear_ids = copy(proof.gear_ids), reason = "PENDING_VALIDATED_BUILD_PROPOSAL"}
    end
    return {known = true, gear_ids = {}, reason = "NO_PENDING_BUILD_CHANGE"}
end
-- NEXT30: account maintenance asks only what THIS owner has reserved. That is
-- different from proving the currently selected character/inventory is ready.
-- Do not manufacture KNOWN_NONE before the complete owner adapter is installed.
-- This read grants no equip/delete authority: BetterInventory still performs
-- its own fresh native inventory, owner, preset and mutation preflight.
local function reservation_unknown30(reason)
    return {known = false, gear_ids = {}, reason = reason, scope = "OWNER_RESERVATIONS30"}
end
local function collect_reservation30(gear, ids, include)
    if type(ids) ~= "table" then return false end
    for gear_id, reserved in pairs(ids) do
        if type(gear_id) ~= "string" or gear_id == "" or reserved ~= true then return false end
        if include then gear[gear_id] = true end
    end
    return true
end
local function owner_reservations30(character_id)
    local adapter, generation = context, reservation_generation30
    if not reservation_ready30 or not adapter or type(character_id) ~= "string" or character_id == ""
        or type(detached) ~= "table" then return reservation_unknown30("owner_reservations_not_initialized") end
    local gear = {}
    if transaction then
        if type(transaction.character_id) ~= "string" or transaction.character_id == ""
            or not collect_reservation30(gear, transaction.protected_gear, transaction.character_id == character_id) then
            return reservation_unknown30("owner_transaction_reservations_unreadable")
        end
    end
    for owner, reservation in pairs(detached) do
        if type(owner) ~= "string" or owner == "" or type(reservation) ~= "table"
            or not collect_reservation30(gear, reservation.gear_ids, owner == character_id) then
            return reservation_unknown30("owner_detached_reservations_unreadable")
        end
    end
    local read, proposal = pcall(adapter.proposal)
    if not read then return reservation_unknown30("owner_proposal_snapshot_unavailable") end
    if proposal ~= nil then
        if type(proposal) ~= "table" or type(proposal.character_id) ~= "string" or proposal.character_id == "" then
            return reservation_unknown30("owner_proposal_character_unverified")
        end
        if proposal.character_id == character_id then
            local proof = proposal.pending_gear_proof28
            if type(proof) ~= "table" or proof.key ~= proposal.key or proof.character_id ~= character_id
                or tostring(proposal.managed_id) ~= proof.managed_id or not collect_reservation30(gear, proof.gear_ids, true) then
                return reservation_unknown30("pending_proposal_not_validated")
            end
        end
    end
    if adapter ~= context or generation ~= reservation_generation30 or not reservation_ready30 then
        return reservation_unknown30("owner_reservation_generation_changed")
    end
    return {known = true, gear_ids = gear, scope = "OWNER_RESERVATIONS30",
        reason = next(gear) and "PENDING_OWNER_RESERVATION" or "NO_PENDING_IN_INITIALIZED_OWNER_LEDGER"}
end
mod.smart_penance_pending_gear28 = function(character_id, scope)
    if scope == "OWNER_RESERVATIONS30" then return owner_reservations30(character_id) end
    return API.pending_gear(character_id, context and context.proposal and context.proposal())
end
-- Rebase a validated pending proposal only while no native build write
-- is outstanding. A sent native request stays bound to its original plan.
mod.smart_penance_replace_reservation32 = function(owner,old_id,new_id,commit)
    local snapshot=owner_reservations30(owner)
    if not snapshot.known then return false,snapshot.reason end
    if not snapshot.gear_ids[old_id] then
        return snapshot.gear_ids[new_id]==true,"SMARTPOKUTY_RESERVATION_CHANGED"
    end
    if transaction or detached[owner] then return false,"SMARTPOKUTY_NATIVE_BUILD_PENDING" end
    local proposal,profile=context.proposal(),context.profile()
    local proof=proposal and proposal.pending_gear_proof28
    if not profile or tostring(profile.character_id)~=owner or not proof or proof.character_id~=owner then
        return false,"SMARTPOKUTY_PROPOSAL_CHANGED"
    end
    local inventory=context.inventory()
    local rules=mod.penance_equipment_rules60
    if type(inventory)~="table" or not rules then return false,"SMARTPOKUTY_INVENTORY_NOT_READY" end
    local old_item,new_item=inventory[old_id],inventory[new_id]
    if type(old_item)~="table" or type(new_item)~="table" or old_item.item_type~=new_item.item_type then
        return false,"SMARTPOKUTY_ITEM_IDENTITY_UNKNOWN"
    end
    if old_item.weapon_template or new_item.weapon_template then
        if type(old_item.weapon_template)~="string" or old_item.weapon_template~=new_item.weapon_template then
            return false,"SMARTPOKUTY_EXACT_MK_CONFLICT"
        end
    end
    local targets,pins,slots={},{},{}
    local function record_slot(slot)
        if not rules.item_allowed(profile,new_item,slot) then return false end
        slots[slot]=true;return true
    end
    for _,choices in ipairs({proposal.choices or {},proposal.curio_changes or {}}) do
        for slot,choice in pairs(choices) do
            if id(choice.gear_id)==old_id then
                if not record_slot(slot) then return false,"SMARTPOKUTY_SLOT_CONFLICT" end
                targets[#targets+1]=choice
            elseif id(choice.gear_id)==new_id then return false,"SMARTPOKUTY_DUPLICATE_GEAR" end
        end
    end
    for _,map in ipairs({proposal.manual or {},proposal.manual_curios or {}}) do
        for slot,value in pairs(map) do
            if id(value)==old_id then
                if not record_slot(slot) then return false,"SMARTPOKUTY_PIN_SLOT_CONFLICT" end
                pins[#pins+1]={map=map,slot=slot}
            elseif id(value)==new_id and not slots[slot] then return false,"SMARTPOKUTY_DUPLICATE_PIN" end
        end
    end
    -- Native/current and managed-preset references are part of the proof even
    -- when no choice is being changed. Never erase a sent or stale reference.
    local ok,preset=pcall(ProfileUtils.get_profile_preset,proposal.managed_id)
    if not ok or type(preset)~="table" or tostring(preset.id)~=tostring(proposal.managed_id)
        or preset.penance_advisor_managed~=true or tostring(preset.penance_advisor_character_id)~=owner then
        return false,"SMARTPOKUTY_MANAGED_PRESET_UNKNOWN"
    end
    local observed_new=false
    for _,map in ipairs({profile.loadout or {},profile.loadout_item_ids or {},preset.loadout or {},
            preset.loadout_item_ids or {},preset.penance_advisor_manual_weapons or {},preset.penance_advisor_auto_weapons or {},
            preset.penance_advisor_manual_curios or {},preset.penance_advisor_auto_curios or {}}) do
        for slot,value in pairs(map) do
            if id(value)==old_id then
                if commit then return false,"SMARTPOKUTY_OLD_NATIVE_REFERENCE_REMAINS" end
                if not record_slot(slot) then return false,"SMARTPOKUTY_SLOT_CONFLICT" end
            elseif id(value)==new_id then
                if not record_slot(slot) then return false,"SMARTPOKUTY_SLOT_CONFLICT" end
                observed_new=true
            end
        end
    end
    local first=next(slots)
    if not first or next(slots,first)~=nil then return false,"SMARTPOKUTY_REFERENCE_SLOT_AMBIGUOUS" end
    if not commit then return true end
    if #targets==0 and #pins==0 and not observed_new then return false,"SMARTPOKUTY_REPLACEMENT_NOT_OBSERVED" end
    for _,choice in ipairs(targets) do
        choice.gear_id=new_id
        if choice.item~=nil then choice.item=new_item end
    end
    for _,pin in ipairs(pins) do pin.map[pin.slot]=new_id end
    proof.gear_ids[new_id]=true
    proof.gear_ids[old_id]=nil
    local confirmed=owner_reservations30(owner)
    return confirmed.known and confirmed.gear_ids[new_id]==true and not confirmed.gear_ids[old_id],
        "SMARTPOKUTY_RESERVATION_READBACK"
end

local function state(name, reason)
    local event_id = transaction and transaction.id or last.transaction_id
    if last.state == name and last.reason == reason and last.event_id == event_id then return end
    last.state, last.reason, last.event_id = name, reason, event_id
    local entry = {state = name, reason = reason, id = event_id,
        time = context and context.now(), domain = "main"}
    if #journal >= JOURNAL_LIMIT then table.remove(journal, 1) end
    journal[#journal + 1] = entry
    if mod:get("enable_debug_mode") == true then
        mod:info("SMART POKUTY NEXT28 state=%s reason=%s transaction=%s", name, tostring(reason), tostring(entry.id))
    end
end
function API.configure(adapter)
    context = adapter
    reservation_generation30 = reservation_generation30 + 1
    reservation_ready30 = type(adapter) == "table" and type(adapter.profile) == "function"
        and type(adapter.inventory) == "function" and type(adapter.proposal) == "function"
        and type(adapter.now) == "function"
end
function API.mode()
    local mode = mod:get("penance_build_mode")
    return MODES[mode] and mode or "AUTO_PREPARE"
end
function API.active_edit_enabled() return API.mode() == "AUTO_ADAPT_ACTIVE" end
function API.busy() return transaction ~= nil end
function API.status()
    return {state = last.state, reason = last.reason, mode = API.mode(),
        native_verified = last.native_verified, saved_verified = last.saved_verified,
        transaction_id = transaction and transaction.id or last.transaction_id,
        pending = transaction ~= nil, readback_source = last.readback_source,
        native_ack = last.native_ack, missing_ack_observed = last.missing_ack_observed, journal_size = #journal}
end
function API.events() return copy(journal) end
local function owned(preset, character_id, managed_id)
    return type(preset) == "table" and preset.penance_advisor_managed == true
        and tostring(preset.penance_advisor_character_id or "") == tostring(character_id or "")
        and tostring(preset.id or "") == tostring(managed_id or "")
end
local function saved_restore(managed_id, snapshot)
    local preset = ProfileUtils.get_profile_preset(managed_id)
    if not owned(preset, snapshot.penance_advisor_character_id, managed_id) then return false end
    local ok = pcall(ProfileUtils.save_talent_nodes_for_profile_preset, managed_id,
        copy(snapshot.talents or {}), snapshot.talents_version)
    local slots = {}
    for slot in pairs(preset.loadout or {}) do slots[slot] = true end
    for slot in pairs(snapshot.loadout or {}) do slots[slot] = true end
    for slot in pairs(slots) do
        local wrote, result = pcall(ProfileUtils.save_item_id_for_profile_preset, managed_id,
            slot, (snapshot.loadout or {})[slot])
        ok = ok and wrote and result ~= false
    end
    return ok and same(preset.talents or {}, snapshot.talents or {})
        and same(preset.loadout or {}, snapshot.loadout or {})
end
-- ProfileUtils writers legitimately return nil. Read the actual saved preset;
-- nil alone is never a successful write acknowledgement.
function API.save_verified(profile, managed_id, preset, selected, changes, version)
    if not transaction then
        last.native_verified, last.native_ack, last.transaction_id = false, false, nil
        last.readback_source = "native_savedata_only"
    end
    if not owned(preset, profile and profile.character_id, managed_id) then return false, "ownership_changed" end
    local snapshot = copy(preset)
    local expected_loadout = copy(preset.loadout or {})
    for _, change in ipairs(changes or {}) do expected_loadout[change.slot] = change.gear_id end
    local ok = true
    if not same(preset.talents or {}, selected) then
        local called, result = pcall(ProfileUtils.save_talent_nodes_for_profile_preset, managed_id, copy(selected), version)
        ok = called and result ~= false
    end
    if ok then
        for _, change in ipairs(changes or {}) do
            local called, result = pcall(ProfileUtils.save_item_id_for_profile_preset, managed_id, change.slot, change.gear_id)
            if not called or result == false then ok = false; break end
        end
    end
    local readback = ProfileUtils.get_profile_preset(managed_id)
    ok = ok and owned(readback, profile.character_id, managed_id)
        and same(readback.talents or {}, selected) and same(readback.loadout or {}, expected_loadout)
    if not ok then
        local restored = saved_restore(managed_id, snapshot)
        last.saved_verified = false
        state(restored and "SAVED_ROLLED_BACK" or "SAVED_RECOVERY_REQUIRED", "saved_readback_failed")
        return false, restored and "saved_readback_failed_restored" or "saved_recovery_required"
    end
    last.saved_verified = true
    state("SAVED_BUILD_VERIFIED", "native_savedata_readback")
    return true
end
local function window()
    if not context or not context.enabled() then return false, "disabled" end
    if not context.hub() then return false, "PENDING_BUILD_CHANGE" end
    if context.ui_open() then return false, "inventory_or_loadout_view_open" end
    if context.external_busy() then return false, "other_loadout_operation" end
    local mechanism = Managers and Managers.mechanism
    if not mechanism or type(mechanism.profile_changes_are_allowed) ~= "function" then
        return false, "native_edit_window_unknown"
    end
    local ok, allowed = pcall(mechanism.profile_changes_are_allowed, mechanism)
    if not ok or allowed ~= true then return false, "native_edit_window_denied" end
    return true
end
local function native_snapshot(profile)
    if type(profile) ~= "table" or type(profile.selected_nodes) ~= "table"
        or type(profile.loadout_item_ids) ~= "table" then return nil end
    local gear = {}; for _, slot in ipairs(SLOTS) do gear[slot] = id(profile.loadout_item_ids[slot]) end
    return {nodes = copy(profile.selected_nodes), gear = gear}
end
local function matches(profile, wanted)
    local observed = native_snapshot(profile)
    return observed and same(observed.nodes, wanted.nodes) and same(observed.gear, wanted.gear) or false
end
local function native_operations(profile, wanted, before)
    local operations, equips, removes = {}, {}, {}
    local inventory = context.inventory()
    local rules = mod.penance_equipment_rules60
    if type(inventory) ~= "table" or not rules then return nil, "inventory_not_ready" end
    for _, slot in ipairs(SLOTS) do
        local wanted_id = wanted.gear[slot]
        if wanted_id ~= before.gear[slot] then
            if wanted_id then
                local item = inventory[wanted_id]
                if not rules.item_allowed(profile, item, slot) then return nil, "illegal_equipment:" .. slot end
                equips[slot] = item
            elseif slot == "slot_primary" or slot == "slot_secondary" then return nil, "required_weapon_missing"
            else removes[slot] = true end
        end
        -- Recovery must have a legal owned source too, before the first dispatch.
        local previous_id = before.gear[slot]
        if previous_id and previous_id ~= wanted_id and
            not rules.item_allowed(profile, inventory[previous_id], slot) then return nil, "recovery_equipment_unknown:" .. slot end
    end
    if next(equips) then
        if type(Items.equip_slot_items) ~= "function" then return nil, "native_equip_api_missing" end
        operations[#operations + 1] = {kind = "equipment", items = equips}
    end
    if next(removes) then
        if type(Items.unequip_slots) ~= "function" then return nil, "native_unequip_api_missing" end
        operations[#operations + 1] = {kind = "unequip", slots = removes}
    end
    if not same(wanted.nodes, before.nodes) then
        local service = Managers and Managers.data_service and Managers.data_service.talents
        if not service or type(service.set_talents_v2) ~= "function" then return nil, "native_talent_api_missing" end
        local info = {}
        for _, key in ipairs({"talent_layout_file_path", "specialization_talent_layout_file_path"}) do
            local path = profile.archetype and profile.archetype[key]
            if path then
                local layout = require(path)
                local nodes = TalentLayoutParser.filter_layout_talents(profile, key, wanted.nodes)
                if not TalentLayoutParser.is_talent_selection_valid(profile, key, nodes) then return nil, "native_tree_invalid" end
                info[#info + 1] = {key = key, layout = layout, node_tiers = nodes}
            end
        end
        operations[#operations + 1] = {kind = "talents", info = info}
    end
    return operations
end
local function finish(reason, success)
    local tx = transaction
    last.transaction_id = tx and tx.id
    last.native_verified = success == true
    if context and context.set_busy then context.set_busy(false) end
    if tx then detached[tx.character_id] = nil end
    transaction = nil
    state(success and "COMPLETED" or "RECOVERED", reason)
end
local function operation_result(tx, operation)
    local expected = copy(tx.applied)
    if operation.kind == "talents" then expected.nodes = copy(tx.desired.nodes)
    elseif operation.kind == "equipment" then
        for slot, item in pairs(operation.items) do expected.gear[slot] = id(item) end
    else for slot in pairs(operation.slots) do expected.gear[slot] = nil end end
    return expected
end
local function dispatch()
    local tx = transaction
    local operation = tx.operations[tx.index]
    if not operation then tx.awaiting_readback = true; state("WAIT_NATIVE_READBACK", tx.restoring and "recovery" or "apply"); return true end
    local player, profile = context.player(), context.profile()
    local promise
    local ok, err = pcall(function()
        if operation.kind == "equipment" then promise = Items.equip_slot_items(operation.items)
        elseif operation.kind == "unequip" then promise = Items.unequip_slots(operation.slots)
        else
            local main, specialization
            for _, info in ipairs(operation.info) do
                if info.key == "talent_layout_file_path" then main = info else specialization = info end
            end
            promise = Managers.data_service.talents:set_talents_v2(player, main, specialization)
        end
    end)
    tx.sent_at, tx.waiting = context.now(), true
    tx.sent = tx.sent + 1
    if not ok or type(promise) ~= "table" or type(promise.next) ~= "function" then
        -- A thrown/native missing promise can follow a dispatch. No automatic
        -- retransmission or compensation until a readback establishes state.
        tx.unknown_ack = true; state("UNKNOWN", "native_promise_unavailable"); return false
    end
    state("WAIT_NATIVE_ACK", operation.kind)
    local token, index = tx.id, tx.index
    local function settled(success)
        if transaction ~= tx or tx.id ~= token or tx.index ~= index or tx.settled_index == index then return end
        tx.settled_index = index; tx.waiting = false
        if success then
            last.native_ack = true
            tx.previous_applied = copy(tx.applied)
            tx.applied = operation_result(tx, operation)
            tx.index = tx.index + 1
        else tx.rejected = true; state("NATIVE_REJECTED", operation.kind) end
    end
    local bound = pcall(function()
        promise:next(function(result) settled(result ~= false) end, function() settled(false) end)
        if type(promise.catch) == "function" then promise:catch(function() settled(false) end) end
    end)
    if not bound then tx.unknown_ack = true; state("UNKNOWN", "native_promise_bind_failed") end
    return bound
end
function API.begin(profile, managed_id, preset, proposal, changes, version, completed)
    if transaction then return false, "transaction_pending" end
    if profile and detached[tostring(profile.character_id)] then return false, "previous_native_outcome_unknown" end
    local mode = API.mode()
    if mode ~= "AUTO_SWITCH_MANAGED" and mode ~= "AUTO_ADAPT_ACTIVE" then return false, "auto_switch_not_enabled" end
    local legal, reason = window(); if not legal then state(reason, reason); return false, reason end
    if not owned(preset, profile.character_id, managed_id) then return false, "ownership_changed" end
    local ui = Managers and Managers.ui
    if ui and type(ui.get_client_loadout_waiting_state) == "function" then
        local read_ok, waiting = pcall(ui.get_client_loadout_waiting_state, ui)
        if not read_ok or waiting then return false, "native_loadout_operation_pending" end
    end
    local active = ProfileUtils.get_active_profile_preset_id()
    if active == managed_id and mode ~= "AUTO_ADAPT_ACTIVE" then return false, "active_adapt_not_enabled" end
    local snapshot = native_snapshot(profile)
    if not snapshot then return false, "native_profile_snapshot_unknown" end
    local live = context.profile()
    if not live or tostring(live.character_id) ~= tostring(profile.character_id)
        or not live.archetype or live.archetype.name ~= profile.archetype.name
        or not matches(live, snapshot) then return false, "native_profile_changed_before_dispatch" end
    local desired = {nodes = copy(proposal.selected), gear = {}}
    for _, slot in ipairs(SLOTS) do desired.gear[slot] = id((preset.loadout or {})[slot]) end
    for _, change in ipairs(changes) do desired.gear[change.slot] = id(change.gear_id) end
    local operations, native_reason = native_operations(profile, desired, snapshot)
    if not operations then state("BUILD_REJECTED", native_reason); return false, native_reason end
    serial = serial + 1
    transaction = {id = serial, character_id = tostring(profile.character_id), archetype = profile.archetype.name,
        managed_id = managed_id, initial_active = active, initial_saved = copy(preset),
        initial_profile = snapshot, desired = desired, applied = copy(snapshot), proposal = proposal,
        changes = copy(changes), version = version, completed = completed, operations = operations, index = 1,
        sent = 0, started = context.now(), last_t = context.now(), next_read = 0, mode = mode}
    local gear = {}
    include_gear(gear, snapshot.gear); include_gear(gear, desired.gear); include_gear(gear, preset.loadout)
    transaction.protected_gear = gear
    detached[transaction.character_id] = {gear_ids = copy(gear), desired = copy(desired),
        reason = "NATIVE_TRANSACTION_PENDING", transaction_id = serial}
    last.native_verified, last.saved_verified, last.native_ack, last.readback_source = false, false, false, nil
    last.missing_ack_observed = false
    if context.set_busy then context.set_busy(true) end
    state("APPLY_MANAGED_CHANGES", "validated_native_window")
    dispatch()
    return true
end
local function recover(tx, profile)
    if tx.restoring then state("RECOVERY_REQUIRED", "recovery_native_rejected"); return end
    if matches(profile, tx.initial_profile) then finish("original_native_build_retained", false); return end
    if not matches(profile, tx.applied) then state("RECOVERY_WAIT_READBACK", "known_ack_not_yet_synchronized"); return end
    local operations, reason = native_operations(profile, tx.initial_profile, tx.applied)
    if not operations then state("RECOVERY_REQUIRED", reason); return end
    tx.restoring, tx.rejected, tx.waiting, tx.awaiting_readback = true, false, false, false
    tx.operations, tx.index, tx.settled_index = operations, 1, nil
    tx.desired, tx.applied = copy(tx.initial_profile), copy(tx.applied)
    detached[tx.character_id].desired = copy(tx.desired)
    state("ROLLBACK_NATIVE_BUILD", "known_rejection_after_partial_apply")
    dispatch()
end
function API.update()
    local tx = transaction
    if not context then return end
    if not tx then
        if next(detached) == nil then return end
        local t = context.now()
        if t < next_detached_read - READBACK_INTERVAL then next_detached_read = t end
        if t < next_detached_read then return end
        next_detached_read = t + READBACK_INTERVAL
        local profile = context.profile()
        local key = profile and tostring(profile.character_id)
        local pending = key and detached[key]
        -- A timeout never expires protection. Only exact native readback can
        -- reconcile an abandoned context, with no retry or backend write.
        if pending and pending.desired and matches(profile, pending.desired) then
            detached[key] = nil
            state("DETACHED_NATIVE_READBACK_VERIFIED", "reservation_reconciled_without_write")
        end
        return
    end
    local t = context.now()
    if t < tx.last_t then tx.clock_reset = true; tx.next_read = t; state("RECOVERY_REQUIRED", "clock_reset") end
    tx.last_t = t
    if t < tx.next_read then return end
    tx.next_read = t + READBACK_INTERVAL
    local profile = context.profile()
    if not profile or tostring(profile.character_id) ~= tx.character_id or not profile.archetype
        or profile.archetype.name ~= tx.archetype then
        last.transaction_id, last.native_verified = tx.id, false
        -- The detached ledger already holds the original protected IDs.
        -- A zero-dispatch plan has no uncertain native mutation to recover.
        if tx.sent==0 then detached[tx.character_id]=nil end
        transaction = nil
        context.set_busy(false)
        state("UNKNOWN", "character_context_changed_no_further_writes")
        return
    end
    if tx.manual_override then state("RECOVERY_REQUIRED", "manual_override_retained"); return end
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    if not version_ok or version ~= tx.version then
        tx.manual_override = true
        state("RECOVERY_REQUIRED", "native_talent_layout_version_changed")
        return
    end
    if ProfileUtils.get_active_profile_preset_id() ~= tx.initial_active then
        tx.manual_override = true; state("RECOVERY_REQUIRED", "manual_preset_changed"); return
    end
    local preset = ProfileUtils.get_profile_preset(tx.managed_id)
    if not owned(preset, tx.character_id, tx.managed_id) or
        not same(preset.talents or {}, tx.initial_saved.talents or {}) or
        not same(preset.loadout or {}, tx.initial_saved.loadout or {}) then
        tx.manual_override = true; state("RECOVERY_REQUIRED", "managed_preset_changed_externally"); return
    end
    local legal, reason = window()
    if not legal or API.mode() ~= tx.mode or tx.clock_reset then
        state("RECOVERY_REQUIRED", reason or "mode_or_clock_changed"); return
    end
    if tx.rejected then recover(tx, profile); return end
    if tx.waiting then
        if t - tx.sent_at >= ACK_TIMEOUT then
            tx.unknown_ack, last.missing_ack_observed = true, true
            state("UNKNOWN", "native_ack_timeout_no_resend")
            -- A synchronized readback may prove this exact stage even when
            -- its promise never settled. Advance once; never invent its ACK
            -- and never resend the already-observed native mutation.
            local operation = tx.operations[tx.index]
            local observed = operation and operation_result(tx, operation)
            if not observed or not matches(profile, observed) then return end
            tx.applied, tx.waiting, tx.settled_index = observed, false, tx.index
            tx.index = tx.index + 1
            tx.awaiting_readback = tx.index > #tx.operations
            state("NATIVE_STAGE_READBACK_CONFIRMED", "ACK_UNKNOWN_NO_RESEND")
        else return end
    end
    if not tx.awaiting_readback then
        if matches(profile, tx.applied) then dispatch()
        elseif matches(profile, tx.initial_profile)
            or tx.previous_applied and matches(profile, tx.previous_applied) then
            state("WAIT_NATIVE_READBACK", "previous_stage_ack_not_synchronized")
        else
            tx.manual_override = true
            state("RECOVERY_REQUIRED", "unexpected_native_build_no_overwrite")
        end
        return
    end
    if not matches(profile, tx.desired) then
        if t - tx.started >= ACK_TIMEOUT then state("UNKNOWN", "native_readback_timeout_no_resend") end
        return
    end
    last.readback_source = "local_player_synchronized_profile"
    if tx.restoring then finish("original_native_build_readback_confirmed", false); return end
    local saved_ok, saved_reason = API.save_verified(profile, tx.managed_id, preset,
        tx.proposal.selected, tx.changes, tx.version)
    if not saved_ok then tx.rejected = true; state("NATIVE_REJECTED", saved_reason); recover(tx, profile); return end
    if tx.initial_active ~= tx.managed_id then
        local selected = pcall(ProfileUtils.save_active_profile_preset_id, tx.managed_id)
        if not selected or ProfileUtils.get_active_profile_preset_id() ~= tx.managed_id then
            saved_restore(tx.managed_id, tx.initial_saved)
            tx.rejected = true; state("NATIVE_REJECTED", "selection_readback_failed"); recover(tx, profile); return
        end
    end
    if tx.completed then
        local ok = pcall(tx.completed)
        if not ok then
            finish("native_and_saved_readback_confirmed_metadata_recovery_needed", true)
            return
        end
    end
    finish(tx.unknown_ack and "ACK_UNKNOWN_NATIVE_READBACK_CONFIRMED" or "native_ack_and_readback_confirmed", true)
end
function API.pending(reason)
    if not transaction then state("PENDING_BUILD_CHANGE", reason or "mission") end
end
mod.smart_penance_dynamic_build28 = API
return API
