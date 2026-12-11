-- v4.6.7: independent, direct-entry enemy profiles. No auto-fire multipliers.
-- A read-only 3-degree safety cap is applied to the selected profile's FOV,
-- before the existing pellet-weapon bonus. No persisted profile is overwritten.
local M = {}

local function bounded(value, default, minimum, maximum)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then
        value = default
    end
    return math.min(maximum, math.max(minimum, value))
end

function M.select(normal_fov, normal_strength, normal_speed,
                  auto_fov, auto_strength, auto_speed, auto_enabled)
    if auto_enabled then
        return bounded(auto_fov, 6.0, 0.1, 18),
               bounded(auto_strength, 10, 0, 100),
               bounded(auto_speed, 720, 1, 720)
    end
    return bounded(normal_fov, 6, 0.1, 18),
           bounded(normal_strength, 10, 0, 100),
           bounded(normal_speed, 1080, 120, 3000)
end

function M.fov(profile_fov, pellet_bonus, safety_cap)
    local fov = bounded(profile_fov, 1.3, 0.1, 18)
    if type(safety_cap) == "number" and safety_cap > 0 then
        fov = math.min(fov, safety_cap)
    end
    return fov + bounded(pellet_bonus, 0, 0, 5)
end

-- These are already FINAL, user-entered values; never multiply them.
function M.correction(strength, speed)
    return bounded(strength, 10, 0, 100), bounded(speed, 1080, 120, 3000)
end

return M
