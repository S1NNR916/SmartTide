-- HOTFIX81: native-evidence, same-unit hit-zone handoff and bounded zone-to-zone steering.
-- Pure decisions only: never changes weapon spread, recoil, fire cadence, hitboxes, or game state.
local M={}
local function finite(v)
    return type(v)=='number' and v==v and v>-math.huge and v<math.huge
end
local function clamp(v,low,high)
    return math.max(low,math.min(high,v))
end
local function coverage(radius,distance,spread)
    local angular=math.atan(radius/math.max(.5,distance))
    if spread<=0 then return 1,angular end
    return clamp((angular/spread)^2,0,1),angular
end
local function pick_points(points)
    local head,body
    for _,p in ipairs(type(points)=='table' and points or {}) do
        if type(p)=='table' and finite(p.damage_estimate) and p.damage_estimate>0 then
            if p.hit_zone=='head' and (not head or p.damage_estimate>head.damage_estimate) then
                head=p
            elseif (p.hit_zone=='torso' or p.hit_zone=='chest' or p.hit_zone=='center_mass'
                or p.hit_zone=='stomach' or p.hit_zone=='abdomen')
                and (not body or p.damage_estimate>body.damage_estimate) then
                body=p
            end
        end
    end
    return head,body
end
function M.choose_zone(c,previous)
    if type(c)~='table' or not c.unit or not c.weapon or not finite(c.now)
        or not finite(c.distance) or c.distance<=0 or not finite(c.spread)
        or c.spread<0 or c.spread>.45 or c.urgent or c.force_head
        or c.family~='hitscan'
        or c.cadence~='auto' or c.manual_override then
        return nil,nil,'not_applicable'
    end
    local head,body=pick_points(c.points)
    if not head or not body then return nil,nil,'missing_verified_head_or_torso' end
    local h,hangle=coverage(.12,c.distance,c.spread)
    local b=coverage(.29,c.distance,c.spread)
    local hdps=head.damage_estimate*h
    local bdps=body.damage_estimate*b
    local old=type(previous)=='table' and previous or nil
    if old and (old.unit~=c.unit or old.weapon~=c.weapon
        or c.now<old.started or c.now>old.expires) then old=nil end
    if old then
        -- Hysteresis: hold the validated body destination briefly, then return
        -- to a validated head when native spread has actually recovered.
        local age=c.now-old.started
        if age>=.16 and c.spread<=hangle*1.10
            and hdps>=bdps*1.14 then
            return head,nil,'head_recovered81'
        end
        if age<.35 and c.spread>hangle*.70 and bdps>=hdps*.92 then
            return body,old,'body_handoff_hold81'
        end
        return nil,nil,'handoff_released81'
    end
    if type(c.best)=='table' and c.best.hit_zone~='head' then
        return nil,nil,'existing_destination_already_economical'
    end
    local prev=c.previous_target
    local shot=c.last_native_shot
    local shots=tonumber(c.shots)
    if type(prev)~='table' or prev.unit==nil or prev.unit==c.unit
        or prev.hit_zone~='head' or prev.weapon~=c.weapon
        or type(shot)~='table' or shot.unit~=prev.unit or shot.zone~='head'
        or not finite(shot.t) or c.now-shot.t<0 or c.now-shot.t>.50
        or shots==nil or shots<2 or c.firing~=true then
        return nil,nil,'no_recent_head_spray_switch'
    end
    -- Do not sacrifice a strong main-target breakpoint for a speculative body.
    if head.breakpoint_shots and body.breakpoint_shots
        and body.breakpoint_shots>head.breakpoint_shots then
        return nil,nil,'body_breakpoint_regression'
    end
    if c.spread<=hangle*1.20 or bdps<hdps*1.14 then
        return nil,nil,'head_still_economical'
    end
    local state={unit=c.unit,weapon=c.weapon,started=c.now,expires=c.now+.55}
    return body,state,'body_after_head_spray81'
end

-- This is a camera-rate limiter only when navigating between hit zones of
-- the SAME enemy, never a new-enemy FOV/assist cap and never a SmartMelee cap.
function M.zone_transition(c,prior)
    if type(c)~='table' or not c.unit or not c.zone or not finite(c.now)
        or c.objective or c.melee then return false,nil end
    local state=type(prior)=='table' and prior or nil
    if state and (state.unit~=c.unit or state.weapon~=c.weapon
        or state.to_zone~=c.zone or c.now<state.started
        or c.now>state.expires) then state=nil end
    local last=c.previous
    if last and last.unit==c.unit and last.zone~=c.zone
        and last.zone and last.weapon==c.weapon and finite(last.at)
        and c.now>=last.at and c.now-last.at<=.18 then
        state={unit=c.unit,weapon=c.weapon,from_zone=last.zone,
            to_zone=c.zone,started=c.now,expires=c.now+.85}
    end
    if c.arrived and state then return false,nil end
    return state~=nil,state
end
return M
