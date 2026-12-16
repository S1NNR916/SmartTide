-- Confirmed owned GodRolls. Existing executor with a session-local queue.
-- Preserve exact item evidence without requiring a settings write before POST.
local MasterItems = require("scripts/backend/master_items")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local Consecration = {}
local dependencies = {}
local SETTING = "automatic_curio_consecrate_transcendent"
local JOURNAL = "_automatic_curio_consecration_queue"
local OWNER = "curio_consecration"
local request
local elapsed = 0
local poll_interval = 2
-- Rotate pending items so a blocked Curio does not monopolize each poll.
local backoff = 0
local backoff_context
local notices = {}

local function valid_id(value)
	return type(value) == "string" and value ~= "" and #value <= 128
end

local queues = {}
local function journal(mod, account)
    if queues[account] == nil then
        local entries = {}
        queues[account] = entries
        local ok, old = pcall(mod.get, mod, JOURNAL)
        local prior = ok and type(old)=="table" and old[account]
        if type(prior)=="table" then
            for id, row in pairs(prior) do
                if valid_id(id) and type(row)=="table" and valid_id(row.character)
                    and type(row.attempted_rarity)=="number" and row.attempted_rarity>=1 and row.attempted_rarity<=4 then
                    entries[id]={character=row.character,sequence=tonumber(row.sequence) or 0,attempted_rarity=row.attempted_rarity}
                end
            end
        end
    end
    return queues
end

local function notice(mod, key, text)
	backoff = 3
	poll_interval = backoff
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
	-- poll_interval stays: update() cancels on every blocked frame, which must not undo a failure back-off.
	elapsed = 0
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

-- Backend logout cancels the read or POST in flight; it never settles. A sent
-- write keeps its journal attempted_rarity, so the next poll re-verifies it.
function Consecration.on_backend_logout()
	elapsed = 0
	poll_interval = 2
	if request then
		request.cancelled = true
		finish(request)
	end
end

function Consecration.busy()
	return request ~= nil
end

function Consecration.mutation_inflight()
	return request ~= nil and request.writing == true
end

function Consecration.enqueue(mod, account, character, items)
	if not valid_id(account) or account == "default" or not valid_id(character) then return end
	local data = journal(mod, account)
	if data[account]~=nil and type(data[account])~="table" then return end
    local entries = data[account] or {}
	data[account] = entries
	local changed = false
	local sequence = 0
	for _, entry in pairs(entries) do
		sequence = math.max(sequence, type(entry) == "table" and tonumber(entry.sequence) or 0)
	end
	for _, receipt in ipairs(type(items) == "table" and items or {}) do
		local nested = type(receipt) == "table" and (receipt.item or receipt.gear)
		local id = type(receipt) == "string" and receipt or type(receipt) == "table" and (receipt.uuid or receipt.gear_id or receipt.gearId or type(nested) == "table" and (nested.uuid or nested.gear_id))
		if valid_id(id) and entries[id] == nil then
			sequence = sequence + 1
			entries[id] = { character = character, sequence = sequence }
			changed = true
		end
	end

end

