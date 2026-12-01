-- HOTFIX3. Replica-driven teammate rescue, common to Mastiff and Servo-Skull.
-- Priority: 3 = enemy Hound attached to an ally; 2 = verified nearby and
-- visible enemy actively threatening a knocked-down ally; 1 = other disabler.
-- Does not issue input, change player state, control pets or write to game objects.
local M = {}

local function enemy_targets_ally(enemy, ally)
    local gs_manager = Managers.state and Managers.state.game_session
    local spawner = Managers.state and Managers.state.unit_spawner
    local gs = gs_manager and gs_manager:game_session()
    if not gs or not spawner then return false end
    local enemy_id, ally_id = spawner:game_object_id(enemy), spawner:game_object_id(ally)
    if not enemy_id or not ally_id or not GameSession.game_object_exists(gs, enemy_id) then return false end
    if GameSession.has_game_object_field and
        not GameSession.has_game_object_field(gs, enemy_id, "target_unit_id") then return false end
    local target_id = GameSession.game_object_field(gs, enemy_id, "target_unit_id")
    return target_id == ally_id and target_id ~= NetworkConstants.invalid_game_object_id
end

local function downed_damage(mod, ally, t)
    local records = mod._pet_downed_health
    if not records then
        records = setmetatable({}, {__mode="k"})
        mod._pet_downed_health = records
    end
    local record = records[ally] or {}
    local he = ScriptUnit.has_extension(ally, "health_system")
    if he and type(he.damage_taken) == "function" then
        local ok, damage = pcall(he.damage_taken, he)
        if ok and type(damage) == "number" then
            if record.damage and damage > record.damage + 0.05 then
                record.hit_t = t
            end
            record.damage = damage
        end
    end
    records[ally] = record
    return record.hit_t and t - record.hit_t <= 1.40 or false
end

local function visible_from(mod, deps, from, target, point)
    if not from or not point then return false end
    -- Geometry test has a tri-state result. Missing physics data MUST NOT be
    -- interpreted as an unobstructed line of sight during rescue #2.
    return deps.geometry_blocked(from, point) == false
end

