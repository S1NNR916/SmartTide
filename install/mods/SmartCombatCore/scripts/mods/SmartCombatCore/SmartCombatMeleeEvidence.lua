-- Smart Family v4.7.10.47; original part 3, subpart 2 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    mod._melee49_policy=mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeTempo")
    function mod._melee49_enabled()
        return _opt("smart_melee_aggressive_v49",true) and mod._smart_melee_rmb_mode==true
            and mod._physical_rmb_held~=true
    end
    -- A denied NEW trigger is not proof that an already acknowledged local
    -- sweep ended. This read-only observation is confined to finish_window.
    function mod._melee49_finish_mode_r8(ctx,ws,t)
        if not _opt("smart_melee_aggressive_v49",true) then return false,"disabled_setting","aggressive-disabled" end
        if mod._physical_rmb_held==true then return false,"manual_block","physical-rmb" end
        if mod._physical_rmb_held~=false then return false,"inactive_mode","physical-unknown" end
        local sampled=mod._physical_rmb_t
        if type(t)~='number' or type(sampled)~='number' or not (sampled<=t
            and t-sampled<=CFG.MELEE_COUNTER_BLOCK_INPUT_TTL) then return false,"inactive_mode","physical-stale" end
        if type(mod._smart_feature_enabled)=='function' and not mod._smart_feature_enabled("SmartMelee") then
            return false,"inactive_mode","feature-disabled" end
        if type(t)=='number' and t<(mod._hard_override_until or 0) then return false,"inactive_mode","hard-manual-override" end
        if mod._sg_ui_guard_active and mod._sg_ui_guard_active() then return false,"inactive_mode","ui-owner" end
        local trigger=mod._melee_trigger23
        if not trigger or not trigger.enabled or not trigger:enabled() then return false,"inactive_mode","trigger-disabled" end
        local telemetry=mod._sms and mod._sms.swing_telemetry
        if not telemetry or not telemetry.owns_active_sweep_r8 then return false,"inactive_mode","ownership-observer-unavailable" end
        local owned,reason=telemetry.owns_active_sweep_r8(ctx,ws,mod._intent_epoch or 0,mod.smart_time)
        if owned then return true,nil,"owned-sweep" end
        return false,"inactive_mode",reason or "no-owned-sweep"
    end
    function mod._melee49_controlled(unit,action)
        -- A damage/"counts as staggered" buff is NOT evidence that an attack stopped.
        if action=="stagger" or action=="staggered" then return true end
        local ei=get_mod("enemies_improved")
        local entry=ei and ei.enemy_cache and ei.enemy_cache[unit]
        if entry and entry.staggered==true and type(entry.stagger_timer)=="number" and ei.get_time then
            local ok,clock=pcall(ei.get_time)
            return ok and type(clock)=="number" and entry.stagger_timer>clock
        end
        return false
    end

    mod._event_hint = mod._event_hint or setmetatable({}, { __mode = "k" })
    mod._threat_cache = mod._threat_cache or setmetatable({}, { __mode = "k" })
    mod._threat_ranked = mod._threat_ranked or {}
    mod._summary = mod._summary or {}
    mod._last_scan_t = -100
    mod._force_scan = true

    function mod.threat_notify_event(unit, event_name)
        if not unit then return end
        mod._event_hint[unit] = { event = tostring(event_name or ""), at_t = _now(), until_t = _now() + CFG.EVENT_TTL }
        mod._force_scan = true
    end

    local function net_flight17(h,u,ctx,player)
        local state=Managers.state
        local gs=state.game_session and state.game_session:game_session()
        if not gs or state.unit_spawner:unit(h.net_id)~=u or not Unit.has_node(ctx.unit,"j_head") then return end
        local ok,v=pcall(GameSession.game_object_field,gs,h.net_id,"net_sweep_position")
        if ok and v then
            return mod._sd_trapper102.replicated(h,v,player,Unit.world_position(ctx.unit,Unit.node(ctx.unit,"j_head")).z)
        end
    end

    -- V47: detailed host phases and conservative replicated-husk observations.
    mod._v47_window_module = mod:io_dofile("SmartDefense/scripts/mods/SmartDefense/SmartDefenseDisablerWindow")
    mod._v47_window = mod._v47_window_module.new({
        enemy_velocity = _enemy_velocity, player_velocity = _enemy_velocity, target_is_local = _target_is_local,
        stunned = function(unit)
            local ei = get_mod("enemies_improved")
            local entry = ei and ei.enemy_cache and ei.enemy_cache[unit]
            if entry and entry.staggered and entry.stagger_timer and ei.get_time then
                local timer_ok, clock = pcall(ei.get_time)
                if timer_ok and entry.stagger_timer > clock then return true end
            end
            local ok, value = pcall(MinionState.is_staggered, unit)
            if ok and value then return true end
            local buff = ScriptUnit.has_extension(unit, "buff_system")
            if buff and MinionState.is_electrocuted then
                local controlled, yes = pcall(MinionState.is_electrocuted, buff)
                return controlled and yes == true
            end
            return false
        end,
        native_now = function()
            local tm = Managers and Managers.time
            if tm then local ok,t=pcall(tm.time,tm,"gameplay"); if ok then return tonumber(t) end end
        end,
    })
    function mod._v47_live_disabler(unit, now)
        local ctx=_local_player_ctx()
        if not ctx or not unit or not HEALTH_ALIVE[unit] then return false end
        local _,name=_breed(unit)
        local family=mod._v47_window_module.family[name]
        if not family then return nil end
        local action,data,known,sp=_running_action(unit)
        local active,tti,reason,episode=mod._v47_window:sample(unit,ctx.unit,family,action,known,sp,mod._event_hint[unit],
            _unit_position(unit),_unit_position(ctx.unit),now)
        if active==false then
            local rec=mod._threat_cache and mod._threat_cache[unit]
            if rec then rec.committed=false;rec.intersects=false;rec.tti=nil;rec.preemptive=false end
        end
        return active,tti,reason,episode
    end
    -- Ownership getters can run repeatedly at one main timestamp. Reuse only
    -- the full window calculation, after checking its live native witnesses.
    -- This visits existing owners, never the world/enemy list. Vector userdata
    -- is read now and only scalar coordinates are retained in the weak memo.
    local ownership_memo23=setmetatable({}, {__mode="k"})
    local ownership_read23=0
    local ownership_clock23={}
    local function owned_live23(unit,now)
        local memo=ownership_memo23[unit]
        if memo and memo.read==ownership_read23 then return memo.active,memo.tti,memo.reason,memo.episode end
        local ctx=ownership_clock23.ctx
        if not ctx or not unit or not HEALTH_ALIVE[unit] then return false end
        local _,name=_breed(unit)
        local family=mod._v47_window_module.family[name]
        if not family then return nil end
        local action,_,known,sp=_running_action(unit)
        sp=type(sp)=="table" and sp or nil
        local phase,internal,aborted=sp and sp.state,sp and sp.internal_state,sp and sp.charge_aborted
        local ready,collision=sp and sp.start_duration,sp and sp.start_colliding_with_players_timing
        local hint=mod._event_hint[unit]
        local event,event_t,event_until=hint and hint.event,hint and hint.at_t,hint and hint.until_t
        local deps=mod._v47_window.deps
        local target=deps.target_is_local(unit,ctx.unit)
        local control_ok,controlled=pcall(deps.stunned,unit)
        controlled=control_ok and controlled==true
        local globals=rawget(_G,"BLACKBOARDS");local bb=globals and globals[unit]
        local move=bb and bb.behavior and bb.behavior.move_state
        local epos,ppos=_unit_position(unit),_unit_position(ctx.unit)
        local ex,ey,ez=epos and epos.x,epos and epos.y,epos and epos.z
        local px,py,pz=ppos and ppos.x,ppos and ppos.y,ppos and ppos.z
        local vok,velocity=pcall(deps.enemy_velocity,unit)
        local vx,vy=vok and velocity and velocity.x,vok and velocity and velocity.y
        local pvok,pvelocity=pcall(deps.player_velocity,ctx.unit)
        local pvx,pvy=pvok and pvelocity and pvelocity.x,pvok and pvelocity and pvelocity.y
        local fok,forward=pcall(function() return Quaternion.forward(Unit.local_rotation(unit,1)) end)
        local fx,fy=fok and forward and forward.x,fok and forward and forward.y
        local window=mod._v47_window.windows[unit]
        local epoch,simulation,native_t=ownership_clock23.epoch,ownership_clock23.simulation,ownership_clock23.native_t
        if memo and native_t~=nil and memo.t==now and memo.epoch==epoch and memo.simulation==simulation
            and memo.native_t==native_t and memo.player==ctx.unit and memo.family==family
            and memo.action==action and memo.known==known and memo.sp==sp and memo.phase==phase
            and memo.internal==internal and memo.aborted==aborted and memo.ready==ready and memo.collision==collision
            and memo.event==event and memo.event_t==event_t and memo.event_until==event_until
            and memo.target==target and memo.controlled==controlled and memo.move==move
            and memo.ex==ex and memo.ey==ey and memo.ez==ez and memo.px==px and memo.py==py and memo.pz==pz
            and memo.vx==vx and memo.vy==vy and memo.pvx==pvx and memo.pvy==pvy and memo.fx==fx and memo.fy==fy
            and memo.window==window and memo.window_episode==(window and window.episode)
            and memo.window_active==(window and window.active) and memo.window_reason==(window and window.reason)
            and memo.proven_at==(window and window.last_proven_at) and memo.proven_tti==(window and window.last_proven_tti)
            and memo.proven_domain==(window and window.last_proven_domain) and memo.proven_seen==(window and window.last_proven_seen_t) then
            memo.read=ownership_read23
            return memo.active,memo.tti,memo.reason,memo.episode
        end
        local active,tti,reason,episode=mod._v47_live_disabler(unit,now)
        memo=memo or {};ownership_memo23[unit]=memo
        memo.read,memo.t,memo.epoch,memo.simulation,memo.native_t=ownership_read23,now,epoch,simulation,native_t
        memo.player,memo.family,memo.action,memo.known,memo.sp=ctx.unit,family,action,known,sp
        memo.phase,memo.internal,memo.aborted,memo.ready,memo.collision=phase,internal,aborted,ready,collision
        memo.event,memo.event_t,memo.event_until=event,event_t,event_until
        memo.target,memo.controlled,memo.move=target,controlled,move
        memo.ex,memo.ey,memo.ez,memo.px,memo.py,memo.pz=ex,ey,ez,px,py,pz
        memo.vx,memo.vy,memo.pvx,memo.pvy,memo.fx,memo.fy=vx,vy,pvx,pvy,fx,fy
        window=mod._v47_window.windows[unit]
        memo.window,memo.window_episode,memo.proven_at,memo.proven_tti=window,window and window.episode,
            window and window.last_proven_at,window and window.last_proven_tti
        memo.window_active,memo.window_reason,memo.proven_domain,memo.proven_seen=window and window.active,
            window and window.reason,window and window.last_proven_domain,window and window.last_proven_seen_t
        memo.active,memo.tti,memo.reason,memo.episode=active,tti,reason,episode
        return active,tti,reason,episode
    end
    function mod._v47_release_stale_ownership(now)
        local deadlines=mod._v47_hard_veto_deadlines or {}
        if next(deadlines)==nil and not (mod._dodge_request and mod._dodge_request_unit)
            and not (mod._auto_push_request and mod._auto_push_unit)
            and not (mod._ranged_push_request and mod._ranged_push_unit) then
            if next(ownership_memo23) then ownership_memo23=setmetatable({}, {__mode="k"}) end
            mod._v47_hard_veto_until=0
            mod._input_veto_until=mod._v47_other_veto_until or 0
            return
        end
        local clock=mod.smart_time
        if clock then
            ownership_clock23.native_t=clock:now("gameplay")
            ownership_clock23.epoch=clock:generation()
            ownership_clock23.simulation=clock:simulation_generation()
        else
            ownership_clock23.native_t=mod._v47_window.deps.native_now()
            ownership_clock23.epoch=nil;ownership_clock23.simulation=nil
        end
        if mod._v47_last_ownership_check_t==nil then ownership_memo23=setmetatable({}, {__mode="k"}) end
        ownership_read23=ownership_read23+1
        ownership_clock23.ctx=_local_player_ctx()
        mod._v47_last_ownership_check_t = now
        -- Only revoke input owned by the disabler that stopped being dangerous.
        -- Independent melee/other threats retain their own veto deadlines.
        deadlines=mod._v47_hard_veto_deadlines or {}
        local remaining=0
        local revoked,revoked_reason
        for unit,deadline in pairs(deadlines) do
            if deadline<=now then deadlines[unit]=nil
            else
                local active,_,reason=owned_live23(unit,now)
                if active==false then
                    deadlines[unit]=nil;revoked=unit;revoked_reason=reason
                else remaining=math.max(remaining,deadline) end
            end
        end
        if revoked and now>=(mod._v47_release_log_t or 0) and mod.info then
            mod._v47_release_log_t=now+1
            mod:info("SMARTWINDOW47 RELEASE unit=%s reason=%s other_veto_remaining=%.3f",
                tostring(revoked),tostring(revoked_reason),math.max(0,math.max(remaining,mod._v47_other_veto_until or 0)-now))
        end
        mod._v47_hard_veto_until=remaining
        mod._input_veto_until=math.max(remaining,mod._v47_other_veto_until or 0)
        local unit=mod._dodge_request and mod._dodge_request_unit
        if unit and owned_live23(unit,now)==false then
            mod._sd_settle_dodge_cooldown141(now,false)
            mod._dodge_request=false; mod._dodge_request_hard=false
            mod._dodge_move_override=nil; mod._dodge_move_until=0; mod._dodge_force_move=false
            mod._dodge_get_injected_until=0
            mod._sd_bump("disabler_window_dodge_cancel")
        end
        if mod._auto_push_request and mod._auto_push_unit and owned_live23(mod._auto_push_unit,now)==false then
            if mod._v47_cancel_push then mod._v47_cancel_push()
            else mod._auto_push_request=false;mod._auto_push_unit=nil end
        end
        if mod._ranged_push_request and mod._ranged_push_unit and owned_live23(mod._ranged_push_unit,now)==false then
            _cancel_ranged_push25(now,ownership_clock23.ctx)
        end
        -- Do not retain scratchpad/extension references for former owners.
        for owner,memo in pairs(ownership_memo23) do
            if memo.read~=ownership_read23 then ownership_memo23[owner]=nil end
        end
    end

    function _scan(t, force)
        local ctx = _local_player_ctx()
        if not ctx then
            mod._summary = {}
            mod._threat_ranked = {}
            mod._smart_melee_360_threat14614 = nil
            mod._last_scan_t = nil
            mod._force_scan = true
            return nil
        end
        local active = mod._summary and (mod._summary.top or mod._summary.windup or mod._summary.preparing14609)
        local interval = active and CFG.SCAN_ACTIVE or CFG.SCAN_IDLE
        local previous_scan=mod._last_scan_t or -100
        if not force and not mod._force_scan and t>=previous_scan and t-previous_scan<interval then return ctx end

        local side_sys = Managers.state.extension and Managers.state.extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy")
        local ppos = _unit_position(ctx.unit)
        if not enemies or not ppos then return ctx end

        local ranked, seen = {}, {}
        -- Read the existing native player view ONCE per scanner tick. A360
        -- threat metadata never owns the camera or authorizes a melee swing.
        -- Optional in older/source-only test contexts. Missing camera is
        -- UNKNOWN rear azimuth, never a hard Lua fault or invented forward.
        local player_look14614=nil
        if type(_camera)=="function" then
            local ok,_,look=pcall(_camera,ctx)
            if ok then player_look14614=look end
        end
        local policy=mod.smart_survival14608
        local tm=Managers.time
        local clock_ok,native_t
        if mod.smart_time then native_t=mod.smart_time:now('gameplay');clock_ok=native_t~=nil
        elseif tm and type(tm.time)=='function' then clock_ok,native_t=pcall(tm.time,tm,'gameplay') end
        if not clock_ok then native_t=nil end
        local team_module=mod.smart_runtime_services and mod.smart_runtime_services.team
        local team_roster=team_module and team_module.roster14613
            and team_module:roster14613(ctx.unit) or nil
        local summary = {
            ally_protection22={},
            top = nil,
            immediate = nil,
            melee = nil,
            hard = nil,
            hound = nil,
            hound_primary = nil,
            direct_dodge = nil,
            ranged = nil,
            melee_count = 0,
            ranged_count = 0,
            ranged_pressure14613={local_attack_leaves=0,ally_attack_leaves=0,
                local_sniper_aiming=0,ally_sniper_aiming=0,total_confirmed=0,
                evidence='REPLICATED_TARGET_ID_AND_NATIVE_ACTION_LEAF_NOT_DAMAGE'},
            blockable = nil,
            any_committed = false,
        }

        for i = 1, #enemies do
            local e = enemies[i]
            if HEALTH_ALIVE[e] then
                local epos = _unit_position(e)
                if epos then
                    local distance = Vector3.distance(ppos, epos)
                    if type(distance)=='number' and distance==distance and distance>=0
                        and distance<math.huge and distance<=CFG.MAX_DISTANCE then
                        local breed, name, tags = _breed(e)
                        local action, action_data, action_known, scratchpad = _running_action(e)
                        -- HOTFIX99: the captain's next explosion may begin only
                        -- after the previous BT action has actually exited.
                        if action ~= 'void_shield_explosion' and mod._sd_captain_window99 then
                            mod._sd_captain_window99[e] = nil
                        end
                        local hint = mod._event_hint[e]
                        if hint and (hint.until_t or 0) < t then mod._event_hint[e] = nil; hint = nil end
                        -- R11 8: replicated attack animation names the native
                        -- melee leaf the client cannot read (no behavior tree).
                        local anim_r11 = hint and hint.attack_r11 and not action_known
                            and type(hint.action) == 'string' and hint or nil
                        if anim_r11 then action = anim_r11.action end
                        -- HOTFIX146_13: classify the network target once when this is
                        -- a ranged specialist; fail closed for teammates on missing IDs.
                        local candidate_ranged=(SNIPERS and SNIPERS[name])
                            or (GUNNERS and GUNNERS[name]) or (REAPERS and REAPERS[name])
                            or (SHOTGUNNERS and SHOTGUNNERS[name]) or (FLAMERS and FLAMERS[name])
                            or (BOMBERS and BOMBERS[name]) or (tags and tags.ranged==true)
                        local target_role14613,ally_victim22,ally_id22 = 'UNKNOWN',nil,nil
                        if team_roster and team_module.target14613 then
                            target_role14613,ally_victim22,ally_id22=team_module:target14613(e,team_roster)
                        end
                        local target_me=target_role14613=='LOCAL_CONFIRMED'
                            or (target_role14613=='UNKNOWN' and _target_is_local(e,ctx.unit))
                        if target_me then target_role14613='LOCAL_CONFIRMED' end
                        local sniper_phase14613='UNKNOWN'
                        if SNIPERS[name] and team_module and team_module.sniper_phase14613 then
                            -- `shoot` is the native BT leaf; only the phase stored
                            -- in the real scratchpad establishes AIMING/FIRING.
                            sniper_phase14613=team_module.sniper_phase14613(action,action_known,scratchpad)
                        end
                        local sniper_los = SNIPERS[name] and _sniper_has_strict_los(ctx.unit, e) or false
                        local sniper_beam_loss = SNIPERS[name] and _sniper_latch_update(e, target_me, action, sniper_los, t) or false
                        local hint_event = hint and tostring(hint.event or "") or ""
                        local event_committed = hint and _event_committed(name, hint_event) or false
                        local raw_committed = _action_committed(name, tags, action) or event_committed or sniper_beam_loss or false
                        -- HOTFIX136: Poxburster fuse starts inside BtPoxwalkerBomberApproachAction,
                        -- NOT inside the later "explode" BT leaf. Read the existing
                        -- replicated death.fuse_timer; do not write it or invent an explosion.
                        local burster_fuse136 = nil
                        if BURSTERS[name] then
                            local bb = BLACKBOARDS and BLACKBOARDS[e]
                            local death = bb and bb.death
                            local fuse = death and tonumber(death.fuse_timer)
                            if fuse and type(native_t)=='number' and native_t==native_t
                                and native_t>=0 and native_t<math.huge
                                and fuse > native_t - 0.10 and fuse < native_t + 2.10 then
                                burster_fuse136 = fuse
                                raw_committed = true
                            end
                        end
                        local runtime_committed = raw_committed
                        local hard_started = false
                        local hound_prelaunch = false
                        local hound_leap_r11 = false
                        if HOUNDS[name] and action == "leap" then
                            local started, known = _hound_started_leap(e)
                            if known then
                                hard_started = started
                                -- Do not throw away the whole `leap` leaf before launch. V4.3.29
                                -- waited for pounce.started_leap and could miss the only useful
                                -- dodge window on a remote client. Keep it as a PREEMPTIVE hard
                                -- threat while preserving the exact-launch bit for telemetry.
                                runtime_committed = raw_committed and started
                                hound_prelaunch = raw_committed and not started
                            end
                        end
                        local family = _danger_family(name, tags, action, hint_event, event_committed)
                        local closing = _closing_speed(e, distance, t)
                        if HOUNDS[name] and mod._sd_hound_recovering(action, action_known, closing) then
                            -- A live known recovery state overrides stale animation/event hints.
                            -- This is the post-miss/stagger release that lets melee attacks pass.
                            mod._event_hint[e] = nil
                            mod._sd_bump("hound_recovery_suppressed")
                            event_committed = false
                            raw_committed = _action_committed(name, tags, action)
                            runtime_committed = raw_committed
                            hound_prelaunch = false
                        end
                        local preemptive = hound_prelaunch
                        local preempt_tti, preempt_source

                        -- Ordinary horde attacks can have no useful replicated running_action on
                        -- a client. V4.3.29 therefore produced melee_windows=0 for an entire
                        -- mission even though manual blocks were being performed. Use a narrow,
                        -- target+distance+closing fallback only for non-elite horde.
                        if not raw_committed and family == "other" then
                            local melee_preempt, melee_tti, melee_source = _ordinary_horde_melee_preempt(
                                e, name, tags, action, target_me, distance, closing, t
                            )
                            if melee_preempt then
                                family = "melee"
                                preemptive, preempt_tti, preempt_source = true, melee_tti, melee_source
                            end
                        end

                        if not raw_committed and (family == "hound" or family == "mutant"
                            or family == "trapper" or family == "burster") then
                            local hard_preempt, hard_tti, hard_source = _hard_preemptive_candidate(
                                family, action, target_me, distance, closing, e, ppos
                            )
                            if hard_preempt then
                                preemptive, preempt_tti, preempt_source = true, hard_tti, hard_source
                            end
                        end
                        local danger_active = runtime_committed or preemptive
                        local candidate_tti, timing_source, candidate_tti_domain
                        if runtime_committed or (preemptive and raw_committed) then
                            candidate_tti, timing_source = _tti(name, action, distance, closing, hard_started, scratchpad, t, e, native_t)
                        elseif preemptive then
                            candidate_tti, timing_source = preempt_tti, preempt_source
                        end
                        if anim_r11 and danger_active and timing_source ~= 'scratchpad-sweep'
                            and timing_source ~= 'scratchpad-attack' then
                            local left = (tonumber(anim_r11.damage_t) or t) - t
                            if left < -0.12 then
                                danger_active, runtime_committed, preemptive = false, false, false
                                candidate_tti = nil
                            else
                                candidate_tti, timing_source = math.max(0.01, left), 'anim-event-r11'
                                if not anim_r11.counted then anim_r11.counted = true; mod._sd_bump('anim_attack_threats_r11') end
                            end
                        end
                        if burster_fuse136 then
                            -- The 1.13.4 native blackboard stores an ABSOLUTE gameplay
                            -- timestamp. It is more reliable than distance/closing heuristics.
                            danger_active, runtime_committed = true, true
                            candidate_tti = math.max(0.02, burster_fuse136 - native_t)
                            timing_source = "native-burster-fuse136"
                        end
                        if family=="trapper" and hint and hint.net
                            and t>=hint.at_t and not (action_known and action and action~="shoot_net")
                            and not (scratchpad and scratchpad.internal_state) and mod._sd_trapper102 then
                            local net=hint.net
                            local hit,eta
                            if hint.net_id then hit,eta=net_flight17(hint,e,ctx,ppos) end
                            local aimed=hint.net_target==ctx.unit or (not hint.net_target and target_me)
                            local remaining=hint.at_t+(hint.net_id and 0 or net.aim_duration)-t+math.max(0,distance-1.1)/net.net_speed
                            danger_active=hit==true or (hit==nil and aimed and remaining>0 and distance<=net.max_net_distance+1.1)
                            runtime_committed=danger_active and hint.net_id~=nil
                            preemptive=danger_active and not runtime_committed
                            if danger_active then
                                action="shoot_net"
                                candidate_tti,candidate_tti_domain=eta or remaining,"main"
                                timing_source=hit and "replicated-net-sweep" or "heuristic-net-aim-event"
                                if aimed then target_me=true end
                            end
                        end
                        if sniper_beam_loss and sniper_los then
                            danger_active = true
                            runtime_committed = true
                            candidate_tti = math.min(tonumber(candidate_tti) or SNIPER_BEAM_LOSS_TTI, SNIPER_BEAM_LOSS_TTI)
                            timing_source = "sniper-lock-latch"
                            mod._sd_bump("sniper_beam_loss_candidates")
                        end
                        if danger_active and candidate_tti == nil then
                            danger_active, runtime_committed, preemptive = false, false, false
                        end
                        local timing_confidence = _timing_confidence(timing_source)
                        local intersects = target_me or (sniper_beam_loss and sniper_los)
                        local spatial_confidence = target_me and "targeted" or (sniper_beam_loss and sniper_los and "sniper-lock-latch" or "none")
                        if family == "shield_blast97" then
                            -- BtVoidShieldExplosionAction: 5m radial damage at
                            -- attack_damage_t. Ignore stale owner target ids.
                            local z_ok=math.abs(epos.z-ppos.z)<=3.0
                            intersects=z_ok and distance<=5.9 and danger_active
                            spatial_confidence=intersects and "native-shield-radius-5" or "none"
                        end
                        if family == "sniper" then
                            -- Target ids can stay stale behind cover. A Sniper only owns dodge
                            -- while the physical player->sniper ray is still clear.
                            intersects = sniper_los and (target_me or sniper_beam_loss) or false
                            spatial_confidence = intersects and (sniper_beam_loss and "sniper-lock-latch" or "sniper-los") or "none"
                        elseif family == "melee" and danger_active then
                            local reach = _melee_reach(name, tags)
                            local z_ok = math.abs(epos.z - ppos.z) <= CFG.VERTICAL_TOL
                            if target_me then
                                -- `target_me` is NOT itself a hit guarantee. Require the attacker to
                                -- be able to enter the runtime reach envelope by the predicted sweep.
                                local horizon = math.min(candidate_tti or 0.40, 0.75)
                                local predicted_reach = reach + math.max(0, closing) * horizon + 0.35
                                intersects = z_ok and distance <= predicted_reach
                                if intersects and preemptive and preempt_source and tostring(preempt_source):find("proximity-horde", 1, true) then
                                    spatial_confidence = "targeted-proximity"
                                else
                                    spatial_confidence = intersects and "targeted-range" or "none"
                                end
                            else
                                intersects = _path_corridor_intersects_player(e, ppos, reach, _melee_sweep_radius(tags))
                                spatial_confidence = intersects and "heuristic-corridor" or "none"
                            end
                        elseif family == "hound" and danger_active and not target_me then
                            -- 360-degree disabler safety: trajectory first, then a small radial
                            -- emergency fallback for replication frames with missing velocity/yaw.
                            local corridor = _path_corridor_intersects_player(e, ppos, math.max(7, math.min(20, distance + 5)), 2.35)
                            local radial = distance <= CFG.HOUND_360_RADIAL
                            intersects = corridor or radial
                            spatial_confidence = corridor and "heuristic-trajectory-360" or (radial and "emergency-radial-360" or "none")
                        elseif family == "mutant" and danger_active and not target_me then
                            local corridor = _path_corridor_intersects_player(e, ppos, math.max(8, math.min(24, distance + 6)), 2.55)
                            local radial = distance <= CFG.MUTANT_360_RADIAL
                            intersects = corridor or radial
                            spatial_confidence = corridor and "heuristic-trajectory-360" or (radial and "emergency-radial-360" or "none")
                        elseif family=="trapper" and danger_active and timing_source=="replicated-net-sweep" then
                            intersects,spatial_confidence=true,"native-net-sweep-envelope"
                        elseif family == "trapper" and danger_active and not target_me then
                            -- Only a measured in-flight net can establish that a shot
                            -- aimed elsewhere crosses our lane. Nearness alone cannot.
                            intersects=false
                            spatial_confidence="none"
                        elseif family == "burster" and danger_active then
                            intersects = distance <= CFG.BURSTER_DANGER
                            spatial_confidence = intersects and "radial" or "none"
                        end
                        if family == "hound" or family == "mutant" then
                            local active47,tti47,why47,episode47,domain47 = mod._v47_window:sample(e,ctx.unit,family,action,action_known,
                                scratchpad,hint,epos,ppos,t)
                            -- 4.7.10.49: The strict native classifier remains the authority
                            -- on recovery/stagger/miss/non-attack. Older early-warning evidence
                            -- used to be overwritten unconditionally by active47=false.
                            -- Recover ONLY when the classifier has no current attack evidence
                            -- AND the enemy's OWN replicated velocity proves interception.
                            -- Player movement alone must never make an idle hound charge.
                            local motion=mod._v47_window.motion and mod._v47_window.motion[e]
                            local early_valid=false
                            local early_tti=nil
                            if not active47 and why47=="no-current-attack-evidence"
                                and preemptive and candidate_tti and motion
                                and type(motion.vx)=="number" and type(motion.vy)=="number"
                                and (t-(motion.t or -100))<=0.24 then
                                local dx,dy=ppos.x-epos.x,ppos.y-epos.y
                                local flat=math.sqrt(dx*dx+dy*dy)
                                local vx,vy=motion.vx,motion.vy
                                local speed=math.sqrt(vx*vx+vy*vy)
                                local closing=flat>0.001 and (vx*dx+vy*dy)/flat or 0
                                local ahead=speed>0.001 and (vx*dx+vy*dy)/speed or -1
                                local lateral=math.sqrt(math.max(0,flat*flat-ahead*ahead))
                                local min_speed=family=="hound" and 3.5 or 4.5
                                local intercept_radius=family=="hound" and 1.85 or 2.10
                                local min_distance=family=="hound" and 1.35 or 1.70
                                local impact=(flat-min_distance)/math.max(0.01,closing)
                                if speed<=45 and speed>=min_speed and closing>=min_speed*0.65
                                    and ahead>0 and lateral<=intercept_radius
                                    and math.abs(ppos.z-epos.z)<=3.2 and flat<=12
                                    and impact>=0.06 and impact<=1.20 then
                                    early_valid=true
                                    early_tti=math.max(0.06,math.min(candidate_tti,impact))
                                end
                            end
                            if active47 then
                                danger_active,intersects,runtime_committed=true,true,true
                                preemptive=why47=="native-windup" or why47=="bounded-launch-preparation"
                                runtime_committed=not preemptive
                                candidate_tti,timing_source=tti47,why47
                                candidate_tti_domain=domain47
                                timing_confidence=why47=="kinematic-disabler" and "predicted" or "heuristic"
                                spatial_confidence="live-disabler-window"
                            elseif early_valid then
                                danger_active,intersects,runtime_committed=true,true,false
                                preemptive=true
                                candidate_tti,timing_source=early_tti,"verified-early-enemy-motion"
                                candidate_tti_domain=motion.domain or 'unknown'
                                timing_confidence="predicted"
                                spatial_confidence="enemy-motion-intercept"
                            else
                                danger_active,intersects,runtime_committed=false,false,false
                                preemptive=false
                                candidate_tti,timing_source=nil,why47
                                timing_confidence="none"
                                spatial_confidence="none"
                            end
                        end
                        -- R11 8: online hound leap start from the replicated
                        -- animation event. BtChaosHoundLeapAction: start state
                        -- (0.667 s / short 0.8 s) moving at 12 m/s, then 21 m/s
                        -- flight, player collision radius 0.8 m.
                        if family == "hound" and hint and hint.hound_leap_r11 and target_me then
                            local age=t-(tonumber(hint.leap_start_t) or t)
                            local start=tonumber(hint.leap_start_duration) or 0.6667
                            if age>=0 and age<=start+1.2 then
                                local left=math.max(0,start-age)
                                local flight=math.max(0,distance-0.8-12*left)/21
                                danger_active,intersects,runtime_committed=true,true,true
                                preemptive=false
                                candidate_tti,timing_source=math.max(0.01,left+flight),'anim-event-r11-hound-leap'
                                candidate_tti_domain='main'
                                timing_confidence="predicted"
                                spatial_confidence="anim-event-leap"
                                hound_leap_r11=true
                            end
                        end
                        if family=="melee" and mod._melee49_enabled() and mod._melee49_controlled(e,action) then
                            danger_active=false;intersects=false;runtime_committed=false;preemptive=false
                            candidate_tti=nil
                            mod._sd_bump("melee49_confirmed_stagger_clear")
                        end
                        if name == "chaos_beast_of_nurgle" and mod.beast_policy then
                            local f,remaining,source=mod.beast_policy:threat(e,ctx.unit,action,action_known,
                                action_data,scratchpad,t,distance,closing,target_me,native_t)
                            if f then
                                family,danger_active,intersects=f,true,true
                                runtime_committed,preemptive=true,false
                                candidate_tti,timing_source=remaining,source
                                timing_confidence=source=="beast-native-consume-clock" and "exact" or "predicted"
                                spatial_confidence="beast-native-local-attack"
                            elseif action=="consume" or action=="vomit" then
                                -- Swallow/vomit is not an ordinary blockable melee swing.
                                danger_active,intersects,runtime_committed=false,false,false
                                candidate_tti=nil
                            end
                        end
                        -- HOTFIX82: non-targeted radial damage is an active telegraph,
                        -- not a melee swing and never proof that the player was targeted.
                        local nova_wave
                        if name=="chaos_daemonhost_torment" and mod.daemonhost_policy then
                            local nova,remaining,source,wave=mod.daemonhost_policy.nova_threat(
                                e,action,scratchpad,t,distance,epos.z-ppos.z)
                            if nova then
                                family,danger_active,intersects=nova,true,true
                                runtime_committed,preemptive=true,false
                                candidate_tti,timing_source=remaining,source
                                timing_confidence="exact"
                                spatial_confidence="native-nova-radius"
                                nova_wave=wave
                            elseif action=="warp_nova" then
                                -- Emission already occurred, or the phase is not replicated.
                                -- No fabricated TTI and no repeated dodge pulse.
                                danger_active,intersects,runtime_committed=false,false,false
                                candidate_tti=nil
                            end
                        end
                        -- A stale native target ID can survive after the enemy
                        -- moves behind solid cover. Suppress only DIRECT attacks
                        -- after stable double-ray proof. Fail open on unavailable
                        -- geometry or probe budget; never require on-screen FOV.
                        -- Only direct fire and ordinary melee use this gate.
                        -- Plasma penetration, flamer area damage and boss specials
                        -- cannot be disproved by two static rays.
                        local cover72_direct = not (FLAMERS[name] or PLASMA[name]
                            or (tags and (tags.monster or tags.captain or tags.cultist_captain or tags.witch)))
                        if danger_active and intersects and cover72_direct and _sd_cover72_test
                            and _sd_cover72_test(ctx.unit,e,family,distance,t,epos,ppos) == true then
                            intersects = false
                            spatial_confidence = "confirmed-static-cover"
                        end
                        -- Native negative evidence supersedes the stale shoot_net
                        -- action/event for this scan. Unknown husk state retains
                        -- existing defense; the next aiming episode re-arms it.
                        if family=='trapper' and action_known and action=='shoot_net'
                            and mod._sd_trapper102 and mod._sd_trapper102.recovering
                            and mod._sd_trapper102.recovering(scratchpad) then
                            danger_active,runtime_committed,preemptive,intersects=false,false,false,false
                            candidate_tti=nil;timing_source='native-net-finished'
                            mod._sd_bump('trapper_native_finished146')
                        end
                        -- Untrusted native scratchpad/trajectory data may contain NaN/Inf.
                        -- Keep the event visible to telemetry but do not pass a poisoned
                        -- countdown to dodge/push/arbiter decisions.
                        if candidate_tti~=nil and
                            (type(candidate_tti)~='number' or candidate_tti~=candidate_tti
                                or candidate_tti<0 or candidate_tti==math.huge
                                or candidate_tti==-math.huge) then
                            candidate_tti=nil
                            timing_confidence='unknown'
                            timing_source='invalid-native-time'
                        end
                        if family=="trapper" and action=="shoot_net" and type(scratchpad)=="table" then
                            local stage=scratchpad.internal_state
                            if stage=="aiming" then runtime_committed=false;preemptive=true end
                            if stage=="dragging" or stage=="shot_finished" or (stage=="aiming" and not target_me) then
                                intersects=false
                            elseif stage=="shooting" and mod._sd_trapper102 and mod._sd_trapper102.flight then
                                local z_head
                                if Unit and Unit.has_node and Unit.has_node(ctx.unit,"j_head") then
                                    z_head=Unit.world_position(ctx.unit,Unit.node(ctx.unit,"j_head")).z
                                end
                                local hit,eta=mod._sd_trapper102.flight(scratchpad,action_data,ppos,z_head)
                                if hit~=nil then
                                    intersects=hit and spatial_confidence~="confirmed-static-cover"
                                    danger_active,runtime_committed,preemptive=intersects,intersects,false
                                    candidate_tti=eta
                                    spatial_confidence=intersects and "native-net-sweep-envelope" or "none"
                                    timing_source="native-net-flight"
                                elseif not target_me then intersects=false end
                            end
                        end
                        -- R10: a natively dormant minion (passive/alerted) is not a
                        -- threat. No dodge, block or push episode until it is
                        -- aggroed; offense still sees the unit as a target.
                        local dormant_r10 = mod._sd_native_dormant_r10(e)
                        if dormant_r10 and danger_active then
                            danger_active,runtime_committed,preemptive,intersects=false,false,false,false
                            candidate_tti=nil;timing_source='native-dormant-r10'
                            mod._sd_bump('dormant_defense_suppressed_r10')
                        end
                        local relevant = danger_active and intersects
                        local rec = mod._threat_cache[e] or {}
                        local was_preemptive = rec.preemptive == true and rec.committed == true
                        if relevant and (not rec.committed or rec.action ~= action) then
                            rec._v47_attack_episode = (rec._v47_attack_episode or 0) + 1
                        end
                        rec.unit, rec.name, rec.tags, rec.breed = e, name, tags, breed
                        rec.action, rec.action_data, rec.action_known = action, action_data, action_known
                        rec.scratchpad = scratchpad
                        rec.nova_wave82 = family=="torment_nova" and nova_wave or nil
                        rec.distance, rec.closing_speed = distance, closing
                        -- Unit positions have already been read for THIS scan.
                        -- World 360 direction is independent of SmartAiming FOV.
                        -- Unknown camera orientation means unknown azimuth, not
                        -- permission for any rear/side camera correction.
                        rec.view_dot14614=nil
                        if player_look14614 and distance>0.0001 then
                            local delta=epos-ppos
                            local ok,dot=pcall(Vector3.dot,player_look14614,delta)
                            if ok and type(dot)=='number' and dot==dot then
                                rec.view_dot14614=math.max(-1,math.min(1,dot/distance))
                            end
                        end
                        rec.target_me, rec.intersects, rec.committed = target_me, intersects, relevant
                        rec.family = family
                        rec.dormant_r10 = dormant_r10
                        rec.native_target_role14613=target_role14613
                        rec.ally_victim22,rec.ally_victim_id22,rec.ally_phase22,rec.ally_impact22=nil,nil,nil,nil
                        rec.ally_melee_leaf22=nil
                        rec.ally_priority22=nil
                        local victim_status22=ally_id22 and team_roster and team_roster.statuses22[ally_id22]
                        local pc22=type(scratchpad)=='table' and scratchpad.perception_component
                        if victim_status22 and ally_victim22 and action_known and type(pc22)=='table'
                            and pc22.target_unit==ally_victim22 then
                            rec.ally_victim22,rec.ally_victim_id22=ally_victim22,ally_id22
                            rec.ally_melee_leaf22=family=='melee' and mod._sd_native_melee_leaf23 and mod._sd_native_melee_leaf23(action) or false
                            rec.ally_priority22=victim_status22=='STANDING' and 1 or 2
                            -- Only cheap source identity preparation in the native
                            -- mandatory scan. Extra phase comparison is below.
                            local list=summary.ally_protection22
                            if #list<12 then list[#list+1]=rec
                            elseif rec.ally_priority22==2 then
                                for j=1,#list do
                                    if list[j].ally_priority22==1 then list[j]=rec;break end
                                end
                            end
                        end
                        rec.native_sniper_phase14613=sniper_phase14613
                        rec.native_ranged_los14613=sniper_los==true or
                            (type(scratchpad)=='table' and
                             type(scratchpad.perception_component)=='table' and
                             scratchpad.perception_component.has_line_of_sight==true) or false
                        rec.native_ranged_action14613=action_known==true and
                            (type(action)=='string' and
                            (action:find('shoot',1,true)~=nil or action:find('fire',1,true)~=nil
                             or action:find('grenade',1,true)~=nil or action:find('throw',1,true)~=nil)) or false
                        -- An aiming sniper may not be `committed` toward the
                        -- local player yet. Keep OFFENSIVE evidence separate.
                        if candidate_ranged and (target_role14613=='LOCAL_CONFIRMED'
                            or target_role14613=='ALLY_CONFIRMED') then
                            local attacking=(sniper_phase14613=='AIMING_CONFIRMED'
                                or sniper_phase14613=='FIRING_CONFIRMED'
                                or (not SNIPERS[name] and rec.native_ranged_action14613))
                            -- A replicated target ID without current native
                            -- LOS is NOT proof of shots hitting the team.
                            if attacking and rec.native_ranged_los14613 then
                                local pressure=summary.ranged_pressure14613
                                pressure.total_confirmed=pressure.total_confirmed+1
                                if target_role14613=='LOCAL_CONFIRMED' then
                                    pressure.local_attack_leaves=pressure.local_attack_leaves+1
                                    if sniper_phase14613=='AIMING_CONFIRMED' then
                                        pressure.local_sniper_aiming=pressure.local_sniper_aiming+1
                                    end
                                else
                                    pressure.ally_attack_leaves=pressure.ally_attack_leaves+1
                                    if sniper_phase14613=='AIMING_CONFIRMED' then
                                        pressure.ally_sniper_aiming=pressure.ally_sniper_aiming+1
                                    end
                                end
                            end
                        end
                        rec.hard_disabler = family == "hound" or family == "trapper" or family == "mutant" or family == "beast_consume"
                        rec.hound_leap_r11 = hound_leap_r11 or nil
                        rec.dodge_only = family == "beast_consume" or family == "beast_vomit"
                            or family == "torment_nova" or family == "shield_blast97"
                        rec.runtime_committed = relevant and runtime_committed or false
                        rec.preemptive = relevant and preemptive or false
                        rec.emergency_360 = rec.hard_disabler and relevant and (not target_me) and spatial_confidence ~= "none" or false
                        rec.ranged = family == "ranged" or family == "sniper" or family == "bomber" or family == "trapper"
                        rec.is_horde = tags and not (tags.special or tags.elite or tags.monster or tags.captain or tags.cultist_captain or tags.witch) or false
                        if candidate_ranged and not BOMBERS[name] and not mod._melee49_controlled(e,action)
                            and (not summary.shooter17 or distance<summary.shooter17.distance) then summary.shooter17=rec end
                        rec.tti, rec.timing_source = relevant and candidate_tti or nil, relevant and timing_source or nil
                        local native_duration=timing_source=='scratchpad-sweep'
                            or timing_source=='scratchpad-attack' or timing_source=='scratchpad-shield-blast'
                            or timing_source=='scratchpad-sniper-shoot' or timing_source=='native-trapper-shoot-time'
                            or timing_source=='native-net-flight'
                            or timing_source=='beast-native-consume-clock' or timing_source=='native-burster-fuse136'
                            or timing_source=='native-torment-nova-telegraph' or timing_source=='captain-blast-remote-edge99'
                            or timing_source=='native-windup'
                        local main_duration=type(timing_source)=='string' and
                            (timing_source=='heuristic' or timing_source:sub(1,10)=='heuristic-'
                            or timing_source:sub(1,10)=='precommit-' or timing_source=='proximity-horde-pulse'
                            or timing_source=='anim-event-r11'
                            or timing_source=='kinematic-hound' or timing_source=='kinematic-mutant'
                            or timing_source=='kinematic-burster' or timing_source=='sniper-lock-latch'
                            or timing_source=='beast-observed-consume' or timing_source=='beast-native-dash'
                            or timing_source=='beast-visible-vomit-corridor')
                        rec.tti_domain=candidate_tti_domain or (native_duration and 'gameplay')
                            or (main_duration and 'main') or 'unknown'
                        rec.tti_seen_t=rec.tti_domain=='gameplay' and native_t or nil
                        if rec.tti_domain=='main' then rec.tti_seen_t=t end
                        if family == "burster" and relevant and not rec._burster136_logged
                            and (burster_fuse136 or preemptive) then
                            rec._burster136_logged = true
                            mod:info("SMARTDEFENSE BURSTER136 detected distance=%.2fm tti=%.3fs source=%s target_me=%s closing=%.2f",
                                distance, tonumber(candidate_tti) or -1, tostring(timing_source), tostring(target_me), closing)
                        elseif family == "burster" and not relevant then
                            rec._burster136_logged = nil
                        end
                        rec.timing_confidence = relevant and timing_confidence or nil
                        rec.spatial_confidence = relevant and spatial_confidence or nil
                        if rec.hard_disabler then
                            if relevant then
                                if rec.preemptive and not was_preemptive then mod._sd_bump("hard_preempt_candidates") end
                                mod._sd_latch_disabler(rec, t, rec.preemptive and "candidate-preempt" or "candidate-committed", rec.preemptive and 4 or 5)
                            elseif target_me or distance <= 14 then
                                mod._sd_latch_disabler(rec, t, "seen-not-active", 2)
                            end
                        end
                        -- Manual-input vetoes are deliberately stricter than automatic defense.
                        -- We only call a generic melee timeline `proven` when the AI is targeting
                        -- the local player, the live scratchpad exposes exact sweep/attack timing,
                        -- and the current reach envelope intersects. Off-target corridor prediction
                        -- may still trigger defensive automation but never steals a manual push.
                        rec.safety_veto_proven = relevant and family == "melee" and target_me
                            and timing_confidence == "exact" and spatial_confidence == "targeted-range" or false
                        rec.last_seen_t = t
                        rec.last_seen_domain = 'main'
                        rec.clock_generation = mod.smart_time and mod.smart_time:generation() or nil
                        rec.local_player14609=ctx.unit
                        rec.scan_order14609=i
                        if policy and policy.phase and rec.hard_disabler then
                            rec.phase14609,rec.opens_in14609=policy.phase(rec,native_t)
                            rec.opens_domain14609='gameplay';rec.opens_seen_t14609=native_t
                            if rec.phase14609=='PREPARING' and rec.target_me and distance<=14 then
                                summary.preparing14609=true
                            end
                            local left=policy.preparation(rec,t)
                            if left and (not summary.windup or left<summary.windup.opens_in14609) then summary.windup=rec end
                        end
                        rec.score = relevant and _record_score(rec) or 0
                        mod._threat_cache[e] = rec
                        seen[e] = true

                        if relevant then
                            ranked[#ranked + 1] = rec
                            summary.any_committed = true
                            if not summary.immediate or (rec.tti or 99) < (summary.immediate.tti or 99) then summary.immediate = rec end
                            if family == "melee" then
                                summary.melee_count = summary.melee_count + 1
                                if not summary.melee or (rec.tti or 99) < (summary.melee.tti or 99) then summary.melee = rec end
                            end
                            if family == "ranged" or family == "sniper" then
                                summary.ranged_count = summary.ranged_count + 1
                                if not summary.ranged or (rec.tti or 99) < (summary.ranged.tti or 99) then summary.ranged = rec end
                            end
                            if rec.hard_disabler and (not summary.hard or (rec.tti or 99) < (summary.hard.tti or 99)) then summary.hard = rec end
                            if family == "hound" then
                                if not summary.hound or (rec.tti or 99) < (summary.hound.tti or 99) then summary.hound = rec end
                                if target_me and (not summary.hound_primary or (rec.tti or 99) < (summary.hound_primary.tti or 99)) then summary.hound_primary = rec end
                            end
                            if family=="burster" and (not summary.burster or rec.tti<summary.burster.tti) then summary.burster=rec end
                            if family == "burster" or family == "mutant" or family=="trapper" or family == "sniper" or rec.dodge_only then
                                if not summary.direct_dodge or (rec.tti or 99) < (summary.direct_dodge.tti or 99) then summary.direct_dodge = rec end
                            end
                        end
                    end
                end
            end
        end

        -- A projectile already in flight is judged by its own measured trajectory,
        -- not by whether its shooter remains in line of sight.
        if mod._smart_feature_enabled('SmartDefense') and mod._sd_projectile73 then
            local hostile={}
            for i=1,math.min(#enemies,180) do hostile[enemies[i]]=true end
            local projectile=mod._sd_projectile73:candidate(t,ppos,
                function(owner) return hostile[owner]==true end,mod._sd_projectile73_trace)
            if projectile then
                ranked[#ranked+1]=projectile
                summary.any_committed=true
                if not summary.immediate or projectile.tti<(summary.immediate.tti or 99) then
                    summary.immediate=projectile
                end
                if not summary.ranged or projectile.tti<(summary.ranged.tti or 99) then
                    summary.ranged=projectile
                end
                summary.ranged_count=summary.ranged_count+1
                if not summary.direct_dodge or projectile.tti<(summary.direct_dodge.tti or 99) then
                    summary.direct_dodge=projectile
                end
                mod._sd_bump('projectile73_interception')
            end
        end

        for unit, rec in pairs(mod._threat_cache) do
            if not seen[unit] and ((rec.last_seen_t or -100) < t - 1.0 or not HEALTH_ALIVE[unit]) then
                mod._threat_cache[unit] = nil
            end
        end

        table.sort(ranked, function(a, b)
            if a.score == b.score then return (a.tti or 99) < (b.tti or 99) end
            return a.score > b.score
        end)
        if policy and policy.index then policy.index(ranked,t) end
        -- Complete the extra ally phase shortlist under the same Core
        -- optional owner (1ms sub-cap within the shared 3ms). Mandatory
        -- local threat/projectile/defense data above never depend on it.
        local pending22=summary.ally_protection22
        summary.ally_protection22={}
        local budget22=mod.smart_runtime_services and mod.smart_runtime_services.budget
        if #pending22>0 and team_module and budget22 then
            local stop,token=budget22:begin_optional('Core.AllyProtection22',.0005,'core')
            if token then
                local ok,qualified=pcall(function()
                    local out={}
                    for j=1,#pending22 do
                        if stop() then return nil end
                        local rec=pending22[j]
                        local phase,impact=team_module:ally_attack22(rec.ally_victim22,rec.family,rec.action,
                            rec.action_known,rec.scratchpad,native_t,rec.ally_melee_leaf22)
                        if phase then out[#out+1]={rec=rec,phase=phase,impact=impact} end
                    end
                    if not stop() then return out end
                end)
                local accepted,expired=budget22:finish_optional(token)
                if ok and qualified and accepted==true and not expired then
                    for j=1,#qualified do
                        local value=qualified[j]
                        value.rec.ally_phase22,value.rec.ally_impact22=value.phase,value.impact
                        summary.ally_protection22[#summary.ally_protection22+1]=value.rec
                    end
                end
            end
        end
        -- The *same* native Core threat records feed melee 360 awareness;
        -- no second scan/input arbiter, and 4m is a DETECTION limit only.
        local melee360=policy and policy.melee36014614 and policy.melee36014614(ranked,t,4.0)
        summary.melee36014614=melee360
        mod._smart_melee_360_threat14614=melee360
        summary.top = ranked[1]
        mod._threat_ranked = ranked
        mod._summary = summary
        mod._last_scan_t = t
        mod._force_scan = false
        return ctx
    end

    -- -------------------------------------------------------------------------
    -- Weapon/defense capability probes
    -- -------------------------------------------------------------------------
end
