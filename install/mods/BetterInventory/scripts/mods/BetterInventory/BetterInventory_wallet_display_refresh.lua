-- OFFLINE66: menu-only native wallet read and presentation owner.
-- No economic wallet cache writes or global invalidation. The native widget
-- still owns text formatting, layout and drawing; missing data is not zero.
local WalletDisplayRefresh = {}
WalletDisplayRefresh.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
local Promise = require("scripts/foundation/utilities/promise")
local Text = require("scripts/utilities/ui/text")
local currencies = {"credits", "marks", "plasteel", "diamantine"}
local wanted = {credits=true, marks=true, plasteel=true, diamantine=true}
local active_view, inflight, presentation, context_key, mod, ports
local generation, settled_generation, first_dirty, due, retry = 0, 0, nil, 0, 0
local installed, last_reason = false, nil
local wallet_revision, observed_guard_generation=0,nil
local last_native_event68, last_verified68
local function clock()
    return Application.time_since_launch()
end
local function log(reason)
    if reason ~= last_reason then
        last_reason=reason
        mod:info("[Wallet66] %s generation=%d",reason,generation)
    end
end
local function current_store()
    return Managers and Managers.data_service and Managers.data_service.store
end
local function context(wallet)
    local view=active_view
    if not view or view._destroyed or not wallet or wallet._destroyed or view._wallet_element~=wallet then return nil end
    local backend=Managers and Managers.backend
    local pm=Managers and Managers.player
    local store=current_store()
    if not backend or not store or not pm or type(pm.local_player_safe)~="function" then return nil end
    local saved,account_scope,_,save,auth=WalletDisplayRefresh.native85.account_scope85()
    if not account_scope then return nil end
    local ok,account,character,player=pcall(function()
        local player=WalletDisplayRefresh.native85.local_player85(pm)
        if not player or account_scope~=player:account_id() then return nil end
        return account_scope,player:character_id(),player
    end)
    if not ok or type(account)~="string" or account=="" or type(character)~="string" or character=="" then return nil end
    local parent=view._parent
    local selected=parent and parent._selected_profile
    -- The native menu may be changing selected operative while the local
    -- player still represents the previous character. Do not mix balances.
    if type(selected)~="table" or selected.character_id~=character then return nil end
    local api=store._backend_interface and store._backend_interface.wallet
    if not api or type(api.account_wallets)~="function" or type(api.character_wallets)~="function" then return nil end
    return {account=account,character=character,player=player,backend=backend,store=store,api=api,view=view,wallet=wallet,
        save85=save,saved85=saved,auth85=auth,env85=rawget(_G,'BACKEND_ENV')}
end
local function same(a,b)
    return a and b and a.account==b.account and a.character==b.character and a.player==b.player
        and a.backend==b.backend and a.store==b.store and a.api==b.api and a.view==b.view and a.wallet==b.wallet
        and a.save85==b.save85 and a.saved85==b.saved85 and a.auth85==b.auth85 and a.env85==b.env85
end
local function note_change(confirmed,force)
    local t=clock()
    -- Redundant notification paths within a dirty, not-yet-dispatched burst
    -- represent the same required fresh read. During an actual read, always
    -- invalidate it on a new confirmed change.
    if confirmed then
        wallet_revision=wallet_revision+1
        last_native_event68=t
    elseif first_dirty and not inflight and not force then return end
    generation=generation+1
    first_dirty=first_dirty or t
    if confirmed or retry==0 then due=math.min(t+0.35,first_dirty+2) end
    -- Retain bounded backoff on cache-only invalidations while a read is failing.
    if confirmed then retry=0 end
end
local function guard_generation()
    local guard=ports.AccountMutationGuard
    return guard and type(guard.wallet_generation66)=="function" and guard.wallet_generation66() or 0
