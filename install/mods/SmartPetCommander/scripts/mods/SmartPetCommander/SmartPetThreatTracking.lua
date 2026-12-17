-- HOTFIX17: restore runtime installer, retain current target scoring and awake-only policy.
-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 2869-3693
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _dh_awake = shared._dh_awake
    local _dh_order_blocked = shared._dh_order_blocked
    local _aimed_unit = shared._aimed_unit
    local _dog_critical_threat = shared._dog_critical_threat
    local _env = shared._env
    local _ff_blocked = shared._ff_blocked
    local _game_excluded_breed = shared._game_excluded_breed
    local _is_daemonhost = shared._is_daemonhost
    local _main_now = shared._main_now
    local _minion_running_action = shared._minion_running_action
    local _nav_reachable = shared._nav_reachable
    local _opt = shared._opt
    local _pick_target_body = shared._pick_target_body
    local _pin_owner = shared._pin_owner
    local _read_camera = shared._read_camera
    local _score = shared._score
    local _sight_position = shared._sight_position
    local _skull_enemy_seen = shared._skull_enemy_seen
    local _seen_geometry_blocked = shared._seen_geometry_blocked
    local _skull_go_field = shared._skull_go_field
    local _smoke_blocked = shared._smoke_blocked
    local _target_is_local_player = shared._target_is_local_player
    local _unaggroed = shared._unaggroed
    local _wall_blocked = shared._wall_blocked
    local mod = shared.mod
    function _pick_target(ctx, ignore_blocks, rescue, exclude_unit)
        local ok,res
        -- Rescue / emergency selection is not optional. Ordinary new-order
        -- comparison joins the existing family update budget.
        if rescue and next(rescue) then
            ok,res=pcall(_pick_target_body,ctx,ignore_blocks,rescue,exclude_unit,nil,true)
        end
        if not (ok and res) then
            -- ignore_blocks describes the existing geometry exception, not
            -- urgency of an ordinary alternative. Rescue-only work above is
            -- independent of this scope; native cancellation remains with the
            -- existing order owner even if no replacement can be planned.
            local core=get_mod("SmartCombatCore")
            local api=core and core.smart_api
            if api and api.run_family_optional then
                res=api:run_family_optional("SmartPetCommander.PrimaryShortlist19",.003,function(stop)
                    return _pick_target_body(ctx,ignore_blocks,nil,exclude_unit,stop)
                end)
                -- REV2 8: the ordinary command target is basic F-ability
                -- work. After 0.5 s of optional-budget denials, run it once
                -- outside the allowance with its own 1.5 ms CPU cap; a
                -- capped result is discarded.
                local tm=Managers and Managers.time
                local got,now=pcall(function() return tm and tm:time('main') end)
                now=got and type(now)=='number' and now==now and now or nil
                if res then
                    mod._pet_shortlist_ok_rev2=now
                elseif now and os and type(os.clock)=='function' then
                    local last,tried=mod._pet_shortlist_ok_rev2,mod._pet_shortlist_guard_rev2
                    if (not last or now<last or now-last>=.5) and (not tried or now<tried or now-tried>=.5) then
                        mod._pet_shortlist_guard_rev2=now
                        local clock=os.clock
                        local t0=clock()
                        local function capped() return clock()-t0>=.0015 end
                        local done,picked=pcall(_pick_target_body,ctx,ignore_blocks,nil,exclude_unit,capped)
                        if done and picked and not capped() then
                            res=picked;mod._pet_shortlist_ok_rev2=now
                        end
                    end
                end
            else res=nil end
            ok=true
        end
    	if ok then
            if res and res._impact17 then
                mod._impact_pet_choice17={unit=res.unit,meta=res._impact17,t=_main_now()}
            else mod._impact_pet_choice17=nil end
    		return res
    	end
    	return nil
    end

    function _sort_by_dist(a, b)
    	return a.dist < b.dist
    end

    -- Daemonhost protection, "keep busy" half. An ordered target pins the companion
    -- (the whistle target wins over the game's own selection), so the danger window is
    -- exactly the moment the mod has nothing to order: the game is then free to pick the
    -- awakened daemonhost by itself. This finds the nearest ordinary alerted enemy,
    -- ignoring the priority table entirely, purely to keep that window shut.
    function _pick_decoy_body(ctx)
    	local side_sys = Managers.state.extension:system("side_system")
    	if not side_sys then
    		return nil
    	end
    	local side = side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not enemies or not ppos then
    		return nil
    	end
    	local env = _env(ctx)
    	local list = {}
    	for i = 1, #enemies do
    		local e = enemies[i]
    		if HEALTH_ALIVE[e] and ScriptUnit.has_extension(e, "smart_tag_system")
    			and (ctx.kind ~= KIND_SKULL or _skull_enemy_seen(e)) then
    			local ude = ScriptUnit.has_extension(e, "unit_data_system")
    			local breed = ude and ude:breed()
    			local tags = breed and breed.tags
    			local name = tags and breed.name
    			-- Never the daemonhost itself, never a Poxburster (a decoy is not worth a
    			-- blast) and never an enemy that has not noticed anyone yet.
    			if name and not tags.witch and not BURSTERS[name]
    				and not (env.skip_game_excluded and _game_excluded_breed(breed))
    				and not _unaggroed(e) then
    				local epos = mod._unit_root_position(e)
    				local d = epos and Vector3.distance(ppos, epos)
    				if d and d <= env.max_d then
    					list[#list + 1] = { unit = e, score = 1, dist = d, name = name }
    				end
    			end
    		end
    	end
    	if #list == 0 then
    		return nil
    	end
    	table.sort(list, _sort_by_dist)
    	if not env.check_blocks then
    		return list[1]
    	end
    	local companion = ctx.companion
    	local spos = companion and ALIVE[companion] and Unit.world_position(companion, 1)
    	if not spos then
    		return list[1]
    	end
    	local checked = 0
    	for i = 1, #list do
    		local cand = list[i]
    		local tpos = mod._unit_root_position(cand.unit)
    		if tpos then
    			tpos = tpos + Vector3(0, 0, 1.3)
    			local blocked = mod:get("auto_block_shield") and _ff_blocked(spos, tpos)
    				or mod:get("auto_block_smoke") and _smoke_blocked(spos, tpos, companion)
    				or _wall_blocked(spos, tpos, cand.unit)
    			if not blocked then
    				return cand
    			end
    			checked = checked + 1
    			if checked >= 32 then
    				return nil
    			end
    		end
    	end
    	return nil
    end

    function _pick_decoy(ctx)
    	local ok, res = pcall(_pick_decoy_body, ctx)
    	return ok and res or nil
    end

    -- One bounded score adjustment for candidate acquisition AND the current target.
    -- Rescue priority, disabled sliders, daemonhost and LOS vetoes are applied before
    -- this function: learning can never resurrect a forbidden target or demote rescue.
    function mod._pet_score_adjust(ctx, unit, name, dist, base, rescuing, companion_pos, enemy_pos)
        if type(base) ~= "number" or base <= 0 then return 0,0 end
        if rescuing then return base,base end
        local threat_bonus = 0
        local tr = mod._threat_cache and mod._threat_cache[unit]
        local now99=_main_now()
        local pet_seen=tr and tonumber(tr.last_seen_t)
        local age=type(now99)=='number' and now99==now99 and now99~=math.huge
            and now99~=-math.huge and pet_seen and pet_seen==pet_seen
            and pet_seen~=math.huge and pet_seen~=-math.huge
            and now99>=pet_seen and (now99-pet_seen) or nil
        -- A stored committed flag alone is not a live threat. Once a native
        -- impact deadline has passed it cannot promote a companion order.
        local age_tti=tr and tonumber(tr.tti)
        local timely=age~=nil and (not age_tti or (age_tti==age_tti and age_tti>0
            and age_tti~=math.huge and age_tti>age))
        local direct_fresh=age and age<=0.25 and tr.alive~=false
            and tr.target_me and timely and tr.intersects~=false and not tr.recovering
        -- Target memory is useful for a bounded tie breaker only; its old
        -- committed flag must not outrank a currently observed disabler.
        if direct_fresh then
            if tr.committed and tr.hard_disabler then threat_bonus = 90
            elseif tr.committed then threat_bonus = 55
            elseif tr.hard_disabler then threat_bonus = 35
            elseif (tonumber(tr.score) or 0) >= 250 then threat_bonus = 20 end
        end
        -- HOTFIX99: a SINGLE short-lived threat-memory shared by dog and skull.
        -- Fresh native threat evidence is recorded once and scored for either
        -- companion. It never authorizes an otherwise filtered target, bypasses
        -- LOS, overrides rescue, or retains an enemy across a mission.
        mod._pet_recent_owner_threat99 = mod._pet_recent_owner_threat99
            or setmetatable({}, {__mode='k'})
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local policy=core and core._active and core.smart_survival14608
        local shared_rec=core and core._threat_cache and core._threat_cache[unit]
        if policy and policy.preferred and shared_rec and shared_rec.hard_disabler then
            if policy.preferred(core,unit,now99) then
                threat_bonus=math.max(threat_bonus,100)
            elseif policy.preparation(shared_rec,now99) then
                threat_bonus=math.max(threat_bonus,45)
            end
        end
        local seen_t99 = tr and tonumber(tr.last_seen_t) or nil
        local evidence_fresh = direct_fresh and tr.committed
            and tr.intersects~=false and not tr.recovering
            and seen_t99 and now99 - seen_t99 >= 0
            and now99 - seen_t99 <= 0.45
        if evidence_fresh then
            mod._pet_recent_owner_threat99[unit] = seen_t99
        end
        local recent99 = mod._pet_recent_owner_threat99[unit]
        if tr and not evidence_fresh and type(recent99)=='number' and dist <= 10
            and now99 - recent99 >= 0 and now99 - recent99 <= 1.20
            and not BURSTERS[name] then
            -- The brief memory is a bounded *tie breaker*, not a locked order.
            -- It never outweighs rescue or a currently committed disabler.
            threat_bonus = threat_bonus + math.min(10, math.max(0, 10 - dist)*1.4)
        end
        -- HOTFIX146_13: a fresh, native CONFIRMED ally-targeting ranged
        -- specialist is a worthwhile companion interception candidate.
        -- A team target alone is not enough: it must also be in a recognized
        -- sniper shoot phase or ranged attack leaf. Does not change orders,
        -- their native readiness, distance/LOS gates or rescue priority.
        if core and core._active and shared_rec and shared_rec.alive~=false
            and shared_rec.native_target_role14613=='ALLY_CONFIRMED'
            and type(shared_rec.last_seen_t)=='number'
            and now99>=shared_rec.last_seen_t and now99-shared_rec.last_seen_t<=0.25
            and (shared_rec.native_sniper_phase14613=='AIMING_CONFIRMED'
                or shared_rec.native_sniper_phase14613=='FIRING_CONFIRMED'
                or shared_rec.native_ranged_action14613==true)
            and not BURSTERS[name] then
            threat_bonus=math.max(threat_bonus,34)
        end
        -- Extra protection applies only to a proven enemy's network target.
        -- Already-scored direct threats against the owner remain first.
        if mod._pet_trusted_threat_bonus91 and mod:get("trusted_pet_priority91") ~= false then
            local extra = mod._pet_trusted_threat_bonus91(ctx, unit)
            threat_bonus = math.max(threat_bonus, tonumber(extra) or 0)
        end
        -- HOTFIX97 owner protection. Rear alone is NOT enough: the enemy
        -- must have current replicated evidence of directly threatening the owner.
        -- A modest bonus improves interception without overriding rescue/elites.
        if direct_fresh and tr.committed and enemy_pos and dist <= 12
            and not (BURSTERS[name]) and ctx.player then
            local ok_cam, cam_pos, forward = pcall(_read_camera, ctx.player)
            local owner_pos = mod._unit_root_position(ctx.unit)
            if ok_cam and owner_pos and forward then
                local to_enemy = enemy_pos - owner_pos
                local len = Vector3.length(to_enemy)
                if len > 0.1 and Vector3.dot(forward, to_enemy / len) < -0.20 then
                    threat_bonus = threat_bonus + math.min(22, math.max(0, 12 - dist) * 2.25)
                end
            end
        end
        local penalty = 0
        if ctx.kind == KIND_DOG and companion_pos and enemy_pos then
            -- A mastiff must run there. Favour comparable nearby pounce targets;
            -- do not let a small ETA estimate cancel an emergency or elite order.
            local travel = Vector3.distance(companion_pos, enemy_pos)
            penalty = math.min(14, math.max(0, travel - 8) * 0.33)
        end
        local factor = 1
        local ok, core = pcall(get_mod, "SmartCombatCore")
        local api = ok and core and core.smart_api
        local learn = api and type(api.learning) == "function" and api:learning() or nil
        if learn and type(learn.adjust) == "function" and type(learn.bucket) == "function" then
            local context = {breed=name, kind=ctx.kind, distance=learn.bucket(dist, {4, 10, 20, 35})}
            local ok_a, adjusted = pcall(learn.adjust, "SmartPetCommander", context,
                "auto_order", base, 0.05)
            if ok_a and type(adjusted) == "number" and base > 0 then
                factor = adjusted / base
            end
        end
        return mod._pet_policy.normal_score(base, threat_bonus, penalty, factor),
            mod._pet_policy.normal_score(base, threat_bonus, penalty, 1)
    end

    -- Aim-switch is an AUTOMATIC order, not an explicit manual attack order.
    -- It must obey the same range, visibility, priority-zero and protection gates.
    function mod._pet_valid_auto_aim(ctx, unit, rescue)
        if not unit or not HEALTH_ALIVE[unit] or _dh_order_blocked(unit) then return nil end
        local score, dist, name = _score_unit(ctx, unit, rescue)
        if not score or score <= 0 or mod._pet_target_temporarily_skipped(unit, rescue and rescue[unit]) then
            return nil
        end
        local env = _env(ctx)
        if ctx.kind == KIND_DOG and env.require_los then
            local ok_cam, origin = pcall(_read_camera, ctx.player)
            local target_pos = mod._unit_root_position(unit)
            local hunter = name and (SNIPERS[name] or TRAPPERS[name] or BOMBERS[name])
            if not ok_cam or not origin or not target_pos then return nil end
            if not (rescue and rescue[unit]) and not (hunter and env.los_hunt_exempt)
                and _wall_blocked(origin, target_pos + Vector3(0, 0, 1.3), unit) then
                return nil
            end
        end
        return score, dist, name
    end

    -- HOTFIX17: preserve the newer awake-Daemonhost/rescue-aware score installed by TargetSelection.
    function _mission_name()
    	return Managers.state.mission:mission_name()
    end

    function _needs_help_body(unit)
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local cs = ude and ude:read_component("character_state")
    	return cs and PlayerUnitStatus.requires_allied_interaction_help(cs) or false
    end

    -- Whether auto-ordering should pause because of the OWN player's state. The dog uses
    -- the wider help set: while its owner is pounced/grabbed/charged/consumed the game's
    -- own target selection hard-overrides every order with the owner's disabler, so orders
    -- sent in that window are dead on arrival (and the game already handles the rescue).
    function _own_pause_body(unit, kind)
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local cs = ude and ude:read_component("character_state")
    	if not cs then
    		return false
    	end
    	if kind == KIND_DOG then
    		return PlayerUnitStatus.requires_help(cs) or false
    	end
    	return PlayerUnitStatus.requires_allied_interaction_help(cs) or false
    end

    function _wielded_slot_body(unit)
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local inv = ude and ude:read_component("inventory")
    	return inv and inv.wielded_slot
    end

    function _has_rule(te, rule)
    	if not te or not rule then
    		return false
    	end
    	local ok, has = pcall(te.has_special_rule, te, rule)
    	return ok and has or false
    end

    -- V4.1.0 Smart Auto-F. F is a survival tool, not an offensive rotation. The primary
    -- signal is the live 1.12.5 behavior-tree leaf exposed by MinionBehaviorExtension:
    -- Hound=leap, Trapper=shoot_net, Mutant=charge. Audio/motion heuristics are fallback
    -- only when the behavior extension is unavailable. Precision Stance and Chordclaw are
    -- deliberately never pressed.
    mod._AUTO_F_DISCHARGE = mod._AUTO_F_DISCHARGE or {
    	cryptic_discharge_base = "base",
    	cryptic_discharge = "emitter",
    }

    function mod._auto_f_cancel(retry_delay)
    	mod._auto_f_request = false
    	mod._auto_f_request_t = 0
    	local delay = retry_delay or 0
    	if delay > 0 then
    		mod._auto_f_next_t = math.max(mod._auto_f_next_t or 0, _main_now() + delay)
    	end
    end

    function mod._auto_f_target_is_player(enemy, player_unit)
    	return _target_is_local_player(enemy, player_unit)
    end

    function _auto_f_hound_started_leap(enemy)
    	local globals = rawget(_G, "BLACKBOARDS")
    	local bb = globals and globals[enemy]
    	local pounce = bb and bb.pounce
    	if pounce and pounce.started_leap ~= nil then
    		return pounce.started_leap == true, true
    	end
    	return false, false
    end

    function mod._auto_f_closing_speed(enemy, distance, t)
    	local prev = mod._auto_f_motion[enemy]
    	local speed = 0
    	if prev then
    		local dt = t - (prev.t or t)
    		if dt >= 0.05 and dt <= 1.0 then
    			speed = ((prev.d or distance) - distance) / dt
    		end
    		prev.d = distance
    		prev.t = t
    	else
    		mod._auto_f_motion[enemy] = { d = distance, t = t }
    	end
    	return speed
    end

    function mod._auto_f_player_state_body(ctx)
    	local state = {
    		ranged = false,
    		reloading = false,
    		empty_clip = false,
    		clip = 0,
    		max_clip = 0,
    		aimed = nil,
    		health = 1,
    		toughness = 1,
    		recent_damage = false,
    		is_dodging = false,
    		is_sliding = false,
    		movement_method = nil,
    	}
    	local ude = ScriptUnit.has_extension(ctx.unit, "unit_data_system")
    	local movement_state = ude and ude:read_component("movement_state")
    	if movement_state then
    		state.is_dodging = movement_state.is_dodging == true
    		state.movement_method = movement_state.method
    		state.is_sliding = movement_state.method == "sliding"
    	end
    	local inv = ude and ude:read_component("inventory")
    	local slot = inv and inv.wielded_slot
    	-- V4.4.19: grabbed/pounced/cinematic states can expose transient wielded-slot
    	-- identifiers that are not PlayerUnitData components. Only the two stable weapon
    	-- slots are valid here; everything else is treated as non-ranged state.
    	local weapon = nil
    	if ude and (slot == "slot_primary" or slot == "slot_secondary") then
    		local ok_weapon, live_weapon = pcall(ude.read_component, ude, slot)
    		weapon = ok_weapon and live_weapon or nil
    	end
    	if weapon then
    		local ok_clip, clip = pcall(mod._AUTO_F_AMMO.current_ammo_in_clips, weapon)
    		local ok_max, max_clip = pcall(mod._AUTO_F_AMMO.max_ammo_in_clips, weapon)
    		state.clip = ok_clip and clip or 0
    		state.max_clip = ok_max and max_clip or 0
    		state.ranged = state.max_clip > 0 or (weapon.max_ammunition_reserve or 0) > 0
    		state.reloading = state.ranged and mod._purgator_reload_active(ctx.unit) == true
    		state.empty_clip = state.ranged and state.clip <= 0
    	end
    	state.aimed = _aimed_unit(ctx.unit)

    	local he = ScriptUnit.has_extension(ctx.unit, "health_system")
    	if he and he.current_health_percent then
    		local ok_hp, hp = pcall(he.current_health_percent, he)
    		if ok_hp and hp ~= nil then state.health = hp end
    	end
    	local te = ScriptUnit.has_extension(ctx.unit, "toughness_system")
    	if te and te.current_toughness_percent then
    		local ok_t, toughness = pcall(te.current_toughness_percent, te)
    		if ok_t and toughness ~= nil then state.toughness = toughness end
    	end

    	local mt = _main_now()
    	if mod._auto_f_prev_toughness ~= nil and state.toughness < mod._auto_f_prev_toughness - 0.025 then
    		mod._auto_f_recent_damage_until = math.max(mod._auto_f_recent_damage_until or 0, mt + 0.85)
    	end
    	if mod._auto_f_prev_health ~= nil and state.health < mod._auto_f_prev_health - 0.005 then
    		mod._auto_f_recent_damage_until = math.max(mod._auto_f_recent_damage_until or 0, mt + 1.25)
    	end
    	mod._auto_f_prev_toughness = state.toughness
    	mod._auto_f_prev_health = state.health
    	state.recent_damage = mt < (mod._auto_f_recent_damage_until or 0)
    	return state
    end

    function mod._auto_f_player_state(ctx)
    	local ok, state = pcall(mod._auto_f_player_state_body, ctx)
    	if ok and state then return state end
    	return {
    		ranged = false, reloading = false, empty_clip = false, clip = 0, max_clip = 0,
    		aimed = nil, health = 1, toughness = 1, recent_damage = false,
    		is_dodging = false, is_sliding = false, movement_method = nil,
    	}
    end

    function mod._auto_f_easy_gun_solution(ctx, enemy, distance, state)
    	if not _opt("auto_f_easy_shot_suppress", true) or not state.ranged or state.reloading or state.empty_clip then
    		return false
    	end
    	if state.aimed == enemy then return true end
    	if distance > 22 then return false end
    	local ok_cam, cam_pos, cam_fwd = pcall(_read_camera, ctx.player)
    	if not ok_cam or not cam_pos or not cam_fwd then return false end
    	local epos = _sight_position(enemy) or mod._unit_root_position(enemy)
    	if not epos then return false end
    	local to_t = epos - cam_pos
    	local len = Vector3.length(to_t)
    	if len <= 0.05 then return true end
    	if Vector3.dot(cam_fwd, to_t / len) < math.cos(math.rad(12)) then return false end
    	return not _wall_blocked(cam_pos, epos, enemy)
    end

    function _auto_f_enemy_has_los(ctx, enemy)
    	local from = _sight_position(ctx.unit) or mod._unit_root_position(ctx.unit)
    	local to = _sight_position(enemy) or mod._unit_root_position(enemy)
    	return from ~= nil and to ~= nil and not _wall_blocked(from, to, enemy)
    end

    -- V4.1.0 Unified Threat Engine -------------------------------------------------
    -- The engine is deliberately read-only. It does not press buttons or issue companion
    -- orders; it builds one authoritative view of what is actually threatening THIS player.
    -- Consumers (Auto-F, Enemies Improved, Mastiff, Skull, Purgator) read the same records.
    function _threat_is_hard_disabler(name)
    	return name and (HOUNDS[name] or TRAPPERS[name] or MUTANTS[name]) or false
    end

    function _threat_is_known_ranged(name, tags)
    	return name and (SNIPERS[name] or BOMBERS[name] or GUNNERS[name] or REAPERS[name]
    		or PLASMA[name] or SHOTGUNNERS[name] or FLAMERS[name]) or (tags and tags.ranged) or false
    end

    function _threat_event_committed(name, event)
    	event = tostring(event or "")
    	if event == "" then return false end
    	if HOUNDS[name] then return event:find("leap", 1, true) ~= nil end
    	if TRAPPERS[name] then
    		return event:find("netgunner", 1, true) ~= nil or event:find("wind_up", 1, true) ~= nil
    			or event:find("netgun", 1, true) ~= nil or event:find("shoot_net", 1, true) ~= nil
    	end
    	if MUTANTS[name] then return event:find("charge", 1, true) ~= nil or event:find("grab", 1, true) ~= nil end
    	if SNIPERS[name] then return event:find("sniper", 1, true) ~= nil or event:find("shoot", 1, true) ~= nil end
    	if FLAMERS[name] then return event:find("flamer", 1, true) ~= nil or event:find("shoot", 1, true) ~= nil end
    	if BOMBERS[name] then return event:find("grenade", 1, true) ~= nil or event:find("throw", 1, true) ~= nil end
    	if BURSTERS[name] then
    		-- Enemies Improved can report both animation names and Wwise events.  Spawn/footstep
    		-- sounds are deliberately NOT commitment signals; only the actual explode/combat cue is.
    		return event:find("attack_explode", 1, true) ~= nil
    			or event:find("explosion_bomber", 1, true) ~= nil
    			or event:find("enemy_combat_poxwalker_bomber", 1, true) ~= nil
    	end
    	if name == "chaos_spawn" then
    		return event:find("attack", 1, true) ~= nil
    			or event:find("leap", 1, true) ~= nil
    			or event:find("bite_rip", 1, true) ~= nil
    			or event:find("eat", 1, true) ~= nil
    	end
    	return event:find("attack", 1, true) ~= nil
    end

    -- TODO POST-PATCH 2026-09-29 / DEPTHS OF THE DAMNED:
    -- Re-check a fresh Darktide script dump BEFORE adding Prophet of Decay-specific logic.
    -- Verify the real breed.name / breed.tags, MinionBehaviorExtension running_action leaf names,
    -- target selection, attack/cast geometry, damage timing, LOS rules, stagger/interrupt immunity
    -- and the actual Voltaic + dodge interaction for every Prophet attack. Until that evidence
    -- exists, keep the Prophet on the generic monster/captain fallback below; do NOT invent
    -- pre-patch breed/action identifiers and do NOT assume that the public API changed.
    -- Once the post-patch dump/runtime evidence is available, replace only the relevant fallback
    -- paths with Prophet-specific commitment, TTI, Auto-F interruptibility and Auto-Dodge rules.
    function _threat_action_committed(name, tags, action)
    	if not action then return false end
    	if HOUNDS[name] then return action == "leap" end
    	if TRAPPERS[name] then return action == "shoot_net" end
    	if MUTANTS[name] then return action == "charge" end
    	if SNIPERS[name] then return action == "shoot" end
    	if FLAMERS[name] then return action == "shoot" end
    	if BOMBERS[name] then return action == "throw_grenade" or action == "quick_throw_grenade" end
    	if BURSTERS[name] then
    		return action == "attack_explode" or action == "explode"
    			or action == "suicide_attack" or action == "detonate"
    	end

    	-- V4.2.3: the explicit melee_attack leaf is useful even for ordinary horde.
    	-- We still require target_me and the close impact envelope before it can trigger
    	-- an automatic evade, so this does not turn idle nearby trash into a threat.
    	if action == "melee_attack" then return true end

    	local dangerous_class = tags and (tags.special or tags.elite or tags.monster
    		or tags.captain or tags.cultist_captain or tags.witch)
    	if dangerous_class then
    		local a = tostring(action)

    		-- Future-safe boss fallback for Depths of the Damned / Prophet of Decay.
    		-- We deliberately match only semantic attack verbs on a unit already tagged
    		-- monster/captain; this avoids inventing pre-patch breed/action IDs while still
    		-- letting a new standard boss action reach the warning layer after the patch.
    		-- Unknown boss casts get NO synthetic TTI and therefore NO automatic dodge/F
    		-- interrupt until a post-patch dump/runtime trace proves their timing/geometry.
    		local boss_class = tags and (tags.monster or tags.captain or tags.cultist_captain)
    		if boss_class and (
    			a:find("attack", 1, true) or a:find("shoot", 1, true) or a:find("fire", 1, true)
    			or a:find("volley", 1, true) or a:find("cast", 1, true) or a:find("projectile", 1, true)
    			or a:find("charge", 1, true) or a:find("leap", 1, true) or a:find("slam", 1, true)
    			or a:find("sweep", 1, true) or a:find("grab", 1, true) or a:find("eat", 1, true)
    			or a:find("vomit", 1, true)
    		) then
    			return true
    		end

    		-- Ranged elites/specials may use breed-specific shooting leaves. Requiring an
    		-- actual running action containing shoot/fire/volley avoids highlighting an idle
    		-- gunner merely because it has the player as target.
    		if _threat_is_known_ranged(name, tags) then
    			if a:find("shoot", 1, true) or a:find("fire", 1, true) or a:find("volley", 1, true) then
    				return true
    			end
    		end
    	end
    	return false
    end

    -- Voltaic policy matrix. This is intentionally conservative: only Hound/Trapper are
    -- treated as verified F-first rescue targets. Mutant/Poxburster/Sniper belong to the
    -- dodge path, Daemonhost is a safety block, and current monster/captain attacks remain
    -- "boss_unverified" until the GAME CODE/DUMP proves an action-specific interrupt.
    -- We do not require the user to reproduce boss interactions manually and we do not
    -- promote forum/community anecdotes into BOSS_F_CONFIRMED rules. The sole exception is
    -- the separately isolated Captain void-shield exploit requested by the user; that path
    -- is an acknowledged known bug and is never used as evidence for normal boss interrupts.
    function mod._threat_voltaic_policy(name, tags)
    	if name and (HOUNDS[name] or TRAPPERS[name]) then return "interrupt" end
    	if name and (MUTANTS[name] or BURSTERS[name] or SNIPERS[name]) then return "dodge" end
    	if tags and tags.witch then return "block" end
    	if name and CURRENT_BOSS_BREEDS[name] then return "boss_unverified" end
    	if tags and (tags.monster or tags.captain or tags.cultist_captain) then return "boss_unverified" end
    	if tags and (tags.special or tags.elite) then return "control_only" end
    	return "none"
    end

    -- V4.1.8: conservative, read-only approximation of whether a committed melee
    -- action can actually reach the player soon enough to threaten Toughness/health.
    -- It deliberately does NOT predict block/dodge/invulnerability; it only removes
    -- impossible long-range melee warnings while preserving close/closing attacks.
    function mod._threat_melee_damage_window(name, tags, distance, closing_speed)
    	local reach = CFG.MELEE_REACH_DEFAULT
    	local ordinary_horde = tags and not (tags.special or tags.elite or tags.monster
    		or tags.captain or tags.cultist_captain or tags.witch)
    	if ordinary_horde then
    		reach = CFG.MELEE_REACH_HORDE
    	elseif tags and tags.monster then
    		reach = CFG.MELEE_REACH_MONSTER
    	elseif name and CFG.MELEE_OGRYN[name] then
    		reach = CFG.MELEE_REACH_OGRYN
    	elseif tags and (tags.captain or tags.cultist_captain) then
    		reach = CFG.MELEE_REACH_CAPTAIN
    	end

    	local d = tonumber(distance) or math.huge
    	local closing = math.max(0, tonumber(closing_speed) or 0)
    	local projected_distance = math.max(0, d - closing * CFG.MELEE_IMPACT_PREDICT_WINDOW)

    	return projected_distance <= reach, projected_distance, reach
    end

    function _threat_tti(name, action, distance, closing_speed, hard_started)
    	if HOUNDS[name] and action == "leap" then
    		if closing_speed and closing_speed > 0.5 then return math.max(0.05, (distance - 1.4) / closing_speed) end
    		return hard_started and math.max(0.10, math.min(0.65, distance / 13)) or math.max(0.15, math.min(0.85, distance / 11))
    	end
    	if MUTANTS[name] and action == "charge" then
    		if closing_speed and closing_speed > 0.5 then return math.max(0.05, (distance - 1.7) / closing_speed) end
    		return math.max(0.12, math.min(0.85, distance / 14))
    	end
    	if TRAPPERS[name] and action == "shoot_net" then return math.max(0.12, math.min(0.70, distance / 35)) end
    	if SNIPERS[name] and action == "shoot" then return 0.35 end
    	if FLAMERS[name] and action == "shoot" then return 0.30 end
    	if BOMBERS[name] and (action == "throw_grenade" or action == "quick_throw_grenade") then return 0.45 end
    	if BURSTERS[name] then
    		-- The explicit explode leaf is already the danger window.  Event-only detection is
    		-- distance/closing-speed based so a distant spawn/voice cue can never cause a dodge.
    		if action == "attack_explode" or action == "explode" or action == "suicide_attack" or action == "detonate" then
    			return 0.32
    		end
    		if closing_speed and closing_speed > 0.5 then
    			return math.max(0.12, math.min(0.65, (distance - 2.5) / closing_speed))
    		end
    		return math.max(0.18, math.min(0.60, distance / 16))
    	end
    	if action == "melee_attack" then return 0.40 end
    	return nil
    end

    function mod.threat_notify_event(unit, event_name)
    	if not unit then return end
    	mod._threat_event_hint[unit] = { event = tostring(event_name or ""), until_t = _main_now() + CFG.THREAT_EVENT_TTL }
    	mod._threat_force_scan = true
    	local sd = mod._smartdefense_mod()
    	if sd and sd.threat_notify_event then
    		pcall(sd.threat_notify_event, unit, event_name)
    	end
    end

    function _threat_record_score(rec)
    	if rec.is_horde then return 0 end
    	local score = 0
    	if rec.target_me then score = score + 120 end
    	if rec.hard_disabler then score = score + 180 end
    	if rec.committed and rec.target_me then score = score + 420 end
    	if rec.committed and rec.target_me and rec.hard_disabler then score = score + 360 end
    	if rec.tags and rec.tags.elite and rec.target_me then score = score + 90 end
    	if rec.ranged and rec.target_me and rec.has_los then score = score + 80 end
    	if rec.distance <= 4.5 and rec.target_me then score = score + math.max(0, 100 - rec.distance * 15) end
    	if rec.tti then score = score + math.max(0, 180 - rec.tti * 180) end
    	return score
    end

    function mod._threat_scan_body(t, ctx)
    	local side_sys = Managers.state.extension:system("side_system")
    	local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	local ppos = mod._unit_root_position(ctx.unit)
    	if not enemies or not ppos then return end
    	local mt = _main_now()
    	local ignore_un = _opt("ignore_unaggroed", true)
    	local pressure_radius = _opt("auto_f_reload_pressure_radius", 4.5)
    	local ranked = {}
    	local ok_mission, mission_name = pcall(_mission_name)
    	mission_name = ok_mission and mission_name or nil
    	local summary = {
    		pressure_total = 0, pressure_danger = 0, targeted_ranged = 0, ranged_elites_visible = 0,
    		offense_near = 0, offense_elites = 0, offense_boss = nil,
    		offense_disabler_imminent = 0,
    		active_disablers = 0, daemonhost_near = false, burster_near = false,
    		daemonhost_distance = nil, burster_distance = nil,
    		critical = nil, dodge_direct = nil, dodge_fallback = nil, dodge_melee = nil, top = nil,
    		mission_name = mission_name, captain_void_shield_exploit = nil,
    	}
    	local seen = {}
    	for i = 1, #enemies do
    		local e = enemies[i]
    		if HEALTH_ALIVE[e] then
    			local epos = mod._unit_root_position(e)
    			if epos then
    				local d = Vector3.distance(ppos, epos)
    				if d <= CFG.THREAT_MAX_DISTANCE then
    					local ude = ScriptUnit.has_extension(e, "unit_data_system")
    					local breed = ude and ude:breed()
    					local name = breed and breed.name
    					local tags = breed and breed.tags or {}
    					local daemon17 = _is_daemonhost(e)
                        local awake17 = daemon17 and _dh_awake(e) or false
                        local active = daemon17 and awake17 or (not daemon17 and (not ignore_un or not _unaggroed(e)))
    					local target_me = active and _target_is_local_player(e, ctx.unit) or false
    					local action, _, action_known = _minion_running_action(e)
    					local hint = mod._threat_event_hint[e]
    					if hint and (hint.until_t or 0) < mt then mod._threat_event_hint[e] = nil; hint = nil end
    					local event_committed = hint and _threat_event_committed(name, hint.event) or false
    					local action_committed = _threat_action_committed(name, tags, action)
    					local hard_started = false
    					if HOUNDS[name] and action == "leap" then
    						local started, known = _auto_f_hound_started_leap(e)
    						hard_started = known and started or false
    						if known and not started then action_committed = false end
    					end

    					local threat_committed = action_committed or event_committed
    					local hard = _threat_is_hard_disabler(name)
    					local ranged = _threat_is_known_ranged(name, tags)
    					local closing = mod._auto_f_closing_speed(e, d, t)
    					local dangerous_class = tags.elite or tags.monster or tags.captain or tags.cultist_captain or tags.witch
    					local event_name = hint and tostring(hint.event or "") or ""
    					local action_name = tostring(action or "")
    					local boss_class = tags.monster or tags.captain or tags.cultist_captain or awake17
    					local boss_melee_action = boss_class and (
    						action_name:find("melee", 1, true) or action_name:find("charge", 1, true)
    						or action_name:find("leap", 1, true) or action_name:find("slam", 1, true)
    						or action_name:find("sweep", 1, true) or action_name:find("grab", 1, true)
    						or action_name:find("eat", 1, true)
    					) or false
    					local event_is_melee = event_committed and dangerous_class and not hard and not (name and BURSTERS[name])
    						and (name == "chaos_spawn"
    							or name == "renegade_berzerker" or name == "cultist_berzerker"
    							or event_name:find("special_attack", 1, true) ~= nil)
    					local explicit_melee_action = action == "melee_attack"
    					local melee_damage_family = (not hard) and not (name and BURSTERS[name])
    						and (explicit_melee_action or (dangerous_class and (boss_melee_action or event_is_melee))) or false
    					local melee_damage_relevant, projected_impact_distance, melee_reach = false, nil, nil
    					if melee_damage_family and threat_committed and target_me then
    						melee_damage_relevant, projected_impact_distance, melee_reach =
    							mod._threat_melee_damage_window(name, tags, d, closing)
    					end

    					-- Poxburster blast danger is radial, so it remains relevant even if its replicated
    					-- target id flips away from the local player at the last moment. Other threats
    					-- keep the strict target-me gate. V4.1.8 additionally requires melee attacks
    					-- to be inside a predicted impact envelope; a Rager/Mauler/Bulwark/monster on
    					-- the other side of the arena is therefore not a committed damage threat.
    					local target_gate = target_me
    						or (name and BURSTERS[name] and d <= CFG.BURSTER_DODGE_MAX_DISTANCE)
    					local impact_gate = not melee_damage_family or melee_damage_relevant
    					local committed = active and threat_committed and target_gate and impact_gate
    					local tti = committed and _threat_tti(name, action, d, closing, hard_started) or nil
    					-- Boss/captain semantic melee leaves (slam/sweep/grab/etc.) do not all have
    					-- a breed-specific TTI. Once they pass commitment + target + reach gates,
    					-- use a short generic impact window rather than disabling dodge entirely.
    					if committed and melee_damage_family and not tti then tti = 0.38 end
    					local need_los = target_me or committed or tags.special or tags.elite
    						or tags.monster or tags.captain or tags.cultist_captain
    						or _threat_is_known_ranged(name, tags)
    					local has_los = need_los and _auto_f_enemy_has_los(ctx, e) or false
    					local is_horde = not hard and not tags.special and not tags.elite and not tags.monster
    						and not tags.captain and not tags.cultist_captain and not tags.witch
    					local rec = mod._threat_cache[e] or {}
    					rec.unit, rec.name, rec.tags = e, name, tags
    					rec.aoe_engaged = active and (awake17 or not _unaggroed(e))
    					rec.aoe_excluded = (daemon17 and not awake17) or (tags.witch and not awake17) or (name and BURSTERS[name])
    					rec.alive = true
    					rec.distance, rec.target_me, rec.action = d, target_me, action
    					rec.action_known, rec.committed = action_known, committed
    					rec.hard_disabler, rec.hard_started = hard, hard_started
    					rec.ranged, rec.has_los, rec.is_horde = ranged, has_los, is_horde
    					rec.closing_speed, rec.tti = closing, tti
    					rec.melee_damage_family = melee_damage_family
    					rec.voltaic_policy = mod._threat_voltaic_policy(name, tags)
    					rec.radial_threat = name and BURSTERS[name] and committed and d <= CFG.BURSTER_DODGE_MAX_DISTANCE or false
    					rec.damage_relevant = melee_damage_family and melee_damage_relevant or committed
    					rec.projected_impact_distance = projected_impact_distance
    					rec.melee_reach = melee_reach
    					rec.event = hint and hint.event or nil
    					rec.last_seen_t = t
    					if has_los and not rec.first_los_t then rec.first_los_t = mt end
    					rec.score = _threat_record_score(rec)
    					rec.tier = rec.committed and rec.target_me and (rec.hard_disabler and 3 or 2)
    					or (rec.target_me and not rec.is_horde and 1 or 0)
    					mod._threat_cache[e] = rec
    					seen[e] = true

    					-- V4.2.1 KNOWN EXPLOIT detector. This is deliberately NOT part of normal
    					-- boss interrupt policy. Bug #125508 was reported on Chasm Station, but the
    					-- current game dump does not make `km_station` part of the shield definition.
    					-- Both ordinary Captains and both Karnak Twins declare the same
    					-- `toughness_armor_type = armor_types.void_shield`, so candidate selection
    					-- follows that code-backed shield family rather than mission id.
    					--
    					-- IMPORTANT: shared void_shield armor is not proof that #125508 reproduces
    					-- identically for every encounter; Twins use different toughness templates.
    					-- The user explicitly wants the exploit attempted on every current member of
    					-- this family. Keep the attempt narrow: first 2.5 s of real LOS, <=12 m,
    					-- Voltaic Emitter, 3 charges and normal Daemonhost/Poxburster safety gates.
    					--
    					-- RELEASE RECHECK GATE: on/after 2026-09-29 and on EVERY later ZIP/code
    					-- modification, check bug #125508, patch notes and a fresh dump. Rebuild
    					-- CAPTAIN_VOID_SHIELD_BREEDS from all Captain breeds that still declare
    					-- armor_types.void_shield. If Fatshark fixes the bug, disable/remove this path.
    					if name and CAPTAIN_VOID_SHIELD_BREEDS[name]
    						and has_los and rec.first_los_t
    						and mt - rec.first_los_t <= CFG.AUTO_F_VOID_SHIELD_EXPLOIT_FIRST_LOS_WINDOW
    						and d <= CFG.AUTO_F_VOID_SHIELD_EXPLOIT_MAX_DISTANCE then
    						if not summary.captain_void_shield_exploit or d < (summary.captain_void_shield_exploit.distance or math.huge) then
    							summary.captain_void_shield_exploit = rec
    						end
    					end

    					-- v4.5.40: offensive Emitter candidates use live range/visibility, NOT
    					-- the defensive TTI heuristic. Do not count passive Daemonhosts,
    					-- Poxbursters or enemy units outside a meaningful approach window.
    					if active and (awake17 or not _unaggroed(e))
                            and (awake17 or not tags.witch) and not (name and BURSTERS[name])
                            and (not daemon17 or awake17) then
    						if d <= 8.0 and (has_los or (target_me and d <= 4.5)) then
    							summary.offense_near = summary.offense_near + 1
    						end
    						if d <= 9.0 and has_los and (tags.elite or tags.special) then
    							summary.offense_elites = summary.offense_elites + 1
    						end
    						if boss_class and d <= 10.0 and has_los then
    							if not summary.offense_boss or d < summary.offense_boss.distance then
    								summary.offense_boss = rec
    							end
    						end
    					end

    					if rec.score > 0 then ranked[#ranked + 1] = rec end
    					if hard and active and d <= 18 then
    						summary.active_disablers = summary.active_disablers + 1
    						if (committed and tti and tti <= 0.85) or (d <= 5.0 and closing >= 2.0) then
    							summary.offense_disabler_imminent = summary.offense_disabler_imminent + 1
    						end
    					end
    					if d <= 13 and (tags.witch or daemon17) and not awake17 then
    						summary.daemonhost_near = true
    						if not summary.daemonhost_distance or d < summary.daemonhost_distance then summary.daemonhost_distance = d end
    					end
    					if name and BURSTERS[name] and d <= 12 then
    						summary.burster_near = true
    						if not summary.burster_distance or d < summary.burster_distance then summary.burster_distance = d end
    					end
    					local extreme_close = d <= 1.75
    					if d <= pressure_radius and (target_me or extreme_close) then
    						summary.pressure_total = summary.pressure_total + 1
    						if hard or tags.elite or tags.special then summary.pressure_danger = summary.pressure_danger + 1 end
    					end
    					if ranged and target_me and has_los and d <= (_opt("auto_f_emitter_ranged_distance", 30)) then
    						summary.targeted_ranged = summary.targeted_ranged + 1
    					end
    					if ranged and tags.elite and active and has_los
    						and d <= (_opt("auto_f_emitter_ranged_distance", 30))
    						and not tags.witch and not _is_daemonhost(e) then
    						summary.ranged_elites_visible = summary.ranged_elites_visible + 1
    					end
    					if rec.committed and rec.hard_disabler and rec.target_me then
    						if not summary.critical or (rec.tti or 99) < (summary.critical.tti or 99) then summary.critical = rec end
    					end
    					local sniper_dodge = name and SNIPERS[name] and rec.has_los and _opt("threat_auto_dodge_sniper", true)
    					local direct_dodge = rec.committed and (name and (BURSTERS[name] or MUTANTS[name]) or sniper_dodge)
    						and (rec.target_me or (name and BURSTERS[name]))
    					if direct_dodge then
    						if not summary.dodge_direct or (rec.tti or 99) < (summary.dodge_direct.tti or 99) then
    							summary.dodge_direct = rec
    						end
    					elseif rec.committed and rec.hard_disabler and rec.target_me then
    						-- Hound/Trapper prefer a valid Voltaic interrupt; dodge is their fallback.
    						if not summary.dodge_fallback or (rec.tti or 99) < (summary.dodge_fallback.tti or 99) then
    							summary.dodge_fallback = rec
    						end
    					end

    					-- V4.2.3: ordinary and elite melee can now own a real defensive dodge.
    					-- Prefer the soonest impact, then the closer attacker. Hard disablers keep
    					-- their separate F-first/direct queues above and are not duplicated here.
    					if rec.committed and rec.melee_damage_family and rec.target_me
    						and _opt("threat_auto_dodge_melee", true) then
    						local cur = summary.dodge_melee
    						local rt, ct = rec.tti or 99, cur and (cur.tti or 99) or 99
    						if not cur or rt < ct - 0.01
    							or (math.abs(rt - ct) <= 0.01 and (rec.distance or 999) < (cur.distance or 999)) then
    							summary.dodge_melee = rec
    						end
    					end
    				end
    			end
    		end
    	end
    	for unit, rec in pairs(mod._threat_cache) do
    		if not seen[unit] and ((rec.last_seen_t or -100) < t - 1.0 or not HEALTH_ALIVE[unit]) then mod._threat_cache[unit] = nil end
    	end
    	table.sort(ranked, function(a, b)
    		if a.score == b.score then return (a.tti or 99) < (b.tti or 99) end
    		return a.score > b.score
    	end)
    	summary.top = ranked[1]
    	mod._threat_ranked = ranked
    	mod._threat_summary = summary
    	mod._threat_last_scan_t = t
        local core=get_mod('SmartCombatCore')
        if core and core.smart_api then
            core.smart_api:publish('SmartPetCommander','companion',
                {phase='threat_scan',count=#ranked,active=summary.top~=nil},.75,t)
        end
    	mod._threat_force_scan = false
    end


end
