-- v4.7.9: bounded, optional penance-only aim transaction decisions.
-- Pure Lua 5.1; no engine globals, input injection, or camera/world writes.
local M = {}
local pi = math.pi
local abs, sqrt = math.abs, math.sqrt
local function finite(x)
    return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end
M.finite = finite

-- Only genuinely directional attacks/placements benefit from retargeting.
-- Shouts, stances, taunts, relics, syringes, global buffs and Purgator NEVER do.
local TARGETED = {
    frag=true, krak=true, rock=true, big_frag=true, stun=true, flash=true,
    fire=true, tox=true, arc=true, mine=true, smoke=true, quick_flash=true,
    item_assail=true, item_brain=true, item_chain=true, item_missile=true,
    item_shield=true, claw=true, charge=true, target_dash=true, ogryn_charge=true,
}
function M.eligible(plan, setting)
    if setting == false or type(plan) ~= "table" or not plan.penance_id
        or not plan.target or type(plan.def) ~= "table" then return false end
    local def = plan.def
    -- Cast-related geometry is re-validated by the native adapter after turning.
    return def.throwable == true or def.quick == true or TARGETED[def.kind] == true
end
function M.bearing(eye, target, z_offset)
    if type(eye) ~= "table" or type(target) ~= "table" then return nil end
    local x,y,z = target.x-eye.x, target.y-eye.y, target.z-eye.z+(z_offset or 0)
    if not (finite(x) and finite(y) and finite(z)) then return nil end
    local dist = sqrt(x*x+y*y+z*z)
    if dist < .2 or dist > 72 then return nil end
    -- Native Darktide exposes math.atan2. Keep a correct Lua 5.1 fallback
    -- instead of math.atan(x, y), whose second argument is ignored by Lua 5.1.
    local yaw
    if math.atan2 then
        yaw = math.atan2(-x,y)
    elseif y > 0 then
        yaw = math.atan(-x/y)
    elseif y < 0 then
        yaw = math.atan(-x/y) + (-x < 0 and -pi or pi)
    elseif x > 0 then
        yaw = -pi/2
    else
        yaw = pi/2
    end
    local pitch = math.asin(math.max(-1,math.min(1,z/dist)))
    return yaw, pitch, dist
end
function M.angle_gap(a,b)
    if not (finite(a) and finite(b)) then return math.huge end
    local d=(a-b)%(2*pi)
    if d>pi then d=d-2*pi end
    return abs(d)
end
function M.within(current_yaw,current_pitch,aim_yaw,aim_pitch,max_angle)
    if not (finite(current_yaw) and finite(current_pitch)
        and finite(aim_yaw) and finite(aim_pitch) and finite(max_angle)) then return false end
    return M.angle_gap(current_yaw,aim_yaw) <= max_angle
        and M.angle_gap(current_pitch,aim_pitch) <= .95
end
-- Automatic throw search and final alignment have distinct contracts.
-- The native orientation owner still checks its actual min/max pitch.
function M.throw_envelope(current_yaw,current_pitch,aim_yaw,aim_pitch,max_angle)
    return finite(current_yaw) and finite(current_pitch) and finite(aim_yaw)
        and finite(aim_pitch) and finite(max_angle)
        and M.angle_gap(aim_pitch,0)<=pi/2 and M.angle_gap(current_yaw,aim_yaw)<=max_angle
end
function M.aligned(current_yaw,current_pitch,aim_yaw,aim_pitch,tolerance)
    return finite(current_pitch) and finite(aim_pitch) and finite(tolerance)
        and M.angle_gap(current_yaw,aim_yaw)<=tolerance
        and M.angle_gap(current_pitch,aim_pitch)<=tolerance
end
-- Deterministic ordered throw pitch probes. Max ONE costly physics validation per frame.
-- Pitch in radians; negative angles are only considered for very nearby groups.
M.throw_pitches = { .10,.20,.30,.40,.50,.60,.70,.80,.90,1.00,1.10,1.20,0,-.10 }
function M.input_moved(v, action)
    if v == nil then return false end
    local epsilon = type(action)=="string" and action:find("controller",1,true) and .015 or .0001
    if type(v) == "number" then return finite(v) and abs(v)>epsilon end
    -- HumanInputHandler input shapes vary across device/action families.
    -- Booleans and missing vectors must not crash the entire SmartAbilities
    -- hook; native physical edges are still observed by the normal input owner.
    local ok,x,y=pcall(function() return v.x,v.y end)
    return ok and finite(x) and finite(y) and abs(x)+abs(y)>epsilon
end
function M.restore_allowed(snapshot_seq,actual_seq)
    return type(snapshot_seq)=="number" and snapshot_seq == actual_seq
end
function M.is_penance_live(adapter, id)
    if type(adapter) ~= "function" or type(id) ~= "string" then return false end
    local ok, value = pcall(adapter,id)
    return ok and value == true
end
return M
