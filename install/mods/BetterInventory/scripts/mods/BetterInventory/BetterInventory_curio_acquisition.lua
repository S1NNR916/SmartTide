local Promise = require("scripts/foundation/utilities/promise")
local CurioDomains = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_domains")
local CurioProfiles = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_profiles")
local CurioLedger = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_ledger")
local CurioStore = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_store")
local CurioPurchase = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_purchase")
local PromiseContainer

do
	local promise_container_ok, promise_container_module = pcall(require, "scripts/utilities/ui/promise_container")

	if promise_container_ok and type(promise_container_module) == "table" then
		PromiseContainer = promise_container_module
	end
end

local Consecration = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_consecration")
local CurioAcquisition = {}
local Operations=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_operations")
local runtime={}
local ports={}
local approval={}

local favorite_integration

local MORNINGSTAR_DELAY = 6
local OPERATIVE_SELECTION_DELAY = 1
local MAX_SCAN_ATTEMPTS = 3
local MAX_ROTATION_WAIT_ATTEMPTS = 6
local RETRY_DELAY = 5
local SCHEDULER_POLL_INTERVAL = 1
local STORE_ROTATION_GRACE_MS = 5000
local MAX_PENDING_REPORT_ITEMS = 8
local MAX_PENDING_REPORTS = 8
local MAX_ERROR_TEXT_LENGTH = 1000
local ROTATION_HISTORY_SETTING_ID = "_automatic_curio_rotation_history"

local state = {
    earned={}, lane=0, cursors={}, retry={},
	active_context = nil,
	account_key = nil,
	rotation_history = nil,
	next_rotation_at_ms = nil,
	rotation_boundary_ms = nil,
	ledger_rotation_boundary_ms = nil,
	context_entry_id = 0,
	report_sequence = 0,
	entry_consumed = false,
	scheduled_reason = nil,
	scheduler_poll_elapsed = 0,
	completed = false,
	elapsed = 0,
	hub_character_id = nil,
	last_delivered_report_account = nil,
	last_delivered_report_id = nil,
	read_promise_container = nil,
	read_request_generation = 0,
	read_request_clock = 0,
	read_request_started_at = {},
	oldest_read_request_age = 0,
	active_read_requests = 0,
	operation_snapshot = nil,
	purchase_requests_inflight = 0,
	scan_attempts = 0,
	rotation_wait_attempts = 0,
	resume_consumed_rotation = false,
	pass_dispatched = false,
	scheduled = false,
	started = false,
	token = 0,
}
local processed_offer_keys = {}

-- A purchase POST cannot be cancelled once sent, so an "in_flight" key must
-- outlive context changes or a re-entered context could buy the same offer
-- twice. "unknown" (ambiguous timeout) is kept too unless the store rotated.
local function clear_processed_offer_keys(keep_unknown)
    keep_unknown=true
	-- Mutate in place: a pass already running holds this table.
	for key, value in pairs(processed_offer_keys) do
		if not (value == "in_flight" or keep_unknown and value == "unknown") then
			processed_offer_keys[key] = nil
		end
	end
end

local function new_read_promise_container()
	if PromiseContainer and type(PromiseContainer.new) == "function" then
		local success, container = pcall(PromiseContainer.new, PromiseContainer)

		if success and container then
			return container
		end
	end

	-- Older/partial test or game environments may not expose the UI helper.
	-- Keep the ownership contract locally: cancellation is best-effort, while
	-- generation checks still make every late callback inert.
	local fallback = {
		_promises = {},
	}

	function fallback:cancel_on_destroy(promise)
		if not promise then
			return promise
		end

		local pending = type(promise.is_pending) ~= "function" or promise:is_pending()

		if pending then
			self._promises[promise] = true

			if type(promise.next) == "function" and type(promise.catch) == "function" then
				promise:next(function()
					self._promises[promise] = nil
				end):catch(function()
					self._promises[promise] = nil
				end)
			end
		end

		return promise
	end

	function fallback:destroy()
		for promise in pairs(self._promises) do
			if type(promise.cancel) == "function" then
				pcall(promise.cancel, promise)
			end
		end

		self._promises = {}
	end

	return fallback
end

state.read_promise_container = new_read_promise_container()

local function log_info(mod, message)
	if mod and type(mod.info) == "function" then
		mod:info("[Automatic Curio Buyer] " .. message)
	end
end

local function log_diagnostic(mod, message)
	if mod and mod:get("automatic_curio_diagnostic_logging") == true then
		log_info(mod, message)
	end
end

local function new_scan_diagnostics()
	return {
		curios = 0,
		enabled_profiles = 0,
		eligible = 0,
		exclusions = {},
		offer_errors = 0,
		offer_errors_logged = 0,
		offers = 0,
		profiles = 0,
		storefronts = 0,
	}
end

local function count_exclusion(diagnostics, reason)
	if diagnostics and reason then
		local exclusions = diagnostics.exclusions

		exclusions[reason] = (exclusions[reason] or 0) + 1
	end
end

