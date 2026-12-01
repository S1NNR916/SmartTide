-- ###################################################################
-- ##### Helpers #####################################################
-- ###################################################################
--
-- Lookups into the game's managers, and the three logging channels: echo goes
-- to chat, debug_echo and diag_echo are gated on their settings, and trace
-- writes to the console log with rate limiting.

return function(AP)
    local mod = AP.mod
    local S = AP.state

    local function local_player_unit()
        local player_manager = Managers.player
        local player = player_manager and player_manager:local_player_safe(1)
        local player_unit = player and player.player_unit

        if player_unit and ALIVE[player_unit] then
            return player_unit
        end

        return nil
    end

    local function smart_tag_system()
        local state = Managers.state
        local extension_manager = state and state.extension

        return extension_manager and extension_manager:system("smart_tag_system")
    end

    -- Who placed the tag currently on this unit, or nil if it has none. Asked
    -- from two places in two different spellings before this existed.
    local function tag_owner(unit)
        local tag_system = smart_tag_system()

        if not tag_system or not unit then
            return nil
        end

        local tag = tag_system:unit_tag(unit)

        return tag and tag:tagger_unit() or nil
    end

    local function breed_name(unit)
        local unit_data = unit and ScriptUnit.has_extension(unit, "unit_data_system")
        local breed = unit_data and unit_data:breed()

        return breed and breed.name
    end

    -- DMF runs every echo through string.format, so an already-built message has
    -- to have its literal percent signs escaped or the call errors out.
    local function echo(message)
        mod:echo((string.gsub(tostring(message), "%%", "%%%%")))
    end

    local function debug_echo(message)
        if mod:get("debug_mode") then
            echo(message)
        end
    end

    local function diag_echo(message)
        if mod:get("diagnostics") then
            echo("[AutoTag_Survey] " .. message)
        end
    end

    -- Why the last scan did not tag anything. Goes to the console log rather than
    -- chat (no spam) and only repeats when the reason changes or a second has
    -- passed, so the log stays readable. The two fields live on the state table.
    local function trace(reason)
        if not mod:get("debug_mode") then
            return
        end

        if reason == S.trace_reason and S.trace_timer > 0 then
            return
        end

        S.trace_reason = reason
        S.trace_timer = 1.0

        -- Passed as a %s argument, not as the format string, so it must NOT be
        -- pre-escaped or the log shows doubled percent signs.
        mod:info("scan: %s", tostring(reason))
    end

    return {
        local_player_unit = local_player_unit,
        smart_tag_system = smart_tag_system,
        tag_owner = tag_owner,
        breed_name = breed_name,
        echo = echo,
        debug_echo = debug_echo,
        diag_echo = diag_echo,
        trace = trace,
    }
end
