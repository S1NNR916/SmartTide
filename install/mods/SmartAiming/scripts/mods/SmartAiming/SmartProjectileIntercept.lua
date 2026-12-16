-- Finite-flight intercept for classified native manual-physics projectiles.
-- Prediction is a geometric estimate, never evidence of a hit or kill.
local M={}
local sqrt,abs=math.sqrt,math.abs
local function finite(x) return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
local function vector(v) return v and finite(v.x) and finite(v.y) and finite(v.z) end
function M.solve(c)
    if not c or not vector(c.origin) or not vector(c.position) or not vector(c.velocity)
        or not finite(c.speed) or c.speed<=0 or not finite(c.delay or 0) then return nil,'invalid' end
    local gravity=c.gravity or 0
    if not finite(gravity) or gravity<0 or gravity>100
        or (gravity~=0 and c.ballistic_native~=true) then return nil,'trajectory_unmodeled' end
    local delay=math.max(0,c.delay or 0)
    local ox,oy,oz=0,0,0
    if vector(c.owner_velocity) then
        -- ActionSpawnProjectile moves spawn with the owner until release; it
        -- does NOT inherit owner velocity in the projectile's initial speed.
        ox,oy,oz=c.owner_velocity.x*delay,c.owner_velocity.y*delay,c.owner_velocity.z*delay
    end
    local inherit=tonumber(c.inherit_owner_velocity_percentage) or 0
    if not finite(inherit) or inherit<0 or inherit>1 then return nil,'native_inheritance_unmodeled' end
    local ivx,ivy,ivz=0,0,0
    if inherit>0 then
        if not vector(c.owner_velocity) then return nil,'owner_motion_unavailable' end
        ivx,ivy,ivz=c.owner_velocity.x*inherit,c.owner_velocity.y*inherit,c.owner_velocity.z*inherit
    end
    local vx,vy,vz=c.velocity.x-ivx,c.velocity.y-ivy,c.velocity.z-ivz
    local rx=c.position.x+c.velocity.x*delay-c.origin.x-ox
    local ry=c.position.y+c.velocity.y*delay-c.origin.y-oy
    local rz=c.position.z+c.velocity.z*delay-c.origin.z-oz
    local a=vx*vx+vy*vy+vz*vz-c.speed*c.speed
    local b=2*(rx*vx+ry*vy+rz*vz)
    local cc=rx*rx+ry*ry+rz*rz
    local t
    if abs(a)<1e-9 then
        if abs(b)>1e-9 then t=-cc/b end
    else
        local disc=b*b-4*a*cc
        if disc>=0 then
            local root=sqrt(disc)
            local t1,t2=(-b-root)/(2*a),(-b+root)/(2*a)
            if t1>0 then t=t1 end
            if t2>0 and (not t or t2<t) then t=t2 end
        end
    end
    if gravity==0 and (not t or not finite(t) or t<0 or t>(c.lifetime or 3)) then return nil,'unreachable' end
    if gravity>0 then
        -- Earliest low-arc intercept. Opt-in requires a native constant-gravity,
        -- zero-drag manual-physics launch descriptor; no ballistic guess for
        -- hitscan, true flight, homing or unclassified trajectories.
        local function residual(q)
            local x,y,z=rx+vx*q,ry+vy*q,rz+vz*q+.5*gravity*q*q
            return x*x+y*y+z*z-c.speed*c.speed*q*q
        end
        local previous,lo,hi=0,nil,nil
        local limit=c.lifetime or 3
        for i=1,96 do
            local q=limit*i/96
            if residual(q)<=0 then lo,hi=previous,q;break end
            previous=q
        end
        if not lo then return nil,'unreachable' end
        for _=1,30 do
            local middle=(lo+hi)*.5
            if residual(middle)>0 then lo=middle else hi=middle end
        end
        t=(lo+hi)*.5
    end
    local horizon=delay+t
    local uncertainty=.5*math.max(0,c.acceleration or 0)*horizon*horizon
    local tolerance=c.tolerance or .4
    if uncertainty>tolerance then return nil,'uncertain_motion' end
    local tx,ty,tz=c.position.x+c.velocity.x*horizon,c.position.y+c.velocity.y*horizon,c.position.z+c.velocity.z*horizon
    -- Aim at the vector from the future spawn. Translate to the present
    -- camera's origin so moving the owner is not counted twice.
    local result={x=tx-ox-ivx*t,y=ty-oy-ivy*t,z=tz-oz-ivz*t+.5*gravity*t*t,gravity=gravity,
        impact_x=tx,impact_y=ty,impact_z=tz,
        release_x=c.origin.x+ox,release_y=c.origin.y+oy,release_z=c.origin.z+oz,
        flight_time=t,delay=delay,time_to_hit=horizon,uncertainty=uncertainty,
        source='native-geometry-prediction'}
    if inherit>0 then result.inherited_x=ivx;result.inherited_y=ivy;result.inherited_z=ivz end
    return result