end
local function actual_write()
    local guard=ports.AccountMutationGuard
    if guard and type(guard.has_pending)=="function" then
        local ok,value=pcall(guard.has_pending)
        if not ok or value then return true end
    end
    if guard and type(guard.wallet_pending66)=="function" and guard.wallet_pending66() then return true end
    local auto=ports.AutoCrafter
    if auto and type(auto.snapshot)=="function" then
        local ok,s=pcall(auto.snapshot)
        if not ok or type(s)~="table" or s.operation_inflight
            or (tonumber(s.auxiliary_inflight_count) or 0)>0 then return true end
    end
    local curio=ports.CurioAcquisition
    if curio and type(curio.wallet_write_pending66)=="function" then
        local ok,value=pcall(curio.wallet_write_pending66)
        if not ok or value then return true end
    end
    return false
end
local function reset_model(wallet)
    if type(wallet)~="table" or type(wallet._amount_by_currency)~="table" or type(wallet._wallets_by_type)~="table"
        or type(wallet._wallets_updated)~="table" then presentation=nil;last_verified68=nil;return end
    -- Never carry character-specific presentation across identities. No fake 0.
    for _,name in ipairs(currencies) do
        wallet._amount_by_currency[name]=nil
        wallet._wallets_by_type[name]=nil
        wallet._wallets_updated[name]=nil
        local widget=wallet._widgets_by_currency and wallet._widgets_by_currency[name]
        if widget and widget.content then widget.content.text="--" end
    end
    presentation=nil
    last_verified68=nil
end
local function failed(reason)
    retry=math.min(retry+1,5)
    first_dirty=first_dirty or clock()
    due=clock()+math.min(30,2^retry)
    log(reason)
