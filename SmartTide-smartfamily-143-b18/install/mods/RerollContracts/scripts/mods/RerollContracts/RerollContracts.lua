-- File: RerollContracts/scripts/mods/RerollContracts/RerollContracts.lua
-- HOTFIX129: verified numeric/string wallet transactions; all-character FREE-ONLY menu contracts.
local mod = get_mod("RerollContracts"); if not mod then return end

if mod._reroll_contracts_loaded then return end
mod._reroll_contracts_loaded = true
mod._main_menu_reroll_started = false
mod._main_menu_reroll_menu_active = false
mod._main_menu_reroll_generation = (mod._main_menu_reroll_generation or 0) + 1

local MENU_MIGRATION = "_hotfix124_free_rerolls_in_menu_once"
if mod:get(MENU_MIGRATION) ~= true then
    mod:set("reroll_on_main_menu", true, false)
    mod:set("max_credit_spend_per_reroll", 0, false)
    mod:set("max_total_credit_spend_auto", 0, false)
    mod:set(MENU_MIGRATION, true, false)
end

local function trace(event, detail)
    if type(mod.info) == 'function' then
        pcall(mod.info, mod, "%s", "FREECONTRACT129 event=" .. tostring(event) .. " " .. tostring(detail or ""))
    end
end

local Promise = require("scripts/foundation/utilities/promise")

local SKIP_MODE_OFF = "off"
local SKIP_MODE_SKIP = "skip"

local COMPLEXITY_VALUES = {
    tutorial = 0,
    easy = 1,
    medium = 2,
    hard = 3,
}

local COLLECT_PICKUPS_TASK_TYPE = "CollectPickup"
local COLLECT_PICKUPS_TASK_TYPE_PARSED = "collect_pickups"
local MISSION_NO_DEATH_TASK_TYPE = "CompleteMissionsNoDeath"
local MISSION_NO_DEATH_TASK_TYPE_PARSED = "mission_no_death"
local COMPLETE_MISSIONS_TASK_TYPE = "CompleteMissions"
local COMPLETE_MISSIONS_TASK_TYPE_PARSED = "complete_missions"

local function _read_settings()
    mod._settings = mod._settings or {}
    local s = mod._settings
    s.skip_contracts_mode = mod:get("skip_contracts_mode")
    s.reroll_on_main_menu = mod:get("reroll_on_main_menu")
    s.collect_pickups_reroll_mode = mod:get("collect_pickups_reroll_mode")
    s.mission_no_death_reroll_mode = mod:get("mission_no_death_reroll_mode")
    s.complete_missions_reroll_mode = mod:get("complete_missions_reroll_mode")
    s.max_credit_spend_per_reroll = mod:get("max_credit_spend_per_reroll")
    s.max_total_credit_spend_auto = mod:get("max_total_credit_spend_auto")
    s.notify_on_reroll = mod:get("notify_on_reroll")
end

_read_settings()

mod.on_setting_changed = function(setting_id)
    _read_settings()
    -- Invalidate any in-flight read, but do not start another pass in the
    -- current menu while a free POST may still be awaiting confirmation.
    mod._main_menu_reroll_generation = mod._main_menu_reroll_generation + 1
end

local function _numeric_setting(name, fallback)
    local value = mod._settings and mod._settings[name]
    if type(value) ~= "number" then
        return fallback or 0
    end
    return math.max(value, 0)
end

local function _max_credit_spend_per_reroll()
    return _numeric_setting("max_credit_spend_per_reroll", 0)
end

local function _max_total_credit_spend_auto()
    return _numeric_setting("max_total_credit_spend_auto", 0)
end

local function _skip_contracts_mode()
    local mode = mod._settings and mod._settings.skip_contracts_mode
    return type(mode) == "string" and mode or SKIP_MODE_OFF
end

local function _skip_enabled()
    return _skip_contracts_mode() == SKIP_MODE_SKIP
end

local function _main_menu_reroll_enabled()
    return mod._settings and mod._settings.reroll_on_main_menu == true
end

