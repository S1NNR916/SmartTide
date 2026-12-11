-- Verified owned GodRoll Curios and purchase receipts. Persist before POST; reconcile rarity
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
local discovery59
local reserve_wait63={}
local resource68={}
local RESOURCE_RECHECK68=15
local counts63={started=0,confirmed=0,completed=0}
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
local function resource_backoff68(reason)
    return reason=="resource-reserve" or reason=="insufficient-wallet" or reason=="resource-unverified68"
end
local function clear_resource_backoffs68(account)
    for id,row in pairs(receipt_backoff36[account] or {}) do
        if resource_backoff68(row.reason) then receipt_backoff36[account][id]=nil end
    end
    reserve_wait63[account]=nil
end
local function available36(account, id)
    local entry = receipt_backoff36[account] and receipt_backoff36[account][id]
    return not entry or time36 >= entry.until_time
end
local notices = {}
local cursor27 = {}
local reason27 = "not-polled"
local last_status27
local max_reported67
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
	assert(value == nil or type(value) == "table", "Curio journal schema unknown")
	return value or {}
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

local turn_serial69=0
local function release(current)
	local lease = current.lease
	if not lease then return end
	current.lease = nil
	pcall(dependencies.release, OWNER, lease)
end

local function finish(current)
	if current.finished then return end
	current.finished = true
    if current.id~="discovery" and current.id~="resource68" then turn_serial69=turn_serial69+1 end
	release(current)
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

local function enqueue_groups(mod, account, groups)
    -- OFFLINE59: persistent rarity-only queue; validate owned item before POST.
    if not ManualRarity60.allow_automatic_rarity() then return end
	if not valid_id(account) or account == "default" then return end
	local data = journal(mod)
	assert(data[account]==nil or type(data[account])=="table", "Curio account journal schema unknown")
	local entries = data[account] or {}
	local sequence = 0
	for _, entry in pairs(entries) do
		sequence = math.max(sequence, type(entry) == "table" and tonumber(entry.sequence) or 0)
	end
	local added = {}
	for character, items in pairs(groups) do
		if valid_id(character) and type(items) == "table" then
			for _, receipt in ipairs(items) do
				local nested = type(receipt) == "table" and (receipt.item or receipt.gear)
				local id = type(receipt) == "string" and receipt or type(receipt) == "table"
					and (receipt.uuid or receipt.gear_id or receipt.gearId or type(nested) == "table" and (nested.uuid or nested.gear_id or nested.gearId))
				if valid_id(id) and entries[id] == nil and added[id] == nil then
					sequence = sequence+1
					added[id] = {character=character, sequence=sequence}
				end
			end
		end
	end
	if next(added) == nil then return end
	for id, entry in pairs(entries) do added[id] = entry end
	local updated = {}
	for key, queue in pairs(data) do updated[key] = queue end
	updated[account] = added
	persist(mod, updated)
end

function Consecration.enqueue(mod, account, character, items)
	if not valid_id(character) then return end
	enqueue_groups(mod, account, {[character]=items})
end

local function wallet_values68(wallets)
    if type(wallets)~="table" then return nil end
    local balances={}
    for _,wallet in ipairs(wallets) do
        local b=type(wallet)=="table" and wallet.balance
        if type(b)~="table" or type(b.type)~="string" or balances[b.type]~=nil then return nil end
        local n=tonumber(b.amount)
        if not n or n~=n or n<0 or n==math.huge or n~=math.floor(n) then return nil end
        balances[b.type]=n
    end
    if not Reserve124.inspect68(balances,{credits=0,plasteel=0,diamantine=0}) then return nil end
    return balances
end
local function wallet_generation68()
    local guard=dependencies.guard
    return guard and type(guard.wallet_generation66)=="function" and guard.wallet_generation66() or nil
