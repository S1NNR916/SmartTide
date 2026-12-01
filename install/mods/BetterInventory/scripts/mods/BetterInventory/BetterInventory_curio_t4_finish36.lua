-- HOTFIX37: copy the COMPLETE three-perk template of the Curio being replaced.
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
    local Promise = assert(d.Promise)
    local character = d.current_character_id()
    if not character or not source_id or not candidate_id or tostring(source_id) == tostring(candidate_id) then
        return Promise.resolved(false, "invalid-source-target")
    end
    if mod:get(SETTING) == false then
        return Promise.resolved(false, "curio-clone-setting-disabled")
    end
    if not d.context_is_current(mod, token) then return Promise.resolved(false, "context") end
    return Fin37.run(mod, token, store, d):next(function(recovery)
        if recovery and recovery.uncertain then return false, "unreconciled-native-intent" end
        return d.refresh_curio_inventory(store):next(function(inventory)
            local source = inventory.by_id and inventory.by_id[tostring(source_id)]
            local candidate = inventory.by_id and inventory.by_id[tostring(candidate_id)]
            if not source or not candidate or source.primary_trait ~= candidate.primary_trait then
                return false, "old-new-not-owned-or-mismatch"
            end
            local swap_ok, swap_reason = equipped_swap_source(source, candidate)
            if not swap_ok then
                info(mod, "HOTFIX65 blocked copy: " .. tostring(swap_reason))
                return false, swap_reason
            end
            if candidate.is_godroll ~= true then return false, "candidate-not-verified-godroll" end
            if tonumber(candidate.rarity) ~= 5 then return false, "candidate-not-transcendent" end
            local operations, why, targets = plan(source, candidate, d.trait_at)
            if not operations then return false, why end
            if #operations == 0 then return true, "already-exact-three-perks-T4" end
            if type(d.safe_candidate_for_clone) ~= "function" then
                return false, "saved-loadout-guard-unavailable"
            end
            local guarded, why_guarded = d.safe_candidate_for_clone(candidate)
            if not guarded then return false, "candidate-protected:" .. tostring(why_guarded) end
            if type(d.preflight_curio_batch) ~= "function" then return false, "batch-preflight-unavailable" end
            return d.preflight_curio_batch(mod, token, candidate, operations):next(function(allowed, why_preflight)
                if not allowed then
                    info(mod, "copy-deferred old=" .. tostring(source_id):sub(-8)
                        .. " new=" .. tostring(candidate_id):sub(-8) .. " reason=" .. tostring(why_preflight))
                    return false, "preflight_" .. tostring(why_preflight)
                end
                local completed = 0
                local function step(index)
                    if not d.context_is_current(mod, token) or tostring(d.current_character_id()) ~= tostring(character) then
                        return Promise.resolved(false, "context-changed")
                    end
                    return d.refresh_curio_inventory(store):next(function(fresh)
                        local old = fresh.by_id and fresh.by_id[tostring(source_id)]
                        local new = fresh.by_id and fresh.by_id[tostring(candidate_id)]
                        local refreshed, source_why = template(old, d.trait_at)
                        local swap_ok, swap_why = equipped_swap_source(old, new)
                        if not old or not new or not refreshed or not swap_ok
                            or old.primary_trait ~= new.primary_trait
                            or new.is_godroll ~= true or tonumber(new.rarity) ~= 5 then
                            return false, "source-or-target-changed:" .. tostring(source_why or swap_why) end
                        for i = 1, 3 do
                            if not same(refreshed[i], targets[i]) then return false, "source-template-changed" end
                        end
                        if index > 3 then
                            if exact_match(old, new, d.trait_at) then
                                info(mod, string.format("CLONE-verified old=%s new=%s perks=3/3 T4=3/3 writes=%d",
                                    tostring(source_id):sub(-8), tostring(candidate_id):sub(-8), completed))
                                return true, "exact-three-perks-T4-verified", completed
                            end
                            return false, "final-exact-readback-failed"
                        end
                        local current = clean_trait(d.trait_at(new.item.perks, index))
                        if not current then return false, "candidate-slot-changed" end
                        if same(current, targets[index]) then return step(index + 1) end
                        local protected, protect_reason = d.safe_candidate_for_clone(new)
                        if not protected then return false, "candidate-protected:" .. tostring(protect_reason) end
                        if pending(entries(mod), character) then return false, "pending-native-intent" end
                        local key = record_key(character, candidate_id, index)
                        local wrote = false
                        local function before_dispatch(rechecked)
                            if not d.context_is_current(mod, token) or tostring(d.current_character_id()) ~= tostring(character)
                                or not same(clean_trait(rechecked), current) or pending(entries(mod), character)
                                or d.safe_candidate_for_clone(new) ~= true then return false end
                            -- Actual dispatch guard: demand a fresh native inventory snapshot.
                            -- The next step also rechecks after the prior write.
                            if equipped_swap_source(old, new) ~= true then return false end
                            local journal = copy_entries(entries(mod))
                            journal[key] = {
                                character = tostring(character), gear_id = tostring(candidate_id),
                                index = index, perk_id = targets[index].id, target_id = targets[index].id,
                                source_id = tostring(source_id), from_id = current.id,
                                from_tier = current.rarity, to_tier = 4,
                            }
                            if not pcall(persist, mod, journal) then
                                info(mod, "clone-persistence-failed new=" .. tostring(candidate_id):sub(-8))
                                return false
                            end
                            wrote = true
                            return true
                        end
                        return d.replace_curio_perk(mod, token, store, candidate_id, index, targets[index], before_dispatch):next(function(changed, why_changed)
                            if changed then
                                if wrote then
                                    local journal = copy_entries(entries(mod))
                                    journal[key] = nil
                                    if not pcall(persist, mod, journal) then
                                        return false, "confirmed-write-journal-not-cleared"
                                    end
                                end
                                completed = completed + 1
                                info(mod, string.format("CLONE-perk-verified new=%s slot=%d %s:T%d->%s:T4",
                                    tostring(candidate_id):sub(-8), index, current.id, current.rarity, targets[index].id))
                                return step(index + 1)
                            end
                            -- Explicit backend rejection cannot apply a write;
                            -- keep the OLD Curio and defer the entire replacement.
                            if wrote and why_changed == "trait_not_unlocked_backend31" then
                                local journal = copy_entries(entries(mod))
                                journal[key] = nil
                                if not pcall(persist, mod, journal) then
                                    return false, "locked-backend-journal-not-cleared"
                                end
                            end
                            if wrote and entries(mod)[key] then
                                info(mod, "CLONE-uncertain new=" .. tostring(candidate_id):sub(-8)
                                    .. " slot=" .. tostring(index) .. " (all inventory mutations fenced)")
                                return false, "write-uncertain"
                            end
                            return false, "perk-" .. tostring(index) .. "-" .. tostring(why_changed)
                        end):catch(function(err)
                            info(mod, "CLONE-error new=" .. tostring(candidate_id):sub(-8) .. " slot=" .. index
                                .. " (no replay): " .. tostring(err):sub(1, 120))
                            return false, "native-exception-verify-intent"
                        end)
                    end)
                end
                return step(1)
            end)
        end)
    end)
end

-- HOTFIX65: legacy historical-repair is permanently readback-only.
-- Not even a trusted saved preset authorizes autonomous recrafting of inventory.
function Fin37.finish_equipped(mod, token, store, d)
    return Fin37.run(mod, token, store, d)
end

function Fin37.outstanding(mod, character)
    return character and pending(entries(mod), character) or false
end

function Fin37.status(mod)
    local total = 0
    for _ in pairs(entries(mod)) do total = total + 1 end
    return "CURIO37 EXACT-CLONE enabled=" .. tostring(mod:get(SETTING) ~= false)
        .. " pending_unverified=" .. total
        .. " policy=equipped-old-3xT4-to-unequipped-better-godroll-only,historical-readback-only"
end

Fin37.source_template = template
Fin37.full_copy = exact_match
Fin37._test = {template = template, exact_match = exact_match, plan = plan, record_key = record_key}
return Fin37
