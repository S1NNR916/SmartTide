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
local counts63={started=0,confirmed=0,completed=0,ack=0,evaluated=0,no_need=0,held=0,eligible=0,retries=0}
local elapsed = 0
local poll_interval = 1
-- HOTFIX36: never let an unresolvable receipt impose a 30-second stall on
-- other, verified Curios. Cooldowns are session-local; the persisted journal
-- remains the durable authority and no uncertain receipt is deleted.
local time36 = 0
local receipt_backoff36 = {}
local function postpone36(account, id, seconds, reason)
    counts63.held=counts63.held+1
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

-- Affected-row transitions use the existing journal, not a second writer.
-- Keep only detached row witnesses across mod reload; native state is always
-- reobserved. Neither DMF flush nor equality proves OS/cloud durability.
function Consecration.scope96()
    local native=dependencies.guard and dependencies.guard.native85
    local saved,account,backend,save,auth
    if native and type(native.account_scope85)=='function' then saved,account,backend,save,auth=native.account_scope85() end
    if not saved or not account then return nil end
    return {saved=saved,account=account,backend=backend,save=save,auth=auth,env=rawget(_G,'BACKEND_ENV') or false}
end
function Consecration.same96(a,b)
    return a==b or type(a)=='table' and type(b)=='table' and table.equals(a,b)
end
function Consecration.qualified_root96(mod)
    local local_root=mod:get(JOURNAL)
    local disk=Application.user_setting('mods_settings',mod:get_name(),JOURNAL)
    if local_root==nil and disk==nil then return {} end
    if type(local_root)~='table' or type(disk)~='table' or not table.equals(local_root,disk) then return nil end
    return local_root
end
function Consecration.attempts96(mod)
    return mod:persistent_table('betterinventory_curio_rarity_transitions96')
end
function Consecration.transition_hold96(mod)
    local attempts=Consecration.attempts96(mod)
    if next(attempts)==nil then return false end
    local scope=Consecration.scope96()
    if not scope then return true end
    for _,w in pairs(attempts) do
        if w.account==scope.account and w.saved==scope.saved and w.env==scope.env then return true end
    end
    return false
end
function Consecration.reconcile96(mod,scope,root)
    if not scope or not root then return false end
    local attempts=Consecration.attempts96(mod)
    local rows=root[scope.account]
    if rows~=nil and type(rows)~='table' then return false end
    for key,w in pairs(attempts) do
        if w.account==scope.account and w.saved==scope.saved and w.env==scope.env then
            local actual=rows and rows[w.id]
            if not Consecration.same96(actual,w.prior) and not Consecration.same96(actual,w.target) then return false end
            -- Exact local and persisted prior/target now agree. An intent
            -- successor without native entry remains a conservative receipt;
            -- the next native read must never replay it.
            attempts[key]=nil
        end
    end
    return true
end
local function persist(mod, value)
	mod:set(JOURNAL, value, false)
	local dmf = get_mod("DMF")
	assert(dmf and type(dmf.save_unsaved_settings_to_file) == "function", "Curio consecration persistence unavailable")
	dmf.save_unsaved_settings_to_file()
	-- DMF logs serialization failures without throwing or returning a status.
	local saved = Application.user_setting("mods_settings", mod:get_name(), JOURNAL)
	assert(type(saved) == "table" and table.equals(value, saved) and Consecration.same96(mod:get(JOURNAL),value), "Curio consecration recovery record was not saved")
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
    if request == current then
        request = nil
        if not current.writing then poll_interval=math.max(poll_interval,3);elapsed=0 end
    end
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

function Consecration.yield_read99()
    local current=request
    if not current then return true end
    if current.writing or current.finished or not current.lease
        or type(dependencies.lease_current69)~='function'
        or not dependencies.lease_current69(OWNER,current.lease) then return false end
    current.cancelled=true
    finish(current)
    -- Retire this consumer only. The original shared native GET may settle.
    return request==nil
end

local function enqueue_groups(mod, account, groups)
    -- OFFLINE59: persistent rarity-only queue; validate owned item before POST.
    if not ManualRarity60.allow_automatic_rarity() then return end
	if not valid_id(account) or account == "default" then return end
	local scope=Consecration.scope96()
    local data=Consecration.qualified_root96(mod)
    assert(scope and scope.account==account and Consecration.reconcile96(mod,scope,data),'Curio journal reconciliation pending96')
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

