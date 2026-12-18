-- Responsibility: Adaptive heavy charge, ready/release, runtime calibration and observed combat reporting
-- Refactored from SmartMeleeNativeChainSolver_09.lua, source lines 441-629; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- DEV34: native windup_increases_power_default_four_steps (Ogryn 2h
    -- hammer on_equip). ActionWindup procs on_windup_trigger from the
    -- windup's latest chain_time (input-specific, else default) every
    -- proc_time_interval (0.25 s); the child adds +0.1
    -- melee_power_level_modifier per effective stack (raw - 1, max 4) and is
    -- cleared at sweep finish, a non-valid action start or wield. Returns the
    -- proc schedule, the heavy's legal hold bound and the observed effective
    -- stacks already inside live stat buffs, or nil without native evidence.
    local windup_parent34='windup_increases_power_default_four_steps_parent'
    local windup_child34='windup_increases_power_default_four_steps_child'
    local function windup_steps34(edge,action,ctx)
        local template=ctx and ctx.weapon_template
        local equip=type(template)=='table' and type(template.buffs)=='table' and template.buffs.on_equip
        if type(equip)~='table' or action.kind~='sweep' or action.use_charge then return nil end
        local listed=false
        for i=1,#equip do if equip[i]==windup_parent34 then listed=true;break end end
        local windup=listed and type(template.actions)=='table' and template.actions[edge.start_action or edge.source_action]
        if type(windup)~='table' or windup.kind~='windup' or type(windup.allowed_chain_actions)~='table' then return nil end
        local used=edge.start_action and edge.start_chain_key or nil
        local first=0
        for _,link in pairs(windup.allowed_chain_actions) do
            local c=type(link)=='table' and link.chain_time
            if type(c)=='table' then c=(used and c[used]) or c.default end
            c=tonumber(c)
            if c and c>first then first=c end
        end
        local interval=tonumber(windup.proc_time_interval) or .25
        local input=type(template.action_inputs)=='table' and template.action_inputs[edge.chain_key]
        local sequence=type(input)=='table' and input.input_sequence
        local hold_step=type(sequence)=='table' and sequence[1]
        local release=type(sequence)=='table' and sequence[2]
        local bound=type(hold_step)=='table' and type(release)=='table' and release.auto_complete==true
            and tonumber(hold_step.duration) and tonumber(release.time_window)
            and tonumber(hold_step.duration)+tonumber(release.time_window)
        if first<=0 or interval<=0 or not bound then return nil end
        bound=math.min(bound,tonumber(windup.total_time) or bound)
        local observed=ctx._windup_observed34
        if observed==nil then
            observed=false
            local pc=_local_player_ctx_raw();local be=pc and pc.unit and ScriptUnit.has_extension(pc.unit,'buff_system')
            local ok,raw=pcall(function() return be and be:current_stacks(windup_child34) end)
            raw=ok and tonumber(raw)
            if raw and raw>=0 then observed=math.max(0,math.min(4,raw-1)) end
            ctx._windup_observed34=observed
        end
        if observed==false then return nil end
        return first,interval,bound,observed
    end

    function mod._sms.decision_charge_variants(edge,action,ctx)
        if mod._sms.economy19 then
            local variants=mod._sms.economy19.variants(edge,action,ctx)
            if variants then return variants end
        end
        if edge.kind~="heavy" then return {edge} end
        local baseline=math.max(0.05,tonumber(edge.entry and edge.entry.chain_time) or
            tonumber(edge.prep_time) or 0.35)
        -- ActionSweep.start/server_correction use DAMAGE_CHARGE=1 unless
        -- use_charge opts into the native charge component. A longer generic
        -- hold cannot improve that scalar. Keep its original legal Heavy hold
        -- and startup; only remove the invented medium/long damage variants.
        -- The economy override above retains real hold-dependent P3 buff
        -- stacks; native auto-completion remains a separate state below.
        local fixed_sweep_charge31=action and action.kind=="sweep" and not action.use_charge
        local levels={
            {baseline,fixed_sweep_charge31 and 1 or math.min(1,math.max(0.35,baseline/1.25)),false},
        }
        if not fixed_sweep_charge31 and (not ctx.imminent_tti or ctx.imminent_tti>1.1) then
            levels[#levels+1]={math.min(1.15,baseline+0.30),0.76,false}
            if ctx.monster or ctx.hard_armor or ctx.captain_like or ctx.high then
                levels[#levels+1]={math.min(1.48,baseline+0.68),1.0,true}
            end
        end
        -- DEV34: holds at native windup power steps 2 and 4 (+0.2 / +0.4
        -- over raw step 0), only inside the heavy input's legal hold.
        local first34,interval34,bound34,observed34
        if fixed_sweep_charge31 then first34,interval34,bound34,observed34=windup_steps34(edge,action,ctx) end
        if first34 then
            local margin=(_fixed_step and _fixed_step() or 1/30)
            for _,k in ipairs({2,4}) do
                local hold=first34+k*interval34+margin
                if hold>baseline and hold<=bound34-margin and (not ctx.imminent_tti or ctx.imminent_tti>hold) then
                    levels[#levels+1]={hold,1,false}
                end
            end
        end
        local out={}
        for i=1,#levels do
            local t=levels[i]
            local e={}
            for k,v in pairs(edge) do e[k]=v end
            e._sms_charge_baseline=baseline
            e._sms_charge_hold=t[1]
            e._sms_charge_level=t[2]
            -- Long-pressed does not mean auto-completed; this is a distinct runtime
            -- state and must not be fabricated in native DamageCalculation.
            e._sms_auto_completed=false
            if first34 then
                -- Procs at first + j * interval; stacks over the observed
                -- ones only, never a prediction on top of live stat buffs.
                local procs=t[1]>=first34 and math.floor((t[1]-first34)/interval34+1e-6)+1 or 0
                local extra=math.max(0,math.min(4,procs-1)-observed34)
                if extra>0 then e._sms_windup_power34=.1*extra end
            end
            out[#out+1]=e
        end
        return out
    end

    function mod._sms.decision_recovery(action,edge,ctx,hammer_contact)
        local scale=tonumber(ctx and ctx.time_scale27) or 1
        if scale~=scale or scale<=0 or scale==math.huge then scale=1 end
        scale=math.max(.1,scale)
        local hit=math.max(0,tonumber(action.damage_window_start) or 0.12)
        local shortest=tonumber(action.total_time)
        if not shortest or shortest==math.huge then shortest=0.65 end
        local native_finish=shortest
        for _,chain_key in ipairs({"start_attack","start_attack_special","block"}) do
            local entries=mod._sms.chain_entries(action,chain_key)
            for i=1,#entries do
                local t=tonumber(entries[i].chain_time)
                local entry=entries[i]
                -- Conditional future exits cannot establish a guaranteed
                -- recovery duration before their state has been observed.
                if t and not entry.condition_func and not entry.running_action_state_requirement then
                    shortest=math.min(shortest,t)
                end
            end
        end
        local ordinary=math.min(0.9,math.max(0.055,(shortest-hit)/scale))
        if not hammer_contact then return ordinary end
        -- Native hit time extends end_t. A legal early chain can skip that
        -- remaining animation, but still has to wait for the self-stun.
        if shortest==native_finish then
            ordinary=math.max(ordinary,(native_finish-hit)/scale+hammer_contact.extension)
        end
        return math.max(ordinary,hammer_contact.delay)
    end

    function mod._sms.decision_calibration(action_name,shape,zone,distance,target,ctx)
        local sessions=mod._smart_melee_hit_calibration
        local template=tostring(ctx.template_name or "unknown")
        local zone_bucket=tostring(zone or "none")
        local dist_bucket=(tonumber(distance) or 99)<=1.8 and "near" or "far"
        local key=table.concat({template,action_name,shape,zone_bucket,dist_bucket},"|")
        local v=sessions and sessions[key]
        return v and v.count or 0,v and v.weak or 0
    end

    local swing_serial=0
    local request_serial21=0
    -- Diagnostic transaction identity only. It never grants an input lease.
    -- The owner keeps this ID through start/HOLD/RELEASE; a confirmed release
    -- still needs the existing, separate event_id before native attribution.
    function mod._sms.request_attack21(ws,edge,now,plan,owner)
        if not ws or not ws.template or not edge then return nil end
        local source23=(mod._melee_trigger23 and mod._melee_trigger23:permission(now))
            and 'melee_trigger' or 'physical_lmb'
        local request=owner and owner.request21 or mod._smart_melee_request21
        local ctx=_local_player_ctx_raw and _local_player_ctx_raw()
        local same=request and request.template_ref==ws.template
            and request.slot21==ws.slot
            and request.owner_unit21==(ctx and ctx.unit)
            and request.clock_generation21==ws.clock_generation
            and request.simulation_generation21==ws.action_simulation_generation
            and request.input_source23==source23
            and request.epoch146==(mod._intent_epoch or 0)
            and now>=request.start and now-request.start<=9
            and ((owner and owner.request21==request) or
                (request.pre_start==ws.action_start_t and request.pre_context21==ws.action_context_id146
                    and request.pre_action21==ws.action_name and request.action==edge.action_name
                    and not next(request.accepted_phases21 or {})))
        if same then if owner then owner.request21=request end;mod._smart_melee_request21=request;return request end
        if owner and owner.request21 and owner.request21.input_source23=='melee_trigger' then return nil end
        request_serial21=request_serial21+1
        request={request_id21=string.format('RQ21-%08d',request_serial21),
            input_source23=source23,
            manual_witness21=mod._physical_lmb_held==true,
            template_ref=ws.template,template_name=ws.template_name,slot21=ws.slot,
            epoch146=mod._intent_epoch or 0,start=now,pre_start=ws.action_start_t,
            pre_context21=ws.action_context_id146,pre_action21=ws.action_name,
            pre_initial140=mod._sms.initial_native_root140 and mod._sms.initial_native_root140(ws)==true or false,
            owner_unit21=ctx and ctx.unit,clock_generation21=ws.clock_generation,
            simulation_generation21=ws.action_simulation_generation,
            action=edge.action_name,goal=edge.action_name,planned_action21=edge.action_name,
            planned_kind21=edge.kind,native_parser_key_next14=edge.chain_key,
            route_origin='canonical_attack_request',accepted_phases21={}}
        if mod._sms.copy_target_proof_next22 then
            mod._sms.copy_target_proof_next22(request,plan and plan.context and plan.context.status)
        end
        if owner then owner.request21=request end
        mod._smart_melee_request21=request
        if mod._sms.trace_swing146 then
            mod._sms.trace_swing146(request.input_source23=='melee_trigger' and 'AUTO_REQUESTED' or 'UNKNOWN',
                request,ws,now,nil,'selected input request; not yet admitted or written')
        end
        return request
    end

    function mod._sms.attack_request_scope139(ws,now,producer)
        local owner=mod._smart_melee_charge_lock
        local r=owner and owner.request21 or mod._smart_melee_request21
        local ctx=_local_player_ctx_raw and _local_player_ctx_raw()
        if not producer or producer~=r or not ws or not ctx or not ctx.unit
            or r.template_ref~=ws.template or r.slot21~=ws.slot or r.owner_unit21~=ctx.unit
            or r.epoch146~=(mod._intent_epoch or 0) or not mod.smart_time
            or r.clock_generation21~=ws.clock_generation or r.clock_generation21~=mod.smart_time:generation()
            or r.simulation_generation21~=ws.action_simulation_generation
            or r.simulation_generation21~=mod.smart_time:simulation_generation()
            or type(now)~='number' or now~=now or now<r.start or now-r.start>9
            or (owner and owner.input_lost138) then return false end
        if r.input_source23=='melee_trigger' and ws.action then
            if ws.action.current_action_name~=ws.action_name or ws.action.start_t~=ws.action_start_t
                or ws.action.action_context_id~=ws.action_context_id146 then return false end
            local w=owner and owner.native_witness138
            if w then
                return w.request_id==r.request_id21 and w.action==ws.action_name
                    and w.start==ws.action_start_t and w.context==ws.action_context_id146
            end
            return r.pre_action21==ws.action_name and r.pre_start==ws.action_start_t
                and r.pre_context21==ws.action_context_id146
        end
        return true
    end
    function mod._sms.attack_input_result21(ws,now,ops,accepted,reason,producer)
        local owner=mod._smart_melee_charge_lock
        local request=owner and owner.request21 or mod._smart_melee_request21
        local ctx=_local_player_ctx_raw and _local_player_ctx_raw()
        if accepted==true and not mod._sms.attack_request_scope139(ws,now,producer) then return end
        if producer and producer~=request then return end
        if not request or not ws or request.template_ref~=ws.template
            or request.slot21~=ws.slot or request.owner_unit21~=(ctx and ctx.unit)
            or request.clock_generation21~=ws.clock_generation
            or request.simulation_generation21~=ws.action_simulation_generation
            or (owner and owner.input_lost138)
            or request.epoch146~=(mod._intent_epoch or 0)
            or now<request.start or now-request.start>9 then return end
        local edge=owner and owner.edge
        local key=edge and edge.chain_key or request.native_parser_key_next14
        local special=key=='light_attack_special' or key=='heavy_attack_special'
            or key=='start_attack_special' or (edge and edge._sms_special_lane==true)
        local hold_key=special and 'weapon_extra_hold' or 'action_one_hold'
        local release_key=special and 'weapon_extra_release' or 'action_one_release'
        local released_key=special and 'weapon_extra_released' or 'action_one_released'
        local held,released=false,false
        for i=1,#(ops or {}) do
            local op=ops[i]
            if op.key==hold_key then
                if op.value==true then held=true elseif op.value==false then released=true end
            elseif (op.key==release_key or op.key==released_key) and op.value==true then
                released=true
            end
        end
        local phase=not (held and released) and (released and 'release' or held and 'hold') or nil
        if accepted==true and not phase then return end
        if accepted~=true then
            if ops and not phase then return end
            phase=phase or 'admission'
            local why=tostring(reason or 'input-not-accepted')
            if request.rejected_reason21==why and request.rejected_phase21==phase then return end
            request.rejected_reason21=why;request.rejected_phase21=phase
            if mod._sms.trace_swing146 then
                mod._sms.trace_swing146('UNMATCHED',request,ws,now,nil,why)
            end
            return
        end
        if request.accepted_phases21[phase] then return end
        request.accepted_phases21[phase]=true
        request.accepted_phase21=phase
        local sequence={}
        for _,op in ipairs(ops or {}) do sequence[#sequence+1]=op.key..'='..tostring(op.value) end
        request.accepted_sequence21=table.concat(sequence,',')
        request.raw=ops and ops[1] and ops[1].key
        -- The confirmed release receipt is emitted by swing_input_written146
        -- immediately after the batch returns, carrying its own event_id.
        if phase=='release' then return end
        if mod._sms.trace_swing146 then
            mod._sms.trace_swing146(request.input_source23=='melee_trigger' and 'AUTO_INPUT_ACCEPTED' or 'UNKNOWN',
                request,ws,now,nil,'Core cache transaction accepted; native start not yet observed')
        end
    end
    -- Source-faithful raw-input collection. The native ActionInputParser
    -- _evaluate_input returns `input` or an entry in `inputs`, including the
    -- optional input_setting branch. `hold_input` is merely a prerequisite;
    -- it is NOT the parser's returned used_input and cannot prove an action.
    local function parser_input_keys_next14(sequence)
        local keys, auto, unresolved_alias = {}, false, false
        local function key(k)
            if type(k)=='string' then keys[k]=true
            elseif type(k)=='table' then
                for _,v in ipairs(k) do if type(v)=='string' then keys[v]=true end end
            end
        end
        local function collect(spec)
            if type(spec)~='table' then return end
            if spec.input_alias then unresolved_alias=true end
            key(spec.input)
            if type(spec.inputs)=='table' then
                for _,v in ipairs(spec.inputs) do
                    if type(v)=='table' then
                        if v.input_alias then unresolved_alias=true end
                        key(v.input)
                    end
                end
            end
        end
        for _,part in ipairs(sequence or {}) do
            if type(part)=='table' then
                if part.auto_complete==true then auto=true end
                collect(part)
                collect(part.input_setting)
            end
        end
        return keys,auto,unresolved_alias
    end
    mod._sms.parser_input_keys_next14=parser_input_keys_next14

    function mod._sms.note_attack_intent(ws,edge,now,plan,producer)
        if not ws or not edge or not ws.template or not mod._smart_melee_rmb_mode then return end
        local owner=mod._smart_melee_charge_lock
        local request=producer
        if ws.action and (not request or request~=mod._smart_melee_request21
            or (owner and request~=owner.request21) or request.template_ref~=ws.template
            or request.slot21~=ws.slot or request.epoch146~=(mod._intent_epoch or 0)
            or request.clock_generation21~=ws.clock_generation
            or request.simulation_generation21~=ws.action_simulation_generation
            or not request.accepted_phases21 or request.accepted_phases21.release~=true) then return end
        if not request then request=mod._sms.request_attack21(ws,edge,now,plan,owner) end
        -- Native parser can report the HOLD or RELEASE member of the selected
        -- action_input sequence. Collect ONLY declared keys; never trust an
        -- arbitrary event's raw input or expand to NO_RAW_INPUT.
        local input_key=edge.chain_key or (edge.kind=='heavy' and 'heavy_attack'
            or edge.kind=='light' and 'light_attack' or nil)
        local action_input=input_key and ws.template.action_inputs and ws.template.action_inputs[input_key]
        local native_raw_inputs,native_auto_complete,unresolved_alias=
            parser_input_keys_next14(type(action_input)=='table' and action_input.input_sequence or nil)
        mod._smart_melee_last_intent={input_source23=request.input_source23,
            owner_unit21=request.owner_unit21,slot21=request.slot21,
            clock_generation21=request.clock_generation21,simulation_generation21=request.simulation_generation21,
            request_id21=request.request_id21,request_t21=request.start,
            planned_action21=request.planned_action21,planned_kind21=request.planned_kind21,
            accepted_action21=edge.action_name,manual_witness21=request.manual_witness21,
            pre_action21=ws.action_name,
            native_raw_inputs_next13=native_raw_inputs,
            native_auto_complete_next13=native_auto_complete,
            native_parser_key_next14=input_key,
            native_parser_declared_next14=type(action_input)=='table',
            native_alias_unresolved_next14=unresolved_alias,
            action=edge.action_name,epoch146=mod._intent_epoch or 0,template_ref=ws.template,
            pre_start=ws.action_start_t,pre_context=ws.action_context_id146,
            template=tostring(ws.template_name or ws.template.name or "-"),
            target=mod._smart_melee_target_unit, start=now,
            shape=SmartMeleeDecisionEngine.trajectory(ws.template.actions[edge.action_name],edge.action_name),
            armor=plan and plan.context and plan.context.armor_type,
            zone=plan and plan.context and plan.context.reticle_hit_zone or "none",
            distance=plan and plan.context and plan.context.target_distance or 99,
            combat_policy_variant=plan and plan.decision_engine and
                tostring(plan.decision_engine.objective or ''):find('shared%-melee') and
                'candidate' or 'baseline'}
        local planned=plan and plan.decision_engine
        local prediction=planned and planned.first_prediction
        if planned and planned.first and planned.first.action_name==edge.action_name and prediction and prediction.exact==true then
            local expected=tonumber(prediction.primary) -- primary-only; never train group damage on one hit
            if expected and expected==expected and expected>0 and expected<math.huge then
                mod._smart_melee_last_intent.learning44={expected=expected,shape=prediction.shape}
            end
        end
        if mod._sms.copy_target_proof_next22 then
            mod._sms.copy_target_proof_next22(mod._smart_melee_last_intent,request)
        end
        if mod._smart_outcomes22 and request.input_source23=='melee_trigger' then
            local ok,proposal=pcall(mod._smart_outcomes22.arm_melee,mod._smart_outcomes22,ws,edge,plan)
            if ok then mod._smart_melee_last_intent.outcome22=proposal end
        end
    end

    function mod._sms.swing_input_written146(ws,edge,now,raw)
        local intent=mod._smart_melee_last_intent
        if not intent or intent.event_id or intent.template_ref~=ws.template
            or intent.action~=edge.action_name or intent.pre_start~=ws.action_start_t
            or intent.pre_context~=ws.action_context_id146 or now<intent.start or now-intent.start>.15 then return end
        local request=mod._smart_melee_request21
        if ws.action and intent.input_source23=='melee_trigger' and
            (not request or request.request_id21~=intent.request_id21 or not request.accepted_phases21
                or request.accepted_phases21.release~=true) then return end
        swing_serial=swing_serial+1
        intent.event_id=string.format('SW5-%08d',swing_serial)
        intent.goal=edge.action_name
        intent.template_name=ws.template_name
        intent.route_origin='native_sweep'
        intent.raw=raw
        intent.accepted_phase21='release'
        if request and request.request_id21==intent.request_id21 then
            intent.accepted_sequence21=request.accepted_sequence21
        end
        -- A Core write proves ownership of a cache pulse, NOT that the native
        -- ActionInputParser can complete with that raw name. Only declared
        -- parser inputs can subsequently match component.used_input.
        if intent.input_source23=='melee_trigger' and not intent._queued_next14 then
            local pending=mod._smart_melee_pending_intents_next14
            if type(pending)~='table' then pending={};mod._smart_melee_pending_intents_next14=pending end
            pending[#pending+1]=intent
            intent._queued_next14=true
            mod._smart_melee_pending_max_next14=math.max(
                mod._smart_melee_pending_max_next14 or 0,#pending)
            -- Bounded single-owner correlation buffer. Preserve a few older
            -- confirmed writes while subsequent attack requests are planned.
            while #pending>12 do table.remove(pending,1) end
        end
        mod._sms.trace_swing146('INPUT_SENT',intent,ws,now,nil,'confirmed input-cache write; parser names separately verified')
    end

    -- New mechanics only touch SmartMelee's existing chosen Heavy release.
    -- No replacement solver, no independent LMB/RMB hook, no raw game writes.
    function mod._sms.mechanism_enabled(key)
        local feature = get_mod("SmartMelee")
        if not feature or not feature:is_enabled() then return false end
        local ok, value = pcall(feature.get, feature, key)
        return not ok or value ~= false
    end

    function mod._sms.adaptive_charge_hold(ws, edge, player_ctx, plan_ctx, now, original_hold)
        -- NEXT11: the native-hold variant has ALREADY been chosen and timed by
        -- the optimizer. An unbudgeted buff extension would make a 50HP finisher
        -- slower than the route scored by the planner. Never override an
        -- explicit planned hold; unknown/fallback holds keep legacy policy.
        if edge and type(edge._sms_charge_hold)=='number' and edge._sms_charge_hold>=.05 then
            return original_hold
        end
        if edge and edge._sms_future_stacks19~=nil then return original_hold end
        if not mod._sms.mechanism_enabled("smart_melee_live_heavy_buffs") then return original_hold end
        if type(original_hold) ~= "number" or original_hold < 0.05 then return original_hold end
        local settings = _current_action_settings(ws)
        local rule = mod._sms.weapon_exceptions.classify(ws and ws.template_name, settings, edge)
        if rule.max_buff_extension <= 0 then return original_hold end
        local unit = player_ctx and player_ctx.unit
        local buff_ext = unit and ScriptUnit.has_extension(unit, "buff_system") or nil
        local context = plan_ctx or {}
        local durable = context.hard_armor or context.monster or context.captain_like or context.high
        local danger = mod._auto_block_required or mod._dodge_request or mod._parry_request
            or (tonumber(context.imminent_tti) or 99) < 1.0
        local result = mod._sms.charge_and_buffs.recommended_hold({
            hold = original_hold, elapsed = _sd_weapon_action_elapsed(ws, now),
            weapon_template = ws and ws.template_name, rule = rule,
            buff_extension = buff_ext, durable = durable == true,
            hard_danger = danger == true, manual = mod._physical_lmb_held == true,
        })
        if type(result) == "number" then return math.max(original_hold, result) end
        return original_hold
    end

    function mod._sms.release_state_gate(ws, entry, player_ctx, now, native_ready,used_input)
        if not native_ready or not entry then return false end
        if not mod._sms.mechanism_enabled("smart_melee_live_action_timing") then return true end
        local action = mod._sms.action_timing
        local unit = player_ctx and player_ctx.unit
        local weapon_ext = unit and ScriptUnit.has_extension(unit, "weapon_system") or nil
        local running
        -- HOTFIX6: Darktide 1.13.3 stores the live action in
        -- PlayerUnitWeaponExtension._action_handler._registered_components
        -- .weapon_action.running_action (see native ActionHandler.add_component).
        -- The previous _running_action/_current_action fields are not the native
        -- location and were nil in the supplied game log.
        -- rawget avoids triggering unrelated metatables while reading internals.
        if type(weapon_ext) == "table" then
            local handler = rawget(weapon_ext, "_action_handler")
            local registered = type(handler) == "table" and rawget(handler, "_registered_components") or nil
            local weapon_lane = type(registered) == "table" and rawget(registered, "weapon_action") or nil
            running = type(weapon_lane) == "table" and rawget(weapon_lane, "running_action") or nil
            -- Compatibility with older/nonstandard weapon-system extensions.
            if not running then
                running = rawget(weapon_ext, "_running_action") or rawget(weapon_ext, "_current_action")
            end
        end
        local fixed_t = action.fixed_time(ws,now)
        local state = action.runtime_state(ws, running, fixed_t)
        local elapsed = _sd_weapon_action_elapsed(ws, now)
        if action.real_elapsed then elapsed=action.real_elapsed(ws,elapsed) end
        local ready, reason = action.check_release(ws, entry, state, elapsed, native_ready,used_input)
        if reason == "native-state-not-allowed" then
            mod._sms_state_waits = (mod._sms_state_waits or 0) + 1
        elseif reason == "bounded-legacy-fallback" then
            mod._sms_state_fallbacks = (mod._sms_state_fallbacks or 0) + 1
        end
        return ready == true
    end

    -- R11 13: with no observed automatic native sweep inside the report
    -- window (longest sweep plus the 1.5 s client RPC pairing) the report
    -- cannot belong to the automation. It is labelled apart from unresolved
    -- reports and never attributed.
    local function auto_sweep_window_r11(t)
        local ledger=mod._smart_melee_pending_intents_next14
        if type(ledger)~='table' then return false end
        for i=#ledger,1,-1 do
            local intent=ledger[i]
            local at=type(intent)=='table' and intent.observed==1 and tonumber(intent.observed_at_next13)
            if at and t>=at and t-at<=4 then return true end
        end
        return false
    end
    function mod._sms.record_melee_report(attacked_unit,attacking_unit,hit_weakspot,damage,attack_type,evidence)
        local intent=nil
        -- The melee hit arrives AFTER button release, so never require LMB to still be
        -- held at report time. The short lived automation intent is the ownership proof.
        local st=mod._smart_melee_report_stats_next10
        if type(st)~='table' then
            st={native_owned=0,matched_auto=0,unmatched=0,reasons_next11={}}
            mod._smart_melee_report_stats_next10=st
        end
        -- This function is invoked only by Core's positive, local-attacker
        -- native melee report. Correlation to automation is a separate proof.
        if attack_type~='melee' or not evidence or evidence.local_hit~=true or evidence.enemy~=true
            or evidence.positive~=true or evidence.source~='melee_candidate' then return end
        st.native_owned=st.native_owned+1
        local manager_role=evidence.report_manager_role143
        if manager_role~='CLIENT_MANAGER' and manager_role~='HOST_MANAGER' then manager_role='UNKNOWN' end
        st.manager_roles143=st.manager_roles143 or {}
        st.manager_roles143[manager_role]=(st.manager_roles143[manager_role] or 0)+1
        st.reasons_next11=st.reasons_next11 or {}
        local t=_now()
        local function unmatched(reason)
            st.unmatched=st.unmatched+1
            st.reasons_next11[reason]=(st.reasons_next11[reason] or 0)+1
            if mod._sms.trace_swing146 then
                mod._sms.trace_swing146('UNMATCHED',intent or {route_origin='local_melee_report'},
                    nil,t,nil,reason)
            end
        end
        local damage146=tonumber(damage)
        if not damage146 or damage146~=damage146 or damage146<=0 or damage146==math.huge then
            unmatched('damage-not-positive');return
        end
        local collateral,reason,swing
        local witness=mod._sms.swing_telemetry
        if witness and witness.match_report44 then
            intent,collateral,reason,swing=witness.match_report44(attacked_unit,evidence.profile_ref,t,mod._intent_epoch or 0)
        end
        -- REV2 8.1: a client receives the server's report later by RPC. Use the
        -- bounded exact local contact record instead of leaving every client
        -- report unmatched. Lower confidence, separate provenance.
        local client143=false
        if not intent and reason=='native-contact-not-observed' and manager_role=='CLIENT_MANAGER'
            and witness and witness.match_client_report143 then
            intent,collateral,reason,swing=witness.match_client_report143(attacked_unit,evidence.profile_ref,t,mod._intent_epoch or 0)
            client143=intent~=nil
        end
        if reason=='exact-native-manual-contact' then
            st.manual_assist_next11=(st.manual_assist_next11 or 0)+1
            return nil,nil,'MANUAL'
        end
        if not intent then
            -- Client-side reports may arrive later through the native RPC and
            -- do not carry the local action context. No weak/temporal match.
            if manager_role=='CLIENT_MANAGER' and reason=='native-contact-not-observed' then
                reason='client-report-no-exact-native-contact143'
            end
            -- Kept out of reasons_next11: those reasons add up to unmatched.
            if not auto_sweep_window_r11(t) then
                st.non_auto_r11=(st.non_auto_r11 or 0)+1
                return
            end
            unmatched(reason or 'no-verified-auto-native-start-or-target');return
        end
        -- Measure from the OBSERVED native sweep start, not its earlier
        -- optimizer/input request. Long Heavy HOLD must not expire a genuine
        -- native report. No observed native start => no automatic attribution.
        local observed_at=tonumber(intent.observed_at_next13)
        local age146=t-(observed_at or tonumber(intent.start) or 0)
        if age146<0 or intent.observed~=1
            or not intent.event_id
            or (intent.epoch146~=nil and intent.epoch146~=(mod._intent_epoch or 0)) then
            if intent.observed~=1 then unmatched('native-start-unobserved')
            elseif not intent.event_id then unmatched('write-unconfirmed')
            elseif age146<0 then unmatched('report-clock-reset')
            else unmatched('epoch-or-other-mismatch') end
            return
        end
        local pc=_local_player_ctx_raw()
        if not pc or pc.unit~=attacking_unit then unmatched('local-attacker-mismatch');return end
        if intent.input_source23~='melee_trigger' then
            -- Verified native but PHYSICAL LMB: never train auto outcomes.
            -- R11 13: report it to Core as MANUAL, as the exact manual
            -- contact path does, so SMARTDAMAGE44 melee_manual matches.
            st.manual_assist_next11=(st.manual_assist_next11 or 0)+1
            return nil,nil,'MANUAL'
        end
        local function attributed21()
            intent.damage21=damage146
            intent.damage_provenance21=client143 and 'CLIENT_RPC_AFTER_EXACT_LOCAL_CONTACT'
                or 'LOCAL_NATIVE_REPORT_NOT_SERVER_CONFIRMATION'
            intent.damage_report_id44=evidence.id
            intent.useful_damage44=evidence.useful
            intent.overkill44=evidence.overkill
            if mod._sms.trace_swing146 then
                mod._sms.trace_swing146('DAMAGE_ATTRIBUTED',intent,nil,t,nil,
                    collateral and 'verified native collateral report' or 'verified native primary report')
            end
        end
        if collateral or (intent.target and attacked_unit~=intent.target) then
            -- A multiple-target swing may damage others. Count that only while
            -- the SAME verified local native sweep window is still active;
            -- do NOT train primary-target zone, armor or damage from collateral.
            if reason=='exact-native-contact' or client143 then
                st.matched_auto_collateral_next13=(st.matched_auto_collateral_next13 or 0)+1
                attributed21()
                return true,intent,client143 and 'AUTO_CLIENT_RPC_CORRELATED' or nil -- verified native auto hit, NOT a primary-zone sample
            else
                unmatched('target-mismatch-outside-verified-sweep')
            end
            return
        end
        st.matched_auto=st.matched_auto+1
        if client143 then st.matched_auto_client143=(st.matched_auto_client143 or 0)+1 end
        attributed21()
        if swing and mod._smart_outcomes22 then
            pcall(mod._smart_outcomes22.report,mod._smart_outcomes22,evidence,swing,intent.event_id)
        end
        -- Unknown native flags cannot enter the weakspot denominator. Count
        -- at most one primary-zone sample per uniquely identified swing.
        local origin143=client143 and 'AUTO_CLIENT_RPC_CORRELATED' or nil
        if type(hit_weakspot)~='boolean' or intent.zone_sampled then return true,intent,origin143 end
        intent.zone_sampled=true
        local key=table.concat({intent.template,intent.action,intent.shape,
            tostring(intent.zone or "none"),
            (tonumber(intent.distance) or 99)<=1.8 and "near" or "far"},"|")
        mod._smart_melee_hit_calibration=mod._smart_melee_hit_calibration or {}
        local entry=mod._smart_melee_hit_calibration[key]
        if not entry then
            entry={count=0,weak=0,damage=0}
            mod._smart_melee_hit_calibration[key]=entry
        end
        if entry.count>=200 then
            entry.count=entry.count*0.85
            entry.weak=entry.weak*0.85
            entry.damage=entry.damage*0.85
        end
        entry.count=entry.count+1
        entry.weak=entry.weak+(hit_weakspot and 1 or 0)
        entry.damage=entry.damage+damage146
        return true,intent,origin143 -- native auto attribution for Core outcome ledger
    end


end
