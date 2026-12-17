-- Smart Family v4.7.10.47; original part 3, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._sg_flight_dump(reason)
        if not _opt("flight_recorder", true) then return end
        local t = _now()
        if t - (mod._sg_flight_last_dump_t or -100) < CFG.FLIGHT_DUMP_COOLDOWN then return end
        mod._sg_flight_last_dump_t = t
        local ring = mod._sg_flight_ring or {}
        local profile = mod._sg_current_profile_key and mod._sg_profile_for(mod._sg_current_profile_key, false) or nil
        local manual_p95, manual_n, smart_p95, smart_n = mod._sg_profile_source_stats(profile)
        local latch = mod._sd_last_disabler
        local latch_age = latch and (t - (tonumber(latch.t) or t)) or nil
        local latch_valid = latch_age and latch_age >= 0 and latch_age <= CFG.DISABLER_LATCH_TTL
        mod:info("FlightRecorder: %s | profile=%s p95=%s manual=%d/%s smart=%d/%s session_margin=%.3f | last_disabler=%s/%s age=%s decision=%s",
            tostring(reason), tostring(mod._sg_current_profile_state or "none"),
            mod._sg_current_p95 and string.format("%.3f", mod._sg_current_p95) or "-",
            manual_n or 0, manual_p95 and string.format("%.3f", manual_p95) or "-",
            smart_n or 0, smart_p95 and string.format("%.3f", smart_p95) or "-",
            tonumber(mod._sg_session_margin) or 0,
            tostring(latch_valid and latch.family or "none"), tostring(latch_valid and latch.name or "none"),
            latch_valid and string.format("%.3f", latch_age) or "-", tostring(latch_valid and latch.decision or "-"))
        local first = math.max(1, #ring - CFG.FLIGHT_DUMP_LINES + 1)
        for i = first, #ring do
            local e = ring[i]
            if e.event then
                mod:info("FR %+6.3f EVENT %s", (e.t or t) - t, tostring(e.event))
            else
                mod:info("FR %+6.3f hp=%s weapon=%s action=%s threat=%s tti=%s conf=%s block=%s/%s ui=%s src=%s margin=%.3f",
                    (e.t or t) - t, e.hp and string.format("%.3f", e.hp) or "-", tostring(e.weapon), tostring(e.action),
                    tostring(e.threat), e.tti and string.format("%.3f", e.tti) or "-", tostring(e.conf or "-"),
                    tostring(e.block), tostring(e.active), tostring(e.ui), tostring(e.sample_source or "-"), tonumber(e.margin) or 0)
            end
        end
    end

    function mod._sg_ui_guard_active()
        return _opt("smart_chat_guard", true) and _current_mission_combat_state() == true
            and mod._sg_ui_guard_blocked == true
    end

    function mod._sg_neutral_input(result)
        local kind = type(result)
        if kind == "boolean" then return false end
        if kind == "number" then return 0 end
        if kind == "userdata" then return Vector3(0, 0, 0) end
        return result
    end

    function _reaction_lead(rec)
        local base = math.max(CFG.BLOCK_MIN_LEAD, CFG.BLOCK_TIMING_FLOOR, _fixed_step() * CFG.BLOCK_FIXED_STEPS + CFG.BLOCK_NETWORK_MARGIN)
        local native_floor17=base
        local adaptive = mod._sg_effective_block_latency()
        if adaptive then base = math.max(base, adaptive) end
        if not rec or rec.timing_confidence ~= "exact" then base = base + CFG.BLOCK_HEURISTIC_EXTRA end
        -- V4.4: a small bounded bias learned for THIS build + attack family. This never replaces
        -- runtime chain timing or the global block latency model; it only fine-tunes the lead.
        if rec and mod._v44_family_bias then
            local ok, bias = pcall(mod._v44_family_bias, rec)
            if ok and type(bias) == "number" then base = math.max(CFG.BLOCK_MIN_LEAD, base + bias) end
        end
        if rec then
            local raw17=native_floor17+(rec.timing_confidence~="exact" and CFG.BLOCK_HEURISTIC_EXTRA or 0)
            rec._learning_lead17=base-raw17
        end
        return base
    end

    function _melee_engage_window(rec, plan, multi)
        local confidence = rec and rec.timing_confidence or "heuristic"
        local lead = plan and tonumber(plan.lead) or _reaction_lead(rec)
        local pad, cap
        if confidence == "exact" then
            pad, cap = CFG.BLOCK_EXACT_ENGAGE_PAD, CFG.BLOCK_EXACT_ENGAGE_MAX
        elseif confidence == "predicted" then
            pad, cap = CFG.BLOCK_PREDICTED_ENGAGE_PAD, CFG.BLOCK_PREDICTED_ENGAGE_MAX
        else
            pad, cap = CFG.BLOCK_HEURISTIC_ENGAGE_PAD, CFG.BLOCK_HEURISTIC_ENGAGE_MAX
            local source = rec and tostring(rec.timing_source or "") or ""
            if rec and not rec.is_horde and (source == "heuristic" or source == "heuristic-melee") then
                pad = CFG.BLOCK_HEURISTIC_NONHORDE_ENGAGE_PAD
                cap = CFG.BLOCK_HEURISTIC_NONHORDE_ENGAGE_MAX
            end
        end
        if multi then
            pad = pad + 0.015
            cap = math.min(CFG.MELEE_MULTI_LAST_MOMENT_MAX, cap + 0.025)
        end
        local window = math.max(CFG.MELEE_LAST_MOMENT_MIN, lead + pad)
        return math.min(cap, window)
    end

    function _dodge_tti_limit(rec, weapon_state)
        -- Clamp legacy saved values upward so an old 0.45 setting from V4.3.27 cannot silently
        -- keep hard-threat defense conservative after upgrading the pack. Ordinary horde melee
        -- is intentionally split out: it gets a much smaller last-resort dodge window so trash
        -- cannot make SmartDefense bunny-hop instead of using the last-moment block layer.
        local configured = tonumber(_opt("dodge_tti", CFG.HARD_DODGE_TTI)) or CFG.HARD_DODGE_TTI
        local normal = math.max(CFG.HARD_DODGE_TTI, configured)
        if rec and rec.tags and rec.tags.witch then
            local dh=mod.daemonhost_policy
            if dh and dh.attackable(rec.unit,rec.breed) then return math.max(normal,0.82) end
        end
        if rec and rec.hard_disabler then
            local hard = tonumber(_opt("disabler_dodge_tti", CFG.DISABLER_DODGE_TTI)) or CFG.DISABLER_DODGE_TTI
            -- Clamp old saved profiles to the current survival floor. A persisted 0.92 from
            -- V4.4.16 must not silently defeat the V4.4.17 hard-disabler tuning.
            -- Do not spend the dodge during the first half of a replicated
            -- wind-up while the netgunner is still tracking the player.
            if rec.family=="trapper" and rec.preemptive and rec.action=="shoot_net" then
                return math.min(math.max(normal,hard),0.45)
            end
            return math.max(normal, CFG.DISABLER_DODGE_TTI, hard)
        end
        if rec and rec.family == "shield_blast97" then return math.max(normal,0.70) end
        if rec and rec.family == "burster" then
            -- HOTFIX136: native approach lunge sets a 1.5s fuse; a 0.62s
            -- reaction window was too late for a radial 6m explosion.
            return math.max(normal, 1.10)
        end
        if rec and rec.family == "sniper" then
            return math.max(normal, 0.62)
        end
        if rec and rec.family == "melee" and mod._sd_ragers
            and mod._sd_ragers[rec.name] then
            -- Only a currently detected committed swing is actionable.
            -- The native block path still has priority when provably available.
            return math.max(normal, 0.84)
        end
        if rec and rec.family == "melee" and rec.is_horde then
            -- A ranged/staff weapon cannot use the melee block fallback.
            -- A truly committed swing against us may need the NORMAL dodge
            -- reaction window rather than the late-horde melee 0.28s window.
            -- Merely nearby / speculative horde members retain 0.28s to
            -- avoid repeated needless evasions during Inferno charges.
            local targeted=rec.target_me==true and rec.committed==true
                and rec.intersects==true
                and (rec.spatial_confidence=='targeted-range'
                    or rec.spatial_confidence=='targeted-proximity')
                and (rec.timing_confidence=='exact'
                    or rec.timing_confidence=='predicted')
            if weapon_state and weapon_state.melee==false and targeted then
                return normal
            end
            return math.min(normal, CFG.HORDE_DODGE_TTI)
        end
        return normal
    end

    function _danger_family(name, tags, action, event_name, event_committed)
        if action == "void_shield_explosion" and tags
            and (tags.monster or tags.captain or tags.cultist_captain) then
            return "shield_blast97" end
        -- An observed native melee leaf outranks the breed's ranged label.
        -- For example a gunner bayonet and a captain kick use BtMeleeAttackAction.
        if mod and mod._sd_native_melee_leaf23 and mod._sd_native_melee_leaf23(action) then return "melee" end
        if HOUNDS[name] then return "hound" end
        if TRAPPERS[name] then return "trapper" end
        if MUTANTS[name] then return "mutant" end
        if BURSTERS[name] then return "burster" end
        if SNIPERS[name] then return "sniper" end
        if FLAMERS[name] or GUNNERS[name] or REAPERS[name] or PLASMA[name] or SHOTGUNNERS[name] then return "ranged" end
        if BOMBERS[name] then return "bomber" end

        local action_name = tostring(action or "")
        local event = tostring(event_name or "")
        local dangerous_class = tags and (tags.special or tags.elite or tags.monster
            or tags.captain or tags.cultist_captain or tags.witch)
        local boss_class = tags and (tags.monster or tags.captain or tags.cultist_captain)
        local boss_melee_action = boss_class and (
            action_name:find("melee", 1, true) or action_name:find("charge", 1, true)
            or action_name:find("leap", 1, true) or action_name:find("slam", 1, true)
            or action_name:find("sweep", 1, true) or action_name:find("grab", 1, true)
            or action_name:find("eat", 1, true)
        ) or false

        -- Enemies Improved often exposes a committed special-attack event a frame before (or
        -- instead of, on a remote client) the exact behavior-tree leaf. Treat only the same
        -- conservative event-backed melee classes used by SmartPet's threat engine as melee here.
        -- This restores defensive ownership without turning arbitrary ranged audio into a block.
        local known_ranged = (tags and tags.ranged) or SNIPERS[name] or FLAMERS[name] or BOMBERS[name]
            or GUNNERS[name] or REAPERS[name] or PLASMA[name] or SHOTGUNNERS[name]
        local event_is_melee = event_committed and dangerous_class and not known_ranged and not BURSTERS[name]
        local generic_melee_action = not known_ranged and not BURSTERS[name]
            and (action_name:find("melee", 1, true) or action_name:find("attack", 1, true))

        if action == "melee_attack" or boss_melee_action or event_is_melee or generic_melee_action then return "melee" end
        return "other"
    end

    function _ordinary_horde_melee_preempt(enemy, name, tags, action, target_me, distance, closing, now)
        if HOUNDS[name] or TRAPPERS[name] or MUTANTS[name] or BURSTERS[name]
            or SNIPERS[name] or FLAMERS[name] or BOMBERS[name] or GUNNERS[name]
            or REAPERS[name] or PLASMA[name] or SHOTGUNNERS[name] then
            return false
        end
        if tags and (tags.ranged or tags.special or tags.elite or tags.monster
            or tags.captain or tags.cultist_captain or tags.witch) then
            return false
        end

        mod._horde_fallback_gate = mod._horde_fallback_gate or setmetatable({}, { __mode = "k" })
        local gate = mod._horde_fallback_gate[enemy]
        if not gate then
            gate = { inside = false }
            mod._horde_fallback_gate[enemy] = gate
        end

        local d = tonumber(distance) or 999
        local v = tonumber(closing) or 0
        if not target_me or d > CFG.MELEE_FALLBACK_REARM_DISTANCE then
            gate.inside = false
            gate.last_distance = d
            return false
        end

        local a = tostring(action or "")
        if a:find("shoot", 1, true) or a:find("fire", 1, true) or a:find("reload", 1, true)
            or a:find("aim", 1, true) or a:find("grenade", 1, true) then
            gate.inside = false
            return false
        end

        local attack_hint20=a:find("melee",1,true) or a:find("attack",1,true)
        local approaching20=v>=CFG.MELEE_FALLBACK_MIN_CLOSING
        local imminent = (d <= CFG.MELEE_FALLBACK_TRIGGER_DISTANCE and (attack_hint20 or approaching20))
            or (d <= CFG.MELEE_FALLBACK_FAST_DISTANCE and approaching20)
        gate.last_distance = d
        if not imminent or gate.inside then return false end

        -- One edge per approach/retarget. The enemy must leave the outer radius or stop
        -- targeting the local player before this opaque fallback may fire again.
        gate.inside = true
        gate.last_trigger_t = tonumber(now) or _now()
        mod._sd_bump("horde_fallback_pulses")

        local tti = 0.16
        if v >= 0.75 then
            tti = math.max(0.10, math.min(0.24, (d - 1.05) / v))
        end
        return true, tti, "proximity-horde-pulse"
    end

    function _hard_preemptive_candidate(family, action, target_me, distance, closing, enemy, player_pos)
        local a = tostring(action or "")
        local d = tonumber(distance) or 999
        local v = tonumber(closing) or 0

        -- These are fallback/early-warning gates, not exact attack timers. They are intentionally
        -- restricted to named hard disablers and require either the server target or a 360-degree
        -- world-trajectory corridor. They never depend on camera yaw/pitch.
        if family == "hound" then
            if a == "leap" then
                return true, math.max(0.16, math.min(1.05, d / 11)), "precommit-hound-leap"
            end
            -- V4.5.19: a stationary/landing Hound that already missed must not keep stealing
            -- melee input just because it is still inside the old blind radial radius. The
            -- replication fallback remains available only while the Hound is actually closing.
            if d <= CFG.HOUND_BLIND_EMERGENCY_RADIAL and v >= 1.0 then
                return true, math.max(0.16, math.min(0.48, d / 11)), "precommit-hound-blind-radial-360"
            end
            if d <= CFG.HOUND_PREEMPT_DISTANCE and v >= 2.0 then
                local corridor = target_me or _path_corridor_intersects_player(enemy, player_pos, math.max(7, d + 4), 2.35)
                if corridor then
                    return true, math.max(0.18, math.min(1.05, d / 11)), target_me and "precommit-hound-target" or "precommit-hound-360"
                end
            end
        elseif family == "mutant" then
            if a == "charge" then
                return true, math.max(0.14, math.min(1.05, d / 14)), "precommit-mutant-charge"
            end
            -- v4.5.39: keep the near-field 360-degree replication-hole protection, but
            -- only while the Mutant is APPROACHING the player. v4.5.38 treated every
            -- stationary/recovering Mutant within 4.85 m as an imminent grab forever;
            -- the arbiter then renewed the hard-disabler input veto every scan even
            -- when the requested dodge could not execute. This starved Smart Melee.
            -- A proven native `charge` is handled ABOVE without any velocity threshold.
            if d <= CFG.MUTANT_BLIND_EMERGENCY_RADIAL then
                if v >= CFG.MUTANT_BLIND_MIN_CLOSING_SPEED then
                    mod._sd_bump("mutant_blind_radial_active")
                    return true, math.max(0.14, math.min(0.46, d / 14)), "precommit-mutant-blind-radial-360"
                end
                mod._sd_bump("mutant_idle_radial_suppressed")
            end
            if d <= CFG.MUTANT_PREEMPT_DISTANCE and v >= 3.0 then
                local corridor = target_me or _path_corridor_intersects_player(enemy, player_pos, math.max(8, d + 5), 2.55)
                if corridor then
                    return true, math.max(0.16, math.min(1.05, d / 14)), target_me and "precommit-mutant-target" or "precommit-mutant-360"
                end
            end
        elseif family == "burster" then
            -- HOTFIX136: the *native* lunge is still reported as action=approach.
            -- If the death blackboard fuse was not replicated, require both
            -- proximity AND approach velocity: an idle/staggered bomber must not
            -- monopolize movement. Never use camera direction for this gate.
            local approaching=a=="approach"
            if a=="" or a=="unknown" or a=="none" then
                local vel,pos=_enemy_velocity(enemy),_unit_position(enemy)
                local dir=pos and player_pos and _safe_normalize(_horizontal(player_pos-pos))
                local towards=vel and dir and Vector3.dot(_horizontal(vel),dir)
                approaching=towards and towards>=1 and _path_corridor_intersects_player(enemy,player_pos,7,2.6)
                if approaching then v=towards end
            end
            if approaching and d <= 6 and v >= 1.0
                and (target_me or d <= 3.5 or _path_corridor_intersects_player(
                    enemy, player_pos, math.max(5.8, d + 1), 2.6)) then
                local eta = math.max(0.18, math.min(0.90,
                    (d - 1.8) / math.max(v, 4.0) + 0.20))
                return true, eta, "precommit-burster-approach136"
            end
        elseif family == "trapper" then
            local attack_intent = a:find("net", 1, true) ~= nil or a:find("aim", 1, true) ~= nil or a:find("shoot", 1, true) ~= nil
            if attack_intent and d <= CFG.TRAPPER_PREEMPT_DISTANCE then
                local corridor = target_me or _path_corridor_intersects_player(enemy, player_pos, math.max(12, math.min(45, d + 10)), 2.20)
                if corridor then
                    return true, math.max(0.18, math.min(1.00, d / 30)), target_me and "precommit-trapper-target" or "precommit-trapper-360"
                end
            end
        end
        return false, nil, nil
    end

    -- Cover72 checks only direct physical attacks. The player camera/FOV never
    -- gates 360-degree defense. Explosions, launched projectiles and disabler
    -- trajectories remain governed by their dedicated native threat policies.
    local Cover72 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCover")
    assert(type(Cover72)=="table" and type(Cover72.new)=="function", "Cover72 policy unavailable")
    mod._sd_cover72=Cover72.new()
    local Projectile73=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatProjectile')
    assert(Projectile73 and type(Projectile73.new)=='function','Projectile73 module unavailable')
    mod._sd_projectile73=Projectile73.new()
    function mod._sd_projectile73_trace(from,to)
        local ok,blocked=pcall(function()
            local wm=Managers.world
            if not wm or not wm:has_world('level_world') then return nil end
            local world=wm:world('level_world')
            local pw=world and World.physics_world(world)
            if not pw then return nil end
            local start=Vector3(from.x,from.y,from.z)
            local blocked=0
            for _,height in ipairs({0.90,1.45}) do
                local finish=Vector3(to.x,to.y,to.z+height)
                local delta=finish-start
                local distance=Vector3.length(delta)
                if distance<0.3 then return false end
                -- Source object_penetration.lua uses this exact static shooting
                -- filter. A health actor, teammate or corpse never counts as
                -- hard cover for a projectile threat. This is a READ-ONLY test.
                local hit=PhysicsWorld.raycast(pw,start,delta/distance,distance-0.18,
                    'closest','types','statics','collision_filter',
                    'filter_player_character_shooting_raycast_statics')
                if not hit then return false end
                blocked=blocked+1
            end
            return blocked==2
        end)
        -- False is an authoritative CLEAR trace, not UNKNOWN. Lua's old
        -- `ok and blocked or nil` discarded false and caused unnecessary
        -- fallback/cover uncertainty whenever a character was in front.
        if not ok then return nil end
        return blocked
    end
    function _sd_cover72_test(player_unit, enemy_unit, family, distance, now, enemy_pos, player_pos)
        if not Cover72.eligible(family, distance) then return false end
        local pw
        local ok_world, resolved=pcall(function()
            local wm=Managers.world
            if not wm or not wm:has_world("level_world") then return nil end
            local world=wm:world("level_world")
            return world and World.physics_world(world) or nil
        end)
        if ok_world then pw=resolved end
        if not pw then return false end
        local function ray(kind)
            local a,b
            if kind=="head" then
                local enode=Unit.has_node(enemy_unit,"j_head") and Unit.node(enemy_unit,"j_head") or 1
                local pnode=Unit.has_node(player_unit,"j_head") and Unit.node(player_unit,"j_head") or 1
                a=Unit.world_position(enemy_unit,enode)
                b=Unit.world_position(player_unit,pnode)
            elseif kind=="chest" then
                a=enemy_pos+Vector3(0,0,1.05)
                b=player_pos+Vector3(0,0,1.05)
            else
                return nil
            end
            local delta=b-a
            local length=Vector3.length(delta)
            if length<0.25 then return true end
            local hit=PhysicsWorld.raycast(pw,a,delta/length,math.max(.05,length-.1),
                "closest","types","statics","collision_filter","filter_ray_aim_assist_line_of_sight")
            return not hit
        end
        return mod._sd_cover72:check(enemy_unit,family,distance,now,enemy_pos,player_pos,ray)
    end

    function _sniper_has_strict_los(player_unit, enemy_unit)
        if not player_unit or not enemy_unit or not HEALTH_ALIVE[enemy_unit] then return false end
        local ok, clear = pcall(function()
            local wm = Managers.world
            if not wm or not wm:has_world("level_world") then return false end
            local world = wm:world("level_world")
            local pw = world and World.physics_world(world)
            if not pw then return false end
            local pnode = Unit.has_node(player_unit, "j_head") and Unit.node(player_unit, "j_head") or 1
            local enode = Unit.has_node(enemy_unit, "j_head") and Unit.node(enemy_unit, "j_head") or 1
            local a = Unit.world_position(player_unit, pnode)
            local b = Unit.world_position(enemy_unit, enode)
            local delta = b - a
            local dist = Vector3.length(delta)
            if dist < 0.05 then return true end
            local hit = PhysicsWorld.raycast(pw, a, delta / dist, math.max(0.01, dist - 0.1),
                "closest", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight")
            return not hit
        end)
        return ok and clear == true
    end

    mod._sniper_lock_latch = mod._sniper_lock_latch or setmetatable({}, { __mode = "k" })

    function _sniper_latch_update(enemy, target_me, action, los, t)
        local latch = mod._sniper_lock_latch[enemy]
        if target_me and los and tostring(action or "") == "shoot" then
            local newly_armed = latch == nil
            latch = latch or {}
            latch.last_lock_t = t
            latch.until_t = t + SNIPER_LOCK_GRACE
            mod._sniper_lock_latch[enemy] = latch
            if newly_armed then mod._sd_bump("sniper_lock_armed") end
            return false
        end
        -- Beam/target replication may disappear just before the server resolves the shot.
        -- Preserve only a very short window, only while physical LOS is still clear and the
        -- sniper remains in its native `shoot` leaf. A wall/stagger/action change cancels it.
        if latch and los and tostring(action or "") == "shoot" and t <= (latch.until_t or -1)
            and t - (latch.last_lock_t or -100) <= SNIPER_LOCK_GRACE then
            return true
        end
        if latch and (not los or tostring(action or "") ~= "shoot" or t > (latch.until_t or -1)) then
            mod._sniper_lock_latch[enemy] = nil
        end
        return false
    end

    function _record_score(rec)
        local s = 0
        if rec.committed then s = s + 500 end
        if rec.target_me then s = s + 120 end
        if rec.hard_disabler then s = s + 300 end
        if rec.intersects then s = s + 180 end
        if rec.tti then s = s + math.max(0, 220 - rec.tti * 220) end
        if rec.distance then s = s + math.max(0, 60 - rec.distance * 4) end
        return s
    end

end