local function _has_enabled_reroll_mode()
    local s = mod._settings
    if not s then return false end
    return (type(s.collect_pickups_reroll_mode) == "string" and s.collect_pickups_reroll_mode ~= SKIP_MODE_OFF)
        or (type(s.mission_no_death_reroll_mode) == "string" and s.mission_no_death_reroll_mode ~= SKIP_MODE_OFF)
        or (type(s.complete_missions_reroll_mode) == "string" and s.complete_missions_reroll_mode ~= SKIP_MODE_OFF)
end

local function _show_contract_replaced_notification(text)
    local event_manager = Managers and Managers.event
    if event_manager and type(event_manager.trigger) == "function" then
        event_manager:trigger("event_add_notification_message", "default", text)
    end
end

local function _meets_threshold(task, threshold)
    if type(threshold) ~= "string" or threshold == "off" then
        return false
    end
    local criteria = task and task.criteria
    if type(criteria) ~= "table" then
        return false
    end
    local task_val = COMPLEXITY_VALUES[criteria.complexity] or 0
    local threshold_val = COMPLEXITY_VALUES[threshold] or 99
    return task_val >= threshold_val
end

local function _find_reroll_target_by_type(tasks, accepted_types, threshold, notification_key, notify)
    if type(tasks) ~= "table" then return nil, nil end
    for i = 1, #tasks do
        local task = tasks[i]
        if type(task) == "table" and not task.fulfilled and type(task.criteria) == "table" then
            local task_type = task.criteria.taskType or task.criteria.task_type
            if accepted_types[task_type] and _meets_threshold(task, threshold) then
                return task.id, {
                    notify = notify,
                    notification_text = mod:localize(notification_key),
                }
            end
        end
    end
    return nil, nil
end

local function _get_reroll_target(tasks)
    if type(tasks) ~= "table" then return nil, nil end
    local s = mod._settings or {}
    local notify = s.notify_on_reroll == true

    -- Modpack priority is deterministic and does not depend on backend order:
    -- 1. Grimoires / Scriptures
    -- 2. missions without player deaths
    -- 3. complete missions (disabled by default; normally progresses naturally)
    local task_id, target = _find_reroll_target_by_type(tasks, {
        [COLLECT_PICKUPS_TASK_TYPE] = true,
        [COLLECT_PICKUPS_TASK_TYPE_PARSED] = true,
    }, s.collect_pickups_reroll_mode, "notification_collect_pickups", notify)
    if task_id then return task_id, target end

    task_id, target = _find_reroll_target_by_type(tasks, {
        [MISSION_NO_DEATH_TASK_TYPE] = true,
        [MISSION_NO_DEATH_TASK_TYPE_PARSED] = true,
    }, s.mission_no_death_reroll_mode, "notification_mission_no_death", notify)
    if task_id then return task_id, target end

    return _find_reroll_target_by_type(tasks, {
        [COMPLETE_MISSIONS_TASK_TYPE] = true,
        [COMPLETE_MISSIONS_TASK_TYPE_PARSED] = true,
    }, s.complete_missions_reroll_mode, "notification_complete_missions", notify)
end

local function _cost_allowed(cost, committed, reserved)
    -- HOTFIX124: permanent FREE-ONLY mode. A saved nonzero legacy slider must
    -- never authorize any paid reroll, including at Melk's NPC.
    return type(cost) == "number" and cost == 0
        and (tonumber(committed) or 0) == 0
        and (tonumber(reserved) or 0) == 0
end

-- ---------------------------------------------------------------------------
-- Upstream v4: all-character reroll pass from character select/main menu.
-- Our total-spend budget is shared across the complete pass, not reset per char.
-- ---------------------------------------------------------------------------
-- HOTFIX129: Darktide's native StoreService treats lastTransactionId as a
-- numeric counter (it increments it with +1). HOTFIX124 incorrectly accepted
-- strings only, making perfectly healthy numeric wallets "unverified".
-- Retain the original number or string when forwarding to the game's API.
local function _transaction_id_valid(transaction_id)
    local kind = type(transaction_id)
    if kind == "number" then
        return transaction_id == transaction_id and transaction_id >= 0
            and transaction_id < math.huge and math.floor(transaction_id) == transaction_id, "number"
    end
    if kind == "string" then
        return transaction_id:match("%S") ~= nil, "string"
    end
    return false, kind == "nil" and "missing" or "wrong_type"
