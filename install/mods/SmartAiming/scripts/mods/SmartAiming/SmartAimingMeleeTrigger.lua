-- HOTFIX24: read-only native sweep-volume prediction, independently of camera assist.
-- No input hook, no reach/weapon mutation, no replacement for server hit validation.
return function(shared)
    local mod=shared.mod
    local function finite22(value)
        return type(value)=='number' and value==value and value>-math.huge and value<math.huge
    end
    function shared._melee_point_next22(status)
        if not status or not status.unit then return nil end
        local name=status.node_name
        if name=='__center_mass' and shared._center_mass_point then
            return shared._center_mass_point(status.unit)
        end
        if type(name)=='string' and name:sub(1,7)=='__zone:' and shared._zone_point then
            return shared._zone_point(status.unit,name:sub(8))
        end
        return shared._node_pos and name and shared._node_pos(status.unit,name) or nil
    end
    function mod.smartmelee_invalidate_next22(status,reason)
        local snapshot=mod._melee_candidates_next22
        if not status or not snapshot or status.source_generation22~=snapshot.generation then return false end
        for _,candidate in ipairs(snapshot.items) do
            if candidate.unit==status.unit then
                mod._melee_next_scan_t=0
                mod._melee_rescan_reason_next22=reason or 'native-point-invalidated'
                return true
            end
        end
        return false
    end
    local function native_local(player,point,pos,fwd)
        local ext=ScriptUnit and ScriptUnit.has_extension(player,'unit_data_system')
        if ext and ext.read_component then
            local ok,fp=pcall(ext.read_component,ext,'first_person')
            if ok and fp and fp.position and fp.rotation and Quaternion and Quaternion.inverse then
                local p=Quaternion.rotate(Quaternion.inverse(fp.rotation),point-fp.position)
                return p.x,p.y,p.z
            end
        end
        -- A conservative camera-space fallback for older compatible player rigs.
        if not pos or not fwd then return nil end
        local n=math.sqrt(fwd.x*fwd.x+fwd.y*fwd.y+fwd.z*fwd.z)
        if n<1e-6 then return nil end
        local fx,fy,fz=fwd.x/n,fwd.y/n,fwd.z/n
        local h=math.sqrt(fx*fx+fy*fy)
        if h<1e-6 then return nil end
        local rx,ry=fy/h,-fx/h
        local ux,uy,uz=ry*fz,-rx*fz,rx*fy-ry*fx
        local dx,dy,dz=point.x-pos.x,point.y-pos.y,point.z-pos.z
        return dx*rx+dy*ry,dx*fx+dy*fy+dz*fz,dx*ux+dy*uy+dz*uz
    end
    function shared._melee_contact24(player,point,action,template,pos,fwd)
        local core=get_mod('SmartCombatCore')
        local r=core and core._sms and core._sms.reach20
        if not point or not r or not r.contains24 then return false,'native-volume-unavailable' end
        local x,y,z=native_local(player,point,pos,fwd)
        if x==nil then return false,'native-orientation-unavailable' end
        return r:contains24(action,template,x,y,z)
    end
    -- R19 approach lead: a target closing on the player (native locomotion
    -- current_velocity) is inside the selected sweep volume when its native
    -- damage window runs, although not yet now. The player's part is clamped
    -- to the native walking move_speed 4 (an attack input ends sprint in
    -- Sprint.check) and scaled by the action's lowest native movement
    -- modifier. Horizontal only; the lead never exceeds 1.2 m. A prediction,
    -- not a hit: the trigger rechecks LOS and volume at every input step.
    local function velocity19(unit)
        local ok,ext=pcall(ScriptUnit.has_extension,unit,'locomotion_system')
        if not ok or not ext or type(ext.current_velocity)~='function' then return nil end
        local ok2,v=pcall(ext.current_velocity,ext)
        if not ok2 or not v or not finite22(v.x) or not finite22(v.y) then return nil end
        return v.x,v.y
    end
    local function move_modifier19(action)
        local curve=action and action.action_movement_curve
        if type(curve)~='table' then return 1 end
        local low=tonumber(curve.start_modifier) or 1
        for i=1,#curve do
            local m=type(curve[i])=='table' and tonumber(curve[i].modifier)
            if m and m<low then low=m end
        end
        return math.max(0,math.min(1,low))
    end
    function shared._melee_approach_r19(player,unit,point,action,template,pos,fwd,extra_t)
        local core=get_mod('SmartCombatCore')
        local r=core and core._sms and core._sms.reach20
        if not point or not unit or not player or not pos or not action or not r or not r.contains24 then return false end
        local dws,dwe=action.damage_window_start,action.damage_window_end
        if not finite22(dws) or not finite22(dwe) or dwe<dws or dws<0 then return false end
        local range=r:action(action,template)
        if not finite22(range) or range<=0 then return false end
        local ex,ey=velocity19(unit)
        if not ex then return false end
        local px,py=velocity19(player)
        px,py=px or 0,py or 0
        local ps=math.sqrt(px*px+py*py)
        if ps>4 then px,py=px*4/ps,py*4/ps end
        local k=move_modifier19(action)
        local vx,vy=ex-k*px,ey-k*py
        local speed=math.sqrt(vx*vx+vy*vy)
        if not finite22(speed) or speed<.5 then return false end
        local dx,dy=point.x-pos.x,point.y-pos.y
        local dl=math.sqrt(dx*dx+dy*dy)
        if dl<1e-3 or -(dx*vx+dy*vy)/dl<.5 then return false end
        extra_t=finite22(extra_t) and extra_t>0 and math.min(extra_t,.6) or 0
        for i=1,2 do
            local local_t=i==1 and dws or (dws+dwe)*.5
            local lead=math.min(1.2,speed*(extra_t+local_t))
            local s=lead/speed
            local x,y,z=native_local(player,Vector3(point.x+vx*s,point.y+vy*s,point.z),pos,fwd)
            if finite22(x) and finite22(y) and finite22(z) and x*x+y*y+z*z<=range*range
                and r:contains24(action,template,x,y,z,i==2 and local_t or nil)==true then
                return true,lead,extra_t+local_t
            end
        end
        return false
    end
    -- NEXT22: one bounded view of points admitted by the existing sensor.
    -- It is a proposal, not an input lease or an observed native hit. The
    -- offensive owner chooses a source-legal action and rechecks LOS at commit.
    function shared._publish_melee_candidates_next22(items,ws,player,now,reticle_distance,reticle_unit)
        if not ws or not ws.melee or not ws.template or not player or not finite22(now) then
            mod._melee_candidates_next22=nil
            return nil
        end
        local core=get_mod('SmartCombatCore')
        local clock=core and core.smart_time
        local generation=clock and clock:generation() or ws.clock_generation
        if generation==nil then mod._melee_candidates_next22=nil;return nil end
        mod._melee_sensor_generation_next22=(mod._melee_sensor_generation_next22 or 0)+1
        local snapshot={schema=22,items={},at=now,time_domain='main',player=player,
            template=ws.template,template_name=ws.template_name,slot=ws.slot,
            source_action=ws.action_name,source_start_t=ws.action_start_t,
            source_context_id=ws.action_context_id146,epoch=core and core._intent_epoch or 0,
            clock_generation=generation,generation=mod._melee_sensor_generation_next22,
            reticle_distance=finite22(reticle_distance) and reticle_distance or nil,
            reticle_unit=reticle_unit,source='SmartAiming_existing_bounded_sensor'}
        for i=1,math.min(6,#(items or {})) do
            local candidate=items[i]
            if candidate and candidate.unit and candidate.point_box and candidate.first_surface22==true
                and finite22(candidate.distance) and finite22(candidate.error) then
                local status={}
                for key,value in pairs(candidate) do
                    if key~='_damage_options' then status[key]=value end
                end
                status.t=now;status.time_domain='main';status.los22='FIRST_SURFACE'
                status.action=ws.action_name;status.stage='smart-solver'
                status.targeting_epoch18 = mod._targeting_context_epoch18 or 0
                status.template22=ws.template;status.epoch22=snapshot.epoch
                status.clock_generation22=generation;status.source_generation22=snapshot.generation
                local root=shared._unit_pos and shared._unit_pos(status.unit)
                status.root_position_box22=root and Vector3Box(root) or nil
                snapshot.items[#snapshot.items+1]=status
            end
        end
        mod._melee_candidates_next22=snapshot
        return snapshot
    end
    function mod.smartmelee_candidates_next22(now,ws,player)
        local snapshot=mod._melee_candidates_next22
        if not mod:is_enabled() or not snapshot or not finite22(now) or not finite22(snapshot.at)
            or now<snapshot.at or now-snapshot.at>.18 or snapshot.time_domain~='main'
            or not ws or not ws.melee or snapshot.player~=player
            or snapshot.template~=ws.template or snapshot.template_name~=ws.template_name
            or snapshot.slot~=ws.slot or snapshot.source_action~=ws.action_name
            or snapshot.source_start_t~=ws.action_start_t
            or snapshot.source_context_id~=ws.action_context_id146 then return nil,'stale-sensor-context' end
        local _, current = shared._direct_local_context()
        if current ~= player or mod._melee_candidates_next22 ~= snapshot then
            return nil, 'stale-targeting-owner'
        end
        local core=get_mod('SmartCombatCore')
        local clock=core and core.smart_time
        local generation=clock and clock:generation() or ws.clock_generation
        if not core or snapshot.epoch~=(core._intent_epoch or 0)
            or generation==nil or snapshot.clock_generation~=generation then return nil,'stale-sensor-generation' end
        return snapshot
    end
    local function sweep_contact49(action,template)
        return action and (action.kind=='sweep' or template and template.name=='ogryn_gauntlet_p1_m1'
            and template.actions and template.actions.action_execute_special==action and action.kind=='melee_explosive')
    end
    function mod.smartmelee_geometry_next22(player,status,action,template,pos,fwd,allow_turn)
        if status and status.targeting_epoch18 ~= nil
            and status.targeting_epoch18 ~= (mod._targeting_context_epoch18 or 0) then
            return nil, 'stale-targeting-owner'
        end
        if not status or not status.unit or status.first_surface22~=true or not status.point_box
            or not shared._health_alive(status.unit) or status.hard_wall
            or status.structural_los=='HARD_BLOCKED' then return nil,'unverified-first-surface' end
        local core=get_mod('SmartCombatCore')
        local reach=core and core._sms and core._sms.reach20
        if not reach or not sweep_contact49(action,template) then return nil,'native-volume-unavailable' end
        -- R19: a target walking up to us moves its root between sensor
        -- scans. Up to .60 m the sampled point follows the root delta (the
        -- trigger casts fresh rays before any input); beyond, it is stale.
        local shift19
        if status.root_position_box22 and shared._unit_pos then
            local current_root=shared._unit_pos(status.unit)
            local old_root=status.root_position_box22:unbox()
            local moved=current_root and Vector3.length(current_root-old_root)
            if not finite22(moved) or moved>.60 then
                mod.smartmelee_invalidate_next22(status,'target-moved-after-first-surface')
                return nil,'target-moved-after-first-surface'
            end
            if moved>.10 then
                shift19=current_root-old_root
                mod.smartmelee_invalidate_next22(status,'target-moved-shifted-r19')
            end
        end
        local range=reach:action(action,template)
        if not finite22(range) or range<=0 then return nil,'native-reach-unknown' end
        local point=status.surface_box22 and status.surface_box22:unbox() or status.point_box:unbox()
        if shift19 then point=point+shift19 end
        local x,y,z=native_local(player,point,pos,fwd)
        if not finite22(x) or not finite22(y) or not finite22(z) then return nil,'native-orientation-unavailable' end
        -- Near contact can put the first surface inside the swing while
        -- a visible rig point on that same unit is still in the native volume.
        if status.surface_box22 and status.point_box then
            local rig=status.point_box:unbox()
            if shift19 then rig=rig+shift19 end
            local rx,ry,rz=native_local(player,rig,pos,fwd)
            if finite22(rx) and finite22(ry) and finite22(rz) and rx*rx+ry*ry+rz*rz<=range*range then
                local inside,detail=reach:contains24(action,template,rx,ry,rz)
                if inside then return 'A',detail,0 end
            end
        end
        local covers,why=false,'outside-native-reach'
        if math.sqrt(x*x+y*y+z*z)<=range+.000001 then covers,why=reach:contains24(action,template,x,y,z) end
        if covers==true then return 'A',why,0 end
        -- R19: closing on us, inside the sweep by its damage window.
        local ahead,lead=shared._melee_approach_r19(player,status.unit,point,action,template,pos,fwd)
        if ahead then return 'A','approach-lead-r19',0,lead end
        if why=='outside-native-reach' then return nil,why end
        if allow_turn~=true then return nil,why or 'outside-native-sweep' end
        -- A bounded yaw-only geometric proposal. It never rotates the camera
        -- and is reclassified against the real post-turn pose before input.
        for degrees=3,12,3 do
            for sign=-1,1,2 do
                local yaw=degrees*sign*math.pi/180
                local c,s=math.cos(yaw),math.sin(yaw)
                if reach:contains24(action,template,x*c+y*s,-x*s+y*c,z)==true then
                    return 'B','small-yaw-native-volume-proposal',yaw
                end
            end
        end
        return nil,'outside-native-sweep-and-small-yaw'
    end

    -- A single fresh first-surface ray can prove that a camera correction is
    -- unnecessary. It cannot start a swing, confirm damage, or bypass policy.
    function shared._melee_no_turn_next22(player,status,action,template,pos,fwd)
        if not status or not status.unit or not shared._health_alive(status.unit)
            or not shared._is_enemy_unit146 or not shared._is_enemy_unit146(player,status.unit) then return false end
        local breed,name=shared._breed(status.unit)
        local core=get_mod('SmartCombatCore')
        local policy=core and core.daemonhost_policy
        if not breed or not policy or not policy.target_allowed(status.unit,breed)
            or (shared.CLOSE_BURSTER_NAMES and shared.CLOSE_BURSTER_NAMES[name]) then return false end
        local point=shared._melee_point_next22(status)
        point=point or (status.point_box and status.point_box:unbox())
        if not point or not shared._melee_contact24(player,point,action,template,pos,fwd) then return false end
        local hit,_,surface,zone=shared._ray_first_hit(pos,point,status.unit,false)
        if not hit or not zone or shared._is_blocking_shield_zone(zone,status.unit) then return false end
        return shared._melee_contact24(player,surface or point,action,template,pos,fwd)==true
            or shared._melee_contact24(player,point,action,template,pos,fwd)==true
    end
    local function trigger_geometry23(player,status,pos,fwd,reach,fov,now,allow_cone,action,template,defensive_burster)
        if not mod:is_enabled() or not status or not status.unit or not pos or not fwd then return nil,'sensor-unavailable' end
        local _, current = shared._direct_local_context()
        if not current or current ~= player or (status.targeting_epoch18 ~= nil
            and status.targeting_epoch18 ~= (mod._targeting_context_epoch18 or 0)) then
            return nil, 'stale-targeting-owner'
        end
        -- Physical mouse movement yields the CAMERA only, not melee hit detection.
        if shared._companion_owns_view() then return nil,'companion-owner' end
        local unit=status.unit
        if not shared._health_alive(unit) then return nil,'dead-target' end
        local breed,name=shared._breed(unit)
        if not breed then return nil,'not-enemy' end
        local core=get_mod('SmartCombatCore')
        local dh=core and core.daemonhost_policy
        if not dh or not dh.target_allowed(unit,breed) then return nil,'protected-daemonhost' end
        if shared.CLOSE_BURSTER_NAMES and shared.CLOSE_BURSTER_NAMES[name] and defensive_burster ~= true then return nil,'burster-defense-only' end
        if not sweep_contact49(action,template) then return nil,'no-selected-sweep' end
        local ext=Managers.state and Managers.state.extension
        local sides=ext and ext:system('side_system')
        local side=sides and sides.side_by_unit and sides.side_by_unit[player]
        local lookup=side and side.enemy_units_lookup
        local hostile=false
        if type(lookup)=='table' and (lookup[unit]~=nil or not shared._is_training_mode()) then
            hostile=lookup[unit]~=nil and lookup[unit]~=false
        elseif shared._is_training_mode() then
            for _,e in ipairs(shared._enemy_units(player,pos) or {}) do if e==unit then hostile=true;break end end
        end
        if not hostile then return nil,'not-confirmed-hostile' end
        local function accepted(point,zone,reticle)
            if not point or (shared._is_blocking_shield_zone and shared._is_blocking_shield_zone(zone, unit)) then return nil end
            local contact,reason=shared._melee_contact24(player,point,action,template,pos,fwd)
            local diff=point-pos
            local distance=Vector3.length(diff)
            if not finite22(distance) then return nil end
            local lead19=0
            if not contact then
                -- R19: offense only; the defensive Burster push keeps contact-now.
                if defensive_burster==true or distance>reach+1.25 then return nil end
                local ahead
                ahead,lead19=shared._melee_approach_r19(player,unit,point,action,template,pos,fwd)
                if not ahead or not finite22(lead19) then return nil end
                reason='approach-lead-r19'
            end
            if distance>reach+.05+lead19 then return nil end
            local dot=distance>0 and (diff.x*fwd.x+diff.y*fwd.y+diff.z*fwd.z)/distance or 0
            local error=math.acos(math.max(-1,math.min(1,dot)))
            local fresh={};for k,v in pairs(status) do fresh[k]=v end
            fresh.distance=distance;fresh.error=error;fresh.hit_zone=zone or status.hit_zone
            local root22=shared._unit_pos and shared._unit_pos(unit)
            fresh.root_position_box22=root22 and Vector3Box(root22) or nil
            fresh.reticle_checked=reticle==true;fresh.reticle_hit_zone=reticle and zone or nil
            fresh.reachable=true;fresh.t=now;fresh.contact24=reason
            fresh.first_surface22=true;fresh.los22='FIRST_SURFACE'
            fresh.point_box=Vector3Box(point);fresh.surface_box22=Vector3Box(point)
            fresh.geometry22='A';fresh.needs_turn22=false;fresh.native_reach22=reach
            fresh.approach_lead_r19=lead19>0 and lead19 or nil
            return fresh
        end
        local hit,_,hp,zone=shared._current_center_first_hits(pos,fwd,unit,reach)
        if hit then local fresh=accepted(hp,zone,true);if fresh then return fresh end end
        local rays=0
        local function probe(point)
            if not point or rays>=6 or Vector3.length(point-pos)>reach+1.25 then return nil end
            rays=rays+1
            local visible,_,surface,hit_zone=shared._ray_first_hit(pos,point,unit,false)
            if not visible then return nil end
            -- Prefer the actual visible collision surface; a visible internal rig
            -- point in the sweep is also evidence of overlap, never a through-wall ray.
            return accepted(surface,hit_zone,false) or accepted(point,hit_zone,false)
        end
        local current=shared._melee_point_next22(status)
        if current then
            local fresh=probe(current)
            if fresh then return fresh end
        end
        local old=mod._melee_cached_target
        if old and old.unit==unit and not old.objective and old.point_box then
            -- Refresh a rig node when possible; cached surface alone can be up to 85ms old.
            local point=shared._node_pos and old.node_name and shared._node_pos(unit,old.node_name)
            local fresh=probe(point or old.point_box:unbox());if fresh then return fresh end
        end
        if shared._enemy_points then
            local points,count=shared._enemy_points(unit,name,false,true,{attack_type='melee'})
            for i=1,math.min(count or #points,8) do
                local fresh=probe(points[i].p);if fresh then return fresh end
                if rays>=6 then break end
            end
        end
        return nil,'outside-native-sweep-or-los'
    end

    function mod.smartmelee_trigger_target23(player,status,pos,fwd,reach,fov,now,allow_cone,action,template)
        return trigger_geometry23(player,status,pos,fwd,reach,fov,now,allow_cone,action,template,false)
    end

    -- Read-only geometry for the existing defensive owner. The offensive API
    -- retains its Burster veto. This contract authorizes no camera or input,
    -- and returns only a fresh native-sweep/first-surface observation.
    function mod.smartdefense_push_target27(player,status,pos,fwd,reach,now,action,template,contract)
        local core=get_mod('SmartCombatCore')
        local unit=status and status.unit
        local record=core and core._threat_cache and core._threat_cache[unit]
        if type(contract)~='table' or contract.owner~='SmartDefense' or not core
            or contract.player~=player or contract.unit~=unit
            or contract.template~=template or contract.action~=action
            or contract.record~=record or contract.epoch~=(core._intent_epoch or 0)
            or contract.main_t~=now or contract.time_domain~='main'
            or contract.native_profile~=true or not record or record.family~='burster'
            or record.committed~=true then return nil,'defensive-geometry-contract-invalid' end
        local clock=core.smart_time
        if clock and (contract.generation~=clock:generation()
            or contract.simulation~=clock:simulation_generation()) then return nil,'defensive-geometry-generation-changed' end
        return trigger_geometry23(player,status,pos,fwd,reach,math.pi,now,false,action,template,true)
    end
end
