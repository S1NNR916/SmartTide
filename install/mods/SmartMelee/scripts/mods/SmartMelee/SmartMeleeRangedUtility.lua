-- Smart Family v4.7.10.47; original part 5, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- Native network initialization belongs to master data, never this installer.
    function mod.smartmelee_ranged_contact_status_next16(ws)
        local coverage=mod._sms and mod._sms.native16
        if not coverage then return 'UNVERIFIED','native-coverage-unavailable' end
        if type(ws)~='table' or not ws.ranged then
            return 'NOT_RANGED','not-ranged-weapon'
        end
        -- Melee may OBSERVE a ranged-contact graph, but no weapon swap or
        -- secondary-slot input is authorized by this status.
        return coverage.ranged_contact(ws.template,ws.slot)
    end

    function mod._sd_ranged_reload_mode(ws)
        if not ws or not ws.ranged then return "none" end
        local action_name = tostring(ws.action_name or "")
        local current = _current_action_settings(ws)
        local kind = tostring(current and current.kind or "")
        if kind == "ranged_load_special" then return "special" end
        if not action_name:find("reload", 1, true) then return "none" end
        if kind == "reload_shotgun" then return "incremental" end
        return "full"
    end

    -- A loader is considered safe for automation ONLY if the live chain points to an action of
    -- kind `ranged_load_special` AND the weapon really has a shotshell_special fire config.
    -- Flashlights, bashes and generic weapon specials therefore cannot pass this probe.
    function mod._sd_shotgun_enabled135()
        return mod._smart_feature_enabled('SmartAiming') and _opt('auto_ranged_special135',true)==true
    end
    local function scope135(tx,ctx,ws)
        return tx and ctx and ws and ws.ranged and ctx.unit==tx.unit and ws.template==tx.template
            and ws.slot==tx.slot and ws.clock_generation==tx.clock
            and ws.action_simulation_generation==tx.sim
            and (mod._intent_epoch or 0)==tx.epoch
    end
    local function chemical_scope30(tx,ctx,ws)
        local ext=ws and ws.weapon_extension19
        return scope135(tx,ctx,ws) and ctx.player==tx.player and ext and ext._action_handler==tx.handler
            and tx.equipped and ext==tx.extension and ws.action==tx.component
            and ws.slot_component==tx.slot_component and ext._weapons
            and ext._weapons[ws.slot]==tx.equipped and tx.equipped.item==tx.item
    end
    local function special_log142(tx,event)
        if not mod.info then return end
        mod:info("RANGED_SPECIAL142 template=%s mode=%s action=%s context=%s event=%s effect=UNVERIFIED",
            tostring(tx.template and tx.template.name),tostring(tx.kind),tostring(tx.action),
            tostring(tx.context or tx.pre_context),event)
    end
    local function retire_chemical30(tx,status)
        special_log142(tx,status)
        -- Keep a scalar terminal observation, not retained native object references.
        mod._shotgun_transition30={state=status,kind=tx.kind,action=tx.action,issued=tx.issued,
            before=tx.before,desired=tx.desired,started=tx.started,context=tx.context}
        mod._shotgun_special_tx135=nil
        mod._sd_bump('ranged_special30_'..status)
    end
    local function observe_chemical30(tx,ctx,ws,now,manual_special)
        if not chemical_scope30(tx,ctx,ws) or now<tx.issued then
            retire_chemical30(tx,'UNKNOWN');return
        end
        if manual_special or ws.reload_protected19 or ws.reloading then
            retire_chemical30(tx,'CANCELLED');return
        end
        local active=ws.slot_component.special_active
        if type(active)~='boolean' then retire_chemical30(tx,'UNKNOWN');return end
        local same=ws.action_name==tx.action and ws.action_start_t==tx.started
            and ws.action_context_id146==tx.context
        if tx.state=='REQUESTED' then
            if now>tx.deadline then retire_chemical30(tx,'UNKNOWN');return end
            if ws.action_name==tx.action and type(ws.action_start_t)=='number'
                and ws.action_start_t>tx.pre_start and ws.action_context_id146==tx.next_context
                and ws.action_used_input146==tx.raw
                and (tx.kind=='twirl_setup' or ws.action.special_active_at_start==tx.before) then
                tx.state='NATIVE_ACTION_STARTED';tx.started=ws.action_start_t
                tx.context=ws.action_context_id146;same=true
                mod._sd_bump('ranged_special30_native_action_started')
                if tx.kind=='twirl_setup' then
                    -- Native setup acknowledged, no shot/payment/impact receipt.
                    retire_chemical30(tx,'NATIVE_ACTION_STARTED');return
                end
            elseif ws.action_context_id146~=tx.pre_context or ws.action_start_t~=tx.pre_start then
                retire_chemical30(tx,'CANCELLED');return
            elseif active~=tx.before or now>=tx.deadline then
                retire_chemical30(tx,'UNKNOWN');return
            end
        end
        if tx.state=='NATIVE_ACTION_STARTED' then
            if not same then retire_chemical30(tx,'CANCELLED');return end
            if active==tx.desired then
                retire_chemical30(tx,'NATIVE_MODE_TRANSITION_OBSERVED');return
            end
            if now>=tx.transition_deadline then retire_chemical30(tx,'UNKNOWN') end
        end
    end
    function mod._sd_shotgun_observe135(ctx,ws,now,manual_special,manual_other)
        if not mod._shotgun_special_request then mod._shotgun_special_request135=nil end
        local tx=mod._shotgun_special_tx135
        if not tx then return end
        if tx.kind=='persistent_chemical' or tx.kind=='twirl_setup' then return observe_chemical30(tx,ctx,ws,now,manual_special or manual_other) end
        if not scope135(tx,ctx,ws) or now<tx.issued
            or tx.kind=='special_shell' and not chemical_scope30(tx,ctx,ws) then
            mod._shotgun_special_tx135=nil
            mod._sd_bump('shotgun135_context_end_unknown');return
        end
        if manual_special or manual_other and (tx.state=='pending' or tx.state=='loading') then
            -- Manual input wins. Keep an unresolved latch until native state
            -- changes; never relabel a manual load as automatic ACK.
            if tx.state~='loaded' then tx.state='manual' end
            return
        end
        local active=ws.slot_component and ws.slot_component.special_active
        local same=ws.action_name==tx.action and ws.action_start_t==tx.started
            and ws.action_context_id146==tx.context
        if tx.state=='pending' and now<=tx.deadline and ws.action_name==tx.action and type(ws.action_start_t)=='number'
            and ws.action_start_t>tx.pre_start and ws.action_context_id146~=nil
            and (not tx.next_context or ws.action_context_id146==tx.next_context)
            and ws.action_context_id146~=tx.pre_context and ws.action_used_input146=='weapon_extra_pressed' then
            tx.state='loading';tx.started=ws.action_start_t;tx.context=ws.action_context_id146
            mod._sd_bump('shotgun142_native_loader_started')
            special_log142(tx,'NATIVE_ACTION_STARTED')
            same=true
        end
        if tx.state=='loading' and same then
            local ude=_unit_data(ctx.unit)
            local reload=ude and ude:read_component('action_reload')
            if reload and reload.has_refilled_ammunition==true and active==true then
                tx.state='loaded';mod._sd_bump('shotgun135_native_refill')
                special_log142(tx,'REFILL_AND_ACTIVE_SLOT_OBSERVED')
            end
        elseif tx.state=='loaded' and active==false then
            -- Native state changed; do not assert hit or consumption cause.
            mod._shotgun_special_tx135=nil;mod._sd_bump('shotgun135_loaded_state_ended');return
        elseif (tx.state=='manual' or tx.state=='unknown') and active==true then
            tx.state='loaded';return
        end
        if (tx.state=='pending' and now>=tx.deadline) or (tx.state=='loading' and not same) then
            tx.state='unknown';mod._sd_bump('shotgun135_unresolved')
            special_log142(tx,'UNKNOWN')
        end
        -- A timeout alone cannot rearm a failed load. Retire only on a
        -- different observed action generation with the slot inactive.
        if (tx.state=='unknown' or tx.state=='manual') and active==false
            and ws.action_name~=tx.action and type(ws.action_start_t)=='number'
            and ws.action_start_t>(tx.started or tx.pre_start) and ws.action_context_id146~=nil
            and ws.action_context_id146~=(tx.context or tx.pre_context) then
            mod._shotgun_special_tx135=nil
            mod._sd_bump('shotgun142_unconfirmed_context_ended')
        end
    end
    function mod._sd_shotgun_injected135(ctx,ws,now,settings,action,route)
        if route and (route.kind=='persistent_chemical' or route.kind=='twirl_setup') then
            local ext=ws.weapon_extension19
            local equipped=ext and ext._weapons and ext._weapons[ws.slot]
            local def=ws.template.action_inputs[route.key]
            local buffer=def and def.buffer_time
            local max=mod._native_action_context_max39()
            if not ctx.player or not ext or not ext._action_handler or not equipped or not equipped.item
                or type(buffer)~='number' or not ws.action or not ws.slot_component
                or type(ws.slot_component.special_active)~='boolean' or type(max)~='number'
                or type(ws.action_context_id146)~='number' or ws.action_context_id146%1~=0
                or ws.action_context_id146<0 or ws.action_context_id146>max
                or type(math.index_wrapper)~='function' then return end
            local before=ws.slot_component.special_active
            local desired=before
            if route.kind=='persistent_chemical' then desired=not before end
            mod._shotgun_special_tx135={kind=route.kind,unit=ctx.unit,template=ws.template,slot=ws.slot,
                player=ctx.player,handler=ext._action_handler,extension=ext,equipped=equipped,item=equipped.item,
                component=ws.action,slot_component=ws.slot_component,
                clock=ws.clock_generation,sim=ws.action_simulation_generation,epoch=mod._intent_epoch or 0,
                pre_start=ws.action_start_t,pre_context=ws.action_context_id146,action=action,raw=route.raw,
                next_context=math.index_wrapper(ws.action_context_id146+1,max),
                before=before,desired=desired,
                issued=now,deadline=now+buffer+2*_fixed_step(),
                transition_deadline=now+buffer+route.transition_time+4*_fixed_step(),state='REQUESTED'}
            special_log142(mod._shotgun_special_tx135,'INPUT_WRITTEN')
            return
        end
        local def=ws.template.action_inputs and ws.template.action_inputs.special_action
        local buffer=def and tonumber(def.buffer_time) or 0
        local ext=ws.weapon_extension19
        local equipped=ext and ext._weapons and ext._weapons[ws.slot]
        local max=mod._native_action_context_max39()
        if not equipped or not equipped.item or not max then return end
        mod._shotgun_special_tx135={kind='special_shell',unit=ctx.unit,template=ws.template,slot=ws.slot,
            player=ctx.player,handler=ext._action_handler,extension=ext,equipped=equipped,item=equipped.item,
            component=ws.action,slot_component=ws.slot_component,
            next_context=math.index_wrapper(ws.action_context_id146+1,max),
            clock=ws.clock_generation,sim=ws.action_simulation_generation,epoch=mod._intent_epoch or 0,
            pre_start=ws.action_start_t,pre_context=ws.action_context_id146,action=action,
            issued=now,deadline=now+buffer+2*_fixed_step(),state='pending'}
        special_log142(mod._shotgun_special_tx135,'INPUT_WRITTEN')
    end
    function mod._sd_ranged_special_blocks_primary30(unit,now)
        local r=mod._shotgun_special_request and mod._shotgun_special_request135
        local tx=mod._shotgun_special_tx135
        if not (r and r.kind or tx and tx.kind) then return false end
        local clock=mod.smart_time
        if not unit or not clock or type(now)~='number' or not mod._sd_shotgun_enabled135() then return false end
        local function current(x)
            if not x or not x.kind or x.unit~=unit or x.clock~=clock:generation()
                or x.sim~=clock:simulation_generation() or x.epoch~=(mod._intent_epoch or 0) then return false end
            local ext=ScriptUnit.has_extension(unit,'weapon_system')
            local ude=_unit_data(unit)
            local inventory=ude and ude:read_component('inventory')
            local action=ude and ude:read_component('weapon_action')
            local slot=inventory and inventory.wielded_slot
            if slot~=x.slot or action~=x.component or not ext or ext~=x.extension
                or ext._action_handler~=x.handler or not ext._weapons or ext._weapons[slot]~=x.equipped
                or not x.equipped or x.equipped.item~=x.item or ude:read_component(slot)~=x.slot_component then return false end
            local id=action.action_context_id
            if x.kind=='special_shell' then
                if x.slot_component.special_active~=false then return false end
                if id==x.pre_context and action.start_t==x.pre_start then
                    return x.state=='pending' and now<=x.deadline
                end
                return id==x.next_context and action.current_action_name==x.action
                    and action.used_input=='weapon_extra_pressed' and action.start_t>x.pre_start
                    and (x.state=='pending' and now<=x.deadline
                        or x.state=='loading' and x.started==action.start_t)
            end
            if x.state then
                return (id==x.pre_context and action.start_t==x.pre_start)
                    or (id==x.next_context and action.current_action_name==x.action)
            end
            return id==x.context and action.start_t==x.start
        end
        if current(r) and now>=mod._shotgun_special_request_t
            and now-mod._shotgun_special_request_t<=CFG.SHOTGUN_SPECIAL_REQUEST_TTL then return true end
        if tx and tx.kind=='special_shell' then return now>=tx.issued and current(tx) end
        return current(tx) and now>=tx.issued and now<=tx.transition_deadline
            and (tx.state=='REQUESTED' or tx.state=='NATIVE_ACTION_STARTED') or false
    end
    function mod._sd_shotgun_scope135(ctx,ws)
        local r=mod._shotgun_special_request135
        if r and (r.kind=='persistent_chemical' or r.kind=='twirl_setup') then
            return chemical_scope30(r,ctx,ws) and r.context==ws.action_context_id146
                and r.start==ws.action_start_t and r.mode==ws.slot_component.special_active
        end
        return scope135(r,ctx,ws)
    end
    function mod._sd_shotgun_special_loader(ws)
        if not ws or not ws.ranged or not ws.template or not ws.slot_component then return nil end
        -- Exact Needle toggle is independent of shell load and can be admitted
        -- only through its actual parser key and the existing native validator.
        local wt=ws.template
        if wt.name=='needlepistol_p1_m1' or wt.name=='needlepistol_p1_m2' or wt.name=='needlepistol_p1_m3' then
            local a=wt.actions and wt.actions.action_cycle_chem
            local def=wt.action_inputs and wt.action_inputs.special_action_push
            local seq=def and def.input_sequence
            local raw=type(seq)=='table' and #seq==1 and seq[1]
            if wt.special_action_name=='action_cycle_chem' and a and a.kind=='toggle_special'
                and a.start_input=='special_action_push' and a.total_time==.8 and a.activation_time==0
                and raw and raw.input=='weapon_extra_pressed' and raw.value==true
                and not raw.duration and not raw.input_alias and not raw.auto_complete
                and type(ws.slot_component.special_active)=='boolean' then
                return a,'action_cycle_chem',{kind='persistent_chemical',key='special_action_push',raw='weapon_extra_pressed'}
            end
            return nil
        end
        if wt.name=='dual_stubpistols_p1_m1' then
            if ws.slot_component.special_active~=false then return nil end
            local actions=wt.actions
            local current=actions and actions[ws.action_name]
            local name
            if ws.action_name=='none' and not current then name='action_special_twirl_right'
            elseif ws.action_name=='action_special_shoot_right' or ws.action_name=='action_special_shoot_left' then
                local chain=current and current.allowed_chain_actions and current.allowed_chain_actions.weapon_special
                local expected=ws.action_name=='action_special_shoot_right' and 'action_special_twirl_left' or 'action_special_twirl_right'
                if chain and chain.action_name==expected and chain.chain_time==.35 then name=expected end
            end
            local a=name and actions[name]
            local def=wt.action_inputs and wt.action_inputs.weapon_special
            local seq=def and def.input_sequence
            local raw=type(seq)=='table' and #seq==1 and seq[1]
            local hand=name=='action_special_twirl_right' and 'right' or 'left'
            local link=a and a.allowed_chain_actions and a.allowed_chain_actions.shoot_pressed
            if a and a.kind=='windup' and a.total_time==1.16 and link
                and link.chain_time==.75 and link.action_name=='action_special_shoot_'..hand
                and raw and raw.input=='weapon_extra_hold' and raw.value==true
                and not raw.duration and not raw.input_alias and not raw.auto_complete then
                return a,name,{kind='twirl_setup',key='weapon_special',raw='weapon_extra_hold',hand=hand}
            end
            return nil
        end
        if ws.slot_component.special_active ~= false then return nil end
        local actions = ws.template.actions or {}
        local has_special_shell = false
        for _, action in pairs(actions) do
            local fc = type(action) == "table" and action.fire_configuration or nil
            if fc and fc.shotshell_special ~= nil then has_special_shell = true break end
        end
        if not has_special_shell then return nil end

        local current = _current_action_settings(ws)
        if not current then return nil end
        local entry = _chain_entry(current, "special_action")
        if not entry then return nil end
        local settings = entry.action_name and actions[entry.action_name] or nil
        if not settings or settings.kind ~= "ranged_load_special" then return nil end
        -- Existing value model may choose a special only when its native
        -- resource is actually known. P1 spends reserve; P4 has charges.
        local tweak=wt.weapon_special_tweak_data
        local max=tweak and tweak.max_num_charges
        local reload=settings.reload_settings
        local cost=reload and reload.cost
        if max and max>0 then
            local charges=ws.slot_component.num_special_charges
            if type(charges)~='number' or charges~=charges or charges<=0 or charges>max then return nil end
        elseif cost~=nil then
            local reserve=ws.slot_component.current_ammunition_reserve
            if type(cost)~='number' or cost~=cost or cost<0 or type(reserve)~='number'
                or reserve~=reserve or reserve<cost then return nil end
        else return nil end
        return settings, entry.action_name
    end

    function mod._sd_enemy_cluster_count(center_unit, radius)
        if not center_unit or not HEALTH_ALIVE[center_unit] then return 0 end
        local center = _unit_position(center_unit)
        if not center then return 0 end
        local side_sys = Managers.state.extension and Managers.state.extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy")
        if not enemies then return 0 end
        local r = tonumber(radius) or CFG.SHOTGUN_SPECIAL_DENSE_RADIUS
        local n = 0
        for i = 1, #enemies do
            local u = enemies[i]
            if HEALTH_ALIVE[u] then
                local p = _unit_position(u)
                if p and Vector3.distance(center, p) <= r then n = n + 1 end
            end
        end
        return n
    end

    local function finite_positive(n)return type(n)=='number' and n==n and n>0 and n<math.huge end
    function mod._sd_shotgun_special_candidate(ctx, ws, t, committing137)
        if not ctx or not ws or not mod._sd_shotgun_enabled135() or mod._shotgun_special_tx135
            or (not committing137 and t < (tonumber(mod._shotgun_special_next_t) or 0)) then return nil end
        if type(ws.action_start_t)~='number' or ws.action_context_id146==nil
            or ws.clock_generation==nil or ws.action_simulation_generation==nil then return nil end
        if mod._sd_ranged_reload_mode(ws) ~= "none" then return nil end
        local settings, action_name, route = mod._sd_shotgun_special_loader(ws)
        if not settings then return nil end

        local aim = get_mod("SmartAiming")
        if not aim or type(aim.smartdefense_enemy_hint) ~= "function" then return nil end
        local ok, hint = pcall(aim.smartdefense_enemy_hint,ctx,ws,settings,t)
        if not ok or type(hint) ~= "table" or not hint.unit or not HEALTH_ALIVE[hint.unit] then return nil end
        if route then
            local tags=type(hint.tags)=='table' and hint.tags or {}
            local core=get_mod('SmartCombatCore')
            local dh=core and core.daemonhost_policy
            if tags.witch and not (dh and dh.offensive_tier(hint.unit)==1) then return nil end
            local v=hint.special_value137
            local timing=mod._sms and mod._sms.action_timing
            if type(v)~='table' or v.kind~=route.kind or v.change~=true or v.loader~=settings
                or v.template~=ws.template or v.owner~=ctx.unit or v.unit~=hint.unit or v.at137~=t
                or v.context~=ws.action_context_id146 or v.start~=ws.action_start_t
                or v.selected_special~=ws.slot_component.special_active
                or (route.kind=='persistent_chemical' and v.desired_special==v.selected_special)
                or (route.kind=='twirl_setup' and v.hand~=route.hand)
                or not finite_positive(v.gain137)
                or not finite_positive(v.load_time) or ws.reload_protected19 or ws.reloading
                or not timing or timing.native_admission146(ws,ctx,route.key,action_name,
                    timing.fixed_time(ws,t),route.raw)~=true then return nil end
            -- Also prove the ordinary immediate-shot branch for the actual
            -- comparison. A hypothetical later Twirl shot is not yet admitted.
            if timing.native_admission146(ws,ctx,'shoot_pressed','action_shoot_hip',
                timing.fixed_time(ws,t),'action_one_pressed')~=true then return nil end
            local ext=ws.weapon_extension19
            local equipment=ext and ext._weapons and ext._weapons[ws.slot]
            local max=mod._native_action_context_max39()
            if not ctx.player or not ext or not ext._action_handler or not equipment or not equipment.item
                or not ws.action or type(max)~='number' or type(ws.action_context_id146)~='number'
                or ws.action_context_id146%1~=0 or ws.action_context_id146<0 or ws.action_context_id146>max
                or type(math.index_wrapper)~='function' then return nil end
            route.transition_time=v.load_time
            return {unit=hint.unit,action_name=action_name,template=ws.template.name,
                route=route,mode=v.selected_special,configuration=v.configuration,normal_hits=v.normal_hits,
                reason=route.kind=='twirl_setup' and 'native-twirl-value-gain' or 'native-chemical-value-gain',gain137=v.gain137}
        end
        local ext=ws.weapon_extension19
        local equipped=ext and ext._weapons and ext._weapons[ws.slot]
        local max=mod._native_action_context_max39()
        if not ctx.player or not ext or not ext._action_handler or not equipped or not equipped.item
            or not ws.action or not max or type(math.index_wrapper)~='function'
            or type(ws.action_context_id146)~='number' or ws.action_context_id146%1~=0
            or ws.action_context_id146<0 or ws.action_context_id146>max then return nil end
        if hint.normal_template135~=ws.template_name or hint.normal_unit135~=ctx.unit
            or type(hint.normal_at135)~='number' or t<hint.normal_at135
            or t-hint.normal_at135>CFG.MOVE_CAPTURE_TTL then return nil end

        local tags=type(hint.tags)=='table' and hint.tags or {}
        local core=get_mod("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        if tags.witch and not (dh and dh.offensive_tier(hint.unit)==1) then return nil end
        local v=hint.special_value137
        -- No category-only authorization. Unknown / unverified special modes
        -- stay manual, and no new world scan is performed.
        if type(v)~='table' or v.loader~=settings or v.source_at~=hint.normal_at135
            or not finite_positive(v.hp)
            or not finite_positive(v.normal) or not finite_positive(v.special)
            or not finite_positive(v.interval) or not finite_positive(v.load_time) then
            mod._sd_bump("shotgun_special_skip_unknown_value");return nil
        end
        local normal_hits=math.max(1,math.ceil(v.hp/v.normal-1e-9))
        if finite_positive(v.normal_group) and finite_positive(v.special_group) then
            local advantage=v.special_group-v.normal_group*(1+v.load_time/v.interval)
            if advantage>0 then
                return {unit=hint.unit,action_name=action_name,template=ws.template.name,
                    normal_hits=normal_hits,normal_damage=v.normal,target_health=v.hp,
                    reason="native-cleaving-shell-group-gain",gain137=advantage}
            end
        end
        if normal_hits<=1 then mod._sd_bump("shotgun_special_skip_normal_oneshot");return nil end
        -- Price ONE special shell and then normal shots, never assume that
        -- every remaining shot is special. Full native load time is charged.
        local special_hits=1+math.max(0,math.ceil((v.hp-v.special)/v.normal-1e-9))
        local gain=(normal_hits-special_hits)*v.interval-v.load_time
        local reason="native-one-special-shell-time-gain"
        if finite_positive(v.burn) and finite_positive(v.burn_delay) then
            local followups=math.max(0,math.ceil((v.hp-v.special-v.burn)/v.normal-1e-9))
            local burn_gain=(normal_hits-1)*v.interval-v.load_time-math.max(v.burn_delay,followups*v.interval)
            if burn_gain>gain then gain=burn_gain;reason="native-burn-shell-estimated-time-gain" end
        end
        if gain<=0 then mod._sd_bump("shotgun_special_skip_low_value");return nil end
        return {unit=hint.unit,action_name=action_name,template=ws.template.name,
            normal_hits=normal_hits,normal_damage=v.normal,target_health=v.hp,
            reason=reason,gain137=gain}
    end

    function mod._sd_request_shotgun_special(ctx, ws, t)
        if not mod._sd_shotgun_enabled135() or mod._shotgun_special_tx135 then return false end
        if mod._shotgun_special_request then return true end
        local candidate = mod._sd_shotgun_special_candidate(ctx, ws, t)
        if not candidate then return false end
        mod._shotgun_special_request = true
        mod._shotgun_special_request135={unit=ctx.unit,template=ws.template,slot=ws.slot,
            clock=ws.clock_generation,sim=ws.action_simulation_generation,epoch=mod._intent_epoch or 0}
        if candidate.route then
            local request=mod._shotgun_special_request135
            request.kind=candidate.route.kind;request.mode=candidate.mode;request.configuration=candidate.configuration
            request.context=ws.action_context_id146;request.start=ws.action_start_t
            request.player=ctx.player;request.handler=ws.weapon_extension19._action_handler
            request.extension=ws.weapon_extension19;request.component=ws.action;request.slot_component=ws.slot_component
            request.equipped=ws.weapon_extension19._weapons[ws.slot];request.item=request.equipped.item
        end
        mod._shotgun_special_request_t = t
        mod._shotgun_special_unit = candidate.unit
        mod._shotgun_special_action = candidate.action_name
        mod._shotgun_special_template = candidate.template
        mod._shotgun_special_reason = candidate.reason
        mod._shotgun_special_normal_hits = candidate.normal_hits
        mod._shotgun_special_next_t = t + CFG.SHOTGUN_SPECIAL_POST_LOCK
        mod._sd_bump("shotgun_special_requests")
        return true
    end

    function _target_in_push_cone(ctx, timing, unit, future_extra)
        local ppos, epos = _unit_position(ctx.unit), _unit_position(unit)
        local _, forward = _camera(ctx)
        if not ppos or not epos or not forward then return false end
        local a=timing.settings
        if a and a.kind=="push" and a.push_radius and a.outer_push_rad then
            -- ActionPush -> PushAttack.push. The overlap is one metre ahead
            -- of the push origin and the profile angles are already radians
            -- from forward. Use the actual actor set for current contacts.
            local ude=_unit_data(ctx.unit)
            local fp=ude and ude:read_component("first_person")
            local dir=fp and fp.rotation and Vector3.cross(Quaternion.right(fp.rotation),Vector3.down())
                or _safe_normalize(_horizontal(forward))
            if not dir then return false end
            local buff=ScriptUnit.has_extension(ctx.unit,"buff_system")
            local stats=buff and buff.stat_buffs and buff:stat_buffs() or {}
            local radius=a.push_radius*(stats.push_radius_multiplier or 1)
            local origin=ppos+dir*(a.push_offset or 0)
            local center=origin+dir+Vector3(0,0,1)
            local delta=_horizontal(epos-origin)
            if Vector3.length_squared(delta)>0 and _angle_between(dir,delta)>
                math.max(a.outer_push_rad*(stats.outer_push_angle_modifier or 1),
                    (a.inner_push_rad or 0)*(stats.inner_push_angle_modifier or 1)) then return false end
            local ext=ScriptUnit.has_extension(ctx.unit,"weapon_system")
            local pw=ext and ext._physics_world
            if pw and (future_extra or 0)==0 then
                local actors,count=PhysicsWorld.immediate_overlap(pw,"shape","sphere","position",center,
                    "size",radius,"collision_filter","filter_player_character_push")
                for i=1,count do if Actor.unit(actors[i])==unit then return true end end
                return false
            end
            return Vector3.distance(epos+Vector3(0,0,1),center)<=radius+(future_extra or 0)
        end
        local to = epos - ppos
        local d = Vector3.length(to)
        if d > timing.radius + (future_extra or 0) then return false end
        if d < 0.05 then return true end
        local half = timing.angle * 0.5
        if half >= PI - 0.01 then return true end
        return _angle_between(forward, to) <= half + math.rad(4)
    end
end