end
local function qualified_values(result,store)
    if type(result)~="table" or type(result[1])~="table" or type(result[2])~="table" then return nil end
    local rows,amounts,by_type={},{},{}
    -- Same ordering as StoreService.combined_wallets: account first.
    for _,part in ipairs({result[1],result[2]}) do
        for _,entry in ipairs(part) do
            local balance=type(entry)=="table" and entry.balance
            if type(balance)~="table" then return nil end
            local name,amount=balance.type,balance.amount
            if wanted[name] then
                if type(amount)~="number" or amount~=amount or amount<0 or amount==math.huge or by_type[name] then return nil end
                amounts[name]=amount;by_type[name]=entry
            end
            rows[#rows+1]=entry
        end
    end
    for _,name in ipairs(currencies) do if amounts[name]==nil then return nil end end
    return amounts,by_type,store:_decorate_wallets(rows)
end
local function start(wallet,ctx)
    if not ctx then log("CONTEXT_UNAVAILABLE"); return nil end
    if inflight or wallet._wallet_promise~=nil then log("REQUEST_INFLIGHT"); return nil end
    if actual_write() then log("ACTUAL_WRITE_PENDING"); return nil end
    local request={ctx=ctx,generation=generation,revision=wallet_revision,guard_generation=guard_generation(),
        promise=Promise.new(),started=clock()}
    observed_guard_generation=request.guard_generation
    inflight=request
    wallet._wallet_promise=request.promise
    local function release()
        if inflight==request then inflight=nil end
        if wallet._wallet_promise==request.promise then wallet._wallet_promise=nil end
    end
    local function reject(reason)
        release();failed(reason)
        if request.promise:is_pending() then request.promise:reject({code="wallet66",description=reason}) end
    end
    -- Observe only these native GETs. Native backend shares identical pending
    -- title requests; never cancel another consumer or invalidate global cache.
    local ok,source=pcall(function()
        return Promise.all(ctx.api:account_wallets(),ctx.api:character_wallets(ctx.character))
    end)
    if not ok or not source or type(source.next)~="function" then reject("RETRY_REQUIRED");return request.promise end
    request.source=source
    source:next(function(result)
        if inflight~=request then return end
        if not request.promise:is_pending() or not same(ctx,context(wallet))
            or request.revision~=wallet_revision or request.guard_generation~=guard_generation()
            or request.generation~=generation or actual_write() then
            reject("STALE_RESULT");return
        end
        local qualified,amounts,by_type,decorated=pcall(qualified_values,result,ctx.store)
        if not qualified or not amounts then reject("RETRY_REQUIRED_INCOMPLETE_CURRENCY");return end
        log("NATIVE_WALLET_READ_CONFIRMED")
        for _,name in ipairs(currencies) do
            wallet._wallets_by_type[name]=by_type[name]
            wallet._amount_by_currency[name]=amounts[name]
            wallet._wallets_updated[name]=true
        end
        presentation={ctx=ctx,generation=request.generation,amounts=amounts}
        last_verified68={ctx=ctx,generation=request.generation,revision=request.revision,
            guard_generation=request.guard_generation,value=decorated,at=clock()}
        log("MODEL_UPDATED")
        release()
        request.promise:resolve(decorated)
    end,function() if inflight==request then reject("RETRY_REQUIRED") end end)
    -- Native menu ignores initial result; observe rejection without changing
    -- the original promise's state or fabricating a native read result.
    request.promise:next(nil,function() return nil end)
    return request.promise
end
local function update_view(view)
    if active_view~=view or view._destroyed then return end
    local wallet=view._wallet_element
    local guard_gen=guard_generation()
    if observed_guard_generation~=guard_gen then
        observed_guard_generation=guard_gen
        -- The native debit notification and guarded settlement can arrive in
        -- the same burst. A pending dirty read already covers both; an in-flight
        -- read still receives an explicit revision fence.
        if inflight or not first_dirty or not last_native_event68 or clock()-last_native_event68>0.35 then note_change(true) end
    end
    -- Observe abandoned/canceled read continuations without canceling a shared GET.
    if inflight and (inflight.promise:is_canceled() or clock()-inflight.started>45) then
        local old=inflight;inflight=nil
        if old.ctx.wallet._wallet_promise==old.promise then old.ctx.wallet._wallet_promise=nil end
        if old.promise:is_pending() then old.promise:reject({code="wallet66",description="RETRY_REQUIRED_READ_TIMEOUT"}) end
        failed("RETRY_REQUIRED_READ_TIMEOUT")
    end
    local ctx=context(wallet)
    if not ctx then
        local selected=view._parent and view._parent._selected_profile
        if context_key and type(selected)=="table" and selected.character_id and selected.character_id~=context_key.character then
            reset_model(wallet);context_key=nil;note_change(false,true)
        end
        log("CONTEXT_UNAVAILABLE");return
    end
    if not same(ctx,context_key) then
        context_key=ctx;reset_model(wallet);note_change(false,true)
    end
    if generation<=settled_generation or inflight or presentation and presentation.generation==generation then return end
    if clock()>=due then start(wallet,ctx) end
end
function WalletDisplayRefresh.install(host,dependencies)
    if installed then return true end
    dependencies=dependencies or {}
    local menu=dependencies.MainMenuView
    if not host or type(host.hook)~="function" or type(menu)~="table" then return false end
    local store_class=require("scripts/managers/data_service/services/store_service")
    local wallet_class=require("scripts/ui/view_elements/view_element_wallet/view_element_wallet")
    mod,ports=host,dependencies
    host:hook(menu,"_create_wallet_element",function(original,view,...)
        active_view=view;context_key=nil;presentation=nil;note_change(false,true)
        return original(view,...)
    end)
    host:hook(wallet_class,"update_wallets",function(original,wallet,...)
        if not active_view or active_view._wallet_element~=wallet then return original(wallet,...) end
        if wallet._wallet_promise then return wallet._wallet_promise end
        local ctx=context(wallet)
        if ctx and not same(ctx,context_key) then context_key=ctx;reset_model(wallet);note_change(false,true) end
        local known=last_verified68
        if known and same(ctx,known.ctx) and known.generation==settled_generation and generation==settled_generation
            and known.revision==wallet_revision and known.guard_generation==guard_generation()
            and clock()-known.at<=2 and not actual_write() then return Promise.resolved(known.value) end
        if not first_dirty then note_change() end
        local promise=start(wallet,ctx)
        -- The native operative-selection generate/reroll callers ignore the
        -- result. No fabricated success while the qualified read is deferred.
        if promise then return promise end
        local deferred=Promise.rejected({code="wallet66",description=last_reason or "CONTEXT_UNAVAILABLE"})
        deferred:next(nil,function() return nil end)
        return deferred
    end)
    host:hook_safe(wallet_class,"_draw_widgets",function(wallet)
        local p=presentation
        if not p or not same(p.ctx,context(wallet)) then return end
        for _,name in ipairs(currencies) do
            local widget=wallet._widgets_by_currency[name]
            if wallet._amount_by_currency[name]~=p.amounts[name]
                or wallet._wallets_updated[name]~=nil or not widget or not widget.content
                or widget.content.text~=Text.format_currency(p.amounts[name]) then return end
        end
        settled_generation=math.max(settled_generation,p.generation)
        presentation=nil
        if settled_generation==generation then first_dirty=nil;retry=0 end
        log("PRESENTATION_UPDATED")
    end)
    host:hook_safe(store_class,"_decorate_item_purchase_promise",function(service,promise)
        if service==current_store() and type(promise)=="table" and type(promise.next)=="function" then
            promise:next(function() if service==current_store() then note_change(true) end end,function() return nil end)
        end
    end)
    host:hook_safe(store_class,"invalidate_wallets_cache",function(service)
        -- Repeated quote/owner reads also invalidate this native cache. An
        -- invalidation is not evidence of a balance mutation. Actual store
        -- events and the guarded wallet generation are the dirty authority.
        if service==current_store() and not context_key then note_change() end
    end)
    host:hook_safe(store_class,"_change_cached_wallet_balance",function(service,currency,change)
        if service==current_store() and wanted[currency] and type(change)=="number" and change~=0 then note_change(true) end
    end)
    local function wallet_event68(method,value)
        local function currency(row,event)
            if type(row)~="table" then return false end
            local name=event and row.currency or row.type
            return wanted[name]==true and type(row.amount)=="number" and row.amount~=0
        end
        if method=="on_character_operation" or method=="on_contract_task_rerolled" then return currency(value) end
        if method=="on_contract_completed" then return currency(type(value)=="table" and value.reward) end
        local rows=method=="on_crafting_done" and value or type(value)=="table" and value.rewards
        for _,row in ipairs(type(rows)=="table" and rows or {}) do
            if currency(row,method=="on_event_tier_completed") then return true end
        end
        return false
    end
    for _,method in ipairs({"on_gear_deleted","on_character_operation","on_contract_task_rerolled","on_event_tier_completed","on_contract_completed","on_crafting_done"}) do
        if type(store_class[method])=="function" then
            local method_name=method
            host:hook(store_class,method_name,function(original,service,...)
                local dirty=wallet_event68(method_name,(...))
                local promise=original(service,...)
                -- Native methods return the original Promise. Observe actual
                -- completion rather than read-only invocation, including the
                -- case where StoreService had no cached balance to update.
                if dirty and service==current_store() and type(promise)=="table" and type(promise.next)=="function" then
                    promise:next(function()
                        if service==current_store() and (inflight or not first_dirty or not last_native_event68
                            or clock()-last_native_event68>0.35) then note_change(true) end
                    end,function() return nil end)
                end
                return promise
            end)
        end
    end
    host:hook_safe(menu,"on_enter",function(view) active_view=view;if not first_dirty then note_change() end end)
    host:hook_safe(menu,"on_exit",function(view)
        if active_view==view then active_view=nil;context_key=nil;presentation=nil end
    end)
    host:hook_safe(menu,"update",update_view)
    installed=true
    return true
end
return WalletDisplayRefresh
