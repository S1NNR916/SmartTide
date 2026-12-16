local mod = get_mod("AutoTag_Survey")

-- ###################################################################
-- ##### Modules #####################################################
-- ###################################################################
--
-- Each module returns a factory taking this table, so its dependencies are
-- explicit and nothing reaches for a global. Loading happens here and only
-- here: DMF's io_dofile does not cache, so a module loaded from two places
-- would run twice and hand out two independent copies of its state.
local MODULE_ROOT = "AutoTag_Survey/scripts/mods/AutoTag_Survey/modules/"

local AP = {mod = mod}

local function load_module(name)
    -- io_dofile is pcall'd and answers a load error with nil rather than
    -- raising, so a bad module would otherwise surface much later as an
    -- unrelated nil-index crash.
    local factory = mod:io_dofile(MODULE_ROOT .. name)

    if type(factory) ~= "function" then
        mod:error("AutoTag_Survey: module '%s' failed to load", name)
        error("AutoTag_Survey: module '" .. name .. "' failed to load")
    end

    return factory(AP)
end

-- Dependency order: each module sees only what is already on AP.
AP.state    = load_module("state")
AP.util     = load_module("util")
AP.settings = load_module("settings")
AP.survey   = load_module("survey")
AP.companion = load_module("companion")
AP.tagging  = load_module("tagging")

local S        = AP.state
local util     = AP.util
local settings = AP.settings
local survey   = AP.survey
local companion = AP.companion
local tagging  = AP.tagging

-- How often we look for a new target while we're allowed to tag.
local SCAN_INTERVAL = 0.1

-- ###################################################################
-- ##### Update ######################################################
-- ###################################################################

