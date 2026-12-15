local ProfileUtils = require("scripts/utilities/profile_utils")
local MasterItems75 = require("scripts/backend/master_items")
local Promise75 = require("scripts/foundation/utilities/promise")

local AutomaticDiscard = {}
AutomaticDiscard.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
local CleanupSafety28 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
local Memory57 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_memory_budget57")

local AUTOMATIC_DISCARD_DELAY = 5
local AUTOMATIC_DISCARD_MAX_FETCH_ATTEMPTS = 3
local AUTOMATIC_DISCARD_IDLE_POLL_INTERVAL = 0.25
local AUTOMATIC_DISCARD_READ_TIMEOUT = 45

local function current_game_mode_name()
	local state = Managers and Managers.state
	local game_mode = state and state.game_mode

	if not game_mode or type(game_mode.game_mode_name) ~= "function" then
		return
	end

	local success, name = pcall(game_mode.game_mode_name, game_mode)

	return success and name or nil
end

local function is_morningstar()
	local game_mode_name = current_game_mode_name()

	return game_mode_name == "hub" or game_mode_name == "hub_singleplay"
end

local function current_player_and_character()
	local player=AutomaticDiscard.native85.local_player85()
	local character_id

	if player and not player.__deleted and type(player.character_id) == "function" then
		local success, value = pcall(player.character_id, player)

		character_id = success and value or nil
	end

	return player, character_id
end

local function player_profile(player)
	if not player or player.__deleted or type(player.profile) ~= "function" then
		return
	end

	local success, profile = pcall(player.profile, player)

	return success and profile or nil
end

local function error_text(error_value)
	if type(error_value) == "table" then
		local message = error_value.message or error_value.error or error_value[1]

		if message then
			return tostring(message)
		elseif type(table.tostring) == "function" then
			return table.tostring(error_value, 2)
		end
	end

	return tostring(error_value)
end

-- HOTFIX146: only the existing exact-Mk Godroll/Mastery lifecycle can retire
-- ordinary weapon surplus while that lifecycle is enabled. General auto
-- discard has no authoritative mastery state and must not preempt XP salvage.
-- Curios retain their previous independent protection and manual quick discard
-- remains explicitly user-controlled; no new automatic setting is enabled.
local function allow_generic_auto_discard146(mod,item)
    if not item or CleanupSafety28.protected_item37(item) then return false end
    if (item.item_type=="WEAPON_MELEE" or item.item_type=="WEAPON_RANGED"
        or (item.item_type=="GADGET" and mod and mod:get("automatic_non_godroll_migration32")==true))
       and mod and type(mod.get)=="function"
       and mod:get("automatic_curio_godroll_enabled")==true
       and mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true then
        return false
    end
    return true
end

local function cleanup_mode28(mod)
    local value=mod:get("quick_discard_safety_mode_next28")
    if value=="DRY_RUN" or value=="CONFIRM_BATCH" or value=="AUTO_SAFE" then return value end
    -- Existing explicit consent remains valid; this fallback also supports
    -- older saved settings until their one-time migration has completed.
    if mod:get("enable_experimental_quick_discard")==true and mod:get("quick_discard_mode")=="automatic" then
        return mod:get("quick_discard_skip_automatic_confirmation")==true and "AUTO_SAFE" or "CONFIRM_BATCH"
    end
    return "DRY_RUN"
end
AutomaticDiscard.cleanup_mode28=cleanup_mode28

local function new_state()
	return {
		delete_inflight = false,
		delete_transaction_token = nil,
		mutation_pipeline_inflight = false,
		mutation_transaction_token = nil,
		elapsed = 0,
		idle_poll_elapsed = 0,
		fetch_attempts = 0,
		read_promise = nil,
		read_inflight = false,
		read_elapsed = 0,
		hub_character_id = nil,
		scheduled = false,
		started = false,
		token = 0,
	}
end

