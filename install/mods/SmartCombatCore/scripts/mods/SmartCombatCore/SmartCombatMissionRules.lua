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

    -- R10: the Psykhanium shooting range (tg_shooting_range, game mode
    -- shooting_range) is a combat mission for the Smart family, exactly like a
    -- normal mission. Dormant range targets are filtered natively per enemy
    -- (mod._sd_native_dormant_r10), not by vetoing the whole mission. The
    -- scripted tutorial (training_grounds) stays outside combat.
    NON_COMBAT_MISSIONS = {
        hub_ship = true,
        hub_singleplay = true,
        prologue_hub = true,
        training_grounds = true,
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

    -- R10: only the non-combat scripted tutorial keeps the isolated manual
    -- block-push training lane. The shooting range now runs the full combat path.
    TRAINING_COUNTER_MISSIONS = {
        training_grounds = true,
    }

    -- Callback hints are Lua player objects. A hint can locate a player when the
    -- connection client is absent, but cannot establish unit or world ownership.
    local function registered_local_hint(pm, player)
        return player and not player.__deleted and not player.remote
            and player:is_human_controlled() and player:local_player_id() == 1
            and pm:player(player:peer_id(), 1) == player
    end

    local function targeting_reject(stats, reason)
        if stats then stats[reason] = (stats[reason] or 0) + 1 end
        return nil, nil, nil, nil, reason
    end

    function mod._registered_targeting_context18(hint, stats)
        local pm = Managers and Managers.player
        if not pm or pm.__deleted then return targeting_reject(stats, "no_manager") end
        local state = Managers.state
        local manager = state and state.extension
        if not manager or manager.__deleted then return targeting_reject(stats, "no_system") end
        local system = manager:system("smart_targeting_system")
        if not system or system.__deleted then return targeting_reject(stats, "no_system") end

        local wm = Managers.world
        local world = wm and not wm.__deleted and wm:is_world_enabled("level_world") and wm:world("level_world")
        local gameplay = pm:game_state_context()
        if not world or not system._world or not gameplay or not gameplay.world then
            return targeting_reject(stats, "no_world")
        end
        if system._world ~= world or gameplay.world ~= world then
            return targeting_reject(stats, "world_mismatch")
        end

        local connection = Managers.connection
        local connected = connection and not connection.__deleted and connection:is_initialized()
        local player
        if connected then
            -- Same peer/slot lookup as local_player_safe once the client is initialized.
            player = pm:local_player(1)
        else
            if stats then stats.connection_gate = (stats.connection_gate or 0) + 1 end
            if registered_local_hint(pm, hint) then
                player = hint
            else
                -- Cold discovery when the caller has no current callback hint.
                -- human_players returns the existing player roster without allocating.
                for _, other in pairs(pm:human_players()) do
                    if registered_local_hint(pm, other) then
                        if player then return targeting_reject(stats, "player_mismatch") end
                        player = other
                    end
                end
            end
        end
        if not player then return targeting_reject(stats, "no_player") end
        if player.__deleted then return targeting_reject(stats, "retired_object") end
        if player.remote or not player:is_human_controlled() then
            return targeting_reject(stats, "player_mismatch")
        end
        local unit = player.player_unit
        if not unit then return targeting_reject(stats, "no_unit") end
        local spawn = state.player_unit_spawn
        if not spawn or spawn.__deleted or spawn:owner(unit) ~= player then
            return targeting_reject(stats, "player_mismatch")
        end
        local ext = ScriptUnit.has_extension(unit, "smart_targeting_system")
        if not ext then return targeting_reject(stats, "no_ext") end
        if ext.__deleted then return targeting_reject(stats, "retired_object") end
        if system:unit_to_extension_map()[unit] ~= ext then
            return targeting_reject(stats, "registration_mismatch")
        end
        if ext._player ~= player then return targeting_reject(stats, "ext_player_mismatch") end
        if ext._unit ~= unit then return targeting_reject(stats, "ext_unit_mismatch") end
        if ext._is_local_unit ~= true then return targeting_reject(stats, "ext_not_local") end
        local weapon = ScriptUnit.has_extension(unit, "weapon_system")
        if not weapon or weapon.__deleted or ext._weapon_extension ~= weapon then
            return targeting_reject(stats, "weapon_not_ready")
        end
        if not player:unit_is_alive() then return targeting_reject(stats, "dead_unit") end
        local health = ScriptUnit.has_extension(unit, "health_system")
        if not health or health.__deleted then return targeting_reject(stats, "no_health") end
        if not health:is_alive() then return targeting_reject(stats, "dead_unit") end
        if not ext._world then return targeting_reject(stats, "no_world") end
        if ext._world ~= world then return targeting_reject(stats, "world_mismatch") end
        -- Both fields originate in the same gameplay extension creation context.
        local physics = system._physics_world
        if not physics or not ext._physics_world or not gameplay.physics_world then
            return targeting_reject(stats, "no_physics")
        end
        if ext._physics_world ~= physics or gameplay.physics_world ~= physics then
            return targeting_reject(stats, "physics_mismatch")
        end
        local route = connected and "direct_ok" or "fallback_ok"
        if stats then
            stats[route] = (stats[route] or 0) + 1
            -- One read per stats interval on a proven live world. Observe the old
            -- predicate without using the extra native handle for a ray or a gate.
            if not stats.legacy_physics then
                local sample = World.physics_world(world)
                stats.legacy_physics = not sample and "absent" or sample == physics and "equal" or "different"
            end
        end
        return player, unit, ext, physics, route
    end

    function _local_player_ctx_raw()
        local pm = Managers.player
        local player = pm and not pm.__deleted and pm:local_player_safe(1)
        local unit = player and not player.__deleted and not player.remote and player.player_unit
        -- Keep the established defensive path, including modes without targeting.
        -- Recover a missing owner/liveness cache only with full native ownership.
        if not unit or not ALIVE or not ALIVE[unit] then
            player, unit = mod._registered_targeting_context18(player)
            if not unit then return nil end
        end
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

    function _weapon_state(ctx, reload_only19)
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
            weapon_extension19 = weapon_ext,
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
        if slot_component and not reload_only19 then
            local ok_c, c = pcall(Ammo.current_ammo_in_clips, slot_component)
            local ok_m, m = pcall(Ammo.max_ammo_in_clips, slot_component)
            state.clip = ok_c and c or 0
            state.max_clip = ok_m and m or 0
            state.reload_component19 = slot_component.reload_state
            state.empty_clip = state.ranged and state.max_clip > 0 and state.clip <= 0
        end
        state.reload_component19 = slot_component and slot_component.reload_state or nil
        local selected = template and template.actions and template.actions[state.action_name]
        state.reload_kind19 = selected and selected.kind or nil
        state.reloading = state.ranged and (state.reload_kind19 == "reload_state" or state.reload_kind19 == "reload_shotgun") or false
        return state
    end

    -- One current native stage receipt, never a history of weapon objects.
    -- ActionHandler invokes finish before clearing its component and starts a
    -- chain successor synchronously. A stage finish is not a reload success.
    function mod._reload_native_receipt20(action,settings,t,reason,data)
        if not mod._active or not action or type(t)~="number" or t~=t
            or t==math.huge or t==-math.huge then return end
        local ctx=_local_player_ctx_raw()
        if not ctx or action._player_unit~=ctx.unit then return end
        local ws=_weapon_state(ctx,true)
        local a=action._weapon_action_component
        if not ws or not ws.reloading or not a or action._weapon_extension~=ws.weapon_extension19
            or action._weapon_template~=ws.template or action._wielded_slot~=ws.slot
            or a.action_context_id~=ws.action_context_id146 or a.start_t~=ws.action_start_t
            or a.current_action_name~=ws.action_name or ws.clock_generation==nil
            or ws.action_simulation_generation==nil or not ws.template.actions
            or ws.template.actions[ws.action_name]~=settings then return end
        local owner,unit,registered=mod._registered_targeting_context18(ctx.player)
        if owner~=ctx.player or unit~=ctx.unit or not registered
            or registered._weapon_extension~=ws.weapon_extension19 then return end
        local r=mod._reload_stage20
        local same=r and r.unit==unit and r.player==owner and r.extension==ws.weapon_extension19
            and r.template==ws.template and r.slot==ws.slot and r.world==registered._world
            and r.clock==ws.clock_generation and r.simulation==ws.action_simulation_generation
            and r.context==a.action_context_id and r.start==a.start_t and r.action==action
        if not reason then
            if same then return end
            local intent=mod._reload_pending19
            local origin="unobserved20"
            if intent and intent.player==owner and intent.unit==unit and intent.extension==ws.weapon_extension19
                and intent.template==ws.template and intent.slot==ws.slot and intent.world==registered._world
                and intent.clock==ws.clock_generation and intent.simulation==ws.action_simulation_generation
                and intent.deadline and t>=intent.seen_t and t<=intent.deadline then
                origin=intent.origin20
            elseif r and r.chain and r.finish==t and r.unit==unit and r.player==owner
                and r.extension==ws.weapon_extension19 and r.template==ws.template and r.slot==ws.slot
                and r.world==registered._world and r.clock==ws.clock_generation
                and r.simulation==ws.action_simulation_generation then
                origin=r.intent_origin20
            end
            mod._reload_stage20={unit=unit,player=owner,extension=ws.weapon_extension19,
                template=ws.template,slot=ws.slot,world=registered._world,clock=ws.clock_generation,
                simulation=ws.action_simulation_generation,context=a.action_context_id,start=a.start_t,
                action=action,kind=settings.kind,stage=ws.reload_component19,at=t,
                intent_origin20=origin}
            mod._sd_bump("reload_native_stage_start20")
        elseif same and not r.finish then
            r.finish=t;r.reason=reason;r.stage_after=ws.reload_component19
            local next_kind=type(data)=="table" and data.new_action_kind or nil
            r.successor_kind=next_kind
            r.chain=reason=="new_interrupting_action"
                and (next_kind=="reload_state" or next_kind=="reload_shotgun")
            -- Native _finish_action clears current_action_name before the
            -- synchronous successor start. Do not equate clip refill, a stage
            -- finish or an unknown interruption with transaction completion.
            mod._sd_bump(r.chain and "reload_native_chain20" or
                (reason=="action_complete" and "reload_native_action_complete20" or "reload_native_action_cancel20"))
        end
    end

    -- Requirement J: a current selected native reload action is a commitment.
    -- A non-none inventory reload_state is evidence of stage configuration,
    -- not of an active transaction. One bounded pending press record bridges
    -- native admission; it is not a second reload controller or an input writer.
    function mod._reload_protection19(unit, cache, lookup, index, raw_pressed, source20)
        local ctx = _local_player_ctx_raw()
        if not ctx or (unit and ctx.unit ~= unit) then
            mod._reload_pending19 = nil;mod._reload_stage20=nil
            return true, "reload-owner-unknown19"
        end
        local ws = _weapon_state(ctx,true)
        if not ws or not ws.slot then
            mod._reload_pending19 = nil;mod._reload_stage20=nil
            return true, "reload-context-unknown19"
        end
        if not ws.ranged then
            mod._reload_pending19 = nil;mod._reload_stage20=nil
            return false, "not-ranged19"
        end
        local t=ws.action_now_t
        if type(t)~="number" or t~=t or t==math.huge or t==-math.huge
            or ws.clock_generation==nil or ws.action_simulation_generation==nil
            or not ws.weapon_extension19 or not ws.template or not ws.action
            or ws.action_context_id146==nil or ws.action_start_t==nil
            or (ws.action_name~="none" and (not ws.reload_kind19
                or ws.action.slot_name~=ws.slot
                or ws.action.template_name~=ws.template.name)) then
            mod._reload_pending19=nil;mod._reload_stage20=nil
            return true,"reload-context-unknown19"
        end
        local p=mod._reload_pending19
        if p and (p.player~=ctx.player or p.unit~=ctx.unit or p.extension~=ws.weapon_extension19
            or p.template~=ws.template or p.slot~=ws.slot or p.clock~=ws.clock_generation
            or p.simulation~=ws.action_simulation_generation or t<p.seen_t) then
            p=nil;mod._reload_pending19=nil
        end
        local qualified20=source20=="aiming-native-reload20" or source20=="doctrine-native-reload20"
        if cache and lookup and not qualified20 then
            local raw=_cache_get(cache,lookup,"weapon_reload_pressed",index)
            if type(raw)=="boolean" then raw_pressed=raw end
        end
        -- 0.30 s is the existing Support reload-intent window, not a
        -- guessed reload duration. Never renew a continuous unadmitted press.
        local stage=mod._reload_stage20
        if ws.reloading or raw_pressed==true or p or stage then
            local owner,registered_unit,registered = mod._registered_targeting_context18(ctx.player)
            if owner~=ctx.player or registered_unit~=ctx.unit or not registered
                or registered._weapon_extension~=ws.weapon_extension19 then
                mod._reload_pending19=nil;mod._reload_stage20=nil
                return true,"reload-registration-unknown19"
            end
            if p and p.world~=registered._world then p=nil;mod._reload_pending19=nil end
            ws.reload_world19=registered._world
        end
        if raw_pressed==true and not (p and p.pressed) then
            p={player=ctx.player,unit=ctx.unit,extension=ws.weapon_extension19,
                template=ws.template,slot=ws.slot,clock=ws.clock_generation,
                simulation=ws.action_simulation_generation,world=ws.reload_world19,seen_t=t,pressed=true,
                context=ws.action_context_id146,start=ws.action_start_t,
                deadline=not ws.reloading and t+.30 or nil,
                origin20=qualified20 and source20 or "observed-input-unqualified20"}
            mod._reload_pending19=p
            mod._sd_bump(qualified20 and "reload_qualified_auto_intent20" or "reload_observed_input_intent20")
        elseif p and qualified20 and raw_pressed==true and p.context==ws.action_context_id146
            and p.start==ws.action_start_t and p.seen_t==t then
            p.origin20=source20
        elseif p and raw_pressed==false then
            p.pressed=false
        end
        if p then
            p.seen_t=t
            if ws.reloading or p.context~=ws.action_context_id146 or p.start~=ws.action_start_t
                or (p.deadline and t>p.deadline) then p.deadline=nil end
            if not p.pressed and not p.deadline then mod._reload_pending19=nil;p=nil end
        end
        if stage then
            if stage.player~=ctx.player or stage.unit~=ctx.unit or stage.extension~=ws.weapon_extension19
                or stage.template~=ws.template or stage.slot~=ws.slot or stage.world~=ws.reload_world19
                or stage.clock~=ws.clock_generation or stage.simulation~=ws.action_simulation_generation
                or t<stage.at then
                mod._reload_stage20=nil
            elseif not ws.reloading then
                if stage.chain and stage.finish==t and ws.action_name=="none"
                    and ws.action_context_id146==stage.context then
                    return true,"reload-native-chain20"
                end
                -- An observed terminal is bounded by the current action and
                -- clock. Never retain a cancelled or merely partially filled
                -- component as a future automatic lock.
                mod._reload_stage20=nil
                mod._sd_bump("reload_native_stage_retired20")
            elseif stage.context~=ws.action_context_id146 or stage.start~=ws.action_start_t then
                mod._reload_stage20=nil
            end
        end
        if ws.reloading then return true,ws.reload_kind19 end
        -- A fresh raw R edge always takes priority in THIS parser callback,
        -- even when native admission is not yet known. No indefinite lock.
        if raw_pressed==true then return true,"reload-press19" end
        if p and p.deadline then return true,"reload-pending19" end
        return false,"native-not-reloading19"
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

    -- R10: native dormant-minion evidence for DEFENSE only. The perception
    -- blackboard exists where minions are simulated locally (Psykhanium
    -- shooting range, local host). passive/alerted is the native "not
    -- engaged" state: an alerted minion turns to its target before aggro and
    -- does not attack (the native adamant mark buff uses the same test). The
    -- shooting range disables minion perception, so a target dummy stays
    -- passive until the range spawns or aggroes it as aggroed. A missing
    -- blackboard, component or state is UNKNOWN and counts as awake, so
    -- online clients keep the current defense unchanged.
    function mod._sd_native_dormant_r10(unit)
        local boards = unit and rawget(_G, "BLACKBOARDS")
        local bb = boards and boards[unit]
        local perception = type(bb) == "table" and bb.perception
        local state = type(perception) == "table" and perception.aggro_state
        return state == "passive" or state == "alerted"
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
