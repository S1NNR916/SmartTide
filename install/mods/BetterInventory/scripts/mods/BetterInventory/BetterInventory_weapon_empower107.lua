-- HOTFIX107: weapon-only account-wide, staged and reserve-protected empowerment.
-- Does not touch Curio acquisition/consecration or the GodRoll purchase transport.
-- One native crafting POST at a time; every POST has fresh backend ownership,
-- item, Mastery, wallet and cost verification followed by authoritative readback.
local Promise = require("scripts/foundation/utilities/promise")
local Items = require("scripts/utilities/items")
local Mastery = require("scripts/utilities/mastery")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local MechanicusSettings = require("scripts/settings/item/crafting_mechanicus_settings")

local Weapon107 = {}
local ReplacementPolicy = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_replacement_policy")
-- Lua 5.1/LuaJIT exports unpack globally; Lua 5.3+ moved it to table.unpack.
local unpack_args = table.unpack or unpack
-- HOTFIX130: visible, low-volume stage telemetry even if the optional
-- verbose diagnostics switch is disabled.
local function status130(mod, message)
    if mod and type(mod.info) == "function" then
        mod:info("[WEAPON130] " .. tostring(message))
    end
end
local MIN_POWER = 340
local CHECKPOINT = 400
local MAX_OPERATIONS_PER_PASS = 64
-- HOTFIX131: the 64-operation limit is per *batch*, not per Morningstar stay.
local H40_SCAN_ITEMS_PER_BATCH = 96
local Reserve124 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124")
local FLOOR = Reserve124.floor()
local SLOT_NAMES = { "slot_primary", "slot_secondary" }
local TACTICAL_PATH = "god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_tactical_hotfix51_en"

local function weapon(item)
    return type(item) == "table" and (item.item_type == "WEAPON_MELEE" or item.item_type == "WEAPON_RANGED")
end

local function gear_id(value)
    if type(value) == "string" then return value end
    if type(value) ~= "table" then return nil end
    local id = value.gear_id or value.gearId or value.uuid
    return id ~= nil and tostring(id) or nil
end

local function finite(value)
    local n = tonumber(value)
    return n and n == n and n ~= math.huge and n ~= -math.huge and n or nil
end

local function displayed_power(item)
    if not weapon(item) or type(Items.expertise_level) ~= "function" then return nil end
    local ok, value = pcall(Items.expertise_level, item, true)
    local n = ok and finite(value) or nil
    return n and math.floor(n + 0.5) or nil
end

local function tier_source()
    if type(get_mod) ~= "function" then return nil end
    local ok, external = pcall(get_mod, "god_stat_checker")
    if not ok or type(external) ~= "table" or type(external.is_enabled) ~= "function" then return nil end
    local enabled, active = pcall(external.is_enabled, external)
    if not enabled or active ~= true or type(external.io_dofile) ~= "function" then return nil end
    local loaded, provider = pcall(external.io_dofile, external, TACTICAL_PATH)
    if loaded and type(provider) == "table" and type(provider.get) == "function" then return provider end
    return nil
end

local function tier_for(provider, entry)
    if not provider or not entry or not entry.item then return 0 end
    local ok, data = pcall(provider.get, entry.item.weapon_template, entry.archetype)
    local level = ok and data and data.tier and finite(data.tier.level) or nil
    return level and math.floor(level) or 0
end

local function higher_priority(a, b)
    if a.power ~= b.power then return a.power > b.power end
    if a.rarity ~= b.rarity then return a.rarity > b.rarity end
    if a.tier ~= b.tier then return a.tier > b.tier end
    if a.character_id ~= b.character_id then return a.character_id < b.character_id end
    return a.gear_id < b.gear_id
end

local function best_copy(left,right)
    return ReplacementPolicy.better_entry46(left,right)