end

local function _wallet_valid(wallet, wallet_type)
    if type(wallet) ~= "table" then return false, "wallet_missing" end
    local balance = wallet.balance
    if type(balance) ~= "table" or balance.type ~= wallet_type then
        return false, "currency_mismatch"
    end
    local amount = balance.amount
    if type(amount) ~= "number" or amount ~= amount or amount < 0 or amount == math.huge then
        return false, "balance_invalid"
    end
    local transaction_ok, transaction_format = _transaction_id_valid(wallet.lastTransactionId)
    if not transaction_ok then
        return false, "transaction_id_" .. transaction_format
    end
    return true, transaction_format
end

local function _find_wallet(wallets, wallet_type)
    if type(wallets) ~= "table" then return nil end
    for i = 1, #wallets do
        local wallet = wallets[i]
        if type(wallet) == "table" and type(wallet.balance) == "table"
            and wallet.balance.type == wallet_type then
            return wallet
        end
    end
    return nil
end

local function _fetch_wallet_for_character(character_id, wallet_type)
    local backend_manager = Managers and Managers.backend
    local interfaces = backend_manager and backend_manager.interfaces
    local wallet_interface = interfaces and interfaces.wallet
    if not wallet_interface
        or type(wallet_interface.character_wallets) ~= "function"
        or type(wallet_interface.account_wallets) ~= "function" then
        return nil
    end

    -- A rejected request for one wallet source must not hide a verified
    -- currency from the other. Use envelopes to preserve Promise.all order.
    local character_promise = wallet_interface:character_wallets(character_id):next(function(wallets)
        return { ok = true, wallets = wallets }
    end):catch(function()
        return { ok = false }
    end)
    local account_promise = wallet_interface:account_wallets():next(function(wallets)
        return { ok = true, wallets = wallets }
    end):catch(function()
        return { ok = false }
    end)

    return Promise.all(character_promise, account_promise):next(function(result)
        if type(result) ~= "table" then
            return { reason = "wallet_response_invalid" }
        end
        local character_result = result[1]
        local account_result = result[2]
        if type(character_result) ~= "table" or type(account_result) ~= "table" then
            return { reason = "wallet_response_invalid" }
        end
        -- EXACT native StoreService:combined_wallets() precedence:
        -- account currency first, character currency only if not in account.
        local account_wallet = account_result.ok and _find_wallet(account_result.wallets, wallet_type)
        local character_wallet = character_result.ok and _find_wallet(character_result.wallets, wallet_type)
        local wallet = account_wallet or character_wallet
        local source = account_wallet and "account" or "character"
        if not wallet then
            if not account_result.ok or not character_result.ok then
                return { reason = "wallet_read_failed" }
            end
            return { reason = "currency_wallet_missing" }
        end
        local verified, result_code = _wallet_valid(wallet, wallet_type)
        if not verified then
            return { reason = result_code, source = source }
        end
        return { wallet = wallet, source = source, transaction_format = result_code }
    end)
end

local _session_valid
local MAX_WALLET_READS = 2
local function _fetch_verified_wallet(character_id, wallet_type, generation, attempts)
    attempts = attempts or 1
    if not _session_valid(generation) then
        return Promise.resolved({ reason = "context_changed" })
    end
    local request = _fetch_wallet_for_character(character_id, wallet_type)
    if not request or type(request.next) ~= "function" then
        return Promise.resolved({ reason = "wallet_api_unavailable" })
    end
    return request:next(function(result)
        if result and result.wallet then return result end
        if not _session_valid(generation) then return { reason = "context_changed" } end
        local reason = result and result.reason or "wallet_response_invalid"
        if attempts < MAX_WALLET_READS then
            trace("WALLET_RETRY", "character=" .. tostring(character_id)
                .. " reason=" .. tostring(reason) .. " attempt=" .. tostring(attempts))
            return _fetch_verified_wallet(character_id, wallet_type, generation, attempts + 1)
        end
        return { reason = reason, source = result and result.source, attempts = attempts }
    end)
