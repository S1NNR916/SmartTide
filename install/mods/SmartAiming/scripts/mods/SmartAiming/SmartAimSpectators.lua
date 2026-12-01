-- HOTFIX80: client-side, read-only remote-human spectator risk sensor.
-- The game's remote player objects do not expose their camera-follow stream.
-- Confirm native death states or a sustained joined human without a spawned pawn.
local M = {}
local SCAN_INTERVAL = 0.20
local MISSING_PAWN_DELAY = 0.85

local function valid_gameplay()
    local manager = Managers and Managers.state and Managers.state.game_mode
    if not manager or type(manager.game_mode_name) ~= 'function' then return false end
    local ok, mode = pcall(manager.game_mode_name, manager)
    return ok and type(mode) == 'string' and mode ~= 'hub'
        and mode ~= 'shooting_range' and mode ~= 'prologue'
end
local function human(player, own)
    if not player or player == own or player.__deleted
        or type(player.is_human_controlled) ~= 'function' then return false end
    local ok, value = pcall(player.is_human_controlled, player)
    return ok and value == true
end
local function confirmed_remote_observer(player)
    -- This metadata is not guaranteed to be replicated to remote clients.
    if player._is_spectating == true then return true, 'native_spectating_flag' end
    local state = player._game_state_object
    if type(state) == 'table' and state._spectated_player ~= nil then
        return true, 'native_spectated_target'
    end
    return false
end
local function native_dead_state(unit)
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension) ~= 'function' then
        return false
    end
    local ok, ext = pcall(ScriptUnit.has_extension, unit, 'unit_data_system')
    if not ok or not ext or type(ext.read_component) ~= 'function' then return false end
    local read, state = pcall(ext.read_component, ext, 'character_state')
    if not read or not state then return false end
    local fn = nil
    -- Use native statuses only; being downed is not a spectator.
    local okmod, status = pcall(require, 'scripts/utilities/attack/player_unit_status')
    if okmod and status then
        if type(status.is_dead) == 'function' then
            local good, dead = pcall(status.is_dead, state)
            if good and dead == true then return true end
        end
        if type(status.is_hogtied) == 'function' then
            local good, hogtied = pcall(status.is_hogtied, state)
            if good and hogtied == true then return true end
        end
    end
    return false
end
function M.new()
    local self = {joined={}, state=false, reason='-', count=0, next_scan=0,
        last_time=nil, last_own=nil}
    function self:reset()
        self.joined, self.state, self.reason, self.count = {}, false, '-', 0
        self.next_scan, self.last_time, self.last_own = 0, nil, nil
    end
    function self:active(t, own, confirmed_dead, is_trusted)
        if type(t) ~= 'number' or t ~= t or t < 0 or not own or own.__deleted
            or not valid_gameplay() then
            self:reset()
            return false
        end
        if (self.last_time and t < self.last_time - 0.05)
            or (self.last_own and self.last_own ~= own) then self:reset() end
        self.last_time, self.last_own = t, own
        if t < self.next_scan then return self.state end
        self.next_scan = t + SCAN_INTERVAL
        local pm = Managers and Managers.player
        if not pm or type(pm.players) ~= 'function' then self:reset(); return false end
        local ok, roster = pcall(pm.players, pm)
        if not ok or type(roster) ~= 'table' then self:reset(); return false end
        local own_present = false
        for _, p in pairs(roster) do if p == own then own_present = true; break end end
        if not own_present or not own.player_unit then self:reset(); return false end
        local seen, count, reason = {}, 0, nil
        for _, p in pairs(roster) do
            if human(p, own) and not seen[p] then
                seen[p] = true
                local detected, why = confirmed_remote_observer(p)
                if not detected and p.player_unit then
                    if native_dead_state(p.player_unit) then
                        detected, why = true, 'native_dead_or_hogtied'
                    end
                elseif not detected and p.player_unit == nil then
                    local since = self.joined[p]
                    if since == nil then since = t; self.joined[p] = t end
                    if t - since >= MISSING_PAWN_DELAY then
                        detected, why = true, 'joined_without_spawned_pawn'
                    end
                end
                if p.player_unit ~= nil then self.joined[p] = nil end
                local excluded = false
                if detected and type(is_trusted) == 'function' then
                    local ok_trust, result = pcall(is_trusted, p)
                    excluded = ok_trust and result == true
                end
                if detected and not excluded then count = count + 1; reason = reason or why end
            end
        end
        for p in pairs(self.joined) do
            if not seen[p] then self.joined[p] = nil end
        end
        if confirmed_dead == true then
            count = math.max(1, count)
            reason = reason or 'confirmed_human_teammate_dead'
        end
        self.state, self.count, self.reason = count > 0, count, reason or '-'
        return self.state
    end
    return self
end
return M
