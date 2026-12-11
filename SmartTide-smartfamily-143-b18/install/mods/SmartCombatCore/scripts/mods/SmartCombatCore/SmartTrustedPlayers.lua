-- HOTFIX94 - static confirmed Steam/Account links, revocable trust and read-only chat status.
-- No chat commands, no roster buttons and no automatic friends scanning.
-- The same trusted check is shared by SmartAim, SmartPet and SafeRoute.
local M = {}
local MAX_ENTRIES = 64
local SETTING = "trusted_account_ids91"
local LINK_SETTING = "trusted_steam_account_links93"
-- HOTFIX106: coalesce repeated cross-mod reads within ~120 ms.
-- Explicit commands and writes always force a fresh settings read.
local SETTINGS_REFRESH_INTERVAL = 0.12
local STATIC_PATH = "SmartCombatCore/scripts/mods/SmartCombatCore/TrustedSteamIds"

local function normalize(value)
    if type(value) ~= "string" and type(value) ~= "number" then return nil end
    local id = tostring(value):match("^%s*(.-)%s*$")
    if not id or #id < 2 or #id > 128 or not id:match("^[%w_.:%-]+$")
        or id == "no_account_id" or id == "unknown" or id == "nil"
        or id == "none" or id == "null" then
        return nil
    end
    return id
end

local function normalize_steam(value)
    -- SteamID64 is a 64-bit integer: do NOT convert via Lua numbers/doubles.
    if type(value) ~= "string" then return nil end
    local s = value:match("^%s*(.-)%s*$")
    if not s or #s ~= 17 or not s:match("^7656%d+$") then return nil end
    return s
end

local function player_id(player)
    if not player or player.__deleted or type(player.account_id) ~= "function" then return nil end
    local ok, raw = pcall(player.account_id, player)
    return ok and normalize(raw) or nil
end

local function human(player)
    if not player or player.__deleted or type(player.is_human_controlled) ~= "function" then
        return false
    end
    local ok, result = pcall(player.is_human_controlled, player)
    return ok and result == true
end

local function player_name(player)
    if player and type(player.name) == "function" then
        local ok, name = pcall(player.name, player)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return "Gracz"
end

local function now()
    local tm = Managers and Managers.time
    if not (tm and tm.has_timer and tm.time) then return nil end
    local ok, has = pcall(tm.has_timer, tm, "gameplay")
    if not ok or not has then return nil end
    local good, t = pcall(tm.time, tm, "gameplay")
    return good and type(t) == "number" and t or nil
end

local function load_static(mod)
    if not (mod and type(mod.io_dofile) == "function") then return {} end
    local ok, cfg = pcall(mod.io_dofile, mod, STATIC_PATH)
    return ok and type(cfg) == "table" and cfg or {}
end

