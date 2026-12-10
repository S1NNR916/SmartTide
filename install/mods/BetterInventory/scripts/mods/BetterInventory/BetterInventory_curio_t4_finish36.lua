-- OFFLINE59: previous HOTFIX37 ledger is readback-only; no new Curio trait writes.
-- The native backend exposes one perk replacement per request, not an atomic
-- three-slot transaction. Preflight the entire batch, then serialize up to
-- THREE verified writes in one lifecycle pass. Do not equip on partial copy.
-- Retain the HOTFIX36 durable journal key for interrupted-write reconciliation.
-- Never guess a template from unrelated inventory or promote random equipped perks.
local Fin37 = {}
local JOURNAL = "_automatic_curio_t4_finish36_pending"
local SETTING = "automatic_curio_complete_final_t4"
local seen = {}

local function info(mod, message)
    if seen[message] then return end
    seen[message] = true
    if type(mod.info) == "function" then pcall(mod.info, mod, "%s", "CURIO37 " .. message) end
end

local function entries(mod)
    local value = mod:get(JOURNAL)
    return type(value) == "table" and value or {}
end

local function copy_entries(value)
    local result = {}
    for key, row in pairs(type(value) == "table" and value or {}) do
        if type(key) == "string" and type(row) == "table" then result[key] = row end
    end
    return result
end

local function persist(mod, value)
    mod:set(JOURNAL, value, false)
    local dmf = get_mod and get_mod("DMF")
    assert(dmf and type(dmf.save_unsaved_settings_to_file) == "function", "DMF settings persistence unavailable")
    dmf.save_unsaved_settings_to_file()
    assert(Application and type(Application.user_setting) == "function", "Curio journal readback unavailable")
    local saved = Application.user_setting("mods_settings", mod:get_name(), JOURNAL)
    assert(type(saved) == "table" and table.equals(saved, value), "Curio journal not durably saved")
end

local function pending(records, character)
    for _, row in pairs(records) do
        if type(row) == "table" and tostring(row.character) == tostring(character) then
            return true, row
        end
    end
    return false
end

local function clean_trait(value)
    if type(value) ~= "table" or type(value.id) ~= "string" or #value.id < 1 or #value.id > 256 then return nil end
    local tier = tonumber(value.rarity)
    if not tier or tier ~= math.floor(tier) or tier < 1 or tier > 4 then return nil end
    return { id = value.id, rarity = tier }
end

local function template(source, trait_at)
    local perks = source and source.item and source.item.perks
    if type(perks) ~= "table" or #perks ~= 3 then return nil, "source-not-three-known-perks" end
    local targets = {}
    for index = 1, 3 do
        local original = clean_trait(trait_at(perks, index))
        if not original then return nil, "source-perk-unverified-" .. index end
        -- HOTFIX65: a lower-tier training Curio is never a crafting template.
        -- Do not invent three Tier IV perks from a Wounds levelling spare.
        if original.rarity ~= 4 then return nil, "source-perk-not-T4-" .. index end
        targets[index] = { id = original.id, rarity = original.rarity }
    end
    return targets
end

local function same(left, right)
    return left and right and left.id == right.id and left.rarity == right.rarity
end

local function exact_match(source, candidate, trait_at)
    local targets = template(source, trait_at)
    local perks = candidate and candidate.item and candidate.item.perks
    if not targets or type(perks) ~= "table" or #perks ~= 3 then return false end
    for i = 1, 3 do
        if not same(clean_trait(trait_at(perks, i)), targets[i]) then return false end
    end
    return true
end

local function equipped_swap_source(source, candidate)
    if type(source) ~= "table" or type(candidate) ~= "table" then
        return false, "item-unknown"
    end
    if type(source.slot) ~= "string" or not source.slot:match("^slot_attachment_[123]$") then
        return false, "source-not-currently-equipped"
    end
    if candidate.slot ~= nil and candidate.slot ~= false then
        return false, "candidate-already-equipped"
    end
    local before, after = tonumber(source.primary_value), tonumber(candidate.primary_value)
    if not before or not after or after <= before then
        return false, "no-verified-primary-upgrade"
    end
    return true
