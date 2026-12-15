-- Curio purchase transaction domain. Revalidates stable fields and resolves the
-- authoritative StoreService wallet immediately before the serialized POST.
local CurioPurchase = {}
CurioPurchase.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
local dependencies = {}
local fingerprint_diagnostics={seen={},count=0,summary_seen={},summary_count=0}
local Promise = require("scripts/foundation/utilities/promise")
local StoreRoutes=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_store_routes")

local SMART_PURCHASE_CREDIT_RESERVE = 0 -- legacy constant; runtime uses Reserve124 policy
local Reserve124=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124")
local PurchaseAudit146=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_purchase_audit146")

CurioPurchase.configure = function(options)
	dependencies = type(options) == "table" and options or {}
    fingerprint_diagnostics={seen={},count=0,summary_seen={},summary_count=0}
end

local function callback(name, ...)
	local fn = dependencies[name]

	if type(fn) == "function" then
		return fn(...)
	end
end

local function error_text(value)
	return callback("error_text", value) or tostring(value or "unknown error")
end

local function log_info(mod, message)
	return callback("log_info", mod, message)
end

local function log_diagnostic(mod, message)
	return callback("log_diagnostic", mod, message)
end

local function fingerprint_diagnostic_enabled(mod)
    return mod and type(mod.get)=="function" and mod:get("automatic_curio_diagnostic_logging")==true
end