local function exclusion_summary(exclusions)
	local entries = {}

	for reason, count in pairs(exclusions or {}) do
		entries[#entries + 1] = string.format("%s=%d", reason, count)
	end

	table.sort(entries)

	return #entries > 0 and table.concat(entries, ", ") or "none"
end

local function log_scan_summary(mod, diagnostics)
	log_diagnostic(mod, string.format(
		"Scan diagnostics: profiles=%d, enabled_profiles=%d, storefronts=%d, offers=%d, offer_errors=%d, Curios=%d, eligible=%d; Curio exclusions: %s.",
		diagnostics.profiles,
		diagnostics.enabled_profiles,
		diagnostics.storefronts,
		diagnostics.offers,
		diagnostics.offer_errors,
		diagnostics.curios,
		diagnostics.eligible,
		exclusion_summary(diagnostics.exclusions)
	))
end

local function error_text(error_value)
	local result

	if type(error_value) == "table" then
		local message = error_value.message or error_value.error or error_value[1]

		if message then
			result = tostring(message)
		elseif type(table.tostring) == "function" then
			result = table.tostring(error_value, 2)
		end
	end

	result = result or tostring(error_value)

	if #result > MAX_ERROR_TEXT_LENGTH then
		return string.sub(result, 1, MAX_ERROR_TEXT_LENGTH) .. "... [truncated]"
	end

	return result
end

local function enabled(mod)
	return mod:get("enable_automatic_curio_acquisition") == true or mod:get("automatic_earned_mastery99")==true
end

local function current_game_mode_name()
	local managers = Managers
	local game_mode = managers and managers.state and managers.state.game_mode

	if not game_mode or type(game_mode.game_mode_name) ~= "function" then
		return
	end

	local success, name = pcall(game_mode.game_mode_name, game_mode)

	return success and name or nil
end

local function is_morningstar()
	local name = current_game_mode_name()

	return name == "hub" or name == "hub_singleplay"
end

local function is_operative_selection()
	local ui_manager = Managers and Managers.ui

	if not ui_manager or type(ui_manager.view_active) ~= "function" then
		return false
	end

	local success, active = pcall(ui_manager.view_active, ui_manager, "main_menu_view")

	return success and active == true
end

local function local_player_safe()
	local player_manager = Managers and Managers.player

	if not player_manager or type(player_manager.local_player_safe) ~= "function" then
		return
	end

	local success, player = pcall(player_manager.local_player_safe, player_manager, 1)

	return success and player or nil
end

local function current_character_id()
	local player = local_player_safe()

	if not player or player.__deleted or type(player.character_id) ~= "function" then
		return
	end

	local success, character_id = pcall(player.character_id, player)

	return success and character_id or nil
end

local function backend_ready()
	local backend = Managers and Managers.backend
	local data_service = Managers and Managers.data_service

	if not backend or type(backend.authenticated) ~= "function" then
		return false
	end

	local authenticated, value = pcall(backend.authenticated, backend)

	if not authenticated or not value then
		return false
	end

	return type(backend.interfaces) == "table" and data_service and data_service.profiles
end

local function application_time()
	if Application and type(Application.time_since_launch) == "function" then
		local success, value = pcall(Application.time_since_launch)

		if success and type(value) == "number" then
			return value
		end
	end

	return 0
end

local function server_time()
	local backend = Managers and Managers.backend

	if backend and type(backend.get_server_time) == "function" then
		local success, value = pcall(backend.get_server_time, backend, application_time())

		if success and type(value) == "number" then
			return value
		end
	end
end

local function current_account_key()
	local backend = Managers and Managers.backend

	if backend and type(backend.account_id) == "function" then
		local success, account_id = pcall(backend.account_id, backend)

		if success and account_id ~= nil and tostring(account_id) ~= "" then
			return tostring(account_id)
		end
	end

	local player = local_player_safe()

	if player and not player.__deleted and type(player.account_id) == "function" then
		local success, account_id = pcall(player.account_id, player)

		if success and account_id ~= nil and tostring(account_id) ~= "" then
			return tostring(account_id)
		end
	end

	return "default"
end

local function sane_rotation_boundary(value, now)
	return CurioLedger.sane_rotation_boundary(value, now)
end

local function fallback_rotation_boundary(now)
	return CurioLedger.fallback_rotation_boundary(now)
end

local function sanitize_pending_report_item(source)
	return CurioLedger.sanitize_pending_report_item(source)
end

local function sanitize_pending_report(source)
	return CurioLedger.sanitize_pending_report(source)
end

local function sanitize_rotation_history(source, now)
	return CurioLedger.sanitize_rotation_history(source, now)
end

local function ensure_rotation_history(mod)
	return CurioLedger.ensure_rotation_history(mod, state)
end

local function commit_rotation_boundary(mod, boundary_ms, context)
	return CurioLedger.commit_rotation_boundary(mod, state, boundary_ms, context)
end

local function rotation_gate_status(mod)
	return CurioLedger.rotation_gate_status(mod, state)
end

local function compatible_promise(value)
	return value and type(value.next) == "function" and type(value.catch) == "function"
end

local function reset_read_requests(reopen)
	local purchase_pass = state.purchase_pass

	if state.read_promise_container and type(state.read_promise_container.destroy) == "function" then
		pcall(state.read_promise_container.destroy, state.read_promise_container)
	end

	-- A cancelled read never settles, so a purchase pass waiting on one must
	-- report its confirmed spends now.
	if purchase_pass then
		purchase_pass.flush()
	end

	state.read_request_generation = state.read_request_generation + 1
	state.active_read_requests = 0
	state.read_request_started_at = {}
	state.oldest_read_request_age = 0
	state.read_promise_container = reopen == false and nil or new_read_promise_container()
end

local function update_read_request_metrics(dt)
	state.read_request_clock = state.read_request_clock + math.max(tonumber(dt) or 0, 0)
	local oldest_age = 0

	for _, started_at in pairs(state.read_request_started_at) do
		oldest_age = math.max(oldest_age, state.read_request_clock - started_at)
	end

	state.oldest_read_request_age = oldest_age
end

local function track_read_promise(promise)
	if not compatible_promise(promise) then
		return promise
	end

	local request_generation = state.read_request_generation
	local released = false
	local request_id = tostring(promise) .. ":" .. tostring(state.active_read_requests + 1)
	state.read_request_started_at[request_id] = state.read_request_clock
	state.active_read_requests = state.active_read_requests + 1

	local function release_request()
		if released then
			return
		end

		released = true
		state.read_request_started_at[request_id] = nil

		if request_generation == state.read_request_generation then
			state.active_read_requests = math.max(state.active_read_requests - 1, 0)
		end
	end

	local tracked = promise

	if state.read_promise_container and type(state.read_promise_container.cancel_on_destroy) == "function" then
		local track_ok, tracked_promise = pcall(state.read_promise_container.cancel_on_destroy, state.read_promise_container, promise)

		if track_ok and tracked_promise then
			tracked = tracked_promise
		end
	end

	tracked:next(release_request):catch(release_request)

	return tracked
end

local function rejected(reason)
	return Promise.rejected(reason)
end

local function rotation_pending(reason)
	return rejected({
		kind = "store_rotation_pending",
		message = reason,
	})
end

local function call_promise(object, method, ...)
	if type(object) ~= "table" or type(method) ~= "function" then
		return rejected("required backend method is unavailable")
	end

	local success, result = pcall(method, object, ...)

	if not success then
		return rejected(result)
	end

	if not compatible_promise(result) then
		return rejected("backend method returned no compatible promise")
	end

	return result
end

local function context_is_current(mod, token)
	local snapshot = state.operation_snapshot

	if type(snapshot) == "table" and snapshot.token == token then
		if not CurioDomains.context.matches(snapshot, state) then
			return false
		end
	elseif not CurioDomains.context.token_matches(state, token) then
		return false
	end

	if not enabled(mod) then
		return false
	end

	if state.active_context == "morningstar" then
		return is_morningstar()
	elseif state.active_context == "operative_selection" then
		return mod:get("automatic_curio_scan_operative_selection") == true and is_operative_selection()
	end

	return false
end

local function archetype_name(profile)
	return CurioProfiles.archetype_name(profile)
end

local function localized_class_name(profile)
	return CurioProfiles.class_name(profile)
end

local function character_name(profile)
	return CurioProfiles.character_name(profile)
end

local function profile_label(profile)
	return CurioProfiles.profile_label(profile)
end

local function cache_profiles(mod, profiles)
	return CurioProfiles.cache_profiles(mod, profiles)
end

local function profile_is_enabled(mod, profile)
	return CurioProfiles.profile_is_enabled(mod, profile)
end

CurioProfiles.configure({
	call_promise = call_promise,
	error_text = error_text,
	is_morningstar = is_morningstar,
	is_operative_selection = is_operative_selection,
	log_diagnostic = log_diagnostic,
	log_info = log_info,
	track_read_promise = track_read_promise,
})

CurioLedger.configure({
	account_key = current_account_key,
	enabled = enabled,
	log_info = log_info,
	on_account_changed = function()
		CurioProfiles.reset_context()
        state.earned={} state.retry={} state.coverage=nil state.last_tracks=nil state.curio_keepers=nil
        state.catalogue_rest={} state.catalogue_until=nil approval={}
		processed_offer_keys = {}
	end,
	server_time = server_time,
})

local function normalized_offer(mod, profile, offer, diagnostics, route, snapshot)
	return CurioStore.normalized_offer(mod, profile, offer, diagnostics,route,snapshot)
end

local function candidate_key(candidate)
	return CurioStore.candidate_key(candidate)
end

local function fetch_storefront(profile,route)
	return CurioStore.fetch_storefront(profile,route)
end

local function scan_candidates(mod, token, minimum_rotation_boundary_ms)
	return CurioStore.scan_candidates(mod, token, minimum_rotation_boundary_ms, processed_offer_keys)
end

local function revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle)
	return CurioPurchase.revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys)
end

CurioStore.configure({
    state=state,ledger=CurioLedger,guard=ports,
	application_time = application_time,
	archetype_name = archetype_name,
	cache_profiles = cache_profiles,
	call_promise = call_promise,
	character_name = character_name,
	context_is_current = context_is_current,
	count_exclusion = count_exclusion,
	error_text = error_text,
	localized_class_name = localized_class_name,
	log_diagnostic = log_diagnostic,
	log_info = log_info,
	log_scan_summary = log_scan_summary,
	new_scan_diagnostics = new_scan_diagnostics,
	profile_is_enabled = profile_is_enabled,
	profile_label = profile_label,
	rejected = rejected,
	rotation_pending = rotation_pending,
	sane_rotation_boundary = sane_rotation_boundary,
	server_time = server_time,
	track_read_promise = track_read_promise,
})