function M.install(mod, deps)
    local set = {}
    local last_scan, last_count = -100, 0

    local function add(enemy, tier, ally, reason, distance, rank)
        local old = set[enemy]
        rank = math.max(1, math.min(3, tonumber(rank) or 1))
        if old and (old.tier > tier or (old.tier == tier and (old.protected_rank or 1) >= rank)) then
            return false
        end
        set[enemy] = {tier=tier, ally=ally, reason=reason, distance=distance, protected_rank=rank}
        return not old
    end

    local function scan(ctx, t)
        local dog = ctx.kind == deps.dog_kind
        if dog and (not deps.opt("dog_rescue_enabled", true)
            or (mod:get("dog_prio_rescue") or 100) <= 0) then return 0 end
        if not dog and not deps.opt("skull_rescue_enabled", true) then return 0 end
        local ppos = mod._unit_root_position(ctx.unit)
        if not ppos then return 0 end
        local env = deps.envelope(ctx)
        local reach = dog and math.max(env.max_d, env.rescue_d) or env.max_d
        local downed_reach = dog and (mod:get("dog_downed_rescue_distance") or 18)
            or (mod:get("skull_downed_rescue_distance") or 25)
        local cpos = ctx.companion and ALIVE[ctx.companion]
            and mod._unit_root_position(ctx.companion) or nil
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local shared=core and (not core.is_enabled or core:is_enabled()) and core.smart_api
        local players
        if shared and shared.forecast_players52 then players=shared:forecast_players52() or {}
        else players=Managers.player and Managers.player:players() or {} end
        local count = 0
        -- Exact player disable status is replicated even when the attacker is out
        -- of frame. No distance or audio inference is used for rescue #1.
        for _, player in pairs(players) do
            local ally = player.player_unit
            if ally and ally ~= ctx.unit and ALIVE[ally] then
                local ude = ScriptUnit.has_extension(ally, "unit_data_system")
                local dcs = ude and ude:read_component("disabled_character_state")
                if dcs and dcs.is_disabled then
                    for i = 1, #deps.rescue_checks do
                        local ok, hit, holder = pcall(deps.rescue_checks[i], dcs)
                        if ok and hit then
                            if holder and HEALTH_ALIVE[holder] and
                                ScriptUnit.has_extension(holder, "smart_tag_system") and
                                (not deps.daemonhost(holder) or (mod._dh_awake and mod._dh_awake(holder))) then
                                local hpos = mod._unit_root_position(holder)
                                local dist = hpos and Vector3.distance(ppos, hpos)
                                if dist and dist <= reach then
                                    local name = deps.breed_name(holder)
                                    local tier = i == 1 and name and deps.hounds[name] and 3 or 1
                                    local rank = mod._pet_protected_rank91 and mod._pet_protected_rank91(player, ctx.player) or 1
                                    if add(holder, tier, ally, tier == 3 and "hound_pounced" or "held_ally", dist, rank) then
                                        count = count + 1
                                    end
                                end
                            end
                            break
                        end
                    end
                end
            end
        end
        if not deps.opt("rescue_downed_enabled", true) then return count end
        if not cpos then return count end  -- visibility requires the REAL pet position
        local side_sys = Managers.state.extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy")
        if not enemies then return count end
        local owner_eye = ppos + Vector3(0, 0, 1.35)
        local pet_eye = cpos + Vector3(0, 0, dog and 0.7 or 0.1)
        for _, player in pairs(players) do
            local ally = player.player_unit
            if ally and ally ~= ctx.unit and ALIVE[ally] then
                local ude = ScriptUnit.has_extension(ally, "unit_data_system")
                local state = ude and ude:read_component("character_state")
                -- Do not use `state and pcall(...)`: Lua boolean operators collapse
                -- multiple return values and discard the knocked-down result.
                local ok_down, knocked = false, false
                if state then
                    ok_down, knocked = pcall(PlayerUnitStatus.is_knocked_down, state)
                end
                if ok_down and knocked then
                    local allypos = mod._unit_root_position(ally)
                    local recent_damage = downed_damage(mod, ally, t)
                    if allypos and Vector3.distance(ppos, allypos) <= downed_reach + 12 then
                        for i = 1, #enemies do
                            local enemy = enemies[i]
                            if HEALTH_ALIVE[enemy] and (not deps.daemonhost(enemy) or (mod._dh_awake and mod._dh_awake(enemy))) and
                                ScriptUnit.has_extension(enemy, "smart_tag_system") and
                                (not set[enemy] or set[enemy].tier < 2) then
                                local epos = mod._unit_root_position(enemy)
                                local dist = epos and Vector3.distance(ppos, epos)
                                if dist and dist <= downed_reach and
                                    Vector3.distance(cpos, epos) <= downed_reach and
                                    Vector3.distance(allypos, epos) <= 20 then
                                    local ok_target, targeting = pcall(enemy_targets_ally, enemy, ally)
                                    if ok_target and targeting then
                                        local action, _, action_known = deps.minion_action(enemy)
                                        local near_ally = Vector3.distance(allypos, epos) <= 4.5
                                        local active = deps.policy.attack_action(action) or
                                            (not action_known and near_ally) or recent_damage
                                        if active then
                                            local point = deps.sight_position(enemy) or (epos + Vector3(0, 0, 1.2))
                                            local visible = visible_from(mod, deps, owner_eye, enemy, point)
                                                and visible_from(mod, deps, pet_eye, enemy, point)
                                            if visible and (not dog or deps.nav_reachable(epos)) then
                                                local rank = mod._pet_protected_rank91 and mod._pet_protected_rank91(player, ctx.player) or 1
                                                if add(enemy, 2, ally, "downed_under_attack", dist, rank) then
                                                    count = count + 1
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                elseif ally then
                    if mod._pet_downed_health then mod._pet_downed_health[ally] = nil end
                end
            end
        end
        return count
    end

    function mod._pet_rescue_units(t, ctx)
        if t - last_scan >= 0.20 then
            last_scan = t
            for u in pairs(set) do set[u] = nil end
            local ok, value = pcall(scan, ctx, t)
            last_count = ok and value or 0
            if not ok and mod:get("debug_enabled") then
                mod:info("[SmartPet HOTFIX3] rescue scan error: " .. tostring(value))
            end
        end
        return last_count > 0 and set or nil
    end

    function mod._pet_rescue_reset()
        last_scan, last_count = -100, 0
        for u in pairs(set) do set[u] = nil end
        mod._pet_downed_health = setmetatable({}, {__mode="k"})
    end
end

return M
