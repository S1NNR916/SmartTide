-- Adaptive tracking on ALREADY-ADMITTED targets. Only changes the speed of an
-- existing bounded correction; no predicted new aim point, new LOS or trigger.
local M={}
local function finite(x)
    x=tonumber(x)
    return x and x==x and x~=math.huge and x~=-math.huge and x or nil
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
function M.new()
    local state=setmetatable({},{__mode='k'})
    local api={}
    local follow=nil
    local counters={frames=0,feedforward=0,lead_veto=0,resets=0,saturated=0,arrival=0}
    local function wrap(a) return (a+math.pi)%(2*math.pi)-math.pi end
    local function length(x,y) return math.sqrt(x*x+y*y) end
    local function bound(x,y,limit)
        local n=length(x,y)
        if n>limit and n>0 then local r=limit/n;return x*r,y*r,true end
        return x,y,false
    end
    function api:adjust(target,dy,dp,dt,now)
        if not target or (target.objective and not target.corruptor) or target.smart_melee or not target.unit then return 1,1,'not-applicable' end
        dy=finite(dy);dp=finite(dp);dt=finite(dt);now=finite(now)
        if not dy or not dp or not dt or not now or dt<=0 or dt>0.08 then return 1,1,'invalid-frame' end
        local err=math.sqrt(dy*dy+dp*dp)
        local slot=state[target.unit]
        if not slot or now-(slot.t or 0)>0.20 or now-(slot.t or 0)<=0 then
            state[target.unit]={t=now,dy=dy,dp=dp,err=err,v=0,flips=0}
            return 1,1,'fresh-target'
        end
        local age=now-slot.t
        local prev_err=slot.err
        local delta=clamp(age,0.005,0.08)
        local radial_speed=(err-prev_err)/delta
        -- A reversal across both sides of target with persistent error is an
        -- observable overshoot proxy, not proof of a missed shot.
        local flip=(slot.dy*dy<0 and math.abs(dy)>0.0035 and math.abs(slot.dy)>0.0035)
            or (slot.dp*dp<0 and math.abs(dp)>0.0035 and math.abs(slot.dp)>0.0035)
        if flip and err>=prev_err*0.62 then slot.flips=math.min(4,slot.flips+1)
        else slot.flips=math.max(0,slot.flips-0.12) end
        slot.v=slot.v*0.72+radial_speed*0.28
        local speed, strength=1,1
        if slot.flips>=1 then
            speed=clamp(1-0.12*slot.flips,0.78,1)
            strength=clamp(1-0.07*slot.flips,0.82,1)
        elseif slot.v>=0.003 and err>0.009 then
            -- Undertracking: target error growing while controller is moving.
            speed=clamp(1+slot.v*0.45,1,1.15)
            strength=clamp(1+slot.v*0.15,1,1.06)
        elseif slot.v<0 and err<0.01 then
            speed=0.90 -- arrival damping / avoid repeated sign changes
        end
        slot.dy,slot.dp,slot.err,slot.t=dy,dp,err,now
        return speed,strength,slot.flips>=1 and 'overshoot-damping' or
            (speed>1 and 'undertrack-assist' or 'steady')
    end

    -- Relative line-of-sight feed-forward, not blind world-space projectile lead.
    -- Uses fresh target angles (target AND player movement), never previous mouse
    -- correction as target velocity. Prediction must stay on a currently verified
    -- target/zone; current native fire-ray validation remains the only fire gate.
    -- HOTFIX55 AIMSTEP V2 (integrated).
    -- Same public interface and admission / native-fire authority as HOTFIX54.
    -- A vector step is preferable to per-axis sign clipping: it is always
    -- collinear with the accepted goal and bounded by speed, distance and a
    -- distance-aware braking envelope. An emergency stop is allowed when the
    -- target reverses faster than the configured acceleration can follow.
    function api:step(target,dy,dp,desired_yaw,desired_pitch,dt,now,options)
        options=options or {}
        if not target or not target.unit or (target.objective and not target.corruptor)
            or (target.smart_melee and options.melee_guarded~=true) then return 0,0,'not-applicable' end
        dy,dp,dt,now=finite(dy),finite(dp),finite(dt),finite(now)
        desired_yaw,desired_pitch=finite(desired_yaw),finite(desired_pitch)
        if not dy or not dp or not dt or not now or not desired_yaw or not desired_pitch
            or dt<=0 or dt>.08 then
            follow=nil;counters.resets=counters.resets+1;return 0,0,'invalid-frame'
        end
        local zone=tostring(target.hit_zone or target.node_name or 'unknown')
        local mode=options.mode_key or target.tracking_mode146 or target.template_name
        local st=follow
        local aggressive=options.aggressive_profile=='rage' or options.aggressive_profile=='semi_rage'
        -- The runtime already grants 0.48s to a real defensive preemption.
        -- A shorter controller TTL reset that identity after the owner had
        -- preserved it. Only retain identity: an age >0.14s below resets ALL
        -- stale velocity; current LOS/owner/fire gates still live in caller.
        local fresh=not st or st.unit~=target.unit or st.mode~=mode or now-st.t>(aggressive and .48 or .12) or now<=st.t
        if not fresh and st.zone~=zone then
            -- Do not throw away valid per-unit angular velocity when the same
            -- enemy's torso/head node changes. Lead is temporarily revalidated.
            st.zone=zone;st.n=0
            st.vy,st.vp,st.uy,st.up=0,0,0,0
            st.raw_vy,st.raw_vp,st.curvature=nil,nil,nil
            counters.zone_transitions=(counters.zone_transitions or 0)+1
        end
        if fresh then
            st={unit=target.unit,zone=zone,mode=mode,t=now,y=desired_yaw,p=desired_pitch,vy=0,vp=0,uy=0,up=0,n=0}
            follow=st;counters.resets=counters.resets+1
        else
            local age=now-st.t
            if aggressive and age>.14 then
                -- A short Defense preemption should retain the SAME target
                -- identity, but not stale velocity or a held camera command.
                -- A new native LOS is still required by the caller before
                -- stepping; this branch provides no ray or attack authority.
                st.vy,st.vp,st.uy,st.up,st.n=0,0,0,0,0
                st.raw_vy,st.raw_vp,st.curvature=nil,nil,nil
                st.y,st.p,st.t=desired_yaw,desired_pitch,now
                counters.safe_resumes=(counters.safe_resumes or 0)+1
            else
            local vy,vp=wrap(desired_yaw-st.y)/age,wrap(desired_pitch-st.p)/age
            if length(vy,vp)>6.28 then
                st.vy,st.vp,st.uy,st.up,st.n=0,0,0,0,0
                st.raw_vy,st.raw_vp,st.curvature=nil,nil,nil
                counters.resets=counters.resets+1
            else
                st.curvature=st.raw_vy and length(vy-st.raw_vy,vp-st.raw_vp)/math.max(.005,age) or 0
                st.raw_vy,st.raw_vp=vy,vp
                -- A stopped/reversing target must not retain the old low-pass lead.
                -- Exponential filtering is time based at every supported FPS.
                local reversed=vy*st.vy+vp*st.vp<0
                local stopped=length(vy,vp)<.003 and length(st.vy,st.vp)>.012
                local a=1-math.exp(-age/.035)
                if reversed or stopped then
                    st.vy,st.vp=vy,vp
                    st.uy,st.up=0,0
                    counters.motion_changes=(counters.motion_changes or 0)+1
                else
                    st.vy=st.vy+(vy-st.vy)*a;st.vp=st.vp+(vp-st.vp)*a
                end
                st.n=st.n+1
            end
            end -- no velocity extrapolation after a short safety pause
        end
        -- HOTFIX146_11: respect the user's validated normal/rear/urgent
        -- angular speed. The 3000 deg/s endpoint is a documented controller
        -- safety envelope, not a hidden historical 1080/1800 profile cap.
        -- Admission, native LOS/ray, range 4m and physical-input ownership
        -- are enforced by the calling runtime, not by a camera-speed setting.
        local speed=clamp(finite(options.speed) or 55,0,3000)*math.pi/180
        local strength=clamp(finite(options.strength) or .40,0,1)
        if speed<=0 or strength<=0 then
            st.uy,st.up=0,0;st.y,st.p,st.t=desired_yaw,desired_pitch,now
            return 0,0,'disabled-strength'
        end
        local ly,lp=0,0
        if st.n>=2 and options.feedforward~=false then
            -- The discrete feed-forward equation below requires one frame of
            -- target motion. A 30ms truncation introduced persistent lag at
            -- 20/30 FPS. Keep the same angular bound and live lead validator.
            local horizon=dt
            ly,lp=bound(st.vy*horizon,st.vp*horizon,(aggressive and .55 or .35)*math.pi/180)
            if length(ly,lp)>.003*math.pi/180 then
                local ok,admitted=false,false
                if type(options.validate_lead)=='function' then
                    ok,admitted=pcall(options.validate_lead,desired_yaw+ly,desired_pitch+lp)
                end
                if not ok or not admitted then
                    ly,lp=0,0;counters.lead_veto=counters.lead_veto+1
                else counters.feedforward=counters.feedforward+1 end
            else ly,lp=0,0 end
        end
        local wide_rear=aggressive and target.rear360==true
            and options.rear_urgent==true and length(dy,dp)>45*math.pi/180
        local alpha=1-math.exp(-(wide_rear and 125
            or ((aggressive and 30 or 18)+(aggressive and 57 or 34)*strength))*dt)
        local ey,ep=dy+ly,dp+lp
        local dist=length(ey,ep)
        -- The former fixed 16000 deg/s^2 ceiling effectively capped a 180
        -- degree turn at roughly 1700 deg/s even with a 3000 slider. Retain
        -- its legacy behavior for <=1800, but scale the braking envelope for
        -- user-selected faster rates. The same vector/ray/overshoot guards
        -- below still bound every frame and stop at the accepted target.
        local speed_deg=speed*180/math.pi
        local legacy_accel=wide_rear and 16000 or
            math.max(aggressive and 2600 or 1400,
                speed_deg*(aggressive and 18 or 12))
        local fast_accel=speed_deg>1800 and speed_deg*speed_deg/150 or 0
        local max_accel=speed_deg>1800 and 80000
            or (aggressive and 16000 or 12000)
        local acceleration=clamp(finite(options.acceleration) or
            math.max(legacy_accel,fast_accel),200,max_accel)*math.pi/180
        local deadzone=.002*math.pi/180
        if dist<=deadzone then
            st.uy,st.up=0,0;st.y,st.p,st.t=desired_yaw,desired_pitch,now
            counters.arrival=counters.arrival+1
            return 0,0,'settled'
        end
        -- Preserve the existing discrete-time feed-forward weighting.
        local reqy,reqp=dy*alpha+(1-alpha)*ly,dp*alpha+(1-alpha)*lp
        -- For a target already in stable motion, stopping the camera at every
        -- tiny error would create lag. Brake only the relative closing speed.
        local target_motion=(st.n>=2) and math.min(speed,length(st.vy,st.vp)) or 0
        local target_speed=math.min(speed,math.sqrt(2*acceleration*dist)+target_motion,dist/dt)
        local vy,vp=bound(reqy/dt,reqp/dt,target_speed)
        local dv_y,dv_p=bound(vy-st.uy,vp-st.up,acceleration*dt)
        local next_y,next_p=st.uy+dv_y,st.up+dv_p
        -- Eliminate tangential angular motion. A deceleration that cannot
        -- reverse in time fails closed (zero step, never moves away).
        local sy,sp
        local safety=false
        local osy,osp=next_y*dt,next_p*dt
        -- An in-flight speed-slider reduction is a hard limit, not a suggestion.
        osy,osp=bound(osy,osp,speed*dt)
        if osy*ey<0 then osy=0;safety=true end
        if osp*ep<0 then osp=0;safety=true end
        if math.abs(osy)>math.abs(ey) then osy=ey end
        if math.abs(osp)>math.abs(ep) then osp=ep end
        sy,sp=osy,osp
        if dt<.025 and st.n>=2 and length(st.vy,st.vp)<.50 and (st.curvature or 0)<7 then
            -- Vector projection is beneficial at high frame rates for small,
            -- curving target trajectories. Blend with proven old handling,
            -- never add a new acceleration discontinuity.
            local along=(next_y*ey+next_p*ep)/dist
            if along<0 then along=0;safety=true end
            local pv=math.min(along,target_speed,dist/dt)
            local psy,psp=ey/dist*pv*dt,ep/dist*pv*dt
            local weight=.75
            local oy,op=osy/dt,osp/dt
            local py,pp=psy/dt,psp/dt
            local dqy,dqp=py-oy,pp-op
            local ovy,ovp=oy-st.uy,op-st.up
            local limit=acceleration*dt
            local qa=dqy*dqy+dqp*dqp
            if qa>1e-18 and ovy*ovy+ovp*ovp<=limit*limit then
                local qb=2*(ovy*dqy+ovp*dqp)
                local qc=ovy*ovy+ovp*ovp-limit*limit
                local disc=math.max(0,qb*qb-4*qa*qc)
                local maxweight=math.max(0,math.min(1,(-qb+math.sqrt(disc))/(2*qa)))
                weight=math.min(weight,maxweight)
            elseif ovy*ovy+ovp*ovp>limit*limit then
                weight=0 -- preserve original safety stop, no extra projection
            end
            sy,sp=osy+(psy-osy)*weight,osp+(psp-osp)*weight
        end
        -- Preserve the original module's strict final angular-rate contract.
        sy,sp=bound(sy,sp,speed*dt)
        local out_speed=length(sy,sp)/dt
        if out_speed==0 and length(st.uy,st.up)>0 and safety then
            counters.saturated=counters.saturated+1
        end
        if length(reqy/dt,reqp/dt)>target_speed+1e-9 then
            counters.saturated=counters.saturated+1
        end
        st.uy,st.up=sy/dt,sp/dt
        st.y,st.p,st.t=desired_yaw,desired_pitch,now
        counters.frames=counters.frames+1
        return sy,sp,(ly~=0 or lp~=0) and 'on-target-feedforward' or 'on-target-feedback'
    end
    function api:motion(unit)
        if follow and follow.unit==unit and follow.n>=2 then return length(follow.vy,follow.vp) end
        return nil
    end
    function api:summary()
        local out={} for k,v in pairs(counters) do out[k]=v end
        return out
    end
    function api:reset()
        state=setmetatable({},{__mode='k'});follow=nil
    end
    return api
end
return M
