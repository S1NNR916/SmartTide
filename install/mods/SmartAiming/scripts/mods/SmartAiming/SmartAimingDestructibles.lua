-- HOTFIX133: rotate bounded 96-prop totem discovery; avoid starvation behind unrelated registered props.
-- HOTFIX132: verified electric-orb totem path, not global objective auto-enable.
-- HOTFIX88: native objective destructibles, conservative ranged-only targets.
-- Registers on PropUnitDataExtension setup; bounded recovery for pre-existing
-- level units / late joins. No client writes, RPCs or changes to prop health.
local M = {}
function M.install(shared)
    local mod=shared.mod
    local Policy=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartDestructiblePolicy')
    local G={policy=Policy, units=setmetatable({}, {__mode='k'}), last_scan=-100,
        cursor=nil, scanned=0, added=0, selected=0, rejected=0, check_t=0,
        ammo_t=-100, ammo_value=nil, session=nil, mission_name=nil,
        totem_cursor=nil, totem_scan_calls=0, totem_scan_checked=0}
    mod._destructible88=G
    local function safe(fn,...)
        if type(fn)~='function' then return nil end
        local ok,value=pcall(fn,...)
        if ok then return value end
        return nil
    end
    local function extension(unit,system)
        return unit and ScriptUnit and safe(ScriptUnit.has_extension,unit,system) or nil
    end
    local function method(obj,name,...)
        return obj and safe(obj[name],obj,...) or nil
    end
    local function live(unit)
        return unit and Unit and safe(Unit.alive,unit)==true or false
    end
    local function system(name)
        local manager=Managers and Managers.state and Managers.state.extension
        return method(manager,'system',name)
    end
    local function current_mission()
        local state=Managers and Managers.state
        return state and method(state.mission,'mission_name') or nil
    end
    local function settings()
        local result={}
        for key,default in pairs(Policy.DEFAULTS) do
            result[key]=shared._safe_setting(key,default)
        end
        return result
    end
    function G:reset()
        self.units=setmetatable({}, {__mode='k'})
        self.cursor=nil
        self.totem_cursor=nil
        self.last_scan=-100
        self.check_t=0
        self.ammo_value=nil
        self.ammo_t=-100
    end
    function G:session_check()
        local new_session=Managers and Managers.state and Managers.state.extension
        local name=current_mission()
        if new_session~=self.session or name~=self.mission_name then
            self:reset()
            self.session=new_session
            self.mission_name=name
        end
    end
    function G:register(unit,name,explosion)
        if not unit or not Policy.spec(name) then return false end
        self:session_check()
        local previous=self.units[unit]
        if not previous then self.added=self.added+1 end
        self.units[unit]={name=name,explosion=explosion or (previous and previous.explosion)}
        return true
    end
    function G:known(unit)
        return unit and self.units[unit]~=nil or false
    end
    function G:enabled(name)
        return Policy.enabled(name,settings())
    end
    function G:discover(t)
        self:session_check()
        if type(t)~='number' or t-self.last_scan<0.85 then return end
        self.last_scan=t
        -- Unit data maps can be large. Inspect at most 192 entries on this tick;
        -- never enumerate all world objects in a fixed/render frame.
        local uds=system('unit_data_system')
        local map=uds and uds._unit_to_extension_map
        if type(map)~='table' then self.cursor=nil;return end
        local cursor=self.cursor
        for i=1,192 do
            local ok,unit,ext=pcall(next,map,cursor)
            if not ok then cursor=nil;break end
            cursor=unit
            if not unit then break end
            local breed=method(ext,'breed')
            if breed and Policy.spec(breed.name) and not self.units[unit] then
                self:register(unit,breed.name)
            end
            self.scanned=self.scanned+1
        end
        self.cursor=cursor
    end
    function G:damageable(unit,staff_totem,manual)
        local data=self.units[unit]
        local allowed=data and (manual or self:enabled(data.name) or
            (staff_totem==true and data.name=='nurgle_totem'))
        if not allowed or not live(unit) then return false end
        local health=extension(unit,'health_system')
        local destructible=extension(unit,'destructible_system')
        if not health and not destructible then return false end
        if health then
            if method(health,'is_alive')~=true or method(health,'is_invulnerable')==true
                or method(health,'is_unkillable')==true then return false end
            local hp=method(health,'current_health')
            if type(hp)~='number' or hp<=0 then return false end
        end
        if destructible then
            local d=destructible._destruction_info
            if d and type(d.current_stage_index)=='number'
                and d.current_stage_index<=0 then return false end
            if destructible._time_to_despawn then return false end
            local v=destructible._visibility_info
            if v and v.visible==false then return false end
            if destructible._physics_disabled==true then return false end
        end
        return true
    end
    function G:manual_surface(unit,actor)
        self:session_check()
        if not self:damageable(unit,false,true) or not self:objective_active(unit) then return false end
        return shared.Health and shared.Health.can_actor_collide_with_attack_type(unit,actor,'melee')==true
    end
    function G:objective_active(unit)
        local data=self.units[unit]
        if not data then return false end
        local spec=Policy.spec(data.name)
        if not spec or not spec.objective then return true end
        local sys=system('mission_objective_system')
        if not sys then return false end
        local target=extension(unit,'mission_objective_target_system')
        local objname=method(target,'objective_name')
        local group=method(target,'objective_group_id')
        if type(objname)=='string' and objname~='default' then
            if method(sys,'is_current_active_objective',objname,group)~=true then return false end
            local obj=method(sys,'active_objective',objname,group)
            local required_stage=method(target,'objective_stage')
            local active_stage=method(obj,'stage')
            if type(required_stage)=='number' and type(active_stage)=='number'
                and required_stage~=active_stage then return false end
            return true
        end
        -- The few mission-specific fallback mappings use ONLY actual native
        -- objective IDs found in 1.13.4; there is no name-substring guess.
        local by_mission=Policy.MISSION_OBJECTIVES[self.mission_name]
        local allowed=by_mission and by_mission[data.name]
        if not allowed then return false end
        for id in pairs(allowed) do
            if method(sys,'is_current_active_objective',id,0)==true then return true end
        end
        return false
    end
    function G:ammo(t)
        if t>=self.ammo_t and t-self.ammo_t<0.16 then return self.ammo_value end
        self.ammo_t=t
        self.ammo_value={known=false}
        local player=mod._cached_player_unit
        local ud=extension(player,'unit_data_system')
        local component=method(ud,'read_component','slot_secondary')
        if not component or not shared.Ammo then return self.ammo_value end
        local reserve=tonumber(component.current_ammunition_reserve)
        local max_reserve=tonumber(component.max_ammunition_reserve)
        local in_clip=safe(shared.Ammo.current_ammo_in_clips,component)
        local max_clip=safe(shared.Ammo.max_ammo_in_clips,component)
        if not reserve or not max_reserve or type(in_clip)~='number'
            or type(max_clip)~='number' or max_clip<=0 then return self.ammo_value end
        local total=in_clip+reserve
        local maximum=max_clip+max_reserve
        self.ammo_value={known=true,ratio=maximum>0 and total/maximum or 0,
            magazines=total/max_clip,clip=max_clip,total=total}
        return self.ammo_value
    end
    function G:ally_clear(point,radius)
        if not point or type(radius)~='number' or radius<=0 then return false end
        local sides=system('side_system')
        local owner=mod._cached_player_unit
        local side=sides and sides.side_by_unit and sides.side_by_unit[owner]
        local players=side and side.valid_player_units
        if type(players)~='table' or #players<1 then return false end
        local found_owner=false
        for i=1,#players do
            local u=players[i]
            if u==owner then found_owner=true end
            if live(u) then
                local p=safe(Unit.world_position,u,1)
                if not p then return false end
                if Vector3.length_squared(p-point)<radius*radius then return false end
            end
        end
        return found_owner
    end
    function G:enemy_benefit(point,radius)
        local sides=system('side_system')
        local owner=mod._cached_player_unit
        local side=sides and sides.side_by_unit and sides.side_by_unit[owner]
        local enemy_lookup=side and side.enemy_units_lookup
        if type(enemy_lookup)~='table' then return false end
        local seen,count=0,0
        for unit in pairs(enemy_lookup) do
            seen=seen+1
            if seen>128 then return false end -- unknown density: no explosive trigger
            if live(unit) then
                local p=safe(Unit.world_position,unit,1)
                if p and Vector3.length_squared(p-point)<=radius*radius then
                    count=count+1
                    if count>=3 then return true end
                end
            end
        end
        return false
    end
    function G:point(unit,staff_totem)
        local data=self.units[unit]
        if not data or not self:damageable(unit,staff_totem) then return nil end
        local preferred={'c_destructible','c_intact_destructible',
            'c_destructible_ice_01','c_destructible_ice_02','c_destructible_ice_03',
            'c_destructible_ice_04','c_destructible_ice_05'}
        for i=1,#preferred do
            local index=safe(Unit.find_actor,unit,preferred[i])
            local actor=index and safe(Unit.actor,unit,index)
            if actor then
                local p=safe(Actor.position,actor)
                if p then return p end
            end
        end
        return nil
    end
    function G:staff_electro_active()
        local player=mod._cached_player_unit
        local wa=player and shared._read_component(player,'weapon_action')
        return wa and wa.template_name=='forcestaff_p3_m1'
            and shared._safe_setting('auto_fire',true)==true
    end
    function G:shot_actor_ok(unit,actor,staff_totem)
        local data=self.units[unit]
        -- The common native LOS ray must recognize the physical totem's
        -- shootable actor even when the unrelated global dt88 toggle is OFF.
        -- This exception exists ONLY while the electric staff is equipped.
        local electro=data and data.name=='nurgle_totem' and self:staff_electro_active()
        if not data or not self:damageable(unit,staff_totem or electro) then return false end
        -- Reject broken mesh and generic collision proxies. Actor identity from
        -- the native shooting ray must match a declared destructible actor.
        local names={'c_destructible','c_intact_destructible','c_destructible_ice_01',
            'c_destructible_ice_02','c_destructible_ice_03','c_destructible_ice_04',
            'c_destructible_ice_05'}
        for i=1,#names do
            local index=safe(Unit.find_actor,unit,names[i])
            if index and actor==safe(Unit.actor,unit,index) then return true end
        end
        return false
    end
    -- Independent *staff-only* permission; standard destructibles and ammo
    -- saving settings stay unchanged, including default totem OFF.
    function G:staff_totem_valid(unit)
        local data=self.units[unit]
        return data and data.name=='nurgle_totem' and self:staff_electro_active()
            and self:damageable(unit,true) and self:objective_active(unit) or false
    end
    function G:staff_totem_candidate(cam,fwd,max_range)
        if not cam or not fwd or type(max_range)~='number' or max_range<=0 then
            return nil
        end
        self:discover(shared._now())
        local checked,best,best_score=0,nil,nil
        self.totem_scan_calls=self.totem_scan_calls+1
        local cursor=self.totem_cursor
        -- A dense map can register >96 props. Bounded iteration must rotate,
        -- or a late totem remains invisible to auto-LMB forever. Weak-key
        -- removals can invalidate a previous cursor; restart safely.
        for _=1,96 do
            local ok,unit,data=pcall(next,self.units,cursor)
            if not ok then
                cursor=nil
                ok,unit,data=pcall(next,self.units,nil)
            end
            if not ok or unit==nil then cursor=nil;break end
            cursor=unit
            checked=checked+1
            self.totem_scan_checked=self.totem_scan_checked+1
            if data and data.name=='nurgle_totem' and self:staff_totem_valid(unit) then
                local p=self:point(unit,true)
                if p then
                    local diff=p-cam
                    local dist=Vector3.length(diff)
                    if dist>=1.5 and dist<=max_range then
                        local err=shared._angle(fwd,diff)
                        if type(err)=='number' and err<=4*math.pi/180 then
                            -- Only native first-hit target; walls and alternate
                            -- actors are rejected, not guessed transparent.
                            local ok,visible=pcall(shared._ray_first_hit,cam,p,unit,true)
                            if ok and visible==true then
                                local score=err+dist/max_range*.10
                                if not best or score<best_score then
                                    best={unit=unit,objective=true,staff_totem=true,
                                        destructible88=true,point_box=Vector3Box(p)}
                                    best_score=score
                                end
                            end
                        end
                    end
                end
            end
        end
        self.totem_cursor=cursor
        return best
    end
    function G:admission(unit,point,visible,t)
        local data=self.units[unit]
        if not data then return false,'unregistered' end
        local spec=Policy.spec(data.name)
        if not spec then return false,'unsupported' end
        local team_safe=true
        local hazard_safe,benefit=nil,nil
        if spec.liquid then team_safe=self:ally_clear(point,8) end
        if spec.hazard then
            -- No inferred blast radius for miscellaneous environmental props.
            -- Only named, native explosion templates with a known radius qualify.
            local radius=spec.radius
            hazard_safe=radius and self:ally_clear(point,radius+2) or false
            benefit=hazard_safe and self:enemy_benefit(point,radius) or false
        end
        local admitted,reason=Policy.admit({name=data.name,settings=settings(),alive=live(unit),
            damageable=self:damageable(unit),line_of_sight=visible==true,
            active_objective=self:objective_active(unit),ally_safe=team_safe,
            hazard_safe=hazard_safe,beneficial=benefit,ammo=self:ammo(t)})
        return admitted,reason
    end
    function G:evaluate(cam,fwd,fov,max_distance)
        if not shared._safe_setting('dt88_enabled',true) then return nil end
        local t=shared._now()
        self:discover(t)
        local best,checked=nil,0
        for unit in pairs(self.units) do
            checked=checked+1
            if checked>=96 then break end
            if self:damageable(unit) then
                local p=self:point(unit)
                if p then
                    local diff=p-cam
                    local distance=Vector3.length(diff)
                    local err=distance>0.08 and shared._angle(fwd,diff) or math.huge
                    if distance>0.08 and distance<=max_distance and err<=fov then
                        local visible,_,_,zone=shared._ray_first_hit(cam,p,unit,true)
                        if visible then
                            local approved=self:admission(unit,p,true,t)
                            if approved then
                                local spec=Policy.spec(self.units[unit].name)
                                local score=shared._candidate_score(err,0,distance,true)
                                    +(spec.rank or 1)*0.03
                                if not best or score<best.score then
                                    best={unit=unit,point_box=Vector3Box(p),kind='objective',
                                        objective=true,destructible88=true,
                                        point_group='objective',hit_zone=zone,
                                        name=self.units[unit].name,weight=0,
                                        error=err,distance=distance,score=score}
                                end
                            else self.rejected=self.rejected+1 end
                        end
                    end
                end
            end
        end
        if best then self.selected=self.selected+1 end
        return best
    end
    function G:refresh(target,cam,fwd,fov,max_distance)
        if not target or not self:known(target.unit) then return nil end
        local p=self:point(target.unit)
        if not p then return nil end
        local diff=p-cam
        local d=Vector3.length(diff)
        if d<=0.08 or d>max_distance then return nil end
        local err=shared._angle(fwd,diff)
        if err>fov then return nil end
        local ok,_,_,zone=shared._ray_first_hit(cam,p,target.unit,true)
        if not ok or not self:admission(target.unit,p,true,shared._now()) then return nil end
        target.point_box:store(p)
        target.distance,target.error,target.hit_zone=d,err,zone
        return target
    end
    function G:fire_ok(target,cam,fwd)
        if not target or not target.destructible88 then return false end
        local p=self:point(target.unit)
        if not p then return false end
        local diff=p-cam
        local d=Vector3.length(diff)
        if d<=0.08 or d>(tonumber(shared._safe_setting('max_objective_distance',45)) or 45)
            then return false end
        local actual=shared._current_center_first_hits(cam,fwd,target.unit,d+1,true)
        if not actual then return false end
        return self:admission(target.unit,p,true,shared._now())
    end
    local original_alive=shared._target_alive
    shared._target_alive=function(unit,objective)
        if objective and G:known(unit) then return G:damageable(unit) end
        return original_alive(unit,objective)
    end
    -- One DMF registration per mod/method. Corruptor is installed later and
    -- read dynamically here; a second SmartAiming hook would replace this one
    -- on rehook-enabled DMF or be refused on rehook-disabled DMF.
    mod:hook_safe('PropUnitDataExtension','setup_from_component',function(ext,name)
        local unit=ext and ext._unit
        local ok=pcall(G.register,G,unit,name)
        if not ok then G.registration_errors=(G.registration_errors or 0)+1 end
        local growth=mod._growth15
        if unit and growth and type(growth.register)=='function' then
            local passed=pcall(growth.register,growth,unit,name)
            if not passed then growth.stats.errors=growth.stats.errors+1 end
        end
    end)
    -- Explosive props have a separate native component instead of PropData.
    -- They remain OFF by default. Even when enabled, ally and enemy checks
    -- MUST prove safety and benefit before admission.
    for _,class in ipairs({'Explosive','ExplosiveOnImpact'}) do
        local hook_ok,hook_err=pcall(mod.hook_safe,mod,class,'init',function(ext,unit)
            local t=ext and ext._explosion_template
            local name=t and t.name
            if name=='explosive_barrel' or name=='fire_barrel' then
                G:register(unit or ext._unit,name,t)
            end
        end)
        if not hook_ok and mod.warning then
            mod:warning('HOTFIX88: native optional barrel hook unavailable (%s): %s',class,tostring(hook_err))
        end
    end
    return G
end
return M