local function current_context(mod)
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
	local context, account = current_context(mod)
	-- Re-entering the hub (or a new character) earns an immediate poll again.
	if context ~= backoff_context then
		backoff_context = context
		if context then backoff, poll_interval = 0, 2 end
	end
	if not context or blocked then Consecration.cancel(); return end
	if request then
		request.age = request.age + dt
		if request.context ~= context or not request.writing and request.age >= 30 then Consecration.cancel() end
		return
	end
	elapsed = elapsed + dt
	if elapsed < poll_interval then return end
	elapsed = 0
	poll_interval = 2
	local guard = dependencies.guard
	if not valid_id(account) or account == "default" or not guard or type(guard.has_pending) ~= "function" or type(guard.scope) ~= "function" or guard.has_pending() then return end
	local readable,data=pcall(journal,mod,account)
    if not readable then return end
    local entries = data[account]
	if type(entries) ~= "table" then return end
	local ids = {}
	for id, entry in pairs(entries) do
		if valid_id(id) and type(entry) == "table" and valid_id(entry.character) then ids[#ids + 1] = id end
	end
	if #ids == 0 then return end
	table.sort(ids, function(a, b)
		local left, right = tonumber(entries[a].sequence) or 0, tonumber(entries[b].sequence) or 0
		return left == right and a < b or left < right
	end)
	local id=ids[1]
    if Consecration.cursor then
        for i,v in ipairs(ids) do if v==Consecration.cursor then id=ids[i%#ids+1] break end end
    end
    Consecration.cursor=id
	local entry = entries[id]
	local interfaces = Managers and Managers.backend and Managers.backend.interfaces
	local service = Managers and Managers.data_service and Managers.data_service.crafting
	if not interfaces or not interfaces.gear or not interfaces.wallet or not service then return end
	local scope = guard.scope()
	if type(scope) ~= "table" or type(scope.with_owned_call) ~= "function" then return end
	local lease = dependencies.acquire and dependencies.acquire(OWNER)
	if not lease then return end
	local current = { context = context, age = 0, lease = lease, scope = scope }
    local reporting=mod._bi_operation_reporting
    local function report(event,fields)
        if reporting then
            pcall(function()
                fields=fields or {}; fields.source="automatic_curio"; fields.gear_id=id; fields.character_id=entry.character
                for k,v in pairs(entry._bi_report_item or {}) do fields[k]=v end
                fields.cost=fields.cost or entry._bi_report_cost
                reporting.event(mod,event,"curio",fields)
            end)
        end
    end
	request = current
	local function save_entry(value)
		-- Read again: a purchase receipt can arrive during our asynchronous read.
		local latest = journal(mod, account)
		latest[account] = type(latest[account]) == "table" and latest[account] or {}
		latest[account][id] = value
		if value == nil then notices[id] = nil; backoff = 0 end

	end
	local ok, chain = pcall(function()
		-- Bypass UI read caches without cancelling another consumer's GET.
		current.read = interfaces.gear:fetch()
		return current.read:next(function(gear)
			if not is_current(mod, current) then return end
			assert(type(gear) == "table", "Curio inventory unavailable")
			local raw = gear[id]
			if not raw then save_entry(nil); return end
			if tostring(raw.characterId or raw.character_id) ~= entry.character then
				save_entry(nil); return
			end
			local item = MasterItems.get_item_instance(raw, id)
			assert(item and item.item_type == "GADGET", "Queued item is not a Curio")
            if reporting then entry._bi_report_item=reporting.item_fields(item) end
			local rarity = tonumber(item.rarity)
			assert(rarity and rarity == math.floor(rarity) and rarity >= 1 and rarity <= 5, "Curio rarity unavailable")
            if type(entry.attempted_rarity)=="number" and rarity>entry.attempted_rarity then
                local confirmed=entry._bi_native_response==true and rarity==entry.attempted_rarity+1
                report(confirmed and "CONFIRMED" or "OBSERVED_RARITY_CHANGE",{item=item.name,rarity_before=entry.attempted_rarity,rarity_after=rarity,evidence="inventory_readback"})
                entry._bi_native_response=nil
            end
			if rarity == 5 then save_entry(nil); notices[id] = nil; return end
			if entry.attempted_rarity ~= nil then
				if type(entry.attempted_rarity) ~= "number" or rarity <= entry.attempted_rarity then
					notice(mod, id, mod:localize("automatic_curio_consecrate_uncertain")); return
				end
				entry.attempted_rarity = nil
				save_entry(entry)
			end
			if not dependencies.approved(item,id) then return end
			local recipe = CraftingSettings.recipes.upgrade_item
			assert(recipe.can_craft({ item = item }), "Curio cannot be consecrated")
			local costs = recipe.get_costs({ item = item })
			assert(type(costs) == "table" and #costs > 0, "Curio costs unavailable")
			local totals = {}
			for _, cost in ipairs(costs) do
				assert(type(cost.type) == "string" and type(cost.amount) == "number" and cost.amount >= 0 and cost.amount < math.huge and cost.amount == math.floor(cost.amount), "Invalid Curio costs")
				if cost.amount > 0 then totals[cost.type] = (totals[cost.type] or 0) + cost.amount end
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
				for currency, amount in pairs(totals) do
					if not balances[currency] or balances[currency] ~= balances[currency] or not dependencies.available(entry.character,currency,balances[currency],amount) then
						notice(mod, id, mod:localize("automatic_curio_consecrate_materials")); return
					end
				end
				if guard.has_pending() or not is_current(mod, current) or not dependencies.approved(item,id) then return end
                guard.changed()
				entry.attempted_rarity = rarity
                entry._bi_native_response=nil
				save_entry(entry)
				current.writing = true
                if reporting then entry._bi_report_cost=totals end
                report("REQUESTED",{item=item.name,rarity_before=rarity,rarity_target=rarity+1,cost=totals})
				backoff = 0
				return current.scope.with_owned_call(function()
					return service:upgrade_gadget_rarity(id, costs)
				end)
			end)
		end)
	end)
	if not ok or not chain or type(chain.next) ~= "function" then
        if not ok then report("FAILED",{reason=reporting and reporting.error_text(chain) or tostring(chain)}) end
		finish(current)
		notice(mod, id, mod:localize("automatic_curio_consecrate_failed"))
		return
	end
    chain:next(function()
        if current.writing then
            entry._bi_native_response=true
            report("NATIVE_RESPONSE",{rarity_before=entry.attempted_rarity,evidence="awaiting_inventory_readback"})
            local gear=Managers.data_service and Managers.data_service.gear
            if gear and gear.invalidate_gear_cache then pcall(gear.invalidate_gear_cache,gear) end
        end
        finish(current)
    end, function(err)
        report(current.writing and "UNCONFIRMED" or "FAILED",{reason=reporting and reporting.error_text(err) or tostring(err)})
		finish(current)
		notice(mod, id, mod:localize("automatic_curio_consecrate_failed"))
	end)
end

return Consecration
