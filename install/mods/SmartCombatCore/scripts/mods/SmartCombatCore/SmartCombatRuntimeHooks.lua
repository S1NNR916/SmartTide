-- Smart Family v4.7.10.47; original part 21, subpart 3 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    mod.update = function(dt)
        if not mod._startup_provider39() or not mod._active then return end
        if mod.smart_time then mod.smart_time:poll() end
        local t = _now()
        if mod._smart_time_main_available_next21==false then return end
        if not mod._smart_feature_enabled("SmartDefense") then mod._smart_feature_disabled("SmartDefense") end
        if not mod._smart_feature_enabled("SmartMelee") then mod._smart_feature_disabled("SmartMelee") end
        local ctx = _scan(t, false)
        mod._v47_release_stale_ownership(t)
        mod._v47_f_observe(mod._smart_feature_enabled("SmartDefense") and ctx or nil,t)
        if ctx then
            mod._sg_block_timing_tick(t, ctx)
            mod._sg_flight_tick(t, ctx)
            mod._sd_status_tick(t, ctx)
            mod._sg_flush_profiles(false)
            local ok, err = true, nil
            if mod._smart_feature_enabled("SmartDefense") then
                ok, err = pcall(_arbiter, t, ctx)
            elseif mod._smart_feature_enabled("SmartMelee") then
                local ws = _weapon_state(ctx)
                if ws then
                    local ok_shot, err_shot = pcall(mod._sd_request_shotgun_special, ctx, ws, t)
                    if not ok_shot then ok, err = false, err_shot end
                end
            end
            if not ok then
                local msg = tostring(err)
                -- Arbiter failures disable every automatic response, so never hide them behind
                -- the optional debug checkbox. De-duplicate identical spam while keeping the
                -- next console log actionable.
                if msg ~= mod._last_arbiter_error or t - (mod._last_arbiter_error_t or -100) >= 5 then
                    mod:error("arbiter error: %s", msg)
                    mod._last_arbiter_error = msg
                    mod._last_arbiter_error_t = t
                end
            end
            local ok_med, err_med = pcall(mod._auto_med_update, t, ctx)
            if not ok_med and (t - (mod._med_last_error_t or -100) >= 5 or tostring(err_med) ~= mod._med_last_error) then
                mod:error("AutoUseHPStimm error: %s", tostring(err_med))
                mod._med_last_error = tostring(err_med)
                mod._med_last_error_t = t
                mod._med_tx = nil
            end
            if mod._v44_update then
                local ok_v, err_v = pcall(mod._v44_update, t)
                if not ok_v and (t - (mod._v44_last_error_t or -100) >= 5 or tostring(err_v) ~= mod._v44_last_error) then
                    mod:error("SmartCombatCore shared runtime error: %s", tostring(err_v))
                    mod._v44_last_error = tostring(err_v)
                    mod._v44_last_error_t = t
                end
            end
        else
            mod._auto_block_required = false
            mod._pending_push = nil
            if mod._sa_context_lost then mod._sa_context_lost() end
        end
    end

    -- One native locomotion observer, no writes to projectile state or gameplay.
    do
        local ok,why=pcall(function()
            mod:hook_safe('ProjectileUnitLocomotionExtension','fixed_update',function(self,unit)
                if not mod._active or not mod._smart_feature_enabled('SmartDefense')
                    or not mod._sd_projectile73 then return end
                local ok_sample=pcall(function()
                    local pos=self._position and self._position:unbox()
                    local vel=self._velocity and self._velocity:unbox()
                    local template=self._projectile_template
                    local name=template and (template.name or template.projectile_template_name)
                    mod._sd_projectile73:sample(unit,self._owner_unit,pos,vel,self._radius,
                        name,_now(),self._marked_for_deletion~=true)
                end)
                if not ok_sample then mod._sd_bump('projectile73_unavailable') end
            end)
        end)
        if not ok then mod:warning('SMARTPROJECTILE73 native observer unavailable: %s',tostring(why)) end
    end

    do
        local ok,why=pcall(function()
            mod:hook_safe('BtShootNetAction','_update_shooting',function(self,unit,breed,dt,t,scratchpad,action_data)
                if not mod._active or not mod._smart_feature_enabled('SmartDefense')
                    or not mod._sd_projectile73 or not scratchpad or not action_data then return end
                pcall(function()
                    local shoot=scratchpad.shoot_data
                    if not shoot or scratchpad.internal_state~='shooting' then return end
                    local position=shoot.sweep_position and shoot.sweep_position:unbox()
                    local direction=shoot.direction and shoot.direction:unbox()
                    local speed=tonumber(action_data.net_speed)
                    if position and direction and speed and speed>0 then
                        mod._sd_projectile73:sample(unit,unit,position,direction*speed,
                            tonumber(action_data.net_sweep_radius) or 0.3,
                            'net_projectile',_now(),true)
                    end
                end)
            end)
        end)
        if not ok then mod:warning('SMARTPROJECTILE73 net observer unavailable: %s',tostring(why)) end
        -- Clients receive decoded target/audio and projectile FX even without
        -- the host's action leaf. Only observe events, never send RPCs.
        local loaded,actions=pcall(require,"scripts/settings/breed/breed_actions")
        local net=loaded and actions.renegade_netgunner and actions.renegade_netgunner.shoot_net
        if net then
            local function note(u,target,id,handler,index)
                if not mod._active or not u or not HEALTH_ALIVE[u] then return end
                mod.threat_notify_event(u,id and "flight17" or "windup17")
                local h=mod._event_hint[u]
                h.net,h.net_target,h.net_id,h.handler,h.index=net,target,id,handler,index
                h.until_t=h.at_t+(id and 0 or net.aim_duration)+net.max_net_distance/net.net_speed
            end
            mod:hook_safe("MinionFxExtension","_trigger_inventory_wwise_event",function(fx,event,slot,_,target)
                if slot~=net.inventory_slot or not fx._breed or fx._breed.name~="renegade_netgunner" then return end
                if event==net.aim_wwise_event then note(fx._unit,target)
                elseif event==net.aim_stop_wwise_event or event==net.drag_wwise_event then
                    mod._event_hint[fx._unit]=nil
                    mod._force_scan=true
                end
            end)
            mod:hook_safe("FxSystem","rpc_start_template_effect",function(_,channel,handler,index,template,id)
                if not id or NetworkLookup.effect_templates[template]~=net.effect_template_name then return end
                local u=Managers.state.unit_spawner:unit(id)
                if not u or not HEALTH_ALIVE[u] then return end
                local _,name=_breed(u)
                if name~="renegade_netgunner" then return end
                local h=mod._event_hint[u]
                note(u,h and _now()>=h.at_t and _now()<=h.until_t and h.net_target or nil,id,handler,index)
            end)
            mod:hook_safe("FxSystem","rpc_stop_template_effect",function(_,channel,handler,index)
                for u,h in pairs(mod._event_hint) do
                    if h.net_id and h.index==index and h.handler==handler then
                        mod._event_hint[u]=nil
                        mod._force_scan=true
                    end
                end
            end)
        else mod:warning("NET17 native event definitions unavailable") end
    end

    -- R11 8: an online client has no minion behavior tree, so an ordinary
    -- swing was visible only to the one-per-approach proximity pulse. The
    -- server replicates every attack start as an animation event INDEX
    -- (MinionAnimationExtension.anim_event -> rpc_minion_anim_event).
    -- enemies_improved ships the per-breed index->name table built with the
    -- same native Unit.animation_event; it is read only. A name is used only
    -- when the LIVE BreedActions list it with a native damage/sweep timing,
    -- and the hint carries that timing. Observation only: no RPC, no write
    -- to animation, behavior or input. Missing table = previous behavior.
    do
        local loaded,actions=pcall(require,"scripts/settings/breed/breed_actions")
        local attack_cache={}
        local function first_number(v)
            if type(v)=='number' then return v end
            if type(v)=='table' then
                local a=v[1]
                if type(a)=='number' then return a end
                if type(a)=='table' and type(a[1])=='number' then return a[1] end
            end
        end
        local function attacks_r11(breed_name)
            local cached=attack_cache[breed_name]
            if cached~=nil then return cached end
            cached=false
            local list=loaded and type(actions)=='table' and actions[breed_name]
            if type(list)=='table' then
                for action_name,data in pairs(list) do
                    if type(action_name)=='string' and type(data)=='table' and data.attack_anim_events
                        and not action_name:find('obstacle',1,true) and not action_name:find('smash',1,true) then
                        local damage=type(data.attack_anim_damage_timings)=='table' and data.attack_anim_damage_timings or {}
                        local sweep=type(data.attack_sweep_damage_timings)=='table' and data.attack_sweep_damage_timings or {}
                        local kinds=data.attack_type
                        local function add(event)
                            if type(event)~='string' or cached and cached[event] then return end
                            local kind=type(kinds)=='table' and kinds[event] or kinds
                            local timing=kind=='sweep' and first_number(sweep[event]) or first_number(damage[event])
                                or first_number(sweep[event])
                            if type(timing)~='number' or timing~=timing or timing<=0 or timing>4 then return end
                            local durations=data.attack_anim_durations
                            cached=cached or {}
                            cached[event]={action=action_name,timing=timing,reach=tonumber(data.weapon_reach),
                                duration=type(durations)=='table' and first_number(durations[event]) or nil}
                        end
                        for event in pairs(damage) do add(event) end
                        for event in pairs(sweep) do add(event) end
                    end
                end
            end
            attack_cache[breed_name]=cached
            return cached
        end
        -- Hound leap start (BtChaosHoundLeapAction): live breed action names
        -- and start durations, e.g. attack_leap_start 0.667 s / short 0.8 s.
        local leap_cache={}
        local function hound_leap_r11(breed_name)
            local cached=leap_cache[breed_name]
            if cached~=nil then return cached end
            cached=false
            local list=loaded and type(actions)=='table' and (actions[breed_name] or actions.chaos_hound)
            local leap=type(list)=='table' and list.leap
            if type(leap)=='table' then
                local long,short=tonumber(leap.start_duration),tonumber(leap.start_duration_short)
                if type(leap.start_leap_anim_event)=='string' and long and long>0 and long<3 then
                    cached={[leap.start_leap_anim_event]=long}
                    if type(leap.start_leap_anim_event_short)=='string' and short and short>0 and short<3 then
                        cached[leap.start_leap_anim_event_short]=short
                    end
                end
            end
            leap_cache[breed_name]=cached
            return cached
        end
        local function interrupt_r11(event)
            return event:find('stagger',1,true) or event:find('stun',1,true) or event:find('blocked',1,true)
                or event:find('death',1,true) or event:find('knock',1,true)
        end
        local ok,why=pcall(function()
            mod:hook_safe('AnimationSystem','rpc_minion_anim_event',function(_,_,unit_id,event_index)
                if not mod._active or not mod._smart_feature_enabled('SmartDefense') then return end
                local spawner=Managers.state and Managers.state.unit_spawner
                local u=spawner and spawner:unit(unit_id)
                if not u or not HEALTH_ALIVE[u] then return end
                local _,name,tags=_breed(u)
                if name and HOUNDS[name] then
                    local ei=get_mod('enemies_improved')
                    local db=ei and type(ei.anim_db)=='table' and ei.anim_db[name]
                    local event=type(db)=='table' and type(db.id_to_name)=='table' and db.id_to_name[event_index]
                    if type(event)~='string' then return end
                    local h=mod._event_hint[u]
                    local leap=hound_leap_r11(name)
                    local start=leap and leap[event]
                    if not start then
                        if h and h.hound_leap_r11 and (interrupt_r11(event) or event=='leap_land'
                            or event=='run_to_stop' or event:find('inair',1,true)) then
                            mod._event_hint[u]=nil
                            mod._force_scan=true
                            mod._sd_bump('hound_leap_ended_r11')
                        end
                        return
                    end
                    local ctx=_local_player_ctx()
                    local ppos=ctx and _unit_position(ctx.unit)
                    local epos=_unit_position(u)
                    local distance=ppos and epos and Vector3.distance(ppos,epos)
                    if type(distance)~='number' or distance>25
                        or distance>6 and not _target_is_local(u,ctx.unit) then return end
                    mod.threat_notify_event(u,event)
                    h=mod._event_hint[u]
                    -- The event arrives one network leg after the server start.
                    h.hound_leap_r11,h.leap_start_t,h.leap_start_duration=true,_now()-.05,start
                    h.until_t=h.leap_start_t+start+1.3
                    mod._sd_bump('hound_leap_events_r11')
                    return
                end
                if not name or HOUNDS[name] or TRAPPERS[name] or MUTANTS[name] or BURSTERS[name]
                    or SNIPERS[name] or FLAMERS[name] or BOMBERS[name]
                    or tags and (tags.monster or tags.witch) then return end
                local ei=get_mod('enemies_improved')
                local db=ei and type(ei.anim_db)=='table' and ei.anim_db[name]
                local event=type(db)=='table' and type(db.id_to_name)=='table' and db.id_to_name[event_index]
                if type(event)~='string' then return end
                local h=mod._event_hint[u]
                local info=attacks_r11(name)
                info=info and info[event]
                if not info then
                    if h and h.attack_r11 and interrupt_r11(event) then
                        mod._event_hint[u]=nil
                        mod._force_scan=true
                        mod._sd_bump('anim_attack_interrupted_r11')
                    end
                    return
                end
                local ctx=_local_player_ctx()
                local ppos=ctx and _unit_position(ctx.unit)
                local epos=_unit_position(u)
                local distance=ppos and epos and Vector3.distance(ppos,epos)
                local reach=info.reach or 3.5
                if type(distance)~='number' or distance>reach+4
                    or distance>2.4 and not _target_is_local(u,ctx.unit) then return end
                local now=_now()
                mod.threat_notify_event(u,event)
                h=mod._event_hint[u]
                -- The event arrives one network leg after the server start.
                h.attack_r11,h.action,h.damage_t=true,info.action,now+info.timing-.05
                h.until_t=h.damage_t+.20
                mod._sd_bump('anim_attack_events_r11')
            end)
        end)
        if not ok then mod:warning('R11 minion attack observer unavailable: %s',tostring(why)) end
    end

    -- One Core registration, with the existing optional settlement scope
    -- composed into it. DMF cannot install a safe and normal hook for the
    -- same original method under one mod owner.
    mod._discharge_native_start42=nil
    local function pack42(...) return {n=select('#',...),...} end
    local unpack42=unpack or table.unpack
    local function observe_discharge42(self,settings,t,params)
        local ctx=_local_player_ctx()
        local ready=mod._startup_provider39()
        if ready and mod._active and mod._smart_feature_enabled("SmartDefense") and ctx and self._player_unit==ctx.unit then
            local ticket=ready.gate:ack(_now(),ctx.unit,ready.clock,mod._intent_epoch or 0,self,settings,t,params)
            local pet=ticket and ticket.pet_forecast and get_mod("SmartPetCommander")
            if pet and pet._v47_f_note_accepted then pet._v47_f_note_accepted(ticket) end
        end
    end
    local observer_error42=false
    mod:hook("ActionCrypticDischarge","start",function(func,self,settings,t,scale,params,...)
        local scope=mod._sa_install_complete26==true and mod._discharge_native_start42
        local result
        if scope then result=pack42(scope(func,self,settings,t,scale,params,...))
        else result=pack42(func(self,settings,t,scale,params,...)) end
        -- Preserve the former safe observer boundary, not the native call.
        local ok,why=pcall(observe_discharge42,self,settings,t,params)
        if not ok and not observer_error42 then
            observer_error42=true
            mod:warning('SMARTCORE DISCHARGE42 observer failed: %s',tostring(why))
        end
        return unpack42(result,1,result.n)
    end)
    mod:hook_safe("ActionCrypticDischarge","finish",function(self,reason,_data,t,_elapsed,settings)
        local ctx=_local_player_ctx()
        local ready=mod._startup_provider39()
        if ready and mod._active and ctx and self._player_unit==ctx.unit then
            ready.gate:finish(ctx.unit,ready.clock,mod._intent_epoch or 0,self,settings,t,reason)
        end
    end)

    -- Observe actual native reload stages, not ammunition/refill proc events.
    for _,class_name in ipairs({"ActionReloadState","ActionReloadShotgun"}) do
        mod:hook_safe(class_name,"start",function(action,settings,t)
            mod._reload_native_receipt20(action,settings,t)
        end)
        mod:hook_safe(class_name,"finish",function(action,reason,data,t,_elapsed,settings)
            mod._reload_native_receipt20(action,settings,t,reason,data)
        end)
    end

    -- SmartCombatSharedRuntime assembles the original support, defense and
    -- ability subsystems in their verified execution order. Core alone owns
    -- input arbitration. io_dofile() is required for loose DMF mod modules.
    SmartCombatSharedRuntime = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatSharedRuntime")
    if type(SmartCombatSharedRuntime) ~= "table" or type(SmartCombatSharedRuntime.install) ~= "function" then
        error("SmartCombatCore: failed to load SmartCombatSharedRuntime through DMF io_dofile")
    end
    SmartCombatSharedRuntime.install(mod)

    -- Loose-file DMF loader, not the engine require(). A missing/invalid new module
    -- disables this new layer only; existing SmartDefense/SmartPet keep working.
    do
        local ok_sa, error_sa = pcall(function()
            local sa = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator")
            assert(type(sa) == "table" and type(sa.install) == "function", "SmartAbilities loader")
            sa.install(mod, { now = _now, camera = _camera, cache_get = _cache_get, cache_set = _cache_set, weapon_state = _weapon_state })
        end)
        if not ok_sa then
            mod._sa_parse_input = nil
            mod._sa_tx, mod._sa_restore = nil, nil
            mod:error("SmartAbilities action coordination unavailable; defense retained: %s", tostring(error_sa))
        end
    end

    -- Revoke stale automation in the existing owners when an observation
    -- clock resets. Physical input is never cleared, replayed or synthesized.
    function _smart_time_invalidate_next21(reason)
        if type(_advance_intent_epoch)=='function' then _advance_intent_epoch(reason) end
        if mod._melee_trigger23 then mod._melee_trigger23:reset(reason) end
        if mod.smartmelee_cancel_contracts_next6 then mod.smartmelee_cancel_contracts_next6() end
        if mod._sa_context_lost then mod._sa_context_lost() end
        if mod.smart_api then mod.smart_api:reset(reason) end
        if mod.smart_damage44 then mod.smart_damage44:clear_pending() end
        if mod._smart_action_lifecycle then mod._smart_action_lifecycle:reset() end
        mod._threat_cache=setmetatable({},{__mode='k'})
        mod._sprint_unit17,mod._incoming17=nil,nil
        if mod._sd_burster27 then
            local b=mod._sd_burster27
            b.active,b.episodes,b.count=nil,{},0
        end
        mod._event_hint=setmetatable({},{__mode='k'})
        mod._threat_ranked={};mod._summary={};mod._last_scan_t=nil;mod._force_scan=true
        mod._smart_melee_chain_tx146=nil
        mod._smart_melee_chain_cleanup146=nil
        mod._smart_melee_aim_source33=nil
        mod._smart_melee_360_threat14614=nil
        mod._smart_melee_last_intent=nil;mod._smart_melee_pending_intents_next14=nil
        mod._auto_block_required=false;mod._auto_block_active=false
        mod._sd_block_watch=nil;mod._pending_block_unit=nil;mod._pending_block_owner18=nil;mod._pending_push=nil
        mod._dodge_request=false;mod._slide_request=false;mod._parry_request=false
        mod._parry_source146=nil
        mod._sd_dodge_receipt18,mod._sd_last_dodge18=nil,nil
        mod._sd_dodge_last_requested58,mod._sd_dodge_last_emitted58=nil,nil
        mod._sd_dodge_geometry58,mod._sd_dodge_sample58,mod._dodge_get_ticket58=nil,nil,nil
        mod._auto_push_request=false;mod._ranged_push_request=false;mod._voltaic_request=false
        mod._ranged_push_unit,mod._ranged_push_context25,mod._ranged_push_observation25=nil,nil,nil
        mod._gauntlet_receipt50=nil
        mod._sweep_receipt143=nil
        mod._dodge_move_override=nil;mod._dodge_force_move=false
        mod._block_hold_until=0;mod._block_rearm_after=0;mod._input_veto_until=0
        mod._dodge_next_t=0;mod._parry_next_t=0;mod._dodge_get_injected_until=0
        mod._v47_hard_veto_until=0;mod._v47_other_veto_until=0;mod._v47_block_veto134=0;mod._v47_pending_veto134=0;mod._v47_independent_veto134=0;mod._v47_hard_veto_deadlines={}
        mod._v47_last_ownership_check_t=nil
        if mod._v47_window then mod._v47_window:reset() end
        if mod._v47_f_gate then mod._v47_f_gate:reset() end
        if mod.beast_policy then mod.beast_policy:reset() end
    end

    function _reset_runtime()
        mod._reload_pending19=nil;mod._reload_stage20=nil
        if mod.smart_time then mod.smart_time:reset('runtime-lifecycle') end
        if mod._smart_action_lifecycle then mod._smart_action_lifecycle:reset() end
        if mod._melee_trigger23 then mod._melee_trigger23:reset("scene-reset") end
        if mod.smartmelee_cancel_contracts_next6 then mod.smartmelee_cancel_contracts_next6() end
        if mod._shivs_reset then mod._shivs_reset() end
        mod._sg_flush_profiles(true)
        if mod._v44_flush then mod._v44_flush(true) end
        mod._sg_session_reset()
        mod._sd_stats_reset()
        mod._sg_flight_ring = {}
        mod._sg_flight_last_t = -100
        mod._sg_flight_last_dump_t = -100
        mod._sg_flight_prev_hp = nil
        mod._sg_ui_guard_blocked = false
        mod._sg_ui_chat_opening = false
        mod._sg_build_sig_unit = nil
        mod._sg_build_sig_t = -100
        mod._sg_build_sig = nil
        mod._sprint_unit17,mod._incoming17=nil,nil
        if mod._sd_burster27 then
            local b=mod._sd_burster27
            b.active,b.episodes,b.count=nil,{},0
        end
        mod._event_hint = setmetatable({}, { __mode = "k" })
        mod._threat_cache = setmetatable({}, { __mode = "k" })
        if mod._sd_cover72 then mod._sd_cover72:reset() end
        if mod._sd_projectile73 then mod._sd_projectile73:reset() end
        mod._motion = setmetatable({}, { __mode = "k" })
        mod._threat_ranked = {}
        mod._summary = {}
        mod._last_scan_t = -100
        mod._force_scan = true
        mod._auto_block_required = false
        mod._auto_block_active = false
        mod._block_reason = nil
        mod._parry_request = false
        mod._parry_source146=nil
        mod._parry_request_t = 0
        mod._parry_next_t = 0
        mod._dodge_request = false
        mod._sd_dodge_receipt18,mod._sd_last_dodge18=nil,nil
        mod._sd_dodge_last_requested58,mod._sd_dodge_last_emitted58=nil,nil
        mod._sd_dodge_geometry58,mod._sd_dodge_sample58,mod._dodge_get_ticket58=nil,nil,nil
        mod._dodge_request_t = 0
        mod._dodge_impact_deadline14615 = nil
        mod._dodge_manual_axes14615 = nil
        mod._smart_melee_360_threat14614 = nil
        mod._dodge_request_hard = false
        mod._dodge_next_t = 0
        mod._dodge_move_override = nil
        mod._dodge_move_until = 0
        mod._dodge_force_move = false
        mod._dodge_pulses = 0
        mod._dodge_get_injected_until = -100
        mod._dodge_get_pulses_request = 0
        mod._dodge_cache_pulses_request = 0
        mod._dodge_request_name = nil
        if mod._v47_window then mod._v47_window:reset() end
        if mod._v47_f_gate then mod._v47_f_gate:reset() end
        mod._v47_f_request_unit=nil
        mod._v47_last_ownership_check_t=nil
        mod._v47_hard_veto_unit=nil;mod._v47_hard_veto_until=0;mod._v47_other_veto_until=0;mod._v47_block_veto134=0;mod._v47_pending_veto134=0;mod._v47_independent_veto134=0
        mod._dodge_request_unit = nil
        mod._dodge_request_action = nil
        mod._rager_last_dodge_unit = nil
        mod._rager_last_dodge_action = nil
        mod._rager_last_dodge_t = -100
        mod._dodge_confirm_logged = false
        mod._last_dodge_expire_warn_t = -100
        mod._sd_prev_disabled = false
        mod._sd_prev_control_state_name = nil
        mod._slide_request = false
        mod._slide_requires_forward_min = 0.15
        mod._slide_injection_logged = false
        mod._voltaic_request = false
        mod._v45_external_f_reason = nil
        mod._voltaic_request_t = 0
        mod._voltaic_next_t = 0
        mod._doctrine_request = false
        mod._doctrine_request_t = 0
        mod._doctrine_stop_request = false
        mod._doctrine_stop_request_t = 0
        mod._doctrine_next_t = 0
        mod._auto_push_request = false
        mod._auto_push_request_t = 0
        mod._auto_push_unit = nil
        mod._auto_push_rec = nil
        mod._auto_push_kind = nil
        mod._auto_push_armed_t = 0
        mod._auto_push_next_t = 0
        mod._auto_push_done_unit = nil
        mod._auto_push_done_until = 0
        mod._auto_push_stage = nil
        mod._auto_push_source = nil
        mod._auto_push_mode = nil
        mod._auto_push_follow_action = nil
        mod._auto_push_stage_t = 0
        mod._melee_counter_smart_pulse_id = -1
        mod._melee_counter_aim_unit = nil
        mod._melee_counter_aim_follow_action = nil
        mod._melee_counter_aim_until = 0
        mod._melee_counter_aim_max_distance = nil
        mod._smart_melee_rmb_mode = false
        mod._smart_melee_desired = "light"
        mod._smart_melee_target_unit = nil
        mod._smart_melee_aim_action = nil
        mod._smart_melee_aim_max_distance = nil
        mod._smart_melee_attack_next_t = 0
        mod._smart_melee_block_cancel_until = 0
        mod._smart_melee_attack_count = 0
        mod._smart_melee_last_action = nil
        mod._smart_melee_plan = nil
        mod._sms_rear_counter14616=nil
        mod._smart_melee_plan_signature = nil
        mod._smart_melee_special_next_t = 0
        mod._smart_melee_special_hold_until = 0
        mod._smart_melee_special_hold_action = nil
        if mod._sms and mod._sms.cancel_special_post135 then mod._sms.cancel_special_post135("context-reset",false)
        else mod._smart_melee_special_post=nil end
            mod._smart_melee_direct_pending146=nil
        mod._smart_melee_force_normal_attack = false
        mod._smart_melee_force_normal_template = nil
        mod._smart_melee_moveset_cache = {}
        mod._smart_melee_breakpoint_probe = nil
        mod._smart_melee_special_lane_probe = nil
        mod._smart_melee_special_gate_diag = nil
        mod._smart_melee_push_next_t = 0
        mod._stamina_sample = nil
        mod._stamina_source_logged = nil
        mod._melee_stamina_cost_cache = setmetatable({}, { __mode = "k" })
        mod._melee_counter_profile_seen = setmetatable({}, { __mode = "k" })
        mod._training_counter_stage = nil
        mod._training_counter_unit = nil
        mod._training_counter_mode = nil
        mod._training_counter_follow = nil
        mod._training_counter_stage_t = 0
        mod._training_counter_next_t = 0
        mod._physical_rmb_held = false
        mod._physical_rmb_t = -100
        mod._ranged_push_request = false
        mod._ranged_push_request_t = 0
        mod._ranged_push_unit = nil
        mod._ranged_push_next_t = 0
        mod._ranged_push_context25,mod._ranged_push_observation25=nil,nil
        mod._gauntlet_receipt50=nil
        mod._sweep_receipt143=nil
        mod._shotgun_special_request = false
        mod._shotgun_special_request_t = 0
        mod._shotgun_special_tx135=nil
        mod._shotgun_special_request135=nil
        mod._shotgun_special_unit = nil
        mod._shotgun_special_action = nil
        mod._shotgun_special_template = nil
        mod._shotgun_special_reason = nil
        mod._shotgun_special_normal_hits = nil
        mod._shotgun_special_next_t = 0
        mod._pending_push = nil
        mod._move_input = nil
        mod._move_input_t = -100
        mod._hard_override_until = 0
        mod._manual_dodge_until_r11 = 0
        mod._auto_block_started_t = 0
        mod._block_hold_until = 0
        mod._block_hold_reason = nil
        mod._block_rearm_after = 0
        mod._block_pulse_was_active = false
        mod._block_pulse_id = 0
        mod._sd_block_watch = nil
        mod._pending_block_unit = nil
        mod._pending_block_owner18 = nil
        mod._pending_block_until = 0
        mod._horde_fallback_gate = setmetatable({}, { __mode = "k" })
        mod._heuristic_block_gate = setmetatable({}, { __mode = "k" })
        mod._input_veto_until = 0
        mod._v47_hard_veto_deadlines={};mod._v47_hard_veto_until=0;mod._v47_other_veto_until=0;mod._v47_block_veto134=0;mod._v47_pending_veto134=0;mod._v47_independent_veto134=0
        mod._survival_prev_toughness = nil
        mod._survival_prev_health = nil
        mod._survival_recent_damage_until = 0
        mod._intent_epoch = 0
        mod._last_arbiter_error = nil
        mod._last_arbiter_error_t = -100
        mod._med_tx = nil
        mod._med_next_attempt_t = 0
        mod._med_retry_kind = nil
        mod._med_retry_reason = nil
        mod._med_retry_not_before = 0
        mod._med_last_weapon_slot = nil
        mod._med_prev_health = nil
        mod._med_prev_permanent = nil
        mod._med_prev_toughness = nil
        mod._med_last_damage_t = -100
        mod._med_observed_lockout = 0
        mod._med_last_action_input_t = -100
        mod._med_last_medicae_veto_t = -100
        mod._med_last_error = nil
        mod._med_last_error_t = -100
        mod._input_schema_checked = false
        mod._injection_seen = {}
        mod._smart_melee_charge_lock=nil
        mod._sd_action_clock_seen=nil
        mod._smart_melee_manual_guard_latch=false
        mod._sg_manual_rmb_seen_count=0
        mod._smart_melee_last_runtime_action=nil
        mod._smart_melee_last_intent=nil
        mod._smart_melee_pending_intents_next14=nil
        mod._smart_melee_pending_max_next14=0
        mod._smart_melee_hit_calibration={}
        mod._smart_melee_perf=nil
        mod._smart_melee_plan_reasons42=nil
        mod._smart_melee_attempts42=nil
        mod._smart_melee_budget_stops45=0
        local services42=mod.smart_runtime_services
        local budget42=services42 and services42.budget
        if budget42 and budget42.clear_diagnostics42 then budget42:clear_diagnostics42() end
        mod._smart_melee_report_stats_next10=nil
        if mod._sms and mod._sms.reset_pipeline_r3 then mod._sms.reset_pipeline_r3() end
        if mod._sms and mod._sms.swing_telemetry and mod._sms.swing_telemetry.reset then
            mod._sms.swing_telemetry.reset()
        end
        mod._shockmaul61={auto_inject=0,native_ack=0,unconfirmed=0}
        mod._smart_melee_shock_pending137=nil
        mod._smart_melee_native_budget_blocked=0
        mod._smart_melee_native_damage_cache=nil
        mod._smart_melee_catalog_checked=false
        if mod._v44_reset then mod._v44_reset() end
        if mod._sa_reset then mod._sa_reset() end
    end

    -- v4.5.36: attack feedback uses the existing v44 AttackReportManager wrapper.
    -- A second hook_safe here produced a DMF hook-type collision and no learning.

    function mod._sd_projectile73_log_summary(reason)
        if not mod._sd_projectile73 or mod._sd_projectile73_logged then return end
        mod._sd_projectile73_logged=true
        local q=mod._sd_projectile73.stats
        mod:info('SMARTPROJECTILE73 [%s] native=%d trajectories=%d candidates=%d occluded=%d trace=%d stale=%d',
            tostring(reason),q.native,q.trajectories,q.candidates,q.occluded,q.trace,q.stale)
    end

    mod.on_game_state_changed = function(status, state_name)
        if state_name == "StateGameplay" and status == "exit" then
            mod._sms.log_engine_summary("game-state-exit")
            mod._sg_log_learning_summary("game-state-exit")
            mod._sd_log_defense_summary("game-state-exit")
            mod._sd_projectile73_log_summary('game-state-exit')
            if mod._v44_log_summary then mod._v44_log_summary("game-state-exit") end
            if mod._sa_log_summary then mod._sa_log_summary("game-state-exit") end
            mod._state_mission_name = nil
            mod._state_mission_combat = false
            _reset_runtime()
        end
    end

    -- The current build exposes params.mission_name at StateGameplay entry. Use that as the
    -- authoritative combat gate so hub_ship can never arm SmartDefense merely because the hub
    -- also uses StateGameplay / HumanInputHandler.
    if CLASS and CLASS.StateGameplay and CLASS.StateGameplay.on_enter and CLASS.StateGameplay.on_exit then
        mod:hook_safe(CLASS.StateGameplay, "on_enter", function(_self, _parent, params, _creation_context)
            local mission_name = params and params.mission_name or nil
            mod._state_mission_name = mission_name
            mod._state_mission_combat = _mission_is_combat(mission_name)
            mod._sg_learning_summary_logged = false
            mod._sd_summary_logged = false
            mod._sd_projectile73_logged=false
            mod._smart_melee_summary_flushed_next10=false
            _reset_runtime()
        end)
        mod:hook_safe(CLASS.StateGameplay, "on_exit", function()
            mod._sms.log_engine_summary("state-gameplay-exit")
            mod._sg_log_learning_summary("state-gameplay-exit")
            mod._sd_log_defense_summary("state-gameplay-exit")
            mod._sd_projectile73_log_summary('state-gameplay-exit')
            if mod._v44_log_summary then mod._v44_log_summary("state-gameplay-exit") end
            if mod._sa_log_summary then mod._sa_log_summary("state-gameplay-exit") end
            mod._state_mission_name = nil
            mod._state_mission_combat = false
            _reset_runtime()
        end)
    end

    mod.on_enabled = function()
        mod._active = true
        mod._sg_learning_summary_logged = false
        mod._sd_summary_logged = false
        mod._smart_melee_summary_flushed_next10=false
        _reset_runtime()
    end

    mod.on_disabled = function()
        mod._sms.log_engine_summary("mod-disabled")
        mod._sg_log_learning_summary("mod-disabled")
        mod._sd_log_defense_summary("mod-disabled")
        mod._sd_projectile73_log_summary('mod-disabled')
        if mod._v44_log_summary then mod._v44_log_summary("mod-disabled") end
        if mod._sa_log_summary then mod._sa_log_summary("mod-disabled") end
        mod._active = false
        if mod.smart_damage44 then mod.smart_damage44:clear_pending() end
        _reset_runtime()
    end

    mod.on_unload = function()
        -- Application quit can bypass the normal StateGameplay exit hook. Preserve the test
        -- evidence before DMF tears the mod down so manual-learning and defense telemetry are
        -- still present in console.log after an Alt-F4/quit-game test.
        mod._sms.log_engine_summary("mod-unload")
        mod._sg_log_learning_summary("mod-unload")
        mod._sd_log_defense_summary("mod-unload")
        mod._sd_projectile73_log_summary('mod-unload')
        if mod._v44_log_summary then mod._v44_log_summary("mod-unload") end
        if mod._sa_log_summary then mod._sa_log_summary("mod-unload") end
        if mod._v44_flush then mod._v44_flush(true) end
        mod._sg_flush_profiles(true)
        if mod._sa_context_lost then mod._sa_context_lost() end
    end

    mod.on_all_mods_loaded = function()
        mod._active = true
        mod._state_mission_combat = _current_mission_combat_state()
    end

    mod:info("SMARTDEFENSE BUILD package=4.5.47 disabler-window=phase+enemy-motion stale-input=cancelled dodge-clock=fixed NEXT21")
end
