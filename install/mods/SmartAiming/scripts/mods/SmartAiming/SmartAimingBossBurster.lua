-- HOTFIX97: no changes to native game state. A boss shield is not an HP target.
local M={}
local function call(obj,method,...)
    if not obj or type(obj[method])~="function" then return nil end
    local ok,result=pcall(obj[method],obj,...)
    return ok and result or nil
end
local function root(unit)
    if not unit then return nil end
    local valid,position=pcall(function() return POSITION_LOOKUP and POSITION_LOOKUP[unit] end)
    if valid and position then return position end
    local ok,pos=pcall(Unit.world_position,unit,1)
    return ok and pos or nil
end
-- HOTFIX101: an active shield is a target, not proof of immunity.
-- In 1.13.4 the captain_void_shield actor has native hit zones and void_shield
-- toughness armor; only is_toughness_invulnerable protects that bar from damage.
local function extension(unit, system)
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension) ~= "function" then return nil end
    local ok, value = pcall(ScriptUnit.has_extension, unit, system)
    return ok and value or nil
end
local function finite(v)
    return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local function shield_exists(template, breed)
    if type(template) == "table" and type(template.linked_actor) == "string"
        and template.linked_actor ~= "" then return true end
    return type(breed) == "table" and breed.toughness_armor_type ~= nil
        and type(breed.toughness_template) == "table"
end
-- Pure, separately unit-testable classification. A missing network field is
-- NOT evidence that a destructible shield is invulnerable.
function M.classify101(percent, toughness_invulnerable, health_invulnerable, has_shield)
    local active = has_shield == true and finite(percent) and percent > 0.005
    if active then
        if toughness_invulnerable == true then return "invulnerable" end
        return "damageable_shield"
    end
    if health_invulnerable == true then return "invulnerable" end
    -- The replicated flag describes the toughness bar, NOT HP. If the bar is
    -- depleted and HP is vulnerable, the boss is a legitimate target.
    if toughness_invulnerable == true and (not finite(percent) or percent > 0.005) then
        return "invulnerable"
    end
    return "vulnerable"
end
local function net_toughness_invulnerable(unit, breed)
    if type(breed) ~= "table" or breed.can_have_invulnerable_toughness ~= true then return nil end
    local state = Managers and Managers.state
    local gs = state and state.game_session
    local spawner = state and state.unit_spawner
    local session = call(gs, "game_session")
    local oid = call(spawner, "game_object_id", unit)
    if not session or oid == nil or not GameSession
        or type(GameSession.game_object_field) ~= "function" then return nil end
    local ok, value = pcall(GameSession.game_object_field, session, oid, "is_toughness_invulnerable")
    if ok and type(value) == "boolean" then return value end
    return nil
end
function M.inspect101(unit, breed)
    if not unit then return "vulnerable" end
    local tough = extension(unit, "toughness_system")
    local health = extension(unit, "health_system")
    local template = call(tough, "toughness_templates") or (breed and breed.toughness_template)
    local percentage = call(tough, "current_toughness_percent")
    return M.classify101(percentage, net_toughness_invulnerable(unit, breed),
        call(health, "is_invulnerable"), shield_exists(template, breed))
end
function M.boss_blocked(unit, breed)
    -- Used by all regular enemy acquisition paths: explicit HP immunity also
    -- excludes non-boss enemies, while shielded captains remain shootable.
    return M.inspect101(unit, breed) == "invulnerable"
end
function M.shield_damageable(unit, breed)
    -- Only the real captain shield hit zone (not generic shield/wall actors)
    -- is admitted, and only while the native shield bar is still destructible.
    return M.inspect101(unit, breed) == "damageable_shield"
end
function M.burster_safe(unit,owner)
    local p=root(unit)
    if not p then return false end
    local own=root(owner)
    if not own then return false end
    if Vector3.distance(p,own)<10 then return false end
    local player_mgr=Managers and Managers.player
    local players=player_mgr and call(player_mgr,"players")
    if type(players)~="table" then return false end
    for _,player in pairs(players) do
        local ally=player and player.player_unit
        if ally and ally~=owner and ALIVE[ally] then
            local pos=root(ally)
            if not pos or Vector3.distance(p,pos)<10 then return false end
        end
    end
    return true
end
return M