end

-- Shared session guard prevents a delayed backend response from continuing to
-- another character after the player exits the menu or disables the feature.
_session_valid = function(generation)
    return generation == mod._main_menu_reroll_generation and _main_menu_reroll_enabled()
end

local MAX_FREE_REROLLS_PER_CHARACTER = 6
local function _reroll_character_contracts(character_id, contract_data, budget, generation, seen, attempts)
    if not _session_valid(generation) then return Promise.resolved() end
    if type(contract_data) ~= "table" or type(contract_data.tasks) ~= "table" then
        trace("SKIP", "character=" .. tostring(character_id) .. " reason=contracts_unavailable")
        return Promise.resolved()
    end
    local reroll_cost = contract_data.rerollCost
    if type(reroll_cost) ~= "table" or type(reroll_cost.amount) ~= "number"
        or type(reroll_cost.type) ~= "string" or reroll_cost.type == "" then
        trace("SKIP", "character=" .. tostring(character_id) .. " reason=cost_unverified")
        return Promise.resolved()
    end
    if not _cost_allowed(reroll_cost.amount, budget.spent, 0) then
        trace("SKIP", "character=" .. tostring(character_id) .. " reason=reroll_not_free cost=" .. tostring(reroll_cost.amount))
        return Promise.resolved()
    end
    attempts = attempts or 0
    seen = seen or {}
    if attempts >= MAX_FREE_REROLLS_PER_CHARACTER then
        trace("STOP", "character=" .. tostring(character_id) .. " reason=attempt_limit")
        return Promise.resolved()
    end
    local target_task_id, target_settings = _get_reroll_target(contract_data.tasks)
    if not target_task_id then
        trace("READY", "character=" .. tostring(character_id) .. " reason=no_unwanted_contracts")
        return Promise.resolved()
    end
    local key = tostring(target_task_id)
    if seen[key] then
        trace("STOP", "character=" .. tostring(character_id) .. " reason=repeat_task_id")
        return Promise.resolved()
    end
    return _fetch_verified_wallet(character_id, reroll_cost.type, generation):next(function(wallet_result)
        if not _session_valid(generation) then return nil end
        local wallet = wallet_result and wallet_result.wallet
        if not wallet then
            trace("SKIP", "character=" .. tostring(character_id)
                .. " reason=" .. tostring(wallet_result and wallet_result.reason or "wallet_response_invalid")
                .. " source=" .. tostring(wallet_result and wallet_result.source or "none")
                .. " attempts=" .. tostring(wallet_result and wallet_result.attempts or MAX_WALLET_READS))
            return nil
        end
        -- Do not expose actual transaction ID or wallet balance in logs.
        trace("WALLET_OK", "character=" .. tostring(character_id)
            .. " source=" .. tostring(wallet_result.source)
            .. " transaction_format=" .. tostring(wallet_result.transaction_format))
        local backend = Managers and Managers.backend
        local interfaces = backend and backend.interfaces
        local contracts = interfaces and interfaces.contracts
        if not contracts or type(contracts.reroll_task) ~= "function"
            or type(contracts.get_current_contract) ~= "function" then
            trace("SKIP", "character=" .. tostring(character_id) .. " reason=backend_unavailable")
            return nil
        end
        -- Backend reroll_task only accepts a transaction ID, not an expected
        -- price. Re-read cost and target immediately before DELETE to reduce
        -- the race where another action spends the free reroll in between.
        return contracts:get_current_contract(character_id, nil, false):next(function(latest)
            if not _session_valid(generation) then return nil end
            local current_cost = type(latest) == "table" and latest.rerollCost or nil
            if type(current_cost) ~= "table" or current_cost.type ~= reroll_cost.type
                or not _cost_allowed(current_cost.amount, budget.spent, 0) then
                trace("SKIP", "character=" .. tostring(character_id) .. " reason=free_cost_changed")
                return nil
            end
            local current_task_id = _get_reroll_target(latest.tasks)
            if current_task_id ~= target_task_id then
                trace("SKIP", "character=" .. tostring(character_id) .. " reason=reroll_target_changed")
                return nil
            end
            seen[key] = true
            trace("DISPATCH", "character=" .. tostring(character_id) .. " task=" .. key .. " cost=0 checked=twice")
            return contracts:reroll_task(character_id, target_task_id, wallet.lastTransactionId):next(function(refreshed)
                if type(refreshed) ~= "table" or type(refreshed.tasks) ~= "table" then
                    trace("UNCONFIRMED", "character=" .. tostring(character_id) .. " reason=no_refreshed_contract")
                    return nil
                end
                trace("ACK", "character=" .. tostring(character_id) .. " task=" .. key .. " cost=0")
                if target_settings and target_settings.notify and type(target_settings.notification_text) == "string" then
                    _show_contract_replaced_notification(target_settings.notification_text)
                end
                return _reroll_character_contracts(character_id, refreshed, budget, generation, seen, attempts + 1)
            end)
        end)
    end):catch(function(err)
        trace("ERROR", "character=" .. tostring(character_id) .. " operation=free_reroll")
        return nil
    end)
