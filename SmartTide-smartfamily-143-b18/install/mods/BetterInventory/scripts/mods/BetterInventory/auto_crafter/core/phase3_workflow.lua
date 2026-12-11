local Phase3Workflow = {}

function Phase3Workflow.install(self, services)
	local candidate_matches_stat_targets = services.candidate_matches_stat_targets
	local candidate_stat = services.candidate_stat
	local candidate_stat_target_distance = services.candidate_stat_target_distance
	local estimated_fodder_xp = services.estimated_fodder_xp
	local extraction_contains_all = services.extraction_contains_all
	local fast_upgrade_pending = services.fast_upgrade_pending
	local find_item = services.find_item
	local mastery_claims_converged = services.mastery_claims_converged
	local mastery_level_target_xp = services.mastery_level_target_xp
	local mastery_poll_delay = services.mastery_poll_delay
	local mastery_summary = services.mastery_summary
	local mastery_target_reached = services.mastery_target_reached
	local operation_report = services.operation_report
	local pending_deferred_count = services.pending_deferred_count
	local pending_fodder_reaches_target = services.pending_fodder_reaches_target
	local remove_snapshot_gear = services.remove_snapshot_gear
	local setting = services.setting
	local PHASE3_FODDER_BATCH_SIZE = services.constants.PHASE3_FODDER_BATCH_SIZE
	local Economy = services.mastery_economy
    local Reserve124 = get_mod("BetterInventory"):io_dofile(
        "BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124")
    local RESERVE_FLOOR = Reserve124.floor()
	local function live_rules(self)
		local backend = self and self._backend
		if not backend or type(backend.mastery_sacrifice_rules) ~= "function" then
			return nil, "mastery_native_rule_adapter_missing"
		end
		return backend:mastery_sacrifice_rules()
	end
	local function wallet_values(snapshot)
		local currencies = snapshot and snapshot.wallets and snapshot.wallets.currencies
		if type(currencies) ~= "table" then return nil end
		return {credits=tonumber(currencies.credits and currencies.credits.amount),
			plasteel=tonumber(currencies.plasteel and currencies.plasteel.amount),
			diamantine=tonumber(currencies.diamantine and currencies.diamantine.amount)}
	end
	local function search_fodder_mode(phase3)
		return phase3 and phase3.target_candidate == nil and phase3.search_fodder_mode or nil
	end
	local function process_without_target(phase3)
		return search_fodder_mode(phase3) ~= nil
	end
	local function phase3_mastery_id(phase3)
		return phase3 and (phase3.target_candidate and phase3.target_candidate.mastery_id or phase3.search_fodder_mastery_id)
	end
    -- Source is never a protection verdict. Auto-purchased fodder retains the
    -- existing run ownership path; manual/mission/gift items require an exact-Mk
    -- GodrollStore verdict FROM A FRESH BACKEND PROFILE READ each time.
    local function approved_fodder(phase3, id, verified)
        -- When the authoritative protection adapter is present it vets ALL
        -- origins, including the current automatic purchase. Purchase flags
        -- are not a substitute for a verified non-GodRoll verdict.
        if type(verified)=="table" then return verified[tostring(id)]==true end
        -- Compatibility for existing offline backends that lack this adapter:
        -- they may only use the pre-existing, run-owned purchase path.
        return phase3 and phase3.purchased_spare_ids
            and phase3.purchased_spare_ids[id]==true or false
    end
    local function with_current_verified(self, phase3, snapshot, generation, callback)
        local backend=self and self._backend
        if not backend or type(backend.verified_owned_spares146)~="function" then
            return callback(nil)
        end
        return backend:verified_owned_spares146(snapshot):next(function(verified)
            if self._generation~=generation or self._phase3~=phase3 or not phase3.running then return false end
            if type(verified)~="table" then
                -- If any candidate came from non-session inventory, a missing
                -- profile/gear verdict means STOP, never fall back to a mutation.
                if phase3.owned_fodder_added146 then
                    self:_operation_failed(generation,"HOTFIX146: owned fodder protection readback unavailable")
                    return false
                end
                verified={}
            end
            return callback(verified)
        end):catch(function(err)
            self:_operation_failed(generation,"HOTFIX146: owned fodder revalidation failed: "..tostring(err))
            return false
        end)
    end

	local function release_search_fallback(phase3, target)
		local candidate = phase3 and phase3.fallback_candidate

		if not candidate then
			return
		end

		phase3.fallback_candidate = nil

		if target and candidate.gear_id == target.gear_id then
			return
		end

		if candidate.gear_id and phase3.purchased_spare_ids and phase3.purchased_spare_ids[candidate.gear_id] then
			phase3.deferred_candidates[#phase3.deferred_candidates + 1] = candidate

			return candidate
		end
	end
	local function forget_purchased_spares(phase3, gear_ids)
		if not phase3 or type(gear_ids) ~= "table" or #gear_ids == 0 then
			return
		end

		local removed = {}

		for _, gear_id in ipairs(gear_ids) do
			removed[gear_id] = true
		end

		if type(phase3.purchased_spares) == "table" then
			local retained = {}

			for _, candidate in ipairs(phase3.purchased_spares) do
				if candidate and not removed[candidate.gear_id] then
					retained[#retained + 1] = candidate
				end
			end

			phase3.purchased_spares = retained
		end

		for gear_id in pairs(removed) do
			if phase3.purchased_spare_ids then
				phase3.purchased_spare_ids[gear_id] = nil
			end
		end
	end
	local function finish_after_deferred_processing(current)
		local mode = search_fodder_mode(self._phase3)

		if mode == "terminal" then
			local phase3 = self._phase3
			local search = self._search

			phase3.current = current or phase3.current
			if search then
				search.best = nil
				search.result = nil
			end
			operation_report("phase3_no_target_cleanup_complete", {
				current = phase3.current,
				fodder_count = phase3.fodder_count,
				reason = phase3.search_fodder_stop_reason,
			})
			self:_stop_search(phase3.search_fodder_stop_reason)

			return true
		end

		if mode == "rolling" then
			local phase3 = self._phase3

			phase3.current = current or phase3.current
			phase3.cleanup_started = false
			phase3.deferred_batch = nil
			phase3.deferred_candidates = {}
			phase3.deferred_index = 1
			phase3.search_fodder_mastery_id = nil
			phase3.search_fodder_mode = nil
			phase3.search_fodder_stop_reason = nil
			operation_report("phase3_search_fodder_drain_complete", {
				current = phase3.current,
				fodder_count = phase3.fodder_count,
			})

			return self:_purchase_search_step(self._generation)
		end

		return self:_phase3_finish(current)
	end

	function self:_phase3_finish(current)
		local phase3 = self._phase3
		local search = self._search
		local target = phase3 and phase3.target_candidate
		local item = target and find_item(self._snapshot and self._snapshot.gear and self._snapshot.gear.items, target.gear_id)

		if not phase3 or not phase3.running or not target or not search then
			return false
		end

		phase3.current = current or phase3.current

		if mastery_target_reached(phase3.current) and not mastery_claims_converged(phase3.current) then
			if not phase3.current_data then
				self:_operation_failed(self._generation, "mastery level 20 reached but raw state is unavailable for missing tier claims")

				return false
			end

			return self:_phase3_sync_projected(self._generation)
		end

		local target_matches = candidate_matches_stat_targets(item, search.dump_stat, search.target_dump, search.custom_stat_targets, search.dump_stat_identity, search.dump_comparison)
		local fallback_distance = search.fallback_accepted and candidate_stat_target_distance(item, search.dump_stat, search.target_dump, search.custom_stat_targets, search.dump_stat_identity) or nil
		local fallback_matches = fallback_distance ~= nil and fallback_distance ~= math.huge and fallback_distance == search.fallback_target_distance

		if not item or item.available ~= true or item.parent_pattern ~= target.mastery_id or not target_matches and not fallback_matches then
			self:_operation_failed(self._generation, search.custom_stats_enabled and "Phase 3 target failed authoritative family or custom-stat reconciliation" or "Phase 3 target failed authoritative family or dump-stat reconciliation")

			return false
		end

		phase3.running = false
		search.running = false
		search.result = phase3.target_candidate
		self._phase = "phase3_complete"
		operation_report("phase3_complete", {
			candidate = phase3.target_candidate,
			current = phase3.current,
			fodder_count = phase3.fodder_count,
			search = search,
		})
		operation_report("phase3_timing_summary", {
			current = phase3.current,
			timings = self._operation_timings,
		})
		self:_start_phase4(phase3.target_candidate)

		return true
	end

	function self:_phase3_discard_deferred(generation, current)
		local phase3 = self._phase3
		local backend = self._backend

		if not phase3 or not phase3.running or (not phase3.target_candidate and not process_without_target(phase3)) then
			return false
		end

		if phase3.cleanup_started then
			return false
		end

		phase3.cleanup_started = true
		self._phase = "phase3_deferred_cleanup_preflight"

		return self:_refresh_after_operation(generation, function (snapshot)
			local target = phase3.target_candidate
			local mastery_id = phase3_mastery_id(phase3)
			local queue = phase3.deferred_candidates or {}
			local cleanup_candidates = search_fodder_mode(phase3) == "rolling" and queue or phase3.purchased_spares or queue
			local gear_ids = {}
			local included = {}

			for _, queued in ipairs(cleanup_candidates) do
				local item = queued and find_item(snapshot and snapshot.gear and snapshot.gear.items, queued.gear_id)

				if item and not included[item.gear_id] then
					if item.available ~= true or item.favorited == true or item.equipped == true or (target and item.gear_id == target.gear_id) or item.parent_pattern ~= mastery_id then
						if target and item.gear_id == target.gear_id then
							included[item.gear_id] = true
						else
							self:_operation_failed(generation, "run-owned spare cleanup failed authoritative family protection")

							return
						end
					else
						included[item.gear_id] = true
						gear_ids[#gear_ids + 1] = item.gear_id
					end
				end
			end

			if #gear_ids == 0 then
				phase3.deferred_index = #queue + 1
				finish_after_deferred_processing(current)

				return
			end

			if not backend or type(backend.discard_items) ~= "function" then
				self:_operation_failed(generation, "deferred weapon discard adapter unavailable")

				return
			end

			self:_dispatch_operation(generation, "phase3_deferred_cleanup", function ()
				return backend:discard_items(gear_ids)
			end, function ()
				self:_refresh_after_operation(generation, function (updated_snapshot)
					for _, gear_id in ipairs(gear_ids) do
						if find_item(updated_snapshot and updated_snapshot.gear and updated_snapshot.gear.items, gear_id) then
							self:_operation_failed(generation, "deferred weapon discard was not confirmed by authoritative inventory")

							return
						end
					end

					forget_purchased_spares(phase3, gear_ids)
					phase3.deferred_index = #queue + 1
					operation_report("phase3_deferred_cleanup_complete", {
						count = #gear_ids,
						current = current,
					})
					finish_after_deferred_processing(current)
				end)
			end)
		end)
	end

	function self:_phase3_process_deferred(generation, current)
		local phase3 = self._phase3

		if not phase3 or not phase3.running or (not phase3.target_candidate and not process_without_target(phase3)) then
			return false
		end

		if fast_upgrade_pending(phase3) then
			phase3.fast_purchase_paused = true
			self._phase = "phase3_fast_upgrade_wait"
			self:_phase3_pump_fast_upgrades(generation)

			return true
		end

		if mastery_target_reached(current) and phase3.projected_xp_pending then
			return self:_phase3_sync_projected(generation)
		elseif mastery_target_reached(current) then
			return self:_phase3_discard_deferred(generation, current)
		end

		local queue = phase3.deferred_candidates or {}

		if queue[phase3.deferred_index or 1] then
			return self:_phase3_start_deferred_batch(generation)
		end

		if process_without_target(phase3) then
			return finish_after_deferred_processing(current)
		end

		return self:_purchase_search_step(generation)
	end

	function self:_phase3_extract_deferred_batch(generation)
		local phase3 = self._phase3
		local backend = self._backend
		local batch = phase3 and phase3.deferred_batch

		if not phase3 or not phase3.running or not batch or #batch.gear_ids == 0 or not backend or type(backend.extract_weapon_mastery) ~= "function" then
			self:_operation_failed(generation, "deferred mastery extraction batch became invalid")

			return false
		end

		return self:_refresh_after_operation(generation, function (snapshot)
            return with_current_verified(self,phase3,snapshot,generation,function(verified)
			local rules,why=live_rules(self)
			if not rules then
				self:_operation_failed(generation,"HOTFIX123: native Mastery rules unavailable "..tostring(why))
				return
			end
			for _, gear_id in ipairs(batch.gear_ids) do
				local fodder=find_item(snapshot and snapshot.gear and snapshot.gear.items,gear_id)
				if not fodder or fodder.parent_pattern~=batch.mastery_id
					or fodder.available~=true or fodder.equipped==true or fodder.favorited==true
					or not approved_fodder(phase3,gear_id,verified)
					or (tonumber(fodder.rarity) or 0)<rules.min_rarity
					or (tonumber(fodder.expertise_level) or -1)<rules.min_expertise then
					self:_operation_failed(generation, "HOTFIX123: deferred batch failed native rarity/expertise/family/run ownership")
					return
				end
			end
			return self:_dispatch_operation(generation, "mastery_sacrifice_batch", function ()
				return backend:extract_weapon_mastery(batch.mastery_id, batch.gear_ids)
		end, function (result)
			local amount = tonumber(result and result.amount) or 0

			if amount <= 0 or not extraction_contains_all(result and result.gear_ids, batch.gear_ids) then
				self:_operation_failed(generation, "batched mastery extraction did not confirm every fodder item")

				return
			end

			local projected = type(backend.project_mastery) == "function" and backend:project_mastery(phase3.current_data, amount) or nil
			local current = mastery_summary(projected)

			if not projected or not current or current.current_xp == nil or current.mastery_level == nil then
				self:_operation_failed(generation, "local mastery projection failed after batched extraction")

				return
			end

			remove_snapshot_gear(self._snapshot, batch.gear_ids)
			forget_purchased_spares(phase3, batch.gear_ids)
			phase3.current = current
			phase3.current_data = projected
			phase3.projected_xp_pending = true
			phase3.fodder_count = phase3.fodder_count + #batch.gear_ids
			phase3.deferred_index = batch.queue_end + 1
			phase3.deferred_batch = nil
			operation_report("phase3_fodder_batch_complete", {
				amount = amount,
				count = #batch.gear_ids,
				current = current,
				fodder_count = phase3.fodder_count,
			})

			if mastery_target_reached(current) then
				self:_phase3_sync_projected(generation)
			elseif process_without_target(phase3) then
				self:_phase3_process_deferred(generation, current)
			else
				self:_purchase_search_step(generation)
			end
		end)
            end) -- fresh exact-Mk and profile protection
		end)
	end

	-- HOTFIX146: Only upgrade JIT-verified eligible fodder, one step at a
	-- time, after a live-native cost and wallet preflight. Do not guess rarity.
	function self:_phase3_upgrade_deferred_batch(generation)
		local phase3 = self._phase3
		local backend = self._backend
		local batch = phase3 and phase3.deferred_batch
		if not phase3 or not phase3.running or not batch then return false end
		local planned = batch.items[batch.upgrade_index]
		if not planned then return self:_phase3_extract_deferred_batch(generation) end
		local rules,why=live_rules(self)
		if not rules then
			self:_operation_failed(generation, "mastery rules unavailable during upgrade: "..tostring(why))
			return false
		end
		if not backend or type(backend.upgrade_weapon_rarity)~="function" then
			self:_operation_failed(generation,"native rarity-upgrade adapter unavailable")
			return false
		end
		return self:_refresh_after_operation(generation,function(snapshot)
            return with_current_verified(self,phase3,snapshot,generation,function(verified)
			local actual=find_item(snapshot and snapshot.gear and snapshot.gear.items,planned.gear_id)
			if not actual or actual.available~=true or actual.equipped==true or actual.favorited==true
				or actual.parent_pattern~=batch.mastery_id
                or not approved_fodder(phase3,planned.gear_id,verified)
				or not tonumber(actual.rarity) or not tonumber(actual.expertise_level)
				or actual.expertise_level<rules.min_expertise then
				self:_operation_failed(generation,"mastery fodder lost authoritative protection/eligibility")
				return
			end
			local before=tonumber(actual.rarity)
			if before>=rules.min_rarity then
				batch.upgrade_index=batch.upgrade_index+1
				return self:_phase3_upgrade_deferred_batch(generation)
			end
			local wallet=wallet_values(snapshot)
			local crafting=snapshot and snapshot.crafting_costs and snapshot.crafting_costs.weapon
			local cost,reason=Economy.rarity_path_cost(crafting,before,rules.min_rarity,actual.base_item_level)
			local score=cost and Economy.currency_weighted_score(1,cost,wallet,RESERVE_FLOOR)
			if not score then
				self:_operation_failed(generation,"mastery JIT upgrade quote or wallet reserve unavailable: "..tostring(reason))
				return
			end
			return self:_dispatch_operation(generation,"mastery_upgrade_batch_item",function()
				return backend:upgrade_weapon_rarity(planned.gear_id)
			end,function()
				self:_refresh_after_operation(generation,function(updated)
					local confirmed=find_item(updated and updated.gear and updated.gear.items,planned.gear_id)
					local now=confirmed and tonumber(confirmed.rarity)
					if not now or now<=before then
						self:_operation_failed(generation,"mastery JIT rarity POST unconfirmed by fresh gear")
						return
					end
					planned.rarity=now
					if now>=rules.min_rarity then batch.upgrade_index=batch.upgrade_index+1 end
					return self:_phase3_upgrade_deferred_batch(generation)
				end)
			end)
            end) -- fresh exact-Mk and profile protection
		end,"runtime")
	end

	function self:_phase3_start_deferred_batch(generation)
		local phase3 = self._phase3
		local mastery_id = phase3_mastery_id(phase3)
		if not phase3 or not phase3.running or not mastery_id or not phase3.current_data or phase3.deferred_batch then
			return false
		end
		return self:_refresh_after_operation(generation,function(snapshot)
            return with_current_verified(self,phase3,snapshot,generation,function(verified)
			local rules,why=live_rules(self)
			local wallet=wallet_values(snapshot)
			local weapon_costs=snapshot and snapshot.crafting_costs and snapshot.crafting_costs.weapon
			if not rules or not wallet or not weapon_costs then
				self:_operation_failed(generation,"deferred Mastery optimizer requires native rules, wallets and costs: "..tostring(why))
				return
			end
			local queue=phase3.deferred_candidates or {}
			local first=phase3.deferred_index or 1
			local target_id=phase3.target_candidate and phase3.target_candidate.gear_id
			local target_xp=mastery_level_target_xp(phase3.current_data,20)
			local current_xp=tonumber(phase3.current and phase3.current.current_xp)
			if not target_xp or not current_xp or current_xp>=target_xp then
				self:_operation_failed(generation,"Mastery optimizer target XP or current XP unverified")
				return
			end
			local amount_needed=target_xp-current_xp
			local candidates,map={},{}
			for index=first,#queue do
				local candidate=queue[index]
				local item=candidate and find_item(snapshot.gear and snapshot.gear.items,candidate.gear_id)
				if not item or item.available~=true or item.favorited==true or item.equipped==true
					or (target_id and item.gear_id==target_id) or item.parent_pattern~=mastery_id
					or not approved_fodder(phase3,item.gear_id,verified) then
					self:_operation_failed(generation,"deferred optimizer rejected non-owned or protected item")
					return
				end
				if map[item.gear_id] then
					self:_operation_failed(generation,"duplicate gear id in deferred fodder queue")
					return
				end
				map[item.gear_id]=candidate
				candidates[#candidates+1]=item
			end
			local ranked=Economy.rank_fodder(candidates,rules,wallet,RESERVE_FLOOR,weapon_costs,amount_needed,mastery_id)
			if #ranked == 0 then
				self:_operation_failed(generation,"no deferred fodder has verified affordable native upgrade path")
				return
			end
			-- Valid economical fodder first. Unaffordable or incomplete entries
			-- stay in the queue untouched for a future read-only reconciliation.
			local ordered,selected={},{}
			for _,entry in ipairs(ranked) do
				ordered[#ordered+1]=map[entry.item.gear_id]
				selected[entry.item.gear_id]=true
			end
			for _,candidate in ipairs(queue) do
				if candidate and map[candidate.gear_id] and not selected[candidate.gear_id] then
					ordered[#ordered+1]=candidate
				end
			end
			for offset,candidate in ipairs(ordered) do queue[first+offset-1]=candidate end
			local items,gear_ids={},{}
			local spent=Economy.zero_cost()
			local projected_xp=current_xp
			for index=first,math.min(#queue,first+PHASE3_FODDER_BATCH_SIZE-1) do
				local entry=ranked[index-first+1]
				if not entry then break end
				local total=Economy.add_cost(spent,entry.cost)
				local affordable=total and Economy.currency_weighted_score(1,total,wallet,RESERVE_FLOOR)
				if not affordable then break end
				spent=total
				items[#items+1]=entry.item
				gear_ids[#gear_ids+1]=entry.item.gear_id
				projected_xp=projected_xp+entry.xp
				if projected_xp>=target_xp then break end
			end
			if #gear_ids==0 then
				self:_operation_failed(generation,"no economical Mastery fodder fits live reserve")
				return
			end
			phase3.deferred_batch={gear_ids=gear_ids,items=items,mastery_id=mastery_id,
				queue_end=first+#gear_ids-1,upgrade_index=1}
			self._phase="phase3_deferred_batch_upgrade"
			operation_report("SMARTMASTERY123",{kind="jit_batch",count=#gear_ids,
				min_rarity=rules.min_rarity,projected_xp=projected_xp,
				plasteel=spent.plasteel,diamantine=spent.diamantine,credits=spent.credits})
			return self:_phase3_upgrade_deferred_batch(generation)
            end) -- fresh exact-Mk and profile protection
		end,"runtime")
	end

	function self:_phase3_sync_projected(generation)
		local phase3 = self._phase3
		local backend = self._backend
		local projected_data = phase3 and phase3.current_data
		local projected = mastery_summary(projected_data)

		if not phase3 or not phase3.running or not projected_data or not mastery_target_reached(projected) then
			self:_operation_failed(generation, "projected mastery level 20 state became unavailable before final claim")

			return false
		end

		if self._mastery and self._mastery.running then
			self:_operation_failed(generation, "projected mastery claim collided with an active mastery operation")

			return false
		end

		if not backend or type(backend.claim_mastery_levels) ~= "function" then
			self:_operation_failed(generation, "projected mastery claim adapter unavailable")

			return false
		end

		self._mastery = {
			before = phase3.authoritative_current or projected,
			expected_xp = projected.current_xp,
			mastery_id = projected.mastery_id or phase3_mastery_id(phase3),
			on_complete = function (current)
				local active = self._phase3

				self._mastery = nil

				if not active or not active.running then
					return
				end

				active.current = current
				active.current_data = nil
				active.projected_xp_pending = false

				if active.defer_bad_processing and (active.target_candidate or process_without_target(active)) then
					self:_phase3_discard_deferred(generation, current)
				else
					self:_phase3_finish(current)
				end
			end,
			phase3 = true,
			claim_retries = 0,
			running = true,
		}
		self._phase = "phase3_mastery_claim"

		return self:_dispatch_operation(generation, "mastery_claim", function ()
			return backend:claim_mastery_levels(projected_data, 0)
		end, function (result)
			if self:_complete_mastery_sync(generation, mastery_summary(result), "claim_result") then
				return
			end

			self._mastery_poll_elapsed = 0
			self._mastery_poll_attempts = 0
			self._mastery_poll_wait = mastery_poll_delay(0)
			self._phase = "mastery_sync_wait"
			operation_report("mastery_sync_started", {
				expected_xp = projected.current_xp,
			})
		end)
	end

	function self:_phase3_start_fodder(generation, candidate)
		local phase3 = self._phase3

		if not phase3 or not phase3.running or not candidate or not candidate.gear_id or not candidate.mastery_id then
			self:_operation_failed(generation, "Phase 3 fodder candidate is missing gear or mastery identity")

			return false
		end

		if self._operation_inflight or self._mastery and self._mastery.running then
			return false
		end

		self._mastery = {
			candidate = candidate,
			claim_retries = 0,
			gear_id = candidate.gear_id,
			mastery_id = candidate.mastery_id,
			on_complete = function (current)
				local active_phase3 = self._phase3

				if not active_phase3 or not active_phase3.running then
					return
				end

				active_phase3.fodder_count = active_phase3.fodder_count + 1
				active_phase3.current = current
				operation_report("phase3_fodder_complete", {
					candidate = candidate,
					current = current,
					fodder_count = active_phase3.fodder_count,
				})
				self._mastery = nil

				if active_phase3.defer_bad_processing and active_phase3.target_candidate then
					self:_phase3_process_deferred(generation, current)
				elseif active_phase3.target_candidate and mastery_target_reached(current) then
					self:_phase3_sync_projected(generation)
				else
					self:_purchase_search_step(generation)
				end
			end,
			phase3 = true,
			running = true,
		}
		self._phase = "phase3_fodder_preflight"
		operation_report("phase3_fodder_started", {
			candidate = candidate,
			current = phase3.current,
		})

		local refreshed = self:_refresh_after_operation(generation, function (snapshot)
			self:_mastery_after_refresh(generation, snapshot)
		end)

		if not refreshed then
			if generation == self._generation and phase3.running then
				self:_operation_failed(generation, "Phase 3 fodder authoritative refresh could not start")
			end
		end

		return refreshed
	end

	function self:_phase3_check_mastery(generation, candidate)
		local phase3 = self._phase3
		local target = phase3 and (phase3.target_candidate or candidate)
		local mastery_id = target and target.mastery_id or phase3_mastery_id(phase3)
		local backend = self._backend

		if not phase3 or not phase3.running or not target or not mastery_id then
			self:_operation_failed(generation, "Phase 3 mastery target identity is missing")

			return false
		end

		if not backend or type(backend.get_mastery_by_pattern) ~= "function" then
			self:_operation_failed(generation, "Phase 3 mastery read adapter is unavailable")

			return false
		end

		local function handle_mastery(data)
			local current = mastery_summary(data)
			local candidate_is_target = phase3.target_candidate and candidate and phase3.target_candidate.gear_id == candidate.gear_id

			if not current or current.mastery_level == nil then
				self:_operation_failed(generation, "Phase 3 authoritative mastery response omitted level data")

				return
			end

			phase3.current = current
			phase3.current_data = data
			if not phase3.projected_xp_pending then
				phase3.authoritative_current = current
			end
			operation_report("phase3_mastery_check_complete", {
				candidate = candidate,
				current = current,
			})

            if phase3.defer_bad_processing and phase3.target_candidate
              and not phase3.owned_reconciled146 and not mastery_target_reached(current) then
                phase3.owned_reconciled146=true
                return self:_refresh_after_operation(generation,function(snapshot)
                    return with_current_verified(self,phase3,snapshot,generation,function(approved)
                        local existing={}
                        for _,queued in ipairs(phase3.deferred_candidates or {}) do
                            if queued and queued.gear_id then existing[tostring(queued.gear_id)]=true end
                        end
                        local count=0
                        for _,item in ipairs(snapshot and snapshot.gear and snapshot.gear.items or {}) do
                            local id=item and item.gear_id and tostring(item.gear_id)
                            if id and approved[id]==true and not existing[id]
                              and item.available==true and item.parent_pattern==mastery_id
                              and id~=tostring(phase3.target_candidate.gear_id)
                              and item.favorite_known==true and item.favorited==false
                              and item.equipped_known==true and item.equipped==false then
                                phase3.deferred_candidates[#phase3.deferred_candidates+1]=item
                                existing[id]=true
                                count=count+1
                            end
                        end
                        if count>0 then phase3.owned_fodder_added146=true end
                        operation_report("phase3_owned_fodder_reconciled146",{count=count,origin="authoritative_inventory",mode="source_independent"})
                        return handle_mastery(data)
                    end)
                end)
            end

			if process_without_target(phase3) then
				self:_phase3_process_deferred(generation, current)

				return
			end

			if phase3.defer_bad_processing and phase3.target_candidate and candidate and not candidate_is_target then
				phase3.deferred_candidates[#phase3.deferred_candidates + 1] = candidate
				local projection_reaches_target, projected_xp = pending_fodder_reaches_target(phase3)
				operation_report("phase3_pending_fodder_projected", {
					count = pending_deferred_count(phase3),
					expected_xp = projected_xp,
				})

				if mastery_target_reached(current) then
					self:_phase3_discard_deferred(generation, current)
				elseif projection_reaches_target or pending_deferred_count(phase3) >= PHASE3_FODDER_BATCH_SIZE then
					self:_phase3_process_deferred(generation, current)
				else
					self:_purchase_search_step(generation)
				end
			elseif phase3.defer_bad_processing and phase3.target_candidate then
				self:_phase3_process_deferred(generation, current)
			elseif phase3.target_candidate and mastery_target_reached(current) then
				if phase3.projected_xp_pending then
					self:_phase3_sync_projected(generation)
				else
					self:_phase3_finish(current)
				end
			elseif candidate and not candidate_is_target and not mastery_target_reached(current) then
				if setting("auto_crafter_best_candidate_fallback", true) == true then
					local reserved = phase3.fallback_candidate

					if not reserved then
						phase3.fallback_candidate = candidate
						self:_purchase_search_step(generation)
					elseif self:_candidate_is_better(candidate, reserved) then
						phase3.fallback_candidate = candidate
						self:_phase3_start_fodder(generation, reserved)
					else
						self:_phase3_start_fodder(generation, candidate)
					end
				else
					if self._search and self._search.best == candidate then
						self._search.best = nil
					end

					self:_phase3_start_fodder(generation, candidate)
				end
			elseif phase3.target_candidate and phase3.fallback_candidate and not mastery_target_reached(current) then
				local fallback_candidate = phase3.fallback_candidate

				phase3.fallback_candidate = nil
				self:_phase3_start_fodder(generation, fallback_candidate)
			else
				self:_purchase_search_step(generation)
			end
		end

		if phase3.current_data then
			handle_mastery(phase3.current_data)

			return true
		end

		return self:_dispatch_operation(generation, "phase3_mastery_check", function ()
			return backend:get_mastery_by_pattern(mastery_id)
		end, handle_mastery)
	end

	function self:_phase3_process_search_fodder(generation, mode, reason)
		local phase3 = self._phase3

		if not phase3 or not phase3.running or phase3.target_candidate or not phase3.defer_bad_processing or mode ~= "rolling" and mode ~= "terminal" then
			return false
		end

		if mode == "terminal" then
			release_search_fallback(phase3)
		end

		local queue = phase3.deferred_candidates or {}
		local candidate = queue[phase3.deferred_index or 1]
		local mastery_id = candidate and (candidate.mastery_id or candidate.parent_pattern)

		if not candidate then
			return false
		end

		if not mastery_id then
			self:_operation_failed(generation, mode == "terminal" and "deferred cleanup candidate omitted mastery identity" or "search fodder candidate omitted mastery identity")

			return true
		end

		phase3.search_fodder_mode = mode
		phase3.search_fodder_mastery_id = mastery_id
		phase3.search_fodder_stop_reason = mode == "terminal" and reason or nil
		self._phase = mode == "terminal" and "phase3_no_target_cleanup" or "phase3_search_fodder_drain"
		local report = { count = pending_deferred_count(phase3) }

		if mode == "terminal" then
			report.reason = reason
		end

		operation_report(mode == "terminal" and "phase3_no_target_cleanup_started" or "phase3_search_fodder_drain_started", report)
		self:_phase3_check_mastery(generation, candidate)

		return true
	end

	function self:_accept_exact_candidate(generation, candidate, source)
		local search = self._search
		local backend = self._backend

		if not search or not search.running or not candidate or not candidate.gear_id then
			return false
		end

		candidate.dump_stat = candidate_stat(candidate, search.dump_stat, search.dump_stat_identity)
		candidate.dump_stat_id = search.dump_stat
		candidate.dump_stat_label = search.dump_stat_identity and search.dump_stat_identity.display_name_key or candidate.base_stat_labels and candidate.base_stat_labels[search.dump_stat]
		candidate.damage = candidate.potential_damage or candidate_stat(candidate, "damage")
		candidate.exact_match = candidate_matches_stat_targets(candidate, search.dump_stat, search.target_dump, search.custom_stat_targets, search.dump_stat_identity, search.dump_comparison)
		candidate.target_distance = candidate_stat_target_distance(candidate, search.dump_stat, search.target_dump, search.custom_stat_targets, search.dump_stat_identity)

		if not candidate.exact_match then
			return false
		end

		local function continue_exact_match()
			local phase3 = self._phase3
			local reserved = phase3 and phase3.defer_bad_processing and release_search_fallback(phase3, candidate) or nil

			-- During a rolling pre-target search the best fallback is the only
			-- purchased miss kept out of the fodder queue. An exact match makes
			-- that reservation unnecessary, so release it before Phase 3 starts.
			if reserved then
				operation_report("phase3_fallback_candidate_released", {
					candidate = reserved,
					count = pending_deferred_count(phase3),
				})
			end

			search.result = candidate
			search.last = candidate
			search.best = candidate

			if phase3 and phase3.running then
				phase3.target_candidate = candidate
			end

			self._phase = "search_complete"
			operation_report("purchase_search_complete", {
				candidate = candidate,
				reused_inventory = source == "inventory",
				search = search,
			})

			if phase3 and phase3.running then
				self:_phase3_check_mastery(generation, candidate)
			else
				self:_start_phase4(candidate)
			end
		end

		if source == "inventory" then
			operation_report("inventory_base_selected", {
				candidate = candidate,
			})
		end

		if search.favorite_result and candidate.favorited ~= true then
			if not backend or type(backend.favorite_item) ~= "function" then
				self:_operation_failed(generation, "favorite adapter unavailable")
				return false
			end

			return self:_dispatch_operation(generation, "favorite", function ()
				return backend:favorite_item(candidate.gear_id)
			end, function ()
				candidate.favorited = true
				candidate.favorite_known = true
				operation_report("candidate_favorited", {
					candidate = candidate,
				})
				continue_exact_match()
			end)
		end

		continue_exact_match()

		return true
	end

	function self:_accept_fallback_candidate(generation, candidate, reason)
		local search = self._search
		local backend = self._backend

		if not search or not search.running or not candidate or not candidate.gear_id or candidate.available ~= true then
			return false
		end

		candidate.dump_stat = candidate_stat(candidate, search.dump_stat, search.dump_stat_identity)
		candidate.dump_stat_id = search.dump_stat
		candidate.dump_stat_label = search.dump_stat_identity and search.dump_stat_identity.display_name_key or candidate.base_stat_labels and candidate.base_stat_labels[search.dump_stat]
		candidate.damage = candidate.potential_damage or candidate_stat(candidate, "damage")
		candidate.exact_match = false
		candidate.target_distance = candidate_stat_target_distance(candidate, search.dump_stat, search.target_dump, search.custom_stat_targets, search.dump_stat_identity)

		if candidate.target_distance == math.huge then
			return false
		end

		local function continue_fallback()
			search.result = candidate
			search.last = candidate
			search.best = candidate
			search.fallback_accepted = true
			search.fallback_reason = reason
			search.fallback_target_distance = candidate.target_distance

			local phase3 = self._phase3
			if phase3 and phase3.running then
				local retained = {}
				for _, deferred in ipairs(phase3.deferred_candidates or {}) do
					if deferred and deferred.gear_id ~= candidate.gear_id then
						retained[#retained + 1] = deferred
					end
				end
				phase3.deferred_candidates = retained
				phase3.deferred_index = 1
				phase3.fallback_candidate = phase3.fallback_candidate and phase3.fallback_candidate.gear_id ~= candidate.gear_id and phase3.fallback_candidate or nil
				phase3.target_candidate = candidate
				phase3.target_distance = candidate.target_distance
			end

			self._phase = "search_fallback_selected"
			operation_report("purchase_search_fallback_selected", {
				candidate = candidate,
				reason = reason,
				search = search,
			})
			operation_report("purchase_search_complete", {
				candidate = candidate,
				fallback = true,
				reason = reason,
				search = search,
			})

			if phase3 and phase3.running then
				self:_phase3_check_mastery(generation, candidate)
			else
				self:_start_phase4(candidate)
			end
		end

		if search.favorite_result and candidate.favorited ~= true then
			if not backend or type(backend.favorite_item) ~= "function" then
				self:_operation_failed(generation, "favorite adapter unavailable")
				return false
			end

			return self:_dispatch_operation(generation, "favorite", function ()
				return backend:favorite_item(candidate.gear_id)
			end, function ()
				candidate.favorited = true
				candidate.favorite_known = true
				operation_report("candidate_favorited", {
					candidate = candidate,
				})
				continue_fallback()
			end)
		end

		continue_fallback()

		return true
	end

	return true
end

return Phase3Workflow
