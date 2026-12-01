-- Confirmed Curio Buyer receipts only. Persist before POST; reconcile rarity
-- after interruptions instead of replaying a potentially accepted mutation.
local MasterItems = require("scripts/backend/master_items")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local Consecration = {}
local Reserve124 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124")
local ManualRarity60 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_crafting_policy60")
local dependencies = {}
local SETTING = "automatic_curio_consecrate_transcendent"
local JOURNAL = "_automatic_curio_consecration_queue"
local OWNER = "curio_consecration"
local request
local elapsed = 0
local poll_interval = 1
-- HOTFIX36: never let an unresolvable receipt impose a 30-second stall on
-- other, verified Curios. Cooldowns are session-local; the persisted journal
-- remains the durable authority and no uncertain receipt is deleted.
local time36 = 0
local receipt_backoff36 = {}
local function postpone36(account, id, seconds, reason)
    local account_cache = receipt_backoff36[account]
    if not account_cache then account_cache = {}; receipt_backoff36[account] = account_cache end
    account_cache[id] = { until_time = time36 + seconds, reason = reason }
end
local function available36(account, id)
    local entry = receipt_backoff36[account] and receipt_backoff36[account][id]
    return not entry or time36 >= entry.until_time
end
local notices = {}
local cursor27 = {}
local reason27 = "not-polled"
local last_status27
local function trace27(mod, reason, detail)
	reason27 = reason
	local text = "CURIO27 " .. tostring(reason) .. (detail and (" " .. tostring(detail)) or "")
	if text ~= last_status27 and type(mod.info) == "function" then
		last_status27 = text
		pcall(mod.info, mod, "%s", text)
	end
end

local function valid_id(value)
	return type(value) == "string" and value ~= "" and #value <= 128
end

local function journal(mod)
	local value = mod:get(JOURNAL)
	return type(value) == "table" and value or {}
end

local function persist(mod, value)
	mod:set(JOURNAL, value, false)
	local dmf = get_mod("DMF")
	assert(dmf and type(dmf.save_unsaved_settings_to_file) == "function", "Curio consecration persistence unavailable")
	dmf.save_unsaved_settings_to_file()
	-- DMF logs serialization failures without throwing or returning a status.
	local saved = Application.user_setting("mods_settings", mod:get_name(), JOURNAL)
	assert(type(saved) == "table" and table.equals(value, saved), "Curio consecration recovery record was not saved")
end

local function notice(mod, key, text)
	-- Per-receipt cooldowns own retry timing; notifications must never
	-- freeze the entire queue.
	if notices[key] == text then return end
	notices[key] = text
	if type(mod.warning) == "function" then pcall(mod.warning, mod, "%s", text) end
	local events = Managers and Managers.event
	if events and type(events.trigger) == "function" then
		pcall(events.trigger, events, "event_add_notification_message", "custom", {
			line_1 = mod:localize("automatic_curio_consecrate_transcendent"), line_2 = text,
		})
	end
end

local function finish(current)
	if current.finished then return end
	current.finished = true
	pcall(dependencies.release, OWNER, current.lease)
	if request == current then request = nil end
end

function Consecration.configure(options)
	dependencies = options or {}
end

function Consecration.cancel()
	elapsed = 0
	poll_interval = 1
	if request then
		request.cancelled = true
		-- A native POST cannot be cancelled or have its lock timed out.
		if not request.writing then
			local current = request
			finish(current)
			if current.read and type(current.read.cancel) == "function" then pcall(current.read.cancel, current.read) end
		end
	end
end

function Consecration.busy()
	return request ~= nil
end

function Consecration.mutation_inflight()
	return request ~= nil and request.writing == true
end