local function wallet_values68(wallets,account)
    if type(wallets)~="table" then return nil end
    local balances={}
    local count=0
    for key,wallet in pairs(wallets) do
        if type(key)~="number" or key<1 or key>#wallets or key~=math.floor(key) then return nil end
        count=count+1
        local b=type(wallet)=="table" and wallet.balance
        if type(b)~="table" or (wallet.owner~=nil and wallet.owner~=account) or type(b.type)~="string" or balances[b.type]~=nil then return nil end
        local n=tonumber(b.amount)
        if not n or n~=n or n<0 or n==math.huge or n~=math.floor(n) then return nil end
        balances[b.type]=n
    end
    if count~=#wallets or not Reserve124.inspect68(balances,{credits=0,plasteel=0,diamantine=0}) then return nil end
    return balances
end
-- The pinned native recipe uses an empty array for missing cost evidence.
-- An explicit dense quote containing zero amounts is valid; absence is not.
local function rarity_quote83(recipe,item)
    local costs=recipe.get_costs({item=item})
    if type(costs)~="table" or #costs==0 then return nil end
    local totals={credits=0,plasteel=0,diamantine=0}
    local count=0
    for key,cost in pairs(costs) do
        if type(key)~="number" or key<1 or key>#costs or key~=math.floor(key)
            or type(cost)~="table" or totals[cost.type]==nil
            or type(cost.amount)~="number" or cost.amount~=cost.amount or cost.amount<0
            or cost.amount>=math.huge or cost.amount~=math.floor(cost.amount) then return nil end
        totals[cost.type]=totals[cost.type]+cost.amount
        if totals[cost.type]>=math.huge then return nil end
        count=count+1
    end
    if count~=#costs then return nil end
    return costs,totals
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
	local scope=current.scope96
    local actual=scope and Consecration.scope96()
    return (not scope or actual and actual.account==scope.account and actual.saved==scope.saved
        and actual.backend==scope.backend and actual.save==scope.save and actual.auth==scope.auth and actual.env==scope.env)
        and request_current(mod, current) and current.lease ~= nil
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
function Consecration.turn_due69(mod,recovery_only)
    local context,account=current_context(mod)
    if not context or not account or request then return false end
    local ok,data=pcall(journal,mod)
    if not ok or type(data[account])~='table' then return false end
    local wallet=resource68[account]
    local dirty=not wallet or wallet.context~=context or wallet.revision~=wallet_generation68() or time36>=wallet.due
    for id,entry in pairs(data[account]) do
        if valid_id(id) and type(entry)=='table' and valid_id(entry.character)
            and (not recovery_only or entry.attempted_rarity~=nil and available36(account,id))
            and (available36(account,id) or dirty and receipt_backoff36[account]
            and receipt_backoff36[account][id] and resource_backoff68(receipt_backoff36[account][id].reason)) then
            -- A previous paid recipe cannot describe a different item.
            return true
        end
    end
    return false
