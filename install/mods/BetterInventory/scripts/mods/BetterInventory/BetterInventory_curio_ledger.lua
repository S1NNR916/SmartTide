-- Curio rotation metadata and pending notifications only. No transaction admission.
local CurioLedger = {}
local dependencies = {}

local STORE_ROTATION_GRACE_MS = 5000
local STORE_ROTATION_HOUR_MS = 60 * 60 * 1000
local MAX_STORE_ROTATION_AHEAD_MS = 2 * STORE_ROTATION_HOUR_MS
local MAX_PENDING_REPORT_ITEMS = 8
local MAX_PENDING_REPORTS = 8
local MAX_PENDING_REPORT_TEXT_LENGTH = 96
local MAX_PENDING_REPORT_ID_LENGTH = 64
local LEGACY_ROTATION_SETTING_ID = "_automatic_curio_rotation_history"
local ROTATION_HISTORY_SETTING_ID = "_automatic_curio_rotation_reports"
local ROTATION_HISTORY_SCHEMA_VERSION = 3

CurioLedger.configure = function(options)
	dependencies = type(options) == "table" and options or {}
end

local function server_time()
	local callback = dependencies.server_time

	return type(callback) == "function" and callback() or nil
end

local function account_key()
	local callback = dependencies.account_key

	return type(callback) == "function" and callback() or "default"
end

local function enabled(mod)
	local callback = dependencies.enabled

	return type(callback) == "function" and callback(mod) or false
end

local function log_info(mod, message)
	local callback = dependencies.log_info

	if type(callback) == "function" then
		return callback(mod, message)
	end
end

local function bounded_report_text(value, maximum)
	if type(value) ~= "string" then
		return ""
	end

	value = string.gsub(value, "[%c]", " ")

	if #value > maximum then
		return string.sub(value, 1, maximum)
	end

	return value
end

local function sane_rotation_boundary(value, now)
	value = tonumber(value)
	now = tonumber(now) or server_time()

	if not value or value ~= value or not now or value <= now then
		return
	end

	if value > now + MAX_STORE_ROTATION_AHEAD_MS then
		return
	end

	return math.floor(value + 0.5)
end

local function fallback_rotation_boundary(now)
	now = tonumber(now)

	if not now then
		return
	end

	return (math.floor(now / STORE_ROTATION_HOUR_MS) + 1) * STORE_ROTATION_HOUR_MS
end

local function sanitize_pending_report_item(source)
	if type(source) ~= "table" then
		return
	end

	local character_id = bounded_report_text(source.character_id, MAX_PENDING_REPORT_TEXT_LENGTH)
	local character_name = bounded_report_text(source.character_name, MAX_PENDING_REPORT_TEXT_LENGTH)
	local class_name = bounded_report_text(source.class_name, MAX_PENDING_REPORT_TEXT_LENGTH)
	local label_id = bounded_report_text(source.label_id, MAX_PENDING_REPORT_TEXT_LENGTH)
	local currency

	if source.currency == "credits" or source.currency == "marks" then
		currency = source.currency
	end
	local primary_value = tonumber(source.primary_value)
	local item_level = tonumber(source.item_level)
	local price = tonumber(source.price)

	if label_id == "" or not currency or not primary_value or not item_level or not price then
		return
	end

	return {
		character_id = character_id,
		character_name = character_name,
		class_name = class_name,
		item_level = math.max(0, math.floor(item_level + 0.5)),
		label_id = label_id,
        weapon_name=source.weapon_name and bounded_report_text(source.weapon_name,96),
		primary_value = primary_value,
		price = math.max(0, math.floor(price + 0.5)),
		unit = bounded_report_text(source.unit, 16),
		currency = currency,
	}
end

