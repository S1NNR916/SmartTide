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
    local decoder_fences = {}
    local HACK_TAG = "hacking_over_here_companion"
    local native_hack_tag = require("scripts/settings/smart_tag/smart_tag_settings").templates[HACK_TAG]

    local function decoder_fenced(target)
        for _, entry in ipairs(decoder_fences) do
            if entry.refs.target == target then return true end
        end
        return false
    end
    local function invalidate_decoder_scan()
        next_scan_time=nil
    end
    function mod._reset_decoder_context()
        scan_epoch,scan_owner,last_scan_time=nil,nil,nil
        invalidate_decoder_scan()
        mod._auto_hack_last_request_t=-100
        mod._auto_hack_receipt, mod._auto_hack_last_receipt = nil, nil
        mod._auto_hack_manual_block_until, mod._auto_hack_manual_block_target = 0, nil
        decoder_fences = {}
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

    function mod._auto_hack_find_target(ctx)
    	local extension_system = Managers.state.extension
    	local decoder_system = extension_system and extension_system:system("decoder_device_system")
    	if not decoder_system then
    		mod._auto_hack_stat_bump("decoder_system_missing")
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

    		if not manual_blocked and not decoder_fenced(unit)
                and mod._auto_hack_decoder_valid(unit, decoder_extension, allow_active_minigame) then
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

    local function hack_binding(ctx, target)
        if not (ctx and ctx.kind == KIND_SKULL and HEALTH_ALIVE[ctx.unit] and target and ALIVE[target]) then return end
        local state = Managers and Managers.state
        if not state then return end
        local session, spawner = state.game_session, state.unit_spawner
        local compat=get_mod("DT13Compat")
        local tags=compat and compat.smarttag_system5 and compat.smarttag_system5()
        local decoder = ScriptUnit.has_extension(target, "decoder_device_system")
        local skull = mod._auto_hack_skull_unit(ctx)
        local _, owner, _, _, generation = _pet_targeting_context()
        if owner ~= ctx.unit or not (tags and skull and decoder and spawner and session) then return end
        local is_level, id, level_hash = spawner:game_object_id_or_level_index(target)
        if type(id) ~= "number" or id < 0 or not spawner:unit_exists(id, is_level, level_hash)
            or spawner:unit(id, is_level, level_hash) ~= target then return end
        return tags, skull, decoder, session, is_level, id, level_hash, generation
    end

    local function hack_current(tx, ctx)
        if not tx or mod._auto_hack_receipt ~= tx or not ctx or ctx.unit ~= tx.refs.owner then return end
        local tags, skull, decoder, session, is_level, id, level_hash, generation = hack_binding(ctx, tx.refs.target)
        if tags and tags == tx.refs.tags and skull == tx.refs.skull and decoder == tx.refs.decoder
            and session == tx.refs.session and is_level == tx.is_level and id == tx.target_id and level_hash == tx.level_hash
            and generation == tx.generation and mod._auto_hack_receipt == tx then
            return tags, decoder
        end
    end

    local function exact_hack_tag(tx, tags)
        local compat = get_mod("DT13Compat")
        if not compat or not compat.smarttag_new35 or not tx.baseline_known5 then return end
        local status,id,tag=compat.smarttag_new35(tx.refs.target,tags,tx.baseline35,tx.refs.owner,HACK_TAG,tx.tag_id)
        if status ~= "TAGGED" then return end
        local ok, owner, template = compat.smarttag_details5(tag)
        if ok and owner == tx.refs.owner and template.name == HACK_TAG then return tag, id end
    end

    local function hack_active(tx)
        return tx.is_level == true and _skull_go_field(tx.refs.skull, "state") == STATES.hacking
            and _skull_go_field(tx.refs.skull, "hacking_unit_id") == tx.target_id
    end

    local function retire_hack(tx, outcome)
        if mod._auto_hack_receipt ~= tx then return end
        mod._auto_hack_receipt = nil
        mod._auto_hack_last_receipt = {serial = tx.serial, terminal = outcome, target_id = tx.target_id,
            tag_id = tx.tag_id, owned_tag = tx.owned_tag, request = tx.request, payment = "NATIVE_ZERO_G",
            decoder_active_observed = tx.active_seen, effect = tx.effect or "UNKNOWN",
            stat = tx.stat, stat_before = tx.stat_before, stat_after = tx.stat_after,
            objective_causality=tx.objective_causality or "UNKNOWN"}
        if outcome ~= "OWNER_RETIRED" and tx.refs.target then
            decoder_fences[#decoder_fences + 1] = {refs = setmetatable({target = tx.refs.target}, {__mode = "v"})}
            if #decoder_fences > 16 then table.remove(decoder_fences, 1) end
        end
        invalidate_decoder_scan()
    end

    local function observe_hack(tx, ctx, now)
        local tags, decoder = hack_current(tx, ctx)
        if not tags then retire_hack(tx, "OWNER_RETIRED"); return false end
        if decoder:is_finished() then
            tx.effect = tx.effect or "DECODER_FINISHED_CAUSE_UNKNOWN"
            retire_hack(tx, "DECODER_FINISHED_OBSERVED")
            return false
        end
        if not mod._auto_hack_decoder_valid(tx.refs.target, decoder, true) then
            retire_hack(tx, "DECODER_INVALID")
            return false
        end
        local _, id = exact_hack_tag(tx, tags)
        if tx.tag_id and id ~= tx.tag_id then
            retire_hack(tx, "TAG_RETIREMENT_UNKNOWN")
            return false
        end
        if not tx.tag_id and id and now <= tx.deadline then
            tx.tag_id = id
            -- A client response has no request nonce. A newly seen matching tag is a reservation
            -- observation only, and can never acquire the host's automatic cancellation rights.
        end
        if tx.tag_id and hack_active(tx) then
            if not tx.active_seen then mod._auto_hack_stat_bump("hacking_confirmed") end
            tx.active_seen = true
        elseif tx.active_seen then
            retire_hack(tx, "DECODER_OPERATION_ENDED_UNKNOWN")
            return false
        end
        if now >= tx.hard_deadline or not tx.tag_id and now >= tx.deadline then
            retire_hack(tx, "OBSERVATION_TIMED_OUT_UNKNOWN")
            return false
        end
        return true
    end

    local hack_missions = {cm_habs=true,cm_raid=true,lm_cooling=true,op_train=true}
    local function hack_stat19()
        local mode=Managers.state.game_mode
        local mission=Managers.state.mission
        local name=mission and mission:mission_name()
        if mode and mode:game_mode_name()=="expedition" then
            return "cryptic_servo_skull_hacking_on_expeditions"
        elseif hack_missions[name] then
            return "cryptic_servo_skull_hacking_on_mission_"..name
        end
    end

    function mod._auto_hack_send(now, ctx, target, requester)
        local tags, skull, decoder, session, is_level, id, level_hash, generation = hack_binding(ctx, target)
        if not tags or mod._auto_hack_receipt or decoder_fenced(target)
            or target == mod._auto_hack_manual_block_target and now < mod._auto_hack_manual_block_until
            or _skull_go_field(skull, "state") == STATES.hacking
            or now - (mod._auto_hack_last_request_t or -100) < CFG.AUTO_HACK_RETRY
            or not mod._auto_hack_decoder_valid(target, decoder, requester ~= nil) then return false end
        local compat = get_mod("DT13Compat")
        if not compat or not compat.smarttag_snapshot35 then return false end
        local baseline=compat.smarttag_snapshot35 and compat.smarttag_snapshot35(target,tags)
        -- Native max_number_of_tags for non-breed/hack is one. A plural
        -- decoder baseline is inconsistent, not permission to replace one.
        if not baseline or baseline.count>1 then return false end
        local baseline_id,existing
        for tag_id,row in pairs(baseline.by_id) do
            if row.owner~=ctx.unit or row.template==HACK_TAG then
                mod._auto_hack_stat_bump(row.owner==ctx.unit and "own_hack_tag_seen" or "other_hack_tag_seen")
                return false
            end
            baseline_id,existing=tag_id,row.tag
        end
        local owner_tag = compat.smarttag_extension5(ctx.unit)
        local ids_ok, ids = compat.smarttag_call5(owner_tag, "owned_tag_ids")
        if not ids_ok or type(ids) ~= "table" then return false end
        for _, tag_id in ipairs(ids) do
            local status, reserved = compat.smarttag_by_id5(tags, tag_id)
            if status ~= "TAGGED" then return false end
            local known, owner, template = compat.smarttag_details5(reserved)
            if not known or owner ~= ctx.unit or template.name == HACK_TAG then return false end
        end
        local target_tag = compat.smarttag_extension5(target)
        local desired_ok, desired = compat.smarttag_call5(target_tag, "contextual_tag_template", ctx.unit, true)
        if not desired_ok then return false end
        local local_puzzle = false
        if decoder:is_minigame_active() then
            local extension = ScriptUnit.has_extension(target, "minigame_system")
            local minigame = extension and extension:minigame()
            local session_id = ctx.player and ctx.player:session_id()
            local_puzzle = requester ~= nil and session_id ~= nil and minigame
                and minigame:player_session_id() == session_id
            if not local_puzzle then return false end
        end
        local contextual = type(desired) == "table" and desired.name == HACK_TAG
        if not contextual and (not local_puzzle or existing) then return false end
        if existing then
            -- Do not replace an own manual marker without a matching automatic receipt.
            return false
        end
        if not compat.smarttag_group_room35(ctx.unit,tags,native_hack_tag) then return false end
        if existing and type(tags.trigger_tag_interaction) ~= "function"
            or not existing and type(tags.set_tag) ~= "function" then return false end

        mod._skull_cast_serial = (mod._skull_cast_serial or 0) + 1
        local tx = {serial = mod._skull_cast_serial, requester = requester, is_level = is_level,
            target_id = id, level_hash = level_hash, generation = generation, baseline_id = baseline_id, baseline_known5 = true, baseline35=baseline,
            deadline = now + CFG.AUTO_HACK_PENDING_TTL, hard_deadline = now + native_hack_tag.lifetime + 2,
            refs = setmetatable({owner = ctx.unit, skull = skull, tags = tags, decoder = decoder,
                session = session, target = target}, {__mode = "v"})}
        mod._auto_hack_receipt = tx
        mod._auto_hack_last_request_t = now
        mod._auto_hack_stat_bump("request_attempts")
        _preempt_skull_attack_order(now, ctx, "Data Interrogator")
        local current_tags = hack_current(tx, ctx)
        if not current_tags or not compat.smarttag_same35(target,current_tags,tx.baseline35)
            or not compat.smarttag_group_room35(ctx.unit,current_tags,native_hack_tag) then
            retire_hack(tx, "PRECALL_RESERVATION_CHANGED")
            return false
        end

        tx.stat=hack_stat19()
        tx.stat_before=tx.stat and mod._skull_objective_stat("cryptic_hacking_solves",tx.stat,ctx.unit,true)
        local ok, result
        if existing then
            mod._auto_hack_stat_bump("trigger_attempts")
            ok, result = pcall(tags.trigger_tag_interaction, tags, tx.baseline_id, ctx.unit, target, true)
        else
            mod._auto_hack_stat_bump("set_tag_attempts")
            ok, result = pcall(tags.set_tag, tags, HACK_TAG, ctx.unit, target, nil)
        end
        if not hack_current(tx, ctx) then return false end
        if not ok or result == false then
            mod._auto_hack_stat_bump(ok and "request_rejected" or "request_errors")
            retire_hack(tx, "REQUEST_REJECTED_UNKNOWN")
            return false
        end
        tx.request = "REQUESTED"
        mod._auto_hack_stat_bump("request_accepted")
        if session:is_server() then
            local _, tag_id = exact_hack_tag(tx, tags)
            tx.tag_id, tx.owned_tag = tag_id, tag_id ~= nil
        end
        return true, tx.serial
    end

    mod:hook("BtHackDecodeAction", "run", function(func, node, skull, breed, blackboard, scratchpad, action_data, dt, t)
        local tx = mod._auto_hack_receipt
        if not (tx and tx.owned_tag and tx.refs.skull == skull and scratchpad.target_unit == tx.refs.target
            and scratchpad.minigame and scratchpad.owner_player) then
            return func(node, skull, breed, blackboard, scratchpad, action_data, dt, t)
        end
        local ctx = _ctx()
        if not (ctx and ctx.player == scratchpad.owner_player and hack_current(tx, ctx) and hack_active(tx)) then
            return func(node, skull, breed, blackboard, scratchpad, action_data, dt, t)
        end
        local previous=mod._skull_objective_scope15
        local scope=tx.stat_before~=nil and tx.stat==hack_stat19() and {
            tx=tx,unit=ctx.unit,player=ctx.player,achievement="cryptic_hacking_solves",
            event="hook_cryptic_servo_skull_hacking_completed",
        }
        mod._skull_objective_scope15=scope or nil
        local result=func(node,skull,breed,blackboard,scratchpad,action_data,dt,t)
        mod._skull_objective_scope15=previous
        if result == "done" and hack_current(tx, ctx) and scratchpad.minigame:is_completed() then
            tx.effect = "HOST_MINIGAME_COMPLETED"
            if tx.stat_before~=nil and tx.stat==hack_stat19() then
                tx.stat_after=mod._skull_objective_stat("cryptic_hacking_solves",tx.stat,ctx.unit,false)
                if scope and scope.after and scope.after==tx.stat_after then
                    tx.objective_causality="ATTRIBUTED_ATTEMPT_EFFECT"
                end
            end
        end
        return result
    end)

    function mod._auto_hack_tick(now, ctx)
        mod._auto_hack_stat_bump("ticks")
        local tx = mod._auto_hack_receipt
        if tx and observe_hack(tx, ctx, now) then return true end
        local skull = mod._auto_hack_skull_unit(ctx)
        if not skull then mod._auto_hack_stat_bump("no_hack_skull"); return false end
        if _skull_go_field(skull, "state") == STATES.hacking then return true end
        if not _opt("skull_auto_hack_enabled", true) then return false end
        if last_scan_time and now < last_scan_time then invalidate_decoder_scan() end
        last_scan_time = now
        if next_scan_time and now < next_scan_time then return false end
        local target = mod._auto_hack_find_target(ctx)
        next_scan_time = now + (target and CFG.AUTO_HACK_SCAN_INTERVAL or 1)
        if not target then return false end
        return mod._auto_hack_send(now, ctx, target)
    end

    local function matching_handoff(tx, target, owner, serial)
        return tx and tx.serial == serial and tx.refs.target == target and tx.refs.owner == owner
            and tx.requester == "decode_servo_first"
    end

    local function release_hack(tx, ctx, now)
        local tags = hack_current(tx, ctx)
        if not tags then return false end
        mod._auto_hack_manual_block_target = tx.refs.target
        mod._auto_hack_manual_block_until = now + 2
        tx.manual_handoff = true
        local tag, id = exact_hack_tag(tx, tags)
        local compat = get_mod("DT13Compat")
        if not compat or not compat.smarttag_call5 then return false end
        local cancelable_ok, cancelable = compat.smarttag_call5(tag, "is_cancelable")
        if not (tx.owned_tag and tag and id == tx.tag_id and cancelable_ok and cancelable == true) then return false end
        if type(tags.cancel_tag) ~= "function" then return false end
        local ok, result = pcall(tags.cancel_tag, tags, id, ctx.unit)
        if ok and result ~= false and hack_current(tx, ctx) and compat.smarttag_by_id5(tags, id) == "EMPTY" then
            mod._auto_hack_stat_bump("player_override_release")
            retire_hack(tx, "OWNED_TAG_REMOVED_OPERATION_UNKNOWN")
            return true
        end
        return false
    end

    function mod.release_data_interrogator_hack_for_player(target)
        local now, ctx = _now(), _ctx()
        if not (now and ctx and target and ALIVE[target]) then return false end
        mod._auto_hack_manual_block_target = target
        mod._auto_hack_manual_block_until = now + 2
        local tx = mod._auto_hack_receipt
        return tx and tx.refs.target == target and release_hack(tx, ctx, now) or false
    end

    function mod.request_data_interrogator_hack(target, requester, owner)
        mod._auto_hack_stat_bump("forced_requests")
        local now, ctx = _now(), _ctx()
        if not (now and ctx and target and (not owner or owner == ctx.unit)) then return false end
        requester = requester or "external"
        local tx = mod._auto_hack_receipt
        if tx then
            if tx.refs.target == target and tx.requester == requester and not tx.manual_handoff
                and observe_hack(tx, ctx, now) then return true, tx.serial end
            return false
        end
        return mod._auto_hack_send(now, ctx, target, requester)
    end

    function mod.prefer_servo_hack_for_data_interrogator(target, owner)
        if not owner or not _opt("skull_auto_hack_enabled", true) then return false end
        return mod.request_data_interrogator_hack(target, "decode_servo_first", owner)
    end

    function mod.puzzle_handoff_status39(target, owner, serial)
        local now, ctx = _now(), _ctx()
        local tx = mod._auto_hack_receipt
        if not (now and matching_handoff(tx, target, owner, serial)
            and not tx.manual_handoff and observe_hack(tx, ctx, now)) then return "UNAVAILABLE" end
        if tx.active_seen then return "EXACT_DECODER_ACTIVE", tx.owned_tag == true end
        if tx.tag_id then return tx.owned_tag and "OWN_TAG" or "OBSERVED_RESERVATION" end
        return "REQUESTED"
    end

    function mod.puzzle_decoder_observation42(target, owner)
        local ctx = _ctx()
        if not target or not ALIVE[target] or not ctx or ctx.unit ~= owner or ctx.kind ~= KIND_SKULL then return "UNAVAILABLE" end
        local decoder = ScriptUnit.has_extension(target, "decoder_device_system")
        if not decoder then return "UNAVAILABLE" end
        if decoder:is_finished() then return "DECODER_FINISHED_OBSERVED" end
        if decoder:is_minigame_progressing() then return "DECODER_PROGRESS_OBSERVED" end
        return "DECODER_NOT_PROGRESSING"
    end

    function mod.release_puzzle_handoff39(target, owner, serial)
        local now, ctx = _now(), _ctx()
        local tx = mod._auto_hack_receipt
        if not now or not matching_handoff(tx, target, owner, serial) then return false end
        return release_hack(tx, ctx, now)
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
