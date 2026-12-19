-- Responsibility: Native local broadphase, forward sweep targets, horizontal geometry and LOS predictions
-- Refactored from SmartMeleeNativeChainSolver_09.lua, source lines 180-440; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- HOTFIX146: in a dense horde the cyclic 80/90 enemy catalogue can miss
    -- nearby sweep candidates. Use the game's native side-filtered local
    -- broadphase, only when the global catalogue exceeds the existing budget.
    -- This is a SENSOR, never a hit, damage or first-contact permission.
    local function _melee_native_neighbours146(player_unit, radius, total, threshold)
        if total <= threshold or not player_unit then return nil,nil end
        local ext=Managers and Managers.state and Managers.state.extension
        local ss=ext and ext:system('side_system')
        local side=ss and ss.side_by_unit and ss.side_by_unit[player_unit]
        if not side or type(side.relation_side_names)~='function'
            or type(side.enemy_units_lookup)~='table' then return nil,nil end
        local ok_names,side_names=pcall(side.relation_side_names,side,'enemy')
        if not ok_names or type(side_names)~='table' or not next(side_names) then return nil,nil end
        local system=ext and ext:system('broadphase_system')
        local broadphase=system and system.broadphase
        local origin=_unit_position(player_unit)
        if not broadphase or type(broadphase.query)~='function' or not origin then return nil,nil end
        local raw=mod._smart_melee_broadphase_candidates146
        if not raw then raw={};mod._smart_melee_broadphase_candidates146=raw end
        for i=#raw,1,-1 do raw[i]=nil end
        local ok,n=pcall(broadphase.query,broadphase,origin,radius,raw,side_names)
        if not ok or type(n)~='number' or n<0 or n~=n then
            for i=#raw,1,-1 do raw[i]=nil end
            return nil,nil
        end
        local output=mod._smart_melee_native_neighbours146
        if not output then output={};mod._smart_melee_native_neighbours146=output end
        for i=#output,1,-1 do output[i]=nil end
        local total=math.min(math.floor(n),#raw)
        if total==0 then
            for i=#raw,1,-1 do raw[i]=nil end
            return output,0
        end
        -- Native query may return far more than 96 candidates. Filter just
        -- one cyclic page of 96 native entries, bounding expensive per-enemy
        -- precise positions and preventing starvation of later candidates.
        -- Query itself remains native; the result is a sensor, not hit proof.
        local cursor=tonumber(mod._smart_melee_native_cursor146) or 1
        if cursor<1 or cursor>total then cursor=1 end
        local window=math.min(total,96)
        local lookup=side.enemy_units_lookup
        local kept=0
        for i=0,window-1 do
            local enemy=raw[((cursor+i-1)%total)+1]
            if enemy and lookup[enemy] and HEALTH_ALIVE[enemy] then
                local pos=_unit_position(enemy)
                local d=pos and Vector3.length(pos-origin)
                if d and d==d and d>=0 and d<=radius then
                    kept=kept+1;output[kept]=enemy
                end
            end
        end
        mod._smart_melee_native_cursor146=total>window
            and ((cursor+window-1)%total)+1 or 1
        -- The query array belongs to this snapshot. No unit from another
        -- page needs to survive until the next dense scene or mission.
        for i=#raw,1,-1 do raw[i]=nil end
        return output,kept
    end

    mod._sms.local_neighbours146=_melee_native_neighbours146

    -- NEXT22 strategic primary is selected only from the existing Aiming
    -- sensor's first-surface observations. Secondary LOS-only cleave records
    -- below are never promoted. The proxy prices a legal contact opportunity;
    -- the unchanged full TTK planner runs once, after this target is selected.
    local primary_serial22=0
    local function finite22(n)
        return type(n)=='number' and n==n and n>-math.huge and n<math.huge
    end
    function mod._sms.primary_context_valid_next22(status,ws,ctx,now)
        if not status or status.source_generation22==nil then return true end
        local clock=mod.smart_time
        local generation=clock and clock:generation() or ws and ws.clock_generation
        if not ws or not ctx or status.source_player22~=ctx.unit or status.template22~=ws.template
            or status.source_slot22~=ws.slot or status.source_action22~=ws.action_name
            or status.source_start_t22~=ws.action_start_t or status.source_context_id22~=ws.action_context_id146
            or status.epoch22~=(mod._intent_epoch or 0) or generation==nil
            or status.clock_generation22~=generation or status.source_unit22~=status.unit
            or status.source_domain22~='main' or not finite22(now) or not finite22(status.source_at22)
            or now<status.source_at22 or now-status.source_at22>.18 then return false end
        return true
    end
    function mod._sms.primary_target_next22(snapshot,ws,ctx,now,aim)
        local generation=mod.smart_time and mod.smart_time:generation() or ws and ws.clock_generation
        if type(snapshot)~='table' or snapshot.schema~=22 or snapshot.time_domain~='main'
            or not finite22(now) or not finite22(snapshot.at) or now<snapshot.at or now-snapshot.at>.18
            or not ws or not ws.melee or ws.slot~='slot_primary' or not ctx or snapshot.player~=ctx.unit
            or snapshot.template~=ws.template or snapshot.template_name~=ws.template_name or snapshot.slot~=ws.slot
            or snapshot.source_action~=ws.action_name or snapshot.source_start_t~=ws.action_start_t
            or snapshot.source_context_id~=ws.action_context_id146 or snapshot.epoch~=(mod._intent_epoch or 0)
            or generation==nil or snapshot.clock_generation~=generation or not finite22(snapshot.generation) then
            return nil,'stale-primary-source-context'
        end
        aim=aim or get_mod('SmartAiming')
        if not aim or type(aim.smartmelee_geometry_next22)~='function' then return nil,'native-geometry-unavailable' end
        local pos,fwd=_camera(ctx)
        if not pos or not fwd then return nil,'no-camera' end
        local probe,why=mod._sms.legal_root_probe_next22(ws,ctx,now)
        if not probe then return nil,why end
        local previous=mod._smart_melee_primary_next22
        if previous and (previous.template22~=ws.template or previous.source_player22~=ctx.unit
            or previous.epoch22~=snapshot.epoch or previous.clock_generation22~=generation) then previous=nil end
        local best,retained,charged
        local lock=mod._smart_melee_charge_lock
        local current=ws.template.actions[ws.action_name]
        local owned=lock and lock.edge and lock.plan and current
            and mod._sms.same_owned_windup138 and mod._sms.same_owned_windup138(lock,ctx,ws)==true
        local function priority(a,b)
            if aim.smartmelee_compare_primary_next22 then return aim.smartmelee_compare_primary_next22(a.item,b.item) end
        end
        local function better(a,b)
            if not b then return true end
            if a.geometry.class~=b.geometry.class then return a.geometry.class=='A' end
            local preferred=priority(a,b)
            if preferred~=nil then return preferred end
            return a.value>b.value
        end
        local count=math.min(6,#(snapshot.items or {}))
        for i=1,count do
            local item=snapshot.items[i]
            local unit=item and item.unit
            local breed=unit and _breed(unit)
            local policy=mod.daemonhost_policy
            local allowed=unit and HEALTH_ALIVE[unit] and breed and policy and policy.target_allowed
                and policy.target_allowed(unit,breed)==true
            if allowed and breed.name~='chaos_poxwalker_bomber' and item.name~='chaos_poxwalker_bomber'
                and item.first_surface22==true and item.los22=='FIRST_SURFACE'
                and finite22(item.distance) and item.distance>=0 and not item.hard_wall
                and item.structural_los~='HARD_BLOCKED' then
                local geometries,preferred={},nil
                local committed_name=owned and lock.target19==unit and lock.edge.action_name
                for j=1,#probe.actions do
                    local p=probe.actions[j]
                    -- Once A exists, B cannot enter this target's first-root
                    -- action map. Avoid paying for unused yaw samples.
                    local allow_turn=p.action_name==committed_name or not (preferred and preferred.class=='A')
                    local class,reason,yaw,lead19=aim.smartmelee_geometry_next22(ctx.unit,item,p.action,ws.template,pos,fwd,allow_turn)
                    if class=='A' or class=='B' then
                        yaw=finite22(yaw) and yaw or 0
                        local value=1/math.max(.035,p.remaining+.12*item.distance/p.reach
                            +.08*math.abs(yaw)/(12*math.pi/180))
                        local g={class=class,reason=reason,yaw=yaw,reach=p.reach,remaining=p.remaining,
                            action=p.action,action_name=p.action_name,kind=p.kind,value=value,parser_key=p.parser_key,
                            basic_edge=not p.continuation_only22 and p.edge or nil,
                            lead19=finite22(lead19) and lead19>0 and math.min(1.2,lead19) or nil}
                        local old=geometries[p.action_name]
                        if not old or value>old.value then geometries[p.action_name]=g end
                        if not preferred or (class=='A' and preferred.class~='A')
                            or (class==preferred.class and value>preferred.value) then preferred=g end
                    end
                end
                if preferred then
                    -- A currently covered Heavy is an actionable opportunity.
                    -- A cheaper Light requiring a turn must not replace it in
                    -- the first-root planner and recreate the single-hint trap.
                    -- B remains available only when this target has no A move.
                    local light_turn_r11
                    if preferred.class=='A' then
                        for name,g in pairs(geometries) do
                            if g.class~='A' and name~=committed_name then
                                if g.kind=='light' then light_turn_r11=true end
                                geometries[name]=nil
                            end
                        end
                    end
                    local candidate={item=item,geometry=preferred,geometries=geometries,value=preferred.value,
                        light_turn_r11=light_turn_r11}
                    if better(candidate,best) then best=candidate end
                    if previous and previous.unit==unit then retained=candidate end
                    local committed=committed_name and geometries[committed_name]
                    if committed then
                        charged={item=item,geometry=committed,geometries=geometries,value=committed.value}
                    end
                end
            end
        end
        if not best then mod._smart_melee_primary_next22=nil;return nil,'no-native-contact-opportunity' end
        local reason='best-legal-contact-opportunity'
        if charged then best=charged;reason='current-owned-charge-target'
        elseif retained and retained.geometry.class==best.geometry.class and priority(best,retained)~=true
            and retained.value>=best.value*.94 then
            best=retained;reason='retain-valid-near-value'
        end
        local status={};for k,v in pairs(best.item) do status[k]=v end
        local g=best.geometry
        status.geometry22=g.class;status.action_geometry22=best.geometries
        status.light_turn_r11=best.light_turn_r11
        status.selected_action22=g.action_name;status.native_reach22=g.reach
        status.offensive_value22=best.value;status.value_kind22='LEGAL_CONTACT_OPPORTUNITY_PROXY'
        status.needs_turn22=g.class=='B';status.turn_yaw22=g.yaw;status.reason22=reason
        -- R19: closing target, inside the selected sweep by its damage window.
        status.approach_lead_r19=g.lead19
        status.reachable=true;status.source_at22=snapshot.at;status.source_domain22='main'
        status.source_generation22=snapshot.generation;status.source_player22=ctx.unit;status.source_unit22=status.unit
        status.template22=ws.template;status.source_slot22=ws.slot;status.source_action22=ws.action_name
        status.source_start_t22=ws.action_start_t;status.source_context_id22=ws.action_context_id146
        status.epoch22=snapshot.epoch;status.clock_generation22=generation
        status.reticle_distance22=snapshot.reticle_distance;status.candidate_count22=count
        local signature={}
        for name,geometry in pairs(best.geometries) do signature[#signature+1]=name..':'..geometry.class end
        table.sort(signature);status.action_geometry_key22=table.concat(signature,'|')
        status.proposal_action22=g.action_name
        if previous and previous.unit==status.unit and previous.proposal_action22==g.action_name
            and previous.geometry22==g.class then
            status.decision_id22=previous.decision_id22
        else
            primary_serial22=primary_serial22+1;status.decision_id22='MT22-'..tostring(primary_serial22)
        end
        local plan=mod._smart_melee_plan
        status.plan_generation22=plan and plan.context and plan.context.status
            and plan.context.status.unit==status.unit and plan.plan_generation22 or nil
        mod._smart_melee_primary_next22=status
        status.previous_target_id22=previous and tostring(previous.unit) or 'UNKNOWN'
        if mod._sms.target_event_next22 then mod._sms.target_event_next22('SELECTED',status,ws,now,reason) end
        return status
    end
    -- Bind the proposal to the action the existing planner ACTUALLY chose.
    -- Special/push continuations are reclassified with their own native sweep;
    -- the four-normal-action acquisition probe is not their authorization list.
    -- Same current target and native volume, not another target scan.
    -- A future selected action may be absent from the live root probe map.
    function mod._sms.frontier_geometry28(status,ws,ctx,now,action,name)
        if not status or status.source_generation22==nil or not ws or not ctx
            or not mod._sms.primary_context_valid_next22(status,ws,ctx,now)
            or not ws.template or not ws.template.actions or ws.template.actions[name]~=action
            or not status.unit or not HEALTH_ALIVE[status.unit] then return nil end
        local aim=get_mod('SmartAiming');local pos,fwd=_camera(ctx)
        if not aim or type(aim.smartmelee_geometry_next22)~='function' or not pos or not fwd then return nil end
        local class=aim.smartmelee_geometry_next22(ctx.unit,status,action,ws.template,pos,fwd,true)
        if class=='A' or class=='B' then return true end
        return nil
    end
    -- MELEE02: same-target native volume for a direct special ROOT. The
    -- first-root map holds only the bounded normal probe sweeps; classify
    -- the exact special sweep against the same selected primary and camera,
    -- not a second target scan. B (turn) is legal only when this target has
    -- no A move, which is the ordinary first-root rule.
    function mod._sms.direct_root_geometry_m02(status,ws,ctx,now,action,name)
        if not status or status.source_generation22==nil or not ws or not ctx
            or not mod._sms.primary_context_valid_next22(status,ws,ctx,now)
            or not ws.template or not ws.template.actions or ws.template.actions[name]~=action
            or not status.unit or not HEALTH_ALIVE[status.unit] then return nil end
        local aim=get_mod('SmartAiming');local pos,fwd=_camera(ctx)
        if not aim or type(aim.smartmelee_geometry_next22)~='function' or not pos or not fwd then return nil end
        local has_a=false
        for _,geometry in pairs(status.action_geometry22 or {}) do
            if geometry.class=='A' then has_a=true;break end
        end
        local class=aim.smartmelee_geometry_next22(ctx.unit,status,action,ws.template,pos,fwd,not has_a)
        if class=='A' or (class=='B' and not has_a) then return class end
        return nil
    end
    function mod._sms.bind_primary_action_next22(status,ws,ctx,now,action,name,plan_generation)
        if not status or status.source_generation22==nil then return status end
        if not mod._sms.primary_context_valid_next22(status,ws,ctx,now) then return nil,'stale-primary-source-context' end
        local aim=get_mod('SmartAiming')
        local pos,fwd=_camera(ctx)
        if not aim or not aim.smartmelee_geometry_next22 or not pos or not fwd
            or not action or ws.template.actions[name]~=action then return nil,'selected-action-unavailable' end
        local class,reason,yaw,lead19=aim.smartmelee_geometry_next22(ctx.unit,status,action,ws.template,pos,fwd,true)
        status.geometry22=class or 'C';status.needs_turn22=class=='B'
        status.approach_lead_r19=class=='A' and finite22(lead19) and lead19>0 and math.min(1.2,lead19) or nil
        status.turn_yaw22=finite22(yaw) and yaw or 0
        status.selected_action22=name;status.native_reach22=mod._sms.reach20:action(action,ws.template)
        status.action=name;status.action_reason22=reason
        status.plan_generation22=plan_generation or status.plan_generation22
        if not class then return nil,reason or 'selected-action-outside-native-volume' end
        return status
    end

    -- Count ONLY enemies in the camera-facing arc. Existing 360 scene is still used for
    -- overall threat and stance, but never represents free cleave damage behind the player.
    local function group_reach(status)
        local range=status and status.native_reach22
        for _,geometry in pairs(status and status.action_geometry22 or {}) do
            if finite22(geometry.reach) then range=math.max(range or 0,geometry.reach) end
        end
        return finite22(range) and range>0 and range or 3.65
    end
    function mod._sms.decision_forward_extras(status, now)
        now = tonumber(now) or _now()
        local target = status and status.unit
        local player_ctx=_local_player_ctx_raw()
        local unit=player_ctx and player_ctx.unit
        local origin,forward=_camera(player_ctx)
        local range=group_reach(status)
        local cached = mod._smart_melee_forward_cache
        if cached and cached.player==unit and cached.target==target and cached.range==range
            and now>=cached.at and now<(cached.expires_t or 0)
            and mod._sms.view_matches146(cached.view146,origin,forward) then
            return cached.count
        end
        local count = 0
        local ok, observed = pcall(function()
            if not unit or not origin or not forward then return 0 end
            local extension = Managers.state and Managers.state.extension
            local ss = extension and extension:system("side_system")
            local side = ss and ss:get_side_from_name(ss:get_default_player_side_name())
            local enemies = side and side:relation_units("enemy")
            if not enemies then return 0 end
            local inside = 0
            local total=#enemies
            local local_units,local_count=_melee_native_neighbours146(unit,range,total,80)
            local window=local_units and local_count or math.min(total,80)
            local cursor=mod._smart_melee_forward_cursor or 1
            if cursor<1 or cursor>total then cursor=1 end
            if not local_units then
                mod._smart_melee_forward_cursor=total>window and ((cursor+window-1)%total)+1 or 1
            end
            for i=0,window-1 do
                local enemy = local_units and local_units[i+1] or enemies[((cursor+i-1)%total)+1]
                if enemy ~= target and HEALTH_ALIVE[enemy] then
                    local pos = _unit_position(enemy)
                    if pos then
                        local delta = pos - origin
                        local distance = Vector3.length(delta)
                        if finite22(distance) and distance>=0 and distance<=range then
                            local bearing = distance>0 and Vector3.dot(delta, forward) / distance or 0
                            if distance==0 or bearing >= 0.43 then inside = inside + 1 end
                        end
                    end
                end
            end
            return inside
        end)
        if ok then count = math.min(8, math.max(0, tonumber(observed) or 0)) end
        mod._smart_melee_forward_cache = {target=target,player=unit,range=range,at=now,
            view146=mod._sms.view_snapshot146(origin,forward),
            expires_t=now+0.20,count=count}
        return count
    end

    -- This list is PER ENEMY, not a numeric crowd bonus. It permits the native
    -- armor/health/weakspot values of two real forward targets to be evaluated.
    -- Some offline/native-stub hosts intentionally expose no DMF loader.
    -- Retain the original reach estimates instead of crashing that host.
    local motion73_module=type(mod.io_dofile)=='function'
        and mod:io_dofile('SmartMelee/scripts/mods/SmartMelee/SmartMeleeMotion') or nil
    mod._sms.motion73=motion73_module and motion73_module.new()
        or {predict=function(_,unit,distance) return distance,'sensor-unavailable' end}
    -- The vertical first-person camera offset is NOT horizontal miss distance
    -- of the native melee sweep. Use horizontal heading/lateral separation for
    -- cleave opportunity, retaining 3D distance and the existing native first-
    -- hit confirmation separately. No estimated hit is ever promoted to proof.
    local function _melee_flat_geometry146(origin, forward, position)
        if not origin or not forward or not position then return nil,nil end
        local ok,b,l=pcall(function()
            local ax=type(Vector3.x)=='function' and Vector3.x(origin) or origin.x
            local ay=type(Vector3.y)=='function' and Vector3.y(origin) or origin.y
            local fx=type(Vector3.x)=='function' and Vector3.x(forward) or forward.x
            local fy=type(Vector3.y)=='function' and Vector3.y(forward) or forward.y
            local px=type(Vector3.x)=='function' and Vector3.x(position) or position.x
            local py=type(Vector3.y)=='function' and Vector3.y(position) or position.y
            if type(ax)~='number' or type(ay)~='number' or type(fx)~='number'
                or type(fy)~='number' or type(px)~='number' or type(py)~='number' then return nil,nil end
            local dx,dy=px-ax,py-ay
            local d2=dx*dx+dy*dy
            local f2=fx*fx+fy*fy
            if d2==0 then return 0,0 end
            if f2==0 or d2~=d2 or f2~=f2
                or d2==math.huge or f2==math.huge then return nil,nil end
            local b=(dx*fx+dy*fy)/math.sqrt(d2*f2)
            if b~=b then return nil,nil end
            b=math.max(-1,math.min(1,b))
            return b,math.sqrt(d2)*math.sqrt(math.max(0,1-b*b))
        end)
        if ok then return b,l end
        return nil,nil
    end

    -- Secondary cleave candidates are NOT strategic targets to chase. In the
    -- normal offensive lane prioritize targets nearer the actual camera-facing
    -- sweep instead of distant elites. Only an already confirmed urgent threat
    -- may override this proximity; detection alone is insufficient.
    function mod._sms.secondary_rank_next15(distance,bearing,tags,urgent)
        local d=tonumber(distance)
        local b=tonumber(bearing)
        if not finite22(d) or d<0 or not finite22(b) or (b<0 and d>0) then
            return -math.huge
        end
        tags=type(tags)=='table' and tags or {}
        local danger=(tags.monster and 3 or 0)+(tags.elite and 2 or 0)
            +(tags.special and 1.5 or 0)
        local rank=2/math.max(.35,d)+.55*math.min(1,b)+.10*danger
            +(urgent==true and 3.5 or 0)
        -- R11 7: a close enemy beside the player (63-90 deg) can be inside a
        -- native horizontal sweep; the sweep victim model decides. It only
        -- fills a cleave slot that no forward enemy takes.
        if b<.45 and d>0 then rank=rank-10 end
        return rank
    end

    function mod._sms.decision_targets(status,max_extra146)
        -- Other melee actions retain the 2-extra budget; FGS may spend up to
        -- four already-scanned neighbours and at most four LOS checks.
        local extra_limit=(max_extra146==4) and 4 or 2
        local primary=status and status.unit
        if not primary then return {} end
        local breed=_breed(primary)
        local weak=breed and breed.hit_zone_weakspot_types or nil
        local primary_distance=tonumber(status.distance) or 0
        local primary_bearing,primary_lateral=0,primary_distance
        local geom_ok,geom_b,geom_d,flat_l=pcall(function()
            local player_ctx=_local_player_ctx_raw()
            local camera_origin,forward=_camera(player_ctx)
            local pos=_unit_position(primary)
            if not camera_origin or not forward or not pos then return nil,nil end
            local delta=pos-camera_origin
            local d=Vector3.length(delta)
            if not finite22(d) or d<0 then return nil,nil end
            if d==0 then return 0,0,0 end
            local flat_b,flat_l=_melee_flat_geometry146(camera_origin,forward,pos)
            return flat_b or Vector3.dot(delta,forward)/d,d,flat_l
        end)
        if geom_ok and type(geom_b)=='number' and geom_b==geom_b
            and type(geom_d)=='number' and geom_d>=0 then
            primary_bearing=math.max(-1,math.min(1,geom_b))
            primary_lateral=type(flat_l)=='number' and flat_l or
                geom_d*math.sqrt(math.max(0,1-primary_bearing*primary_bearing))
        end
        local items={{unit=primary, distance=primary_distance,
            hp=(mod._sms.forecast_health49 or mod._sms.target_health)(primary),head_weakspot=weak and weak.head~=nil and weak.head~="shield" or false,
            hit_zone=status.hit_zone,bearing=primary_bearing,lateral=primary_lateral,
            geometry_known146=geom_ok and geom_b~=nil and geom_d>0,primary=true,
            approach_lead_r19=tonumber(status.approach_lead_r19)}}
        local ok, extras=pcall(function()
            local pc=_local_player_ctx_raw()
            local origin,forward=_camera(pc)
            if not origin or not forward then return {} end
            local ex=Managers.state and Managers.state.extension
            local ss=ex and ex:system("side_system")
            local side=ss and ss:get_side_from_name(ss:get_default_player_side_name())
            local enemies=side and side:relation_units("enemy")
            if not enemies then return {} end
            local best={}
            local total=#enemies
            local range=group_reach(status)
            local local_units,local_count=_melee_native_neighbours146(pc and pc.unit,range,total,90)
            local window=local_units and local_count or math.min(total,90)
            local cursor=mod._smart_melee_targets_cursor or 1
            if cursor<1 or cursor>total then cursor=1 end
            if not local_units then
                mod._smart_melee_targets_cursor=total>window and ((cursor+window-1)%total)+1 or 1
            end
            for i=0,window-1 do
                local u=local_units and local_units[i+1] or enemies[((cursor+i-1)%total)+1]
                if u~=primary and HEALTH_ALIVE[u] then
                    local pos=_unit_position(u)
                    if pos then
                        local delta=pos-origin
                        local dist=Vector3.length(delta)
                        if finite22(dist) and dist>=0 and dist<=range then
                            local bearing,lateral=_melee_flat_geometry146(origin,forward,pos)
                            bearing=bearing or (dist>0 and Vector3.dot(delta,forward)/dist or 0)
                            lateral=lateral or dist*math.sqrt(math.max(0,1-bearing*bearing))
                            if dist==0 or bearing>=0 then
                                local b=_breed(u)
                                local tags=b and b.tags or {}
                                local priority=mod._sms.secondary_rank_next15(dist,bearing,tags,
                                    tags.confirmed_urgent146==true)
                                if #best<extra_limit or priority>best[#best].priority then
                                    local weakspots=b and b.hit_zone_weakspot_types or nil
                                    local candidate={unit=u,distance=dist,bearing=bearing,
                                        breed_name=b and b.name or nil,
                                        lateral=lateral,
                                        head_weakspot=weakspots and weakspots.head~=nil and weakspots.head~="shield" or false,
                                        hit_zone="torso",hp=(mod._sms.forecast_health49 or mod._sms.target_health)(u),priority=priority}
                                    -- NEXT17: secondary P3 forecasts cannot borrow the
                                    -- primary target's armor. Use the actual native
                                    -- torso armor for this specific enemy, or leave
                                    -- it unknown (fail closed in damage prediction).
                                    if b and Armor and type(Armor.armor_type)=="function" then
                                        local armor_ok,armor_name=pcall(Armor.armor_type,u,b,"torso","melee")
                                        if armor_ok then candidate.armor_type=armor_name end
                                    end
                                    local slot=math.min(#best+1,extra_limit)
                                    while slot>1 and priority>best[slot-1].priority do
                                        best[slot]=best[slot-1]
                                        slot=slot-1
                                    end
                                    best[slot]=candidate
                                end
                            end
                        end
                    end
                end
            end
            return best
        end)
        if ok and type(extras)=="table" then
            for i=1,math.min(extra_limit,#extras) do items[#items+1]=extras[i] end
        end
        -- At most the two already selected forward neighbours get an extra
        -- static LOS probe. No new enemy scan, sort or animation edge is added.
        for i=2,#items do
            local candidate=items[i]
            local breed=_breed(candidate.unit)
            local name=tostring(breed and breed.name or ''):lower()
            local tags=breed and breed.tags or {}
            local witch=tags.witch or name:find('daemonhost',1,true) or name:find('witch',1,true)
            local policy=mod.daemonhost_policy
            local protected=witch and not (policy and policy.attackable and policy.attackable(candidate.unit,breed)==true)
            candidate.alive=HEALTH_ALIVE[candidate.unit]==true
            candidate.visible=false
            candidate.geometry_quality146='LOS_ONLY_SWEEP_UNVERIFIED'
            if not protected then
                local visible,clear=pcall(function()
                    local pc=_local_player_ctx_raw()
                    local origin=pc and select(1,_camera(pc))
                    local target=_unit_position(candidate.unit)
                    local wm=Managers and Managers.world
                    if not origin or not target or not wm or not wm:has_world("level_world") then return false end
                    local world=wm:world("level_world")
                    local physics=world and World.physics_world(world)
                    if not physics then return false end
                    local delta=target+Vector3(0,0,1)-origin
                    local distance=Vector3.length(delta)
                    if not finite22(distance) or distance==0 then return false end
                    local hit=PhysicsWorld.raycast(physics,origin,delta/distance,distance,
                        "closest","types","statics","collision_filter","filter_player_character_shooting_raycast_statics")
                    return not hit
                end)
                candidate.visible=visible and clear==true
            end
        end
        local tracker=mod._sms.motion73
        local now=_now()
        for _,candidate in ipairs(items) do
            local predicted,reason=tracker:predict(candidate.unit,candidate.distance,now,.26)
            candidate.future_distance73=predicted
            candidate.motion_quality73=reason
            -- R16: an active native void shield takes every hit (clamped per
            -- hit) and leaves health untouched; the planner's victim health
            -- is the remaining shield, and a projected "kill" is the break.
            local cap,remaining,template=mod._sms.void_shield_r16(candidate.unit)
            if cap then
                candidate.hp=remaining
                candidate.shield_cap_r16=cap
                candidate.stagger_immune_r16=template.stagger_immune_while_active==true
                local depleted=template.depleted_settings
                candidate.shield_break_stagger_r16=template.break_shield_when_depleted==true
                    and type(depleted)=='table' and depleted.stagger_duration~=nil
            end
        end
        return items
    end

    -- Only the legal heavy transition is varied. The level is an input to the
    -- game's damage formula but its mapping from hold time is an estimate, not a
    -- claim about the engine's exact binary animation playback.

end