end
local function observe_wallet68(account,context,balances,revision)
    local sig=table.concat({Reserve124.version,balances.credits,balances.plasteel,balances.diamantine},":")
    local old=resource68[account]
    if not old or old.signature~=sig then clear_resource_backoffs68(account) end
    local row={signature=sig,context=context,revision=revision,due=time36+RESOURCE_RECHECK68,balances=balances}
    resource68[account]=row
    local _,below=Reserve124.inspect68(balances,{credits=0,plasteel=0,diamantine=0})
    if below then reserve_wait63[account]={signature=sig,policy=Reserve124.version} else reserve_wait63[account]=nil end
    return row
end
local function current_context(mod)
    -- Existing intents are reconciled before any new rarity mutation.
    if not ManualRarity60.allow_automatic_rarity() then return end
	if mod:get("enable_automatic_curio_acquisition") ~= true or mod:get(SETTING) == false then return end
	if dependencies.context then
		local ok, context, account = pcall(dependencies.context)
		if ok then return context, account end
	end
end

local function request_current(mod, current)
	local context, account = current_context(mod)
	return request == current and not current.cancelled and context == current.context and account == current.account
end

local function is_current(mod, current)
	return request_current(mod, current) and current.lease ~= nil
        and type(dependencies.lease_current69)=="function" and dependencies.lease_current69(OWNER,current.lease)
end

