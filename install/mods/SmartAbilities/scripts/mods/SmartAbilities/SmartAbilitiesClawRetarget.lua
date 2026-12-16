-- HOTFIX143: conservative native-phase Chordclaw retarget policy.
-- Pure Lua 5.1. The caller owns the real camera and checks native hit zones,
-- actual enemy positions, static LOS and client-side safety before committing.
local M={}
local abs, min, max, pi = math.abs, math.min, math.max, math.pi
local function finite(v)
    return type(v)=='number' and v==v and v~=-math.huge and v~=math.huge
end
local function gap(a,b)
    if not finite(a) or not finite(b) then return nil end
    return abs((b-a+pi)%(2*pi)-pi)
end
-- Only observed native stab2/3 transitions have a new independent damage
-- window. No retarget mid-sweep/mid-lunge/after the scheduled hit frame.
-- Darktide 1.13.4: stab2/3 damage begins at t=0.075s; native action time
-- scales may shorten this, so leave 0.020s of conservative reserve.
function M.window(v,now)
    if type(v)~='table' or v.native_confirmed~=true
        or not finite(now) or not finite(v.native_phase_t) then return false,'unknown-native-phase' end
    local phase=v.native_phase
    if phase~='stab2' and phase~='stab3' then return false,'not-next-stab' end
    local seen=v.seen_stabs or {}
    if phase=='stab2' and not seen.stab1 then return false,'stab1-not-observed' end
    if phase=='stab3' and not seen.stab2 then return false,'stab2-not-observed' end
    if v.retarget_action==v.last_native_action
        or v.retarget_attempt_phase==v.last_native_action then
        return false,'already-checked-phase'
    end
    if now<v.native_phase_t then return false,'clock-before-native-phase' end
    local remaining,source
    local start=v.native_action_start_t
    local scale=v.native_time_scale
    local fixed_now=v.native_fixed_t
    if v.native_time_domain=='fixed' and v.native_sample_main_t==now
        and finite(fixed_now) and finite(start) and finite(scale) and scale>0 and scale<=8 then
        -- Native damage_window_start is 0.075 for stab2/stab3 in supplied
        -- 1.13.4 template. Read it from the actual equipped template when
        -- available, and fail closed on an observed past native hit frame.
        local hit_start=finite(v.native_hit_start) and v.native_hit_start or .075
        if fixed_now<start then return false,'native-clock-in-future' end
        local elapsed=(fixed_now-start)*scale
        local until_hit=(hit_start-elapsed)/scale
        -- Require time for camera steering AND the next input/frame step.
        -- A 20-FPS observation 50ms late may have NO useful window left.
        local dt=finite(v.frame_dt) and max(.004,min(.10,v.frame_dt)) or .016
        local reserve=max(.012,min(.05,dt*.80))
        remaining=until_hit-reserve
        source='native-action-start-time'
        if remaining<=0 then return false,'native-hit-window-expired' end
    else
        return false,'native-clock-unavailable'

    end
    -- This is an angular *feasibility bound*, not a claim of a real hit.
    return true, min(.26,4.8*remaining),source
end
function M.choose(v,now,candidates)
    local valid,cap=M.window(v,now)
    if not valid then return nil,cap end
    if type(candidates)~='table' then return nil,'missing-candidates' end
    local previous_yaw=finite(v.last_out_yaw) and v.last_out_yaw or v.yaw
    local previous_pitch=finite(v.last_out_pitch) and v.last_out_pitch or v.pitch
    local best,best_score
    for _,c in ipairs(candidates) do
        if c.unit and c.unit~=v.unit and c.alive==true and c.visible==true
            and c.forbidden~=true and finite(c.distance) and c.distance<=3.1
            and finite(c.fresh_age) and c.fresh_age>=0 and c.fresh_age<=.42
            and finite(c.yaw) and finite(c.pitch) then
            local dy=gap(previous_yaw,c.yaw)
            local dp=abs(previous_pitch-c.pitch)
            if dy and dy<=cap and dp<=cap
                and c.native_zone==true and c.native_los==true then
                -- Reward an urgent disabler/elite, but prefer achievable angle
                -- and reachable short distance to speculative overkill.
                local score=(c.disabler and 9 or 0)+(c.elite and 5 or 0)
                    -(dy+dp)*26-c.distance*1.5
                if not best or score>best_score then best,best_score=c,score end
            end
        end
    end
    return best,best and 'selected-native-next-stab' or 'no-reachable-next-stab-target'
end
function M.commit(v,c,now)
    if type(v)~='table' or type(c)~='table' or not c.unit then return false end
    -- Re-check the exact native phase and spatial evidence at commit.
    -- Prevent stale callers from bypassing an earlier failed selection.
    local winner=M.choose(v,now,{c})
    if winner~=c then return false end
    local old=v.unit
    v.unit=c.unit
    v.boss=c.boss==true
    v.yaw,v.pitch=c.yaw,c.pitch
    v.point=c.point
    v.zone=c.zone
    v.retarget_action=v.last_native_action
    v.retarget_count=(v.retarget_count or 0)+1
    v.retarget_previous=old
    v.retarget_last_t=now
    v.last_probe_t=nil
    return true
end
return M