function mod.update(dt)
    if S.cooldown > 0 then
        S.cooldown = S.cooldown - dt
    end

    if S.scan_timer > 0 then
        S.scan_timer = S.scan_timer - dt
    end

    if (S.cancel_pending_timer5 or 0)>0 then
        S.cancel_pending_timer5=math.max(0,S.cancel_pending_timer5-dt)
        if S.cancel_pending_timer5==0 then S.cancel_pending_id5=nil end
    end

    if S.pending_timer > 0 then
        S.pending_timer = S.pending_timer - dt

        if S.pending_timer <= 0 then
            S.pending_unit, S.pending_template, S.pending_baseline_id = nil, nil, nil
            S.pending_baseline35,S.pending_system35=nil,nil
        end
    end

    if S.trace_timer > 0 then
        S.trace_timer = S.trace_timer - dt
    end

    if S.survey_timer > 0 then
        S.survey_timer = S.survey_timer - dt
    end

    -- Line-of-sight results go stale as soon as anyone moves, so the cache is
    -- dropped wholesale rather than aged per unit.
    S.los_cache_timer = S.los_cache_timer - dt

    if S.los_cache_timer <= 0 then
        S.los_cache_timer = 0.3

        table.clear(S.los_cache)
        table.clear(S.companion_los_cache)
    end

    local player_unit = util.local_player_unit()

    if not player_unit then
        S.reset()

        return
    end

    if not S.update_confirmed then
        S.update_confirmed = true

        mod:info("update loop is running (mode=%s, filter=%s)", tostring(settings.tag_mode()),
            tostring(mod:get("filter_mode")))
    end

    -- Drop our bookkeeping as soon as the tag we own is gone (target died, tag
    -- expired, or someone overrode it). Polling beats hooking SmartTag.destroy:
    -- it also catches tags that vanish without a local destroy call.
    if S.my_tag_unit then
        local owner, status, id = util.tag_owner(S.my_tag_unit,S.my_tag_id)
        if not HEALTH_ALIVE[S.my_tag_unit] or status == "INVALID_UNIT" or status == "EMPTY"
            or status == "TAGGED" and (owner ~= player_unit or id ~= S.my_tag_id) then
            S.my_tag_unit = nil
            S.my_tag_id = nil
            S.my_tag_is_auto = false
            S.manual_hold = false

            if mod:get("refresh") then
                S.cooldown = 0
            end
        end
    end

    -- Deliberately after the ownership poll so an expiring tag is still
    -- released cleanly while paused.
    if S.manual_hold or S.paused then
        util.trace(S.manual_hold and "held off by a manual tag" or "paused")

        return
    end

    if S.scan_timer > 0 then
        return
    end

    S.scan_timer = SCAN_INTERVAL
    S.raycasts_this_scan = 0

    -- SmartPet integration: an automatic dog/skull companion order must not be
    -- replaced by AutoTag. Player-facing acquisition remains LOS-only in Survey,
    -- but a companion order itself is not invalidated because the companion loses
    -- direct LOS; the companion may route/reposition and continue the order.
    local function candidate_available(unit)
        return not tagging.is_own_companion_order(player_unit, unit)
    end

    -- Ordinary automatic enemy markers are never allowed to become wall ESP.
    -- Check only at the normal 10 Hz scan cadence (not every frame). Manual tags
    -- are untouched, and companion-order tags are deliberately preserved.
    if S.my_tag_unit and S.my_tag_is_auto and not tagging.is_own_companion_order(player_unit, S.my_tag_unit) then
        local current_visible = survey.player_has_line_of_sight(player_unit, S.my_tag_unit)

        if current_visible == false and tagging.cancel_own_plain_tag(player_unit, S.my_tag_unit) then
            util.trace("removed AutoTag marker after player LOS was lost")
            S.my_tag_unit = nil
            S.my_tag_id = nil
            S.my_tag_is_auto = false
            S.cooldown = 0
        end
    end

    -- Player-facing AutoTag is LOS-only. Dog/skull routing is handled separately by
    -- SmartPetCommander and may keep its own companion-order marker through
    -- geometry when the companion can still route to / engage the target.
    local target_unit = nil

    -- While on cooldown the normal path may still look for a configured higher-
    -- priority interrupt. There is deliberately NO Hound/Trapper wall-scan bypass.
    local can_interrupt = (mod:get("priority_targeting") or settings.mode_locks_target()) and S.my_tag_unit ~= nil

    if S.cooldown > 0 and not can_interrupt then
        util.trace(string.format("on cooldown (%.1fs left)", S.cooldown))

        return
    end

    local targeting_extension = ScriptUnit.has_extension(player_unit, "smart_targeting_system")

    if not targeting_extension then
        util.trace("no smart_targeting_system extension on the player")

        return
    end

    -- V4.5.20 Survey is 360-degree, strict-LOS and threat-only. It never falls
    -- back to trash under the crosshair.
    local surveying = settings.targeting() == "survey"
    local surveyed = false

    if surveying and S.survey_timer <= 0 then
        surveyed = true

        S.survey_timer = mod:get("survey_interval") or 0.3
        -- candidate_available preserves any active SmartPet companion order. New
        -- player-facing targets still have to pass Survey's own player LOS test.
        target_unit = survey.survey_for_target(player_unit, candidate_available)

        if target_unit then
            local surveyed_name = util.breed_name(target_unit)

            util.trace(string.format("360 LOS survey picked %s (P%d)", tostring(surveyed_name),
                survey.policy_priority(target_unit)))
        end
    end

    if surveying and not surveyed then
        util.trace("waiting for the next 360 LOS survey sweep")
        return
    end

    -- Threat-only policy: when the 360 LOS sweep finds no Sniper/Disabler/
    -- Specialist/Boss/Elite, do nothing. Never fall back to a weak crosshair target.
    if surveying and surveyed and not target_unit then
        util.trace("no priority threat in 360 LOS")
        return
    end

    if not target_unit then
        -- The game refreshes this only every 0.2s and the HUD element that used to
        -- drive this mod stops scanning entirely near interactables, which is what
        -- made auto-tagging cut out at random. Ask for a fresh result ourselves.
        --
        -- Probed rather than called blind: every other cross-version engine call
        -- in this mod is guarded, and the companion API has already been
        -- reshaped once under it.
        if not targeting_extension.force_update_smart_tag_targets
            or not targeting_extension.smart_tag_targeting_data then
            util.trace("smart targeting extension is missing its query methods")

            return
        end

        targeting_extension:force_update_smart_tag_targets()

        local targeting_data = targeting_extension:smart_tag_targeting_data()

        target_unit = targeting_data and targeting_data.unit
    end

    if not target_unit or not ALIVE[target_unit] or not HEALTH_ALIVE[target_unit] then
        util.trace("no live target under the crosshair")

        return
    end

    -- Still waiting on the server for this one.
    if target_unit == S.pending_unit then
        util.trace("waiting on the server to confirm the last tag")

        return
    end

    if Unit.get_data(target_unit, "smart_tag_target_type") ~= "breed" then
        util.trace("target is not a breed (" .. tostring(Unit.get_data(target_unit, "smart_tag_target_type")) .. ")")

        return
    end

    local target_visible = survey.player_has_line_of_sight(player_unit, target_unit)

    if target_visible == false then
        util.trace("selected target is behind geometry")

        return
    end

    local enemy_name = util.breed_name(target_unit)

    if surveying then
        if survey.policy_priority(target_unit) >= 99 then
            util.trace("survey target rejected by threat-only policy")
            return
        end
    elseif not settings.should_tag_enemy(enemy_name) then
        util.trace(string.format("filtered out %s (mode=%s, setting=%s)", tostring(enemy_name),
            tostring(mod:get("filter_mode")), tostring(mod:get("priority_" .. tostring(enemy_name)))))
        return
    end

    -- The locking modes keep refreshing their target, so the Classic-only
    -- "don't re-tag the same unit" switch does not apply to them.
    if target_unit == S.my_tag_unit and not settings.mode_locks_target() and not mod:get("retag_same_target") then
        util.trace("already tagged and Re-tag Same Target is off")

        return
    end

    -- A sideways or downward switch is refused while on cooldown, and in the
    -- locking modes it is refused outright: only a strictly higher priority
    -- breed may steal the target away.
    local switching = S.my_tag_unit ~= nil and target_unit ~= S.my_tag_unit
    local lock_applies = settings.mode_locks_target()

    -- Locking modes keep their active target through temporary geometry. LOS is
    -- an acquisition/visibility rule for the player's ordinary ping, not a reason
    -- to cancel an active dog/skull order. Reachability/safety stays in SmartPet.

    local must_outrank = S.cooldown > 0 or (switching and lock_applies)

    if must_outrank then
        local current_name = S.my_tag_unit and util.breed_name(S.my_tag_unit)
        local new_priority = surveying and survey.policy_priority(target_unit) or settings.priority_of(enemy_name)
        local current_priority = surveying and survey.policy_priority(S.my_tag_unit) or settings.priority_of(current_name)

        if not current_name or new_priority >= current_priority then
            util.trace(string.format("%s P%d does not outrank current target %s P%d",
                tostring(enemy_name), new_priority, tostring(current_name), current_priority))
            return
        end

        util.debug_echo(string.format("Priority switch: %s (P%d) -> %s (P%d)",
            current_name, current_priority, enemy_name, new_priority))
    end

    -- Crosshair fallback does not go through Survey's accept predicate, so keep
    -- the same safety check here as the last line of defence.
    if tagging.is_own_companion_order(player_unit, target_unit) then
        util.trace("preserving active SmartPet companion order on selected target")

        return
    end

    if tagging.tag_unit(player_unit, target_unit) then
        S.cooldown = settings.mode_cooldown()

        util.trace("tagged " .. tostring(enemy_name))
        local logged_priority = surveying and survey.policy_priority(target_unit) or settings.priority_of(enemy_name)
        util.debug_echo(string.format("Tagging %s (P%d)", enemy_name, logged_priority))
    end
