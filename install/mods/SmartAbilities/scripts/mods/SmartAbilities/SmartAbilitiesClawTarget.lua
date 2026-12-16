-- HOTFIX87: boss-only fallback point when the native weakspot cannot be hit.
-- Pure policy; all coordinates come from actual hit-zone actors and all
-- visibility/geometry decisions remain with the existing coordinator.
local M = {}
local fallback = {
    "torso", "center_mass", "upper_left_arm", "upper_right_arm",
    "lower_left_arm", "lower_right_arm", "upper_left_leg",
    "upper_right_leg", "lower_left_leg", "lower_right_leg",
}
M.boss_yaw_limit = 2.90
M.boss_pitch_limit = 1.55

function M.can_focus_boss(plan, enemy, ability)
    return plan ~= nil and enemy ~= nil and enemy.monster == true
        and type(enemy.distance) == "number" and enemy.distance >= .15
        and enemy.distance <= 3.4 and ability ~= nil and ability.ready == true
        and ability.active == false and type(ability.charges) == "number"
        and ability.charges >= 1
end

function M.fallback(breed, point_for, visible)
    if type(breed) ~= "table" or type(point_for) ~= "function"
        or type(visible) ~= "function" then return nil end
    local allowed = {}
    for _, item in ipairs(breed.hit_zones or {}) do
        if type(item) == "table" and type(item.name) == "string"
            and type(item.actors) == "table" and #item.actors > 0 then
            allowed[item.name] = true
        end
    end
    -- Prefer the highest native melee hit-zone multiplier among all actually
    -- reachable fallback actors. This is a *zone* ranking, not fabricated
    -- weapon damage; geometry is still checked separately before casting F.
    local mult = breed.hitzone_damage_multiplier
    mult = type(mult) == "table" and mult.melee or nil
    local best, best_value
    for i, zone in ipairs(fallback) do
        if allowed[zone] then
            local ok, point = pcall(point_for, zone)
            if ok and point then
                local vis_ok, shown = pcall(visible, point)
                if vis_ok and shown == true then
                    local native = type(mult) == "table" and mult[zone] or nil
                    local value = type(native) == "number" and native or 1
                    -- Ties keep the conservative torso-before-limb preference.
                    if not best or value > best_value then
                        best = {zone = zone, point = point, weakspot = false}
                        best_value = value
                    end
                end
            end
        end
    end
    return best
end
return M
