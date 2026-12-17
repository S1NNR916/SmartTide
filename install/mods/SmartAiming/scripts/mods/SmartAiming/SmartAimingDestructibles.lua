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
        self.hazard_cursor47=nil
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
    local function hazard_name47(ext)
        if not ext or ext._hazard_shape~='barrel' or method(ext,'current_state')~='idle' then return nil end
        local content=method(ext,'content')
        if content=='explosion' then return 'explosive_barrel' end
        if content=='fire' then return 'fire_barrel' end
    end
    function G:discover(t)
        self:session_check()
        if type(t)~='number' or t-self.last_scan<0.85 then return end
        self.last_scan=t
        -- Current game uses a separate HazardPropSystem registry. Recover
        -- existing/late-join barrels with the same bounded discovery owner.
        local hs=system('hazard_prop_system')
        local hm=hs and hs._unit_to_extension_map
        if type(hm)=='table' then
            local hc=self.hazard_cursor47
            for _=1,48 do
                local ok,unit,he=pcall(next,hm,hc)
                if not ok or not unit then hc=nil;break end
                hc=unit
                local name=hazard_name47(he)
                if name then
                    if not self.units[unit] or self.units[unit].name~=name then self:register(unit,name) end
                    if self.units[unit] then self.units[unit].hazard95=he end
                elseif self.units[unit] and self.units[unit].hazard95==he then
                    self.units[unit]=nil
                end
            end
            self.hazard_cursor47=hc
        end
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
        if not data then return false end
        if not live(unit) then self.units[unit]=nil;return false end
        local hazard=extension(unit,'hazard_prop_system')
        if data.hazard95 and hazard~=data.hazard95 then
            self.units[unit]=nil;return false
        end
        if hazard then
            if hazard_name47(hazard)~=data.name then
                if data.name=='explosive_barrel' or data.name=='fire_barrel' then self.units[unit]=nil end
                return false
            end
            data.hazard95=hazard
            return allowed==true
        end
        -- A registered native hazard must not fall through to a generic
        -- health/destructible contract after its native extension disappears.
        if data.hazard95 or not allowed then return false end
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
        local owner=mod._cached_player_unit
        local nearby=shared._nearby_enemy_units146
        local core=get_mod('SmartCombatCore')
        local guard=core and core.daemonhost_policy
        if not owner or type(nearby)~='function' or not guard then return false,0 end
        local units,known=nearby(owner,radius,point,false)
        if known~=true or #units>128 then return false,0 end
        local count,priority,value=0,false,0
        for _,unit in ipairs(units) do
            if live(unit) and shared._health_alive(unit) then
                local breed,_,tags=shared._breed(unit)
                if not breed or not guard.target_allowed(unit,breed) then return false,0 end
                count=count+1
                local important=tags and (tags.elite==true or tags.special==true or tags.monster==true)
                priority=priority or important==true
                value=value+(tags and tags.monster==true and 5 or important and 4 or 1)
            end
        end
        return count>=3 or priority,value
    end
    local function finite48(v)
        return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge
    end
    -- These are the game's native cover, health-cap and navmesh queries,
    -- not observations of future damage or movement. No action/state writes.
    local Hazard48=require('scripts/settings/hazard_prop/hazard_prop_settings')
    local Nav48=require('scripts/utilities/nav_queries')
    local DamageProfile49=require('scripts/utilities/attack/damage_profile')
    local DamageCalculation49=require('scripts/utilities/attack/damage_calculation')
    local Armor49=require('scripts/utilities/attack/armor')
    local Constants48=require('scripts/settings/player_character/player_character_constants')
    local function covered48(point,u,actor,breed)
        local world=shared._physics_world and shared._physics_world()
        local node=safe(Actor.node,actor)
        local pos=node and safe(Unit.world_position,u,node)
        if not world or not pos then return nil end
        local delta=pos-point
        local distance=Vector3.length(delta)
        local adjustment=breed.explosion_radius or 0
        if not finite48(distance) or not finite48(adjustment) or distance<=.001 then return nil end
        local hit_distance=math.max(distance-adjustment,0)
        if hit_distance<=.001 then return false end
        local ok,hit,_,_,_,cover=pcall(PhysicsWorld.raycast,world,pos,-delta/distance,.95*hit_distance,
            'closest','types','statics','collision_filter','filter_explosion_cover')
        if not ok then return nil end
        if not hit then return false end
        local cover_unit=cover and safe(Actor.unit,cover)
        -- Native cover with its own health does not stop queued explosions.
        if not cover_unit or not live(cover_unit) then return nil end
        local query,health=pcall(ScriptUnit.has_extension,cover_unit,'health_system')
        if not query then return nil end
        return not health
    end
    local function displacement_known48(u,point,breed,profile,ud)
        local keys=breed.hit_reaction_keys
        local catapult=keys and profile[keys.catapulting_template]
        if not catapult then return false end
        local locomotion=method(ud,'read_component','locomotion')
        local position=locomotion and locomotion.position
        local gravity=Constants48.gravity
        local node=safe(Unit.node,u,catapult.direction_from_node)
        local spine=node and safe(Unit.world_position,u,node)
        if not position or not spine or not finite48(gravity) or gravity<=0
            or not finite48(catapult.force) or catapult.force<=0
            or not finite48(catapult.z_force) or catapult.z_force<=0 then return false end
        local direction=Vector3.flat(spine-point)
        local length=Vector3.length(direction)
        if not finite48(length) or length<=.001 then return false end
        direction=direction/length
        local nav=Managers and Managers.state and Managers.state.nav_mesh
        local world=method(nav,'nav_world')
        local traverse=method(nav,'client_traverse_logic')
        if not world then return false end
        -- Require a level, connected game platform under the conservative
        -- native displacement envelope; no inference from health alone.
        local distance=catapult.force*(2*catapult.z_force/gravity)+2
        local previous=position
        for i=0,4 do
            local sample=position+direction*(distance*i/4)
            local projected=safe(Nav48.position_on_mesh,world,sample,.5,.5,traverse)
            if not projected or math.abs(projected.z-position.z)>.5 then return false end
            if i>0 and safe(Nav48.ray_can_go,world,previous,projected,traverse,.5,.5)~=true then return false end
            previous=projected
        end
        return true
    end
    -- Evaluate the native game's damage profile, not power_distribution as HP.
    -- Do NOT call DamageTakenCalculation.calculate_attack_result: it can spend
    -- an ability resource. This is a conservative pre-absorption forecast only.
    local function ordinary_exposure49(prop,u,actor,breed,template,point,hp,health,toughness,buff)
        local profile=template.damage_profile
        local native=Hazard48.explosion_settings
        local zone=actor and safe(shared.HitZone.get,u,actor)
        local armor=zone and safe(Armor49.armor_type,u,breed,zone.name,native.attack_type)
        local target=profile and safe(DamageProfile49.target_settings,profile,0)
        local lerp=profile and safe(DamageProfile49.lerp_values,profile,prop,0)
        local p=POSITION_LOOKUP and POSITION_LOOKUP[u]
        local pp=POSITION_LOOKUP and POSITION_LOOKUP[prop]
        local dist=p and pp and Vector3.distance(p,pp)
        if not live(prop) or not zone or not armor or armor~='player' or not target or not lerp
            or not finite48(dist) or not finite48(template.static_power_level)
            or template.damage_falloff~=false or profile.ignore_toughness~=true then return nil end
        local stats=method(buff,'stat_buffs')
        if type(stats)~='table' then return nil end
        -- Current native husk stats may be empty; calculate both visible and
        -- neutral-buff estimates, never rely on unseen protection or immunity.
        local function estimate(stat,extension49)
            return safe(DamageCalculation49.calculate,profile,template.damage_type,target,lerp,
                zone.name,template.static_power_level,native.charge_level,breed,nil,nil,false,false,false,
                false,false,false,native.attack_type,nil,stat,nil,extension49,false,
                health,toughness,armor,0,0,false,dist,u,nil,0,1,prop,prop,nil,0)
        end
        local neutral=estimate({},nil)
        local visible=estimate(stats,buff)
        if not finite48(neutral) or not finite48(visible) or neutral<0 or visible<0 then return nil end
        -- Allow only low predicted exposure with a reserve for stale remote
        -- modifiers. Not a guarantee of actual damage, nor a protection flag.
        return math.max(neutral,visible)*1.5
    end
    local function limited_exposure48(prop,u,actor,point,breed,template,center_distance,value)
        if value<4 or not template or not finite48(template.close_radius) or center_distance<template.close_radius then return false,'close-or-low-value' end
        local ud=extension(u,'unit_data_system')
        local health=extension(u,'health_system')
        local toughness=extension(u,'toughness_system')
        local buff=extension(u,'buff_system')
        local state=method(ud,'read_component','character_state')
        -- Only normal, supported movement states; disabled, falling and
        -- interacting players remain protected, including the local owner.
        local name=state and state.state_name
        if name~='walking' and name~='sprinting' then return false,'vulnerable-or-unknown-state' end
        local hp=method(health,'current_health')
        local percent=method(health,'current_health_percent')
        local tp=method(toughness,'current_toughness_percent')
        if not finite48(hp) or hp<=0 or not finite48(percent) or percent<.7
            or not finite48(tp) or tp<.5 then return false,'low-or-unknown-health' end
        if not buff or safe(buff.has_keyword,buff,'burning')~=false
            or safe(buff.has_keyword,buff,'damage_volume_burning')~=false then return false,'existing-hazard' end
        local cap
        if method(health,'is_invulnerable')==true then cap=0
        elseif method(buff,'has_keyword','limit_health_damage_taken')==true then
            local stats=method(buff,'stat_buffs')
            cap=stats and stats.max_health_damage_taken_per_hit
        end
        -- Husk stat_buffs is empty in 1.14; absence of a cap is UNKNOWN,
        -- not a zero estimate. Native barrel damage bypasses toughness.
        local qualified_cap=finite48(cap) and cap>=0 and cap<=hp*.1
        local predicted=not qualified_cap and ordinary_exposure49(prop,u,actor,breed,template,point,hp,health,toughness,buff)
        if not qualified_cap and (not finite48(predicted) or predicted>hp*.2 or hp-predicted<40) then
            return false,'ordinary-damage-reserve-unqualified49'
        end
        local profile=template.damage_profile
        if not profile or profile.ignore_toughness~=true
            or not displacement_known48(u,point,breed,profile,ud) then return false,'displacement-unqualified' end
        local fraction=(qualified_cap and cap or predicted)/hp
        if not finite48(fraction) or fraction<0 or fraction>.2 then return false,'unqualified-risk-fraction50' end
        return true,qualified_cap and 'limited-native-cap-prediction' or 'limited-native-damage-prediction49',fraction
    end
    function G:barrel_team_safe48(prop,point,radius,fire,value)
        local sides=system('side_system')
        local owner=mod._cached_player_unit
        local side=sides and sides.side_by_unit and sides.side_by_unit[owner]
        local players=side and side.valid_player_units
        local hz=shared.HitZone
        local native=fire and Hazard48.fire_settings or Hazard48.explosion_settings
        local template=native and native.explosion_template
        if type(players)~='table' or #players<1 or #players>8 or not hz
            or not template or template.radius~=radius then return false,'unknown-team-or-template' end
        local found,exposed,aggregate=false,0,0
        local seen={}
        for _,u in ipairs(players) do
            if u==owner then found=true end
            if live(u) and not seen[u] then
                seen[u]=true
                local breed=shared._breed(u)
                local names=safe(hz.get_actor_names,u,hz.hit_zone_names.center_mass)
                local actor=names and names[1] and safe(Unit.actor,u,names[1])
                local center=actor and safe(Actor.position,actor)
                if not breed or not center then return false,'unknown-center' end
                local pad=breed.broadphase_radius or 1
                if not finite48(pad) or pad<0 then return false,'unknown-breed-radius' end
                local reach=radius+pad*.5
                local d=Vector3.length_squared(center-point)
                if not finite48(d) or d<0 then return false,'unknown-distance' end
                -- Fire has a distinct persistent native liquid spread. Its
                -- footprint/escape remains unresolved; never equate cover
                -- or a per-hit health cap with protection from repeated fire.
                if fire and d<=math.max(reach,radius+2)^2 then return false,'persistent-fire-unqualified' end
                if not fire and d<=reach*reach then
                    local cover=covered48(point,u,actor,breed)
                    if cover==nil then return false,'unknown-native-cover' end
                    if not cover then
                        exposed=exposed+1
                        local node=safe(Actor.node,actor)
                        local pos=node and safe(Unit.world_position,u,node)
                        if not pos then return false,'unknown-native-hit-position' end
                        local hit_distance=math.max(0,Vector3.length(pos-point)-(breed.explosion_radius or 0))
                        if not finite48(hit_distance) then return false,'unknown-native-hit-distance' end
                        local allowed,why,fraction=limited_exposure48(prop,u,actor,point,breed,template,hit_distance,value)
                        if not allowed then return false,why end
                        -- Each teammate independently passes every existing
                        -- native-state and platform safeguard. Use the same
                        -- conservative total fractional HP budget as the old
                        -- single-recipient ceiling, not a head-count veto.
                        if not finite48(fraction) then return false,'unqualified-team-risk50' end
                        aggregate=aggregate+fraction
                        if aggregate>.2 then return false,'aggregate-exposure-budget50' end
                    end
                end
            end
        end
        return found,found and (exposed>0 and 'limited-native-team-exposure-prediction50' or 'no-qualified-exposure') or 'owner-missing'
    end
    function G:point(unit,staff_totem)
        local data=self.units[unit]
        if not data or not self:damageable(unit,staff_totem) then return nil end
        local hazard=extension(unit,'hazard_prop_system')
        if hazard and hazard_name47(hazard)==data.name then
            for _,name in ipairs({'c_intact_destructible','c_intact'}) do
                local index=safe(Unit.find_actor,unit,name)
                local actor=index and safe(Unit.actor,unit,index)
                local point=actor and safe(Actor.position,actor)
                if point then return point end
            end
            return nil
        end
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
        local hazard=extension(unit,'hazard_prop_system')
        if hazard and hazard_name47(hazard)==data.name then
            local colliders=hazard._intact_colliders
            if type(colliders)~='table' then return false end
            for _,intact in ipairs(colliders) do
                if actor and actor==intact then return true end
            end
            return false
        end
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
            local hazard=extension(unit,'hazard_prop_system')
            if radius and hazard and hazard_name47(hazard)==data.name then
                local node=safe(Unit.node,unit,'c_explosion')
                local center=node and safe(Unit.world_position,unit,node)
                if center then
                    local value
                    benefit,value=self:enemy_benefit(center,radius)
                    if benefit then
                        hazard_safe=self:barrel_team_safe48(unit,center,radius,data.name=='fire_barrel',value)
                    else hazard_safe=false end
                end
            elseif radius and not hazard then
                -- Legacy component charge/origin may differ. Keep its previous
                -- conservative exclusion and require exact registered template.
                local native=data.explosion
                hazard_safe=native and native.radius==radius and self:ally_clear(point,radius+2) or false
                benefit=hazard_safe and self:enemy_benefit(point,radius) or false
            end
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
    -- Defaults apply only to new settings. Existing saved choices are retained.
    -- Native current effect and team/benefit checks remain required.
    -- R8 audit (live log 2026-12-17): these are native components
    -- (scripts/components/components.lua `component()` stores them in the
    -- global Components table), not CLASS entries, so the hook by name stayed
    -- delayed for the whole session and no barrel was registered. Hook the
    -- component table itself, or its file once the game requires it.
    local function barrel_init88(ext,unit)
        local t=ext and ext._explosion_template
        local name=t and t.name
        if name=='explosive_barrel' or name=='fire_barrel' then
            G:register(unit or ext._unit,name,t)
        end
    end
    for _,spec in ipairs({{'Explosive','scripts/components/explosive'},
        {'ExplosiveOnImpact','scripts/components/explosive_on_impact'}}) do
        local class,path=spec[1],spec[2]
        local function apply_r8(tbl)
            if type(tbl)~='table' or type(tbl.init)~='function' then return end
            local hook_ok,hook_err=pcall(mod.hook_safe,mod,tbl,'init',barrel_init88)
            if not hook_ok and mod.warning then
                mod:warning('HOTFIX88: native optional barrel hook unavailable (%s): %s',class,tostring(hook_err))
            end
        end
        local components=rawget(_G,'Components')
        local tbl=type(components)=='table' and components[class] or nil
        if tbl then apply_r8(tbl)
        elseif type(mod.hook_require)=='function' then
            local ok,err=pcall(mod.hook_require,mod,path,apply_r8)
            if not ok and mod.warning then
                mod:warning('HOTFIX88: native optional barrel hook unavailable (%s): %s',class,tostring(err))
            end
        end
    end
    return G
end
return M