end
-- Same native dynamic sweep primitive/radius/filter as ProjectileLocomotion.
-- This is admission evidence only: no collision resolution or native damage writes.
function M.swept_clear146(world,from,to,radius,filter,target,owner,belongs,collision_types)
    if not PhysicsWorld or type(PhysicsWorld.linear_sphere_sweep)~='function' then return nil,'sweep_unavailable' end
    if not finite(radius) or radius<=0 then return false,'native_radius_unknown' end
    local ok,hits=pcall(PhysicsWorld.linear_sphere_sweep,world,from,to,radius,32,
        'types',collision_types or 'dynamics','collision_filter',filter)
    if not ok or hits~=nil and type(hits)~='table' then return false,'sweep_failed' end
    if not hits then return true,'native_dynamic_sweep_clear' end
    if #hits>=32 then return false,'sweep_budget_saturated' end
    local selected,obstruction=math.huge,math.huge
    for i=1,#hits do
        local hit=hits[i]
        if type(hit)~='table' then return false,'sweep_unknown_hit' end
        local actor=hit.actor or hit[4]
        local d=hit.distance or hit[2]
        if not actor or not finite(d) or d<0 then return false,'sweep_unknown_hit' end
        local good,unit=pcall(Actor.unit,actor)
        if not good or not unit then return false,'sweep_unknown_actor' end
        if unit~=owner then
            if belongs(unit,target) then selected=math.min(selected,d)
            else obstruction=math.min(obstruction,d) end
        end
    end
    return obstruction==math.huge or selected<obstruction,'native_dynamic_sweep'
end
local launch_cache146=setmetatable({}, {__mode='k'})
-- Native zero-duration launch data. Cache only scalar geometry; mutable launch
-- fields are checked before reuse. Camera rotation and collision are never cached here.
function M.launch_parameters146(launch)
    if type(launch)~='table' or not finite(launch.speed_initial) or not finite(launch.speed_maximal) then return nil end
    local speed=math.max(launch.speed_initial,launch.speed_maximal)
    local x,y,z=launch.offset_right or 0,launch.offset_forward or 0,launch.offset_up or 0
    if not finite(x) or not finite(y) or not finite(z) or speed<=0 then return nil end
    local cached=launch_cache146[launch]
    if cached and cached.speed==speed and cached.x==x and cached.y==y and cached.z==z then return cached.params end
    local params={initial_speed=speed,spawn_offset={unbox=function()return Vector3(x,y,z)end}}
    launch_cache146[launch]={speed=speed,x=x,y=y,z=z,params=params}
    return params
end
local MAX_NATIVE_STEPS31,MAX_NATIVE_PASSES31=128,6
local function zero_box31(box)
    if box==nil then return true end
    local ok,v=pcall(function()return box:unbox()end)
    return ok and vector(v) and v.x==0 and v.y==0 and v.z==0