function M.new(mod, optional_static)
    local cfg = optional_static or load_static(mod)
    local self = {mod=mod, saved=nil, saved_links=nil, ids={}, linked={},
        link_sources={}, static_links={}, revision=0, steam_ids={},
        static_accounts={}, platform_cache={}, write_failed={}, settings_checked_at=nil}
    for _, value in ipairs(type(cfg.steam64_ids) == "table" and cfg.steam64_ids or {}) do
        local id = normalize_steam(value)
        if id then self.steam_ids[id] = true end
    end
    for _, value in ipairs(type(cfg.account_ids) == "table" and cfg.account_ids or {}) do
        local id = normalize(value)
        if id then self.static_accounts[id] = true end
    end
    for steam_raw, account_raw in pairs(type(cfg.steam_account_links) == "table"
        and cfg.steam_account_links or {}) do
        local steam, account = normalize_steam(steam_raw), normalize(account_raw)
        if steam and account and self.steam_ids[steam] then
            self.static_links[steam] = account
        end
    end
    local function read_setting(key)
        local ok, value = pcall(self.mod.get, self.mod, key)
        return ok and type(value) == "string" and value or ""
    end
    function self:reload(force)
        local t = now()
        if not force and t and self.settings_checked_at
            and t >= self.settings_checked_at
            and t - self.settings_checked_at < SETTINGS_REFRESH_INTERVAL then
            return
        end
        -- Fail open to re-reading settings when time is unavailable, clock
        -- rewinds or explicit commands force a refresh: no stale trust lock.
        self.settings_checked_at = t
        local saved = read_setting(SETTING)
        local links = read_setting(LINK_SETTING)
        if saved == self.saved and links == self.saved_links then return end
        self.saved = saved
        self.saved_links = links
        self.ids = {}
        for id in saved:gmatch("[^,]+") do
            local norm = normalize(id)
            if norm then self.ids[norm] = true end
        end
        -- Only a currently whitelisted SteamID may activate a learned link.
        -- Removing a SteamID from TrustedSteamIds.lua revokes its linked
        -- native account as well, without clearing older manually trusted IDs.
        self.linked = {}
        self.link_sources = {}
        local static_owned = {}
        -- Package-verified links win over stale DMF mappings. No account can
        -- steal another statically confirmed Steam identity by settings reuse.
        for steam, account in pairs(self.static_links) do
            self.linked[account] = steam
            self.link_sources[account] = "confirmed-log-in-package"
            static_owned[steam] = account
        end
        for token in links:gmatch("[^,]+") do
            local steam, account = token:match("^(%d+)=(.+)$")
            steam = normalize_steam(steam)
            account = normalize(account)
            if steam and account and self.steam_ids[steam]
                and (not static_owned[steam] or static_owned[steam] == account)
                and (not self.linked[account] or self.linked[account] == steam) then
                if not self.linked[account] then
                    self.linked[account] = steam
                    self.link_sources[account] = "verified-dmf-save"
                end
            end
        end
        self.revision = self.revision + 1
    end
    function self:remember_mapping(account_id, steam_id)
        local account, steam = normalize(account_id), normalize_steam(steam_id)
        if not account or not steam or not self.steam_ids[steam] then return false end
        self:reload(true)
        if self.linked[account] == steam then return true end
        if self.write_failed[account] then return false end
        -- Store a separate verified SteamID=AccountID association, rather
        -- than promoting it into the permanent manual Account ID whitelist.
        -- This keeps trust reversible by editing the static Steam list.
        local entries = {}
        for previous_account, previous_steam in pairs(self.linked) do
            if previous_account ~= account and previous_steam ~= steam then
                entries[#entries + 1] = previous_steam .. "=" .. previous_account
            end
        end
        if #entries >= MAX_ENTRIES then
            self.write_failed[account] = true
            return false
        end
        entries[#entries + 1] = steam .. "=" .. account
        table.sort(entries)
        local serialized = table.concat(entries, ",")
        local ok, result = pcall(self.mod.set, self.mod, LINK_SETTING, serialized)
        if not ok or result == false then
            self.write_failed[account] = true
            return false
        end
        self.saved_links = nil
        self:reload(true)
        -- DMF saves its settings file on menu close, state change or reload.
        return self.linked[account] == steam
    end
    function self:platform_is_trusted(account_id)
        if not next(self.steam_ids) then return false end
        local record = self.platform_cache[account_id]
        if record and record.trusted then return true end
        local t = now()
        if record then
            if t and record.next_at and t < record.next_at then return false end
            if not t and record.cooldown and record.cooldown > 0 then
                record.cooldown = record.cooldown - 1
                return false
            end
        end
        local social = Managers and Managers.data_service and Managers.data_service.social
        local info = record and record.info
        if not info and social and type(social.get_player_info_by_account_id) == "function" then
            -- One cached native lookup per account, never fetch_friends/network.
            local ok, result = pcall(social.get_player_info_by_account_id, social, account_id)
            if ok then info = result end
        end
        local matched, matched_steam = false, nil
        if info and type(info.platform) == "function" and type(info.platform_user_id) == "function" then
            local ok_p, platform = pcall(info.platform, info)
            local ok_id, raw = pcall(info.platform_user_id, info)
            local sid = ok_id and normalize_steam(raw) or nil
            matched = ok_p and type(platform) == "string" and platform:lower() == "steam"
                and sid ~= nil and self.steam_ids[sid] == true
            if matched then matched_steam = sid end
        end
        self.platform_cache[account_id] = {
            trusted = matched,
            info = info,
            next_at = t and t + 8 or nil,
            cooldown = t and 0 or 128,
        }
        if matched and matched_steam then
            -- Exactly one persistent write after a verified native match.
            -- It never fetches friends and never calls the Steam Web API.
            self:remember_mapping(account_id, matched_steam)
        end
        return matched
    end
    function self:is_trusted(player)
        if not human(player) then return false end
        local id = player_id(player)
        if not id then return false end
        self:reload()
        if self.ids[id] or self.static_accounts[id] then return true end
        if self.linked[id] and self.steam_ids[self.linked[id]] then return true end
        return self:platform_is_trusted(id)
    end
    -- HOTFIX146 rear360: strictly read-only verdict, never remember a new
    -- Steam/account mapping while deciding a camera acquisition.
    function self:is_trusted_readonly(player)
        if not human(player) then return nil end
        local id=player_id(player)
        if not id then return nil end
        self:reload()
        if self.ids[id] or self.static_accounts[id] then return true end
        if self.linked[id] and self.steam_ids[self.linked[id]] then return true end
        local cached=self.platform_cache[id]
        local info=cached and cached.info
        if not info then
            local social=Managers and Managers.data_service and Managers.data_service.social
            if social and type(social.get_player_info_by_account_id)=='function' then
                local ok,result=pcall(social.get_player_info_by_account_id,social,id)
                if ok then info=result end
            end
        end
        if info and type(info.platform)=='function' and type(info.platform_user_id)=='function' then
            local ok_platform,platform=pcall(info.platform,info)
            local ok_id,raw=pcall(info.platform_user_id,info)
            if ok_platform and type(platform)=='string' and platform:lower()=='steam'
                and ok_id then
                local sid=normalize_steam(raw)
                if sid then return self.steam_ids[sid]==true end
            end
        end
        return nil
    end
    function self:rank(player, own)
        if not player then return 0 end
        if own and (player == own or (player_id(own) and player_id(own) == player_id(player))) then
            return 3
        end
        if self:is_trusted(player) then return 2 end
        return 1
    end
    -- Legacy API for persisted native Account IDs; no UI/commands call this.
    function self:change(player, explicit)
        if not human(player) then return false, "Gracz nie jest czlowiekiem." end
        local id = player_id(player)
        if not id then return false, "Brak Darktide Account ID." end
        self:reload(true)
        local enabled = explicit
        if enabled == nil then enabled = not self.ids[id] end
        local all, count = {}, 0
        for key, value in pairs(self.ids) do
            if value and key ~= id then all[#all + 1] = key; count = count + 1 end
        end
        if enabled then
            if count >= MAX_ENTRIES then return false, "Lista ma maksymalnie 64 konta." end
            all[#all + 1] = id
        end
        table.sort(all)
        local ok, err = pcall(self.mod.set, self.mod, SETTING, table.concat(all, ","))
        if not ok then return false, "Blad zapisu: " .. tostring(err) end
        self.saved = nil
        self:reload(true)
        return true, (enabled and "Dodano: " or "Usunieto: ") .. player_name(player)
    end
    -- Never discovers friends, changes settings or writes links. Both commands
    -- intentionally report the SOURCE of a match: package or previously saved.
    function self:status_lines()
        self:reload(true)
        local lines = {"=== SMARTTRUST HOTFIX94 (READ ONLY) ==="}
        local sorted = {}
        for steam in pairs(self.steam_ids) do sorted[#sorted + 1] = steam end
        table.sort(sorted)
        for _, steam in ipairs(sorted) do
            local account, source
            for native, linked_steam in pairs(self.linked) do
                if linked_steam == steam then
                    account = native
                    source = self.link_sources[native]
                    break
                end
            end
            lines[#lines + 1] = "SteamID64=" .. steam ..
                " | DarktideID=" .. (account or "UNKNOWN") ..
                " | source=" .. (source or "NOT-YET-VERIFIED")
        end
        return lines
    end
    function self:team_lines()
        self:reload(true)
        local lines = {"=== SMARTTRUST TEAM (READ ONLY) ==="}
        local pm = Managers and Managers.player
        if not pm or type(pm.players) ~= "function" then
            lines[#lines + 1] = "Brak natywnej listy graczy (poza misja?)"
            return lines
        end
        local ok, players = pcall(pm.players, pm)
        if not ok or type(players) ~= "table" then
            lines[#lines + 1] = "Nie mozna odczytac listy graczy"
            return lines
        end
        local entries = {}
        for _, player in pairs(players) do
            if human(player) then
                local id = player_id(player)
                local verified = id and (self.ids[id] or self.static_accounts[id]
                    or (self.linked[id] and self.steam_ids[self.linked[id]]))
                entries[#entries + 1] = player_name(player) ..
                    " | DarktideID=" .. (id or "UNKNOWN") ..
                    " | whitelist=" .. (verified and "YES" or "NO")
            end
        end
        table.sort(entries)
        if #entries == 0 then lines[#lines + 1] = "Brak graczy w natywnej liscie" end
        for _, line in ipairs(entries) do lines[#lines + 1] = line end
        return lines
    end
    function self:count()
        self:reload(true)
        local seen = {}
        for id in pairs(self.ids) do seen["account:" .. id] = true end
        for id in pairs(self.static_accounts) do seen["account:" .. id] = true end
        for id in pairs(self.steam_ids) do seen["steam:" .. id] = true end
        local n = 0
        for _ in pairs(seen) do n = n + 1 end
        return n
    end
    return self
end

function M.install(mod)
    local registry = M.new(mod)
    mod.trusted_players91 = registry
    -- A single read-only chat command with no team-slot or mutation actions.
    if type(mod.command) == "function" and type(mod.echo) == "function" then
        mod:command("smarttrust", "READ ONLY: /smarttrust status | /smarttrust team", function(arg)
            local mode = type(arg) == "string" and arg:match("^%s*(%S+)") or "status"
            local lines = mode == "team" and registry:team_lines() or registry:status_lines()
            for _, line in ipairs(lines) do mod:echo("%s", line) end
        end)
    end
    return registry
end
M.normalize = normalize
M.normalize_steam = normalize_steam
M.player_id = player_id
return M
