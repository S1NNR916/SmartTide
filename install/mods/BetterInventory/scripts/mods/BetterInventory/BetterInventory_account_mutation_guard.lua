local Promise = require("scripts/foundation/utilities/promise")

local Guard = {}
local auto_crafter
local additional_busy
local host_mod
local owned_call_depth = 0
local blocked_notice_keys = {}
-- DMF owns this tiny table across Ctrl+Shift+R. It contains no views, promises,
-- callbacks or controller references; only native-write settlement counters.
local fence = { generation = 0, pending = 0 }
local generation = 0
local active = true
local installed_hooks = {}
local pack_values = table.pack or function(...)
	return { n = select("#", ...), ... }
end
local unpack_values = table.unpack or unpack

local SERVICE_MUTATIONS = {
	{
		path = "scripts/managers/data_service/services/store_service",
		methods = { "purchase_item", "purchase_item_with_wallet" },
		prefix = "store",
	},
	{
		path = "scripts/managers/data_service/services/crafting_service",
		methods = {
			"add_weapon_expertise",
			"extract_weapon_mastery",
			"replace_perk_in_weapon",
			"replace_trait_in_weapon",
			"upgrade_weapon_rarity",
			"upgrade_gadget_rarity",
		},
		prefix = "crafting",
	},
	{
		path = "scripts/managers/data_service/services/mastery_service",
		methods = { "claim_levels_by_new_exp", "purchase_traits", "switch_mark" },
		prefix = "mastery",
	},
	{
		path = "scripts/managers/data_service/services/gear_service",
		methods = { "delete_gear_batch" },
		prefix = "gear",
	},
	{
		path = "scripts/utilities/items",
		methods = { "set_item_id_as_favorite" },
		prefix = "items",
	},
}

local function log(level, message)
	local logger = host_mod and host_mod[level]

	if type(logger) == "function" then
		pcall(logger, host_mod, "%s", "[AutoCrafterGuard] " .. tostring(message))
	end
end

local function notify(message)
	local managers = rawget(_G, "Managers")
	local event_manager = managers and managers.event

	if event_manager and type(event_manager.trigger) == "function" then
		pcall(event_manager.trigger, event_manager, "event_add_notification_message", "custom", {
			line_1 = "Auto Crafter Helper",
			line_2 = message,
		})
	end
end

local function rejected(kind)
	return Promise.rejected({
		code = "better_inventory_auto_crafter_busy",
		description = "Auto Crafter has an account request in flight; " .. tostring(kind) .. " was blocked until it settles",
	})
end

local function rejected_invalid_mark(gear_id, mark_id)
	local description = "Malformed weapon-mark request was ignored (gear_id=" .. tostring(gear_id) .. ", mark_id=" .. tostring(mark_id) .. ")"

	log("error", description)
	notify(description)

	return Promise.rejected({
		code = "better_inventory_invalid_mark_request",
		description = description,
	})
end

function Guard.configure(dependencies)
	dependencies = dependencies or {}
	host_mod = dependencies.mod or host_mod
	auto_crafter = dependencies.auto_crafter or auto_crafter
	additional_busy = dependencies.additional_busy or additional_busy
	if host_mod and type(host_mod.persistent_table) == "function" then
		fence = host_mod:persistent_table("account_write_fence", { generation = 0, pending = 0 })
	end
	fence.generation = (fence.generation or 0) + 1
	fence.pending = fence.pending or 0
	generation = fence.generation
	active = true
	blocked_notice_keys = {}
end

function Guard.has_pending()
	return fence.pending > 0
end

function Guard.set_active(value)
	if active and value ~= true then
		fence.generation = fence.generation + 1
		generation = fence.generation
	end
	active = value == true
	-- DMF disables hooks before on_disabled. Retain only the account guard
	-- while a native write is pending; once settled it is a pass-through.
	if not active and Guard.has_pending() and host_mod and type(host_mod.hook_enable) == "function" then
		for _, hook in ipairs(installed_hooks) do
			pcall(host_mod.hook_enable, host_mod, hook[1], hook[2])
		end
	end