end
-- This descriptor follows ProjectileDamageExtension's first-flight branch order:
-- min_lifetime precedes impact-triggered reset. The supplied gauntlet therefore
-- has nominal 1s and both thumpers 1.5s. Lag compensation can extend the server
-- fuse; this is never a physical maximum or evidence of damage/contact.
function M.native_drag_budget31(wp,dt)
    local mode=type(wp)=='table' and wp.mode
    local action=type(wp)=='table' and wp.damage_action
    if type(mode)~='table' or mode.family~='projectile' or type(action)~='table'
        or action.kind~='shoot_projectile' or action.track_towards_target or action.spawn_node then return nil,'native_drag_scope' end
    local fc=mode.configuration
    local projectile=type(fc)=='table' and (fc.projectile or fc.projectile_template)
    projectile=projectile or action.projectile_template
    local loco=type(projectile)=='table' and projectile.locomotion_template
    local i=type(loco)=='table' and loco.integrator_parameters
    local launch=type(loco)=='table' and loco.trajectory_parameters and loco.trajectory_parameters[action.throw_type or 'shoot']
    if type(i)~='table' or type(launch)~='table' or type(fc)~='table' or fc.skip_aiming~=true
        or loco.true_flight_template or i.true_flight_template or i.use_actor_mass_radius
        or launch.locomotion_state~='manual_physics' or launch.speed_charge_duration~=0 or launch.rotation_charge_duration~=0
        or not zero_box31(launch.rotation_offset_initial) or not zero_box31(launch.rotation_offset_maximal)
        or not finite(i.mass) or i.mass<=0 or not finite(i.radius) or i.radius<=0
        or not finite(i.drag_coefficient) or i.drag_coefficient<=0 or not finite(i.air_density) or i.air_density<=0
        or not finite(i.gravity) or i.gravity<0 or i.gravity>100
        or type(i.collision_filter)~='string' or i.collision_filter==''
        or not finite(i.coefficient_of_restitution) or i.coefficient_of_restitution<0
        or not finite(i.max_hit_count) or i.max_hit_count<=0 then return nil,'native_drag_parameters_unavailable' end
    local params=M.launch_parameters146(launch)
    if not params then return nil,'native_launch_unavailable' end
    local fuse=projectile.damage and projectile.damage.fuse
    if type(fuse)~='table' or not finite(fuse.fuse_time) or fuse.fuse_time<=0
        or fuse.proximity_triggered or fuse.deploy_triggered then return nil,'native_fuse_unavailable' end
    local minimum=fuse.min_lifetime
    if minimum~=nil and (not finite(minimum) or minimum<0 or minimum>fuse.fuse_time)
        or fuse.impact_triggered and minimum==nil then return nil,'native_fuse_reset_unmodeled' end
    local horizon=fuse.fuse_time
    if fuse.kill_at_lifetime~=nil then
        if not finite(fuse.kill_at_lifetime) or fuse.kill_at_lifetime<=0 then return nil,'native_fuse_unavailable' end
        horizon=math.min(horizon,fuse.kill_at_lifetime)
    end
    local x,y,z=launch.offset_right or 0,launch.offset_forward or 0,launch.offset_up or 0
    local offset=sqrt(x*x+y*y+z*z)
    if action.spawn_offset then
        local ok,v=pcall(function()return action.spawn_offset:unbox()end)
        if not ok or not vector(v) then return nil,'native_muzzle_unavailable' end
        offset=offset+sqrt(v.x*v.x+v.y*v.y+v.z*v.z)
    end
    local steps
    if dt~=nil then
        local iterations,multiplier=launch.aim_max_iterations,launch.aim_time_step_multiplier
        if not finite(dt) or dt<=0 or dt>.05 or not finite(iterations) or iterations<1
            or not finite(multiplier) or multiplier<1 then return nil,'native_step_unavailable' end
        steps=math.ceil(horizon/dt-1e-9)
        if steps<1 or steps>math.min(MAX_NATIVE_STEPS31,iterations*multiplier)
            or steps*dt+1e-8<horizon then return nil,'native_preview_budget_uncovered' end
    end
    local acquisition=params.initial_speed*horizon+.5*i.gravity*horizon*horizon+offset
    if not finite(acquisition) or acquisition<=0 then return nil,'native_envelope_unavailable' end
    return {horizon=horizon,steps=steps,dt=dt,speed=params.initial_speed,acquisition=acquisition,
        source='native-first-flight-preview',physical_limit=false,locomotion=loco,integrator=i,launch=launch,
        radius=i.radius,mass=i.mass}
end
local native_preview_modules31
local function preview_modules31()
    if native_preview_modules31 then return native_preview_modules31 end
    local ok,d,i=pcall(function()
        return require('scripts/extension_systems/locomotion/utilities/projectile_integration_data'),
            require('scripts/extension_systems/locomotion/utilities/projectile_integration')
    end)
    if not ok or type(d)~='table' or type(i)~='table' or type(d.allocate_integration_data)~='function'
        or type(d.fill_integration_data)~='function' or type(d.mass_radius)~='function'
        or type(i.integrate_position)~='function' then return nil end
    native_preview_modules31={data=d,integration=i}
    return native_preview_modules31
