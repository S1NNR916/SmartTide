-- Modpack 4.5.50. Pure policy + read-only native achievement snapshot.
-- Never requests a backend operation or modifies a statistic/achievement.
local M = {}
M.penance_specs = {
    {id="consecutive_headshots", stat="max_head_shot_in_a_row", target=20},
    {id="fast_headshot_3", stat="max_head_shot_kills_last_10_sec", target=15},
}
function M.strategy(profile)
    local mode=profile and profile.mode
    if not mode or mode.charged or mode.explosive
        or (mode.cadence~="single" and mode.cadence~="auto") then
        return "native"
    end
    if mode.family=="hitscan" or mode.family=="chain" then
        return "force_head"
    end
    if mode.family=="pellets" then
        -- Every pellet/flash/fire shot is evaluated as a WHOLE SALVO.
        return "native_pellet_salvo"
    end
    if mode.family=="single-shell" then
        -- A one-projectile slug can be very precise, but a compulsory head-only
        -- lock may be worse than a body kill/stagger against some armor.
        -- Let the native weakspot-vs-body damage/TTK selector decide per target.
        local shell=mode.shotshell
        if type(shell)=="table" and tonumber(shell.num_pellets)==1 then
            return "native_slug_weakspot"
        end
    end
    return "native"
end
function M.supports(profile)
    return M.strategy(profile)=="force_head"
end
function M.is_head(zone, natural_weakspot)
    return zone == "head" and natural_weakspot == true
end
function M.read_completion(manager, player)
    if not manager or not player or player.remote or type(player.local_player_id) ~= "function" then
        return false, "unknown-player"
    end
    -- Only Lua state belonging to the already cached local player is read. In
    -- particular, do not obtain a player through Network.peer_id during startup.
    local ok, all_complete, reason, consecutive, rapid = pcall(function()
        local id = player:local_player_id()
        local data = type(manager._players) == "table" and manager._players[id]
        local ready = manager.player_states and manager.player_states.ready
        if not data or ready == nil or data.state ~= ready or data.remote then
            return false, "unknown-loading"
        end
        local definitions = manager._definitions
        if type(definitions) ~= "table" or type(data.completed) ~= "table" then
            return false, "unknown-data"
        end
        local complete = {}
        for i, spec in ipairs(M.penance_specs) do
            local def = definitions[spec.id]
            -- A missing/changed runtime definition is not proof of completion.
            if type(def) ~= "table" or def.stat_name ~= spec.stat or def.target ~= spec.target then
                return false, "unknown-definition"
            end
            complete[i] = data.completed[spec.id] == true
        end
        return complete[1] and complete[2], (complete[1] and complete[2]) and "completed" or "incomplete",
            complete[1], complete[2]
    end)
    if not ok then return false, "unknown-api" end
    return all_complete, reason, consecutive, rapid
end
function M.new()
    local s = {stats={}}
    function s:reset()
        self.player, self.manager, self.data, self.until_t = nil, nil, nil, nil
        self.complete, self.reason, self.consecutive, self.rapid = nil, nil, nil, nil
        self.effective = false
        self.cached_reason = nil
    end
    function s:note(key) self.stats[key] = (self.stats[key] or 0) + 1 end
    function s:active(enabled, until_complete, manager, player, now)
        if enabled ~= true then self.effective=false; self.reason="off"; return false end
        if until_complete ~= true then self.effective=true; self.reason="always"; return true end
        local data = manager and manager._players
        now = tonumber(now) or 0
        if player ~= self.player or manager ~= self.manager or data ~= self.data
            or not self.until_t or now >= self.until_t or now < self.until_t - 0.5 then
            self.player, self.manager, self.data, self.until_t = player, manager, data, now+0.5
            self.complete, self.cached_reason, self.consecutive, self.rapid = M.read_completion(manager, player)
        end
        -- No local 15/20-shot counter: only a confirmed native completion of BOTH
        -- penances restores the normal trigger. Missing state keeps head-only ON.
        self.reason = self.cached_reason
        self.effective = self.complete ~= true
        return self.effective
    end
    s:reset()
    return s
end
return M