end
local function canonical_ids46(state)
    local groups,used,out={},{},{}
    for _,e in ipairs(state and state.all or {}) do
        if e.strict_godroll==true and e.item and e.template and e.character_id then
            local key=tostring(e.character_id).."\0"..tostring(e.item.parent_pattern).."\0"..e.template
            local g=groups[key] or {};groups[key]=g;g[#g+1]=e
            if e.equipped then used[e.gear_id]=true end
        end
    end
    for _,g in pairs(groups) do
        local winner=#g==1 and g[1] or ReplacementPolicy.canonical43(g,used)
        if winner then out[winner.gear_id]=true end
    end
    return out
end

local function add_slot_ids(ids, loadout)
    if type(loadout) ~= "table" then return end
    for _, slot in ipairs(SLOT_NAMES) do
        local id = gear_id(loadout[slot])
        if id then ids[id] = true end
    end
end

local function read_equipped_ids(profile)
    local ids = {}
    add_slot_ids(ids, profile and profile.loadout)
    add_slot_ids(ids, profile and profile.loadout_item_ids)
    local character_id = profile and (profile.character_id or profile.characterId)
    local save = Managers and Managers.save
    if not character_id or not save or type(save.character_data) ~= "function" then
        return ids, false
    end
    local ok, data = pcall(save.character_data, save, character_id)
    if not ok or type(data) ~= "table" then return ids, false, nil end
    local favorites = type(data.favorite_items)=='table' and data.favorite_items or nil
    local presets = data.profile_presets
    -- No profile_presets field is a legitimate empty set for a fresh character.
    if type(presets) ~= "table" then presets = {} end
    for _, preset in pairs(presets) do
        if type(preset) == "table" then
            add_slot_ids(ids, preset.loadout)
            add_slot_ids(ids, preset.loadout_item_ids)
        end
    end
    return ids, true, favorites
end

-- A snapshot covers every backend profile AND that character's own saved presets.
-- Unlike ProfileUtils.get_profile_presets(), this works for inactive operatives.
local function snapshot(result, curio_store, build_inventory, provider, pending)
    if type(result) ~= "table" or type(result.profiles) ~= "table" or type(result.gear) ~= "table" then
        return nil, "incomplete_account_snapshot"
    end
    local all, by_id, equipped_by_mk = {}, {}, {}
    local no_preset_data = 0
    for _, profile in ipairs(result.profiles) do
        local character_id = profile and (profile.character_id or profile.characterId)
        if character_id then
            character_id = tostring(character_id)
            local equipped, presets_ok, favorites = read_equipped_ids(profile)
            if not presets_ok then no_preset_data = no_preset_data + 1 end
            local inventory = build_inventory(curio_store, result, character_id)
            local archetype = profile.archetype
            archetype = type(archetype) == "table" and archetype.name or archetype
            for _, entry in ipairs(inventory and inventory.all or {}) do
                local item = entry.item
                local id = tostring(entry.gear_id)
                local power = displayed_power(item)
                if weapon(item) and power and not (pending and pending[id]) then
                    local current = {
                        gear_id = id, character_id = character_id, item = item,
                        profile = profile, archetype = archetype, power = power,
                        rarity = tonumber(item.rarity) or 0, template = item.weapon_template,
                        equipped = equipped[id] == true, presets_verified = presets_ok,
                        favorite_verified = type(favorites)=='table',
                        favorite = type(favorites)=='table' and favorites[id]==true or nil,
                        -- A nil verdict is NOT a negative GodRoll verdict.
                        verdict_verified = type(entry.verdict)=='table',
                        strict_godroll = type(entry.verdict) == "table"
                            and entry.verdict.status == "god" and tonumber(entry.verdict.matched_index) == 1,
                        alternative_godroll = type(entry.verdict)=='table'
                            and entry.verdict.status=='god' and tonumber(entry.verdict.matched_index) ~= 1,
                        projected_godroll = type(entry.verdict)=='table' and entry.verdict.better_mark~=nil,
                        saved_loadout = equipped[id] == true,
                        donor = type(entry.verdict)=='table' and entry.verdict.better_mark~=nil,
                        pending_replacement = pending and pending[id]==true or false,
                    }
                    current.tier = tier_for(provider, current)
                    all[#all + 1] = current
                    by_id[id] = current
                    if current.equipped then
                        local by_mark = equipped_by_mk[character_id] or {}
                        equipped_by_mk[character_id] = by_mark
                        if type(current.template) == "string" then by_mark[current.template] = true end
                    end
                end
            end
        end
    end
    return { all = all, by_id = by_id, equipped_by_mk = equipped_by_mk, preset_gaps = no_preset_data }
end

local function eligible(snapshot_data, phase)
    local out = {}
    local best_by_mark = {}
    local canonical=canonical_ids46(snapshot_data)
    for _, e in ipairs(snapshot_data.all) do
        -- Never craft non-GodRoll weapons, including those in an active/saved preset.
        -- Exact Mk, BestDump #1 is required in every phase; unknown verdict = skip.
        if canonical[e.gear_id] and e.power >= MIN_POWER and weapon(e.item) and e.strict_godroll == true then
            if (phase == "equipped" or phase == "equipped_high") and e.equipped then
                out[#out + 1] = e
            elseif (phase == "checkpoint" or phase == "inventory") and not e.equipped and e.strict_godroll and e.presets_verified
                and type(e.template) == "string"
                and not (snapshot_data.equipped_by_mk[e.character_id] or {})[e.template] then
                local mark = e.character_id .. ":" .. e.template
                if best_copy(e, best_by_mark[mark]) then best_by_mark[mark] = e end
            end
        end
    end
    if phase == "checkpoint" or phase == "inventory" then
        for _, e in pairs(best_by_mark) do out[#out + 1] = e end
    end
    table.sort(out, higher_priority)
    return out
end

local function validate_costs(raw)
    if type(raw) ~= "table" or #raw == 0 then return nil end
    local sum = { credits = 0, plasteel = 0, diamantine = 0 }
    for _, c in ipairs(raw) do
        if type(c) ~= "table" or sum[c.type] == nil then return nil end
        local value = finite(c.amount)
        if not value or value < 0 then return nil end
        sum[c.type] = sum[c.type] + value
    end
    return sum
end

local function can_spend(wallet, total)
    if type(wallet) ~= "table" or type(total) ~= "table" then return false end
    for kind, minimum in pairs(FLOOR) do
        local balance, cost = finite(wallet[kind]), finite(total[kind])
        if not balance or not cost or cost < 0 or balance - cost < minimum then return false end
    end
    return true
end

local function max_available_power(mastery_data)
    if type(mastery_data) ~= "table" or not next(mastery_data) then return nil, nil end
    local ok_current, current = pcall(Mastery.get_current_expertise_cap, mastery_data)
    local ok_max, maximum = pcall(Mastery.get_max_expertise_cap, mastery_data)
    current = ok_current and finite(current) or nil
    maximum = ok_max and finite(maximum) or nil
    local ok_game, game_max = pcall(Items.max_expertise_level)
    game_max = ok_game and finite(game_max) or 500
    if not current or not maximum or maximum <= 0 or not game_max then return nil, nil end
    -- Future game releases may raise the weapon cap above 500.
    return current, math.max(game_max, maximum)
end

local function empowerment_costs(item, from, target, mastery_cap, ultimate)
    -- Native Hadron calculation: +10 displayed Power == +1 internal Expertise;
    -- startCost keys are the floor of internal Expertise to a multiple of ten.
    local recipes = MechanicusSettings and MechanicusSettings.recipes
    local recipe = recipes and recipes.upgrade_expertise
    if not recipe or type(recipe.get_costs) ~= "function" then return nil end
    local ok, raw = pcall(recipe.get_costs, { item = item }, {
        expertise_data = { start = from, current = target,
            max_available = mastery_cap, max = ultimate }
    })
    return ok and validate_costs(raw) and raw or nil
end

local function rarity_costs(item)
    local recipes = CraftingSettings and CraftingSettings.recipes
    local recipe = recipes and recipes.upgrade_item
    if not recipe or type(recipe.is_valid_item) ~= "function" or type(recipe.get_costs) ~= "function" then return nil end
    local valid, allowed = pcall(recipe.is_valid_item, item)
    if not valid or allowed ~= true then return nil end
    local ok, costs = pcall(recipe.get_costs, { item = item })
    return ok and validate_costs(costs) and costs or nil
end

-- Distinguish real context/character loss from authority revocation. The
-- combined legacy STOP obscured stable hub failures in the 17 Nov LIVE log.
local function context_invalid_reason(mod,token,deps,starting_character)
    if type(deps)~="table" or type(deps.context_is_current)~="function" then
        return "ACCOUNT_AUTHORITY_UNAVAILABLE"
    end
    local ok,valid=pcall(deps.context_is_current,mod,token)
    if not ok or valid~=true then return "CONTEXT_CHANGED" end
    local character_ok,character=pcall(deps.current_character_id)
    if not character_ok or character==nil then return "CHARACTER_CONTEXT_UNAVAILABLE" end
    if tostring(character)~=starting_character then return "CHARACTER_CHANGED" end
    if type(deps.continue_authorized)=="function" then
        local authority_ok,authority=pcall(deps.continue_authorized,mod,token)
        if not authority_ok then return "ACCOUNT_AUTHORITY_UNAVAILABLE" end
        if authority~=true then return "ACCOUNT_AUTHORITY_REVOKED" end
    end
    return nil
end
local function check_context(mod,token,deps,starting_character)
    return context_invalid_reason(mod,token,deps,starting_character)==nil
end

-- Operates only on a current server-backed gear ID. A saved preset is not
-- edited: empowering an item leaves the gear ID stable in every referencing set.
local function run_batch(mod, token, curio_store, deps)
    if not mod or mod:get("automatic_curio_godroll_auto_empower") ~= true then
        return Promise.resolved({ steps = 0, disabled = true })
    end
    -- Only the verified, settled store purchase queue or the expressly
    -- authorized consumed-rotation HUB lane can set this flag.  The normal
    -- cleanup-only/external reward pass never enables Weapon107.
    if deps.purchase_phase_complete ~= true then
        status130(mod, "SKIP reason=purchase_phase_pending")
        return Promise.resolved({ steps = 0, purchase_phase_pending = true })
    end
    status130(mod, "START mode=owned_strict_godroll reserve=150000/2500/2500 H40="
        .. tostring(mod:get("h40_auto_craft117_enabled") == true))
    local starting_character = tostring(deps.current_character_id() or "")
    if starting_character == "" then return Promise.resolved({ steps = 0, missing_character = true }) end
    local provider = tier_source()
    local budget = 0
    local failures = {}
    local halt_reason = nil
    local summary = { steps = 0, equipped = 0, checkpoint = 0, inventory = 0,
        deferred = 0, reserve_deferred = 0, mastery_deferred = 0,
        h40_deferred = 0, inventory_deferred = false, checkpoint_results={},deferred_gear_ids34={},
        tier_source = provider and "god_stat_checker" or "power_only" }
    local function log(message)
        if type(deps.log_diagnostic) == "function" then
            deps.log_diagnostic(mod, "[WEAPON107] " .. tostring(message))
        end
    end
    local function fresh_snapshot()
        if not check_context(mod, token, deps, starting_character) then
            return Promise.resolved(nil, "context_changed")
        end
        return deps.fetch_all_profiles():next(function(result)
            if not check_context(mod, token, deps, starting_character) then return nil, "context_changed" end
            return snapshot(result, curio_store, deps.build_inventory, provider, deps.pending_weapon_targets())
        end)
    end
    local mastery_cache = {}
    local function mastery_for(pattern)
        if type(pattern) ~= "string" or pattern == "" then return Promise.resolved(nil) end
        if mastery_cache[pattern] ~= nil then return Promise.resolved(mastery_cache[pattern]) end
        return deps.get_mastery(pattern):next(function(data)
            if type(data) ~= "table" or not next(data) then return nil end
            mastery_cache[pattern] = data
            return data
        end):catch(function() return nil end)
    end
    local function step_on_item(candidate, phase)
        local id, character_id = candidate.gear_id, candidate.character_id
        if (phase == "equipped_high" or phase == "inventory")
          and mod:get("h40_auto_craft117_enabled") == true then
            local H40 = mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117")
            if not H40.is_ready_for_empower(mod, id, candidate.item) then
                return Promise.resolved("h40_2plus2_pending")
            end
        end
        local function next_step()
            if halt_reason then return Promise.resolved(halt_reason) end
            if budget >= MAX_OPERATIONS_PER_PASS then return Promise.resolved("pass_limit") end
            return fresh_snapshot():next(function(state, failure)
                if not state then return failure or "snapshot_missing" end
                local item = state.by_id[id]
                if not item or item.character_id ~= character_id or not weapon(item.item) then return "item_changed" end
                if item.power < MIN_POWER then return "below_minimum" end
                if item.strict_godroll ~= true then return "not_strict_godroll" end
                if not canonical_ids46(state)[id] then return "surplus_canonical46" end
                if (phase == "equipped_high" or phase == "inventory")
                  and mod:get("h40_auto_craft117_enabled") == true then
                    local H40=mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117")
                    if not H40.is_ready_for_empower(mod, id, item.item) then return "h40_2plus2_changed" end
                end
                if (phase == "equipped" or phase == "equipped_high") and not item.equipped then return "not_equipped" end
                if (phase == "checkpoint" or phase == "inventory") and (item.equipped or not item.strict_godroll or not item.presets_verified
                    or (state.equipped_by_mk[character_id] or {})[item.template]) then
                    return "no_longer_eligible"
                end
                return mastery_for(item.item.parent_pattern):next(function(data)
                    local mastery_cap, ultimate = max_available_power(data)
                    if not mastery_cap or not ultimate then return "mastery_unavailable" end
                    if item.power >= ultimate and item.rarity >= 5 then return "done" end
                    local stage_target = (phase == "checkpoint" or phase == "equipped") and math.min(CHECKPOINT, ultimate) or ultimate
                    if item.power >= stage_target then
                        -- Checkpoint has no empowerment to perform, but Consecrate
                        -- must still happen before the later 500+ pass.
                        if item.rarity >= 5 then return "done" end
                    end
                    local costs, method, args, before
                    if item.rarity < 5 then
                        costs = rarity_costs(item.item)
                        method = "upgrade_weapon_rarity"
                        before = item.rarity
                        args = { id, costs }
                    else
                        local multiplier_ok, multiplier = pcall(Items.get_expertise_multiplier)
                        multiplier = multiplier_ok and finite(multiplier) or nil
                        if not multiplier or multiplier <= 0 then return "multiplier_unavailable" end
                        local target = math.min(item.power + multiplier, stage_target, mastery_cap)
                        if target <= item.power then return "mastery_cap" end
                        costs = empowerment_costs(item.item, item.power, target, mastery_cap, ultimate)
                        method = "add_weapon_expertise"
                        before = item.power
                        args = { id, target / multiplier, costs }
                    end
                    local amounts = validate_costs(costs)
                    if not amounts then return "cost_unavailable" end
                    return deps.combined_wallets():next(function(wallet)
                        if not check_context(mod, token, deps, starting_character) then return "context_changed" end
                        if not can_spend(wallet, amounts) then
                            summary.reserve_observations=summary.reserve_observations or {}
                            local observation={gear_id=id,character=character_id,phase=phase,
                                operation=method,category='CURRENCY_SPENDING_OPERATION',wallet={},cost={},floor={}}
                            for kind,minimum in pairs(FLOOR) do
                                observation.wallet[kind]=finite(wallet and wallet[kind])
                                observation.cost[kind]=amounts[kind]
                                observation.floor[kind]=minimum
                                log(string.format('RESERVE31 gear_id=%s phase=%s currency=%s wallet=%s cost=%s floor=%s',
                                    id,phase,kind,tostring(observation.wallet[kind]),tostring(amounts[kind]),tostring(minimum)))
                            end
                            summary.reserve_observations[#summary.reserve_observations+1]=observation
                            return "reserve"
                        end
                        local crafting = Managers and Managers.data_service and Managers.data_service.crafting
                        if not crafting or type(crafting[method]) ~= "function" then return "crafting_api_missing" end
                        -- Verify the same gear owner, rarity/Power and role before POST.
                        return fresh_snapshot():next(function(confirm)
                            local check = confirm and confirm.by_id[id]
                            if not check or check.character_id ~= character_id
                                or check.strict_godroll ~= true
                                or not canonical_ids46(confirm)[id]
                                or check.power ~= item.power or check.rarity ~= item.rarity
                                or ((phase == "equipped" or phase == "equipped_high") and not check.equipped)
                                or ((phase == "checkpoint" or phase == "inventory") and (check.equipped or not check.strict_godroll
                                    or not check.presets_verified or (confirm.equipped_by_mk[character_id] or {})[check.template])) then
                                return "changed_before_post"
                            end
                            if not check_context(mod, token, deps, starting_character) then return "context_changed" end
                            if (phase == "equipped_high" or phase == "inventory")
                              and mod:get("h40_auto_craft117_enabled") == true then
                                local H40=mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117")
                                if not H40.is_ready_for_empower(mod, id, check.item) then return "h40_changed_before_post" end
                            end
                            return deps.call_method(crafting, crafting[method], unpack_args(args)):next(function()
                                deps.refresh_after_mutation()
                                return fresh_snapshot():next(function(after)
                                    local checked = after and after.by_id[id]
                                    local confirmed = checked and checked.character_id == character_id and
                                        (method == "upgrade_weapon_rarity" and checked.rarity > before
                                            or method == "add_weapon_expertise" and checked.power > before)
                                    if not confirmed then
                                        halt_reason = "readback_unconfirmed"
                                        return halt_reason
                                    end
                                    budget = budget + 1
                                    summary.steps = budget
                                    if phase == "equipped" or phase == "equipped_high" then summary.equipped = summary.equipped + 1
                                    elseif phase == "checkpoint" then summary.checkpoint = summary.checkpoint + 1
                                    else summary.inventory = summary.inventory + 1 end
                                    log(string.format("%s char=%s Mk=%s power=%d->%d rarity=%d->%d cost=%d/%d/%d floor=150000/2500/2500",
                                        phase, character_id, tostring(item.template), item.power, checked.power,
                                        item.rarity, checked.rarity, amounts.credits, amounts.plasteel, amounts.diamantine))
                                    return next_step()
                                end)
                            end):catch(function(error)
                                -- A rejected promise can mean the POST reached the backend.
                                -- Do not dispatch another account mutation in this batch.
                                halt_reason = "backend_result_uncertain"
                                log("crafting stopped " .. tostring(id) .. " " .. tostring(error))
                                return halt_reason
                            end)
                        end)
                    end)
                end)
            end)
        end
        return next_step():next(function(reason)
            if reason == "reserve" then summary.reserve_deferred = summary.reserve_deferred + 1 end
            if reason == "mastery_cap" or reason == "mastery_unavailable" then
                summary.mastery_deferred = summary.mastery_deferred + 1
            end
            if reason == "h40_2plus2_pending" or reason == "h40_2plus2_changed"
                or reason == "h40_changed_before_post" then
                summary.h40_deferred = summary.h40_deferred + 1
            end
            if reason ~= "done" and reason ~= "pass_limit" and reason ~= "context_changed" then
                summary.deferred = summary.deferred + 1
                summary.deferred_gear_ids34[id]=true
                if not failures[id .. ":" .. phase] then
                    failures[id .. ":" .. phase] = true
                    log(string.format("deferred gear_id=%s phase=%s Mk=%s char=%s Power=%d rarity=%s reason=%s",
                        id,phase,tostring(candidate.template),character_id,candidate.power,tostring(candidate.rarity),tostring(reason)))
                end
            end
            return reason
        end):catch(function(error)
            summary.deferred = summary.deferred + 1
            summary.deferred_gear_ids34[id]=true
            halt_reason = halt_reason or "unexpected_step_error"
            log("deferred phase=" .. tostring(phase) .. " ID=" .. tostring(id) .. " exception=" .. tostring(error))
            return "error"
        end)
    end
    local function run_phase(phase)
        return fresh_snapshot():next(function(state, reason)
            if not state then
                status130(mod, "SKIP phase=" .. tostring(phase) .. " reason=snapshot_unavailable:" .. tostring(reason))
                return
            end
            local candidates = eligible(state, phase)
            summary.total_items = #state.all
            local strict, powered = 0, 0
            for _, e in ipairs(state.all) do
                if e.strict_godroll == true then
                    strict = strict + 1
                    if e.power >= MIN_POWER then powered = powered + 1 end
                end
            end
            status130(mod, string.format("PHASE phase=%s candidates=%d total=%d strict=%d power_eligible=%d preset_gaps=%d",
                phase, #candidates, #state.all, strict, powered, state.preset_gaps or 0))
            log(string.format("phase=%s candidates=%d tier=%s preset_gaps=%d", phase,
                #candidates, summary.tier_source, state.preset_gaps or 0))
            local chain = Promise.resolved()
            for _, candidate in ipairs(candidates) do
                chain = chain:next(function()
                    if halt_reason or budget >= MAX_OPERATIONS_PER_PASS
                        or not check_context(mod, token, deps, starting_character) then return end
                    return step_on_item(candidate, phase)
                end)
            end
            return chain
        end)
    end
    -- A low-Power qualifying weapon must not be skipped just because a
    -- higher-Power weapon is already able to advance beyond the checkpoint.
    -- Ignore Mastery-locked items whose CURRENT cap is below 400; without
    -- Mastery progress, no legal +10 operation could bring them to 400.
    -- Missing Mastery/snapshot data fail closed instead of bypassing priority.
    local function checkpoint_cleared()
        return fresh_snapshot():next(function(state)
            if not state then return false end
            local remaining = eligible(state, "checkpoint")
        for _, equipped in ipairs(eligible(state, "equipped")) do remaining[#remaining+1] = equipped end
            local sequence = Promise.resolved(true)
            for _, entry in ipairs(remaining) do
                if entry.power < CHECKPOINT then
                    sequence = sequence:next(function(cleared)
                        return mastery_for(entry.item.parent_pattern):next(function(data)
                            local cap = max_available_power(data)
                            local why=not cap and 'MASTERY_DATA_UNAVAILABLE'
                                or cap<CHECKPOINT and 'NO_LEGAL_CHECKPOINT_BELOW_NATIVE_CAP'
                                or 'CHECKPOINT_EMPOWER_NOT_COMPLETED'
                            summary.checkpoint_results[#summary.checkpoint_results+1]={
                                gear_id=entry.gear_id,character=entry.character_id,power=entry.power,rarity=entry.rarity,
                                exact_mk=entry.template,godroll_status='STRICT_GODROLL',mastery_cap=cap,
                                native_eligibility=cap and cap>entry.power or false,checkpoint_reason=why,
                                pending_owner=cap and cap<CHECKPOINT and 'NONE' or 'WEAPON_EMPOWER',
                                safe_next_action=cap and cap<CHECKPOINT and 'MASTERY_EVALUATION' or 'READ_AND_RECONCILE'}
                            log(string.format('CHECKPOINT31 gear_id=%s character=%s power=%s rarity=%s mk=%s cap=%s reason=%s',
                                tostring(entry.gear_id),tostring(entry.character_id),tostring(entry.power),
                                tostring(entry.rarity),tostring(entry.template),tostring(cap),why))
                            return cleared and cap~=nil and cap<CHECKPOINT
                        end):catch(function()
                            summary.checkpoint_results[#summary.checkpoint_results+1]={gear_id=entry.gear_id,
                                checkpoint_reason='MASTERY_READ_FAILED',safe_next_action='READ_ONLY_RETRY'}
                            return false
                        end)
                    end)
                end
            end
            return sequence
        end):catch(function() return false end)
    end
    return run_phase("equipped"):next(function()
        if not halt_reason and budget < MAX_OPERATIONS_PER_PASS
            and check_context(mod, token, deps, starting_character) then return run_phase("checkpoint") end
    end):next(function()
        if halt_reason or budget >= MAX_OPERATIONS_PER_PASS
            or not check_context(mod, token, deps, starting_character) then return end
        local function advance_after_h40()
            return checkpoint_cleared():next(function(cleared)
                if not cleared then
                    summary.inventory_deferred=true
                    log("Empower >400 deferred until equipped and inventory checkpoints")
                    return
                end
                return run_phase("equipped_high"):next(function()
                    if not halt_reason and budget < MAX_OPERATIONS_PER_PASS
                        and check_context(mod, token, deps, starting_character) then return run_phase("inventory") end
                end)
            end)
        end
        if mod:get("h40_auto_craft117_enabled") ~= true then return advance_after_h40() end
        local H40=mod:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117")
        return H40.run(mod,token,{
            fresh_snapshot=fresh_snapshot, get_mastery=deps.get_mastery,
            current_character_id=deps.current_character_id,
            context_is_current=deps.context_is_current,
            combined_wallets=deps.combined_wallets,
            call_method=deps.call_method,
            refresh_after_mutation=deps.refresh_after_mutation,
        }):next(function(h40_summary)
            summary.h40=h40_summary
            if not h40_summary or h40_summary.blocked then
                summary.inventory_deferred=true
                log("H40 2+2/Mastery failed closed; Empower >400 deferred")
                return
            end
            return advance_after_h40()
        end)
    end):next(function()
        summary.distinct_deferred34=0
        for _ in pairs(summary.deferred_gear_ids34) do summary.distinct_deferred34=summary.distinct_deferred34+1 end
        status130(mod,string.format('DEFERRALS34 attempts=%d distinct_gear=%d',summary.deferred,summary.distinct_deferred34))
        summary.fatal_reason = halt_reason
        summary.interrupted = not check_context(mod, token, deps, starting_character)
        status130(mod, string.format("SUMMARY steps=%d equipped=%d checkpoint=%d inventory=%d deferred=%d h40_blocked=%s inventory_deferred=%s",
            budget, summary.equipped, summary.checkpoint, summary.inventory, summary.deferred,
            tostring(summary.h40 and summary.h40.blocked == true), tostring(summary.inventory_deferred == true)))
        log(string.format("completed steps=%d equipped=%d checkpoint=%d inventory=%d deferred=%d tier=%s",
            budget, summary.equipped, summary.checkpoint, summary.inventory, summary.deferred, summary.tier_source))
        return summary
    end):catch(function(error)
        status130(mod, "STOP reason=unexpected_error; crafting deferred")
        log("account-wide weapon pass stopped safely: " .. tostring(error))
        summary.failed = true
        summary.fatal_reason = "unexpected_batch_error"
        return summary
    end)
end

-- HOTFIX146 MASTERY-LAST: this runner drains NORMAL operations only. No
-- H40 fodder purchase / preparation / sacrifice is called from any batch.
-- The lifecycle's final phase barrier owns the single Mastery entry point.
-- HOTFIX131: finish the whole eligible account queue in serialized batches.
-- Never open the Armoury, reissue a POST with uncertain result or bypass a
-- resource/Mastery/H40 gate. Each batch re-reads live gear, costs and wallets.
function Weapon107.run(mod, token, curio_store, deps)
    if not mod or mod:get("automatic_curio_godroll_auto_empower") ~= true
        or not deps or deps.purchase_phase_complete ~= true then
        return run_batch(mod, token, curio_store, deps or {})
    end
    local original_character = tostring(deps.current_character_id() or "")
    if original_character == "" then
        return Promise.resolved({steps=0, missing_character=true})
    end
    local combined = {
        steps=0, equipped=0, checkpoint=0, inventory=0, deferred=0,
        reserve_deferred=0, mastery_deferred=0, h40_deferred=0,
        batches=0, h40={trait_posts=0, mastery_posts=0},deferred_gear_ids34={},
        global_mastery={writes=0,fodder=0,deferred=0},checkpoint_results={},reserve_observations={},
    }
    local idle_batches = 0
    local sweep_blocking31=0
    local sweep_uncertain31=0
    local function emit(message)
        if type(mod.info) == "function" then mod:info("[WEAPON131] " .. message) end
    end
    local function stop(reason)
        combined.stop_reason = reason
        combined.stop_code = reason=='no_further_eligible_confirmed_operations' and 'STOP_NO_ACTIONABLE_WORK'
            or reason=='reserve_reached_or_next_native_cost_unaffordable' and 'STOP_CURRENCY_RESERVE'
            or (reason=='backend_result_uncertain' or reason=='readback_unconfirmed' or sweep_uncertain31>0) and 'STOP_UNCERTAIN_TRANSACTION'
            or reason=='h40_2plus2_or_mastery_pending' and 'STOP_REAL_PENDING'
            or reason=='NORMAL_PHASE_DISABLED' and 'STOP_RUNTIME_SETTINGS_DISABLED'
            or 'STOP_NATIVE_NOT_READY'
        -- This bit is authoritative only for a completely drained normal
        -- queue. Reserve/UNKNOWN/batch-interruption never authorize Mastery.
        combined.normal_batches_drained = reason == "no_further_eligible_confirmed_operations"
        -- This is only a report of dependency separation. The lifecycle still
        -- revalidates its own account lease, protections and native readbacks.
        combined.independent_free_cleanup_not_blocked_by_reserve31 = combined.stop_code=='STOP_CURRENCY_RESERVE'
        combined.distinct_deferred34=0
        for _ in pairs(combined.deferred_gear_ids34) do combined.distinct_deferred34=combined.distinct_deferred34+1 end
        emit(string.format('DEFERRALS34 attempts=%d distinct_gear=%d',combined.deferred,combined.distinct_deferred34))
        Weapon107.last_report31=combined
        emit(string.format("STOP reason=%s batches=%d steps=%d h40_traits=%d h40_mastery=%d",
            tostring(reason), combined.batches, combined.steps,
            combined.h40.trait_posts, combined.h40.mastery_posts))
        return combined
    end
    local function valid()
        return mod:get("automatic_curio_godroll_auto_empower") == true
            and check_context(mod, token, deps, original_character)
    end
    local function next_batch()
        local reason=context_invalid_reason(mod,token,deps,original_character)
        if mod:get("automatic_curio_godroll_auto_empower")~=true then reason="NORMAL_PHASE_DISABLED" end
        if reason then return Promise.resolved(stop(reason)) end
        local sequence = combined.batches + 1
        emit(string.format("BATCH_START index=%d total_steps=%d", sequence, combined.steps))
        return run_batch(mod, token, curio_store, deps):next(function(batch)
            if type(batch) ~= "table" then return stop("batch_result_unavailable") end
            combined.batches = sequence
            -- Preserve the batch's verified tier-provider provenance in the
            -- public result; do not imply GodStatChecker when it was disabled.
            combined.tier_source = batch.tier_source or combined.tier_source
            for _, key in ipairs({"steps", "equipped", "checkpoint", "inventory", "deferred",
                "reserve_deferred", "mastery_deferred", "h40_deferred"}) do
                combined[key] = combined[key] + (tonumber(batch[key]) or 0)
            end
            for id in pairs(batch.deferred_gear_ids34 or {}) do combined.deferred_gear_ids34[id]=true end
            combined.h40.trait_posts = combined.h40.trait_posts +
                (tonumber(batch.h40 and batch.h40.trait_posts) or 0)
            combined.h40.mastery_posts = combined.h40.mastery_posts +
                (tonumber(batch.h40 and batch.h40.mastery_posts) or 0)
            combined.inventory_deferred = batch.inventory_deferred == true
            for _,row in ipairs(batch.checkpoint_results or {})do combined.checkpoint_results[#combined.checkpoint_results+1]=row end
            for _,row in ipairs(batch.reserve_observations or {})do combined.reserve_observations[#combined.reserve_observations+1]=row end
            if batch.h40 then
                for _,key in ipairs({'completed_count','not_applicable_count','not_actionable_count','actionable_pending_count',
                    'uncertain_transaction_count','waiting_native_ack_count','missing_required_data_count','protected_count','failed_count','blocking_count'})do
                    combined.h40[key]=(combined.h40[key] or 0)+(tonumber(batch.h40[key]) or 0)
                end
                -- Retain blockers from the ENTIRE cursor sweep, not only the
                -- last 96 items. This cannot discard a first-page uncertainty.
                sweep_blocking31=sweep_blocking31+(tonumber(batch.h40.blocking_count) or tonumber(batch.h40.deferred) or 0)
                sweep_uncertain31=sweep_uncertain31+(tonumber(batch.h40.uncertain_transaction_count) or 0)
            end
            local craft_writes = tonumber(batch.steps) or 0
            local trait_writes = tonumber(batch.h40 and batch.h40.trait_posts) or 0
            local mastery_writes = tonumber(batch.h40 and batch.h40.mastery_posts) or 0
            local progress = craft_writes + trait_writes + mastery_writes
            emit(string.format("BATCH_END index=%d craft=%d h40_traits=%d h40_mastery=%d total_steps=%d",
                sequence, craft_writes, trait_writes, mastery_writes, combined.steps))
            if batch.failed or batch.fatal_reason then
                combined.failed = true
                return stop(batch.fatal_reason or "batch_failed")
            end
            if batch.h40 and batch.h40.blocked then
                combined.h40.blocked = true
                return stop("h40_blocked:" .. tostring(batch.h40.reason or "unknown"))
            end
            if batch.interrupted or not valid() then
                combined.interrupted=true
                local reason=context_invalid_reason(mod,token,deps,original_character)
                return stop(reason or "NORMAL_PHASE_INTERRUPTED")
            end
            if progress > 0 then
                idle_batches = 0
                sweep_blocking31=0
                sweep_uncertain31=0
                emit(string.format("RESUME reason=confirmed_progress next_batch=%d", sequence + 1))
                return next_batch()
            end
            -- H40 uses a saved scan cursor and sees at most 96 weapons per
            -- batch. Make a bounded full cursor sweep even when the first
            -- chunk is already correct, or later UUIDs could be skipped.
            if mod:get("h40_auto_craft117_enabled") == true and batch.h40
                and (tonumber(batch.h40.items) or 0) > 0 then
                idle_batches = idle_batches + 1
                local total_items = tonumber(batch.total_items) or 0
                local full_sweep = math.max(1, math.ceil(total_items / H40_SCAN_ITEMS_PER_BATCH))
                if idle_batches < full_sweep then
                    emit(string.format("RESUME reason=h40_cursor_scan next_batch=%d idle=%d/%d",
                        sequence + 1, idle_batches, full_sweep))
                    return next_batch()
                end
            end
            if (tonumber(batch.reserve_deferred) or 0) > 0 then
                return stop("reserve_reached_or_next_native_cost_unaffordable")
            end
            if (tonumber(batch.h40_deferred) or 0) > 0
                or sweep_blocking31 > 0 then
                return stop("h40_2plus2_or_mastery_pending")
            end
            if (tonumber(batch.mastery_deferred) or 0) > 0 then
                return stop("mastery_cap_or_mastery_data_unavailable")
            end
            return stop("no_further_eligible_confirmed_operations")
        end):catch(function(error)
            combined.failed = true
            emit("ERROR " .. tostring(error))
            return stop("unexpected_scheduler_error")
        end)
    end
    return next_batch()
end

-- HOTFIX126: read-only account snapshot reusable by the early Mastery
-- stage after Curio maintenance. Does not require Auto-Empower to be ON.
function Weapon107.mastery_snapshot(curio_store, profiles_result, build_inventory, pending)
    return snapshot(profiles_result,curio_store,build_inventory,nil,pending)
end

Weapon107._test = {
    context_invalid_reason=context_invalid_reason,
    higher_priority = higher_priority, best_copy = best_copy,
    eligible = eligible, snapshot = snapshot,
    validate_costs = validate_costs, can_spend = can_spend,
    displayed_power = displayed_power, max_available_power = max_available_power,
    empowerment_costs = empowerment_costs,
}
return Weapon107