local function sanitize_pending_report(source)
	if type(source) ~= "table" then
		return
	end

	local report_id = bounded_report_text(source.report_id, MAX_PENDING_REPORT_ID_LENGTH)

	if report_id == "" then
		return
	end

	local result = {
		account_key = bounded_report_text(source.account_key, MAX_PENDING_REPORT_TEXT_LENGTH),
		context = source.context == "operative_selection" and source.context or "morningstar",
		created_at_ms = tonumber(source.created_at_ms) or 0,
		insufficient = {},
		notification_dispatched = source.notification_dispatched == true,
		partial_failure = source.partial_failure == true,
		purchased = {},
		report_id = report_id,
		spent = {
			credits = 0,
			marks = 0,
		},
	}

	local item_count = 0

	for _, field in ipairs({"purchased", "insufficient"}) do
		local source_items = source[field]

		if type(source_items) == "table" then
			for index = 1, #source_items do
				if item_count >= MAX_PENDING_REPORT_ITEMS then
					break
				end

				local item = sanitize_pending_report_item(source_items[index])

				if item then
					result[field][#result[field] + 1] = item
					item_count = item_count + 1
				end
			end
		end
	end

	local source_spent = source.spent

	if type(source_spent) == "table" then
		for _, currency in ipairs({"credits", "marks"}) do
			result.spent[currency] = math.max(0, math.floor(tonumber(source_spent[currency]) or 0))
		end
	end

	if item_count == 0 then
		return
	end

	return result
end

local function sanitize_pending_reports(source, legacy_report)
	local result = {}
	local seen_ids = {}

	local function append(candidate)
		local report = sanitize_pending_report(candidate)

		if not report or seen_ids[report.report_id] then
			return
		end

		seen_ids[report.report_id] = true
		result[#result + 1] = report
	end

	if type(source) == "table" then
		for index = 1, #source do
			if #result >= MAX_PENDING_REPORTS then
				break
			end

			append(source[index])
		end
	end

	-- Schema 1/2 installations have one pending_report. Migrate it once and
	-- keep all newer reports in the ordered queue thereafter.
	if #result == 0 then
		append(legacy_report)
	end

	return result
end

local PERSISTED_MS_FIELDS = {"next_refresh_at_ms", "last_successful_scan_at_ms", "last_used_at_ms"}

local function ms_string(value)
	value = tonumber(value)

	return value and string.format("%.0f", value) or nil
end

local function shallow_copy(source)
	local copy = {}

	for key, value in pairs(source) do
		copy[key] = value
	end

	return copy
end

-- The engine's settings store does not round-trip millisecond timestamps
-- (~1.8e12, above 32 bits): user_settings.config keeps ~6 significant digits, so the saved
-- boundary differed from the written one and every purchase failed closed.
-- Persist them as exact decimal strings; every reader already tonumber()s them.
local function persistable_rotation_history(history)
	local accounts = {}

	for key, entry in pairs(type(history) == "table" and type(history.accounts) == "table" and history.accounts or {}) do
		if type(entry) == "table" then
			local copy = shallow_copy(entry)

			for index = 1, #PERSISTED_MS_FIELDS do
				local field = PERSISTED_MS_FIELDS[index]
				copy[field] = ms_string(entry[field])
			end

			local reports = {}

			for index, report in ipairs(type(entry.pending_reports) == "table" and entry.pending_reports or {}) do
				reports[index] = type(report) == "table" and shallow_copy(report) or report

				if type(report) == "table" then
					reports[index].created_at_ms = ms_string(report.created_at_ms)
				end
			end

			copy.pending_reports = reports
			accounts[key] = copy
		end
	end

	return {
		schema_version = history and history.schema_version or ROTATION_HISTORY_SCHEMA_VERSION,
		accounts = accounts,
	}
end

local function sanitize_rotation_history(source, now)
	local result = {
		schema_version = ROTATION_HISTORY_SCHEMA_VERSION,
		accounts = {},
	}

	if type(source) ~= "table" or type(source.accounts) ~= "table" then
		return result
	end

	local source_schema_version = math.floor(tonumber(source.schema_version) or 1)
	-- Schema 3 only adds the pending-report queue. Schema 2's confirmed
	-- storefront boundaries remain trustworthy during this additive migration.
	local boundaries_are_trusted = source_schema_version >= 2

	for key, entry in pairs(source.accounts) do
		if type(entry) == "table" then
			local account = {}
			local next_refresh_at_ms = tonumber(entry.next_refresh_at_ms)
			local last_successful_scan_at_ms = tonumber(entry.last_successful_scan_at_ms)
			local last_used_at_ms = tonumber(entry.last_used_at_ms)

			-- Schema 1 could persist the next fallback hour after evaluating an
			-- expired pre-refresh response. Preserve reports and account metadata,
			-- but force one safe scan under the confirmed-boundary rules instead of
			-- trusting a potentially poisoned consumption gate.
			if boundaries_are_trusted and next_refresh_at_ms and next_refresh_at_ms > 0 and (not now or next_refresh_at_ms <= now + MAX_STORE_ROTATION_AHEAD_MS) then
				account.next_refresh_at_ms = math.floor(next_refresh_at_ms + 0.5)
			end

			if boundaries_are_trusted and last_successful_scan_at_ms and last_successful_scan_at_ms > 0 then
				account.last_successful_scan_at_ms = math.floor(last_successful_scan_at_ms + 0.5)
			end

			if last_used_at_ms and last_used_at_ms > 0 then
				account.last_used_at_ms = math.floor(last_used_at_ms + 0.5)
			end

			if type(entry.last_context) == "string" and #entry.last_context <= 32 then
				account.last_context = entry.last_context
			end

			account.pending_reports = sanitize_pending_reports(entry.pending_reports, entry.pending_report)

			if account.next_refresh_at_ms or account.last_successful_scan_at_ms or account.last_used_at_ms or #account.pending_reports > 0 then
				result.accounts[tostring(key)] = account
			end
		end
	end

	return result
end

-- Only the new report-only setting is ever written. Do not decode, migrate,
-- or replace the old mixed transaction setting, including opaque typed data.
local function read_setting(mod, id)
    local ok, value = pcall(function()
        local dmf = get_mod("DMF")
        if dmf and type(dmf._get_setting_value) == "function" then
            return dmf._get_setting_value(mod:get_name(), id)
        end
        if id == ROTATION_HISTORY_SETTING_ID then return mod:get(id) end
    end)
    return ok, value
end

local function save(mod, state)
    if not state.rotation_history or state.account_key ~= account_key() or not state.rotation_persist then
        return false
    end
    local ok, result = pcall(function()
        mod:set(ROTATION_HISTORY_SETTING_ID, persistable_rotation_history(state.rotation_history), false)
        local dmf = get_mod("DMF")
        if dmf and type(dmf.save_unsaved_settings_to_file) == "function" then
            return dmf.save_unsaved_settings_to_file(mod:get_name(), ROTATION_HISTORY_SETTING_ID) ~= false
        end
        return true -- Normal DMF save lifecycle; never an operation prerequisite.
    end)
    if not ok or result ~= true then
        if not state.rotation_save_failed then
            log_info(mod, "Rotation/report metadata could not be saved; native operations are unaffected.")
        end
        state.rotation_save_failed = true
        return false
    end
    state.rotation_save_failed = nil
    return true
end
CurioLedger.save = save

local function ensure_rotation_history(mod, state)
	local account_key = account_key()
	if not account_key or account_key == "default" then return nil end

	if state.account_key == account_key and state.rotation_history then
		local entry = state.rotation_history.accounts[account_key]

		if not entry then
			entry = {
				pending_reports = {},
			}
			state.rotation_history.accounts[account_key] = entry
		end

		entry.pending_reports = entry.pending_reports or {}

		state.next_rotation_at_ms = entry.next_refresh_at_ms

		return entry
	end

	if state.account_key and state.account_key ~= account_key then
		state.token = state.token + 1
		state.entry_consumed = false
		state.completed = false
		state.elapsed = 0
		state.scan_attempts = 0
		state.scheduled = enabled(mod)
		state.started = false
		state.rotation_boundary_ms = nil
		state.ledger_rotation_boundary_ms = nil
		if dependencies.on_account_changed then
			dependencies.on_account_changed(mod, state)
		end
	end

    state.account_key = account_key
    state.rotation_save_failed = nil
    local ok, raw = read_setting(mod, ROTATION_HISTORY_SETTING_ID)
    local readable = ok and (raw == nil or type(raw) == "table" and type(raw.accounts) == "table")
    state.rotation_persist = readable == true
    local sanitized, history = pcall(sanitize_rotation_history, readable and raw or nil, server_time())
    if not sanitized then
        state.rotation_persist = false
        history = {schema_version=ROTATION_HISTORY_SCHEMA_VERSION, accounts={}}
    end
    if readable and raw == nil then
        local old_ok, old = read_setting(mod, LEGACY_ROTATION_SETTING_ID)
        local prior = old_ok and type(old) == "table" and type(old.accounts) == "table" and old.accounts[account_key]
        if type(prior) == "table" then
            -- Preserve the normal account metadata; ignore every custom transaction field.
            local valid, plain = pcall(sanitize_rotation_history, {schema_version=old.schema_version, accounts={[account_key]=prior}}, server_time())
            if valid then history.accounts[account_key] = plain.accounts[account_key] end
        end
    end
    state.rotation_history = history
    local entry = history.accounts[account_key] or {pending_reports={}}
    history.accounts[account_key] = entry
    state.next_rotation_at_ms = entry.next_refresh_at_ms
    return entry
end

local function persist_rotation_boundary(mod, state, boundary_ms, context)
	local entry = ensure_rotation_history(mod, state)
	local now = server_time() or 0

	if not entry or not boundary_ms or boundary_ms <= now then
		return false
	end

	entry.next_refresh_at_ms = math.floor(boundary_ms + 0.5)
	entry.last_successful_scan_at_ms = math.floor(now + 0.5)
	entry.last_used_at_ms = math.floor(now + 0.5)
	entry.last_context = context
	state.next_rotation_at_ms = entry.next_refresh_at_ms

    save(mod, state)
    return true
end

local function commit_rotation_boundary(mod, state, boundary_ms, context)
	local now = server_time()
	boundary_ms = sane_rotation_boundary(boundary_ms, now)

	if not boundary_ms then
		return false
	end

	-- Rotation metadata is advisory to the scanner, not a purchase receipt.
	state.rotation_boundary_ms = boundary_ms
	state.next_rotation_at_ms = boundary_ms
	state.ledger_rotation_boundary_ms = boundary_ms

	if mod:get("automatic_curio_once_per_store_rotation") ~= false then
		persist_rotation_boundary(mod, state, boundary_ms, context)
		state.next_rotation_at_ms = boundary_ms
	end

	return true
end

local function rotation_gate_status(mod, state)
	if mod:get("automatic_curio_once_per_store_rotation") == false then
		return true
	end

	local now = server_time()

	if not now then
		return
	end

	local entry = ensure_rotation_history(mod, state)
	local next_refresh_at_ms = tonumber(entry and entry.next_refresh_at_ms or state.next_rotation_at_ms)

	if not next_refresh_at_ms then
		return true
	end

	return now >= next_refresh_at_ms + STORE_ROTATION_GRACE_MS
end
CurioLedger.sane_rotation_boundary = sane_rotation_boundary
CurioLedger.fallback_rotation_boundary = fallback_rotation_boundary
CurioLedger.sanitize_pending_report_item = sanitize_pending_report_item
CurioLedger.sanitize_pending_report = sanitize_pending_report
CurioLedger.sanitize_pending_reports = sanitize_pending_reports
CurioLedger.sanitize_rotation_history = sanitize_rotation_history
CurioLedger.persistable_rotation_history = persistable_rotation_history
CurioLedger.ensure_rotation_history = ensure_rotation_history
CurioLedger.commit_rotation_boundary = commit_rotation_boundary
CurioLedger.rotation_gate_status = rotation_gate_status

CurioLedger._test = {
	fallback_rotation_boundary = fallback_rotation_boundary,
	sanitize_pending_reports = sanitize_pending_reports,
	sanitize_rotation_history = sanitize_rotation_history,
	sane_rotation_boundary = sane_rotation_boundary,
}

return CurioLedger
