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

-- Read-only native catalog identity. Never derive a mark from display text,
-- or grant a paid route from this observation. MasterItems may be unavailable.
function R.dauntless_weapon_identity93(profile,item,slot)
    if type(profile)~='table' or not profile.archetype or profile.archetype.name~='dauntless'
        or type(item)~='table' or (slot~='slot_primary' and slot~='slot_secondary')
        or item.item_type~=TYPES[slot] or not MasterItems then return nil end
    -- Native instance wrappers expose the raw Gear masterDataInstance.id;
    -- that identity, not a localized name or a fallback item, is authoritative.
    if rawget(item,'__is_preview_item') or rawget(item,'__original_gear_id') or rawget(item,'__temp_overrides')~=nil then return nil end
    local raw=rawget(item,'__gear') or item.gear
    local native_id=type(raw)=='table' and type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
    local name=native_id or item.name or item.id
    if type(raw)=='table' and (not native_id or item.name and item.name~=native_id) then return nil end
    local physical=R.gear_id(item)
    if native_id and (not physical or raw.uuid~=nil and tostring(raw.uuid)~=physical
        or rawget(item,'__gear_id') and rawget(item,'__gear_id')~=physical) then return nil end
    if type(name)~='string' or type(item.parent_pattern)~='string' or item.parent_pattern==''
        or type(item.weapon_template)~='string' or item.weapon_template=='' then return nil end
    local exists,present=pcall(MasterItems.item_exists,name)
    if not exists or present~=true then return nil end
    local ok,base=pcall(MasterItems.get_item,name)
    if not ok or type(base)~='table' or base.item_type~=item.item_type
        or base.parent_pattern~=item.parent_pattern or base.weapon_template~=item.weapon_template
        or not contains(base.archetypes,'dauntless') or not contains(base.slots,slot) then return nil end
    return {master=name,pattern=base.parent_pattern,mark=base.weapon_template,slot=slot,gear_id=physical,instance_verified=type(native_id)=='string' and physical~=nil}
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
    if name=='dauntless' and (slot=='slot_primary' or slot=='slot_secondary')
        and not R.dauntless_weapon_identity93(profile,item,slot) then return false,'native_weapon_identity_unknown94' end
    return true, "allowed"

end

-- A locked gadget slot is not an empty slot. Native character.inventory
-- preserves its ID even if MasterItems cannot materialize the item. The pinned
-- fallback catalogue has no gadget-slot fallback. Never infer absence from a
-- failed lookup, or equate a master-data fallback with the original physical ID.
function R.slot_state90(profile,loadout,inventory,slot)
    if type(loadout)~='table' or type(inventory)~='table' or not TYPES[slot]
        or not R.current_level(profile) then return nil,'slot_context_unknown90' end
    local unlocked,why=R.slot_unlocked(profile,slot)
    local locked=not unlocked and TYPES[slot]=='GADGET' and why:match('^slot_locked_%d+$')~=nil
    if not unlocked and not locked then return nil,why end
    local raw=loadout[slot]
    if raw==nil then return locked and 'LOCKED_ABSENT' or 'ABSENT' end
    -- These two native maps are ID maps, not materialized item maps. Reject
    -- malformed representations instead of silently stringifying them.
    if type(raw)~='string' or raw=='' then return nil,'slot_id_unknown90' end
    local item=inventory[raw]
    if not item then return locked and 'LOCKED_UNKNOWN_REFERENCE' or 'UNKNOWN_REFERENCE',raw end
    if type(item)~='table' or item.item_type~=TYPES[slot] then return 'CONFLICTING_REFERENCE',raw end
    local physical=R.gear_id(item)
    if physical~=raw then
        -- Native always-owned master items are not physical UUIDs. No gadget
        -- placeholder is supplied by the pinned fallback_items catalogue.
        if physical==nil and item.always_owned==true and item.name==raw then
            if locked then return 'LOCKED_MASTER_REFERENCE',raw end
            if R.item_allowed(profile,item,slot) then return 'LEGAL_MASTER_REFERENCE',raw end
        end
        return 'CONFLICTING_REFERENCE',raw
    end
    if locked then return 'LOCKED_OWNED_REFERENCE',raw end
    if R.item_allowed(profile,item,slot) then return 'LEGAL_OWNED_REFERENCE',raw end
    return 'ILLEGAL_REFERENCE',raw
end

-- A witness authorizes no equipment operation. Saved and live maps are kept
-- separately; even a locked unknown ID remains reserved as its exact ID.
function R.talent_equipment90(profile,loadout,inventory)
    local ids,states,seen={},{},{}
    for _,slot in ipairs(SLOTS) do
        local state,gear=R.slot_state90(profile,loadout,inventory,slot)
        if state==nil or state=='CONFLICTING_REFERENCE' or state=='UNKNOWN_REFERENCE' or state=='ILLEGAL_REFERENCE' then return nil end
        if TYPES[slot]~='GADGET' and state~='LEGAL_OWNED_REFERENCE' and state~='LEGAL_MASTER_REFERENCE' then return nil end
        if gear then
            if seen[gear] then return nil end
            seen[gear]=true;ids[slot]=gear
        end
        states[slot]=state
    end
    return {gear=ids,states=states}
end
-- Representation refresh only: the caller must separately compare the
-- complete physical gear maps, and both fresh witnesses must be legal.
function R.slot_states_equivalent95(a,b)
    if type(a)~='table' or type(b)~='table' then return false end
    for _,slot in ipairs(SLOTS) do
        local x,y=a[slot],b[slot]
        if x~=y and not ((x=='LOCKED_UNKNOWN_REFERENCE' and y=='LOCKED_OWNED_REFERENCE')
            or (y=='LOCKED_UNKNOWN_REFERENCE' and x=='LOCKED_OWNED_REFERENCE')) then return false end
    end
    return true
end
function R.talent_pair90(profile,saved,live,inventory)
    local a,b=R.talent_equipment90(profile,saved,inventory),R.talent_equipment90(profile,live,inventory)
    if not a or not b then return nil end
    for _,slot in ipairs(SLOTS) do
        -- Plan against the same verified weapons. Curios can have independent
        -- valid saved/live representations; preserve both, do not equate IDs.
        if TYPES[slot]~='GADGET' and a.gear[slot]~=b.gear[slot] then return nil end
    end
    return a,b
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
function R.saved_legal73(profile,loadout,inventory,preserve_locked90)
    if not R.current_level(profile) or type(loadout)~="table" or type(inventory)~="table" then return false end
    for i,slot in ipairs(SLOTS) do
        local id=R.gear_id(loadout[slot])
        if loadout[slot]~=nil and not id then return false end
        if id then
            local state=preserve_locked90 and R.slot_state90(profile,loadout,inventory,slot)
            if not (state and state:match('^LOCKED_') and state~='LOCKED_ABSENT')
                and not R.item_allowed(profile,inventory[id],slot) then return false end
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
    -- Passive maintenance never clears a locked reference. Reserve it before
    -- choosing any other slot, rather than assigning the same physical item.
    if preserve_unknown==true then
        for _,slot in ipairs(SLOTS) do
            local unlocked,reason=R.slot_unlocked(profile,slot)
            local gear=R.gear_id(loadout[slot])
            if not unlocked and reason:match('^slot_locked_%d+$') then
                if gear then used[gear]=true end
                local active_gear=R.gear_id(live[slot])
                if active_gear then used[active_gear]=true end
            end
        end
    end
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
            if old and preserve_unknown~=true then changes[#changes + 1] = {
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