end

local function _reroll_main_menu_characters(character_ids, index, budget, generation)
    if not _session_valid(generation) or index > #character_ids then
        return Promise.resolved()
    end
    local character_id = character_ids[index]
    local backend = Managers and Managers.backend
    local interfaces = backend and backend.interfaces
    local contracts = interfaces and interfaces.contracts
    if not character_id or not contracts or type(contracts.get_current_contract) ~= "function" then
        return _reroll_main_menu_characters(character_ids, index + 1, budget, generation)
    end
    -- Native backend API supports an arbitrary character ID from the roster;
    -- no character switch or NPC view is required.
    return contracts:get_current_contract(character_id, nil, true):next(function(contract_data)
        return _reroll_character_contracts(character_id, contract_data, budget, generation)
    end):catch(function()
        trace("ERROR", "character=" .. tostring(character_id) .. " operation=read_contract")
        return nil
    end):next(function()
        return _reroll_main_menu_characters(character_ids, index + 1, budget, generation)
    end)
end

local function _refresh_wallet_state(main_menu_view)
    local data_service = Managers and Managers.data_service
    local store_service = data_service and data_service.store
    if store_service and type(store_service.invalidate_wallets_cache) == "function" then
        store_service:invalidate_wallets_cache()
    end
    local wallet_element = main_menu_view and not main_menu_view._destroyed and main_menu_view._wallet_element
    if wallet_element and type(wallet_element.update_wallets) == "function" then
        wallet_element:update_wallets()
    end
end

local function _try_start_main_menu_rerolls(main_menu_view, profiles)
    if mod._main_menu_reroll_started
        or not mod._main_menu_reroll_menu_active
        or not _main_menu_reroll_enabled()
        or not _has_enabled_reroll_mode()
        or type(profiles) ~= "table" or #profiles == 0 then
        return
    end
    local backend = Managers and Managers.backend
    local contracts = backend and backend.interfaces and backend.interfaces.contracts
    if not contracts or type(contracts.get_current_contract) ~= "function"
        or type(contracts.reroll_task) ~= "function" then return end

    local character_ids = {}
    local n = 0
    for i = 1, #profiles do
        local character_id = profiles[i] and profiles[i].character_id
        if character_id then
            n = n + 1
            character_ids[n] = character_id
        end
    end
    if n == 0 then return end

    mod._main_menu_reroll_started = true
    local budget = { spent = 0 }
    local generation = mod._main_menu_reroll_generation
    trace("START", "context=main_menu characters=" .. tostring(n) .. " cost_policy=free_only")
    _reroll_main_menu_characters(character_ids, 1, budget, generation):next(function()
        trace("FINISH", "context=main_menu characters=" .. tostring(n))
        _refresh_wallet_state(main_menu_view)
    end):catch(function()
        trace("ERROR", "context=main_menu operation=all_character_pass")
        _refresh_wallet_state(main_menu_view)
    end)
end

