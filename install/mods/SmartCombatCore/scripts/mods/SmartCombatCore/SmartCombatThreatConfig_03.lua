-- Smart Family v4.7.10.47; original part 1, subpart 3 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _opt(key, default)
        local v = mod._smart_setting_get(key)
        if v == nil then return default end
        return v
    end

    function _now()
        if mod.smart_time then
            local t=mod.smart_time:now('main')
            mod._smart_time_main_available_next21=t~=nil
            return t or 0 -- preserve the legacy numeric API; owners gate absence
        end
        local tm = Managers.time
        return tm and tm:time("main") or 0
    end

    function _dbg(fmt, ...)
        if not _opt("debug", false) then return end
        local ok, msg = pcall(string.format, fmt, ...)
        mod:info("[SmartDefense] " .. (ok and msg or tostring(fmt)))
    end

    NON_COMBAT_MISSIONS = {
        hub_ship = true,
        hub_singleplay = true,
        prologue_hub = true,
        shooting_range = true,
        training_grounds = true,
        tg_shooting_range = true,
    }

    function _mission_is_combat(mission_name)
        if not mission_name then return nil end
        if NON_COMBAT_MISSIONS[mission_name] then return false end
        local missions = rawget(_G, "Missions")
        local template = missions and missions[mission_name]
        if template and template.is_hub then return false end
        return true
    end

    function _current_mission_combat_state()
        if mod._state_mission_combat ~= nil then
            return mod._state_mission_combat
        end

        local state = Managers.state
        local mission_manager = state and state.mission
        if mission_manager and type(mission_manager.mission_name) == "function" then
            local ok, mission_name = pcall(mission_manager.mission_name, mission_manager)
            if ok then
                local combat = _mission_is_combat(mission_name)
                if combat ~= nil then return combat end
            end
        end

        local gm = state and state.game_mode
        if gm then
            if gm.is_social_hub and gm:is_social_hub() then return false end
            if gm.is_prologue_hub and gm:is_prologue_hub() then return false end
        end

        -- Fail closed while the gameplay identity is still transient. StateGameplay.on_enter
        -- will arm SmartDefense explicitly for a real mission. This prevents hub hot-join
        -- parser frames from running combat logic or producing input-schema warnings.
        return false
    end

    TRAINING_COUNTER_MISSIONS = {
        shooting_range = true,
        training_grounds = true,
        tg_shooting_range = true,
    }

    function _local_player_ctx_raw()
        local pm = Managers.player
        local player = pm and pm:local_player_safe(1)
        if not player then return nil end
        local unit = player.player_unit
        if not unit or not ALIVE[unit] then return nil end
        local profile = player:profile()
        local archetype = profile and profile.archetype and profile.archetype.name
        return { player = player, unit = unit, archetype = archetype }
    end

    function _local_player_ctx()
        if _current_mission_combat_state() ~= true then return nil end
        return _local_player_ctx_raw()
    end

    function _training_counter_mode()
        local name = mod._state_mission_name
        if name and TRAINING_COUNTER_MISSIONS[name] then return true end
        local state = Managers.state
        local mm = state and state.mission
        if mm and type(mm.mission_name) == "function" then
            local ok, runtime_name = pcall(mm.mission_name, mm)
            if ok and TRAINING_COUNTER_MISSIONS[runtime_name] then return true end
        end
        return false
    end

    function _unit_data(unit)
        return unit and ScriptUnit.has_extension(unit, "unit_data_system")
    end

    -- Darktide 1.13 can temporarily expose non-weapon inventory slots while the local
    -- player is controlled by a disabler/monster (grabbed, pounced, catapulted, etc.).
    -- PlayerUnitDataExtension:read_component() is strict and throws when asked for a
    -- component field that is not registered. Only the two persistent weapon slots are
    -- valid for weapon/ammo state reads; everything else must be treated as no weapon.
    function _stable_weapon_component(ude, slot)
        if not ude or (slot ~= "slot_primary" and slot ~= "slot_secondary") then
            return nil
        end
        local ok, component = pcall(ude.read_component, ude, slot)
        return ok and component or nil
    end

    function _inventory(unit)
        local ude = _unit_data(unit)
        return ude and ude:read_component("inventory") or nil
    end

    function _wielded_slot(unit)
        local inv = _inventory(unit)
        return inv and inv.wielded_slot or nil
    end

    function _weapon_state(ctx)
        local ude = _unit_data(ctx.unit)
        if not ude then return nil end
        local inv = ude:read_component("inventory")
        local slot = inv and inv.wielded_slot
        local weapon_ext = ScriptUnit.has_extension(ctx.unit, "weapon_system")
        local template = weapon_ext and weapon_ext:weapon_template() or nil
        local action = ude:read_component("weapon_action")
        local slot_component = _stable_weapon_component(ude, slot)
        local action_now_t=mod.smart_time and mod.smart_time:now('fixed') or nil
        local state = {
            slot = slot,
            melee = slot == "slot_primary",
            ranged = slot == "slot_secondary",
            template = template,
            action = action,
            template_name = action and action.template_name or (template and (template.name or template.weapon_template)) or nil,
            action_name = action and action.current_action_name or nil,
            action_start_t = action and action.start_t or nil,
            action_time_domain = 'fixed',
            action_now_t = action_now_t,
            clock_generation = mod.smart_time and mod.smart_time:generation() or nil,
            action_simulation_generation = mod.smart_time and mod.smart_time:simulation_generation() or nil,
            -- Native ActionHandler increments this context ID for EACH action
            -- start. Its clock is not the main/InputService observation clock.
            action_context_id146 = action and action.action_context_id or nil,
            action_used_input146 = action and action.used_input or nil,
            time_scale = action and action.time_scale or 1,
            slot_component = slot_component,
            clip = 0,
            max_clip = 0,
            reloading = false,
            empty_clip = false,
        }
        if slot_component then
            local ok_c, c = pcall(Ammo.current_ammo_in_clips, slot_component)
            local ok_m, m = pcall(Ammo.max_ammo_in_clips, slot_component)
            state.clip = ok_c and c or 0
            state.max_clip = ok_m and m or 0
            state.reloading = state.ranged and slot_component.reload_state ~= nil and slot_component.reload_state ~= "none"
            state.empty_clip = state.ranged and state.max_clip > 0 and state.clip <= 0
        end
        return state
    end

    function _survival_state(ctx)
        local state = {}
        local api=mod.smart_api
        if api and api.forecast_survival then
            state.health,state.toughness=api:forecast_survival(ctx.unit)
        else
            local he = ScriptUnit.has_extension(ctx.unit, "health_system")
            if he and he.current_health_percent then
                local ok, value = pcall(he.current_health_percent, he)
                if ok and type(value)=="number" then state.health = value end
            end
            local te = ScriptUnit.has_extension(ctx.unit, "toughness_system")
            if te and te.current_toughness_percent then
                local ok, value = pcall(te.current_toughness_percent, te)
                if ok and type(value)=="number" then state.toughness = value end
            end
        end
        local now = _now()
        if state.toughness and mod._survival_prev_toughness ~= nil and state.toughness < mod._survival_prev_toughness - 0.02 then
            mod._survival_recent_damage_until = math.max(mod._survival_recent_damage_until or 0, now + CFG.RECENT_DAMAGE_TTL)
        end
        if state.health and mod._survival_prev_health ~= nil and state.health < mod._survival_prev_health - 0.002 then
            mod._survival_recent_damage_until = math.max(mod._survival_recent_damage_until or 0, now + CFG.RECENT_DAMAGE_TTL + 0.30)
        end
        mod._survival_prev_toughness = state.toughness
        mod._survival_prev_health = state.health
        state.recent_damage = now < (mod._survival_recent_damage_until or 0)
        return state
    end

    function _running_action(unit)
        local be = unit and ScriptUnit.has_extension(unit, "behavior_system")
        if not be or not be.running_action then return nil, nil, false, nil end
        local ok, action_name, action_data = pcall(be.running_action, be)
        if not ok then return nil, nil, false, nil end
        -- Native scratchpad belongs to AiBrain, not MinionBehaviorExtension.
        local scratchpad = rawget(be, "_scratchpad")
        if (action_name == "leap" or action_name == "charge" or action_name == "consume"
            or action_name == "fast_movement" or action_name == "vomit"
            or action_name == "warp_nova" or action_name == "shoot_net" or action_name == "shoot"
            or action_name == "melee_attack" or action_name == "void_shield_explosion"
            or (mod and mod._sd_native_melee_leaf23 and mod._sd_native_melee_leaf23(action_name)))
            and type(be.brain) == "function" then
            local brain_ok, brain = pcall(be.brain, be)
            if brain_ok and type(brain) == "table" then scratchpad = rawget(brain, "_scratchpad") or scratchpad end
        end
        return action_name and tostring(action_name) or nil, action_data, true, scratchpad
    end

    function _target_is_local(enemy, player_unit)
        local session_manager = Managers.state and Managers.state.game_session
        local gs = session_manager and session_manager:game_session()
        local spawner = Managers.state and Managers.state.unit_spawner
        if not gs or not spawner or not enemy or not player_unit then return false end
        local enemy_id = spawner:game_object_id(enemy)
        local player_id = spawner:game_object_id(player_unit)
        if not enemy_id or not player_id or not GameSession.game_object_exists(gs, enemy_id) then return false end
        if GameSession.has_game_object_field and not GameSession.has_game_object_field(gs, enemy_id, "target_unit_id") then return false end
        local target_id = GameSession.game_object_field(gs, enemy_id, "target_unit_id")
        return target_id ~= nil and target_id ~= NetworkConstants.invalid_game_object_id and target_id == player_id
    end

    function _breed(unit)
        local breed
        if mod.smart_api and mod.smart_api.forecast_native then
            breed=mod.smart_api:forecast_native(unit,'unit_data_system','breed')
        else
            local ude = _unit_data(unit);breed = ude and ude:breed()
        end
        return breed, breed and breed.name or nil, breed and breed.tags or {}
    end

    function _camera(ctx)
        local cm = Managers.state and Managers.state.camera
        local vp = ctx.player and ctx.player.viewport_name
        if not cm or not vp then return nil end
        local pos = cm:camera_position(vp)
        local rot = cm:camera_rotation(vp)
        if not pos or not rot then return nil end
        return pos, Quaternion.forward(rot), rot
    end

    -- Do not retain or consume POSITION_LOOKUP vectors here. In some DMF update/event
    -- contexts the lookup can expose an engine userdata wrapper instead of a Vector3,
    -- which makes Vector3.distance/arithmetic fail with "Vector3 expected, got userdata".
    -- Unit.world_position returns a fresh Vector3 that is valid for the current call.
    function _unit_position(unit)
        if not unit then return nil end
        return Unit.world_position(unit, 1)
    end

    function _horizontal(v)
        return Vector3(v.x, v.y, 0)
    end

    function _safe_normalize(v)
        if not v then return nil end
        local l = Vector3.length(v)
        if l < 0.0001 then return nil end
        return v / l
    end

    function _angle_between(a, b)
        a = _safe_normalize(a)
        b = _safe_normalize(b)
        if not a or not b then return PI end
        local d = math.clamp(Vector3.dot(a, b), -1, 1)
        return math.acos(d)
    end

    function _point_segment_distance_2d(p, a, b)
        local ap = _horizontal(p - a)
        local ab = _horizontal(b - a)
        local denom = Vector3.dot(ab, ab)
        if denom <= 0.0001 then return Vector3.length(ap), 0 end
        local t = math.clamp(Vector3.dot(ap, ab) / denom, 0, 1)
        local closest = a + ab * t
        return Vector3.length(_horizontal(p - closest)), t
    end

    function _enemy_forward(unit)
        local ok, rot = pcall(Unit.world_rotation, unit, 1)
        if ok and rot then
            local f = Quaternion.forward(rot)
            local hf = _safe_normalize(_horizontal(f))
            if hf then return hf end
        end
        return nil
    end

    function _enemy_velocity(unit)
        local le = unit and ScriptUnit.has_extension(unit, "locomotion_system")
        if le and le.current_velocity then
            local ok, v = pcall(le.current_velocity, le)
            if ok and v and Vector3.length(v) > 0.1 then return v end
        end
        return nil
    end

    function _path_corridor_intersects_player(enemy, player_pos, length, radius)
        local epos = _unit_position(enemy)
        if not epos or not player_pos then return false end
        if math.abs(epos.z - player_pos.z) > CFG.VERTICAL_TOL then return false end
        local dir = _enemy_velocity(enemy)
        if dir then dir = _safe_normalize(_horizontal(dir)) end
        dir = dir or _enemy_forward(enemy)
        if not dir then return false end
        local endpoint = epos + dir * length
        local dist, t = _point_segment_distance_2d(player_pos, epos, endpoint)
        return t > 0.02 and dist <= radius
    end

    function _melee_reach(name, tags)
        if tags and tags.monster then return CFG.MELEE_REACH_MONSTER end
        if name and OGRYN_MELEE[name] then return CFG.MELEE_REACH_OGRYN end
        if tags and (tags.captain or tags.cultist_captain) then return CFG.MELEE_REACH_CAPTAIN end
        if tags and not (tags.special or tags.elite or tags.monster or tags.captain or tags.cultist_captain or tags.witch) then
            return CFG.MELEE_REACH_HORDE
        end
        return CFG.MELEE_REACH_DEFAULT
    end

    function _melee_sweep_radius(tags)
        if tags and tags.monster then return CFG.MELEE_SWEEP_MONSTER end
        if tags and not (tags.special or tags.elite or tags.monster or tags.captain or tags.cultist_captain or tags.witch) then
            return CFG.MELEE_SWEEP_HORDE
        end
        return CFG.MELEE_SWEEP_DEFAULT
    end

    function _event_committed(name, event)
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
        if GUNNERS[name] or REAPERS[name] or PLASMA[name] or SHOTGUNNERS[name] then
            return event:find("shoot", 1, true) ~= nil or event:find("fire", 1, true) ~= nil or event:find("volley", 1, true) ~= nil
        end
        if BURSTERS[name] then
            return event:find("attack_explode", 1, true) ~= nil or event:find("explosion_bomber", 1, true) ~= nil
                or event:find("enemy_combat_poxwalker_bomber", 1, true) ~= nil
        end
        return event:find("attack", 1, true) ~= nil
    end
end
