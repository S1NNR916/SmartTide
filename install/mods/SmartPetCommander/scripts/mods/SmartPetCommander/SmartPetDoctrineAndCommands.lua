-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 3694-4599
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _auto_f_enemy_has_los = shared._auto_f_enemy_has_los
    local _dbg = shared._dbg
    local _dbg_slow = shared._dbg_slow
    local _is_enemy = shared._is_enemy
    local _main_now = shared._main_now
    local _nav_reachable = shared._nav_reachable
    local _now = shared._now
    local _opt = shared._opt
    local _own_pause_body = shared._own_pause_body
    local _player_camera_object = shared._player_camera_object
    local _read_camera = shared._read_camera
    local _seen_geometry_blocked = shared._seen_geometry_blocked
    local _sight_position = shared._sight_position
    local _skull_skill_preempt_active = shared._skull_skill_preempt_active
    local _smart_cap_state = shared._smart_cap_state
    local _wielded_slot_body = shared._wielded_slot_body
    local mod = shared.mod
    function mod._threat_tick(t, ctx, force)
    	if not ctx then return end
    	local active_interval = mod._threat_summary and (mod._threat_summary.top or (mod._threat_summary.pressure_total or 0) >= 3) and CFG.THREAT_SCAN_INTERVAL or CFG.THREAT_RECONCILE_INTERVAL
        local previous=mod._threat_last_scan_t or -100
    	if not force and not mod._threat_force_scan and t>=previous and t-previous<active_interval then return end
    	local ok, err = pcall(mod._threat_scan_body, t, ctx)
    	if not ok then _dbg_slow(t, "Threat Engine scan error: %s", tostring(err)) end
    end

    function mod.threat_record(unit)
    	return unit and mod._threat_cache[unit] or nil
    end

    function mod._threat_can_kill_before_impact(ctx, rec, player_state)
    	if not rec or not rec.tti or rec.tti <= 0 then return false end
    	if rec.tti <= 0.30 then return false end
    	if not mod._auto_f_easy_gun_solution(ctx, rec.unit, rec.distance, player_state) then return false end
    	local aimed = player_state.aimed == rec.unit
    	local estimate = aimed and 0.20 or 0.38
    	if MUTANTS[rec.name] then estimate = estimate + 0.35 end
    	if player_state.max_clip > 0 and player_state.clip / player_state.max_clip < 0.15 then estimate = estimate + 0.08 end
    	return estimate + 0.08 < rec.tti
    end

    function _threat_ability_input_valid(ae)
    	if not ae or not ae.action_input_is_currently_valid then return true end
    	local ok_a, abilities = pcall(function() return ae._abilities end)
    	local data = ok_a and abilities and abilities.combat_ability_action
    	local template = data and data.ability_template
    	local meta = template and template.ability_meta_data
    	local activation = meta and meta.activation
    	local input_name = activation and activation.action_input
    	if not input_name then return true end
    	local ok_t, fixed_t = pcall(FixedFrame.get_latest_fixed_time)
    	if not ok_t or not fixed_t then return true end
    	local ok, valid = pcall(ae.action_input_is_currently_valid, ae, "combat_ability_action", input_name, nil, fixed_t)
    	return not ok or valid ~= false
    end

    function mod._threat_camera_basis(ctx)
    	local cm = Managers.state.camera
    	local vp = ctx.player and ctx.player.viewport_name
    	local rot = cm and vp and cm:camera_rotation(vp)
    	if not rot then return nil, nil end
    	local f = Quaternion.forward(rot)
    	local r = Quaternion.right(rot)
    	f = Vector3(f.x, f.y, 0)
    	r = Vector3(r.x, r.y, 0)
    	if Vector3.length(f) < 0.01 or Vector3.length(r) < 0.01 then return nil, nil end
    	return Vector3.normalize(f), Vector3.normalize(r)
    end

    function mod._threat_move_world(ctx)
    	local v = mod._move_input
    	if not v or _main_now() - (mod._move_input_t or -100) > 0.25 then return nil end
    	local x, y = v.x or 0, v.y or 0
    	if math.abs(x) + math.abs(y) < 0.2 then return nil end
    	local f, r = mod._threat_camera_basis(ctx)
    	if not f or not r then return nil end
    	local world = r * x + f * y
    	if Vector3.length(world) < 0.05 then return nil end
    	return Vector3.normalize(world)
    end

    function mod._threat_player_evade_state(ctx)
    	local ude = ctx and ctx.unit and ScriptUnit.has_extension(ctx.unit, "unit_data_system")
    	local movement_state = ude and ude:read_component("movement_state")
    	if not movement_state then return false, false end
    	return movement_state.is_dodging == true, movement_state.method == "sliding"
    end

    function mod._threat_player_safely_evading(ctx, rec)
    	local is_dodging, is_sliding = mod._threat_player_evade_state(ctx)
    	if not is_dodging and not is_sliding then return false end
    	-- A manual slide/dodge already in progress always wins over automation. For a dodge,
    	-- reject only the clearly bad case where fresh steering is directly INTO the threat.
    	-- When movement input has already returned to neutral, preserving the live dodge is
    	-- safer than cancelling it with an unnecessary combat-ability press.
    	local move = mod._threat_move_world(ctx)
    	if not move or not rec or not rec.unit then return true end
    	local ppos = mod._unit_root_position(ctx.unit)
    	local epos = mod._unit_root_position(rec.unit)
    	if not ppos or not epos then return true end
    	local away = ppos - epos
    	away = Vector3(away.x, away.y, 0)
    	if Vector3.length(away) < 0.05 then return true end
    	away = Vector3.normalize(away)
    	return Vector3.dot(move, away) >= -0.15
    end

    function mod._threat_dodge_path_clear(from, to)
    	if not _nav_reachable(to) then return false end
    	local blocked = _seen_geometry_blocked(from + Vector3(0, 0, 0.45), to + Vector3(0, 0, 0.45))
    	return blocked ~= true
    end

    function mod._threat_choose_auto_dodge_direction(ctx, ppos, epos)
    	local incoming = ppos - epos
    	incoming = Vector3(incoming.x, incoming.y, 0)
    	if Vector3.length(incoming) < 0.05 then return nil, nil end
    	incoming = Vector3.normalize(incoming)
    	local f, r = mod._threat_camera_basis(ctx)
    	if not f or not r then return nil, nil end

    	-- Synthetic DODGE directions remain LEFT, RIGHT and BACK only. V4.2.3 adds a
    	-- separate forward-slide fallback, but only when the player is already holding
    	-- forward and the real forward path is geometry-safe.
    	-- The dodge chooser itself never manufactures a forward dodge.
    	local candidates = {
    		{ x = -1, y = 0, lateral = true },
    		{ x =  1, y = 0, lateral = true },
    		{ x =  0, y = -1, lateral = false },
    	}
    	local best_world, best_local, best_score
    	for i = 1, #candidates do
    		local c = candidates[i]
    		local world = r * c.x + f * c.y
    		if Vector3.length(world) > 0.05 then
    			world = Vector3.normalize(world)
    			local away = Vector3.dot(world, incoming)
    			-- Never synthesize a direction that actually closes on the threat.
    			if away >= -0.10 then
    				local p1 = ppos + world * 2.25
    				local p2 = ppos + world * 3.10
    				if mod._threat_dodge_path_clear(ppos, p1) then
    					local score = 4 + away * 2
    					if mod._threat_dodge_path_clear(ppos, p2) then score = score + 2 end
    					-- Prefer side-dodges when equally safe; back-dodge wins naturally when it
    					-- is materially farther away from the incoming threat (e.g. burster ahead).
    					if c.lateral then score = score + 0.35 end
    					if not best_score or score > best_score then
    						best_world = world
    						best_local = Vector3(c.x, c.y, 0)
    						best_score = score
    					end
    				end
    			end
    		end
    	end
    	return best_world, best_local
    end

    -- V4.2.3 forward-slide fallback. This never mutates movement/evade state directly.
    -- It submits the same normal sprint+crouch inputs a player would use; Darktide/server
    -- remains authoritative for whether a slide starts and for class-specific evasion.
    function mod._threat_request_slide(ctx, rec, move)
    	if not _opt("threat_auto_slide_forward", true) or not rec or not rec.committed then return false end
    	local mt = _main_now()
    	if mt < (mod._slide_next_t or 0) then return false end
    	local raw = mod._move_input
    	if not raw or (raw.y or 0) <= 0.55 then return false end
    	move = move or mod._threat_move_world(ctx)
    	if not move then return false end
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not ppos then return false end
    	-- V4.2.3 deliberately allows the normal forward slide even while closing on a
    	-- melee/Sniper threat: the server-authoritative class evade rules decide how much
    	-- protection that slide provides. We still require a clear nav/geometry path.
    	if not mod._threat_dodge_path_clear(ppos, ppos + move * 3.0) then return false end

    	mod._slide_request = true
    	mod._slide_request_t = mt
    	mod._slide_hold_until = mt + CFG.SLIDE_SPRINT_HOLD
    	mod._slide_next_t = mt + CFG.SLIDE_POST_LOCK
    	mod._dodge_next_t = math.max(mod._dodge_next_t or 0, mt + 0.20)
    	_dbg(_now() or 0, "Threat Engine emergency forward-slide: %s TTI=%.2f", tostring(rec.name), rec.tti or -1)
    	return true
    end

    function mod._threat_request_dodge(ctx, rec)
    	if not _opt("threat_auto_dodge_fallback", true) or not rec or not rec.committed then return false end
    	local is_burster = rec.name and BURSTERS[rec.name] or false
    	local is_sniper = rec.name and SNIPERS[rec.name] or false
    	local is_melee = rec.melee_damage_family and rec.target_me and _opt("threat_auto_dodge_melee", true) or false
    	if not rec.hard_disabler and not is_burster and not is_sniper and not is_melee then return false end
    	if is_sniper and (not _opt("threat_auto_dodge_sniper", true) or not rec.has_los) then return false end
    	if is_burster and (rec.distance or 999) > CFG.BURSTER_DODGE_MAX_DISTANCE then return false end
    	if not rec.tti or rec.tti > _opt("threat_auto_dodge_tti", CFG.THREAT_DODGE_TTI) then return false end
    	-- Never inject a second dodge/slide on top of one the player or the game already
    	-- started. This preserves dodge charges and prevents synthetic input from fighting
    	-- a successful manual defensive action.
    	local already_dodging, already_sliding = mod._threat_player_evade_state(ctx)
    	if already_dodging or already_sliding then return false end
    	local mt = _main_now()
    	if mt < (mod._dodge_next_t or 0) then return false end
    	local ppos = mod._unit_root_position(ctx.unit)
    	local epos = mod._unit_root_position(rec.unit)
    	if not ppos or not epos then return false end
    	local incoming = ppos - epos
    	incoming = Vector3(incoming.x, incoming.y, 0)
    	if Vector3.length(incoming) < 0.05 then return false end
    	incoming = Vector3.normalize(incoming)

    	local move = mod._threat_move_world(ctx)
    	local synthetic = false
    	if move then
    		local raw = mod._move_input
    		local raw_y = raw and raw.y or 0
    		-- Darktide has no ordinary forward dodge. For immediate melee/Sniper danger,
    		-- V4.2.3 may convert an already-held forward run into a normal sprint+crouch
    		-- slide request, but only if that forward path is geometry-safe.
    		-- Other threat families keep the old rule and never transform W.
    		if raw_y > 0.15 then
    			if (is_melee or is_sniper) and mod._threat_request_slide(ctx, rec, move) then return true end
    			return false
    		end
    		local dot = Vector3.dot(move, incoming)
    		if dot < -0.15 or not mod._threat_dodge_path_clear(ppos, ppos + move * 2.25) then
    			return false
    		end
    	else
    		local world, local_move = mod._threat_choose_auto_dodge_direction(ctx, ppos, epos)
    		if not world or not local_move then return false end
    		move = world
    		mod._dodge_move_override = { x = local_move.x or 0, y = local_move.y or 0 }
    		mod._dodge_move_until = mt + CFG.DODGE_MOVE_WINDOW
    		synthetic = true
    	end

    	mod._dodge_request = true
    	mod._dodge_request_t = mt
    	-- Burster detonation is a one-shot radial emergency; a slightly longer same-system
    	-- lock prevents burning multiple dodge charges on one explode animation/event pulse.
    	-- One-shot Poxburster suppression remains longer to avoid wasting
    	-- consecutive dodges against the same detonation. Other requests only
    	-- need a short synthetic edge debounce; the game enforces its own cooldown.
    	local post_lock = is_burster and 0.42 or is_sniper and 0.22
    		or (is_melee and CFG.DODGE_MELEE_POST_LOCK or CFG.DODGE_POST_LOCK)
    	mod._dodge_next_t = mt + post_lock
    	_dbg(_now() or 0, "Threat Engine emergency %s%s: %s TTI=%.2f",
    		synthetic and "direction+dodge" or "dodge", is_melee and "[melee]" or "", tostring(rec.name), rec.tti)
    	return true
    end

    -- V4.4.21: Advanced Combat Doctrines remains the new Skitarii F exposed as
    -- `cryptic_precision_stance`, but these helpers deliberately live on the mod table.
    -- V4.4.19 pushed this already-large chunk over Lua/LuaJIT's 200-local limit, causing DMF
    -- `_loadstring()` to return nil and disabling the ENTIRE SmartPet script (including Purgator,
    -- Medicae and Auto-Doctrines). Keeping these as mod fields drops the chunk below the limit.
    mod._AUTO_DOCTRINE_ABILITY = "cryptic_precision_stance"
    mod._AUTO_DOCTRINE_BUFFS = {
        "cryptic_precision_stance",
        "cryptic_precision_stance_one_charge",
        "cryptic_precision_stance_two_charge",
        "cryptic_precision_stance_two_charges",
        "cryptic_precision_stance_three_charge",
        "cryptic_precision_stance_three_charges",
    }

    function mod._auto_doctrine_clear_highlights()
        local highlighted = mod._auto_doctrine_highlighted
        if not highlighted then return end
        local osys = Managers.state and Managers.state.extension and Managers.state.extension:system("outline_system")
        for unit in pairs(highlighted) do
            if osys and unit and ALIVE[unit] then
                pcall(osys.remove_outline, osys, unit, mod._AUTO_DOCTRINE_OUTLINE_NAME)
            end
            highlighted[unit] = nil
        end
    end

    -- HF66 visual-only policy: no enemy outline except visible red snipers
    -- rendered by Enemies Improved. The Auto-Doctrines F decisions, buffs,
    -- targeting and skills remain unchanged. Do not modify saved settings;
    -- an old auto_doctrine_highlight=true must never re-enable yellow outlines.
    function mod._auto_doctrine_mark_highlights(primary, reason)
        mod._auto_doctrine_clear_highlights()
        return
    end

    mod:info("SMARTSNIPER66 SmartPetCommander yellow Auto-Doctrines enemy outlines suppressed; Auto-F and ally outlines unchanged")

    function mod._auto_doctrine_active(ctx)
        local be = ctx and ctx.unit and ScriptUnit.has_extension(ctx.unit, "buff_system")
        if not be or not be.has_buff_using_buff_template then return false end
        for i = 1, #mod._AUTO_DOCTRINE_BUFFS do
            local ok, active = pcall(be.has_buff_using_buff_template, be, mod._AUTO_DOCTRINE_BUFFS[i])
            if ok and active then return true end
        end
        return false
    end

    local function doctrine_scope(unit)
        if not unit then return end
        local ae=ScriptUnit.has_extension(unit,"ability_system")
        local weapon=ScriptUnit.has_extension(unit,"weapon_system")
        local secondary=weapon and weapon._weapons and weapon._weapons.slot_secondary
        local handler=ae and ae._is_local_unit and ae._unit==unit and ae._action_handler
        local lane=handler and handler._registered_components and handler._registered_components.combat_ability_action
        local data=ae and ae._abilities and ae._abilities.combat_ability_action
        local ability=data and data.ability
        local state=Managers.state
        local world=Managers.world
        local session=state and state.game_session
        if not lane or not lane.component or not ability or ability.name~=mod._AUTO_DOCTRINE_ABILITY
            or lane.component.template_name~=ability.ability_template or not secondary or not session
            or not world or not world:is_world_enabled("level_world")
            or ae._world~=world:world("level_world") or weapon._world~=ae._world then return end
        local pool=ae:get_target_ability_resource_pool("combat_ability")
        return ae,handler,lane,data,weapon,secondary,pool,session
    end

    local function doctrine_live(receipt,unit)
        local core=get_mod("SmartCombatCore")
        local clock=core and core.smart_time
        if not receipt or receipt.unit~=unit or not clock
            or clock:generation()~=receipt.generation or clock:simulation_generation()~=receipt.simulation then return end
        local ae,handler,lane,data,weapon,secondary,pool,session=doctrine_scope(unit)
        if not lane or ae~=receipt.extension or handler~=receipt.handler or lane.component~=receipt.component
            or data.ability~=receipt.ability or weapon~=receipt.weapon or secondary~=receipt.secondary
            or pool~=receipt.pool or session~=receipt.session then return end
        return lane
    end

    function mod._auto_doctrine_reset_receipts()
        mod._auto_doctrine_pending=nil
        mod._auto_doctrine_staged=nil
        mod._auto_doctrine_receipt=nil
        mod._auto_doctrine_stopping=nil
        mod._auto_doctrine_owned=false
        mod._auto_doctrine_owned_since=0
        mod._auto_doctrine_no_need_since=nil
    end

    function mod._auto_doctrine_refresh(unit,now)
        if not mod:is_enabled() or not _opt("auto_doctrine_enabled",true) then
            mod._auto_doctrine_reset_receipts()
            return false
        end
        local stopping=mod._auto_doctrine_stopping
        if stopping then
            local lane=doctrine_live(stopping,unit)
            local buff=unit and ScriptUnit.has_extension(unit,"buff_system")
            if not lane or lane.component.action_context_id~=stopping.context or buff~=stopping.buff
                or now>stopping.expires or stopping.active_component.active then
                mod._auto_doctrine_stopping=nil
            elseif stopping.terminal and not buff:has_running_buff_with_index(stopping.buff_index,stopping.component_index) then
                mod._auto_doctrine_stopping=nil
                mod._skill_stat_bump("doctrine_auto_ended")
            end
        end
        local pending=mod._auto_doctrine_pending
        if pending then
            local lane=doctrine_live(pending,unit)
            if not lane or lane.component.action_context_id~=pending.context
                or now<pending.emitted or now>pending.expires
                or not pending.stop and _wielded_slot_body(unit)~="slot_secondary" then
                mod._auto_doctrine_pending=nil
            end
        end
        local receipt=mod._auto_doctrine_receipt
        if not receipt then return false end
        local lane=doctrine_live(receipt,unit)
        local buff=unit and ScriptUnit.has_extension(unit,"buff_system")
        local invalid=not lane or lane.component.action_context_id~=receipt.context
            or buff~=receipt.buff or not receipt.active_component.active
        if invalid or (now>receipt.expires or mod._auto_doctrine_owned)
            and not buff:has_running_buff_with_index(receipt.buff_index,receipt.component_index) then
            if mod._auto_doctrine_owned then mod._skill_stat_bump("doctrine_auto_ended") end
            mod._auto_doctrine_reset_receipts()
            mod._auto_doctrine_stop_retry_until=0
            mod._auto_doctrine_clear_highlights()
            return false
        end
        if not mod._auto_doctrine_owned and buff:has_running_buff_with_index(receipt.buff_index,receipt.component_index) then
            mod._auto_doctrine_owned=true
            mod._auto_doctrine_owned_since=receipt.observed
            mod._skill_stat_bump("doctrine_owned_confirmed")
        end
        return mod._auto_doctrine_owned
    end

    function mod._auto_doctrine_prepare_input(unit,stop)
        local now=_main_now()
        local owned=mod._auto_doctrine_refresh(unit,now)
        if not mod:is_enabled() or not _opt("auto_doctrine_enabled",true) or mod._auto_doctrine_pending
            or mod._auto_doctrine_stopping
            or (stop and not owned) or (not stop and (owned or _wielded_slot_body(unit)~="slot_secondary")) then return end
        local ae,handler,lane,data,weapon,secondary,pool,session=doctrine_scope(unit)
        if not lane or lane.running_action or lane.component.current_action_name~="none"
            or type(pool)~="string" then return end
        local active=ae._ability_components.combat_ability
        local template=data.ability_template
        local step=session.fixed_time_step
        local core=get_mod("SmartCombatCore")
        local compatibility=core and core.smart_api and core.smart_api:ability_compatibility()
        if not compatibility or type(compatibility.automation_slot12)~="function" then return end
        local ok12,allowed12=pcall(compatibility.automation_slot12,compatibility,
            data.ability.name,"combat_ability",unit,ae,weapon,nil,nil,stop)
        if not ok12 or allowed12~=true then return end
        local clock=core and core.smart_time
        local fixed=clock and clock:now("fixed")
        if not active or active.active~=stop or not fixed or not step
            or ae:action_input_is_currently_valid("combat_ability_action","stance_pressed","combat_ability_pressed",fixed)~=true then return end
        local stamp={unit=unit,extension=ae,handler=handler,component=lane.component,ability=data.ability,
            weapon=weapon,secondary=secondary,pool=pool,session=session,active_component=active,
            context=lane.component.action_context_id,fixed=fixed,
            latest_start=fixed+template.action_inputs.stance_pressed.buffer_time+2*step,
            settings=template.actions.action_stance_change,stop=stop,
            generation=clock:generation(),simulation=clock:simulation_generation(),
            balance=ae:remaining_ability_resource(pool)}
        if not stop then
            mod._auto_doctrine_serial19=(mod._auto_doctrine_serial19 or 0)+1
            local advisor=get_mod("PenanceAdvisor")
            local api=advisor and advisor.smart_auto_penance
            if api and type(api.capture_attempt)=="function" then
                local ok,before=pcall(api.capture_attempt,"cryptic_precision_stance_weakspot_kills",
                    unit,"combat_ability",data.ability.name,mod._auto_doctrine_serial19)
                if ok then stamp.penance_before19=before end
            end
        end
        return stamp
    end

    function mod._auto_doctrine_input_emitted(stamp,service)
        local now=_main_now()
        stamp.emitted,stamp.expires=now,now+CFG.AUTO_DOCTRINE_START_CONFIRM
        stamp.legacy_service=service
        mod._auto_doctrine_pending=stamp
    end

    function mod._auto_doctrine_physical_input(service,raw,cached)
        local pending=mod._auto_doctrine_pending
        if not pending and not mod._auto_doctrine_receipt then return end
        local core=get_mod("SmartCombatCore")
        local clock=core and core.smart_time
        local own_legacy=pending and service and pending.legacy_service==service
            and clock and pending.fixed==clock:now("fixed")
        if raw==true or cached==true and not own_legacy then
            mod._auto_doctrine_reset_receipts()
        end
    end

    mod:hook_safe("ActionPrecisionStanceToggle","start",function(action,settings,t,_scale,params)
        local ctx=shared._ctx()
        if not ctx or action._player_unit~=ctx.unit then return end
        local stamp=mod._auto_doctrine_pending
        local lane=doctrine_live(stamp,ctx.unit)
        local contexts=NetworkConstants and NetworkConstants.action_context_id
        mod._auto_doctrine_pending=nil
        if not lane or not contexts or lane.running_action~=action or settings~=stamp.settings
            or action._ability_extension~=stamp.extension or action._ability~=stamp.ability
            or action._combat_ability_component~=stamp.active_component
            or lane.component.current_action_name~="action_stance_change"
            or lane.component.action_context_id~=math.index_wrapper(stamp.context+1,contexts.max)
            or not params or params.used_input~="combat_ability_pressed" or lane.component.used_input~="combat_ability_pressed"
            or lane.component.start_t~=t or t<stamp.fixed-.000001 or t>stamp.latest_start+.000001
            or stamp.active_component.active==stamp.stop then
            mod._auto_doctrine_reset_receipts()
            return
        end
        stamp.context=lane.component.action_context_id
        stamp.observed=_main_now()
        stamp.native_start=t
        stamp.legacy_service=nil
        if stamp.stop then
            local owned=mod._auto_doctrine_receipt
            mod._auto_doctrine_reset_receipts()
            if owned and owned.buff then
                stamp.buff,stamp.buff_index,stamp.component_index=owned.buff,owned.buff_index,owned.component_index
                mod._auto_doctrine_stopping=stamp
            end
            mod._skill_stat_bump("doctrine_native_stop")
            return
        end
        stamp.buff=action._buff_extension
        stamp.buff_index=action._precision_stance_buff_local_index
        stamp.component_index=action._precision_stance_buff_component_index
        if stamp.buff and stamp.buff_index and stamp.component_index then
            mod._auto_doctrine_receipt=stamp
            mod:info("SMARTDOCTRINE native-start context=%s pool=%s cost=%s observed_debit=%s",
                tostring(stamp.context),stamp.pool,tostring(action._ability_cost_at_start),
                tostring(math.max(0,stamp.balance-stamp.extension:remaining_ability_resource(stamp.pool))))
            mod._auto_doctrine_refresh(ctx.unit,stamp.observed)
            -- Native start owns an externally controlled buff instance.
            -- This receipt is local stance activation, not a weakspot kill
            -- and not proof of the later per-second resource payments.
            local before=stamp.penance_before19
            stamp.penance_before19=nil
            local advisor=before and get_mod("PenanceAdvisor")
            local api=advisor and advisor.smart_auto_penance
            local instance=stamp.buff._buffs_by_index and stamp.buff._buffs_by_index[stamp.buff_index]
            local tweak=action._ability_template_tweak_data
            local name=tweak and (tweak.charge_based_buffs_to_add and tweak.charge_based_buffs_to_add[action._ability_cost_at_start] or tweak.buff_to_add)
            if before and api and type(api.note_attempt)=="function" and instance and name
                and stamp.buff:has_running_buff_with_index(stamp.buff_index,stamp.component_index)
                and instance:template_name()==name and instance:start_time()==t then
                local effect={kind="buff",name=name,index=stamp.buff_index,start=t}
                local ok,noted=pcall(api.note_attempt,before.objective,before,{objective=before.objective,admitted=true,
                    native_action=true,execution_reported=true,settlement="LOCAL_NATIVE_STANCE_ACTIVE_PAYMENT_UNKNOWN",
                    serial=before.serial,started=stamp.emitted,route=stamp.ability.name,slot="combat_ability",
                    owner_token=tostring(ctx.unit),effect_instance=effect})
                if ok and noted==true and action._is_server==true then
                    stamp.penance_kill15={before=before,effect=effect}
                end
            end
        end
    end)
    -- R8 audit: shared with another record_private owner of this mod.
    local record_private_r8=type(mod._spc_hook_chain_r8)=="function" and function(fn)
        return mod._spc_hook_chain_r8("StatsManager","record_private","doctrine_penance15",fn)
    end or function(fn) return mod:hook("StatsManager","record_private",fn) end
    record_private_r8(function(func,manager,event,player,...)
        local stamp=mod._auto_doctrine_receipt
        local owned=event=="hook_kill" and stamp and stamp.penance_kill15
        local kill=owned and (...)
        if type(kill)~="table" or player~=stamp.extension._player or kill.attacking_unit~=stamp.unit
            or kill.attack_type~="ranged" or kill.hit_weakspot~=true or not kill.attacker_owner_buff_keywords
            or not kill.attacker_owner_buff_keywords.cryptic_precision_stance or not HEALTH_ALIVE[stamp.unit] then
            return func(manager,event,player,...)
        end
        local lane=doctrine_live(stamp,stamp.unit)
        local buff=lane and ScriptUnit.has_extension(stamp.unit,"buff_system")
        local active=buff==stamp.buff and buff._buffs_by_index[stamp.buff_index]
        local effect=owned.effect
        if not active or not stamp.active_component.active or lane.component.action_context_id~=stamp.context
            or active:template_name()~=effect.name or active:start_time()~=effect.start
            or not buff:has_running_buff_with_index(stamp.buff_index,stamp.component_index) then
            return func(manager,event,player,...)
        end
        local advisor=get_mod("PenanceAdvisor")
        local api=advisor and advisor.smart_auto_penance
        local before=owned.before
        local value,target,increasing
        if api and type(api.charge_event_component19)=="function" then
            value,target,increasing=api.charge_event_component19(before,stamp.unit)
        end
        local result=func(manager,event,player,...)
        if type(value)=="number" and target==before.component_target and increasing==true
            and mod._auto_doctrine_receipt==stamp and type(api.note_effect_event13)=="function" then
            local after,after_target,after_increasing=api.charge_event_component19(before,stamp.unit)
            if after==value+1 and after_target==target and after_increasing==true then
                api.note_effect_event13(before,{objective=before.objective,admitted=true,native_action=true,
                    execution_reported=true,settlement="HOST_PRECISION_STANCE_KILL15",serial=before.serial,
                    started=stamp.emitted,route=stamp.ability.name,slot="combat_ability",owner_token=tostring(stamp.unit),
                    effect_instance=effect,component=before.component,before=value,after=after,amount=1,target=target,event=event})
            end
        end
        return result
    end)
    mod:hook_safe("ActionPrecisionStanceToggle","finish",function(action,reason,_data,t,_elapsed,settings)
        local receipt=mod._auto_doctrine_stopping or mod._auto_doctrine_receipt
        if not receipt or action._player_unit~=receipt.unit then return end
        local lane=doctrine_live(receipt,receipt.unit)
        if lane and lane.running_action==action and settings==receipt.settings
            and lane.component.action_context_id==receipt.context
            and lane.component.start_t==receipt.native_start and t>=receipt.native_start then
            receipt.terminal=reason or "UNKNOWN"
        end
    end)

    function mod._auto_doctrine_request_stop(reason)
        local ctx=shared._ctx()
        if not ctx or not mod._auto_doctrine_refresh(ctx.unit,_main_now())
            or mod._auto_doctrine_pending then return false end
        local mt = _main_now()
        -- The post-start lock prevents immediately starting ANOTHER stance. It must never
        -- suppress a legitimate stop of the stance we already own (no ammo, melee pressure,
        -- leaving ranged, or a dense Purgator takeover). A separate short stop retry window
        -- prevents duplicate F/stop requests while the native buff is still disappearing.
        if mt < (mod._auto_doctrine_stop_retry_until or 0) then return false end
        local sd_active = mod._smartdefense_active()
        local accepted = false
        if sd_active then
            local sd = mod._smartdefense_mod()
            if sd and sd.request_external_doctrine_stop then
                local ok, result = pcall(sd.request_external_doctrine_stop, reason)
                accepted = ok and result == true
            end
        else
            mod._auto_f_request = true
            mod._auto_f_request_t = mt
            mod._auto_f_last_reason = "doctrine-stop:" .. tostring(reason)
            accepted = true
        end
        if accepted then
            mod._skill_stat_bump("doctrine_stop_requested")
            mod._auto_doctrine_no_need_since = nil
            mod._auto_doctrine_stop_retry_until = mt + CFG.AUTO_DOCTRINE_STOP_RETRY
            mod._auto_doctrine_lock_until = mt + CFG.AUTO_DOCTRINE_STOP_RETRY
            _dbg(_now() or 0, "Auto-Doctrines STOP: %s", tostring(reason))
        end
        return accepted
    end

    function mod._auto_doctrine_stop_need(ctx, summary, state)
        local ok_slot, wielded = pcall(_wielded_slot_body, ctx.unit)
        if not ok_slot or wielded ~= "slot_secondary" then
            return true, "left-ranged"
        end
        if not mod._auto_doctrine_secondary_has_ammo(ctx) then
            return true, "no-ammo"
        end
        if state and (state.is_dodging or state.is_sliding) then
            return false, "movement"
        end
        if (summary.pressure_total or 0) >= 3 or (summary.pressure_danger or 0) >= 2 then
            return true, "close-pressure"
        end
        local reason = mod._auto_doctrine_aim_reason(ctx, state)
        if reason then return false, reason end
        local visible = mod._auto_doctrine_visible_summary(ctx)
        if visible >= CFG.AUTO_DOCTRINE_VISIBLE_MIN and (summary.pressure_total or 0) <= 1 then
            return false, string.format("visible-los:%d", visible)
        end
        return true, "no-visible-ranged-value"
    end

    function mod._auto_doctrine_secondary_has_ammo(ctx)
        local ude = ctx and ctx.unit and ScriptUnit.has_extension(ctx.unit, "unit_data_system")
        if not ude then return false end
        local ok_w, weapon = pcall(ude.read_component, ude, "slot_secondary")
        if not ok_w or not weapon then return false end
        local ok_clip, clip = pcall(mod._AUTO_F_AMMO.current_ammo_in_clips, weapon)
        local ok_max, max_clip = pcall(mod._AUTO_F_AMMO.max_ammo_in_clips, weapon)
        clip = ok_clip and tonumber(clip) or 0
        max_clip = ok_max and tonumber(max_clip) or 0
        local ok_reserve, reserve=pcall(mod._AUTO_F_AMMO.current_ammo_in_reserve,weapon)
        reserve=ok_reserve and tonumber(reserve) or 0
        return max_clip > 0 and (clip > 0 or reserve > 0)
    end

    function mod._auto_doctrine_visible_summary(ctx)
    	local mt = _main_now()
    	if mt - (mod._auto_doctrine_visible_scan_t or -100) < CFG.AUTO_DOCTRINE_VISIBLE_SCAN_INTERVAL then
    		return mod._auto_doctrine_visible_count or 0, mod._auto_doctrine_visible_priority or 0, mod._auto_doctrine_visible_boss or 0
    	end
    	mod._auto_doctrine_visible_scan_t = mt
    	mod._auto_doctrine_visible_count = 0
    	mod._auto_doctrine_visible_priority = 0
    	mod._auto_doctrine_visible_boss = 0

    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	local ok_cam, cam_pos, cam_fwd = pcall(_read_camera, ctx.player)
    	local camera = _player_camera_object(ctx.player)
    	if not enemies or not ok_cam or not cam_pos or not cam_fwd or not camera then
    		return 0, 0, 0
    	end

    	local cos_half = math.cos(math.rad(CFG.AUTO_DOCTRINE_VISIBLE_FOV * 0.5))
    	local rays = 0
    	for i = 1, #enemies do
    		if mod._auto_doctrine_visible_count >= CFG.AUTO_DOCTRINE_VISIBLE_MIN
    			or rays >= CFG.AUTO_DOCTRINE_VISIBLE_RAY_BUDGET then
    			break
    		end
    		local enemy = enemies[i]
    		if enemy and HEALTH_ALIVE[enemy] then
                local core=get_mod("SmartCombatCore")
                local dh=core and core.daemonhost_policy
                local enemy_breed_ext=ScriptUnit.has_extension(enemy,"unit_data_system")
                local enemy_breed=enemy_breed_ext and enemy_breed_ext:breed()
                local witch=enemy_breed and enemy_breed.tags and enemy_breed.tags.witch
                local protected_witch=witch and not (dh and dh.attackable(enemy,enemy_breed))
    			local pos = not protected_witch and (_sight_position(enemy) or mod._unit_root_position(enemy))
    			if pos then
    				local to_t = pos - cam_pos
    				local dist = Vector3.length(to_t)
    				if dist > 0.05 and dist <= CFG.AUTO_DOCTRINE_TARGET_DISTANCE
    					and Vector3.dot(cam_fwd, to_t / dist) >= cos_half then
    					local ok_frustum, inside = pcall(Camera.inside_frustum, camera, pos)
    					if ok_frustum and inside and inside > 0 then
    						rays = rays + 1
    						if _seen_geometry_blocked(cam_pos, pos) == false then
    							mod._auto_doctrine_visible_count = mod._auto_doctrine_visible_count + 1
    							local ude = ScriptUnit.has_extension(enemy, "unit_data_system")
    							local breed = ude and ude:breed()
    							local tags = breed and breed.tags or {}
    							if tags.elite or tags.special or tags.monster or tags.captain or tags.cultist_captain then
    								mod._auto_doctrine_visible_priority = mod._auto_doctrine_visible_priority + 1
    							end
    							if tags.monster or tags.captain or tags.cultist_captain
                                or (dh and dh.offensive_tier(enemy,breed)==1) then
    								mod._auto_doctrine_visible_boss = mod._auto_doctrine_visible_boss + 1
    							end
    						end
    					end
    				end
    			end
    		end
    	end
    	return mod._auto_doctrine_visible_count, mod._auto_doctrine_visible_priority, mod._auto_doctrine_visible_boss
    end

    function mod._auto_doctrine_aim_reason(ctx, state)
        local enemy = state and state.aimed
        if not enemy or not HEALTH_ALIVE[enemy] or not _is_enemy(ctx.unit, enemy) then return nil end
        local ude = ScriptUnit.has_extension(enemy, "unit_data_system")
        local breed = ude and ude:breed()
        local tags = breed and breed.tags or {}
        if not (tags.elite or tags.special or tags.monster or tags.captain or tags.cultist_captain) then return nil end
        local pp = mod._unit_root_position(ctx.unit)
        local ep = mod._unit_root_position(enemy)
        if not pp or not ep then return nil end
        local distance = Vector3.distance(pp, ep)
        if distance > CFG.AUTO_DOCTRINE_TARGET_DISTANCE or not _auto_f_enemy_has_los(ctx, enemy) then return nil end
        local visible = mod._auto_doctrine_visible_summary(ctx)
        local boss = tags.monster or tags.captain or tags.cultist_captain
        if not boss and visible < CFG.AUTO_DOCTRINE_VISIBLE_MIN then return nil end
        return string.format("aim-priority:%s@%.1fm visible=%d", tostring(breed and breed.name or "target"), distance, visible), enemy
    end

    function mod._auto_doctrine_tick(t, ctx, summary, ae, can_use, charges, ability_input_valid, sd_active)
        if not _opt("auto_doctrine_enabled", true) then
            mod._auto_doctrine_reset_receipts()
            if next(mod._auto_doctrine_highlighted or {}) then mod._auto_doctrine_clear_highlights() end
            return false
        end
        local mt = _main_now()
        mod._skill_stat_rate_bump("doctrine_considered", mt, 0.5)
        local active = mod._auto_doctrine_active(ctx)
        if not active and not mod._auto_doctrine_owned and next(mod._auto_doctrine_highlighted or {})
            and not mod._auto_doctrine_pending then
            mod._auto_doctrine_clear_highlights()
        end
        if active then
            mod._skill_stat_rate_bump("doctrine_active", mt, 0.5)
            -- Only a native buff tied to the exact synthetic edge can be automatically ended.
            if mod._auto_doctrine_owned then
                local state = mod._auto_f_player_state(ctx)
                local stop, stop_reason = mod._auto_doctrine_stop_need(ctx, summary, state)
                if stop then
                    local hard_stop = stop_reason == "left-ranged" or stop_reason == "no-ammo" or stop_reason == "close-pressure"
                    local owned_for = mt - (mod._auto_doctrine_owned_since or mt)
                    if not hard_stop and owned_for < CFG.AUTO_DOCTRINE_MIN_VALUE_HOLD then
                        -- ACD's stronger delayed modifiers arrive at ~4 s. Do not burn the
                        -- activation cost and then cancel the stance during a short retarget gap.
                        mod._auto_doctrine_no_need_since = nil
                    else
                        mod._auto_doctrine_no_need_since = mod._auto_doctrine_no_need_since or mt
                        local grace = hard_stop and 0 or CFG.AUTO_DOCTRINE_STOP_GRACE
                        if mt - mod._auto_doctrine_no_need_since >= grace then
                            return mod._auto_doctrine_request_stop(stop_reason)
                        end
                    end
                else
                    mod._auto_doctrine_no_need_since = nil
                end
            end
            return false
        end
        if mod._auto_doctrine_pending or mod._auto_doctrine_stopping then return false end
        if mt < (mod._auto_doctrine_lock_until or 0) then
            mod._skill_stat_rate_bump("doctrine_lock", mt, 0.5)
            return false
        end
        if not ae or not can_use or (tonumber(charges) or 0) < 1 or not ability_input_valid then
            mod._skill_stat_rate_bump("doctrine_not_ready", mt, 0.5)
            return false
        end
        if mod._heal_auto_stage or mod._flame_auto_stage or _skull_skill_preempt_active() then
            mod._skill_stat_rate_bump("doctrine_skill_busy", mt, 0.5)
            return false
        end

        local state = mod._auto_f_player_state(ctx)
        if state.is_dodging or state.is_sliding then
            mod._skill_stat_rate_bump("doctrine_movement", mt, 0.5)
            return false
        end

        -- V4.4.23: Advanced Combat Doctrines auto-wields slot_secondary by game design.
        -- Never let automation pull the player out of an intentional melee stance. Auto-F is
        -- therefore legal only when the ranged slot is ALREADY wielded; manual F is untouched.
        local ok_slot, wielded_slot = pcall(_wielded_slot_body, ctx.unit)
        if not ok_slot or wielded_slot ~= "slot_secondary" then
            mod._skill_stat_rate_bump("doctrine_not_ranged", mt, 0.5)
            return false
        end

        if not mod._auto_doctrine_secondary_has_ammo(ctx) then
            mod._skill_stat_rate_bump("doctrine_no_ammo", mt, 0.5)
            return false
        end

        -- Never spend the stance while an immediate control/melee rescue is pending.
        local critical = summary and summary.critical
        local direct = summary and summary.dodge_direct
        local melee = summary and summary.dodge_melee
        if (critical and (critical.tti == nil or critical.tti <= 1.00))
            or (direct and (direct.tti == nil or direct.tti <= 0.85))
            or (melee and (melee.tti == nil or melee.tti <= 0.65)) then
            mod._skill_stat_rate_bump("doctrine_defense", mt, 0.5)
            return false
        end
        -- Doctrines auto-wields the ranged slot. Do not do that while a close pack is already
        -- collapsing on the player; normal defense/Purgator/melee owns that situation.
        if (summary.pressure_total or 0) >= 3 or (summary.pressure_danger or 0) >= 2 then
            mod._skill_stat_rate_bump("doctrine_pressure", mt, 0.5)
            return false
        end

        local reason, reason_enemy = mod._auto_doctrine_aim_reason(ctx, state)
        local visible = mod._auto_doctrine_visible_summary(ctx)
        if not reason and visible >= CFG.AUTO_DOCTRINE_VISIBLE_MIN and (summary.pressure_total or 0) <= 1 then
            reason = string.format("visible-los:%d", visible)
        end
        if not reason then
            mod._skill_stat_rate_bump("doctrine_no_target", mt, 0.5)
            return false
        end

        if tostring(reason):find("visible-los:", 1, true) == 1 then
            local _, cap_total, cap_max = _smart_cap_state(ctx.unit)
            if cap_total and cap_max and cap_max >= 2 and cap_total + 0.0001 < CFG.AUTO_DOCTRINE_RANGED_PRESSURE_MIN_CAP then
                mod._skill_stat_rate_bump("doctrine_not_ready", mt, 0.5)
                _dbg_slow(t, string.format("Auto-Doctrines HOLD: visible-LOS start waits for %.2f Capacitance (now %.2f)",
                    CFG.AUTO_DOCTRINE_RANGED_PRESSURE_MIN_CAP, cap_total))
                return false
            end
        end

        if sd_active then
            local sd = mod._smartdefense_mod()
            local accepted = false
            if sd and sd.request_external_doctrine then
                local ok, result = pcall(sd.request_external_doctrine, reason)
                accepted = ok and result == true
            end
            if accepted then
                mod._skill_stat_bump("doctrine_requested")
                mod._auto_doctrine_lock_until = mt + CFG.AUTO_DOCTRINE_POST_LOCK
                mod._auto_doctrine_last_reason = reason
                mod._auto_doctrine_mark_highlights(reason_enemy, reason)
                _dbg(t, "Auto-Doctrines -> SmartDefense: %s charges=%.1f", tostring(reason), tonumber(charges) or 0)
            else
                mod._skill_stat_rate_bump("doctrine_sd_reject", mt, 0.5)
            end
            return accepted
        end

        mod._skill_stat_bump("doctrine_requested")
        mod._auto_f_request = true
        mod._auto_f_request_t = mt
        mod._auto_f_last_reason = "doctrine:" .. tostring(reason)
        mod._auto_doctrine_last_reason = reason
        mod._auto_doctrine_lock_until = mt + CFG.AUTO_DOCTRINE_POST_LOCK
        mod._auto_doctrine_mark_highlights(reason_enemy, reason)
        _dbg(t, "Auto-Doctrines F: %s charges=%.1f", tostring(reason), tonumber(charges) or 0)
        return true
    end

    function mod._auto_f_tick(t, ctx)
        if mod._auto_doctrine_pending or mod._auto_doctrine_receipt or mod._auto_doctrine_stopping then
            mod._auto_doctrine_refresh(ctx.unit,_main_now())
        end
    	-- SmartDefense owns the actual local-player dodge/slide/F input edges, but SmartPet still
    	-- owns the mature decision policy for Skitarii F value (reload collapse, ranged crisis,
    	-- Captain shield exploit, charge reserve). With SmartDefense active we run the same
    	-- policy and hand the final safe F reason to SmartDefense instead of racing its parser.
    	local sd_active = mod._smartdefense_active()
    	if sd_active then
    		if mod._auto_f_request then mod._auto_f_cancel(0) end
    		mod._dodge_request = false
    		mod._slide_request = false
    	end
    	if ctx.kind ~= KIND_SKULL then
    		if mod._auto_f_request then mod._auto_f_cancel(0) end
    		return false
    	end
    	mod._threat_tick(t, ctx, false)
    	local summary = mod._threat_summary or {}
    	local critical_rec = summary.critical
    	local direct_dodge_rec = summary.dodge_direct
    	local fallback_dodge_rec = summary.dodge_fallback
    	local melee_dodge_rec = summary.dodge_melee
    	-- V4.1.9 gives first ownership to threats Voltaic cannot solve: Poxburster, Mutant
    	-- and a committed Sniper shot with LOS. Hound/Trapper stay F-first and use dodge only
    	-- as fallback. Keeping these queues separate prevents an earlier Hound record from
    	-- hiding a simultaneous Mutant charge that is not a verified reliable Voltaic interrupt target.
    	local dodge_fired = (not sd_active) and direct_dodge_rec and mod._threat_request_dodge(ctx, direct_dodge_rec) or false
    	-- Hound/Trapper critical rescue keeps F-first ownership. In ordinary melee, dodge
    	-- can fire immediately and much more often than the old special-only path.
    	if not sd_active and not dodge_fired and melee_dodge_rec and not critical_rec then
    		dodge_fired = mod._threat_request_dodge(ctx, melee_dodge_rec)
    	end
    	if dodge_fired then
    		if mod._auto_f_request then mod._auto_f_cancel(0) end
    		return false
    	end
    	if not _opt("auto_f_enabled", false) and not _opt("auto_doctrine_enabled", true) then
    		if not sd_active then
    			local fallback_fired = fallback_dodge_rec and mod._threat_request_dodge(ctx, fallback_dodge_rec) or false
    			if not fallback_fired and melee_dodge_rec then mod._threat_request_dodge(ctx, melee_dodge_rec) end
    		end
    		if mod._auto_f_request then mod._auto_f_cancel(0) end
    		return false
    	end
    	local mt = _main_now()
    	if mod._auto_f_request then
    		if mt - (mod._auto_f_request_t or mt) > CFG.AUTO_F_REQUEST_TIMEOUT then mod._auto_f_cancel(CFG.AUTO_F_RETRY) end
    		return true
    	end
    	if mt < (mod._auto_f_next_t or 0) then return false end
    	if mod._heal_auto_stage or mod._flame_auto_stage or _skull_skill_preempt_active() then return false end
    	local ok_pause, own_needs_help = pcall(_own_pause_body, ctx.unit, KIND_SKULL)
    	if ok_pause and own_needs_help then return false end
    	local ok_slot, wielded = pcall(_wielded_slot_body, ctx.unit)
    	if ok_slot and wielded == "slot_grenade_ability" then return false end

    	local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
    	local can_use, charges, maxc, mode, ability_input_valid = false, 0, 0, nil, false
    	local ability_name, is_doctrine = nil, false
    	if ae then
    		local ok_name, live_name = pcall(ae.ability_name, ae, "combat_ability")
    		ability_name = ok_name and live_name or nil
    		is_doctrine = ability_name ~= nil and tostring(ability_name):lower() == mod._AUTO_DOCTRINE_ABILITY
    		mode = ok_name and mod._AUTO_F_DISCHARGE[ability_name] or nil
    		-- Minor patches have renamed ability templates before. Keep the explicit table as
    		-- the primary gate, but accept future Cryptic Voltaic/Discharge names instead of
    		-- silently disabling Auto-F just because the suffix changed.
    		if not mode and ability_name then
    			local an = tostring(ability_name):lower()
    			if an:find("cryptic", 1, true) and (an:find("discharge", 1, true) or an:find("voltaic", 1, true)) then
    				mode = an:find("base", 1, true) and "base" or "emitter"
    			end
    		end
    		local ok_can, live_can = pcall(ae.can_use_ability, ae, "combat_ability")
    		can_use = ok_can and live_can == true
    		local ok_ch, live_ch = pcall(ae.remaining_ability_charges, ae, "combat_ability")
    		charges = ok_ch and live_ch or 0
    		local ok_max, live_max = pcall(ae.max_ability_charges, ae, "combat_ability")
    		maxc = ok_max and live_max or charges
    		ability_input_valid = _threat_ability_input_valid(ae)
    	end
    	if is_doctrine then
    		-- Precision Stance is not a proven Hound/Trapper interrupt. Without SmartDefense,
    		-- preserve the old F-unavailable safety rule and give committed hard disablers
    		-- their normal dodge fallback before considering an offensive stance start.
    		if not sd_active and fallback_dodge_rec and mod._threat_request_dodge(ctx, fallback_dodge_rec) then
    			return false
    		end
    		return mod._auto_doctrine_tick(t, ctx, summary, ae, can_use, charges, ability_input_valid, sd_active)
    	end
    	if not mode then return false end
    	if not _opt("auto_f_enabled", false) then
    		if not sd_active then
    			local fallback_fired = fallback_dodge_rec and mod._threat_request_dodge(ctx, fallback_dodge_rec) or false
    			if not fallback_fired and melee_dodge_rec then mod._threat_request_dodge(ctx, melee_dodge_rec) end
    		end
    		return false
    	end

    	local player_state = mod._auto_f_player_state(ctx)
    	local f_ready = can_use and charges >= 1 and ability_input_valid
    	-- If F is unavailable, an already committed disabler may use ONLY the player's
    	-- existing movement direction as a dodge fallback. The game still validates the
    	-- normal dodge action; V4.1.6 may add only a short LEFT/RIGHT/BACK rescue vector when real movement is neutral, and never bypasses dodge rules.
    	if not f_ready then
    		if critical_rec and not sd_active then mod._threat_request_dodge(ctx, critical_rec) end
    		return false
    	end

    	local spend = math.min(math.floor(charges + 0.001), 3)
    	if spend < 1 then return false end
    	local emitter = mode == "emitter"
    	-- The native Voltaic action consumes ALL currently available charges, at most
    	-- three per cast. We cannot invent a "spend exactly two" input. With <=3
    	-- charges an offensive cast would empty the reservoir. v40 enforces a real
    	-- reserve from the LIVE charge count; rescue is handled separately below.
    	local reserve_after = math.max(0, charges - spend)
    	local strict_reserve = _opt("auto_f_keep_emergency_use", true)
    	local has_offensive_surplus = reserve_after >= 1.0 - 0.001 and spend >= 2
    	-- Depths of the Damned (2026-09-29 announced balance): Motivator and Overcharge
    	-- scale per charge spent. The ability still spends the available stack (up to 3),
    	-- so automation can only decide FIRE NOW vs HOLD FOR VALUE; it cannot request an
    	-- arbitrary smaller spend. A life-saving Hound/Trapper/reload-collapse cast still
    	-- fires immediately at 1 charge. Ranged Emitter control waits for >=2 because the
    	-- 30 m Weapon Malfunction itself requires at least two charges.
    	local blast_radius = mod._v45_discharge_forecast(ctx.unit, emitter, spend)
        if type(blast_radius)~="number" then return false end
    	local core=get_mod("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        local blocked_by_daemonhost = not dh or dh.sleeping_near(ctx.unit,blast_radius+1)
    	local blocked_by_burster = summary.burster_distance and summary.burster_distance <= blast_radius

    	-- V4.2.1: intentional Captain void-shield exploit. Keep it separate from normal
    	-- boss interrupt policy: shared void_shield armor is NOT proof that Voltaic reliably
    	-- interrupts Captain attacks. This path only attempts the known shield-initialization
    	-- exploit across the current code-backed Captain void-shield family.
    	local exploit_rec = summary.captain_void_shield_exploit
    	local captain_void_shield_exploit = _opt("auto_f_captain_void_shield_exploit", true)
    		and emitter
    		and spend >= CFG.AUTO_F_VOID_SHIELD_EXPLOIT_REQUIRED_CHARGES
    		and has_offensive_surplus
    		and exploit_rec ~= nil
    		and (exploit_rec.distance or math.huge) <= math.min(blast_radius, CFG.AUTO_F_VOID_SHIELD_EXPLOIT_MAX_DISTANCE)
    		and not blocked_by_daemonhost and not blocked_by_burster

    	local critical = false
    	local critical_window = critical_rec and (critical_rec.tti == nil or critical_rec.tti <= CFG.THREAT_CRITICAL_TTI) or false
    	local critical_is_mutant = critical_rec and critical_rec.name and MUTANTS[critical_rec.name] or false
    	local critical_evading = critical_rec and mod._threat_player_safely_evading(ctx, critical_rec) or false
    	local kill_before_impact = critical_rec and not critical_is_mutant
    		and mod._threat_can_kill_before_impact(ctx, critical_rec, player_state) or false
    	if _opt("auto_f_disabler_rescue", true) and critical_rec and critical_window
    		and not critical_is_mutant and not critical_evading and not kill_before_impact then
    		if critical_rec.distance <= blast_radius and not blocked_by_daemonhost and not blocked_by_burster then
    			critical = true
    		elseif critical_rec.tti and critical_rec.tti <= _opt("threat_auto_dodge_tti", CFG.THREAT_DODGE_TTI) then
    			-- F exists but cannot safely affect this threat (range or radial safety block).
    			-- SmartDefense owns movement when installed; the legacy engine dodges only alone.
    			if not sd_active then mod._threat_request_dodge(ctx, critical_rec) end
    		end
    	end
    	if blocked_by_daemonhost or blocked_by_burster then return false end
    	-- A committed Mutant charge is not treated as a verified reliable Voltaic interrupt.
    	-- Do not let a simultaneous reload/ranged-pressure reason spend F while the real
    	-- emergency is handled (or intentionally left to the player's movement) by dodge.
    	if critical_is_mutant and critical_window then return false end

    	local vulnerable_weapon = player_state.reloading or player_state.empty_clip
    	local min_pressure = _opt("auto_f_reload_enemy_count", 4)
    	local hard_pressure = math.max(min_pressure + 2, 6)
    	local toughness_limit = _opt("auto_f_reload_toughness_threshold", 0.65)
    	local pressured = (summary.pressure_total or 0) >= min_pressure
    	local defence_bad = player_state.recent_damage or player_state.toughness <= toughness_limit
    		or player_state.health <= 0.35 or (summary.pressure_danger or 0) >= 1
    	local purgator_ready = mod._build_purgator and (mod._flame_scan_target ~= nil or mod._flame_auto_stage ~= nil)
    	local cheap_purgator_solution = purgator_ready and (summary.pressure_danger or 0) == 0 and not critical_rec
    	local movement_defence_active = player_state.is_dodging or player_state.is_sliding
    	local reload_panic = _opt("auto_f_reload_rescue", true) and vulnerable_weapon and pressured
    		and (defence_bad or (summary.pressure_total or 0) >= hard_pressure) and not cheap_purgator_solution
    		and not movement_defence_active
    	local collapse_panic = player_state.recent_damage and player_state.toughness <= 0.25
    		and (summary.pressure_total or 0) >= min_pressure and (summary.pressure_danger or 0) >= 2
    		and not movement_defence_active
    	local emitter_ranged_count = _opt("auto_f_emitter_ranged_count", 4)
    	local ranged_crisis_candidate = emitter and _opt("auto_f_emitter_defence", true)
    		and (summary.targeted_ranged or 0) >= emitter_ranged_count
    		and (vulnerable_weapon or player_state.recent_damage or player_state.toughness <= 0.55)
    		and not movement_defence_active
    	local ranged_crisis = ranged_crisis_candidate
    		and spend >= CFG.AUTO_F_EMITTER_MALFUNCTION_MIN_SPEND
    	-- A live Arc penance does not by itself authorize spending Voltaic F.
    	-- Existing crisis/offense logic still uses it when combat-effective.

    	-- 4.5.45: explicit AoE value. Ranged and recent damage do not veto it.
    	-- Keep pre-existing boss/elite opportunities, but dense hordes now qualify too.
    	local aoe = mod._v45_forecast(ctx, blast_radius, false)
    	local aoe_worth, aoe_reason = mod._v45_policy.offense(aoe, player_state, summary)
    	local legacy_offense = summary.offense_boss ~= nil
    		or ((summary.offense_elites or 0) >= 2 and (summary.offense_near or 0) >= 3)
    		or ((summary.offense_elites or 0) >= 1 and (summary.offense_near or 0) >= 6)
    	local offense_candidate = emitter and _opt("auto_f_offensive", true) and (aoe_worth or legacy_offense)
    	local offense_full = offense_candidate and not has_offensive_surplus
            and mod._v45_policy.capped_discharge(ae,ctx.unit,charges,summary)
    	local offense_surplus = offense_candidate and (has_offensive_surplus or offense_full)
    	local aoe_last_resort = offense_candidate and aoe_worth and mod._v45_policy.emergency(player_state, summary)
    	if offense_candidate and not offense_surplus and not aoe_last_resort then
    		mod._skill_stat_rate_bump("voltaic_no_surplus", mt, 1.0)
    		mod._skill_stat_rate_bump("voltaic_reserve_held", mt, 1.0)
    		mod._v45_note("F_HOLD", "reserve: no spare charge or full regenerating combat window", 5)
    	end
    	local offense_safe = (offense_surplus or aoe_last_resort) and not critical_rec
    		and not (summary.dodge_direct and summary.dodge_direct.committed)
    		and not player_state.is_dodging and not player_state.is_sliding
    		and not (summary.offense_disabler_imminent and summary.offense_disabler_imminent > 0)
    	-- Native discharge has block_weapon_actions=false. A melee block or reload
    	-- is not a companion cast and must not veto an otherwise useful instant AoE.
    	if offense_safe and sd_active then
    		local sd = mod._smartdefense_mod()
    		if sd and (sd._dodge_request or sd._sa_tx or sd._slide_request) then offense_safe = false end
    	end
    	if offense_surplus and not offense_safe then mod._skill_stat_rate_bump("voltaic_safety_veto", mt, 0.75) end

    	-- Dynamic reserve: if any hard disabler is active nearby, lower-priority casts preserve
    	-- emergency capacity even on extra-charge builds. True committed rescue/reload collapse
    	-- may spend it, as may a proved offense window on a full regenerating pool.
    	local dynamic_reserve = strict_reserve
    	local reserve_needed = dynamic_reserve and (summary.active_disablers or 0) > 0
    	local required_reserve = reserve_needed and math.min(3, maxc) or 1
    	local lower_priority = ranged_crisis and not critical and not reload_panic and not collapse_panic
    	local reserve_block = lower_priority and dynamic_reserve and reserve_after < required_reserve
    	if reserve_block then ranged_crisis = false end

    	local reason
    	if captain_void_shield_exploit then reason = "captain-void-shield-exploit"
    	elseif critical then reason = "committed-disabler"
    	elseif reload_panic then reason = player_state.reloading and "reload-panic" or "empty-mag-panic"
    	elseif collapse_panic then reason = "defence-collapse"
    	elseif ranged_crisis then reason = "emitter-ranged-crisis"
    	elseif offense_safe then
    		reason = aoe_worth and aoe_reason or (summary.offense_boss and "offense-boss" or "offense-elite-pack")
    	end
    	if not reason then
    		if exploit_rec and _opt("auto_f_captain_void_shield_exploit", true) and not emitter then
    			_dbg_slow(t, "Threat Engine HOLD F: Captain void-shield exploit requires Voltaic Emitter")
    		elseif exploit_rec and _opt("auto_f_captain_void_shield_exploit", true) and spend < CFG.AUTO_F_VOID_SHIELD_EXPLOIT_REQUIRED_CHARGES then
    			_dbg_slow(t, "Threat Engine HOLD F: Captain void-shield exploit requires 3 charges")
    		elseif critical_is_mutant then _dbg_slow(t, "Threat Engine HOLD F: Mutant charge is not a verified reliable Voltaic interrupt - dodge path owns rescue")
    		elseif critical_evading then _dbg_slow(t, "Threat Engine HOLD F: a valid dodge/slide is already in progress")
    		elseif critical_rec and not critical then _dbg_slow(t, "Threat Engine HOLD F: gun can kill %s before impact", tostring(critical_rec.name))
    		elseif cheap_purgator_solution then _dbg_slow(t, "Threat Engine HOLD F: Purgator is the cheaper horde solution")
    		elseif ranged_crisis_candidate and spend < CFG.AUTO_F_EMITTER_MALFUNCTION_MIN_SPEND then
    			_dbg_slow(t, "Threat Engine HOLD F: Emitter ranged control needs 2+ charges for Weapon Malfunction")
    		elseif reserve_block then _dbg_slow(t, "Threat Engine HOLD F: preserving emergency capacity") end
    		return false
    	end

    	-- All automatic routine casts preserve a full charge, including ordinary
    	-- reload/ranged pressure. Only genuinely failing defenses may spend the reserve.
    	local last_resort = critical or mod._v45_policy.emergency(player_state, summary)
        local spend_full = offense_full and reason:find('offense-',1,true)==1
    	if not mod._v45_policy.f_allowed(charges, last_resort or spend_full) then
    		mod._v45_note("F_HOLD", "manual-reserve reason=" .. tostring(reason), 2)
    		return false
    	end
    	-- Hound/Trapper committed rescue is already decided by SmartDefense's 360-degree
    	-- arbiter (push/F/dodge). Do not duplicate that request here. All lower-priority F
    	-- reasons keep SmartPet's mature resource/range policy but use SmartDefense as sole injector.
    	if sd_active then
    		if reason == "committed-disabler" then return false end
    		local sd = mod._smartdefense_mod()
    		local accepted = false
    		if sd and sd.request_external_voltaic then
    			local ok, result = pcall(sd.request_external_voltaic, reason)
    			accepted = ok and result == true
    		end
    		if accepted then
    			if reason:find("offense-", 1, true) == 1 then
    				mod._skill_stat_bump("voltaic_offense_sent")
    				if reason == "offense-boss" then mod._skill_stat_bump("voltaic_offense_boss")
                    elseif reason == "offense-elite-pack" or reason == "offense-mixed-pack" then mod._skill_stat_bump("voltaic_offense_elite_pack")
                    else mod._skill_stat_bump("voltaic_offense_horde_or_crisis") end
    			else
    				mod._skill_stat_bump("voltaic_defensive_sent")
    			end
    			mod._auto_f_last_reason = reason
    			_dbg(t, string.format("Threat Engine -> SmartDefense Auto-F %s: charges %.1f->%.1f pressure=%d/%d ranged=%d",
    				reason, charges, reserve_after, summary.pressure_total or 0, summary.pressure_danger or 0,
    				summary.targeted_ranged or 0))
    		else
    			mod._skill_stat_rate_bump("voltaic_sd_reject", mt, 0.5)
    		end
    		return accepted
    	end

    	if reason:find("offense-", 1, true) == 1 then
    		mod._skill_stat_bump("voltaic_offense_sent")
    		if reason == "offense-boss" then mod._skill_stat_bump("voltaic_offense_boss")
                    elseif reason == "offense-elite-pack" or reason == "offense-mixed-pack" then mod._skill_stat_bump("voltaic_offense_elite_pack")
                    else mod._skill_stat_bump("voltaic_offense_horde_or_crisis") end
    	else
    		mod._skill_stat_bump("voltaic_defensive_sent")
    	end
    	mod._auto_f_request = true
    	mod._auto_f_request_t = mt
    	mod._auto_f_lock_until = mt + CFG.AUTO_F_POST_FIRE_LOCK
    	mod._auto_f_last_reason = reason
    	_dbg(t, string.format("Threat Engine Auto-F %s: charges %.1f->%.1f pressure=%d/%d ranged=%d critical=%s TTI=%s",
    		reason, charges, reserve_after, summary.pressure_total or 0, summary.pressure_danger or 0,
    		summary.targeted_ranged or 0, tostring(critical_rec and critical_rec.name),
    		critical_rec and string.format("%.2f", critical_rec.tti or -1) or "-"))
    	return true
    end


end
