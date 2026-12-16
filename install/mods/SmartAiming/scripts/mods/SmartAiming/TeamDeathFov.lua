-- v4.6.9: conservative detector for a CONFIRMED dead human teammate.
-- Avoid false positives. A late join, spawn queue, missing unit, downed player,
-- bot, transient HUD state or an unreadable health extension is NOT death.
-- This file only reads native game state; it is not spectator detection.
local M = {}

local SCAN_INTERVAL = 0.20
local CONFIRM_SECONDS = 0.60
local ALIVE_OBSERVE_SECONDS = 0.40

local function is_remote_human(player, own)
    -- If we cannot identify our own player, do not classify anybody.
    if not own or not player or player == own or player.__deleted then
        return false
    end
    if type(player.is_human_controlled) ~= "function" then
        return false
    end
    local ok, human = pcall(player.is_human_controlled, player)
    return ok and human == true
end

local function in_supported_mode()
    local gm = Managers and Managers.state and Managers.state.game_mode
    if not gm or type(gm.game_mode_name) ~= "function" then
        return true -- The caller independently verifies gameplay context.
    end
    local ok, mode = pcall(gm.game_mode_name, gm)
    if not ok then return false end
    return mode ~= "hub" and mode ~= "shooting_range" and mode ~= "prologue"
end

local function health_flags(unit)
    local health_alive = nil
    local extension_alive = nil

    if type(HEALTH_ALIVE) == "table" and type(HEALTH_ALIVE[unit]) == "boolean" then
        health_alive = HEALTH_ALIVE[unit]
    end
    if ScriptUnit then
        local extension = nil
        if type(ScriptUnit.has_extension) == "function" then
            local ok, result = pcall(ScriptUnit.has_extension, unit, "health_system")
            if ok and (type(result) == "table" or type(result) == "userdata") then
                extension = result
            end
        end
        if not extension and type(ScriptUnit.extension) == "function" then
            local ok, result = pcall(ScriptUnit.extension, unit, "health_system")
            if ok then extension = result end
        end
        if extension then
            local ok_method, method = pcall(function() return extension.is_alive end)
            if ok_method and type(method) == "function" then
                local ok, result = pcall(method, extension)
                if ok and type(result) == "boolean" then
                    extension_alive = result
                end
            end
        end
    end
    return health_alive, extension_alive
end

local function death_manager_owns(unit)
    if not ScriptUnit or type(ScriptUnit.has_extension) ~= "function" then
        return false
    end
    local ok, extension = pcall(ScriptUnit.has_extension, unit, "unit_data_system")
    if not ok or not extension then return false end
    local ok_method, method = pcall(function() return extension.is_owned_by_death_manager end)
    if not ok_method or type(method) ~= "function" then return false end
    local good, result = pcall(method, extension)
    return good and result == true
end

local function engine_unit_alive(unit)
    if not unit then return false end
    if type(ALIVE) == "table" and ALIVE[unit] == false then return false end
    if Unit and type(Unit.alive) == "function" then
        local ok, result = pcall(Unit.alive, unit)
        if ok and result == false then return false end
    end
    return true
end

-- Returns ALIVE, DEAD_CANDIDATE or UNKNOWN. ALIVE wins contradictory signals.
-- In particular, a unit being present in the engine is NOT enough to prove
-- that its HEALTH is alive; nor is a missing unit proof of death.
local function classify(unit, hud_dead)
    if not unit then
        if hud_dead == true then return "DEAD_CANDIDATE", "hud_dead_no_unit" end
        return "UNKNOWN", "missing_without_confirmation"
    end

    local alive_flag, alive_health = health_flags(unit)
    if alive_flag == true or alive_health == true then
        if engine_unit_alive(unit) then return "ALIVE", "health_alive" end
        return "UNKNOWN", "stale_engine_unit"
    end

    if death_manager_owns(unit) then
        return "DEAD_CANDIDATE", "death_manager"
    end
    -- Two health flags alone can also be temporarily uninitialized during
    -- spawn transitions. Require a second, non-health signal instead.
    if hud_dead == true and (alive_flag == false or alive_health == false) then
        return "DEAD_CANDIDATE", "hud_plus_health"
    end
    return "UNKNOWN", "insufficient_evidence"
end

local function clear_player(sensor, player)
    sensor.seen_alive[player] = nil
    sensor.alive_since[player] = nil
    sensor.panel_dead[player] = nil
    sensor.pending[player] = nil
    sensor.confirmed[player] = nil
end

