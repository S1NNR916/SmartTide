-- HOTFIX46: pure, bounded camera-steering and restore decision helpers.
-- Engine-free Lua 5.1: tested offline; no global camera or input writes here.
local M = {}
local pi, abs, min, max = math.pi, math.abs, math.min, math.max
local function finite(x) return type(x)=="number" and x==x and x~=math.huge and x~=-math.huge end
M.finite=finite
function M.delta(from, to)
    if not finite(from) or not finite(to) then return nil end
    return (to-from+pi)%(2*pi)-pi
end
function M.step(yaw,pitch,aim_yaw,aim_pitch,seconds)
    local d=M.delta(yaw,aim_yaw)
    if not d or not (finite(pitch) and finite(aim_pitch)) then return nil end
    local dp=aim_pitch-pitch
    -- Total bounded correction (strict fail-closed, never spin player 180 degrees).
    if abs(d)>.295 or abs(dp)>.28 then return nil end
    local dt=finite(seconds) and max(.008,min(seconds,.06)) or .016
    local rate=2.9*dt
    local sy=max(-rate,min(rate,d))
    local sp=max(-rate,min(rate,dp))
    local next_yaw=yaw+sy
    local next_pitch=pitch+sp
    local ready=abs(d)<=.019 and abs(dp)<=.022
    return next_yaw,next_pitch,ready
end
function M.restore_decision(previous, current, safe, tries, now, deadline, last_edge, max_tries)
    if previous~="slot_primary" and previous~="slot_secondary" then return "cancel" end
    if current==previous then return "confirmed" end
    if not finite(now) or not finite(deadline) or now>deadline then return "expired" end
    if not safe then return "wait" end
    if current~="slot_primary" and current~="slot_secondary"
        and current~="slot_grenade_ability" then return "wait" end
    if (tries or 0)>=math.min(6,tonumber(max_tries) or 3) then return "wait" end
    if finite(last_edge) and now-last_edge<.36 then return "wait" end
    return "press",previous=="slot_primary" and "wield_1" or "wield_2"
end
return M