end

-- ###################################################################
-- ##### Hooks #######################################################
-- ###################################################################

function mod.smarttag_manual_boundary5()
    S.pending_unit, S.pending_timer, S.pending_template, S.pending_baseline_id = nil, 0, nil, nil
    S.pending_baseline35,S.pending_system35=nil,nil
    S.cancel_pending_id5,S.cancel_pending_timer5=nil,0
    S.my_tag_is_auto=false
end
local function physical_tag_boundary5(func, self, ...)
    mod.smarttag_manual_boundary5()
    return func(self, ...)
end
mod:hook("HudElementSmartTagging", "_trigger_smart_tag_unit_contextual", physical_tag_boundary5)
mod:hook("HudElementSmartTagging", "_trigger_smart_tag_interaction", physical_tag_boundary5)
mod:hook("HudElementSmartTagging", "_trigger_smart_tag_interaction_markers", physical_tag_boundary5)
mod:hook("HudElementSmartTagging", "_trigger_smart_tag", physical_tag_boundary5)

-- Every tag the local player owns lands here, ours and manual ones alike.
mod:hook_safe("SmartTag", "init", function(self, tag_id, template, tagger_unit, target_unit, ...)
    local player_unit = util.local_player_unit()

    if not player_unit or tagger_unit ~= player_unit or not target_unit then
        return
    end

    -- SmartPet automatic dog/skull orders deliberately use the player's own companion
    -- SmartTag. Without this bridge AutoTag would misclassify every automatic order
    -- as a manual ping, set manual_hold=true and appear to "switch itself off".
    -- Manual companion orders are NOT marked by SmartPet and therefore still follow the
    -- normal manual-tag path below.
    if tagging.is_companion_order_template(template) then
        local smartpet = get_mod("SmartPetCommander")
        local consume = smartpet and smartpet.smartpet_consume_automatic_order_tag

        if consume then
            local ok, automatic = pcall(consume, target_unit)

            if ok and automatic then
                util.trace("SmartPet automatic companion order detected; AutoTag state preserved")

                return
            end
        end
    end

    local was_our_request = S.pending_unit ~= nil and S.pending_unit == target_unit
        and template and template.name == S.pending_template and type(tag_id) == "number"
        and S.pending_system35==util.smart_tag_system() and type(S.pending_baseline35)=="table"
        and not S.pending_baseline35[tag_id]

    S.pending_unit = nil
    S.pending_timer = 0
    S.my_tag_unit = target_unit
    S.my_tag_id = tag_id
    S.cancel_pending_id5,S.cancel_pending_timer5=nil,0
    S.pending_template, S.pending_baseline_id = nil, nil
    S.pending_baseline35,S.pending_system35=nil,nil
    S.my_tag_is_auto = was_our_request

    if not was_our_request then
        -- Player tagged something by hand. Back off unless told otherwise.
        S.cooldown = settings.mode_cooldown()

        if not mod:get("manualoverride") then
            S.manual_hold = true
        end

        util.debug_echo("Manual tag detected: " .. (util.breed_name(target_unit) or "unknown"))
    end
end)

-- ###################################################################
-- ##### Keybind #####################################################
-- ###################################################################

-- Bound via the "pause_key" keybind widget. DMF hands us the is_pressed flag;
-- the widget uses the "pressed" trigger, so this only fires on the way down.
function mod.toggle_pause()
    if settings.input_is_captured() then
        return
    end

    S.paused = not S.paused

    util.echo(S.paused and "AutoTag_Survey: auto-tagging paused" or "AutoTag_Survey: auto-tagging resumed")
end

-- S.reset deliberately leaves `paused` alone: the toggle is the player's
-- explicit choice and should survive a mission change.
function mod.on_game_state_changed()
    S.reset()
end

function mod.on_enabled()
    S.reset()
end

function mod.on_disabled()
    S.reset()
end
