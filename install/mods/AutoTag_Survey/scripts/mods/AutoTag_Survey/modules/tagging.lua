-- ###################################################################
-- ##### Tagging #####################################################
-- ###################################################################
--
-- The one place that asks the game to place a tag. Everything upstream only
-- decides which unit deserves one.

return function(AP)
    local mod = AP.mod
    local S = AP.state
    local util = AP.util
    local settings = AP.settings
    local companion = AP.companion

    local COMPANION_ORDER_TEMPLATES = {
        enemy_companion_target = true,
        servo_skull_enemy_companion_target = true,
    }

    local function is_companion_order_template(template)
        if not template then
            return false
        end

        if COMPANION_ORDER_TEMPLATES[template.name] then
            return true
        end

        -- Cross-version fallback: the companion order uses the dedicated companion
        -- world-marker type even if Fatshark renames the underlying tag template.
        return template.marker_type == "unit_threat_companion"
    end

    -- True only when THIS player already owns a companion attack-order tag on the
    -- target. A normal threat ping may coexist on another enemy, but replacing the
    -- companion-order tag on the same unit would cancel the dog/skull command.
    local function is_own_companion_order(player_unit, target_unit)
        local tag_system = util.smart_tag_system()

        if not tag_system or not player_unit or not target_unit then
            return false
        end

        local tag = tag_system:unit_tag(target_unit)

        if not tag or tag:tagger_unit() ~= player_unit then
            return false
        end

        return is_companion_order_template(tag._template)
    end

    -- Remove only AutoTag's own ordinary threat marker. Companion-order tags
    -- intentionally survive loss of player LOS so the dog/skull can continue
    -- pursuing its active target; manual player tags are protected by the caller.
    local function cancel_own_plain_tag(player_unit, target_unit)
        local tag_system = util.smart_tag_system()

        if not tag_system or not player_unit or not target_unit then
            return false
        end

        local tag_id = tag_system:unit_tag_id(target_unit)
        local tag = tag_id and tag_system:tag_by_id(tag_id)

        if not tag or tag:tagger_unit() ~= player_unit or is_companion_order_template(tag._template) then
            return false
        end

        tag_system:cancel_tag(tag_id, player_unit)

        return true
    end

    -- How long we wait for the server to confirm a tag we requested before we
    -- assume the request was dropped. Tags are created locally on the host, but a
    -- client only gets its SmartTag object back after a round trip.
    local PENDING_TIMEOUT = 2.0

    -- Places (or replaces) our tag on target_unit.
    --
    -- The game only lets a request through when the target has no tag yet, unless
    -- the template is flagged can_override (veteran tag, companion order). For a
    -- plain "enemy_over_here" we therefore have to cancel our own tag first, or the
    -- server silently drops the request - which is why re-pinging the same enemy
    -- used to do nothing at all.
    local function tag_unit(player_unit, target_unit)
        local tag_system = util.smart_tag_system()

        if not tag_system then
            return false
        end

        -- Never replace our own dog/skull command with a plain AutoTag ping. The
        -- companion-order marker already tells the squad about this enemy, and keeping
        -- the order is more valuable than duplicating the visual ping.
        if is_own_companion_order(player_unit, target_unit) then
            util.trace("target already has our companion order; preserving it")

            return false
        end

        local tag_extension = ScriptUnit.has_extension(target_unit, "smart_tag_system")

        if not tag_extension then
            util.trace("target has no smart_tag_system extension")

            return false
        end

        local alternate = companion.use_order(player_unit)
        local template = tag_extension:contextual_tag_template(player_unit, alternate)

        -- A companion order resolves to no template at all when the game does not
        -- consider this a commandable companion, and the game answers with silence
        -- rather than an error. Fall back to the plain threat ping so a mismatch
        -- here can never stop the mod tagging altogether.
        if not template and alternate then
            util.trace("no companion-order template, falling back to a normal ping")

            alternate = false
            template = tag_extension:contextual_tag_template(player_unit, false)
        end

        if not template then
            util.trace("game returned no tag template for this target")

            return false
        end

        local existing_tag_id = tag_system:unit_tag_id(target_unit)

        if existing_tag_id then
            local existing_tag = tag_system:tag_by_id(existing_tag_id)
            local owner_unit = existing_tag and existing_tag:tagger_unit()

            if owner_unit ~= player_unit then
                -- Someone else's tag. Only touch it if the game would let us
                -- override it anyway; never reply to it (that spams voice lines).
                if not template.can_override then
                    util.trace("a teammate already tagged this target")

                    return false
                end
            elseif not template.can_override then
                tag_system:cancel_tag(existing_tag_id, player_unit)
            end
        end

        if mod:get("diagnostics") then
            -- `spawned` is the number that actually matters: should_have_companion
            -- is true for a Cryptic even with no skull out, and it is a missing
            -- skull that makes the game hand back no companion template.
            local units = companion.companion_units(player_unit)

            util.diag_echo(string.format("template=%s spawned=%d can_order=%s alternate=%s",
                tostring(template.name), units and #units or 0,
                tostring(companion.can_tag_order(player_unit)), tostring(alternate)))
        end

        -- Marked before the call: on the host the tag is created synchronously, so
        -- SmartTag.init fires inside set_contextual_unit_tag.
        S.pending_unit = target_unit
        S.pending_timer = PENDING_TIMEOUT

        tag_system:set_contextual_unit_tag(player_unit, target_unit, alternate)

        return true
    end

    return {
        tag_unit = tag_unit,
        is_companion_order_template = is_companion_order_template,
        is_own_companion_order = is_own_companion_order,
        cancel_own_plain_tag = cancel_own_plain_tag,
    }
end
