-- ###################################################################
-- ##### Survey ######################################################
-- ###################################################################
--
-- Survey mode sweeps the visible field for a target instead of only looking at
-- whatever the crosshair resolves to. It prefers a special and settles for an
-- elite when no special is on screen, so gunners still get tagged during a lull.
--
-- It produces a candidate and nothing more: the filter, cooldown,
-- priority-interrupt and tagging logic downstream are untouched, and when the
-- survey finds nothing the normal crosshair path runs.

return function(AP)
    local mod = AP.mod
    local S = AP.state
    local util = AP.util
    local settings = AP.settings

    -- V4.5.20: Smart Tag is a 360-degree *threat* survey, not a generic enemy
    -- scanner.  The broadphase may see everything around the player, but only a
    -- small set of valuable classes can ever reach the LOS raycast/tag path.
    -- Candidates are sorted before raycasts, so trash cannot consume the budget
    -- ahead of a Sniper/Disabler.
    local MAX_RAYCASTS_PER_SCAN = 12
    local raycast_failure_reported = false

    local HARD_DISABLERS = {
        chaos_hound = true,
        chaos_armored_hound = true,
        chaos_hound_mutator = true,
        renegade_netgunner = true,
        cultist_mutant = true,
        cultist_mutant_mutator = true,
    }
    local SNIPERS = { renegade_sniper = true }

    local function physics_world()
        local world_manager = Managers.world
        local world_name = "level_world"
        if world_manager and world_manager:has_world(world_name) then
            local world = world_manager:world(world_name)
            return World.physics_world(world)
        end
        return nil
    end

    local function eye_pose(player_unit)
        local unit_data = ScriptUnit.has_extension(player_unit, "unit_data_system")
        if not unit_data or not unit_data.read_component then return nil end
        local ok, component = pcall(unit_data.read_component, unit_data, "first_person")
        if not ok or not component or not component.position or not component.rotation then
            return nil
        end
        return component.position, Quaternion.forward(component.rotation)
    end

    local function sight_position(unit)
        local ok, position = pcall(function()
            if Unit.has_node(unit, "j_head") then
                return Unit.world_position(unit, Unit.node(unit, "j_head"))
            end
            return Unit.world_position(unit, 1)
        end)
        return ok and position or nil
    end

    -- `strict=true` is the player-facing AutoTag rule: if geometry cannot be
    -- verified, do NOT tag.  The companion helper keeps the historic fail-open
    -- behavior because it uses this same primitive for route/engagement hints.
    local function has_line_of_sight(origin, target_position, strict)
        local world = physics_world()
        if not world then return strict and false or true end

        local to_target = target_position - origin
        local distance = Vector3.length(to_target)
        if distance < 0.01 then return true end

        local direction = Vector3.normalize(to_target)
        local ok, hit = pcall(PhysicsWorld.raycast, world, origin, direction, distance - 0.1,
            "closest", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight")

        if not ok then
            if not raycast_failure_reported then
                raycast_failure_reported = true
                mod:error("line-of-sight raycast failed (%s)", tostring(hit))
            end
            return strict and false or true
        end
        return not hit
    end

    local function player_has_line_of_sight(player_unit, target_unit)
        if not player_unit or not target_unit or not HEALTH_ALIVE[target_unit] then return false end
        local origin = eye_pose(player_unit)
        local target_position = sight_position(target_unit)
        if not origin or not target_position then return false end
        return has_line_of_sight(origin, target_position, true)
    end

    local function breed_of(unit)
        local ude = unit and ScriptUnit.has_extension(unit, "unit_data_system")
        if not ude or not ude.breed then return nil end
        local ok, breed = pcall(ude.breed, ude)
        return ok and breed or nil
    end

    local function smartdefense_record(unit)
        local ok, sd = pcall(get_mod, "SmartCombatCore")
        if not ok or not sd or not sd.threat_record then return nil end
        local ok_rec, rec = pcall(sd.threat_record, unit)
        return ok_rec and rec or nil
    end

    -- Lower number wins.  Dynamic committed threats may preempt a static class.
    -- Witch/Daemonhost is intentionally excluded: an unalerted witch should never
    -- be auto-pinged merely because it is visible.
    local function policy_priority(unit)
        if not unit or not HEALTH_ALIVE[unit] then return 99 end
        local breed = breed_of(unit)
        local name = breed and breed.name
        local tags = breed and breed.tags or {}
        if not name then return 99 end

        local rec = smartdefense_record(unit)
        if rec and rec.committed and (rec.target_me or rec.intersects)
            and (rec.hard_disabler or rec.family == "sniper") then
            return 0
        end
        if tags.witch then
            local core=get_mod("SmartCombatCore")
            local dh=core and core.daemonhost_policy
            return dh and dh.attackable(unit,breed) and 1 or 99
        end
        if SNIPERS[name] then return 2 end
        if HARD_DISABLERS[name] then return 3 end
        if tags.special or tags.disabler then return 4 end
        if tags.monster or tags.captain or tags.cultist_captain then return 5 end
        if tags.elite then return 6 end
        return 99
    end

    local function candidate_score(unit, origin, priority)
        local pos = sight_position(unit)
        if not pos then return nil end
        local d = Vector3.length(pos - origin)
        local rec = smartdefense_record(unit)
        local active = rec and rec.committed and (rec.target_me or rec.intersects) and 1 or 0
        -- Within the same class: an active threat wins, then the closer target.
        return { unit = unit, priority = priority, active = active, distance = d, position = pos }
    end

    local function survey_for_target(player_unit, accept)
        local extension_manager = Managers.state and Managers.state.extension
        local side_system = extension_manager and extension_manager:system("side_system")
        local broadphase_system = extension_manager and extension_manager:system("broadphase_system")
        local side = side_system and side_system.side_by_unit[player_unit]
        local enemy_side_names = side and side:relation_side_names("enemy")
        local broadphase = broadphase_system and broadphase_system.broadphase
        if not broadphase or not enemy_side_names then return nil end

        local origin = eye_pose(player_unit)
        if not origin then return nil end
        local radius = mod:get("survey_radius") or 120

        table.clear(S.scan_results)
        table.clear(S.survey_candidates)
        local ok, hits = pcall(broadphase.query, broadphase, origin, radius, S.scan_results, enemy_side_names)
        if not ok or not hits or hits <= 0 then return nil end

        for i = 1, hits do
            local unit = S.scan_results[i]
            if unit and HEALTH_ALIVE[unit] and Unit.get_data(unit, "smart_tag_target_type") == "breed"
                and (not accept or accept(unit)) then
                local priority = policy_priority(unit)
                if priority < 99 then
                    local c = candidate_score(unit, origin, priority)
                    if c then S.survey_candidates[#S.survey_candidates + 1] = c end
                end
            end
        end

        table.sort(S.survey_candidates, function(a, b)
            if a.priority ~= b.priority then return a.priority < b.priority end
            if a.active ~= b.active then return a.active > b.active end
            return a.distance < b.distance
        end)

        for i = 1, #S.survey_candidates do
            if S.raycasts_this_scan >= MAX_RAYCASTS_PER_SCAN then break end
            local c = S.survey_candidates[i]
            local visible = S.los_cache[c.unit]
            if visible == nil then
                S.raycasts_this_scan = S.raycasts_this_scan + 1
                visible = has_line_of_sight(origin, c.position, true)
                S.los_cache[c.unit] = visible
            end
            if visible == true then return c.unit end
        end
        return nil
    end

    return {
        survey_for_target = survey_for_target,
        policy_priority = policy_priority,
        -- Shared with modules/companion.lua, which asks the same geometry
        -- question from the Servo-Skull's position instead of the player's.
        sight_position = sight_position,
        has_line_of_sight = has_line_of_sight,
        player_has_line_of_sight = player_has_line_of_sight,
        max_raycasts_per_scan = MAX_RAYCASTS_PER_SCAN,
    }
end