end

local function plan(source, candidate, trait_at)
    local allowed, why_swap = equipped_swap_source(source, candidate)
    if not allowed then return nil, why_swap end
    local targets, why = template(source, trait_at)
    if not targets then return nil, why end
    if not source or not candidate or not source.gear_id or not candidate.gear_id
        or tostring(source.gear_id) == tostring(candidate.gear_id)
        or source.primary_trait ~= candidate.primary_trait then
        return nil, "source-target-mismatch"
    end
    local perks = candidate.item and candidate.item.perks
    if type(perks) ~= "table" or #perks ~= 3 then return nil, "target-not-three-known-perks" end
    local operations = {}
    for i = 1, 3 do
        local before = clean_trait(trait_at(perks, i))
        if not before then return nil, "target-perk-unverified-" .. i end
        if not same(before, targets[i]) then
            operations[#operations + 1] = { index = i, before = before, target = targets[i] }
        end
    end
    return operations, nil, targets
end

local function record_key(character, gear_id, index)
    return tostring(character) .. ":" .. tostring(gear_id) .. ":" .. tostring(index)
end

-- READBACK ONLY. Reconciles both HOTFIX36 same-ID T4 intents and HOTFIX37
-- type-changing T4 intents. An ambiguous backend write is never replayed.
function Fin37.run(mod, token, store, d)
    local Promise = assert(d.Promise)
    if not d.context_is_current(mod, token) then return Promise.resolved({ steps = 0, reason = "context" }) end
    local character = d.current_character_id()
    if not character then return Promise.resolved({ steps = 0, reason = "no-character" }) end
    local records = entries(mod)
    if not pending(records, character) then
        return Promise.resolved({ steps = 0, reason = "no-template-no-standalone-crafting" })
    end
    return d.refresh_curio_inventory(store):next(function(inventory)
        local verified = 0
        for key, record in pairs(records) do
            if type(record) == "table" and tostring(record.character) == tostring(character) then
                local entry = inventory.by_id and inventory.by_id[tostring(record.gear_id)]
                local observed = entry and clean_trait(d.trait_at(entry.item and entry.item.perks, record.index))
                local wanted = record.target_id or record.perk_id
                if observed and observed.id == wanted and observed.rarity == (tonumber(record.to_tier) or 4) then
                    local clean = copy_entries(records)
                    clean[key] = nil
                    local ok = pcall(persist, mod, clean)
                    if ok then
                        records = clean
                        verified = verified + 1
                        info(mod, "recovered-native-readback item=" .. tostring(record.gear_id):sub(-8) .. " perk=" .. tostring(record.index))
                    end
                end
            end
        end
        local unresolved, row = pending(records, character)
        if unresolved then
            info(mod, "unreconciled-native-intent item=" .. tostring(row.gear_id):sub(-8)
                .. " (all inventory mutations blocked; never replay POST)")
            return { steps = verified, uncertain = true, reason = "pending-unverified-intent" }
        end
        return { steps = verified, reason = "reconciled-template-required" }
    end):catch(function(err)
        info(mod, "readback-unavailable (mutations fenced) " .. tostring(err):sub(1, 100))
        return { steps = 0, uncertain = true, reason = "readback-unavailable" }
    end)
end

-- Called only with the explicit OLD Curio selected for replacement. Its exact
-- three perk IDs are authoritative. The NEW Curio is modified BEFORE equip or
-- preset reassignment; incomplete batches never approve the replacement.
function Fin37.clone(mod, token, store, source_id, candidate_id, d)
    return assert(d.Promise).resolved(false, "automatic_curio_traits_disabled59")
end

function Fin37.finish_equipped(mod, token, store, d)
    return Fin37.run(mod, token, store, d)
end

-- Recover historical native perk receipts for every exact known owner using
-- the consecration owner's fresh backend GET. Never send a trait operation.
function Fin37.reconcile_snapshot62(mod,profiles,gear)
    local records=mod:get(JOURNAL)
    if records==nil then return true,0 end
    if type(records)~='table' or type(profiles)~='table' or type(gear)~='table' then return false,0 end
    local MasterItems=require('scripts/backend/master_items')
    local recovered=0
    local clean={};for k,v in pairs(records) do clean[k]=v end
    for key,row in pairs(records) do
        if type(key)=='string' and type(row)=='table' and row.character~=nil and row.gear_id~=nil then
            local owner,id=tostring(row.character),tostring(row.gear_id)
            local raw=gear[id]
            local idx=tonumber(row.index)
            local tier=tonumber(row.to_tier) or 4
            if profiles[owner] and type(raw)=='table' and tostring(raw.characterId or raw.character_id or '')==owner
                and tostring(raw.uuid or raw.gear_id or raw.gearId or id)==id and idx and idx==math.floor(idx) and idx>=1 and idx<=3 then
                local ok,item=pcall(MasterItems.get_item_instance,raw,id)
                local perk=ok and item and item.item_type=='GADGET' and clean_trait(type(item.perks)=='table' and item.perks[idx])
                local wanted=row.target_id or row.perk_id
                if perk and type(wanted)=='string' and perk.id==wanted and perk.rarity==tier then
                    clean[key]=nil;recovered=recovered+1
                end
            end
        end
    end
    if recovered>0 then
        local ok=pcall(persist,mod,clean)
        if not ok then return false,0 end
        info(mod,'legacy_trait_readback62 confirmed='..recovered..' trait_POST=false')
    end
    return true,recovered
end
function Fin37.outstanding(mod, character)
    local records=mod:get(JOURNAL)
    if records~=nil and type(records)~='table' then return true end
    for key,row in pairs(records or {}) do
        if type(key)~='string' or type(row)~='table' or type(row.character)~='string' or row.character==''
            or type(row.gear_id)~='string' or row.gear_id=='' then return true end
    end
    return character and pending(records or {}, character) or false
end
-- Exact historical native perk requests name one physical Curio. Do not
-- generalize an unresolved row to unrelated weapons or other Curio IDs.
-- Unknown identity stays fenced; no replay, deletion or metadata reset.
function Fin37.weapon_scope64(mod,owner,gear)
    local records=mod:get(JOURNAL)
    if records==nil then return true end
    if type(records)~='table' or type(gear)~='table' then return false end
    local MasterItems=require('scripts/backend/master_items')
    for key,row in pairs(records) do
        if type(key)~='string' or type(row)~='table' or type(row.character)~='string'
            or row.character=='' or type(row.gear_id)~='string' or row.gear_id=='' then return false end
        local raw=gear[row.gear_id]
        if row.character==owner then
            if type(raw)~='table' or tostring(raw.characterId or raw.character_id or '')~=owner
                or tostring(raw.uuid or raw.gear_id or raw.gearId or row.gear_id)~=row.gear_id then return false end
            local ok,item=pcall(MasterItems.get_item_instance,raw,row.gear_id)
            if not ok or not item or item.item_type~='GADGET' then return false end
        end
    end
    return true
end
function Fin37.rarity_conflict64(mod,owner,id)
    local records=mod:get(JOURNAL)
    if records~=nil and type(records)~='table' then return true end
    for key,row in pairs(records or {}) do
        if type(key)~='string' or type(row)~='table' or type(row.character)~='string' or row.character==''
            or type(row.gear_id)~='string' or row.gear_id=='' then return true end
        if row.gear_id==id then return true end
    end
    return false
end

function Fin37.status(mod)
    local total = 0
    for _ in pairs(entries(mod)) do total = total + 1 end
    return "CURIO37 EXACT-CLONE enabled=false"
        .. " pending_unverified=" .. total
        .. " policy=OFFLINE59-historical-readback-only"
end

Fin37.source_template = template
Fin37.full_copy = exact_match
Fin37._test = {template = template, exact_match = exact_match, plan = plan, record_key = record_key}
return Fin37
