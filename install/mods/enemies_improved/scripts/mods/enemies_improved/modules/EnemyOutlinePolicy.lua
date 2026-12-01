local mod = get_mod("enemies_improved")

-- JPL pack policy for Enemies Improved 3.0.6.
-- Upstream stays authoritative; this module only reapplies the pack's clean HUD
-- defaults and the two deliberate outline channels retained from earlier builds.
local M = {}
local Unit_alive = Unit.alive
local ScriptUnit_has_extension = ScriptUnit.has_extension

local VISIBLE_RANGED = {
    renegade_sniper = true,
    renegade_assault = true,
    cultist_assault = true,
    renegade_rifleman = true,
    renegade_gunner = true,
    cultist_gunner = true,
    cultist_sniper = true,
}

local HOUNDS = { chaos_hound = true, chaos_armored_hound = true, chaos_hound_mutator = true }
local MUTANTS = { cultist_mutant = true, cultist_mutant_mutator = true }
local TRAPPERS = { renegade_netgunner = true }
local SNIPERS = { renegade_sniper = true }
local FLAMERS = { renegade_flamer = true, renegade_flamer_mutator = true, cultist_flamer = true }
local BOMBERS = { renegade_grenadier = true, cultist_grenadier = true }

local function outline_system()
    local extension_manager = Managers.state and Managers.state.extension
    if not extension_manager or not extension_manager:has_system("outline_system") then
        return nil
    end
    return extension_manager:system("outline_system")
end

local function physics_world()
    local world = Managers.world and Managers.world:world("level_world")
    return world and World.get_data(world, "physics_world") or nil
end

local function local_player_unit()
    local player = Managers.player and Managers.player:local_player_safe(1)
    return player and player.player_unit or nil
end

local function shared_threat(unit)
    local ok, commander = pcall(get_mod, "SmartPetCommander")
    if not ok or not commander or type(commander.threat_record) ~= "function" then
        return nil
    end
    local ok_rec, rec = pcall(commander.threat_record, unit)
    return ok_rec and rec or nil
end

local function targets_local_player(enemy_unit, known_player_unit)
    local player_unit = known_player_unit or local_player_unit()
    local session_manager = Managers.state and Managers.state.game_session
    local game_session = session_manager and session_manager:game_session()
    local spawner = Managers.state and Managers.state.unit_spawner
    if not player_unit or not game_session or not spawner then
        return false
    end
    local enemy_id = spawner:game_object_id(enemy_unit)
    local player_id = spawner:game_object_id(player_unit)
    if not enemy_id or not player_id or not GameSession.game_object_exists(game_session, enemy_id) then
        return false
    end
    if GameSession.has_game_object_field and not GameSession.has_game_object_field(game_session, enemy_id, "target_unit_id") then
        return false
    end
    local target_id = GameSession.game_object_field(game_session, enemy_id, "target_unit_id")
    return target_id ~= nil and target_id ~= NetworkConstants.invalid_game_object_id and target_id == player_id
end

-- Latch each individual shooter after its first confirmed target+aim phase.
-- An activated shooter stays marked until death even when it stops firing,
-- switches targets or loses AI phase data. Drawing is independently gated by
-- real LOS, so marks never reveal enemies hidden behind walls.
-- The weak-key map follows the unit itself (not the short-lived cache entry).
local YELLOW_TEMPLATE = "enemies_improved_visible_ranged"
local yellow_units = setmetatable({}, { __mode = "k" })

local function current_game_session()
    local manager = Managers.state and Managers.state.game_session
    return manager and manager:game_session() or nil
end

local function living_enemy(unit)
    return unit and Unit_alive(unit) and HEALTH_ALIVE[unit] == true
end

local function yellow_record(unit, player_unit, session)
    local record = yellow_units[unit]
    if record and (record.player_unit ~= player_unit or record.session ~= session) then
        return nil
    end
    return record
end

local function yellow_visible(unit)
    if not living_enemy(unit) or not mod.frame_settings or mod.frame_settings.outlines_enable ~= true then
        return false
    end
    local player_unit = local_player_unit()
    local session = current_game_session()
    local record = yellow_record(unit, player_unit, session)
    if not record or not record.outlined or not player_unit or not Unit_alive(player_unit) or not session then
        return false
    end
    local pw = physics_world()
    if not pw then return false end
    local ok, visible = pcall(mod.has_line_of_sight, player_unit, unit, pw)
    return ok and visible == true