end
function Consecration.turn_serial69() return turn_serial69 end
function Consecration.update(mod, dt, blocked)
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
    local scope96=Consecration.scope96()
    if Consecration.transition_hold96(mod) then
        journal_ok,existing=pcall(Consecration.qualified_root96,mod)
        if not journal_ok or not Consecration.reconcile96(mod,scope96,existing) then
            trace27(mod,"journal-transition-hold96");return
        end
    end
    if not journal_ok or not existing or not scope96 or scope96.account~=account
        or (existing[account]~=nil and type(existing[account])~="table") then
        trace27(mod,"journal-schema-hold59"); return
    end
    local entries=existing[account]
    local recovery_due64=false
    for id,row in pairs(entries or {}) do
        if type(row)=='table' and row.attempted_rarity~=nil and valid_id(id) and available36(account,id) then
            recovery_due64=true;break
        end
    end
    if not recovery_due64 and (not discovery59 or discovery59.context ~= context or discovery59.account ~= account
        or time36 >= discovery59.due) then
        discover(mod, context, account, maximum67, guard)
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
    if resource_dirty and not recovery_due64 then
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
                local balances=wallet_values68(wallets,account)
                if not balances then error("Curio authoritative wallet incomplete") end
                local row=observe_wallet68(account,context,balances,revision)
                trace27(mod,"resource-readback68","credits="..balances.credits.." plasteel="..balances.plasteel.." diamantine="..balances.diamantine.." reserve="..Reserve124.version)
            end)
        end)
        local function failed68()
            if request~=current or current.cancelled then return end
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
            if available36(account,candidate) and (pass==1 and uncertain or pass==2 and not uncertain) then id=candidate;break end
        end
        if id then break end
    end
    if not id then
        poll_interval = 3
        trace27(mod, wallet_hold and "account-reserve-wait63" or "receipt-backoff-active", "queued="..#ids.." blocked="..#ids.." started="..counts63.started.." confirmed="..counts63.confirmed.." completed="..counts63.completed)
        return
    end
    cursor27[account] = id
    counts63.evaluated=counts63.evaluated+1
    if receipt_backoff36[account] and receipt_backoff36[account][id] then counts63.retries=counts63.retries+1 end
    local verified_root=Consecration.qualified_root96(mod)
    if not verified_root or type(verified_root[account])~='table'
        or not Consecration.same96(verified_root[account][id],entries[id]) then
        postpone36(account,id,120,'receipt-preimage-unverified96');return
    end
    local entry = table.clone(verified_root[account][id])
	local interfaces = Managers and Managers.backend and Managers.backend.interfaces
	local service = Managers and Managers.data_service and Managers.data_service.crafting
	if not interfaces or not interfaces.gear or not interfaces.wallet or not service then trace27(mod,"services-unavailable"); return end
	local scope = guard.scope()
	if type(scope) ~= "table" or type(scope.with_owned_call) ~= "function" then return end
	local lease = dependencies.acquire and dependencies.acquire(OWNER)
	if not lease then trace27(mod,"account-lease-busy"); return end
	local current = { context = context, age = 0, lease = lease, scope = scope, id = id, account = account,
        scope96=scope96,prior96=table.clone(entry),wallet124=interfaces.wallet,gear124=interfaces.gear }
	request = current
    local function hold124(reason,seconds)
        postpone36(account,id,seconds or 10,reason)
        trace27(mod,'held124','reason='..tostring(reason)..' queued='..#ids)
    end
    local function save_entry(value)
        if not is_current(mod,current) then return false end
        local latest=Consecration.qualified_root96(mod)
        local rows=latest and latest[account]
        if type(rows)~='table' or not Consecration.same96(rows[id],current.prior96) then
            postpone36(account,id,120,'receipt-preimage-changed96');return false
        end
        local attempts=Consecration.attempts96(mod)
        local key=scope96.saved..'\0'..account..'\0'..tostring(scope96.env)..'\0'..id
        local count=0;for _ in pairs(attempts) do count=count+1 end
        if attempts[key] or count>=64 then return false end
        local target=value and table.clone(value)
        local witness={saved=scope96.saved,account=account,env=scope96.env,id=id,
            prior=table.clone(current.prior96),target=target and table.clone(target)}
        attempts[key]=witness
        local updated={};for k,v in pairs(latest) do updated[k]=v end
        local changed={};for k,v in pairs(rows) do changed[k]=v end
        changed[id]=target;updated[account]=changed
        local ok=pcall(persist,mod,updated)
        if not ok then postpone36(account,id,120,'receipt-transition-unknown96');return false end
        if attempts[key]~=witness then return false end
        attempts[key]=nil;current.prior96=target and table.clone(target)
        if value==nil then
            notices[id]=nil
            if receipt_backoff36[account] then receipt_backoff36[account][id]=nil end
        end
        return true
    end
	local ok, chain = pcall(function()
        -- Regular owned Curios are inventory items. Use the same fresh raw
        -- inventory source as native GearService, not the separate account-
        -- title detail API. This is the primary read, never a denial fallback.
        local mutation83=type(mod.background_gear_mutation75)=='function' and mod.background_gear_mutation75()
        if type(mutation83)~='number' then return hold124('RARITY_EPOCH124') end
        local function failed95(err)
            -- BackendManager rejects with the native error table and numeric
            -- code. A 403/401/404 is NOT a successful empty inventory.
            local code=type(err)=="table" and err.code or nil
            local reason=code==403 and "forbidden" or code==401 and "authentication"
                or code==404 and "not-found-unverified" or code==0 and "network"
                or "read-failed-unknown"
            return {status95=reason,code95=type(code)=="number" and code or nil}
        end
        local ledger=dependencies.ledger124
        local epoch=not entry.attempted_rarity and ledger.epoch109(mod)
        current.read=interfaces.gear:fetch()
        local typed=current.read:next(function(data)
            if type(data)~="table" then return {status95="malformed"} end
            -- Native fetch resolves only after its complete paginated walk.
            local raw=data[id]
            if raw==nil then return {status95="inventory-item-absent"} end
            if type(raw)~="table" or raw.uuid~=id then return {status95="identity-unverified"} end
            return {status95="inventory",raw95=raw}
        end,failed95)
        return typed:next(function(observed)
            if not is_current(mod,current) or mod.background_gear_mutation75()~=mutation83 then return end
            if type(observed)~="table" or observed.status95~="inventory" then
                local reason=type(observed)=="table" and observed.status95 or "read-failed-unknown"
                local delay=(reason=="forbidden" or reason=="authentication") and 600 or 120
                postpone36(account,id,delay,reason)
                if reason=="forbidden" or reason=="authentication" then
                    -- This denial applies to the same account inventory READ,
                    -- not to a particular UUID. Do not retry that denied read
                    -- once per queued receipt. Keep independent work available.
                    for _,other in ipairs(ids) do
                        if other~=id and available36(account,other) then
                            postpone36(account,other,delay,reason)
                        end
                    end
                end
                trace27(mod,"receipt-"..reason.."95","kept=true backoff="..delay.."s item="..id:sub(-8))
                return
            end
            local raw=observed.raw95
            if tostring(raw.characterId or raw.character_id) ~= entry.character
                or raw.characterId~=nil and raw.character_id~=nil and raw.characterId~=raw.character_id
                or raw.gear_id~=nil and raw.gear_id~=id or raw.gearId~=nil and raw.gearId~=id then
                postpone36(account, id, 120, "owner-unverified")
                trace27(mod, "receipt-owner-unverified", "kept=true backoff=120s item=" .. id:sub(-8))
                return
            end
            local name=type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
            local exists,present=pcall(MasterItems.item_exists,name)
            local found,master=pcall(MasterItems.get_item,name)
            if type(name)~='string' or not exists or present~=true or not found
                or type(master)~='table' or master.name~=name then
                postpone36(account,id,120,'native-curio-master-unverified98');return
            end
            local ok,item=pcall(MasterItems.get_item_instance,table.clone(raw),id)
            if not ok or type(item)~='table' or item.item_type~='GADGET' or item.name~=name
                or rawget(item,'__gear_id')~=id or rawget(item,'__temp_overrides')~=nil then
                postpone36(account,id,120,'native-curio-instance-unverified98');return
            end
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
                if not save_entry(nil) then return end
                if entry.attempted_rarity~=nil then counts63.confirmed=counts63.confirmed+1
                else counts63.no_need=counts63.no_need+1 end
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
                entry.attempted_cost_types125=nil
				if not save_entry(entry) then return end
                counts63.confirmed=counts63.confirmed+1
            end
            -- A recovered step gets no implicit authority for the next one.
            if not epoch then return end
            if raw.locked or raw.is_locked or raw.pending or item.locked or item.is_locked or item.pending then
                return hold124('RARITY_LOCKED124',60)
            end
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
            local costs,totals=rarity_quote83(recipe,item)
            if not costs then return hold124('RARITY_COST_UNKNOWN124',120) end
            local gear_service=Managers and Managers.data_service and Managers.data_service.gear
            if not gear_service then postpone36(account,id,15,"gear-context-unknown83");return end
            local revision68=wallet_generation68()
            if not revision68 or not ledger.live109(mod,epoch) then return hold124('RARITY_EPOCH124') end
            -- Rarity does not delete gear or change a loadout reference. The
            -- current exact owner from the native profile service is required,
            -- not a second full account reference graph.
            local proof={id=id,owner=entry.character,epoch=epoch,totals=totals,wallet_scope={credits='account',plasteel='account',diamantine='account'}}
            current.read=epoch.profiles:fetch_all_profiles()
            return current.read:next(function(snapshot)
                if not is_current(mod,current) or not ledger.live109(mod,epoch) then return end
                local actual,refs=nil,{}
                for _,p in ipairs(type(snapshot)=='table' and type(snapshot.profiles)=='table' and snapshot.profiles or {}) do
                    if type(p)=='table' then
                        if p.character_id==entry.character then
                            if actual then return hold124('RARITY_PROFILE124') end
                            actual=p
                        end
                        for _,ref in pairs(type(p.loadout_item_ids)=='table' and p.loadout_item_ids or {}) do
                            if ref==id then refs[id]=true end
                        end
                    end
                end
                if not ledger.cross_refs111(epoch,{refs=refs},entry.character,{id},true) then return hold124('RARITY_SCOPE_OR_REFERENCE124') end
                proof.profile=actual
                if not actual or not actual.archetype or not profile.archetype
                    or actual.archetype.name~=profile.archetype.name
                    or dependencies.verify_godroll59(mod,item,actual)~=true then return hold124('RARITY_PROFILE124') end
                current.read=interfaces.wallet:account_wallets()
			return current.read:next(function(wallets)
				if not is_current(mod,current) then return end
                if revision68~=wallet_generation68() or guard.has_pending() or not ledger.live109(mod,epoch) then
                    return hold124('RARITY_EPOCH124')
                end
                local balances=wallet_values68(wallets,account)
                if not balances then return hold124("resource-unverified68",15) end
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
                    hold124("resource-reserve",RESOURCE_RECHECK68)
                    return
                end
                local function admission124()
                    local managers=Managers and Managers.data_service
                    if not managers or managers.gear~=gear_service or managers.crafting~=service
                        or mod.background_gear_mutation75()~=mutation83
                        or not is_current(mod,current) or not ledger.live109(mod,epoch)
                        or not ManualRarity60.allow_automatic_rarity() or guard.has_pending()
                        or revision68~=wallet_generation68() or interfaces.wallet~=current.wallet124
                        or epoch.backend.interfaces~=interfaces or interfaces.gear~=current.gear124
                        or item.rarity~=rarity or item.name~=name or rawget(item,'__gear_id')~=id
                        or ManualRarity60.maximum_rarity67()~=maximum67 or not recipe.can_craft({item=item})
                        or dependencies.verify_godroll59(mod,item,profile)~=true
                        or dependencies.trait_intent_pending59(mod,entry.character,id)
                        or not Reserve124.can_spend(balances,cost) then return 'RARITY_AUTHORITY124' end
                    local root=Consecration.qualified_root96(mod)
                    local rows=root and root[account]
                    if not rows or not Consecration.same96(rows[id],current.prior96) then return 'RARITY_ROW_CHANGED124' end
                    for other,row in pairs(rows) do
                        if other~=id and type(row)=='table' and row.attempted_rarity~=nil then
                            local types=row.attempted_cost_types125
                            for currency,amount in pairs(cost) do
                                if amount>0 and (type(types)~='table' or types[currency]~=false) then
                                    return 'RARITY_OUTSTANDING_COST124'
                                end
                            end
                        end
                    end
                    local fresh,amounts=rarity_quote83(recipe,item)
                    if not fresh or not table.equals(fresh,costs) or not table.equals(amounts,totals) then
                        return 'RARITY_QUOTE_CHANGED124'
                    end
                    return dependencies.write_blocker64(mod,id,proof)
                end
                local hold=admission124()
                if hold then return hold124(hold) end
                if type(item.name)~='string' or item.name=='' or tostring(raw.uuid or raw.gear_id or raw.gearId or id)~=id then
                    postpone36(account,id,120,'rarity-item-identity-unknown64');return
                end
                counts63.eligible=counts63.eligible+1
                local prior=table.clone(entry)
                entry.attempted_master64=item.name
                entry.attempted_cost_types125={credits=cost.credits>0,plasteel=cost.plasteel>0,diamantine=cost.diamantine>0}
                entry.attempted_rarity = rarity
				if not save_entry(entry) or not is_current(mod,current) then return end
				return current.scope.with_owned_call(function()
                    local changed=admission124()
                    if changed then
                        -- Only this stack can prove non-entry. Never erase a
                        -- prior intent on timeout, rejection or lost context.
                        if is_current(mod,current) and not save_entry(prior) then return end
                        return hold124(changed)
                    end
                    current.writing=true
                    counts63.started=counts63.started+1
				    trace27(mod, "dispatch", "before=" .. rarity .. " item=" .. id:sub(-8) .. " queue=" .. #ids)
					return service:upgrade_gadget_rarity(id, costs)
				end)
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
		if current.writing then counts63.ack=counts63.ack+1;trace27(mod, "response-received-awaiting-readback", "item=" .. id:sub(-8)) end
		finish(current)
	end, function(error_value)
        if not current.writing and not is_current(mod,current) then finish(current);return end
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
        ..string.format(' evaluated=%d eligible=%d no_need=%d held=%d retries=%d ack=%d',counts63.evaluated,counts63.eligible,counts63.no_need,counts63.held,counts63.retries,counts63.ack)
end

return Consecration
