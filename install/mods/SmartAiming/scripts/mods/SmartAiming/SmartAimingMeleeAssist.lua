-- HOTFIX19. Optional small-cone camera assist; the Core remains sole attack owner.
return function(shared)
    local mod=shared.mod
    local RAD=math.pi/180
    local rear_buttons={'action_one_pressed','action_one_hold','action_two_pressed','action_two_hold',
        'weapon_extra_pressed','weapon_extra_hold','dodge','sprint','action_interact','combat_ability_pressed','grenade_ability_pressed'}
    local function finite(n)
        return type(n)=='number' and n==n and math.abs(n)<math.huge
    end
    local function slider(feature,key,fallback,low,high)
        local value=tonumber(feature:get(key))
        return math.max(low,math.min(high,finite(value) and value or fallback))
    end

    -- NEXT11: choosing a zone by raw damage rewards useless overkill.
    -- Compare the number of legal contacts needed to finish this *same* enemy,
    -- discounted by sweep shape and observed line-of-sight confidence.
    -- Without a source-backed HP value the previous damage-as-health fallback
    -- treated *every* point as a one-hit kill. That systematically selected
    -- high-contact torso points over higher-DPS heads on unknown-health enemies.
    -- Rank such points by expected seconds per effective damage instead; do
    -- NOT infer a kill count or server hit from missing health data.
    function shared._melee_unknown_hp_cost_next14(damage,chance,cadence,steps,error,speed)
        damage=tonumber(damage);chance=tonumber(chance)
        cadence=tonumber(cadence);steps=tonumber(steps)
        error=tonumber(error);speed=tonumber(speed)
        if not finite(damage) or damage<=0 or not finite(chance) or chance<=0
            or not finite(cadence) or cadence<=0 or not finite(steps) or steps<=0
            or not finite(error) or error<0 or not finite(speed) or speed<=0 then
            return math.huge
        end
        local turn_seconds=error*180/math.pi/speed
        return (cadence+turn_seconds)/(damage*math.max(.05,chance)*steps)
    end

    function shared._melee_health_changed_next11(previous,current)
        -- A previously UNKNOWN HP which has just become available changes
        -- kill breakpoints immediately. Likewise loss of a live HP witness
        -- invalidates an old 120ms torso/head choice; never reuse its TTK.
        local old_ok=finite(previous) and previous>0
        local new_ok=finite(current) and current>0
        if old_ok~=new_ok then return true end
        return old_ok and new_ok and math.abs(previous-current)>=.5 or false
    end
    -- NEXT18: expected time from THIS legal first contact, not full combo
    -- duration divided into fictitious equal strikes. The caller supplies
    -- one native action's damage for the candidate's ray-verified armor zone.
    -- This is a ranking estimate only; it is not a contact/hit guarantee.
    function shared._melee_aim_cost_next18(hp,damage,chance,first_impact,cadence,steps,error,speed)
        if not finite(hp) or hp<=0 or not finite(damage) or damage<=0
            or not finite(chance) or chance<=0 or not finite(cadence) or cadence<=0
            or not finite(steps) or steps<=0 or not finite(error) or error<0
            or not finite(speed) or speed<=0 then return math.huge end
        local interval=math.max(.12,cadence/steps)
        local first=finite(first_impact) and first_impact>0 and first_impact or interval
        local contacts=math.ceil(hp/damage)/math.max(.05,chance)
        return first+math.max(0,contacts-1)*interval+error*180/math.pi/speed
    end

    -- Align only after a correlated block start and a new safe window. A
    -- turning frame never publishes a target to the native attack trigger.
    function shared._melee_rear_counter14616(self,player,unit,targeting,input,now,dt,constraints)
        local owner17=get_mod("SmartCombatCore")
        if owner17 and owner17.physical_sprint17 and owner17.physical_sprint17(unit,now) then return false end
        local core=get_mod('SmartCombatCore')
        if not core or core._active~=true or not core._sms_rear_counter14616
            or not core.smartmelee_rear_counter14616 or not core.smartmelee_rear_handoff14616 then return end
        local feature=get_mod('SmartMelee')
        local profile=feature and feature:get('smart_melee_profile14614')
        if not feature or not feature:is_enabled() or (profile~='rage' and profile~='semi_rage' and profile~='custom')
            or feature:get('smart_melee_aim19')==false or feature:get('smart_melee_aim_lmb_only20')==true
            or shared._companion_owns_view() then
            core._sms_rear_counter14616=nil
            return
        end
        local o=self._orientation
        local last_yaw,last_pitch=mod._last_final_yaw,mod._last_final_pitch
        if not o or last_yaw==nil or last_pitch==nil then return end
        local delta=shared._angle_delta
        if now<(mod._release_until or 0)
            or math.abs(delta(last_yaw,o.yaw))+math.abs(delta(last_pitch,o.pitch))>.05*RAD then
            core._sms_rear_counter14616=nil
            return
        end
        for i,key in ipairs(rear_buttons) do
            local held,known=shared._physical_hold(input,key)
            if held or (i<=4 and not known) then
                core._sms_rear_counter14616=nil
                return
            end
        end
        if not finite(dt) or dt<=0 or shared._smartdefense_busy(now) then return end
        local preview=core.smartmelee_rear_counter14616(now,unit)
        if not preview then return end
        local ticket,victim=preview.ticket,preview.ticket.unit
        local breed,name,tags=shared._breed(victim)
        local guard=core.daemonhost_policy
        if not breed or not shared._health_alive(victim) or not guard or not guard.target_allowed(victim,breed)
            or (shared.CLOSE_BURSTER_NAMES and shared.CLOSE_BURSTER_NAMES[name]) then
            core._sms_rear_counter14616=nil
            return
        end
        local pos,forward=shared._hook_camera(self,player,unit,targeting)
        local point=shared._node_pos(victim,'j_spine') or shared._node_pos(victim,'j_spine1')
            or shared._node_pos(victim,'j_hips')
        if not pos or not forward or not point then return end
        local aim=point-pos
        local distance=Vector3.length(aim)
        if not finite(distance) or distance<0 or distance>preview.reach then
            core._sms_rear_counter14616=nil
            return
        end
        local visible,_,surface,zone=shared._ray_first_hit(pos,point,victim,true)
        if not visible or (shared._is_blocking_shield_zone and shared._is_blocking_shield_zone(zone,victim)) then
            core._sms_rear_counter14616=nil
            return
        end
        local yaw,pitch=shared._dir_to_yaw_pitch((surface or point)-pos)
        if not yaw then return end
        local dy,dp=delta(o.yaw,yaw),delta(o.pitch,pitch)
        local error=math.sqrt(dy*dy+dp*dp)
        if error<=4*RAD then
            local center,_,contact,hit_zone=shared._current_center_first_hits(pos,forward,victim,preview.reach)
            if center and contact then
                tags=tags or breed.tags or {}
                local status={unit=victim,name=name,t=now,distance=Vector3.length(contact-pos),reachable=true,
                    hit_zone=hit_zone,reticle_hit_zone=hit_zone,reticle_checked=true,elite=tags.elite==true,
                    special=tags.special==true,monster=tags.monster==true,captain=tags.captain==true,
                    disabler=tags.disabler==true,stage='smart-solver'}
                local hint=core.smartmelee_rear_handoff14616(preview,status,now)
                if hint and shared._melee_contact24(unit,contact,hint.action_settings,hint.weapon_template,pos,forward) then
                    hint.rear_counter_ticket14616=ticket
                    return hint
                end
            end
        end
        if error<.1*RAD then return end
        -- The native correlated after-block counter is an urgent turn;
        -- use its independent configured speed instead of the normal slider.
        local rate=slider(feature,'smart_melee_rear360_urgent_speed14614',3000,120,3000)*RAD
        local strength=slider(feature,'smart_melee_aim_strength19',50,0,100)/100
        local step=math.min(strength,rate*math.min(dt,1/30)/error)
        local sy,sp=dy*step,dp*step
        if type(constraints)=='table' then
            if finite(constraints.yaw) and constraints.yaw>=0 then
                local limit=constraints.yaw*dt;sy=math.max(-limit,math.min(limit,sy))
            end
            if finite(constraints.pitch) and constraints.pitch>=0 then
                local limit=constraints.pitch*dt;sp=math.max(-limit,math.min(limit,sp))
            end
        end
        if sy==0 and sp==0 then return end
        o.yaw=math.mod_two_pi(o.yaw+sy)
        o.pitch=math.mod_two_pi(math.max(self._min_pitch or -math.pi*.499,
            math.min(self._max_pitch or math.pi*.499,delta(0,o.pitch)+sp)))
        if mod._rear_counter_logged14616~=ticket then
            mod._rear_counter_logged14616=ticket
            if mod._live_event146 then mod._live_event146('MELEE_REAR_TURN14616','after_native_block_start',now,distance) end
        end
        return nil,true
    end

    -- HF14627: detect a physical user turn on this very frame, without any
    -- artificial camera ownership lease. Natural camera control wins, even if
    -- the user moves the mouse in the same direction as the proposed assist.
    function shared._melee_manual_move14627(orientation)
        local o=orientation and orientation._orientation
        if not o or not finite(o.yaw) or not finite(o.pitch)
            or not finite(mod._last_final_yaw) or not finite(mod._last_final_pitch) then
            return false
        end
        local d=shared._angle_delta
        local movement=math.sqrt(d(mod._last_final_yaw,o.yaw)^2
            +d(mod._last_final_pitch,o.pitch)^2)
        return movement>=.20*RAD
    end
    -- R11 6 / R12 1: after the native start of a melee attack the started
    -- swing keeps its contact guidance. A decisive physical turn (fast
    -- flick, or a clear turn against the correction) marks the user as
    -- steering for the release window: callers then re-select the enemy
    -- nearest the new view instead of the old one. Small motion is ignored.
    function shared._melee_decisive_move_r11(orientation,dt,dy,now)
        if finite(now) and now<(mod._melee_release_r11 or 0) then return true end
        local o=orientation and orientation._orientation
        if not o or not finite(o.yaw) or not finite(o.pitch)
            or not finite(mod._last_final_yaw) or not finite(mod._last_final_pitch) then
            return false
        end
        local d=shared._angle_delta
        local my,mp=d(mod._last_final_yaw,o.yaw),d(mod._last_final_pitch,o.pitch)
        local step=finite(dt) and dt>0 and math.max(dt,1/240) or 1/60
        local speed=math.sqrt(my*my+mp*mp)/step
        local decisive=speed>=150*RAD
            or finite(dy) and dy~=0 and my*dy<0 and speed>=60*RAD
        if decisive and finite(now) then
            local ms=tonumber(shared._safe_setting('user_release_ms',180)) or 180
            mod._melee_release_r11=now+math.max(.08,math.min(.6,ms/1000))
        end
        return decisive
    end

    -- HF14627: value-based decision, not a timed target lock. The only focus
    -- advantage is an actually current native melee plan with an in-reach,
    -- recently observed target. A past target ID does not bias the decision.
    -- In particular, classifying an enemy as a disabler/elite is NOT a reason
    -- for an ordinary huge turn across the player's manual line of sight.
    function shared._melee_rank_value14627(candidate)
        local error=tonumber(candidate and candidate.error)
        local distance=tonumber(candidate and candidate.distance)
        if not finite(error) or error<0 or error>math.pi
            or not finite(distance) or distance<0 then return nil end
        if candidate.imminent then
            -- Only a fresh, committed, target-me attack with a native TTI
            -- can set imminent in the sensor below. Defense remains owner.
            return 0,distance+error*.05
        end
        -- The local authorized 360 lane is distinct from ordinary FOV and
        -- the warning shell. An unaligned candidate is still preview-only.
        if error>55*RAD and not (candidate.turn360_authorized143 and candidate.in_range) then return nil end
        if not candidate.in_range and error>25*RAD then return nil end
        -- A small distance difference must not make us turn our back on
        -- a visible, in-reach opponent. Rear threats with verified TTI
        -- have already taken priority. Keep ordinary 360 reacquisition.
        local tier=candidate.in_range and (error<=math.pi*.5 and 1 or 2) or 3
        -- Angle and readiness stabilize near ties, never dominate a material
        -- root-distance advantage. Existing committed actions are gated below.
        local score=distance+math.min(.03,error*.01)
            -(candidate.native_ready and .04 or 0)-(candidate.intent_next6 and .02 or 0)
        -- R11 7: current threat before future threat. Inside the same reach
        -- tier, an enemy whose fresh native record is a committed attack on
        -- this player outranks a nearer idle one (a hit can stagger or kill
        -- it before its damage frame and removes a simultaneous threat).
        if candidate.committed_me then score=score-10 end
        return tier,score
    end

    -- NEXT21: read the current native animation phase, using its fixed clock.
    -- This is an optional camera gate, never permission to start an attack.
    -- Legacy source adapters without a component reader keep their contract;
    -- a live reader with unavailable data reports UNKNOWN and yields.
    function shared._melee_native_phase_next21(unit,template)
        if type(shared._read_component)~='function' then return nil end
        local ok,wa=pcall(shared._read_component,unit,'weapon_action')
        if not ok or not wa then return 'unknown' end
        local good,name,start,scale,weapon=pcall(function()
            return wa.current_action_name,wa.start_t,wa.time_scale,wa.template_name
        end)
        if not good or type(template)~='table' or type(template.actions)~='table' then return 'unknown' end
        if type(template.name)=='string' and type(weapon)=='string' and template.name~=weapon then return 'unknown' end
        -- Exact ActionHandler IDLE sentinel has no action-table entry.
        -- Unknown active actions or mismatched templates remain protected.
        if name=='none' and start==-math.huge and type(weapon)=='string'
            and weapon==template.name and finite(scale) and scale>0 then
            local exact,initial=pcall(function()
                return wa.previous_action_name=='none' and wa.action_context_id==0
                    and wa.end_t==-math.huge and wa.used_input=='NO_RAW_INPUT'
            end)
            if exact and initial then return 'idle' end
        end
        local action=template.actions[name]
        if type(action)~='table' then return 'unknown' end
        if action.kind~='windup' and action.kind~='block_windup' and action.kind~='sweep' then return 'idle' end
        local core=get_mod('SmartCombatCore')
        local time=core and core.smart_time
        local fixed
        if time then fixed=time:now('fixed')
        else
            local ext=Managers and Managers.state and Managers.state.extension
            if ext and type(ext.latest_fixed_t)=='function' then
                local read,value=pcall(ext.latest_fixed_t,ext)
                if read then fixed=value end
            end
        end
        if not finite(fixed) or fixed<0 or not finite(start) or start<0 or fixed<start
            or not finite(scale) or scale<=0 then return 'unknown' end
        local offset=action.action_time_offset or 0
        if not finite(offset) then return 'unknown' end
        local elapsed=(fixed-start)*scale+offset
        if action.kind=='windup' or action.kind=='block_windup' then return 'windup',elapsed-offset end
        local first,last=action.damage_window_start,action.damage_window_end
        if not finite(first) or not finite(last) or first<0 or last<first then return 'unknown' end
        if elapsed<first then return 'sweep_prepare',elapsed end
        if elapsed<=last then return 'impact',elapsed end
        return 'recovery'
    end

    -- Preserve the configured 60-Hz strength while making its decay depend on
    -- elapsed main time. The speed slider remains an angular-speed ceiling.
    function shared._melee_turn_fraction_next21(strength,dt,error,rate)
        if not finite(strength) or not finite(dt) or strength<=0 or dt<=0 then return 0 end
        if strength>=1 then return 1 end
        dt=math.min(dt,1/30)
        local decay=-math.log(1-strength)*60
        if not finite(error) or error<=0 or not finite(rate) or rate<=0 then
            return 1-math.exp(-decay*dt)
        end
        -- Integrate the speed-limited exponential, including the instant it
        -- leaves the ceiling. A per-frame min(rate*dt, exponential step)
        -- otherwise changes the path at 30/60/120 Hz near that boundary.
        local remaining=error
        local threshold=rate/decay
        if remaining>threshold then
            local linear=math.min(dt,(remaining-threshold)/rate)
            remaining=remaining-rate*linear;dt=dt-linear
        end
        remaining=remaining*math.exp(-decay*dt)
        return math.max(0,math.min(1,(error-remaining)/error))
    end

    -- This is only the read-only 360-degree sensor and cooperative camera
    -- prealignment. It cannot attack, increase native sweep reach or equip a
    -- weapon. Any melee input still passes the independent native ActionHandler.
    function shared._melee_close360_turn14624(self,player,unit,targeting,input,now,dt,constraints,frontier_hint)
        -- R6: each early gate names itself for the SMART360_R6 summary.
        mod._melee_value14627_last_reason='gate-sprint'
        local owner17=get_mod("SmartCombatCore")
        if owner17 and owner17.physical_sprint17 and owner17.physical_sprint17(unit,now) then return false end
        local core=get_mod('SmartCombatCore')
        local feature=get_mod('SmartMelee')
        mod._melee_value14627_last_reason='gate-disabled-or-companion'
        if not core or core._active~=true or not feature or not feature:is_enabled()
            or type(core.smartmelee_close_sensor_envelope14624)~='function'
            or feature:get('smart_melee_aim19')==false
            or feature:get('smart_melee_aim_lmb_only20')==true
            or shared._companion_owns_view() then return false end
        mod._melee_value14627_last_reason='gate-defense-busy'
        if shared._smartdefense_busy(now) then return false end
        local profile=feature:get('smart_melee_profile14614')
        mod._melee_value14627_last_reason='gate-profile-legit'
        -- R4 live feedback: Custom keeps its own off-FOV speeds; only Legit stays in the cone.
        if profile~='rage' and profile~='semi_rage' and profile~='custom' then return false end
        local envelope=core.smartmelee_close_sensor_envelope14624(now)
        mod._melee_value14627_last_reason='gate-no-native-envelope'
        if not envelope or envelope.player~=unit or not finite(envelope.reach)
            or envelope.reach<=0 then return false end
        mod._melee_value14627_last_reason='gate-release-window'
        if now<(mod._release_until or 0) or not finite(dt) or dt<=0 then return false end
        mod._melee_value14627_last_reason='gate-other-owner'
        if core._physical_rmb_held or core._auto_block_required or core._dodge_request
            or core._parry_request or core._auto_push_request or core._sa_tx
            or core._shivs_tx or (core._input_veto_until and now<core._input_veto_until) then
            return false
        end
        local survival=core.smart_survival14608
        mod._melee_value14627_last_reason='gate-survival-threat'
        if survival and type(survival.current_melee36014615)=='function'
            and survival.current_melee36014615(core._smart_melee_360_threat14614,
                now,core._threat_ranked) then return false end
        mod._melee_value14627_last_reason='gate-physical-button'
        for i,key in ipairs(rear_buttons) do
            local held,known=shared._physical_hold(input,key)
            if held or (i<=4 and not known) then return false end
        end
        mod._melee_value14627_last_reason='gate-camera'
        local o=self and self._orientation
        if not o or not finite(o.yaw) or not finite(o.pitch) then return false end
        local pos,forward=shared._hook_camera(self,player,unit,targeting)
        local origin=shared._unit_pos and shared._unit_pos(unit)
        if not pos or not forward or not origin then return false end
        mod._melee_value14627_last_reason='no_enemy_in_native_shell'

        local reach=math.min(6,envelope.reach)
        -- Only a small weapon-specific warning shell, never 20m knife tracking.
        local sense=reach
        if finite(envelope.detect_reach) and envelope.detect_reach>reach then
            sense=math.min(6,reach+.80,envelope.detect_reach)
        end
        local nearby,_,root_distances
        if shared._nearby_enemy_units146 then
            nearby,_,root_distances=shared._nearby_enemy_units146(unit,sense,origin,true)
        end
        if type(nearby)~='table' or #nearby==0 then
            mod._melee_close360_identity14624=nil
            return false
        end
        local fov=slider(feature,'smart_melee_aim_fov19',18,.1,18)*RAD
        local ready=mod._melee_target_status
        local plan=core._smart_melee_plan
        local plan_unit=plan and plan.context and plan.context.status
            and plan.context.status.unit
        local ready_unit=type(ready)=='table' and ready.unit or nil
        local ready_fresh=ready_unit~=nil and ready.reachable==true
            and finite(ready.t) and now>=ready.t and now-ready.t<=.15
            and plan and plan.first and plan.aim_action and plan_unit==ready_unit
            and core._sms and core._sms.reach20
            and type(core._sms.reach20.action)=='function'
            and (not plan.context.weapon_template or plan.context.weapon_template==envelope.template)
        local selected_reach=nil
        if ready_fresh then
            local ok,r=pcall(core._sms.reach20.action,core._sms.reach20,
                plan.aim_action,plan.context.weapon_template)
            if ok and finite(r) and r>0 then selected_reach=r
            else ready_fresh=false end
        end

        -- A cached plan is not a committed attack. During a real native
        -- windup/impact or accepted route, keep its target and selected reach.
        local native_phase=shared._melee_native_phase_next21(unit,envelope.template)
        local protected_phase=native_phase=='windup' or native_phase=='sweep_prepare'
            or native_phase=='impact' or native_phase=='unknown'
        local lock=core._smart_melee_charge_lock
        local receipt=lock and lock.request21
        local pending=receipt and receipt.template_ref==envelope.template
            and receipt.epoch146==(core._intent_epoch or 0)
            and receipt.accepted_phases21 and receipt.accepted_phases21.hold==true
            and receipt.accepted_phases21.release~=true and not lock.input_lost138
        local route=core._smart_melee_chain_tx146
        local routed=route and route.template_ref==envelope.template
            and route.epoch==(core._intent_epoch or 0)
        local committed=protected_phase or pending or routed
        local attack_reach=committed and selected_reach or reach
        local intent=core._smart_melee_turn_intent_next6
        local turn_intent_valid=intent and (profile=='rage' or profile=='semi_rage' or profile=='custom') and intent.player==unit
            and intent.template==envelope.template and intent.slot=='slot_primary'
            and intent.epoch==(core._intent_epoch or 0)
            and finite(intent.at) and now>=intent.at and now-intent.at<=.18
            and intent.phase=='PREVIEW_ONLY_NO_NATIVE_ATTACK'
        -- Broadphase is bounded; all threat eligibility is read from the
        -- current native snapshot. No old target age, dwell or sticky bonus.
        local pool={}
        local scan=math.min(64,#nearby)
        -- Reserve the nearest 48 and rotate the remaining 16 only in large
        -- crowds. The existing 64 candidate / 16 ray ceilings are unchanged.
        local fixed=root_distances and math.min(scan,48) or 0
        local remainder=#nearby-fixed
        local cursor=math.floor(tonumber(mod._melee_close360_cursor14624) or 1)
        if cursor<1 or cursor>remainder then cursor=1 end
        mod._melee_close360_cursor14624=remainder>0 and (cursor+scan-fixed-1)%remainder+1 or 1
        for offset=0,scan-1 do
            local idx=offset<fixed and offset+1 or fixed+(cursor+offset-fixed-1)%remainder+1
            local hostile=nearby[idx]
            if hostile and shared._health_alive(hostile)
                and (not shared._is_enemy_unit146 or shared._is_enemy_unit146(unit,hostile)) then
                local breed,name,tags=shared._breed(hostile)
                local dh=core.daemonhost_policy
                local allowed=breed and dh and type(dh.target_allowed)=='function'
                    and dh.target_allowed(hostile,breed)
                if allowed and not (shared.CLOSE_BURSTER_NAMES
                    and shared.CLOSE_BURSTER_NAMES[name]) then
                    local root=shared._unit_pos(hostile)
                    local distance=root and (root_distances and root_distances[hostile] or Vector3.length(root-origin))
                    if finite(distance) and distance>=0 and distance<=sense+.000001 then
                        -- Broadphase turn cost is horizontal yaw, not the
                        -- 3-D angle to a ground-level root from eye height.
                        -- The selected head/torso point gets a fresh 3-D
                        -- angle and real ray check below.
                        local vector=root-origin
                        local yaw=shared._dir_to_yaw_pitch(vector)
                        if not yaw or vector.x==0 and vector.y==0 then
                            local point=shared._center_mass_point(hostile)
                            yaw=point and shared._dir_to_yaw_pitch(point-pos) or o.yaw
                        end
                        local error=yaw and math.abs(shared._angle_delta(o.yaw,yaw))
                        if finite(error) then
                            local rec=core._threat_cache and core._threat_cache[hostile]
                            local fresh=rec and finite(rec.last_seen_t)
                                and now>=rec.last_seen_t and now-rec.last_seen_t<=.25
                            local prediction=core.smart_global_threat146
                            local tti=fresh and rec and rec.committed==true
                                and rec.target_me==true and prediction
                                and type(prediction.remaining146)=='function'
                                and prediction.remaining146(rec,now) or nil
                            local imminent=finite(tti) and tti>0 and tti<=.65
                            tags=tags or breed.tags or {}
                            local candidate={unit=hostile,distance=distance,error=error,
                                in_range=distance<=attack_reach,
                                committed_me=fresh and rec.committed==true and rec.target_me==true or false,
                                turn360_authorized143=true,
                                imminent=imminent==true,
                                intent_next6=turn_intent_valid and hostile==intent.unit or false,
                                native_ready=ready_fresh and selected_reach
                                    and hostile==ready_unit and distance<=selected_reach+.05
                                    and ready.distance~=nil and finite(ready.distance)
                                    and ready.distance<=selected_reach+.05 or false,
                                disabler=tags.disabler==true or breed.disabler==true,
                                special=tags.special==true or breed.special==true,
                                elite=tags.elite==true or tags.monster==true
                                    or tags.captain==true}
                            -- A current offensive primary is not a second
                            -- camera election. Only the existing verified
                            -- emergency lane may supersede that decision.
                            if not (committed and ready_fresh) or candidate.imminent or hostile==ready_unit then
                                candidate.tier,candidate.score=shared._melee_rank_value14627(candidate)
                            end
                            if candidate.tier then pool[#pool+1]=candidate end
                        end
                    end
                end
            end
        end
        if #pool==0 then
            mod._melee_close360_identity14624=nil
            mod._melee_value14627_last_reason='no_attack_value_or_urgent_threat'
            return false
        end
        table.sort(pool,function(a,b)
            if a.tier~=b.tier then return a.tier<b.tier end
            if math.abs(a.score-b.score)>.000001 then return a.score<b.score end
            if math.abs(a.error-b.error)>.000001 then return a.error<b.error end
            return a.distance<b.distance
        end)
        -- Value hysteresis, without a time lock: a live, still visible focus
        -- survives tiny distance fluctuations. A different urgency tier, an
        -- executable native plan or a material value gain wins immediately.
        local focus=mod._melee_close360_identity14624
        if focus and focus.template==envelope.template and focus.epoch==(core._intent_epoch or 0)
            and finite(focus.t) and now>=focus.t and now-focus.t<=.25 then
            local winner=pool[1]
            for i=2,#pool do
                local current=pool[i]
                if current.unit==focus.unit and current.in_range
                    and current.tier==winner.tier and not winner.imminent
                    and math.abs(current.distance-winner.distance)<=.12
                    and current.score-winner.score<=.12 then
                    table.remove(pool,i);table.insert(pool,1,current)
                    mod._melee_hysteresis_kept_next21=(mod._melee_hysteresis_kept_next21 or 0)+1
                    break
                end
            end
        end
        -- Visibility is checked only after value sorting. We never treat a
        -- shield, wall or arbitrary rig point as a valid attackable surface.
        local best,best_point,best_candidate,best_surface=nil,nil,nil,nil
        local rays=0
        for n=1,#pool do
            if rays>=16 then break end
            local candidate=pool[n]
            local hostile=candidate.unit
            local head=shared._node_pos(hostile,'j_head')
            local point=head or shared._node_pos(hostile,'j_spine')
                or shared._center_mass_point(hostile)
            if point then
                local hit,hit_unit,surface,zone=shared._ray_first_hit(pos,point,hostile,false)
                rays=rays+1
                if (not hit or shared._is_blocking_shield_zone(zone,hostile)
                    or (point==head and zone~='head'))
                    and shared._center_mass_point and rays<16 then
                    point=shared._center_mass_point(hostile)
                    hit,hit_unit,surface,zone=shared._ray_first_hit(pos,point,hostile,false)
                    rays=rays+1
                end
                if hit and zone and not shared._is_blocking_shield_zone(zone,hostile) then
                    best,best_point,best_candidate=hostile,point,candidate
                    if hit_unit==hostile then best_surface=surface end
                    break
                end
            end
        end
        if not best then
            mod._melee_close360_identity14624=nil
            mod._melee_value14627_last_reason='no_current_native_los'
            return false
        end
        local selected_error=shared._angle(forward,best_point-pos)
        if not finite(selected_error) then return false end
        local urgent=best_candidate.imminent==true
        if not urgent and ready_fresh and best==ready_unit and shared._melee_contact24
            and shared._melee_contact24(unit,best_point,plan.aim_action,
                plan.context.weapon_template or envelope.template,pos,forward)==true then
            mod._melee_value14627_last_reason='native-sweep-already-covers-target'
            mod._melee_no_turn_next22=(mod._melee_no_turn_next22 or 0)+1
            return false
        end
        if not urgent and (protected_phase or pending or routed) then
            mod._melee_native_phase_holds_next21=(mod._melee_native_phase_holds_next21 or 0)+1
            mod._melee_value14627_last_reason='native-'..tostring(native_phase or 'pending')..'-camera-stable'
            return false
        end
        local lane=urgent and 'CONFIRMED_REAR_THREAT'
            or best_candidate.native_ready and 'NATIVE_ATTACK_READY'
            or best_candidate.in_range and 'IN_REACH_NO_FORCED_LOCK'
            or 'SHORT_EARLY_WARNING'
        mod._melee_close360_last_lane14625=lane
        mod._melee_close360_identity14624={unit=best,t=now,lane=lane,
            template=envelope.template,epoch=core._intent_epoch or 0}
        local geometry_yaw143
        if selected_error<=fov then
            -- A geometric handoff can be narrower than the configured aim cone.
            -- Reuse the current read-only root frontier from this callback;
            -- an existing exact sweep contact still wins without any turn.
            local adjust=false
            local frontier=frontier_hint and frontier_hint.legal_root_actions22
            local ws=frontier_hint and frontier_hint.weapon_state_next22
            if not urgent and best_candidate.in_range and frontier_hint
                and frontier_hint.allow_select==true and not frontier_hint.unit
                and ws and ws.melee and ws.slot=='slot_primary' and ws.template==envelope.template
                and type(frontier)=='table' and #frontier>0 and #frontier<=4
                and best_surface and mod.smartmelee_geometry_next22 then
                local outside=false
                local known=true
                local proof={unit=best,first_surface22=true,point_box=Vector3Box(best_point),
                    surface_box22=Vector3Box(best_surface)}
                for _,entry in ipairs(frontier) do
                    local class,why,yaw=mod.smartmelee_geometry_next22(unit,proof,entry.action,ws.template,pos,forward,true)
                    if class=='A' then outside=false;geometry_yaw143=nil;break end
                    if class=='B' and finite(yaw) then
                        outside=true
                        if not geometry_yaw143 or math.abs(yaw)<math.abs(geometry_yaw143) then geometry_yaw143=yaw end
                    elseif why=='outside-native-sweep-and-small-yaw' then outside=true else known=false end
                end
                adjust=known and outside
            end
            if not adjust then
                mod._melee_value14627_last_reason='native_attack_handoff'
                return false
            end
        end
        -- The small early-warning shell may make only a LOCAL correction.
        -- A preview target cannot generate a large turn or an attack.
        if not urgent and not best_candidate.in_range and selected_error>25*RAD then
            mod._melee_value14627_last_reason='preview_not_attackable'
            return false
        end
        if not urgent and selected_error>55*RAD
            and not (best_candidate.turn360_authorized143 and best_candidate.in_range) then
            mod._melee_value14627_last_reason='nonurgent_rear_yield'
            return false
        end
        -- Manual movement in either direction wins. This check is BEFORE
        -- changing the orientation and uses no time-based input lock.
        if shared._melee_manual_move14627(self) then
            mod._melee_close360_identity14624=nil
            mod._melee_value14627_manual_yields=(mod._melee_value14627_manual_yields or 0)+1
            mod._melee_value14627_last_reason='physical_mouse_yield'
            return false
        end
        local yaw,pitch=shared._dir_to_yaw_pitch(best_point-pos)
        if not yaw or not pitch then return false end
        local delta=shared._angle_delta
        local dy,dp=delta(o.yaw,yaw),delta(o.pitch,pitch)
        if geometry_yaw143 then dy,dp=geometry_yaw143,0 end
        mod._melee_value14627_last_reason='manual_override_yield'
        if shared._manual_override and shared._manual_override(self,dy,dp,now) then return false end
        local error=math.sqrt(dy*dy+dp*dp)
        mod._melee_value14627_last_reason='already_aligned'
        if error<.10*RAD then return false end
        -- NEXT7: the configured rate is the angular-speed CEILING; never
        -- silently clamp a 3000 deg/s value to 210. Authorization remains
        -- strict: manual mouse, defensive owners and native reach precede
        -- this calculation. Non-attackable warning-shell targets still get
        -- only slow local prealignment, never an unsolicited large turn.
        local speed=urgent
            and slider(feature,'smart_melee_rear360_urgent_speed14614',3000,120,3000)
            or slider(feature,'smart_melee_rear360_speed14614',1600,120,3000)
        if not urgent and not best_candidate.in_range then speed=math.min(speed,120) end
        local strength=slider(feature,'smart_melee_aim_strength19',50,0,100)/100
        if strength<=0 then return false end
        local fraction=urgent and strength or shared._melee_turn_fraction_next21(strength,dt,error,speed*RAD)
        local step=math.min(fraction,speed*RAD*math.min(dt,1/30)/error)
        local sy,sp=dy*step,dp*step
        if type(constraints)=='table' then
            if finite(constraints.yaw) and constraints.yaw>=0 then
                local limit=constraints.yaw*dt
                sy=math.max(-limit,math.min(limit,sy))
            end
            if finite(constraints.pitch) and constraints.pitch>=0 then
                local limit=constraints.pitch*dt
                sp=math.max(-limit,math.min(limit,sp))
            end
        end
        if sy==0 and sp==0 then return false end
        o.yaw=math.mod_two_pi(o.yaw+sy)
        o.pitch=math.mod_two_pi(math.max(self._min_pitch or -math.pi*.499,
            math.min(self._max_pitch or math.pi*.499,delta(0,o.pitch)+sp)))
        -- The pre-turn contact snapshot is not fresh native geometry after
        -- rotation. Require the existing sensor/planner handoff to rebuild it.
        mod._melee_candidates_next22=nil
        mod._melee_target_status=nil
        mod._melee_cached_target=nil
        mod._melee_cached_key=nil
        mod._melee_next_scan_t=0
        mod._melee_close360_turns14624=(mod._melee_close360_turns14624 or 0)+1
        mod._melee_value14627_last_reason=urgent and 'emergency_defense_turn'
            or 'cooperative_legal_target_turn'
        if urgent then
            mod._melee_value14627_emergency_turns=(mod._melee_value14627_emergency_turns or 0)+1
        end
        if now>=(mod._melee_close360_diag_next14624 or 0) then
            mod._melee_close360_diag_next14624=now+.40
            if mod._live_event146 then
                mod._live_event146('MELEE_360_VALUE14627',lane,now,best_candidate.distance)
            end
        end
        return true
    end
    -- R6 live log 2026-12-17: SmartMelee denied 1931 frames as
    -- off-FOV reacquisition while the camera assist applied only 15 frames.
    -- Count WHY the cooperative 360 turn yielded (bounded key set, frames,
    -- no behaviour change) so the next log names the real gate.
    do
        local turn360_r6=shared._melee_close360_turn14624
        shared._melee_close360_turn14624=function(...)
            local turned=turn360_r6(...)
            local why=turned and 'turned' or tostring(mod._melee_value14627_last_reason or '-')
            local rows=mod._melee360_reasons_r6
            if type(rows)~='table' then rows={n=0};mod._melee360_reasons_r6=rows end
            if rows[why] then rows[why]=rows[why]+1
            elseif rows.n<24 then rows.n=rows.n+1;rows[why]=1 end
            return turned
        end
    end

    local function settings()
        local feature=get_mod('SmartMelee')
        if not feature or not feature:is_enabled() then return nil end
        local function get(k,d) local ok,v=pcall(feature.get,feature,k);if ok and v~=nil then return v end;return d end
        if get('smart_melee_aim19',true)~=true then return nil end
        return {fov=math.max(.1,math.min(18,tonumber(get('smart_melee_aim_fov19',18)) or 18)),
            group_mode=get('smart_melee_sweep_group43',true)==true,
            speed=math.max(120,math.min(3000,tonumber(get('smart_melee_aim_speed19',1600)) or 1600)),
            strength=math.max(0,math.min(100,tonumber(get('smart_melee_aim_strength19',50)) or 50)),
            learn=get('smart_melee_aim_calibrate19',true)==true,
            lmb_only=get('smart_melee_aim_lmb_only20',false)==true}
    end
    shared._melee_aim_settings19=settings
    -- Keep only a previously eligible same-target point and exact planned
    -- native identity. No target acquisition, movement, or attack dispatch.
    function shared._melee_follow_seed98(core,unit,point,plan,reach,fov,config,now,volume98)
        local clock=core and core.smart_time
        local telemetry=core and core._sms and core._sms.swing_telemetry
        local template=plan and plan.context and plan.context.weapon_template
        local name=plan and plan.aim_action_name
        if not clock or type(clock.now)~='function' or type(clock.generation)~='function'
            or type(clock.simulation_generation)~='function' or not telemetry or not telemetry.current_sweep98
            or type(template)~='table' or type(template.actions)~='table' or template.actions[name]~=plan.aim_action
            or not point or not point.unit or not point.smart_melee and not volume98 or not finite(reach) or reach<=0 then return end
        local fixed=clock:now('fixed')
        if not finite(fixed) then return end
        local epoch=core._intent_epoch or 0
        local slot=telemetry.current_sweep98(unit,template,name,point.unit,epoch,clock)
        local generation,simulation=clock:generation(),clock:simulation_generation()
        if generation==nil or simulation==nil then return end
        mod._melee_follow98={owner=unit,point=point,template=template,name=name,action=plan.aim_action,
            reach=reach,fov=fov,lmb_only=config.lmb_only,at=now,fixed=fixed,epoch=epoch,volume98=volume98,
            generation=generation,simulation=simulation,
            native_start=slot and slot.native_start,native_id=slot and slot.id}
    end
    -- Use the same native-volume yaw application for the original correction
    -- and its already-committed continuation. Native constraints and manual
    -- override remain authoritative; no movement or attack input is emitted.
    function shared._melee_volume_yaw98(orientation,dy,dt,now,config,constraints,started_r11)
        if not finite(dy) or not finite(dt) or dt<=0 then return nil,'correction-invalid' end
        -- R12 1: a started swing (caller owns target choice) never yields here.
        if not started_r11 and shared._manual_override and shared._manual_override(orientation,dy,0,now,dt) then return nil,'manual-view-yield' end
        local fraction=shared._melee_turn_fraction_next21(config.strength/100,dt,math.abs(dy),config.speed*RAD)
        local step=dy*fraction
        local cap=config.speed*RAD*dt
        step=math.max(-cap,math.min(cap,step))
        if type(constraints)=='table' and finite(constraints.yaw) and constraints.yaw>=0 then
            step=math.max(-constraints.yaw*dt,math.min(constraints.yaw*dt,step))
        end
        if not finite(step) or step==0 then return nil,'correction-zero-step' end
        orientation._orientation.yaw=math.mod_two_pi(orientation._orientation.yaw+step)
        return step
    end
    function shared._melee_follow_through98(orientation,unit,position,forward,dt,now,constraints)
        local w=mod._melee_follow98
        if not w then return false end
        -- R11 5: a held sprint key no longer stops an already started swing.
        local owner17=get_mod("SmartCombatCore")
        if not w.native_start and owner17 and owner17.physical_sprint17 and owner17.physical_sprint17(unit,now)
            and shared._melee_native_sprinting_r11(unit) then return false end
        local function retire() mod._melee_follow98=nil;mod._melee_aim_point19=nil;return false end
        local config=settings()
        local core=get_mod('SmartCombatCore')
        local clock=core and core.smart_time
        local telemetry=core and core._sms and core._sms.swing_telemetry
        if not config or config.lmb_only~=w.lmb_only or not core or w.owner~=unit
            or not clock or type(clock.generation)~='function' or type(clock.simulation_generation)~='function'
            or not telemetry or not telemetry.current_sweep98
            or (core._intent_epoch or 0)~=w.epoch or clock:generation()~=w.generation
            or clock:simulation_generation()~=w.simulation
            or now<w.at or not w.native_start and now-w.at>.25
            or not position or not forward or not finite(dt) or dt<=0
            or not w.template.actions or w.template.actions[w.name]~=w.action then return retire() end
        -- Immediate native/manual ownership wins, even after the initial
        -- attack input was consumed. Unknown physical RMB is not permission.
        local source=core._smart_melee_aim_source33
        local manual_r11
        if w.native_start and shared._melee_decisive_move_r11(orientation,dt,nil,now) then
            -- R12 1: the user steers a started swing elsewhere. Release this
            -- point and let the normal lanes pick the enemy in the new view.
            retire();return false
        end
        if not w.native_start then manual_r11=shared._melee_manual_move14627(orientation) or now<(mod._release_until or 0) end
        if manual_r11
            or core._physical_rmb_held~=false or not finite(core._physical_rmb_t)
            or now<core._physical_rmb_t or now-core._physical_rmb_t>.20
            or source and source.unit==unit and source.manual_primary==true
            or core._smart_melee_manual_guard_latch or core._auto_block_required or core._auto_block_active
            or core._dodge_request or core._parry_request or core._auto_push_request
            or shared._smartdefense_busy(now) or shared._companion_owns_view() then
            retire();return true
        end
        local survival=core.smart_survival14608
        if survival and survival.current_melee36014615(core._smart_melee_360_threat14614,now,core._threat_ranked) then
            retire();return true
        end
        local slot,sweep_phase=telemetry.current_sweep98(unit,w.template,w.name,w.point.unit,w.epoch,clock,true)
        if not slot then
            if w.native_start then return retire() end
            return false -- still only an inert, short pre-start witness
        end
        if w.native_start then
            if slot.native_start~=w.native_start or slot.id~=w.native_id then return retire() end
        elseif slot.native_start<w.fixed then return retire()
        else w.native_start,w.native_id=slot.native_start,slot.id end
        if sweep_phase=='after_damage_window' then
            mod._melee_aim_point19=nil
            return true
        end
        local phase=shared._melee_native_phase_next21(unit,w.template)
        if phase~='sweep_prepare' and phase~='impact' then return retire() end
        local reach=core._sms.reach20 and core._sms.reach20:action(w.action,w.template)
        if not finite(reach) or reach<=0 then return retire() end
        reach=math.min(reach,w.reach)
        local fov=math.min(config.fov,w.fov)
        local point=w.point
        local breed,name=shared._breed(point.unit)
        if not breed or not shared._health_alive(point.unit) or not shared._is_enemy_unit146(unit,point.unit)
            or not core.daemonhost_policy or not core.daemonhost_policy.target_allowed(point.unit,breed)
            or shared.CLOSE_BURSTER_NAMES and shared.CLOSE_BURSTER_NAMES[name] then return retire() end
        if w.volume98 then
            local live=shared._melee_point_next22 and shared._melee_point_next22(point)
            if not live then return retire() end
            local diff=live-position
            local distance=Vector3.length(diff)
            local angle=shared._angle and shared._angle(forward,diff)
            if not finite(distance) or distance>reach or not finite(angle) or angle>fov*RAD then return retire() end
            local hit,_,surface,zone=shared._ray_first_hit(position,live,point.unit,false)
            if not hit or not zone or zone~=point.hit_zone or shared._is_blocking_shield_zone(zone,point.unit) then return retire() end
            local proof={unit=point.unit,first_surface22=true,point_box=Vector3Box(live),surface_box22=surface and Vector3Box(surface)}
            if type(mod.smartmelee_geometry_next22)~='function' then return retire() end
            local category,_,dy=mod.smartmelee_geometry_next22(unit,proof,w.action,w.template,position,forward,true)
            if category=='A' then return true end
            if category~='B' or not finite(dy) or math.abs(dy)>fov*RAD then return retire() end
            local step,why=shared._melee_volume_yaw98(orientation,dy,dt,now,config,constraints,true)
            if not step and why=='manual-view-yield' then retire() end
            return true
        end
        point.melee_fov19=fov;point.melee_speed19=config.speed;point.melee_strength19=config.strength
        point.melee_learning19=config.learn
        local fresh=shared._refresh_locked_candidate(position,forward,point)
        if not fresh or fresh.unit~=point.unit or fresh~=point or not finite(fresh.distance) or fresh.distance>reach
            or not finite(fresh.error) or fresh.error>fov*RAD
            or shared._is_blocking_shield_zone(fresh.hit_zone,fresh.unit) then return retire() end
        if shared._melee_no_turn_next22 and shared._melee_no_turn_next22(unit,fresh,w.action,w.template,position,forward) then
            return true -- native sweep already covers the same visible surface
        end
        mod._melee_aim_point19=fresh
        shared._apply_aim(orientation,fresh,dt,now,position,forward)
        return true
    end
    -- R11 5: the held sprint key alone is not a veto. Only a native sprint
    -- that Core is not already ending for a verified melee target is.
    function shared._melee_native_sprinting_r11(unit)
        local sprint=shared._read_component(unit,'sprint_character_state')
        if not sprint or sprint.is_sprinting~=true then return false end
        local core=get_mod('SmartCombatCore')
        local x=core and core._sms_sprint_exit_next6
        return not (x and x.unit==unit and x.phase=='pending')
    end
    function shared._melee_aim19(orientation,sensor,wp,unit,position,forward,dt,now,hint,constraints)
        local owner17=get_mod("SmartCombatCore")
        if owner17 and owner17.physical_sprint17 and owner17.physical_sprint17(unit,now)
            and shared._melee_native_sprinting_r11(unit) then return false end
        local config=settings()
        local diag=mod._melee_aim_diag33
        if type(diag)~='table' then
            diag={checks=0,allowed=0,applied=0,rejected={}}
            mod._melee_aim_diag33=diag
        end
        diag.checks=diag.checks+1
        local function stop(reason,range)
            diag.rejected[reason]=(diag.rejected[reason] or 0)+1
            diag.last_reason=reason
            mod._melee_aim_point19=nil
            mod._melee_follow98=nil
            mod._melee_aim_next19=nil
            if mod._tracking_runtime_services then mod._tracking_runtime_services:reset() end
            mod._melee_gate20={reason=reason,range=range,lmb_only=config and config.lmb_only,t=now}
            return false
        end
        if not config or not sensor or not hint or hint.stage~='smart-solver' then return stop('inactive') end
        -- Core's HumanInputHandler observes the ORIGINAL hardware LMB, after
        -- manual-block priority and BEFORE it adds any automated melee presses.
        -- Never trust a separately evaluated/simulated InputService action here.
        local core=get_mod('SmartCombatCore')
        if config.lmb_only then
            local source=core and core._smart_melee_aim_source33
            local age=source and type(source.t)=='number' and now-source.t or nil
            if not source or source.unit~=unit or source.allowed~=true
                or not age or age<-.08 or age>.20
                or not core._smart_melee_rmb_mode or core._smart_melee_manual_guard_latch then
                return stop('core-input-not-authorized-or-stale')
            end
            local auto_permitted=false
            if source.auto and core.smartmelee_trigger_permission23 then
                local ok,v=pcall(core.smartmelee_trigger_permission23,now,unit,sensor.unit)
                auto_permitted=ok and v==true
            end
            if not source.physical and not auto_permitted then
                return stop('physical-lmb-not-confirmed')
            end
        end
        if shared._smartdefense_busy(now) or shared._companion_owns_view() then return stop('defense-or-view-owner') end
        if shared._melee_manual_move14627(orientation) then return stop('manual-melee-aim-yield14627') end
        local rear_sensor=core and core._smart_melee_360_threat14614
        -- Only a still-current shared rear/side deadline may yield the camera.
        local survival=core and core.smart_survival14608
        if survival and survival.current_melee36014615(rear_sensor,now,core._threat_ranked) then
            return stop('melee360-imminent-defense-first')
        end
        if now<(mod._release_until or 0) then return stop('manual-view-yield') end
        if not core or core._physical_rmb_held or core._auto_block_required or core._dodge_request
            or core._parry_request or core._auto_push_request then return stop('core-defense-owns-frame') end
        local plan=core._smart_melee_plan
        if not plan or not plan.first or not plan.context or not plan.context.status
            or not core._sms then return stop('no-committed-melee-plan') end
        if plan.context.status.unit~=sensor.unit then return stop('sensor-plan-target-mismatch') end
        if sensor.geometry22=='C' or plan.context.status.geometry22=='C' then
            return stop('planner-target-native-geometry-rejected')
        end
        -- A same-name weapon replacement is still a different native template.
        -- Typed NEXT22 hints bind the camera to the exact planned action object.
        local live_template22=hint.weapon_state_next22 and hint.weapon_state_next22.template
        if live_template22 and (plan.context.weapon_template~=live_template22
            or (sensor.template22 and sensor.template22~=live_template22)
            or not live_template22.actions
            or live_template22.actions[plan.aim_action_name]~=plan.aim_action) then
            return stop('sensor-plan-weapon-action-mismatch')
        end
        local phase=shared._melee_native_phase_next21(unit,plan.context.weapon_template or hint.weapon_template)
        if phase=='impact' or phase=='unknown' then
            return stop('native-'..phase..'-camera-stable')
        end
        -- Re-read selected action geometry. A longer heavy may admit the sensor but
        -- never authorises correction for a shorter selected light attack.
        if not core._sms.reach20 then return stop('range-service-unavailable') end
        local reach,reach_source=core._sms.reach20:action(plan.aim_action,plan.context.weapon_template or hint.weapon_template)
        if not reach then return stop('native-range-unknown') end
        if type(sensor.distance)~='number' or sensor.distance>reach then return stop('out-of-selected-attack-range',reach) end
        -- NEXT22: the current selected native sweep can already intersect a
        -- visible body surface even when the reticle is several degrees away.
        -- Do this before a weakspot/point optimization requests a camera turn.
        if shared._melee_no_turn_next22 and shared._melee_no_turn_next22(unit,sensor,
            plan.aim_action,plan.context.weapon_template or hint.weapon_template,position,forward) then
            mod._melee_no_turn_next22=(mod._melee_no_turn_next22 or 0)+1
            if core._sms.target_event_next22 then
                core._sms.target_event_next22('MELEE_NO_TURN_NEEDED',sensor,hint.weapon_state_next22,now,
                    'fresh-first-surface-inside-selected-sweep',0)
            end
            return stop('native-sweep-already-covers-target',reach)
        end
        if sensor.needs_turn22==true and sensor.first_surface22==true
            and type(mod.smartmelee_geometry_next22)=='function' then
            -- Small corrections are derived from this action's volume, not
            -- from a demand to center the reticle on the selected opponent.
            if phase==nil or phase=='windup' or phase=='sweep_prepare' or phase=='impact' or phase=='unknown' then
                return stop('native-'..tostring(phase or 'unknown')..'-camera-stable',reach)
            end
            local point=shared._melee_point_next22 and shared._melee_point_next22(sensor)
            point=point or (sensor.point_box and sensor.point_box:unbox())
            local hit,_,surface,zone
            if point then hit,_,surface,zone=shared._ray_first_hit(position,point,sensor.unit,false) end
            if not hit or not zone or shared._is_blocking_shield_zone(zone,sensor.unit) then
                return stop('correction-first-surface-unavailable',reach)
            end
            local proof={unit=sensor.unit,first_surface22=true,point_box=Vector3Box(point),
                surface_box22=surface and Vector3Box(surface) or nil}
            local category,why,dy=mod.smartmelee_geometry_next22(unit,proof,plan.aim_action,
                plan.context.weapon_template or hint.weapon_template,position,forward,true)
            if category=='A' then return stop('native-sweep-already-covers-target',reach) end
            if category~='B' or not finite(dy) or not finite(dt) or dt<=0 then
                return stop(why or 'correction-no-native-benefit',reach)
            end
            local step,why98=shared._melee_volume_yaw98(orientation,dy,dt,now,config,constraints)
            if not step then return stop(why98,reach) end
            -- Re-observe the same actual native node/zone, never a new point.
            if type(sensor.node_name)=='string' then
                shared._melee_follow_seed98(core,unit,{unit=sensor.unit,node_name=sensor.node_name,hit_zone=zone},
                    plan,reach,config.fov,config,now,true)
            end
            diag.applied=diag.applied+1;diag.last_reason='small-native-volume-yaw'
            mod._melee_gate20={reason='small-native-volume-yaw',range=reach,t=now,actual_yaw22=step}
            if core._sms.target_event_next22 then
                core._sms.target_event_next22('MELEE_TURN_REQUESTED',sensor,hint.weapon_state_next22,now,why,step)
            end
            return true
        end
        mod._melee_gate20={reason='eligible',range=reach,source=reach_source,lmb_only=config.lmb_only,t=now}
        diag.allowed=diag.allowed+1
        -- HOTFIX43: a crowded melee swing is NOT a ranged target-lock.
        -- Focus a heavy elite/monster only when the player already points at it;
        -- otherwise measure the native sweep across nearby ordinary enemies.
        local priority=sensor.elite==true or sensor.monster==true or sensor.captain==true
            or sensor.special==true or sensor.disabler==true
        -- HOTFIX137: a Rager already selected by the Core melee planner may
        -- receive a small verified aim correction without requiring a perfect
        -- four-degree manual focus. No range, safety or FOV limit is bypassed.
        local name=string.lower(tostring(sensor.name or ''))
        local rager137=name=='cultist_berzerker' or name=='renegade_berzerker'
            or name:find('rager',1,true)~=nil
        local rager_focus137=rager137 and priority
            and (tonumber(sensor.distance) or 99)<=2.5
            and (tonumber(sensor.error) or 99)<=math.min(config.fov,6.0)*math.pi/180
        local manual_focus=priority and ((tonumber(sensor.error) or 99)<=4*math.pi/180
            or (sensor.reticle_focus19==true and sensor.reticle_checked==true)
            or rager_focus137)
        local adaptive_fov=manual_focus and math.max(config.fov,6) or config.fov
        if rager_focus137 then
            diag.rager_close_focus137=(diag.rager_close_focus137 or 0)+1
            if now>=(tonumber(mod._maniac137_melee_next_log_t) or 0) then
                mod._maniac137_melee_next_log_t=now+12
                mod:info('SMARTMANIAC137 MELEE-AIM eligible=%d breed=%s dist=%.2f error_deg=%.2f reach=%.2f',
                    diag.rager_close_focus137,tostring(sensor.name or '-'),
                    tonumber(sensor.distance) or -1,(tonumber(sensor.error) or 0)*180/math.pi,reach)
            end
        end
        local sweep=mod._melee_sweep43
        local group=nil
        if config.group_mode and sweep and type(sweep.scan)=='function' then
            local ok,value=pcall(sweep.scan,sweep,unit,position,forward,reach,
                plan.aim_action,plan.context.weapon_template or hint.weapon_template,now)
            if ok then group=value else
                diag.rejected['group-scan-unavailable']=(diag.rejected['group-scan-unavailable'] or 0)+1
            end
        end
        if group and group.lateral_threat then
            return stop('flank-pressure-defense-first',reach)
        end
        if group and group.crowd then
            -- HF14627: the Core already chose a legal swing and a target.
            -- Do not fight the native hit plan to collect speculative extra
            -- group coverage; finish the actual target correction instead.
            mod._melee_gate20.group_count=group.normal
            diag.group_native_handoff14627=(diag.group_native_handoff14627 or 0)+1
        end
        -- A selected, native-reachable elite/disabler inside the small melee
        -- assist cone is meaningful even without a manual 4-degree lock.
        -- This remains a camera-only assist; attack legality is unchanged.
        if priority and not manual_focus and sensor.reachable~=true then
            return stop('priority-without-reachable-native-plan',reach)
        end
        local selected=mod._melee_aim_point19
        local current_hp=tonumber(plan.context.target_health)
        local health_changed=shared._melee_health_changed_next11(mod._melee_aim_hp_next11,current_hp)
        if now>=(mod._melee_aim_next19 or 0) or not selected or selected.unit~=sensor.unit
            or mod._melee_aim_action19~=plan.aim_action_name or health_changed then
            mod._melee_aim_next19=now+.12;mod._melee_aim_action19=plan.aim_action_name
            mod._melee_aim_hp_next11=current_hp
            local breed=shared._breed(sensor.unit)
            wp.melee_fov19=adaptive_fov
            local candidates=shared._final_damage_candidates(position,forward,
                reach,sensor.unit,sensor.name,breed,wp,selected)
            local valid={};local best,cost_best
            local predicted=plan.decision_engine and plan.decision_engine.first_prediction
            local shape=predicted and predicted.shape or 'unknown'
            local ctx=plan.context
            local hp=tonumber(ctx.target_health)
            local action=plan.aim_action
            local function score(p) return p.melee_cost19 end
            for _,p in ipairs(candidates or {}) do
                if type(p.distance)=='number' and p.distance<=reach and p.error<=adaptive_fov*math.pi/180 then
                    local ok,damage=pcall(core._sms.decision_native_damage,action,
                        plan.first._sms_forces_special_active==true or ctx.runtime_special_active,
                        p.hit_zone,ctx,{unit=p.unit,distance=p.distance,hp=hp},
                        {edge=plan.first,charge_level=plan.first._sms_charge_level,target_index=1})
                    if ok and type(damage)=='number' and damage>0 then
                        -- Swing-geometry prior, not a promise that the collision sweep hits.
                        local r=mod._zone_policy19.region(p.hit_zone,p.kind=='weakspot')
                        local chance=(r=='head' or r=='weakspot') and
                            ((shape=='vertical' or shape=='thrust') and .76 or .46)
                            or (r=='torso' and .9 or .60)
                        local cadence=math.max(.15,tonumber(plan.decision_engine and plan.decision_engine.estimated_duration) or .6)
                        local steps=math.max(1,tonumber(plan.decision_engine and plan.decision_engine.path_steps) or 1)
                        local first=tonumber(plan.decision_engine and plan.decision_engine.first_impact_t141)
                            or tonumber(plan.first and plan.first._sms_impact27)
                        p.damage_estimate=damage
                        if hp and hp>0 and hp<math.huge and hp==hp then
                            p.melee_cost19=shared._melee_aim_cost_next18(hp,
                                damage,chance,first,cadence,steps,p.error,config.speed)
                        else
                            p.melee_cost19=shared._melee_unknown_hp_cost_next14(
                                damage,chance,cadence,steps,p.error,config.speed)
                        end
                        valid[#valid+1]=p
                        if not best or p.melee_cost19<cost_best then best=p;cost_best=p.melee_cost19 end
                    end
                end
            end
            if best then
                -- Native HP change means the old zone may now be gross overkill.
                -- Discard stale zone inertia, not the player's mouse priority.
                -- A measurable, source-evaluated head TTK improvement can
                -- bypass obsolete torso inertia. Do not force head when its
                -- armor/collider is worse: it must have passed the SAME
                -- native damage and ray validation as all other candidates.
                local head_breakthrough=false
                if best.hit_zone=='head' and selected and selected.unit==sensor.unit
                    and selected.hit_zone~='head' then
                    for _,p in ipairs(valid) do
                        if p.hit_zone==selected.hit_zone and p.melee_cost19
                            and p.melee_cost19<math.huge and p.melee_cost19>0
                            and best.melee_cost19<=p.melee_cost19*.88
                            then
                            head_breakthrough=true
                            break
                        end
                    end
                end
                best=mod._zone_policy19.stabilize(valid,best,
                    (health_changed or head_breakthrough) and nil or selected,
                    {zone_gain19=.10,zone_dwell19=.20},now,score)
                best.smart_melee=true;best.melee_fov19=adaptive_fov;best.melee_speed19=config.speed
                best.melee_strength19=config.strength;best.melee_learning19=config.learn
                best.guiding=true;best.guide_seed=best.error;best.guide_limit=adaptive_fov*math.pi/180
                if shared._anchor_surface13 then shared._anchor_surface13(best,selected,position,forward) end
            end
            selected=best;mod._melee_aim_point19=best
        end
        if not selected then return stop('no-visible-point-in-melee-cone',reach) end
        selected.melee_fov19=adaptive_fov;selected.melee_speed19=config.speed
        selected.melee_strength19=config.strength;selected.melee_learning19=config.learn
        local fresh=shared._refresh_locked_candidate(position,forward,selected)
        if not fresh or type(fresh.distance)~='number' or fresh.distance>reach
            or (fresh.error or 99)>adaptive_fov*math.pi/180 then return stop('fresh-point-unavailable-or-out-of-range',reach) end
        mod._melee_aim_point19=fresh
        local applied=shared._apply_aim(orientation,fresh,dt,now,position,forward)
        if applied then
            shared._melee_follow_seed98(core,unit,fresh,plan,reach,adaptive_fov,config,now)
            diag.applied=diag.applied+1
            diag.last_reason='applied'
            mod._melee_gate20.reason='applied'
        else
            diag.rejected['native-aim-yield-or-satisfied']=(diag.rejected['native-aim-yield-or-satisfied'] or 0)+1
            diag.last_reason='native-aim-yield-or-satisfied'
            mod._melee_gate20.reason='native-aim-yield-or-satisfied'
        end
        return applied
    end
end