end

-- Remove only the yellow channel; do not change other Enemies Improved outlines.
-- Reset the physical outline on LOS loss but retain the activation record.
local function set_yellow_outline(entry, record, enabled, system)
    local unit = entry and entry.unit
    if record and record.outlined and (not enabled or not system) then
        if system and unit and Unit_alive(unit) then
            mod.remove_outline(unit, YELLOW_TEMPLATE, system)
        end
        record.outlined = false
    elseif not record and entry and entry._enemyoutlines_visible_ranged_outline then
        -- Covers a hot reload from a prior pack version.
        if system and unit and Unit_alive(unit) then
            mod.remove_outline(unit, YELLOW_TEMPLATE, system)
        end
    elseif record and enabled and system and living_enemy(unit) and not record.outlined then
        mod.add_outline(unit, YELLOW_TEMPLATE, system)
        record.outlined = true
    end
    if entry then
        entry._enemyoutlines_visible_ranged_outline = record ~= nil and record.outlined == true or false
    end
end

-- The first aim is confirmed only with BOTH the locally replicated target ID
-- and a genuine shooting-action phase. Unknown client AI data fails closed.
local function actively_aiming_at_local_player(enemy_unit, player_unit)
    if not enemy_unit or not player_unit or not Unit_alive(enemy_unit) then
        return false
    end

    local ok_target, target_me = pcall(targets_local_player, enemy_unit, player_unit)
    if not ok_target or not target_me then
        return false
    end

    local behavior = ScriptUnit_has_extension(enemy_unit, "behavior_system")
    if not behavior or type(behavior.running_action) ~= "function" or type(behavior.brain) ~= "function" then
        return false
    end

    local ok_action, action_name = pcall(behavior.running_action, behavior)
    if not ok_action or type(action_name) ~= "string" then
        return false
    end
    if not (action_name:find("shoot", 1, true)
        or action_name:find("fire", 1, true)
        or action_name:find("volley", 1, true)) then
        return false
    end

    local ok_brain, brain = pcall(behavior.brain, behavior)
    local scratchpad = ok_brain and brain and brain._scratchpad
    if type(scratchpad) ~= "table" then
        return false
    end

    -- Reject a retargeting race, even when the replicated target ID is stale.
    local perception = scratchpad.perception_component
    if perception and perception.target_unit and perception.target_unit ~= player_unit then
        return false
    end

    local phase = scratchpad.shoot_state or scratchpad.state
    if phase == "cooldown" then
        return false
    end
    if phase == "aiming" or phase == "shooting" or phase == "strafe_shooting" then
        return true
    end

    -- Some shooting leaves expose an explicit firing flag instead of a phase.
    -- Never infer aiming from just the target ID or running leaf name.
    return scratchpad.shooting == true
end

local function running_action(unit)
    local behavior = unit and ScriptUnit_has_extension(unit, "behavior_system")
    if not behavior or not behavior.running_action then
        return nil
    end
    local ok, action_name = pcall(behavior.running_action, behavior)
    return ok and action_name and tostring(action_name) or nil
end

local function fallback_committed(entry)
    if not entry or entry.is_horde or not entry.unit or not Unit_alive(entry.unit) or not targets_local_player(entry.unit) then
        return false
    end
    local name = entry.breed and entry.breed.name
    local action = running_action(entry.unit)
    if HOUNDS[name] and action == "leap" then return true end
    if TRAPPERS[name] and action == "shoot_net" then return true end
    if MUTANTS[name] and action == "charge" then return true end
    if SNIPERS[name] and action == "shoot" then return true end
    if FLAMERS[name] and action == "shoot" then return true end
    if BOMBERS[name] and (action == "throw_grenade" or action == "quick_throw_grenade") then return true end
    return false
end

local function set_outline(entry, field, template, enabled, system)
    local unit = entry and entry.unit
    if not unit or not Unit_alive(unit) or not system then
        if entry then entry[field] = false end
        return
    end
    if enabled then
        if not entry[field] then
            mod.add_outline(unit, template, system)
            entry[field] = true
        end
    elseif entry[field] then
        mod.remove_outline(unit, template, system)
        entry[field] = false
    end
end

