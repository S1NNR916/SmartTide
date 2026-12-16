-- Revalidate native offer and wallet immediately before the native purchase.
local CurioPurchase = {}
local dependencies = {}
local Promise = require("scripts/foundation/utilities/promise")

CurioPurchase.configure = function(options)
	dependencies = type(options) == "table" and options or {}
end

local function callback(name, ...)
	local fn = dependencies[name]

	if type(fn) == "function" then
		return fn(...)
	end
end

local function log_info(mod, message)
	return callback("log_info", mod, message)
end

local function log_diagnostic(mod, message)
	return callback("log_diagnostic", mod, message)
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
	return callback("fetch_storefront", profile,route)
end

local function normalized_offer(mod, profile, offer,captured)
	return callback("normalized_offer", mod, profile, offer,nil,captured,captured.snapshot)
end

local function candidate_key(candidate)
	return callback("candidate_key", candidate)
end

local function find_offer(storefront, offer_id,catalogue)
	local offers = storefront and storefront.data and storefront.data[catalogue or "personal"]

	if type(offers) ~= "table" then
		return
	end

	for index = 1, #offers do
		if offers[index] and (offers[index].offerId or offers[index].price and offers[index].price.id) == offer_id then
			return offers[index]
		end
	end
end

local STABLE_REVALIDATION_FIELDS = {
	"character_id",
	"offer_id",
	"currency",
	"price",
	"item_level",
	"primary_trait","identity","store_kind","store_catalogue","master_id","rarity","kind",
    "weapon_template","replacement_target_template","replaces","curio_variant_id","acquisition_reason","track","xp_before","target_id","curio_is_godroll","primary_value",
}

local VOLATILE_REVALIDATION_FIELDS = {
	"gear_id",
	"primary_value",
}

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

local function find_wallet(wallets, currency)
	if type(wallets) ~= "table" then
		return
	end

	for index = 1, #wallets do
		local wallet = wallets[index]
		local balance = wallet and wallet.balance

		if balance and balance.type == currency then
			return wallet
		end
	end
end

local function fetch_target_wallet(candidate)
	local wallet_interface = Managers and Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.wallet

	if not wallet_interface then
		return rejected("wallet backend is unavailable")
	end

	local account_promise = track_read_promise(call_promise(wallet_interface, wallet_interface.account_wallets))

	if candidate.currency ~= "credits" and candidate.currency ~= "marks" then
		return account_promise:next(function(wallets)
			return find_wallet(wallets, candidate.currency)
		end)
	end

	local character_promise = track_read_promise(call_promise(wallet_interface, wallet_interface.character_wallets, candidate.character_id))

	local read=dependencies.store.read_optional
    return Promise.all(read(account_promise),read(character_promise)):next(function(results)
		local amounts=dependencies.store.inventory.reserve.owner_wallet_rows71(results[1] or {},results[2] or {},candidate.character_id)
        if not amounts then return rejected("wallet owner unavailable") end
        local account_wallet = find_wallet(results and results[1], candidate.currency)
		local character_wallet = find_wallet(results and results[2], candidate.currency)
		local wallet = account_wallet or character_wallet

		if wallet == character_wallet and wallet and wallet.owner and tostring(wallet.owner) ~= tostring(candidate.character_id) then
			return rejected("target character wallet owner did not match the offer character")
		end

        local front=candidate.offer._store_front
        if account_wallet and account_wallet.owner and tostring(account_wallet.owner)~=tostring(front.account_id) then return rejected("wallet owner mismatch") end
        if not account_wallet and wallet and tostring(wallet.owner or front.wallet_owner)~=tostring(candidate.character_id) then return rejected("wallet owner mismatch") end
        candidate.balances=amounts
        return wallet
	end)
end

