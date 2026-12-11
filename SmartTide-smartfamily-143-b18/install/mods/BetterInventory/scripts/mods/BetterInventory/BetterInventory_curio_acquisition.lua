local Promise = require("scripts/foundation/utilities/promise")
local CurioDomains = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_domains")
local CurioProfiles = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_profiles")
local CurioLedger = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_ledger")
local CurioStore = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_store")
local CurioPurchase = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_purchase")
local GodrollLifecycle = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle")
local Consecration = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_consecration")
local CurioAcquisition = {}
CurioAcquisition.menu56=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_menu_owned56")
do
    local ok,m=pcall(function()return get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_memory_budget57")end)
    if ok and type(m)=='table' and type(m.admit)=='function' then CurioAcquisition.memory57=m end
end
local favorite_integration

local MORNINGSTAR_DELAY = 6
local OPERATIVE_SELECTION_DELAY = 1
local MAX_SCAN_ATTEMPTS = 3
-- Incomplete shops never become ROTATION_COMPLETE merely by exhausting 3
-- attempts. Thereafter retry at a bounded non-frame cadence for as long as
-- this context exists; unresolved purchase receipts remain durable.
local PARTIAL_SCAN_BACKOFF_SECONDS = 90
local RETRY_DELAY = 5
local INSUFFICIENT_FUNDS_RETRY_DELAY = 30
local SCHEDULER_POLL_INTERVAL = 1
local GODROLL_SYNC_RETRY_DELAY = 1
local EXTERNAL_CLEANUP_DELAY = 1
local GODROLL_SYNC_MAX_ATTEMPTS = 12
local STORE_ROTATION_GRACE_MS = 5000
local STORE_ROTATION_HOUR_MS = 60 * 60 * 1000
local MAX_STORE_ROTATION_AHEAD_MS = 2 * STORE_ROTATION_HOUR_MS
local MAX_ROTATION_HISTORY_ACCOUNTS = 4
local MAX_PENDING_REPORT_ITEMS = 8
local MAX_PENDING_REPORTS = 8
local MAX_PENDING_REPORT_TEXT_LENGTH = 96
local MAX_PENDING_REPORT_ID_LENGTH = 64
local MAX_OFFER_ERROR_LOGS_PER_SCAN = 5
local MAX_ERROR_TEXT_LENGTH = 1000
local PROFILE_DISCOVERY_DELAY = 1
local PROFILE_DISCOVERY_REFRESH_INTERVAL = 300
local PROFILE_DISCOVERY_RETRY_DELAY = 30
local DEFAULT_OPERATIVE_SLOT_CAPACITY = 10
local MAX_REASONABLE_OPERATIVE_SLOT_CAPACITY = 64
local CHARACTER_SELECTION_SETTING_ID = "automatic_curio_character_selection"
local KNOWN_CHARACTERS_SETTING_ID = "_automatic_curio_known_characters"
local CHARACTER_SLOTS_SETTING_ID = "_automatic_curio_character_slots"
local OPERATIVE_SLOT_CAPACITY_SETTING_ID = "_automatic_curio_operative_slot_capacity"
local ROTATION_HISTORY_SETTING_ID = "_automatic_curio_rotation_history"
local ROTATION_HISTORY_SCHEMA_VERSION = 4
local CHARACTER_SLOT_SETTING_PREFIX = "automatic_curio_character_slot_"

local function native_operative_slot_capacity()
	local success, settings = pcall(require, "scripts/ui/views/main_menu_view/main_menu_view_settings")
	local capacity = success and type(settings) == "table" and tonumber(settings.max_num_characters) or nil

	if not capacity or capacity < 1 then
		return DEFAULT_OPERATIVE_SLOT_CAPACITY
	end

	return math.min(math.floor(capacity), MAX_REASONABLE_OPERATIVE_SLOT_CAPACITY)
end

local NATIVE_OPERATIVE_SLOT_CAPACITY = native_operative_slot_capacity()

local PRIMARY_TRAITS = CurioStore._test.PRIMARY_TRAITS

local ARCHETYPE_SETTINGS = {
	adamant = "automatic_curio_class_adamant",
	broker = "automatic_curio_class_broker",
	cryptic = "automatic_curio_class_cryptic",
	ogryn = "automatic_curio_class_ogryn",
	psyker = "automatic_curio_class_psyker",
	veteran = "automatic_curio_class_veteran",
	zealot = "automatic_curio_class_zealot",
}

local state = {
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
	external_cleanup_pending = false,
	external_cleanup_reason = nil,
	scheduler_poll_elapsed = 0,
	completed = false,
	elapsed = 0,
	hub_character_id = nil,
	last_delivered_report_account = nil,
	last_delivered_report_id = nil,
	read_request_generation = 0,
	read_request_clock = 0,
	read_request_started_at = {},
	oldest_read_request_age = 0,
	active_read_requests = 0,
	operation_snapshot = nil,
	purchase_requests_inflight = 0,
	-- Explicitly track the post-purchase GodRoll lifecycle as account mutation.
	-- The lifecycle operation provides exact settlement identity alongside
	-- purchase_requests_inflight so other
	-- workers can never miss the replacement/Mk/consecrate/Mastery/discard phase.
	godroll_lifecycle_inflight = nil,
	-- V4.4.37: a confirmed GodRoll purchase is not allowed to unlock destructive
	-- cleanup until the authoritative profile/gear snapshot can see that exact Mk.
	-- Keep only normalized identifiers here so the retry survives a hub/menu
	-- context change without retaining backend offer/profile objects.
	godroll_sync_expectations = nil,
	godroll_sync_attempts = 0,
	godroll_sync_account_key = nil,
	-- HOTFIX108: only a clean, fully settled purchase pass may unlock new
	-- weapon Consecrate+Empower; held across authoritative gear sync retries.
	weapon108_purchase_pass_complete = false,
	weapon108_purchase_account_key = nil,
	-- Keep a same-session reminder for an unpaid offer even if the player leaves
	-- the hub and returns before this Armoury rotation expires. Purchased offer
	-- keys remain session-blocked separately, so this does not re-buy them.
	funds_wait_boundary_ms = nil,
	funds_wait_account_key = nil,
	scan_attempts = 0,
	scheduled = false,
	started = false,
	token = 0,
}
local processed_offer_keys = {}

if type(CurioDomains) ~= "table" or type(CurioDomains.context) ~= "table" or type(CurioDomains.context.token_matches) ~= "function" or type(CurioDomains.context.snapshot) ~= "function" or type(CurioDomains.context.matches) ~= "function" then
	CurioDomains = {
		context = {
			snapshot = function(current_state)
				return {
					account_key = current_state and current_state.account_key,
					context = current_state and current_state.active_context,
					context_entry_id = current_state and current_state.context_entry_id,
					read_request_generation = current_state and current_state.read_request_generation,
					token = current_state and current_state.token,
				}
			end,
			matches = function(snapshot, current_state)
				return type(snapshot) == "table" and type(current_state) == "table" and snapshot.account_key == current_state.account_key and snapshot.context == current_state.active_context and snapshot.context_entry_id == current_state.context_entry_id and snapshot.read_request_generation == current_state.read_request_generation and snapshot.token == current_state.token
			end,
			token_matches = function(current_state, token)
				return current_state and current_state.token == token
			end,
		},
		reports = {
			upsert_bounded = function(queue, report)
				local result = {}

				for index = 1, #(queue or {}) do
					result[index] = queue[index]
				end

				result[#result + 1] = report

				return result, true
			end,
			remove_head = function(queue)
				local result = {}

				for index = 2, #(queue or {}) do
					result[#result + 1] = queue[index]
				end

				return result, queue and queue[1]
			end,
		},
		scheduler = {
			next_retry_delay = function(context, retry_delay, morningstar_delay, operative_selection_delay)
				local base_delay = context == "operative_selection" and operative_selection_delay or morningstar_delay

				return math.max((tonumber(base_delay) or 0) - (tonumber(retry_delay) or 0), 0)
			end,
		},
	}
end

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
		godrolls = 0,
		exclusions = {},
		offer_errors = 0,
		offer_errors_logged = 0,
		offers = 0,
		profiles = 0,
		storefronts = 0,
		weapons = 0,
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
		"Scan diagnostics: profiles=%d, enabled_profiles=%d, storefronts=%d, offers=%d, offer_errors=%d, Curios=%d, eligible Curios=%d, weapons=%d, BestDump godrolls=%d; Curio exclusions: %s.",
		diagnostics.profiles,
		diagnostics.enabled_profiles,
		diagnostics.storefronts,
		diagnostics.offers,
		diagnostics.offer_errors,
		diagnostics.curios,
		diagnostics.eligible,
		diagnostics.weapons or 0,
		diagnostics.godrolls or 0,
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

local function bounded_report_text(value, maximum)
	local text = tostring(value or "")

	if #text > maximum then
		return string.sub(text, 1, maximum)
	end

	return text
end

local function enabled(mod)
	return mod:get("enable_automatic_curio_acquisition") == true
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

	return type(backend.interfaces) == "table" and type(backend.interfaces.store) == "table" and type(backend.interfaces.wallet) == "table" and data_service and data_service.profiles and data_service.store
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

local function sanitize_pending_reports(source, legacy_report)
	return CurioLedger.sanitize_pending_reports(source, legacy_report)
end

local function sanitize_rotation_history(source, now)
	return CurioLedger.sanitize_rotation_history(source, now)
end

local function ensure_rotation_history(mod)
	return CurioLedger.ensure_rotation_history(mod, state)
end

local function persist_rotation_boundary(mod, boundary_ms, context)
	return CurioLedger.persist_rotation_boundary(mod, state, boundary_ms, context)
end

local function commit_rotation_boundary(mod, boundary_ms, context)
	return CurioLedger.commit_rotation_boundary(mod, state, boundary_ms, context)
end

local function rotation_gate_status(mod)
    return CurioLedger.rotation_gate_status(mod, state)
end

local function purchase_receipt_state(mod,candidate)
    return CurioLedger.receipt_for(mod,state,candidate and candidate._purchase_ledger_boundary_ms or state.rotation_boundary_ms,candidate)
end
local function record_receipt(mod,candidate,status,reason,gear_ids,native_transaction_id,native_error34)
    -- A native Promise can settle after a user changes character or world.
    -- Never write an old receipt under the new account or a new rotation.
    if type(candidate)~="table" or not candidate._purchase_ledger_account_key
        or candidate._purchase_ledger_account_key~=state.account_key
        or candidate._purchase_ledger_account_key~=current_account_key() then
        return false,"native_receipt_owner_changed_kept_pending"
    end
    local bound=candidate._purchase_ledger_boundary_ms
    local ok,why=CurioLedger.record_offer_status(mod,state,bound,
        candidate,status,reason,nil,gear_ids,native_transaction_id,native_error34)
    if not ok then
        log_info(mod,string.format('PURCHASE_RECEIPT_FAILED offer=%s status=%s reason=%s',
            tostring(candidate and candidate.offer_id),tostring(status),tostring(why)))
    end
    return ok,why
end

local function compatible_promise(value)
	return value and type(value.next) == "function" and type(value.catch) == "function"
end

local function reset_read_requests(reopen)
    -- Promise.cancel drops continuations (including lease-release catches).
    -- Invalidate the read generation first, then reject only our consumer
    -- wrappers; original native GETs are allowed to settle independently.
    state.read_request_generation = state.read_request_generation + 1
    local reads=state.read_wrappers76 or {};state.read_wrappers76={}
    for wrapper in pairs(reads) do
        if wrapper:is_pending() then wrapper:reject("OPTIONAL_READ_CONTEXT_CHANGED76") end
    end
	state.active_read_requests = 0
	state.read_request_started_at = {}
	state.oldest_read_request_age = 0
end

local function update_read_request_metrics(dt)
	state.read_request_clock = state.read_request_clock + math.max(tonumber(dt) or 0, 0)
	local oldest_age = 0

	for _, started_at in pairs(state.read_request_started_at) do
		oldest_age = math.max(oldest_age, state.read_request_clock - started_at)
	end

    state.oldest_read_request_age = oldest_age
    -- Some native owners cancel a GET independently of our context reset.
    -- Cancel is not a rejection in native Promise; finish the read consumer.
    if state.read_wrappers76 then
        for wrapper,native in pairs(state.read_wrappers76) do
            if wrapper:is_pending() and type(native.is_canceled)=="function" and native:is_canceled() then
                wrapper:reject("NATIVE_OPTIONAL_READ_CANCELLED76")
            end
        end
    end
end

local function track_read_promise(promise, settle_on_reset)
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

    if not settle_on_reset then
        tracked=Promise.new()
        state.read_wrappers76=state.read_wrappers76 or {}
        local wrappers=state.read_wrappers76
        wrappers[tracked]=promise
        local consumer=tracked
        promise:next(function(value)
            if consumer:is_pending() then
                if request_generation==state.read_request_generation then consumer:resolve(value)
                else consumer:reject("OPTIONAL_READ_CONTEXT_CHANGED76") end
            end
        end,function(err)
            if consumer:is_pending() then consumer:reject(err) end
        end)
        tracked:next(function() wrappers[consumer]=nil end,function() wrappers[consumer]=nil end)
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
    if state.character32 and tostring(current_character_id() or "")~=state.character32 then return false end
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

local function class_is_enabled(mod, profile)
	return CurioProfiles.class_is_enabled(mod, profile)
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

local function known_profiles(mod)
	return CurioProfiles.known_profiles(mod)
end

local function maximum_operative_slots(mod, observed_profiles)
	return CurioProfiles.maximum_operative_slots(mod)
end

local function known_character_slots(mod, capacity)
	return CurioProfiles.character_slots(mod)
end

local function reconcile_character_slots(mod, summaries, confirm_absences)
	return CurioProfiles.reconcile_character_slots(mod, summaries, confirm_absences)
end

local function cache_profiles(mod, profiles)
	return CurioProfiles.cache_profiles(mod, profiles)
end

local function character_is_enabled(mod, character_id)
	return CurioProfiles.character_is_enabled(mod, character_id)
end

local function profile_is_enabled(mod, profile)
	return CurioProfiles.profile_is_enabled(mod, profile)
end

CurioProfiles.configure({
	admit_optional_read = function(mod)
        if is_morningstar() and not is_operative_selection() and type(mod.hub_work_ready74)=="function" and not mod.hub_work_ready74() then return false end
		return CurioAcquisition.memory57 and CurioAcquisition.memory57.admit(mod)
	end,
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
		processed_offer_keys = {}
		state.funds_wait_boundary_ms = nil
		state.funds_wait_account_key = nil
        state.funds58_wait=nil
		state.godroll_sync_expectations = nil
		state.godroll_sync_attempts = 0
		state.godroll_sync_account_key = nil
		state.godroll_sync_retry_witness = nil
		state.weapon108_purchase_pass_complete = false
		state.weapon108_purchase_account_key = nil
	end,
	server_time = server_time,
})


local function primary_trait(item)
	return CurioStore.primary_trait(item)
end

local function item_level(item)
	return CurioStore.item_level(item)
end

local function offer_is_active(offer)
	return CurioStore.offer_is_active(offer)
end

local function normalized_offer(mod, profile, offer, diagnostics, captured)
	if captured and type(CurioStore.normalized_offer_for_candidate) == "function" then
		return CurioStore.normalized_offer_for_candidate(mod, profile, offer, captured)
	end

	return CurioStore.normalized_offer(mod, profile, offer, diagnostics)
end

local function candidate_key(candidate)
	return CurioStore.candidate_key(candidate)
end

local function store_method_for_profile(profile)
	return CurioStore.store_method_for_profile(profile)
end

local function fetch_storefront(profile,route)
	return CurioStore.fetch_storefront(profile,route)
end

local function observed_rotation_boundary(storefront)
	return CurioStore.observed_rotation_boundary(storefront)
end

local function rotation_boundary_compatible(current_boundary, observed_boundary, missing_metadata)
	return CurioStore.rotation_boundary_compatible(current_boundary, observed_boundary, missing_metadata)
end

local function scan_candidates(mod, token, minimum_rotation_boundary_ms)
	return CurioStore.scan_candidates(mod, token, minimum_rotation_boundary_ms, processed_offer_keys)
end

local function find_offer(storefront, offer_id)
	return CurioPurchase.find_offer(storefront, offer_id)
end

local function candidate_differences(left, right, fields)
	return CurioPurchase.candidate_differences(left, right, fields)
end

local function same_candidate(left, right)
	return CurioPurchase.same_candidate(left, right)
end

local function revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle,shortfalls74)
	return CurioPurchase.revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys,shortfalls74)
end

CurioStore.configure({
    linked_planning_identity = CurioLedger.linked_planning_identity,
	admit_optional_read = function(mod)
		return CurioAcquisition.memory57 and CurioAcquisition.memory57.admit(mod)
	end,
	offer_fingerprint = CurioLedger.offer_fingerprint,
    offer_transaction_fingerprint = CurioLedger.offer_transaction_fingerprint,
	application_time = application_time,
	archetype_name = archetype_name,
	cache_profiles = cache_profiles,
	call_promise = call_promise,
	current_character_id = current_character_id,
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
    previous_purchase_receipt = function(candidate)
        return purchase_receipt_state(get_mod("BetterInventory"),candidate)
    end,
    offer_fingerprint = CurioLedger.offer_fingerprint,
    qualify_progression72 = function(mod,token,c)
        local expected={}
        for _,key in ipairs({'progression_old61','progression_pattern61','progression_template61','progression_wave61','progression_save61','progression_link72','progression_preparation61','progression_quote72','progression_wallet_scope72'}) do expected[key]=c[key] end
        if not expected.progression_old61 or not expected.progression_quote72 then return Promise.resolved(false) end
        return GodrollLifecycle.qualify_purchase61(mod,token,CurioStore,c,expected):next(function(qualified)
            if qualified.progression_selected69~=true then return false end
            for k,v in pairs(expected) do
                if type(v)=='table' and (type(qualified[k])~='table' or not table.equals(v,qualified[k])) or type(v)~='table' and qualified[k]~=v then return false end
            end
            return true
        end)
    end,
    offer_transaction_fingerprint = CurioLedger.offer_transaction_fingerprint,
    native_offer_rejected34 = CurioLedger.native_offer_rejected34,
    purchase_receipt_status = function(candidate,status,reason,gear_ids,native_transaction_id,native_error34)
        return record_receipt(get_mod("BetterInventory"),candidate,status,reason,gear_ids,native_transaction_id,native_error34)
    end,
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
	-- A clean scan with no matching Curio/GodRoll is normal background activity,
	-- not something that needs a native notification. Purchases, insufficient
	-- funds and real failures still use their existing notifications.
	return false
end

local function color_channel(mod, setting_id, fallback)
	local value = tonumber(mod:get(setting_id)) or fallback

	return math.floor(math.max(0, math.min(255, value)) + 0.5)
end

local function candidate_line(mod, candidate)
	local owner = candidate.character_name and string.format("%s(%s)", candidate.character_name, candidate.class_name) or candidate.class_name

	if candidate.kind == "godroll" then
		local text = string.format("%s: GodRoll - %s (%d)", owner, tostring(candidate.weapon_name or candidate.weapon_template or "?"), tonumber(candidate.item_level) or 0)

		return string.format("{#color(250,189,73)}%s{#reset()}", text)
	end

	local config = candidate.primary_config
	local defaults = config.color_default
	local prefix = config.color_prefix
	local red = color_channel(mod, prefix .. "_r", defaults[1])
	local green = color_channel(mod, prefix .. "_g", defaults[2])
	local blue = color_channel(mod, prefix .. "_b", defaults[3])
	local value = tonumber(candidate.primary_value)
	local shown_value = value and (value == math.floor(value) and tostring(math.floor(value)) or tostring(value)) or "?"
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
	if not candidate then
		return
	end

	if candidate.kind == "godroll" then
		return sanitize_pending_report_item({
			character_id = candidate.character_id,
			character_name = candidate.character_name,
			class_name = candidate.class_name,
			currency = candidate.currency,
			item_level = candidate.item_level,
			kind = "godroll",
			price = candidate.price,
			weapon_name = candidate.weapon_name,
			weapon_template = candidate.weapon_template,
		})
	end

	local config = candidate.primary_config

	if type(config) ~= "table" then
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

    local admitted,account=CurioLedger.write_admitted42(mod)
    if admitted~=true or account~=account_key then return false end
	local history = sanitize_rotation_history(mod:get(ROTATION_HISTORY_SETTING_ID), server_time())
	local entry = history.accounts[account_key]
    if not entry then return false end
	local pending_reports = CurioDomains.reports.upsert_bounded(entry.pending_reports or {}, report, MAX_PENDING_REPORTS)

	-- Preserve the newest bounded history. A prune is preferable to allowing
	-- account settings to grow without limit, and delivery remains ordered
	-- for every report retained in the queue.

	entry.pending_reports = pending_reports
	history.accounts[account_key] = entry

	local success = CurioLedger.persist_checked42(mod,history)

	if not success then
		log_info(mod, "Could not persist the pending Automatic Curio Buyer report; the confirmed result remains in the current session log.")
	elseif state.account_key == account_key then
		state.rotation_history = history
	end

	return success
end

local function pending_report_item_line(mod, item)
	local owner = item.character_name ~= "" and string.format("%s(%s)", item.character_name, item.class_name) or item.class_name

	if item.kind == "godroll" then
		return string.format("%s: GodRoll - %s (%d)", owner, tostring(item.weapon_name ~= "" and item.weapon_name or item.weapon_template or "?"), item.item_level)
	end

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

		local insufficient_title_id = "automatic_curio_insufficient_title"

		for index = 1, #report.insufficient do
			if report.insufficient[index] and report.insufficient[index].kind == "godroll" then
				insufficient_title_id = "automatic_curio_mixed_insufficient_title"
				break
			end
		end

		lines[#lines + 1] = mod:localize(insufficient_title_id) .. ": " .. table.concat(insufficient_lines, "; ")
	end

	if report.partial_failure then
		lines[#lines + 1] = mod:localize("automatic_curio_partial_failure")
	end

	return table.concat(lines, "\n")
end

local outcome_title

local function deliver_pending_report(mod)
	if not is_morningstar() or is_operative_selection() then
		return false
	end

	local account_key = state.account_key
    local admitted,account=CurioLedger.write_admitted42(mod)
    if admitted~=true or account~=account_key then return false end
    -- A report delivery may yield to a later acquisition. Read the latest
    -- persisted journal instead of writing the scheduler's stale snapshot.
	local history = sanitize_rotation_history(mod:get(ROTATION_HISTORY_SETTING_ID),server_time())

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
		local title_id = #report.purchased > 0 and outcome_title(report.purchased, true) or outcome_title(report.insufficient, false)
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
	local success = CurioLedger.persist_checked42(mod,history)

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


local function purchased_item_id(item)
	if type(item) == "string" then
		return item
	end

	if type(item) ~= "table" then
		return
	end

	local nested = item.item or item.gear

	return item.uuid or item.gear_id or item.gearId or item.id or type(nested) == "table" and (nested.uuid or nested.gear_id or nested.gearId or nested.id) or nil
end

local function purchased_item_ids(items)
	local result = {}
	local seen = {}
	local source = type(items) == "table" and type(items.items) == "table" and items.items or items

	for _, item in pairs(type(source) == "table" and source or {}) do
		local gear_id = purchased_item_id(item)

		if gear_id ~= nil then
			gear_id = tostring(gear_id)
			if gear_id ~= "" and not seen[gear_id] then
				seen[gear_id] = true
				result[#result + 1] = gear_id
			end
		end
	end

	table.sort(result)

	return result
end

local function clear_godroll_sync_pending()
	state.godroll_sync_expectations = nil
	state.godroll_sync_attempts = 0
	state.godroll_sync_account_key = nil
	state.godroll_sync_retry_witness = nil
end

local function pending_godroll_sync_expectations()
	local expectations = state.godroll_sync_expectations

	if type(expectations) ~= "table" or expectations[1] == nil then
		clear_godroll_sync_pending()
		return
	end

	if state.godroll_sync_account_key ~= state.account_key then
		clear_godroll_sync_pending()
		return
	end

	return expectations
end

local function godroll_sync_expectations_from_purchased(purchased)
	local character_id = current_character_id()

	if not character_id then
		return {}
	end

	character_id = tostring(character_id)
	local result = {}
	local seen = {}

	for index = 1, #(purchased or {}) do
		local candidate = purchased[index]
		local candidate_character_id = candidate and candidate.character_id and tostring(candidate.character_id) or nil
		local weapon_template = candidate and candidate.weapon_template

		if candidate and candidate.kind == "godroll" and candidate_character_id == character_id and type(weapon_template) == "string" and weapon_template ~= "" then
			local key = candidate_character_id .. "|" .. weapon_template
            if candidate.acquisition_reason=='missing_mk' and candidate.replacement_target_template then
                key=key..'|coverage|'..candidate.replacement_target_template
            end
			if candidate.acquisition_reason == "smart_replacement" then
				-- A same-Mk missing-collection purchase and a smart replacement can both
				-- legitimately occur in one pass. Keep their authoritative sync barriers
				-- separate so the replacement lifecycle never disappears behind Mk dedup.
				key = key .. "|replace|" .. tostring(candidate.replacement_target_gear_id or candidate.offer_id or "?")
			end

			if not seen[key] then
				seen[key] = true
				local gear_ids = {}
				for _, gear_id in ipairs(type(candidate.purchased_gear_ids) == "table" and candidate.purchased_gear_ids or {}) do
					if gear_id ~= nil and tostring(gear_id) ~= "" then
						gear_ids[#gear_ids + 1] = tostring(gear_id)
					end
				end
				table.sort(gear_ids)
				local evaluation = type(candidate.replacement_evaluation) == "table" and candidate.replacement_evaluation or nil
				result[#result + 1] = {
					character_id = candidate_character_id,
					gear_ids = gear_ids,
					weapon_family = candidate.weapon_family,
					weapon_template = weapon_template,
					acquisition_reason = candidate.acquisition_reason,
					replacement_target_gear_id = candidate.replacement_target_gear_id,
					replacement_target_template = candidate.replacement_target_template,
                    source_strict37 = candidate.source_strict37,
					replacement_old_power = evaluation and evaluation.old_power or nil,
					replacement_new_power = evaluation and evaluation.new_power or nil,
					replacement_savings_plasteel = evaluation and evaluation.savings and evaluation.savings.plasteel or nil,
					replacement_savings_diamantine = evaluation and evaluation.savings and evaluation.savings.diamantine or nil,
					replacement_prep_credits = evaluation and evaluation.preparation_cost and evaluation.preparation_cost.credits or nil,
					replacement_prep_plasteel = evaluation and evaluation.preparation_cost and evaluation.preparation_cost.plasteel or nil,
					replacement_prep_diamantine = evaluation and evaluation.preparation_cost and evaluation.preparation_cost.diamantine or nil,
				}
			end
		end
	end

	table.sort(result, function(left, right)
		return tostring(left.weapon_template) < tostring(right.weapon_template)
	end)

	return result
end

local function contains_godroll(candidates)
	for index = 1, #(candidates or {}) do
		if candidates[index] and candidates[index].kind == "godroll" then
			return true
		end
	end

	return false
end

outcome_title = function(candidates, purchased)
	if contains_godroll(candidates) then
		return purchased and "automatic_curio_mixed_purchased_title" or "automatic_curio_mixed_insufficient_title"
	end

	return purchased and "automatic_curio_purchased_title" or "automatic_curio_insufficient_title"
end

local function report_purchase_outcomes(mod, purchased, insufficient, partial_failure, report_context, report_account_key)
	local reported = false
	local notifications_dispatched = true

	if #purchased > 0 then
		notifications_dispatched = notify(
			mod,
			outcome_title(purchased, true),
			candidate_lines(mod, purchased, partial_failure),
			spending_line(mod, purchased),
			Color.terminal_corner_selected(255, true)
		) and notifications_dispatched
		reported = true
	end

	-- Insufficient funds are an ordinary waiting state, not a user-facing error.
	-- The matching offer remains unprocessed and is retried quietly by the funds
	-- waiter below. Persist only confirmed purchases so the Morningstar fallback
	-- cannot resurrect an old "insufficient funds" toast during a transition.
	if report_context == "operative_selection" and #purchased > 0 then
		local pending_report = build_pending_report(report_account_key, report_context, purchased, {}, partial_failure, notifications_dispatched)

		if pending_report then
			-- Persist whether the immediate notification was dispatched. Unlike a
			-- Lua-local marker, this survives module/VM recreation during the loading
			-- transition. Failed dispatches remain eligible for Morningstar fallback.
			persist_pending_report(mod, report_account_key, pending_report)
		end
	end

	return reported
end

local function finish_pass()
	state.completed = true
	state.scheduled = false
	state.started = false
	state.scheduled_reason = nil
	state.funds_wait_boundary_ms = nil
	state.funds_wait_account_key = nil
    state.funds58_wait=nil
	state.weapon108_purchase_pass_complete = false
	state.weapon108_purchase_account_key = nil
end

local function schedule_funds_wait(mod, count, minimums, complete63)
	state.completed = false
	state.scheduled = true
	state.started = false
	state.scheduled_reason = "funds_wait"
	state.elapsed = 0
	state.scan_attempts = 0
	state.funds_wait_boundary_ms = tonumber(state.rotation_boundary_ms)
	state.funds_wait_account_key = state.account_key
    state.funds58_wait=nil
    if type(minimums)=='table' and next(minimums) and type(CurioPurchase.check_funds_wait58)=='function' then
        local stamp=application_time()
        state.funds58_wait={minimums=minimums,account=state.account_key,boundary=state.funds_wait_boundary_ms,
            context=state.active_context,token=state.token,started_at=stamp,next_check=stamp+90,
            revision63=mod._bi_economic_revision53 or 0,safety63=complete63 and 600 or 180}
        log_info(mod,string.format('FUNDS58 state=WAIT_WALLET_ONLY credits_min=%s marks_min=%s poll_s=90 safety_rescan_s=%d',
            tostring(minimums.credits or 'N/A'),tostring(minimums.marks or 'N/A'),state.funds58_wait.safety63))
    end
	state.operation_snapshot = nil
	log_diagnostic(mod, string.format(
		"Insufficient funds for %d eligible acquisition offer(s); no purchase was attempted for them. Waiting %d seconds before checking again.",
		tonumber(count) or 0,
		INSUFFICIENT_FUNDS_RETRY_DELAY
	))
end


-- Bounded wallet-only polls while every unpaid offer has a proved currency
-- shortfall. A rotation/account/context change or 10-minute safety refresh
-- re-enters the full native validation path. A wallet read never buys anything.
function CurioAcquisition.funds_ready58(mod)
    local w=state.funds58_wait
    if not w then return true end
    local t=application_time();local now=server_time()
    if w.account~=state.account_key or w.account~=current_account_key() or w.context~=state.active_context
        or w.token~=state.token or w.boundary~=state.funds_wait_boundary_ms or not w.boundary
        or now and now>=w.boundary+STORE_ROTATION_GRACE_MS or t-w.started_at>=(w.safety63 or 180)
        or (mod._bi_economic_revision53 or 0)~=w.revision63 then
        state.funds58_wait=nil;return true
    end
    if w.ready then state.funds58_wait=nil;return true end
    if w.inflight or t<w.next_check then return false end
    w.inflight=true;w.next_check=t+90
    local function settle(result)
        w.inflight=false
        if state.funds58_wait~=w or state.token~=w.token or not context_is_current(mod,w.token) then return end
        local amounts=type(result)=='table' and result.amounts or {}
        w.ready=type(result)=='table' and result.ready==true
        log_info(mod,string.format('FUNDS58 state=%s credits=%s credits_min=%s marks=%s marks_min=%s',
            w.ready and 'AFFORDABLE_REVALIDATE' or type(result)=='table' and result.complete==true and 'STILL_SHORT' or 'WALLET_UNKNOWN',
            tostring(amounts.credits or 'UNKNOWN'),tostring(w.minimums.credits or 'N/A'),
            tostring(amounts.marks or 'UNKNOWN'),tostring(w.minimums.marks or 'N/A')))
    end
    local ok,chain=pcall(CurioPurchase.check_funds_wait58,w.minimums)
    if not ok or not compatible_promise(chain) then settle(nil)
    else chain:next(settle):catch(function()settle(nil)end) end
    return false
end

local function funds_wait_is_pending()
	local boundary = tonumber(state.funds_wait_boundary_ms)

	if not boundary or state.funds_wait_account_key ~= state.account_key then
		return false
	end

	local now = server_time()
	return not now or now < boundary + STORE_ROTATION_GRACE_MS
end

local function godroll_sync_delay(mod)
	local witness = state.godroll_sync_retry_witness
	if state.godroll_sync_attempts >= GODROLL_SYNC_MAX_ATTEMPTS and witness
		and witness.mutation == mod.background_gear_mutation75()
		and witness.generation == mod.penance_inventory_generation67() then
		return PARTIAL_SCAN_BACKOFF_SECONDS
	end
	return GODROLL_SYNC_RETRY_DELAY
end

local function schedule_godroll_sync_wait(mod, reason)
	state.completed = false
	state.scheduled = true
	state.started = false
	state.scheduled_reason = "godroll_sync_wait"
	state.elapsed = 0
	state.scan_attempts = 0
	state.operation_snapshot = state.operation_snapshot or CurioDomains.context.snapshot(state)
	state.godroll_sync_retry_witness = {
		mutation=mod.background_gear_mutation75(),
		generation=mod.penance_inventory_generation67(),
	}
	log_diagnostic(mod, string.format(
		"GodRoll ownership is not authoritative yet (attempt %d/%d). Waiting %.1f s before a lifecycle-only retry%s.",
		tonumber(state.godroll_sync_attempts) or 0,
		GODROLL_SYNC_MAX_ATTEMPTS,
		godroll_sync_delay(mod),
		reason and (": " .. tostring(reason)) or ""
	))
end

local function resume_after_godroll_sync(mod)
	if funds_wait_is_pending() then
		state.completed = false
		state.scheduled = true
		state.started = false
		state.scheduled_reason = "funds_wait"
		state.elapsed = 0
		state.scan_attempts = 0
		state.operation_snapshot = nil
		log_diagnostic(mod, "GodRoll lifecycle synchronization finished; resuming the pending insufficient-funds watcher.")
	else
		finish_pass()
	end
end

-- Shared active guard reference is installed from BetterInventory.lua at
-- startup; never reload the guard module (which would lose pending state).
local lifecycle_account_guard146 = nil
GodrollLifecycle.configure({
    mutation_guard63=function() return lifecycle_account_guard146 end,
    claim_earned63=function(service,data)
        local guard=lifecycle_account_guard146
        if not guard or type(guard.scope)~='function' or guard.has_pending() then return Promise.rejected('MASTERY_ACCOUNT_MUTATION_PENDING63') end
        return guard.scope().with_owned_call(function()return service:claim_levels_by_new_exp(data,0)end)
    end,
    progression_settled61=function(mod,owner,old,new)
        local ok,history=CurioLedger.settle_progression61(mod,owner,old,new)
        if ok then state.rotation_history=history end
        return ok==true
    end,
    progression_purchase61=function(mod,token,candidate,scope,boundary,rotation63)
        local now=server_time()
        local rotation=tonumber(rotation63 or state.rotation_boundary_ms)
        if not context_is_current(mod,token) or type(candidate)~='table' or type(scope)~='table'
            or not now or not sane_rotation_boundary(rotation,now) or rotation<=now+5000 or current_account_key()~=state.account_key
            or type(boundary)~='number' or boundary<=now+5000 then
            return Promise.resolved({reason='PROGRESSION_PURCHASE_CONTEXT_UNVERIFIED61'})
        end
        for k,v in pairs(scope) do candidate[k]=v end
        candidate._purchase_ledger_boundary_ms=rotation
        candidate._purchase_ledger_account_key=state.account_key
        local function dispatch(c)
            local guard=lifecycle_account_guard146
            if not guard or guard.has_pending() or not context_is_current(mod,token) then return false,'ACCOUNT_MUTATION_CONFLICT69' end
            local ok,why=record_receipt(mod,c,'PURCHASE_PENDING','POST_WILL_DISPATCH')
            if ok then state.purchase_requests_inflight=state.purchase_requests_inflight+1 end
            return ok,why,ok and guard.scope() or nil
        end
        local function settle()state.purchase_requests_inflight=math.max(0,state.purchase_requests_inflight-1) end
        return GodrollLifecycle.qualify_purchase61(mod,token,CurioStore,candidate,scope):next(function(c)
            for k,v in pairs(scope) do
                if type(v)=='table' and (type(c[k])~='table' or not table.equals(c[k],v))
                    or type(v)~='table' and c[k]~=v then return {reason='PROGRESSION_SCOPE_CHANGED61'} end
            end
            if c.progression_selected69~=true then return {reason='PROGRESSION_SCOPE_CHANGED61'} end
            return revalidate_and_purchase(mod,token,c,dispatch,settle):next(function(r)
                if r and (r.status=='purchased' or r.status=='already_settled') then
                    local links=GodrollLifecycle.cleanup_safety28.progression_links61(mod)
                    local link=links and links[scope.progression_old61]
                    if not link or link.owner~=tostring(candidate.character_id) or link.pattern~=scope.progression_pattern61
                        or link.template~=scope.progression_template61 or link.wave~=scope.progression_wave61
                        or (scope.progression_link72~=nil)~=(link.linked72~=nil)
                        or link.linked72 and not table.equals(link.linked72,scope.progression_link72)
                        or link.offer_id~=candidate.offer_id
                        or not CurioStore.receipt_route_matches75(link,candidate.store_kind,candidate.store_catalogue) or link.rotation~=rotation
                        or type(link.native_transaction_id)~='string' or link.native_transaction_id=='' then
                        return {reason='PROGRESSION_PURCHASE_LINK_UNVERIFIED63'}
                    end
                    refresh_after_purchase()
                    return {reason='GODROLL_PURCHASE_SETTLED61',progress=true,gear_id=link.acquired}
                end
                return {reason=r and (r.reason or r.status) or 'PROGRESSION_PURCHASE_UNKNOWN61'}
            end)
        end)
    end,
    migration_reschedule32=function(mod,owner,reason)
        if state.character32~=owner then return end
        local retries=state.migration_retries32 or 0
        local bound=reason=="remaining" and 128 or 3
        if retries>=bound then return end
        state.migration_retries32=retries+1
        state.external_cleanup_pending=true
        state.external_cleanup_reason="verified_migration32_"..reason
    end,
    account_mutation_pending = function()
        if type(lifecycle_account_guard146)~='table'
           or type(lifecycle_account_guard146.has_pending)~='function' then return nil end
        local ok,pending=pcall(lifecycle_account_guard146.has_pending)
        if not ok then return nil end
        if pending==true then return true end
        if pending==false then return false end
        return nil
    end,
	log_info = log_info,
	log_diagnostic = log_diagnostic,
	context_is_current = context_is_current,
	current_character_id = current_character_id,
	refresh_after_purchase = refresh_after_purchase,
})

local function begin_lifecycle_operation()
	if state.godroll_lifecycle_inflight then return end
	local operation = {}
	state.godroll_lifecycle_inflight = operation
	state.purchase_requests_inflight = state.purchase_requests_inflight+1
	return operation
end

local function settle_lifecycle_operation(operation)
	if not operation or state.godroll_lifecycle_inflight ~= operation then return false end
	state.godroll_lifecycle_inflight = nil
	state.purchase_requests_inflight = math.max(0, state.purchase_requests_inflight-1)
	return true
end

-- HOTFIX130: a consumed store rotation is not a failed purchase queue.
-- Explicitly distinguish the consumed-rotation HUB pass from external
-- reward/Curio maintenance.  Only the former may optimize owned weapons.
local function cleanup_weaker_godroll_copies(mod, token, purchased, cleanup_only, allow_owned_weapon_pass)
	-- V4.4.37: the lifecycle is serialized behind an authoritative ownership
	-- barrier. A freshly purchased GodRoll may take a short time to appear in the
	-- profile/gear snapshot; until it does, no favorite/equip/Mastery/discard work
	-- is allowed to infer ownership from the purchase response alone.
	if mod:get("automatic_curio_godroll_enabled") ~= true then
		clear_godroll_sync_pending()
		return Promise.resolved({})
	end

	local operation_account = state.account_key
	local operation_backend = Managers and Managers.backend
	local function operation_context_current()
		return context_is_current(mod, token) and state.account_key == operation_account
			and operation_account == current_account_key() and Managers and Managers.backend == operation_backend
	end
	if not operation_context_current() then
		return Promise.resolved({ cancelled = true })
	end
	if state.godroll_lifecycle_inflight then return Promise.resolved({ failed = true }) end

	local new_expectations = godroll_sync_expectations_from_purchased(purchased)
	if new_expectations[1] ~= nil then
		state.godroll_sync_expectations = new_expectations
		state.godroll_sync_attempts = 0
		state.godroll_sync_account_key = state.account_key
	end

	local expectations = pending_godroll_sync_expectations()
	if expectations then
		if cleanup_only then return Promise.resolved({propagation_pending=true, propagation_reason="WAITING_FOR_RECEIPT_READ"}) end
		state.godroll_sync_attempts = math.min(GODROLL_SYNC_MAX_ATTEMPTS, state.godroll_sync_attempts+1)
	end

	local operation = begin_lifecycle_operation()

	-- Force the next profile read to rebuild gear ownership after a real purchase.
	-- A lifecycle-only retry performs the same invalidation, so the barrier never
	-- trusts a stale local cache just because the store rotation has been consumed.
	if #(purchased or {}) > 0 or expectations then
		refresh_after_purchase()
		local gear_service = Managers and Managers.data_service and Managers.data_service.gear
		if gear_service and type(gear_service.invalidate_gear_cache) == "function" then
			pcall(gear_service.invalidate_gear_cache, gear_service)
		end
	end

	-- Do not grant purchase-phase authority for a cleanup-only run.
	-- Any unpaid offer defers the NEW weapon optimizer, not the existing Curio pipeline.
	local weapon_purchase_complete = not cleanup_only
		and state.weapon108_purchase_pass_complete == true
		and state.weapon108_purchase_account_key == state.account_key
	-- A consumed rotation is already committed by the native store ledger.
	-- Never give the same permission to an external-cleanup trigger, a menu
	-- pass, an unpaid offer, an unresolved gear sync, or an in-flight purchase.
	local owned_weapon_pass = cleanup_only == true
		and allow_owned_weapon_pass == true
		and state.active_context == "morningstar" and is_morningstar()
		and state.scheduled_reason ~= "funds_wait"
		and state.funds_wait_boundary_ms == nil
		-- Re-read the native rotation ledger: this is proof that this
		-- specific shop rotation has already been consumed.  The in-memory
		-- weapon108 flag resets on game launch and is NOT a durable receipt.
		and tonumber(state.next_rotation_at_ms) ~= nil
		and rotation_gate_status(mod) == false
		and pending_godroll_sync_expectations() == nil
		and state.purchase_requests_inflight == 1
		and state.godroll_lifecycle_inflight == operation
		and mod:get("automatic_curio_godroll_auto_empower") == true
	-- HOTFIX131: recheck the consumed rotation and exclusive account lane
	-- before every resumed weapon batch, not just on first entry.
	local function owned_resume_authorized()
		return operation_context_current()
			and state.started == true
			and state.active_context == "morningstar" and is_morningstar()
			and state.funds_wait_boundary_ms == nil
			and tonumber(state.next_rotation_at_ms) ~= nil
			and rotation_gate_status(mod) == false
			and pending_godroll_sync_expectations() == nil
			and state.purchase_requests_inflight == 1
			and state.godroll_lifecycle_inflight == operation
			and mod:get("automatic_curio_godroll_enabled") == true
			and mod:get("automatic_curio_godroll_auto_empower") == true
	end
	local lifecycle_fn = cleanup_only and GodrollLifecycle.cleanup_only or GodrollLifecycle.run
	local ok, chain
	if cleanup_only then
		log_info(mod, string.format("WEAPON130 route=owned_rotated allow=%s context=%s pending=%s",
			tostring(owned_weapon_pass), tostring(state.active_context),
			tostring(pending_godroll_sync_expectations() ~= nil)))
		ok, chain = pcall(lifecycle_fn, mod, token, CurioStore, {
			allow_owned_weapon_pass = owned_weapon_pass,
			continue_authorized = owned_weapon_pass and owned_resume_authorized or nil,
		})
	else
		ok, chain = pcall(lifecycle_fn, mod, token, CurioStore, expectations, weapon_purchase_complete)
	end

	if not ok or not chain or type(chain.next) ~= "function" or type(chain.catch) ~= "function" then
		settle_lifecycle_operation(operation)
		log_info(mod, "GodRoll lifecycle could not be started")
		return Promise.resolved({failed=true, propagation_pending=expectations~=nil, propagation_reason="LIFECYCLE_START_FAILED"})
	end

	return chain:next(function(result)
		if not settle_lifecycle_operation(operation) or not operation_context_current() then return {cancelled=true} end
		result = type(result) == "table" and result or {}

		if expectations and result.propagation_verified ~= true then
			result.propagation_pending = true
			result.propagation_reason = result.propagation_reason or "AUTHORITATIVE_PROOF_MISSING"
			log_diagnostic(mod, string.format(
				"GodRoll lifecycle is waiting for authoritative ownership (%d/%d expected Mk visible; attempt %d/%d).",
				tonumber(result.expected_visible) or 0,
				tonumber(result.expected_total) or 0,
				tonumber(state.godroll_sync_attempts) or 0,
				GODROLL_SYNC_MAX_ATTEMPTS
			))
		elseif expectations and state.godroll_sync_expectations == expectations then
			clear_godroll_sync_pending()
		end

		if not result.propagation_pending then refresh_after_purchase() end
		return result
	end):catch(function()
		if not settle_lifecycle_operation(operation) or not operation_context_current() then return {cancelled=true} end
		log_info(mod, "GodRoll lifecycle stopped safely without destructive fallback")
		return {failed=true, propagation_pending=expectations~=nil, propagation_reason="NATIVE_READ_FAILURE"}
	end)
end

local schedule_scan_retry -- forward declaration: called on partial purchase completion
local master_items_ok53,master_items53=pcall(require,"scripts/backend/master_items")
function CurioAcquisition.background_claim74(mod,kind)
    return type(mod.penance_background_claim74)=="function" and mod.penance_background_claim74(kind,state.active_context=="operative_selection")
end
function CurioAcquisition.background_start74(mod)
    if type(mod.penance_background_start74)=="function" then return mod.penance_background_start74() end
end
function CurioAcquisition.background_end74(mod,perf,kind,started,mode)
    if type(mod.penance_background_end74)=="function" then mod.penance_background_end74(perf,kind,started,mode) end
end
local function wait_witness53(mod,reuse)
    local m=Managers
    local ds=m and m.data_service
    local recipe=m and m.backend and m.backend.interfaces and m.backend.interfaces.crafting
    local version,costs
    if master_items_ok53 and type(master_items53)=="table" and type(master_items53.get_cached_version)=="function" then
        local ok,v=pcall(master_items53.get_cached_version);if ok then version=v end
    end
    if recipe and type(recipe.crafting_costs)=="function" then
        local ok,v=pcall(recipe.crafting_costs,recipe);if ok then costs=v end
    end
    local w=reuse or {}
    w.account=state.account_key;w.context=state.active_context;w.token=state.token
    w.native_master_version=version;w.native_recipe=costs;w.catalog_epoch=mod._bi_catalog_epoch53
    w.owner=current_character_id();w.revision=mod._bi_economic_revision53 or 0
    w.profiles=CurioProfiles.profile_revision and CurioProfiles.profile_revision() or nil
    w.manager=m and m.backend;w.services=ds;w.mastery=ds and ds.mastery;w.crafting=ds and ds.crafting
    w.boundary=state.rotation_boundary_ms;return w
end
local function wait_changed53(a,b)
    for k,v in pairs(a) do if b[k]~=v then return true end end
    for k,v in pairs(b) do if a[k]~=v then return true end end
    return false
end
local function policy_wait53(deferred, scan, requests, purchased)
    if requests~=0 or purchased~=0 or #deferred==0 or not scan or scan.complete~=true then return nil end
    local stats=scan.catalog_discovery53
    local coherent=scan.mastery_known53==true and scan.catalog_prepared53==true
        and type(stats)=='table' and stats.failed==0 and (stats.remaining or 0)==0 and (stats.unknown or 0)==0
    local stable=coherent
    for _,row in ipairs(deferred) do
        if row.stage~='collection_policy' then return nil end
        -- A missing quote may be caused by a temporary service failure. It is
        -- not sufficient evidence for indefinite suspension, or for purchase.
        local r=row.reason
        if r~='OWNED_DONOR_PENDING' and r~='OWNED_REFERENCES_UNKNOWN'
            and r~='OWNED_CANONICAL_UNKNOWN' then stable=false end
    end
    return stable and 'await_evidence53' or 'partial_retry_backoff'
end
local function finish_purchase_turn69()
    local turn=state.purchase_turn69
    state.purchase_turn69=nil
    if turn and turn.promise:is_pending() then turn.promise:resolve(true) end
end
local function purchase_candidates(mod, token, candidates, boundary_ms, owned_policy, scan_complete, scan_result)
    local shortfalls74={}
    local purchased = {}
    local insufficient = {}
    local deferred = {}
    local rejected_count=0
    local request_count=0
    local ack_count=0
    local readback_count=0
    local started_at=application_time()
	local report_account_key = state.account_key
	local report_context = state.active_context
    local chain = Promise.resolved()
    -- Sending a POST is NOT evidence of completed rotation. Persist a unique
    -- intent BEFORE the native call, then settle it only after gear readback.
    -- Bind the receipt to this exact cycle, never a mutable global context.
    for _,candidate in ipairs(candidates) do
        candidate._purchase_ledger_boundary_ms=boundary_ms
        candidate._purchase_ledger_account_key=report_account_key
    end
    local purchase_lease69
    local function purchase_dispatched(candidate)
        local guard=lifecycle_account_guard146
        if purchase_lease69 or not context_is_current(mod,token) or not guard or guard.has_pending()
            or (guard.wallet_pending66 and guard.wallet_pending66()) or Consecration.busy()
            or (guard.claim_busy63 and guard.claim_busy63()) then return false,'ACCOUNT_MUTATION_CONFLICT69' end
        local lease=CurioAcquisition.menu56_acquire and CurioAcquisition.menu56_acquire('catalogue_purchase69',nil)
        if not lease then return false,'ACCOUNT_LEASE_BUSY69' end
        local ok,okay,reason=pcall(record_receipt,mod,candidate,"PURCHASE_PENDING","POST_WILL_DISPATCH")
        if not ok or not okay then
            CurioAcquisition.menu56_release('catalogue_purchase69',lease)
            return false,ok and reason or 'PURCHASE_INTENT_PERSIST_FAILED69'
        end
        purchase_lease69=lease
        request_count=request_count+1
        state.purchase_requests_inflight=state.purchase_requests_inflight+1
        return true,"PERSISTED_PURCHASE_INTENT",guard.scope()
    end

    local function purchase_settled()
        if purchase_lease69 then
            CurioAcquisition.menu56_release('catalogue_purchase69',purchase_lease69)
            purchase_lease69=nil
            state.purchase_requests_inflight=math.max(0,state.purchase_requests_inflight-1)
        end
    end

	for index = 1, #candidates do
		local candidate = candidates[index]

        chain = chain:next(function()
            if not context_is_current(mod, token) then
                deferred[#deferred+1]={candidate=candidate,reason="CHARACTER_CONTEXT_CHANGED"}
                return
            elseif not CurioStore.candidate_improves_owned(candidate, owned_policy) then
                if candidate.acquisition_block_reason then
                    deferred[#deferred+1]={candidate=candidate,reason=candidate.acquisition_block_reason,stage="collection_policy"}
                    log_info(mod,string.format('PURCHASE_DECISION owner=%s store=%s offer=%s status=deferred stage=collection_policy reason=%s',
                        tostring(candidate.character_id or 'UNKNOWN'):sub(-8),tostring(candidate.store_kind or 'credit'),
                        tostring(candidate.offer_id or 'UNKNOWN'),tostring(candidate.acquisition_block_reason)))
                    return
                end
                rejected_count=rejected_count+1
                record_receipt(mod,candidate,"REJECTED","NO_COLLECTION_GAP_OR_REPLACEMENT_GAIN")
                -- Native data may be absent for some legacy storefronts. Keep
                -- UNKNOWN explicit instead of inventing a price, variant or Power.
                -- This one-line rejection proof is emitted without debug mode.
                log_info(mod,string.format('PURCHASE_DECISION character=%s(%s) store=%s offer=%s status=REJECTED reason=NO_COLLECTION_GAP_OR_REPLACEMENT_GAIN kind=%s item=%s template=%s power=%s rarity=%s price=%s currency=%s variant=%s',
                    tostring(candidate.character_name or 'UNKNOWN'),tostring(candidate.class_name or 'UNKNOWN'),
                    tostring(candidate.store_kind or 'credit'),tostring(candidate.offer_id or 'UNKNOWN'),
                    tostring(candidate.kind or 'UNKNOWN'),tostring(candidate.weapon_name or candidate.primary_trait or 'UNKNOWN'),
                    tostring(candidate.weapon_template or candidate.curio_master_id or 'NATIVE_TEMPLATE_UNAVAILABLE'),
                    tostring(candidate.item_level or 'NATIVE_POWER_UNAVAILABLE'),
                    tostring(candidate.rarity or 'NATIVE_RARITY_UNAVAILABLE'),tostring(candidate.price or 'UNKNOWN'),
                    tostring(candidate.currency or 'UNKNOWN'),tostring(candidate.curio_variant_id or
                        (candidate.kind=='godroll' and 'N/A_WEAPON_EXACT_MK' or 'NATIVE_VARIANT_UNAVAILABLE'))))
				if candidate.kind == "godroll" then
					log_diagnostic(mod, string.format(
						"Skipped BestDump offer %s (%s): source Mk %s has no proven unreserved compatible coverage gap or qualifying upgrade in family %s.",
						tostring(candidate.offer_id or "?"),
						tostring(candidate.weapon_name or candidate.weapon_template or "?"),
						tostring(candidate.weapon_template or "?"),
						tostring(candidate.weapon_family or "?")
					))
				else
					local curio_policy = owned_policy and owned_policy.curio
					log_diagnostic(mod, string.format(
						"Skipped %s Curio offer %s at item level %s because it does not improve the operative's configured top-%d set.",
						tostring(candidate.primary_trait or "?"),
						tostring(candidate.offer_id or "?"),
						tostring(candidate.item_level or "?"),
						tonumber(curio_policy and curio_policy.target) or 0
					))
				end

				return
			end

			if candidate.kind == "godroll" and candidate.acquisition_reason == "smart_replacement" then
				local evaluation = type(candidate.replacement_evaluation) == "table" and candidate.replacement_evaluation or {}
                local function vector58(cost)
                    if type(cost)~='table' then return 'UNKNOWN' end
                    local fields={};for k,v in pairs(cost) do fields[#fields+1]=tostring(k)..':'..tostring(v) end
                    table.sort(fields);return #fields>0 and table.concat(fields,',') or 'ZERO'
                end
                log_info(mod,string.format('QUOTE58 action=BUY_REPLACEMENT owner=%s offer=%s keeper=%s target_mk=%s old_completion=%s new_completion_including_purchase=%s price=%s currency=%s source=%s decision=%s',
                    tostring(candidate.character_id),tostring(candidate.offer_id),tostring(candidate.replacement_target_gear_id),
                    tostring(candidate.replacement_target_template),vector58(evaluation.old_cost),vector58(evaluation.new_cost),
                    tostring(candidate.price),tostring(candidate.currency),tostring(evaluation.quote_source or 'UNKNOWN'),tostring(evaluation.reason or 'UNKNOWN')))
				log_diagnostic(mod, string.format(
					"Strict #1 spare PURCHASE approved: family=%s storeMk=%s weakestCompatibleMk=%s old=%s Power %d -> %d (+%d). Native remaining completion costs and purchase price compared; final native affordability and intent checks still required.",
					tostring(candidate.weapon_family or "?"),
					tostring(candidate.weapon_template or "?"),
					tostring(candidate.replacement_target_template or "?"),
					tostring(candidate.replacement_target_gear_id or "?"),
					tonumber(evaluation.old_power) or 0,
					tonumber(evaluation.new_power) or 0,
					tonumber(evaluation.power_gain) or 0
				))
			end

            log_info(mod,string.format('PURCHASE_CANDIDATE character=%s(%s) store=%s catalogue=%s offer=%s item=%s template=%s power=%s rarity=%s price=%s currency=%s variant=%s eligibility=POLICY_CANDIDATE_FINAL_NATIVE_REQUOTE_REQUIRED',
                tostring(candidate.character_name or 'UNKNOWN'),tostring(candidate.class_name or 'UNKNOWN'),
                tostring(candidate.store_kind or 'credit'),tostring(candidate.store_catalogue or 'personal'),
                tostring(candidate.offer_id or 'UNKNOWN'),tostring(candidate.weapon_name or candidate.primary_trait or 'UNKNOWN'),
                tostring(candidate.weapon_template or candidate.curio_master_id or 'NATIVE_TEMPLATE_UNAVAILABLE'),
                tostring(candidate.item_level or 'NATIVE_POWER_UNAVAILABLE'),
                tostring(candidate.rarity or 'NATIVE_RARITY_UNAVAILABLE'),tostring(candidate.price or 'UNKNOWN'),
                tostring(candidate.currency or 'UNKNOWN'),tostring(candidate.curio_variant_id or
                    (candidate.weapon_template and 'N/A_WEAPON_EXACT_MK' or 'NATIVE_VARIANT_UNAVAILABLE'))))
            return GodrollLifecycle.qualify_purchase61(mod,token,CurioStore,candidate):next(function(qualified)
                return revalidate_and_purchase(mod,token,qualified,purchase_dispatched,purchase_settled,shortfalls74)
            end):next(function(result)
                local status=type(result)=="table" and result.status or "unconfirmed"
                local reason=type(result)=="table" and result.reason or "NO_PURCHASE_RESULT"
                local relevant=type(result)=="table" and result.candidate or candidate
                if status=="purchased" then
                    ack_count=ack_count+1
                    readback_count=readback_count+1
                elseif status=="unconfirmed" then
                    if type(reason)=="string" and reason:find("GEAR",1,true) then
                        ack_count=ack_count+1
                    end
                    deferred[#deferred+1]={candidate=relevant,reason=reason}
                elseif status=="rejected" then
                    rejected_count=rejected_count+1
                    if reason~="NATIVE_OFFER_NOT_FOUND_400" then record_receipt(mod,candidate,"REJECTED",reason) end
                elseif status=="already_settled" then
                    -- Explicit previous native receipt: never resubmit POST.
                    rejected_count=rejected_count+1
                elseif status=="insufficient_funds" then
                    -- Recheck only after a wallet change / bounded funds waiter.
                else
                    deferred[#deferred+1]={candidate=relevant,reason=reason or status}
                end
                log_info(mod,string.format('PURCHASE_DECISION character=%s(%s) store=%s rotation=%s offer=%s status=%s reason=%s',
                    tostring(relevant.character_name or 'UNKNOWN'),tostring(relevant.class_name or 'UNKNOWN'),
                    tostring(relevant.store_kind or 'credit'),tostring(boundary_ms),
                    tostring(relevant.offer_id),tostring(status),tostring(reason)))
                if result and result.status == "purchased" and result.candidate then
					-- BetterInventory 3.7.1+: preserve upstream automatic Curio consecration.
					-- Our mixed acquisition pass also buys GodRoll weapons, so only ordinary
					-- Curio candidates may enter the Curio consecration FIFO.
					if result.candidate.kind ~= "godroll" and result.candidate.curio_is_godroll == true and mod:get("automatic_curio_consecrate_transcendent") ~= false then
						local saved, save_error = pcall(Consecration.enqueue, mod, report_account_key, result.candidate.character_id, result.purchased_items)
						if not saved then
							log_info(mod, "Could not persist Curio consecration receipt: " .. tostring(save_error))
						end
					end

					if result.candidate.source_strict37~=false and favorite_integration and type(favorite_integration.favorite_purchase_items) == "function" then
						local favorite_setting = result.candidate.kind == "godroll" and "automatic_curio_godroll_favorite" or "automatic_curio_favorite_purchased_curios"
						if result.candidate.kind == "godroll" then
							-- GodRoll favorite is a hard invariant in the local lifecycle.
							mod:set("automatic_curio_godroll_favorite", true, false)
						end
						pcall(favorite_integration.favorite_purchase_items, mod, result.purchased_items, favorite_setting, result.candidate.character_id)
					end

					if result.candidate.kind == "godroll" then
						result.candidate.purchased_gear_ids = purchased_item_ids(result.purchased_items)
					end

					purchased[#purchased + 1] = result.candidate
					CurioStore.record_owned_candidate(result.candidate, owned_policy)
                    if index<#candidates and context_is_current(mod,token) and not state.purchase_turn69
                        and state.purchase_requests_inflight==0 and Consecration.turn_due69(mod) then
                        local gate=Promise:new()
                        state.purchase_turn69={promise=gate,token=token,account=report_account_key,backend=Managers.backend,
                            deadline=application_time()+12,serial=Consecration.turn_serial69()}
                        return gate
                    end
                elseif result and result.status == "insufficient_funds" and result.candidate then
                    result.candidate._funds58=result.funds_wait58
                    insufficient[#insufficient+1]=result.candidate
                end
            end):catch(function(err)
                local why=error_text(err)
                deferred[#deferred+1]={candidate=candidate,reason="BACKEND_TRANSIENT_OR_AMBIGUOUS:"..why}
                record_receipt(mod,candidate,"TRANSIENT_FAILURE",why)
                log_info(mod,string.format('PURCHASE_DECISION character=%s(%s) store=%s offer=%s status=TRANSIENT_FAILURE reason=%s',
                    tostring(candidate.character_name or 'UNKNOWN'),tostring(candidate.class_name or 'UNKNOWN'),
                    tostring(candidate.store_kind or 'credit'),tostring(candidate.offer_id),why))
            end)
        end)
    end

	chain = chain:next(function()
		if context_is_current(mod, token) then
			-- All candidate purchases have been attempted. Do not consume crafting
			-- materials while an offer still awaits funds.
            -- Definitive, quoted lack of funds is not an unresolved purchase.
            -- Allow the existing global progression owner to plan independent
            -- work; the live global scan still fences dedicated fodder.
            local unavailable63=true
            for _,c in ipairs(insufficient) do
                local q=c._funds58
                if type(q)~="table" or (q.currency~="credits" and q.currency~="marks") or type(q.minimum)~="number"
                    or q.minimum<0 or q.minimum>=math.huge or q.minimum~=q.minimum then unavailable63=false;break end
            end
            state.weapon108_purchase_pass_complete = unavailable63 and #deferred==0 and scan_complete==true
            if #insufficient>0 and state.weapon108_purchase_pass_complete then log_info(mod,"PROGRESSION63 store=QUALIFIED_UNAFFORDABLE independent_work=true") end
			state.weapon108_purchase_account_key = state.account_key
            -- The scan already performed all-owner auto-favorite. Without an
            -- active owner or new purchase there is no legal maintenance to do.
            if #purchased==0 and request_count==0 and not current_character_id()
                and not pending_godroll_sync_expectations() then return {} end
			return cleanup_weaker_godroll_copies(mod, token, purchased)
		end
	end)

    local function emit_summary(status,next_action)
        local duration=math.max(0,application_time()-started_at)
        log_info(mod,string.format('PURCHASE_SCAN_SUMMARY context=%s rotation=%s scanned_candidates=%d eligible=%d rejected=%d deferred=%d purchase_requests=%d purchase_ack=%d gear_readback=%d insufficient=%d scan_complete=%s complete_status=%s next_action=%s duration_s=%.3f',
            tostring(report_context),tostring(boundary_ms),#candidates,
            #candidates-rejected_count,rejected_count,#deferred,
            request_count,ack_count,readback_count,#insufficient,
            tostring(scan_complete==true),tostring(status),tostring(next_action),duration))
    end

	chain:next(function(cleanup_result)
		if not context_is_current(mod, token) then
			-- A purchase POST cannot be cancelled once sent. If the user disables the
			-- feature, changes a filter, or leaves the hub while that request is in
			-- flight, still acknowledge every confirmed spend. The invalid token keeps
			-- the remaining queue inert and must not mutate the newer session state.
			if #purchased > 0 then
				refresh_after_purchase()
			end

			report_purchase_outcomes(mod, purchased, insufficient, false, report_context, report_account_key)

			if #purchased > 0 or #insufficient > 0 then
				log_diagnostic(mod, string.format("Reported %d purchase(s) and %d insufficient-funds match(es) after the pass was cancelled.", #purchased, #insufficient))
			end

			return
		end

		if #purchased > 0 then
			refresh_after_purchase()
		end

		local reported = report_purchase_outcomes(mod, purchased, insufficient, false, report_context, report_account_key)

        if #insufficient > 0 then
            -- Remember the unpaid offers even when ownership propagation takes
			-- precedence for a few seconds. The watcher is resumed after sync.
            local minimums={}
            local known=true
            local coverage63=scan_complete==true and #deferred==0
            for _,candidate in ipairs(insufficient) do
                local requirement=candidate._funds58
                local currency=type(requirement)=='table' and requirement.currency
                local amount=type(requirement)=='table' and requirement.minimum
                if (currency~='credits' and currency~='marks') or type(amount)~='number' or amount~=amount or amount<0 or amount>=math.huge then known=false
                else minimums[currency]=math.min(minimums[currency] or amount,amount) end
                candidate._funds58=nil
            end
			schedule_funds_wait(mod, #insufficient, known and minimums or nil,coverage63)
		end

		if type(cleanup_result) == "table" and cleanup_result.propagation_pending == true then
			schedule_godroll_sync_wait(mod, cleanup_result.propagation_reason or "GEAR_READBACK_PENDING")
			return
		end

		if #insufficient > 0 then
			-- Do not consume an unpaid offer as a terminal pass. If earlier offers in
			-- this same queue were purchased, their keys remain marked complete and
			-- the committed rotation gate is bypassed only for this funds-wait retry.
			-- No purchase POST is sent until CurioPurchase revalidates a sufficient
			-- wallet balance on a later scan.
            emit_summary("DEFERRED","WAIT_FOR_FUNDS")
            log_info(mod,string.format('Purchase pass bought %d item(s); %d eligible item(s) await funds.',#purchased,#insufficient))
            return
        end
        if #deferred>0 or scan_complete~=true then
            local reason=#deferred>0 and ('UNSETTLED_CANDIDATES:'..tostring(#deferred))
                or 'REQUIRED_STOREFRONTS_INCOMPLETE'
            local wait=policy_wait53(deferred,scan_result,request_count,#purchased)
            -- In the selection menu no local owner can legally reconcile a
            -- donor or preset reference. Wait for a real change rather than
            -- scan every offer again. In a live hub, a fresh audit may help.
            if wait=='await_evidence53' then
                state.waiting53=wait_witness53(mod)
                state.started=false;state.scheduled=false;state.completed=false
                state.scan_attempts=0;state.elapsed=0;state.scheduled_reason=wait
                emit_summary('ROTATION_EVALUATED_NOT_SETTLED',wait..':'..reason)
                return
            end
            if wait then state.scan_attempts=MAX_SCAN_ATTEMPTS end
            emit_summary('ROTATION_EVALUATED_NOT_SETTLED',wait or reason)
            schedule_scan_retry(mod,token,reason)
            return
        end
        -- Only NOW may the rotation become terminal: all storefronts read,
        -- every candidate rejected/settled and no account-write uncertainty.
        local committed,commit_reason=commit_rotation_boundary(mod,boundary_ms,state.active_context)
        if not committed then
            commit_reason=commit_reason or 'ROTATION_COMPLETION_UNVERIFIED'
            emit_summary('ROTATION_EVALUATED_NOT_SETTLED',commit_reason)
            -- An unresolved old POST cannot be resolved by a tight rescan of
            -- the same store offers. Keep the receipt; defer a bounded recheck.
            if commit_reason=='UNRECONCILED_PURCHASE_RECEIPT' then state.scan_attempts=MAX_SCAN_ATTEMPTS end
            schedule_scan_retry(mod,token,commit_reason)
            return
        end
        emit_summary('ROTATION_COMPLETE','NEXT_ROTATION_OR_NORMAL_PHASE')
        finish_pass()

		if reported then
			log_info(mod, string.format("Purchase pass completed with %d purchase(s).", #purchased))
		elseif not (type(cleanup_result) == "table" and (tonumber(cleanup_result.deleted) or 0) > 0) then
			notify_no_eligible(mod)
			log_diagnostic(mod, "No eligible Curio or first-per-family BestDump offers were available after final revalidation.")
		end
	end):catch(function(error_value)
		if not context_is_current(mod, token) then
			if #purchased > 0 then
				refresh_after_purchase()
			end

			report_purchase_outcomes(mod, purchased, insufficient, true, report_context, report_account_key)
			log_info(mod, string.format("Reported %d purchase(s) and %d insufficient-funds match(es) after a cancelled pass encountered an error: %s", #purchased, #insufficient, error_text(error_value)))

			return
		end

		finish_pass()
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


local function start_godroll_sync_retry(mod)
	local token = state.token
	state.started = true
	state.scheduled = false
	state.elapsed = 0
	log_diagnostic(mod, string.format(
		"Starting GodRoll lifecycle-only propagation retry %d/%d.",
		math.min(GODROLL_SYNC_MAX_ATTEMPTS, state.godroll_sync_attempts+1),
		GODROLL_SYNC_MAX_ATTEMPTS
	))

	cleanup_weaker_godroll_copies(mod, token, {}):next(function(result)
		if not context_is_current(mod, token) then
			return
		end

		state.started = false
		result = result or {}

		if result.propagation_pending == true then
			schedule_godroll_sync_wait(mod, result.propagation_reason or "GEAR_READBACK_PENDING")
			return
		end

		resume_after_godroll_sync(mod)
		if result.propagation_verified == true then
			log_diagnostic(mod, "GodRoll purchase ownership verified by native readback.")
		end
	end):catch(function()
		if not context_is_current(mod, token) then
			return
		end

		state.started = false
		if pending_godroll_sync_expectations() then schedule_godroll_sync_wait(mod, "NATIVE_READ_FAILURE")
		else resume_after_godroll_sync(mod) end
		log_info(mod, "GodRoll lifecycle-only retry failed safely")
	end)
end

local function start_godroll_entry_cleanup(mod, allow_owned_weapon_pass)
	local token = state.token
	state.started = true
	state.scheduled = false
	state.elapsed = 0
	log_info(mod, string.format("WEAPON130 trigger=entry_cleanup allow_owned=%s (never re-scan/re-buy an already-consumed rotation)",
		tostring(allow_owned_weapon_pass == true)))

	cleanup_weaker_godroll_copies(mod, token, {}, true, allow_owned_weapon_pass):next(function(result)
		if not context_is_current(mod, token) then return end
		state.started = false
		if result and result.propagation_pending then
			schedule_godroll_sync_wait(mod, result.propagation_reason)
			return
		end
		finish_pass()
		result = result or {}
		log_diagnostic(mod, string.format(
			"Lifecycle-only entry cleanup completed: mastery=%d sold=%d waiting=%d.",
			tonumber(result.mastery) or 0,
			tonumber(result.sold) or 0,
			tonumber(result.waiting) or 0
		))
	end):catch(function(error_value)
		if not context_is_current(mod, token) then return end
		state.started = false
		finish_pass()
		log_info(mod, "Lifecycle-only entry cleanup failed safely without reopening the store rotation: " .. error_text(error_value))
	end)
end

schedule_scan_retry = function(mod, token, error_value)
	if not context_is_current(mod, token) then
		return
	end
	if type(error_value) == "table" and error_value.kind == "store_memory_paused" then
		state.started = false
		state.scheduled = true
		state.scan_attempts = math.max(0, state.scan_attempts - 1)
		state.elapsed = 0
		log_diagnostic(mod, "Automatic storefront scan deferred until memory admission reopens.")
		return
	end

	if type(error_value) == "table" and error_value.kind == "store_rotation_pending" then
		state.started = false
		state.elapsed = CurioDomains.scheduler.next_retry_delay(state.active_context, RETRY_DELAY, MORNINGSTAR_DELAY, OPERATIVE_SELECTION_DELAY)
		state.scan_attempts = 0
		state.scheduled = true
		state.scheduled_reason = "rotation_wait"
		log_diagnostic(mod, "Store rotation is not published yet; waiting before the next synchronization check: " .. error_text(error_value))
		return
	end

	state.started = false
	state.elapsed = CurioDomains.scheduler.next_retry_delay(state.active_context, RETRY_DELAY, MORNINGSTAR_DELAY, OPERATIVE_SELECTION_DELAY)
    if state.scan_attempts < MAX_SCAN_ATTEMPTS then
        state.scheduled = true
        state.scheduled_reason = "retry"
        log_info(mod,string.format('Scan attempt %d incomplete; bounded immediate retry: %s',
            state.scan_attempts,error_text(error_value)))
    else
        -- Never call finish_pass(): that would mark an INCOMPLETE purchase
        -- scan as successfully consumed. Keep delayed recovery armed instead.
        -- No unbounded tight retry and no automatic second purchase POST.
        state.scheduled = true
        state.scheduled_reason = "partial_retry_backoff"
        state.partial_backoff55=math.min(900,math.max(PARTIAL_SCAN_BACKOFF_SECONDS,(state.partial_backoff55 or 45)*2))
        state.elapsed = 0
        state.scan_attempts = 0
        log_info(mod,string.format('Scan remains incomplete; next safe rescan after %ds: %s',
            state.partial_backoff55,error_text(error_value)))
    end
end

local function start_scan(mod)
    state.shop57_earliest=application_time()+90
	local token = state.token
	state.operation_snapshot = CurioDomains.context.snapshot(state)
	state.operation_snapshot.token = token
	local now = server_time()
	local previous_boundary = tonumber(state.rotation_boundary_ms)
	local minimum_rotation_boundary_ms = previous_boundary and now and now >= previous_boundary + STORE_ROTATION_GRACE_MS and previous_boundary or nil

	state.started = true
	-- Never reuse purchase completion from an older scan when a new scan starts.
	state.weapon108_purchase_pass_complete = false
	state.weapon108_purchase_account_key = nil
	state.scan_attempts = state.scan_attempts + 1
	log_diagnostic(mod, string.format("Starting all-character Armoury scan attempt %d.", state.scan_attempts))

	-- V4.5.10: normalize already-owned strict GodRoll Mk coverage before evaluating
	-- store offers. This is a zero-cost topology pass only: no purchase, crafting,
	-- equip-to-another-gear-id, Mastery or discard. It prevents buying a weak missing-Mk
	-- offer when a stronger owned duplicate can safely rotate to that Mk instead.
	local preflight = Promise.resolved(0)
	if mod:get("automatic_curio_godroll_enabled") == true and type(GodrollLifecycle.reconcile_owned_marks) == "function" then
		local ok, chain = pcall(GodrollLifecycle.reconcile_owned_marks, mod, token, CurioStore)
		if ok and chain and type(chain.next) == "function" and type(chain.catch) == "function" then
			preflight = chain
		end
	end

	preflight:next(function(switched)
		if not context_is_current(mod, token) then return Promise.rejected("context changed during pre-store Mk audit") end
		if (tonumber(switched) or 0) > 0 then
			log_diagnostic(mod, string.format("Pre-store owned-Mk audit reassigned %d duplicate GodRoll(s); refreshing offer ownership before purchase evaluation.", tonumber(switched) or 0))
		end
		return scan_candidates(mod, token, minimum_rotation_boundary_ms)
	end):next(function(scan_result)
		if not context_is_current(mod, token) then
			return
		end

		state.scheduled = false

		if type(scan_result) ~= "table" or type(scan_result.candidates) ~= "table" then
			return schedule_scan_retry(mod, token, "scan returned no candidate list")
		end

		local candidates = scan_result.candidates
		local boundary = scan_result.rotation_boundary_ms or fallback_rotation_boundary(server_time())

		if not boundary then
			return schedule_scan_retry(mod, token, "scan returned no trustworthy store rotation boundary")
		end

		-- Keep boundary pending until the pass either finishes evaluation or reaches
		-- the first purchase POST. Leaving during scan/revalidation can therefore
		-- retry the same rotation without risking a duplicate spend.
		state.rotation_boundary_ms = boundary

        log_info(mod,string.format('PURCHASE_SCAN_READY context=%s candidates=%d native_store_complete=%s rotation=%s',
            tostring(state.active_context),#candidates,tostring(scan_result.complete==true),tostring(boundary)))

		-- Run the same final pipeline even with no store candidates so optional
		-- BestDump cleanup can process weaker copies of godroll families already
		-- owned before this store rotation. With cleanup disabled this resolves
		-- immediately and preserves the normal no-eligible notification.
		-- Read-only Mastery gate for GodRoll replacement thresholds. Curio
		-- purchases and missing-Mk GodRoll purchases keep their original path.
		local prepare_mastery = not scan_result.mastery_prepared53
            and type(CurioStore.prepare_weapon_replacement_masteries) == "function"
			and CurioStore.prepare_weapon_replacement_masteries(candidates) or nil
		if prepare_mastery and type(prepare_mastery.next) == "function" then
			prepare_mastery:next(function()
				if context_is_current(mod, token) then
					purchase_candidates(mod, token, candidates, boundary, scan_result.owned_policy, scan_result.complete, scan_result)
				end
			end):catch(function()
				if context_is_current(mod, token) then
					purchase_candidates(mod, token, candidates, boundary, scan_result.owned_policy, scan_result.complete, scan_result)
				end
			end)
		else
			purchase_candidates(mod, token, candidates, boundary, scan_result.owned_policy, scan_result.complete, scan_result)
		end
	end):catch(function(error_value)
		schedule_scan_retry(mod, token, error_value)
	end)
end

local function initialize_context(mod, context)
    state.waiting53=nil
    state.menu56_due={};state.menu56_last=nil;state.menu56_counts={};state.menu56_next=0;state.menu57_failures={};state.owned57_next=0;state.owned57_failures=0;state.shop57_earliest=0
    state.owned55_token=nil;state.owned55_retry_at=nil;state.owned55_revision=nil;state.partial_backoff55=nil
	reset_read_requests()
	state.token = state.token + 1
    finish_purchase_turn69()
	state.active_context = context
	state.context_entry_id = state.context_entry_id + 1
	state.entry_consumed = false
	state.completed = false
	state.elapsed = 0
	state.hub_character_id = nil
    state.character32 = nil
    state.character_candidate32 = nil
    state.character_stable32 = 0
    state.migration_retries32 = 0
	state.scan_attempts = 0
	state.scheduled = enabled(mod)
	state.scheduled_reason = "entry"
	state.started = false
	state.scheduler_poll_elapsed = 0
	CurioProfiles.reset_context()
	state.operation_snapshot = nil
	ensure_rotation_history(mod)
	state.rotation_boundary_ms = state.next_rotation_at_ms

	local now = server_time()
	local pending_boundary = tonumber(state.funds_wait_boundary_ms)
	local same_account_wait = state.funds_wait_account_key ~= nil and state.funds_wait_account_key == state.account_key
	local pending_sync = pending_godroll_sync_expectations()

	if pending_sync then
		-- Leaving/re-entering the hub must not turn a confirmed purchase into a
		-- store-rotation dead end. Resume only the lifecycle barrier; never re-buy.
		state.scheduled_reason = "godroll_sync_wait"
	elseif same_account_wait and pending_boundary and (not now or now < pending_boundary + STORE_ROTATION_GRACE_MS) then
		state.scheduled_reason = "funds_wait"
	elseif state.external_cleanup_pending
		and mod:get("automatic_curio_godroll_enabled") == true
		and mod:get("automatic_curio_godroll_cleanup_weaker_copies") == true then
		-- V4.5.4: gear may be granted by mission rewards/penances rather than a vendor.
		-- Run lifecycle hygiene only; never reopen or scan the Armoury for this event.
		state.scheduled_reason = "external_cleanup"
	elseif pending_boundary then
		state.funds_wait_boundary_ms = nil
		state.funds_wait_account_key = nil
	end

	if mod:get("automatic_curio_once_per_store_rotation") == false then
		processed_offer_keys = {}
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
	processed_offer_keys = {}
	log_diagnostic(mod, "Scheduled one pass after the Armoury store rotation boundary while remaining in the current context.")
end

function CurioAcquisition.observe_menu56(view)
    state.menu56_view=view
end

CurioAcquisition.enter_operative_selection = function(mod)
	if mod:get("automatic_curio_scan_operative_selection") ~= true then
		return false
	end
	if state.active_context == "operative_selection" then return state.scheduled == true end

	initialize_context(mod, "operative_selection")
	return true
end

CurioAcquisition.leave_operative_selection = function()
    state.menu56_view=nil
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
	if state.active_context == "morningstar" then return state.scheduled == true end
    if not is_morningstar() or type(mod.hub_work_ready74)=="function" and not mod.hub_work_ready74() then return false end
	initialize_context(mod, "morningstar")
	log_info(mod, string.format(
		"Morningstar automation armed: scheduled=%s reason=%s acquisition=%s godroll=%s.",
		tostring(state.scheduled == true),
		tostring(state.scheduled_reason or "none"),
		tostring(mod:get("enable_automatic_curio_acquisition") == true),
		tostring(mod:get("automatic_curio_godroll_enabled") == true)
	))
	return state.scheduled == true
end

CurioAcquisition.cancel = function(unloading)
    state.waiting53=nil
    state.menu56_view=nil
	Consecration.cancel()
	reset_read_requests(not unloading)
	state.token = state.token + 1
    finish_purchase_turn69()
	state.active_context = nil
	state.entry_consumed = false
	state.completed = false
	state.elapsed = 0
	state.hub_character_id = nil
    state.character32 = nil
    state.character_candidate32 = nil
    state.character_stable32 = 0
    state.migration_retries32 = 0
	state.scan_attempts = 0
	state.scheduled = false
	state.scheduled_reason = nil
	state.started = false
	state.next_rotation_at_ms = nil
	state.rotation_boundary_ms = nil
	state.operation_snapshot = nil
	CurioProfiles.cancel()
end

-- V4.5.4: GearService can report a new item from any source (mission reward, penance,
-- vendor, etc.). Queue a cleanup-only pass that reuses the existing authoritative
-- Favorite/equip/Mastery/discard lifecycle. This function never scans or purchases offers.
-- HOTFIX146: one authoritative source-independent protection contract.
-- Purchase source is deliberately absent. This is the same conservative
-- GodrollStore selection used by the existing owned-weapon cleanup lifecycle.
CurioAcquisition.verified_owned_spares146 = function(mod, gear, profiles)
    if not mod or type(mod.get)~="function"
      or mod:get("automatic_curio_godroll_enabled")~=true
      or mod:get("automatic_curio_godroll_cleanup_weaker_copies")~=true then
        return {}, "user_cleanup_disabled"
    end
    if type(gear)~="table" or type(profiles)~="table" then
        return nil, "authoritative_profiles_or_gear_missing"
    end
    local ok,candidates=pcall(CurioStore.cleanup_godroll_candidates,mod,gear,profiles,nil)
    if not ok or type(candidates)~="table" then
        return nil, "exact_mk_protection_not_verified"
    end
    return candidates, "authoritative_exact_mk_surplus"
end

CurioAcquisition.schedule_cleanup_only = function(mod, reason)
	if mod:get("automatic_curio_godroll_enabled") ~= true
		or mod:get("automatic_curio_godroll_cleanup_weaker_copies") ~= true then
		return false
	end
	state.external_cleanup_pending = true
	state.external_cleanup_reason = tostring(reason or "gear-created")

	if state.active_context and state.completed and not state.started then
		state.completed = false
		state.scheduled = true
		state.started = false
		state.scheduled_reason = "external_cleanup"
		state.elapsed = 0
	end

	log_diagnostic(mod, "Queued lifecycle-only cleanup for externally created gear: " .. state.external_cleanup_reason)
	return true
end

CurioAcquisition.request_profile_discovery = function(force)
	return CurioProfiles.request_profile_discovery(force)
end

function CurioAcquisition.observe_native_profiles53(mod,profiles)
    if state.active_context~='operative_selection' or not enabled(mod) then return false end
    return CurioProfiles.observe_native_profiles53(mod,profiles)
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

-- BetterInventory 3.7.1+: Curio consecration shares the same account-mutation
-- owner as Auto Crafter, discard and our GodRoll lifecycle. The context callback
-- intentionally refuses unsafe/loading/matchmaking states.
function CurioAcquisition.sync_write_blocker64(mod)
    local ledger=GodrollLifecycle.cleanup_safety28
    local journal,known,why=ledger.journal_status42(mod)
    if not known or type(journal)~='table' or type(journal.offer_receipts)~='table' then
        -- Do not introduce a new native-report hold on first use; the existing
        -- destructive and purchase journal admission remains fail closed.
        if not pending_godroll_sync_expectations() and (why=='ABSENT_UNINITIALIZED_OR_LOST' or why=='ACCOUNT_ENTRY_ABSENT') then return nil end
        return 'PURCHASE_JOURNAL_UNKNOWN64'
    end
    for _,r in pairs(journal.offer_receipts) do
        if type(r)~='table' then return 'PURCHASE_RECEIPT_UNKNOWN64' end
        if r.status=='PURCHASE_PENDING' or r.status=='PURCHASE_ACK_UNCONFIRMED' or r.status=='PURCHASE_UNCONFIRMED' then
            return 'PURCHASE_RECEIPT_UNRESOLVED64'
        end
    end
    -- Settled weapon propagation is not a native Curio mutation. The actual
    -- account lease, native fence and final item/wallet reads remain required.
    return nil
end

-- Only known ACK-bound, disjoint gear may avoid the historical receipt
-- propagation hold. Malformed/unknown or colliding entries remain fenced.
function CurioAcquisition.rarity_write_blocker69(mod,id)
    if state.purchase_requests_inflight>0 or state.godroll_lifecycle_inflight
        or state.started and not state.purchase_turn69 then return 'ACTUAL_OR_UNYIELDED_ACQUISITION69' end
    if not lifecycle_account_guard146 or lifecycle_account_guard146.has_pending() then return 'ACTUAL_NATIVE_WRITE69' end
    local blocker=CurioAcquisition.sync_write_blocker64(mod)
    if blocker~='PURCHASE_RECEIPT_UNRESOLVED64' then return blocker end
    local pending=CurioLedger.pending68(mod)
    if not pending or #pending.rows==0 or pending.unbound>0 then return blocker end
    if id then
        for _,entry in ipairs(pending.rows) do
            for _,gear_id in ipairs(entry.row.gear_ids) do
                if gear_id==id then return blocker end
            end
            if entry.row.progression_old61==id or entry.row.old_keeper38==id
                or GodrollLifecycle.cleanup_safety28.linked_contains72(entry.row.progression_link72,id) then return blocker end
        end
    end
    return nil
end
CurioAcquisition.set_consecration_dependencies = function(mod, guard, acquire, release, lease_current)
    lifecycle_account_guard146=guard
    CurioAcquisition.menu56_acquire=acquire;CurioAcquisition.menu56_release=release
    CurioAcquisition.lease_current69=lease_current
	Consecration.configure({
		guard = guard, acquire = acquire, release = release, lease_current69 = lease_current,
        known_non_curio = CurioStore.known_non_curio,
        write_blocker64 = function(m,id) return CurioAcquisition.rarity_write_blocker69(m,id) end,
		account = function() return current_account_key() end,
        verify_godroll59 = function(_,item,profile)
            return CurioStore.curio_is_godroll(CurioStore.curio_verdict(item,archetype_name(profile)))==true
        end,
        trait_intent_pending59 = function(m,owner,id)
            local lane=m:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_t4_finish36")
            return not lane or type(lane.rarity_conflict64)~='function' or lane.rarity_conflict64(m,owner,id)
        end,
        reconcile_traits62 = function(m,profiles,gear)
            local lane=m:io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_t4_finish36")
            if not lane or type(lane.reconcile_snapshot62)~='function' then return false end
            return lane.reconcile_snapshot62(m,profiles,gear)
        end,
		context = function()
			if not backend_ready() then return end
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
    if state.waiting53 and type(setting_id)=='string' and setting_id:sub(1,1)~='_' then
        mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1
    end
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
    elseif setting_id == "automatic_melk_buy_level30_enabled" then
        local context=state.active_context
        CurioAcquisition.cancel()
        if context and enabled(mod) then initialize_context(mod,context) end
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
        finish_purchase_turn69()
		state.completed = true
		state.scheduled = false
		state.started = false
	end
end

-- Fair menu queue; no shop rotation is required or consumed by this lane.
function CurioAcquisition.recover_purchase68(mod,blocked)
    -- Same serialized lease as existing purchase/owned lanes. No new POST.
    if state.purchase_recovery68 then
        local work=state.purchase_recovery68
        if application_time()-(work.started or application_time())<45 then return true end
        state.purchase_recovery68=nil
        CurioAcquisition.menu56_release('purchase_receipt_recovery68',work.lease)
        if state.purchase_retry68 then state.purchase_retry68.due=application_time()+15 end
        log_info(mod,'PURCHASE_RECOVERY68 READ_TIMEOUT_NO_MUTATION')
        return false
    end
    if blocked or state.started or state.godroll_lifecycle_inflight or state.purchase_requests_inflight>0
        or Consecration.busy() or not backend_ready() or not lifecycle_account_guard146
        or lifecycle_account_guard146.has_pending()~=false then return false end
    local probe_now=application_time()
    local probe_revision=mod._bi_economic_revision53 or 0
    if state.purchase_probe_revision68==probe_revision and probe_now<(state.purchase_probe_due68 or 0) then return false end
    state.purchase_probe_revision68=probe_revision;state.purchase_probe_due68=probe_now+1
    local pending=CurioLedger.pending68(mod)
    if not pending or #pending.rows==0 then state.purchase_retry68=nil;return false end
    local now=application_time()
    local key_parts={pending.account,pending.save}
    for _,entry in ipairs(pending.rows) do key_parts[#key_parts+1]=entry.key..':'..entry.row.status..':'..tostring(entry.row.updated_at_ms) end
    local key=table.concat(key_parts,'|')
    local retry=state.purchase_retry68
    local revision=mod._bi_economic_revision53 or 0
    if not retry or retry.key~=key then
        retry={key=key,due=0,checked={},revision=revision};state.purchase_retry68=retry
        log_info(mod,'PURCHASE_RECOVERY68 pending='..#pending.rows..' unbound='..pending.unbound..' no_offer_rotation_dependency=true')
    end
    if retry.revision~=revision then retry.revision=revision;retry.checked={};retry.due=0 end
    if now<retry.due then return false end
    local candidate
    for _,entry in ipairs(pending.rows) do
        if entry.bound and now>=(retry.checked[entry.key] or 0) then candidate=entry;break end
    end
    if not candidate then retry.due=now+15;return false end
    local lease=CurioAcquisition.menu56_acquire and CurioAcquisition.menu56_acquire('purchase_receipt_recovery68',nil)
    if not lease then return false end
    local token,backend,account=state.token,Managers.backend,pending.account
    local work={token=token,lease=lease,started=application_time()};state.purchase_recovery68=work
    local function current()
        return state.purchase_recovery68==work and state.token==token and Managers.backend==backend
            and current_account_key()==account and context_is_current(mod,token)
            and type(CurioAcquisition.lease_current69)=='function'
            and CurioAcquisition.lease_current69('purchase_receipt_recovery68',lease)
            and lifecycle_account_guard146.has_pending()==false
    end
    local function done(result)
        if state.purchase_recovery68~=work then return end
        state.purchase_recovery68=nil
        CurioAcquisition.menu56_release('purchase_receipt_recovery68',lease)
        retry.checked[candidate.key]=application_time()+60
        retry.due=application_time()+2
        log_info(mod,'PURCHASE_RECOVERY68 '..tostring(result and result.reason or 'READ_FAILED')..' owner_scoped=true')
        if result and result.confirmed and state.token==token and current_account_key()==account then
            state.purchase_retry68=nil
            state.menu56_due=state.menu56_due or {};state.menu56_due[result.owner]=0
            state.recovered_owner69={owner=result.owner,token=token,account=account}
            state.menu56_next=0;state.owned57_next=0;state.owned55_retry_at=nil
            -- Existing exact propagation/cleanup routes can now see the gear.
            CurioAcquisition.schedule_cleanup_only(mod,'purchase_ack_recovered68')
        end
    end
    local ok,chain=pcall(CurioLedger.recover_acknowledged68,mod,state,candidate,current)
    if not ok or not chain or type(chain.next)~='function' then done({reason='RECOVERY_START_FAILED68'})
    else chain:next(done,function()done({reason='RECOVERY_READ_FAILED68'})end) end
    return true
end

function CurioAcquisition.try_menu_owned56(mod,automatic_discard_busy)
    local M=CurioAcquisition.menu56
    if state.active_context~='operative_selection' or not state.menu56_view or not M or type(M.ready)~='function'
        or state.started or state.godroll_lifecycle_inflight or state.purchase_requests_inflight>0
        or state.active_read_requests>0 or automatic_discard_busy or Consecration.busy()
        or pending_godroll_sync_expectations() or CurioProfiles.discovery_inflight()
        or not lifecycle_account_guard146 or lifecycle_account_guard146.has_pending()~=false
        or type(CurioAcquisition.menu56_acquire)~='function' or type(CurioAcquisition.menu56_release)~='function'
        or mod:get('automatic_curio_godroll_enabled')~=true or mod:get('automatic_curio_godroll_cleanup_weaker_copies')~=true
        or mod:get('automatic_non_godroll_migration32')~=true
        or type(GodrollLifecycle.cleanup_menu56)~='function' then return false end
    local view=state.menu56_view;local now=application_time()
    if now<(state.menu56_next or 0) or not M.ready(view,true) then return false end
    local receipts=CurioLedger.pending68(mod)
    if not receipts or #receipts.rows>0 then
        state.menu56_next=now+10
        return false -- exact recovery above, not eight identical cleanup holds
    end
    local rows=M.roster(view,function(profile)return profile_is_enabled(mod,profile) and CurioProfiles.character_is_enabled(mod,profile.character_id) end)
    if not rows then state.menu56_next=now+10;return false end
    state.menu56_due=state.menu56_due or {};state.menu56_counts=state.menu56_counts or {}
    local owner
    local resume=GodrollLifecycle.next_owner61(mod,true)
    if resume then
        for _,id in ipairs(rows) do if id==resume.owner and (state.menu56_due[id] or 0)<=now then owner=id;break end end
    end
    local recovered=state.recovered_owner69
    if not owner and recovered and recovered.token==state.token and recovered.account==current_account_key() then
        for _,id in ipairs(rows) do
            if id==recovered.owner and (state.menu56_due[id] or 0)<=now then owner=id;break end
        end
    end
    owner=owner or M.choose(rows,state.menu56_due,state.menu56_last,now)
    if not owner then return false end
    local token,account=state.token,current_account_key()
    if account=='default' or account~=state.account_key then return false end
    if not CurioAcquisition.background_claim74(mod,'owned') then return false end
    local lease=CurioAcquisition.menu56_acquire('owned_menu56',view)
    if not lease then return false end
    local function context()
        return state.menu56_view==view and state.active_context=='operative_selection' and state.token==token
            and state.account_key==account and current_account_key()==account and context_is_current(mod,token)
            and mod:get('automatic_curio_godroll_enabled')==true and mod:get('automatic_curio_godroll_cleanup_weaker_copies')==true
            and mod:get('automatic_non_godroll_migration32')==true and CurioProfiles.character_is_enabled(mod,owner)
    end
    local scope=M.scope(view,owner,context,lifecycle_account_guard146)
    if not scope then CurioAcquisition.menu56_release('owned_menu56',lease);state.menu56_due[owner]=now+30;return false end
    local operation=begin_lifecycle_operation()
    if not operation then CurioAcquisition.menu56_release('owned_menu56',lease);return false end
    state.menu56_last=owner
    if recovered and recovered.owner==owner then state.recovered_owner69=nil end
    state.started=true
    log_info(mod,'MENU56 owner='..owner..' state=START roster='..#rows..' native_scope=EXPLICIT')
    local done=false
    local function settled(result)
        if done then return end;done=true
        CurioAcquisition.menu56_release('owned_menu56',lease)
        if settle_lifecycle_operation(operation) and state.token==token and state.active_context=='operative_selection' then
            state.started=false
            local reason=result and result.reason or 'UNKNOWN'
            local progress=CurioAcquisition.memory57 and CurioAcquisition.memory57.progress(result) or reason=='SELL' or reason=='MASTERY' or reason=='REPLACED_KEEP_NEEDED' or (result and (tonumber(result.marks_changed56) or 0)>0)
            local count=(state.menu56_counts[owner] or 0)+(progress and 1 or 0)
            state.menu56_counts[owner]=count
            state.menu57_failures=state.menu57_failures or {}
            local delay,failures=120,0
            if CurioAcquisition.memory57 then delay,failures=CurioAcquisition.memory57.retry_delay(progress,state.menu57_failures[owner]) end
            state.menu57_failures[owner]=failures
            state.menu56_due[owner]=application_time()+(count<128 and delay or 120)
            if count>=128 then state.menu56_counts[owner]=0 end
            state.menu56_next=application_time()+5
            log_info(mod,'MENU56 owner='..owner..' state=SETTLED reason='..tostring(reason)..' progress='..tostring(progress)..' store_rotation_unchanged=true')
        end
    end
    local ok,chain=pcall(GodrollLifecycle.cleanup_menu56,mod,token,CurioStore,scope)
    if not ok or not chain or type(chain.next)~='function' then settled({reason='START_FAILED'})
    else chain:next(settled):catch(function()settled({reason='FAILED'})end) end
    return true
end

CurioAcquisition.update = function(mod, dt, automatic_discard_busy)
    local paused=state.purchase_turn69
    if paused and (paused.token~=state.token or paused.backend~=(Managers and Managers.backend)
        or paused.account~=current_account_key() or not context_is_current(mod,paused.token)) then
        -- Invalidate before waking the chain, including account change/reload.
        if paused.token==state.token then state.token=state.token+1;state.started=false end
        finish_purchase_turn69()
    end
    -- An already-qualified Pokuty native commit receives the next available
    -- existing scheduler turn; ongoing native receipts continue settling.
    if type(mod.penance_window_requested67)=="function" and mod.penance_window_requested67() then automatic_discard_busy=true end
	local update_dt = math.max(tonumber(dt) or 0, 0)
	local profile_work_pending = CurioProfiles.needs_update()
	local completed_idle = (state.completed or state.waiting53~=nil)
		and not Consecration.busy()
		and not state.scheduled
		and not state.started
		and state.active_read_requests == 0
		and state.purchase_requests_inflight == 0
		and not profile_work_pending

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
	local automation_enabled = enabled(mod)
	local scheduled_scan = state.scheduled and (state.scheduled_reason == "entry"
		or state.scheduled_reason == "rotation_refresh" or state.scheduled_reason == "external_cleanup")
    local account_scan = automation_enabled and not (mod.native_claim_priority76 and mod.native_claim_priority76()) and (state.started or scheduled_scan
		or state.purchase_requests_inflight > 0 or state.godroll_lifecycle_inflight
		or not state.active_context and is_morningstar())
	CurioProfiles.update(mod, update_dt, account_scan)

	if state.external_cleanup_pending and (mod:get("automatic_curio_godroll_enabled") ~= true
		or mod:get("automatic_curio_godroll_cleanup_weaker_copies") ~= true) then
		state.external_cleanup_pending = false
		state.external_cleanup_reason = nil
	end

	if not automation_enabled then
		if state.active_context or state.scheduled or state.started then
			CurioAcquisition.cancel()
		end

		return
	end

	if not state.active_context then
		if is_morningstar() then
			CurioAcquisition.begin_morningstar_pass(mod)
            if not state.active_context then return end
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

    -- Owner changes do not share an operation epoch with the previous
    -- operative. Account-wide discovery remains read-only until the local ID
    -- is stable, and pending backend writes finish under their original lease.
    -- A menu selection is not the owner of account-wide maintenance.
    if state.active_context=='morningstar' and (mod:get("automatic_non_godroll_migration32")==true or state.character32) then
        local character=current_character_id()
        character=character and tostring(character) or nil
        if not character or state.character32~=character then
            if state.character_candidate32~=character then
                state.character_candidate32=character
                state.character_stable32=0
            end
            state.character_stable32=(state.character_stable32 or 0)+update_dt
            if not character or state.character_stable32<.5 or state.godroll_lifecycle_inflight
                or state.purchase_requests_inflight>0 then return end
            if state.character32 then
                local previous=state.character32
                local context=state.active_context
                initialize_context(mod,context)
                state.character32=character
                CurioAcquisition.schedule_cleanup_only(mod,"character_context_changed32")
                if not pending_godroll_sync_expectations() then state.scheduled_reason="external_cleanup" end
                log_info(mod,string.format("CONTEXT32 owner=CHARACTER source=local_player_safe start=%s current=%s epoch=%d action=FRESH_RESUME",
                    previous,character,state.context_entry_id))
                return
            end
            state.character32=character
        end
    end

	local now = server_time()

	if state.funds_wait_boundary_ms and now and now >= state.funds_wait_boundary_ms + STORE_ROTATION_GRACE_MS then
		state.funds_wait_boundary_ms = nil
		state.funds_wait_account_key = nil
	end

	if state.next_rotation_at_ms and now and now >= state.next_rotation_at_ms + STORE_ROTATION_GRACE_MS and state.ledger_rotation_boundary_ms == state.next_rotation_at_ms then
		-- Offer IDs are safe to reuse only after the observed store boundary. A
		-- fresh ledger lets the new rotation consider the same slot again.
		processed_offer_keys = {}
		state.ledger_rotation_boundary_ms = nil
	end

    local admission57=CurioAcquisition.memory57 and CurioAcquisition.memory57.admit(mod)
    local turn=state.purchase_turn69
    if turn then
        local current=turn.token==state.token and turn.account==current_account_key() and turn.backend==Managers.backend
            and context_is_current(mod,turn.token)
        if not current then finish_purchase_turn69();return end
        local actual_busy=automatic_discard_busy or state.purchase_requests_inflight>0 or state.godroll_lifecycle_inflight
        if not Consecration.busy() and (Consecration.turn_serial69()~=turn.serial or application_time()>=turn.deadline
            or not Consecration.turn_due69(mod)) then
            -- Never release an in-flight rarity lease on this deadline.
            if not lifecycle_account_guard146.has_pending() and not actual_busy then finish_purchase_turn69() end
        else
            Consecration.update(mod,update_dt,actual_busy or (not admission57 and not Consecration.busy()),CurioAcquisition.rarity_write_blocker69(mod)~=nil)
        end
        return
    end
    if admission57 and CurioAcquisition.recover_purchase68(mod,automatic_discard_busy) then return end
	Consecration.update(mod, update_dt, (not admission57 and not Consecration.busy()) or automatic_discard_busy
        or (state.active_context=="morningstar" and type(mod.hub_work_ready74)=="function" and not mod.hub_work_ready74() and not Consecration.busy())
		or state.started
		or state.purchase_requests_inflight > 0
		or state.godroll_lifecycle_inflight ~= nil,
        CurioAcquisition.rarity_write_blocker69(mod)~=nil)
    if Consecration.busy() then return end
    if lifecycle_account_guard146 and type(lifecycle_account_guard146.claim_busy63)=="function" and lifecycle_account_guard146.claim_busy63() then return end
    if state.active_context=='operative_selection' and not state.menu56_view then
        local ui=Managers and Managers.ui
        if ui and type(ui.view_instance)=='function' then state.menu56_view=ui:view_instance('main_menu_view') end
    end
    if admission57 and CurioAcquisition.try_menu_owned56(mod,automatic_discard_busy) then return end
    -- An abandoned context may still have an original native write settling.
    if state.godroll_lifecycle_inflight or state.purchase_requests_inflight>0 then return end
    local pending_sync=pending_godroll_sync_expectations()
    if not state.started and pending_sync and state.scheduled_reason~="godroll_sync_wait" then
        schedule_godroll_sync_wait(mod,"RESUME_PENDING_OWNERSHIP")
    end
    if not admission57 then return end

    -- Independent lane: can run while the shop is unsettled, but never in
    -- parallel with purchase/propagation or native account writes. The menu
    -- uses its separate explicit-owner lease above.
    local owned_ds=Managers and Managers.data_service
    local owned_backend=Managers and Managers.backend
    local owned_clock=application_time()
    local owned_revision=mod._bi_economic_revision53 or 0
    local auth_ok,owned_auth=false,false
    if owned_backend and type(owned_backend.authenticated)=='function' then auth_ok,owned_auth=pcall(owned_backend.authenticated,owned_backend) end
    if admission57 and owned_clock>=(state.owned57_next or 0) and not state.started and not automatic_discard_busy
        and not CurioProfiles.discovery_inflight() and state.active_context=='morningstar'
        and state.character32 and state.character32==tostring(current_character_id() or "")
        and (state.owned55_token~=state.token or state.external_cleanup_pending
            or state.owned55_revision~=owned_revision or (state.owned55_retry_at and owned_clock>=state.owned55_retry_at))
        and not pending_godroll_sync_expectations() and state.purchase_requests_inflight==0
        and not state.godroll_lifecycle_inflight and auth_ok and owned_auth==true
        and owned_ds and owned_ds.gear and owned_ds.profiles and owned_ds.mastery and owned_ds.crafting
        and mod:get('automatic_curio_godroll_enabled')==true
        and mod:get('automatic_curio_godroll_cleanup_weaker_copies')==true
        and mod:get('automatic_non_godroll_migration32')==true
        and type(GodrollLifecycle.cleanup_owned55)=='function'
        and lifecycle_account_guard146 and type(lifecycle_account_guard146.has_pending)=='function'
        and lifecycle_account_guard146.has_pending()==false then
        -- Same account-operation lease as the existing menu and crafting owners.
        -- No new independent purchaser; the H40 owner runs inside this cycle.
        if not CurioAcquisition.background_claim74(mod,"owned") then return end
        local lease=CurioAcquisition.menu56_acquire and CurioAcquisition.menu56_acquire('owned_hub64',nil)
        if not lease then return end
        local operation=begin_lifecycle_operation()
        if not operation then CurioAcquisition.menu56_release('owned_hub64',lease);return end
        local token=state.token
        state.owned55_token=token;state.owned55_revision=owned_revision;state.owned55_retry_at=nil
        state.external_cleanup_pending=false;state.external_cleanup_reason=nil
        state.started=true
        local done=false
        local function settled(result)
            if done then return end;done=true
            CurioAcquisition.menu56_release('owned_hub64',lease)
            if settle_lifecycle_operation(operation) and context_is_current(mod,token) then
                state.started=false
                local reason=result and result.reason
                local progress=CurioAcquisition.memory57 and CurioAcquisition.memory57.progress(result)
                local delay,failures=120,0
                if CurioAcquisition.memory57 then delay,failures=CurioAcquisition.memory57.retry_delay(progress,state.owned57_failures) end
                state.owned57_failures=failures
                state.owned55_revision=mod._bi_economic_revision53 or 0
                state.owned55_retry_at=application_time()+delay
                state.owned57_next=application_time()+(progress and 5 or math.min(delay,30))
                log_info(mod,'OWNED55 cycle='..tostring(result and result.reason or 'DONE')..' shop_rotation_unchanged=true')
            end
        end
        local perf74,started74,mode74=CurioAcquisition.background_start74(mod)
        local ok,chain=pcall(GodrollLifecycle.cleanup_owned55,mod,token,CurioStore)
        CurioAcquisition.background_end74(mod,perf74,"owned",started74,mode74)
        if not ok or not chain or type(chain.next)~='function' then settled({reason='START_FAILED'})
        else chain:next(settled):catch(function()settled({reason='FAILED'})end) end
        return
    end

    if state.active_context=='morningstar' and state.owned55_retry_at and state.owned55_retry_at>owned_clock
        and state.owned55_retry_at-owned_clock<=5 and state.owned57_failures==0 then return end
    if state.waiting53 then
        state.wait_probe74=wait_witness53(mod,state.wait_probe74)
        local changed=wait_changed53(state.waiting53,state.wait_probe74)
        local rotated=now and state.rotation_boundary_ms and now>=state.rotation_boundary_ms+STORE_ROTATION_GRACE_MS
        if rotated or (admission57 and changed and owned_clock>=(state.shop57_earliest or 0)) then
            state.waiting53=nil;state.wait_probe74=nil;state.completed=false;state.elapsed=0;state.partial_backoff55=nil
            state.scheduled=true;state.scheduled_reason=rotated and 'rotation_refresh' or 'evidence_changed53'
            state.scan_attempts=0
            if rotated then processed_offer_keys={} end
            log_info(mod,'Resuming unsettled acquisition after '..(rotated and 'store rotation' or 'native context/economic revision change'))
        else return end
    end

	if state.completed then
		if state.external_cleanup_pending
			and mod:get("automatic_curio_godroll_enabled") == true
			and mod:get("automatic_curio_godroll_cleanup_weaker_copies") == true then
			state.completed = false
			state.scheduled = true
			state.started = false
			state.scheduled_reason = "external_cleanup"
			state.elapsed = 0
			return
		end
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

	if automatic_discard_busy then
		return
	end

	state.elapsed = state.elapsed + update_dt
	local delay = state.scheduled_reason == "funds_wait" and INSUFFICIENT_FUNDS_RETRY_DELAY
        or state.scheduled_reason == "partial_retry_backoff" and (state.partial_backoff55 or PARTIAL_SCAN_BACKOFF_SECONDS)
		or state.scheduled_reason == "godroll_sync_wait" and godroll_sync_delay(mod)
		or state.scheduled_reason == "external_cleanup" and EXTERNAL_CLEANUP_DELAY
		or state.active_context == "operative_selection" and OPERATIVE_SELECTION_DELAY
		or MORNINGSTAR_DELAY

	if state.elapsed < delay or not backend_ready() then
		return
	end

	if CurioProfiles.discovery_inflight() and state.scheduled_reason ~= "godroll_sync_wait" then
		-- An optional account scan waits for the already scheduled roster read.
		-- The store scan also supplies roster summaries, so there is no second
		-- discovery after a successful authoritative read.
		return
	end

	if state.scheduled_reason == "godroll_sync_wait" then
		if pending_sync and mod:get("automatic_curio_godroll_enabled") == true
			and tostring(current_character_id() or "") ~= pending_sync[1].character_id then return end
		start_godroll_sync_retry(mod)
		return
	end

	if not admission57 then return end
	if state.scheduled_reason == "external_cleanup" then
        if not CurioAcquisition.background_claim74(mod,"owned") then return end
		state.external_cleanup_pending = false
		local reason = state.external_cleanup_reason
		state.external_cleanup_reason = nil
		log_diagnostic(mod, "Starting external lifecycle-only cleanup; store rotation remains untouched"
			.. (reason and (": " .. tostring(reason)) or "."))
        local perf74,started74,mode74=CurioAcquisition.background_start74(mod)
		start_godroll_entry_cleanup(mod)
        CurioAcquisition.background_end74(mod,perf74,"owned",started74,mode74)
		return
	end

	local gate = rotation_gate_status(mod)
	local funds_wait = state.scheduled_reason == "funds_wait"

	if gate == nil then
		return
	elseif gate == false and not funds_wait then
        if not CurioAcquisition.background_claim74(mod,"owned") then return end
		state.entry_consumed = true
		-- V4.4.38: rotation gating protects purchases, not inventory hygiene. A non-GodRoll
		-- that survived the purchase-time propagation window must still be eligible for
		-- Mastery/discard on the next hub/menu entry. This path runs NO offer scan and
		-- therefore cannot buy a second copy inside an already-consumed rotation.
		if mod:get("automatic_curio_godroll_enabled") == true
			and (mod:get("automatic_curio_godroll_cleanup_weaker_copies") == true
				or mod:get("automatic_curio_godroll_auto_empower") == true) then
			-- HOTFIX130: the Owned-Weapon pass does not depend on the
			-- weaker-copies deletion preference.  This keeps cleanup OFF safe
			-- without silently disabling Auto-Empower.
			-- The rotation has been fully consumed, so stock buying
			-- stays disabled.  Existing strict GodRolls may still progress.
			-- The callee checks unpaid offers and pending ownership again.
            local perf74,started74,mode74=CurioAcquisition.background_start74(mod)
			start_godroll_entry_cleanup(mod, state.active_context == "morningstar")
            CurioAcquisition.background_end74(mod,perf74,"owned",started74,mode74)
		else
			finish_pass()
		end
		return
	elseif gate == false and funds_wait then
		log_diagnostic(mod, "Funds-wait retry is rechecking unpaid offers inside the already-committed store rotation.")
	end

	if state.active_context == "morningstar" then
		local progression_manager = Managers and Managers.progression

		if progression_manager and type(progression_manager.is_fetching_session_report) == "function" and progression_manager:is_fetching_session_report() then
			state.elapsed = 0
			return
		end
	end

	if not admission57 or application_time()<(state.shop57_earliest or 0) then return end
    if funds_wait and not CurioAcquisition.funds_ready58(mod) then return end
    if not CurioAcquisition.background_claim74(mod,"shop") then return end
	state.entry_consumed = true
    local perf74,started74,mode74=CurioAcquisition.background_start74(mod)
	start_scan(mod)
    CurioAcquisition.background_end74(mod,perf74,"shop",started74,mode74)
end

CurioAcquisition.needs_update = function(mod)
	if state.active_context ~= nil
		or state.external_cleanup_pending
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
	-- A pending authoritative GodRoll barrier reserves the account-mutation lane.
	-- Otherwise the automatic discard worker (updated before CurioAcquisition) or
	-- AutoCrafter could mutate the stale family during the one-second sync window.
	return state.started == true
		or state.purchase_requests_inflight > 0
		or state.godroll_lifecycle_inflight ~= nil
		or pending_godroll_sync_expectations() ~= nil
		or Consecration.busy()
end

CurioAcquisition.consecration_busy = Consecration.busy

-- Wallet presentation can read while catalogue/owned planners hold a lease.
function CurioAcquisition.wallet_write_pending66()
    return not lifecycle_account_guard146 or lifecycle_account_guard146.has_pending()
        or (type(lifecycle_account_guard146.wallet_pending66)=='function' and lifecycle_account_guard146.wallet_pending66())
        or Consecration.mutation_inflight()
end

CurioAcquisition.account_mutation_inflight = function()
	return state.purchase_requests_inflight > 0
		or state.godroll_lifecycle_inflight ~= nil
		or CurioAcquisition.sync_write_blocker64(get_mod('BetterInventory'))~=nil
		or Consecration.mutation_inflight()
end

-- A native ACK with exact saved UUID attribution proves the old purchase
-- was dispatched and acknowledged. A read/earned-reward claim can use its
-- own exact track authority without assuming the item has propagated.
-- Unbound/unknown transactions and actual active owners remain fenced.
function CurioAcquisition.claim_write_conflict68()
    if state.purchase_requests_inflight>0 then return true,'PURCHASE_REQUEST_INFLIGHT' end
    if state.godroll_lifecycle_inflight then return true,'LIFECYCLE_OWNER_INFLIGHT' end
    if Consecration.mutation_inflight() then return true,'CONSECRATION_WRITE_INFLIGHT' end
    local mod=get_mod('BetterInventory')
    local blocker=CurioAcquisition.sync_write_blocker64(mod)
    if not blocker then return false end
    if blocker~='PURCHASE_RECEIPT_UNRESOLVED64' then return true,blocker end
    local pending=CurioLedger.pending68(mod)
    return not pending or #pending.rows==0 or pending.unbound>0,'PURCHASE_RECEIPT_UNRESOLVED64'
end
function CurioAcquisition.claim_recovery_ready63()
    if not backend_ready() or state.started or CurioAcquisition.claim_write_conflict68() or Consecration.busy() then return false end
    local party=Managers and Managers.party_immaterium
    local ui=Managers and Managers.ui
    if party and type(party.is_in_matchmaking)=="function" and party:is_in_matchmaking() then return false end
    if ui and type(ui.view_active)=="function" and ui:view_active("loading_view") then return false end
    return state.active_context=="morningstar" and is_morningstar() or state.active_context=="operative_selection" and is_operative_selection()
end

CurioAcquisition.godroll_lifecycle_inflight = function()
	return state.godroll_lifecycle_inflight ~= nil
end

-- HOTFIX124: a scheduled/acquiring Curio pass must finish BEFORE Auto Crafter
-- begins weapon purchases/crafting. A Curio waiting only for funds or next
-- rotation must never starve weapon workflows indefinitely.
CurioAcquisition.priority_pending = function(mod)
    if not state.active_context or not enabled(mod) then return false end
    if state.started or state.purchase_requests_inflight > 0
        or state.godroll_lifecycle_inflight ~= nil
        or pending_godroll_sync_expectations() ~= nil
        or Consecration.busy() then return true end
    if not state.scheduled then return false end
    local reason = state.scheduled_reason
    return reason ~= "funds_wait" and reason ~= "rotation_wait"
        and reason ~= "account_operation_deferred"
end

CurioAcquisition.defer_for_account_operation = function(mod,penance67)
    -- Only a ready managed build may yield a non-dispatched read pass. The
    -- actual purchase/sync/consecration fences below are unchanged.
    if CurioAcquisition.priority_pending(mod) and not (penance67==true and not CurioAcquisition.account_mutation_inflight()) then
        return false, "Curio priority pass is not yet complete"
    end

	if state.purchase_requests_inflight > 0 or Consecration.mutation_inflight() then
		return false, "automatic Curio acquisition/consecration has an account write in flight"
	end

    local sync_pending=pending_godroll_sync_expectations()~=nil
    if state.godroll_lifecycle_inflight or sync_pending and (penance67~=true or CurioAcquisition.sync_write_blocker64(mod)~=nil) then
        return false,"automatic Curio acquisition is waiting for authoritative GodRoll ownership"
    end

	-- Cancels only active processing; the 3.7.x recovery journal remains persisted.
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
        finish_purchase_turn69()
		state.completed = false
		state.elapsed = 0
		state.scan_attempts = 0
		state.scheduled = enabled(mod) and state.active_context ~= nil
		state.scheduled_reason = state.scheduled and (sync_pending and "godroll_sync_wait" or "account_operation_deferred") or nil
		state.started = false
		state.operation_snapshot = nil

		if profile_work_pending and state.scheduled then
			CurioProfiles.request_profile_discovery(true)
		end
	end

	return true
end

CurioAcquisition._test = {
    policy_wait53=policy_wait53,
    wait_changed53=wait_changed53,
	ARCHETYPE_SETTINGS = ARCHETYPE_SETTINGS,
	PRIMARY_TRAITS = PRIMARY_TRAITS,
	cache_profiles = cache_profiles,
	candidate_differences = candidate_differences,
	candidate_key = candidate_key,
	character_slots = known_character_slots,
	class_is_enabled = class_is_enabled,
	fallback_rotation_boundary = fallback_rotation_boundary,
	maximum_operative_slots = maximum_operative_slots,
	normalized_offer = normalized_offer,
	observed_rotation_boundary = observed_rotation_boundary,
	rotation_boundary_compatible = rotation_boundary_compatible,
	primary_trait = primary_trait,
	profile_is_enabled = profile_is_enabled,
	reconcile_character_slots = reconcile_character_slots,
	rotation_gate_status = rotation_gate_status,
	sanitize_pending_reports = sanitize_pending_reports,
	sanitize_rotation_history = sanitize_rotation_history,
	sane_rotation_boundary = sane_rotation_boundary,
	same_candidate = same_candidate,
	GODROLL_SYNC_MAX_ATTEMPTS = GODROLL_SYNC_MAX_ATTEMPTS,
	GODROLL_SYNC_RETRY_DELAY = GODROLL_SYNC_RETRY_DELAY,
	build_godroll_sync_expectations = godroll_sync_expectations_from_purchased,
	purchased_item_id = purchased_item_id,
	purchased_item_ids = purchased_item_ids,
	operation_snapshot = function()
		return state.operation_snapshot
	end,
}

function CurioAcquisition.curio_status27(mod)
	local a=Consecration.status27(mod)
	local b=GodrollLifecycle.curio_status27 and GodrollLifecycle.curio_status27() or "CURIO27 LIFECYCLE unavailable"
	return a .. "\n" .. b
end

-- Only GETs. The mutation mutex is deliberately NOT consulted for status reads.
function CurioAcquisition.curio_status28(mod)
	local status=CurioAcquisition.curio_status27(mod)
	return GodrollLifecycle.audit_curios28(mod,CurioStore):next(function(details)
		return status .. '\n' .. tostring(details)
	end)
end

function CurioAcquisition.weapon_mk_status28(mod)
	return GodrollLifecycle.audit_weapons28(mod,CurioStore)
end

function CurioAcquisition.gear_audit32(mod)
    return GodrollLifecycle.migrate_ordinary32(mod,state.token,CurioStore,true)
end

return CurioAcquisition