function AutomaticDiscard.new(transaction, dependencies)
	local dependencies = dependencies or {}
	local policy = dependencies.policy or {}
	local state = new_state()
	local automatic = {
		_state = state,
		_transaction = transaction,
	}

	local function enabled(mod)
		return mod and mod:get("enable_experimental_quick_discard") == true and mod:get("quick_discard_mode") == "automatic"
	end

	local function info(mod, message)
		if mod and type(mod.info) == "function" then
			mod:info("[Automatic discard] " .. message)
		end
	end

	local function protection_snapshot(character_id)
		local player, current_character_id = current_player_and_character()

		if not player or current_character_id ~= character_id then
			return nil, "the current player or character changed"
		end

		local profile = player_profile(player)

		if type(profile) ~= "table" then
			return nil, "the current profile is unavailable"
		end

		local save_manager = Managers and Managers.save

		if not save_manager or type(save_manager.character_data) ~= "function" then
			return nil, "character save data is unavailable"
		end

		local save_ok, character_data = pcall(save_manager.character_data, save_manager, character_id)

		if not save_ok or type(character_data) ~= "table" or type(character_data.favorite_items) ~= "table" then
			return nil, "favorite-item save data is unavailable"
		end

        local presets_ok,profile_presets=true,{}
        if character_data.profile_presets~=nil then
            presets_ok,profile_presets=pcall(ProfileUtils.get_profile_presets)
        end

		if not presets_ok or type(profile_presets) ~= "table" or type(policy.equipped_gear_ids) ~= "function" then
			return nil, "saved loadout presets are unavailable"
		end

        local pending, pending_reason=CleanupSafety28.pending_gear(tostring(character_id))
        if not pending then return nil,pending_reason end
        local protected=policy.equipped_gear_ids(profile, profile_presets)
        for gear_id in pairs(pending) do protected[tostring(gear_id)]=true end
        return {equipped_gear_ids=protected, favorite_gear_ids=character_data.favorite_items}
	end

	local function context_is_current(mod, token, character_id)
		if state.token ~= token or not enabled(mod) or not is_morningstar() or not mod.hub_work_ready74() then
			return false
		end

		local _, current_character_id = current_player_and_character()

		return current_character_id == character_id
	end

    -- Match native unfiltered fetch_inventory ownership and UUID semantics.
    -- Raw native acquisition remains owned by GearService; expensive Lua item
    -- construction and policy passes run only in optional continuation slices.
    local function fetch_inventory_promise(gear_service, character_id, mod, token)
        local m=Managers;local backend=m and m.backend;local save=m and m.save
        if not gear_service or type(gear_service.fetch_gear)~="function" or not backend or not save then
            return nil,"NATIVE_INVENTORY_UNAVAILABLE75"
        end
        local function identity()
            local saved,account,b,s,auth=AutomaticDiscard.native85.account_scope85()
            if account and b==backend and s==save then return account,saved,MasterItems75.get_cached_version(),auth end
        end
        local ok,account,saved,master,auth=pcall(identity)
        local generation=mod.penance_inventory_generation67()
        local serial=mod.background_gear_serial75()
        local setting=mod._bi_discard_generation75 or 0
        if not ok or not account or not saved or account=="default" or saved=="default" or account=="" or saved==""
            or master==nil or generation==nil then return nil,"NATIVE_INVENTORY_IDENTITY_UNKNOWN75" end
        local function owner_current()
            local managers=Managers
            if not context_is_current(mod,token,character_id) or not managers or managers.backend~=backend or managers.save~=save
                or not managers.data_service or managers.data_service.gear~=gear_service or (mod._bi_discard_generation75 or 0)~=setting then return false end
            local checked,a,d,v,g=pcall(identity)
            return checked and a==account and d==saved and v==master and g==auth
        end
        local function valid()
            return owner_current() and mod.penance_inventory_generation67()==generation and mod.background_gear_serial75()==serial
        end
        local success,promise=pcall(gear_service.fetch_gear,gear_service)
        if not success or not promise or type(promise.next)~="function" or type(promise.catch)~="function" then
            return nil,success and "NATIVE_INVENTORY_PROMISE_UNKNOWN75" or promise
        end
        return automatic:track_read_promise(promise):next(function(raw_items)
            if type(raw_items)~="table" or not valid() then return Promise75.rejected("NATIVE_INVENTORY_STALE75") end
            return mod.background_process75("discard",valid,function(tick)
                local items={}
                local ok,definitions=pcall(MasterItems75.get_cached)
                local classify=ok and mod.penance_raw_item_type81
                for key,raw in pairs(raw_items) do
                    tick()
                    if type(raw)~="table" then error("NATIVE_GEAR_ROW_UNKNOWN75") end
                    if not raw.characterId or raw.characterId==character_id then
                        local kind=classify and classify(raw,definitions)
                        -- Generic discard can only select weapons. Keep unknown
                        -- rows on the native path and all eligible type levels.
                        if type(kind)~="string" or kind=="WEAPON_MELEE" or kind=="WEAPON_RANGED" then
                            local id=raw.uuid or key
                            local item=mod.penance_resolve_item74(raw,id)
                            if item then items[id]=item end
                        end
                    end
                end
                return items
            end)
        end),nil,valid,owner_current
    end

	local function notify_result(mod, candidates, result)
		local total_rewards = {}
		local deleted_ids = {}

		for index = 1, #(result or {}) do
			local operation = result[index]
			local gear_id = operation and operation.gearId

			if gear_id then
				deleted_ids[gear_id] = true
			end

			for reward_index = 1, #(operation and operation.rewards or {}) do
				local reward = operation.rewards[reward_index]
				local reward_type = reward and reward.type
				local amount = tonumber(reward and reward.amount)

				if reward_type and amount then
					total_rewards[reward_type] = (total_rewards[reward_type] or 0) + amount
				end
			end
		end

		local event_manager = Managers and Managers.event

		if event_manager and type(event_manager.trigger) == "function" then
			pcall(event_manager.trigger, event_manager, "event_force_wallet_update")
			pcall(event_manager.trigger, event_manager, "event_force_refresh_inventory")

			for reward_type, reward_amount in pairs(total_rewards) do
				pcall(event_manager.trigger, event_manager, "event_add_notification_message", "currency", {
					amount = reward_amount,
					currency = reward_type,
				})
			end
		end

		local discarded_candidates = {}

		for index = 1, #(candidates or {}) do
			local candidate = candidates[index]

			if candidate and deleted_ids[candidate.gear_id] then
				discarded_candidates[#discarded_candidates + 1] = candidate
			end
		end

		if type(dependencies.show_discard_summary_notification) == "function" then
			dependencies.show_discard_summary_notification(mod, discarded_candidates)
		end
	end

	local function release_mutation_pipeline(transaction_token)
		if state.mutation_transaction_token == transaction_token then
			state.mutation_pipeline_inflight = false
			state.mutation_transaction_token = nil
		end

		automatic._transaction:release("automatic", transaction_token)
	end

	local function delete_candidates(mod, token, character_id, captured_ids, transaction_token)
		state.mutation_pipeline_inflight = true
		state.mutation_transaction_token = transaction_token

		if not context_is_current(mod, token, character_id) then
			release_mutation_pipeline(transaction_token)
			return
		end

		local gear_service = Managers and Managers.data_service and Managers.data_service.gear

		if not gear_service or type(gear_service.fetch_gear) ~= "function" or type(gear_service.delete_gear_batch) ~= "function" then
			release_mutation_pipeline(transaction_token)
			return
		end

		local fetch_promise, fetch_error, valid75, owner75 = fetch_inventory_promise(gear_service, character_id, mod, token)

		if not fetch_promise then
			info(mod, "Final revalidation could not start: " .. error_text(fetch_error))
			release_mutation_pipeline(transaction_token)
			return
		end

        local continuation = fetch_promise:next(function(items)
            return mod.background_process75("discard",function()
                return valid75() and automatic._transaction:is_current("automatic",transaction_token)
            end,function(tick)
                local protection,why=protection_snapshot(character_id)
                if not protection then error(why) end
                local gear_ids,notification_candidates={},{}
                local accept=function(candidate)
                    if #gear_ids<CleanupSafety28.max_batch and allow_generic_auto_discard146(mod,candidate) then
                        gear_ids[#gear_ids+1]=candidate.gear_id
                        notification_candidates[#notification_candidates+1]={gear_id=candidate.gear_id,rarity=candidate.rarity}
                    end
                    -- No duplicate full candidate table in the final pass.
                    return false
                end
                if type(dependencies.candidates_from_items_detailed)~="function" then error("DISCARD_POLICY_UNKNOWN75") end
                dependencies.candidates_from_items_detailed(mod,items,protection.equipped_gear_ids,captured_ids,protection.favorite_gear_ids,tick,accept)
                return {ids=gear_ids,notifications=notification_candidates,protected=protection.equipped_gear_ids}
            end)
        end):next(function(batch)
            if not valid75() or not automatic._transaction:is_current("automatic",transaction_token) then
                release_mutation_pipeline(transaction_token);return
            end
            local gear_ids,notification_candidates=batch.ids,batch.notifications

			info(mod, string.format("Revalidated %d candidate(s) immediately before deletion.", #gear_ids))

			if #gear_ids == 0 then
				release_mutation_pipeline(transaction_token)
				return
			end

			if cleanup_mode28(mod)=="DRY_RUN" then
                info(mod,"DRY_RUN: final snapshot accepted; no deletion dispatched.")
                release_mutation_pipeline(transaction_token)
                return
            end
            local delete_ok, delete_promise = pcall(CleanupSafety28.delete_verified, mod, gear_service, tostring(character_id), gear_ids, function(ids)
                if not owner75() or cleanup_mode28(mod)=="DRY_RUN"
                    or not automatic._transaction:is_current("automatic",transaction_token) then
                    return false,"DELETE_AUTOMATIC_CONTEXT_CHANGED"
                end
                local current,why=protection_snapshot(character_id)
                if not current then return false,why end
                -- Equipped maxima are part of policy. Do not dispatch a
                -- classification made against a different protected loadout.
                for id in pairs(batch.protected) do if not current.equipped_gear_ids[id] then return false,"DELETE_PROTECTED_LOADOUT_CHANGED75" end end
                for id in pairs(current.equipped_gear_ids) do if not batch.protected[id] then return false,"DELETE_PROTECTED_LOADOUT_CHANGED75" end end
                for _,id in ipairs(ids) do
                    if current.equipped_gear_ids[id] or current.favorite_gear_ids[id] then
                        return false,"DELETE_EQUIPPED_FAVORITE_OR_PRESET_CHANGED"
                    end
                end
                return true
            end)

			if not delete_ok or not delete_promise or type(delete_promise.next) ~= "function" or type(delete_promise.catch) ~= "function" then
				release_mutation_pipeline(transaction_token)
				error(delete_ok and "GearService.delete_gear_batch returned no compatible promise" or delete_promise)
			end

			state.delete_inflight = true
			state.delete_transaction_token = transaction_token

			return delete_promise:next(function(result)
				if state.delete_transaction_token == transaction_token then
					state.delete_inflight = false
					state.delete_transaction_token = nil
				end

				notify_result(mod, notification_candidates, result)
				release_mutation_pipeline(transaction_token)
                if #notification_candidates>=CleanupSafety28.max_batch
                    and state.fetch_attempts<AUTOMATIC_DISCARD_MAX_FETCH_ATTEMPTS
                    and context_is_current(mod,token,character_id) then
                    state.started=false;state.scheduled=true;state.elapsed=0
                    info(mod,"Verified batch settled; scheduling a bounded fresh surplus scan.")
                end

				return result
			end)
		end)

		if continuation and type(continuation.catch) == "function" then
			continuation:catch(function(error_value)
				info(mod, "Final revalidation failed: " .. error_text(error_value))

				if state.delete_transaction_token == transaction_token then
					state.delete_inflight = false
					state.delete_transaction_token = nil
				end

				release_mutation_pipeline(transaction_token)

				return error_value
			end)
		end
	end

	local function present(mod, token, character_id, candidates)
        if cleanup_mode28(mod)=="DRY_RUN" then
            info(mod,string.format("DRY_RUN eligible=%d batch_limit=%d native_requests=0",#candidates,CleanupSafety28.max_batch))
            return true
        end
		local transaction_token = automatic._transaction:acquire("automatic")

		if not transaction_token then
			info(mod, "Deferred automatic discard because another account operation owns the mutation gate.")

			return false
		end

		local captured_ids = {}

		for index = 1, #candidates do
			captured_ids[candidates[index].gear_id] = true
		end

		if cleanup_mode28(mod)=="AUTO_SAFE" then
			info(mod, "Confirmation skipping is enabled; starting final safety revalidation.")
			delete_candidates(mod, token, character_id, captured_ids, transaction_token)

			return true
		end

		local confirmation_resolved = false

		local function clear_confirmation()
			if confirmation_resolved then
				return
			end

			confirmation_resolved = true
			release_mutation_pipeline(transaction_token)
		end

		local popup_shown = type(dependencies.show_popup) == "function" and dependencies.show_popup({
			description_text_unlocalized = tostring(#candidates) .. " " .. mod:localize("quick_discard_confirmation_description") .. "\n\n" .. (type(dependencies.rarity_summary) == "function" and dependencies.rarity_summary(mod, candidates) or "") .. "\n\n" .. mod:localize("quick_discard_confirmation_warning"),
			options = {
				{
					callback = function()
						if not confirmation_resolved and automatic._transaction:is_current("automatic", transaction_token) then
							confirmation_resolved = true
							automatic._transaction:clear_popup("automatic", transaction_token)
							delete_candidates(mod, token, character_id, captured_ids, transaction_token)
						end
					end,
					close_on_pressed = true,
					no_localization = true,
					text = mod:localize("quick_discard_confirmation_yes"),
				},
				{
					callback = clear_confirmation,
					close_on_pressed = true,
					hotkey = "back",
					no_localization = true,
					template_type = "terminal_button_small",
					text = mod:localize("quick_discard_confirmation_no"),
				},
			},
			title_text_unlocalized = mod:localize("quick_discard_automatic_confirmation_title"),
		}, function(popup_id)
			automatic._transaction:set_popup("automatic", transaction_token, popup_id)
		end) or false

		if not popup_shown then
			clear_confirmation()
		end

		info(mod, popup_shown and "Displayed the automatic discard confirmation preview." or "Could not display the automatic discard confirmation preview; no items were deleted.")

		return popup_shown
	end

	function automatic:clear_read_promise(promise)
		if state.read_promise == promise then
			state.read_promise = nil
			state.read_inflight = false
			state.read_elapsed = 0
		end
	end

	function automatic:track_read_promise(promise)
		if not promise then
			return promise
		end

		state.read_promise = promise
		state.read_inflight = true
		state.read_elapsed = 0

		if type(promise.next) == "function" and type(promise.catch) == "function" then
			local continuation = promise:next(function(result)
				automatic:clear_read_promise(promise)

				return result
			end)

			if continuation and type(continuation.catch) == "function" then
				continuation:catch(function(error_value)
					automatic:clear_read_promise(promise)

					return error_value
				end)
			end
		end

		return promise
	end

	function automatic:cancel_read_promise()
		local promise = state.read_promise

		state.read_promise = nil
		state.read_inflight = false
		state.read_elapsed = 0

		if promise and type(promise.cancel) == "function" then
			pcall(promise.cancel, promise)
		end
	end

	function automatic:morningstar_auto_discard_is_busy(mod)
		return state.delete_inflight or self._transaction:active_owner() == "automatic" or enabled(mod) and state.scheduled
	end

	function automatic:morningstar_auto_discard_has_started()
		return state.started or state.read_inflight or state.delete_inflight or self._transaction:active_owner() == "automatic"
	end

	-- Only final revalidation after an accepted prompt and the DELETE itself are
	-- mutation work. A scheduled scan, inventory GET, or unanswered confirmation
	-- can be safely deferred when Auto Crafter explicitly requests ownership.
	function automatic:account_mutation_inflight()
		return state.mutation_pipeline_inflight == true or state.delete_inflight == true
	end

	function automatic:defer_for_account_operation(mod)
		if self:account_mutation_inflight() then
			return false, "automatic inventory discard has a mutation request in flight"
		end

		local owner = self._transaction:active_owner()

		if owner == "automatic" then
			-- This is an unanswered (or stale/lost) confirmation. No delete request
			-- exists yet, so dismissing it is safe and prevents an invisible popup
			-- lease from blocking Auto Crafter indefinitely.
			self._transaction:release("automatic", self._transaction:active_token())
		elseif owner ~= nil then
			return false, tostring(owner) .. " inventory operation is already running"
		end

		self:cancel_read_promise()
		state.token = state.token + 1
		state.elapsed = 0
		state.idle_poll_elapsed = 0
		state.fetch_attempts = 0
		state.started = false
		state.scheduled = enabled(mod)

		return true
	end

	function automatic:automatic_discard_read_request_count()
		return state.read_inflight and 1 or 0
	end

	function automatic:begin(mod)
		if self._transaction:active_owner() == "automatic" then
			info(mod, "Ignored a duplicate automatic discard re-arm while a transaction is active.")

			return
		end
		if state.read_inflight or state.scheduled and not state.started then return end

		state.token = state.token + 1
		state.elapsed = 0
		state.idle_poll_elapsed = 0
		state.fetch_attempts = 0
		state.hub_character_id = nil
		state.scheduled = enabled(mod)
		state.started = false
	end

	function automatic:cancel(preserve_transaction)
		if preserve_transaction and self._transaction:active_owner() == "automatic" then
			state.scheduled = false
			state.started = false

			return
		end

		self:cancel_read_promise()
		state.token = state.token + 1

        if state.mutation_pipeline_inflight and not state.delete_inflight then
            -- Cancelled native reads do not invoke catches. No destructive
            -- chain has been handed off: retire only this pre-dispatch lease.
            release_mutation_pipeline(state.mutation_transaction_token)
        elseif not state.mutation_pipeline_inflight then
            self._transaction:release("automatic")
        end

		state.elapsed = 0
		state.fetch_attempts = 0
		state.hub_character_id = nil
		state.scheduled = false
		state.started = false
	end

	function automatic:update(mod, dt, account_operation_busy)
		local elapsed = math.max(tonumber(dt) or 0, 0)

		if state.read_inflight then
			state.read_elapsed = state.read_elapsed + elapsed

			if state.read_elapsed >= AUTOMATIC_DISCARD_READ_TIMEOUT then
				self:cancel_read_promise()

				if state.mutation_pipeline_inflight and not state.delete_inflight then
					local transaction_token = state.mutation_transaction_token
					info(mod, "Final revalidation timed out safely; no delete request was dispatched.")
					release_mutation_pipeline(transaction_token)
				else
					state.started = false
					state.elapsed = 0
					state.scheduled = state.fetch_attempts < AUTOMATIC_DISCARD_MAX_FETCH_ATTEMPTS
					info(mod, "Inventory scan timed out; scheduling a bounded retry.")
				end
			end
		end

		if not enabled(mod) then
			if state.scheduled or state.started or state.hub_character_id or self._transaction:active_owner() == "automatic" then
				self:cancel()
			end

			return
		end

		-- Settled one-shot work only needs to notice character/context changes.
		-- Poll that idle state at 4 Hz; scheduled and in-flight work stays fully
		-- frame-responsive.
		local idle = state.hub_character_id ~= nil
			and not state.scheduled
			and not state.started
			and not state.read_inflight
			and not state.delete_inflight
			and self._transaction:active_owner() ~= "automatic"

		if idle then
			state.idle_poll_elapsed = state.idle_poll_elapsed + elapsed

			if state.idle_poll_elapsed < AUTOMATIC_DISCARD_IDLE_POLL_INTERVAL then
				return
			end
		end

		state.idle_poll_elapsed = 0

		local game_mode_name = current_game_mode_name()

		if not game_mode_name then
			return
		end

		if not is_morningstar() then
			if state.scheduled or state.started or state.hub_character_id then
				self:cancel(true)
			end

			return
		end

		local player, character_id = current_player_and_character()

		if not player or not character_id then
			return
		end

		if state.hub_character_id ~= character_id then
			self:cancel_read_promise()
			state.token = state.token + 1
			state.elapsed = 0
			state.fetch_attempts = 0
			state.hub_character_id = character_id
			state.scheduled = true
			state.started = false
			info(mod, "Scheduled one pass after detecting a ready Morningstar character.")
		end

		if not state.scheduled or state.started then
			return
		end

		-- Keep the one-shot pass armed while Auto Crafter owns account mutation.
		-- Do not even invalidate/fetch inventory: the complete scan and its final
		-- revalidation run after crafting releases ownership.
		if account_operation_busy then
			return
		end

		state.elapsed = state.elapsed + elapsed

		if state.elapsed < AUTOMATIC_DISCARD_DELAY then
			return
		end

		local progression_manager = Managers and Managers.progression

		if progression_manager and type(progression_manager.is_fetching_session_report) == "function" and progression_manager:is_fetching_session_report() then
			state.elapsed = 0
			info(mod, "Waiting for the mission reward report before scanning inventory.")

			return
		end

		local gear_service = Managers and Managers.data_service and Managers.data_service.gear

		if not gear_service or type(gear_service.fetch_gear) ~= "function" then
			return
		end
		-- Do not invalidate an in-flight native inventory read for an optional scan.
        if GameParameters and GameParameters.enable_backend_gear_cache==true
            and gear_service._backend_gear_promise then return end
		if not Memory57.admit(mod) then return end
        if type(mod.hub_work_ready74)=="function" and not mod.hub_work_ready74() then return end
        if type(mod.penance_background_claim74)=="function" and not mod.penance_background_claim74("discard") then return end

		local token = state.token
        local perf74,started74,mode74
        if type(mod.penance_background_start74)=="function" then perf74,started74,mode74=mod.penance_background_start74() end

		state.started = true
		state.fetch_attempts = state.fetch_attempts + 1

		local pa=type(get_mod)=="function" and get_mod("PenanceAdvisor") or nil
        local builder=pa and pa:is_enabled() and pa.smart_penance_preset_builder
        local reused=false
        if builder and type(builder.inventory_witness75)=="function" then
            local ok,qualified=pcall(builder.inventory_witness75,character_id,gear_service)
            reused=ok and qualified==true
        end
        if not reused and type(gear_service.invalidate_gear_cache)=="function" then gear_service:invalidate_gear_cache()
        elseif reused and mod._bi_performance74 then mod._bi_performance74.discard_native_cache_reuse75=(mod._bi_performance74.discard_native_cache_reuse75 or 0)+1 end

		info(mod, string.format("Starting inventory scan attempt %d.", state.fetch_attempts))
		local fetch_promise, fetch_error, valid75, owner75 = fetch_inventory_promise(gear_service, character_id, mod, token)
        if type(mod.penance_background_end74)=="function" then mod.penance_background_end74(perf74,"discard",started74,mode74) end

		if not fetch_promise then
			state.started = false
			state.elapsed = 0
			state.scheduled = state.fetch_attempts < AUTOMATIC_DISCARD_MAX_FETCH_ATTEMPTS
			info(mod, "Inventory scan could not start; scheduling a bounded retry. Reason: " .. error_text(fetch_error))
			return
		end

        local continuation = fetch_promise:next(function(items)
            return mod.background_process75("discard",valid75,function(tick)
                local protection,why=protection_snapshot(character_id)
                if not protection then error(why) end
                local accept
                if mod:get("automatic_curio_godroll_enabled")==true and mod:get("automatic_curio_godroll_cleanup_weaker_copies")==true then
                    accept=function(item) return allow_generic_auto_discard146(mod,item) end
                end
                if type(dependencies.candidates_from_items_detailed)~="function" then error("DISCARD_POLICY_UNKNOWN75") end
                local candidates,errors,first=dependencies.candidates_from_items_detailed(mod,items,protection.equipped_gear_ids,nil,protection.favorite_gear_ids,tick,accept)
                return {candidates=candidates,errors=errors,first=first}
            end)
        end):next(function(result)
            if not valid75() then error("DISCARD_CLASSIFICATION_STALE75") end
            state.scheduled=false
            local candidates,excluded_errors,first_error=result.candidates,result.errors,result.first

			if excluded_errors > 0 then
				info(mod, string.format("Safety-excluded %d unreadable item(s). First error: %s", excluded_errors, error_text(first_error)))
			end

			info(mod, string.format("Inventory scan found %d eligible candidate(s).", #candidates))

			state.started = false

			if #candidates > 0 then
				local presented = present(mod, token, character_id, candidates)

				if not presented then
					state.elapsed = 0
					state.scheduled = state.fetch_attempts < AUTOMATIC_DISCARD_MAX_FETCH_ATTEMPTS
				end
			elseif type(dependencies.show_no_candidates_notification) == "function" then
				local displayed = dependencies.show_no_candidates_notification(mod)
				info(mod, displayed and "Displayed the no-eligible-items notification." or "Suppressed the no-eligible-items notification.")
			end
		end)

		if continuation and type(continuation.catch) == "function" then
			continuation:catch(function(error_value)
				info(mod, "Inventory scan failed; scheduling a bounded retry. Reason: " .. error_text(error_value))
				if state.token == token then
					state.started = false
					state.elapsed = 0
					state.scheduled = state.fetch_attempts < AUTOMATIC_DISCARD_MAX_FETCH_ATTEMPTS
				end

				return error_value
			end)
		end
	end

	function automatic:needs_update(mod)
		return state.scheduled
			or state.started
			or state.read_inflight
			or state.delete_inflight
			or state.hub_character_id ~= nil
			or self._transaction:active_owner() == "automatic"
			or enabled(mod) and is_morningstar()
	end

	return automatic
end

return AutomaticDiscard