local function revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys)
	if not context_is_current(mod, token) or not profile_is_enabled(mod, captured.profile) then
		return Promise.resolved()
	end

	return fetch_storefront(captured.profile,captured):next(function(storefront)
		if not context_is_current(mod, token) then
			return
		end

		local offer = find_offer(storefront, captured.offer_id,captured.store_catalogue)

		if not offer then
			log_info(mod, "Revalidation rejected offer " .. tostring(captured.offer_id) .. ": offer ID was no longer present in the target storefront.")
			return
		end

		local success, current = pcall(normalized_offer, mod, captured.profile, offer,captured)

		if not success then
			return rejected(current)
		end

		if not current then
			log_info(mod, "Revalidation rejected offer " .. tostring(captured.offer_id) .. ": it no longer passed the current Curio filters or safety checks.")
			return
		end

		if not same_candidate(captured,current) or
            not table.equals(captured.offer.description.overrides or {},offer.description.overrides or {}) then
			local differences = candidate_differences(captured, current, STABLE_REVALIDATION_FIELDS)

			log_info(mod, string.format(
				"Revalidation rejected offer %s because stable field(s) changed: %s.",
				tostring(captured.offer_id),
				table.concat(differences, ", ")
			))
			return
		end

		local volatile_differences = candidate_differences(captured, current, VOLATILE_REVALIDATION_FIELDS)

		if #volatile_differences > 0 then
			log_diagnostic(mod, string.format(
				"Revalidation accepted offer %s; non-transactional field(s) changed after refetch: %s.",
				tostring(captured.offer_id),
				table.concat(volatile_differences, ", ")
			))
		end

		local key = candidate_key(current)

		if dependencies.store.offer_processed(processed_offer_keys,current) then
			return
		end

		return fetch_target_wallet(current):next(function(wallet)
			if not context_is_current(mod, token) then
				return
			end

			local balance = wallet and wallet.balance
			local available = balance and tonumber(balance.amount)

			if not wallet or not balance or balance.type ~= current.currency or not available then
				return rejected("matching target wallet was unavailable")
		end

			local state=dependencies.state
            local reserve=dependencies.store.inventory.reserve
            local policy=reserve.policy_for_purchase(current)
            local admitted=reserve.can_spend_single_for(current.currency,current.balances[current.currency],current.price,policy,current)
            if current.kind=="fodder" then
                admitted=admitted and reserve.can_spend_for(current.balances,current.cost,"RESERVE_MASTERY_POWER_CAP")
            end
            if available < current.price or not admitted then
				log_diagnostic(mod, string.format("Skipped %s: %s balance was insufficient.", tostring(current.offer_id), current.currency))

				return {
					available = available,
					candidate = current,
					status = "insufficient_funds",
				}
			end

			local store_service = Managers and Managers.data_service and Managers.data_service.store

			if not store_service or type(store_service.purchase_item_with_wallet) ~= "function" then
				return rejected("StoreService.purchase_item_with_wallet is unavailable")
			end

			-- Recheck the live offer and actual mutation ownership just before dispatch.
			if not dependencies.store.price_valid(offer,dependencies.now()) or dependencies.store.offer_processed(processed_offer_keys,current) then return end
            if not on_purchase_dispatch(current,wallet) then return end

			dependencies.store.mark_offer(processed_offer_keys,current,"in_flight")
            log_diagnostic(mod,"Native purchase dispatched: "..tostring(current.store_kind).." / "..tostring(current.offer_id))
            local reporting=mod._bi_operation_reporting
            if reporting then reporting.purchase(mod,"REQUESTED",current) end

			local settled = false
			local function settle_purchase()
				if not settled then
					settled = true
					if on_purchase_settle then
						on_purchase_settle()
					end
				end
			end
			local purchase_promise = call_promise(store_service, store_service.purchase_item_with_wallet, current.offer, wallet)

			if not purchase_promise or type(purchase_promise.next) ~= "function" or type(purchase_promise.catch) ~= "function" then
				settle_purchase()
				dependencies.store.mark_offer(processed_offer_keys,current,"unknown")

                if reporting then reporting.purchase(mod,"FAILED",current,nil,"StoreService returned no compatible promise") end
				return rejected("StoreService.purchase_item_with_wallet returned no compatible promise")
			end

			return purchase_promise:next(function(purchase_result)
                local items=type(purchase_result)=="table" and purchase_result.items
                if type(items)~="table" or #items~=1 then return rejected("ambiguous native purchase response") end
                local obj=items[1]
                local id=type(obj)=="table" and obj.uuid
                if type(id)~="string" or id=="" then return rejected("native purchase response has no gear UUID") end
                -- Native StoreService applies gear creation itself. Verify the actual
                -- owner and master item in a fresh native read before the next decision.
                local gear=Managers.backend.interfaces.gear
                return dependencies.store.read_optional(call_promise(gear,gear.fetch)):next(function(rows)
                    local row=type(rows)=="table" and rows[id]
                    if not row or (row.characterId or row.character_id)~=current.character_id
                        or not row.masterDataInstance or row.masterDataInstance.id~=current.master_id then
                        return rejected("unconfirmed native inventory")
                    end
                    if captured.snapshot and state.account_key==captured.snapshot.account then
                        -- Session-only policy hints for an already confirmed physical item.
                        if current.kind=="fodder" then
                            state.prepared[id]={character_id=current.character_id,track=current.track}
                        elseif current.kind=="godroll" then
                            state.purchase_targets[id]={character_id=current.character_id,
                                source_template68=current.weapon_template,target_template68=current.replacement_target_template,
                                replaces=current.replaces}
                        end
                    end
                    settle_purchase()
                    if current.kind=="fodder" and current.store_kind=="credit_goods" then processed_offer_keys[key]=nil
                    else dependencies.store.mark_offer(processed_offer_keys,current,"complete") end
                    log_diagnostic(mod,"Native purchase confirmed: "..tostring(current.store_kind).." / "..tostring(current.offer_id))
                    if reporting then reporting.purchase(mod,"CONFIRMED",current,id,nil,purchase_result,row) end
                    return {candidate=current,purchased_items=items,status="purchased"}
                end)
			end):catch(function(error_value)
                if reporting then reporting.purchase(mod,"UNCONFIRMED",current,nil,error_value) end
				settle_purchase()
				-- An ambiguous POST must not be replayed for the same live offer.
				dependencies.store.mark_offer(processed_offer_keys,current,"unknown")
				return rejected(error_value)
			end)
		end)
	end)
end
CurioPurchase.revalidate_and_purchase = function(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys)
	return revalidate_and_purchase(mod, token, captured, on_purchase_dispatch, on_purchase_settle, processed_offer_keys)
end

CurioPurchase.same_candidate = same_candidate
CurioPurchase._test = {
	same_candidate = same_candidate,
}

return CurioPurchase
