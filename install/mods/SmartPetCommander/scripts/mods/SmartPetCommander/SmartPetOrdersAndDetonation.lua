-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 4600-5303
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _aimed_unit = shared._aimed_unit
    local _breed_name = shared._breed_name
    local _dbg = shared._dbg
    local _dbg_slow = shared._dbg_slow
    local _dh_order_blocked = shared._dh_order_blocked
    local _dh_awake = shared._dh_awake
    local _is_daemonhost = shared._is_daemonhost
    local _dog_engaged = shared._dog_engaged
    local _env = shared._env
    local _exec_marked = shared._exec_marked
    local _exec_refresh = shared._exec_refresh
    local _has_rule = shared._has_rule
    local _is_enemy = shared._is_enemy
    local _main_now = shared._main_now
    local _mission_name = shared._mission_name
    local _opt = shared._opt
    local _own_pause_body = shared._own_pause_body
    local _panic_active = shared._panic_active
    local _pick_decoy = shared._pick_decoy
    local _pick_target = shared._pick_target
    local _pin_owner = shared._pin_owner
    local _read_camera = shared._read_camera
    local _rescue_units = shared._rescue_units
    local _score_unit = shared._score_unit
    local _skull_enemy_seen = shared._skull_enemy_seen
    local _skull_go_field = shared._skull_go_field
    local _skull_skill_preempt_active = shared._skull_skill_preempt_active
    local _smart_cap_gate = shared._smart_cap_gate
    local _smart_cap_tier = shared._smart_cap_tier
    local _wall_blocked = shared._wall_blocked
    local _wielded_slot_body = shared._wielded_slot_body
    local mod = shared.mod
    function _has_tag_talent_body(unit)
    	local te = ScriptUnit.has_extension(unit, "talent_system")
    	return _has_rule(te, special_rules.cryptic_servo_skull_improved_tagging)
    end

    -- V3.9: detect the ACTIVE Skitarii build instead of assuming one static talent tree.
    -- The result is cached for one second and invalidated immediately when the player unit
    -- changes.  This is enough to follow loadout/talent swaps while keeping the hot path
    -- essentially free.  max combat charges are cached too, so Redline/Power Generation
    -- style extra-charge builds automatically receive a larger resource budget.
    function _refresh_build_profile(t, unit, force)
    	if not unit then
    		mod._build_profile_unit = nil
    		mod._build_profile_t = t or -100
    		mod._build_improved_tagging = false
    		mod._build_medicae = false
    		mod._build_purgator = false
    		mod._build_combat_max = 0
    		return
    	end

    	if not force and mod._build_profile_unit == unit
    		and t - (mod._build_profile_t or -100) < CFG.BUILD_PROFILE_PROBE_INTERVAL then
    		return
    	end

    	local old_tag = mod._build_improved_tagging
    	local old_heal = mod._build_medicae
    	local old_flame = mod._build_purgator
    	local old_max = mod._build_combat_max

    	local te = ScriptUnit.has_extension(unit, "talent_system")
    	local has_tag = _has_rule(te, special_rules.cryptic_servo_skull_improved_tagging)
    	local has_heal = _has_rule(te, special_rules.cryptic_servo_skull_inject_ally)
    	local has_flame = _has_rule(te, special_rules.cryptic_servo_skull_flamethrower)

    	local maxc = 0
    	local ae = ScriptUnit.has_extension(unit, "ability_system")
    	if ae then
    		local ok_max, live_max = pcall(ae.max_ability_charges, ae, "combat_ability")
    		if ok_max and live_max then
    			maxc = live_max
    		end
    	end

    	mod._build_profile_unit = unit
    	mod._build_profile_t = t
    	mod._build_improved_tagging = has_tag
    	mod._build_medicae = has_heal
    	mod._build_purgator = has_flame
    	mod._build_combat_max = maxc

    	if mod._order_build_logged_unit ~= unit or old_tag ~= has_tag or old_heal ~= has_heal or old_flame ~= has_flame or old_max ~= maxc then
            mod._order_build_logged_unit = unit
    		mod:info(string.format("SmartPet BUILD 4.5.46 improved_tagging=%s medicae=%s purgator=%s combat_max=%.2f",
    			tostring(has_tag), tostring(has_heal), tostring(has_flame), tonumber(maxc) or 0))
    	end
    end

    -- Current-target visibility timeout (dog). The pick-time LOS gate only filters NEW
    -- targets; one acquired in sight and then gone a floor below or around two corners
    -- would keep soaking re-orders forever. Pins, rescue targets and (with their
    -- exemption on) hunt specials are never dropped, and the grace period keeps ordinary
    -- strafing behind cover from flapping the target. Returns the (possibly zeroed) score.
    CUR_LOS_GRACE = 2.5

    function _cur_los_tick(t, ctx, cur_target, cur_score, rescue, cur_name)
    	local env = _env(ctx)
    	if not env.require_los or not _opt("dog_los_current", true) then
    		return cur_score
    	end
    	-- In-flight grace: a fresh order needs travel time before the timeout may judge it,
    	-- or every longer run would be cancelled the moment the player looks away - churning
    	-- exactly the marker/voice-line spam the engaged skip exists to remove.
    	if t - mod._target_acquired_t < 4 then
    		return cur_score
    	end
    	if mod._cur_los_unit ~= cur_target then
    		mod._cur_los_unit = cur_target
    		mod._cur_los_t = t
    	end
    	if t - mod._cur_los_scan_t >= 0.3 then
    		mod._cur_los_scan_t = t
    		local keep = false
    		local name = _breed_name(cur_target)
    		local is_hunter = name and (SNIPERS[name] or TRAPPERS[name] or BOMBERS[name]) or false
    		if is_hunter and env.los_hunt_exempt
    			or rescue and rescue[cur_target]
    			or _exec_marked(cur_target)
    			or ctx.companion and _pin_owner(cur_target) == ctx.companion then
    			keep = true
    		else
    			local ok_cam, p = pcall(_read_camera, ctx.player)
    			local tpos = mod._unit_root_position(cur_target)
    			if not ok_cam or not p or not tpos then
    				-- Cannot judge visibility: fail open, keep the target.
    				keep = true
    			elseif not _wall_blocked(p, tpos + Vector3(0, 0, 1.3), cur_target) then
    				keep = true
    			end
    		end
    		if keep then
    			mod._cur_los_t = t
    		end
    	end
    	if t - mod._cur_los_t > CUR_LOS_GRACE then
    		_dbg(t, "current target unseen for %.1fs (%s) - releasing it", CUR_LOS_GRACE, tostring(cur_name))
    		return 0
    	end
    	return cur_score
    end

    function mod._skull_target_stagger_count(unit)
    	local blackboards = rawget(_G, "BLACKBOARDS")
    	local bb = blackboards and blackboards[unit]
    	local direct = bb and tonumber(bb.stagger_count)
    	if direct then return math.max(0, direct) end
    	local stagger = bb and bb.stagger
    	local nested = stagger and tonumber(stagger.stagger_count)
    	if nested then return math.max(0, nested) end
    	return 0
    end

    function mod._skull_finish_same_target(t, unit)
    	if not unit or not HEALTH_ALIVE[unit] then return false end
    	local tr = mod._threat_cache and mod._threat_cache[unit]
    	local imminent = tr and tr.target_me and (tr.committed
    		or (tr.tti and tr.tti <= CFG.SMART_CAP_FINISH_TARGET_TTI)
    		or (tr.distance and tr.distance <= CFG.SMART_CAP_FINISH_TARGET_NEAR)) or false
    	local valid, hp, bleed, fire, warp, toxin = mod._smart_doomed_state(t, unit)
    	local controlled_or_dot = mod._skull_target_stagger_count(unit) > 0
    		or (valid and ((bleed or 0) > 0 or fire or warp or toxin))
    	local low_finish = valid and hp <= CFG.SMART_CAP_FINISH_TARGET_HP and controlled_or_dot
    	if imminent then return true, "threat" end
    	if low_finish then return true, "controlled-dot-lowhp" end
    	return false
    end

    function _auto_tick(t, ctx)
    	local panic = _panic_active()
    	if not panic and not mod:get("auto_enabled") then
    		_dbg_slow(t, "auto-attack is OFF (auto_enabled=false) - toggle it in settings or with the keybind")
    		return
    	end
    	-- Per-companion switches under the master toggle, so a player of both classes can
    	-- automate one companion and keep full manual control of the other.
    	if ctx.kind == KIND_DOG and not _opt("dog_auto_enabled", true) then
    		_dbg_slow(t, "mastiff auto-attack is switched off (per-companion checkbox in the Cyber-Mastiff group)")
    		return
    	end
    	if ctx.kind == KIND_SKULL and not _opt("skull_auto_enabled", true) then
    		_dbg_slow(t, "servo-skull auto-attack is switched off (per-companion checkbox in the Servo-skull group)")
    		return
    	end
    	if ctx.kind == KIND_SKULL and (mod._heal_auto_stage or mod._flame_auto_stage or mod._auto_f_request
    		or _main_now() < (mod._auto_f_lock_until or 0)) then
    		_dbg(t, mod._heal_auto_stage and "auto-heal is arming/aiming - attack orders paused until the revive order is released"
    			or mod._flame_auto_stage and "auto-flame is arming/aiming - attack orders paused until the Purgator order is released"
    			or "Smart Auto-F is firing - attack orders paused briefly so capacitance can settle")
    		return
    	end
    	if ctx.kind == KIND_SKULL and _skull_skill_preempt_active() then
    		_dbg(t, "servo-skull skill preemption (%s) - attack re-order paused until the skull returns to following", tostring(mod._skull_skill_preempt_reason))
    		return
    	end
    	if panic then
    		_dbg_slow(t, "PANIC MODE active - charge gate bypassed, attacking regardless of ability charges")
    	end
    	local dh_full_stop = _opt("dh_full_stop", false)
    	if mod._dh_near and dh_full_stop then
    		_dbg_slow(t, "daemonhost protection: auto-attack fully stopped (daemonhost within %d m)", mod:get("dh_dist") or 25)
    		return
    	end
    	local dh_divert = mod._dh_near and _opt("dh_divert", true) and not dh_full_stop
    	-- Dog only: enemies currently holding a teammate (hound on top, mutant carrying,
    	-- trapper whose net landed, spawn/beast eating). Non-nil only when there is at
    	-- least one such enemy right now.
    	local rescue = _rescue_units(t, ctx)
    	_exec_refresh(t, ctx)
    	-- A just-pressed order key holds auto-attack unconditionally for a moment, even
    	-- with the manual pause disabled: the explicit press must reach the input poll
    	-- before an auto pick can overwrite the single pending-order slot.
    	if t - mod._order_key_t < 0.6 then
    		_dbg(t, "paused: order-key press in flight")
    		return
    	end
    	if mod:get("manual_pause_enabled") and t - mod._last_manual_t < (mod:get("manual_pause_time") or 2) then
    		-- A teammate being held outranks the courtesy pause after a manual order.
    		if not rescue then
    			_dbg(t, "paused after manual order")
    			return
    		end
    		_dbg(t, "manual-order pause bypassed: an ally is being held by a disabler")
    	end
    	local ok_mn, mission_name = pcall(_mission_name)
    	mission_name = ok_mn and mission_name or nil
    	if mission_name and NON_AGGRESSIVE_LEVELS[mission_name] then
    		if not mod:get("auto_in_training") then
    			_dbg(t, "training area (%s): auto-attack off here; enable 'Attack in training areas' to try", mission_name)
    			return
    		end
    		_dbg(t, "training area (%s): attempting order (may not work - game keeps companion passive here)", mission_name)
    	end
    	local companion = ctx.companion
    	if not companion or not ALIVE[companion] then
    		_dbg(t, "companion unit not found via spawner - sending orders anyway")
    	elseif ctx.kind == KIND_SKULL then
    		-- Only the skull publishes a busy state; the mastiff has no such field and
    		-- accepts a new order at any point of its run.
    		local state = _skull_go_field(companion, "state")
    		if state and state ~= STATES.following and state ~= STATES.following_shooting and state ~= STATES.following_shooting_ability then
    			_dbg(t, "skull busy (state %s), skipping", state)
    			return
    		end
    	end
    	local ok_cs, own_needs_help = pcall(_own_pause_body, ctx.unit, ctx.kind)
    	if ok_cs and own_needs_help then
    		_dbg(t, "you are downed/disabled - auto-attack paused")
    		return
    	end
    	local ok_ws, wielded_slot = pcall(_wielded_slot_body, ctx.unit)
    	if ok_ws and wielded_slot == "slot_grenade_ability" then
    		_dbg(t, "blitz raised - auto-attack paused so the companion can settle for the order")
    		return
    	end
    	-- Build-adaptive: Improved Tagging is cached once per second by _think.  Without
    	-- that talent orders are free, so Smart Capacitance disappears completely and the
    	-- skull runs the aggressive timing profile.  With it, spending is decided AFTER a
    	-- target is known, because threat level determines how much reserve is worth keeping.
    	local has_tag_talent = ctx.kind == KIND_SKULL and mod._build_profile_unit == ctx.unit
    		and mod._build_improved_tagging or false
    	local prev_target = mod._current_target
        local priority_rescue = rescue and _pick_target(ctx, false, rescue) or nil
        if priority_rescue and (priority_rescue.rescue_tier or 0) <= 0 then
            priority_rescue = nil
        end
    	-- Manual target lock (mastiff): a manually ordered enemy stays THE target until it
    	-- dies. Priorities, the aim switch and the bleed hand-off all wait; a new manual
    	-- order replaces the lock. Three things end it early: the target getting pinned by
    	-- ANOTHER mastiff (our orders would be dead on arrival and only spam the whistle),
    	-- the daemonhost guard (mirrors the aim-switch re-check), and a teammate rescue -
    	-- which only BORROWS the dog: the lock resumes if the locked enemy is still alive.
    	local locked_target
    	if ctx.kind == KIND_DOG and _opt("dog_manual_lock", true) then
    		local mt = mod._manual_target
    		if mt and HEALTH_ALIVE[mt] and ScriptUnit.has_extension(mt, "smart_tag_system")
    			and _is_enemy(ctx.unit, mt) and not _dh_order_blocked(mt) then
    			local pin_owner = _pin_owner(mt)
    			if pin_owner and pin_owner ~= ctx.companion then
    				mod._manual_target = nil
    			elseif not priority_rescue then
    				locked_target = mt
    			end
    		else
    			mod._manual_target = nil
    		end
    	end
        local auto_top = not locked_target and not priority_rescue and _pick_target(ctx,false,rescue) or nil
        local priority_daemon = auto_top and _is_daemonhost(auto_top.unit)
            and _dh_awake(auto_top.unit) and auto_top or nil
    	local aim_target
    	if not locked_target and not priority_rescue and not priority_daemon and mod:get("aim_switch_enabled") then
    		local aimed = _aimed_unit(ctx.unit)
    		if aimed and HEALTH_ALIVE[aimed] and ScriptUnit.has_extension(aimed, "smart_tag_system")
    			and _is_enemy(ctx.unit, aimed) and (ctx.kind ~= KIND_SKULL or _skull_enemy_seen(aimed)) then
    			-- The aim override bypasses the whole priority table, so the daemonhost
    			-- guard has to be repeated here or a stray crosshair still sends the order.
                local valid_score = mod._pet_valid_auto_aim(ctx, aimed, rescue)
                if valid_score then
                    aim_target = aimed
                else
                    _dbg_slow(t, "aim switch ignored: target failed auto safety/priority/LOS/distance check")
                end
    		end
    	end
    	local target_unit, target_name, target_dist, target_score
        if priority_rescue then
            target_unit, target_name, target_dist, target_score = priority_rescue.unit,
                priority_rescue.name, priority_rescue.dist, priority_rescue.score
            if priority_rescue.unit ~= prev_target then
                mod._target_acquired_t = t
                _dbg(t, "RESCUE tier %d: targeting %s", priority_rescue.rescue_tier or 1,
                    tostring(priority_rescue.name))
            end
    	elseif locked_target then
    		target_unit = locked_target
    		target_name = _breed_name(locked_target) or "target"
    		local pp = mod._unit_root_position(ctx.unit)
    		local ep = mod._unit_root_position(locked_target)
    		target_dist = pp and ep and Vector3.distance(pp, ep) or 0
    		target_score = 100
    		if locked_target ~= prev_target then
    			mod._target_acquired_t = t
    			_dbg(t, "manual lock: holding %s until it dies", tostring(target_name))
    		end
        elseif priority_daemon then
            target_unit,target_name,target_dist,target_score = priority_daemon.unit,
                priority_daemon.name,priority_daemon.dist,priority_daemon.score
            if target_unit~=prev_target then
                mod._target_acquired_t=t
                _dbg(t,"DAEMONHOST OFFENSE PRIORITY: switching to active %s",tostring(target_name))
            end
    	elseif aim_target then
        -- Aim override only after the same automatic safety and viability checks.
    		target_unit = aim_target
    		target_name = _breed_name(aim_target) or "target"
    		local pp = mod._unit_root_position(ctx.unit)
    		local ep = mod._unit_root_position(aim_target)
    		target_dist = pp and ep and Vector3.distance(pp, ep) or 0
    		target_score = 100
    		if aim_target ~= prev_target then
    			mod._target_acquired_t = t
    			_dbg(t, "aim switch: %s (auto gates validated)", tostring(target_name))
    		end
    	else
    		local cur_target = mod._current_target
    		local cur_score, cur_dist, cur_name = 0, nil, nil
    		if cur_target and HEALTH_ALIVE[cur_target] then
    			cur_score, cur_dist, cur_name = _score_unit(ctx, cur_target, rescue)
    		end
    		local released = false
    		if ctx.kind == KIND_DOG and cur_score and cur_score > 0 then
    			-- V3.9.3 Smart Doomed hand-off. A low-HP victim with convincing replicated
    			-- DoT state is already on the way out, so the mastiff can start useful work on
    			-- the next target. The unit is EXCLUDED from the immediate re-pick. The old
    			-- dog_bleed_* setting IDs are intentionally retained for profile compatibility;
    			-- they now tune the shared doomed probe's HP and bleed certainty thresholds.
    			if _opt("dog_bleed_release", true) and _dog_engaged(ctx, cur_target)
    				and not (rescue and rescue[cur_target]) then
    				local doomed, doomed_reason, doomed_hp, doomed_bleed = mod._smart_doomed_target(
    					t, cur_target, mod:get("dog_bleed_hp") or 10, mod:get("dog_bleed_stacks") or 5
    				)
    				if doomed then
    					cur_score = 0
    					released = true
    					_dbg(t, string.format(
    						"Smart Doomed hand-off: %s hp=%.1f%% bleed=%d reason=%s",
    						tostring(cur_name), tonumber(doomed_hp) or -1, tonumber(doomed_bleed) or 0, tostring(doomed_reason)
    					))
    				end
    			end
    			if not released then
    				cur_score = _cur_los_tick(t, ctx, cur_target, cur_score, rescue, cur_name)
    			end
    		end
    		local exclude = released and cur_target or nil
    		local burster_emergency = false
    		if cur_target and HEALTH_ALIVE[cur_target] and (not cur_score or cur_score == 0) then
    			local cur_bname = _breed_name(cur_target)
    			if cur_bname and BURSTERS[cur_bname] then
    				burster_emergency = true
    			end
    		end
    		-- An ally is being held and the dog is not already on one of the holders:
    		-- re-pick immediately, skipping the hold timer - every second is chip damage
    		-- on the held teammate. The emergency only counts when the pick actually
    		-- surfaces a holder (in reach, not gated away, winning the sort): otherwise a
    		-- rescue the mastiff structurally cannot perform would keep the switch timer
    		-- and the pin hold switched off for its whole duration.
    		local rescue_emergency, rescue_best = false, nil
    		if rescue and not (cur_target and rescue[cur_target] and cur_score and cur_score > 0) then
    			rescue_best = _pick_target(ctx, false, rescue, exclude)
    			if rescue_best and rescue_best.rescue then
    				rescue_emergency = true
    			end
    		end
    		-- Our own mastiff is mid-pin: the pin lasts until the victim dies, and any
    		-- re-order elsewhere releases it, so the pin is held BEFORE the score is
    		-- consulted - the pinned victim quickly drops out of range (score 0) as the
    		-- squad moves on. Only a real rescue - or a bleed hand-off - may end it early.
        if cur_target and _dh_order_blocked(cur_target) then
            cur_target,cur_score=nil,nil
        end
    		local own_pin = not released and _env(ctx).hold_pin and cur_target and HEALTH_ALIVE[cur_target]
    			and ctx.companion and _pin_owner(cur_target) == ctx.companion or false
    		if own_pin and not rescue_emergency then
    			target_unit = cur_target
    			target_name = cur_name or _breed_name(cur_target) or "target"
    			target_dist = cur_dist
    			target_score = cur_score and cur_score > 0 and cur_score or 1
    			_dbg(t, "holding pin on %s (kept regardless of range/priority)", tostring(target_name))
    		elseif cur_score and cur_score > 0 and not rescue_emergency then
    			local switch_delay = _env(ctx).switch
    			if t - mod._target_acquired_t >= switch_delay then
    				local best = _pick_target(ctx, false, rescue)
    				local best_tr = best and mod._threat_cache and mod._threat_cache[best.unit]
    				local cur_tr = mod._threat_cache and mod._threat_cache[cur_target]
    				local margin = _opt("threat_companion_switch_margin", CFG.THREAT_SWITCH_MARGIN)
    				local emergency_preempt = best_tr and best_tr.committed and best_tr.target_me
    					and ((best_tr.score or 0) >= ((cur_tr and cur_tr.score or 0) + 120))
    				if best and best.unit ~= cur_target and (emergency_preempt or best.score >= cur_score + margin) then
    					target_unit, target_name, target_dist, target_score = best.unit, best.name, best.dist, best.score
    					mod._target_acquired_t = t
    					_dbg(t, emergency_preempt and "Threat Engine emergency retarget: %s" or "stable switch to higher-priority target: %s", best.name)
    				else
    					target_unit, target_name, target_dist, target_score = cur_target, cur_name, cur_dist, cur_score
    				end
    			else
    				target_unit, target_name, target_dist, target_score = cur_target, cur_name, cur_dist, cur_score
    			end
    		else
    			local best = not burster_emergency and rescue_best or _pick_target(ctx, burster_emergency, rescue, exclude)
    			if best then
    				target_unit, target_name, target_dist, target_score = best.unit, best.name, best.dist, best.score
    				mod._target_acquired_t = t
    				if burster_emergency then
    					_dbg(t, "burster too close to someone - emergency switch to %s (shield/smoke checks skipped)", tostring(best.name))
    				elseif rescue_emergency and rescue[best.unit] then
    					_dbg(t, "RESCUE: %s is holding a teammate - sending the mastiff", tostring(best.name))
    				elseif released then
    					_dbg(t, "bleed hand-off: %s is bleeding out - mastiff moves to %s", tostring(cur_name), tostring(best.name))
    				end
    			end
    		end
    	end
    	local used_decoy = false
    	if not target_unit and dh_divert then
    		local decoy = _pick_decoy(ctx)
    		if decoy then
    			target_unit, target_name, target_dist, target_score = decoy.unit, decoy.name, decoy.dist, decoy.score
    			used_decoy = true
    			if target_unit ~= prev_target then
    				mod._target_acquired_t = t
    				_dbg(t, "daemonhost protection: no priority target - keeping the companion busy on %s so the game cannot pick the daemonhost", tostring(target_name))
    			end
    		else
    			_dbg_slow(t, "daemonhost protection: nothing to divert the companion onto (no other alerted enemy in range)")
    		end
    	end
    	if not target_unit then
    		_dbg(t, "no valid target (nothing scored > 0, blocked by shield/wall, or outside view cone)")
    		return
    	end
    	local is_new = target_unit ~= prev_target
    	local finish_refresh, finish_reason = false, nil
    	if not is_new and ctx.kind == KIND_SKULL then
    		finish_refresh, finish_reason = mod._skull_finish_same_target(t, target_unit)
    	end
        -- HOTFIX96: one command should settle before another auto selection
        -- overwrites the native whistle target. Never hold a teammate rescue.
        if ctx.kind == KIND_DOG and mod._pet_order_hold96 and
            mod._pet_order_hold96(target_unit,target_score,
                priority_rescue ~= nil or locked_target ~= nil or priority_daemon ~= nil,
                used_decoy,t) then
            return
        end
    	local interval = _env(ctx).interval
    	if used_decoy then
    		interval = math.min(interval, mod:get("dh_divert_interval") or 0.8)
    	end
    	-- Improved Tagging is the only build where a repeated skull order is expensive.
    	-- Keep the target-selection loop fast, but do not PAY for the same target more often
    	-- than the useful ~2 s command/buff window.  Switching to a NEW higher-priority
    	-- target is not delayed by this timer.
    	if finish_refresh then
    		interval = math.min(interval, CFG.SMART_CAP_FINISH_TARGET_REFRESH)
    	elseif ctx.kind == KIND_SKULL and has_tag_talent then
    		interval = math.max(interval, CFG.SMART_CAP_SAME_TARGET_REFRESH)
    	end
    	if not is_new and t - mod._last_order_t < interval then
    		return
    	end

    	-- V3.9.3: keep the Servo-Skull order itself through geometry, but do not spend
    	-- another Improved Tagging / Noospheric Command payment while the skull cannot
    	-- currently see the SAME target. This mirrors the current Auto Mark behaviour:
    	-- the target stays sticky, then receives an immediate refresh once skull LOS returns.
    	-- A NEW target is still allowed to receive its initial order through geometry so the
    	-- companion can retain/reposition toward it instead of having the order deleted.
    	if ctx.kind == KIND_SKULL and has_tag_talent and not is_new then
    		local skull = ctx.companion
    		local target_pos = mod._unit_root_position(target_unit)

    		if skull and ALIVE[skull] and target_pos then
    			local skull_pos = Unit.world_position(skull, 1)

    			if skull_pos and _wall_blocked(skull_pos, target_pos + Vector3(0, 0, 1.3), target_unit) then
    				_dbg_slow(t, "Noospheric refresh HOLD: same target is outside Servo-Skull LOS; order remains active")
    				return
    			end
    		end
    	end

    	-- V3.9 adaptive resource gate.  Only active for a build that REALLY has Improved
    	-- Tagging; free-order builds never touch combat-ability charge state.  Daemonhost
    	-- keep-busy can retain its explicit opt-in bypass, and close Trapper/Hound emergencies
    	-- retain the existing 'even at zero charge' bypass semantics.
    	if ctx.kind == KIND_SKULL and has_tag_talent and not panic and mod:get("gate_enabled") then
    		-- V3.9.3: for an expensive SAME-target refresh, do not buy another Noospheric
    		-- window when the shared Smart Doomed probe says replicated DoTs are already
    		-- very likely to finish the victim. The skull keeps the target and keeps firing;
    		-- only the extra payment is held. New targets are never suppressed.
    		-- Close Trapper/Hound emergencies retain absolute priority.
    		if not priority_rescue and not is_new and not finish_refresh and not (dh_divert and _opt("dh_override_gate", false)) then
    			local doomed_tier = _smart_cap_tier(target_name, target_dist, target_score)
    			if doomed_tier ~= "emergency" then
    				local doomed, doomed_reason, doomed_hp, doomed_bleed = mod._smart_doomed_target(
    					t, target_unit, mod._SMART_DOOMED_SKULL_HP, mod._SMART_DOOMED_SKULL_BLEED_STACKS
    				)
    				if doomed then
    					_dbg_slow(t, string.format(
    						"Noospheric refresh HOLD: Smart Doomed target=%s hp=%.1f%% bleed=%d reason=%s; skull keeps firing",
    						tostring(target_name), tonumber(doomed_hp) or -1, tonumber(doomed_bleed) or 0, tostring(doomed_reason)
    					))
    					return
    				end
    			end
    		end

    		if dh_divert and _opt("dh_override_gate", false) then
    			_dbg_slow(t, "Smart Capacitance bypassed: daemonhost keep-busy override")
    		else
    			local cap_ok, tier, total, post_total, maxc, reserve, emergency_bypass, cap_cost, cap_minimum, cap_left =
    				_smart_cap_gate(ctx.unit, ctx.companion, target_name, target_dist, target_score,
                    priority_rescue ~= nil)
    			if emergency_bypass then
    				_dbg_slow(t, string.format("Smart Capacitance: %s emergency bypass for %s", tostring(tier), tostring(target_name)))
    			elseif not cap_ok then
    				_dbg(t, string.format("Smart Capacitance HOLD: %s target=%s total=%.2f post=%.2f reserve=%.2f max=%.2f cost=%.2f min=%.2f buff_left=%.2f",
    					tostring(tier), tostring(target_name), tonumber(total) or -1, tonumber(post_total) or -1,
    					tonumber(reserve) or -1, tonumber(maxc) or -1, tonumber(cap_cost) or -1,
    					tonumber(cap_minimum) or -1, tonumber(cap_left) or -1))
    				return
    			end
    		end
    	end

    	-- Already biting or pinning exactly this target: nothing to gain from a re-order,
    	-- it only spams the marker and the whistle line. Re-orders resume automatically the
    	-- moment the dog's replicated target drifts to something else. Two bounds: the
    	-- game's order tag lives 25 s and a lapsed tag silently hands the dog back to its
    	-- own target selection, so one refresh still goes out before expiry; and daemonhost
    	-- keep-busy (decoy) orders keep their fast cadence - the fresh tag IS their point.
    	if not is_new and not used_decoy and ctx.kind == KIND_DOG
    		and t - mod._last_order_t < 20 and _dog_engaged(ctx, target_unit) then
    		return
    	end
    	if finish_refresh then
    		_dbg_slow(t, "finish same target: %s reason=%s - immediate skull re-order allowed", tostring(target_name), tostring(finish_reason))
    	end
    	if mod._pending_order then
    		mod._pending_stale = mod._pending_stale + 1
    		if mod._pending_stale >= 20 then
    			_dbg_slow(t, "WARNING: orders are queued but the smart_tag input poll never consumes them - InputService._get hook is not firing")
    		end
    	else
    		mod._pending_stale = 0
    	end
    	mod._current_target = target_unit
    	mod._pending_order = {
            rescue_tier = rescue and mod._pet_policy.rescue_tier(rescue[target_unit]) or 0,
    		unit = target_unit,
    		name = target_name,
    		dist = target_dist,
    		score = target_score,
    		expire_t = _main_now() + 0.5,
    		source = "auto",
    	}
    	mod._n_queued = (mod._n_queued or 0) + 1
    	_dbg(t, "queued: %s (prio %d) - waiting for smart_tag input poll", tostring(target_name), target_score or 0)
    end

    -- Auto-detonation ("подрыв"). The Detonation blitz (special rule adamant_whistle)
    -- explodes at the DOG's position: 4 m frag blast plus a 5 m electrocute-stagger shout.
    -- While biting a monster the dog is glued to it, so firing the blitz in that window
    -- centres the whole package on the boss. The blitz is a normal grenade-key action,
    -- so the mod presses it the same way it already synthesizes the smart_tag input.
    DET_RADIUS = 2.6
    DET_DWELL = 0.2
    DET_COOLDOWN = 3
    DET_CLUSTER_RADIUS = 4.25
    DET_CLUSTER_SCAN_INTERVAL = 0.15
    DET_HIGH_VALUE_CLUSTER = 3
    DET_GENERIC_CLUSTER = 5

    -- Full-auto Detonation policy for the mastiff. Bosses and exact teammate-rescue
    -- disablers are emergency targets and may spend the last charge. On ordinary
    -- specials/elites the mod is deliberately economical: it only spends while the
    -- Blitz is FULL and the dog is physically inside a worthwhile enemy cluster.
    -- This makes "never press F/G manually" viable without dumping charges into lone trash.
    function _det_target_info(unit, rescue)
    	if not unit or not HEALTH_ALIVE[unit] then
    		return nil
    	end
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local breed = ude and ude:breed()
    	local tags = breed and breed.tags
    	if not tags or (tags.witch and not _dh_awake(unit)) then
    		return nil
    	end
    	local name = breed and breed.name
    	if rescue and rescue[unit] then
    		return "rescue", tags, name
    	end
    	if tags.monster or (tags.witch and _dh_awake(unit)) then
    		return "boss", tags, name
    	end
    	if (tags.captain or tags.cultist_captain) and _opt("dog_det_captains", false) then
    		return "captain", tags, name
    	end
    	if TRAPPERS[name] or FLAMERS[name] or BOMBERS[name] or SNIPERS[name]
    		or PLASMA[name] or GUNNERS[name] or SHOTGUNNERS[name] then
    		return "high", tags, name
    	end
    	if tags.special or tags.elite then
    		return "generic", tags, name
    	end
    	return nil
    end

    function _det_cluster_count_body(dog)
    	local side_sys = Managers.state.extension:system("side_system")
    	if not side_sys then
    		return 0
    	end
    	local side = side_sys:get_side_from_name(side_sys:get_default_player_side_name())
    	local enemies = side and side:relation_units("enemy")
    	if not enemies then
    		return 0
    	end
    	local dpos = mod._unit_root_position(dog)
    	if not dpos then
    		return 0
    	end
    	local n = 0
    	for i = 1, #enemies do
    		local enemy = enemies[i]
    		if HEALTH_ALIVE[enemy] then
    			local epos = mod._unit_root_position(enemy)
    			if epos and Vector3.distance(dpos, epos) <= DET_CLUSTER_RADIUS then
    				n = n + 1
    			end
    		end
    	end
    	return n
    end

    function _det_cluster_count(t, dog)
    	if mod._det_cluster_dog == dog and t - (mod._det_cluster_t or -100) < DET_CLUSTER_SCAN_INTERVAL then
    		return mod._det_cluster_n or 0
    	end
    	mod._det_cluster_dog = dog
    	mod._det_cluster_t = t
    	local ok, n = pcall(_det_cluster_count_body, dog)
    	mod._det_cluster_n = ok and n or 0
    	return mod._det_cluster_n
    end

    local whistle_slot,whistle_lane="grenade_ability","grenade_ability_action"
    local whistle_press,whistle_hold="grenade_ability_pressed","grenade_ability_hold"

    local function whistle_number(value)
        return type(value)=="number" and value>=0 and value<math.huge
    end

    function mod._whistle_pool103(ae,pool)
        if not ae or ae:get_target_ability_resource_pool(whistle_slot)~=pool
            or ae:uses_ability_charges(whistle_slot)~=true
            or ae:ability_enabled(pool)~=true or ae:can_use_ability(whistle_slot)~=true then return end
        local charges,maximum=ae:remaining_ability_charges(pool),ae:max_ability_charges(pool)
        if whistle_number(charges) and whistle_number(maximum) and maximum>0 and charges<=maximum then
            return charges,maximum
        end
    end

    local function whistle_native(unit)
        local core=get_mod("SmartCombatCore")
        if not unit or not core or not core._registered_targeting_context18 then return end
        local _,registered=core._registered_targeting_context18()
        if registered~=unit then return end
        local clock=core and core.smart_time
        local fixed=clock and clock:now("fixed")
        local wm=Managers.world
        local session=Managers.state and Managers.state.game_session
        local ae=ScriptUnit.has_extension(unit,"ability_system")
        if not (ae and ae._is_local_unit==true and ae._unit==unit and not ae.__deleted and session
            and wm and wm:is_world_enabled("level_world") and ae._world==wm:world("level_world")
            and whistle_number(fixed) and whistle_number(session.fixed_time_step) and session.fixed_time_step>0) then return end
        local handler=ae._action_handler
        local lane=handler and handler._registered_components and handler._registered_components[whistle_lane]
        local data=ae._abilities and ae._abilities[whistle_lane]
        local ability=data and data.ability
        local template=data and data.ability_template
        if not (lane and lane.component and lane.component.template_name=="adamant_whistle"
            and ability and ability.name=="adamant_whistle" and ability.ability_template=="adamant_whistle"
            and ability.usage_cost_type=="charges"
            and template and template.actions and template.action_inputs) then return end
        local pool=ae:get_target_ability_resource_pool(whistle_slot)
        if type(pool)~="string" or not ae._ability_components or not ae._ability_components[pool] then return end
        return ae,handler,lane,ability,pool,template,session,fixed,clock
    end

    local function whistle_current(tx)
        local ae,handler,lane,ability,pool,template,session,fixed,clock=whistle_native(tx.unit)
        if ae~=tx.extension or not lane or handler~=tx.handler or lane.component~=tx.component
            or ability~=tx.ability or pool~=tx.pool or template~=tx.template or session~=tx.session
            or ae._ability_components[pool]~=tx.pool_component
            or clock:generation()~=tx.generation or clock:simulation_generation()~=tx.simulation then return end
        return lane,fixed
    end

    local function whistle_aim(tx,lane)
        local component=lane.component
        local running=lane.running_action
        return running and running._ability_extension==tx.extension and running._ability==tx.ability
            and running:action_settings()==tx.aim and component.current_action_name=="action_aim"
            and component.used_input==whistle_press and component.action_context_id==tx.aim_context
            and whistle_number(component.start_t) and component.start_t>=tx.press_fixed
            and component.start_t<=tx.aim_deadline
    end

    local function whistle_retire(tx,state,reason,payment)
        if mod._det_stage~=tx then return end
        mod._det_stage=nil
        mod._det_last_receipt146={state=state,reason=reason,payment=payment or "UNKNOWN",effect="SERVER_UNVERIFIED"}
        _dbg(mod._pet_clock_main_next21 or 0,"whistle %s: %s (%s)",state,tostring(reason),payment or "UNKNOWN")
    end

    local function whistle_cancel(tx,lane,fixed,reason)
        if lane and tx.emitted and whistle_aim(tx,lane) then
            tx.handler:stop_action(whistle_lane,"interrupted",nil,fixed)
        end
        whistle_retire(tx,"CANCELLED",reason)
    end

    function mod._det_reset146()
        local tx=mod._det_stage
        if not tx then return end
        local lane,fixed
        if tx.extension then lane,fixed=whistle_current(tx) end
        whistle_cancel(tx,lane,fixed,"context-reset")
    end

    local function whistle_opportunity(tx,t)
        if not _opt("dog_det_enabled",false) or not ALIVE[tx.dog] or not HEALTH_ALIVE[tx.target] then return false end
        local spawner=ScriptUnit.has_extension(tx.unit,"companion_spawner_system")
        local dogs=spawner and spawner:companion_units()
        local target_id=_skull_go_field(tx.dog,"target_unit_id")
        if not dogs or dogs[1]~=tx.dog or not target_id or target_id==NetworkConstants.invalid_game_object_id
            or Managers.state.unit_spawner:unit(target_id)~=tx.target then return false end
        local rescue=tx.reason=="rescue" and _rescue_units(t,{unit=tx.unit,companion=tx.dog,kind=KIND_DOG})
        if _det_target_info(tx.target,rescue)~=tx.reason then return false end
        local core=get_mod("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        if not dh or dh.sleeping_near(tx.dog,DET_RADIUS+3.0) or mod._dodge_request or mod._slide_request
            or mod._order_cancel or mod._flame_auto_stage or mod._heal_auto_stage or mod._base_skill_auto_stage
            or core._auto_block_required or core._pending_push or core._parry_request
            or (core._input_veto_until or 0)>t then return false end
        local dog_pos,target_pos=mod._unit_root_position(tx.dog),mod._unit_root_position(tx.target)
        return dog_pos and target_pos and Vector3.distance(dog_pos,target_pos)<=DET_RADIUS
    end

    local function whistle_begin(tx,t)
        local ae,handler,lane,ability,pool,template,session,fixed,clock=whistle_native(tx.unit)
        if not ae or lane.running_action or lane.component.current_action_name~="none" then return false end
        local component=lane.component
        local aim,order=template.actions.action_aim,template.actions.action_order_companion
        local press,release=template.action_inputs.aim_pressed,template.action_inputs.aim_released
        local chain=aim and aim.allowed_chain_actions and aim.allowed_chain_actions.aim_released
        local charges,max_charges=mod._whistle_pool103(ae,pool)
        local balance=ae:remaining_ability_resource(pool)
        local maximum=NetworkConstants and NetworkConstants.action_context_id and NetworkConstants.action_context_id.max
        if not (aim and aim.kind=="shout_aim" and whistle_number(aim.minimum_hold_time)
            and chain and chain.action_name=="action_order_companion" and order and order.kind=="order_companion"
            and press and whistle_number(press.buffer_time) and release and whistle_number(release.buffer_time)
            and whistle_number(maximum) and maximum>0 and whistle_number(component.action_context_id)
            and whistle_number(balance) and whistle_number(charges) and charges>=1
            and (tx.reason=="rescue" or tx.reason=="boss" or charges>(_opt("dog_det_keep_charges",0) or 0))
            and ((tx.reason~="generic" and tx.reason~="high") or charges==max_charges)
            and ae:action_input_is_currently_valid(whistle_lane,"aim_pressed",whistle_press,fixed)==true
            and whistle_opportunity(tx,t)) then return false end
        tx.extension,tx.handler,tx.component,tx.ability=ae,handler,component,ability
        tx.pool,tx.template,tx.session,tx.aim,tx.order=pool,template,session,aim,order
        tx.pool_component=ae._ability_components[pool]
        tx.generation,tx.simulation=clock:generation(),clock:simulation_generation()
        tx.press_fixed,tx.balance,tx.charges,tx.max_charges=fixed,balance,charges,max_charges
        tx.initial_context=component.action_context_id
        tx.aim_context=math.index_wrapper(tx.initial_context+1,maximum)
        tx.order_context=math.index_wrapper(tx.aim_context+1,maximum)
        tx.aim_deadline=fixed+press.buffer_time+session.fixed_time_step*2
        tx.release_window=release.buffer_time+session.fixed_time_step*2
        tx.phase="WAIT_AIM"
        return true
    end

    local function whistle_reload20(tx)
        local core=get_mod("SmartCombatCore")
        local api=core and core.smart_api
        return not api or not api.reload_protection19 or api:reload_protection19(tx.unit)
    end
    function mod._det_input146(service,action,t,real,other_real)
        local tx=mod._det_stage
        if not tx or (tx.service and tx.service~=service) then return end
        if other_real==true or real==true then
            if tx.phase~="ORDER" then whistle_retire(tx,"CANCELLED","physical-G") end
            return
        end
        if whistle_reload20(tx) then
            if (tx.phase=="REQUEST" or tx.phase=="ARMED") and not tx.emitted then
                whistle_retire(tx,"CANCELLED","reload-deferred20")
            elseif tx.phase~="ORDER" and tx.phase~="RELEASE" then tx.cancel_requested=true end
            return
        end
        if tx.phase=="REQUEST" or tx.phase=="ARMED" then
            if real==false and other_real==false and whistle_begin(tx,t) then
                tx.service=service
                if action==whistle_press then tx.emitted=true
                else tx.phase="ARMED" end
                return true
            end
            return
        end
        local lane,fixed=whistle_current(tx)
        if not lane then return end
        if action~=whistle_hold or tx.phase=="ORDER" then return end
        if tx.phase=="CANCEL" then
            if whistle_aim(tx,lane) then return true end
            return
        end
        if tx.phase=="WAIT_AIM" then
            if whistle_aim(tx,lane) then
                tx.phase=tx.cancel_requested and "CANCEL" or "AIM"
                if tx.phase=="CANCEL" then return true end
            elseif lane.component.action_context_id==tx.initial_context and fixed<=tx.aim_deadline then return true
            else return end
        end
        if tx.phase=="RELEASE" then
            if whistle_aim(tx,lane) then return fixed~=tx.release_fixed end
            return
        end
        if tx.phase=="AIM" and whistle_aim(tx,lane) then
            local charges,max_charges=mod._whistle_pool103(tx.extension,tx.pool)
            if real~=false or other_real~=false or not whistle_opportunity(tx,t)
                or not charges or max_charges~=tx.max_charges or charges<tx.charges then
                tx.phase="CANCEL"
                return true
            end
            -- Only fresh native credit can raise the baseline. Payment and
            -- effect still require the existing exact order/finish receipts.
            tx.charges=charges
            if fixed>=lane.component.start_t+tx.aim.minimum_hold_time
                and tx.extension:action_input_is_currently_valid(whistle_lane,"aim_released",whistle_hold,fixed)==true then
                tx.phase,tx.release_fixed="RELEASE",fixed
                tx.release_deadline=fixed+tx.release_window
                return false
            end
            return true
        end
    end

    mod:hook_safe("ActionOrderCompanion","start",function(action,settings,t,_scale,params)
        local tx=mod._det_stage
        if not tx or tx.phase~="RELEASE" or tx.order~=settings then return end
        local lane=whistle_current(tx)
        if not (lane and lane.running_action==action and action._ability_extension==tx.extension
            and action._ability==tx.ability and action._companion_unit==tx.dog
            and lane.component.previous_action_name=="action_aim" and lane.component.current_action_name=="action_order_companion"
            and lane.component.action_context_id==tx.order_context and lane.component.start_t==t
            and params and params.used_input==whistle_hold and lane.component.used_input==whistle_hold
            and t>=tx.release_fixed and t<=tx.release_deadline) then return end
        tx.phase,tx.order_start="ORDER",t
    end)

    mod:hook("ActionOrderCompanion","finish",function(func,action,reason,data,t,elapsed,settings,...)
        local tx=mod._det_stage
        local lane=tx and tx.phase=="ORDER" and settings==tx.order and whistle_current(tx)
        if not (lane and lane.running_action==action and action._companion_unit==tx.dog
            and lane.component.action_context_id==tx.order_context and lane.component.start_t==tx.order_start) then
            return func(action,reason,data,t,elapsed,settings,...)
        end
        local before=tx.extension:remaining_ability_resource(tx.pool)
        local cost=tx.extension:get_ability_resource_cost_per_charge(whistle_slot)
        local buff=action._buff_extension
        local stats=buff and buff:stat_buffs()
        local scale=stats and (stats[tx.pool.."_resource_consumed_modifier"] or 1)
        local multiplier=stats and (stats[tx.pool.."_resource_consumed_multiplier"] or 1)
        scale=whistle_number(scale) and whistle_number(multiplier) and scale*multiplier or nil
        local flat=stats and (stats[tx.pool.."_resource_flat_consumed"] or 0)
        local free=buff and buff:has_keyword("free_ability_use")
        local result=func(action,reason,data,t,elapsed,settings,...)
        local after=tx.extension:remaining_ability_resource(tx.pool)
        local count=action._remaining_ability_charges_before_use_at_finish
        local requested=action._ability_cost_at_finish
        local precision=NetworkConstants.ability_resource_precision
        local expected=whistle_number(before) and whistle_number(cost) and whistle_number(count)
            and whistle_number(requested) and scale and flat and math.min(before,(math.min(count,requested)*cost+flat)*scale)
        local paid=not free and whistle_number(after) and expected and expected>0
            and whistle_number(precision) and precision>0 and math.abs(before-after-expected)<=1/precision
        whistle_retire(tx,"TERMINAL",reason,paid and "MATCHING_POOL_DEBIT" or "UNKNOWN")
        if paid and reason=="action_complete" and _opt("dog_det_notify",true) then
            mod:info(mod:localize("smartpet_det_fired"))
        end
        return result
    end)

    function _detonate_body(t, ctx)
        local tx=mod._det_stage
        if tx then
            if tx.phase~="ORDER" and whistle_reload20(tx) then
                if (tx.phase=="REQUEST" or tx.phase=="ARMED") and not tx.emitted then
                    whistle_retire(tx,"CANCELLED","reload-deferred20")
                elseif tx.phase=="RELEASE" then
                    -- The release edge was already delivered. Preserve its
                    -- exact native start observer until the existing bound.
                    local lane,fixed=whistle_current(tx)
                    if not lane or fixed>tx.release_deadline then
                        whistle_retire(tx,"UNCONFIRMED","reload-order-admission-retired20")
                    end
                else
                    tx.cancel_requested=true
                    local lane,fixed=whistle_current(tx)
                    if lane and whistle_aim(tx,lane) then
                        whistle_cancel(tx,lane,fixed,"reload-deferred20")
                    elseif not lane or fixed>tx.aim_deadline then
                        whistle_retire(tx,"UNCONFIRMED","reload-owner-retired20")
                    end
                end
                return
            end
            if tx.phase=="REQUEST" or tx.phase=="ARMED" then
                if t>tx.requested+.24 or not whistle_opportunity(tx,t) then
                    whistle_retire(tx,"CANCELLED","request-not-emitted")
                end
                return
            end
            local lane,fixed=whistle_current(tx)
            if not lane then
                whistle_retire(tx,"UNCONFIRMED","native-owner-changed")
            elseif tx.phase=="ORDER" then
                if lane.component.action_context_id~=tx.order_context or lane.component.start_t~=tx.order_start
                    or not lane.running_action then whistle_retire(tx,"UNCONFIRMED","missing-native-terminal") end
            elseif tx.phase=="CANCEL" or tx.cancel_requested
                or not ctx or ctx.companion~=tx.dog or not whistle_opportunity(tx,t) then
                if tx.phase=="WAIT_AIM" and not whistle_aim(tx,lane)
                    and lane.component.action_context_id==tx.initial_context and fixed<=tx.aim_deadline then
                    -- The pressed pattern can still start a native aim. Keep
                    -- protection until it is observed or the input buffer expires.
                    tx.cancel_requested=true
                else
                    whistle_cancel(tx,lane,fixed,"opportunity-retired")
                end
            elseif tx.phase=="RELEASE" and fixed>tx.release_deadline and whistle_aim(tx,lane) then
                whistle_cancel(tx,lane,fixed,"native-order-not-started")
            elseif tx.phase=="WAIT_AIM" and fixed>tx.aim_deadline and not whistle_aim(tx,lane) then
                if lane.component.action_context_id~=tx.initial_context then
                    whistle_retire(tx,"UNCONFIRMED","different-native-action")
                elseif not tx.unconfirmed then
                    tx.unconfirmed=true
                    _dbg(t,"whistle UNCONFIRMED: no aim receipt; waiting for current opportunity to end")
                end
            elseif (tx.phase=="AIM" or tx.phase=="RELEASE") and not whistle_aim(tx,lane) then
                whistle_retire(tx,"UNCONFIRMED","native-transition-did-not-match")
            end
            return
        end
        if not ctx or ctx.kind~=KIND_DOG or not _opt("dog_det_enabled", false) or whistle_reload20(ctx) then return end
    	if t - mod._det_last_t < DET_COOLDOWN then
    		return
    	end
    	local dog = ctx.companion
    	if not dog or not ALIVE[dog] then
    		mod._det_close_unit = nil
    		return
    	end
    	local te = ScriptUnit.has_extension(ctx.unit, "talent_system")
    	if not te or not te:has_special_rule(special_rules.adamant_whistle) then
    		return
    	end
    	local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
        local pool=ae and ae:get_target_ability_resource_pool(whistle_slot)
        local charges,max_charges=mod._whistle_pool103(ae,pool)
        if not charges or charges<=0 then return end
    	-- Never fight the player's own blitz press.
    	local ok_ws, wielded_slot = pcall(_wielded_slot_body, ctx.unit)
    	if ok_ws and wielded_slot == "slot_grenade_ability" then
    		return
    	end
    	-- Replicated target and close-position dwell define an opportunity to
    	-- request G. They do not prove a native latch or the dog's position at
    	-- the later server-side effect.
    	local tid = _skull_go_field(dog, "target_unit_id")
    	local tgt = tid and tid ~= NetworkConstants.invalid_game_object_id and Managers.state.unit_spawner:unit(tid) or nil
    	local rescue = _rescue_units(t, ctx)
    	local reason = _det_target_info(tgt, rescue)
    	if not reason then
    		mod._det_close_unit = nil
    		return
    	end
        -- NEXT26: evaluate the configured reserve after the native target
        -- class is known. Bosses and exact teammate-rescue targets retain
        -- the existing emergency last-charge policy; routine/captain uses
        -- still preserve the user's reserve. This never enables auto G.
        if reason~='boss' and reason~='rescue'
            and charges<=(mod:get('dog_det_keep_charges') or 0) then
            mod._det_close_unit=nil
            _dbg_slow(t,'auto-detonate held: reserve=%d target_policy=%s',
                mod:get('dog_det_keep_charges') or 0,reason)
            return
        end
    	local dpos = mod._unit_root_position(dog)
        local core=get_mod("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        if not dh or dh.sleeping_near(dog,DET_RADIUS+3.0) then
            mod._det_close_unit=nil
            return
        end
    	local tpos = mod._unit_root_position(tgt)
    	if not dpos or not tpos or Vector3.distance(dpos, tpos) > DET_RADIUS then
    		mod._det_close_unit = nil
    		return
    	end

    	-- Boss / rescue = fire whenever a charge exists. Captains follow the user's
    	-- explicit opt-in. Everything else is an overflow/crowd use: only at full charges,
    	-- so the mod never burns the last emergency charge on a lone special or elite.
    	if reason == "high" or reason == "generic" then
    		if charges < math.max(1, max_charges) then
    			mod._det_close_unit = nil
    			return
    		end
    		local cluster = _det_cluster_count(t, dog)
    		local needed = reason == "high" and DET_HIGH_VALUE_CLUSTER or DET_GENERIC_CLUSTER
    		if cluster < needed then
    			mod._det_close_unit = nil
    			return
    		end
    	end
    	if mod._det_close_unit ~= tgt then
    		mod._det_close_unit = tgt
    		mod._det_close_since = t
    		return
    	end
    	if t - mod._det_close_since < DET_DWELL then
    		return
    	end
        mod._det_stage={phase="REQUEST",unit=ctx.unit,dog=dog,target=tgt,reason=reason,requested=t}
    	mod._det_last_t = t
    	mod._det_close_unit = nil
    	_dbg(t, "auto-detonate requested (%s): close replicated target=%s; native effect unconfirmed", tostring(reason), tostring(_breed_name(tgt)))
    end

    function _detonate_tick(t, ctx)
    	pcall(_detonate_body, t, ctx)
    end


end
