-- HOTFIX57: source-backed read-only adapters for all main ranged families.
return function(shared)
    local _ENV=shared
    if setfenv then setfenv(1,shared) end
    local mod=shared.mod
    local _read_component=shared._read_component
    local _breed=shared._breed
    local _health_alive=shared._health_alive
    local _is_training_mode=shared._is_training_mode
    local _enemy_units=shared._enemy_units
    local ok_recoil,Recoil=pcall(require,'scripts/utilities/recoil')
    local ok_aim,AimProjectile=pcall(require,'scripts/utilities/aim_projectile')
    local ok_loco,ProjectileTemplates=pcall(require,
        'scripts/settings/projectile_locomotion/projectile_locomotion_templates')
    local ok_loco_states,ProjectileLocomotionSettings=pcall(require,
        'scripts/settings/projectile_locomotion/projectile_locomotion_settings')

    local function weapon_ext(player)
        local ok,res=pcall(ScriptUnit.has_extension,player,'weapon_system')
        return ok and res or nil
    end
    local function native_recoil(player,we)
        if not ok_recoil or not Recoil or type(Recoil.weapon_offset)~='function'
            or not we or type(we.recoil_template)~='function' then return nil,nil end
        local ok,yaw,pitch=pcall(function()
            local uda=ScriptUnit.has_extension(player,'unit_data_system')
            if not uda then return nil,nil end
            local template=we:recoil_template()
            if not template then return 0,0 end -- Native weapon has no recoil template.
            local component=uda:read_component('recoil')
            if not component then return nil,nil end
            local p,y=Recoil.weapon_offset(template,component,
                uda:read_component('movement_state'),uda:read_component('locomotion'),
                uda:read_component('inair_state'))
            if type(y)~='number' or y~=y or math.abs(y)==math.huge
                or type(p)~='number' or p~=p or math.abs(p)==math.huge then
                return nil,nil
            end
            return y,p
        end)
        if not ok then return nil,nil end
        return yaw,pitch
    end
    local function hostile(player,unit)
        if not _health_alive(unit) then return false end
        local breed,name,tags=_breed(unit)
        if type(breed)~='table' then return false end
        if tags and tags.witch then
            local core=get_mod('SmartCombatCore')
            local dh=core and core.daemonhost_policy
            if not (dh and dh.attackable(unit,breed)) then return false end
        end
        if CLOSE_BURSTER_NAMES[name] then return false end
        local systems=Managers.state and Managers.state.extension
        local sides=systems and systems:system('side_system')
        local side=sides and sides.side_by_unit and sides.side_by_unit[player]
        local lookup=side and side.enemy_units_lookup
        if type(lookup)=='table' and not _is_training_mode() then
            return lookup[unit]~=nil
        end
        local enemies=_enemy_units(player,nil)
        for i=1,#enemies do if enemies[i]==unit then return true end end
        return false
    end
    local function get_projectile_data(profile)
        local fc=profile.mode and profile.mode.configuration or {}
        local projectile=type(fc)=='table' and fc.projectile
            or (profile.damage_action and profile.damage_action.projectile_template)
        if type(projectile)~='table' then return nil end
        local loco=projectile.locomotion_template
        if type(loco)=='string' and ok_loco then loco=ProjectileTemplates[loco] end
        if type(loco)~='table' or type(loco.integrator_parameters)~='table' then return nil end
        local integrator=loco.integrator_parameters
        local action=profile.damage_action or {}
        local throw_type=action.throw_type or 'shoot'
        local throw=loco.trajectory_parameters and loco.trajectory_parameters[throw_type]
        if type(throw)~='table' then return nil end
        -- Engine-driven, true-flight, deploy and other states are not this
        -- velocity-Verlet model. A missed classification must not delay fire.
        local movement=throw.locomotion_state
        local manual=(ok_loco_states and ProjectileLocomotionSettings
            and ProjectileLocomotionSettings.states
            and ProjectileLocomotionSettings.states.manual_physics) or 'manual_physics'
        if movement and movement~=manual then return nil end
        if (tonumber(throw.aim_max_number_of_bounces) or 0)>0 then return nil end
        local m,r=tonumber(integrator.mass),tonumber(integrator.radius)
        local a=tonumber(integrator.air_density)
        local drag=tonumber(integrator.drag_coefficient)
        local g=tonumber(integrator.gravity)
        -- Nil drag_coefficient is legal in native integration (air_drag=0).
        -- A nonzero drag coefficient does require a defined air_density.
        if not m or not r or not g or m<=0 or r<0 or r>3 or g<0
            or integrator.use_actor_mass_radius or integrator.true_flight_template
            or integrator.use_generous_bouncing then return nil end
        if drag~=nil and (drag<0 or not a or a<0) then return nil end
        drag=drag or 0
        a=a or 0
        local filter=integrator.collision_filter
        -- True-flight, homing, bounces, nonstandard collision and status effects
        -- may diverge from HitScan.raycast. Never veto them from a line trace.
        if filter~='filter_player_character_shooting_projectile'
            and filter~='filter_player_character_shooting_magic_projectile'
            and filter~='filter_player_character_shooting_raycast' then return nil end
        local air_drag=.5*drag*(math.pi*r*r)*a/m
        if air_drag>10 or g>100 then return nil end
        local damage=projectile.damage or {}
        local impact=damage.impact or {}
        local fuse=damage.fuse or {}
        local explosive=(profile.mode and profile.mode.explosive==true)
            or impact.explosion_template~=nil or fuse.explosion_template~=nil
        return {loco=loco,throw_type=throw_type,
            air_drag=air_drag,gravity=g,explosive=explosive,
            predictable=ok_aim and type(AimProjectile.aim_parameters)=='function'}
    end
    local function family_info(player,profile)
        local mode=profile and profile.mode
        if not mode then return nil end
        if mode.family=='pellets' or mode.family=='single-shell' then
            return {shotshell=mode.shotshell}
        elseif mode.family=='stream' then
            local we=weapon_ext(player)
            if not we or type(we.size_of_flame_template)~='function' then return {} end
            local ok,flame=pcall(we.size_of_flame_template,we)
            if not ok or type(flame)~='table' then return {} end
            return {flame={range=tonumber(flame.range),spread_angle=tonumber(flame.spread_angle)}}
        elseif mode.family=='projectile' then
            return {projectile=get_projectile_data(profile)}
        end
        return {}
    end
    mod._spread57=mod:io_dofile(
        'SmartAiming/scripts/mods/SmartAiming/SmartAimingSpread').new({
        read_spread=function(player,profile)
            -- Read native shooting spread WITHOUT a second shotshell overlay:
            -- the specialised sampler applies shotshell spread exactly once.
            local yaw,pitch,min_ratio,max_ratio=mod._penance_spread:current_spread_axes(player,nil)
            local we=weapon_ext(player)
            if (not yaw or not pitch) and we and type(we.spread_template)=='function' then
                local templ=we:spread_template()
                if not templ then yaw,pitch,min_ratio,max_ratio=0,0,0,1 end
            end
            local shots=_read_component(player,'shooting_status')
            local sy,sp=native_recoil(player,we)
            local lower=max_ratio and max_ratio>0 and (min_ratio or 0)/max_ratio or 0
            return yaw,pitch,shots and shots.num_shots or nil,sy,sp,lower
        end,
        family_info=family_info,
        launch_projectile=function(c,dir,projectile)
            if not projectile or not projectile.predictable then return nil end
            -- Same analytic launch helper used by native ActionShootProjectile,
            -- invoked read-only with a sample orientation. It does not fire.
            local forward=Quaternion.look(dir)
            local params=AimProjectile.aim_parameters(c.position,Quaternion.identity(),
                forward,projectile.loco,projectile.throw_type,0)
            if not params or not params.direction or not params.position then return nil end
            return {position=params.position,direction=params.direction,speed=params.speed,
                gravity=projectile.gravity,air_drag=projectile.air_drag}
        end,
        first_hit=function(pos,dir,max_distance,profile)
            return shared._shot_first_hit(pos,dir,max_distance,nil,profile)
        end,
        same_target=shared._hit_belongs_to_target,
        is_weak=function(unit,zone)
            local breed=_breed(unit)
            return shared._natural_weakspot(breed,zone)
        end,
        hostile=hostile,
        valid_zone=mod._fire_cycle.valid_zone,
        min_percent=function()
            return shared._safe_setting('smart_spread_min_coverage56',75)
        end,
        to_angles=shared._dir_to_yaw_pitch,
        to_direction=shared._forward_from_yaw_pitch,
        angle=shared._angle,
        distance=function(a,b) return Vector3.length(a-b) end,
        gravity=function(x,y,z) return Vector3(x,y,z) end,
        length=Vector3.length,
    })
end