local function discover(mod, context, account, maximum, guard)
	local backend = Managers and Managers.backend
	local services = Managers and Managers.data_service
	local service = services and services.profiles
	local native_gear = backend and backend.interfaces and backend.interfaces.gear
	if not service or type(service.fetch_all_profiles) ~= "function" or not native_gear or type(native_gear.fetch) ~= "function"
		or type(dependencies.verify_godroll59) ~= "function" or type(mod.background_process75) ~= "function" then return end
	local definitions_ok, definitions = pcall(MasterItems.get_cached)
	local version_ok, version = pcall(MasterItems.get_cached_version)
	local generation = mod.penance_inventory_generation67()
	local serial = mod.background_gear_serial75()
	if not definitions_ok or type(definitions) ~= "table" or not version_ok or version == nil
		or generation == nil or serial == nil then return end
	local lease = dependencies.acquire and dependencies.acquire(OWNER)
	if not lease then return end
	local current = { context=context, account=account, id="discovery", age=0, lease=lease }
	request = current
	discovery59 = { context=context, account=account, due=time36+30, profiles={} }

	local function current_snapshot()
		return request_current(mod, current) and not guard.has_pending() and not mod.native_claim_priority76()
			and Managers and Managers.backend == backend and Managers.data_service == services
			and services.profiles == service and backend.interfaces.gear == native_gear
			and mod.penance_inventory_generation67() == generation and mod.background_gear_serial75() == serial
			and MasterItems.get_cached_version() == version and MasterItems.get_cached() == definitions
	end

	local function process(profiles, gear)
		-- Historical intent readback stays on the native response and keeps
		-- its exact lease. The optional scan can wait without holding it.
		if type(dependencies.reconcile_traits62) == "function" then
			local reconciled, count = dependencies.reconcile_traits62(mod, profiles, gear)
			if reconciled ~= true then error("Curio historical trait readback not durable") end
			if count and count > 0 then trace27(mod, "legacy-trait-readback62", "confirmed="..count.." trait_POST=false") end
		end
		current.read = nil
		release(current)
		return mod.background_process75("shop", current_snapshot, function(tick)
			local grouped, count = {}, 0
			local resolve = mod.penance_resolve_item74 or MasterItems.get_item_instance
			local performance = mod._bi_performance74
			for id, raw in pairs(gear) do
				tick()
				if valid_id(id) and type(raw) == "table" then
					local owner = tostring(raw.characterId or raw.character_id or "")
					local profile = profiles[owner]
					local physical = raw.uuid or raw.gear_id or raw.gearId or id
					if profile and tostring(physical) == id then
						if dependencies.known_non_curio and dependencies.known_non_curio(raw, definitions) then
							if performance then performance.curio_discovery_non_target_rows = (performance.curio_discovery_non_target_rows or 0) + 1 end
						else
							local valid, item = pcall(resolve, raw, id)
							local rarity = valid and item and tonumber(item.rarity)
							if ManualRarity60.valid_rarity67(rarity) and rarity < maximum and item.item_type == "GADGET"
								and dependencies.verify_godroll59(mod, item, profile) == true then
								local ids = grouped[owner] or {}
								grouped[owner] = ids
								ids[#ids+1] = id
								count = count+1
							end
						end
					end
				end
			end
			return {grouped=grouped, count=count}
		end, true):next(function(result)
			if not current_snapshot() or ManualRarity60.maximum_rarity67() ~= maximum then return end
			current.lease = dependencies.acquire(OWNER)
			if not is_current(mod, current) or not current_snapshot() then return end
			enqueue_groups(mod, account, result.grouped)
			discovery59 = {context=context, account=account, due=time36+60, profiles=profiles}
			trace27(mod, "verified-owned-discovery62", "queued_candidates="..result.count.." mode=rarity_only")
		end)
	end

	local function failed()
		if request == current then trace27(mod, "discovery-hold59") end
		finish(current)
	end

	local ok, chain = pcall(function()
		current.read = service:fetch_all_profiles()
		return current.read:next(function(result)
			if not is_current(mod, current) or not current_snapshot() then return end
			assert(type(result) == "table" and type(result.profiles) == "table" and type(result.gear) == "table", "Curio discovery unavailable")
			local profiles = {}
			for _, profile in ipairs(result.profiles) do
				local owner = profile.character_id or profile.characterId
				if owner ~= nil then
					-- The Curio verdict needs only the archetype name. Keep a
					-- profile-shaped witness without its loadouts and talents.
					local archetype = type(profile.archetype) == "table" and profile.archetype.name
					profiles[tostring(owner)] = type(archetype) == "string" and {archetype={name=archetype}} or {}
				end
			end
			current.read = native_gear:fetch()
			return current.read:next(function(gear)
				if not is_current(mod, current) or not current_snapshot() then return end
				assert(type(gear) == "table", "Curio authoritative inventory unavailable")
				return process(profiles, gear)
			end)
		end)
	end)
	if not ok or not chain or type(chain.next) ~= "function" then failed(); return end
	chain:next(function() finish(current) end, failed)
end

-- Existing queue/owner only. A settled purchase can offer one bounded turn;
-- this predicate never dispatches, refreshes a catalogue or reserves money.
function Consecration.turn_due69(mod)
    local context,account=current_context(mod)
    if not context or not account or request then return false end
    local ok,data=pcall(journal,mod)
    if not ok or type(data[account])~='table' then return false end
    local wallet=resource68[account]
    local dirty=not wallet or wallet.context~=context or wallet.revision~=wallet_generation68() or time36>=wallet.due
    for id,entry in pairs(data[account]) do
        if valid_id(id) and type(entry)=='table' and valid_id(entry.character) and (available36(account,id) or dirty and receipt_backoff36[account]
            and receipt_backoff36[account][id] and resource_backoff68(receipt_backoff36[account][id].reason)) then
            if entry.attempted_rarity or not reserve_wait63[account] or dirty then return true end
        end
    end
    return false
end
function Consecration.turn_serial69() return turn_serial69 end
function Consecration.update(mod, dt, blocked, readback_only62)
    if not ManualRarity60.allow_automatic_rarity() then
        trace27(mod, "rarity-policy-disabled59", "automatic Curio rarity upgrade permanently blocked")
        Consecration.cancel()
        return
    end
    local maximum67,native_max_reason67=ManualRarity60.maximum_rarity67()
    if not maximum67 then trace27(mod,"native-rarity-limit-unverified67",native_max_reason67);return end
    if max_reported67~=native_max_reason67..":"..maximum67 then
        max_reported67=native_max_reason67..":"..maximum67
        trace27(mod,"native-rarity-authority67","maximum="..maximum67.." "..native_max_reason67)
    end

	time36 = time36 + math.max(0, tonumber(dt) or 0)
	local context, account = current_context(mod)
	if not context then
		trace27(mod,mod:get("enable_automatic_curio_acquisition") ~= true and "acquisition-disabled" or
			(mod:get(SETTING) == false and "consecration-disabled" or "waiting-safe-context"))
		Consecration.cancel(); return
	end
    if blocked then
        -- Do not start another mutation during a competing owner/scan. Keep
        -- the elapsed bounded admission credit so the first free update can
        -- service the rarity queue before another catalogue cycle starts.
        local due=math.min(poll_interval,elapsed+math.max(0,tonumber(dt) or 0))
        if request and not request.writing then Consecration.cancel() end
        if request and request.context~=context then Consecration.cancel() end
        elapsed=math.min(poll_interval,due)
        trace27(mod,"competing-owner-yield65")
        return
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
    local journal_ok, existing=pcall(journal,mod)
    if not journal_ok or (existing[account]~=nil and type(existing[account])~="table") then
        trace27(mod,"journal-schema-hold59"); return
    end
    local entries=existing[account]
    local recovery_due64=false
    local held_count=0
    for id,row in pairs(entries or {}) do
        if type(row)=='table' and row.attempted_rarity~=nil and valid_id(id) and available36(account,id) then recovery_due64=true;break end
        if readback_only62 and valid_id(id) and type(row)=="table" and valid_id(row.character) then held_count=held_count+1 end
    end
    if not recovery_due64 and (not discovery59 or discovery59.context ~= context or discovery59.account ~= account
        or time36 >= discovery59.due) then
        discover(mod, context, account, maximum67, guard)
        return
    end
	-- A stable readback hold can only service uncertain writes. Skip allocation
	-- and sorting of the full candidate list when no such receipt is due.
	if readback_only62 and not recovery_due64 then
		if held_count==0 then
			trace27(mod,"queue-empty","scope=verified-owned-godroll59")
		else
			poll_interval=3
			local reason=reserve_wait63[account] and "account-reserve-wait63" or "awaiting-godroll-sync62"
			trace27(mod,reason,"queued="..held_count.." blocked="..held_count.." started="..counts63.started.." confirmed="..counts63.confirmed.." completed="..counts63.completed.." existing_rarity_and_historical_readback_only=true")
		end
		return
	end
	if type(entries) ~= "table" then trace27(mod, "queue-empty", "scope=verified-owned-godroll59"); return end
	local ids = {}
	for id, entry in pairs(entries) do
		if valid_id(id) and type(entry) == "table" and valid_id(entry.character) then ids[#ids + 1] = id end
	end
	if #ids == 0 then trace27(mod, "queue-empty", "scope=verified-owned-godroll59"); return end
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
    local wallet_state=resource68[account]
    local wallet_hold=reserve_wait63[account]~=nil
    local revision=wallet_generation68()
    local resource_sleep=false
    for _,row in pairs(receipt_backoff36[account] or {}) do
        if resource_backoff68(row.reason) then resource_sleep=true;break end
    end
    local resource_dirty=(wallet_hold or resource_sleep) and (not wallet_state
        or wallet_state.context~=context or wallet_state.revision~=revision or time36>=wallet_state.due)
    -- An unresolved rarity POST has priority over balance polling. A paid
    -- candidate is never admitted on an old affordability witness.
    if resource_dirty and not recovery_due64 and not readback_only62 then
        local interfaces=Managers and Managers.backend and Managers.backend.interfaces
        if not interfaces or not interfaces.wallet or type(interfaces.wallet.account_wallets)~="function" then return end
        local lease=dependencies.acquire and dependencies.acquire(OWNER)
        if not lease then return end
        local current={context=context,account=account,age=0,id="resource68",lease=lease}
        request=current
        local ok,chain=pcall(function()
            current.read=interfaces.wallet:account_wallets()
            return current.read:next(function(wallets)
                if not is_current(mod,current) or wallet_generation68()~=revision or guard.has_pending() then return end
                local balances=wallet_values68(wallets)
                if not balances then error("Curio authoritative wallet incomplete") end
                local row=observe_wallet68(account,context,balances,revision)
                trace27(mod,"resource-readback68","credits="..balances.credits.." plasteel="..balances.plasteel.." diamantine="..balances.diamantine.." reserve="..Reserve124.version)
            end)
        end)
        local function failed68()
            if wallet_state then wallet_state.due=time36+RESOURCE_RECHECK68;wallet_state.revision=revision end
            poll_interval=RESOURCE_RECHECK68
            finish(current)
        end
        if not ok or not chain or type(chain.next)~="function" then failed68();return end
        chain:next(function() finish(current) end,failed68)
        return
    end
    -- Recovery is always preferred over another paid rarity increment.
    for pass=1,2 do
        for offset=1,#ids do
            local candidate=ids[(previous_index+offset-1)%#ids+1]
            local uncertain=entries[candidate].attempted_rarity~=nil
            if available36(account,candidate) and (pass==1 and uncertain or pass==2 and not uncertain and not readback_only62 and not wallet_hold) then id=candidate;break end
        end
        if id then break end
    end
    if not id then
        poll_interval = 3
        trace27(mod, wallet_hold and "account-reserve-wait63" or readback_only62 and "awaiting-godroll-sync62" or "receipt-backoff-active", "queued="..#ids.." blocked="..#ids.." started="..counts63.started.." confirmed="..counts63.confirmed.." completed="..counts63.completed)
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
        -- Each queued operation has an exact native UUID. Read it directly;
        -- a missing/failed exact read is not proof of retirement.
        if type(interfaces.gear.fetch_by_id)=="function" then
            current.read=interfaces.gear:fetch_by_id(account,id):next(function(raw)
                if type(raw)~="table" or raw.uuid~=id then return {} end
                return {[id]=raw}
            end,function() return {} end)
        else
            current.read=interfaces.gear:fetch()
        end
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
			assert(ManualRarity60.valid_rarity67(rarity), "Curio rarity unavailable")
            if entry.attempted_rarity ~= nil and (type(entry.attempted_rarity) ~= "number"
                or entry.attempted_rarity < 1 or entry.attempted_rarity >= maximum67
                or entry.attempted_rarity ~= math.floor(entry.attempted_rarity)) then
                postpone36(account,id,120,"invalid-intent59"); return
            end
            if entry.attempted_master64 and (item.name~=entry.attempted_master64
                or tostring(raw.uuid or raw.gear_id or raw.gearId or id)~=id) then
                postpone36(account,id,120,'rarity-identity-unresolved64');return
            end
            -- No attempted mutation: a legitimate higher native rarity is
            -- already complete. An attempted mutation requires the exact +1
            -- transition; a larger jump is ambiguous and must not settle it.
            if rarity >= maximum67 and (entry.attempted_rarity==nil or rarity==entry.attempted_rarity+1) then
                trace27(mod,"verified-native-max67","rarity="..rarity.." native_max="..maximum67.." "..native_max_reason67.." item="..id:sub(-8))
                save_entry(nil)
                if entry.attempted_rarity~=nil then counts63.confirmed=counts63.confirmed+1 end
                counts63.completed=counts63.completed+1
                if type(dependencies.on_confirmed)=="function" then pcall(dependencies.on_confirmed,mod,id) end
                return
            end
			if entry.attempted_rarity ~= nil then
				if type(entry.attempted_rarity) ~= "number" or rarity ~= entry.attempted_rarity+1 then
					trace27(mod, "uncertain-write-no-replay", "rarity=" .. rarity .. " item=" .. id:sub(-8))
                    postpone36(account, id, 120, "write-unconfirmed")
					notice(mod, id, mod:localize("automatic_curio_consecrate_uncertain")); return
				end
				trace27(mod, "verified-step", "before=" .. entry.attempted_rarity .. " after=" .. rarity .. " item=" .. id:sub(-8))
				entry.attempted_rarity = nil
                entry.attempted_master64=nil
				save_entry(entry)
                counts63.confirmed=counts63.confirmed+1
            end
            if readback_only62 then return end
            local profile=discovery59 and discovery59.context==context and discovery59.account==account
                and discovery59.profiles[entry.character]
            if not profile or dependencies.verify_godroll59(mod,item,profile)~=true then
                postpone36(account,id,120,"godroll-or-owner-unverified59"); return
            end
            if type(dependencies.trait_intent_pending59)~="function" or dependencies.trait_intent_pending59(mod,entry.character,id) then
                postpone36(account,id,120,"prior-trait-intent59"); return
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
            local revision68=wallet_generation68()
			current.read = interfaces.wallet:account_wallets()
			return current.read:next(function(wallets)
				if not is_current(mod, current) or revision68~=wallet_generation68() or guard.has_pending() then return end
                local balances=wallet_values68(wallets)
                if not balances then postpone36(account,id,15,"resource-unverified68");return end
                observe_wallet68(account,context,balances,revision68)
                -- Native Curio crafting is NOT exempt from the common reserve.
                local cost = { credits = totals.credits or 0, plasteel = totals.plasteel or 0,
                    diamantine = totals.diamantine or 0 }
                local allowed, reason = Reserve124.can_spend(balances, cost)
                if not allowed then
                    local detail,base_deficit=Reserve124.inspect68(balances,cost)
                    local fields={}
                    for _,currency in ipairs({"credits","plasteel","diamantine"}) do
                        local d=detail and detail[currency]
                        if d then fields[#fields+1]=string.format("%s=%d cost=%d floor=%d post=%d deficit=%d insufficient=%d",currency,d.available,d.cost,d.floor,d.available-d.cost,d.reserve_deficit,d.insufficient) end
                    end
                    trace27(mod,"resource-reserve68",tostring(reason).." scope="..(base_deficit and "ACCOUNT_FLOOR" or "ITEM_QUOTE").." "..table.concat(fields," "))
                    postpone36(account,id,RESOURCE_RECHECK68,"resource-reserve")
                    return
                end
				for currency, amount in pairs(totals) do
					if not balances[currency] or balances[currency] ~= balances[currency] or balances[currency] < amount then
						trace27(mod, "insufficient-wallet", "currency=" .. currency .. " have=" .. tostring(balances[currency]) .. " need=" .. amount)
						postpone36(account, id, 120, "insufficient-wallet")
						notice(mod, id, mod:localize("automatic_curio_consecrate_materials")); return
					end
				end
                local latest_max67=ManualRarity60.maximum_rarity67()
                if latest_max67~=maximum67 or rarity>=maximum67 or not recipe.can_craft({item=item}) then return end
                if guard.has_pending() or revision68~=wallet_generation68() or not is_current(mod, current) or
                    not ManualRarity60.allow_automatic_rarity() or readback_only62 or dependencies.trait_intent_pending59(mod,entry.character,id) then return end
                if type(dependencies.write_blocker64)~='function' or dependencies.write_blocker64(mod,id) then
                    postpone36(account,id,10,'unresolved-purchase-or-guard64');return
                end
                if type(item.name)~='string' or item.name=='' or tostring(raw.uuid or raw.gear_id or raw.gearId or id)~=id then
                    postpone36(account,id,120,'rarity-item-identity-unknown64');return
                end
                entry.attempted_master64=item.name
				entry.attempted_rarity = rarity
				save_entry(entry)
				current.writing = true
				return current.scope.with_owned_call(function()
                    counts63.started=counts63.started+1
				    trace27(mod, "dispatch", "before=" .. rarity .. " item=" .. id:sub(-8) .. " queue=" .. #ids)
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
	return string.format("CURIO27 STATUS acquisition=%s consecrate=%s safe_context=%s queue=%s uncertain=%s busy=%s writing=%s last=%s scope=verified-owned-godroll59",
		tostring(mod:get("enable_automatic_curio_acquisition") == true), tostring(mod:get(SETTING) ~= false),
		tostring(context ~= nil), valid_id(account) and tostring(total) or "unknown-account", valid_id(account) and tostring(uncertain) or "unknown-account", tostring(Consecration.busy()), tostring(Consecration.mutation_inflight()), reason27)..string.format(" session_started=%d session_confirmed=%d session_completed=%d",counts63.started,counts63.confirmed,counts63.completed)
end

return Consecration
