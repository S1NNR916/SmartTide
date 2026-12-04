-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 1015-1893
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _breed_name = shared._breed_name
    local _dbg_slow = shared._dbg_slow
    local _main_now = shared._main_now
    local _minion_running_action = shared._minion_running_action
    local _now = shared._now
    local _opt = shared._opt
    local _preempt_skull_attack_order = shared._preempt_skull_attack_order
    local mod = shared.mod
    function _target_is_local_player(enemy, player_unit)
    	local session_manager = Managers.state.game_session
    	local gs = session_manager and session_manager:game_session()
    	local spawner = Managers.state.unit_spawner
    	if not gs or not spawner or not enemy or not player_unit then
    		return false
    	end
    	local enemy_id = spawner:game_object_id(enemy)
    	local player_id = spawner:game_object_id(player_unit)
    	if not enemy_id or not player_id or not GameSession.game_object_exists(gs, enemy_id) then
    		return false
    	end
    	if GameSession.has_game_object_field and not GameSession.has_game_object_field(gs, enemy_id, "target_unit_id") then
    		return false
    	end
    	local target_id = GameSession.game_object_field(gs, enemy_id, "target_unit_id")
    	return target_id ~= nil and target_id ~= NetworkConstants.invalid_game_object_id and target_id == player_id
    end

    function _ctx_body()
    	local player, unit = _pet_targeting_context()
    	if not unit then
    		return nil, "no registered local companion owner"
    	end
    	local profile = player:profile()
    	local arch = profile and profile.archetype and profile.archetype.name
    	local kind = arch and ARCHETYPE_KIND[arch]
    	if not kind then
    		if not mod:get("debug_enabled") then
    			return nil, "class has no commandable companion"
    		end
    		return nil, "archetype is '" .. tostring(arch) .. "' (mod supports 'cryptic' and 'adamant')"
    	end
    	local gm = Managers.state.game_mode
    	if not gm then
    		return nil, "no game mode"
    	end
    	if gm.is_social_hub and gm:is_social_hub() then
    		return nil, "social hub"
    	end
    	if gm.is_prologue_hub and gm:is_prologue_hub() then
    		return nil, "prologue hub"
    	end
    	local spawner = ScriptUnit.has_extension(unit, "companion_spawner_system")
    	local companion = spawner and spawner:spawned_unit_lookup(special_rules.cryptic_servo_skull_hack)
    	if not companion and spawner then
    		local units = spawner:companion_units()
    		companion = units and units[1]
    	end
    	-- The live unit is authoritative: a Skitarii can carry any of the three skull
    	-- variants and the archetype table is only the fallback when nothing spawned yet.
    	if companion and ALIVE[companion] then
    		kind = COMPANION_BREED_KIND[_breed_name(companion)] or kind
    	end
    	return { player = player, unit = unit, companion = companion, kind = kind }
    end

    function _ctx()
    	local ok, ctx, why = pcall(_ctx_body)
        mod._sync_decoder_context(ok and ctx or nil)
    	if ok then
    		if ctx then mod._ctx_why=nil else mod._ctx_why=why or "unknown" end
            if mod._pet61_in_gameplay then
                if ctx and ctx.kind then
                    mod._pet61_last_seen_kind = ctx.kind
                    mod._pet61_last_context_reason = nil
                elseif mod._ctx_why then
                    local reason = mod._ctx_why
                    local unsupported = reason == "class has no commandable companion"
                        or (type(reason) == "string" and reason:find("archetype is '", 1, true) == 1)
                    if unsupported or not mod._pet61_last_context_reason then
                        mod._pet61_last_context_reason = reason
                    end
                end
            end
    		return ctx
    	end
    	mod._ctx_why = "ctx error: " .. tostring(ctx)
    	return nil
    end

    -- V0.6.8 / pack V4.3.27: mission-local Data Interrogator telemetry. This is intentionally
    -- always on for the test build and never changes target scoring or server authority.
    function mod._auto_hack_stats_reset()
    	mod._auto_hack_stats = {
    		ticks = 0, no_hack_skull = 0, decoder_system_missing = 0, decoder_map_missing = 0,
    		decoder_checked = 0, decoder_valid = 0, decoder_active_skip = 0, decoder_active_allowed = 0,
    		decoder_disabled = 0, decoder_not_placed = 0, decoder_finished = 0,
    		decoder_no_tag = 0, decoder_not_hack = 0, decoder_query_error = 0, target_found = 0,
    		request_attempts = 0, trigger_attempts = 0, set_tag_attempts = 0,
    		request_accepted = 0, request_rejected = 0, request_errors = 0,
    		own_hack_tag_seen = 0, other_hack_tag_seen = 0, local_tag_upgrade_attempts = 0,
    		forced_requests = 0, hacking_confirmed = 0, player_override_release = 0,
    	}
    	mod._auto_hack_summary_logged = false
    	mod._auto_hack_was_hacking = false
    	mod._auto_hack_last_reject_log_t = -100
    end

    function mod._auto_hack_stat_bump(name, amount)
    	mod._auto_hack_stats = mod._auto_hack_stats or {}
    	mod._auto_hack_stats[name] = (tonumber(mod._auto_hack_stats[name]) or 0) + (amount or 1)
    end

    function mod._auto_hack_log_summary(reason)
    	if mod._auto_hack_summary_logged then return end
    	local st = mod._auto_hack_stats
    	if not st or ((tonumber(st.ticks) or 0) == 0 and (tonumber(st.request_attempts) or 0) == 0) then return end
    	mod._auto_hack_summary_logged = true
    	mod:info(string.format(
    		"SmartPet AUTO-HACK SUMMARY [%s]: ticks=%d no_skull=%d decoder_checked=%d valid=%d active_skip=%d active_allowed=%d disabled=%d not_placed=%d finished=%d no_tag=%d not_hack=%d query_err=%d target_found=%d | request=%d accepted=%d rejected=%d errors=%d trigger=%d set_tag=%d local_upgrade=%d | own_tag=%d other_hack=%d hacking_confirmed=%d forced=%d player_override=%d | decoder_system_missing=%d map_missing=%d",
    		tostring(reason or "mission-exit"), tonumber(st.ticks) or 0, tonumber(st.no_hack_skull) or 0,
    		tonumber(st.decoder_checked) or 0, tonumber(st.decoder_valid) or 0, tonumber(st.decoder_active_skip) or 0,
    		tonumber(st.decoder_active_allowed) or 0, tonumber(st.decoder_disabled) or 0, tonumber(st.decoder_not_placed) or 0,
    		tonumber(st.decoder_finished) or 0, tonumber(st.decoder_no_tag) or 0, tonumber(st.decoder_not_hack) or 0,
    		tonumber(st.decoder_query_error) or 0, tonumber(st.target_found) or 0, tonumber(st.request_attempts) or 0, tonumber(st.request_accepted) or 0,
    		tonumber(st.request_rejected) or 0, tonumber(st.request_errors) or 0, tonumber(st.trigger_attempts) or 0,
    		tonumber(st.set_tag_attempts) or 0, tonumber(st.local_tag_upgrade_attempts) or 0,
    		tonumber(st.own_hack_tag_seen) or 0, tonumber(st.other_hack_tag_seen) or 0,
    		tonumber(st.hacking_confirmed) or 0, tonumber(st.forced_requests) or 0, tonumber(st.player_override_release) or 0,
    		tonumber(st.decoder_system_missing) or 0, tonumber(st.decoder_map_missing) or 0
    	))
    end

    mod._auto_hack_stats_reset()
    local scan_epoch,scan_owner,last_scan_time,next_scan_time
    local function invalidate_decoder_scan()
        next_scan_time=nil
    end
    function mod._reset_decoder_context()
        scan_epoch,scan_owner,last_scan_time=nil,nil,nil
        invalidate_decoder_scan()
        mod._auto_hack_last_request_t=-100
        mod._auto_hack_pending_until,mod._auto_hack_force_until,mod._auto_hack_manual_block_until=0,0,0
        mod._auto_hack_target,mod._auto_hack_force_target,mod._auto_hack_force_reason=nil,nil,nil
        mod._auto_hack_last_announced_target,mod._auto_hack_manual_block_target=nil,nil
        mod._auto_hack_was_hacking=false
    end
    function mod._sync_decoder_context(ctx)
        local owner=ctx and ctx.kind==KIND_SKULL and ctx.unit or nil
        local epoch=owner and Managers.state and Managers.state.extension or nil
        if scan_owner==owner and scan_epoch==epoch then return end
        mod._reset_decoder_context()
        if epoch then scan_epoch,scan_owner=epoch,owner end
    end
    if type(mod.hook_require)=="function" and type(mod.hook_safe)=="function" then
        mod:hook_require("scripts/extension_systems/decoder_device/decoder_device_extension",function(D)
            for _,name in ipairs({"enable_unit","place_unit","start_decode","decode_interrupt","finished","hot_join_sync","extensions_ready"}) do
                if type(D[name])=="function" then mod:hook_safe(D,name,invalidate_decoder_scan) end
            end
        end)
    end

    -- V0.6.6 / pack V4.3.19: native Data Interrogator automation. This deliberately
    -- does NOT use the camera, crosshair, aim cone or a mod-side distance limit. We scan
    -- DecoderDeviceSystem directly and issue Darktide's own companion-hack SmartTag.
    -- The server-side hacking template remains authoritative. Darktide spawns the hack/shoot,
    -- Medicae and Purgator skulls as separate companion units, so this automation reserves only
    -- the native cryptic_servo_skull_hack unit and never serializes the other two skulls.
    function mod._auto_hack_skull_unit(ctx)
    	local owner_unit = ctx and ctx.unit
    	local spawner = owner_unit and ScriptUnit.has_extension(owner_unit, "companion_spawner_system")
    	local skull = spawner and spawner:spawned_unit_lookup(special_rules.cryptic_servo_skull_hack)

    	return skull and ALIVE[skull] and skull or nil
    end

    function mod._auto_hack_decoder_valid(unit, decoder_extension, allow_active_minigame)
    	mod._auto_hack_stat_bump("decoder_checked")
    	if not unit or not ALIVE[unit] then return false, "unit-dead" end
    	if not decoder_extension or ScriptUnit.has_extension(unit, "decoder_device_system") ~= decoder_extension then
            return false, "no-decoder-extension"
        end

    	local ok_enabled, enabled = pcall(decoder_extension.unit_is_enabled, decoder_extension)
    	local ok_placed, placed = pcall(decoder_extension.is_placed, decoder_extension)
    	local ok_finished, finished = pcall(decoder_extension.is_finished, decoder_extension)
    	if not ok_enabled or not ok_placed or not ok_finished then
    		mod._auto_hack_stat_bump("decoder_query_error")
    		return false, "decoder-query-error"
    	end
    	if not enabled then mod._auto_hack_stat_bump("decoder_disabled"); return false, "disabled" end
    	if not placed then mod._auto_hack_stat_bump("decoder_not_placed"); return false, "not-placed" end
    	if finished then mod._auto_hack_stat_bump("decoder_finished"); return false, "finished" end

    	if decoder_extension.is_minigame_active then
    		local ok_active, active = pcall(decoder_extension.is_minigame_active, decoder_extension)
    		if not ok_active then
    			mod._auto_hack_stat_bump("decoder_query_error")
    		elseif active and not allow_active_minigame then
    			mod._auto_hack_stat_bump("decoder_active_skip")
    			return false, "active-minigame"
    		elseif active then
    			mod._auto_hack_stat_bump("decoder_active_allowed")
    		end
    	end

    	local smart_tag_extension = ScriptUnit.has_extension(unit, "smart_tag_system")
    	if not smart_tag_extension then mod._auto_hack_stat_bump("decoder_no_tag"); return false, "no-smart-tag-extension" end

    	if smart_tag_extension.is_particular_target_type then
    		local ok_type, is_hack = pcall(smart_tag_extension.is_particular_target_type, smart_tag_extension, "hack")
    		if not ok_type then mod._auto_hack_stat_bump("decoder_query_error"); return false, "target-type-query-error" end
    		if not is_hack then mod._auto_hack_stat_bump("decoder_not_hack"); return false, "not-hack-target" end
    	end

    	mod._auto_hack_stat_bump("decoder_valid")
    	return true, "ok"
    end

    function mod._auto_hack_local_player_in_minigame(ctx)
    	local unit = ctx and ctx.unit
    	local csm = unit and ScriptUnit.has_extension(unit, "character_state_machine_system")
    	if not csm or not csm.current_state_name then return false end
    	local ok, state_name = pcall(csm.current_state_name, csm)
    	return ok and state_name == "minigame"
    end

    function mod._auto_hack_find_target(ctx, forced_target)
    	local extension_system = Managers.state.extension
    	local decoder_system = extension_system and extension_system:system("decoder_device_system")
    	if not decoder_system then
    		mod._auto_hack_stat_bump("decoder_system_missing")
    		return nil
    	end

    	if forced_target then
    		local forced_extension = ScriptUnit.has_extension(forced_target, "decoder_device_system")
    		if mod._auto_hack_decoder_valid(forced_target, forced_extension, true) then
    			return forced_target
    		end

    		-- A fail-fast handoff must never jump to a different objective. If the exact
    		-- decoder vanished, finished or became invalid, drop this forced attempt.
    		return nil
    	end

    	local map = rawget(decoder_system, "_unit_to_extension_map")
    	if type(map) ~= "table" then
    		mod._auto_hack_stat_bump("decoder_map_missing")
    		return nil
    	end

    	local best_unit = nil
    	local best_distance_sq = math.huge
    	local player_position = ctx and ctx.unit and mod._unit_root_position(ctx.unit) or nil
    	-- Never auto-assign the skull to a decoder whose minigame is already active.
    	-- An active minigame means a player is operating that terminal; player interaction wins.
    	-- Forced/legacy exact-target calls keep their separate validator path below.
    	local allow_active_minigame = false

    	for unit, decoder_extension in pairs(map) do
    		local manual_blocked = unit == mod._auto_hack_manual_block_target
    			and (mod._auto_hack_manual_block_until or 0) > _main_now()

    		if not manual_blocked and mod._auto_hack_decoder_valid(unit, decoder_extension, allow_active_minigame) then
    			local distance_sq = 0
    			if player_position then
    				local target_position = mod._unit_root_position(unit)
    				if target_position then
    					distance_sq = Vector3.distance_squared(player_position, target_position)
    				end
    			end

    			if not best_unit or distance_sq < best_distance_sq then
    				best_unit = unit
    				best_distance_sq = distance_sq
    			end
    		end
    	end

    	if best_unit then mod._auto_hack_stat_bump("target_found") end
    	return best_unit
    end

    function mod._auto_hack_existing_status(ctx, target, smart_tag_system)
    	local tag = smart_tag_system and smart_tag_system:unit_tag(target)
    	if not tag then
    		return false, false, nil
    	end

    	local template = tag.template and tag:template() or tag._template
    	if not template or template.name ~= "hacking_over_here_companion" then
    		return false, false, tag
    	end

    	local tagger = tag.tagger_unit and tag:tagger_unit() or nil
    	return tagger == ctx.unit, true, tag
    end

    function mod._auto_hack_send(t, ctx, target, force_direct)
    	local extension_system = Managers.state.extension
    	local smart_tag_system = extension_system and extension_system:system("smart_tag_system")
    	if not smart_tag_system or not target then return false end

    	local own_hack, any_hack, existing_tag = mod._auto_hack_existing_status(ctx, target, smart_tag_system)
    	if own_hack then
    		mod._auto_hack_stat_bump("own_hack_tag_seen")
    		mod._auto_hack_target = target
    		mod._auto_hack_pending_until = _main_now() + CFG.AUTO_HACK_PENDING_TTL
    		return true
    	end
    	if any_hack then
    		mod._auto_hack_stat_bump("other_hack_tag_seen")
    		-- A teammate already assigned a skull. Do not steal/replace that objective tag.
    		return false
    	end

    	if _main_now() - (mod._auto_hack_last_request_t or -100) < CFG.AUTO_HACK_RETRY then
    		return (mod._auto_hack_pending_until or 0) > _main_now() and mod._auto_hack_target == target
    	end

    	mod._auto_hack_stat_bump("request_attempts")
    	_preempt_skull_attack_order(t, ctx, "Data Interrogator")

    	local smart_tag_extension = ScriptUnit.has_extension(target, "smart_tag_system")
    	local sent = false
    	local call_error = nil

    	-- If a normal tag exists and the contextual companion-hack template is currently
    	-- valid, mirror vanilla's interaction/override path first.
    	if existing_tag and smart_tag_extension and smart_tag_extension.contextual_tag_template then
    		local ok_template, template = pcall(smart_tag_extension.contextual_tag_template, smart_tag_extension, ctx.unit, true)
    		if ok_template and template and template.name == "hacking_over_here_companion" then
    			local ok_id, tag_id = pcall(existing_tag.id, existing_tag)
    			if ok_id and tag_id then
    				mod._auto_hack_stat_bump("trigger_attempts")
    				local ok_call, result = pcall(smart_tag_system.trigger_tag_interaction, smart_tag_system, tag_id, ctx.unit, target, true)
    				if not ok_call then
    					call_error = tostring(result)
    				else
    					sent = result ~= false
    				end
    			end
    		end
    	end

    	-- Direct native tag request. pcall() alone is NOT success: some game paths return
    	-- false without throwing. V0.6.7 treated that as accepted and then waited on a tag
    	-- that never existed. Also allow upgrading THIS player's own ordinary tag; never
    	-- overwrite a teammate's ordinary tag just to automate the objective.
    	local may_direct = not existing_tag or force_direct == true
    	if existing_tag and not may_direct then
    		local tagger = existing_tag.tagger_unit and existing_tag:tagger_unit() or nil
    		if tagger == ctx.unit then
    			may_direct = true
    			mod._auto_hack_stat_bump("local_tag_upgrade_attempts")
    		end
    	end
    	if not sent and may_direct then
    		mod._auto_hack_stat_bump("set_tag_attempts")
    		local ok_call, result = pcall(smart_tag_system.set_tag, smart_tag_system, "hacking_over_here_companion", ctx.unit, target, nil)
    		if not ok_call then
    			call_error = tostring(result)
    		else
    			sent = result ~= false
    		end
    	end

    	if call_error then mod._auto_hack_stat_bump("request_errors") end
    	if sent then
    		mod._auto_hack_stat_bump("request_accepted")
    		mod._auto_hack_last_request_t = _main_now()
    		mod._auto_hack_pending_until = _main_now() + CFG.AUTO_HACK_PENDING_TTL
    		mod._auto_hack_target = target
    		mod:info("Data Interrogator: native Servo-Skull hack request accepted (forced=%s)", tostring(force_direct == true))
    		return true
    	end

    	mod._auto_hack_stat_bump("request_rejected")
    	local now = _main_now()
    	if now - (mod._auto_hack_last_reject_log_t or -100) >= 2.0 then
    		mod._auto_hack_last_reject_log_t = now
    		mod:info("Data Interrogator: native Servo-Skull hack request rejected%s", call_error and (" error=" .. call_error) or "")
    	end
    	return false
    end

    function mod._auto_hack_tick(t, ctx)
    	mod._auto_hack_stat_bump("ticks")
    	if not ctx or ctx.kind ~= KIND_SKULL then return false end

    	local hack_skull = mod._auto_hack_skull_unit(ctx)
    	if not hack_skull then
    		mod._auto_hack_stat_bump("no_hack_skull")
    		return false
    	end

    	if mod._skull_state == STATES.hacking then
    		if not mod._auto_hack_was_hacking then
    			mod._auto_hack_was_hacking = true
    			mod._auto_hack_stat_bump("hacking_confirmed")
    			mod:info("Data Interrogator: Servo-Skull entered native hacking state")
    		end
    		mod._auto_hack_pending_until = _main_now() + CFG.AUTO_HACK_PENDING_TTL
    		return true
    	end
    	mod._auto_hack_was_hacking = false

    	local now = _main_now()
    	local forced = mod._auto_hack_force_target and (mod._auto_hack_force_until or 0) > now
    	if not forced and not _opt("skull_auto_hack_enabled", true) then
    		return false
    	end

        if last_scan_time and now<last_scan_time then invalidate_decoder_scan() end
        last_scan_time=now
        if not forced and next_scan_time and now<next_scan_time then
            return (mod._auto_hack_pending_until or 0)>now
        end
        local target=mod._auto_hack_find_target(ctx,forced and mod._auto_hack_force_target or nil)
        -- Disabled/unplaced decoders rarely change without a lifecycle event.
        -- Retain a bounded fallback for hot join/engine events not exposed here.
        next_scan_time=now+(target and CFG.AUTO_HACK_SCAN_INTERVAL or 1.0)
    	if target and mod._auto_hack_last_announced_target ~= target then
    		mod._auto_hack_last_announced_target = target
    		mod:info("Data Interrogator: eligible decoder found (forced=%s)", tostring(forced == true))
    	end
    	if not target then
    		if forced and mod._auto_hack_force_target then
    			mod._auto_hack_force_target = nil
    			mod._auto_hack_force_until = 0
    			mod._auto_hack_force_reason = nil
    		end
    		return (mod._auto_hack_pending_until or 0) > now
    	end

    	local reserved = mod._auto_hack_send(t, ctx, target, forced)
    	if reserved and forced then
    		-- The request is now carried by the native SmartTag. Keep the force target only
    		-- as a short safety window so an RPC round trip cannot immediately release priority.
    		mod._auto_hack_force_until = math.max(mod._auto_hack_force_until or 0, now + CFG.AUTO_HACK_PENDING_TTL)
    	end

    	return reserved or ((mod._auto_hack_pending_until or 0) > now and mod._auto_hack_target == target)
    end

    -- Local-player override for a decoder that the Commander may have tagged a fraction of
    -- a second before the player pressed E. Cancel only our own companion-hack SmartTag for
    -- the exact decoder and briefly suppress re-tagging. This never touches a teammate's tag.
    function mod.release_data_interrogator_hack_for_player(target_unit)
    	if not target_unit or not ALIVE[target_unit]
            or not ScriptUnit.has_extension(target_unit, "decoder_device_system") then
    		return false
    	end

    	local ctx = _ctx()
    	if not ctx or ctx.kind ~= KIND_SKULL or not ctx.unit then
    		return false
    	end

    	local extension_system = Managers.state.extension
    	local smart_tag_system = extension_system and extension_system:system("smart_tag_system")
    	if not smart_tag_system then
    		return false
    	end

    	local tag = smart_tag_system:unit_tag(target_unit)
    	if not tag then
    		mod._auto_hack_manual_block_target = target_unit
    		mod._auto_hack_manual_block_until = _main_now() + 2.0
    		if mod._auto_hack_target == target_unit then
    			mod._auto_hack_pending_until = 0
    			mod._auto_hack_target = nil
    		end
    		return false
    	end

    	local template = tag.template and tag:template() or tag._template
    	local tagger = tag.tagger_unit and tag:tagger_unit() or nil
    	if not template or template.name ~= "hacking_over_here_companion" or tagger ~= ctx.unit then
    		return false
    	end

    	local ok_id, tag_id = pcall(tag.id, tag)
    	if not ok_id or not tag_id then
    		return false
    	end

    	local ok_cancel = pcall(smart_tag_system.cancel_tag, smart_tag_system, tag_id, ctx.unit)
    	if not ok_cancel then
    		return false
    	end

    	mod._auto_hack_stat_bump("player_override_release")
    	mod._auto_hack_manual_block_target = target_unit
    	mod._auto_hack_manual_block_until = _main_now() + 2.0
    	mod._auto_hack_pending_until = 0
    	mod._auto_hack_target = nil
    	if mod._auto_hack_force_target == target_unit then
    		mod._auto_hack_force_target = nil
    		mod._auto_hack_force_until = 0
    		mod._auto_hack_force_reason = nil
    	end
        invalidate_decoder_scan()
    	mod:info("Data Interrogator: player took over decoder; released own Servo-Skull hack tag")
    	return true
    end

    -- External exact-target bridge. Background auto-hack remains the normal path.
    -- AuspexHelper may call this bridge for a live local Decode Symbols minigame so the
    -- Skitarii hacking Servo-Skull keeps first priority; exact-target validation allows
    -- the active decoder only for that explicit handoff.
    function mod.request_data_interrogator_hack(target_unit, reason)
    	mod._auto_hack_stat_bump("forced_requests")
    	local ctx = _ctx()
    	if not ctx or ctx.kind ~= KIND_SKULL or not mod._auto_hack_skull_unit(ctx) then
    		return false
    	end

    	if target_unit then
    		local decoder_extension = ScriptUnit.has_extension(target_unit, "decoder_device_system")
    		if not mod._auto_hack_decoder_valid(target_unit, decoder_extension, true) then
    			return false
    		end
    	end

    	mod._auto_hack_force_target = target_unit
    	mod._auto_hack_force_until = _main_now() + CFG.AUTO_HACK_FORCE_TTL
    	mod._auto_hack_force_reason = reason or "external"
        invalidate_decoder_scan()

    	local t = _now()
    	if not t then
    		return true
    	end

    	return mod._auto_hack_tick(t, ctx)
    end

    -- AuspexHelper entry point for automation-first Decode Symbols handling. If the native
    -- hacking skull is available and auto-hack is enabled, this exact decoder gets handed
    -- to the skull before the local autosolver is used.
    function mod.prefer_servo_hack_for_data_interrogator(target_unit, owner)
        local ctx=_ctx()
        if owner and (not ctx or ctx.unit~=owner) then return false end
    	if not _opt("skull_auto_hack_enabled", true) then
    		return false
    	end

    	local accepted=mod.request_data_interrogator_hack(target_unit, "decode_servo_first")
        if not accepted and mod._auto_hack_force_target==target_unit and mod._auto_hack_force_reason=="decode_servo_first" then
            mod._auto_hack_force_target=nil;mod._auto_hack_force_until=0;mod._auto_hack_force_reason=nil
        end
        return accepted
    end

    -- NEXT39: read-only exact-tag acknowledgement for the puzzle input owner.
    function mod.puzzle_handoff_status39(target,owner)
        local ctx = _ctx()
        if not target or not ctx or ctx.kind ~= KIND_SKULL or not ctx.unit or (owner and ctx.unit~=owner) then return "UNAVAILABLE" end
        local em = Managers.state and Managers.state.extension
        local tags = em and em:has_system("smart_tag_system") and em:system("smart_tag_system")
        if not tags or not ALIVE[target] then return "UNAVAILABLE" end
        local own, any = mod._auto_hack_existing_status(ctx, target, tags)
        return own and "OWN_TAG" or any and "OTHER_TAG" or "NO_TAG"
    end

    -- Separate decoder state witness from tag ACK. Completion/progress alone
    -- does not identify whether the player, this skull or a teammate caused it.
    function mod.puzzle_decoder_observation42(target,owner)
        local ctx=_ctx()
        if not target or not ALIVE[target] or not ctx or ctx.unit~=owner or ctx.kind~=KIND_SKULL then return "UNAVAILABLE" end
        local e=ScriptUnit.has_extension(target,"decoder_device_system")
        if not e then return "UNAVAILABLE" end
        local ok,finished=pcall(e.is_finished,e)
        local read,progress=pcall(e.is_minigame_progressing,e)
        if not ok or not read then return "UNAVAILABLE" end
        if finished==true then return "DECODER_FINISHED_OBSERVED" end
        if progress==true then return "DECODER_PROGRESS_OBSERVED" end
        return "DECODER_NOT_PROGRESSING"
    end

    function mod.release_puzzle_handoff39(target,owner)
        local ctx=_ctx()
        if not target or (owner and (not ctx or ctx.unit~=owner)) then return false end
        local released = mod.release_data_interrogator_hack_for_player(target)
        -- A rejected/late request can leave a force intent without a native tag.
        if mod._auto_hack_force_target == target then
            mod._auto_hack_force_target = nil
            mod._auto_hack_force_until = 0
            mod._auto_hack_force_reason = nil
        end
        mod._auto_hack_manual_block_target = target
        mod._auto_hack_manual_block_until = _main_now() + 2
        return released
    end

    -- Per-companion engagement envelope. The dog is a melee pouncer: it has to physically
    -- reach the target, so force field / smoke / wall checks (which model the skull's shot
    -- line) are skipped for it, and snipers/bombers get no exemption from the range limit -
    -- sending the mastiff down a long corridor for a sniper is a straight loss. The limit is
    -- purely the mod's own: the game puts no distance cap on a whistle-ordered target (see
    -- companion_dog_target_selection_template, the whistle branch checks only alive + token),
    -- so dog_max_distance is free to go as high as the player wants.
    -- One reusable table: this is read several times per think tick and nobody holds an
    -- envelope across a call that could refill it, so there is no reason to feed the GC.
    ENV = {}

    -- Both physical controllers have their own independent target policies.
    mod._smartpet_hound = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetHoundController")
    mod._smartpet_skull = mod:io_dofile("SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetSkullController")
    assert(type(mod._smartpet_hound) == "table" and type(mod._smartpet_hound.score_factory) == "function")
    assert(type(mod._smartpet_skull) == "table" and type(mod._smartpet_skull.score_factory) == "function")
    function _env(ctx)
        if ctx.kind == KIND_DOG then
            return mod._smartpet_hound.envelope(mod, ENV, _opt)
        end
        return mod._smartpet_skull.envelope(mod, ENV, _opt)
    end

    -- Soft mastiff leash: ordinary automatic orders stay close to the owner. The leash is
    -- intentionally NOT a hard safety wall: teammate rescue and manual lock bypass it, and
    -- a small set of genuinely committed, interruptible threats may temporarily break it.
    -- Far snipers are deliberately NOT an exception: the dog cannot reach them before the
    -- shot, so chasing one is usually worse than remaining available near the player.
    function _dog_critical_threat(ctx, unit, breed_name)
    	if not ctx or not unit or not breed_name then return false end
    	local tr = mod._threat_cache and mod._threat_cache[unit]
    	if tr and tr.target_me and tr.committed then
    		-- A true bodyguard exception, but still exclude far sniper chasing: the dog cannot
    		-- arrive before the shot and abandoning the owner would be counterproductive.
    		if SNIPERS[breed_name] then return false end
    		return tr.distance <= 28
    	end
    	if not _target_is_local_player(unit, ctx.unit) then return false end
    	local action_name, _, action_known = _minion_running_action(unit)
    	if action_known then
    		if TRAPPERS[breed_name] then
    			return action_name == "shoot_net"
    		end
    		if FLAMERS[breed_name] then
    			return action_name == "shoot"
    		end
    		if BOMBERS[breed_name] then
    			return action_name == "throw_grenade" or action_name == "quick_throw_grenade"
    		end
    		return false
    	end

    	-- Compatibility fallback only when the behavior extension is unavailable. Reuse the
    	-- existing event detector if present; never classify a generic distant unit as critical.
    	local ok_mod, ei = pcall(get_mod, "enemies_improved")
    	local entry = ok_mod and ei and ei.enemy_cache and ei.enemy_cache[unit]
    	if not entry or not entry.special_attack_imminent then
    		return false
    	end
    	return TRAPPERS[breed_name] or FLAMERS[breed_name] or BOMBERS[breed_name] or false
    end

    -- Breeds the game itself keeps the mastiff away from in its own target selection
    -- (Poxbursters, gunships, hazards). A whistle order bypasses that filter, so honour it here.
    function _game_excluded_breed(breed)
    	local pounce = breed and breed.companion_pounce_setting
    	return pounce and pounce.ignore_target_selection or false
    end

    function _skull_go_field_body(skull_unit, field)
    	if not ALIVE[skull_unit] then
    		return nil
    	end
        local state=Managers.state
        local session=state and state.game_session
        local spawner=state and state.unit_spawner
        local gs=session and session:game_session()
        local goid=gs and spawner and spawner:game_object_id(skull_unit)
    	if not goid or spawner:unit(goid)~=skull_unit or not GameSession.game_object_exists(gs, goid) then
    		return nil
    	end
        if GameSession.has_game_object_field and not GameSession.has_game_object_field(gs,goid,field) then return nil end
    	return GameSession.game_object_field(gs, goid, field)
    end

    function _skull_go_field(skull_unit, field)
    	local ok, v = pcall(_skull_go_field_body, skull_unit, field)
    	if ok then
    		return v
    	end
    	return nil
    end

    function _ff_blocked_body(from, to)
    	local ffs = Managers.state.extension:system("force_field_system")
    	if not ffs then
    		return false
    	end
    	local map = ffs._unit_to_extension_map
    	if not map then
    		error("force_field_system has no _unit_to_extension_map")
    	end
    	if not next(map) then
    		return false
    	end
    	local diff = to - from
    	local len = Vector3.length(diff)
    	if len < 0.05 then
    		return false
    	end
    	local dir = diff / len
    	local steps = math.clamp(math.ceil(len / 0.5), 2, 120)
    	for unit, ext in pairs(map) do
    		if ALIVE[unit] and ScriptUnit.has_extension(unit,'force_field_system')==ext
                and ext.is_unit_colliding then
    			local inside_from = ext:is_unit_colliding(from, 0.3, true) and true or false
    			local inside_to = ext:is_unit_colliding(to, 0.3, true) and true or false
    			if inside_from or inside_to then
    				return true
    			end
    			if not inside_from and not inside_to then
    				for i = 1, steps - 1 do
    					local p = from + dir * (len * i / steps)
    					if ext:is_unit_colliding(p, 0.3, true) then
    						return true
    					end
    				end
    			end
    		end
    	end
    	return false
    end

    function _ff_blocked(from, to)
    	local ok, blocked = pcall(_ff_blocked_body, from, to)
    	if not ok then
    		local t = _now()
    		if t then
    			_dbg_slow(t, "force-field check ERRORED (%s) - treating as not blocked", blocked)
    		end
    	end
    	return ok and blocked or false
    end

    function _smoke_blocked_body(from, to, skull_unit)
    	local sfs = Managers.state.extension:system("smoke_fog_system")
    	if not sfs then
    		return false
    	end
    	if not sfs.check_fog_los then
    		error("smoke_fog_system has no check_fog_los")
    	end
    	return sfs:check_fog_los(from, to, skull_unit, true) and true or false
    end

    function _smoke_blocked(from, to, skull_unit)
    	local ok, blocked = pcall(_smoke_blocked_body, from, to, skull_unit)
    	if not ok then
    		local t = _now()
    		if t then
    			_dbg_slow(t, "smoke check ERRORED (%s) - treating as not blocked", blocked)
    		end
    	end
    	return ok and blocked or false
    end

    function _wall_blocked_body(from, to, target_unit)
    	local world = Managers.world:world("level_world")
    	local pw = World.physics_world(world)
    	local diff = to - from
    	local dist = Vector3.length(diff)
    	if dist < 0.05 then
    		return false
    	end
    	local dir = diff / dist
    	local hit, _, hit_distance, _, actor = PhysicsWorld.raycast(pw, from, dir, dist, "closest", "collision_filter", "filter_minion_line_of_sight_check")
    	if not hit then
    		return false
    	end
    	local hit_unit = actor and Actor.unit(actor)
    	if hit_unit and hit_unit == target_unit then
    		return false
    	end
    	if hit_distance and dist - hit_distance <= 1.6 then
    		return false
    	end
    	return true
    end

    function _wall_blocked(from, to, target_unit)
    	local ok, blocked = pcall(_wall_blocked_body, from, to, target_unit)
    	return ok and blocked or false
    end

    -- Static-geometry LOS used only to establish Seen Once. Unlike the skull-shot wall
    -- check above, other enemies do not hide a target that is visibly standing behind them.
    -- nil means the engine service was unavailable/erroring; callers fail closed and simply
    -- wait for a later scan rather than turning missing services into wall ESP.
    function _seen_geometry_blocked_body(from, to)
    	local wm = Managers.world
    	if not wm or not wm:has_world("level_world") then
    		return nil
    	end
    	local world = wm:world("level_world")
    	local pw = world and World.physics_world(world)
    	if not pw then
    		return nil
    	end
    	local diff = to - from
    	local dist = Vector3.length(diff)
    	if dist < 0.05 then
    		return false
    	end
    	local dir = diff / dist
    	local hit = PhysicsWorld.raycast(
    		pw, from, dir, math.max(0.01, dist - 0.10),
    		"closest", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight"
    	)
    	return hit and true or false
    end

    function _seen_geometry_blocked(from, to)
    	local ok, blocked = pcall(_seen_geometry_blocked_body, from, to)
    	if not ok then
    		return nil
    	end
    	return blocked
    end

    -- Position invariant (V0.6.2): never feed POSITION_LOOKUP values into Vector3
    -- arithmetic. In some DMF/input callback contexts that table can expose an engine
    -- userdata wrapper rather than a Vector3 accepted by Vector3.distance/indexing.
    -- Always ask Unit.world_position for a fresh frame-local Vector3; callers fail closed
    -- when a unit disappeared between selection and use. Raw Vector3 values must also
    -- never be cached on mod.* across frames -- use Vector3Box for persistent points.
    function mod._unit_root_position(unit)
    	if not unit then
    		return nil
    	end
    	local ok, pos = pcall(Unit.world_position, unit, 1)
    	return ok and pos or nil
    end

    function mod._dodge_override_vector()
    	local v = mod._dodge_move_override
    	if not v then
    		return nil
    	end
    	return Vector3(v.x or 0, v.y or 0, 0)
    end

    function _sight_position(unit)
    	local ok, pos = pcall(function()
    		if Unit.has_node(unit, "j_spine") then
    			return Unit.world_position(unit, Unit.node(unit, "j_spine"))
    		elseif Unit.has_node(unit, "j_head") then
    			return Unit.world_position(unit, Unit.node(unit, "j_head"))
    		end
    		local p = Unit.world_position(unit, 1)
    		return p and p + Vector3(0, 0, 1.0) or nil
    	end)
    	return ok and pos or nil
    end

    function _player_camera_object(player)
    	local cm = Managers.state and Managers.state.camera
    	if not cm or not player then
    		return nil
    	end
    	local vp = player.viewport_name or "player1"
    	if cm.has_camera then
    		local ok, camera = pcall(cm.has_camera, cm, vp)
    		if ok and camera then
    			return camera
    		end
    	end
    	if cm.camera then
    		local ok, camera = pcall(cm.camera, cm, vp)
    		if ok then
    			return camera
    		end
    	end
    	return nil
    end

    function _skull_enemy_seen(unit)
        local last = unit and mod._seen_enemies[unit]
        return type(last) == "number" and _main_now() - last <= CFG.SEEN_RECENT_TTL
    end

    function _charge_gate_body(player_unit)
    	local ae = ScriptUnit.has_extension(player_unit, "ability_system")
    	if not ae then
    		return true
    	end
    	local charges = ae:remaining_ability_charges("combat_ability") or 0
    	local maxc = ae:max_ability_charges("combat_ability") or charges
    	local total = charges
    	if charges < maxc then
    		local rem = ae:remaining_ability_cooldown("combat_ability") or 0
    		local maxcd = ae:max_ability_cooldown("combat_ability") or 0
    		local progress = maxcd > 0 and math.clamp(1 - rem / maxcd, 0, 1) or 0
    		total = charges + progress
    	end
    	local wanted = (mod:get("gate_charges") or 1) + (mod:get("gate_percent") or 1) / 100
    	-- Without the extra-charge talents (Redline / Power Generation) the reserve
    	-- can never reach a threshold above the build's own maximum, which would
    	-- silence auto-attack for good. Clamp to the live max so the high options
    	-- just mean "keep a full bar" until the talent granting those charges is taken.
    	local threshold = math.min(wanted, maxc)
    	return total >= threshold, total, threshold, wanted, maxc
    end

    function _charge_gate_ok(player_unit)
    	if not mod:get("gate_enabled") then
    		return true
    	end
    	local ok, res, total, threshold, wanted, maxc = pcall(_charge_gate_body, player_unit)
    	if ok then
    		return res, total, threshold, wanted, maxc
    	end
    	return true
    end

    -- V3.9 Smart Capacitance.  Improved Tagging makes a skull attack order consume a
    -- combat-ability charge.  The old gate looked only at the reserve BEFORE ordering, so
    -- an order could cross below the intended reserve and a 1 s same-target refresh could
    -- keep paying again.  This policy reasons about the POST-SPEND reserve and the actual
    -- target threat.  It is used only when the current build really has Improved Tagging.
    function _smart_cap_state_body(player_unit)
    	local ae = ScriptUnit.has_extension(player_unit, "ability_system")
    	if not ae then
    		return 0, 0, 0, 0
    	end
    	local charges = ae:remaining_ability_charges("combat_ability") or 0
    	local maxc = ae:max_ability_charges("combat_ability") or charges
    	local progress = 0
    	if charges < maxc then
    		local rem = ae:remaining_ability_cooldown("combat_ability") or 0
    		local maxcd = ae:max_ability_cooldown("combat_ability") or 0
    		progress = maxcd > 0 and math.clamp(1 - rem / maxcd, 0, 1) or 0
    	end
    	return charges, charges + progress, maxc, progress
    end

    function _smart_cap_state(player_unit)
    	local ok, charges, total, maxc, progress = pcall(_smart_cap_state_body, player_unit)
    	if not ok then
    		return nil
    	end
    	return charges, total, maxc, progress
    end

    -- Threat class for resource spending.  Emergency disablers may bypass the gate
    -- entirely (matching the mod's existing panic semantics, even at zero charge).  High
    -- threats may spend aggressively but should keep roughly half a recharge in the bank
    -- when possible.  Ordinary targets keep one FULL post-spend charge whenever the build
    -- has enough maximum charges to make that physically possible.
    function _smart_cap_tier(target_name, target_dist, target_score)
    	local d = target_dist or math.huge
    	if target_name and TRAPPERS[target_name] then
    		if d <= (mod:get("dist_trapper") or 20) then
    			return "emergency", 0
    		end
    		return "high", CFG.SMART_CAP_HIGH_RESERVE
    	end
    	if target_name and HOUNDS[target_name] then
    		if d <= (mod:get("dist_hound") or 20) then
    			return "emergency", 0
    		end
    		return "high", CFG.SMART_CAP_HIGH_RESERVE
    	end
    	if target_name and (SNIPERS[target_name] or BOMBERS[target_name] or BURSTERS[target_name] or PLASMA[target_name]
    		or REAPERS[target_name] or CFG.SMART_CAP_HIGH_BREEDS[target_name]) then
    		return "high", CFG.SMART_CAP_HIGH_RESERVE
    	end
    	if target_name and FLAMERS[target_name] and d <= (mod:get("dist_flamer") or 20) then
    		return "high", CFG.SMART_CAP_HIGH_RESERVE
    	end
    	-- Preserve custom/future priority-table entries: a score in the critical range is
    	-- still allowed to use the high-threat budget even if its breed is unknown here.
    	if (target_score or 0) >= 95 then
    		return "high", CFG.SMART_CAP_HIGH_RESERVE
    	end
    	return "normal", CFG.SMART_CAP_NORMAL_RESERVE
    end


end