function Consecration.enqueue(mod, account, character, items)
    -- HOTFIX60: do not add new automatic upgrade jobs for ANY Curio.
    if not ManualRarity60.allow_automatic_rarity() then return end
	if not valid_id(account) or account == "default" or not valid_id(character) then return end
	local data = journal(mod)
	local entries = type(data[account]) == "table" and data[account] or {}
	data[account] = entries
	local changed = false
	local sequence = 0
	for _, entry in pairs(entries) do
		sequence = math.max(sequence, type(entry) == "table" and tonumber(entry.sequence) or 0)
	end
	for _, receipt in ipairs(type(items) == "table" and items or {}) do
		local nested = type(receipt) == "table" and (receipt.item or receipt.gear)
		local id = type(receipt) == "string" and receipt or type(receipt) == "table" and (receipt.uuid or receipt.gear_id or receipt.gearId or type(nested) == "table" and (nested.uuid or nested.gear_id or nested.gearId))
		if valid_id(id) and entries[id] == nil then
			sequence = sequence + 1
			entries[id] = { character = character, sequence = sequence }
			changed = true
		end
	end
	if changed then persist(mod, data) end
end

local function current_context(mod)
    -- Persisted old jobs are left untouched for forensic inspection, NEVER run.
    if not ManualRarity60.allow_automatic_rarity() then return end
	if mod:get("enable_automatic_curio_acquisition") ~= true or mod:get(SETTING) == false then return end
	if dependencies.context then
		local ok, context, account = pcall(dependencies.context)
		if ok then return context, account end
	end
end

local function is_current(mod, current)
	return request == current and not current.cancelled and current_context(mod) == current.context
end