function M.new()
    local sensor = {
        seen_alive = {}, alive_since = {}, panel_dead = {}, pending = {}, confirmed = {},
        active_state = false, dead_count = 0, uncertain_count = 0,
        last_reason = nil, next_scan = 0, last_time = nil,
    }

    function sensor:reset()
        self.seen_alive, self.alive_since, self.panel_dead, self.pending, self.confirmed = {}, {}, {}, {}, {}
        self.active_state, self.dead_count, self.uncertain_count = false, 0, 0
        self.last_reason, self.next_scan, self.last_time = nil, 0, nil
    end

    -- Hook for the native team HUD; no mutation of the original HUD.
    function sensor:note_panel(player, is_dead, show_as_dead)
        if not player or player.__deleted then return end
        self.panel_dead[player] = (is_dead == true or show_as_dead == true)
        self.next_scan = 0
    end

    function sensor:active(time_now, own, is_trusted)
        local t = tonumber(time_now)
        if not t or t ~= t or t < 0 or not own or not in_supported_mode() then
            self:reset()
            return false
        end
        if self.last_time and t < self.last_time - 0.05 then
            -- Clocks can reset on a mission transition; do not reuse evidence.
            self:reset()
        end
        self.last_time = t
        if t < self.next_scan then return self.active_state end
        self.next_scan = t + SCAN_INTERVAL

        local manager = Managers and Managers.player
        if not manager or type(manager.players) ~= "function" then
            self:reset()
            return false
        end
        local ok, players = pcall(manager.players, manager)
        if not ok or type(players) ~= "table" then
            self:reset()
            return false
        end

        -- A stale local-player reference can cause the real local human to be
        -- mistaken for a remote teammate. Require our identity in the roster.
        local own_present = false
        for _, candidate in pairs(players) do
            if candidate == own and not candidate.__deleted then
                own_present = true
                break
            end
        end
        if not own_present then
            self:reset()
            return false
        end

        local connected = {}
        local dead_count, uncertain_count = 0, 0
        local reason = nil
        for _, player in pairs(players) do
            if is_remote_human(player, own) and not connected[player] then
                connected[player] = true
                local state, why = classify(player.player_unit, self.panel_dead[player])
                if state == "ALIVE" then
                    -- Require sustained real health, not a one-frame spawn blip.
                    if self.alive_since[player] == nil then self.alive_since[player] = t end
                    if t - self.alive_since[player] >= ALIVE_OBSERVE_SECONDS then
                        self.seen_alive[player] = true
                    end
                    -- Definitively cancel pending or old HUD evidence on respawn.
                    self.panel_dead[player] = false
                    self.pending[player] = nil
                    self.confirmed[player] = nil
                elseif state == "DEAD_CANDIDATE" and self.seen_alive[player] == true then
                    self.alive_since[player] = nil
                    local pending = self.pending[player]
                    if not pending then
                        pending = {since = t}
                        self.pending[player] = pending
                    end
                    if t - pending.since >= CONFIRM_SECONDS then
                        self.confirmed[player] = true
                        local excluded = false
                        if type(is_trusted) == 'function' then
                            local ok_trust, trusted = pcall(is_trusted, player)
                            excluded = ok_trust and trusted == true
                        end
                        if not excluded then
                            dead_count = dead_count + 1
                            reason = why
                        end
                    end
                else
                    -- Conservative behavior for unknown or contradictory data:
                    -- missing unit, spawn queue or single stale signal is ignored.
                    self.alive_since[player] = nil
                    self.pending[player] = nil
                    self.confirmed[player] = nil
                    if state ~= "ALIVE" then uncertain_count = uncertain_count + 1 end
                end
            end
        end

        -- Release references to disconnected humans and replaced player objects.
        for player in pairs(self.seen_alive) do
            if not connected[player] then clear_player(self, player) end
        end
        for player in pairs(self.alive_since) do
            if not connected[player] then clear_player(self, player) end
        end
        for player in pairs(self.panel_dead) do
            if not connected[player] then clear_player(self, player) end
        end
        for player in pairs(self.pending) do
            if not connected[player] then clear_player(self, player) end
        end
        for player in pairs(self.confirmed) do
            if not connected[player] then clear_player(self, player) end
        end

        self.dead_count = dead_count
        self.uncertain_count = uncertain_count
        self.last_reason = reason
        self.active_state = dead_count > 0
        return self.active_state
    end

    -- Only names from scripts/settings/player_character/player_character_states.lua
    -- can prove a live/disabled human state. An unrecognized string is NOT
    -- proof of life (e.g., during a patch or component synchronization).
    local native_state146={}
    for _,state in ipairs({
        'catapulted','consumed','dead','dodging','exploding','falling',
        'grabbed','hogtied','hub_companion_interaction','hub_emote','hub_jog',
        'interacting','jumping','knocked_down','ladder_climbing',
        'ladder_top_entering','ladder_top_leaving','ledge_hanging',
        'ledge_hanging_falling','ledge_hanging_pull_up','ledge_vaulting',
        'lunging','minigame','mutant_charged','netted','pounced',
        'sliding','sprinting','stunned','walking','warp_grabbed','vortex_grabbed',
    }) do native_state146[state]=true end

    -- Additional rear acquisition permission. The legacy active() API is
    -- insufficient: false can mean no dead humans OR unknown/invalid roster.
    -- No reads of Steam IDs here: the shared registry resolves trust.
    function sensor:rear_clearance(t, own, strict_trust, spectator)
        if type(t)~='number' or t~=t or t==math.huge or t<0
            or not own or own.__deleted or not in_supported_mode() then
            return 'DENY','invalid-context'
        end
        local pm=Managers and Managers.player
        if not pm or type(pm.players)~='function' then return 'UNKNOWN','roster-unavailable' end
        local ok,players=pcall(pm.players,pm)
        if not ok or type(players)~='table' then return 'UNKNOWN','roster-unreadable' end
        local found_own=false
        for _,p in pairs(players) do if p==own and not p.__deleted then found_own=true end end
        if not found_own or not own.player_unit then return 'UNKNOWN','own-player-unconfirmed' end
        local src_ok,status=pcall(require,'scripts/utilities/attack/player_unit_status')
        if not src_ok or type(status)~='table' or type(status.is_dead)~='function' then
            return 'UNKNOWN','native-status-unavailable'
        end
        local function player_state(p)
            if not p.player_unit then return 'UNKNOWN' end
            if not ScriptUnit or type(ScriptUnit.has_extension)~='function' then return 'UNKNOWN' end
            local ext_ok,ude=pcall(ScriptUnit.has_extension,p.player_unit,'unit_data_system')
            if not ext_ok or not ude or type(ude.read_component)~='function' then return 'UNKNOWN' end
            local state_ok,cs=pcall(ude.read_component,ude,'character_state')
            if not state_ok or not cs or type(cs.state_name)~='string'
                or not native_state146[cs.state_name] then return 'UNKNOWN' end
            local dead_ok,dead=pcall(status.is_dead,cs)
            if not dead_ok then return 'UNKNOWN' end
            if dead==true then return 'DEAD' end
            -- Knocked-down is explicitly NOT dead; a valid, extant non-dead
            -- native character state may be alive/downed/disabled.
            return 'ALIVE'
        end
        if player_state(own)=='DEAD' then return 'DENY','own-dead' end
        if player_state(own)~='ALIVE' then return 'UNKNOWN','own-state-unknown' end
        local n=0
        for _,p in pairs(players) do
            if p~=own then
                if not p or p.__deleted or type(p.is_human_controlled)~='function' then
                    return 'UNKNOWN','roster-member-unclassified'
                end
                local human_ok,is_human=pcall(p.is_human_controlled,p)
                if not human_ok or type(is_human)~='boolean' then
                    return 'UNKNOWN','member-type-unknown'
                end
                if is_human then
                    n=n+1
                    if p._is_spectating==true or (type(p._game_state_object)=='table'
                        and p._game_state_object._spectated_player~=nil) then
                        local ok_trust,trusted=pcall(strict_trust,p)
                        if not ok_trust or trusted~=true then return 'DENY','untrusted-spectator' end
                    end
                    local state=player_state(p)
                    if state=='UNKNOWN' then return 'UNKNOWN','human-state-unknown' end
                    if state=='DEAD' then
                        if type(strict_trust)~='function' then return 'UNKNOWN','trust-unavailable' end
                        local ok_trust,trusted=pcall(strict_trust,p)
                        if not ok_trust or trusted==nil then return 'UNKNOWN','dead-trust-unknown' end
                        if trusted~=true then return 'DENY','untrusted-human-dead' end
                    end
                end
            end
        end
        if spectator and spectator.state==true then
            -- The existing spectator sensor is a veto, not positive evidence.
            return 'DENY','active-untrusted-spectator'
        end
        return 'ALLOW',n>0 and 'roster-verified' or 'solo-roster-verified'
    end
    return sensor
end
return M
