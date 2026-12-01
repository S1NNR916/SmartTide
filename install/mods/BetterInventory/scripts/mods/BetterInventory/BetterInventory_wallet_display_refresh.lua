-- HOTFIX109: Presentation-only refresh of the operative-selection wallet.
-- Observes native wallet invalidation and successful native purchase promises.
-- Never changes purchase/crafting/Curio/GodRoll/preset decisions or requests.
-- A burst of native mutations causes ONE refresh after the account is idle.
local WalletDisplayRefresh = {}

local QUIET_SECONDS = 1.75
local RETRY_SECONDS = 4
local MAX_ATTEMPTS = 3

local active_view
local dirty = false
local quiet_remaining = 0
local request_inflight = false
local suppress_own_invalidation = false
local attempts = 0
local installed = false
local owner_mod
local busy_checks

local function current_store()
    local managers = rawget(_G, "Managers")
    local data_service = managers and managers.data_service
    return data_service and data_service.store or nil
end

local function view_is_current(view)
    return view ~= nil and active_view == view and view._destroyed ~= true
end

local function note_change()
    if not view_is_current(active_view) then
        return
    end
    dirty = true
    quiet_remaining = QUIET_SECONDS
    attempts = 0
end

local function busy_now()
    for i = 1, #busy_checks do
        local obj, method = busy_checks[i][1], busy_checks[i][2]
        if obj and type(obj[method]) == "function" then
            local ok, busy = pcall(obj[method])
            -- A failing busy-state check must not permit a read during a write.
            if not ok or busy == true then
                return true
            end
        end
    end
    return false
end

local function request_refresh(view)
    local wallet = view and view._wallet_element
    local store = current_store()
    if not store or not wallet or wallet._destroyed == true
        or type(store.invalidate_wallets_cache) ~= "function"
        or type(wallet.update_wallets) ~= "function"
        or type(wallet._widgets_by_currency) ~= "table"
        or wallet._wallet_promise ~= nil then
        return false
    end

    -- Refresh only after a quiet period AND when the existing account workers
    -- have settled. Invalidation is local cache bookkeeping; the only network
    -- operation below is the game's native wallet GET.
    attempts = attempts + 1
    suppress_own_invalidation = true
    local invalidate_ok = pcall(store.invalidate_wallets_cache, store)
    suppress_own_invalidation = false
    local ok, promise
    if invalidate_ok then
        ok, promise = pcall(wallet.update_wallets, wallet)
    end
    if not invalidate_ok or not ok or type(promise) ~= "table"
        or type(promise.next) ~= "function" then
        if attempts >= MAX_ATTEMPTS then
            dirty = false
            if owner_mod and type(owner_mod.warning) == "function" then
                pcall(owner_mod.warning, owner_mod, "[Wallet109] Wallet display refresh could not start after %d attempts; native UI remains unchanged.", attempts)
            end
        end
        return false
    end

    dirty = false
    request_inflight = true
    local observed_view = view
    local observed_promise = promise
    local observer_ok = pcall(promise.next, promise, function()
        if active_view == observed_view then
            request_inflight = false
            if owner_mod and type(owner_mod.info) == "function" then
                pcall(owner_mod.info, owner_mod, "[Wallet109] Native wallet UI update completed after transaction batch.")
            end
        end
    end, function()
        if active_view == observed_view then
            request_inflight = false
            if not dirty and attempts < MAX_ATTEMPTS then
                dirty = true
                quiet_remaining = RETRY_SECONDS
            elseif not dirty and owner_mod and type(owner_mod.warning) == "function" then
                pcall(owner_mod.warning, owner_mod, "[Wallet109] Wallet display refresh failed after %d attempts; native UI remains unchanged.", attempts)
            end
        end
    end)
    if not observer_ok then
        request_inflight = false
        if attempts < MAX_ATTEMPTS then
            dirty = true
            quiet_remaining = RETRY_SECONDS
        end
        return false
    end
    return true
end

local function update_view(view, dt)
    if not view_is_current(view) then
        return
    end
    if not dirty or request_inflight then
        return
    end
    quiet_remaining = math.max(0, quiet_remaining - math.max(0, tonumber(dt) or 0))
    if quiet_remaining > 0 or busy_now() then
        return
    end
    -- Do not overlap the native initial-load/RerollContracts wallet promise.
    local wallet = view._wallet_element
    if not wallet or wallet._wallet_promise ~= nil then
        return
    end
    if not request_refresh(view) then
        -- The panel/service can be momentarily unavailable on menu entry.
        quiet_remaining = RETRY_SECONDS
    end
end

function WalletDisplayRefresh.install(mod, dependencies)
    if installed then
        return true
    end
    dependencies = dependencies or {}
    local menu = dependencies.MainMenuView
    if not mod or type(mod.hook_safe) ~= "function" or type(menu) ~= "table" then
        return false
    end
    local ok, store_class = pcall(require, "scripts/managers/data_service/services/store_service")
    if not ok or type(store_class) ~= "table"
        or type(store_class.invalidate_wallets_cache) ~= "function"
        or type(store_class._decorate_item_purchase_promise) ~= "function" then
        return false
    end

    busy_checks = {
        { dependencies.AccountMutationGuard, "has_pending" },
        { dependencies.CurioAcquisition, "is_busy" },
        { dependencies.AutoCrafter, "is_busy" },
    }
    owner_mod = mod

    -- There are no hooks on any native POST method: only the existing
    -- read-only observer of its original promise and a cache notification.
    mod:hook_safe(store_class, "_decorate_item_purchase_promise", function(service, purchase_promise)
        if service ~= current_store() or type(purchase_promise) ~= "table"
            or type(purchase_promise.next) ~= "function" then
            return
        end
        -- Independent observer. Do not replace or return the purchase promise.
        -- Explicit rejection handler prevents an extra unhandled rejection.
        pcall(purchase_promise.next, purchase_promise, function()
            note_change()
        end, function()
            return nil
        end)
    end)

    mod:hook_safe(store_class, "invalidate_wallets_cache", function(service)
        if not suppress_own_invalidation and service == current_store() then
            note_change()
        end
    end)

    -- Covers wallet changes adjusted in-place by the game's native service
    -- (crafting, gear sale, currency rewards). Purchase success is also covered
    -- by the independent purchase observer above.
    if type(store_class._change_cached_wallet_balance) == "function" then
        mod:hook_safe(store_class, "_change_cached_wallet_balance", function(service)
            if service == current_store() then
                note_change()
            end
        end)
    end

    mod:hook_safe(menu, "on_enter", function(view)
        active_view = view
        dirty = false
        quiet_remaining = 0
        request_inflight = false
        attempts = 0
    end)
    mod:hook_safe(menu, "on_exit", function(view)
        if active_view == view then
            active_view = nil
            dirty = false
            quiet_remaining = 0
            request_inflight = false
            attempts = 0
        end
    end)
    mod:hook_safe(menu, "update", function(view, dt)
        update_view(view, dt)
    end)

    installed = true
    return true
end

return WalletDisplayRefresh
