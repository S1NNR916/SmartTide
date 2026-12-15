-- HOTFIX111: Passive, per-transaction crafting audit. This module never calls
-- a backend endpoint, changes a wallet, modifies gear, or replaces a Promise.
-- It observes the native CraftingService promise without returning the child.
-- All native purchase/Curio/GodRoll/AutoCrafter policies remain authoritative.
local Audit = {}
Audit.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
local installed = false
local counter = 0
local owner_mod = nil
-- A per-transaction audit does not own an account-wide materialized index.
-- In uncached native mode only, observe the last exact response weakly;
-- never retain its raw graph or scan it. Real mutations invalidate that witness.
local weak_response81=setmetatable({},{__mode="v"})
local scope81=nil
local epoch81,read_sequence81=0,0
local function count81(key)
    local stats=owner_mod and owner_mod._bi_performance74
    if stats then stats[key]=(stats[key] or 0)+1 end
end
local function invalidate81()
    epoch81=epoch81+1;weak_response81[1]=nil;scope81=nil
    count81("craft_audit_invalidations81")
end
local function current_scope81(service)
    local m=Managers;local backend=m and m.backend;local save=m and m.save
    if not service or service~=(m and m.data_service and m.data_service.gear) or not backend or not save then return end
    local saved,account,_,_,auth=Audit.native85.account_scope85()
    if not account then return end
    local ok,version=pcall(require("scripts/backend/master_items").get_cached_version)
    if not ok or version==nil then return end
    return setmetatable({service,backend,save,account,saved,version,rawget(_G,"BACKEND_ENV"),auth,epoch=epoch81},{__mode="v"})
end
local function scope_matches81(a,b)
    if not a or not b or a.epoch~=b.epoch then return false end
    for i=1,8 do if a[i]~=b[i] then return false end end
    return a[1]~=nil and a[2]~=nil and a[3]~=nil
end
local totals = {
    acknowledged = 0, rejected = 0, unconfirmed = 0,
    cost_known = 0, cost_unknown = 0,
    credits = 0, plasteel = 0, diamantine = 0,
}

local OPERATIONS = {
    add_weapon_expertise = { name = "EMPOWER", cost = 3, target = 2 },
    upgrade_weapon_rarity = { name = "CONSECRATE_WEAPON", cost = 2 },
    replace_perk_in_weapon = { name = "REFINE_PERK", cost = 4, slot = 2, trait = 3, tier = 5, kind = "perks" },
    replace_trait_in_weapon = { name = "REBLESS", cost = 5, slot = 2, trait = 3, tier = 4, kind = "traits" },
    upgrade_gadget_rarity = { name = "CONSECRATE_CURIO", cost = 2 },
    reroll_perk_in_item = { name = "REROLL_PERK", cost = 4, slot = 2, kind = "perks" },
    extract_trait_from_weapon = { name = "EXTRACT_TRAIT", cost = 3, slot = 2 },
    extract_weapon_mastery = { name = "EXTRACT_MASTERY" },
}

local function log(line)
    if owner_mod and type(owner_mod.info) == "function" then
        pcall(owner_mod.info, owner_mod, "%s", "[CraftAudit111] " .. tostring(line))
    end
end

local function text_value(value)
    if value == nil then return "?" end
    local value_type = type(value)
    if value_type ~= "string" and value_type ~= "number" and value_type ~= "boolean" then return "?" end
    local plain = tostring(value):gsub("[\r\n\t]", " ")
    if #plain > 130 then return plain:sub(1, 130) .. "~" end
    return plain
end

local function error_text(err)
    if type(err) == "table" then
        local id = err.code or err.errorCode
        local message = err.description or err.message or err.error or err.detail
        return "code=" .. text_value(id) .. " msg=" .. text_value(message)
    end
    return text_value(err)
end

local function numeric(value)
    local n = tonumber(value)
    return n and n == n and n ~= math.huge and n ~= -math.huge and n or nil
end