-- HF66: a deliberately isolated, fail-closed sniper outline. All other
-- enemies lose ONLY their outline channels; markers, health bars, special
-- attack detection, DPS/debuffs and the user's other options remain intact.
local SNIPER_TEMPLATE66 = "enemies_improved_visible_sniper66"
local SNIPER_BREEDS66 = { renegade_sniper=true, cultist_sniper=true }
local function sniper_los66(unit)
    if not living_enemy(unit) or not mod.frame_settings
        or mod.frame_settings.outlines_enable ~= true then return false end
    local player_unit = local_player_unit()
    local pw = physics_world()
    if not player_unit or not Unit_alive(player_unit) or not pw then return false end
    local ok, hit = pcall(mod.has_line_of_sight, player_unit, unit, pw)
    return ok and hit == true
end

function M.install_templates(settings)
    settings = settings or require("scripts/settings/outline/outline_settings")
    -- Keep historical templates available for clean removal during hot updates.
    settings.MinionOutlineExtension.enemies_improved_visible_ranged = {
        priority = 4, material_layers = { "minion_outline" },
        color = { 1, 1, 0 }, visibility_check = function() return false end,
    }
    settings.MinionOutlineExtension.enemies_improved_real_threat = {
        priority = 2, material_layers = { "minion_outline" },
        color = { 1, 0, 0 }, visibility_check = function() return false end,
    }
    settings.MinionOutlineExtension[SNIPER_TEMPLATE66] = {
        priority = 2, material_layers = { "minion_outline" },
        color = { 1, 0, 0 }, visibility_check = sniper_los66,
    }
end

function M.apply_defaults()
    -- Unlike legacy pack initialization, DO NOT reset markers, health bars,
    -- debuffs, flashing warnings, or any other user's settings. Only ensure
    -- that the requested outline channel is globally available.
    if mod:get("outlines_enable") ~= true then
        mod:set("outlines_enable", true, false)
    end
    mod:info("SMARTSNIPER66 red-visible-only; legacy yellow/red channels disabled; other HUD options preserved")
end

function M.clear_sniper_outlines66()
    local system=outline_system()
    if not system then return end
    for _, entry in pairs(mod.enemy_cache or {}) do
        if entry and entry._enemyoutlines_visible_sniper66_outline then
            set_outline(entry,"_enemyoutlines_visible_sniper66_outline",
                SNIPER_TEMPLATE66,false,system)
        end
    end
end

function M.install_runtime_overlay()
    if M._installed then return end
    M._installed = true
    if type(mod.update_enemy_outlines) ~= "function" then return end

    -- Native pulse processing happens outside update_enemy_outlines. Strip
    -- only its outline graphics while keeping special-attack detection and
    -- non-outline HUD presentation running normally.
    mod.pulse_enemy_outline = function(entry)
        if not entry then return end
        mod.remove_alert_outline(entry)
        mod.remove_stagger_outline(entry)
    end

    mod.update_enemy_outlines = function(entry, player_unit)
        if not entry then return end
        local system=outline_system()
        local unit=entry.unit
        if not system or not unit or not Unit_alive(unit) then
            entry._enemyoutlines_visible_sniper66_outline=false
            entry._enemyoutlines_visible_ranged_outline=false
            entry._enemyoutlines_real_threat_outline=false
            return
        end

        -- Clear all non-sniper outlines from Enemies Improved regardless of
        -- migrated outline preferences. Do not write/change those preferences.
        if entry._outline_applied or entry._outline_applied_name or not entry._sniper66_cleaned then
            mod.disable_enemy_outlines(unit,entry)
            entry._sniper66_cleaned=true
        end
        mod.remove_alert_outline(entry)
        mod.remove_stagger_outline(entry)
        local record=yellow_units[unit]
        set_yellow_outline(entry,record,false,system)
        if record then yellow_units[unit]=nil end
        set_outline(entry,"_enemyoutlines_real_threat_outline",
            "enemies_improved_real_threat",false,system)

        local breed=entry.breed and entry.breed.name or entry.breed_name
        local is_sniper=SNIPER_BREEDS66[breed]==true or entry.breed_type=="sniper"
        local visible=is_sniper and sniper_los66(unit)
        set_outline(entry,"_enemyoutlines_visible_sniper66_outline",
            SNIPER_TEMPLATE66,visible==true,system)
    end
end

return M
