-- HOTFIX146_21: Pure bounded 360 G camera step (no engine side effects).
-- The only caller with authority to write orientation is the existing
-- SmartAbilitiesActionCoordinator DefaultPlayerOrientation hook.
local M={}
local pi=math.pi
local function finite(n)
    return type(n)=='number' and n==n and math.abs(n)<math.huge
end
local function signed(a)
    return (a+pi)%(2*pi)-pi
end
-- Validate that the physically reachable orientation can reproduce the
-- source-verified ballistic pitch. Merely reaching a CLAMPED pitch is not
-- successful alignment with the original native trajectory.
function M.pitch_reachable(target_pitch,min_pitch,max_pitch,tolerance)
    if not finite(target_pitch) then return false end
    local low=finite(min_pitch) and min_pitch or -pi*.499
    local high=finite(max_pitch) and max_pitch or pi*.499
    if low>=high then return false end
    local tol=finite(tolerance) and math.max(0,math.min(.1,tolerance)) or .045
    local target=signed(target_pitch)
    return target>=low-tol and target<=high+tol
end
function M.step(yaw,pitch,target_yaw,target_pitch,dt,previous_speed,urgent,min_pitch,max_pitch)
    if not (finite(yaw) and finite(pitch) and finite(target_yaw)
        and finite(target_pitch) and finite(dt) and dt>=0 and dt<=2) then
        return nil,nil,nil,false,'INVALID_INPUT'
    end
    -- One bounded substep after a GC stall; never snap across a long frame.
    local time=math.min(dt,.05)
    local rate=math.rad(urgent and 3000 or 2400)
    local speed=math.min(rate,math.max(0,finite(previous_speed) and previous_speed or 0)
        +math.rad(24000)*time)
    local cap=speed*time
    local low=finite(min_pitch) and min_pitch or -pi*.499
    local high=finite(max_pitch) and max_pitch or pi*.499
    if low>=high then return nil,nil,nil,false,'INVALID_PITCH_CAP' end
    -- Unreachable pitch is clamped BEFORE alignment comparison. Previously
    -- auto-G timed out forever on a target above/below the native pitch cap.
    local legal_pitch=math.max(low,math.min(high,signed(target_pitch)))
    pitch=signed(pitch)
    local dy=signed(target_yaw-yaw)
    local dp=legal_pitch-pitch
    -- Bound the COMBINED yaw+pitch angular displacement, not each axis
    -- separately (two full caps would overrun the configured rate).
    local magnitude=math.sqrt(dy*dy+dp*dp)
    local factor=magnitude>0 and math.min(1,cap/magnitude) or 0
    local sy=dy*factor
    local sp=dp*factor
    local nyaw=(yaw+sy)%(2*pi)
    local npitch=math.max(low,math.min(high,pitch+sp))
    local ready=math.abs(signed(target_yaw-nyaw))<=.045
        and math.abs(legal_pitch-npitch)<=.045
    return nyaw,npitch%(2*pi),speed,ready,'VALID_STEP'
end
return M
