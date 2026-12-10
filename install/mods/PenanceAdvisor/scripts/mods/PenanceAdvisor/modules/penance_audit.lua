-- v4.7.4 - on-demand, READ ONLY audit of the penances exposed by the game.
-- /pa_pokuty_audit [all] prints details only to the local mod log.
-- No writes to achievements, loadouts, user files, progression or game backend.
local mod = get_mod("PenanceAdvisor")
mod.penance_audit = mod.penance_audit or {}
local API = mod.penance_audit
local pending = nil
local last_result = nil
local PER_FRAME = 24
local CLASSES = {"veteran", "zealot", "psyker", "ogryn", "adamant", "broker", "cryptic", "dauntless"}

local function invoke(object, name, ...)
    if object == nil then return nil end
    local ok, fn = pcall(function() return object[name] end)
    if not ok or type(fn) ~= "function" then return nil end
    local success, value = pcall(fn, object, ...)
    if success then return value end
    return nil
end

local function local_character()
    local manager = Managers and Managers.player
    if not manager or (type(manager._num_players) == "number" and manager._num_players <= 0) then
        return nil
    end
    -- Never invoke native local_player(1) as a fallback during startup.
    local player = invoke(manager, "local_player_safe", 1)
    if player and player.remote ~= true then return player end
    return nil
end

local function in_hub()
    local manager = Managers and Managers.state and Managers.state.game_mode
    return invoke(manager, "is_social_hub") == true or
        invoke(manager, "is_prologue_hub") == true
end

local function safe_app(name, ...)
    local app = mod.applicability
    local fn = app and app[name]
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    return ok and value or nil
end

local function note(message)
    mod:echo("Pokuty/audyt: " .. message)
end

function API.start(mode)
    if pending then
        note("skan już trwa; wynik będzie w lokalnym logu moda.")
        return false
    end
    if not in_hub() then
        note("uruchom skan w hubie, poza misją i Meat Grinderem.")
        return false
    end
    local player = local_character()
    local achievements = Managers and Managers.achievements
    local definitions = invoke(achievements, "achievement_definitions")
    if not player or type(definitions) ~= "table" or next(definitions) == nil then
        note("brak gotowego gracza lub natywnych definicji pokut.")
        return false
    end
    local identifiers = {}
    for id, def in pairs(definitions) do
        if type(def) == "table" then identifiers[#identifiers + 1] = id end
    end
    table.sort(identifiers, function(a,b) return tostring(a) < tostring(b) end)
    pending = {
        player = player, achievements = achievements, definitions = definitions,
        identifiers = identifiers, cursor = 1, verbose = tostring(mode or "") == "all",
        total = 0, open = 0, completed = 0, unknown = 0, setup = 0,
        unmapped = 0, by_class = {}, rows = {},
        phase = "scanning", report_cursor = 1,
    }
    mod:info("[Pokuty/AUDYT v4.7.4] read-only scan started; definitions=%d mode=%s",
        #identifiers, pending.verbose and "ALL" or "SETUP")
    return true
end

function API.update()
    local job = pending
    if not job then return end
    if not in_hub() or not local_character() or local_character() ~= job.player then
        pending = nil
        note("przerwano skan przy zmianie postaci lub opuszczeniu hubu.")
        return
    end
    if job.phase == "reporting" then
        local last = math.min(job.report_cursor + PER_FRAME - 1, #job.rows)
        for i = job.report_cursor, last do
            mod:info("[Pokuty/AUDYT] %s", job.rows[i])
        end
        job.report_cursor = last + 1
        if job.report_cursor <= #job.rows then return end
        for _, class in ipairs(CLASSES) do
            local s = job.by_class[class] or {total=0, open=0, setup=0, unmapped=0}
            mod:info("[Pokuty/AUDYT] class=%s total=%d open=%d setup=%d unmapped=%d",
                class, s.total, s.open, s.setup, s.unmapped)
        end
        local general = job.by_class.general or {total=0, open=0, setup=0, unmapped=0}
        mod:info("[Pokuty/AUDYT] class=general total=%d open=%d setup=%d unmapped=%d",
            general.total, general.open, general.setup, general.unmapped)
        last_result = {total=job.total, open=job.open, completed=job.completed,
            unknown=job.unknown, setup=job.setup, unmapped=job.unmapped,
            row_count=#job.rows, by_class=job.by_class}
        pending = nil
        note(string.format("zeskanowano %d definicji, otwarte %d, setup %d, nierozpoznane setupy %d. Szczegóły w lokalnym logu.",
            last_result.total, last_result.open, last_result.setup, last_result.unmapped))
        return
    end
    local limit = math.min(job.cursor + PER_FRAME - 1, #job.identifiers)
    for index = job.cursor, limit do
        local key = job.identifiers[index]
        local definition = job.definitions[key]
        local id = tostring(definition.id or key)
        local class = safe_app("archetype_for_definition", definition) or "general"
        local setup = safe_app("setup_requirement_for_definition", definition, class) or "ordinary"
        local nodes = safe_app("talent_node_ids_for_definition", definition, class)
        local mapped = type(nodes) == "table" and #nodes > 0
        local completed = invoke(job.achievements, "achievement_completed", job.player, id)
        local status = completed == true and "DONE" or (completed == false and "OPEN" or "UNKNOWN")
        local category = job.by_class[class]
        if not category then
            category = {total = 0, open = 0, setup = 0, unmapped = 0}
            job.by_class[class] = category
        end
        category.total = category.total + 1
        job.total = job.total + 1
        if completed == false then
            job.open = job.open + 1
            category.open = category.open + 1
        elseif completed == true then
            job.completed = job.completed + 1
        else
            job.unknown = job.unknown + 1
        end
        if setup ~= "ordinary" then
            job.setup = job.setup + 1
            category.setup = category.setup + 1
        end
        if setup == "unmapped" then
            job.unmapped = job.unmapped + 1
            category.unmapped = category.unmapped + 1
        end
        local execution = id == "veteran_2_no_missed_shots_empty_ammo"
            and "veteran_finisher" or "no_action_automation"
        local found_combat, combat = pcall(get_mod, "SmartCombatCore")
        if found_combat and combat and type(combat.smart_ability_penance_map_status) == "function" then
            local ok_link, link = pcall(combat.smart_ability_penance_map_status, id)
            if ok_link and type(link) == "table" then
                execution = link.supported and (link.direct_attempt
                    and "FG_DIRECT_OPPORTUNITY" or "FG_SUPPORTIVE_BUILD")
                    or "FG_NEEDS_SPECIAL_STRATEGY"
            end
        end
        local row = string.format("id=%s class=%s status=%s setup=%s talent_nodes=%d execution=%s",
            id, class, status, setup, mapped and #nodes or 0, execution)
        if job.verbose or (status == "OPEN" and setup ~= "ordinary") then
            job.rows[#job.rows + 1] = row
        end
    end
    job.cursor = limit + 1
    if job.cursor <= #job.identifiers then return end
    -- Reporting is also sliced across frames to avoid a sudden log spike.
    job.phase = "reporting"
    job.report_cursor = 1

end

function API.status()
    return {running = pending ~= nil,
        processed = pending and (pending.cursor - 1) or nil,
        total = pending and #pending.identifiers or (last_result and last_result.total),
        last = last_result}
end

mod:command("pa_pokuty_audit", "Lokalny audyt dostepnych pokut (argument: all dla pelnej listy)",
    function(mode) API.start(mode) end)
