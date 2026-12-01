-- SmartMelee / Hive Scum Dual Shivs: pure Lua 5.1 camera/charge rules.
-- Does not access the engine or change game state.
local M = {}
local pi = math.pi
local cos, sin, acos, abs = math.cos, math.sin, math.acos, math.abs
local function finite(x)
    return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end
local function clamp(x, lo, hi)
    return math.min(hi, math.max(lo, x))
end
M.MAX_DEG = 10
M.KEEP_DEG = 5
M.MAX_RAD = math.rad(M.MAX_DEG)
M.KEEP_RAD = math.rad(M.KEEP_DEG)
M.FIRE_TIME = 0.2
M.MIN_DISTANCE = 3.25
M.MAX_DISTANCE = 19
M.COOLDOWN = 1.25

function M.angle(yaw1, pitch1, yaw2, pitch2)
    if not (finite(yaw1) and finite(pitch1) and finite(yaw2) and finite(pitch2)) then
        return math.huge
    end
    -- True 3D angular separation. Separate yaw and pitch bounds are NOT sufficient.
    local dot = sin(pitch1) * sin(pitch2)
        + cos(pitch1) * cos(pitch2) * cos(yaw1 - yaw2)
    return acos(clamp(dot, -1, 1))
end

function M.bearing(dx, dy, dz)
    if not (finite(dx) and finite(dy) and finite(dz)) then return nil end
    local dist = math.sqrt(dx*dx + dy*dy + dz*dz)
    if dist < 0.05 then return nil end
    local yaw
    if math.atan2 then
        yaw = math.atan2(-dx, dy)
    elseif dy > 0 then
        yaw = math.atan(-dx / dy)
    elseif dy < 0 then
        yaw = math.atan(-dx / dy) + (-dx < 0 and -pi or pi)
    elseif dx > 0 then
        yaw = -pi/2
    else
        yaw = pi/2
    end
    local pitch = math.asin(clamp(dz / dist, -1, 1))
    return yaw, pitch, dist
end

function M.should_restore(angle)
    return finite(angle) and angle > M.KEEP_RAD + 1e-8
end

function M.camera_policy(current_yaw, current_pitch, aim_yaw, aim_pitch, anchor_yaw, anchor_pitch)
    local delta = M.angle(current_yaw, current_pitch, aim_yaw, aim_pitch)
    if delta > M.MAX_RAD + 1e-8 then return false, false, delta, "over-10" end
    local restore = M.should_restore(delta)
    if not restore and anchor_yaw ~= nil and anchor_pitch ~= nil then
        -- Never accumulate multiple <=5 degree camera shifts without human look input.
        if M.angle(anchor_yaw, anchor_pitch, aim_yaw, aim_pitch) > M.KEEP_RAD + 1e-8 then
            return false, false, delta, "micro-drift"
        end
    end
    return true, restore, delta, nil
end

function M.spend_allowed(charges, tags, distance, active_daemonhost)
    charges = tonumber(charges)
    if not charges or charges < 1 or type(tags) ~= "table"
        or not finite(distance) or distance < M.MIN_DISTANCE or distance > M.MAX_DISTANCE then
        return false
    end
    if ((tags.witch == true or tags.daemonhost == true) and active_daemonhost ~= true) or tags.poxburster == true then return false end
    local boss = tags.monster == true or tags.captain == true
        or tags.cultist_captain == true or active_daemonhost == true
    local special = tags.special == true or tags.disabler == true
    local elite = tags.elite == true or tags.ogryn == true
    if not (boss or special or elite) then return false end
    if charges > 1 then return true end
    -- The final shiv is reserved unless there is a near-term, high-value emergency.
    return (tags.disabler == true and distance <= 12)
        or (special and distance <= 8)
        or (boss and distance <= 9)
end

function M.priority(tags, distance, angle, active_daemonhost)
    local score = (tags.disabler and 115 or 0)
        + (tags.special and 90 or 0)
        + (tags.elite and 72 or 0)
        + (tags.monster and 105 or 0)
        + ((tags.captain or tags.cultist_captain) and 105 or 0)
        + (tags.ogryn and 69 or 0)
    return score + (active_daemonhost and 350 or 0) - distance * 0.75 - math.deg(angle) * 0.55
end

function M.release_after(fire_time, time_scale)
    local ft = finite(fire_time) and fire_time or M.FIRE_TIME
    local scale = finite(time_scale) and clamp(time_scale, 0.25, 3) or 1
    -- Conservative: ACK is only observed after native start, not at its exact timestamp.
    return clamp(ft / scale + 0.055, 0.12, 0.86)
end

function M.look_moved(v, name)
    if v == nil then return false end
    local eps = type(name) == "string" and name:find("controller", 1, true) and 0.015 or 0.0001
    if finite(v) then return abs(v) > eps end
    if type(v) ~= "table" and type(v) ~= "userdata" then return false end
    local ok, x, y, z = pcall(function()
        return tonumber(v.x) or 0, tonumber(v.y) or 0, tonumber(v.z) or 0
    end)
    return ok and abs(x) + abs(y) + abs(z) > eps
end

return M