local function quote_cost(raw)
    if type(raw) ~= "table" or #raw < 1 then return nil end
    local result = { credits = 0, plasteel = 0, diamantine = 0 }
    for i = 1, #raw do
        local row = raw[i]
        local amount = type(row) == "table" and numeric(row.amount) or nil
        local unit = type(row) == "table" and row.type or nil
        if not amount or amount < 0 or amount % 1 ~= 0 or type(unit) ~= "string" then return nil end
        if result[unit] == nil then return nil end
        result[unit] = result[unit] + amount
    end
    return result
end

local function cost_string(value)
    if not value then return "?/?/?" end
    return string.format("%d/%d/%d", value.credits or 0, value.plasteel or 0, value.diamantine or 0)
end

local function merged_item_from_raw(raw)
    -- Do not call MasterItems.get_item_instance here: its override validation
    -- can modify the supplied raw gear. Use a shallow, READ-ONLY projection.
    if type(raw) ~= "table" then return nil end
    local mdi = raw.masterDataInstance
    if type(mdi) ~= "table" then return nil end
    local master = nil
    local ok, module = pcall(require, "scripts/backend/master_items")
    if ok and type(module) == "table" and type(module.get_item) == "function" then
        local found, item = pcall(module.get_item, mdi.id)
        if found and type(item) == "table" then master = item end
    end
    local override = type(mdi.overrides) == "table" and mdi.overrides or {}
    if not master and next(override) == nil then return nil end
    return setmetatable({}, {
        __index = function(_, key)
            if override[key] ~= nil then return override[key] end
            return master and master[key] or nil
        end,
    })
end

