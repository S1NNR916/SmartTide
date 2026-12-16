-- HOTFIX146: active physical reach is independent of damage falloff/economics.
-- No input ownership, template mutation, or ballistic assumption lives here.
local M = {}
local function valid(v)
    local x = tonumber(v)
    return x and x == x and x > 0 and x < math.huge and x or nil
end
local function finite(v)
    return type(v)=='number' and v==v and v>-math.huge and v<math.huge
end
local function box_length(box)
    if box==nil then return 0 end
    local ok,v=pcall(function()return box:unbox()end)
    if not ok or not v or not finite(v.x) or not finite(v.y) or not finite(v.z) then return nil end
    return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z)
end
-- NEXT31: nominal first-flight discovery envelope from the CURRENT native
-- projectile descriptor. This is not a damage range, contact result, ballistic
-- solution or server-lag bound. Existing per-target trajectory and collision
-- owners still decide admission. No previous weapon, guessed fuse or falloff.
function M.projectile_acquisition31(wp)
    if type(wp)~='table' or type(wp.mode)~='table' or wp.mode.family~='projectile'
        or type(wp.damage_action)~='table' then return nil end
    local action,fc=wp.damage_action,wp.mode.configuration
    if action.track_towards_target or action.spawn_node then return nil end
    local projectile=type(fc)=='table' and (fc.projectile or fc.projectile_template) or nil
    projectile=projectile or action.projectile_template
    if type(projectile)~='table' then return nil end
    local loco,fuse=projectile.locomotion_template,projectile.damage and projectile.damage.fuse
    if type(loco)~='table' or type(fuse)~='table' or fuse.impact_triggered
        or fuse.proximity_triggered or fuse.deploy_triggered or fuse.min_lifetime
        or loco.true_flight_template then return nil end
    local lifetime=valid(fuse.fuse_time)
    local i=loco.integrator_parameters
    if not lifetime or type(i)~='table' or not finite(i.gravity) or i.gravity<0
        or i.true_flight_template or i.use_actor_mass_radius
        or not finite(i.drag_coefficient or 0) or not finite(i.air_density or 0)
        or (i.drag_coefficient or 0)*(i.air_density or 0)~=0 then return nil end
    if fuse.kill_at_lifetime~=nil then
        local kill=valid(fuse.kill_at_lifetime);if not kill then return nil end
        lifetime=math.min(lifetime,kill)
    end
    local speed,offset
    local spawn=loco.spawn_projectile_parameters
    if action.kind=='spawn_projectile' and type(spawn)=='table' then
        if i.gravity~=0 then return nil end
        local pitch=spawn.pitch_offset
        if pitch and (pitch.min~=0 or pitch.max~=0) then return nil end
        speed=valid(spawn.initial_speed);offset=box_length(spawn.spawn_offset)
    elseif action.kind=='shoot_projectile' then
        local launch=loco.trajectory_parameters and loco.trajectory_parameters[action.throw_type or 'shoot']
        if type(launch)~='table' or launch.locomotion_state~='manual_physics'
            or launch.speed_charge_duration~=0 or launch.rotation_charge_duration~=0
            or box_length(launch.rotation_offset_initial)~=0
            or box_length(launch.rotation_offset_maximal)~=0
            or not valid(launch.speed_initial) or not valid(launch.speed_maximal) then return nil end
        -- Native AimProjectile clamps maximal >= initial at zero charge time.
        speed=math.max(launch.speed_initial,launch.speed_maximal)
        local x,y,z=launch.offset_right or 0,launch.offset_forward or 0,launch.offset_up or 0
        if not finite(x) or not finite(y) or not finite(z) then return nil end
        offset=math.sqrt(x*x+y*y+z*z)
    else return nil end
    local extra=box_length(action.spawn_offset)
    if not speed or offset==nil or extra==nil then return nil end
    return valid(speed*lifetime+.5*i.gravity*lifetime*lifetime+offset+extra)