end

local function observe_settlement(result)
	if type(result) ~= "table" or type(result.next) ~= "function" then
		return
	end
	local state = fence
	if state.pending == 0 then
		state.owner_generation = generation
	end
	state.pending = state.pending + 1
	local settled = false
	local function settle()
		if not settled then
			settled = true
			state.pending = state.pending - 1
			if state.pending == 0 then state.owner_generation = nil end
		end
	end
	-- Observe the original promise, not a cancelable read wrapper or a
	-- controller-generation callback. Failure to attach stays fail-closed.
	local ok, err = pcall(result.next, result, settle, settle)
	if not ok then log("error", "Could not observe native write settlement: " .. tostring(err)) end
end

function Guard.scope()
	local epoch = generation
	return {
		with_owned_call = function(callback)
			if epoch ~= fence.generation then return rejected("stale runtime dispatch") end
			return Guard.with_owned_call(callback)
		end,
	}
end

function Guard.with_owned_call(callback)
	if type(callback) ~= "function" then
		error("owned account mutation callback is unavailable")
	end
	if not active or generation ~= fence.generation or fence.pending > 0 and fence.owner_generation ~= generation then
		return rejected("previous runtime dispatch")
	end

	owned_call_depth = owned_call_depth + 1
	local results = pack_values(pcall(callback))
	owned_call_depth = math.max(0, owned_call_depth - 1)

	if not results[1] then
		error(results[2])
	end
	observe_settlement(results[2])

	return unpack_values(results, 2, results.n)
end

function Guard.is_owned_call()
	return owned_call_depth > 0
end

local function invalidate_economic53(kind,first,settlement57)
    if not host_mod then return end
    if not settlement57 then host_mod._bi_economic_revision53=(host_mod._bi_economic_revision53 or 0)+1 end
    -- Exact target IDs are not XP, claimed levels or live unlock permission.
    -- A sacrifice never changes the catalogue. A claim/purchase may change
    -- valid ranks for its family; fence old readers without throwing away
    -- the rest of the account's exact identities.
    if kind=='mastery.purchase_traits' or kind=='mastery.claim_levels_by_new_exp' then
        local pattern=kind=='mastery.purchase_traits' and first or type(first)=='table' and first.mastery_id
        local cache=host_mod._bi_material_targets47
        if type(pattern)~='string' or pattern=='' or type(cache)~='table' or cache.schema57~=1 then
            host_mod._bi_catalog_epoch53=(host_mod._bi_catalog_epoch53 or 0)+1
            host_mod._bi_material_targets47=nil
        else
            cache.serial57=(cache.serial57 or 0)+1
            for k,row in pairs(cache.targets or {}) do
                if type(row)~='table' or row.pattern57==nil or row.pattern57==pattern then cache.targets[k]=nil end
            end
            for k,row in pairs(cache.shared57 or {}) do
                if type(row)~='table' or row.pattern57==nil or row.pattern57==pattern then cache.shared57[k]=nil end
            end
        end
    end
end

local function dispatch57(kind,original,service,...)
    local first=...
    invalidate_economic53(kind,first)
    local results=pack_values(original(service,...))
    local result=results[1]
    if (kind=='mastery.purchase_traits' or kind=='mastery.claim_levels_by_new_exp') and type(result)=='table' and type(result.next)=='function' then
        local mod_at_dispatch=host_mod
        local function settled()
            if host_mod==mod_at_dispatch then invalidate_economic53(kind,first,true) end
        end
        -- Observe both outcomes: an uncertain write must not leave a stale quote.
        pcall(result.next,result,settled,settled)
    end
    return unpack_values(results,1,results.n)
end