-- ---------------------------------------------------------------------------
-- Existing Melk-screen workflow with our deterministic priorities and budgets.
-- ---------------------------------------------------------------------------
local function _get_button_options_definitions(self)
    if not self then return nil end
    local definitions = self._base_definitions
    if not definitions and type(self.base_definitions) == "function" then
        definitions = self:base_definitions()
    end
    local result = definitions and definitions.button_options_definitions
    if type(result) == "function" then result = result() end
    return type(result) == "table" and result or nil
end

local function _get_contracts_option(self)
    local definitions = _get_button_options_definitions(self)
    return definitions and definitions[1] or nil
end

local function _try_skip_contracts(self)
    if not self or self._reroll_contracts_skip_done then return false end
    if not _skip_enabled() then
        self._reroll_contracts_skip_pending = false
        return false
    end
    if type(self.on_option_button_pressed) ~= "function" then return false end
    if self._active_view or self._next_view or self._presenting_options ~= true then return false end
    local option = _get_contracts_option(self)
    if not option then return false end
    self._reroll_contracts_skip_pending = false
    self._reroll_contracts_skip_done = true
    self:on_option_button_pressed(1, option)
    return true
end

local function _ensure_budget_state(self)
    if type(self._reroll_contracts_total_spent) ~= "number" then self._reroll_contracts_total_spent = 0 end
    if type(self._reroll_contracts_reserved_spend) ~= "number" then self._reroll_contracts_reserved_spend = 0 end
end

local function _budget_allows(self, amount)
    _ensure_budget_state(self)
    return _cost_allowed(amount, self._reroll_contracts_total_spent, self._reroll_contracts_reserved_spend)
end

local function _clear_pending_reroll(self)
    self._reroll_contracts_reroll_in_progress = false
    self._reroll_contracts_pending_task_id = nil
    self._reroll_contracts_pending_cost = nil
    self._reroll_contracts_reserved_spend = 0
end

mod:hook_safe("MainMenuView", "on_enter", function(self)
    -- Register after the native on_enter has finished. If it published the
    -- profiles synchronously, our update hook sees _character_profiles later.
    mod._main_menu_reroll_menu_active = true
    mod._main_menu_reroll_generation = mod._main_menu_reroll_generation + 1
    mod._main_menu_reroll_started = false
    trace("MENU_ENTER", "menu_ready_check=enabled")
end)

mod:hook_safe("MainMenuView", "_event_profiles_changed", function(self, profiles)
    _try_start_main_menu_rerolls(self, profiles)
end)

mod:hook_safe("MainMenuView", "update", function(self)
    -- Event may fire before hooks are enabled or be missed on a hot reload.
    if not mod._main_menu_reroll_started and type(self._character_profiles) == "table" then
        _try_start_main_menu_rerolls(self, self._character_profiles)
    end
end)

mod:hook_safe("MainMenuView", "on_exit", function(self)
    mod._main_menu_reroll_menu_active = false
    mod._main_menu_reroll_generation = mod._main_menu_reroll_generation + 1
    mod._main_menu_reroll_started = false
end)

mod:hook_safe("ContractsBackgroundView", "on_enter", function(self)
    self._reroll_contracts_skip_pending = _skip_enabled()
    self._reroll_contracts_skip_done = false
    _try_skip_contracts(self)
end)

mod:hook_safe("ContractsBackgroundView", "update", function(self)
    if self._reroll_contracts_skip_pending and not self._reroll_contracts_skip_done then
        _try_skip_contracts(self)
    end
end)

mod:hook_safe("ContractsBackgroundView", "on_exit", function(self)
    self._reroll_contracts_skip_pending = false
    self._reroll_contracts_skip_done = false
end)

mod:hook_safe("ContractsView", "on_enter", function(self)
    self._reroll_contracts_total_spent = 0
    self._reroll_contracts_reserved_spend = 0
    self._reroll_contracts_pending_task_id = nil
    self._reroll_contracts_pending_cost = nil
    self._reroll_contracts_reroll_in_progress = false
end)