end
function M.active_native_range(wp)
    if type(wp) ~= 'table' or type(wp.mode) ~= 'table' then return nil end
    local mode,fc=wp.mode,wp.mode.configuration or {}
    -- Source-backed physical reach: preserve all native hard constraints,
    -- including a newly reduced active-mode limit. Damage falloff is excluded.
    local observed=valid(mode.native_physical_reach146)
    local native
    if mode.family=='pellets' or mode.family=='single-shell' then
        native=valid(mode.shotshell and mode.shotshell.range)
    elseif mode.family=='hitscan' or mode.family=='chain' then
        native=valid(fc.hit_scan_template and fc.hit_scan_template.range)
    elseif mode.family=='beam' then
        native=valid(fc.beam_template and fc.beam_template.range)
    elseif mode.family=='chain-lightning' then
        native=valid(wp.native_target_range146)
    elseif mode.family=='stream' then
        local direct=valid(wp.native_stream_range146)
        local gas=valid(fc.flamer_gas_template and fc.flamer_gas_template.range)
        native=direct and gas and math.min(direct,gas) or direct or gas
    end
    if native and observed then return math.min(native,observed) end
    if native then return native end
    if observed and (mode.family=='pellets' or mode.family=='single-shell'
        or mode.family=='hitscan' or mode.family=='chain'
        or mode.family=='stream' or mode.family=='chain-lightning') then return observed end
    -- Ballistics/chain/AoE use the existing trajectory/target-finder owners.
    -- Unknown lifetime/drag/radius is never replaced with damage falloff.
    return nil
end
function M.plan(wp, saved_range, intelligent, policy)
    local configured = valid(saved_range) or 55
    local family = type(wp)=='table' and wp.mode and wp.mode.family or 'unknown'
    local native = M.active_native_range(wp)
    -- NEXT29: an unavailable current action is not a shorter weapon. Read the
    -- current template's direct envelope for acquisition only; never reuse a
    -- previous weapon or use this envelope as permission to fire.
    local acquisition=type(wp)=='table' and valid(wp.acquisition_native_range29) or nil
    local projectile_acquisition=M.projectile_acquisition31(wp)
    if not projectile_acquisition and family=='projectile' and type(M.drag_preview31)=='function' then
        local ok,preview=pcall(M.drag_preview31,wp)
        if ok and type(preview)=='table' and preview.physical_limit==false then
            projectile_acquisition=valid(preview.acquisition)
        end
    end
    if projectile_acquisition then acquisition=projectile_acquisition end
    local result = {configured=configured,family=family,native=native,
        search=configured,native_far=nil,reason='unknown_physics_fallback',
        acquisition_native29=acquisition,acquisition_only29=not native and acquisition~=nil}
    if type(wp)=='table' and wp.attack_type=='melee' then
        result.reason='melee-unchanged';return result
    end
    -- Absent policy preserves API compatibility for older callers. The live
    -- caller supplies auto_native/manual explicitly, independently of tactics.
    local manual=policy=='manual' or policy==nil and (not intelligent or configured~=55)
    if manual then
        result.search=native and math.min(configured,native) or configured
        result.reason='explicit_manual_limit'
    elseif native then
        result.search=native
        result.reason='active_native_physical_reach'
    elseif acquisition then
        result.search=acquisition
        result.reason=projectile_acquisition and 'native_projectile_acquisition_only' or 'native_weapon_acquisition_only'
    end
    if native then result.native_far=result.search end
    -- The close sensor has its own radius. An explicit user limit and the
    -- active action's physical reach still constrain its verified aim point.
    result.close_reach = manual and result.search or native
    return result
end
function M.allows(plan,distance)
    local d=tonumber(distance)
    local reach=type(plan)=='table' and valid(plan.search) or nil
    return reach~=nil and finite(d) and d>=0 and d<=reach
end
-- Objective hit surfaces, not unit origins. A staff's physical flame reach
-- must be OBSERVED on the currently equipped weapon. A conservative 9.5m
-- enemy-aim fallback does not prove an objective can take damage.
function M.objective_contact146(wp, contact_distance)
    if type(wp)~='table' then return false,'OBJECT_DAMAGE_UNVERIFIED' end
    if wp.template_name~='forcestaff_p2_m1' then return true,'OBJECT_OTHER_WEAPON' end
    if wp.native_flame_reach_verified146~=true then
        return false,'OBJECT_DAMAGE_UNVERIFIED'
    end
    local physical=valid(wp.native_flame_reach146)
    local admitted=valid(wp.safe_max_native_range63)
    local distance=tonumber(contact_distance)
    if not finite(distance) or distance<0 then distance=nil end
    if not physical or not admitted or not distance then
        return false,'OBJECT_DAMAGE_UNVERIFIED'
    end
    local reach=math.min(physical,admitted)
    if distance>reach then return false,'OBJECT_OUT_OF_NATIVE_RANGE',reach end
    return true,'OBJECT_NATIVE_SURFACE_REACH',reach
end
return M