function Guard.intercept(kind, original, service, ...)
	if type(original) ~= "function" then
		return rejected(kind)
	end

        if kind=="items.set_item_id_as_favorite" and not Guard.is_owned_call() and host_mod then
            -- Static Items function: its first argument arrives as `service`.
            -- Reuse this existing interception; no second hook/owner is added.
            local ok,safety=pcall(host_mod.io_dofile,host_mod,"BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
            if ok and type(safety)=="table" and type(safety.clear_auto_favorite)=="function" then
                safety.clear_auto_favorite(host_mod,service)
            end
        end

	if kind == "mastery.switch_mark" then
		local gear_id, mark_id = ...

		if type(gear_id) ~= "string" or gear_id == "" or type(mark_id) ~= "string" or mark_id == "" then
			return rejected_invalid_mark(gear_id, mark_id)
		end
	end

	local pending = Guard.has_pending()
	local other_busy = false
	if type(additional_busy) == "function" then
		local ok, busy = pcall(additional_busy)
		other_busy = not ok or busy == true
	end
	local busy = pending or other_busy

	if auto_crafter and type(auto_crafter.is_busy) == "function" then
		local busy_ok, resolved_busy = pcall(auto_crafter.is_busy)
		busy = pending or other_busy or not busy_ok or resolved_busy == true
	end

	if Guard.is_owned_call() or not busy then
		if not busy then
			blocked_notice_keys = {}
		end

        return dispatch57(kind,original,service,...)
	end

	local snapshot_ok, snapshot = pcall(auto_crafter and type(auto_crafter.snapshot) == "function" and auto_crafter.snapshot or function() return {} end)
	snapshot = snapshot_ok and type(snapshot) == "table" and snapshot or {}
	local mutation_inflight = pending or other_busy or snapshot.operation_inflight == true or snapshot.operation_quarantined == true or (tonumber(snapshot.auxiliary_inflight_count) or 0) > 0

	if not mutation_inflight and auto_crafter and type(auto_crafter.interrupt_for_external_mutation) == "function" then
		local interrupt_ok, interrupted = pcall(auto_crafter.interrupt_for_external_mutation, kind)
		local after_ok, after_busy = pcall(auto_crafter.is_busy)

		if interrupt_ok and interrupted == true and after_ok and after_busy ~= true then
			log("warning", "Stopped Auto Crafter before external " .. tostring(kind) .. ".")
			notify("Auto Crafter stopped before your " .. tostring(kind) .. " request.")

            return dispatch57(kind,original,service,...)
		end
	end

	-- Native mastery initialization can retry the same mutation dozens of times
	-- in one frame. Keep rejecting every call, but surface only one warning for
	-- each unresolved operation so a safe interruption cannot create a toast
	-- storm when the player changes context.
	local notice_key = table.concat({
		tostring(kind),
		tostring(snapshot.operation_sequence),
		tostring(snapshot.operation_kind),
		tostring(snapshot.operation_quarantined),
		tostring(snapshot.auxiliary_inflight_count),
	}, "|")

	if not blocked_notice_keys[notice_key] then
		blocked_notice_keys[notice_key] = true
		log("warning", "Blocked external " .. tostring(kind) .. " while an Auto Crafter request is unresolved.")
		notify("Wait for the current Auto Crafter request to settle before " .. tostring(kind) .. ".")
	end

	return rejected(kind)
end

function Guard.install_hooks(mod)
	if not mod or type(mod.hook) ~= "function" then
		return false
	end

	local installed = 0

	for _, definition in ipairs(SERVICE_MUTATIONS) do
		local ok, service_class = pcall(require, definition.path)

		if ok and type(service_class) == "table" then
			for _, method_name in ipairs(definition.methods) do
				if type(service_class[method_name]) == "function" then
					local kind = definition.prefix .. "." .. method_name
					local hook_ok, hook_error = pcall(mod.hook, mod, service_class, method_name, function(original, service, ...)
						return Guard.intercept(kind, original, service, ...)
					end)

					if hook_ok then
						installed = installed + 1
						installed_hooks[#installed_hooks + 1] = { service_class, method_name }
					else
						log("error", "Could not hook " .. kind .. ": " .. tostring(hook_error))
					end
				end
			end
		end
	end

	log("info", string.format("Installed %d account-mutation interception hook(s).", installed))

	return installed > 0
end


Guard.SERVICE_MUTATIONS = SERVICE_MUTATIONS

return Guard
