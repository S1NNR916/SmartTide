-- SmartAiming: bounded angular hit prior, calibrated ONLY by proven outcomes.
-- Unknown weapon spread/recoil never masquerades as measured native ballistics.
local M={}
local EMPTY={}
-- Radius/proxy errors are intentionally separate from native spread.
local function region(zone,weak)
    if zone=='head' then return .12,.10 end
    if weak then return .11,.14 end
    if zone=='torso' or zone=='center_mass' or zone=='chest' or zone=='abdomen' or zone=='stomach' then return .29,.025 end
    if zone:find('arm',1,true) or zone:find('hand',1,true) then return .085,.22 end
    if zone:find('leg',1,true) or zone:find('foot',1,true) then return .11,.16 end
    return .16,.10
end
local pi=math.pi
local function finite(x,def)
    x=tonumber(x)
    return x and x==x and x~=math.huge and x~=-math.huge and x or def
end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function native_angle(action, config, name)
    local value=finite(config and config[name],nil)
    if value and value>=0 and value<=.15 then return value end
    value=finite(action and action[name],nil)
    if value and value>=0 and value<=.15 then return value end
    return nil
end
function M.estimate(weapon, point, calibration, post_alignment)
    if type(point)~='table' or type(weapon)~='table' then return nil end
    local distance=finite(point.distance,nil)
    local angle=finite(point.error,nil)
    if not distance or distance<=0.15 or not angle or angle<0 then return nil end
    if point.objective==true or weapon.pellet then return nil end
    -- HOTFIX55: unknown travel time/gravity must not be misrepresented as a
    -- measured hitscan hit probability for a projectile family.
    if weapon.mode and weapon.mode.family=='projectile' then return nil end
    local zone=tostring(point.hit_zone or '')
    local weak=point.kind=='weakspot' or point.point_group=='weakspot'
    local radius,motion_proxy=region(zone,weak)
    local angular_radius=math.atan(radius / distance)
    local action=weapon.damage_action or EMPTY
    local mode=weapon.mode or EMPTY
    local fc=mode.configuration or EMPTY
    -- Only explicitly radian-named source fields qualify as native angular data.
    -- Engine spread templates have many incompatible representations: avoid
    -- inventing a conversion when only an opaque template is available.
    local yaw=finite(weapon.native_spread_yaw_rad,nil)
    local pitch=finite(weapon.native_spread_pitch_rad,nil)
    local measured=yaw and pitch and yaw>=0 and pitch>=0 and yaw<=0.45 and pitch<=0.45
    -- Native component axes represent a randomized envelope, not a Gaussian
    -- sigma. We use an explicit geometric approximation, not an exact chance.
    local spread=measured and math.sqrt(yaw*yaw+pitch*pitch)*0.50
        or native_angle(action,fc,'spread_angle_rad')
    local recoil=native_angle(action,fc,'recoil_angle_rad')
    local native=spread~=nil
    local sigma=spread or (0.23*pi/180)  -- UNCERTAIN conservative geometric proxy.
    sigma=sigma+(recoil or 0)*0.30
    -- A large correction makes a small weakspot harder; the aiming routine
    -- still owns its own speed, FOV, snap and manual-input protections.
    -- The TTK planner evaluates a VERIFIED point once aim has converged.
    -- Live fire sensors (without post_alignment) still use current angular error.
    local alignment=post_alignment and 0 or math.max(0, angle-angular_radius)
    -- Limb pose/direction changes are a geometric uncertainty, not a claim of measured velocity.
    local motion=weapon.calibration13 and weapon.calibration13.motion_unit==point.unit and weapon.calibration13.target_motion
    local motion_factor=motion=='fast' and 1.5 or (motion=='still' and .45 or 1.0)
    local uncertainty=math.sqrt(sigma*sigma+(alignment*0.25)^2+(math.atan(motion_proxy*motion_factor/distance))^2)
    local prior=clamp(1-math.exp(-0.5*(angular_radius/math.max(0.00002,uncertainty))^2),0.04,0.985)
    local ctx={feature='SmartAiming',weapon=weapon.template_name,
        armor=point.armor_type,zone=zone,shape=mode.family or '-',
        distance=distance<6 and '1' or (distance<14 and '2' or (distance<28 and '3' or '4')),
        scope='ranged_target'}
    local p, samples, evidence=prior,0,'geometric-prior'
    local detail
    if calibration and type(calibration.estimate_ranged)=='function' and M.context_builder
        and not (weapon.calibration13 and weapon.calibration13.enabled==false) then
        ctx=M.context_builder.make(weapon,point,nil,nil)
        p,samples,evidence,detail=calibration.estimate_ranged(ctx,prior)
    elseif calibration and type(calibration.estimate)=='function'
        and not (weapon.calibration13 and weapon.calibration13.enabled==false) then
        p,samples,evidence=calibration.estimate(ctx,prior)
    end
    local result={hit_chance=p,prior=prior,context=ctx,samples=samples,
        evidence=evidence,target_hit_chance=detail and detail.target_hit,
        calibration_detail=detail,angular_radius=angular_radius,spread_rad=spread,
        recoil_rad=recoil,native_spread=native,
        -- Unknown cadence is intentionally a common reference, not a measured
        -- weapon fire rate, used for comparison INSIDE one weapon profile.
        cadence=clamp(finite(mode.shot_interval,nil) or 0.16,0.045,2),
        startup=clamp(finite(mode.first_shot_delay,0),0,3)
            +(post_alignment and 0 or clamp(angle*180/pi*0.025,0,0.35)),
        timing_confidence=mode.timing_confidence or (mode.shot_interval and 'native-unscaled' or 'common-cadence-proxy'),
        confidence=native and 'native-angle' or 'geometric-proxy'}
    -- Keep ordinary single/automatic records in the original table size.
    -- Lua preallocates hash capacity even for nil literal fields.
    if mode.burst_size then result.burst_size=mode.burst_size;result.burst_extra=mode.burst_extra end
    return result
end
return M