local function snapshot(raw)
    if type(raw)~="table" then return nil end
    count81("craft_audit_snapshots81")
    local item = merged_item_from_raw(raw)
    if not item then return nil end
    local power = nil
    local item_type = item.item_type
    if item_type == "WEAPON_MELEE" or item_type == "WEAPON_RANGED" then
        local ok, items = pcall(require, "scripts/utilities/items")
        if ok and type(items) == "table" and type(items.expertise_level) == "function" then
            local success, level = pcall(items.expertise_level, item, true)
            power = success and numeric(level) or nil
        end
    end
    local perks, traits = {}, {}
    for kind, destination in pairs({ perks = perks, traits = traits }) do
        local src = item[kind]
        if type(src) == "table" then
            for i = 1, math.min(#src, 6) do
                local trait = src[i]
                if type(trait) == "table" then
                    destination[i] = { id = trait.id, tier = tonumber(trait.rarity) }
                end
            end
        end
    end
    return {
        name = item.weapon_template or item.name or (raw.masterDataInstance and raw.masterDataInstance.id),
        owner = raw.characterId or raw.character_id,
        power = power, rarity = numeric(item.rarity),
        kind = item_type, perks = perks, traits = traits,
    }
end

local function snapshot_before(gear_id)
    local managers = rawget(_G, "Managers")
    local gear_service = managers and managers.data_service and managers.data_service.gear
    local live_scope=current_scope81(gear_service)
    local server_cache = live_scope and GameParameters and GameParameters.enable_backend_gear_cache and gear_service._cached_gear_list
    local raw = type(server_cache) == "table" and rawget(server_cache,gear_id) or nil
    if not raw and live_scope and not (GameParameters and GameParameters.enable_backend_gear_cache)
        and scope_matches81(scope81,live_scope) then
        local list=weak_response81[1]
        raw=type(list)=="table" and rawget(list,gear_id) or nil
    end
    if type(raw)=="table" and (raw.uuid==nil or raw.uuid==gear_id) then
        local result=snapshot(raw)
        if result then count81("craft_audit_exact_lookup81");return result end
    end
    -- Historical snapshots from another generation are not current metadata.
    count81("craft_audit_unknown81")
end

local function snapshot_after(gear_id, response)
    local values = type(response) == "table" and response.items
    if type(values) ~= "table" then return nil end
    for _, item in pairs(values) do
        if type(item) == "table" then
            local raw = item.gear or item.__gear
            local candidate_id = item.gear_id or item.uuid or item.__gear_id
            if raw and (candidate_id == nil or tostring(candidate_id) == tostring(gear_id)) then
                return snapshot(raw)
            end
        end
    end
    return nil
end

local function wallet_amount(unit)
    local managers = rawget(_G, "Managers")
    local store = managers and managers.data_service and managers.data_service.store
    local method = store and store._find_cached_wallet_by_type
    if type(method) ~= "function" then return nil end
    local ok, wallet = pcall(method, store, unit)
    return ok and wallet and wallet.balance and numeric(wallet.balance.amount) or nil
end

local function wallet_snapshot()
    return {
        credits = wallet_amount("credits"),
        plasteel = wallet_amount("plasteel"),
        diamantine = wallet_amount("diamantine"),
    }
end

local function wallet_delta(before, after)
    local delta = {}
    for _, key in ipairs({ "credits", "plasteel", "diamantine" }) do
        local a, b = before[key], after[key]
        if a == nil or b == nil then return nil end
        delta[key] = a - b
    end
    return delta
end

local function fields_for_change(args, config, before, after)
    local buffer = {}
    if config.target then
        local multiplier = 10
        local ok, items = pcall(require, "scripts/utilities/items")
        if ok and type(items) == "table" and type(items.get_expertise_multiplier) == "function" then
            local good, n = pcall(items.get_expertise_multiplier)
            if good and numeric(n) then multiplier = numeric(n) end
        end
        local target = numeric(args[config.target])
        buffer[#buffer + 1] = "requested_power=" .. text_value(target and target * multiplier)
    end
    if config.slot then buffer[#buffer + 1] = "slot=" .. text_value(args[config.slot]) end
    if config.trait then buffer[#buffer + 1] = "target_trait=" .. text_value(args[config.trait]) end
    if config.tier then buffer[#buffer + 1] = "target_tier=" .. text_value(args[config.tier]) end
    if config.kind and config.slot then
        local slot = tonumber(args[config.slot])
        local old = before and before[config.kind] and before[config.kind][slot]
        local new = after and after[config.kind] and after[config.kind][slot]
        buffer[#buffer + 1] = "trait_before=" .. text_value(old and old.id)
            .. ":" .. text_value(old and old.tier)
        if after then
            buffer[#buffer + 1] = "trait_after=" .. text_value(new and new.id)
                .. ":" .. text_value(new and new.tier)
        end
    end
    return table.concat(buffer, " ")
end

-- Read-only native player profile enrichment.  Never guess the nickname of
-- another operator or reconstruct identity from a gear UUID.
local function known_owner_label(owner_id)
    if owner_id==nil then return nil end
    local managers=rawget(_G,'Managers')
    local pm=managers and managers.player
    if not pm then return nil end
    local player=Audit.native85.local_player85(pm)
    if not player then return nil end
    local profile=player.profile
    if type(profile)=='function' then
        local good, current=pcall(profile,player)
        profile=good and current or nil
    end
    if type(profile)~='table' or tostring(profile.character_id or '')~=tostring(owner_id) then
        return nil
    end
    local nickname=profile.name
    local archetype=profile.archetype
    local class=type(archetype)=='table' and archetype.name or nil
    if type(nickname)~='string' or nickname=='' or type(class)~='string' or class=='' then return nil end
    return nickname..'('..class..')'
end

local function describe(config, args, before, after)
    local item = after or before
    local parts = {
        "gear=" .. (config.name == "EXTRACT_MASTERY" and "N/A" or text_value(args[1])),
        "Mk=" .. text_value(item and item.name),
        "character=" .. text_value(item and item.owner),
        "character_label=" .. text_value(item and known_owner_label(item.owner)),
        "reserve_policy=NOT_OBSERVED_IN_CRAFT_AUDIT",
        "kind=" .. text_value(item and item.kind),
        "power=" .. text_value(before and before.power) .. "->" .. text_value(after and after.power),
        "rarity=" .. text_value(before and before.rarity) .. "->" .. text_value(after and after.rarity),
    }
    if config.name == "EXTRACT_MASTERY" then
        parts[#parts + 1] = "mastery_id=" .. text_value(args[1])
        parts[#parts + 1] = "sacrifice_count=" .. text_value(type(args[2]) == "table" and #args[2] or nil)
    end
    local extra = fields_for_change(args, config, before, after)
    if extra ~= "" then parts[#parts + 1] = extra end
    return table.concat(parts, " ")
end

local function observe(config, args, result, sequence, before, quote, wallet_before)
    if type(result) ~= "table" or type(result.next) ~= "function" then
        log(string.format("id=%d op=%s status=NO_PROMISE %s cost_quote=%s", sequence,
            config.name, describe(config, args, before), cost_string(quote)))
        return
    end
    local ok = pcall(result.next, result, function(response)
        local handled, reason = pcall(function()
            local after = snapshot_after(args[1], response)
            local wallet_after = wallet_snapshot()
            local delta = wallet_delta(wallet_before, wallet_after)
            if config.name == "EXTRACT_MASTERY" then
                local amount = type(response) == "table" and numeric(response.amount) or nil
                local returned = type(response) == "table" and response.gear_ids or nil
                local requested = type(args[2]) == "table" and args[2] or nil
                local receipt = amount and amount > 0 and type(returned) == "table"
                    and requested and #returned == #requested and #requested > 0
                if receipt then
                    for _, id in ipairs(requested) do
                        local found = false
                        for _, returned_id in ipairs(returned) do
                            if tostring(id) == tostring(returned_id) then found = true; break end
                        end
                        if not found then receipt = false; break end
                    end
                end
                if not receipt then
                    totals.unconfirmed = totals.unconfirmed + 1
                    log(string.format("id=%d op=%s status=UNCONFIRMED native_batch_may_swallow_backend_error amount=%s returned=%s requested=%s %s",
                        sequence, config.name, text_value(amount), text_value(type(returned)=="table" and #returned),
                        text_value(type(requested)=="table" and #requested), describe(config, args, before)))
                    return
                end
            end
            totals.acknowledged = totals.acknowledged + 1
            if not after and config.name ~= "EXTRACT_MASTERY" and config.name ~= "EXTRACT_TRAIT" then
                totals.unconfirmed = totals.unconfirmed + 1
            end
            if quote then
                totals.cost_known = totals.cost_known + 1
                totals.credits = totals.credits + (quote.credits or 0)
                totals.plasteel = totals.plasteel + (quote.plasteel or 0)
                totals.diamantine = totals.diamantine + (quote.diamantine or 0)
            else
                totals.cost_unknown = totals.cost_unknown + 1
            end
            log(string.format("id=%d op=%s status=ACK backend_item=%s %s cost_quote=%s cache_delta=%s",
                sequence, config.name, after and "YES" or "NOT_IN_RESPONSE",
                describe(config, args, before, after), cost_string(quote), cost_string(delta)))
        end)
        if not handled then
            log(string.format("id=%d op=%s status=AUDIT_ERROR phase=success reason=%s",
                sequence, config.name, text_value(reason)))
        end
    end, function(err)
        local handled, reason = pcall(function()
            totals.rejected = totals.rejected + 1
            log(string.format("id=%d op=%s status=REJECTED %s cost_quote=%s error=%s",
                sequence, config.name, describe(config, args, before), cost_string(quote), error_text(err)))
        end)
        if not handled then
            log(string.format("id=%d op=%s status=AUDIT_ERROR phase=rejection reason=%s",
                sequence, config.name, text_value(reason)))
        end
    end)
    if not ok then
        log(string.format("id=%d op=%s status=OBSERVER_FAILED original_promise_preserved", sequence, config.name))
    end
end

local function wrap(config, original, service, ...)
    local args = { ... }
    -- The observer cannot prevent or change the native crafting call. Capture
    -- metadata defensively, but always return the EXACT original result.
    local sequence = counter + 1
    counter = sequence
    local before, quote, wallet_before
    local capture_ok = pcall(function()
        before = snapshot_before(tostring(args[1]))
        quote = quote_cost(args[config.cost])
        wallet_before = wallet_snapshot()
    end)
    if not capture_ok then before, quote, wallet_before = nil, nil, {} end
    local result = original(service, ...)
    log(string.format("id=%d op=%s status=START %s cost_quote=%s cost_source=%s",
        sequence, config.name, describe(config, args, before), cost_string(quote),
        quote and "native_argument" or "NOT_PROVIDED"))
    pcall(observe, config, args, result, sequence, before, quote, wallet_before)
    return result
end

function Audit.install(mod)
    if installed then return true end
    if not mod or type(mod.hook) ~= "function" then return false end
    local ok, cls = pcall(require, "scripts/managers/data_service/services/crafting_service")
    if not ok or type(cls) ~= "table" then return false end
    owner_mod = mod
    mod.craft_audit_invalidate81=invalidate81
    local count = 0
    for method, config in pairs(OPERATIONS) do
        if type(cls[method]) == "function" then
            local attached, err = pcall(mod.hook, mod, cls, method, function(original, service, ...)
                return wrap(config, original, service, ...)
            end)
            if attached then
                count = count + 1
            else
                log("installation_error=" .. text_value(err) .. " method=" .. method)
            end
        end
    end
    -- Read-only cache of gear that the native game has already fetched or
    -- created. No extra fetch, and it cannot change any user's equipment.
    local gear_ok, gear_cls = pcall(require, "scripts/managers/data_service/services/gear_service")
    if gear_ok and type(gear_cls) == "table" and type(mod.hook_safe) == "function" then
        if type(gear_cls.fetch_gear) == "function" then
            pcall(mod.hook, mod, gear_cls, "fetch_gear", function(original, service, ...)
                local response = original(service, ...)
                if GameParameters and GameParameters.enable_backend_gear_cache then
                    -- GearService already owns the exact cache. No extra
                    -- Promise consumer and no per-response item projection.
                    count81("craft_audit_cached_fetches81")
                    return response
                end
                local valid,witness=pcall(current_scope81,service)
                if valid and witness and type(response)=="table" and type(response.next)=="function" then
                    read_sequence81=read_sequence81+1
                    local sequence=read_sequence81
                    weak_response81[1]=nil;scope81=nil
                    count81("craft_audit_cacheless_reads81")
                    pcall(response.next,response,function(gear_list)
                        local ok=pcall(function()
                            if sequence==read_sequence81 and type(gear_list)=="table"
                                and scope_matches81(witness,current_scope81(service)) then
                                weak_response81[1]=gear_list;scope81=witness
                                count81("craft_audit_weak_publications81")
                            end
                        end)
                        if not ok then count81("craft_audit_observer_errors81") end
                    end,function() return nil end)
                end
                return response
            end)
        end
    end
    installed = count > 0
    log("installed=" .. tostring(count) .. " native CraftingService methods; read_only_observer=true")
    return installed
end

function Audit.summary()
    -- This is a summary of QUOTED amounts on acknowledged operations, not a
    -- statement of verified backend ledger debits. Unknown costs are counted.
    return string.format("ACK=%d REJECTED=%d UNCONFIRMED=%d with_quote=%d missing_quote=%d quoted_totals_credits_plasteel_diamantine=%d/%d/%d",
        totals.acknowledged, totals.rejected, totals.unconfirmed,
        totals.cost_known, totals.cost_unknown,
        totals.credits, totals.plasteel, totals.diamantine)
end

Audit._test = { snapshot = snapshot, quote_cost = quote_cost, wallet_delta = wallet_delta }
return Audit