function Consecration.update(mod, dt, blocked)
    if not ManualRarity60.allow_automatic_rarity() then
        trace27(mod, "HOTFIX60-manual-only", "automatic Curio rarity upgrade permanently blocked")
        Consecration.cancel()
        return
    end
	time36 = time36 + math.max(0, tonumber(dt) or 0)
	local context, account = current_context(mod)
	if not context or blocked then
		trace27(mod, blocked and "other-automation-busy" or
			(mod:get("enable_automatic_curio_acquisition") ~= true and "acquisition-disabled" or
			(mod:get(SETTING) == false and "consecration-disabled" or "waiting-safe-context")))
		Consecration.cancel(); return
	end
	if request then
		request.age = request.age + dt
		if request.context ~= context then
			Consecration.cancel()
		elseif not request.writing and request.age >= 30 then
			postpone36(request.account, request.id, 120, "read-timeout")
			Consecration.cancel()
		end
		return
	end
	elapsed = elapsed + dt
	if elapsed < poll_interval then return end
	elapsed = 0
	poll_interval = 1
	local guard = dependencies.guard
	if not valid_id(account) or account == "default" or not guard or type(guard.has_pending) ~= "function" or type(guard.scope) ~= "function" or guard.has_pending() then
		trace27(mod, "account-or-mutation-guard"); return
	end
	local data = journal(mod)
	local entries = data[account]
	if type(entries) ~= "table" then trace27(mod, "queue-empty", "scope=confirmed-purchases-only"); return end
	local ids = {}
	for id, entry in pairs(entries) do
		if valid_id(id) and type(entry) == "table" and valid_id(entry.character) then ids[#ids + 1] = id end
	end
	if #ids == 0 then trace27(mod, "queue-empty", "scope=confirmed-purchases-only"); return end
	table.sort(ids, function(a, b)
		local left, right = tonumber(entries[a].sequence) or 0, tonumber(entries[b].sequence) or 0
		return left == right and a < b or left < right
	end)
    -- Select the next eligible receipt without touching sleeping receipts.
    -- The historical implementation rotated into a missing receipt and then
    -- paused ALL receipts for 30 s. Here a missing item sleeps independently.
    local previous = cursor27[account]
    local previous_index = 0
    for i, candidate in ipairs(ids) do
        if candidate == previous then previous_index = i; break end
    end
    local id
    for offset = 1, #ids do
        local candidate = ids[(previous_index + offset - 1) % #ids + 1]
        if available36(account, candidate) then id = candidate; break end
    end
    if not id then
        poll_interval = 3
        trace27(mod, "receipt-backoff-active", "blocked_items=" .. #ids)
        return
    end
    cursor27[account] = id
    local entry = entries[id]
	local interfaces = Managers and Managers.backend and Managers.backend.interfaces
	local service = Managers and Managers.data_service and Managers.data_service.crafting
	if not interfaces or not interfaces.gear or not interfaces.wallet or not service then trace27(mod,"services-unavailable"); return end
	local scope = guard.scope()
	if type(scope) ~= "table" or type(scope.with_owned_call) ~= "function" then return end
	local lease = dependencies.acquire and dependencies.acquire(OWNER)
	if not lease then trace27(mod,"account-lease-busy"); return end
	local current = { context = context, age = 0, lease = lease, scope = scope, id = id, account = account }
	request = current
	local function save_entry(value)
		-- Read again: a purchase receipt can arrive during our asynchronous read.
		local latest = journal(mod)
		latest[account] = type(latest[account]) == "table" and latest[account] or {}
        latest[account][id] = value
        if value == nil then
            notices[id] = nil
            if receipt_backoff36[account] then receipt_backoff36[account][id] = nil end
        end
        persist(mod, latest)
	end
	local ok, chain = pcall(function()
		-- Bypass UI read caches without cancelling another consumer's GET.
		current.read = interfaces.gear:fetch()
		return current.read:next(function(gear)
			if not is_current(mod, current) then return end
			assert(type(gear) == "table", "Curio inventory unavailable")
			local raw = gear[id]
            if not raw then
                postpone36(account, id, 120, "not-visible")
                trace27(mod, "receipt-item-not-visible", "kept=true backoff=120s item=" .. id:sub(-8))
                return
            end
            if tostring(raw.characterId or raw.character_id) ~= entry.character then
                postpone36(account, id, 120, "owner-unverified")
                trace27(mod, "receipt-owner-unverified", "kept=true backoff=120s item=" .. id:sub(-8))
                return
            end
			local item = MasterItems.get_item_instance(raw, id)
			assert(item and item.item_type == "GADGET", "Queued item is not a Curio")
			local rarity = tonumber(item.rarity)
			assert(rarity and rarity == math.floor(rarity) and rarity >= 1 and rarity <= 5, "Curio rarity unavailable")
            if rarity == 5 then
                local perks = type(item.perks) == "table" and item.perks or {}
                local tiers, t4 = {}, 0
                for _, perk in ipairs(perks) do
                    local tier = tonumber(perk and perk.rarity)
                    tiers[#tiers + 1] = tier and tostring(tier) or "?"
                    if tier == 4 then t4 = t4 + 1 end
                end
                if #perks ~= 3 then
                    -- Rarity alone is insufficient proof of a complete item.
                    -- No guessed perk IDs or unsafe native POST calls.
                    postpone36(account, id, 120, "perks-not-visible")
                    trace27(mod, "transcendent-incomplete-perks", string.format("rarity=5 slots=%d/3 tiers=%s kept=true item=%s", #perks, table.concat(tiers, ","), id:sub(-8)))
                    return
                end
                trace27(mod, "verified-transcendent", string.format("rarity=5 perks=3/3 t4=%d/3 tiers=%s item=%s", t4, table.concat(tiers, ","), id:sub(-8)))
                -- T4 completion belongs to the separately guarded equipped
                -- final-GodRoll path; the purchase queue never rerolls a spare.
                save_entry(nil); notices[id] = nil
                -- One-time event on authoritative rarity-5 confirmation.
                -- Only SCHEDULES the existing serialized inventory lifecycle;
                -- never performs a second backend mutation inside this callback.
                if type(dependencies.on_confirmed) == "function" then
                    pcall(dependencies.on_confirmed, mod, id)
                end
                return
            end
			if entry.attempted_rarity ~= nil then
				if type(entry.attempted_rarity) ~= "number" or rarity <= entry.attempted_rarity then
					trace27(mod, "uncertain-write-no-replay", "rarity=" .. rarity .. " item=" .. id:sub(-8))
                    postpone36(account, id, 120, "write-unconfirmed")
					notice(mod, id, mod:localize("automatic_curio_consecrate_uncertain")); return
				end
				trace27(mod, "verified-step", "before=" .. entry.attempted_rarity .. " after=" .. rarity .. " item=" .. id:sub(-8))
				entry.attempted_rarity = nil
				save_entry(entry)
			end
			local recipe = CraftingSettings.recipes.upgrade_item
			assert(recipe.can_craft({ item = item }), "Curio cannot be consecrated")
			local costs = recipe.get_costs({ item = item })
			assert(type(costs) == "table" and #costs > 0, "Curio costs unavailable")
			local totals = {}
			for _, cost in ipairs(costs) do
				assert(type(cost.type) == "string" and type(cost.amount) == "number" and cost.amount >= 0 and cost.amount < math.huge and cost.amount == math.floor(cost.amount), "Invalid Curio costs")
				totals[cost.type] = (totals[cost.type] or 0) + cost.amount
			end
			current.read = interfaces.wallet:account_wallets()
			return current.read:next(function(wallets)
				if not is_current(mod, current) then return end
				assert(type(wallets) == "table", "Curio wallets unavailable")
				local balances = {}
				for _, wallet in ipairs(wallets) do
					local balance = wallet.balance
					if balance then balances[balance.type] = tonumber(balance.amount) end
				end
                -- Native Curio crafting is NOT exempt from the common reserve.
                local cost = { credits = totals.credits or 0, plasteel = totals.plasteel or 0,
                    diamantine = totals.diamantine or 0 }
                local allowed, reason = Reserve124.can_spend(balances, cost)
                if not allowed then
                    trace27(mod, "HOTFIX124-reserve", tostring(reason))
                    postpone36(account, id, 120, "resource-reserve")
                    return
                end
				for currency, amount in pairs(totals) do
					if not balances[currency] or balances[currency] ~= balances[currency] or balances[currency] < amount then
						trace27(mod, "insufficient-wallet", "currency=" .. currency .. " have=" .. tostring(balances[currency]) .. " need=" .. amount)
						postpone36(account, id, 120, "insufficient-wallet")
						notice(mod, id, mod:localize("automatic_curio_consecrate_materials")); return
					end
				end
                if guard.has_pending() or not is_current(mod, current) or
                    not ManualRarity60.allow_automatic_rarity() then return end
				entry.attempted_rarity = rarity
				save_entry(entry)
				current.writing = true
				trace27(mod, "dispatch", "before=" .. rarity .. " item=" .. id:sub(-8) .. " queue=" .. #ids)
				return current.scope.with_owned_call(function()
					return service:upgrade_gadget_rarity(id, costs)
				end)
			end)
		end)
	end)
	if not ok or not chain or type(chain.next) ~= "function" then
		postpone36(account, id, 120, "promise-or-persist-error")
		finish(current)
		notice(mod, id, mod:localize("automatic_curio_consecrate_failed"))
		return
	end
	chain:next(function()
		if current.writing then trace27(mod, "response-received-awaiting-readback", "item=" .. id:sub(-8)) end
		finish(current)
	end, function(error_value)
		trace27(mod, current.writing and "write-uncertain" or "read-or-quote-failed", tostring(error_value):sub(1,240))
		postpone36(account, id, 120, current.writing and "write-uncertain" or "read-failed")
		finish(current)
		notice(mod, id, mod:localize("automatic_curio_consecrate_failed"))
	end)
end

-- READ ONLY: inspect existing intent/settings; no refresh, persistence or POST.
function Consecration.status27(mod)
	local context, account = current_context(mod)
	-- Diagnostic must see the account even while crafting/acquisition owns the
	-- exclusive mutation gate; the gate is about writes, not reading journal.
	if not valid_id(account) and type(dependencies.account)=='function' then
		local ok, live_account=pcall(dependencies.account)
		if ok and valid_id(live_account) and live_account~='default' then account=live_account end
	end
	local data = journal(mod)
	local total, uncertain = 0, 0
	for _, entry in pairs(type(data[account]) == "table" and data[account] or {}) do
		if type(entry) == "table" then
			total = total + 1
			if entry.attempted_rarity ~= nil then uncertain = uncertain + 1 end
		end
	end
	return string.format("CURIO27 STATUS acquisition=%s consecrate=%s safe_context=%s queue=%s uncertain=%s busy=%s writing=%s last=%s scope=confirmed-purchases-only",
		tostring(mod:get("enable_automatic_curio_acquisition") == true), tostring(mod:get(SETTING) ~= false),
		tostring(context ~= nil), valid_id(account) and tostring(total) or "unknown-account", valid_id(account) and tostring(uncertain) or "unknown-account", tostring(Consecration.busy()), tostring(Consecration.mutation_inflight()), reason27)
end

return Consecration
