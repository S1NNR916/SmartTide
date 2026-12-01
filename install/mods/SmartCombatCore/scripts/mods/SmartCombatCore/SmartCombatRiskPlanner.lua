-- Offense-biased risk policy; defense owns the actual BLOCK/DODGE decision.
-- Never grants attack legality or lowers native block confirmation requirements.
local M={}
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function risk_values(threat,duration)
    if type(threat)~='table' then return 0,0 end
    duration=clamp(tonumber(duration) or 0.4,0.05,4)
    local t=tonumber(threat.nearest)
    local urgency=0
    if t and t>0 then urgency=clamp((duration+0.20-t)/math.max(0.2,duration),0,1) end
    if threat.hard and threat.hard>0 then urgency=math.max(urgency,0.65) end
    if threat.imminent and threat.imminent>1 then urgency=math.max(urgency,0.90) end
    -- Small soft cost: high-value lethal offense is still preferred when safe.
    local penalty=urgency*0.075
    if threat.uncertain then penalty=math.min(penalty,0.035) end
    return penalty,urgency
end
function M.assess(threat, duration, context)
    if type(threat)~='table' then return {penalty=0,confidence='unknown',urgency=0} end
    local penalty,urgency=risk_values(threat,duration)
    return {penalty=penalty,urgency=urgency,
        confidence=threat.reliable and threat.reliable>0 and 'native-or-scratchpad' or 'heuristic',
        interrupt_priority=threat.imminent and threat.imminent>0 and threat.hard and threat.hard>0}
end
function M.adjust_score_only14617(base,threat,duration)
    base=tonumber(base)
    if not base then return nil end
    local penalty=risk_values(threat,duration)
    return base-math.abs(base)*penalty
end
function M.adjust_score(base, threat, duration, context)
    base=tonumber(base)
    if not base then return nil end
    local r=M.assess(threat,duration,context)
    return base-math.abs(base)*r.penalty,r
end
function M.guard_can_rejoin_attack(threat, native_ack, manual, scan_fresh)
    -- Advisory ONLY. The native min hold, impact guard and release grace still apply.
    return native_ack==true and manual~=true and scan_fresh==true
        and type(threat)=='table' and threat.clear==true
end
return M
