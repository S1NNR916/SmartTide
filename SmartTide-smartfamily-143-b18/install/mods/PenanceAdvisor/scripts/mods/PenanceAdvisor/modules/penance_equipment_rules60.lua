-- HOTFIX75: Native-level equipment eligibility and a pure Pokuty loadout preflight.
-- This module never equips, purchases, crafts or switches a preset.
local mod = get_mod("PenanceAdvisor")
local R = {}
local Unlocks = require("scripts/settings/player/player_progression_unlocks")
local ok_items, Items = pcall(require, "scripts/utilities/items")
local ok_master, MasterItems = pcall(require, "scripts/backend/master_items")
if not ok_items then Items = nil end
if not ok_master then MasterItems = nil end

local SLOT_LEVEL = {
    slot_attachment_1 = Unlocks.gadget_slot_1,
    slot_attachment_2 = Unlocks.gadget_slot_2,
    slot_attachment_3 = Unlocks.gadget_slot_3,
}
local TYPES = {
    slot_primary = "WEAPON_MELEE",
    slot_secondary = "WEAPON_RANGED",
    slot_attachment_1 = "GADGET",
    slot_attachment_2 = "GADGET",
    slot_attachment_3 = "GADGET",
}
local SLOTS = {
    "slot_primary", "slot_secondary", "slot_attachment_1",
    "slot_attachment_2", "slot_attachment_3",
}

local function integer(value)
    local n = tonumber(value)
    if not n or n ~= n or n == math.huge or n == -math.huge or n ~= math.floor(n) then
        return nil
    end
    return n
end

local function contains(list, value)
    if type(list) ~= "table" or value == nil then return false end
    for _, entry in ipairs(list) do
        if entry == value then return true end
    end
    return false
end

function R.gear_id(value)
    if type(value) == "string" or type(value) == "number" then
        return tostring(value)
    end
    if type(value) == "table" then
        local id = value.gear_id or value.gearId or value.uuid
        if id ~= nil then return tostring(id) end
    end
    return nil
end

function R.current_level(profile)
    local level = integer(profile and profile.current_level)
    return level and level >= 1 and level or nil
end

function R.slot_unlocked(profile, slot)
    local level = R.current_level(profile)
    if not level or not TYPES[slot] then return false, "level_or_slot_unknown" end
    if SLOT_LEVEL[slot] ~= nil then
        local required = integer(SLOT_LEVEL[slot])
        if not required or required <= 0 then return false, "unlock_unknown" end
        if level < required then return false, "slot_locked_" .. tostring(required) end
    end
    return true, "unlocked"
end

function R.item_required_level(item)
    if type(item) ~= "table" then return nil, "item_snapshot_missing" end
    local value = item.characterLevel
    if value == nil then value = item.character_level end
    local name = item.name or item.id
    if MasterItems and type(MasterItems.get_item) == "function" and type(name) == "string" then
        local ok, base = pcall(MasterItems.get_item, name)
        if ok and type(base) == "table" and base.characterLevel ~= nil then
            local base_level = integer(base.characterLevel)
            if not base_level or base_level < 0 then return nil, "master_level_invalid" end
            local item_level = value == nil and nil or integer(value)
            if value ~= nil and not item_level then return nil, "item_level_invalid" end
            value = math.max(item_level or 0, base_level)
        end
    end
    if Items and type(Items.character_level) == "function" then
        local ok, native = pcall(Items.character_level, item)
        if ok and native ~= nil then
            local native_level = integer(native)
            if not native_level or native_level < 0 then return nil, "native_level_invalid" end
            if value ~= nil then
                local item_level = integer(value)
                if not item_level or item_level < 0 then return nil, "item_level_invalid" end
                value = math.max(item_level, native_level)
            end
        end
    end
    -- Native Items.character_level() returns 0 for missing data. A real owned
    -- weapon without a verifiable requirement must instead fail closed.
    if value == nil and item.always_owned == true then value = 0 end
    local required = integer(value)
    if not required or required < 0 then return nil, "item_level_unknown" end
    return required, "verified"
end

function R.item_allowed(profile, item, slot)
    local unlocked, reason = R.slot_unlocked(profile, slot)
    if not unlocked then return false, reason end
    if type(item) ~= "table" or item.item_type ~= TYPES[slot] then
        return false, "item_type_or_snapshot_invalid"
    end
    local minimum, level_reason = R.item_required_level(item)
    if minimum == nil then return false, level_reason end
    if R.current_level(profile) < minimum then
        return false, "item_level_locked_" .. tostring(minimum)
    end
    if item.slots ~= nil and not contains(item.slots, slot) then
        return false, "slot_mismatch"
    end
    local archetype = profile and profile.archetype
    local name = type(archetype) == "table" and archetype.name or archetype
    local breed = type(archetype) == "table" and archetype.breed or nil
    if item.archetypes ~= nil and not contains(item.archetypes, name) then
        return false, "archetype_mismatch"
    end
    if item.breeds ~= nil and not contains(item.breeds, breed) then
        return false, "breed_mismatch"
    end
    return true, "allowed"
end

function R.must_clear_saved(profile, item, slot)
    local unlocked = R.slot_unlocked(profile, slot)
    if not unlocked then return true end
    if item == nil then return false end
    return R.item_allowed(profile, item, slot) ~= true
