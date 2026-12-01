-- ###################################################################
-- ##### Settings ####################################################
-- ###################################################################
--
-- Everything that turns a saved option into an answer: which mode is active,
-- how long its cooldown is, what a breed's priority tier is, and whether a
-- breed passes the current filter. Nothing here touches game state.

return function(AP)
    local mod = AP.mod

    local function tag_mode()
        return mod:get("tag_mode") or "classic"
    end

    -- Where a candidate comes from: the crosshair, or a sweep of the screen.
    -- Independent of tag_mode, so Noospheric can order the Servo-Skull onto the
    -- best special on screen while still pacing itself to the buff.
    local function targeting()
        return mod:get("targeting") or "crosshair"
    end

    -- Hound and Noospheric both hold onto their target; only a strictly higher
    -- priority breed is allowed to break the lock. Losing line of sight no longer
    -- releases that lock: companion routing and paid Noospheric refresh decisions
    -- are handled separately by SmartPetCommander.
    local function mode_locks_target()
        local mode = tag_mode()

        return mode == "hound" or mode == "noospheric"
    end

    -- Seconds between tags for the active mode. Noospheric paces itself off the
    -- Servo-Skull fire rate buff, which is what an order actually buys; re-ordering
    -- before it lapses spends Capacitance on a buff that is already running.
    --
    -- It deliberately does not track Capacitance itself. Reading that resource
    -- meant probing a class the game ships no readable source for, and it broke
    -- twice: once by latching onto an unrelated weapon charge meter, once because
    -- saved cost/reserve values silently overrode new defaults. The pause key does
    -- the same job with none of the guesswork - bank a charge by pressing it.
    local function mode_cooldown()
        if tag_mode() == "noospheric" then
            return mod:get("noo_buff_duration") or 2.0
        end

        return mod:get("cd") or 1
    end

    -- ###################################################################
    -- ##### Input #######################################################
    -- ###################################################################

    -- DMF does no input gating of its own (is_dmf_input_service_active() is a stub
    -- that returns true), so without this the pause key fires while the player is
    -- typing in chat.
    local function input_is_captured()
        local ui_manager = Managers.ui
        local view_handler = ui_manager and ui_manager._view_handler

        if view_handler and view_handler:using_input() then
            return true
        end

        local input_manager = Managers.input

        return (input_manager and input_manager:cursor_active()) and true or false
    end

    -- Lower number wins. Unknown breeds sit below every configured one so that
    -- trash never interrupts a special in "Everything" mode.
    --
    -- Exported, because survey.lua walks the tiers it is willing to settle for
    -- and had these as bare numbers with a comment pointing back here.
    local TIERS = {
        high = 2,
        medium = 3,
        low = 4,
        disabled = 99,
        unknown = 99,
    }

    local function priority_of(enemy_name)
        if not enemy_name then
            return 99
        end

        local setting = mod:get("priority_" .. enemy_name)

        if setting == "high" then
            return TIERS.high
        elseif setting == "medium" then
            return TIERS.medium
        elseif setting == "low" or setting == nil then
            -- Unlisted breeds rank alongside "low", so trash never interrupts.
            return TIERS.low
        end

        return TIERS.disabled
    end

    local function should_tag_enemy(enemy_name)
        if not enemy_name then
            return false
        end

        local filter_mode = mod:get("filter_mode")
        local setting = mod:get("priority_" .. enemy_name)

        if filter_mode == "everything" then
            -- Anything the game lets us tag, except breeds turned off explicitly.
            return setting ~= "disabled"
        elseif filter_mode == "all_pingable" then
            return setting ~= nil and setting ~= "disabled"
        elseif filter_mode == "high_priority_only" then
            return setting == "high"
        elseif filter_mode == "specials_and_elites" then
            return setting == "high" or setting == "medium"
        elseif filter_mode == "custom" then
            return mod:get("tag_" .. enemy_name) == true
        end

        return false
    end

    return {
        TIERS = TIERS,
        tag_mode = tag_mode,
        targeting = targeting,
        mode_locks_target = mode_locks_target,
        mode_cooldown = mode_cooldown,
        input_is_captured = input_is_captured,
        priority_of = priority_of,
        should_tag_enemy = should_tag_enemy,
    }
end
