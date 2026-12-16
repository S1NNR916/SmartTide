-- ###################################################################
-- ##### Companion ###################################################
-- ###################################################################
--
-- Everything about the player's companion: whether it can take a tag order at
-- all, and whether it can actually reach a given enemy.
--
-- The companion API was reshaped when the Cryptic arrived. The single-companion
-- calls this mod used to make - `companion_unit()`, and `should_have_companion()`
-- as a proxy for "there is a companion out" - are the Adamant-dog era. Current
-- source (v1.12.5, companion_spawner_extension.lua):
--
--   companion_units()          -- a LIST; the Cryptic can have several skulls
--   has_any_spawned_companions()
--   should_have_companion()    -- archetype has a companion breed and it is not
--                                 disabled. TRUE EVEN WITH NOTHING SPAWNED.
--   companion_can_tag_order()  -- should_have_companion + something spawned +
--                                 breed.can_tag_order. This is the real test,
--                                 and what the game's own HUD uses.
--
-- That distinction matters: asking for a companion order while no skull is out
-- makes the game return no template at all, and the tag silently degrades to a
-- plain ping.
--
-- Every call is probed before use so an older or newer build cannot break the
-- mod - a missing method just falls back to the previous behaviour.

return function(AP)
    local mod = AP.mod
    local S = AP.state
    local survey = AP.survey
    local settings = AP.settings

    local function spawner(player_unit)
        return ScriptUnit.has_extension(player_unit, "companion_spawner_system")
    end

    local function call(extension, method)
        if not extension or not extension[method] then
            return nil
        end

        local ok, result = pcall(extension[method], extension)

        -- Not `ok and result or nil`: that turns a legitimate `false` answer
        -- into nil, which callers read as "could not tell" and treat as yes.
        if not ok then
            return nil
        end

        return result
    end

    -- Every companion the player currently has out.
    local function companion_units(player_unit)
        local units = call(spawner(player_unit), "companion_units")

        return type(units) == "table" and units or nil
    end

    -- Will the game accept a companion attack order right now?
    local function can_tag_order(player_unit)
        local extension = spawner(player_unit)

        if not extension then
            return false
        end

        if extension.companion_can_tag_order then
            return call(extension, "companion_can_tag_order") and true or false
        end

        -- Older builds: the best available approximation.
        return call(extension, "should_have_companion") and true or false
    end

    -- Can a companion currently reach this enemy?
    --
    -- Line of sight from the companion's own position, because that is exactly
    -- and only what the game gates an ordered target on. From
    -- companion_servo_skull_target_selection_template.lua, the ordered
    -- ("whistle") target branch:
    --
    --     if companion_whistle_target and HEALTH_ALIVE[companion_whistle_target] then
    --         local has_line_of_sight = line_of_sight_lookup[companion_whistle_target]
    --         if has_line_of_sight then ... return companion_whistle_target
    --
    -- No distance test - an ordered target is kept at any range as long as the
    -- skull can see it, and dropped the moment it cannot. The lookup is the
    -- companion's own line of sight, not the player's, which is why this asks
    -- from the companion's position. Any one companion having the shot is enough.
    --
    -- Answers true whenever it cannot tell - nothing spawned, no readable
    -- position, no physics world. Callers use this to decide whether to give up
    -- a target they are holding, and a lock must never be released on missing
    -- information.
    local function can_engage(player_unit, target_unit)
        if not target_unit or not HEALTH_ALIVE[target_unit] then
            return false
        end

        local cached = S.companion_los_cache[target_unit]

        if cached ~= nil then
            return cached
        end

        local units = companion_units(player_unit)

        if not units or #units == 0 then
            return true
        end

        local target_position = survey.sight_position(target_unit)

        if not target_position then
            return true
        end

        -- Shares the survey's per-scan ray budget rather than adding to it: a
        -- crowded screen can otherwise produce one skull ray per candidate on
        -- top of the survey's own six, and a candidate served from the LOS
        -- cache costs the survey nothing, so nothing else bounds it.
        if S.raycasts_this_scan >= survey.max_raycasts_per_scan then
            return true
        end

        S.raycasts_this_scan = S.raycasts_this_scan + 1

        local reachable, decided = false, false

        for i = 1, #units do
            local unit = units[i]

            if unit and ALIVE[unit] then
                local ok, origin = pcall(Unit.world_position, unit, 1)

                if ok and origin then
                    decided = true

                    if survey.has_line_of_sight(origin, target_position) then
                        reachable = true

                        break
                    end
                end
            end
        end

        if not decided then
            return true
        end

        S.companion_los_cache[target_unit] = reachable

        return reachable
    end

    -- Should this tag be issued as a companion attack order rather than a
    -- plain threat ping?
    local function use_order(player_unit)
        -- Noospheric exists to drive the attack order, so it opts in whatever
        -- the generic companion checkbox says.
        if settings.tag_mode() ~= "noospheric" and not mod:get("companion_attack_mode") then
            return false
        end

        return can_tag_order(player_unit)
    end

    return {
        use_order = use_order,
        companion_units = companion_units,
        can_tag_order = can_tag_order,
        can_engage = can_engage,
    }
end