CurioPurchase.configure({
    state=state,ledger=CurioLedger,store=CurioStore,now=server_time,
	call_promise = call_promise,
	candidate_key = candidate_key,
	context_is_current = context_is_current,
	error_text = error_text,
	fetch_storefront = fetch_storefront,
	log_diagnostic = log_diagnostic,
	log_info = log_info,
	normalized_offer = normalized_offer,
	profile_is_enabled = profile_is_enabled,
	rejected = rejected,
	track_read_promise = track_read_promise,
})

local function notify(mod, title_id, description, final_line, final_line_color)
	local event_manager = Managers and Managers.event

	if not event_manager or type(event_manager.trigger) ~= "function" then
		return false
	end

	local success = pcall(event_manager.trigger, event_manager, "event_add_notification_message", "custom", {
		line_1 = mod:localize(title_id),
		line_1_color = Color.terminal_text_header(255, true),
		line_2 = description,
		line_2_color = Color.white(255, true),
		line_3 = final_line,
		line_3_color = final_line_color,
	})

	return success
end

local function notify_no_eligible(mod)
	if mod:get("automatic_curio_disable_no_eligible_notification") == true then
		return false
	end

	notify(mod, "automatic_curio_none_title", mod:localize("automatic_curio_none_description"))

	return true
end

local function color_channel(mod, setting_id, fallback)
	local value = tonumber(mod:get(setting_id)) or fallback

	return math.floor(math.max(0, math.min(255, value)) + 0.5)
end

local function candidate_line(mod, candidate)
	if candidate.weapon_name then
        return string.format("%s - %s (%d)",candidate.character_name or candidate.class_name,candidate.weapon_name,candidate.item_level)
    end
    local config = candidate.primary_config
	local defaults = config.color_default
	local prefix = config.color_prefix
	local red = color_channel(mod, prefix .. "_r", defaults[1])
	local green = color_channel(mod, prefix .. "_g", defaults[2])
	local blue = color_channel(mod, prefix .. "_b", defaults[3])
	local value = tonumber(candidate.primary_value)
	local shown_value = value and (value == math.floor(value) and tostring(math.floor(value)) or tostring(value)) or "?"
	local owner = candidate.character_name and string.format("%s(%s)", candidate.character_name, candidate.class_name) or candidate.class_name
	local text = string.format("%s: %s%s %s (%d)", owner, shown_value, config.unit, mod:localize(config.label_id), candidate.item_level)

	return string.format("{#color(%d,%d,%d)}%s{#reset()}", red, green, blue, text)
end

