-- HOTFIX40: Prioritise Curios for the INACTIVE, owned Pokuty preset only.
-- Immutable main trait priority: Toughness > Health > Wounds > Stamina.
-- Only READS the inventory. Actual crafting/upgrading remains with BetterInventory.
local mod = get_mod("PenanceAdvisor")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local BuffTemplates = require("scripts/settings/buff/buff_templates")

local API = {}
mod.penance_curio_policy = API

local PRIMARY_PRIORITY = {
    gadget_innate_toughness_increase = {kind = "toughness", priority = 1},
    gadget_innate_health_increase = {kind = "health", priority = 2},
    gadget_innate_max_wounds_increase = {kind = "wounds", priority = 3},
    gadget_stamina_increase = {kind = "stamina", priority = 4},
}
-- Same main type/roll/Tier-IV completeness: prefer combat-useful perks.
-- Values are relative policy weights, not claimed DPS/TTK measurements.
local COMBAT_PERK_WEIGHT = {
    gadget_cooldown_reduction = 100,
    gadget_toughness_increase = 85,
    gadget_damage_reduction_vs_gunners = 80,
    gadget_permanent_damage_resistance = 75,
    gadget_stamina_regeneration = 70,
    gadget_health_increase = 60,
    gadget_toughness_regen_delay = 55,
    gadget_block_cost_reduction = 50,
    gadget_revive_speed_increase = 35,
    gadget_corruption_resistance = 32,
    gadget_damage_reduction_vs_snipers = 28,
    gadget_damage_reduction_vs_bombers = 28,
    gadget_damage_reduction_vs_flamers = 28,
    gadget_damage_reduction_vs_grenadiers = 28,
    gadget_damage_reduction_vs_hounds = 22,
    gadget_damage_reduction_vs_mutants = 22,
    gadget_sprint_cost_reduction = 18,
    gadget_mission_xp_increase = 0,
    gadget_mission_credits_increase = 0,
    gadget_mission_reward_gear_instead_of_weapon_increase = 0,
}

local PRIMARY_STAT = {
    gadget_innate_toughness_increase = "toughness_bonus",
    gadget_innate_health_increase = "max_health_modifier",
    gadget_innate_max_wounds_increase = "extra_max_amount_of_wounds",
    gadget_stamina_increase = "stamina_modifier",
}

local function finite_number(value)
    local number = tonumber(value)
    return number and number == number and number ~= math.huge and number ~= -math.huge and number or nil
end

local function round(number)
    return math.floor(number + 0.5)
end

local function resolve_trait(entry)
    if type(entry) ~= "table" then return nil end
    -- Read actual MasterItem definitions, not translated item names.
    local direct = entry.trait or entry.trait_name
    if type(direct) == "string" and PRIMARY_PRIORITY[direct] then return direct end
    if type(entry.id) == "string" and PRIMARY_PRIORITY[entry.id] then return entry.id end
    if not MasterItems or type(MasterItems.get_item) ~= "function" or type(entry.id) ~= "string" then
        return nil
    end
    local ok, definition = pcall(MasterItems.get_item, entry.id)
    local trait = ok and type(definition) == "table" and definition.trait or nil
    return PRIMARY_PRIORITY[trait] and trait or nil
end

local function perk_trait(entry)
    if type(entry) ~= "table" then return nil end
    if type(entry.trait) == "string" then return entry.trait end
    if type(entry.id) == "string" and COMBAT_PERK_WEIGHT[entry.id] then return entry.id end
    if type(entry.id) ~= "string" or not MasterItems or type(MasterItems.get_item) ~= "function" then
        return nil
    end
    local ok, definition = pcall(MasterItems.get_item, entry.id)
    return ok and type(definition) == "table" and definition.trait or nil
end

