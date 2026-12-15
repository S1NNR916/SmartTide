-- NEXT28: transaction support for the existing Pokuty builder. No input hooks,
-- preset deletion, direct backend requests, or independent build planner.
local mod = get_mod("PenanceAdvisor")
local ProfileUtils = require("scripts/utilities/profile_utils")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local Items = require("scripts/utilities/items")
local API = {completions91=setmetatable({},{__mode="k"}),terminals91=setmetatable({},{__mode="k"})}
local Talent = mod.smart_build_optimizer
local context
local transaction
local reservation_generation30, reservation_ready30 = 0, false
-- Reservations are facts for existing inventory owners, never a second mutation arbiter.
local detached = mod:persistent_table("smart_penance_gear_reservations28", {})
local next_detached_read = 0
local serial = 0
local last = {state = "IDLE", native_verified = false, saved_verified = false}
local SLOTS = {"slot_primary", "slot_secondary", "slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}
local MODES = {MANUAL = true, AUTO_MAINTAIN = true, AUTO_SWITCH_MANAGED = true, AUTO_ADAPT_ACTIVE = true}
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
    local inventory
    if context then
        if proposal.initial_allocation86 then
            inventory=context.initial_inventory96 and context.initial_inventory96(profile,preset,proposal)
        else inventory=context.inventory() end
    end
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
    if not API.load_saved91() then return {known=false,gear_ids={},reason='saved_recovery_scope_unknown91'} end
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
        or type(detached) ~= "table" or not API.load_saved91() then return reservation_unknown30("owner_reservations_not_initialized") end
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
    if context.proposal() and context.proposal().initial_allocation86 then return false,"SMARTPOKUTY_INITIAL_GEAR_WITNESS87" end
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
    return MODES[mode] and mode or "AUTO_MAINTAIN"
end
function API.active_edit_enabled() return API.mode() == "AUTO_ADAPT_ACTIVE" or API.mode()=="AUTO_MAINTAIN" end
function API.busy() return transaction ~= nil end
function API.saved_recovery_pending87(profile,managed_id)
    if profile and not API.load_saved91() then return true end
    local pending=profile and detached[tostring(profile.character_id)]
    return pending~=nil and (managed_id==nil or pending.managed_id==nil
        or tostring(pending.managed_id)==tostring(managed_id))
end
function API.status()
    return {state = last.state, reason = last.reason, mode = API.mode(),
        native_verified = last.native_verified, saved_verified = last.saved_verified,
        transaction_id = transaction and transaction.id or last.transaction_id,
        pending = transaction ~= nil or next(detached)~=nil, readback_source = last.readback_source,
        native_ack = last.native_ack, missing_ack_observed = last.missing_ack_observed, journal_size = #journal,
        managed_ability_status92=last.managed_ability_status92}
end
function API.events() return copy(journal) end
local function owned(preset, character_id, managed_id)
    return type(preset) == "table" and preset.penance_advisor_managed == true
        and tostring(preset.penance_advisor_character_id or "") == tostring(character_id or "")
        and tostring(preset.id or "") == tostring(managed_id or "")
end
local function validated_nodes(profile, raw)
    local layout, specialization, reason = Talent.selection_layouts45(profile)
    if not layout then return nil, reason end
    local proof, why, normalized = Talent.verify_saved_selection(profile, raw, layout, specialization)
    if not proof then return nil, why end
    local combined = {}
    for _, key in ipairs({"talent_layout_file_path", "specialization_talent_layout_file_path"}) do
        if profile.archetype[key] then
            local ok, nodes = pcall(TalentLayoutParser.filter_layout_talents, profile, key, normalized)
            if not ok or type(nodes) ~= "table" then return nil, "native_filter_failed" end
            local checked, valid = pcall(TalentLayoutParser.is_talent_selection_valid, profile, key, nodes)
            if not checked or valid ~= true then return nil, "native_tree_invalid" end
            for name, value in pairs(nodes) do
                if combined[name] then return nil, "ambiguous_native_selection" end
                combined[name] = value
            end
        end
    end
    if not same(combined, normalized) then return nil, "native_selection_loss" end
    return normalized
end
API.validated_nodes45 = validated_nodes
-- Observe the exact native parser destination table; a detected mismatch is
-- never made compatible by relabelling a version or reusing its node indices.
local wire_versions66=setmetatable({},{__mode="k"})
mod:hook_safe(TalentLayoutParser,"unpack_backend_data",function(layout,wire,selected)
    if type(layout)~="table" or type(selected)~="table" or type(wire)~="string" then return end
    local observed=wire_versions66[selected] or {}
    local backend_version=wire:match("^(%d+);")
    if wire~="" then
        observed[layout]=backend_version~=nil and tonumber(backend_version)==tonumber(layout.version) and "VERIFIED" or "BACKEND_LAYOUT_INCOMPATIBLE"
    else observed[layout]="EMPTY_NATIVE_WIRE" end
    wire_versions66[selected]=observed
end)
function API.layout_blocker66(profile)
    local observed=profile and wire_versions66[profile.selected_nodes]
    if observed then for _,status in pairs(observed) do
        if status=="BACKEND_LAYOUT_INCOMPATIBLE" then return status end
    end end
end
local function saved_witness66(profile,preset,version)
    local raw=preset and preset.talents
    if type(raw)~="table" then return nil,"saved_selection_missing" end
    if TalentLayoutParser.is_same_version(preset.talents_version,version) then
        return validated_nodes(profile,raw)
    end
    if type(preset.talents_version)~="string" and type(preset.talents_version)~="number" then
        return nil,"saved_layout_version_unverified"
    end
    for name,value in pairs(raw) do
        if type(name)~="string" or type(value)~="table" or type(value.tier)~="number"
            or value.tier<1 or value.tier%1~=0 or (value.choice~=nil and
            (type(value.choice)~="number" or value.choice%1~=0)) then
            return nil,"obsolete_saved_layout_not_roundtrippable"
        end
        for key in pairs(value) do if key~="tier" and key~="choice" then return nil,"obsolete_saved_layout_not_roundtrippable" end end
    end
    return copy(raw),"OBSOLETE_SAVED_MANAGED_LAYOUT"
end
API.saved_witness66=saved_witness66
local function saved_restore(profile, managed_id, snapshot, expected, target_nodes, target_version, talent_only91)
    local preset = ProfileUtils.get_profile_preset(managed_id)
    if not owned(preset, snapshot.penance_advisor_character_id, managed_id) then return false end
    local live = context and context.profile()
    if not live or tostring(live.character_id) ~= tostring(profile.character_id) then return false end
    local version_ok, version = pcall(TalentLayoutParser.talents_version, live)
    if not version_ok then return false end
    local nodes=saved_witness66(live,snapshot,version)
    if not nodes then return false end
    -- An unrelated saved edit is not our rollback preimage. Never restore
    -- gear from a talent-only transaction, even if a callback failed.
    if type(expected)~='table' or type(target_nodes)~='table' then return false end
    if not (same(preset.talents or {},nodes) and preset.talents_version==snapshot.talents_version
        or same(preset.talents or {},target_nodes) and preset.talents_version==target_version) then return false end
    for slot,value in pairs(preset.loadout or {}) do
        if not same(value,(snapshot.loadout or {})[slot]) and not same(value,expected[slot]) then return false end
    end
    for slot,value in pairs(snapshot.loadout or {}) do
        if not same((preset.loadout or {})[slot],value) and not same((preset.loadout or {})[slot],expected[slot]) then return false end
    end
    for slot,value in pairs(expected) do
        if not same((preset.loadout or {})[slot],value) and not same((preset.loadout or {})[slot],(snapshot.loadout or {})[slot]) then return false end
    end
    if talent_only91 and not same(preset.loadout or {},snapshot.loadout or {}) then return false end
    local ok = true
    if not same(preset.talents or {},nodes) or preset.talents_version~=snapshot.talents_version then
        local called,result=pcall(ProfileUtils.save_talent_nodes_for_profile_preset,managed_id,nodes,snapshot.talents_version)
        ok=called and result~=false
    end
    local slots = {}
    for slot in pairs(preset.loadout or {}) do slots[slot] = true end
    for slot in pairs(snapshot.loadout or {}) do slots[slot] = true end
    for slot in pairs(slots) do
        local target=(snapshot.loadout or {})[slot]
        if not same((preset.loadout or {})[slot],target) then
            if talent_only91 or same(expected[slot],target) then return false end
            local wrote, result = pcall(ProfileUtils.save_item_id_for_profile_preset,managed_id,slot,target)
            ok=ok and wrote and result~=false
        end
    end
    local readback = ProfileUtils.get_profile_preset(managed_id)
    return ok and owned(readback, snapshot.penance_advisor_character_id, managed_id)
        and readback.talents_version == snapshot.talents_version and same(readback.talents, nodes)
        and same(readback.loadout or {}, snapshot.loadout or {})
end
-- ProfileUtils writers legitimately return nil. Read the actual saved preset;
-- nil alone is never a successful write acknowledgement.
-- A local DMF write/flush is synchronous, but its final verification can
-- fail after replacing the setting. Keep the exact attempted row, not a
-- previous root or a native dispatch receipt. Persistent_table survives DMF
-- reload; across process restart the durable journal row is authoritative.
API.attempted94=mod:persistent_table('smart_penance_journal_transition94',{})
function API.adopt_transition94(key,attempt,observed)
    local pending=detached[key]
    local chosen=observed and copy(observed) or nil
    if pending and pending.saved_record91 and not same(pending.saved_record91,attempt.prior)
        and not same(pending.saved_record91,attempt.target) then return false end
    if pending and (pending.account87~=attempt.account or pending.save_account87~=attempt.saved
        or pending.env87~=attempt.env or pending.managed_id and pending.managed_id~=attempt.managed) then return false end
    if chosen then
        pending=pending or {character_id=key,reloaded91=true}
        for k,v in pairs(chosen) do pending[k]=copy(v) end
        pending.native_stage93=chosen.native_stage93
        pending.saved_record91=chosen;pending.saved_only87=not chosen.native_stage93;pending.removed94=nil
        pending.native_persist_unknown93=nil
        -- An ENTERED journal write that failed verification never reached
        -- the native call below it. This exact in-session evidence is not
        -- an ACK and is deliberately not inferred after process restart.
        if attempt.kind=='NATIVE_ENTRY' and same(chosen,attempt.target) then
            pending.no_native_entry94=chosen.native_index93
        end
        detached[key]=pending
    elseif pending then
        -- A verified removal was authorized only after terminal evidence (or
        -- before any native entry). Keep references until the exact owner
        -- retires the detached observation; never recreate a removed row.
        pending.removed94=copy(attempt.prior or attempt.target)
        pending.native_persist_unknown93=nil
    end
    return true
end
function API.reconcile_attempts94(raw,account,saved,env)
    local count=0
    for key,w in pairs(API.attempted94) do
        count=count+1
        if count>64 or type(key)~='string' or type(w)~='table' then return false end
        if w.account==account and w.saved==saved and w.env==env then
            local row=(raw or {})[key]
            local expected= same(row,w.target) or same(row,w.prior)
            if not expected or not w.entered or not API.adopt_transition94(key,w,row) then return false end
            API.attempted94[key]=nil
        end
    end
    return true
end
function API.persist_saved91(record,remove,replacement)
    local account,saved=mod.cache_builder.account_scope85()
    if not account or record.account87~=account or record.save_account87~=saved
        or record.env87~=rawget(_G,'BACKEND_ENV') then return false end
    local ok,result=pcall(function()
        local dmf=get_mod('DMF')
        if not dmf or type(dmf.save_unsaved_settings_to_file)~='function' then return false end
        local root=mod:get('_smart_penance_saved_recovery91')
        local actual=Application.user_setting('mods_settings',mod:get_name(),'_smart_penance_saved_recovery91')
        if not same(root,actual) or root~=nil and type(root)~='table' then return false end
        root=copy(root or {})
        local key=record.character_id
        local prior=root[key]
        if API.attempted94[key] then return false end
        if remove then
            if prior==nil then return false end
            if not same(prior,record) then return false end
            root[key]=nil
        elseif replacement then
            if not same(prior,record) then return false end
            root[key]=copy(replacement)
        else
            if prior~=nil then return same(prior,record) end
            local count=0;for _ in pairs(root) do count=count+1 end
            if count>=64 then return false end
            root[key]=copy(record)
        end
        local count=0;for _ in pairs(API.attempted94) do count=count+1 end
        if count>=64 then return false end
        local attempt={account=account,saved=saved,env=record.env87,managed=record.managed_id,
            prior=copy(prior),target=copy(root[key]),kind=remove and 'REMOVE' or replacement and replacement.native_stage93=='ENTERED' and 'NATIVE_ENTRY' or 'REPLACE',
            index=record.native_index93,stage=record.native_stage93,entered=true}
        API.attempted94[key]=attempt
        if mod:set('_smart_penance_saved_recovery91',root,false)==false then return false end
        dmf.save_unsaved_settings_to_file()
        local local_root=dmf._get_setting_value(mod:get_name(),'_smart_penance_saved_recovery91')
        if not same(root,local_root) or not same(root,Application.user_setting('mods_settings',mod:get_name(),'_smart_penance_saved_recovery91')) then return false end
        API.attempted94[key]=nil
        return true
    end)
    API.loaded_saved91=nil
    return ok and result==true
end
function API.load_saved91()
    local account,saved=mod.cache_builder.account_scope85()
    local env=rawget(_G,'BACKEND_ENV')
    if not account then return false end
    local dmf=get_mod('DMF')
    if not dmf or type(dmf._get_setting_value)~='function' then return false end
    local ok,raw=pcall(dmf._get_setting_value,mod:get_name(),'_smart_penance_saved_recovery91')
    if not ok or raw~=nil and type(raw)~='table' then return false end
    local seen=API.loaded_saved91
    if not next(API.attempted94) and seen and seen.account==account and seen.saved==saved and seen.env==env and ((raw==nil and seen.absent) or (raw~=nil and seen.raw[1]==raw)) then return true end
    -- A failed durable read must not cause a full journal comparison every
    -- frame. Only cache a negative result, never write authorization.
    local t=context and context.now and context.now()
    local failed=API.failed_saved94
    if failed and t and failed.account==account and failed.saved==saved and failed.env==env
        and failed.raw[1]==raw and t>=failed.t and t-failed.t<1 then return false end
    local read,actual=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_smart_penance_saved_recovery91')
    if not read or not same(raw,actual) then
        API.failed_saved94=t and {account=account,saved=saved,env=env,raw=setmetatable({raw},{__mode='v'}),t=t} or nil
        return false
    end
    API.failed_saved94=nil
    local count=0
    for key,r in pairs(raw or {}) do
        count=count+1
        if count>64 or type(key)~='string' or type(r)~='table' or r.schema91~=1 or r.character_id~=key
            or type(r.account87)~='string' or type(r.save_account87)~='string' or type(r.managed_id)~='string'
            or type(r.prior87)~='table' or type(r.target87)~='table' or type(r.gear_ids)~='table' then return false end
        if r.account87==account and r.save_account87==saved and r.env87==env then
            for _,w in ipairs({r.prior87,r.target87}) do
                if type(w.nodes)~='table' or type(w.gear)~='table' or (type(w.version)~='string' and type(w.version)~='number') then return false end
            end
            if not collect_reservation30({},r.gear_ids,false) then return false end
            for _,w in ipairs({r.prior87,r.target87}) do
                for slot,v in pairs(w.gear) do if type(slot)~='string' or type(v)~='string' or v=='' then return false end end
            end
            if (r.native_target91~=nil)~=(r.native_prior91~=nil) then return false end
            if r.native_target91 then
                for _,w in ipairs({r.native_target91,r.native_prior91}) do
                    if type(w)~='table' or type(w.nodes)~='table' or type(w.gear)~='table' then return false end
                end
            end
            if r.metadata_stage91~='PENDING' and r.metadata_stage91~='ENTERED' and r.metadata_stage91~='WRITTEN' then return false end
            if r.native_stage93 then
                if not r.native_prior91 or type(r.native_tx93)~='number' or type(r.native_entry_count93)~='number'
                    or r.native_entry_count93<0 or r.native_entry_count93~=math.floor(r.native_entry_count93)
                    or type(r.native_index93)~='number' or type(r.native_count93)~='number'
                    or r.native_count93<1 or r.native_count93>3 or r.native_count93~=math.floor(r.native_count93)
                    or r.native_index93<1 or r.native_index93>r.native_count93 or r.native_index93~=math.floor(r.native_index93)
                    or r.native_prefix_ack94~=nil and (type(r.native_prefix_ack94)~='number' or r.native_prefix_ack94~=r.native_index93-1)
                    or r.native_entry_count93>r.native_index93
                    or r.native_stage93~='INTENT' and r.native_entry_count93~=r.native_index93
                    or (r.native_kind93~='talents' and r.native_kind93~='equipment' and r.native_kind93~='unequip')
                    or type(r.archetype93)~='string'
                    or type(r.native_stage_prior93)~='table' or type(r.native_stage_target93)~='table'
                    or type(r.metadata_prior93)~='table' or type(r.save_file93)~='string'
                    or (r.native_stage93~='INTENT' and r.native_stage93~='ENTERED' and r.native_stage93~='ACK') then return false end
            end
        end
    end
    if not API.reconcile_attempts94(raw,account,saved,env) then return false end
    for key,r in pairs(raw or {}) do
        if r.account87==account and r.save_account87==saved and r.env87==env then
            local pending=detached[key]
            if pending then
                if not same(pending.saved_record91,r) then return false end
            else
                pending=copy(r);pending.saved_record91=copy(r);pending.saved_only87=true
                pending.reloaded91=true;pending.reason=r.native_stage93 and 'NATIVE_PRE_SAVE_RECOVERY93' or 'SAVED_PORT_RESTART_RECOVERY91'
                detached[key]=pending
            end
        end
    end
    -- An absent row is not automatically a completed native operation.
    for key,p in pairs(detached) do
        if p.account87==account and p.save_account87==saved and p.env87==env and p.saved_record91
            and (raw or {})[key]==nil and not p.removed94 then return false end
    end
    API.loaded_saved91={account=account,saved=saved,env=env,absent=raw==nil,raw=setmetatable({raw},{__mode='v'})}
    return true
end
function API.save_verified(profile, managed_id, preset, selected, changes, version, completed91)
    if not transaction then
        last.native_verified, last.native_ack, last.transaction_id = false, false, nil
        last.readback_source = "native_savedata_only"
    end
    local account,saved,backend,save,auth=mod.cache_builder.account_scope85()
    local env87=rawget(_G,'BACKEND_ENV')
    if not account or not mod.cache_builder.local_player85() or not API.load_saved91() then return false,'saved_scope_unknown87' end
    if not owned(preset, profile and profile.character_id, managed_id)
        or ProfileUtils.get_profile_preset(managed_id) ~= preset then return false, "ownership_changed" end
    if not transaction and API.saved_recovery_pending87(profile) then return false,'saved_recovery_required' end
    local live = context and context.profile()
    if not live or not profile or tostring(live.character_id) ~= tostring(profile.character_id)
        or not live.archetype or not profile.archetype or live.archetype.name ~= profile.archetype.name then
        return false, "ownership_changed"
    end
    local version_ok, current_version = pcall(TalentLayoutParser.talents_version, live)
    if not version_ok or current_version ~= version then return false, "native_talent_layout_version_changed" end
    local normalized, reason = validated_nodes(live, selected)
    if not normalized then return false, reason end
    local layout,spec=Talent.selection_layouts45(live)
    local proof=layout and Talent.verify_saved_selection(live,normalized,layout,spec)
    if not proof or proof.point_budget~=proof.point_spent or proof.expertise_budget~=proof.expertise_spent
        or not spec and tonumber(live.expertise_points)~=0 then return false,'native_budget_or_allocation_changed66' end
    if API.mode()~='MANUAL' then
        local ok,why=Talent.managed_codec92(live,normalized,layout,spec,TalentLayoutParser)
        if not ok then return false,why end
        if transaction then
            ok,why=Talent.managed_ability92(live,live.selected_nodes,layout,spec,true)
            if not ok then return false,why end
        end
    end
    local blocked=API.layout_blocker66(live)
    if blocked then return false,blocked end
    local previous, previous_reason = saved_witness66(live,preset,version)
    if not previous then return false, previous_reason end
    selected = normalized
    local snapshot = copy(preset)
    snapshot.talents = previous
    local expected_loadout = copy(preset.loadout or {})
    for _, change in ipairs(changes or {}) do expected_loadout[change.slot] = change.gear_id end
    if transaction and transaction.talent_only90 then
        if #(changes or {})~=0 or not same(expected_loadout,transaction.initial_saved.loadout or {})
            or not same(transaction.desired.gear,transaction.initial_profile.gear)
            or not Talent.selection_equal45(live,live.selected_nodes,selected) then return false,'talent_only_readback_changed90' end
    end
    -- Install a compact detached witness BEFORE the first possible savedata
    -- change. Native ProfileUtils writes synchronously to savedata and queues
    -- asynchronous disk/cloud save; its nil return is not durable ACK.
    local tx=transaction
    local key=tostring(profile.character_id)
    local pending87=tx and detached[key] or nil
    if tx and (not pending87 or pending87.transaction_id~=tx.id or pending87.saved_record91 and not pending87.saved_record91.native_stage93) then
        return false,'saved_recovery_owner_changed91'
    end
    local talent_write87=not same(preset.talents or {},selected) or preset.talents_version~=version
    local active=ProfileUtils.get_active_profile_preset_id() or false
    local gear={}
    include_gear(gear,preset.loadout);include_gear(gear,expected_loadout);include_gear(gear,live.loadout_item_ids)
    if pending87 then for g in pairs(pending87.gear_ids) do gear[g]=true end end
    local record={schema91=1,account87=account,save_account87=saved,env87=env87,
        managed_id=managed_id,character_id=key,gear_ids=gear,
        prior87={nodes=copy(snapshot.talents or {}),version=snapshot.talents_version,gear=copy(snapshot.loadout or {})},
        target87={nodes=copy(selected),version=version,gear=copy(expected_loadout)},
        prior_active91=active,target_active91=tx and managed_id or active,
        native_prior91=tx and copy(tx.initial_profile) or nil,
        native_target91=tx and copy(tx.desired) or nil,
        main91=live.talent_points,spec91=live.expertise_points,level91=live.current_level,
        talent_only91=#(changes or {})==0 and (not tx or tx.talent_only90==true),
        mode91=API.mode(),metadata91=tx and (tx.completed~=nil or tx.requalify93==true) or completed91~=nil,
        metadata_base93=API.metadata_witness91(preset),
        native_dispatched91=tx~=nil and tx.sent>0,native_ack91=tx~=nil and last.native_ack==true,
        native_ack_unknown91=tx~=nil and tx.unknown_ack==true,
        saved_write_planned91=talent_write87 or #(changes or {})>0 or tx~=nil and active~=managed_id,
        metadata_stage91='PENDING'}
    -- Snapshot the exact raw saved nodes, not a normalized replacement.
    record.prior87.nodes=copy(preset.talents or {})
    pending87=pending87 or {gear_ids=gear,character_id=key}
    local native_record93=pending87.saved_record91
    if native_record93 and native_record93.native_stage93 then
        -- Transition the same journal row. The pre-native witness cannot be
        -- retired until its exact saved-stage successor is persisted.
        if not same(native_record93.native_target91,record.native_target91)
            or not same(native_record93.prior87,record.prior87)
            or not same(native_record93.target87,record.target87)
            or not same(native_record93.metadata_prior93,API.metadata_witness91(preset)) then
            return false,'native_saved_witness_changed93'
        end
        record.native_readback93=true
        record.native_entry_count93=native_record93.native_entry_count93
    end
    if not API.persist_saved91(native_record93 or record,false,native_record93 and record or nil) then
        pending87.native_persist_unknown93=API.attempted94[key]~=nil or native_record93~=nil
        if not pending87.native_persist_unknown93 then return false,'saved_witness_preflight_rejected94' end
        pending87.account87=account;pending87.save_account87=saved;pending87.env87=env87;pending87.managed_id=managed_id
        pending87.reason='SAVED_WITNESS_PERSIST_UNKNOWN91';detached[key]=pending87
        return false,'saved_recovery_required'
    end
    pending87.native_stage93=nil;pending87.native_persist_unknown93=nil
    for k,v in pairs(record) do pending87[k]=copy(v) end
    pending87.saved_only87=true;pending87.saved_record91=record
    pending87.reason='SAVED_WRITE_WITNESS_PENDING91'
    API.completions91[pending87]=tx and tx.completed or completed91
    detached[key]=pending87
    pending87.saved_entered91=talent_write87 or #(changes or {})>0
    pending87.reason='SAVED_WRITE_ENTERED91' 
    local a,d,b,m,g=mod.cache_builder.account_scope85()
    if a~=account or d~=saved or b~=backend or m~=save or g~=auth or env87~=rawget(_G,'BACKEND_ENV')
        or detached[key]~=pending87 or ProfileUtils.get_profile_preset(managed_id)~=preset then
        pending87.reason='SAVED_SCOPE_CHANGED_BEFORE_WRITE91';return false,'saved_recovery_required'
    end
    local ok = true
    if talent_write87 then
        local called, result = pcall(ProfileUtils.save_talent_nodes_for_profile_preset, managed_id, copy(selected), version)
        ok = called and result ~= false
    end
    if ok then
        for _, change in ipairs(changes or {}) do
            local called, result = pcall(ProfileUtils.save_item_id_for_profile_preset, managed_id, change.slot, change.gear_id)
            if not called or result == false then ok = false; break end
        end
    end
    local function scope_current87()
        local a,d,b,m,g=mod.cache_builder.account_scope85()
        local live_player=mod.cache_builder.local_player85()
        local current=live_player and context and context.profile()
        return a==account and d==saved and b==backend and m==save and g==auth
            and env87==rawget(_G,'BACKEND_ENV') and current and tostring(current.character_id)==tostring(profile.character_id)
    end
    local read_ok,readback=false,nil
    if scope_current87() then read_ok,readback=pcall(ProfileUtils.get_profile_preset,managed_id) end
    ok = ok and read_ok and owned(readback, profile.character_id, managed_id)
        and readback.talents_version == version
        and same(readback.talents or {}, selected) and same(readback.loadout or {}, expected_loadout)
    if not ok then
        local restore_ok,restore_result=false,false
        if scope_current87() and not record.talent_only91 and not record.native_readback93 then
            restore_ok,restore_result=pcall(saved_restore,live,managed_id,snapshot,expected_loadout,selected,version,false)
        end
        local restored = restore_ok and restore_result == true
        last.saved_verified = false
        if pending87 then pending87.reason=restored and 'SAVED_RESTORED_QUEUE_PENDING87' or 'SAVED_RECOVERY_REQUIRED87' end
        state(restored and "SAVED_ROLLED_BACK" or "SAVED_RECOVERY_REQUIRED", "saved_readback_failed")
        return false, restored and "saved_readback_failed_restored" or "saved_recovery_required"
    end
    pending87.reason='SAVED_TARGET_QUEUE_PENDING87';pending87.local_target91=true
    last.saved_verified = false
    state('SAVED_PORT_PENDING91','local_target_observed_not_persisted')
    return true,'SAVED_PORT_PENDING91'
end
local function release_lease67(tx)
    if not tx or not tx.lease67 then return end
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    if bi and type(bi.penance_release67)=="function" then pcall(bi.penance_release67,tx.lease67) end
    tx.lease67=nil
end
local function window()
    if not context or not context.enabled() then return false, "disabled" end
    if not context.hub() then return false, "PENDING_BUILD_CHANGE" end
    if context.ui_open() then return false, "inventory_or_loadout_view_open" end
    local lease=transaction and transaction.lease67
    if context.external_busy(lease) then return false, "other_loadout_operation" end
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    if bi and type(bi.penance_write_conflict66)=="function" then
        local ok,busy=pcall(bi.penance_write_conflict66,lease)
        if not ok or busy then return false,"other_loadout_operation" end
    end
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
    local nodes, reason = Talent.normalize_selection45(profile, profile.selected_nodes)
    if not nodes then return nil, reason end
    return {nodes = nodes, gear = gear}
end
local function matches(profile, wanted)
    local observed = native_snapshot(profile)
    return observed and same(observed.nodes, wanted.nodes) and same(observed.gear, wanted.gear) or false
end
local function native_operations(profile, wanted, before)
    local operations, equips, removes = {}, {}, {}
    -- Both forward and recovery selections must be provably native-compatible
    -- before even the first equipment mutation can be authorized.
    local wanted_nodes, reason = validated_nodes(profile, wanted.nodes)
    if not wanted_nodes then return nil, reason end
    local before_nodes, before_reason = validated_nodes(profile, before.nodes)
    if not before_nodes then return nil, before_reason end
    wanted.nodes, before.nodes = wanted_nodes, before_nodes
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
        local info, combined, roundtrip86 = {}, {}, {}
        for _, key in ipairs({"talent_layout_file_path", "specialization_talent_layout_file_path"}) do
            local path = profile.archetype and profile.archetype[key]
            if path then
                local loaded, layout = pcall(require, path)
                if not loaded or type(layout) ~= "table" then return nil, "native_layout_unavailable" end
                local filtered, nodes = pcall(TalentLayoutParser.filter_layout_talents, profile, key, wanted.nodes)
                if not filtered or type(nodes) ~= "table" then return nil, "native_filter_failed" end
                local checked, valid = pcall(TalentLayoutParser.is_talent_selection_valid, profile, key, nodes)
                if not checked or valid ~= true then return nil, "native_tree_invalid" end
                for name, value in pairs(nodes) do
                    if combined[name] then return nil, "ambiguous_native_layout_node" end
                    combined[name] = value
                end
                -- Pack only as a pure preflight against the actual native codec.
                local packed, wire = pcall(TalentLayoutParser.pack_backend_data, layout, nodes)
                if not packed or type(wire) ~= 'string' or tonumber(wire:match('^(%d+);'))~=tonumber(layout.version) then
                    return nil,'native_pack_failed'
                end
                local decoded={}
                local decoded_ok=pcall(TalentLayoutParser.unpack_backend_data,layout,wire,decoded)
                if not decoded_ok then return nil,'native_roundtrip_failed86' end
                for name,value in pairs(decoded) do
                    if roundtrip86[name] then return nil,'ambiguous_native_layout_node' end
                    roundtrip86[name]=value
                end
                info[#info + 1] = {key = key, layout = layout, node_tiers = nodes}
            end
        end
        if not same(combined, wanted.nodes) then return nil, "native_filter_selection_mismatch" end
        local decoded=Talent.normalize_selection45(profile,roundtrip86)
        if not decoded or not same(decoded,wanted.nodes) then return nil,'native_roundtrip_selection_mismatch86' end
        operations[#operations + 1] = {kind = "talents", info = info}
    end
    return operations
end
local function finish(reason, success)
    local tx = transaction
    last.transaction_id = tx and tx.id
    last.native_verified = success == true
    local pending=tx and detached[tx.character_id]
    local saved_hold=pending and pending.transaction_id==tx.id and pending.saved_record91~=nil
    if saved_hold and tx.sent==0 and pending.saved_record91.native_stage93=='INTENT'
        and pending.saved_record91.native_entry_count93==0 and API.persist_saved91(pending.saved_record91,true) then
        pending.saved_record91=nil;saved_hold=false
    end
    if tx then
        if saved_hold then
            pending.native_outcome91=success and 'TARGET_READBACK' or 'REQUALIFY_NATIVE_READBACK'
            pending.native_ack91=last.native_ack==true
            pending.lease67=nil
        elseif pending and pending.transaction_id==tx.id and not pending.native_persist_unknown93 then detached[tx.character_id]=nil end
        release_lease67(tx)
    end
    transaction = nil
    if context and context.set_busy then context.set_busy(false) end
    if saved_hold then
        last.saved_verified=false
        state(pending.saved_record91.native_stage93 and 'NATIVE_PRE_SAVE_RECOVERY93' or 'SAVED_PORT_PENDING91',reason)
    elseif pending and pending.native_persist_unknown93 then state('NATIVE_PRE_SAVE_RECOVERY93',reason)
    else state(success and 'COMPLETED' or 'RECOVERED',reason) end
end
local function operation_result(tx, operation)
    local expected = copy(tx.applied)
    if operation.kind == "talents" then expected.nodes = copy(tx.desired.nodes)
    elseif operation.kind == "equipment" then
        for slot, item in pairs(operation.items) do expected.gear[slot] = id(item) end
    else for slot in pairs(operation.slots) do expected.gear[slot] = nil end end
    return expected
end
-- A single existing durable row per character. Only scalar/native selections
-- and exact physical IDs are retained, never manager, Promise or item graphs.
function API.native_witness93(tx,phase,operation)
    local pending=detached[tx.character_id]
    if not pending or pending.transaction_id~=tx.id or not API.transaction_scope87(tx) then return false end
    local previous=pending.saved_record91
    if previous and not previous.native_stage93 then return false end
    local record=previous and copy(previous) or nil
    if not record then
        local target_gear=copy(tx.initial_saved.loadout or {})
        for _,change in ipairs(tx.changes) do target_gear[change.slot]=change.gear_id end
        if type(tx.save87._save_file_name)~='string' then return false end
        record={schema91=1,account87=tx.account87,save_account87=tx.saved87,env87=tx.env87,
            character_id=tx.character_id,managed_id=tx.managed_id,gear_ids=copy(tx.protected_gear),
            prior87={nodes=copy(tx.initial_saved.talents or {}),gear=copy(tx.initial_saved.loadout or {}),version=tx.initial_saved.talents_version},
            target87={nodes=copy(tx.desired.nodes),gear=target_gear,version=tx.version},
            prior_active91=tx.initial_active or false,target_active91=tx.managed_id,
            native_prior91=copy(tx.initial_profile),native_target91=copy(tx.desired),
            main91=tx.main_budget66,spec91=tx.spec_budget66,level91=tx.level66,mode91=tx.mode,
            talent_only91=tx.talent_only90,metadata91=tx.completed~=nil,metadata_stage91='PENDING',
            metadata_prior93=API.metadata_witness91(tx.initial_saved),save_file93=tx.save87._save_file_name,
            native_tx93=tx.id,native_entry_count93=0,native_prefix_ack94=0,archetype93=tx.archetype}
    end
    if phase=='INTENT' then
        if tx.index==1 then record.native_prefix_ack94=0
        elseif previous and previous.native_stage93=='ACK' and previous.native_index93==tx.index-1
            and (previous.native_prefix_ack94==tx.index-2 or tx.index==2 and previous.native_index93==1)
            and same(previous.native_stage_target93,tx.applied) then record.native_prefix_ack94=tx.index-1
        else record.native_prefix_ack94=nil end
        record.native_stage_prior93=copy(tx.applied)
        record.native_stage_target93=operation_result(tx,operation)
        record.native_index93=tx.index;record.native_kind93=operation.kind
        record.native_count93=#tx.operations
    elseif record.native_index93~=tx.index or record.native_kind93~=operation.kind then return false
    elseif phase=='ENTERED' then
        if record.native_stage93~='INTENT' then return false end
        record.native_entry_count93=record.native_entry_count93+1
    elseif phase=='ACK' and record.native_stage93~='ENTERED' then return false end
    record.native_stage93=phase
    record.native_dispatched91=tx.sent>0 or phase=='ACK'
    record.native_ack91=phase=='ACK'
    if not API.persist_saved91(previous or record,false,previous and record or nil) then
        pending.native_persist_unknown93=API.attempted94[tx.character_id]~=nil;return false
    end
    pending.native_persist_unknown93=nil
    pending.saved_record91=record;pending.native_stage93=phase
    for _,field in ipairs({'prior87','target87','prior_active91','target_active91','managed_id','native_prior91','native_target91','main91','spec91','level91','mode91','metadata_prior93'}) do
        pending[field]=copy(record[field])
    end
    return true
end
function API.transaction_scope87(tx)
    local account,saved,backend,save,auth=mod.cache_builder.account_scope85()
    return account~=nil and account==tx.account87 and saved==tx.saved87 and backend==tx.backend87
        and save==tx.save87 and auth==tx.auth87 and rawget(_G,'BACKEND_ENV')==tx.env87
end
local function dispatch_owner(tx)
    if not API.transaction_scope87(tx) then return nil end
    local player, profile = context.player(), context.profile()
    if not player or type(player.character_id) ~= "function" or type(player.profile) ~= "function"
        or not profile or tostring(profile.character_id) ~= tx.character_id or not profile.archetype
        or profile.archetype.name ~= tx.archetype then return nil end
    local ok, cid = pcall(player.character_id, player)
    local read, owned_profile = pcall(player.profile, player)
    if not ok or type(cid) ~= "string" or cid ~= tx.character_id or not read or not owned_profile
        or owned_profile.character_id ~= cid or not owned_profile.archetype
        or owned_profile.archetype.name ~= tx.archetype or not matches(profile, tx.applied)
        or not matches(owned_profile, tx.applied) then return nil end
    local version_ok, version = pcall(TalentLayoutParser.talents_version, profile)
    if API.layout_blocker66(profile) or profile.current_level~=tx.level66 or profile.talent_points~=tx.main_budget66
        or profile.expertise_points~=tx.spec_budget66 then return nil end
    if not version_ok or version ~= tx.version or ProfileUtils.get_active_profile_preset_id() ~= tx.initial_active then return nil end
    local preset = ProfileUtils.get_profile_preset(tx.managed_id)
    if not owned(preset, cid, tx.managed_id) or not same(preset.talents, tx.initial_saved.talents)
        or not same(preset.loadout, tx.initial_saved.loadout)
        or not same(API.metadata_witness91(preset),API.metadata_witness91(tx.initial_saved)) then return nil end
    if tx.talent_only90 then
        local saved90,live90=mod.penance_equipment_rules60.talent_pair90(profile,preset.loadout,profile.loadout_item_ids,context.inventory())
        if not saved90 or not live90 or not same(live90.gear,tx.initial_profile.gear)
            or not same(tx.desired.gear,tx.initial_profile.gear) or #tx.changes~=0 then return nil end
    end
    return player, cid
end
local function predispatch_failure(tx, reason)
    if tx.sent == 0 then
        finish(reason, false)
    else
        tx.manual_override = true
        state("RECOVERY_REQUIRED", reason)
    end
    return false, reason
end
local function dispatch()
    local tx = transaction
    local operation = tx.operations[tx.index]
    if not operation then tx.awaiting_readback = true; state("WAIT_NATIVE_READBACK", tx.restoring and "recovery" or "apply"); return true end
    local legal, reason = window()
    if not legal or API.mode() ~= tx.mode then return predispatch_failure(tx, reason or "mode_changed_before_dispatch") end
    local qualified, player, cid = pcall(dispatch_owner, tx)
    if not qualified or not player then return predispatch_failure(tx, "native_owner_changed_before_dispatch") end
    local service = Managers and Managers.data_service and Managers.data_service.talents
    if operation.kind == "talents" and (not service or type(service.set_talents_v2) ~= "function") then
        return predispatch_failure(tx, "native_talent_api_missing")
    end
    -- The intent and entry are independently persisted before the writer.
    if not API.native_witness93(tx,'INTENT',operation) then return predispatch_failure(tx,'native_intent_persist_unknown93') end
    if not API.native_witness93(tx,'ENTERED',operation) then return predispatch_failure(tx,'native_entry_persist_unknown93') end
    if detached[tx.character_id] then detached[tx.character_id].no_native_entry94=tx.index end
    if not API.load_saved91() then return predispatch_failure(tx,'native_entry_schema_unknown93') end
    local current,owner,current_cid=pcall(dispatch_owner,tx)
    local bi93=get_mod('BetterInventory')
    if not current or owner~=player or current_cid~=cid or not bi93 or not bi93.penance_lease_current67(tx.lease67) then
        return predispatch_failure(tx,'native_owner_changed_after_entry93')
    end
    local pending94=detached[tx.character_id]
    if pending94 then pending94.no_native_entry94=nil end
    local promise
    -- Mark the dispatch boundary before calling a native writer. A thrown
    -- call may already have queued a request; it must never be resent blindly.
    tx.sent_at, tx.waiting = context.now(), true
    tx.observed_write67=false
    tx.sent = tx.sent + 1
    last.native_ack=false
    local ok = pcall(function()
        if operation.kind == "equipment" then promise = Items.equip_slot_items(operation.items)
        elseif operation.kind == "unequip" then promise = Items.unequip_slots(operation.slots)
        else
            local main, specialization
            for _, info in ipairs(operation.info) do
                if info.key == "talent_layout_file_path" then main = info else specialization = info end
            end
            promise = service:set_talents_v2(player, cid, main, specialization)
        end
    end)
    if not ok or type(promise) ~= "table" or type(promise.next) ~= "function" then
        -- A thrown/native missing promise can follow a dispatch. No automatic
        -- retransmission or compensation until a readback establishes state.
        tx.unknown_ack = true; state("UNKNOWN", "native_promise_unavailable"); return false
    end
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    tx.observed_write67=false
    if bi and type(bi.penance_observe_write67)=="function" then
        local tracked,observed=pcall(bi.penance_observe_write67,tx.lease67,promise)
        tx.observed_write67=tracked and observed==true
    end
    state("WAIT_NATIVE_ACK", operation.kind)
    local token, index = tx.id, tx.index
    local function current_receipt()
        return transaction == tx and tx.id == token and tx.index == index and tx.settled_index ~= index
    end
    local function ambiguous()
        if not current_receipt() then return end
        tx.unknown_ack = true
        state("UNKNOWN", "native_promise_rejected_outcome_unqualified")
        -- No structured no-write receipt is guaranteed by this native service.
        -- Keep the exact pending stage; only a matching native readback may
        -- advance it. Do not retry or rollback on a generic promise failure.
    end
    local function settled(result)
        if not current_receipt() then return end
        if result == false then
            tx.settled_index, tx.waiting, tx.rejected = index, false, true
            state("NATIVE_REJECTED", operation.kind)
            return
        end
        if not API.native_witness93(tx,'ACK',operation) then
            tx.unknown_ack=true;state('UNKNOWN','native_ack_persist_unknown93');return
        end
        tx.settled_index = index; tx.waiting = false
        last.native_ack = true
        tx.previous_applied = copy(tx.applied)
        tx.applied = operation_result(tx, operation)
        tx.index = tx.index + 1
    end
    local bound = pcall(function()
        promise:next(settled, ambiguous)
        if type(promise.catch) == "function" then promise:catch(ambiguous) end
    end)
    if not bound then tx.unknown_ack = true; state("UNKNOWN", "native_promise_bind_failed") end
    return bound
end
function API.begin(profile, managed_id, preset, proposal, changes, version, completed)
    if transaction then return false, "transaction_pending" end
    if type(profile) ~= "table" or type(profile.character_id) ~= "string" or profile.character_id == ""
        or type(profile.archetype) ~= "table" or type(proposal) ~= "table"
        or proposal.character_id ~= profile.character_id or tostring(proposal.managed_id) ~= tostring(managed_id) then
        return false, "ownership_changed"
    end
    if profile and detached[tostring(profile.character_id)] then return false, "previous_native_outcome_unknown" end
    local account87,saved87,backend87,save87,auth87=mod.cache_builder.account_scope85()
    if not account87 or not mod.cache_builder.local_player85() or not API.load_saved91() then return false,'native_account_scope_unknown87' end
    if detached[tostring(profile.character_id)] then return false,'previous_native_outcome_unknown' end
    local mode = API.mode()
    if mode ~= "AUTO_SWITCH_MANAGED" and mode ~= "AUTO_ADAPT_ACTIVE" and mode~="AUTO_MAINTAIN" then return false, "auto_switch_not_enabled" end
    local legal, reason = window(); if not legal then state(reason, reason); return false, reason end
    if not owned(preset, profile.character_id, managed_id) then return false, "ownership_changed" end
    local ui = Managers and Managers.ui
    if ui and type(ui.get_client_loadout_waiting_state) == "function" then
        local read_ok, waiting = pcall(ui.get_client_loadout_waiting_state, ui)
        if not read_ok or waiting then return false, "native_loadout_operation_pending" end
    end
    local active = ProfileUtils.get_active_profile_preset_id()
    if mode=="AUTO_MAINTAIN" and tostring(active)~=tostring(managed_id) then return false,"managed_activation_not_authorized" end
    if tostring(active)==tostring(managed_id) and not API.active_edit_enabled() then return false,"active_adapt_not_enabled" end
    local version_ok, current_version = pcall(TalentLayoutParser.talents_version, profile)
    if not version_ok or current_version ~= version then return false, "native_talent_layout_version_changed" end
    local blocked=API.layout_blocker66(profile)
    if blocked then return false,blocked end
    local old_saved,saved_reason=saved_witness66(profile,preset,version)
    if not old_saved then return false,saved_reason end
    local snapshot, snapshot_reason = native_snapshot(profile)
    if not snapshot then return false, snapshot_reason or "native_profile_snapshot_unknown" end
    local live = context.profile()
    if not live or tostring(live.character_id) ~= tostring(profile.character_id)
        or not live.archetype or live.archetype.name ~= profile.archetype.name
        or not matches(live, snapshot) then return false, "native_profile_changed_before_dispatch" end
    local selected, selected_reason = validated_nodes(live, proposal.selected)
    if not selected then return false, selected_reason end
    local layout,spec=Talent.selection_layouts45(live)
    local proof=layout and Talent.verify_saved_selection(live,selected,layout,spec)
    if not proof or proof.point_budget~=proof.point_spent or proof.expertise_budget~=proof.expertise_spent
        or not spec and tonumber(live.expertise_points)~=0 then return false,'native_budget_or_allocation_changed66' end
    local ability_ok,ability_reason=Talent.managed_codec92(live,selected,layout,spec,TalentLayoutParser)
    if not ability_ok then return false,ability_reason end
    local desired = {nodes = selected, gear = {}}
    for _, slot in ipairs(SLOTS) do desired.gear[slot] = id((preset.loadout or {})[slot]) end
    for _, change in ipairs(changes) do desired.gear[change.slot] = id(change.gear_id) end
    local active_maintenance90=API.active_edit_enabled() and tostring(active)==tostring(managed_id)
    local talent_only90=active_maintenance90 and #changes==0
    if not talent_only90 then
        local rules=mod.penance_equipment_rules60
        local inventory=context.inventory()
        for _,slot in ipairs(SLOTS) do
            local locked,why=rules.slot_unlocked(live,slot)
            if not locked and why:match('^slot_locked_%d+$') then
                for _,change in ipairs(changes) do
                    if change.slot==slot then return false,'locked_equipment_change_deferred90' end
                end
                local a=rules.slot_state90(live,preset.loadout,inventory,slot)
                local b=rules.slot_state90(live,live.loadout_item_ids,inventory,slot)
                if not a or not b or not a:match('^LOCKED_') or not b:match('^LOCKED_') then
                    return false,'locked_slot_witness_unknown90'
                end
                desired.gear[slot]=snapshot.gear[slot]
            end
        end
        local ids={}
        for _,gear in pairs(desired.gear) do if ids[gear] then return false,'duplicate_desired_gear90' end;ids[gear]=true end
    end
    if proposal.initial_allocation86 and not talent_only90 then return false,'initial_equipment_changed87' end
    if talent_only90 then
        local rules=mod.penance_equipment_rules60
        local inventory
        if proposal.initial_allocation86 then
            inventory=context.initial_inventory96 and context.initial_inventory96(live,preset,proposal)
        else inventory=context.inventory() end
        local saved90,live90=rules.talent_pair90(live,preset.loadout,live.loadout_item_ids,inventory)
        if not saved90 or not live90 then
            -- Re-observe only a known unchanged physical ID map with a
            -- missing inventory representation. A real conflicting item,
            -- illegal slot, or changed physical equipment still retires.
            local w=proposal.initial_witness87
            if w and same(w.live90,snapshot.gear) and type(preset.loadout)=='table'
                and type(inventory)=='table' then
                local pending95=false
                local exact95=true
                for _,slot in ipairs(SLOTS) do
                    if preset.loadout[slot]~=w.gear[slot] or live.loadout_item_ids[slot]~=w.live90[slot] then exact95=false;break end
                    local a=rules.slot_state90(live,preset.loadout,inventory,slot)
                    local b=rules.slot_state90(live,live.loadout_item_ids,inventory,slot)
                    if not a or not b or a=='CONFLICTING_REFERENCE' or b=='CONFLICTING_REFERENCE'
                        or a=='ILLEGAL_REFERENCE' or b=='ILLEGAL_REFERENCE' then exact95=false;break end
                    pending95=pending95 or a=='UNKNOWN_REFERENCE' or b=='UNKNOWN_REFERENCE'
                end
                if exact95 and pending95 then return false,'talent_equipment_read_pending95' end
            end
            return false,'talent_equipment_witness_changed90'
        end
        if not same(live90.gear,snapshot.gear) then return false,'talent_equipment_witness_changed90' end
        if proposal.initial_allocation86 then
            local w=proposal.initial_witness87
            if not w or not same(w.gear,saved90.gear) or not rules.slot_states_equivalent95(w.slot_states90,saved90.states)
                or not same(w.live90,live90.gear) or not rules.slot_states_equivalent95(w.live_states90,live90.states) then
                return false,'initial_equipment_changed87'
            end
        end
        -- Copy the actual live slot IDs, not the saved preset's slot IDs.
        -- No equip/unequip or cosmetic op is admitted by this transaction.
        desired.gear=copy(snapshot.gear)
    end
    local operations, native_reason = native_operations(profile, desired, snapshot)
    if talent_only90 and operations then
        for _,op in ipairs(operations) do if op.kind~='talents' then return false,'talent_only_equipment_mutation90' end end
    end
    if not operations then state("BUILD_REJECTED", native_reason); return false, native_reason end
    local saved_copy = copy(preset)
    local proposal_copy = {selected = copy(desired.nodes)}
    local started = context.now()
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    if not bi or type(bi.penance_acquire67)~="function" then return false,"account_operation_port_unknown67" end
    local acquired,lease=pcall(bi.penance_acquire67)
    if not acquired or not lease then return false,"other_loadout_operation" end
    serial = serial + 1
    transaction = {id = serial, character_id = tostring(profile.character_id), archetype = profile.archetype.name,
        managed_id = managed_id, initial_active = active, initial_saved = saved_copy,
        level66=profile.current_level,main_budget66=profile.talent_points,spec_budget66=profile.expertise_points,
        initial_profile = copy(snapshot), desired = desired, applied = copy(snapshot), proposal = proposal_copy,
        changes = copy(changes), version = version, completed = completed, operations = operations, index = 1,
        account87=account87,saved87=saved87,backend87=backend87,save87=save87,auth87=auth87,
        env87=rawget(_G,'BACKEND_ENV'),
        sent = 0, started = started, last_t = started, next_read = 0, mode = mode,lease67=lease,
        talent_only90=talent_only90}
    local gear = {}
    include_gear(gear, snapshot.gear); include_gear(gear, desired.gear); include_gear(gear, preset.loadout)
    transaction.protected_gear = gear
    detached[transaction.character_id] = {gear_ids = copy(gear), desired = copy(desired),
        reason = "NATIVE_TRANSACTION_PENDING", transaction_id = serial,lease67=lease,
        account87=account87,save_account87=saved87,env87=rawget(_G,'BACKEND_ENV')}
    last.native_verified, last.saved_verified, last.native_ack, last.readback_source = false, false, false, nil
    last.missing_ack_observed = false
    if context.set_busy then context.set_busy(true) end
    state("APPLY_MANAGED_CHANGES", "validated_native_window")
    local dispatched, dispatch_reason = dispatch()
    if not dispatched and not transaction then return false, dispatch_reason end
    -- A possibly dispatched operation stays under this transaction's owner.
    return true
end
-- Only called by the existing application boundary, not the global update.
-- An exception with no send is retired; after a possible send keep protection
-- and require exact readback rather than re-running the proposal.
function API.application_error45()
    local tx = transaction
    if not tx then return false end
    local pending=detached[tx.character_id]
    if pending and pending.transaction_id==tx.id and pending.saved_record91 then
        finish('saved_application_exception_requires_readback91',false);return true
    end
    if tx.sent == 0 then finish("application_exception_before_dispatch", false); return false end
    tx.unknown_ack = true
    if not tx.waiting and not tx.awaiting_readback then tx.manual_override = true end
    state("RECOVERY_REQUIRED", "application_exception_after_possible_dispatch")
    return true
end
local function recover(tx, profile)
    local pending=detached[tx.character_id]
    if pending and pending.transaction_id==tx.id and pending.saved_record91 then
        -- No native compensation is authorized by a failed savedata callback.
        -- The original exact active and saved witnesses are read independently.
        finish('saved_outcome_requires_independent_readback91',false);return
    end
    if tx.restoring then state("RECOVERY_REQUIRED", "recovery_native_rejected"); return end
    if same(tx.applied, tx.initial_profile) and matches(profile, tx.initial_profile) then
        finish("original_native_build_retained", false); return
    end
    if not matches(profile, tx.applied) then state("RECOVERY_WAIT_READBACK", "known_ack_not_yet_synchronized"); return end
    local operations, reason = native_operations(profile, tx.initial_profile, tx.applied)
    if not operations then state("RECOVERY_REQUIRED", reason); return end
    if tx.talent_only90 then
        if not same(tx.initial_profile.gear,tx.applied.gear) then state('RECOVERY_REQUIRED','talent_recovery_equipment_changed91');return end
        for _,op in ipairs(operations) do if op.kind~='talents' then state('RECOVERY_REQUIRED','talent_recovery_equipment_mutation91');return end end
    end
    tx.restoring, tx.rejected, tx.waiting, tx.awaiting_readback = true, false, false, false
    tx.operations, tx.index, tx.settled_index = operations, 1, nil
    tx.desired, tx.applied = copy(tx.initial_profile), copy(tx.applied)
    detached[tx.character_id].desired = copy(tx.desired)
    state("ROLLBACK_NATIVE_BUILD", "known_rejection_after_partial_apply")
    dispatch()
end
API.exact_metadata93=same
function API.metadata_witness91(preset)
    local out={}
    for _,field in ipairs({'penance_advisor_version','penance_advisor_last_signature',
        'penance_advisor_manual_weapons','penance_advisor_manual_curios','penance_advisor_auto_weapons',
        'penance_advisor_auto_curios','penance_advisor_weapon_plan_initialized'}) do
        out[field]=copy(preset[field])
    end
    return out
end
function API.native_port93(key,pending,record,profile,live,active,target,prior,save)
    if record.save_file93~=save._save_file_name or detached[key]~=pending or transaction
        or not profile.archetype or profile.archetype.name~=record.archetype93 then return end
    local native_target=matches(profile,record.native_target91)
    local native_prior=matches(profile,record.native_prior91)
    if record.native_stage93=='INTENT' and record.native_entry_count93==0 and prior and native_prior
        and active==record.prior_active91 and same(API.metadata_witness91(live),record.metadata_prior93) then
        if API.persist_saved91(record,true) then
            release_lease67(pending);detached[key]=nil
            if context.reobserve91 then pcall(context.reobserve91,profile,live,record) end
            state('RECOVERY_REQUALIFY91','exact_native_intent_no_entry93')
        end
        return
    end
    -- A matching prior after possible writer entry is never proof of no write.
    local version_ok,version=pcall(TalentLayoutParser.talents_version,profile)
    if not version_ok or version~=record.target87.version then return end
    local budget_current=profile.current_level==record.level91 and profile.talent_points==record.main91
        and profile.expertise_points==record.spec91
    local increased=type(profile.talent_points)=='number' and type(record.main91)=='number'
        and type(profile.expertise_points)=='number' and type(record.spec91)=='number'
        and profile.talent_points>=record.main91 and profile.expertise_points>=record.spec91
    local prefix=record.native_prefix_ack94==record.native_index93-1 or record.native_index93==1
    local entered_exact=record.native_stage93=='ACK' and prefix
        and matches(profile,record.native_stage_target93)
    local not_entered=(record.native_stage93=='INTENT' and record.native_entry_count93==record.native_index93-1
        or pending.no_native_entry94==record.native_index93 and record.native_stage93=='ENTERED')
        and prefix and matches(profile,record.native_stage_prior93)
    -- An acknowledged completed prefix (or a proved not-entered successor)
    -- can be retired at its actual native state. Replan from the current
    -- budget and gear; never replay the historical operation or compensate it.
    if prior and active==record.prior_active91 and increased
        and same(API.metadata_witness91(live),record.metadata_prior93)
        and (not_entered or entered_exact and (record.native_index93<record.native_count93
            or not budget_current or API.mode()~=record.mode91 or not record.talent_only91)) then
        local legal=validated_nodes(profile,profile.selected_nodes)
        if legal and API.persist_saved91(record,true) then
            release_lease67(pending);detached[key]=nil
            API.completions91[pending]=nil;API.terminals91[pending]=nil
            if context.reobserve91 then pcall(context.reobserve91,profile,live,record) end
            state('RECOVERY_REQUALIFY91','exact_historical_native_prefix94')
        end
        return
    end
    if not native_target or record.native_entry_count93<1 or record.native_index93~=record.native_count93
        or record.native_stage93=='INTENT' or not same(record.native_stage_target93,record.native_target91) then
        state('NATIVE_PRE_SAVE_RECOVERY93','native_outcome_unknown_no_replay93');return
    end
    if not same(API.metadata_witness91(live),record.metadata_prior93) then
        state('NATIVE_PRE_SAVE_RECOVERY93','native_recovery_metadata_changed93');return
    end
    if target and active==record.target_active91 then
        -- Both native selection and independent persisted saved target have
        -- settled. Move the same journal row to the existing saved terminal
        -- port; metadata and final removal still need their own evidence.
        local successor=copy(record)
        successor.native_stage93=nil;successor.native_readback93=true
        successor.native_dispatched91=true;successor.native_ack91=record.native_stage93=='ACK'
        successor.native_ack_unknown91=record.native_stage93~='ACK'
        successor.saved_write_planned91=false;successor.metadata_base93=copy(record.metadata_prior93)
        if API.persist_saved91(record,false,successor) then
            pending.saved_record91=successor;pending.native_stage93=nil;pending.saved_only87=true
            pending.native_outcome91='TARGET_READBACK'
            release_lease67(pending)
            state('SAVED_PORT_PENDING91','exact_native_and_saved_successor97')
        end
        return
    end
    -- Only the audited active talent-only path may finish its not-yet-entered
    -- local save. Equipment or selector recovery remains evidence-only.
    if not prior or not record.talent_only91 or active~=record.managed_id or active~=record.prior_active91
        or not same(record.native_prior91.gear,record.native_target91.gear)
        or not same(record.prior87.gear,record.target87.gear) or API.mode()~=record.mode91
        or profile.talent_points~=record.main91 or profile.expertise_points~=record.spec91 or profile.current_level~=record.level91
        then return end
    release_lease67(pending)
    if not window() then return end
    local bi=get_mod('BetterInventory')
    if not bi or type(bi.penance_acquire67)~='function' then return end
    local ok,lease=pcall(bi.penance_acquire67)
    if not ok or not lease then return end
    local a,d,b,m,g=mod.cache_builder.account_scope85()
    if a~=record.account87 or d~=record.save_account87 or m~=save or rawget(_G,'BACKEND_ENV')~=record.env87
        or not bi.penance_lease_current67(lease) or context.profile()~=profile
        or ProfileUtils.get_profile_preset(record.managed_id)~=live or (ProfileUtils.get_active_profile_preset_id() or false)~=active
        or live.talents_version~=record.prior87.version or not same(live.talents or {},record.prior87.nodes)
        or not same(live.loadout or {},record.prior87.gear) or not matches(profile,record.native_target91)
        or not same(API.metadata_witness91(live),record.metadata_prior93) then bi.penance_release67(lease);return end
    serial=serial+1
    transaction={id=serial,character_id=key,managed_id=record.managed_id,archetype=record.archetype93,
        initial_profile=copy(record.native_prior91),desired=copy(record.native_target91),initial_saved=copy(live),
        account87=a,saved87=d,backend87=b,save87=m,auth87=g,env87=record.env87,lease67=lease,
        sent=record.native_entry_count93,talent_only90=true,changes={},unknown_ack=not record.native_ack91,requalify93=true}
    pending.transaction_id=serial;pending.lease67=lease
    last.native_ack=record.native_ack91==true
    local called,accepted=pcall(API.save_verified,profile,record.managed_id,live,record.target87.nodes,{},record.target87.version)
    finish(called and accepted==true and 'native_target_saved_successor93' or 'native_target_saved_recovery_pending93',called and accepted==true)
end
function API.saved_disk_read89(key,pending,save)
    local t=context.now()
    local old=API.saved_read89
    if old then
        if old.key==key and old.pending==pending and old.save==save and t<old.deadline then return end
        API.saved_read89=nil
        if old.token and Managers and Managers.token==old.manager then pcall(old.util.abort,old.token) end
    end
    if t<(API.saved_retry89 or -100000) then return end
    API.saved_retry89=t+5
    local read,util=pcall(require,'scripts/managers/save/utilities/save')
    if not read or type(util.auto_load)~='function' or type(util.abort)~='function' or type(save._save_file_name)~='string' then return end
    local account,saved,backend,manager,auth=mod.cache_builder.account_scope85()
    if manager~=save or account~=pending.account87 or saved~=pending.save_account87 then return end
    local token_manager=Managers and Managers.token
    if not token_manager or token_manager.__deleted or type(token_manager.register_token)~='function' then return end
    local work={key=key,pending=pending,save=save,manager=token_manager,util=util,deadline=t+12}
    API.saved_read89=work
    local function current()
        if API.saved_read89~=work or detached[key]~=pending or context.now()>=work.deadline then return false end
        local a,d,b,m,g=mod.cache_builder.account_scope85()
        local p=context.profile()
        return a==account and d==saved and b==backend and m==save and g==auth and rawget(_G,'BACKEND_ENV')==pending.env87
            and p and tostring(p.character_id)==key and save:state()=='idle' and save._queued_save==false
            and Managers.token==work.manager
    end
    local function observe(preset,witness)
        return owned(preset,key,pending.managed_id) and type(witness)=='table' and preset.talents_version==witness.version
            and same(preset.talents or {},witness.nodes) and same(preset.loadout or {},witness.gear)
    end
    local called,token=pcall(util.auto_load,save._save_file_name,function(info)
        if not current() then if API.saved_read89==work then API.saved_read89=nil end;return end
        API.saved_read89=nil
        if type(info)~='table' or info.done~=true or info.error or type(info.data)~='table' then return end
        local raw=info.data.data or info.data
        local row=type(raw)=='table' and type(raw.account_data)=='table' and raw.account_data[saved]
        local character=type(row)=='table' and type(row.character_data)=='table' and row.character_data[key]
        local presets=type(character)=='table' and character.profile_presets
        local actual
        for _,preset in ipairs(type(presets)=='table' and presets or {}) do
            if type(preset)=='table' and preset.id==pending.managed_id then if actual then return end;actual=preset end
        end
        local local_ok,live=pcall(ProfileUtils.get_profile_preset,pending.managed_id)
        if not local_ok then return end
        local target=observe(actual,pending.target87) and observe(live,pending.target87)
        local prior=observe(actual,pending.prior87) and observe(live,pending.prior87)
        if not target and not prior then return end
        local record=pending.saved_record91
        if record then
            local profile=context.profile()
            local active=ProfileUtils.get_active_profile_preset_id() or false
            local disk_active=character.active_profile_preset_id or false
            if active~=disk_active or (active~=record.prior_active91 and active~=record.target_active91) then return end
            if record.native_stage93 then
                if not same(API.metadata_witness91(actual),record.metadata_prior93) then return end
                API.native_port93(key,pending,record,profile,live,active,target,prior,save);return
            end
            target=target and active==record.target_active91
            prior=prior and active==record.prior_active91
            -- Active selection can have settled independently of saved talent
            -- data; retain mixed/unknown persisted state, never rewrite it.
            if not target and not prior then return end
            local native_target=not record.native_target91 or matches(profile,record.native_target91)
            local native_prior=record.native_prior91 and matches(profile,record.native_prior91)
            if not native_target and not native_prior then return end
            if record.native_readback93 and not native_target then return end
            pending.native_outcome91=record.native_target91 and (native_target and 'TARGET_READBACK' or 'PRIOR_READBACK') or 'NOT_REQUIRED'
            if native_target and (not record.native_target91 or record.native_ack91 or record.native_readback93) then release_lease67(pending) end
            pending.saved_port91=target and 'TARGET' or 'PRIOR'
            last.native_verified=record.native_target91~=nil and native_target==true
            last.saved_verified=target==true
            last.native_ack=record.native_ack91==true or pending.native_ack91==true
            last.readback_source='native_save_port_readback91'
            local budget_current=profile.current_level==record.level91 and profile.talent_points==record.main91
                and profile.expertise_points==record.spec91
            local version_ok,version=pcall(TalentLayoutParser.talents_version,profile)
            if record.native_target91 and (not version_ok or version~=record.target87.version) then last.native_verified=false;return end
            local policy_ok92,policy_status92=true,'NOT_APPLICABLE92'
            local requalify92=false
            if target and native_target and budget_current and record.mode91~='MANUAL'
                and profile.archetype and profile.archetype.name=='dauntless' then
                local layout,spec=Talent.selection_layouts45(profile)
                local ok,why=Talent.managed_ability92(profile,actual.talents,layout,spec)
                policy_ok92,policy_status92=ok,why
                if not ok then
                    -- Exact old legal prior/target is reconciliation evidence,
                    -- not a new successful mandatory managed build.
                    if why~='DAUNTLESS_F_MISSING92' and why~='DAUNTLESS_G_MISSING92' and why~='DAUNTLESS_BOTH_MISSING92' then
                        state('SAVED_RECOVERY_REQUIRED91',why);return
                    end
                    requalify92=true
                elseif active==record.managed_id then
                    ok,why=Talent.managed_ability92(profile,profile.selected_nodes,layout,spec,true)
                    if not ok or not Talent.selection_equal45(profile,actual.talents,profile.selected_nodes) then
                        state('WAIT_NATIVE_READBACK',why or 'DAUNTLESS_ACTIVE_SAVED_MISMATCH92');return
                    end
                end
            end
            if record.metadata_stage91=='ENTERED' then
                if not record.metadata_prior93 or not record.metadata_target91 or not target or not native_target
                    or not same(API.metadata_witness91(actual),record.metadata_target91)
                    or not same(API.metadata_witness91(live),record.metadata_target91) then
                    state('METADATA_RECOVERY_REQUIRED91','metadata_entry_outcome_unknown_no_replay');return
                end
                -- Exact already-written target, corroborated by the independent
                -- native save port. No callback or mutation replay after restart.
                pending.metadata_requalify91=API.terminals91[pending]==nil
            elseif record.metadata_stage91=='WRITTEN' then
                if not target or not native_target or not same(API.metadata_witness91(actual),record.metadata_target91)
                    or not same(API.metadata_witness91(live),record.metadata_target91) then
                    state('METADATA_RECOVERY_REQUIRED91','metadata_port_readback_unconfirmed');return
                end
            elseif target and native_target and record.metadata91 and not requalify92 then
                local completed=API.completions91[pending]
                if type(completed)~='function' or not budget_current or API.mode()~=record.mode91 then
                    -- Exact data are reconciled, but a lost/stale plan callback
                    -- cannot attest metadata. Reobserve through the existing planner.
                    if not context.reobserve91 then return end
                    local checked,accepted=pcall(context.reobserve91,profile,live,record)
                    if not checked or accepted~=true then return end
                    pending.metadata_requalify91=true;API.completions91[pending]=nil
                else
                    if not context.enabled() or not context.hub() or context.ui_open() then return end
                    local bi=get_mod('BetterInventory')
                    if not bi or type(bi.penance_acquire67)~='function' then return end
                    local acquired,lease=pcall(bi.penance_acquire67)
                    if not acquired or not lease then return end
                    local checked,accepted=pcall(function()
                        local a,d,b,m,g=mod.cache_builder.account_scope85()
                        local p=context.profile()
                        if a~=account or d~=saved or b~=backend or m~=save or g~=auth or rawget(_G,'BACKEND_ENV')~=record.env87
                            or not p or tostring(p.character_id)~=key or detached[key]~=pending
                            or not bi.penance_lease_current67(lease) or (ProfileUtils.get_active_profile_preset_id() or false)~=active
                            or ProfileUtils.get_profile_preset(pending.managed_id)~=live or not observe(live,pending.target87)
                            or record.native_target91 and not matches(p,record.native_target91) then return false end
                        if record.mode91~='MANUAL' and p.archetype and p.archetype.name=='dauntless' then
                            local layout,spec=Talent.selection_layouts45(p)
                            if p.talent_points~=record.main91 or p.expertise_points~=record.spec91
                                or not Talent.managed_ability92(p,live.talents,layout,spec)
                                or active==record.managed_id and (not Talent.managed_ability92(p,p.selected_nodes,layout,spec,true)
                                    or not Talent.selection_equal45(p,live.talents,p.selected_nodes)) then return false end
                        end
                        local prior93=API.metadata_witness91(live)
                        if not same(prior93,API.metadata_witness91(actual)) or record.metadata_base93 and not same(prior93,record.metadata_base93) then return false end
                        local accepted91,terminal,expected93=completed(p,live)
                        if accepted91~=true or type(expected93)~='table' or not same(prior93,API.metadata_witness91(live)) then return false end
                        local entered=copy(record);entered.metadata_stage91='ENTERED'
                        entered.metadata_prior93=copy(prior93);entered.metadata_target91=copy(expected93)
                        if not API.persist_saved91(record,false,entered) then return false end
                        pending.saved_record91=entered
                        local aa,dd,bb,mm,gg=mod.cache_builder.account_scope85()
                        if aa~=account or dd~=saved or bb~=backend or mm~=save or gg~=auth or rawget(_G,'BACKEND_ENV')~=record.env87
                            or context.profile()~=p or API.mode()~=record.mode91 or p.current_level~=record.level91
                            or p.talent_points~=record.main91 or p.expertise_points~=record.spec91
                            or (ProfileUtils.get_active_profile_preset_id() or false)~=active or detached[key]~=pending
                            or record.native_target91 and not matches(p,record.native_target91)
                            or not bi.penance_lease_current67(lease) or ProfileUtils.get_profile_preset(pending.managed_id)~=live
                            or not observe(live,pending.target87) or not same(prior93,API.metadata_witness91(live))
                            or not context.write_metadata93 or not context.write_metadata93(live,prior93,expected93)
                            or not same(expected93,API.metadata_witness91(live)) then return false end
                        API.terminals91[pending]=terminal
                        local written=copy(entered);written.metadata_stage91='WRITTEN'
                        if not API.persist_saved91(entered,false,written) then return false end
                        pending.saved_record91=written;API.completions91[pending]=nil
                        API.terminals91[pending]=terminal
                        return true
                    end)
                    bi.penance_release67(lease)
                    if not checked or accepted~=true then
                        state('METADATA_RECOVERY_REQUIRED91','metadata_callback_or_persistence_unqualified');return
                    end
                    state('METADATA_PORT_PENDING91','local_metadata_observed_not_persisted');return
                end
            end
            if detached[key]~=pending or not API.persist_saved91(record,true) then
                state('SAVED_RECOVERY_REQUIRED91','terminal_witness_removal_unconfirmed');return
            end
            detached[key]=nil
            API.completions91[pending]=nil
            local terminal=API.terminals91[pending];API.terminals91[pending]=nil
            if target and native_target and budget_current and API.mode()==record.mode91 and not pending.metadata_requalify91 and policy_ok92 and not requalify92 then
                last.managed_ability_status92=policy_status92
                if type(terminal)=='function' then
                    local ok=pcall(terminal)
                    if not ok then
                        if context.reobserve91 then pcall(context.reobserve91,profile,live,record) end
                        state('RECOVERY_REQUALIFY91','terminal_metadata_presentation_failed_no_replay');return
                    end
                elseif record.metadata91 and context.reobserve91 then
                    pcall(context.reobserve91,profile,live,record)
                end
                state(record.native_target91 and 'COMPLETED' or 'SAVED_ONLY_PERSISTED_READBACK91','exact_independent_terminal_readback')
            else
                if context.reobserve91 then pcall(context.reobserve91,profile,live,record) end
                last.managed_ability_status92=requalify92 and policy_status92 or nil
                state('RECOVERY_REQUALIFY91',requalify92 and 'DAUNTLESS_MANAGED_REPAIR_REQUIRED92' or 'exact_prior_or_metadata_requalification_no_replay')
            end
            return
        end
        detached[key]=nil
        last.saved_verified=target==true;last.native_verified=false;last.native_ack=false
        last.readback_source='native_save_port_readback89'
        -- Old detached records prove saved persistence only. An older legal
        -- selection remains recoverable even when it lacks a required ability.
        if target and API.mode()~='MANUAL' and profile.archetype and profile.archetype.name=='dauntless' then
            local qualified,why=Talent.managed_ability92(profile,actual.talents)
            last.managed_ability_status92=why
            if not qualified then
                if context.reobserve91 then pcall(context.reobserve91,profile,live,pending) end
                state('RECOVERY_REQUALIFY91','DAUNTLESS_LEGACY_SAVED_REPAIR_REQUIRED92');return
            end
        end
        state(target and 'SAVED_ONLY_PERSISTED_READBACK89' or 'SAVED_ONLY_PERSISTED_RESTORATION89','exact_native_save_no_rewrite89')
    end,save._use_cloud)
    if not called or not token then if API.saved_read89==work then API.saved_read89=nil end
    elseif API.saved_read89==work then work.token=token end
end
function API.update()
    local tx = transaction
    if not context then return end
    local loaded91=true
    if not tx and next(detached)==nil then
        local t=context.now()
        if t<(API.saved_poll91 or -100000)-1 then API.saved_poll91=nil end
        if t>=(API.saved_poll91 or -100000) then
            API.saved_poll91=t+1;loaded91=API.load_saved91()
        end
    else loaded91=API.load_saved91() end
    local read89=API.saved_read89
    if read89 and (context.now()>=read89.deadline or context.now()<read89.deadline-12
        or detached[read89.key]~=read89.pending or not Managers or Managers.save~=read89.save
        or not context.profile() or tostring(context.profile().character_id)~=read89.key) then
        API.saved_read89=nil
        if read89.token and Managers and Managers.token==read89.manager then pcall(read89.util.abort,read89.token) end
    end
    if not tx then
        if not loaded91 or next(detached) == nil then return end
        local t = context.now()
        if t < next_detached_read - READBACK_INTERVAL then next_detached_read = t end
        if t < next_detached_read then return end
        next_detached_read = t + READBACK_INTERVAL
        local profile = context.profile()
        local key = profile and tostring(profile.character_id)
        local pending = key and detached[key]
        -- A timeout never expires protection. Only exact native readback can
        -- reconcile an abandoned context, with no retry or backend write.
        if pending and pending.removed94 then
            local account,saved=mod.cache_builder.account_scope85()
            local r=pending.removed94
            if account~=pending.account87 or saved~=pending.save_account87 or rawget(_G,'BACKEND_ENV')~=pending.env87
                or not mod.cache_builder.local_player85() then return end
            local ok,preset=pcall(ProfileUtils.get_profile_preset,r.managed_id)
            if not ok or not owned(preset,key,r.managed_id) then return end
            release_lease67(pending);detached[key]=nil
            API.completions91[pending]=nil;API.terminals91[pending]=nil
            if context.reobserve91 then pcall(context.reobserve91,profile,preset,r) end
            state('RECOVERY_REQUALIFY91','exact_journal_removal_reconciled94');return
        end
        if pending and (pending.saved_only87 or pending.saved_record91 and pending.saved_record91.native_stage93) then
            local account,saved,_,save=mod.cache_builder.account_scope85()
            if not account or account~=pending.account87 or saved~=pending.save_account87
                or rawget(_G,'BACKEND_ENV')~=pending.env87 or not save or type(save.state)~='function' or save:state()~='idle' or save._queued_save~=false
                or not mod.cache_builder.local_player85() then return end
            local ok,preset=pcall(ProfileUtils.get_profile_preset,pending.managed_id)
            if not ok or not owned(preset,key,pending.managed_id) then return end
            local function observed(witness)
                return type(witness)=='table' and preset.talents_version==witness.version
                    and same(preset.talents or {},witness.nodes) and same(preset.loadout or {},witness.gear)
            end
            local target,prior=observed(pending.target87),observed(pending.prior87)
            if not target and not prior then return end
            if detached[key]~=pending then return end
            API.saved_disk_read89(key,pending,save)
            return
        end
        local account,saved=mod.cache_builder.account_scope85()
        if pending and not pending.native_persist_unknown93 and not pending.saved_record91 and pending.desired and pending.account87 and account==pending.account87
            and saved==pending.save_account87 and rawget(_G,'BACKEND_ENV')==pending.env87
            and matches(profile,pending.desired) then
            release_lease67(pending)
            detached[key] = nil
            state("DETACHED_NATIVE_READBACK_VERIFIED", "reservation_reconciled_without_write")
        end
        return
    end
    if not loaded91 then state('RECOVERY_REQUIRED','durable_recovery_scope_unknown93');return end
    local t = context.now()
    if t < tx.last_t then tx.clock_reset = true; tx.next_read = t; state("RECOVERY_REQUIRED", "clock_reset") end
    tx.last_t = t
    if t < tx.next_read then return end
    tx.next_read = t + READBACK_INTERVAL
    local profile = context.profile()
    if not API.transaction_scope87(tx) or not profile or tostring(profile.character_id) ~= tx.character_id or not profile.archetype
        or profile.archetype.name ~= tx.archetype then
        last.transaction_id, last.native_verified = tx.id, false
        -- The detached ledger already holds the original protected IDs.
        -- A zero-dispatch plan has no uncertain native mutation to recover.
        if tx.sent==0 then
            local pending=detached[tx.character_id]
            if pending and pending.transaction_id==tx.id and not pending.saved_record91 and not pending.native_persist_unknown93 then detached[tx.character_id]=nil end
            release_lease67(tx)
        elseif not tx.waiting or tx.observed_write67 then
            -- The original promise remains under the persistent account
            -- fence after context loss; detached gear references stay reserved.
            release_lease67(tx)
            if detached[tx.character_id] then detached[tx.character_id].lease67=nil end
        end
        transaction = nil
        context.set_busy(false)
        state("UNKNOWN", "character_context_changed_no_further_writes")
        return
    end
    local pending91=detached[tx.character_id]
    -- An ACK callback can have persisted its exact successor despite a
    -- failed final readback. Resume the local state machine only from that
    -- acknowledged row, never from an ENTERED row or a generic failure.
    if tx.waiting and pending91 and pending91.transaction_id==tx.id then
        local w=pending91.saved_record91
        local op=tx.operations[tx.index]
        if w and op and w.native_tx93==tx.id and w.native_stage93=='ACK'
            and w.native_index93==tx.index and w.native_kind93==op.kind
            and same(w.native_stage_prior93,tx.applied) and same(w.native_stage_target93,operation_result(tx,op)) then
            tx.settled_index,tx.waiting=tx.index,false
            last.native_ack=true;tx.previous_applied=copy(tx.applied);tx.applied=copy(w.native_stage_target93)
            tx.index=tx.index+1;tx.awaiting_readback=tx.index>#tx.operations
        end
    end
    if pending91 and pending91.transaction_id==tx.id and pending91.saved_record91 and not pending91.saved_record91.native_stage93 then
        if not tx.waiting then finish('saved_operation_already_entered_no_replay91',false) end
        return
    end
    -- ProfileUtils may save the exact intended talent selection independently
    -- after the vocation request entered. Do not treat this known successor as
    -- a foreign edit. The existing independent disk port must still prove it.
    if pending91 and pending91.transaction_id==tx.id and pending91.saved_record91 then
        local record=pending91.saved_record91
        local live=ProfileUtils.get_profile_preset(tx.managed_id)
        if record.native_tx93==tx.id and record.native_stage93~='INTENT'
            and record.native_stage93 and record.native_index93==record.native_count93
            and record.native_entry_count93>=1 and same(record.native_stage_target93,record.native_target91)
            and matches(profile,record.native_target91) and owned(live,tx.character_id,tx.managed_id)
            and live.talents_version==record.target87.version and same(live.talents or {},record.target87.nodes)
            and same(live.loadout or {},record.target87.gear) and same(API.metadata_witness91(live),record.metadata_prior93)
            and ProfileUtils.get_active_profile_preset_id()==record.target_active91
            and (not tx.waiting or t-tx.sent_at>=ACK_TIMEOUT) then
            finish('exact_native_local_successor_disk_requalification97',true)
            return
        end
    end
    if tx.manual_override then
        if pending91 and pending91.saved_record91 and not tx.waiting then finish('manual_override_detached94',false)
        else state('RECOVERY_REQUIRED','manual_override_retained') end
        return
    end
    local blocked=API.layout_blocker66(profile)
    if blocked then state("RECOVERY_REQUIRED",blocked);return end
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
    if API.mode()~=tx.mode or tx.clock_reset then
        if pending91 and pending91.saved_record91 and not tx.waiting then finish('mode_or_clock_requalification94',false)
        else state('RECOVERY_REQUIRED','mode_or_clock_changed') end
        return
    end
    if profile.current_level~=tx.level66 or profile.talent_points~=tx.main_budget66 or profile.expertise_points~=tx.spec_budget66 then
        if tx.sent==0 then finish('native_budget_changed_before_dispatch89',false)
        elseif not tx.waiting and matches(profile,tx.applied) and window() then
            -- Already observed native state is retained; the current budget
            -- belongs to a fresh proposal, not compensation with old points.
            finish('native_budget_changed_after_settled_stage89',false)
        else state('RECOVERY_REQUIRED','native_budget_changed_pending_native_stage89') end
        return
    end
    if tx.rejected then
        local legal,reason=window();if not legal then state("RECOVERY_REQUIRED",reason);return end
        recover(tx,profile);return
    end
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
    local legal,reason=window()
    if not legal then state("WAIT_NATIVE_READBACK",reason);return end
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
    local main90,spec90=Talent.selection_layouts45(profile)
    local proof90=main90 and Talent.verify_saved_selection(profile,profile.selected_nodes,main90,spec90)
    if not proof90 or proof90.point_spent~=proof90.point_budget or proof90.expertise_spent~=proof90.expertise_budget then
        state('RECOVERY_REQUIRED','native_full_budget_readback_missing90');return
    end
    local ability_ok,ability_reason=Talent.managed_ability92(profile,profile.selected_nodes,main90,spec90,true)
    if not ability_ok then state('WAIT_NATIVE_READBACK',ability_reason);return end
    if tx.talent_only90 and (not same(tx.initial_profile.gear,tx.desired.gear) or #tx.changes~=0) then
        state('RECOVERY_REQUIRED','talent_only_equipment_invariance90');return
    end
    local saved_ok, saved_reason = API.save_verified(profile, tx.managed_id, preset,
        tx.proposal.selected, tx.changes, tx.version)
    if not saved_ok then
        tx.rejected=true;state('SAVED_RECOVERY_REQUIRED91',saved_reason);recover(tx,profile);return
    end
    if tx.initial_active ~= tx.managed_id then
        local selected = pcall(ProfileUtils.save_active_profile_preset_id, tx.managed_id)
        if not selected or ProfileUtils.get_active_profile_preset_id() ~= tx.managed_id then
            tx.rejected=true;state('SAVED_RECOVERY_REQUIRED91','selection_readback_failed');recover(tx,profile);return
        end
    end
    -- Metadata runs only after the independent native save-port observation.
    finish(tx.unknown_ack and 'ACK_UNKNOWN_NATIVE_READBACK_CONFIRMED' or 'native_ack_and_readback_confirmed',true)
end
function API.pending(reason)
    if not transaction then state("PENDING_BUILD_CHANGE", reason or "mission") end
end
mod.smart_penance_dynamic_build28 = API
return API