end

-- Only saved IDs are inspected on the idle path. A proof is scoped to the
-- caller's authenticated owner, inventory revision and native master version.
-- Unknown item/level evidence is never stored as a successful proof.
function R.saved_legal73(profile,loadout,inventory)
    if not R.current_level(profile) or type(loadout)~="table" or type(inventory)~="table" then return false end
    for i,slot in ipairs(SLOTS) do
        local id=R.gear_id(loadout[slot])
        if loadout[slot]~=nil and not id then return false end
        if id then
            if not R.item_allowed(profile,inventory[id],slot) then return false end
            for j=1,i-1 do if R.gear_id(loadout[SLOTS[j]])==id then return false end end
        end
    end
    for slot,value in pairs(loadout) do
        if not TYPES[slot] then
            local id=R.gear_id(value)
            if value~=nil and not id then return false end
            if id then
                local item=inventory[id]
                local required=R.item_required_level(item)
                if required==nil or required>R.current_level(profile) then return false end
            end
        end
    end
    return true
end

-- A cached sorted index belongs to this exact materialized inventory only.
-- The synchronous activation caller can omit it and always gets a fresh index
-- if it actually needs a replacement.
-- Dry-run only. The caller must verify all changes before saving the MANAGED
-- Pokuty preset. Ordinary presets and the live backend are never changed here.
function R.plan_managed_repair(profile, loadout, inventory, live, ordinary, require_weapons, preserve_unknown, index73)
    if not R.current_level(profile) then return nil, "character_level_unknown" end
    if type(inventory) ~= "table" or next(inventory) == nil then
        return nil, "inventory_unavailable"
    end
    loadout = type(loadout) == "table" and loadout or {}
    live = type(live) == "table" and live or {}
    ordinary = type(ordinary) == "table" and ordinary or {}
    local changes, used = {}, {}
    local sorted
    local function candidates73()
        if sorted then return sorted end
        if index73 and index73.inventory==inventory and index73.sorted then sorted=index73.sorted;return sorted end
        sorted={}
        for id in pairs(inventory) do sorted[#sorted+1]=tostring(id) end
        table.sort(sorted)
        if mod.performance73 then mod.performance73.add("candidate_sorts") end
        if index73 then index73.inventory=inventory;index73.sorted=sorted end
        return sorted
    end

    local function pick(slot)
        local candidates = { R.gear_id(live[slot]), R.gear_id(ordinary[slot]) }
        for i = 1, 2 do
            local id = candidates[i]
            if id and not used[id] and R.item_allowed(profile, inventory[id], slot) then
                return id, "owned_live_or_ordinary"
            end
        end
        for _, id in ipairs(candidates73()) do
            if not used[id] and R.item_allowed(profile, inventory[id], slot) then
                return id, "owned_inventory"
            end
        end
        return nil, "no_legal_owned_item"
    end

    for _, slot in ipairs(SLOTS) do
        local old = R.gear_id(loadout[slot])
        local unlocked, unlock_reason = R.slot_unlocked(profile, slot)
        local legal, item_reason = false, nil
        if old and unlocked and not used[old] then
            if preserve_unknown == true and inventory[old] == nil then
                -- Passive cleanup may see an incomplete inventory fetch. Only
                -- the synchronous activation preflight may replace such IDs.
                legal = true
            else
                legal, item_reason = R.item_allowed(profile, inventory[old], slot)
            end
        end
        if legal then
            used[old] = true
        elseif not unlocked then
            if old then changes[#changes + 1] = {
                slot = slot, clear = true, reason = unlock_reason, previous = old,
            } end
        elseif old or (require_weapons and TYPES[slot] ~= "GADGET") then
            local replacement, source = pick(slot)
            if replacement then
                changes[#changes + 1] = {
                    slot = slot, gear_id = replacement,
                    reason = item_reason or (old and "unknown_owned_item" or "empty_weapon_slot"),
                    previous = old, source = source,
                }
                used[replacement] = true
            elseif TYPES[slot] == "GADGET" then
                if old then changes[#changes + 1] = {
                    slot = slot, clear = true, reason = "missing_legal_curio", previous = old,
                } end
            elseif require_weapons then
                return nil, "no_legal_weapon_for_" .. slot
            else
                changes[#changes + 1] = {
                    slot = slot, clear = true, reason = "missing_legal_weapon", previous = old,
                }
            end
        end
    end
    -- Cosmetics and other non-combat slots may also have an explicit native
    -- characterLevel. Never place an over-level item in a managed Pokuty set.
    -- Unknown cosmetic metadata is not guessed and is never used as a reason
    -- to destroy an otherwise valid saved cosmetic.
    for slot, value in pairs(loadout) do
        if TYPES[slot] == nil then
            local id = R.gear_id(value)
            local item = id and inventory[id] or nil
            if item then
                local required = R.item_required_level(item)
                if required and required > R.current_level(profile) then
                    changes[#changes + 1] = {
                        slot = slot, clear = true, previous = id,
                        reason = "other_slot_level_locked_" .. tostring(required),
                    }
                end
            end
        end
    end
    return changes, "verified"
end

mod.penance_equipment_rules60 = R
mod:info("SMART POKUTY LEGAL75 native-level-checked managed-preset-preflight inventory-and-slot-verified")
return R