mod:hook_safe("ContractsView", "_replace_contract", function(self, task_id)
    if not self then return end

    if self._reroll_contracts_pending_task_id == task_id then
        _ensure_budget_state(self)
        local cost = self._reroll_contracts_pending_cost
        if type(cost) == "number" and cost > 0 then
            self._reroll_contracts_total_spent = self._reroll_contracts_total_spent + cost
        end
        self._reroll_contracts_reserved_spend = 0
        self._reroll_contracts_pending_task_id = nil
        self._reroll_contracts_pending_cost = nil
        self._reroll_contracts_reroll_in_progress = false
    end

    if self._reroll_contracts_notify_replaced_task_id == task_id then
        local text = self._reroll_contracts_notify_replaced_text
        self._reroll_contracts_notify_replaced_task_id = nil
        self._reroll_contracts_notify_replaced_text = nil
        if type(text) == "string" then _show_contract_replaced_notification(text) end
    end
end)

mod:hook_safe("ContractsView", "on_exit", function(self)
    self._reroll_contracts_reroll_in_progress = false
    self._reroll_contracts_notify_replaced_task_id = nil
    self._reroll_contracts_notify_replaced_text = nil
    self._reroll_contracts_pending_task_id = nil
    self._reroll_contracts_pending_cost = nil
    self._reroll_contracts_reserved_spend = nil
    self._reroll_contracts_total_spent = nil
end)

mod:hook_safe("ContractsView", "_set_contract_info", function(self, contract_data)
    if not self or not contract_data or type(contract_data.tasks) ~= "table" then return end
    local reroll_cost = contract_data.rerollCost
    if not reroll_cost or type(reroll_cost.amount) ~= "number" then return end
    if self._reroll_contracts_reroll_in_progress or self._reroll_contracts_pending_task_id ~= nil then return end
    if not _budget_allows(self, reroll_cost.amount) then return end

    local target_task_id, target_settings = _get_reroll_target(contract_data.tasks)
    if not target_task_id or not target_settings then return end

    self._reroll_contracts_reroll_in_progress = true
    local promise = type(self._fetch_wallet) == "function" and self:_fetch_wallet(reroll_cost.type)
    if not promise or type(promise.next) ~= "function" then
        _clear_pending_reroll(self)
        return
    end

    promise:next(function(wallet)
        if self._destroyed then
            _clear_pending_reroll(self)
            return
        end
        local balance = wallet and wallet.balance
        if not balance or type(balance.amount) ~= "number" or balance.amount < reroll_cost.amount then
            _clear_pending_reroll(self)
            return
        end
        if not _budget_allows(self, reroll_cost.amount) or type(self.cb_reroll_task_confirmed) ~= "function" then
            _clear_pending_reroll(self)
            return
        end

        self._reroll_contracts_pending_task_id = target_task_id
        self._reroll_contracts_pending_cost = reroll_cost.amount
        self._reroll_contracts_reserved_spend = math.max(reroll_cost.amount, 0)

        if target_settings.notify then
            self._reroll_contracts_notify_replaced_task_id = target_task_id
            self._reroll_contracts_notify_replaced_text = target_settings.notification_text
        else
            self._reroll_contracts_notify_replaced_task_id = nil
            self._reroll_contracts_notify_replaced_text = nil
        end

        -- Keep the latch armed until _replace_contract confirms success.
        trace("DISPATCH", "context=melk task=" .. tostring(target_task_id) .. " cost=0")
        self:cb_reroll_task_confirmed(target_task_id, wallet, reroll_cost)
    end):catch(function()
        self._reroll_contracts_notify_replaced_task_id = nil
        self._reroll_contracts_notify_replaced_text = nil
        _clear_pending_reroll(self)
    end)
end)

-- Offline policy introspection; does not expose a way to spend currency.
mod._hotfix124_test = {
    cost_allowed = _cost_allowed,
    get_target = _get_reroll_target,
    try_start_main_menu = _try_start_main_menu_rerolls,
    has_enabled_reroll_mode = _has_enabled_reroll_mode,
    transaction_id_valid = _transaction_id_valid,
    wallet_valid = _wallet_valid,
    fetch_verified_wallet = _fetch_verified_wallet,
}