-- Diagnose the still-unattributed LIVE FP7 veto without changing its verdict.
-- No raw account, character, offer, item, price, or statistic values are logged.
-- The first snapshot is immutable; an absent snapshot stays explicitly unknown.
local function log_fingerprint_difference(mod,stage,before_hash,after_hash,before,after,summary_before,summary_after)
    local state=fingerprint_diagnostics
    local signature=stage..":"..tostring(before_hash)..":"..tostring(after_hash)
    local summary_old,summary_new=summary_before or before,summary_after or after
    if state.summary_count < 8 and not state.summary_seen[signature] then
        state.summary_seen[signature]=true;state.summary_count=state.summary_count+1
        local keys,seen,changed={},{},{}
        for key in pairs(type(summary_old)=="table" and summary_old or {}) do keys[#keys+1]=key;seen[key]=true end
        for key in pairs(type(summary_new)=="table" and summary_new or {}) do if not seen[key] then keys[#keys+1]=key end end
        table.sort(keys)
        for _,key in ipairs(keys) do
            if key~="__truncated" and (not key:find("[",1,true)) then
                local _,dots=key:gsub("%.","")
                if dots<=1 then
                    local a,b=summary_old and summary_old[key],summary_new and summary_new[key]
                    if (a and a.kind)~=(b and b.kind) or (a and a.digest)~=(b and b.digest) then
                        if #changed<8 then changed[#changed+1]=key.."("..(a and a.kind or "nil")..":"..(b and b.kind or "nil")..",CHANGED)" end
                    end
                end
            end
        end
        log_info(mod,"OFFER_FP7_SUMMARY stage="..stage.." snapshot="..(type(summary_old)=="table" and "CAPTURED" or "UNAVAILABLE")
            .." fields="..(#changed>0 and table.concat(changed,",") or "UNKNOWN").." verdict=DEFERRED_NOT_AUTHORIZATION")
    end
    if not fingerprint_diagnostic_enabled(mod) then return end
    if state.count>=16 or state.seen[signature] then return end
    state.seen[signature]=true;state.count=state.count+1
    local changes,omitted={},0
    local snapshot=type(before)=="table" and "CAPTURED" or "UNAVAILABLE"
    if type(before)=="table" and type(after)=="table" then
        local keys,seen={},{}
        for key in pairs(before) do if key~="__truncated" then keys[#keys+1]=key;seen[key]=true end end
        for key in pairs(after) do if key~="__truncated" and not seen[key] then keys[#keys+1]=key end end
        table.sort(keys)
        for _,key in ipairs(keys) do
            local a,b=before[key],after[key]
            local ak,bk=a and a.kind or "nil",b and b.kind or "nil"
            local ah,bh=a and a.digest or "ABSENT",b and b.digest or "ABSENT"
            if ak~=bk or ah~=bh then
                if #changes<8 then
                    local identity=key:find("account",1,true) or key:find("character",1,true)
                        or key:find("offer_id",1,true) or key:find("gear_id",1,true)
                        or key:find("gearId",1,true) or key:find("catalog_id",1,true)
                        or key:find("price_id",1,true)
                    changes[#changes+1]=key:sub(1,116).."("..ak..":"..bk..","..
                        (identity and "IDENTITY_CHANGED" or ah.."->"..bh)..")"
                else omitted=omitted+1 end
            end
        end
        if before.__truncated or after.__truncated then omitted=omitted+1 end
    end
    log_diagnostic(mod,"OFFER_FP7_DIFF seq="..tostring(state.count).." stage="..stage
        .." before_snapshot="..snapshot.." fields="..(#changes>0 and table.concat(changes,",") or "UNKNOWN")
        .." omitted="..tostring(omitted).." verdict=DEFERRED_NOT_AUTHORIZATION")
end

local function context_is_current(mod, token)
	return callback("context_is_current", mod, token)
end

local function profile_is_enabled(mod, profile)
	return callback("profile_is_enabled", mod, profile)
end

local function rejected(reason)
	return callback("rejected", reason)
end

local function call_promise(object, method, ...)
	return callback("call_promise", object, method, ...)
end

local function track_read_promise(promise)
	return callback("track_read_promise", promise)
end

local function fetch_storefront(profile,route)
	return callback("fetch_storefront",profile,route)
end

local function normalized_offer(mod, profile, offer, captured)
	return callback("normalized_offer", mod, profile, offer, nil, captured)
end

local function candidate_key(candidate)
	return callback("candidate_key", candidate)
end

local function find_offer(storefront,offer_id,route)
    local catalogue=StoreRoutes.catalogue(route)
	local offers=catalogue and storefront and storefront.data and storefront.data[catalogue]

	if type(offers) ~= "table" then
		return
	end

	for index = 1, #offers do
		if offers[index] and offers[index].offerId == offer_id then
			return offers[index]
		end
	end
end

local STABLE_REVALIDATION_FIELDS = {
    "store_kind",
    "store_catalogue",
	"kind",
	"character_id",
	"offer_id",
	"currency",
	"price",
	"item_level",
	"primary_trait",
	"weapon_family",
	"weapon_template",
	"verdict_status",
    "source_strict37",
	"matched_index",
	"curio_is_godroll",
	"curio_variant_id",
}

local VOLATILE_REVALIDATION_FIELDS = {
	"gear_id",
	"primary_value",
}

local ACQUISITION_METADATA_FIELDS = {
    "frontier109","owner109","collection110","scope111","plan_mode112","shared113","shared_bounds117","component119","component_scope121",
	"acquisition_reason",
	"replacement_target_gear_id",
	"replacement_target_template",
    "replacement_evaluation",
    "progression_old61", "progression_pattern61", "progression_template61",
    "progression_wave61", "progression_save61", "progression_preparation61", "progression_selected69",
    "progression_link72", "progression_quote72", "progression_wallet_scope72",
    "_purchase_ledger_boundary_ms",
    "_purchase_ledger_account_key",
}

local function preserve_acquisition_metadata(current, captured)
	if type(current) ~= "table" or type(captured) ~= "table" then
		return current
	end

	for _, field in ipairs(ACQUISITION_METADATA_FIELDS) do
		if captured[field] ~= nil then
			current[field] = captured[field]
		end
	end

	return current
end

local function replacement_preparation_cost(candidate)
	local evaluation = type(candidate) == "table" and candidate.replacement_evaluation or nil
	local cost = type(evaluation) == "table" and evaluation.preparation_cost or nil
	if type(cost) ~= "table" then
		return { credits = 0, plasteel = 0, diamantine = 0 }
	end
	return {
		credits = math.max(0, tonumber(cost.credits) or 0),
		plasteel = math.max(0, tonumber(cost.plasteel) or 0),
		diamantine = math.max(0, tonumber(cost.diamantine) or 0),
	}
end

local function credit_reserve_for(candidate)
    local policy = Reserve124.policy_for_purchase(candidate)
    local floor = policy and Reserve124.floor(policy,candidate)
    if not floor then return nil end
    if type(candidate)=="table" and candidate.currency=="marks" then
        -- Melk uses Marks, not Ordo. The 150k Ordo reserve is NOT a Marks
        -- minimum, and must never appear as the purchase's minimum-after.
        return 0
    end
    return floor.credits
end

local function candidate_differences(left, right, fields)
	local differences = {}

	if not left or not right then
		return {"candidate_missing"}
	end

	for index = 1, #fields do
		local field = fields[index]

		if left[field] ~= right[field] then
			differences[#differences + 1] = string.format("%s:%s->%s", field, tostring(left[field]), tostring(right[field]))
		end
	end

	return differences
end

local function same_candidate(left, right)
	return #candidate_differences(left, right, STABLE_REVALIDATION_FIELDS) == 0
end

local function safe_member(object, key)
	local object_type = type(object)
	if object_type ~= "table" and object_type ~= "userdata" then return nil end
	local ok, value = pcall(function() return object[key] end)
	return ok and value or nil
end

local function find_wallet(wallets, currency)
	local wallets_type = type(wallets)
	if wallets_type ~= "table" and wallets_type ~= "userdata" then
		return
	end

	-- StoreService.combined_wallets/account_wallets expose the canonical by_type
	-- resolver used by Darktide's own purchase path. Prefer it over guessing
	-- between separate account/character wallet objects with the same currency.
	local by_type = safe_member(wallets, "by_type")
	if type(by_type) == "function" then
		local ok, wallet = pcall(by_type, wallets, currency)
		local balance = ok and safe_member(wallet, "balance") or nil
		if balance and safe_member(balance, "type") == currency then
			return wallet
		end
	end

	local list = safe_member(wallets, "wallets") or wallets
	if type(list) == "table" then
		for _, wallet in pairs(list) do
			local balance = safe_member(wallet, "balance")
			if balance and safe_member(balance, "type") == currency then
				return wallet
			end
		end
	end
end

local function all_reserve_wallets(wallets)
    local result={}
    for _,currency in ipairs({'credits','plasteel','diamantine'}) do
        local native=find_wallet(wallets,currency)
        local balance=native and safe_member(native,'balance')
        local value=balance and tonumber(safe_member(balance,'amount'))
        if value==nil then return nil,'native_'..currency..'_wallet_unknown' end
        result[currency]=value
    end
    return result
end

local function fetch_target_wallet(candidate)
	local store_service = Managers and Managers.data_service and Managers.data_service.store

	if not store_service then
		return rejected("StoreService wallet backend is unavailable")
	end

	-- Credits/marks can exist in both account and character wallet snapshots.
	-- Picking `account_wallet or character_wallet` is wrong because the first
	-- object may legitimately expose a zero/partial balance. StoreService's
	-- combined_wallets() is the authoritative purchase-wallet resolver and is
	-- also what BetterInventory's Auto Crafter already uses for these currencies.
	local use_combined = candidate.currency == "credits" or candidate.currency == "marks"
	local method = use_combined and store_service.combined_wallets or store_service.account_wallets
	local source = use_combined and "StoreService.combined_wallets" or "StoreService.account_wallets"

	if type(method) ~= "function" then
		return rejected(source .. " is unavailable")
	end

	-- Mirror Darktide/Auto Crafter's own purchase path exactly: resolve the wallet
	-- from StoreService without guessing a separate account/character object. The
	-- exact returned wallet object is then passed to purchase_item_with_wallet, so
	-- its balance and transaction id remain paired.
    local promise
    local scope109
    if (candidate.progression_old61 or candidate.frontier109) and use_combined then
        if candidate.frontier109 and type(store_service.invalidate_wallets_cache)~='function' then return rejected('NO_FRESH_WALLET109') end
        local manager=Managers and Managers.backend
        local backend=manager and manager.interfaces and manager.interfaces.wallet
        local save=Managers and Managers.save
        local owner=tostring(candidate.character_id or '')
        local function account_id()
            if not save or type(save.save_data_account_id)~='function' then return nil end
            local ok,id=pcall(save.save_data_account_id,save)
            if ok and id~=nil then return tostring(id) end
        end
        local account=account_id()
        local function current()
            return account~=nil and Managers.save==save and account_id()==account and Managers.backend==manager
                and manager.interfaces.wallet==backend and Managers.data_service.store==store_service
        end
        if owner=='' or not backend or type(backend.character_wallets)~='function' or type(store_service._decorate_wallets)~='function'
            or not current() then return rejected('PROGRESSION_OWNER_WALLET_UNAVAILABLE61') end
        if type(store_service.invalidate_wallets_cache)=='function' then store_service:invalidate_wallets_cache() end
        source='EXACT_ACCOUNT_AND_TARGET_CHARACTER_WALLETS61'
        promise=track_read_promise(call_promise(store_service,store_service.account_wallets,true)):next(function(account)
            if not current() then return rejected('PROGRESSION_WALLET_CONTEXT_CHANGED71') end
            return track_read_promise(call_promise(backend,backend.character_wallets,owner)):next(function(character)
                if not current() then return rejected('PROGRESSION_WALLET_CONTEXT_CHANGED71') end
                local qualified,rows=Reserve124.owner_wallet_rows71(account,character,owner)
                if not qualified then return rejected('PROGRESSION_OWNER_WALLET_UNKNOWN61') end
                if candidate.progression_wallet_scope72 and not table.equals(candidate.progression_wallet_scope72,qualified.scope62) then
                    return rejected('PROGRESSION_WALLET_SCOPE_CHANGED72')
                end
                scope109=qualified.scope62[candidate.currency]
                return store_service:_decorate_wallets(rows)
            end)
        end)
    else promise=track_read_promise(call_promise(store_service, method)) end
    return promise:next(function(wallets)
		local wallet = find_wallet(wallets, candidate.currency)
		if not wallet then
			return rejected("matching purchase wallet was unavailable from " .. source)
		end

        if candidate.frontier109 then
            local front=candidate.offer and candidate.offer._store_front
            if not front or not wallet.balance or not scope109 then return rejected('WALLET_IDENTITY109') end
            candidate.funds109={scope=scope109,store=store_service,backend=Managers.backend.interfaces.wallet,
                owner=wallet.owner or front.wallet_owner,wallet=wallet,sequence=wallet.lastTransactionId,
                amount=wallet.balance.amount,transaction=callback('offer_transaction_fingerprint',candidate)}
        end
		return {
			source = source,
			wallet = wallet,
			wallets = wallets,
		}
	end)
end


local function wallet_amounts(wallets)
	local out = { credits = 0, plasteel = 0, diamantine = 0 }
	local by_type = wallets and wallets.by_type

	if type(by_type) == "function" then
		for kind in pairs(out) do
			local ok, wallet = pcall(by_type, wallets, kind)
			local balance = ok and wallet and wallet.balance
			if balance then
				out[kind] = tonumber(balance.amount) or 0
			end
		end
		return out
	end

	local list = wallets and (wallets.wallets or wallets) or {}
	for _, wallet in pairs(type(list) == "table" and list or {}) do
		local balance = wallet and wallet.balance
		local kind = balance and balance.type
		if out[kind] ~= nil then
			out[kind] = math.max(out[kind], tonumber(balance.amount) or 0)
		end
	end

	return out
end

local function replacement_material_preflight(candidate)
	-- V4.5.9: preparation resources are deliberately NOT a purchase gate.
	-- The lifecycle will keep both copies and retry rarity/T4 restoration later.
	if type(candidate) ~= "table" or candidate.kind ~= "godroll" or candidate.acquisition_reason ~= "smart_replacement" then
		return Promise.resolved(true, { credits = 0, plasteel = 0, diamantine = 0 }, "not_replacement")
	end
	return Promise.resolved(true, replacement_preparation_cost(candidate), "queued_if_needed")
end

-- HOTFIX65: a pending native perk-write journal fences ALL storefront POSTs,
-- including purchases scheduled by a different asynchronous queue.
local function curio_native_intent_pending(mod)
    local read,plans=pcall(mod.get,mod,'_betterinventory_migration32')
    if not read or plans~=nil and type(plans)~='table' then return true end
    for _,p in pairs(plans or {}) do if type(p)=='table' and p.preparation61 then return true end end
    local ok, entries = pcall(mod.get, mod, "_automatic_curio_t4_finish36_pending")
    if not ok then return true end -- fail closed when the ledger is unreadable
    if type(entries) ~= "table" then return false end
    for _, record in pairs(entries) do
        if type(record) == "table" then return true end
    end
    return false
end

-- A native resolved purchase promise is only an ACK, not proof that GearService
-- has the item. Verify the new UUID against a fresh native gear read before
-- treating the offer as settled; never send a second POST after UNKNOWN.
local function purchased_gear_ids(result)
    local items=type(result)=="table" and result.items
    if type(items)~="table" or #items==0 then return nil end
    local ids,seen,count={},{},0
    if #items>12 then return nil end
    for k,item in pairs(items) do
        if type(k)~='number' or k<1 or k>#items or k~=math.floor(k) or type(item)~='table' then return nil end
        local id=item.uuid or item.gear_id or item.gearId
        if type(id)~='string' or id=='' or seen[id] or item.uuid and item.uuid~=id
            or item.gear_id and item.gear_id~=id or item.gearId and item.gearId~=id then return nil end
        seen[id]=true;ids[k]=id;count=count+1
    end
    if count~=#items then return nil end
    return ids
end
-- Native Promise on 1.13.4 propagates ONE result value. Never return
-- two Lua values as (boolean, reason), or the reason is silently lost.
local function verify_gear_ids(ids)
    if type(ids)~="table" or #ids==0 then
        return Promise.resolved({confirmed=false,reason="ACK_MISSING_GEAR_IDS"})
    end
    local service=Managers and Managers.data_service and Managers.data_service.gear
    if not service or type(service.fetch_gear)~="function" then
        return Promise.resolved({confirmed=false,reason="GEAR_SERVICE_UNAVAILABLE"})
    end
    if type(service.invalidate_gear_cache)=="function" then
        pcall(service.invalidate_gear_cache,service)
    end
    local request=call_promise(service,service.fetch_gear)
    if not request or type(request.next)~="function" or type(request.catch)~="function" then
        return Promise.resolved({confirmed=false,reason="GEAR_READBACK_PROMISE_INVALID"})
    end
    return request:next(function(gear)
        if type(gear)~="table" then
            return {confirmed=false,reason="GEAR_READBACK_NOT_A_MAP"}
        end
        for _,id in ipairs(ids) do
            if type(gear[tostring(id)])~="table" then
                return {confirmed=false,reason="GEAR_NOT_YET_VISIBLE:"..tostring(id)}
            end
        end
        return {confirmed=true,reason="GEAR_READBACK_CONFIRMED"}
    end):catch(function(err)
        return {confirmed=false,reason="GEAR_READBACK_ERROR:"..error_text(err)}
    end)
end
-- Only the exact native ACK IDs need readback. Do not fetch/clone the entire
-- account. Verify the same owner, service, save scope and durable intent
-- before the existing receipt writer can publish terminal settlement.
function CurioPurchase.verify_purchase84(result,mod,token,candidate)
    local ids=purchased_gear_ids(result)
    local w=candidate._receipt_witness84
    local m=Managers;local backend=m and m.backend;local save=m and m.save
    local gear=m and m.data_service and m.data_service.gear
    local api=backend and backend.interfaces and backend.interfaces.gear
    local description=type(candidate.offer)=='table' and candidate.offer.description
    local master=type(description)=='table' and description.id
    if not ids or not w or type(master)~='string' or not api or type(api.fetch_by_id)~='function' then
        return Promise.resolved({confirmed=false,reason='ACK_EXACT_READBACK_UNAVAILABLE84'})
    end
    local function current()
        local d,a,b,s,g=CurioPurchase.native85.account_scope85()
        return a==w.account and d==w.save and b==backend and b==w.backend and s==save and s==w.save_manager
            and g==w.auth85 and rawget(_G,'BACKEND_ENV')==w.env85
            and Managers.data_service and Managers.data_service.gear==gear
            and backend.interfaces and backend.interfaces.gear==api
            and (not candidate.funds109 or Managers.data_service.store==candidate.funds109.store
                and backend.interfaces.wallet==candidate.funds109.backend)
    end
    if not current() then return Promise.resolved({confirmed=false,reason='ACK_CONTEXT_CHANGED84'}) end
    local chain=Promise.resolved(true)
    for _,id in ipairs(ids) do
        local gear_id=id
        chain=chain:next(function(valid)
            if not valid or not current() then return false end
            return api:fetch_by_id(w.account,gear_id):next(function(raw)
                return current() and type(raw)=='table' and raw.uuid==gear_id
                    and (raw.gear_id==nil or raw.gear_id==gear_id)
                    and (raw.gearId==nil or raw.gearId==gear_id)
                    and (raw.characterId==nil or raw.character_id==nil or raw.characterId==raw.character_id)
                    and tostring(raw.characterId or raw.character_id or '')==w.owner
                    and type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id==master
            end)
        end)
    end
    return chain:next(function(valid)
        if valid~=true or not current() then return {confirmed=false,reason='ACK_EXACT_OWNER_GEAR_PENDING84'} end
        local ledger=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_ledger')
        local prepared=w.prepared
        if not prepared or candidate.frontier109 and not prepared.wallet112 then
            return {confirmed=false,reason='ACK_TYPED_WALLET_WITNESS_MISSING118'}
        end
        return ledger.read_purchase_wallet118(mod,prepared,current):next(function(wallet_result)
            if not current() then return {confirmed=false,reason='PURCHASE_WALLET_CONTEXT_CHANGED118'} end
            local confirmed=wallet_result and wallet_result.ok==true
            return {confirmed=confirmed==true,
                reason=confirmed and (prepared.wallet112 and 'ACK_EXACT_GEAR_WALLET_READBACK118' or 'ACK_EXACT_OWNER_GEAR_READBACK84')
                    or wallet_result and wallet_result.reason or 'ACK_WALLET_PENDING118'}
        end)
    end):catch(function() return {confirmed=false,reason='ACK_NATIVE_READBACK_FAILED84'} end)
end
local function verified_native_readback(result)
    return verify_gear_ids(purchased_gear_ids(result))
end

-- Negative-only proof for an ordinary, exact local-owner offer after the
-- existing fresh native offer revalidation. Same native cache object, wallet
-- row, balance/transaction, mutation generation and account are required.
-- Never supplies a wallet for a POST or bypasses selected progression.
function CurioPurchase.wallet_witness74(mod,candidate)
    if candidate.progression_old61 or candidate.progression_selected69==true
        or (candidate.currency~="credits" and candidate.currency~="marks")
        or type(mod.penance_wallet_generation74)~="function" then return nil end
    local m=Managers;local backend=m and m.backend;local pm=m and m.player
    local store=m and m.data_service and m.data_service.store
    if not backend or not pm or not store or not store._wallets_cache
        or type(store._find_cached_wallet_by_type)~="function" then return nil end
    local _,account=CurioPurchase.native85.account_scope85()
    if not account then return nil end
    local player=CurioPurchase.native85.local_player85(pm)
    local owner=player and player:character_id()
    if not owner or tostring(owner)~=tostring(candidate.character_id) or not account or account=="" then return nil end
    local generation=mod.penance_wallet_generation74()
    if generation==nil then return nil end
    local wallet=store:_find_cached_wallet_by_type(candidate.currency)
    local balance=wallet and wallet.balance
    local value=balance and balance.amount
    local tx=wallet and wallet.lastTransactionId
    if not balance or balance.type~=candidate.currency or type(value)~="number" or value<0 or value~=value or value==math.huge
        or (type(tx)~="number" and type(tx)~="string") then return nil end
    return wallet,store,store._wallets_cache,backend,account,owner,generation,value,tx
end
function CurioPurchase.remember_shortfall74(mod,candidate,pass,resolution)
    if not pass or not resolution or resolution.source~="StoreService.combined_wallets" then return end
    local ok,wallet,store,cache,backend,account,owner,generation,value,tx=pcall(CurioPurchase.wallet_witness74,mod,candidate)
    if not ok or not wallet or wallet~=resolution.wallet then return end
    pass[candidate.currency]={wallet=wallet,store=store,cache=cache,backend=backend,account=account,owner=owner,
        generation=generation,value=value,tx=tx,revision=mod._bi_economic_revision53 or 0,
        at=Application.time_since_launch()}
end
function CurioPurchase.reuse_shortfall74(mod,candidate,pass)
    local old=pass and pass[candidate.currency]
    local price=candidate.price
    if not old or type(price)~="number" or price~=price or price<=old.value or price==math.huge
        or (mod._bi_economic_revision53 or 0)~=old.revision then return nil end
    local age=Application.time_since_launch()-old.at
    if age<0 or age>5 then return nil end
    local ok,wallet,store,cache,backend,account,owner,generation,value,tx=pcall(CurioPurchase.wallet_witness74,mod,candidate)
    if not ok or wallet~=old.wallet or store~=old.store or cache~=old.cache or backend~=old.backend
        or account~=old.account or owner~=old.owner or generation~=old.generation or value~=old.value or tx~=old.tx then return nil end
    local reserve=credit_reserve_for(candidate)
    if type(reserve)~="number" or reserve<0 then return nil end
    local perf=mod._bi_performance74
    if perf then perf.shortfall_reuse=(perf.shortfall_reuse or 0)+1 end
    return {available=value,candidate=candidate,reserve=reserve,status="insufficient_funds",
        wallet_source="QUALIFIED_NATIVE_CACHE_SHORTFALL74",reason="PURCHASE_PRICE_EXCEEDS_VERIFIED_BALANCE74",
        funds_wait58={currency=candidate.currency,minimum=price+reserve}}
end
local function revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys,shortfalls74)
    local storage_blocker=callback('purchase_storage_blocker105',mod,captured)
    if storage_blocker then return Promise.resolved({status='deferred',reason=storage_blocker,candidate=captured}) end
    if curio_native_intent_pending(mod) then
        log_info(mod, "HOTFIX65 SHOP-FENCE native Curio write unresolved: all auto-purchases paused (READBACK ONLY)")
        return Promise.resolved({status="deferred",reason="PENDING_CURIO_NATIVE_INTENT",candidate=captured})
    end
	if not context_is_current(mod, token) or not profile_is_enabled(mod, captured.profile)
        or (captured.store_kind == "mark" and not StoreRoutes.allowed(mod,captured.profile)) then
        return Promise.resolved({status="deferred",reason="CHARACTER_CONTEXT_INVALID",candidate=captured})
    end
    local prior=callback("previous_purchase_receipt",captured)
    if type(prior)=="table" then
        if prior.status=='PURCHASE_REJECTED_NATIVE' then
            return Promise.resolved({status='rejected',reason='NATIVE_OFFER_NOT_FOUND_400',candidate=captured})
        end
        if prior.status=="PURCHASE_SETTLED" then
            return Promise.resolved({status="already_settled",reason="PERSISTED_PURCHASE_READBACK_CONFIRMED",candidate=captured})
        end
        -- Every historical receipt is reconciled by the exact owner-scoped
        -- evidence lane; never materialize the whole account on an offer retry.
        if prior.status=="PURCHASE_PENDING" or prior.status=="PURCHASE_ACK_UNCONFIRMED"
            or prior.status=="PURCHASE_UNCONFIRMED" then
            return Promise.resolved({status="pending_receipt",reason="PREVIOUS_INTENT_RECONCILIATION_REQUIRED",candidate=captured})
        end
    end

    return fetch_storefront(captured.profile,captured):next(function(storefront)
        if not context_is_current(mod, token) then
            return {status="deferred",reason="CHARACTER_CONTEXT_INVALID",candidate=captured}
        end

        local offer = find_offer(storefront,captured.offer_id,captured)

		if not offer then
			log_info(mod, "Revalidation rejected offer " .. tostring(captured.offer_id) .. ": offer ID was no longer present in the target storefront.")
            return {status="deferred",reason="OFFER_EXPIRED_OR_MISSING",candidate=captured}
        end

        local success, current = pcall(normalized_offer, mod, captured.profile, offer, captured)

		if not success then
			return rejected(current)
		end

		if not current then
			log_info(mod, "Revalidation rejected offer " .. tostring(captured.offer_id) .. ": it no longer passed the current acquisition filters or safety checks.")
            return {status="rejected",reason="FINAL_POLICY_FILTER_REJECTED",candidate=captured}
        end

        if not same_candidate(captured, current) then
			local differences = candidate_differences(captured, current, STABLE_REVALIDATION_FIELDS)

			log_info(mod, string.format(
				"Revalidation rejected offer %s because stable field(s) changed: %s.",
				tostring(captured.offer_id),
				table.concat(differences, ", ")
			))
            return {status="deferred",reason="OFFER_STABLE_FIELDS_CHANGED",candidate=captured}
        end

        -- A native offer may keep its Offer ID and the visible price while
        -- changing description, item variant, rarity or validity. Re-run the
        -- *existing* selector from a fresh scan; never reuse a stale approval.
        -- This fingerprint is NOT an idempotency key: the durable ledger still
        -- fences an unresolved POST across fingerprint/policy changes.
        local fp_before=captured._native_offer_fingerprint
        if fp_before==nil then fp_before=callback("offer_fingerprint",captured) end
        local fp_verbose_now=fingerprint_diagnostic_enabled(mod)
        local fp_now,fp_components_now,fp_summary_now=callback("offer_fingerprint",current,fp_verbose_now and true or "summary")
        fp_summary_now=fp_verbose_now and fp_summary_now or fp_components_now
        if type(fp_before)~="string" or type(fp_now)~="string" then
            return {status="deferred",reason="OFFER_NATIVE_FINGERPRINT_UNREADABLE",candidate=captured}
        end
        local tx_required=type(dependencies.offer_transaction_fingerprint)=="function"
        local tx_before=captured._native_transaction_fingerprint
        local tx_now=tx_required and callback("offer_transaction_fingerprint",current) or nil
        if tx_required and (type(tx_before)~="string" or type(tx_now)~="string") then
            return {status="deferred",reason="OFFER_TRANSACTION_IDENTITY_UNREADABLE",candidate=captured}
        end
        if (tx_required and tx_before~=tx_now) or (not tx_required and fp_before~=fp_now) then
            log_fingerprint_difference(mod,"requote",fp_before,fp_now,
                captured._native_offer_components,fp_verbose_now and fp_components_now or nil,
                captured._native_offer_summary,fp_summary_now)
            return {status="deferred",reason="OFFER_NATIVE_FINGERPRINT_CHANGED",candidate=captured}
        end
        if fp_before~=fp_now then
            log_diagnostic(mod,"OFFER_INSTANCE_REFRESH_VERIFIED stage=requote native_transaction=IDENTICAL")
        end
        preserve_acquisition_metadata(current, captured)
        -- A qualified shop purchase is governed only by the native target wallet.
        current.native_buy_qualified36 = current.kind=="curio"
        if current.kind=='godroll' and (current.source_strict37==false or (type(current.replacement_target_template)=='string' and current.replacement_target_template~=current.weapon_template)) and current.projected_target37~=true then
            return {status='rejected',reason='PROJECTED_TARGET_REQUOTE_UNVERIFIED',candidate=current}
        end
        -- This marker means the existing acquisition policy selected this
        -- captured Curio and native stable revalidation passed; it does NOT
        -- relax any God Stat Checker criterion.
        current.purchase_approved = captured.kind == 'curio'
            and captured.curio_is_godroll == true and current.curio_is_godroll == true
            and type(current.curio_variant_id)=='string'
            and current.curio_variant_id~='?'

		local volatile_differences = candidate_differences(captured, current, VOLATILE_REVALIDATION_FIELDS)

		if #volatile_differences > 0 then
			log_diagnostic(mod, string.format(
				"Revalidation accepted offer %s; non-transactional field(s) changed after refetch: %s.",
				tostring(captured.offer_id),
				table.concat(volatile_differences, ", ")
			))
		end

		local key = candidate_key(current)

        if processed_offer_keys[key] then
            local status=processed_offer_keys[key]
            return {status=status=="complete" and "already_settled" or "pending_receipt",
                reason="SAME_SESSION_RECEIPT:"..tostring(status),candidate=current}
        end

        local selected_check
        if current.frontier109 then
            selected_check=callback('revalidate_collection110',mod,token,current)
        elseif current.progression_selected69==true then selected_check=callback('qualify_progression72',mod,token,current)
        else selected_check=Promise.resolved(true) end
        if not selected_check or type(selected_check.next)~='function' then return {status='deferred',reason='SELECTED_ROUTE_REVALIDATION_UNAVAILABLE72',candidate=current} end
        return selected_check:next(function(qualified)
            if qualified~=true or not context_is_current(mod,token) then return {status='deferred',reason='SELECTED_ROUTE_REVALIDATION_CHANGED72',candidate=current} end
            if not curio_native_intent_pending(mod) and (current.store_kind~="mark" or StoreRoutes.allowed(mod,current.profile)) then
                local shortfall=CurioPurchase.reuse_shortfall74(mod,current,shortfalls74)
                if shortfall then return shortfall end
            end
		return fetch_target_wallet(current):next(function(resolution)
            if current.store_kind=='mark' and not StoreRoutes.allowed(mod,current.profile) then
                return {status="rejected",reason="MELK_CHARACTER_LEVEL_OR_SETTING",candidate=current}
            end
            if not context_is_current(mod, token) then
                return {status="deferred",reason="CHARACTER_CONTEXT_INVALID",candidate=current}
            end

			local wallet = resolution and resolution.wallet
			local wallet_source = resolution and resolution.source or "unknown"
			local balance = safe_member(wallet, "balance")
			local balance_type = safe_member(balance, "type")
			local available = tonumber(safe_member(balance, "amount"))

			if not wallet or not balance or balance_type ~= current.currency or available == nil then
				return rejected("matching target wallet was unavailable")
			end

            local finance_policy=Reserve124.policy_for_purchase(current)
            local reserve = credit_reserve_for(current)
            local funds_ok,finance_reason=Reserve124.can_spend_single_for(current.currency,
                available,current.price,finance_policy,current)
            if funds_ok and finance_policy~='GODROLL_PURCHASE_EXEMPT' and finance_policy~='ARMOURY_BUY_NATIVE_ONLY' then
                local full_wallet,why=all_reserve_wallets(resolution and resolution.wallets)
                if not full_wallet then funds_ok=false;finance_reason=why
                else
                    local cost={credits=0,plasteel=0,diamantine=0}
                    if cost[current.currency]~=nil then cost[current.currency]=current.price end
                    funds_ok,finance_reason=Reserve124.can_spend_for(full_wallet,cost,
                        finance_policy,current)
                end
            end
            if funds_ok and current.progression_old61 and current.progression_selected69==true then
                local full=all_reserve_wallets(resolution and resolution.wallets)
                local prep=current.progression_preparation61
                if not full or type(prep)~='table' then funds_ok=false;finance_reason='PROGRESSION_PREPARATION_COST_UNKNOWN61'
                else
                    if full[current.currency]~=nil then full[current.currency]=full[current.currency]-current.price end
                    local policy=current.progression_quote72 and current.progression_quote72.policy
                    funds_ok,finance_reason=Reserve124.can_spend_for(full,prep,policy)
                end
            end
            if reserve==nil then return rejected('unverified_reserve_policy') end
            local after_purchase = available - current.price
            log_diagnostic(mod,string.format('[Finance146] event=SPEND_PREFLIGHT character=%s(%s) offer=%s currency=%s wallet=%s cost=%s min_after=%s policy=%s result=%s reason=%s',
                tostring(current.character_name or 'UNKNOWN'),tostring(current.class_name or 'UNKNOWN'),
                tostring(current.offer_id),tostring(current.currency),tostring(available),
                tostring(current.price),tostring(reserve),tostring(finance_policy),
                funds_ok and 'ALLOW' or 'DENY',tostring(finance_reason)))
			log_diagnostic(mod, string.format(
				"Purchase wallet resolved via %s for offer %s: currency=%s available=%d price=%d reserve=%d after=%d.",
				tostring(wallet_source), tostring(current.offer_id), tostring(current.currency),
				available, tonumber(current.price) or 0, reserve, after_purchase
			))
            if funds_ok ~= true then
                if type(current.price)=="number" and available>=0 and available<current.price then
                    CurioPurchase.remember_shortfall74(mod,current,shortfalls74,resolution)
                end
				log_info(mod, string.format(
					"Offer %s is waiting for funds: %s available=%d, price=%d, purchase reserve=%d, wallet=%s.",
					tostring(current.offer_id), tostring(current.currency), available, tonumber(current.price) or 0, reserve, tostring(wallet_source)
				))

				return {
					available = available,
					candidate = current,
					reserve = reserve,
					status = "insufficient_funds",
					wallet_source = wallet_source,
                    reason = tostring(finance_reason),
                    funds_wait58 = (current.currency=='credits' or current.currency=='marks')
                        and available>=0 and reserve>=0 and tonumber(current.price)~=nil
                        and available<current.price+reserve and {currency=current.currency,minimum=current.price+reserve} or nil,
				}
			end

			return replacement_material_preflight(current):next(function(preflight_ok, preparation_cost, preflight_reason)
				if not preflight_ok then
					log_diagnostic(mod, string.format(
						"Skipped %s smart GodRoll replacement: preparation resources are not currently available (%s; need about %d Plasteel / %d Diamantine).",
						tostring(current.offer_id), tostring(preflight_reason),
						tonumber(preparation_cost and preparation_cost.plasteel) or 0,
						tonumber(preparation_cost and preparation_cost.diamantine) or 0
					))
					return {
						available = available,
						candidate = current,
						reserve = reserve,
						status = "insufficient_funds",
					}
				end

                if not context_is_current(mod,token) or not profile_is_enabled(mod,current.profile) then
                    return {status="deferred",reason="CHARACTER_CONTEXT_INVALID",candidate=current}
                end
                if current.store_kind=='mark' and not StoreRoutes.allowed(mod,current.profile) then
                    return {status="rejected",reason="MELK_CHARACTER_LEVEL_OR_SETTING",candidate=current}
                end
                if curio_native_intent_pending(mod) then
                    log_info(mod,"HOTFIX65 SHOP-FENCE write journal appeared before purchase POST")
                    return {status="deferred",reason="PENDING_CURIO_NATIVE_INTENT",candidate=current}
                end
				local store_service = Managers and Managers.data_service and Managers.data_service.store

				if not store_service or type(store_service.purchase_item_with_wallet) ~= "function" then
					return rejected("StoreService.purchase_item_with_wallet is unavailable")
				end

                -- The last possible gate, immediately before the native wallet POST.
                if curio_native_intent_pending(mod) then
                    log_info(mod,"HOTFIX65 SHOP-FENCE purchase dispatch cancelled")
                    return {status="deferred",reason="PENDING_CURIO_NATIVE_INTENT",candidate=current}
                end
                -- The wallet Promise can settle after native offer tables have
                -- changed. Keep the verified quote bound until the actual POST.
                local fp_verbose_dispatch=fingerprint_diagnostic_enabled(mod)
                local fp_dispatch,fp_components_dispatch,fp_summary_dispatch=callback("offer_fingerprint",current,fp_verbose_dispatch and true or "summary")
                fp_summary_dispatch=fp_verbose_dispatch and fp_summary_dispatch or fp_components_dispatch
                local tx_dispatch=tx_required and callback("offer_transaction_fingerprint",current) or nil
                if tx_required and type(tx_dispatch)~="string" then
                    return {status="deferred",reason="OFFER_TRANSACTION_IDENTITY_UNREADABLE",candidate=current}
                end
                if type(fp_dispatch)~="string" then
                    return {status="deferred",reason="OFFER_NATIVE_FINGERPRINT_UNREADABLE",candidate=current}
                elseif (tx_required and tx_dispatch~=tx_now) or (not tx_required and fp_dispatch~=fp_now) then
                    log_fingerprint_difference(mod,"dispatch",fp_now,fp_dispatch,
                        fp_verbose_now and fp_components_now or nil,fp_verbose_dispatch and fp_components_dispatch or nil,
                        fp_summary_now,fp_summary_dispatch)
                    return {status="deferred",reason="OFFER_NATIVE_FINGERPRINT_CHANGED",candidate=current}
                end
                -- Durable intent MUST precede the native POST. Failure to
                -- persist blocks spending, never bypasses the account journal.
                if type(on_purchase_dispatch)~='function' then
                    return {status="deferred",reason="PURCHASE_INTENT_WRITER_MISSING",candidate=current}
                end
                captured.final_revalidated111=true
                local audit_tx=PurchaseAudit146.begin(mod,current,finance_policy,
                    current.store_kind or current.kind,available)
                local okay,why,dispatch_scope=on_purchase_dispatch(current)
                if okay~=true then
                    PurchaseAudit146.local_result105(mod,audit_tx,'PREPARE_NOT_DISPATCHED',why)
                    return {status="deferred",reason="PURCHASE_INTENT_NOT_PERSISTED:"..tostring(why),candidate=current}
                end
                processed_offer_keys[key]="in_flight"

				local settled = false
                local ack_seen34=false
				local function settle_purchase()
					if not settled then
						settled = true
						if on_purchase_settle then
							on_purchase_settle()
						end
					end
				end
                local entry_failure105='OWNED_SCOPE_NOT_ENTERED105'
                local function dispatch_native()
                    local ok,why=callback('purchase_enter105',mod,token,current)
                    if ok~=true then entry_failure105=why or 'PURCHASE_ENTERED_UNVERIFIED105';return rejected(entry_failure105) end
                    if callback('purchase_native_entry105',mod,current)~=true then
                        entry_failure105='PURCHASE_NATIVE_AUTHORITY_CHANGED105';return rejected(entry_failure105)
                    end
                    if type(dispatch_scope)=='table' and type(dispatch_scope.on_native_entry105)=='function' then dispatch_scope.on_native_entry105() end
                    return call_promise(store_service,store_service.purchase_item_with_wallet,current.offer,wallet)
                end
                local call_ok,purchase_promise=pcall(function()
                    if type(dispatch_scope)=='table' and type(dispatch_scope.with_owned_call)=='function' then
                        return dispatch_scope.with_owned_call(dispatch_native)
                    end
                    -- An older/incomplete callback must not bypass the account
                    -- native write fence after persisting a purchase intent.
                    return rejected('PURCHASE_OWNED_SCOPE_UNAVAILABLE69')
                end)
                if not call_ok then purchase_promise=rejected(purchase_promise) end
                local witness=current._receipt_witness84
                if not witness or witness.native_called105~=true then
                    -- Guard refusal, local persistence failure or a local
                    -- exception before the native method: positively no entry.
                    local abort_ok,abort_result=pcall(callback,'purchase_abort105',mod,current,entry_failure105)
                    local settled_local=abort_ok and abort_result==true
                    if type(dispatch_scope)=='table' and type(dispatch_scope.on_local_failure105)=='function' then dispatch_scope.on_local_failure105() end
                    PurchaseAudit146.local_result105(mod,audit_tx,settled_local and 'NOT_DISPATCHED_SETTLED' or 'NOT_DISPATCHED_HELD',entry_failure105)
                    settle_purchase();processed_offer_keys[key]=nil
                    local outcome={status='deferred',reason='PURCHASE_NOT_DISPATCHED105:'..tostring(entry_failure105),candidate=current}
                    if purchase_promise and type(purchase_promise.next)=='function' then
                        return purchase_promise:next(function()return outcome end,function()return outcome end)
                    end
                    return outcome
                end

				if not purchase_promise or type(purchase_promise.next) ~= "function" or type(purchase_promise.catch) ~= "function" then
                    PurchaseAudit146.finish(mod,audit_tx,nil,nil,'NO_COMPATIBLE_PROMISE_AMBIGUOUS')
                    callback("purchase_receipt_status",current,"PURCHASE_UNCONFIRMED","NATIVE_PROMISE_INVALID")
                    settle_purchase()
                    processed_offer_keys[key]="unknown"

					return rejected("StoreService.purchase_item_with_wallet returned no compatible promise")
				end

                return purchase_promise:next(function(purchase_result)
                    ack_seen34=true
                    captured.native_ack111=true
                    -- Keep the shared lane occupied until the native gear
                    -- readback is settled, not merely until ACK arrives.
                    local balance_after=safe_member(safe_member(wallet,'balance'),'amount')
                    PurchaseAudit146.finish(mod,audit_tx,purchase_result,balance_after,'BACKEND_PROMISE_RESOLVED')
                    -- ACK is not a gear receipt. Keep the durable intent
                    -- non-repeatable until GearService confirms every UUID.
                    local ids=purchased_gear_ids(purchase_result)
                    -- Native transaction identifier belongs to the ACK, not to
                    -- the offer or the local purchase intent. Persist each
                    -- independently for restart-safe readback recovery.
                    local native_tx=type(purchase_result)=="table"
                        and (purchase_result.transaction_id or purchase_result.transactionId)
                    local saved_ack=callback("purchase_receipt_status",current,"PURCHASE_ACK_UNCONFIRMED",
                        "BACKEND_ACK_AWAITING_GEAR",ids,native_tx)
                    if saved_ack~=true then
                        processed_offer_keys[key]="unknown";settle_purchase()
                        return {status="unconfirmed",reason="ACK_DURABILITY_UNVERIFIED84",candidate=current}
                    end
                    return CurioPurchase.verify_purchase84(purchase_result,mod,token,current):next(function(outcome)
                        local confirmed=type(outcome)=="table" and outcome.confirmed==true
                        local reason=type(outcome)=="table" and outcome.reason or "READBACK_RESULT_UNKNOWN"
                        if not confirmed then
                            processed_offer_keys[key]="unknown"
                            callback("purchase_receipt_status",current,"PURCHASE_ACK_UNCONFIRMED",reason,ids,native_tx)
                            PurchaseAudit146.readback(mod,audit_tx,purchase_result,false,reason)
                            settle_purchase()
                            return {status="unconfirmed",reason=reason,candidate=current,
                                purchased_items=type(purchase_result)=="table" and purchase_result.items or nil}
                        end
                        captured.gear_readback111=true
                        local receipt_ok=callback("purchase_receipt_status",current,"PURCHASE_SETTLED",
                            reason,ids)
                        PurchaseAudit146.readback(mod,audit_tx,purchase_result,true,reason)
                        settle_purchase()
                        if receipt_ok~=true and on_purchase_dispatch then
                            processed_offer_keys[key]="unknown"
                            return {status="unconfirmed",reason="RECEIPT_PERSIST_UNCERTAIN",candidate=current}
                        end
                        processed_offer_keys[key]="complete"
                        return {candidate=current,
                            purchased_items=type(purchase_result)=="table" and purchase_result.items or nil,
                            purchased_gear_ids=ids,
                            status="purchased",reason="ACK_AND_GEAR_READBACK_CONFIRMED"}
                    end)
                end):catch(function(error_value)
					-- A timeout can be ambiguous after the POST reaches the backend. Keep the
					-- session key blocked and never retry this offer automatically.
                    if not ack_seen34 and on_purchase_dispatch and context_is_current(mod,token)
                        and callback('native_offer_rejected34',error_value,current)==true then
                        local saved=callback('purchase_receipt_status',current,'PURCHASE_REJECTED_NATIVE',
                            'NATIVE_OFFER_NOT_FOUND_400',nil,nil,error_value)
                        if saved==true then
                            PurchaseAudit146.finish(mod,audit_tx,nil,nil,'BACKEND_DEFINITIVE_OFFER_REJECT_400')
                            processed_offer_keys[key]='rejected_native'
                            settle_purchase()
                            return {status='rejected',reason='NATIVE_OFFER_NOT_FOUND_400',candidate=current}
                        end
                    end
                    PurchaseAudit146.finish(mod,audit_tx,nil,nil,'BACKEND_REJECT_OR_AMBIGUOUS')
                    callback("purchase_receipt_status",current,"PURCHASE_UNCONFIRMED",error_text(error_value))
                    settle_purchase()
                    processed_offer_keys[key]="unknown"

					return rejected(error_value)
				end)
			end)
		end)
        end)
	end)
end
CurioPurchase.revalidate_and_purchase = function(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys,shortfalls74)
	return revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys,shortfalls74)
end

-- Cheap admission hint only. The final native offer, policy, receipt and
-- wallet preflight are still mandatory before any POST. No cache invalidation.
function CurioPurchase.check_funds_wait58(minimums)
    local service=Managers and Managers.data_service and Managers.data_service.store
    if not service or type(service.combined_wallets)~='function' then return Promise.resolved(nil) end
    return track_read_promise(call_promise(service,service.combined_wallets)):next(function(wallets)
        local amounts={};local complete=true;local ready=false
        for currency,minimum in pairs(minimums) do
            local wallet=find_wallet(wallets,currency)
            local amount=tonumber(safe_member(safe_member(wallet,'balance'),'amount'))
            if amount and amount==amount and amount>=0 and amount<math.huge then
                amounts[currency]=amount
                if amount>=minimum then ready=true end
            else complete=false end
        end
        return {ready=ready,complete=complete,amounts=amounts}
    end):catch(function()return nil end)
end

CurioPurchase.find_offer = find_offer
CurioPurchase.candidate_differences = candidate_differences
CurioPurchase.same_candidate = same_candidate
CurioPurchase._test = {
	SMART_PURCHASE_CREDIT_RESERVE = SMART_PURCHASE_CREDIT_RESERVE,
	credit_reserve_for = credit_reserve_for,
	safe_member = safe_member,
	find_wallet = find_wallet,
	fetch_target_wallet = fetch_target_wallet,
	replacement_preparation_cost = replacement_preparation_cost,
	replacement_material_preflight = replacement_material_preflight,
	wallet_amounts = wallet_amounts,
	preserve_acquisition_metadata = preserve_acquisition_metadata,
	STABLE_REVALIDATION_FIELDS = STABLE_REVALIDATION_FIELDS,
	VOLATILE_REVALIDATION_FIELDS = VOLATILE_REVALIDATION_FIELDS,
	candidate_differences = candidate_differences,
    find_offer = find_offer,
    purchased_gear_ids = purchased_gear_ids,
    verified_native_readback = verified_native_readback,
    verify_gear_ids = verify_gear_ids,
	same_candidate = same_candidate,
}

return CurioPurchase
