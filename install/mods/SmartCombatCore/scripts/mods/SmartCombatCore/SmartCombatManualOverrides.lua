-- Smart Family v4.7.10.47; original part 21, subpart 2 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- HOTFIX138: same native 4-axis adapter used by the Pet fallback.
    mod._sd_dodge_axes138 = mod:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatDodgeAxes")
    assert(type(mod._sd_dodge_axes138) == "table" and
        type(mod._sd_dodge_axes138.apply_if_neutral) == "function", "HOTFIX138 dodge axis adapter")
    -- R15 (user command): moving into an active disabler (hound leap, mutant charge,
    -- trapper net) is blocked briefly. Only the movement component toward the attacker is
    -- removed for this fixed frame; lateral/back movement and the dodge keep their owners.
    function mod._sd_disabler_move_block_r15(ctx,input_cache,lookup,index,now,network_types)
        local rec=mod._summary and mod._summary.hard
        if not rec or not rec.unit or mod._dodge_request or rec.hard_disabler~=true then return false end
        local family=rec.family
        if family~='hound' and family~='mutant' and family~='trapper' then return false end
        if HEALTH_ALIVE and HEALTH_ALIVE[rec.unit]==false then return false end
        if rec.target_me~=true and rec.intersects~=true then return false end
        if rec.committed~=true and rec.preemptive~=true and not rec.hound_leap_r11 then return false end
        local seen=tonumber(rec.last_seen_t)
        if not seen or now-seen<0 or now-seen>0.25 then return false end
        local left=type(_remaining_defense_tti14617)=='function' and _remaining_defense_tti14617(rec,now)
            or tonumber(rec.tti)
        if not left or left<=0 or left>1.5 then return false end
        local axes=mod._sd_dodge_axes138
        if type(axes.write_force_r15)~='function' or type(_camera_basis)~='function' then return false end
        local current=axes.read(input_cache,lookup,index)
        if not current then return false end
        local mx,my=tonumber(current.x) or 0,tonumber(current.y) or 0
        if math.abs(mx)+math.abs(my)<0.05 then return false end
        local f,r=_camera_basis(ctx)
        local ppos,epos=_unit_position(ctx.unit),_unit_position(rec.unit)
        if not f or not r or not ppos or not epos then return false end
        local to=_safe_normalize(_horizontal(epos-ppos))
        if not to then return false end
        local lx,ly=Vector3.dot(to,r),Vector3.dot(to,f)
        local c=mx*lx+my*ly
        if c<=0.15 then return false end
        local nx,ny=mx-c*lx,my-c*ly
        if not axes.write_force_r15(input_cache,lookup,index,nx,ny,network_types) then return false end
        mod._disabler_block_r15_t=now
        -- A sprint toggle stopped by the block is switched back on afterwards.
        local ude=_unit_data(ctx.unit)
        local sprint=ude and ude:read_component('sprint_character_state')
        if sprint and sprint.is_sprinting==true and ny<=0
            and _cache_get(input_cache,lookup,'hold_to_sprint',index)==false then
            mod._sprint_restore_r15={at=now,until_t=now+2.0}
        end
        mod._sd_bump('disabler_move_block_r15')
        return true
    end
    -- R15: a sprint toggle switched off by a dodge or a disabler block is switched back on
    -- once that has ended. Hold-to-sprint resumes natively while the key stays held.
    function mod._sd_sprint_restore_r15(ctx,input_cache,lookup,index,now)
        local r=mod._sprint_restore_r15
        if not r then return end
        if now>r.until_t or not lookup.sprint
            or _cache_get(input_cache,lookup,'hold_to_sprint',index)~=false
            or _cache_get(input_cache,lookup,'sprint',index)==true then
            mod._sprint_restore_r15=nil;return
        end
        if mod._dodge_request or now-r.at<0.12
            or now-(mod._disabler_block_r15_t or -100)<0.15 then return end
        local ude=_unit_data(ctx.unit)
        local state=ude and ude:read_component('character_state')
        local sprint=ude and ude:read_component('sprint_character_state')
        if not state or not sprint then return end
        if sprint.is_sprinting==true or sprint.is_sprint_jumping==true then mod._sprint_restore_r15=nil;return end
        if state.state_name~='walking' then return end
        if _cache_set(input_cache,lookup,'sprint',index,true) then mod._sd_bump('sprint_toggle_restored_r15') end
        mod._sprint_restore_r15=nil
    end
    -- R11 5: a held sprint key is reported separately (second return). It is
    -- not a hard override of the melee trigger: the trigger's existing sprint
    -- preflight attacks only a verified target inside the selected native
    -- sweep reach and asks Core for the bounded sprint exit.
    -- R11 3: dodge and jump are movement channels. The character state
    -- machine handles them while weapon actions keep running (dodging and
    -- jumping call update_weapon_actions), so they no longer stop the
    -- automatic combo. Every other listed channel stays a hard manual override.
    local SPRINT_KEYS_R11={sprint=true,sprinting=true,sprint_pressed=true}
    local function manual_trigger_override23(cache,lookup,index,own_dodge58)
        if _is_hard_user_override(cache,lookup,index) then return true,nil end
        -- Native input_handler_settings.lua lists these actual cache channels.
        -- Old aliases are positive evidence only, never required channels.
        local unknown=false
        local sprint_r11=false
        local required={'sprint','sprinting','interact_pressed',
            'interact_hold','grenade_ability_pressed','grenade_ability_hold',
            'combat_ability_pressed','combat_ability_hold','weapon_reload_pressed','weapon_reload_hold'}
        for _,key in ipairs(required) do
            local value=_cache_get(cache,lookup,key,index)
            if value==true then
                if not SPRINT_KEYS_R11[key] then return true,sprint_r11 end
                sprint_r11=true
            elseif value~=false then unknown=true end
        end
        for _,entry in ipairs(PlayerCharacterConstants.wield_inputs or {}) do
            local value=_cache_get(cache,lookup,entry.input,index)
            if value==true then return true,sprint_r11 end
            if value~=false then unknown=true end
        end
        for _,key in ipairs({'sprint_pressed','interact','pocketable_ability_pressed'}) do
            if _cache_get(cache,lookup,key,index)==true then
                if not SPRINT_KEYS_R11[key] then return true,sprint_r11 end
                sprint_r11=true
            end
        end
        if unknown then return nil,sprint_r11 end
        return false,sprint_r11
    end
    -- NEXT25 CORE-B: this is the existing ranged-special owner's read-only
    -- lease, including a native cancel. A phase label is not ownership: the
    -- writer must have committed HOLD and the same handler must still run the
    -- exact native windup that started after that input in the same fixed epoch.
    local function finite_ranged_time25(value)
        return type(value) == "number" and value == value and value > -math.huge and value < math.huge
    end
    local function ranged_push_source_current25(request,ws)
        return ws.action_name==request.source_action and ws.action_start_t==request.source_start_t
            and ws.action_context_id146==request.source_context
    end
    local function ranged_push_scope25(now, ctx, ws, input_handler)
        local request = mod._ranged_push_context25
        if not mod._ranged_push_request or not request or request.hold_written25 ~= true
            or (request.stage ~= "hold" and request.stage ~= "cancel")
            or not finite_ranged_time25(now)
            or not finite_ranged_time25(request.hold_main_t) or now < request.hold_main_t
            or not finite_ranged_time25(request.hold_fixed_t)
            or (input_handler and request.input_handler25~=input_handler)
            or not request.route or request.route.kind ~= "windup" then return nil end
        ctx = ctx or _local_player_ctx()
        ws = ws or (ctx and _weapon_state(ctx))
        local ext = ctx and ScriptUnit.has_extension(ctx.unit, "weapon_system")
        local wm=Managers.world
        local world=wm and wm:has_world('level_world') and wm:world('level_world')
        local clock = mod.smart_time
        if not ctx or not ws or not ws.ranged or request.player ~= ctx.unit or request.template ~= ws.template
            or request.slot ~= ws.slot or request.epoch ~= (mod._intent_epoch or 0)
            or not ext or request.handler ~= ext._action_handler or not world or ext._world~=world
            or (clock and (request.generation ~= clock:generation()
                or request.simulation ~= clock:simulation_generation())) then return nil end
        return request, ext, ws, world
    end
    local function ranged_push_running25(ext, ws, world, settings)
        local lane = ext._action_handler._registered_components
        lane = lane and lane.weapon_action
        local running = lane and lane.running_action
        local ok, active_settings
        if running then ok, active_settings = pcall(running.action_settings, running) end
        local component = lane and lane.component
        if ok and active_settings == settings and running._world == world and component
            and component.current_action_name == ws.action_name and component.slot_name == ws.slot
            and component.start_t == ws.action_start_t and component.action_context_id == ws.action_context_id146 then
            return component, running._player_unit
        end
    end
    local function ranged_push_owned25(now, ctx, ws, input_handler)
        local request, ext, current, world = ranged_push_scope25(now, ctx, ws, input_handler)
        if not request or current.action_name ~= request.route.start_action
            or not finite_ranged_time25(current.action_start_t) or current.action_start_t < request.hold_fixed_t
            or current.action_used_input146~=request.route.raw_input
            or not finite_ranged_time25(current.action_context_id146) or not finite_ranged_time25(request.source_context)
            or not NetworkConstants or not NetworkConstants.action_context_id
            or current.action_context_id146~=math.index_wrapper(request.source_context+1,NetworkConstants.action_context_id.max)
            or (request.native_context25 and request.native_context25~=current.action_context_id146)
            or (request.native_start_t25 and request.native_start_t25 ~= current.action_start_t) then return nil end
        local component, unit = ranged_push_running25(ext, current, world, request.route.start_settings)
        if not component or unit ~= request.player then return nil end
        return request, ext, current
    end
    function mod._ranged_push_owned25(now)
        return ranged_push_owned25(now) ~= nil
    end
    local function retire_ranged_push25()
        mod._ranged_push_request,mod._ranged_push_unit,mod._ranged_push_context25=false,nil,nil
    end
    local function settle_forced_ranged_push25(now, ctx, ws, input_handler)
        local gauntlet=ws.template_name=="ogryn_gauntlet_p1_m1" and ws.action_name=="action_execute_special"
        local pending=mod._ranged_push_context25
        local route=pending and pending.route
        if not (gauntlet or route and route.forced_end143 and ws.action_name==route.contact_action)
            or ws.action_used_input146 ~= "NO_RAW_INPUT" then return end
        local request, ext, _, world = ranged_push_scope25(now, ctx, ws, input_handler)
        if not request or not finite_ranged_time25(request.native_context25)
            or not finite_ranged_time25(request.native_start_t25)
            or not finite_ranged_time25(ws.action_start_t) or ws.action_start_t < request.native_start_t25 then return end
        local start = request.route.start_settings
        local on_end = start and start.conditional_state_to_action_input
        on_end = on_end and on_end.action_end
        local chain = on_end and start.allowed_chain_actions and start.allowed_chain_actions[on_end.input_name]
        local contact = chain and chain.action_name == ws.action_name and ws.template.actions[chain.action_name]
        local context_range = NetworkConstants and NetworkConstants.action_context_id
        if not contact or not context_range
            or ws.action_context_id146 ~= math.index_wrapper(request.native_context25 + 1, context_range.max) then return end
        local component, unit = ranged_push_running25(ext, ws, world, contact)
        if not component or unit ~= ctx.unit or component.transition_type ~= "chain"
            or component.previous_action_name ~= request.route.start_action then return end
        -- Native action_end can start a slash or staff contact with no release input. Record the
        -- action start only, before any manual or defensive branch retires the hold.
        local threat = mod._threat_cache[mod._ranged_push_unit]
        if gauntlet and request.scope49=="OFFENSIVE_CONTACT" then mod._sd_bump("gauntlet_contact_forced_start49")
        else mod._sd_trace23("NATIVE_DEFENSE_STARTED", threat, "PUSH", "native-special-forced-contact-action-started") end
        retire_ranged_push25()
    end
    function _cancel_ranged_push25(now,ctx,ws,input_handler)
        local owned,_,current=ranged_push_owned25(now,ctx,ws,input_handler)
        if not owned then retire_ranged_push25();return nil end
        -- Releasing this HOLD can execute the native heavy branch. Keep the
        -- observed owner until native unwield or a competing owner ends it.
        owned.stage="cancel"
        owned.native_context25,owned.native_start_t25=current.action_context_id146,current.action_start_t
        return owned
    end
    local function preserve_manual_cancel25(now,ctx,ws,handler,cache,lookup,index,physical_extra)
        if physical_extra then
            retire_ranged_push25()
            return false
        end
        if not _cancel_ranged_push25(now,ctx,ws,handler) or not lookup.weapon_extra_hold then return false end
        return _cache_set(cache,lookup,'weapon_extra_hold',index,true)
    end
    function _ranged_push_input_due25(now)
        local request=mod._ranged_push_request and mod._ranged_push_context25
        if not request then return false end
        local at=mod._ranged_push_request_t
        local rec=mod._threat_cache[mod._ranged_push_unit]
        if request.stage=="cancel" or not finite_ranged_time25(at) or now<at
            or now-at>CFG.RANGED_PUSH_REQUEST_TTL or (request.scope49=="OFFENSIVE_CONTACT"
                and not mod._sd_contact_safe49(now) or request.scope49~="OFFENSIVE_CONTACT"
                    and not _ranged_push_attack_current25(request,rec,now)) then
            return mod._ranged_push_owned25(now)
        end
        local ctx=_local_player_ctx()
        local ws=ctx and _weapon_state(ctx)
        local ext=ctx and ScriptUnit.has_extension(ctx.unit,"weapon_system")
        local clock=mod.smart_time
        return ws and ws.ranged and ctx.unit==request.player and ws.template==request.template
            and ws.slot==request.slot and ext and ext._action_handler==request.handler
            and request.epoch==(mod._intent_epoch or 0)
            and (not clock or request.generation==clock:generation()
                and request.simulation==clock:simulation_generation())
            and (ranged_push_source_current25(request,ws) or ranged_push_owned25(now,ctx,ws)~=nil)
    end
    -- OFFLINE50: exact local lifecycle for the already-owned Gauntlet action.
    -- This observer is deliberately independent of the ordinary sweep learning
    -- receipt: a sweep contact, scheduled effect, executed debit and terminal
    -- are different events. Nothing here predicts or credits target damage.
    local gauntlet_receipt50 = {}
    do
        local Ammo50=require("scripts/utilities/ammo")
        local unpack50=unpack or table.unpack
        local function pack50(...) return {n=select("#",...),...} end
        local function count50(key,n) mod._sd_bump("gauntlet_receipt50_"..key,n) end
        local function guarded50(fn,...)
            local ok,a=pcall(fn,...)
            if ok then return a end
            count50("observer_error")
            return nil
        end
        local function scope50(action,r)
            if not action or not r or not r.route or not action._inventory_component or not action._weapon
                or action._is_local_unit~=true or action._player_unit~=r.player
                or action._weapon_template~=r.template or action._action_settings~=r.route.contact_settings
                or action._inventory_component.wielded_slot~=r.slot then return nil end
            local clock=mod.smart_time
            local data=action._unit_data_extension
            if not clock or not data or data.is_resimulating==true or r.epoch~=(mod._intent_epoch or 0)
                or r.generation~=clock:generation() or r.simulation~=clock:simulation_generation() then return nil end
            local ext=ScriptUnit.has_extension(r.player,"weapon_system")
            local lane=ext and ext._action_handler and ext._action_handler._registered_components
            lane=lane and lane.weapon_action
            local c=data:read_component("weapon_action")
            local write=data:write_component("weapon_action")
            if not ext or ext._action_handler~=r.handler or ext._world~=action._world
                or ext._unit_data_extension~=data or action._weapon_extension~=ext
                or not ext._weapons or ext._weapons[r.slot]~=action._weapon
                or not lane or lane.running_action~=action or lane.component~=write
                or action._weapon_action_component~=c and action._weapon_action_component~=write
                or not c or c.current_action_name~=r.action or c.slot_name~=r.slot
                or not finite_ranged_time25(c.action_context_id) or not finite_ranged_time25(c.start_t)
                or action._inventory_slot_component~=action._weapon.inventory_slot_component then return nil end
            return c
        end
        -- Use Core's installed ActionSweep observers. A local damage callback
        -- and window exit are separate from action completion and server health.
        local function sweep_count143(k) mod._sd_bump("sweep_receipt143_"..k) end
        function mod._sd_sweep_receipt143(event,action,value,aborted)
            local r=mod._sweep_receipt143
            if event=="start" then
                local q=mod._ranged_push_observation25
                if not q or q.scope49~="OFFENSIVE_CONTACT" or not q.normal49 or not q.normal49.direct143
                    or not q.route or q.route.contact_action~=q.action or q.unit~=q.contact_unit49 or not q.unit then return end
                local held=q.route.kind=="windup" and q.native_started and q.hold_written25
                    and q.input_context25==q.native_context25 and q.input_raw25==q.route.follow_raw_input
                if not held and (q.route.kind~="sweep" or q.input_raw25~=q.route.raw_input) then return end
                local c=scope50(action,q)
                local range=NetworkConstants and NetworkConstants.action_context_id
                local age=_now()-q.at
                if not c or held and (c.previous_action_name~=q.route.start_action or c.transition_type~="chain")
                    or not range or not finite_ranged_time25(age) or age<0 or age>CFG.RANGED_PUSH_REQUEST_TTL
                    or not finite_ranged_time25(q.input_context25) or not finite_ranged_time25(q.input_fixed_t)
                    or c.action_context_id~=math.index_wrapper(q.input_context25+1,range.max)
                    or c.used_input~=q.input_raw25 or c.start_t<q.input_fixed_t then return end
                if r then sweep_count143("replaced") end
                mod._ranged_push_observation25=nil
                mod._sweep_receipt143={instance=action,request=q,start=c.start_t,context=c.action_context_id,
                    ammo=Ammo50.current_ammo_in_clips(action._inventory_slot_component)}
                sweep_count143("started")
                return
            end
            if not r or r.instance~=action then return end
            local c=scope50(action,r.request)
            if event=="correction" or not c or c.start_t~=r.start or c.action_context_id~=r.context then
                mod._sweep_receipt143=nil
                sweep_count143("unresolved")
            elseif event=="contact" and not r.window then
                if value==r.request.unit then r.target=true end
            elseif event=="window" and not r.window and finite_ranged_time25(value) and value>=0 then
                r.window=true
                sweep_count143(aborted==true and "penetration_stop" or "window_exit")
                sweep_count143(r.target and "target_callback" or value>0 and "other_or_unknown" or "zero_hits")
            elseif event=="finish" then
                mod._sweep_receipt143=nil
                sweep_count143(value=="action_complete" and "natural_terminal" or "other_terminal")
                if not r.window then sweep_count143("missing_window") end
                local clip=Ammo50.current_ammo_in_clips(action._inventory_slot_component)
                sweep_count143(finite_ranged_time25(clip) and clip>=0 and clip==r.ammo
                    and "clip_unchanged" or "debit_unknown")
            end
        end
        local function current50(action)
            local r=mod._gauntlet_receipt50
            if not r or r.instance~=action then return nil end
            local c=scope50(action,r.request)
            if not c or c.action_context_id~=r.context or c.start_t~=r.start then
                mod._gauntlet_receipt50=nil;count50("identity_retired");return nil
            end
            return r
        end
        function gauntlet_receipt50.start(action)
            if not action or action._is_local_unit~=true or not action._weapon_template
                or action._weapon_template.name~="ogryn_gauntlet_p1_m1" then return end
            local old=mod._gauntlet_receipt50
            if old then mod._gauntlet_receipt50=nil;count50("replaced_without_terminal") end
            local pending=mod._ranged_push_observation25
            local forced=false
            if not pending or pending.scope49~="OFFENSIVE_CONTACT" then
                pending=mod._ranged_push_request and mod._ranged_push_context25
                forced=true
            end
            if not pending or pending.scope49~="OFFENSIVE_CONTACT" or not pending.route
                or not pending.route.offense_only49 or pending.template.name~="ogryn_gauntlet_p1_m1"
                or pending.action~="action_execute_special" then return end
            local c=scope50(action,pending)
            if not c or c.previous_action_name~=pending.route.start_action or c.transition_type~="chain" then return end
            local prev=forced and pending.native_context25 or pending.input_context25
            local at=forced and pending.native_start_t25 or pending.input_fixed_t
            local range=NetworkConstants and NetworkConstants.action_context_id
            if not range or not finite_ranged_time25(prev) or not finite_ranged_time25(at)
                or c.start_t<at or c.action_context_id~=math.index_wrapper(prev+1,range.max) then return end
            if forced then
                if not pending.hold_written25 or (pending.stage~="hold" and pending.stage~="cancel")
                    or c.used_input~="NO_RAW_INPUT" or not pending.route.forced_end49 then return end
            elseif c.used_input~=pending.input_raw25 or pending.input_raw25~=pending.route.follow_raw_input then return end
            local clip=Ammo50.current_ammo_in_clips(action._inventory_slot_component)
            if not finite_ranged_time25(clip) or clip<0 then return end
            mod._gauntlet_receipt50={instance=action,request=pending,context=c.action_context_id,start=c.start_t,
                start_ammo=clip,contacts=0,target_contacts=0,forced=forced}
            count50("started")
            if forced then count50("forced_start") end
        end
        function gauntlet_receipt50.hit_before(action) return current50(action) end
        function gauntlet_receipt50.hit_after(action,r,t,target,abort,settings)
            if not r or current50(action)~=r or settings~=action._action_settings then return end
            r.contacts=r.contacts+1;count50("contact_callbacks")
            if target==r.request.contact_unit49 then r.target_contacts=r.target_contacts+1;count50("same_target_contact_callbacks") end
            local scheduled=action._exploding_time
            if abort==true then count50("native_penetration_stop") end
            if abort==true and not r.executed and finite_ranged_time25(t)
                and finite_ranged_time25(scheduled) and finite_ranged_time25(settings.explosion_delay)
                and scheduled==t+settings.explosion_delay then
                if r.scheduled~=scheduled then
                    count50(r.scheduled and "effect_rescheduled" or "effect_scheduled")
                    if target==r.request.contact_unit49 then count50("same_target_schedule") end
                end
                r.scheduled=scheduled
            end
        end
        function gauntlet_receipt50.explode_before(action,t)
            local r=current50(action)
            if not r or not r.scheduled or r.executed or action._exploding_time~=r.scheduled
                or not finite_ranged_time25(t) or t<=r.scheduled then return end
            local slot=action._inventory_slot_component
            if not slot then return end
            local before=Ammo50.current_ammo_in_clips(slot)
            if not finite_ranged_time25(before) or before<0 then return end
            return {r=r,slot=slot,before=before,previous_usage_t=slot.last_ammunition_usage}
        end
        function gauntlet_receipt50.explode_after(action,scope,t)
            local r=scope and scope.r
            if not r or current50(action)~=r or action._have_exploded~=true or action._exploding_time~=nil then return end
            r.executed=true;count50("effect_executed_local")
            if action._is_server==true then count50("effect_host_dispatch_returned") end
            local slot=action._inventory_slot_component
            if slot~=scope.slot then count50("debit_unqualified");return end
            local after=Ammo50.current_ammo_in_clips(slot)
            local usage=action._action_settings.ammunition_usage
            if not finite_ranged_time25(after) or not finite_ranged_time25(usage) or usage<=0 then
                count50("debit_unqualified");return
            end
            -- The native effect can execute after the clip changes. Native
            -- consumes only what remains, clamped to zero, on this exact slot.
            local debit=math.min(scope.before,usage)
            if after~=scope.before-debit or slot.last_ammunition_usage~=t
                or debit==0 and scope.previous_usage_t==t then count50("debit_unqualified");return end
            r.debit=debit
            if debit>0 then count50("debit_confirmed");count50("rounds_debited",debit)
            else count50("zero_debit_confirmed") end
        end
        function gauntlet_receipt50.finish(action,r,reason)
            if not r or current50(action)~=r then return end
            mod._gauntlet_receipt50=nil
            count50("terminal")
            if reason=="action_complete" then count50("natural_terminal")
            else count50("other_terminal") end
            if r.scheduled and not r.executed then count50("scheduled_without_execution")
            elseif r.executed and r.debit==nil then count50("executed_without_exact_debit")
            elseif r.executed and r.debit==0 then count50("executed_zero_debit_terminal")
            elseif r.executed then count50("executed_paid_terminal")
            elseif r.contacts==0 then count50("no_contact_terminal")
            else count50("contact_without_scheduled_effect_terminal") end
        end
        function gauntlet_receipt50.retire_if_stale(ctx,ws)
            local sweep=mod._sweep_receipt143
            if sweep and (not ctx or not ws or ctx.unit~=sweep.request.player or ws.template~=sweep.request.template
                or ws.slot~=sweep.request.slot or ws.action_context_id146~=sweep.context or ws.action_start_t~=sweep.start) then
                mod._sweep_receipt143=nil
                sweep_count143("unresolved")
            end
            local r=mod._gauntlet_receipt50
            if not r then return end
            local q=r.request
            if not ctx or not ws or ctx.unit~=q.player or ws.template~=q.template or ws.slot~=q.slot
                or ws.action_context_id146~=r.context or ws.action_start_t~=r.start then
                mod._gauntlet_receipt50=nil;count50("identity_retired")
            else guarded50(current50,r.instance) end
        end
        mod:hook_safe("ActionMeleeExplosive","start",function(action)
            guarded50(gauntlet_receipt50.start,action)
        end)
        mod:hook("ActionMeleeExplosive","_process_hit",function(func,action,t,target,actor,hit_units,settings,...)
            local r=guarded50(gauntlet_receipt50.hit_before,action)
            local result=pack50(func(action,t,target,actor,hit_units,settings,...))
            if r then guarded50(gauntlet_receipt50.hit_after,action,r,t,target,result[1],settings) end
            return unpack50(result,1,result.n)
        end)
        mod:hook("ActionMeleeExplosive","_explode",function(func,action,t,...)
            local scope=guarded50(gauntlet_receipt50.explode_before,action,t)
            local result=pack50(func(action,t,...))
            if scope then guarded50(gauntlet_receipt50.explode_after,action,scope,t) end
            return unpack50(result,1,result.n)
        end)
        mod:hook("ActionMeleeExplosive","finish",function(func,action,reason,...)
            local r=guarded50(current50,action)
            local result=pack50(func(action,reason,...))
            if r then guarded50(gauntlet_receipt50.finish,action,r,reason) end
            return unpack50(result,1,result.n)
        end)
    end
    local function physical_edge138(cache,lookup,index,a,b)
        local av=lookup[a] and _cache_get(cache,lookup,a,index)
        local bv=b and lookup[b] and _cache_get(cache,lookup,b,index)
        if av==true or bv==true then return true end
        if av==false then return false end
        return nil -- optional alias cannot replace an unavailable native channel
    end
    local function clear_physical133()
        mod._physical_rmb_held=nil; mod._physical_rmb_t=-100
        mod._physical_lmb_held=nil; mod._smart_melee_aim_source33=nil
        mod._smart_melee_rmb_mode=false; mod._smart_melee_manual_guard_latch=false
        mod._manual_melee103=nil
    end
    local function manual_melee103(now,ctx,ws,primary,special,blocked)
        local m=mod._manual_melee103
        if blocked or not ws.melee or not ws.template or not ws.template.actions
            or ws.clock_generation==nil or ws.action_simulation_generation==nil then
            mod._manual_melee103=nil
            return false
        end
        if m and (m.unit~=ctx.unit or m.template~=ws.template or m.slot~=ws.slot
            or m.clock~=ws.clock_generation or m.simulation~=ws.action_simulation_generation
            or m.epoch~=(mod._intent_epoch or 0) or now<m.sample) then m=nil end
        local kind=ws.reload_kind19
        local raw=ws.action_used_input146
        local raw_primary=type(raw)=='string' and raw:match('^action_one_')~=nil
        local raw_special=type(raw)=='string' and raw:match('^weapon_extra_')~=nil
        local primary_action=kind=='windup' or kind=='sweep'
        if m and m.active and (m.name~=ws.action_name or m.id~=ws.action_context_id146 or m.started~=ws.action_start_t) then
            local previous=m.template.actions[m.name]
            local branches=previous and previous.allowed_chain_actions
            local linked=false
            if ws.action and ws.action.previous_action_name==m.name and type(branches)=='table'
                and primary_action and (raw_primary or raw=='NO_RAW_INPUT') then
                for _, branch in pairs(branches) do
                    if type(branch)=='table' and branch.action_name==ws.action_name then
                        linked=true
                        break
                    end
                end
            end
            if linked and type(ws.action_context_id146)=='number'
                and type(ws.action_start_t)=='number' and ws.action_start_t>=m.started then
                m.name,m.id,m.started=ws.action_name,ws.action_context_id146,ws.action_start_t
            else
                m=nil
            end
        end
        if not m and (primary or special) then
            m={unit=ctx.unit,template=ws.template,slot=ws.slot,clock=ws.clock_generation,
                simulation=ws.action_simulation_generation,epoch=mod._intent_epoch or 0,
                previous=ws.action_context_id146,sample=now}
        end
        if m and not m.active then
            if primary or special then
                m.primary=m.primary or primary
                m.special=m.special or special
                m.sample=now
            end
            if now-m.sample>.35 then
                m=nil
            elseif type(ws.action_context_id146)=='number' and ws.action_context_id146~=m.previous
                and type(ws.action_start_t)=='number'
                and (m.primary and raw_primary and primary_action
                    or m.special and raw_special and type(kind)=='string') then
                m.active=true
                m.name,m.id,m.started=ws.action_name,ws.action_context_id146,ws.action_start_t
            end
        end
        mod._manual_melee103=m
        return m~=nil and m.active==true
    end
    local function parse_input140(self, input_cache, input_service, index, settlement)
        if not mod._active then return end
        local trigger23=mod._melee_trigger23
        -- Ignore remote handlers before clearing local permission.
        local trigger_local23=_local_player_ctx_raw()
        if not trigger_local23 then retire_ranged_push25();clear_physical133();return end
        if self._player~=trigger_local23.player then return end
        mod._sd_dodge_sample_serial58=(mod._sd_dodge_sample_serial58 or 0)+1
        mod._sd_dodge_sample58=mod._sd_dodge_sample_serial58
        if trigger23 then
            trigger23:begin_frame(self,input_cache,index)
            settlement.frame=trigger23.frame139
        end
        local puzzle39=type(get_mod)=="function" and get_mod("SmartPuzzleSolver")
        if puzzle39 and puzzle39.owns_input39 and puzzle39.owns_input39(self,input_service) then clear_physical133(); return end

        if mod.smart_time then mod.smart_time:poll() end
        local now = _now()
        settlement.now=now
        if mod._smart_time_main_available_next21==false then clear_physical133(); return end
        if not mod._smart_feature_enabled("SmartDefense") then mod._smart_feature_disabled("SmartDefense") end
        if not mod._smart_feature_enabled("SmartMelee") then mod._smart_feature_disabled("SmartMelee") end
        mod._v47_release_stale_ownership(now)
        local lookup = self._action_lookup
        settlement.lookup=lookup
        if not lookup then clear_physical133(); return end
        if mod._v47_f_gate.pending and _cache_get(input_cache,lookup,"combat_ability_pressed",index)==true
            and mod._smart_feature_enabled("SmartDefense") then
            mod._v47_f_gate:takeover(now)
        end
        if _cache_get(input_cache,lookup,"combat_ability_pressed",index)==true
            and mod._smart_feature_enabled("SmartDefense") then
            local pet=get_mod("SmartPetCommander")
            if pet and pet._auto_doctrine_physical_input then
                pet._auto_doctrine_physical_input(input_service,true,true)
            end
            mod._doctrine_request,mod._doctrine_stop_request=false,false
        end
        local raw_rmb135=_cache_get(input_cache,lookup,'action_two_hold',index)
        local raw_lmb135=_cache_get(input_cache,lookup,'action_one_pressed',index)
        local raw_lmb_hold135=_cache_get(input_cache,lookup,'action_one_hold',index)
        local physical_rmb = raw_rmb135==true
        local physical_rmb_pressed = _cache_get(input_cache, lookup, "action_two_pressed", index) == true
        local physical_lmb = raw_lmb135==true
        local physical_lmb_hold = raw_lmb_hold135==true
        local physical_special = _cache_get(input_cache, lookup, "weapon_extra_pressed", index) == true
        local physical_special_hold = _cache_get(input_cache, lookup, "weapon_extra_hold", index) == true
        local raw_lmb_release138=physical_edge138(input_cache,lookup,index,'action_one_release','action_one_released')
        local primary_release143=_cache_get(input_cache,lookup,'action_one_release',index)
        local primary_alias143=_cache_get(input_cache,lookup,'action_one_released',index)
        local raw_special_release138=physical_edge138(input_cache,lookup,index,'weapon_extra_release','weapon_extra_released')
        local raw_rmb_pressed138=physical_edge138(input_cache,lookup,index,'action_two_pressed')
        local raw_special138=physical_edge138(input_cache,lookup,index,'weapon_extra_pressed')
        local raw_special_hold138=physical_edge138(input_cache,lookup,index,'weapon_extra_hold')
        local physical_extra25=raw_special138==true or raw_special_hold138==true or raw_special_release138==true
        local ticket58=mod._dodge_get_ticket58
        local receipt58=mod._sd_dodge_receipt18
        local own_get_dodge=_cache_get(input_cache,lookup,'dodge',index)==true
            and mod._dodge_request and ticket58 and receipt58
            and ticket58.sequence==receipt58.sequence and ticket58.service==input_service
            and ticket58.at==now and ticket58.epoch==(mod._intent_epoch or 0)
            and mod.smart_time and ticket58.fixed==mod.smart_time:now('fixed')
        mod._dodge_get_ticket58=nil
        local raw_hard138,raw_sprint_r11=manual_trigger_override23(input_cache,lookup,index,own_get_dodge)
        -- Native _parse_input refreshes the cache before this hook. The Core
        -- UI guard may have synthesized RMB upstream in InputService._get.
        -- UI-owned input is not a physical sample and cannot relax defense.
        local physical_known133=not (mod._sg_ui_guard_active and mod._sg_ui_guard_active())
        if physical_known133 then
            mod._physical_rmb_held=raw_rmb135;mod._physical_rmb_t=now
            if physical_lmb or physical_lmb_hold then mod._physical_lmb_held=true
            elseif raw_lmb135==false and raw_lmb_hold135==false then mod._physical_lmb_held=false
            else mod._physical_lmb_held=nil end
            if raw_rmb135==false then mod._smart_melee_manual_guard_latch=false end
        else
            clear_physical133()
        end
        -- Physical look is sampled only for the actual local player below. Remote
        -- orientation/input handlers must never cancel or commit our camera owner.

        -- Training exception is deliberately isolated before the combat context gate. Only the
        -- non-combat scripted tutorial uses it (R10: the Meat Grinder shooting range runs the full
        -- combat path below). Manual combat tests and the explicitly enabled melee trigger use
        -- this same isolated input lane there.
        if _training_counter_mode() then
            local training_ctx = _local_player_ctx_raw()
            local training_ws = training_ctx and _weapon_state(training_ctx) or nil
            if training_ctx and training_ws then
                settlement.ctx,settlement.ws=training_ctx,training_ws
                mod._smart_melee_sprint_ctx_next6={unit=training_ctx.unit,
                    template=training_ws.template,slot=training_ws.slot,
                    epoch=mod._intent_epoch or 0,at=now}
                local prmb = _cache_get(input_cache, lookup, "action_two_hold", index) == true
                local plmb = _cache_get(input_cache, lookup, "action_one_pressed", index) == true
                local plmbh = _cache_get(input_cache, lookup, "action_one_hold", index) == true
                local pspec = _cache_get(input_cache, lookup, "weapon_extra_pressed", index) == true
                local pspech = _cache_get(input_cache, lookup, "weapon_extra_hold", index) == true
                local was_smart = mod._smart_melee_rmb_mode == true
                if not prmb then mod._smart_melee_manual_guard_latch = false end
                if training_ws.melee and prmb and was_smart and plmbh then
                    mod._smart_melee_manual_guard_latch = true
                end
                if mod._smart_melee_manual_guard_latch then
                    if not plmb and not plmbh then
                        mod._smart_melee_manual_guard_latch = false
                    else
                        for _,key in ipairs({"action_one_pressed","action_one_hold"}) do
                            if lookup[key] then _cache_set(input_cache,lookup,key,index,false) end
                        end
                        plmb,plmbh=false,false
                    end
                end
                local hard23=raw_hard138
                local phys23={known137=physical_known133 and type(raw_rmb135)=='boolean'
                        and type(raw_lmb135)=='boolean' and type(raw_lmb_hold135)=='boolean'
                        and type(raw_lmb_release138)=='boolean' and type(raw_special_release138)=='boolean'
                        and type(raw_rmb_pressed138)=='boolean' and type(raw_special138)=='boolean'
                        and type(raw_special_hold138)=='boolean' and type(raw_hard138)=='boolean',
                    lmb=raw_lmb135,lmb_hold=raw_lmb_hold135,rmb=raw_rmb135,
                    lmb_release=raw_lmb_release138,primary_release143=primary_release143,primary_alias143=primary_alias143,
                    special_release=raw_special_release138,
                    rmb_pressed=raw_rmb_pressed138,
                    special=raw_special138,special_hold=raw_special_hold138,hard=hard23,sprint_r11=raw_sprint_r11==true}
                if mod._sd_expire_reservation_r7 then mod._sd_expire_reservation_r7(now,training_ctx,training_ws) end
                local auto23=trigger23 and trigger23:request(training_ctx,training_ws,now,phys23,input_service,true)
                if trigger23 and not auto23 then trigger23:cancel_if_owned(training_ctx,training_ws,now,phys23,input_cache,lookup,index) end
                local manual_primary=trigger23 and trigger23.manual_primary_passthrough18
                local smart = training_ws.melee and _opt("smart_melee_lmb_combo", true)
                    and not manual_primary and (plmb or plmbh or auto23) and not prmb and not pspec and not pspech
                if was_smart and not smart then
                    local keep=mod._sms.cancel_special_post135 and mod._sms.cancel_special_post135('training-mode-ended',not prmb and not pspec and not pspech and not hard23)
                    if not keep then mod._smart_melee_special_post=nil;mod._smart_melee_direct_pending146=nil end
                    mod._smart_melee_force_normal_attack = false
                    mod._smart_melee_force_normal_template = nil
                    if not (mod._sms.relinquish_charge138 and mod._sms.relinquish_charge138(training_ctx,training_ws,now,'training-mode-ended')) then
                        mod._smart_melee_charge_lock=nil
                    end
                end
                mod._smart_melee_rmb_mode = smart
                -- HOTFIX33: read-only handoff of native LMB AFTER the physical RMB guard.
                -- SmartAiming must not re-evaluate potentially synthesized InputService:get().
                mod._smart_melee_aim_source33 = {
                    unit = training_ctx.unit, t = now, allowed = smart == true,
                    physical = (plmb or plmbh) and not prmb and not pspec and not pspech,
                    auto = auto23 == true,
                    manual_primary = manual_primary == true,
                }
                if physical_known133 then mod._physical_rmb_held=raw_rmb135;mod._physical_rmb_t=now end
                if smart then
                    local used23=_smart_melee_apply_input(input_cache, lookup, index, now, training_ctx, training_ws, true, phys23)
                    if auto23 and trigger23 then trigger23:executed(used23) end
                elseif not manual_primary then
                    _training_counter_parse(input_cache, lookup, index, now, training_ctx, training_ws)
                end
            end
            return
        end

        local ctx = _local_player_ctx()
        if not ctx then gauntlet_receipt50.retire_if_stale(nil,nil);retire_ranged_push25();clear_physical133();return end
        if self._player and self._player.player_unit ~= ctx.unit then return end
        if mod._shivs_note_physical_look then
            mod._shivs_note_physical_look(input_cache, lookup, index, now)
        end
        _check_input_schema(lookup)
        -- HOTFIX140: read this fixed-frame's physical WASD BEFORE threat scan.
        -- Previously the scan could plan a lateral dodge using last frame's
        -- movement while the current frame had W held (a native forward veto).
        local sprint17=physical_known133 and (_cache_get(input_cache,lookup,'sprint',index)==true
            or _cache_get(input_cache,lookup,'sprinting',index)==true
            or _cache_get(input_cache,lookup,'sprint_pressed',index)==true)
        mod._sprint_unit17=sprint17 and ctx.unit or nil
        mod._sprint_t17=now
        if sprint17 then
            -- R11 5: keep a verified melee sprint exit (bounded by its own
            -- deadline, epoch and owner). The held key is the approach.
            mod._smart_melee_aim_source33=nil
            if mod._sd_block_watch or mod._auto_block_required or now<(mod._block_hold_until or 0) then
                _sd_cancel_watch146(now,'physical-sprint')
                mod._sd_bump("sprint_released_synthetic_guard17")
            end
            if mod._pending_block_unit then _clear_block_reservation() end
            if mod._auto_push_request and mod._auto_push_kind=="melee" then _clear_auto_push() end
            mod._parry_request=false
        end
        local raw_axes138 = mod._sd_dodge_axes138.read(input_cache, lookup, index)
        if raw_axes138 then
            mod._move_input, mod._move_input_t = raw_axes138, now
        else
            mod._move_input, mod._move_input_t = nil, -100
        end
        _scan(now, false)
        mod._sd_sprint_restore_r15(ctx,input_cache,lookup,index,now)
        mod._sd_disabler_move_block_r15(ctx,input_cache,lookup,index,now,self._pack_unpack_action_to_network_type_index)
        local ws = _weapon_state(ctx)
        if not ws or ws.slot==nil or ws.slot=='none' then
            gauntlet_receipt50.retire_if_stale(ctx,nil)
            retire_ranged_push25()
            if mod._smart_melee_charge_lock or mod._smart_melee_request21
                or mod._smart_melee_chain_tx146 or mod._smart_melee_special_post
                or mod._sms_input_claim_next6 then
                _advance_intent_epoch('melee-equipment-slot-lost')
                mod._smart_melee_request21=nil
                if trigger23 then trigger23:reset('equipment-slot-lost') end
            end
            clear_physical133()
            return
        end
        settlement.ctx,settlement.ws=ctx,ws
        ws.reload_protected19=not mod.smart_api or mod.smart_api:reload_protection19(ctx.unit,input_cache,lookup,index)
        gauntlet_receipt50.retire_if_stale(ctx,ws)
        if mod._ranged_push_request then settle_forced_ranged_push25(now,ctx,ws,self) end
        if mod._sd_shotgun_observe135 then mod._sd_shotgun_observe135(ctx,ws,now,physical_special or physical_special_hold,
            physical_lmb or physical_lmb_hold or physical_rmb or physical_rmb_pressed) end
        if mod._sms.special_pending136 and mod._sms.special_pending136() then
            if raw_rmb135~=false or physical_special or physical_special_hold or not physical_known133
                or _is_hard_user_override(input_cache,lookup,index) then
                mod._sms.cancel_special_post135('physical-or-ui-owner',false)
            else
                if mod._smart_melee_special_post then mod._sms.special_post_policy(ws,now) end
                if mod._smart_melee_direct_pending146 then mod._sms.direct_post146(ws,now) end
                if mod._smart_melee_shock_pending137 then mod._sms.shock_direct_post137(ws,now) end
            end
        end
        if not ws.melee then mod._smart_melee_rmb_mode=false;mod._smart_melee_aim_source33=nil end
        mod._smart_melee_sprint_ctx_next6={unit=ctx.unit,
            template=ws.template,slot=ws.slot,epoch=mod._intent_epoch or 0,at=now}
        mod._sg_prepare_block_profile(ctx, ws, now)
        -- Retire a proven obsolete normal guard before abilities and melee admission.
        if mod._sd_expire_reservation_r7 then mod._sd_expire_reservation_r7(now,ctx,ws) end
        if mod._sd_block_watch then
            _sd_block_runtime_tick(now,ctx,ws,true)
            _sd_guard_release_tick(now,ctx,ws)
        end
        local native_manual103=manual_melee103(now,ctx,ws,
            physical_lmb or physical_lmb_hold or raw_lmb_release138==true,
            physical_special or physical_special_hold or raw_special_release138==true,
            not physical_known133 or raw_rmb135~=false or raw_rmb_pressed138~=false
                or mod._med_tx or ws.melee and _is_hard_user_override(input_cache,lookup,index))
        -- Physical primary/special takeover of this mod's defensive owner.
        -- Native RMB remains untouched, and native action restrictions still
        -- decide when a slow weapon can actually attack. No synthetic attack.
        if ws.melee and physical_known133 and raw_rmb135==false and raw_rmb_pressed138==false
            and (native_manual103 or physical_lmb or physical_lmb_hold or physical_special or physical_special_hold
                or raw_lmb_release138==true or raw_special_release138==true)
            and (native_manual103 or mod._auto_block_required or mod._auto_block_active or mod._sd_block_watch
                or mod._pending_block_unit or now<(mod._block_hold_until or 0)
                or _is_block_action_name(ws.action_name) or mod._auto_push_request or mod._pending_push
                or mod._parry_request or now<(mod._v47_block_veto134 or 0)
                or now<(mod._v47_pending_veto134 or 0)
                or (now<(mod._input_veto_until or 0) and now>=(mod._v47_hard_veto_until or 0)))
            and not mod._med_tx then
            -- Native guard may still be active after the synthetic flags
            -- expired. Do not reacquire defense on the next held manual frame.
            _sd_cancel_watch146(now,'physical-melee-or-special-takeover99')
            _clear_block_reservation()
            _clear_auto_push()
            _cancel_pending('physical-defense-takeover99')
            mod._parry_request=false
            mod._parry_target146=nil;mod._parry_template146=nil;mod._parry_source146=nil
            mod._smart_melee_rmb_mode=false;mod._smart_melee_manual_guard_latch=false
            mod._smart_melee_aim_source33=nil
            if trigger23 and (trigger23.active or trigger23.previous or trigger23.offensive_scope16) then
                trigger23:reset('physical-defense-takeover97')
            end
            return
        end
        -- V4.3.44 fixed-frame block reservation. If a rapid LMB chain temporarily prevents block
        -- but the live chain says block will become legal before a proven impact, the arbiter
        -- reserves that one hit. The parser then arms RMB on the FIRST legal fixed frame instead of
        -- waiting up to another scan interval. No attack is queued/replayed and the reservation is
        -- discarded as soon as the threat disappears or the timing becomes unsafe.
        if ws.melee and mod._pending_block_unit and not physical_rmb
            and not mod._auto_block_required then
            local pending = mod._threat_cache and mod._threat_cache[mod._pending_block_unit] or nil
            if now >= (mod._pending_block_until or 0) or not pending or not pending.committed or not pending.intersects
                or not pending.tti or pending.tti <= 0 then
                _clear_block_reservation()
            else
                local tti_now = _remaining_defense_tti14617(pending,now)
                local pending_plan = mod._sd_high_confidence_auto_block(ctx, ws, pending)
                    and _block_plan(ctx, ws, pending, now) or nil
                if not tti_now or tti_now<=0 or not pending_plan or (pending_plan.wait or 0) + (pending_plan.lead or 0) >= tti_now then
                    _clear_block_reservation()
                else
                    local engage = _melee_engage_window(pending, pending_plan, false)
                    if pending_plan.ready and tti_now <= engage and now >= (mod._block_rearm_after or 0) then
                        if mod._sd_heuristic_block_gate_open(pending, now) then
                            mod._auto_block_required = true
                            mod._block_reason = pending
                            _arm_block_hold(now, pending, false, tti_now)
                        end
                        _clear_block_reservation()
                    elseif (pending_plan.wait or 0) > 0 then
                        _arm_input_veto(now, math.min(0.10, pending_plan.wait + 0.025),nil,"pending_block")
                    end
                end
            end
        end

        local defensive_input=mod._survival_input_due14617 and mod._survival_input_due14617(now)

        -- SmartAbilities runs before the older input owners, but only claims an actual
        -- synthetic edge/underhand hold. Manual input, UI, defense and existing owners win.
        if mod._sa_parse_input then
            local ok_sa, owned_sa = pcall(mod._sa_parse_input, input_cache, lookup, index, now, ctx, ws)
            if not ok_sa then
                if now - (mod._sa_error_t or -100) >= 5 then
                    mod:error("SmartAbilities 4.4.44 input error (ability canceled; native component compatibility): %s", tostring(owned_sa))
                    mod._sa_error_t = now
                end
                -- Fail closed: best-effort camera release, never mask the original
                -- exception with a second error from the recovery path.
                if mod._sa_release_view then pcall(mod._sa_release_view, nil, now) end
                mod._sa_tx, mod._sa_restore = nil, nil
                -- Avoid throwing the same exception every 0.22s during combat.
                mod._sa_next_scan = now + 3
                mod._sa_stats = mod._sa_stats or {}
                mod._sa_stats.errors = (mod._sa_stats.errors or 0) + 1
            elseif owned_sa then
                if mod.smart_learning then mod.smart_learning.core_owner_claim('SmartAbilities') end
                return
            end
        end

        -- AutoUseHPStimm protects the syringe weapon action, not locomotion. RMB/abilities/
        -- interact/non-weapon slots are suppressed, while dodge/jump/crouch/sprint remain native.
        -- Only a deliberate manual WEAPON selection (1/2, quick-wield or wheel) is a player cancel.
        -- Any cancellation caused by Darktide's own state machine is classified as forced/native
        -- and is retried only after a fresh safe window.
        if mod._med_tx then
            local manual_wield, manual_name = _auto_med_manual_weapon_override(input_cache, lookup, index)
            if manual_wield then
                mod._auto_med_user_cancel(now, manual_name)
                -- Fall through: the existing hard-override path below will preserve the player's
                -- real wield selection and clear stale SmartDefense ownership.
            elseif ws.reload_protected19 then
                -- Do not suppress raw keys or emit a pocketable/return edge.
                -- Retire only a not-yet-committed injection; observers continue.
                mod._auto_med_defer_reload19(now,ws.reloading==true)
                _auto_med_note_player_activity(input_cache,lookup,index,now)
            elseif defensive_input or (mod._med_tx and (mod._med_tx.return_paused or mod._med_tx.reload_retired20)) then
                -- Defense owns this frame. The normal observer can still
                -- confirm a dose, and restoration resumes when inputs are safe.
                _auto_med_note_player_activity(input_cache, lookup, index, now)
            else
                _auto_med_suppress_competing_inputs(input_cache, lookup, index)
                mod._auto_med_apply_input(input_cache, lookup, index, now, ctx)
                if mod.smart_learning then mod.smart_learning.core_owner_claim('SmartSupportMed') end
                return
            end
        else
            -- Require a short quiet period before a NEW transaction. Holding LMB/RMB/ADS, reload,
            -- abilities, interact or dodge therefore postpones auto-heal instead of being forcibly
            -- released/overwritten.
            _auto_med_note_player_activity(input_cache, lookup, index, now)
        end

        -- V4.4 Smart Consumables / Reload Guard share the same fixed-frame parser. An active
        -- crate/stimm transaction may own this frame; otherwise this call is observation-only.
        if mod._v44_parse_input and not defensive_input then
            local ok_v, owned = pcall(mod._v44_parse_input, input_cache, lookup, index, now)
            if not ok_v then
                mod:error("SmartCombatCore input arbitration error: %s", tostring(owned))
            elseif owned then
                if mod.smart_learning then mod.smart_learning.core_owner_claim('SmartSupportTransaction') end
                return
            end
        end

        -- Support may have emitted a qualified Doctrine reload after the
        -- first snapshot. Recheck before any subsequent automatic writer.
        ws.reload_protected19=not mod.smart_api or mod.smart_api:reload_protection19(ctx.unit,input_cache,lookup,index)

        -- During Chat/UI Guard, ordinary input has already been neutralized in InputService._get.
        -- A transaction that had already committed to AutoUseHPStimm above is allowed to finish;
        -- preserve proven melee BLOCK and retain an owned special hold until
        -- native cancellation is permitted outside the UI guard.
        if mod._sg_ui_guard_active() then
            preserve_manual_cancel25(now,ctx,ws,self,input_cache,lookup,index,false)
            if ws.melee and mod._auto_block_required and not sprint17 then
                if _cache_set(input_cache, lookup, "action_two_hold", index, true) then
                    _mark_injection("chat-block")
                    local watch=mod._sd_block_watch
                    if watch and not watch.sent_t then
                        watch.sent_t=now
                        mod._sms_defense_input_requested146(now,ctx,ws)
                    end
                end
                if not mod._auto_block_active and lookup.action_two_pressed then
                    _cache_set(input_cache, lookup, "action_two_pressed", index, true)
                    mod._sg_arm_block_sample(now, ctx, ws, mod._block_reason)
                end
                if lookup.action_two_release then _cache_set(input_cache, lookup, "action_two_release", index, false) end
                if lookup.action_two_released then _cache_set(input_cache, lookup, "action_two_released", index, false) end
                if not mod._auto_block_active then mod._auto_block_started_t = now end
                mod._auto_block_active = true
            else
                mod._auto_block_active = false
                mod._auto_block_started_t = 0
            end
            return
        end

        local hard_override, hard_name = _is_hard_user_override(input_cache, lookup, index)
        local cached_dodge = _cache_get(input_cache, lookup, "dodge", index) == true
        local physical_dodge = cached_dodge and not own_get_dodge
        if physical_dodge then mod._sd_bump("manual_dodge_seen") end
        -- R11 3: on a melee weapon a physical dodge is movement only. Native
        -- keeps the weapon action and its combo running (dodging calls
        -- update_weapon_actions; ActionHandler._validate_action has no state
        -- gate), so the automatic offense keeps its plan, epoch and owned hold.
        -- The player's dodge still replaces automatic defense for 0.12 s (below):
        -- our dodge, parry, push and pending block reservation are dropped; an
        -- automatic block already held stays (native blocks during a dodge).
        local dodge_only_r11=physical_dodge and not hard_override and ws.melee==true
        if dodge_only_r11 then
            mod._manual_dodge_until_r11=now+0.12
            _sd_cancel_watch146(now,'manual-dodge')
            mod._sd_bump("manual_dodge_offense_kept_r11")
        end
        if now<(mod._manual_dodge_until_r11 or 0) and ws.melee==true then
            _clear_block_reservation()
            if mod._dodge_request then
                mod._sd_settle_dodge_cooldown141(now,false)
                mod._dodge_request,mod._dodge_request_hard=false,false
                mod._dodge_move_override,mod._dodge_force_move=nil,false
                mod._dodge_move_until,mod._dodge_get_injected_until=0,-100
            end
            mod._parry_request=false
            _clear_auto_push()
            _cancel_pending("manual-dodge")
        end
        if not dodge_only_r11 and (hard_override or physical_dodge) then
            local cancelling25=not physical_extra25 and _cancel_ranged_push25(now,ctx,ws,self)
            if mod._shivs_cancel then mod._shivs_cancel("manual-override", true, now) end
            _advance_intent_epoch(hard_name or "manual-dodge")
            mod._hard_override_until = now + 0.12
            _sd_cancel_watch146(now,'hard-manual-takeover')
            _clear_block_reservation()
            if physical_dodge and mod._dodge_request then
                mod._sd_settle_dodge_cooldown141(now,false)
                mod._dodge_request,mod._dodge_request_hard=false,false
                mod._dodge_move_override,mod._dodge_force_move=nil,false
                mod._dodge_move_until,mod._dodge_get_injected_until=0,-100
            end
            mod._parry_request = false
            _clear_auto_push()
            if cancelling25 and mod._ranged_push_context25==cancelling25 then
                cancelling25.epoch=mod._intent_epoch or 0
                preserve_manual_cancel25(now,ctx,ws,self,input_cache,lookup,index,false)
            else
                retire_ranged_push25()
            end
            mod._shotgun_special_request = false
            mod._shotgun_special_unit = nil
            mod._shotgun_special_action = nil
            mod._shotgun_special_template = nil
            mod._shotgun_special_reason = nil
            mod._shotgun_special_normal_hits = nil
            mod._dodge_move_override = nil
            mod._dodge_force_move = false
            mod._smart_melee_rmb_mode = false
            mod._smart_melee_target_unit = nil
            mod._smart_melee_aim_action = nil
            mod._smart_melee_aim_max_distance = nil
            mod._smart_melee_plan = nil
            mod._smart_melee_plan_signature = nil
            mod._smart_melee_special_hold_until = 0
            mod._smart_melee_special_hold_action = nil
            if mod._sms.cancel_special_post135 then mod._sms.cancel_special_post135('hard-manual-override',false)
            else mod._smart_melee_special_post=nil end
            mod._smart_melee_direct_pending146=nil
            mod._smart_melee_force_normal_attack = false
            mod._smart_melee_force_normal_template = nil
            _cancel_pending(hard_name or "manual-dodge")
            return
        end
        if now < (mod._hard_override_until or 0) then
            preserve_manual_cancel25(now,ctx,ws,self,input_cache,lookup,index,physical_extra25)
            return
        end
        if mod._ranged_push_request and (physical_extra25 or physical_lmb or physical_lmb_hold
            or physical_rmb or physical_rmb_pressed
            or _cache_get(input_cache,lookup,'grenade_ability_hold',index)==true
            or _cache_get(input_cache,lookup,'combat_ability_hold',index)==true) then
            if preserve_manual_cancel25(now,ctx,ws,self,input_cache,lookup,index,physical_extra25) then return end
        end

        -- Native movement can already have acknowledged the previous dodge.
        -- Settle its request before the melee owner checks for defense input.
        if mod._sd_observe_dodge_motion18 and mod._sd_observe_dodge_motion18(now,ctx)
            and own_get_dodge then
            _cache_set(input_cache,lookup,'dodge',index,false)
        end

        if physical_special then
            local tn=tostring(ws and (ws.template_name or (ws.template and ws.template.name)) or '')
            if ws and ws.ranged and tn:find('shotgun',1,true) then
                mod._sd_bump('special61_shotgun_pre_core_edge')
            elseif ws and ws.melee and tn:find('powermaul',1,true) then
                mod._sd_bump('special61_maul_pre_core_edge')
            end
        end
        -- v4.5.36: on ANY melee weapon physical RMB is a native, continuous manual BLOCK.
        -- Hold LMB without RMB to engage the Smart Melee offense planner. Persistent old
        -- smart_melee_rmb_combo=true settings are ignored, so migration needs no user action.
        local was_smart_rmb_mode = mod._smart_melee_rmb_mode == true
        if not physical_rmb then mod._smart_melee_manual_guard_latch = false end
        if ws.melee and physical_rmb and was_smart_rmb_mode and physical_lmb_hold then
            -- A player holding Smart LMB who presses RMB is REQUESTING DEFENSE, not push.
            -- Suppress the old held LMB until it is physically released. An intentional
            -- subsequent RMB+fresh-LMB press still produces a normal native push.
            mod._smart_melee_manual_guard_latch = true
        end
        if mod._smart_melee_manual_guard_latch then
            if not physical_lmb and not physical_lmb_hold then
                mod._smart_melee_manual_guard_latch = false
            else
                for _,key in ipairs({"action_one_pressed", "action_one_hold"}) do
                    if lookup[key] then _cache_set(input_cache, lookup, key, index, false) end
                end
                physical_lmb,physical_lmb_hold=false,false
            end
        end
        -- Keep the raw physical sample published before guard-latch arbitration.
        local phys23={known137=physical_known133 and type(raw_rmb135)=='boolean'
                and type(raw_lmb135)=='boolean' and type(raw_lmb_hold135)=='boolean'
                        and type(raw_lmb_release138)=='boolean' and type(raw_special_release138)=='boolean'
                        and type(raw_rmb_pressed138)=='boolean' and type(raw_special138)=='boolean'
                        and type(raw_special_hold138)=='boolean' and type(raw_hard138)=='boolean',
            lmb=raw_lmb135,lmb_hold=raw_lmb_hold135,rmb=raw_rmb135,
            hard=raw_hard138,sprint_r11=raw_sprint_r11==true,
            lmb_release=raw_lmb_release138,primary_release143=primary_release143,primary_alias143=primary_alias143,
            special_release=raw_special_release138,
            rmb_pressed=raw_rmb_pressed138,special=raw_special138,special_hold=raw_special_hold138}
        -- Publish THIS callback's physical guard before the shared protection
        -- and reservation policies read it, not after trigger admission.
        -- Same observation already published before scan and owner arbitration.
        local auto23=trigger23 and trigger23:request(ctx,ws,now,phys23,input_service,false)
        local wait_scope16=trigger23 and trigger23.offensive_scope16
        local manual_primary=trigger23 and trigger23.manual_primary_passthrough18
        if trigger23 and not auto23 then trigger23:cancel_if_owned(ctx,ws,now,phys23,input_cache,lookup,index) end
        local smart_rmb_mode = ws.melee and _opt("smart_melee_lmb_combo", true)
            and not manual_primary and (auto23 or not wait_scope16 and (physical_lmb or physical_lmb_hold)) and not physical_rmb
            and not physical_special and not physical_special_hold
        mod._smart_melee_rmb_mode = smart_rmb_mode  -- legacy field read by SmartAiming
        -- HOTFIX33: same authenticated local player's raw mouse sample as Core's
        -- attack planner; this metadata never injects, changes or replays an input.
        mod._smart_melee_aim_source33 = {
            unit = ctx.unit, t = now, allowed = smart_rmb_mode == true,
            physical = (physical_lmb or physical_lmb_hold) and not physical_rmb
                and not physical_special and not physical_special_hold,
            auto = auto23 == true,
            manual_primary = manual_primary == true,
        }
        if was_smart_rmb_mode and not smart_rmb_mode then
            local transient=not physical_rmb and not physical_special and not physical_special_hold and not phys23.hard
            local keep=mod._sms.cancel_special_post135 and mod._sms.cancel_special_post135('mode-ended',transient)
            if not keep then
                mod._smart_melee_special_post=nil
                mod._smart_melee_direct_pending146=nil
            end
            if not (transient and mod._physical_rmb_held==false and mod._smart_melee_force_normal_template) then
                mod._smart_melee_force_normal_attack = false
                mod._smart_melee_force_normal_template = nil
            end
            if not (mod._sms.relinquish_charge138 and mod._sms.relinquish_charge138(ctx,ws,now,'mode-ended')) then
                mod._smart_melee_charge_lock=nil
            end
        end
        if smart_rmb_mode and not mod._auto_block_required
            and now >= (mod._block_hold_until or 0) then
            _smart_melee_release_block(input_cache, lookup, index, ws, now)
        end

        if physical_rmb_pressed and ws.melee then
            mod._sg_manual_rmb_seen_count = (tonumber(mod._sg_manual_rmb_seen_count) or 0) + 1
            if mod._sg_manual_rmb_seen_count == 1 then
                mod:info("SMARTGUARD MANUAL-RMB native-block-priority=ON smart-melee-trigger=LMB")
            end
        end

        -- V4.3.24 passive manual BLOCK learning. A real RMB press is observed only; SmartGuard
        -- does not alter it. One continuous hold yields exactly one sample at the press edge.
        -- Push/heavy/special/UI/Med-Stimm situations are excluded so only clean block transitions
        -- can teach the persistent weapon/build profile.
        local manual_block_wait = nil
        if ws.melee and ws.action_name ~= "action_block" then
            manual_block_wait = _chain_wait(ws, "block", now, "action_block")
            if manual_block_wait == nil then
                local actions = ws.template and ws.template.actions
                local current = ws.action_name and actions and actions[ws.action_name] or nil
                if current == nil and actions and actions.action_block then manual_block_wait = 0 end
            end
        end
        local manual_block_chain_ready = manual_block_wait ~= nil
            and manual_block_wait <= _fixed_step() * 0.75 + 0.005
        if physical_rmb_pressed and ws.melee and not smart_rmb_mode and ws.action_name ~= "action_block" and manual_block_chain_ready
            and not physical_lmb and not physical_lmb_hold and not physical_special and not physical_special_hold
            and not mod._auto_push_request and not mod._parry_request and not mod._med_tx then
            mod._sg_arm_block_sample(now, ctx, ws, nil, "manual")
        end

        -- Panic ownership is intentionally tiny and threat-driven. While active, stop a normal
        -- attack/heavy-hold from winning the parser race against block/parry/dodge/F. A real
        -- physical RMB+LMB push is left alone and goes through the push-safety policy below.
        if ws.melee and _opt("protect_manual_attack", true) and now < (mod._input_veto_until or 0) and not physical_rmb then
            if lookup.action_one_pressed then _cache_set(input_cache, lookup, "action_one_pressed", index, false) end
            if lookup.action_one_hold then _cache_set(input_cache, lookup, "action_one_hold", index, false) end
            physical_lmb = false
            physical_lmb_hold = false
        end

        -- A new conscious combat decision invalidates an older deferred push. RMB+LMB is
        -- handled separately below because it is itself a new push intent and may replace the
        -- single pending slot. A normal LMB or manual weapon special must never allow an old
        -- push to reappear one frame later.
        local defer_manual143=physical_lmb and not physical_rmb and (auto23==true or wait_scope16~=nil)
        if physical_lmb and not physical_rmb and not defer_manual143 then
            _advance_intent_epoch("manual-attack")
            _cancel_pending("manual-attack")
        elseif physical_special or physical_special_hold then
            _advance_intent_epoch("manual-weapon-special")
            _cancel_pending("manual-weapon-special")
        end

        if physical_lmb and not physical_rmb and ws.melee
            and not (physical_known133 and raw_rmb135==false and raw_rmb_pressed138==false and not mod._med_tx) then
            local rec = mod._summary and mod._summary.melee
            if _manual_attack_would_break_defense(ctx, ws, rec, now) then
                _cache_set(input_cache, lookup, "action_one_pressed", index, false)
                local bp = _block_plan(ctx, ws, rec, now)
                if bp and bp.ready and not bp.too_late then
                    mod._auto_block_required = true
                    mod._block_reason = rec
                    if not mod._sd_block_watch and now >= (mod._block_rearm_after or 0) then
                        _arm_block_hold(now,rec,false,_remaining_defense_tti14617(rec,now))
                    end
                end
                _dbg("manual attack veto: proven impact would beat next block window")
                physical_lmb = false
            end
        end

        -- V4.5.36 LMB Smart Melee. Explicit RMB always wins; automatic defense
        -- preempts speculative attacks and the planner fills only safe offensive gaps.
        -- SmartMelee Dual Shivs special throw: the single Core input owner.
        -- Invoke only after user overrides and safety vetoes, before the normal combo planner.
        if mod._shivs_parse_input then
            local ok_shivs, owned = pcall(mod._shivs_parse_input, input_cache, lookup, index,
                now, ctx, ws, physical_rmb, physical_lmb, physical_lmb_hold,
                physical_special, physical_special_hold)
            if not ok_shivs then
                if now - (mod._shivs_input_error_t or -100) >= 5 then
                    mod:error("SMARTMELEE SHIVS input error: %s", tostring(owned))
                    mod._shivs_input_error_t = now
                end
                if mod._shivs_cancel then mod._shivs_cancel("input-error", false, now) end
            elseif owned then
                if defer_manual143 and physical_lmb and not wait_scope16 then
                    _advance_intent_epoch("manual-attack")
                    _cancel_pending("manual-attack")
                end
                return
            end
        end
        if smart_rmb_mode then
            local used23=_smart_melee_apply_input(input_cache, lookup, index, now, ctx, ws, false, phys23)
            if auto23 and trigger23 then trigger23:executed(used23) end
        end
        local input_scope143=trigger23 and trigger23.frame_scope140
        if input_scope143 and input_scope143.cache==input_cache and input_scope143.index==index
            and input_scope143.rollback_unconfirmed143==trigger23.frame139 then
            _advance_intent_epoch('melee-input-rollback-unconfirmed')
            _cancel_pending('melee-input-rollback-unconfirmed')
        elseif input_scope143 and input_scope143.write_rolled_back16==trigger23.frame139 then
            -- Do not attempt a second offensive batch after an actual write
            -- failure, even when the original physical cache was restored.
            if defer_manual143 and physical_lmb then
                _advance_intent_epoch('manual-attack')
                _cancel_pending('manual-attack')
            end
        elseif wait_scope16 then
            local claim=mod._sms_input_claim_next6
            local admitted=claim and claim.cache==input_cache and claim.index==index
                and trigger23 and claim.frame139==trigger23.frame139
                and claim.primary_admission143~=nil
            if not admitted then
                -- An authorized automatic WAIT has no native admission receipt.
                -- Neutralize only this frame's authenticated offensive sample,
                -- through the existing atomic batch and exact generation guard.
                local settled=mod.smartmelee_input_batch_next6(input_cache,lookup,index,ws,
                    {{key='action_one_pressed',value=false}},now,
                    {ctx=ctx,epoch=wait_scope16.epoch143,template=ws.template,
                        slot=ws.slot,offensive_wait16=true})
                if not settled and physical_lmb and _cache_get(input_cache,lookup,'action_one_pressed',index)==true then
                    _advance_intent_epoch("manual-attack")
                    _cancel_pending("manual-attack")
                end
            end
        elseif defer_manual143 and physical_lmb and _cache_get(input_cache,lookup,'action_one_pressed',index)==true then
            _advance_intent_epoch("manual-attack")
            _cancel_pending("manual-attack")
        end

        -- Automatic melee push never switches weapons. Hound remains PUSH-first; V4.4.21 also
        -- allows an ordinary-horde push when the arbiter proved at least two bodies are currently
        -- neutralizable in the real push cone. V4.5.21 adds a generic runtime block-counter lane:
        -- manual RMB may repeat push/push-attack; a SmartDefense block pulse gets at most one
        -- proven direct damaging counter. This lane never starts RMB for offense.
        if mod._auto_push_request and ws.melee then
            local age = now - (mod._auto_push_request_t or 0)
            local rec = mod._auto_push_rec or (mod._auto_push_unit and mod._threat_cache[mod._auto_push_unit] or nil)
            local kind = mod._auto_push_kind or "hound"

            if kind == "counter" then
                local source = mod._auto_push_source
                local stage = mod._auto_push_stage or "push"
                local mode = mod._auto_push_mode or "push_only"
                local follow_action = mod._auto_push_follow_action
                local current = _current_action_settings(ws)
                local current_is_push = current and current.kind == "push"
                local target_alive = rec and rec.unit and HEALTH_ALIVE[rec.unit]

                -- Any higher-priority defensive transaction wins. Countering is opportunistic;
                -- it may never mask dodge/parry/Voltaic in this callback.
                if mod._dodge_request or mod._parry_request or mod._voltaic_request then
                    _clear_auto_push()
                elseif stage == "push" then
                    -- Absolute invariant: offense starts only from an already-active block.
                    -- Manual source requires physical RMB right now. SMART source requires the
                    -- already-existing defensive pulse; this code never emits action_two_pressed.
                    local block_source_valid = _is_block_action_name(ws.action_name)
                        and ((source == "manual" and physical_rmb)
                            or (source == "smart" and mod._auto_block_required == true
                                and now < (mod._block_hold_until or 0)))
                    local profile = block_source_valid and _melee_counter_profile(ws, now) or nil
                    local profile_matches = profile and profile.mode == mode
                        and (mode ~= "push_attack" or follow_action == profile.action_name)
                    local valid = age <= 0.32 and target_alive and profile_matches
                        and _melee_counter_target_visible(ctx, profile.timing, rec, now)
                        and _melee_counter_safe(ctx, ws, rec, profile, now, false)
                    if source == "smart" and tonumber(mod._melee_counter_smart_pulse_id) == tonumber(mod._block_pulse_id) then
                        valid = false
                    end
                    if not valid then
                        _clear_auto_push()
                    else
                        if source == "smart" and lookup.action_two_hold then
                            _cache_set(input_cache, lookup, "action_two_hold", index, true)
                        end
                        local pressed = lookup.action_one_pressed
                            and _cache_set(input_cache, lookup, "action_one_pressed", index, true)
                        -- Only a PROVEN direct damaging follow-up receives held LMB. Push-only
                        -- weapons get one press edge, so we cannot accidentally invent an unknown
                        -- multi-step combo.
                        if mode == "push_attack" and source == "manual" and lookup.action_one_hold then
                            _cache_set(input_cache, lookup, "action_one_hold", index, true)
                        elseif mode == "push_attack" and source == "smart" and lookup.action_one_hold then
                            _cache_set(input_cache, lookup, "action_one_hold", index, false)
                        end
                        if pressed then
                            _mark_injection("melee-counter-push")
                            if source == "smart" then
                                mod._melee_counter_smart_pulse_id = tonumber(mod._block_pulse_id) or -1
                                local hold = (profile.follow_wait or 0) + (profile.reblock_wait or 0)
                                    + CFG.MELEE_COUNTER_REBLOCK_MARGIN + CFG.MELEE_COUNTER_SMART_POST_HOLD
                                mod._block_hold_until = math.max(mod._block_hold_until or 0, now + hold)
                                mod._block_rearm_after = math.max(mod._block_rearm_after or 0,
                                    (mod._block_hold_until or now) + math.max(CFG.BLOCK_REARM_GAP, _fixed_step() * 0.75))
                            end
                            if mode == "push_attack" then
                                _set_melee_counter_aim_hint(rec.unit, follow_action,
                                    now + CFG.MELEE_COUNTER_FOLLOW_TTL + 0.45, profile.aim_max_distance)
                            end
                        end
                        mod._auto_push_stage = mode == "push_attack" and "await-push" or "await-push-only"
                        mod._auto_push_stage_t = now
                        mod._auto_push_armed_t = now
                        mod._pending_push = nil
                        return
                    end
                elseif stage == "await-push-only" then
                    if current_is_push then
                        mod._auto_push_done_unit = rec and rec.unit or nil
                        mod._auto_push_done_until = now + CFG.MELEE_COUNTER_POST_LOCK
                        mod._auto_push_next_t = now + CFG.MELEE_COUNTER_POST_LOCK
                        _clear_auto_push()
                        return
                    elseif now - (mod._auto_push_stage_t or now) <= mod._sd_melee_counter_await_ttl(source) then
                        if source == "manual" and not physical_rmb then
                            _clear_auto_push()
                        elseif source == "smart" and (not mod._auto_block_required
                            or now >= (mod._block_hold_until or 0)) then
                            _clear_auto_push()
                        else
                            if source == "smart" and _is_block_action_name(ws.action_name)
                                and lookup.action_two_hold then
                                _cache_set(input_cache, lookup, "action_two_hold", index, true)
                            end
                            return
                        end
                    else
                        _clear_auto_push()
                    end
                elseif stage == "await-push" then
                    if follow_action and ws.action_name == follow_action then
                        _mark_injection("melee-counter-attack")
                        mod._auto_push_done_unit = rec and rec.unit or nil
                        mod._auto_push_done_until = now + CFG.MELEE_COUNTER_POST_LOCK
                        mod._auto_push_next_t = now + CFG.MELEE_COUNTER_POST_LOCK
                        _set_melee_counter_aim_hint(rec and rec.unit or nil, follow_action, now + 0.45)
                        _clear_auto_push(true)
                        return
                    elseif current_is_push then
                        mod._auto_push_stage = "follow"
                        mod._auto_push_stage_t = now
                        if source == "smart" and lookup.action_two_hold then
                            _cache_set(input_cache, lookup, "action_two_hold", index, true)
                        end
                        -- R11 8: native push_follow_up is a duration element from the push input;
                        -- one frame without LMB ends it. Decide once at push entry, then hold.
                        local reachable = mod._sms.follow_reachable(ws, follow_action, now)
                        mod._auto_push_follow_hold_r11 = reachable == true
                        if lookup.action_one_hold then
                            _cache_set(input_cache, lookup, "action_one_hold", index, reachable == true)
                        end
                        if not reachable then mod._sd_bump("melee_counter_follow_wait_retarget") end
                        return
                    elseif now - (mod._auto_push_stage_t or now) <= mod._sd_melee_counter_await_ttl(source) then
                        if source == "manual" and not physical_rmb then
                            _clear_auto_push()
                        elseif source == "smart" and (not mod._auto_block_required
                            or now >= (mod._block_hold_until or 0)) then
                            _clear_auto_push()
                        else
                            if source == "smart" and _is_block_action_name(ws.action_name)
                                and lookup.action_two_hold then
                                _cache_set(input_cache, lookup, "action_two_hold", index, true)
                            end
                            if lookup.action_one_hold then
                                _cache_set(input_cache, lookup, "action_one_hold", index,
                                    source == "manual" or mode == "push_attack")
                            end
                            return
                        end
                    else
                        _clear_auto_push()
                    end
                elseif stage == "follow" then
                    if follow_action and ws.action_name == follow_action then
                        _mark_injection("melee-counter-attack")
                        mod._auto_push_done_unit = rec and rec.unit or nil
                        mod._auto_push_done_until = now + CFG.MELEE_COUNTER_POST_LOCK
                        mod._auto_push_next_t = now + CFG.MELEE_COUNTER_POST_LOCK
                        _set_melee_counter_aim_hint(rec and rec.unit or nil, follow_action, now + 0.45)
                        _clear_auto_push(true)
                        return
                    elseif current_is_push and now - (mod._auto_push_stage_t or now) <= CFG.MELEE_COUNTER_FOLLOW_TTL then
                        if source == "smart" and lookup.action_two_hold then
                            _cache_set(input_cache, lookup, "action_two_hold", index, true)
                        end
                        local hold = mod._auto_push_follow_hold_r11 == true
                        if lookup.action_one_hold then
                            _cache_set(input_cache, lookup, "action_one_hold", index, hold)
                        end
                        if not hold then mod._sd_bump("melee_counter_follow_wait_retarget") end
                        return
                    else
                        _clear_auto_push()
                    end
                else
                    _clear_auto_push()
                end
            else
                local timing = _push_timing(ws)
                local burster_current27=true
                if kind=="burster" then
                    local bb27=rec and BLACKBOARDS and BLACKBOARDS[rec.unit]
                    local stagger27=bb27 and bb27.stagger
                    burster_current27=mod._burster_push_context_current27
                        and mod._burster_push_context_current27(ctx,ws,now)==true
                        and not physical_rmb and not physical_rmb_pressed
                        and not physical_special and not physical_special_hold
                        and lookup.action_two_hold~=nil and lookup.action_one_pressed~=nil
                        and not (stagger27 and (tonumber(stagger27.num_triggered_staggers) or 0)>0)
                    if burster_current27 and mod._sd_burster_commit27 then
                        burster_current27=mod._sd_burster_commit27(ctx,ws,rec,now,timing)==true
                    end
                end
                local family_valid = rec and rec.committed and (
                    (kind == "hound" and rec.family == "hound" and rec.target_me)
                    or (kind == "melee" and rec.family == "melee" and rec.is_horde == true)
                    or (kind == "burster" and rec.family == "burster" and rec.intersects
                        and rec.breed and rec.breed.always_stagger_on_melee_push == true
                        and not (mod._burster_push_attempted98 and mod._burster_push_attempted98[rec.unit])
                        and _burster_push_profile_proven97(timing))
                )
                local left=family_valid and _remaining_defense_tti14617(rec,now)
                local still_valid = burster_current27 and age>=0 and age<=0.24 and left and timing
                    and _target_in_push_cone(ctx, timing, rec.unit,
                        kind == "hound" and 1.2 or CFG.PUSH_MAX_TARGET_DISTANCE_EXTRA)
                    and (timing.start_wait or 0)+timing.damage_time+CFG.PUSH_SAFETY_MARGIN<left
                if not still_valid then
                    _clear_auto_push()
                    if kind=="burster" then mod._burster_push_context27=nil end
                else
                    -- NEXT27: exact native guard admission before the first
                    -- synthetic guard write. Existing active block needs only
                    -- its hold; the later push has its own independent check.
                    if kind=="burster" and ws.action_name~="action_block" then
                        local native27=mod._sms and mod._sms.action_timing
                        local fixed27=native27 and native27.fixed_time and native27.fixed_time(ws)
                        local ok27,allowed27=false,false
                        if fixed27 and native27.native_admission146 then
                            ok27,allowed27=pcall(native27.native_admission146,ws,ctx,
                                "block","action_block",fixed27,"action_two_hold")
                        end
                        if not ok27 or allowed27~=true then
                            _clear_auto_push();mod._burster_push_context27=nil
                            return
                        end
                    end
                    local guard_written27=_cache_set(input_cache, lookup, "action_two_hold", index, true)
                    if kind=="burster" and guard_written27~=true then
                        _clear_auto_push();mod._burster_push_context27=nil
                        return
                    end
                    if lookup.action_two_pressed and not physical_rmb and (mod._auto_push_armed_t or 0) <= 0 then
                        _cache_set(input_cache, lookup, "action_two_pressed", index, true)
                    end
                    if (mod._auto_push_armed_t or 0) <= 0 then
                        mod._auto_push_armed_t = now
                        return
                    end
                    local safety, _, _, benefits = _push_safety(ctx, ws, now)
                    timing = _push_timing(ws)
                    local chain_ready = timing and (timing.start_wait or 0) <= _fixed_step() * 0.85 + 0.006
                    local safety_valid = kind == "hound" and safety ~= "unsafe"
                        or kind == "melee" and safety == "beneficial"
                            and _push_benefit_count(benefits, "melee") >= CFG.MELEE_AUTO_PUSH_MIN_TARGETS
                        or kind == "burster" and safety ~= "unsafe"
                            and rec.intersects and _push_would_neutralize(ctx,timing,rec)
                    if now - mod._auto_push_armed_t >= 0.012 and chain_ready and safety_valid then
                        -- Structural chain timing is not ActionHandler admission:
                        -- native stamina/conditions may have changed this frame.
                        if kind=="burster" then
                            local native27=mod._sms and mod._sms.action_timing
                            local fixed27=native27 and native27.fixed_time and native27.fixed_time(ws)
                            local ok27,allowed27=false,false
                            if fixed27 and native27.native_admission146 then
                                ok27,allowed27=pcall(native27.native_admission146,ws,ctx,
                                    "push",timing.action_name,fixed27,"action_one_pressed")
                            end
                            if not ok27 or allowed27~=true then
                                _cache_set(input_cache,lookup,"action_two_hold",index,false)
                                _clear_auto_push();mod._burster_push_context27=nil
                                return
                            end
                        end
                        local injected=lookup.action_one_pressed
                            and _cache_set(input_cache, lookup, "action_one_pressed", index, true)
                        if injected then
                            _mark_injection(kind == "melee" and "melee-push"
                                or kind == "burster" and "burster-melee-push98" or "hound-push")
                            if kind == "burster" then
                                mod._burster_push_attempted98=mod._burster_push_attempted98
                                    or setmetatable({},{__mode="k"})
                                mod._burster_push_attempted98[rec.unit]=true
                                mod._sd_bump("burster_native_push_input98")
                                mod:info("SMARTDEFENSE BURSTER98 input-pulse-sent; native-stagger-not-yet-verified")
                                if mod._sd_burster_push_input27 then
                                    mod._sd_burster_push_input27(ctx,ws,rec,now,timing)
                                end
                            end
                        end
                        if kind=="burster" and not injected then
                            _cache_set(input_cache,lookup,"action_two_hold",index,false)
                        end
                        -- Do not record a burster push as sent when the fixed-frame input
                        -- was not actually modified. The parser may be missing this key.
                        if kind ~= "burster" or injected then
                            mod._auto_push_done_unit = rec.unit
                            mod._auto_push_done_until = now + 0.35
                        end
                        if kind == "melee" or kind == "burster" then
                            mod._auto_push_next_t = now + CFG.MELEE_AUTO_PUSH_POST_LOCK
                        end
                        _clear_auto_push()
                        if kind=="burster" then mod._burster_push_context27=nil end
                        mod._pending_push = nil
                        return
                    end
                    -- Keep only the protective block while another proven earlier melee hit owns
                    -- this tiny window; the arbiter may still abandon to F/dodge on the next scan.
                    return
                end
            end
        end

        -- Existing single special-input owner: verified shell, typed Needle toggle or
        -- exact dual-stub Twirl setup. Native parser admission and manual priority
        -- remain mandatory; no later shot is emitted here.
        local special_request30=mod._shotgun_special_request135
        if mod._shotgun_special_request and special_request30 and special_request30.kind
            and (ws.reload_protected19 or ws.reloading or not ws.ranged or not mod._sd_shotgun_scope135(ctx,ws)
                or physical_special or physical_special_hold) then
            mod._shotgun_special_request=false;mod._shotgun_special_request135=nil
        end
        if mod._shotgun_special_request and ws.ranged and not ws.reload_protected19 then
            local age = now - (mod._shotgun_special_request_t or 0)
            local settings, action_name, route = mod._sd_shotgun_special_loader(ws)
            local same_weapon = tostring(ws.template and ws.template.name or "") == tostring(mod._shotgun_special_template or "")
            local target_alive = mod._shotgun_special_unit and HEALTH_ALIVE[mod._shotgun_special_unit]
            local valid = age>=0 and age <= CFG.SHOTGUN_SPECIAL_REQUEST_TTL and settings and action_name == mod._shotgun_special_action
                and same_weapon and target_alive and mod._sd_ranged_reload_mode(ws) == "none"
                and mod._sd_shotgun_enabled135() and not mod._shotgun_special_tx135
                and mod._sd_shotgun_scope135(ctx,ws) and physical_known133 and raw_rmb135==false
                and raw_lmb135==false and raw_lmb_hold135==false
                and not (physical_rmb or physical_lmb or physical_lmb_hold or physical_special or physical_special_hold)
                and _cache_get(input_cache,lookup,'weapon_reload_pressed',index)==false
                and _cache_get(input_cache,lookup,'sprint',index)==false
                and _cache_get(input_cache,lookup,'sprinting',index)==false
            if valid then
                local value=mod._sd_shotgun_special_candidate(ctx,ws,now,true)
                valid=value and value.unit==mod._shotgun_special_unit and value.action_name==action_name
                if valid and route then
                    local request=mod._shotgun_special_request135
                    valid=value.route and value.route.kind==route.kind and request
                        and request.kind==route.kind and value.configuration==request.configuration
                        and value.mode==request.mode
                    if valid then route=value.route end
                end
            end
            if valid then
                local ude=_unit_data(ctx.unit)
                local sprint=ude and ude:read_component('sprint_character_state')
                valid=sprint and sprint.is_sprinting==false and sprint.is_sprint_jumping==false and not ws.reloading
                    and not mod._auto_block_required and not mod._dodge_request
                    and not mod._parry_request and not mod._med_tx
                local timing=mod._sms and mod._sms.action_timing
                if valid then
                    local legal=timing and timing.native_admission146(ws,ctx,route and route.key or 'special_action',action_name,
                        timing.fixed_time(ws,now),route and route.raw or 'weapon_extra_pressed')
                    valid=legal==true
                end
            end
            local special_raw=route and route.raw or 'weapon_extra_pressed'
            if valid and route then
                valid=_cache_get(input_cache,lookup,'weapon_extra_pressed',index)==false
                    and _cache_get(input_cache,lookup,'weapon_extra_hold',index)==false
            end
            if valid and lookup[special_raw] then
                local physical_special = _cache_get(input_cache, lookup, special_raw, index)
                if physical_special==false and _cache_set(input_cache, lookup, special_raw, index, true) then
                    mod._sd_shotgun_injected135(ctx,ws,now,settings,action_name,route)
                    _mark_injection(route and route.kind or 'shotgun-special')
                    mod._sd_bump("shotgun_special_injected")
                end
                mod._shotgun_special_request = false
                mod._shotgun_special_request135 = nil
                mod._shotgun_special_unit = nil
                mod._shotgun_special_action = nil
                mod._shotgun_special_template = nil
                mod._shotgun_special_reason = nil
                mod._shotgun_special_normal_hits = nil
                return
            elseif not valid then
                mod._shotgun_special_request = false
                mod._shotgun_special_request135 = nil
                mod._shotgun_special_unit = nil
                mod._shotgun_special_action = nil
                mod._shotgun_special_template = nil
                mod._shotgun_special_reason = nil
                mod._shotgun_special_normal_hits = nil
            end
        end

        -- NEXT25: one observation slot, through the existing optional Defense
        -- recorder. Input acceptance is never a native action/contact result.
        local observed25 = mod._ranged_push_observation25
        if observed25 then
            local clock25 = mod.smart_time
            local age25 = now - observed25.at
            local ext25 = ScriptUnit.has_extension(ctx.unit, "weapon_system")
            local threat25 = mod._threat_cache[observed25.unit]
            local same25 = age25 >= 0 and age25 <= CFG.RANGED_PUSH_REQUEST_TTL
                and observed25.player == ctx.unit and observed25.template == ws.template
                and observed25.slot == ws.slot and observed25.epoch == (mod._intent_epoch or 0)
                and ext25 and observed25.handler == ext25._action_handler
                and (observed25.scope49=="OFFENSIVE_CONTACT" or _ranged_push_attack_matches25(observed25,threat25))
                and not physical_lmb and not physical_lmb_hold and not physical_rmb
                and not physical_rmb_pressed and not physical_special and not physical_special_hold
                and (not clock25 or (observed25.generation == clock25:generation()
                    and observed25.simulation == clock25:simulation_generation()))
            if same25 and ws.action_name == observed25.action and type(ws.action_start_t) == "number"
                and ws.action_start_t >= observed25.input_fixed_t
                and finite_ranged_time25(ws.action_context_id146)
                and NetworkConstants and NetworkConstants.action_context_id
                and finite_ranged_time25(observed25.input_context25)
                and ws.action_context_id146==math.index_wrapper(observed25.input_context25+1,NetworkConstants.action_context_id.max)
                and ws.action_used_input146==observed25.input_raw25 then
                if observed25.scope49=="OFFENSIVE_CONTACT" then
                    mod._sd_bump(observed25.normal49 and observed25.normal49.direct143 and "sweep_contact_native_start143" or "gauntlet_contact_native_start49")
                else
                    mod._sd_trace23("NATIVE_DEFENSE_STARTED", threat25, "PUSH", "native-ranged-special-action-observed",
                        { core_input = "ACCEPTED" })
                end
                mod._ranged_push_observation25 = nil
            elseif not same25 then
                if observed25.scope49=="OFFENSIVE_CONTACT" then mod._sd_bump(observed25.normal49 and observed25.normal49.direct143 and "sweep_native_start_unobserved143" or "gauntlet_native_start_unobserved49")
                else mod._sd_trace23("UNKNOWN", mod._threat_cache[observed25.unit], "PUSH", "ranged-special-native-start-unobserved") end
                mod._ranged_push_observation25 = nil
            end
        end

        -- One existing Core owner executes an immediate native extra or its
        -- exact HOLD -> observed windup -> legal light-release sequence.
        if mod._ranged_push_request and ws.ranged and not ws.reload_protected19 then
            local age = now - (mod._ranged_push_request_t or 0)
            local rec = mod._ranged_push_unit and mod._threat_cache[mod._ranged_push_unit] or nil
            local request = mod._ranged_push_context25
            local offense=request and request.scope49=="OFFENSIVE_CONTACT"
            local left=not offense and _ranged_push_attack_current25(request,rec,now) or nil
            local clock = mod.smart_time
            local weapon_ext = ScriptUnit.has_extension(ctx.unit, "weapon_system")
            local hold_age = request and request.hold_main_t and now - request.hold_main_t
            local within_ttl = age >= 0 and age <= CFG.RANGED_PUSH_REQUEST_TTL
            if request and request.stage == "hold" then
                within_ttl = hold_age and hold_age >= 0 and type(request.hold_budget) == "number"
                    and hold_age <= request.hold_budget
            end
            local manual_handoff25 = physical_lmb or physical_lmb_hold or physical_rmb
                or physical_rmb_pressed or physical_special or physical_special_hold
                or _cache_get(input_cache, lookup, "grenade_ability_hold", index) == true
                or _cache_get(input_cache, lookup, "combat_ability_hold", index) == true
            local dodge_due25=mod._dodge_request and _dodge_request_window14615(now)
            -- NEXT25 CORE-B: the existing writer revalidates the exact request,
            -- current native branch and remaining threat clock. A new physical
            -- intent, weapon change, recovery or resimulation cannot replay it.
            local valid = within_ttl
                and request and request.player == ctx.unit and request.template == ws.template
                and request.slot == ws.slot and request.epoch == (mod._intent_epoch or 0)
                and (not request.hold_written25 or request.input_handler25 == self)
                and weapon_ext and request.handler == weapon_ext._action_handler
                and (not clock or (request.generation == clock:generation()
                    and request.simulation == clock:simulation_generation()))
                and request.stage ~= "cancel"
                and (offense and mod._sd_contact_safe49(now) or not offense and left) and (ranged_push_source_current25(request,ws) or request.stage=="hold"
                    and ranged_push_owned25(now,ctx,ws,self)~=nil)
                and not manual_handoff25 and not dodge_due25
            -- Cheap ownership/freshness vetoes precede native calls and rays.
            local timing = valid and _ranged_push_timing(ctx, ws, request)
            -- DEV27 22 / C01: the offer is evaluated under the same
            -- preconditions as before; a budget-deferred comparison during an
            -- owned HOLD keeps that HOLD (release waits), it is no cancel.
            local offer_ok27,hold_deferred27=false,false
            if valid and offense and timing and request.action == timing.action_name
                and (not clock or (request.generation == clock:generation()
                    and request.simulation == clock:simulation_generation())) then
                offer_ok27=mod._sd_contact_offer49(ctx,ws,now,request,timing)~=nil
                hold_deferred27=not offer_ok27 and request.stage=="hold" and mod._sd_contact_deferred49==true
            end
            valid = valid and timing and request.action == timing.action_name
                -- Reading fixed time can discover resimulation during preflight.
                and (not clock or (request.generation == clock:generation()
                    and request.simulation == clock:simulation_generation()))
                and (offense and offer_ok27
                    or not offense and _ranged_push_geometry25(ctx,timing,rec.unit)
                    and (timing.start_wait or 0)+timing.damage_time+CFG.PUSH_SAFETY_MARGIN<left
                    and (rec.family~="burster" or not mod._sd_burster_commit27
                        or mod._sd_burster_commit27(ctx,ws,rec,now,timing)==true))
            if valid and timing.native_started and not request.native_started then
                request.native_started = true
                request.native_start_t25 = ws.action_start_t
                request.native_context25 = ws.action_context_id146
                if offense then mod._sd_bump(request.normal49.direct143 and "bash_windup_start143" or "gauntlet_windup_native_start49")
                else mod._sd_trace23("NATIVE_DEFENSE_STARTED",rec,"PUSH","native-special-windup-observed",{core_input="ACCEPTED"}) end
            end
            -- Gauntlet starts with a single press, then a distinct native hold.
            -- No PRESS is replayed while waiting for the observed windup.
            if valid and offense and timing.route.hold_raw49 and request.stage~="hold" then
                valid=lookup[timing.route.hold_raw49] and input_cache[lookup[timing.route.hold_raw49]]
                    and lookup[timing.raw_input] and input_cache[lookup[timing.raw_input]]
            end
            -- After geometry, protection and optional value checks, re-read
            -- the exact owned windup and parser immediately before false HOLD.
            if valid and timing.release then
                valid=ranged_push_owned25(now,ctx,ws,self)==request
                    and type(mod._sd_ranged_release_current54)=="function"
                    and mod._sd_ranged_release_current54(ctx,ws,request,timing)==true
                    and (not clock or (request.generation==clock:generation()
                        and request.simulation==clock:simulation_generation()))
            elseif valid and request.stage~="hold" then
                valid=type(mod._sd_ranged_start_current54)=="function"
                    and mod._sd_ranged_start_current54(ctx,ws,request,timing)==true
                    and (not clock or (request.generation==clock:generation()
                        and request.simulation==clock:simulation_generation()))
            end
            if not valid and hold_deferred27 and lookup.weapon_extra_hold
                and (request.route.hold_raw49 or request.route.raw_input)=="weapon_extra_hold"
                and ranged_push_owned25(now,ctx,ws,self)==request
                and _cache_set(input_cache,lookup,"weapon_extra_hold",index,true) then
                _mark_injection("ranged-special-hold")
                mod._sd_bump(request.normal49 and request.normal49.direct143 and "bash_hold_deferred27" or "gauntlet_hold_deferred27")
                return
            end
            local written=valid and lookup[timing.raw_input]
                and _cache_set(input_cache,lookup,timing.raw_input,index,timing.raw_value)
            if written and offense and timing.route.hold_raw49 and request.stage~="hold" then
                _cache_set(input_cache,lookup,timing.route.hold_raw49,index,true)
            end
            if written then
                _mark_injection(timing.release and "ranged-special-release" or
                    (timing.route and timing.route.kind == "windup" and "ranged-special-hold") or "ranged-push")
                if timing.route and timing.route.kind == "windup" and not timing.release then
                    if request.stage ~= "hold" then
                        request.stage, request.hold_fixed_t = "hold", timing.fixed_t
                        request.hold_main_t, request.hold_budget = now, timing.hold_budget
                        request.hold_fixed_budget54=timing.hold_fixed_budget54
                        request.hold_written25 = true
                        request.input_handler25 = self
                        if offense then mod._sd_bump(request.normal49.direct143 and "bash_hold143" or "gauntlet_press_hold49")
                        else mod._sd_trace23("INPUT_ACCEPTED",rec,"PUSH","native-special-hold-input-accepted") end
                    end
                    return
                end
                local decision25 = not offense and mod._sd_trace23("INPUT_ACCEPTED", rec, "PUSH", timing.release and
                    (timing.route and timing.route.native_parser_duration_s and 'native-special-heavy-release-accepted'
                        or 'native-special-light-release-accepted') or 'native-ranged-push-input-accepted')
                if not offense and rec.family=="burster" and mod._sd_burster_push_input27 then
                    mod._sd_burster_push_input27(ctx,ws,rec,now,timing)
                end
                -- The recorder is opt-in; no extra native polling when disabled.
                if decision25 or offense then
                    request.at, request.input_fixed_t, request.unit = now, timing.fixed_t or
                        (mod._sms.action_timing and mod._sms.action_timing.fixed_time(ws)), offense and request.contact_unit49 or rec.unit
                    request.input_context25,request.input_raw25=ws.action_context_id146,timing.raw_input
                    if type(request.input_fixed_t) == "number" then mod._ranged_push_observation25 = request end
                    -- DEV27 funnel: input delivered, not a native start or damage.
                    if offense then mod._sd_bump(request.normal49 and request.normal49.direct143
                        and "sweep_contact_input143" or "gauntlet_contact_input49") end
                end
                retire_ranged_push25()
                return
            else
                local owned, owned_ext = ranged_push_owned25(now, ctx, ws, self)
                local native = owned and mod._sms and mod._sms.action_timing
                local fixed = native and native.fixed_time(ws)
                if owned and not physical_extra25 and lookup.weapon_extra_hold
                    and finite_ranged_time25(fixed) and fixed >= ws.action_start_t
                    and (not clock or (request.generation == clock:generation()
                        and request.simulation == clock:simulation_generation())) then
                    -- Native Extra release after the light window can be a heavy
                    -- attack. Cancel this observed OWN windup through native wield;
                    -- do not call a dropped HOLD a neutral cancel. This may leave
                    -- the actually equipped melee weapon wielded, with no auto-return.
                    if request.stage ~= "cancel" then
                        request.stage = "cancel"
                        request.native_start_t25 = ws.action_start_t
                        request.native_context25 = ws.action_context_id146
                        if offense then mod._sd_bump(request.normal49.direct143 and "bash_cancel143" or "gauntlet_cancel_native49")
                        else mod._sd_trace23("UNKNOWN", rec, "PUSH", "own-windup-needs-native-cancel") end
                    end
                    local held = _cache_set(input_cache, lookup, "weapon_extra_hold", index, true)
                    -- Automated dodge may cancel the native action. Let its
                    -- existing movement writer run while the old HOLD settles.
                    if manual_handoff25 then return end
                    if not dodge_due25 then
                        local melee = owned_ext._weapons and owned_ext._weapons.slot_primary
                        local template = melee and melee.weapon_template
                        local has_melee = false
                        for _, keyword in ipairs(template and template.keywords or {}) do
                            if keyword == "melee" then has_melee = true; break end
                        end
                        local cancel = ws.template.actions and ws.template.actions.action_unwield
                        if held and has_melee and cancel and cancel.kind == "unwield" and lookup.wield_1
                            and (not request.cancel_input_t25 or now - request.cancel_input_t25 >= CFG.RANGED_PUSH_REQUEST_TTL)
                            and native.native_admission146(ws, ctx, "wield", "action_unwield", fixed, "wield_1") == true
                            and _cache_set(input_cache, lookup, "wield_1", index, true) then
                            request.cancel_input_t25 = now
                            _mark_injection("ranged-special-native-cancel")
                            if not offense then mod._sd_trace23("INPUT_ACCEPTED", rec, "PUSH", "native-wield-cancel-requested") end
                        end
                        return
                    end
                else
                    if request and (request.stage == "hold" or request.stage == "cancel") then
                        -- Manual/Defense/context handoff is not a native cancel ACK.
                        local observed_cancel = request.stage == "cancel" and request.cancel_input_t25
                            and ws.action_name == "action_unwield" and ws.template == request.template
                            and weapon_ext and weapon_ext._action_handler == request.handler
                        -- DEV27 22: name the route family (held Autogun P3 bash vs Gauntlet).
                        local bash27=request.normal49 and request.normal49.direct143
                        if offense then mod._sd_bump(bash27 and (observed_cancel and "bash_cancel_observed143" or "bash_handoff_unqualified143")
                            or (observed_cancel and "gauntlet_cancel_observed49" or "gauntlet_handoff_unqualified49"))
                        else mod._sd_trace23("UNKNOWN", rec, "PUSH", observed_cancel and
                            "native-unwield-cancel-observed" or "owned-special-handoff-without-cancel-proof") end
                    end
                    retire_ranged_push25()
                end
            end
        elseif mod._ranged_push_request then
            retire_ranged_push25()
        end

        -- Real user push intent is defined narrowly: the user themselves physically holds RMB
        -- and physically presses LMB. An LMB pressed while only AUTO_BLOCK holds RMB is an attack
        -- intent, never a deferred push intent.
        if physical_rmb and physical_lmb and ws.melee then
            _advance_intent_epoch("manual-push")
            _cancel_pending("replaced-by-new-manual-push")
        end
        if physical_rmb and physical_lmb and ws.melee and _opt("push_safety_veto", true) then
            local safety, timing, cause, benefits = _push_safety(ctx, ws, now)
            if safety == "unsafe" then
                _cache_set(input_cache, lookup, "action_one_pressed", index, false)
                local has_benefit = benefits and next(benefits) ~= nil
                if _opt("deferred_push", true) and has_benefit then
                    _capture_push_intent(ctx, ws, now, benefits)
                    mod._auto_block_required = true
                    mod._block_reason = cause
                    _dbg("manual push deferred: unsafe now, proven benefit remains")
                else
                    -- Bad now + no proven short-lived benefit = cancel, not an endless defer.
                    _cancel_pending("unsafe-push-no-benefit")
                    if cause then
                        mod._auto_block_required = true
                        mod._block_reason = cause
                    end
                end
            else
                -- BENEFICIAL or NEUTRAL: physical user input passes untouched. SmartDefense is
                -- a safety veto, not a coach that rejects merely non-optimal actions.
                _cancel_pending("manual-push-passed")
            end
        end

        -- Revalidate one and only one deferred user push. It is never queued indefinitely and
        -- replays only if still beneficial; neutral-after-delay is cancelled.
        if mod._pending_push and not physical_lmb then
            local ok, why = _pending_push_valid(ctx, ws, now)
            if ok == true then
                mod._pending_push.consumed = true
                _cache_set(input_cache, lookup, "action_two_hold", index, true)
                if lookup.action_one_pressed then _cache_set(input_cache, lookup, "action_one_pressed", index, true) end
                _dbg("deferred push executed")
                mod._pending_push = nil
                return
            elseif ok == false then
                _cancel_pending(why)
            else
                -- nil = still unsafe: keep exactly one pending intent until TTL.
                mod._auto_block_required = true
            end
        end

        -- Auto-parry is a one-frame weapon-special edge only for templates that actually expose
        -- action_parry_special and only when the current action can chain special_action.
        if mod._parry_request then
            local threat=mod._summary and mod._summary.melee
            local source=mod._parry_source146
            local scratchpad=threat and threat.scratchpad
            local left=threat and _remaining_defense_tti14617(threat,now)
            local fresh=source and threat and threat.unit==mod._parry_target146 and threat.alive~=false
                and threat.committed==true and threat.intersects==true and threat.target_me==true
                and source.attack==threat.action and source.attack_start==(threat.action_start_t or threat.started_t)
                and source.event==(type(scratchpad)=='table' and scratchpad.attack_event or nil)
                and source.deadline==(type(scratchpad)=='table' and scratchpad.attack_duration or nil)
                and source.index==(type(scratchpad)=='table' and scratchpad.attack_index or nil)
                and left and left>0
                and (threat.last_seen_t==nil or (now>=threat.last_seen_t and now-threat.last_seen_t<=0.20))
            local same_weapon=source and ws.melee and ws.template==mod._parry_template146
                and source.unit==ctx.unit and source.epoch==(mod._intent_epoch or 0)
                and source.clock==ws.clock_generation and source.simulation==ws.action_simulation_generation
                and source.action==ws.action_name and source.start==ws.action_start_t and source.context==ws.action_context_id146
            local issued=false
            if fresh and same_weapon and not physical_extra25
                and now>=(mod._parry_request_t or 0) and now-(mod._parry_request_t or 0)<=0.16
                and _cache_get(input_cache,lookup,'weapon_extra_pressed',index)==false then
                local ok,plan=pcall(_parry_chain_plan,ws,now)
                if ok and plan and plan.action_name==source.parry and type(plan.wait)=='number'
                    and plan.wait<=_fixed_step()*0.75+0.005
                    and not _parry_peril_alternative146(ctx,ws,threat,now,plan) then
                    issued=_cache_set(input_cache,lookup,'weapon_extra_pressed',index,true)==true
                    if issued and plan.peril_residual then
                        mod._sd_trace23('INPUT_ACCEPTED',threat,'PARRY','emergency-parry-peril-residual')
                    end
                end
            end
            mod._parry_request=false
            mod._parry_target146=nil
            mod._parry_template146=nil
            mod._parry_source146=nil
            if issued then
                _mark_injection('parry')
                mod._auto_block_required=false
                return
            end
        end

        -- AUTO_BLOCK ownership: never stack onto the user's manual RMB and never release their
        -- block. If they release at the worst instant, effective action_two_hold remains true with
        -- no one-frame release/re-block gap. Explicit swaps/gadgets already returned above.
        if ws.melee and mod._auto_block_required and physical_known133
            and raw_rmb135==false and raw_rmb_pressed138==false and not mod._med_tx
            and (raw_lmb135==true or raw_lmb_hold135==true or raw_special138==true or raw_special_hold138==true
                or raw_lmb_release138==true or raw_special_release138==true) then
            _sd_cancel_watch146(now,'late-physical-defense-takeover99')
            _clear_block_reservation()
            return
        end
        if ws.melee and mod._auto_block_required and not sprint17 then
            -- Verified swing telemetry is a coordination hint, NOT a block prerequisite.
            -- Existing last-moment block and native chain safety remain authoritative.
            if mod._smart_action_lifecycle and ctx and ctx.unit then
                mod._smart_action_lifecycle:note_defense(now, ctx.unit)
            end
            if not physical_rmb or smart_rmb_mode then
                if _cache_set(input_cache, lookup, "action_two_hold", index, true) then
                    _mark_injection("block")
                    -- Only a committed synthetic input write advances the
                    -- selected witness; a plan or hold flag never does.
                    local watch=mod._sd_block_watch
                    if watch and not watch.sent_t then
                        watch.sent_t=now
                        mod._sms_defense_input_requested146(now,ctx,ws)
                    end
                end
                if not mod._auto_block_active and lookup.action_two_pressed then
                    _cache_set(input_cache, lookup, "action_two_pressed", index, true)
                    mod._sg_arm_block_sample(now, ctx, ws, mod._block_reason)
                end
                if lookup.action_two_release then _cache_set(input_cache, lookup, "action_two_release", index, false) end
                if lookup.action_two_released then _cache_set(input_cache, lookup, "action_two_released", index, false) end
                -- AUTO_BLOCK owns this tiny defensive window. Suppress both a new LMB edge and
                -- an already-held heavy/chain input so the parser cannot immediately leave block
                -- for another attack while the second/third horde hit is still arriving.
                if _opt("protect_manual_attack", true) then
                    if lookup.action_one_pressed then _cache_set(input_cache, lookup, "action_one_pressed", index, false) end
                    if lookup.action_one_hold then _cache_set(input_cache, lookup, "action_one_hold", index, false) end
                end
                if not mod._auto_block_active then mod._auto_block_started_t = now end
                mod._auto_block_active = true
            else
                -- User already owns a REAL vanilla block; Smart Melee RMB was consumed above and
                -- therefore enters the synthetic pulse branch instead.
                -- User already owns the block; do not synthesize another one and never release it.
                -- An unrequested synthetic block cannot be credited to the
                -- human's RMB press. Physical input owns its own lifecycle.
                mod._sms_native_block_witness146=nil
                mod._sms_native_block_plan146=nil
                mod._auto_block_active = false
                mod._auto_block_started_t = 0
            end
        else
            -- The 2026-09-29 preview announces a slightly longer minimum Block action on some
            -- weapons. We intentionally stop requesting block immediately when danger clears;
            -- the runtime action_block.minimum_hold_time (read via _block_minimum_hold) remains
            -- authoritative if the game itself must finish a minimum animation.
            mod._auto_block_active = false
            mod._auto_block_started_t = 0
        end

        -- Synthetic direction is staged only when an actual native dodge
        -- edge will be delivered. A retry/release gap or sprint-exit wait
        -- must not generate ordinary sideways walking near a ledge.
        if mod._slide_request then
            local slide_age = now - (mod._slide_request_t or 0)
            local ds = _dodge_state(ctx)
            local raw_move = mod._move_input
            local raw_forward = raw_move and (raw_move.y or 0) or 0
            if ds.sliding then
                mod._slide_request = false
                mod._slide_requires_forward_min = 0.15
                mod._slide_injection_logged = false
            elseif raw_forward < (mod._slide_requires_forward_min or 0.15) then
                -- Rear-W escape is opt-in through the player's continuing physical forward input.
                -- If W is released after the request was created, never manufacture a stationary
                -- sprint+crouch sequence on a decision the player has already changed.
                mod._slide_request = false
                mod._slide_requires_forward_min = 0.15
                mod._slide_injection_logged = false
            elseif slide_age>=0 and slide_age<=CFG.DODGE_REQUEST_TTL and now<(mod._slide_hold_until or 0) then
                -- A slide can be missed if sprint+crouch exists for only one fixed frame while the
                -- movement state is still entering sprint. Keep the same native inputs asserted for
                -- the short SLIDE_HOLD window; W itself remains the player's physical movement.
                if lookup.sprinting then _cache_set(input_cache, lookup, "sprinting", index, true) end
                if lookup.sprint then _cache_set(input_cache, lookup, "sprint", index, true) end
                local injected = lookup.crouch and _cache_set(input_cache, lookup, "crouch", index, true)
                if injected and not mod._slide_injection_logged then
                    _mark_injection("slide")
                    mod._slide_injection_logged = true
                end
            else
                mod._slide_request = false
                mod._slide_requires_forward_min = 0.15
                mod._slide_injection_logged = false
            end
        end

        if mod._dodge_request then
            local ds = _dodge_state(ctx)
            if mod._sd_observe_dodge_motion18(now,ctx) then
                if own_get_dodge then _cache_set(input_cache,lookup,'dodge',index,false) end
            elseif ds.dodging or ds.sliding then
                if own_get_dodge then _cache_set(input_cache,lookup,'dodge',index,false) end
                mod._sd_dodge_terrain_veto57(now,'native-inadmissible-movement')
            elseif _dodge_request_window14615(now) and lookup.dodge then
                -- A qualified aggregate getter has already delivered its
                -- edge; do not make a competing fixed-frame injection.
                if own_get_dodge then return end
                local axes=mod._sd_dodge_axes138
                local planned=mod._dodge_move_override
                local current=axes.read(input_cache,lookup,index)
                -- R15: a forced escape (held sprint, disabler or radial threat) replaces held
                -- movement for the dodge frame; it is checked as if the axes were neutral.
                local force_r15=planned~=nil and mod._dodge_force_r15==true and mod._dodge_force_move==true
                    and type(axes.write_force_r15)=='function'
                local checked_r15=force_r15 and {x=0,y=0,held14609=false} or current
                local allowed,why=axes.preflight(checked_r15,planned)
                if allowed and mod._dodge_manual_axes14615 and not force_r15 then
                    allowed=axes.same_manual_direction14615(mod._dodge_manual_axes14615,current)
                    if not allowed then why='manual-direction-changed' end
                end
                if planned and now>(mod._dodge_move_until or 0) then allowed,why=false,'deadline-direction' end
                if not allowed then mod._sd_dodge_terrain_veto57(now,why);return end
                -- Native Sprint.check must exit first. No synthetic axes or
                -- dodge edge during that wait (same existing request TTL).
                local sprint_ude=_unit_data(ctx.unit)
                local sprint=sprint_ude and sprint_ude:read_component('sprint_character_state')
                if not sprint then mod._sd_dodge_terrain_veto57(now,'native-unknown-sprint');return end
                if sprint.is_sprinting==true or sprint.is_sprint_jumping==true then
                    local safe,reason=mod._sd_dodge_commit_geometry57(ctx,checked_r15,planned,'preflight')
                    if not safe then mod._sd_dodge_terrain_veto57(now,reason);return end
                    local hold=_cache_get(input_cache,lookup,'hold_to_sprint',index)
                    -- R15: a held sprint key no longer blocks the exit. Native sprinting has
                    -- no dodge transition; one masked frame gives wanted_y=0 -> walking. With
                    -- hold-to-sprint the held key resumes sprint natively after the dodge;
                    -- a toggle we switched off is switched back on (_sd_sprint_restore_r15).
                    if sprint.is_sprint_jumping~=true and not mod._slide_request then
                        if hold==true then
                            if lookup.sprinting then _cache_set(input_cache,lookup,'sprinting',index,false) end
                            if sprint17 then mod._sd_bump('dodge_sprint_exit_held_r15') end
                        elseif hold==false and mod._dodge_sprint_toggle135~=mod._dodge_request_t then
                            if lookup.sprint and _cache_set(input_cache,lookup,'sprint',index,true) then
                                mod._dodge_sprint_toggle135=mod._dodge_request_t
                                mod._sprint_restore_r15={at=now,until_t=now+1.5,request_t=mod._dodge_request_t}
                            end
                        end
                    end
                    mod._sd_bump('dodge58_sprint_wait')
                    return
                end
                if ds.native_ready23 and (ds.cooldown_eta or 0)>0 then
                    mod._sd_bump('dodge58_native_cooldown_wait');return
                end
                if now>=(mod._dodge_emergency_release_until96 or -100) and _dodge_edge_active(now) then
                    local prepared
                    if planned and force_r15 then
                        prepared={force_r15=true,direction={x=tonumber(planned.x) or 0,y=tonumber(planned.y) or 0}}
                    elseif planned then
                        prepared,why=axes.prepare_if_neutral(input_cache,lookup,index,planned,self._pack_unpack_action_to_network_type_index)
                        if not prepared then mod._sd_dodge_terrain_veto57(now,why);return end
                    end
                    local safe,reason=mod._sd_dodge_commit_geometry57(ctx,checked_r15,prepared and prepared.direction or nil,'commit')
                    if not safe then mod._sd_dodge_terrain_veto57(now,reason);return end
                    if not _dodge_edge_active(_now()) or not mod._sd_dodge_request_current18(ctx) then
                        mod._sd_dodge_terrain_veto57(now,'deadline-at-commit');return
                    end
                    if not prepared and not axes.same_manual_direction14615(current,axes.read(input_cache,lookup,index)) then
                        mod._sd_dodge_terrain_veto57(now,'manual-direction-changed-at-commit');return
                    end
                    -- No manual bit may be cleared or claimed. Cache and
                    -- axes are validated before the paired writes; roll back
                    -- only our own false->true bit if staging fails.
                    local raw_bit=_cache_get(input_cache,lookup,'dodge',index)
                    if raw_bit~=false then mod._sd_dodge_terrain_veto57(now,raw_bit==true and 'manual-dodge' or 'native-unknown-dodge-bit');return end
                    if not _cache_set(input_cache,lookup,'dodge',index,true) then
                        mod._sd_dodge_terrain_veto57(now,'native-unknown-dodge-cache');return
                    end
                    if prepared then
                        local committed,err
                        if prepared.force_r15 then
                            committed,err=axes.write_force_r15(input_cache,lookup,index,prepared.direction.x,
                                prepared.direction.y,self._pack_unpack_action_to_network_type_index)
                            if committed then mod._sd_bump('dodge_axes_forced_r15') end
                        else
                            committed,err=axes.commit_prepared(input_cache,lookup,index,prepared)
                        end
                        if not committed then
                            _cache_set(input_cache,lookup,'dodge',index,false)
                            mod._sd_dodge_terrain_veto57(now,err);return
                        end
                        mod._sd_bump('dodge_axes_committed138')
                    end
                    if not mod._slide_request then
                        for _,key in ipairs({'sprint','sprinting','sprint_pressed'}) do
                            if lookup[key] then _cache_set(input_cache,lookup,key,index,false) end
                        end
                    end
                    mod._sd_note_dodge_input18(ctx)
                    mod._dodge_pulses=(mod._dodge_pulses or 0)+1
                    mod._dodge_cache_pulses_request=(mod._dodge_cache_pulses_request or 0)+1
                    mod._sd_bump('dodge_cache_pulses')
                    mod._sd_bump('dodge58_fixed_delivered')
                    _mark_injection('dodge')
                end
            else
                local expired_hard = mod._dodge_request_hard == true
                -- A cancelled, never-confirmed dodge must not hold off a
                -- subsequent legal native reaction to another attack.
                mod._sd_settle_dodge_cooldown141(now,false)
                if lookup.dodge and own_get_dodge then
                    _cache_set(input_cache,lookup,'dodge',index,false)
                end
                mod._dodge_get_injected_until=-100
                mod._dodge_request = false
                mod._dodge_request_hard = false
                mod._dodge_move_override = nil
                mod._dodge_move_until = 0
                mod._dodge_force_move = false
                mod._sd_bump("dodge_expired")
                mod._sd_bump('dodge58_terminal_'..(not lookup.dodge and 'axes_unknown' or 'expired'))
                mod._sd_dodge_geometry58=nil
                if now - (mod._last_dodge_expire_warn_t or -100) >= 1.5 then
                    mod:info("dodge request expired without movement_state confirmation (target=%s hard=%s action=%s cache_pulses=%d get_pulses=%d lookup_dodge=%s cache_slot=%s consecutive=%s cooldown_eta=%.3f reset_eta=%.3f native_clock=%s native_t=%.3f next_factor=%.3f)",
                        tostring(mod._dodge_request_name), tostring(expired_hard), tostring(ws and ws.action_name or "none"),
                        mod._dodge_cache_pulses_request or 0, mod._dodge_get_pulses_request or 0, tostring(lookup.dodge),
                        tostring(lookup.dodge and input_cache and input_cache[lookup.dodge] ~= nil),
                        tostring(ds and ds.consecutive or "-"),
                        tonumber(ds and ds.cooldown_eta) or -1,
                        tonumber(ds and ds.reset_eta) or -1,
                        tostring(ds and ds.clock or "unavailable"),
                        tonumber(ds and ds.native_now) or -1,
                        tonumber(ds and ds.next_factor) or -1)
                    mod._last_dodge_expire_warn_t = now
                end
            end
        end

        if mod._voltaic_request and lookup.combat_ability_pressed then
            local physical_f=_cache_get(input_cache,lookup,"combat_ability_pressed",index)==true
            local external_reason=mod._v45_external_f_reason
            -- Only the actual imminent Hound/Trapper last-resort owner below
            -- may interrupt a reload; delegated ordinary Pet F cannot.
            local allowed=not physical_f and (not ws.reload_protected19 or not external_reason)
                and now-(mod._voltaic_request_t or 0)<=CFG.VOLTAIC_REQUEST_TTL
            local fresh_ctx=allowed and _scan(now,true) or nil
            local vs=fresh_ctx and _voltaic_state(fresh_ctx) or nil
            local rec=mod._v47_f_request_unit and mod._threat_cache[mod._v47_f_request_unit]
            local reason=external_reason or ("defense-"..tostring(rec and rec.family))
            if not vs or not vs.ready then allowed=false end
            if allowed and external_reason then
                local ss=get_mod("SmartPetCommander")
                local ok,result=pcall(function()
                    return ss and ss._v45_f_final_allowed and ss._v45_f_final_allowed(external_reason,self._player.player_unit)
                end)
                allowed=ok and result==true
            elseif allowed then
                -- Last-resort rescue must STILL be an imminent Hound/Trapper attack.
                allowed=rec and HEALTH_ALIVE[rec.unit] and rec.committed and rec.intersects
                    and (rec.family=="hound" or rec.family=="trapper") and rec.distance<=vs.radius
                    and not mod._v47_window.deps.stunned(rec.unit)
                    and rec.tti and rec.tti<=CFG.DISABLER_DODGE_TTI
                    and now-(rec.last_seen_t or -100)<=0.10 or false
                if allowed then
                    local safety=mod.daemonhost_policy
                    allowed=safety and not safety.sleeping_near(fresh_ctx.unit,vs.radius+1) or false
                    if allowed then
                        for unit, threat in pairs(mod._threat_cache) do
                            if threat.family=="burster" and HEALTH_ALIVE[unit]
                                and (threat.distance or math.huge)<=vs.radius
                                and now-(threat.last_seen_t or -100)<=0.10 then
                                allowed=false
                                break
                            end
                        end
                    end
                end
            end
            local token=mod._v47_f_token(reason,not external_reason and rec or nil)
            if allowed and external_reason then
                local ss=get_mod("SmartPetCommander")
                token.units={}
                for unit,r in pairs(ss and ss._threat_cache or {}) do
                    if HEALTH_ALIVE[unit] and r.aoe_engaged and not r.aoe_excluded and (r.distance or math.huge)<=vs.radius then
                        token.units[unit]=true
                    end
                end
                if next(token.units)==nil then allowed=false end
            end
            local ready39=mod._startup_provider39()
            local stamp=allowed and ready39 and ready39.gate:allow(now,token)
                and ready39.api.capture(fresh_ctx.unit,ready39.clock,mod._intent_epoch or 0)
            if stamp and _cache_set(input_cache,lookup,"combat_ability_pressed",index,true) then
                local ticket=mod._v47_f_gate:emitted(now,stamp,token)
                if external_reason then
                    local ss=get_mod("SmartPetCommander")
                    if ss and ss._v47_f_note_emitted then ss._v47_f_note_emitted(fresh_ctx.unit,ticket) end
                end
                _mark_injection("Voltaic-F")
                mod._v44_last_ability_request_source="SmartDefense-Voltaic"
            end
            -- Never clear or change an already physical F edge.
            mod._voltaic_request=false
            mod._v45_external_f_reason=nil
            mod._v47_f_request_unit=nil
        end

        if mod._doctrine_stop_request or mod._doctrine_request then
            local stop=mod._doctrine_stop_request==true
            local requested_at=stop and mod._doctrine_stop_request_t or mod._doctrine_request_t
            local pet=get_mod("SmartPetCommander")
            if not ws.reload_protected19 and mod._smart_feature_enabled("SmartDefense") and pet and pet._auto_doctrine_prepare_input
                and requested_at and now>=requested_at and now-requested_at<=CFG.DOCTRINE_REQUEST_TTL
                and _cache_get(input_cache,lookup,"combat_ability_pressed",index)==false then
                local receipt=pet._auto_doctrine_prepare_input(ctx.unit,stop)
                if receipt and _cache_set(input_cache,lookup,"combat_ability_pressed",index,true) then
                    pet._auto_doctrine_input_emitted(receipt)
                    _mark_injection(stop and "Doctrine-F-off" or "Doctrine-F")
                    mod._v44_last_ability_request_source=stop and "SmartDefense-Doctrine-Stop" or "SmartDefense-Doctrine"
                end
            end
            mod._doctrine_request,mod._doctrine_stop_request=false,false
        end
    end
    -- Single hook, single final settlement on every normal return. A remote
    -- handler never opens this local frame. Scope is the same snapshot used
    -- by Core, not a fresh read of a possibly different native action.
    mod:hook_safe("HumanInputHandler", "_parse_input", function(self,input_cache,input_service,index)
        local settlement={}
        local ok,err=pcall(parse_input140,self,input_cache,input_service,index,settlement)
        mod._sd_dodge_sample58,mod._sd_dodge_geometry58=nil,nil
        if not ok then error(err,0) end
        local trigger=mod._melee_trigger23
        if settlement.frame and trigger and trigger.frame139==settlement.frame
            and mod._sms and mod._sms.settle_charge_frame139 then
            mod._sms.settle_charge_frame139(settlement.ctx,settlement.ws,settlement.now,
                input_cache,index,settlement.lookup)
        end
    end)

    -- -------------------------------------------------------------------------
    -- Update / lifecycle
    -- -------------------------------------------------------------------------
end