end
-- Native position integration on disposable preview data only. Never allocate a
-- projectile unit, call integrate_rotation/check_suppression or retain extensions.
-- Collision uses the native radius/filter/Health guard. Stop on first contact;
-- bounces and explosion damage are outside the direct-flight predictor.
function M.preview_native31(c)
    local b=c and c.budget
    if type(b)~='table' or not finite(b.steps) or b.steps<1 or b.steps>MAX_NATIVE_STEPS31 or b.steps%1~=0
        or not finite(b.dt) or b.dt<=0 or not finite(b.horizon) or b.horizon<=0
        or b.steps*b.dt+1e-8<b.horizon or not vector(c.origin) or not vector(c.direction)
        or not c.world or not c.owner or not c.rotation then return nil,'native_preview_context_unavailable' end
    local direction_length=Vector3.length(c.direction)
    if not finite(direction_length) or abs(direction_length-1)>.0001 then return nil,'native_preview_direction_unavailable' end
    local modules=preview_modules31()
    if not modules then return nil,'native_preview_module_unavailable' end
    -- All returned points are scalars. Reclaim native temporary vectors after
    -- each pass; no borrowed Vector3 escapes or accumulates across refinements.
    local vectors,quaternions,matrices
    if Script and type(Script.temp_count)=='function' and type(Script.set_temp_count)=='function' then
        vectors,quaternions,matrices=Script.temp_count()
    end
    local ok,result=pcall(function()
        local d=modules.data.allocate_integration_data(false)
        local mass,radius=modules.data.mass_radius(b.locomotion)
        if mass~=b.mass or radius~=b.radius then return nil end
        modules.data.fill_integration_data(d,c.owner,nil,b.locomotion,radius,mass,c.origin,c.rotation,
            c.direction,b.speed,Vector3.zero(),nil,nil)
        d.damage_extension=nil;d.fx_extension=nil;d.suppression_settings=nil
        local points={{x=c.origin.x,y=c.origin.y,z=c.origin.z,t=0}}
        local contact
        for n=1,b.steps do
            local p=modules.integration.integrate_position(c.world,d,b.dt,(n-1)*b.dt,1,true)
            if not vector(p) or not vector(d.velocity) or not vector(d.acceleration) then return nil end
            -- Native impact resolution can bounce twice inside one step and
            -- overwrite last_hit_*. That is not observable first-contact data.
            if (d.number_of_bounces or 0)>1 then return nil end
            if d.has_hit then
                local hit=d.last_hit_position
                if not vector(hit) or not d.last_hit_unit then return nil end
                contact=d.last_hit_unit;p=hit
            elseif n*b.dt>b.horizon then
                local q=(b.horizon-(n-1)*b.dt)/b.dt
                p=d.previous_position+(p-d.previous_position)*q
            end
            points[#points+1]={x=p.x,y=p.y,z=p.z,t=math.min(n*b.dt,b.horizon)}
            if contact or not d.integrate then break end
        end
        return {points=points,steps=#points-1,contact=contact,integrating=d.integrate,
            source='native-position-integrator',physical_limit=false}
    end)
    if vectors~=nil then Script.set_temp_count(vectors,quaternions,matrices) end
    if not ok or not result then return nil,'native_preview_failed' end
    return result
end
function M.solve_native_drag31(c)
    local b=c and c.budget
    if type(b)~='table' or not b.steps or not vector(c.origin) or not vector(c.position) or not vector(c.velocity)
        or not finite(c.delay) or c.delay<0 then return nil,'native_preview_context_unavailable' end
    local owner=vector(c.owner_velocity) and c.owner_velocity or Vector3.zero()
    local release=c.origin+owner*c.delay
    local delta=c.position+c.velocity*c.delay-release
    local length=Vector3.length(delta)
    if not finite(length) or length<.01 then return nil,'native_preview_target_unavailable' end
    -- Analytic seed is not admission evidence. Every accepted answer is replayed
    -- by the exact native drag integrator and checked against the moving target.
    local seed=M.solve({origin=c.origin,position=c.position,velocity=c.velocity,speed=b.speed,
        gravity=b.integrator.gravity,ballistic_native=true,delay=c.delay,owner_velocity=c.owner_velocity,
        lifetime=b.horizon,tolerance=math.huge,acceleration=0})
    local direction=seed and Vector3(seed.x,seed.y,seed.z)-c.origin or delta
    direction=Vector3.normalize(direction)
    local tolerance=c.tolerance or b.radius+.28
    local total_steps=0
    for pass=1,MAX_NATIVE_PASSES31 do
        local preview,reason=M.preview_native31({budget=b,origin=release,direction=direction,
            world=c.world,owner=c.owner,rotation=c.rotation})
        if not preview then return nil,reason end
        total_steps=total_steps+preview.steps
        local best
        for n=2,#preview.points do
            local a,p=preview.points[n-1],preview.points[n]
            local ax=a.x-c.position.x-c.velocity.x*(c.delay+a.t)
            local ay=a.y-c.position.y-c.velocity.y*(c.delay+a.t)
            local az=a.z-c.position.z-c.velocity.z*(c.delay+a.t)
            local dx=p.x-a.x-c.velocity.x*(p.t-a.t)
            local dy=p.y-a.y-c.velocity.y*(p.t-a.t)
            local dz=p.z-a.z-c.velocity.z*(p.t-a.t)
            local square=dx*dx+dy*dy+dz*dz
            local q=square>1e-12 and math.max(0,math.min(1,-(ax*dx+ay*dy+az*dz)/square)) or 0
            local ex,ey,ez=ax+q*dx,ay+q*dy,az+q*dz
            local miss=sqrt(ex*ex+ey*ey+ez*ez)
            if not best or miss<best.miss then
                best={miss=miss,ex=ex,ey=ey,ez=ez,t=a.t+q*(p.t-a.t),n=n,
                    x=a.x+q*(p.x-a.x),y=a.y+q*(p.y-a.y),z=a.z+q*(p.z-a.z)}
            end
        end
        if not best or best.t<=0 then return nil,'native_preview_unreachable' end
        -- Native preview covers the whole first-flight horizon, but this
        -- certificate ends at the earlier intercept. A later wall is irrelevant.
        -- The final contact segment remains guarded: no foreign contact or
        -- resolved bounce is used to certify an intercept beyond an obstruction.
        local contact_segment=preview.contact and best.n==#preview.points
        if contact_segment and not c.belongs(preview.contact,c.target) then return nil,'native_preview_obstructed' end
        local uncertainty=.5*math.max(0,c.acceleration or 0)*(c.delay+best.t)^2
        if contact_segment then uncertainty=uncertainty+Vector3.length(c.velocity)*b.dt end
        if not finite(uncertainty) or uncertainty>tolerance then return nil,'uncertain_motion' end
        if best.miss+uncertainty<=tolerance*.25
            or (contact_segment or pass==MAX_NATIVE_PASSES31) and best.miss+uncertainty<=tolerance then
            local points=preview.points
            for n=#points,best.n+1,-1 do points[n]=nil end
            points[best.n]={x=best.x,y=best.y,z=best.z,t=best.t}
            local distance=math.max(length,1)
            return {x=c.origin.x+direction.x*distance,y=c.origin.y+direction.y*distance,z=c.origin.z+direction.z*distance,
                impact_x=c.position.x+c.velocity.x*(c.delay+best.t),impact_y=c.position.y+c.velocity.y*(c.delay+best.t),
                impact_z=c.position.z+c.velocity.z*(c.delay+best.t),release_x=release.x,release_y=release.y,release_z=release.z,
                flight_time=best.t,delay=c.delay,time_to_hit=c.delay+best.t,uncertainty=uncertainty,
                native_path31=points,native_steps31=total_steps,native_passes31=pass,native_residual31=best.miss,
                native_horizon31=b.horizon,source='native-drag-preview-prediction',gravity=b.integrator.gravity}
        end
        if contact_segment then return nil,'native_preview_contact_before_intercept' end
        local travelled=sqrt((best.x-release.x)^2+(best.y-release.y)^2+(best.z-release.z)^2)
        if travelled<.01 then return nil,'native_preview_unreachable' end
        direction=Vector3.normalize(direction-Vector3(best.ex,best.ey,best.ez)/travelled)
        if not vector(direction) then return nil,'native_preview_failed' end
    end
    return nil,'native_preview_unreachable'
end
function M.new()
    local self={unit=nil,weapon=nil,last=nil,cache=nil}
    function self:reset() self.unit=nil;self.weapon=nil;self.last=nil;self.cache=nil end
    function self:sample(unit,weapon,t,v)
        if not vector(v) or not finite(t) then return nil end
        if self.unit~=unit or self.weapon~=weapon then self:reset();self.unit=unit;self.weapon=weapon end
        local last=self.last
        local acceleration=0
        if last and t>last.t and t-last.t<=.25 then
            local dt=t-last.t
            acceleration=sqrt((v.x-last.x)^2+(v.y-last.y)^2+(v.z-last.z)^2)/dt
        elseif last and t==last.t then
            -- Native velocity can change during the same fixed time. No
            -- elapsed time means acceleration cannot be bounded safely.
            if v.x~=last.x or v.y~=last.y or v.z~=last.z then
                self.last={t=t,x=v.x,y=v.y,z=v.z,acceleration=math.huge}
                return math.huge
            end
            return last.acceleration or 0
        elseif last and t<last.t then self:reset();self.unit=unit;self.weapon=weapon end
        self.last={t=t,x=v.x,y=v.y,z=v.z,acceleration=acceleration}
        return acceleration
    end
    return self
end
function M.install(shared)
    local mod=shared.mod
    local tracker=M.new()
    mod._projectile_intercept=tracker
    if mod._native_range136 then mod._native_range136.drag_preview31=M.native_drag_budget31 end
    local function extension(unit,name)
        local ok,v=pcall(ScriptUnit.has_extension,unit,name)
        return ok and v or nil
    end
    local function velocity(unit)
        local ext=extension(unit,'locomotion_system')
        if not ext or type(ext.current_velocity)~='function' then return nil end
        local ok,v=pcall(ext.current_velocity,ext)
        return ok and vector(v) and v or nil
    end
    local function clear_path(pw,origin,aim,target,filter)
        local delta=aim-origin
        local distance=Vector3.length(delta)
        if not finite(distance) or distance<.01 then return false end
        local ok,hit,_,_,_,actor=pcall(PhysicsWorld.raycast,pw,origin,delta/distance,distance,
            'closest','collision_filter',filter,'types','both')
        if not ok then return false end
        if hit==nil or hit==false then return true end
        if hit~=true or not actor then return false end
        local valid,u=pcall(Actor.unit,actor)
        return valid and u~=nil and shared._hit_belongs_to_target(u,target)==true
    end
    local function clear_forecast(f,target,filter,radius)
        local _,owner,_,world=shared._direct_local_context()
        if not world then return false end
        local function segment(from,to)
            if not clear_path(world,from,to,target,filter) then return false end
            local clear,why=M.swept_clear146(world,from,to,radius,filter,target,owner,shared._hit_belongs_to_target,
                f.native_path31 and 'both' or nil)
            f.collision_scope146=why
            -- Older offline fixtures have no sweep API. Mark that provenance;
            -- never describe their centre-line test as swept collision evidence.
            return f.native_path31 and clear==true or not f.native_path31 and clear~=false
        end
        if f.native_path31 then
            local points=f.native_path31
            for n=2,#points do
                local a,b=points[n-1],points[n]
                if not segment(Vector3(a.x,a.y,a.z),Vector3(b.x,b.y,b.z)) then return false end
            end
            return #points>=2
        end
        local release=Vector3(f.release_x,f.release_y,f.release_z)
        local impact=Vector3(f.impact_x,f.impact_y,f.impact_z)
        local gravity=f.gravity or 0
        if gravity==0 then return segment(release,impact) end
        local flight=f.flight_time
        local initial=(impact-release)/flight+Vector3(0,0,.5*gravity*flight)
        local pieces=math.min(32,math.max(2,math.ceil(flight/.04)))
        local previous=release
        for i=1,pieces do
            local t=flight*i/pieces
            local point=release+initial*t-Vector3(0,0,.5*gravity*t*t)
            if not segment(previous,point) then return false end
            previous=point
        end
        return true
    end
    function shared._projectile_aim_point(target,origin,t,profile)
        if not target or target.smart_melee or target.objective then return nil end
        target.projectile_prediction_reason=nil
        target.projectile_forecast146=nil
        local _,player=shared._direct_local_context()
        if not player then return nil,nil,true end
        local w=profile or shared._weapon_aim_profile(player)
        if not w or w.owner_epoch18~=(mod._targeting_context_epoch18 or 0) then
            target.projectile_prediction_reason='profile_context_invalid'
            return nil,nil,true
        end
        -- The Staff release profile is deliberately rebuilt for the selected
        -- native successor, so its action name can differ from the running
        -- charge. Its source generation must still be the current one.
        if w.release_now then
            local wa=shared._read_component(player,'weapon_action')
            if not wa or wa.template_name~=w.template_name or wa.action_context_id~=w.action_context18
                or wa.start_t~=w.action_start18 then
                target.projectile_prediction_reason='profile_action_generation_invalid'
                return nil,nil,true
            end
        end
        local action=w and w.damage_action
        local name=w and w.template_name or ''
        if not action or not w.mode or w.mode.family~='projectile' then tracker:reset();return nil end
        -- Retain specialized native owners outside the staff-spawn / native-shoot scope.
        if not name:find('forcestaff_',1,true) and action.kind~='shoot_projectile' then tracker:reset();return nil end
        local function unsupported(reason)
            tracker:reset();target.projectile_prediction_reason=reason
            return nil,nil,true -- automatic fire must not silently treat this as hitscan
        end
        local config146=w.mode.configuration
        local projectile=(config146 and (config146.projectile or config146.projectile_template)) or action.projectile_template
        local locomotion=projectile and projectile.locomotion_template
        local params=locomotion and locomotion.spawn_projectile_parameters
        local integrator=locomotion and locomotion.integrator_parameters
        -- No leading for Inferno stream, Electro chain, Voidblast marker,
        -- true flight/homing or an unclassified native projectile trajectory.
        if action.track_towards_target then
            tracker:reset();target.projectile_prediction_reason='native_homing_owner'
            return nil -- explicit delegation to the existing native homing controller
        end
        local native_shoot=false
        local inherit_owner=0
        if not params and integrator and action.kind=='shoot_projectile' then
            local launch=locomotion.trajectory_parameters and locomotion.trajectory_parameters[action.throw_type or 'shoot']
            local function zero_offset(box)
                if not box then return true end
                local ok,v=pcall(box.unbox,box)
                return ok and vector(v) and v.x==0 and v.y==0 and v.z==0
            end
            if launch and launch.locomotion_state=='manual_physics'
                and launch.speed_charge_duration==0 and launch.rotation_charge_duration==0
                and zero_offset(launch.rotation_offset_initial) and zero_offset(launch.rotation_offset_maximal)
                and finite(launch.speed_initial) and finite(launch.speed_maximal) then
                params=M.launch_parameters146(launch)
                -- AimProjectile.aim_parameters clamps maximal >= initial, then
                -- selects maximal at zero charge duration. Player ActionShootProjectile
                -- passes speed/direction directly; fill_integration_data sets speed*direction.
                -- The similarly named inheritance setting is consumed by minion throws,
                -- not this player launch path. Never inherit merely because it is present.
                inherit_owner=0
                native_shoot=true
            end
        end
        if not params or not integrator or not finite(integrator.gravity)
            or integrator.true_flight_template
            or locomotion.true_flight_template or integrator.use_actor_mass_radius
            or action.track_towards_target or action.spawn_node then return unsupported('native_trajectory_unmodeled') end
        local has_drag=(integrator.drag_coefficient or 0)~=0 and (integrator.air_density or 0)~=0
        local native_budget
        if has_drag then
            local session=Managers and Managers.state and Managers.state.game_session
            local dt=session and session.fixed_time_step
            if not finite(dt) then return unsupported('native_step_unavailable') end
            local reason
            native_budget,reason=M.native_drag_budget31(w,dt)
            if not native_budget then return unsupported(reason) end
            local data=extension(player,'unit_data_system')
            if data and type(data.is_resimulating)=='function' then
                local ok,resim=pcall(data.is_resimulating,data)
                if not ok or resim then return unsupported('native_resimulation') end
            end
        end
        if not native_shoot and integrator.gravity~=0 then return unsupported('native_spawn_gravity_unmodeled') end
        if params.pitch_offset and ((tonumber(params.pitch_offset.min) or 0)~=0
            or (tonumber(params.pitch_offset.max) or 0)~=0) then return unsupported('native_pitch_offset_unmodeled') end
        local function veto(reason)
            tracker.cache=nil
            target.projectile_prediction_reason=reason
            -- Third result distinguishes a failed required forecast from a
            -- hitscan/channel/homing mode which legitimately bypasses leading.
            return nil,nil,true
        end
        if not vector(origin) or not finite(t) then return veto('invalid_context') end
        local p=shared._candidate_point(target)
        local v=velocity(target.unit)
        if not vector(p) or not v then return veto('motion_unavailable') end
        local key=w.mode_key or name
        local delay=w.mode and w.mode.first_shot_delay or action.fire_time
        if not finite(delay) then return veto('timing_unavailable') end
        local wa=shared._read_component(player,'weapon_action')
        -- live_description already returns a remaining fixed-clock delay.
        -- Subtract elapsed action time only from a static startup estimate.
        if not w.mode.next_shot_observed and wa and type(wa.start_t)=='number' and wa.current_action_name==w.damage_action_name then
            local fixed=require('scripts/utilities/fixed_frame').get_latest_fixed_time()
            delay=math.max(0,delay-math.max(0,fixed-wa.start_t))
        end
        if name:find('forcestaff_',1,true) and shared._staff_prediction_delay and not w.release_now then
            local remaining=shared._staff_prediction_delay(player)
            if remaining==nil or not finite(remaining) or remaining<0 or remaining>3 then return veto('charge_timing_unavailable') end
            delay=delay+remaining
        end
        local spawn=origin
        local first=shared._read_component(player,'first_person')
        local rotation=first and first.rotation
        if rotation then
            -- At most two native offset boxes; do not allocate an array every
            -- tracking/fire-admission query.
            local box=params.spawn_offset
            if box then
                local ok,offset=pcall(function() return Quaternion.rotate(rotation,box:unbox()) end)
                if not ok or not vector(offset) then return veto('muzzle_unavailable') end
                spawn=spawn+offset
            end
            box=action.spawn_offset
            if box then
                local ok,offset=pcall(function() return Quaternion.rotate(rotation,box:unbox()) end)
                if not ok or not vector(offset) then return veto('muzzle_unavailable') end
                spawn=spawn+offset
            end
        elseif params.spawn_offset or action.spawn_offset then return veto('muzzle_unavailable') end
        local owner=shared._read_component(player,'locomotion')
        local owner_v=owner and owner.velocity_current
        if owner_v and not vector(owner_v) then return veto('owner_motion_unavailable') end
        if native_budget and delay>0 and not vector(owner_v) then return veto('owner_motion_unavailable') end
        -- Inputs to the forecast, including mode, velocity, charge timing,
        -- and rotation-derived muzzle offsets, must all match before reuse.
        local vx,vy,vz=0,0,0
        if vector(owner_v) then vx,vy,vz=owner_v.x,owner_v.y,owner_v.z end
        local fuse=projectile.damage and projectile.damage.fuse
        -- Impact-activated fuse starts AFTER contact: it is not flight lifetime.
        -- Three seconds remains a solver work horizon when lifetime is unknown,
        -- explicitly NOT a measured physical reach for candidate discovery.
        local lifetime=fuse and not fuse.impact_triggered and tonumber(fuse.fuse_time) or nil
        if native_budget then lifetime=native_budget.horizon
        elseif not lifetime or lifetime<=0 then lifetime=3 end
        local cached=tracker.cache
        if cached and cached.unit==target.unit and cached.key==key and cached.t==t
            and cached.epoch==w.owner_epoch18 and cached.context==w.action_context18
            and cached.start==w.action_start18 and cached.configuration==w.mode.configuration_index146
            and cached.action==action and cached.params==params and cached.filter==integrator.collision_filter
            and cached.x==origin.x and cached.y==origin.y and cached.z==origin.z
            and cached.px==p.x and cached.py==p.y and cached.pz==p.z
            and cached.vx==v.x and cached.vy==v.y and cached.vz==v.z
            and cached.ox==vx and cached.oy==vy and cached.oz==vz
            and cached.sx==spawn.x and cached.sy==spawn.y and cached.sz==spawn.z
            and cached.delay==delay and cached.speed==params.initial_speed
            and cached.gravity==integrator.gravity and cached.drag==integrator.drag_coefficient
            and cached.lifetime==lifetime and cached.radius==integrator.radius
            and cached.air_density==integrator.air_density and cached.mass==integrator.mass
            and cached.native_dt==(native_budget and native_budget.dt)
            and cached.inherit_owner==inherit_owner then
            -- A cached *trajectory* is not a cached collision result. Physics
            -- can introduce an obstacle even within the same reported time.
            local forecast=cached.forecast
            local visible=shared._ray_first_hit(origin,p,target.unit,false)
            local clear=visible and clear_forecast(forecast,target.unit,integrator.collision_filter,integrator.radius)
            if clear then
                target.projectile_prediction_reason=forecast.source
                target.projectile_forecast146=forecast
                return Vector3(forecast.aim_x,forecast.aim_y,forecast.aim_z),forecast,true
            end
            return veto('obstructed')
        end
        local acceleration=tracker:sample(target.unit,key,t,v)
        local request={origin=spawn,position=p,velocity=v,speed=params.initial_speed,
            gravity=integrator.gravity,ballistic_native=native_shoot,delay=delay,owner_velocity=owner_v,
            inherit_owner_velocity_percentage=inherit_owner,
            acceleration=acceleration,tolerance=(integrator.radius or .1)+.28,
            lifetime=lifetime}
        local result,reason
        if native_budget then
            request.budget=native_budget;request.world=shared._physics_world();request.owner=player;request.rotation=rotation
            request.target=target.unit;request.belongs=shared._hit_belongs_to_target
            result,reason=M.solve_native_drag31(request)
        else result,reason=M.solve(request) end
        if not result then return veto(reason) end
        local aim=Vector3(result.x,result.y,result.z)
        -- Convert spawn-relative direction to the current camera. Spawn offsets
        -- must not turn a 20cm parallax into a different firing direction.
        aim=origin+(aim-spawn)
        local seen=shared._ray_first_hit(origin,p,target.unit,false)
        -- Start from the future muzzle, not the current position. This is
        -- the same future spawn used by the quadratic solver for owner motion.
        local path=seen and clear_forecast(result,target.unit,integrator.collision_filter,integrator.radius)
        if not path then return veto('obstructed') end
        result.radius=(integrator.radius or .1)+.28
        result.unit=target.unit;result.weapon=key;result.at=t
        result.angle=math.atan(result.radius/math.max(.1,Vector3.length(aim-origin)))
        tracker.cache={unit=target.unit,key=key,t=t,action=action,params=params,
            epoch=w.owner_epoch18,context=w.action_context18,start=w.action_start18,
            configuration=w.mode.configuration_index146,
            filter=integrator.collision_filter,delay=delay,speed=params.initial_speed,
            gravity=integrator.gravity,drag=integrator.drag_coefficient,lifetime=lifetime,radius=integrator.radius,
            air_density=integrator.air_density,mass=integrator.mass,native_dt=native_budget and native_budget.dt,
            inherit_owner=inherit_owner,
            x=origin.x,y=origin.y,z=origin.z,px=p.x,py=p.y,pz=p.z,
            vx=v.x,vy=v.y,vz=v.z,ox=vx,oy=vy,oz=vz,
            sx=spawn.x,sy=spawn.y,sz=spawn.z,forecast=result}
        target.projectile_prediction_reason=result.source
        result.aim_x,result.aim_y,result.aim_z=aim.x,aim.y,aim.z
        target.projectile_forecast146=result
        return aim,result,true
    end
    function shared._projectile_fire_alignment(target,origin,fwd,t,profile)
        local aim,forecast,required=shared._projectile_aim_point(target,origin,t,profile)
        if not aim then
            if required then return false,nil,target.projectile_prediction_reason end
            return nil
        end
        local aligned=shared._angle(fwd,aim-origin)<=forecast.angle
        if aligned and mod._spread57 and shared._safe_setting
            and shared._safe_setting('smart_spread_gate56',true) then
            local player=mod._cached_player and mod._cached_player.player_unit
            local w=profile or (player and shared._weapon_aim_profile(player))
            local ok,allowed=pcall(mod._spread57.allows,mod._spread57,{fresh=true,
                player=player,target=target.unit,profile=w,position=origin,
                direction=fwd,distance=target.distance,zone=target.hit_zone,now=t,
                requested=target,disabler=target.disabler==true,
                force_head=target.force_headshot==true})
            if ok and allowed==false then return false,forecast,'projectile_spread146' end
        end
        return aligned,forecast
    end
end
return M