local function primary_value(trait, entry)
    if trait == "gadget_innate_max_wounds_increase" then return 1 end
    local interpolation = finite_number(entry and entry.value)
    if interpolation == nil then return nil end
    interpolation = math.max(0, math.min(1, interpolation))
    local template = BuffTemplates and BuffTemplates[trait]
    local stat = PRIMARY_STAT[trait]
    if not template or not stat then return nil end
    local buff = template.lerped_stat_buffs and template.lerped_stat_buffs[stat]
    if type(buff) == "table" then
        local minimum, maximum = finite_number(buff.min), finite_number(buff.max)
        if not minimum or not maximum then return nil end
        local interpolated = minimum + (maximum - minimum) * interpolation
        if type(buff.lerp_value_func) == "function" then
            local ok, actual = pcall(buff.lerp_value_func, minimum, maximum, interpolation)
            if ok and finite_number(actual) then interpolated = actual end
        end
        -- Same display rounding as the game's CurioValues resolver.
        if template.localization_info and template.localization_info[stat] == "percentage" then
            return round(interpolated * 100)
        end
        return round(interpolated)
    end
    local values = template.stat_buffs and template.stat_buffs[stat]
    if type(values) == "table" and #values > 0 then
        local index = math.max(1, math.min(#values, round(1 + (#values - 1) * interpolation)))
        return finite_number(values[index])
    end
    return finite_number(values)
end

local function godroll(item, profile)
    if type(get_mod) ~= "function" then return false end
    local ok, checker = pcall(get_mod, "god_stat_checker")
    if not ok or type(checker) ~= "table" or
        type(checker.get_verdict_for_archetype) ~= "function" then return false end
    local archetype = profile and profile.archetype
    local name = type(archetype) == "table" and archetype.name or archetype
    if not name then return false end
    local verdict_ok, verdict = pcall(checker.get_verdict_for_archetype, item, name)
    return verdict_ok and type(verdict) == "table" and verdict.curio == true and
        ((verdict.status == "god" and tonumber(verdict.matched_index) == 1) or verdict.wounds == true)
end

function API.describe(item, profile, id)
    if type(item) ~= "table" or item.item_type ~= "GADGET" then return nil end
    local trait, entry = nil, nil
    for _, row in ipairs(type(item.traits) == "table" and item.traits or {}) do
        local name = resolve_trait(row)
        if name then trait, entry = name, row; break end
    end
    if not trait and type(item.primary_trait) == "string" and PRIMARY_PRIORITY[item.primary_trait] then
        trait = item.primary_trait
    end
    if not trait then return nil end -- Never guess the primary type.
    local v = finite_number(item.primary_value) or primary_value(trait, entry)
    if not v then return nil end -- Never order unverifiable primary rolls.
    local t4_count, perk_count, perk_utility = 0, 0, 0
    for _, perk in ipairs(type(item.perks) == "table" and item.perks or {}) do
        if type(perk) == "table" then
            perk_count = perk_count + 1
            local rank = finite_number(perk.rarity) or finite_number(perk.rank) or 0
            if rank >= 4 then t4_count = t4_count + 1 end
            local kind = perk_trait(perk)
            local weight = COMBAT_PERK_WEIGHT[kind] or 0
            perk_utility = perk_utility + weight * math.min(1, rank / 4)
        end
    end
    local level = finite_number(item.item_level) or finite_number(item.expertise_level)
    if type(Items.expertise_level) == "function" then
        local ok, native = pcall(Items.expertise_level, item, true)
        if ok and finite_number(native) then level = finite_number(native) end
    end
    local quality = PRIMARY_PRIORITY[trait]
    return {
        gear_id = tostring(id or item.gear_id or item.uuid or ""),
        item = item, trait = trait, kind = quality.kind,
        priority = quality.priority, primary_value = v,
        perk_count = perk_count, t4_count = t4_count,
        perk_utility = perk_utility,
        full_t4 = perk_count == 3 and t4_count == 3,
        godroll = godroll(item, profile),
        level = level or 0, rarity = finite_number(item.rarity) or 0,
    }
end

function API.better(a, b)
    if not a then return false end
    if not b then return true end
    if a.priority ~= b.priority then return a.priority < b.priority end
    if a.primary_value ~= b.primary_value then return a.primary_value > b.primary_value end
    if a.full_t4 ~= b.full_t4 then return a.full_t4 == true end
    if a.t4_count ~= b.t4_count then return a.t4_count > b.t4_count end
    -- After the primary roll and full-T4 coverage, prefer real godrolls
    -- and maximum upgrade level.  Perk utility resolves remaining ties.
    if a.godroll ~= b.godroll then return a.godroll == true end
    if a.level ~= b.level then return a.level > b.level end
    if a.perk_utility ~= b.perk_utility then return a.perk_utility > b.perk_utility end
    if a.perk_count ~= b.perk_count then return a.perk_count > b.perk_count end
    if a.rarity ~= b.rarity then return a.rarity > b.rarity end
    return a.gear_id < b.gear_id
end

function API.sort(options)
    table.sort(options, API.better)
    return options
end

function API.select(inventory, profile, slots, pinned, current,tick73)
    local selected, used, options, open_slots = {}, {}, {}, {}
    for _, slot in ipairs(slots or {}) do
        local id = pinned and pinned[slot] and tostring(pinned[slot])
        if id and inventory and inventory[id] and not used[id] then
            selected[slot] = id
            used[id] = true
        else
            open_slots[#open_slots + 1] = slot
        end
    end
    for id, item in pairs(inventory or {}) do
        if tick73 then tick73() end
        local descriptor = API.describe(item, profile, id)
        if descriptor and not used[descriptor.gear_id] then
            options[#options + 1] = descriptor
        end
    end
    API.sort(options)
    -- Choose the BEST SET first. Existing slot positions are retained when
    -- possible; shuffling best items can temporarily duplicate gear during
    -- successive native preset writes and cause needless backend churn.
    local desired, desired_ids = {}, {}
    for index = 1, math.min(#open_slots, #options) do
        desired[#desired + 1] = options[index]
        desired_ids[options[index].gear_id] = true
    end
    for _, slot in ipairs(open_slots) do
        local old = current and current[slot]
        local id = type(old) == "table" and (old.gear_id or old.uuid) or old
        id = id and tostring(id) or nil
        if id and desired_ids[id] and not used[id] then
            selected[slot] = id
            used[id] = true
        end
    end
    for _, slot in ipairs(open_slots) do
        if not selected[slot] then
            for _, target in ipairs(desired) do
                if not used[target.gear_id] then
                    selected[slot] = target.gear_id
                    used[target.gear_id] = true
                    break
                end
            end
            if not selected[slot] then
                -- An incomplete/unknown inventory must not erase equipped
                -- items: preserve the old one if it is still actually owned.
                local old = current and current[slot]
                local id = type(old) == "table" and (old.gear_id or old.uuid) or old
                id = id and tostring(id) or nil
                if id and inventory and inventory[id] and not used[id] then
                    selected[slot] = id
                    used[id] = true
                end
            end
        end
    end
    return selected
end

function API.inventory_fingerprint(item)
    if type(item) ~= "table" or item.item_type ~= "GADGET" then return "" end
    local values = {tostring(item.rarity or ""), tostring(item.item_level or "")}
    for _, row in ipairs(type(item.traits) == "table" and item.traits or {}) do
        values[#values + 1] = tostring(row.id or row.trait or "") .. "=" .. tostring(row.value or "")
    end
    for _, perk in ipairs(type(item.perks) == "table" and item.perks or {}) do
        values[#values + 1] = tostring(perk.id or "") .. ":" .. tostring(perk.rarity or perk.rank or "")
    end
    return table.concat(values, "|")
end

return API