local function candidate_lines(mod, candidates, partial_failure)
	local lines = {}

	for index = 1, #candidates do
		lines[#lines + 1] = candidate_line(mod, candidates[index])
	end

	if partial_failure then
		lines[#lines + 1] = mod:localize("automatic_curio_partial_failure")
	end

	return table.concat(lines, "\n")
end

local function format_currency(value)
	local value_string = tostring(math.floor((tonumber(value) or 0) + 0.5))
	local formatted = ""
	local count = 0

	for index = #value_string, 1, -1 do
		if count == 3 then
			formatted = " " .. formatted
			count = 0
		end

		formatted = string.sub(value_string, index, index) .. formatted
		count = count + 1
	end

	return formatted
end

local function localized_currency_name(currency)
	local localization_ids = {
		credits = "loc_currency_name_credits",
		marks = "loc_currency_name_marks",
	}
	local localization_id = localization_ids[currency]

	if localization_id and type(Localize) == "function" then
		local success, name = pcall(Localize, localization_id)

		if success and type(name) == "string" and name ~= "" then
			return name
		end
	end

	return tostring(currency)
end

local function spending_line(mod, purchased)
	local totals = {}
	local currencies = {}

	for index = 1, #purchased do
		local candidate = purchased[index]
		local currency = candidate.currency

		if totals[currency] == nil then
			currencies[#currencies + 1] = currency
			totals[currency] = 0
		end

		totals[currency] = totals[currency] + candidate.price
	end

	table.sort(currencies)

	local lines = {}

	for index = 1, #currencies do
		local currency = currencies[index]
		local amount_and_currency = string.format("%s %s", format_currency(totals[currency]), localized_currency_name(currency))

		lines[#lines + 1] = mod:localize("automatic_curio_currency_spent_label") .. " " .. amount_and_currency
	end

	return #lines > 0 and "\n" .. table.concat(lines, "\n") or nil
end

local function compact_pending_report_item(candidate)
	if candidate and candidate.weapon_name then
        return sanitize_pending_report_item({character_id=candidate.character_id,character_name=candidate.character_name,
            class_name=candidate.class_name,item_level=candidate.item_level,label_id="bi_weapon_power",primary_value=candidate.item_level,
            weapon_name=candidate.weapon_name,price=candidate.price,currency=candidate.currency,unit=""})
    end
    local config = candidate and candidate.primary_config

	if not candidate or type(config) ~= "table" then
		return
	end

	return sanitize_pending_report_item({
		character_id = candidate.character_id,
		character_name = candidate.character_name,
		class_name = candidate.class_name,
		item_level = candidate.item_level,
		label_id = config.label_id,
		primary_value = candidate.primary_value,
		price = candidate.price,
		unit = config.unit,
		currency = candidate.currency,
	})
end

local function build_pending_report(account_key, context, purchased, insufficient, partial_failure, notification_dispatched)
	state.report_sequence = state.report_sequence + 1
	local report = {
		account_key = account_key,
		context = context,
		created_at_ms = server_time() or 0,
		insufficient = {},
		notification_dispatched = notification_dispatched == true,
		partial_failure = partial_failure == true,
		purchased = {},
		report_id = string.format("%s:%s:%d:%d", tostring(context), tostring(math.floor(server_time() or application_time())), state.context_entry_id, state.report_sequence),
		spent = {
			credits = 0,
			marks = 0,
		},
	}

	for _, source in ipairs({
		{field = "purchased", values = purchased},
		{field = "insufficient", values = insufficient},
	}) do
		for index = 1, #(source.values or {}) do
			if #report.purchased + #report.insufficient >= MAX_PENDING_REPORT_ITEMS then
				break
			end

			local item = compact_pending_report_item(source.values[index])

			if item then
				report[source.field][#report[source.field] + 1] = item
				if source.field == "purchased" and report.spent[item.currency] then
					report.spent[item.currency] = report.spent[item.currency] + item.price
				end
			end
		end
	end

	return sanitize_pending_report(report)
end

local function persist_pending_report(mod, account_key, report)
	if not report or not account_key then
		return false
	end

	local history = state.rotation_history
    if not history or account_key~=state.account_key then return false end
	local entry = history.accounts[account_key] or {}
	local pending_reports = CurioDomains.reports.upsert_bounded(entry.pending_reports or {}, report, MAX_PENDING_REPORTS)

	-- Preserve the newest bounded history. A prune is preferable to allowing
	-- account settings to grow without limit, and delivery remains ordered
	-- for every report retained in the queue.

	entry.pending_reports = pending_reports
	history.accounts[account_key] = entry

	local success = CurioLedger.save(mod,state)

	if not success then
		log_info(mod, "Could not persist the pending Automatic Curio Buyer report; the confirmed result remains in the current session log.")
	elseif state.account_key == account_key then
		state.rotation_history = history
	end

	return success
end

local function pending_report_item_line(mod, item)
	local owner = item.character_name ~= "" and string.format("%s(%s)", item.character_name, item.class_name) or item.class_name
	if item.weapon_name then return string.format("%s - %s (%d)",owner,item.weapon_name,item.item_level) end
    local shown_value = item.primary_value == math.floor(item.primary_value) and tostring(math.floor(item.primary_value)) or tostring(item.primary_value)
	local label = item.label_id

	if type(mod.localize) == "function" then
		local success, localized = pcall(mod.localize, mod, item.label_id)

		if success and type(localized) == "string" and localized ~= "" then
			label = localized
		end
	end

	return string.format("%s: %s%s %s (%d)", owner, shown_value, item.unit, label, item.item_level)
end

local function pending_report_description(mod, report)
	local lines = {}

	for index = 1, #report.purchased do
		lines[#lines + 1] = pending_report_item_line(mod, report.purchased[index])
	end

	if #report.insufficient > 0 then
		local insufficient_lines = {}

		for index = 1, #report.insufficient do
			insufficient_lines[#insufficient_lines + 1] = pending_report_item_line(mod, report.insufficient[index])
		end

		lines[#lines + 1] = mod:localize("automatic_curio_insufficient_title") .. ": " .. table.concat(insufficient_lines, "; ")
	end

	if report.partial_failure then
		lines[#lines + 1] = mod:localize("automatic_curio_partial_failure")
	end

	return table.concat(lines, "\n")
end

local function deliver_pending_report(mod)
	if not is_morningstar() or is_operative_selection() then
		return false
	end

	local account_key = state.account_key
	local history = state.rotation_history

	if not account_key or type(history) ~= "table" then
		return false
	end

	local entry = history.accounts[account_key]
	local pending_reports = entry and entry.pending_reports
	local report = pending_reports and pending_reports[1]

	if not report then
		return false
	end

	local already_dispatched = report.notification_dispatched == true or state.last_delivered_report_account == account_key and state.last_delivered_report_id == report.report_id

	if not already_dispatched then
		local title_id = #report.purchased > 0 and "automatic_curio_purchased_title" or "automatic_curio_insufficient_title"
		local delivered = notify(
			mod,
			title_id,
			pending_report_description(mod, report),
			spending_line(mod, report.purchased),
			Color.terminal_corner_selected(255, true)
		)

		if not delivered then
			return false
		end

		state.last_delivered_report_account = account_key
		state.last_delivered_report_id = report.report_id
	end

	local remaining_reports, removed_report = CurioDomains.reports.remove_head(pending_reports)

	if removed_report ~= report then
		return false
	end

	entry.pending_reports = remaining_reports
	local success = CurioLedger.save(mod,state)

	if not success then
		table.insert(remaining_reports, 1, report)
		entry.pending_reports = remaining_reports
		return false
	end

	if state.account_key == account_key then
		state.rotation_history = history
	end

	local action = already_dispatched and "Acknowledged" or "Delivered"

	log_info(mod, action .. " the pending Automatic Curio Buyer report from " .. tostring(report.context) .. " (" .. tostring(report.report_id) .. ").")

	return true
end

local function refresh_after_purchase()
    local gear=Managers and Managers.data_service and Managers.data_service.gear
    if gear and gear.invalidate_gear_cache then pcall(gear.invalidate_gear_cache,gear) end
	local store_service = Managers and Managers.data_service and Managers.data_service.store

	if store_service and type(store_service.invalidate_wallets_cache) == "function" then
		pcall(store_service.invalidate_wallets_cache, store_service)
	end

	local event_manager = Managers and Managers.event

	if event_manager and type(event_manager.trigger) == "function" then
		pcall(event_manager.trigger, event_manager, "event_force_wallet_update")
		pcall(event_manager.trigger, event_manager, "event_force_refresh_inventory")
	end
end

local function report_purchase_outcomes(mod, purchased, insufficient, partial_failure, report_context, report_account_key)
	local reported = false
	local notifications_dispatched = true

	if #purchased > 0 then
		notifications_dispatched = notify(
			mod,
			"automatic_curio_purchased_title",
			candidate_lines(mod, purchased, partial_failure),
			spending_line(mod, purchased),
			Color.terminal_corner_selected(255, true)
		) and notifications_dispatched
		reported = true
	end

	if #insufficient > 0 then
		notifications_dispatched = notify(mod, "automatic_curio_insufficient_title", candidate_lines(mod, insufficient, false)) and notifications_dispatched
		reported = true
	end

	if report_context == "operative_selection" and (#purchased > 0 or #insufficient > 0) then
		local pending_report = build_pending_report(report_account_key, report_context, purchased, insufficient, partial_failure, notifications_dispatched)

		if pending_report then
			-- Persist whether the immediate notification was dispatched. Unlike a
			-- Lua-local marker, this survives module/VM recreation during the loading
			-- transition. Failed dispatches remain eligible for Morningstar fallback.
			persist_pending_report(mod, report_account_key, pending_report)
		end
	end

	return reported
end

local function finish_pass(delay)
    state.wait=delay or 1.5
    state.scan_attempts=0
	state.resume_consumed_rotation = false
	state.completed = true
	state.scheduled = false
	state.started = false
	state.scheduled_reason = nil
end

local function purchase_candidates(mod, token, candidates, boundary_ms, owned_policy)
	local purchased = {}
	local consecrate_purchases = mod:get("automatic_curio_consecrate_transcendent") ~= false
	local insufficient = {}
	local report_account_key = state.account_key
	local report_context = state.active_context
	local boundary_committed = false
	local chain = Promise.resolved()
	local pass = {}
	local reported = false
	local posts_inflight = 0
    local purchase_lease

	-- Every pass reports its confirmed spends exactly once.
	local function claim_report()
		if state.purchase_pass == pass then
			state.purchase_pass = nil
		end

		if reported then
			return false
		end

		reported = true

		return true
	end

	local function report_cancelled_pass(partial_failure, error_value)
		if not claim_report() then
			return
		end

		if #purchased > 0 then
			refresh_after_purchase()
		end

		report_purchase_outcomes(mod, purchased, insufficient, partial_failure, report_context, report_account_key)

		if error_value ~= nil then
			log_info(mod, string.format("Reported %d purchase(s) and %d insufficient-funds match(es) after a cancelled pass encountered an error: %s", #purchased, #insufficient, error_text(error_value)))
		elseif #purchased > 0 or #insufficient > 0 then
			log_diagnostic(mod, string.format("Reported %d purchase(s) and %d insufficient-funds match(es) after the pass was cancelled.", #purchased, #insufficient))
		end
	end

	-- Called when the read container is torn down. A pass waiting on a purchase
	-- POST (never cancelled) still settles and reports itself.
	function pass.flush()
		if posts_inflight == 0 then
			report_cancelled_pass(false)
		end
	end

	-- Backend logout cancelled a POST that may have reached the server; it never
	-- settles. Report once as uncertain; its offer key and boundary stay committed.
	function pass.abandon()
        if purchase_lease then runtime.release("automatic_purchase",purchase_lease) purchase_lease=nil end
		local uncertain = posts_inflight > 0
		state.purchase_requests_inflight = math.max(0, state.purchase_requests_inflight - posts_inflight)
		posts_inflight = 0
		if not claim_report() then
			return
		end
		report_purchase_outcomes(mod, purchased, insufficient, uncertain, report_context, report_account_key)
		if uncertain and #purchased == 0 then
			notify(mod, "automatic_curio_failed_title", mod:localize("automatic_curio_failed_description"))
		end
	end

	state.purchase_pass = pass

	local function commit_before_purchase()
		if boundary_committed then
			return
		end

		boundary_committed = commit_rotation_boundary(mod, boundary_ms, state.active_context)
	end

    local function purchase_dispatched(current,wallet)
        if not runtime.current(owned_policy) then return end
        commit_before_purchase()

		if not boundary_committed then
			-- Raised before the POST: the pass stops safely and nothing is spent.
			error("rotation boundary could not be committed before purchase")
		end

		purchase_lease=runtime.acquire("automatic_purchase")
        if not purchase_lease then return end
        local ok,receipt=pcall(CurioLedger.remember,mod,state,current,wallet)
        if not ok or not receipt then
            runtime.release("automatic_purchase",purchase_lease)
            purchase_lease=nil
            log_info(mod,"Could not persist the selected offer before purchase.")
            return
        end
        state.pass_dispatched = true
        state.purchase_requests_inflight = state.purchase_requests_inflight + 1
		posts_inflight = posts_inflight + 1
        return receipt
	end

	local function purchase_settled()
        if purchase_lease then runtime.release("automatic_purchase",purchase_lease) purchase_lease=nil end
		state.purchase_requests_inflight = math.max(0, state.purchase_requests_inflight - 1)
		posts_inflight = math.max(0, posts_inflight - 1)
	end

	for index = 1, #candidates do
		local candidate = candidates[index]

		chain = chain:next(function()
			if not context_is_current(mod, token) then
				return
			elseif not CurioStore.candidate_improves_owned(candidate, owned_policy) then
				log_diagnostic(mod, string.format(
					"Skipped %s Curio offer %s at item level %s because it does not improve the operative's configured top-%d set.",
					tostring(candidate.primary_trait or "?"),
					tostring(candidate.offer_id or "?"),
					tostring(candidate.item_level or "?"),
					tonumber(owned_policy and owned_policy.target) or 0
				))

				return
			end

			return revalidate_and_purchase(mod, token, candidate, purchase_dispatched, purchase_settled):next(function(result)
				if result and result.status == "purchased" and result.candidate then
					if consecrate_purchases and result.candidate.curio_is_godroll==true then
						local saved, save_error = pcall(Consecration.enqueue, mod, report_account_key, result.candidate.character_id, result.purchased_items)
						if not saved then log_info(mod, "Could not persist Curio consecration receipt: " .. tostring(save_error)) end
					end
					if result.candidate.kind=="curio" and favorite_integration and type(favorite_integration.favorite_purchase_items) == "function" then
						pcall(favorite_integration.favorite_purchase_items, mod, result.purchased_items, "automatic_curio_favorite_purchased_curios", result.candidate.character_id)
					end

					purchased[#purchased + 1] = result.candidate
					CurioStore.record_owned_candidate(result.candidate, owned_policy)
				elseif result and result.status == "insufficient_funds" and result.candidate then
					insufficient[#insufficient + 1] = result.candidate
				end
			end)
		end)
	end

	chain:next(function()
		if not context_is_current(mod, token) then
			-- A purchase POST cannot be cancelled once sent. If the user disables the
			-- feature, changes a filter, or leaves the hub while that request is in
			-- flight, still acknowledge every confirmed spend. The invalid token keeps
			-- the remaining queue inert and must not mutate the newer session state.
			report_cancelled_pass(false)

			return
		end

		-- No purchase was dispatched, but the current pass completed its full
		-- candidate queue. Consume this rotation after final evaluation so empty
		-- and insufficient-funds passes do not repeat on every context entry.
		if not boundary_committed then
			commit_rotation_boundary(mod, boundary_ms, state.active_context)
		end

		finish_pass()

		if not claim_report() then
			return
		end

		if #purchased > 0 then
			refresh_after_purchase()
		end

		local any_reported = report_purchase_outcomes(mod, purchased, insufficient, false, report_context, report_account_key)

		if any_reported then
			log_info(mod, string.format("Purchase pass completed with %d purchase(s) and %d insufficient-funds match(es).", #purchased, #insufficient))
		else
			notify_no_eligible(mod)
			log_diagnostic(mod, "No eligible Curios were available after final revalidation.")
		end
	end):catch(function(error_value)
		if not context_is_current(mod, token) then
			report_cancelled_pass(true, error_value)

			return
		end

		finish_pass()

		if not claim_report() then
			return
		end

		if #purchased > 0 then
			refresh_after_purchase()
		end

		report_purchase_outcomes(mod, purchased, insufficient, true, report_context, report_account_key)

		if #purchased == 0 then
			notify(mod, "automatic_curio_failed_title", mod:localize("automatic_curio_failed_description"))
		end

		log_info(mod, "Purchase queue stopped safely: " .. error_text(error_value))
	end)
end

local function schedule_scan_retry(mod, token, error_value)
	if not context_is_current(mod, token) then
		return
	end

	if type(error_value) == "table" and error_value.kind == "store_rotation_pending" then
		state.started = false
		state.rotation_wait_attempts = state.rotation_wait_attempts + 1

		if state.rotation_wait_attempts >= MAX_ROTATION_WAIT_ATTEMPTS then
			-- A persistent boundary mismatch must not refetch every profile and
			-- storefront for the whole session. Give up without committing the
			-- boundary; the next context entry or settings change retries, and an
			-- unproven boundary must not arm the store-refresh rescan.
			state.rotation_boundary_ms = nil
			finish_pass()
			log_info(mod, "Store rotation did not publish after bounded waits; stopping this pass without consuming the rotation: " .. error_text(error_value))
			return
		end

		-- Back off (RETRY_DELAY more seconds per wait) instead of polling at 1-5 s.
		state.elapsed = CurioDomains.scheduler.next_retry_delay(state.active_context, RETRY_DELAY, MORNINGSTAR_DELAY, OPERATIVE_SELECTION_DELAY) - RETRY_DELAY * (state.rotation_wait_attempts - 1)
		state.scan_attempts = 0
		state.scheduled = true
		state.scheduled_reason = "rotation_wait"
		log_diagnostic(mod, "Store rotation is not published yet; waiting before the next synchronization check: " .. error_text(error_value))
		return
	end

	state.started = false
	state.elapsed = CurioDomains.scheduler.next_retry_delay(state.active_context, RETRY_DELAY, MORNINGSTAR_DELAY, OPERATIVE_SELECTION_DELAY)
	state.scheduled = state.scan_attempts < MAX_SCAN_ATTEMPTS

	if state.scheduled then
		state.scheduled_reason = "retry"
		log_info(mod, string.format("Scan attempt %d failed; scheduling a bounded retry: %s", state.scan_attempts, error_text(error_value)))
	else
		finish_pass()
		notify(mod, "automatic_curio_failed_title", mod:localize("automatic_curio_failed_description"))
		log_info(mod, "Scan failed after bounded retries: " .. error_text(error_value))
	end
end

local lanes={"empower","claim","purchase","sacrifice","curio","mark","rarity","equip","preset","points","discard","prepare","build","favorite","reservation","favorite_move"}
local function choose(s)
    local bins={}
    approval={}
    local now=application_time()
    for key,due in pairs(state.retry) do if due<=now then state.retry[key]=nil end end
    for _,a in ipairs(s.actions) do
        if (a.kind=="discard" or a.kind=="sacrifice") and not a.entry.protected and not a.entry.is_godroll then
            approval[a.id]={raw=a.entry.raw,kind=a.kind,revision=s.revision}
        end
        local permitted=state.storage and not state.storage_error or a.kind=="claim" or a.kind=="points"
        if permitted and not state.retry[a.key] and not (state.earned[a.key] or state.storage and state.storage.root.accounts[s.account].pending_operations[a.key]) then
            local list=bins[a.kind] or {}
            list[#list+1]=a
            bins[a.kind]=list
        end
    end
    local buy={}
    for _,c in ipairs(s.candidates) do
        local k="buy|"..candidate_key(c)
        if not state.retry[k] then buy[#buy+1]={key=k,kind="purchase",candidate=c} end
    end
    if #buy>0 then bins.purchase=buy end
    for i=1,#lanes do
        local index=(state.lane+i-1)%#lanes+1
        local kind=lanes[index]
        local list=bins[kind]
        if list and #list>0 then
            state.lane=index
            if kind=="purchase" then return list[1] end
            table.sort(list,function(a,b)
                if kind=="sacrifice" then
                    if a.priority~=b.priority then return a.priority>b.priority end
                    if a.useful~=b.useful then return a.useful>b.useful end
                    if a.same~=b.same then return a.same end
                    for _,k in ipairs({"plasteel","diamantine","credits"}) do
                        if (a.recovery[k] or 0)~=(b.recovery[k] or 0) then return (a.recovery[k] or 0)<(b.recovery[k] or 0) end
                    end
                end
                if kind=="empower" and a.entry.power~=b.entry.power then return a.entry.power>b.entry.power end
                if a.kind=="preset" or a.kind=="equip" then
                    if a.id==b.id and a.slot==b.slot and a.replacement.primary_value and b.replacement.primary_value then
                        return CurioStore.better_curio(a.replacement,b.replacement)
                    end
                end
                return a.key<b.key
            end)
            if kind=="empower" then list[1].options=list end
            local pos=1
            if kind~="sacrifice" and kind~="empower" and kind~="equip" and kind~="preset" then
                pos=(state.cursors[kind] or 0)%#list+1
                state.cursors[kind]=pos
            end
            return list[pos]
        end
    end
end
local function start_scan(mod)
	local token = state.token
	state.operation_snapshot = CurioDomains.context.snapshot(state)
	state.operation_snapshot.token = token
	local now = server_time()
	local previous_boundary = tonumber(state.rotation_boundary_ms)
	local minimum_rotation_boundary_ms = previous_boundary and now and now >= previous_boundary + STORE_ROTATION_GRACE_MS and previous_boundary or nil

	state.started = true
	state.pass_dispatched = false
	state.scan_attempts = state.scan_attempts + 1
    state.scan_clock=0
	log_diagnostic(mod, string.format("Starting all-character Armoury scan attempt %d.", state.scan_attempts))

	scan_candidates(mod, token, minimum_rotation_boundary_ms):next(function(scan_result)
		if not context_is_current(mod, token) then
			return
		end

		state.scheduled = false

		if type(scan_result) ~= "table" or type(scan_result.candidates) ~= "table" then
			return schedule_scan_retry(mod, token, "scan returned no candidate list")
		end

        local s=scan_result.owned_policy
        s.token=token
        if not runtime.current(s) or s.storage~=state.storage then finish_pass(1) return end
        if s.recovered and state.storage then
            local pending=state.storage.root.accounts[s.account].pending_operations
            for key,op in pairs(s.recovered) do
                if pending[key]==op then pending[key]=nil end
            end
            CurioLedger.save(mod,state)
        end
        state.last_tracks=s.tracks
        state.coverage={}
        for _,e in ipairs(s.entries or {}) do
            if e.strict and e.keeper and not e.shared and not e.pending and not e.move and not e.migration_pending then
                local owned=state.coverage[e.owner] or {}
                owned[e.template]=e.gear_id
                state.coverage[e.owner]=owned
            end
        end
        state.curio_keepers=s.curio_keepers
        state.curio_revision=s.revision
        state.mastery_revision=s.revision
        local selected=choose(s)
        state.profile_cursor=(state.profile_cursor or 0)+1
        if not selected then
            finish_pass(#s.eligible>1 and 4 or 12)
            return
        end
        state.retry[selected.key]=application_time()+15
        if selected.kind=="purchase" then
            local c=selected.candidate
            c.snapshot=s
            local boundary=s.rotation_boundary_ms or fallback_rotation_boundary(server_time())
            if not boundary then finish_pass() return end
            state.rotation_boundary_ms=boundary
            purchase_candidates(mod,token,{c},boundary,scan_result.owned_policy)
        elseif selected.kind=="curio" then
            local ok=pcall(Consecration.enqueue,mod,s.account,selected.owner,{{uuid=selected.id}})
            if ok then state.retry[selected.key]=application_time()+6 end
            finish_pass()
        else
            return runtime.dispatch(s,selected):next(function(done)
                if not context_is_current(mod,token) then return end
                if done then
                    state.retry[selected.key]=nil
                    if selected.kind=="sacrifice" or selected.kind=="claim" or selected.kind=="points" then
                        state.last_tracks=nil
                    end
                end
                finish_pass(done and 1 or 2)
            end)
        end
	end):catch(function(error_value)
		schedule_scan_retry(mod, token, error_value)
	end)
end

local function initialize_context(mod, context)
	reset_read_requests()
	state.token = state.token + 1
	state.active_context = context
    state.work=nil state.wait=nil state.scan_clock=0 state.curio_keepers=nil
    state.catalogue_rest={} state.catalogue_until=nil state.profile_cursor=0
	state.context_entry_id = state.context_entry_id + 1
	state.entry_consumed = false
	state.completed = false
	state.elapsed = 0
	state.hub_character_id = nil
	state.scan_attempts = 0
	state.rotation_wait_attempts = 0
	state.resume_consumed_rotation = false
	state.scheduled = enabled(mod)
	state.scheduled_reason = "entry"
	state.started = false
	state.scheduler_poll_elapsed = 0
	CurioProfiles.reset_context()
	state.operation_snapshot = nil
	ensure_rotation_history(mod)
	state.rotation_boundary_ms = state.next_rotation_at_ms

	if mod:get("automatic_curio_once_per_store_rotation") == false then
		clear_processed_offer_keys(true)
	end
end

local function arm_rotation_refresh(mod)
	if state.started or state.scheduled or not state.active_context then
		return
	end

	state.token = state.token + 1
	state.completed = false
	state.elapsed = 0
	state.scan_attempts = 0
	state.scheduled = enabled(mod)
	state.scheduled_reason = "rotation_refresh"
	state.started = false
	state.entry_consumed = true
	state.rotation_wait_attempts = 0
	clear_processed_offer_keys(true)
	log_diagnostic(mod, "Scheduled one pass after the Armoury store rotation boundary while remaining in the current context.")
end

CurioAcquisition.enter_operative_selection = function(mod)
	if mod:get("automatic_curio_scan_operative_selection") ~= true then
		return false
	end

	initialize_context(mod, "operative_selection")
	return true
end

CurioAcquisition.leave_operative_selection = function()
	if state.active_context == "operative_selection" then
		CurioAcquisition.cancel()
	end
end

CurioAcquisition.leave_morningstar = function()
	if state.active_context == "morningstar" then
		CurioAcquisition.cancel()
	end
end

CurioAcquisition.begin_morningstar_pass = function(mod)
	initialize_context(mod, "morningstar")
end

CurioAcquisition.cancel = function(unloading)
	Consecration.cancel()
	reset_read_requests(not unloading)
	state.token = state.token + 1
	state.active_context = nil
	state.entry_consumed = false
	state.completed = false
	state.elapsed = 0
	state.hub_character_id = nil
	state.scan_attempts = 0
	state.rotation_wait_attempts = 0
	state.resume_consumed_rotation = false
	state.scheduled = false
	state.scheduled_reason = nil
	state.started = false
	state.next_rotation_at_ms = nil
	state.rotation_boundary_ms = nil
	state.operation_snapshot = nil
	CurioProfiles.cancel()
end

-- Backend logout cancels every promise, so no POST, pass or Consecration write settles.
CurioAcquisition.on_backend_logout = function()
	local pass = state.purchase_pass
	if pass then pcall(pass.abandon) end
	state.purchase_requests_inflight = 0
    if state.policy_lease then runtime.release("inventory_policy",state.policy_lease) end
    state.optional={} state.work=nil state.coverage=nil
    state.policy_lease=nil state.storage=nil state.reader=nil state.storage_error=nil state.rotation_history=nil state.earned={} state.last_tracks=nil approval={}
	pcall(Consecration.on_backend_logout)
	CurioAcquisition.cancel()
end

CurioAcquisition.request_profile_discovery = function(force)
	return CurioProfiles.request_profile_discovery(force)
end

CurioAcquisition.known_profiles = function(mod)
	return CurioProfiles.known_profiles(mod)
end

CurioAcquisition.maximum_operative_slots = function(mod)
	return CurioProfiles.maximum_operative_slots(mod)
end

CurioAcquisition.character_slots = function(mod)
	return CurioProfiles.character_slots(mod)
end

CurioAcquisition.profile_revision = function()
	return CurioProfiles.profile_revision()
end

CurioAcquisition.character_is_enabled = function(mod, character_id)
	return CurioProfiles.character_is_enabled(mod, character_id)
end

CurioAcquisition.set_character_enabled = function(mod, character_id, enabled_value)
	return CurioProfiles.set_character_enabled(mod, character_id, enabled_value)
end

CurioAcquisition.inject_character_options = function(mod, options_templates)
	return CurioProfiles.inject_character_options(mod, options_templates)
end

CurioAcquisition.refresh_character_options = function(mod)
	return CurioProfiles.refresh_character_options(mod)
end

CurioAcquisition.set_character_options_refresh_callback = function(callback)
	return CurioProfiles.set_character_options_refresh_callback(callback)
end

CurioAcquisition.set_consecration_dependencies = function(mod, guard, acquire, release)
    ports.revision=guard.revision
    runtime.changed=guard.changed
    local operations=Operations.configure(mod,state,CurioStore,CurioLedger,guard,acquire,release,context_is_current)
    for k,v in pairs(operations) do runtime[k]=v end
    mod.approve_crafter_retirement=function(raw,ids,kind,confirmed)
        if not state.storage or state.storage_error then return false end
        for _,id in ipairs(ids) do
            local a=approval[id]
            if not raw or not raw[id] then return false end
            if not a or a.kind~=kind or a.revision~=guard.revision() or
                not table.equals(a.raw.masterDataInstance,raw[id].masterDataInstance) then
                -- A vendor purchase can be confirmed before the next background pass.
                if not confirmed or not confirmed[id] or state.account_key~=current_account_key() then return false end
                local player=local_player_safe()
                local p=player and player.profile and player:profile()
                if not p or not p.character_id or not state.coverage then return false end
                local ok,allowed=pcall(CurioStore.inventory.confirmed_spare,mod,state,p,raw,id,kind)
                if not ok or not allowed then return false end
            end
        end
        return #ids>0
    end
    mod.penance_mastery_snapshot67=function()
        if state.last_tracks and state.mastery_revision==guard.revision() then return state.last_tracks end
        return nil,"MASTERY_READ_PENDING"
    end
    mod.penance_receipt_hold84=function()
        if state.policy_lease or state.purchase_requests_inflight>0 then return "inventory_write_in_progress" end
    end
    mod.approve_automatic_discard=function(item)
        local id=item and item.gear_id
        local row=item and rawget(item,"__gear")
        local a=id and approval[id]
        return a and a.kind=="discard" and a.revision==guard.revision() and row
            and state.storage and not state.storage_error and table.equals(row.masterDataInstance,a.raw.masterDataInstance)
    end
    mod.penance_mastery_invalidate67=function() state.last_tracks=nil guard.changed() end
	Consecration.configure({
        approved=function(item,id)
            local retained=state.curio_keepers and state.curio_keepers[id]
            return retained and state.curio_revision==guard.revision() and CurioStore.confirmed_curio(item)
                and item.name==retained.item.name and item.rarity==retained.rarity and not item.no_crafting
                and state.storage and not state.storage_error and not state.storage.pending[id]
        end,
        available=function(owner,k,amount,price)
            local balance=amount-CurioLedger.exposed(state,owner,k,"account")
            return CurioStore.inventory.reserve.can_spend_single(k,balance,price)
        end,
		guard = guard, acquire = acquire, release = release,
		context = function()
			if not backend_ready() or state.started or state.policy_lease or state.purchase_requests_inflight > 0 then return end
            if Managers.progression and Managers.progression.is_fetching_session_report and Managers.progression:is_fetching_session_report() then return end
			local party = Managers and Managers.party_immaterium
			if party and type(party.is_in_matchmaking) == "function" and party:is_in_matchmaking() then return end
			local ui = Managers and Managers.ui
			if ui and type(ui.view_active) == "function" and ui:view_active("loading_view") then return end
			local account = current_account_key()
			if account == "default" then return end
			if state.active_context == "morningstar" and is_morningstar() and current_character_id() then
				return account .. ":hub:" .. tostring(current_character_id()) .. ":" .. state.context_entry_id, account
			elseif state.active_context == "operative_selection" and is_operative_selection() then
				return account .. ":menu:" .. state.context_entry_id, account
			end
		end,
	})
end

CurioAcquisition.set_favorite_integration = function(integration)
	favorite_integration = type(integration) == "table" and integration or nil
end

CurioAcquisition.on_setting_changed = function(mod, setting_id)
    state.catalogue_rest={} state.catalogue_until=nil
	CurioProfiles.on_setting_changed(mod, setting_id)

	if setting_id == "enable_automatic_curio_acquisition" then
		if enabled(mod) then
			if state.active_context then
				initialize_context(mod, state.active_context)
			else
				state.completed = false
				state.scheduled = false
				state.started = false
				state.elapsed = 0
				state.scan_attempts = 0
				state.token = state.token + 1
			end
		else
			CurioAcquisition.cancel()
		end
	elseif setting_id == "automatic_curio_scan_operative_selection" then
		if state.active_context == "operative_selection" and mod:get(setting_id) ~= true then
			CurioAcquisition.cancel()
		elseif mod:get(setting_id) == true and is_operative_selection() and enabled(mod) then
			initialize_context(mod, "operative_selection")
		end
	elseif setting_id == "automatic_curio_once_per_store_rotation" then
		if state.active_context and not state.started then
			if state.entry_consumed then
				state.completed = true
				state.scheduled = false
				state.scheduled_reason = nil
			else
				state.completed = false
				state.scheduled = true
				state.scheduled_reason = "entry"
				state.elapsed = 0
			end
		end
	elseif setting_id == "automatic_curio_rescan_on_store_refresh" then
		if mod:get(setting_id) ~= true and state.scheduled_reason == "rotation_refresh" and not state.started then
			state.completed = true
			state.scheduled = false
			state.scheduled_reason = nil
		end
	elseif setting_id ~= "automatic_curio_diagnostic_logging" and setting_id ~= "automatic_curio_rescan_on_store_refresh" and setting_id ~= "automatic_curio_favorite_purchased_curios" and setting_id ~= "automatic_curio_consecrate_transcendent" and type(setting_id) == "string" and string.sub(setting_id, 1, 16) == "automatic_curio_" and state.started then
		state.token = state.token + 1
		state.completed = true
		state.scheduled = false
		state.started = false
	end
end

CurioAcquisition.update = function(mod, dt, automatic_discard_busy)
	local update_dt = math.max(tonumber(dt) or 0, 0)
	CurioLedger.step(mod,state)
    CurioStore.step(state)
    if state.started then
        state.scan_clock=(state.scan_clock or 0)+update_dt
        if state.scan_clock>45 and not state.policy_lease and state.purchase_requests_inflight==0 then
            state.token=state.token+1
            reset_read_requests()
            finish_pass(5)
        end
    else state.scan_clock=0 end
    local profile_work_pending = CurioProfiles.needs_update()
    -- Outside any context only the fallback pass start and profile discovery timers run, and both
	-- tolerate 1 Hz (dt is accumulated); pending discovery in a menu must not keep this per-frame.
	local no_context = state.active_context == nil
	local completed_idle = not state.reader and not state.work and (state.completed or no_context)
		and not Consecration.busy()
		and not state.scheduled
		and not state.started
		and state.active_read_requests == 0
		and state.purchase_requests_inflight == 0
		and (no_context or not profile_work_pending)

	-- Completed contexts only need rotation/report/profile maintenance at 1 Hz.
	-- Scheduled work and every in-flight request remain frame-responsive.
	if completed_idle then
		state.scheduler_poll_elapsed = state.scheduler_poll_elapsed + update_dt

		if state.scheduler_poll_elapsed < SCHEDULER_POLL_INTERVAL then
			return
		end

		update_dt = state.scheduler_poll_elapsed
		state.scheduler_poll_elapsed = 0
	else
		state.scheduler_poll_elapsed = 0
	end

	update_read_request_metrics(update_dt)
	ensure_rotation_history(mod)
	deliver_pending_report(mod)

	-- A scheduled or running pass fetches the roster itself (scan -> cache_profiles).
	if not (state.scheduled or state.started) then
		CurioProfiles.update(mod, update_dt)
	end

	if not enabled(mod) then
		if state.active_context or state.scheduled or state.started then
			CurioAcquisition.cancel()
		end

		return
	end

	if not state.active_context then
		if is_morningstar() then
			CurioAcquisition.begin_morningstar_pass(mod)
		-- Intentionally fail-closed (== true): an unset value must not enable automatic spending, unlike the data.lua default.
		elseif is_operative_selection() and mod:get("automatic_curio_scan_operative_selection") == true then
			CurioAcquisition.enter_operative_selection(mod)
		else
			return
		end
	end

	if state.active_context == "morningstar" then
		if not is_morningstar() then
			CurioAcquisition.cancel()
			return
		end

		local character_id = current_character_id()

		if not character_id then
			return
		end

		if not state.hub_character_id then
			state.hub_character_id = character_id
			log_diagnostic(mod, "Observed a ready Morningstar session for the scheduled all-character pass.")
		end
	elseif state.active_context == "operative_selection" then
		if mod:get("automatic_curio_scan_operative_selection") ~= true or not is_operative_selection() then
			CurioAcquisition.cancel()
			return
		end
	else
		CurioAcquisition.cancel()
		return
	end

	local now = server_time()

	if state.next_rotation_at_ms and now and now >= state.next_rotation_at_ms + STORE_ROTATION_GRACE_MS and state.ledger_rotation_boundary_ms == state.next_rotation_at_ms then
		-- Offer IDs are safe to reuse only after the observed store boundary. A
		-- fresh ledger lets the new rotation consider the same slot again.
		clear_processed_offer_keys(false)
		state.ledger_rotation_boundary_ms = nil
	end

	Consecration.update(mod, update_dt, automatic_discard_busy or state.started or state.purchase_requests_inflight > 0)
	if Consecration.busy() or state.policy_lease then return end

    if state.completed then
        state.wait=(state.wait or 2)-update_dt
        if state.wait<=0 and not state.started then
            state.wait=nil
            state.scheduled=true
            state.scheduled_reason="owned"
            state.completed=false
            state.elapsed=0
            state.scan_attempts=0
        end
    end
    if state.completed then
		-- Intentionally fail-closed (== true): an unset value must not enable automatic spending, unlike the data.lua default.
		if mod:get("automatic_curio_rescan_on_store_refresh") == true and state.rotation_boundary_ms then
			local now = server_time()

			if now and now >= state.rotation_boundary_ms + STORE_ROTATION_GRACE_MS then
				arm_rotation_refresh(mod)
			end
		end

		return
	end

	if not state.scheduled or state.started then
		return
	end

	-- A POST that outlived its context (leave/re-enter) must settle before another
	-- scan can start; otherwise the same offer could be sent twice.
	if state.purchase_requests_inflight > 0 then
		return
	end

	if automatic_discard_busy or Consecration.busy() then
		return
	end

	state.elapsed = state.elapsed + update_dt
	local delay = state.active_context == "operative_selection" and OPERATIVE_SELECTION_DELAY or MORNINGSTAR_DELAY

	if state.scheduled_reason=="owned" then delay=0 end
    if state.elapsed < delay or not backend_ready() then
		return
	end

	if state.active_context == "operative_selection" and CurioProfiles.discovery_inflight() then
		-- Do not compete with the menu's roster synchronization. The next scheduler
		-- tick will start the buyer after the shared profile request settles.
		return
	end

    -- Rotation history is scoped to the offer, never to the roster.
    if state.account_key=="default" or not runtime.current then return end
    if mod.penance_window_requested67 and mod.penance_window_requested67() and not state.yielded_penance then state.yielded_penance=true return end
    state.yielded_penance=nil
	if state.active_context == "morningstar" then
		local progression_manager = Managers and Managers.progression

		if progression_manager and type(progression_manager.is_fetching_session_report) == "function" and progression_manager:is_fetching_session_report() then
			state.elapsed = 0
			return
		end
	end

	state.entry_consumed = true
	start_scan(mod)
end

CurioAcquisition.needs_update = function(mod)
	if state.active_context ~= nil
		or state.scheduled
		or state.started
		or state.active_read_requests > 0
		or CurioProfiles.needs_update() then
		return true
	end

	if not state.rotation_history or not state.account_key then
		return true
	end

	local entry = state.rotation_history.accounts and state.rotation_history.accounts[state.account_key]
	local pending_reports = entry and entry.pending_reports

	if pending_reports and pending_reports[1] ~= nil then
		return true
	end

	return enabled(mod) and (is_morningstar() or mod:get("automatic_curio_scan_operative_selection") == true and is_operative_selection()) or false
end

CurioAcquisition.active_read_request_count = function()
	return state.active_read_requests
end

CurioAcquisition.read_request_generation = function()
	return state.read_request_generation
end

CurioAcquisition.oldest_read_request_age = function()
	return state.oldest_read_request_age
end

CurioAcquisition.is_busy = function()
	return state.started == true or state.purchase_requests_inflight > 0 or Consecration.busy()
end

CurioAcquisition.consecration_busy = Consecration.busy

CurioAcquisition.account_mutation_inflight = function()
	return state.policy_lease~=nil or state.purchase_requests_inflight > 0 or Consecration.mutation_inflight()
end

CurioAcquisition.defer_for_account_operation = function(mod)
	if state.policy_lease or state.purchase_requests_inflight > 0 or Consecration.mutation_inflight() then
		return false, "automatic Curio acquisition has a purchase request in flight"
	end

	Consecration.cancel()
	local profile_work_pending = CurioProfiles.needs_update()
	local read_work_pending = state.active_read_requests > 0

	if state.started or read_work_pending or profile_work_pending then
		-- Auto Crafter may preempt Curio Buyer while it is doing read-only scans or
		-- revalidation. Generation invalidation makes late GET callbacks inert; the
		-- same pass remains scheduled and resumes after crafting releases the gate.
		reset_read_requests()
		CurioProfiles.cancel()
		state.token = state.token + 1
		state.completed = false
		state.elapsed = 0
		state.scan_attempts = 0
		state.scheduled = enabled(mod) and state.active_context ~= nil
		state.scheduled_reason = state.scheduled and "account_operation_deferred" or nil
		-- The boundary was consumed by the first purchase; let the resumed pass
		-- finish the remaining candidates (bought offers stay in processed keys).
		if state.scheduled and state.started and state.pass_dispatched then
			state.resume_consumed_rotation = true
		end
		state.started = false
		state.operation_snapshot = nil

		if profile_work_pending and state.scheduled then
			CurioProfiles.request_profile_discovery(true)
		end
	end

	return true
end

CurioAcquisition._test = {
	cache_profiles = cache_profiles,
	fallback_rotation_boundary = fallback_rotation_boundary,
	normalized_offer = normalized_offer,
	profile_is_enabled = profile_is_enabled,
	rotation_gate_status = rotation_gate_status,
	sanitize_rotation_history = sanitize_rotation_history,
	sane_rotation_boundary = sane_rotation_boundary,
}

return CurioAcquisition
